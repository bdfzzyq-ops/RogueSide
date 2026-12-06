class_name EnemyBase
extends CharacterBody2D

## ============================================================================
## 敌人基类
## ============================================================================
##
## 【职责】所有敌人共有的部分：
##   状态机框架、感知（视野 + 视线射线）、移动与转向、
##   同类之间互相推开、受击与死亡。
##
## 【子类只需实现两件事】
##   _can_attack(distance)  什么时候能打
##   _enter_attack() / _tick_attack(delta)  打的时候做什么
## 想加"远程怪""飞行怪""冲锋怪"，都只写这两个函数，不用碰状态机。
##
## 【状态机】
##   待机 IDLE ──超时──▶ 巡逻 PATROL ──超时──▶ 待机
##     ▲                    │
##     │                  发现玩家
##     │                    ▼
##     └──搜索超时── 警戒 ALERT ◀──跟丢/挨打── 追击 CHASE ──进入攻击距离──▶ 攻击 ATTACK
##                     ▲                          ▲                          │
##                     └──────────────────────────┴────────收招 + 冷却────────┘
##
## 【俯视角特有的一点：警戒状态不能省】
## "看不见玩家时被打中，怪物原地不动"是最常见的 AI 错误。
## 玩家隔着掩体打它时，必须记得"最后知道玩家在哪"并过去搜。
##
## 【补全子类时注意】在 _ready() 里必须调用 super._ready()，否则血量/感知不会初始化。

signal died

enum State { IDLE, PATROL, CHASE, ALERT, ATTACK, HURT, DEAD }

# ---------------------------------------------------------------- 移动
# 尺寸基准（《美术规范》§三 + §4.1 zoom=1.0）：1 世界单位 = 1 画布像素。
# 玩家视觉 36px / 判定 28px，杂兵 24~36px。
@export_group("移动")
@export var move_speed: float = 71.0
@export var accel: float = 825.0
@export var friction: float = 1050.0
## 同类之间互相推开的半径。不加这个，一群怪会叠成一个点。
@export var separation_radius: float = 39.0
@export var separation_weight: float = 0.85

# ---------------------------------------------------------------- 感知
@export_group("感知")
@export var detect_radius: float = 240.0
## 追击中彻底跟丢的半径。**必须比 detect_radius 大**，
## 否则玩家站在边界上时怪会在"追"和"不追"之间每帧抖动（迟滞）。
@export var lose_radius: float = 315.0
@export var attack_range: float = 34.0
@export var require_line_of_sight: bool = true

# ---------------------------------------------------------------- 警戒
@export_group("警戒")
## 挨打或跟丢之后，朝"最后知道的位置"搜索多久
@export var alert_duration: float = 4.0
@export var alert_speed: float = 60.0
@export var alert_arrive_distance: float = 15.0

# ---------------------------------------------------------------- 巡逻 / 受击
@export_group("巡逻与受击")
@export var idle_time_min: float = 0.4
@export var idle_time_max: float = 1.2
@export var patrol_time_min: float = 1.0
@export var patrol_time_max: float = 2.4
@export var hurt_time: float = 0.22
@export var knockback_velocity: float = 135.0
## 【D-170 / 用户 2026-10-17】**霸体**：受击**不进 HURT、不吃击退**，但照旧掉血/闪白/死亡。
## 为什么需要：_on_damaged() 原本**无条件**把敌人打进 HURT（0.22 s）——普通杂兵这是手感，
## 但 Boss 的前摇长达 0.45~0.70 s，高射速武器可以把它**永久定住**（用户原话：
## 「不然我可以通过连续攻击使得boss完全无法行动」）。Boss 在 _ready() 里置 true。
@export var super_armor: bool = false
## 【背刺（`E61` / `Design/16:159`）】**这个敌人吃不吃背刺**。
## 默认真（近战杂兵/Boss 都有明确正面）；多眼、无明确背面的敌人在 `_ready()` 里置 false。
@export var backstab_vulnerable: bool = true
## 背后扇形的**半角**：背后 216° ⇒ 108°。判据 = `敌人背向量` 与 `敌人→攻击者向量` 夹角 ≤ 108°。
const BACKSTAB_HALF_ANGLE_DEG: float = 108.0
## 受击闪白强度。`modulate` 是**乘法**，所以用 >1 的值把像素"烧白"。
@export var flash_boost: float = 3.0

# ---------------------------------------------------------------- 族属
## 【`D-190` 哥布林套装】敌人的**族属**（`goblin` / 将来的 `skeleton` / `undead` …）。
## 用途：装备与词条可以按族属生效（例：「对哥布林伤害 +10%」「受哥布林伤害 −5%」）。
## ⚠ **不是"敌型"**：敌型（warrior/archer/mage/shaman/boss）决定行为，族属决定"这属于哪一族"。
## 第 1 关全部敌人（含 Boss 哥布林王）都是 `goblin` ⇒ 这条数据就够用；
## 第二关换族属时**只改各场景里的这个字段**，伤害管线一个字都不用动。
const FAMILY_GOBLIN: StringName = &"goblin"
@export var family: StringName = FAMILY_GOBLIN

## 这一击是不是"哥布林打的"（给伤害管线用；`Hurtbox` 按它决定要不要吃族属抗性）。
func is_goblin() -> bool:
	return family == FAMILY_GOBLIN

## 本体的族属（对外读口；`Bullet` / `Hitbox` / `LaserBeam` 都照这个转发）。
func damage_family() -> StringName:
	return family

# ---------------------------------------------------------------- 开发者模式
@export_group("开发者模式")
## 【C26】**木桩怪**：不动、不攻击，但照旧可被打、会掉血、会死。
##
## 【用户需求原文】「所有种类的**不能移动和攻击**的敌人」——
## 开发者模式要的是"能试武器手感的靶子"，不是"把 AI 删掉"。
## 所以这里**不删任何 AI 代码**，只是在 `_physics_process` 最前面短路掉状态机：
## 关掉这个开关（`dummy = false`），敌人立刻恢复完整的感知/追击/攻击行为。
## 反过来，如果哪天要做"笼子里的怪""展示用的怪"，也是同一个字段。
@export var dummy: bool = false

# ---------------------------------------------------------------- P-01 视觉高度轴
@export_group("视觉高度轴")
## 【P-01 预留接口】**浮空时是否仍可被命中。默认 `true` = 与实现前完全一致**
## （抛起只是渲染，照旧命中 —— `Design/01-005` §⑤ 按"不影响"执行）。
## 置 `false` 时才真的免疫，留给将来"跳跃无敌帧"之类的需求。
@export var airborne_hittable: bool = true
## 落地扬尘的高度门槛（px）。太矮的落地不反馈，否则小击退会一直扬尘。
@export var min_landing_fx_height: float = 10.0

const FX_DUST: SpriteFrames = preload("res://assets/fx/fx_dust_frames.tres")

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var visual: Node2D = $Visual
@onready var body: AnimatedSprite2D = $Visual/Body
@onready var aim_pivot: Node2D = $AimPivot
@onready var sight: RayCast2D = $SightCheck
## P-01 视觉高度轴。场景里没挂的话为 null，一切照旧（高度只影响渲染）
@onready var visual_height: VisualHeight = get_node_or_null("VisualHeight") as VisualHeight

var state: State = State.IDLE
## "最后知道玩家在哪"—— 挨打时记下挨打方向，跟丢时记下玩家最后位置。
## 警戒状态就是朝这个点走，所以看不见玩家也会有反应。
var _alert_position: Vector2 = Vector2.ZERO
var _timer: float = 0.0
## 【`D-312`】减速：剩余时间与百分比（祭祀法杖命中施加 25%）
var slow_left: float = 0.0
## 【`D-316`】禁锢剩余时间：> 0 时移动速度乘数归零（⛔ 不禁普攻，只禁移动）
var root_left: float = 0.0
var slow_percent: float = 0.0
var _cooldown: float = 0.0
var _player: PlayerController = null
var _patrol_dir: Vector2 = Vector2.RIGHT

# ================================================================ 入场（`Design/24` / `D-128`②）
## 【用户原话】「怪物刷新时是直接凭空出现在房间里的……应当让敌人从房间之外的黑暗中逐渐显现
## 再跳进房间里边」。
##
## 【核心取舍（整条实现的出发点）】**逻辑位置 = 落点（房内、合法、从第 0 帧起就不动）**；
## "从墙外来"是**纯视觉偏移**（写 `Visual/Body` 与方向层精灵的 `position`）
## ⇒ 结构上**不可能**出现"卡在墙里 / 触发墙碰撞 / 被墙挤出来"。
##
## 【做法对齐 `visual_height.gd` 的铁律】高度轴只写 `Body.position.y` ⇒
## 本入场的水平偏移写 `.x`（同节点不同轴，不冲突）；`±Y` 方向的偏移也与弧线**叠加**在 `.y` 上
##（弧线由 `visual_height` 写，本模块用**增量**叠加，绝不覆盖它的值 —— 见 `_apply_entry_visual()`）。
## ⛔ **不缩放**（`D-21`/`D-22`）：渐显只用 `Visual.modulate.a`。
##
## 【数值出处】`Design/24` §1~§3（点 1~3）+ **`Design/26 §3`**（`task-42`：随 `z_max` 抬到 96 重新推导）。
## ⛔ 本模块**不改** `visual_gravity` 与**基准** `launch_v0`（240/300），也不改 `z_max`（全局单值）。

## 入场初速。**`task-42` / `Design/26 §3`：224 → 380**（原 `~~224~~` 留档）。
## - 解析峰值 = `380² / 1800 = **80.2** < z_max 96` ⇒ **仍不触顶**（16.5% 余量）；
## - 滞空 = `2 × 380 / 900 = **844 ms**`（原 498 ms）；
## - ⚠ **顺带修一个旧观感 bug**：`WALL = 64`，而旧峰值只有 27.9 ⇒ 敌人读起来是"**穿墙横着飘进来**"；
##   新峰值 80.2 > 64 ⇒ 才真的读成"**从墙顶上跳过去**"（`D-128`② 要的画面）。
const ENTRY_LAUNCH_V0: float = 380.0
## 起点越过墙面的量（= 一个 `WALL` 厚）。见 `entry_offset_for()` 的说明。
const ENTRY_OVER_WALL: float = 64.0
## 同波错峰（秒/只，**按槽位顺序** ⇒ 可复现）。
const ENTRY_STAGGER: float = 0.2

## 入场是否进行中（含"等待错峰"的那一段：那一段里也已经不可被命中、alpha = 0）
var entry_active: bool = false
## 本实例的**入场起点视觉偏移**（起点 = 落点 + 它；逐实例不同 ⇒ 由 `game.gd` 按落点算）
var entry_offset: Vector2 = Vector2.ZERO

var _entry_delay: float = 0.0
## 已飞行的秒数；`-1` = 还没起飞（错峰等待期）
var _entry_elapsed: float = -1.0
var _entry_flight: float = 0.0
## 当前应施加的视觉偏移（起点偏移 → 0，线性）
var _entry_off: Vector2 = Vector2.ZERO
## 已经加到 `Body` 上的偏移（增量叠加用）
var _entry_off_applied: Vector2 = Vector2.ZERO
## 已经加到方向层精灵上的偏移（它是**运行时懒创建**的 ⇒ 单独记一份 + 记引用，
## 否则"创建那一刻"会漏掉起点偏移）
var _entry_dir_off_applied: Vector2 = Vector2.ZERO
var _entry_dir_sprite_ref: Sprite2D = null
## 入场开始前的 `Hurtbox.collision_layer`（收尾时原样还回去，不写死 64）
var _entry_layer_backup: int = 64

func _ready() -> void:
	add_to_group("enemies")
	health.damaged.connect(_on_damaged)
	health.damaged.connect(_on_damage_number)
	health.died.connect(_on_died)
	hurtbox.health = health
	sight.add_exception(self)
	_alert_position = global_position
	_player = get_tree().get_first_node_in_group("player") as PlayerController
	if visual_height != null:
		visual_height.landed.connect(_on_landed)
		# 【task-28】入场的弧线落地 ⇒ 收尾（`landed` 是弧线的唯一终点，两处订阅各管各的）
		visual_height.landed.connect(_on_entry_landed)
	# 【task-28】入场视觉偏移必须在 `visual_height` 写完 `Body.position.y` **之后**施加：
	# 二者都走 `_process`，靠 `process_priority` 定序（`VisualHeight` 是子节点、优先级 0）
	# ⇒ 本节点用 1（数值越大越晚跑）。放 `_physics_process` 会被随后的 `_process` 覆盖掉 `y`。
	process_priority = 1
	set_process(false)          # 只有入场期间才需要这帧回调
	apply_type_hurt_radius()
	_enter_idle()

# ---------------------------------------------------------------- 入场：对外接口（纯函数 + 状态机）
## 【纯函数】入场起点相对落点的**视觉偏移**（`落点 + 返回值` = 起点）。
##
## 起点 = 落点 + `dir_out × L`：
##   · `dir_out` = 指向**最近那面墙**的单位方向（四选一）；**平手**时按
##     `+X > −X > +Y > −Y` 的固定优先级裁决（⇒ 确定性、可断言）；
##   · `L` = 落点到该面**房间边界**的距离 + `ENTRY_OVER_WALL`。
##
## ⚠ **为什么量到"房间边界"而不是"墙带内沿"**（与 `Design/24` §1 字面的一处歧义，明确记录）：
## 墙厚恰好 = `ENTRY_OVER_WALL` = 64 ⇒ 若从**墙带内沿**量起，起点**中心**会**正好落在边界线**上
##（右墙：`x = 864`），于是规格点 5 自己的断言「视觉位置在房间矩形**之外**
##（`x<0 ∨ x>864 ∨ y<0 ∨ y>544`）」会**差 0 px 而不成立**。取房间边界（= 墙外沿）则
## `x = 864 + 64 = 928` ⇒ **中心严格在房外**，与"相机夹在房间内 ⇒ 房外 = 黑暗"的可视口径一致。
##（两种取法只差一个墙厚，**其余行为完全相同**；若设计侧本意是"贴边露头"，只改这一个常量。）
static func entry_offset_for(pos: Vector2, arena: Vector2) -> Vector2:
	var d_right := arena.x - pos.x      # +X
	var d_left := pos.x                 # −X
	var d_down := arena.y - pos.y       # +Y（Godot 屏幕坐标 y 向下）
	var d_up := pos.y                   # −Y
	var best := d_right
	var dir := Vector2.RIGHT
	if d_left < best:                   # 平手时 `+X` 保持（严格小于才换 ⇒ 固定优先级）
		best = d_left
		dir = Vector2.LEFT
	if d_down < best:
		best = d_down
		dir = Vector2.DOWN
	if d_up < best:
		best = d_up
		dir = Vector2.UP
	return dir * (best + ENTRY_OVER_WALL)

## 飞行时长（秒）由**物理给出**：`2 × v0 / g`（`g` 读组件上的 `visual_gravity`，**不写死 900**）。
func entry_flight_time() -> float:
	var g := 900.0
	if visual_height != null and visual_height.visual_gravity > 0.0:
		g = visual_height.visual_gravity
	return 2.0 * ENTRY_LAUNCH_V0 / g

## 开始入场。`offset` = 起点相对落点的视觉偏移（`entry_offset_for()`）；
## `delay` = 错峰等待秒数（本波第 `i` 只 ⇒ `i × ENTRY_STAGGER`）。
## ⚠ 开发者木桩（`dummy`）**不做入场**（`Design/24` 点 7：木桩是测试靶子，入场只会拖慢调试）。
func begin_entry(offset: Vector2, delay: float = 0.0) -> void:
	if dummy:
		return
	if health == null or not health.is_alive():
		return
	entry_offset = offset
	_entry_off = offset
	_entry_off_applied = Vector2.ZERO
	_entry_dir_off_applied = Vector2.ZERO
	_entry_dir_sprite_ref = null
	_entry_delay = maxf(delay, 0.0)
	_entry_elapsed = -1.0
	_entry_flight = entry_flight_time()
	entry_active = true
	velocity = Vector2.ZERO
	state = State.IDLE                 # 入场期不参与 AI（`_physics_process()` 里也整体短路）
	# ⚠⚠【`Design/24` 点 4】入场期**不可被命中**：
	#   · `Hurtbox.collision_layer` 64 → 0（子弹 `mask = 65` 含 64 ⇒ 结构上找不到它）；
	#   · `is_targetable()` 同时返 false（自动瞄准 / 屏幕外指示器会自动跳过）。
	#   落地恢复 ⇒ 同时也是"不会出现最后一个还在飞、门就开了"的结构保证（没死 ⇒ 计数 > 0）。
	if hurtbox != null:
		_entry_layer_backup = hurtbox.collision_layer
		hurtbox.collision_layer = 0
	# 渐显从**完全不可见**（0.0）开始，**绝不缩放** ⇒ 只动 `Visual.modulate.a`
	if visual != null:
		visual.modulate.a = 0.0
	set_process(true)                  # 视觉偏移要在 `visual_height` 之后叠加
	_apply_entry_visual()

## 入场进行中？（测试与外部用；`is_targetable()` 内部也用它）
func in_entry() -> bool:
	return entry_active

## 当前视觉偏移（起点偏移 → 0 线性收回；测试断言"第 0 帧在房外"用它）
func entry_visual_offset() -> Vector2:
	return _entry_off

## 入场已飞行的秒数（`-1` = 错峰等待期还没起飞）
func entry_elapsed() -> float:
	return _entry_elapsed

func _on_entry_landed(_height_from: float) -> void:
	if entry_active:
		_finish_entry()

## 收尾：恢复可命中 / AI / 满不透明。⛔ 不改 `enemies_alive`（入场期它一直算在内）。
func _finish_entry() -> void:
	entry_active = false
	_entry_off = Vector2.ZERO
	_apply_entry_visual()              # 立刻把偏移清干净（此刻 `visual_height` 已写完本帧的 y）
	set_process(false)
	if visual != null:
		visual.modulate.a = 1.0        # 交还给既有的 `_flash()` / `set_tint()`
	if hurtbox != null:
		hurtbox.collision_layer = _entry_layer_backup
	if state != State.DEAD:
		_enter_patrol()                # AI 恢复：之后按视野自己进 CHASE
	_update_visual()

## 入场中途死亡 ⇒ 收掉入场状态（否则会留着 `entry_active` 与 alpha < 1 的残影）。
func _abort_entry() -> void:
	if not entry_active:
		return
	entry_active = false
	_entry_off = Vector2.ZERO
	_apply_entry_visual()
	set_process(false)
	if visual != null:
		visual.modulate.a = 1.0

## 把"当前视觉偏移"以**增量**方式写进 `Body` 与方向层精灵。
##
## ⚠ **为什么用增量而不是绝对值**：`Body.position.y` 归 `visual_height`（高度轴）所有 ——
## 绝对值写会**覆盖掉弧线**；增量叠加与它天然组合（它写 `.y` 的绝对值，本函数只加差值）。
func _apply_entry_visual() -> void:
	if body != null:
		body.position += _entry_off - _entry_off_applied
		_entry_off_applied = _entry_off
	# 方向层是**运行时懒创建**的 ⇒ "新建那一刻"它的偏移是 0，不是 `_entry_off_applied`
	if _dir_sprite != _entry_dir_sprite_ref:
		_entry_dir_sprite_ref = _dir_sprite
		_entry_dir_off_applied = Vector2.ZERO
	if _dir_sprite != null:
		_dir_sprite.position += _entry_off - _entry_dir_off_applied
		_entry_dir_off_applied = _entry_off

## 【task-28】`_process` 只做一件事：在 `visual_height` 之后叠加视觉偏移。
func _process(_delta: float) -> void:
	if _entry_off != _entry_off_applied or _dir_sprite != _entry_dir_sprite_ref:
		_apply_entry_visual()

## 入场时间线（`Design/24` §5）：
##   错峰等待 → 起飞（`launch(224)`，弧线交给 `visual_height`）→ 线性收偏移 + 线性渐显
##   → 弧线落地由 `landed` 信号收尾。
func _tick_entry(delta: float) -> void:
	if _entry_delay > 0.0:
		_entry_delay = maxf(0.0, _entry_delay - delta)
		return
	if _entry_elapsed < 0.0:
		_entry_elapsed = 0.0
		if visual_height != null:
			visual_height.launch(ENTRY_LAUNCH_V0)
		return
	_entry_elapsed += delta
	var p := clampf(_entry_elapsed / maxf(_entry_flight, 0.001), 0.0, 1.0)
	_entry_off = entry_offset * (1.0 - p)     # 水平 / 垂直**线性**收回落点
	if visual != null:
		visual.modulate.a = p                 # 与飞行**同步**的线性渐显（不另开时间轴）


## 【`D-107` 用户 2026-10-10 裁决：**敌方受击判定 ≥ 本体视觉高**】
##
## 【用户原话】「我所说的判定略微小于视觉**仅针对玩家**……**对于怪物应当保证判定 ≥ 视觉**，
## 保证玩家的瞄准体验」⇒ `D-28` 的"判定 ≤ 视觉"**只约束玩家**，敌方**反过来**。
## 判据（可断言）：**敌方 `Hurtbox` 直径 ≥ 该型本体高** —— 否则会出现"看着打中了却没中"。
##
## 【真值来源 = 敌型数据】`EnemyTypeData.radius_of(type)` 的语义**从"设计侧预留值"升级为
## "运行时判定半径真值"**（`Design/14 §6.1⑤` 的 (a) 案）⇒ 一个敌型一条真值，
## 加第二关只加一行数据，**不用碰场景**。
## ⛔ **不做 (b) 案"每个复用场景取该场景内最大型"**：`enemy_melee` 同时装战士/祭祀/**Boss(48)**
## ⇒ 取最大会让战士/祭祀的判定也变成 48（整个房间变成"碰瓷"），与用户的意图**反向**。
##
## 【每实例写 shape 的 `duplicate()`：**纵深防御，不是正确性前提**（`D-114`②）】
## ⚠⚠ **我实测推翻了那条流行因果**（我、`design`、`review` 三方都写错过）：
## 「`CircleShape2D` 是场景内共享 SubResource ⇒ 必须 `duplicate()` 否则串改同场景其它敌人」
## —— **在 Godot 4.7 上不成立**：`instantiate()` **已经复制了 `SubResource`**，
## 实例上的 `shape` 与场景资源里那份**不是同一个对象**（把 `duplicate()` 去掉，行为断言**全绿**）。
## **证据 = 断言 `D-107 ③c1c`**（权威测量：实例 shape ≠ 场景资源那份）+ `③c1b`（改 warrior=99
## 不影响同场景 shaman=21）。
## ⇒ 这里保留 `duplicate()` 是**对"引擎将来改回共享"的冗余保护**，**不是**"半径不串改"的前提。
## ⛔ **不要再往这里写"必须 duplicate 否则串改"这类因果句**：要下"必须"，先有一条**能变红的**
## 测量/行为断言（`Design/14 §6.1⑤` 已按此实测口径改写；`Design` 侧纪律 = "不要把'我记得的
## 引擎行为'写成'必须'"）。
## ⚠ 那 4 条断言（`③c1 / ③c1b / ③c1c / ③c2`）验的是"**不串改**"这个**结果**，与成因无关 ⇒ **全部保留**。
##
## 【幂等】**可以反复调用**（`_ready()` / 运行时改了 `variant_id` 之后）：它永远从
## **备份的场景原始 shape** 复制，不会出现"改两次半径叠起来"。
##
## 【不吃这一套的】物理体（`Body` 的 `CollisionShape2D`，r=15/12）**一律不动**：
## `D-107`④ 明确"用户只裁**判定**"，物理挤压不在范围内。
## 玩家 `Hurtbox`（44）也不动 —— 它走 `D-28` 的"判定 < 视觉"。
func apply_type_hurt_radius() -> void:
	if hurtbox == null:
		return
	# 敌型真值；**`variant_id` 为空时（木桩 / 未注入型的实例）走"场景默认兜底"**。
	# 【为什么要有兜底（组长 `task-15` T-3 裁决）】木桩算"敌人" ⇒ 它的受击判定**也要**满足
	# `D-107`。`_spawn_dev_dummy()` **不赋 `variant_id`**（刻意：不给木桩强塞变体/贴图）⇒
	# 若这里直接 `return`，木桩的判定会停在场景字面值 16/13（< 视觉）⇒ **违规**。
	# 兜底 = 按**场景外壳**给：`melee ⇒ 22`、`ranged ⇒ 21`（各自场景里达标型的下限）。
	# ⛔ **绝不能按"场景内最大型"给**：`enemy_melee` 里坐着 **Boss(48)** ⇒ 取最大会让木桩
	# 变成直径 96 的"碰瓷"（`Design/14 §6.1⑤` 明文否决 (b) 案，理由就是这一条）。
	var want := 0.0
	if variant_id.is_empty():
		want = _scene_default_hurt_radius()
	else:
		want = EnemyTypeData.radius_of(EnemyTypeData.type_of(variant_id))
	if want <= 0.0:
		return
	var cs := hurtbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null:
		return
	if _hurt_shape_backup == null:
		# 首次调用：备份场景里的原始 shape（**副本**，不是引用 —— 后面拿它反复复制）
		var original := cs.shape as CircleShape2D
		if original == null:
			return
		_hurt_shape_backup = original.duplicate() as CircleShape2D
		if _hurt_shape_backup == null:
			return
	# ⭐ **每实例一份 shape**（见上）：不 duplicate 的话改的是共享 SubResource。
	# ⚠【`task-5` 实测更正】**本引擎（Godot 4.7）在 `instantiate()` 时已经复制了 `SubResource`**
	# —— 断言 `D-107 ③c1c` 权威测过：实例的 `shape` 与场景资源里那份**不是同一个对象**。
	# ⇒ "直接改 radius 会串改同场景其它实例"这个陷阱在本引擎里**不成立**。
	# **`duplicate()` 仍保留**：它是"只要有人改回共享子资源（例如把 shape 写进脚本常量/
	# 用 `set_meta` 共享）就会立刻失效"的**纵深防御**；去掉它不会让测试变红（改坏实验已证），
	# 所以这里写明理由，免得后人把它当冗余删掉。
	var own := _hurt_shape_backup.duplicate() as CircleShape2D
	if own == null:
		return
	own.radius = want
	cs.shape = own

## 本实例复用的是哪个外壳。
## 【怎么判】两个场景根节点各带一个**外壳标记组**（`enemy_melee.tscn` =
## `groups=["enemy_melee"]`、`enemy_ranged.tscn` = `groups=["enemy_ranged"]`）——
## 组名**只标外壳**、不含敌型信息，所以不会被误当成"按型"。
## 【为什么不用 `variant_id` 反推】`variant_id` 为空正是要走兜底的那条路。
## 【为什么不用 `EnemyMelee`/`EnemyRanged` 类名】`shaman` 也复用 `enemy_ranged` 场景、
## `mage` 也是 —— 类名与敌型不是一一对应（`GoblinData.scene_key_of()` 才是）。
func _scene_default_hurt_radius() -> float:
	# ⚠ `shaman`/`mage` 的 `scene_key` 都是 **`"ranged"`**（`goblin_data.gd::TYPES` 为证，
	# **不是 melee** —— 组长 `task-15` ⑥ 点名过这个易错点）。
	# ⇒ 兜底只按**外壳**给：melee 22（达标型 warrior）、ranged 21（达标型 mage/shaman）。
	# ⛔ **不按"场景内最大型"给**：`enemy_melee` 里坐着 **Boss(48)**，取最大会让木桩变成
	# 直径 96 的"碰瓷"（`Design/14 §6.1⑤` 明文否决 (b) 案）。
	if is_in_group(RANGED_SCENE_MARKER):
		return SCENE_DEFAULT_HURT_RANGED
	return SCENE_DEFAULT_HURT_MELEE

## 场景外壳标记组（由两个 `.tscn` 的根节点声明，见场景文件里的注释）。
## ⚠ **公开常量**（不带下划线）：测试与展示代码要能引用它们的**真值**，而不是各写一份字面量。
const MELEE_SCENE_MARKER: StringName = &"enemy_melee"
const RANGED_SCENE_MARKER: StringName = &"enemy_ranged"
## 场景默认判定半径（`variant_id` 为空时兜底）。⚠ 与 `TYPES` 里**该场景达标型的半径**同值，
## 但**不是**从 `TYPES` 读的 —— 它是"这个场景的兜底口径"（改 `TYPES` 不该悄悄改木桩）。
const SCENE_DEFAULT_HURT_MELEE: float = 22.0
const SCENE_DEFAULT_HURT_RANGED: float = 21.0

## 场景原始 `Hurtbox` shape 的备份（`apply_type_hurt_radius()` 的幂等基准）
var _hurt_shape_backup: CircleShape2D = null

## 【C33】登记"纯视觉、且挂在会旋转的 `AimPivot` 下"的节点给高度轴组件。
## 子类在 `_ready()` 里（`super._ready()` 之后）各自声明：近战 → `AimPivot/Claw`、
## 远程 → `AimPivot/Barrel`。
##
## ⚠ **只能登记纯视觉节点**：`AimPivot/AttackHitbox` 在同一个 pivot 下，
## 一旦登记就会把攻击判定一起抬进高度轴 —— 违反 `INTERFACE.md` §8「玩法零改动」。
func register_visual_lifts(paths: Array[NodePath]) -> void:
	if visual_height == null:
		return
	visual_height.set_lift_paths(paths)

func _physics_process(delta: float) -> void:
	# 【task-23 / `Design/21 §1.5`】方向层的逐帧推进要用**本帧 delta**，而 `_update_visual()`
	# 被多处调用且没有参数 ⇒ 在这里存一份（与玩家侧 `_update_action_anim(delta)` 同一个位置语义）。
	_visual_delta = delta
	# 【task-28 / `Design/24` 点 4/9①】入场期（含错峰等待）**整体不参与 AI**：
	# 不动、不索敌、不攻击，只推进入场时间线；`velocity` 每帧钉成 0。
	# ⚠ 放在 `_process_cooldown()` **之前**：入场期既不推进冷却也不走状态机。
	if entry_active:
		velocity = Vector2.ZERO
		_tick_entry(delta)
		_update_visual()
		return
	# 【task-47 钩子】每帧调一次，供子类推进**自己的**冷却。
	# ⚠ **必须放在 `dummy` 短路之前**：木桩怪也要走这条（否则子类冷却在 dev 房永不推进 ⇒
	# "摆出来的祭祀/法师永远不放技能"，而那正是开发者模式要试的东西）。
	# 基类的 `_cooldown`（"多久能再打一次"）与它**是两件事**，所以两个都保留。
	_process_cooldown(delta)

	# 【C26 木桩怪】最前面短路：不动、不攻击，但**仍然是有效的敌人** ——
	# 受伤、闪白、被抛起、死亡结算全部照旧（那些都不在这个分支里）。
	# 注意受击仍然会把 state 打成 HURT，所以这里要把它拉回 IDLE，
	# 否则木桩会永远播受击帧（看起来像卡住了）。
	if dummy:
		velocity = Vector2.ZERO
		if state != State.IDLE:
			_enter_idle()
		_update_visual()
		return

	_cooldown = maxf(0.0, _cooldown - delta)
	slow_left = maxf(0.0, slow_left - delta)
	root_left = maxf(0.0, root_left - delta)
	_tick_state(delta)
	move_and_slide()
	_update_visual()

## 子类可覆写：推进自己的冷却（每帧一次，`dummy` 时也会被调用）。
## 基类默认什么都不做 —— 绝大多数敌人用 `_cooldown` 就够了。
func _process_cooldown(_delta: float) -> void:
	pass

## 【`D-312`】施加/刷新减速（取更强的百分比、更长的剩余时间）。
## ⚠ 只动移动速度与出手间隔的**乘数**，⛔ 不改 `move_speed` 本体（D-21/D-22）。
func apply_slow(percent: float, duration: float) -> void:
	var p := clampf(percent, 0.0, 0.9)
	if p <= 0.0 or duration <= 0.0:
		return
	if p >= slow_percent or slow_left <= 0.0:
		slow_percent = p
	slow_left = maxf(slow_left, duration)

## 【`D-316`】禁锢：期间只能原地出手，走不动。
## ⚠ 与 `apply_slow()` 同一套口径：只改乘数，⛔ 不改 `move_speed` 本体（D-21/D-22）。
func apply_root(duration: float) -> void:
	if duration <= 0.0:
		return
	root_left = maxf(root_left, duration)

## 移动乘数：被禁锢 ⇒ 0；被减速 ⇒ < 1；否则 1。
## ⛔ 移动一律用这个，不要直接用 `speed_scale()`（否则禁锢失效）。
func move_scale() -> float:
	if root_left > 0.0:
		return 0.0
	return speed_scale()

## 当前速度乘数：被减速时 < 1。
func speed_scale() -> float:
	if slow_left <= 0.0:
		return 1.0
	return 1.0 - clampf(slow_percent, 0.0, 0.9)

func _tick_state(delta: float) -> void:
	match state:
		State.IDLE:
			_tick_idle(delta)
		State.PATROL:
			_tick_patrol(delta)
		State.CHASE:
			_tick_chase(delta)
		State.ALERT:
			_tick_alert(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.HURT:
			_tick_hurt(delta)
		State.DEAD:
			pass

# ================================================================ 各状态
func _enter_idle() -> void:
	if state == State.DEAD:
		return
	state = State.IDLE
	_timer = randf_range(idle_time_min, idle_time_max)

func _tick_idle(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	if can_see_player():
		_enter_chase()
		return
	_timer -= delta
	if _timer <= 0.0:
		_enter_patrol()

func _enter_patrol() -> void:
	if state == State.DEAD:
		return
	state = State.PATROL
	_timer = randf_range(patrol_time_min, patrol_time_max)
	# 随机一个巡逻方向。碰到墙或超时再换，俯视角没有悬崖要考虑。
	_patrol_dir = Vector2.from_angle(randf() * TAU)

func _tick_patrol(delta: float) -> void:
	if can_see_player():
		_enter_chase()
		return
	if is_on_wall():
		_patrol_dir = _patrol_dir.bounce(get_wall_normal())
	_move(_patrol_dir, move_speed * 0.55 * move_scale(), delta)
	_timer -= delta
	if _timer <= 0.0:
		_enter_idle()

func _enter_chase() -> void:
	if state == State.DEAD:
		return
	state = State.CHASE

func _tick_chase(delta: float) -> void:
	if not can_see_player():
		# 跟丢不等于放弃：记住玩家最后的位置，过去搜一圈
		if _player != null:
			_alert_position = _player.global_position
		_enter_alert()
		return

	var to_player := _player.global_position - global_position
	var dist := to_player.length()
	_face(to_player)

	if _can_attack(dist):
		_enter_attack()
		return

	_move(_chase_direction(to_player, dist), move_speed * move_scale(), delta)

## 子类可覆写：追击时朝哪个方向移动。
## 近战怪直接冲脸；远程怪会反方向拉开距离（走位风筝）。
func _chase_direction(to_player: Vector2, _distance: float) -> Vector2:
	return to_player.normalized()

func _enter_alert() -> void:
	if state == State.DEAD:
		return
	state = State.ALERT
	_timer = alert_duration

func _tick_alert(delta: float) -> void:
	# 一旦重新看见玩家，立刻转回追击
	if can_see_player():
		_enter_chase()
		return

	var to := _alert_position - global_position
	var dist := to.length()
	_face(to)

	if dist <= alert_arrive_distance or is_on_wall():
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	else:
		_move(to.normalized(), alert_speed, delta)

	_timer -= delta
	if _timer <= 0.0:
		_enter_patrol()

func _enter_attack() -> void:
	if state == State.DEAD:
		return
	state = State.ATTACK
	_timer = 0.0
	velocity = Vector2.ZERO

func _tick_hurt(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	_timer -= delta
	if _timer <= 0.0:
		if can_see_player():
			_enter_chase()
		else:
			_enter_alert()

# ================================================================ 子类接口
## 子类必须覆写：什么时候能发起攻击（默认永远不能，子类不覆写就是纯巡逻怪）
func _can_attack(_distance: float) -> bool:
	return false

## 子类必须覆写：攻击状态的每帧行为。
## 结束时调用 _enter_chase() / _enter_patrol() 回到正常循环。
func _tick_attack(_delta: float) -> void:
	pass

# ================================================================ 感知
func is_targetable() -> bool:
	# 【task-28 / `Design/24` 点 4】入场期（含错峰等待）**不可被瞄准**：
	# `components/auto_aim.gd` 与 `ui/offscreen_indicator.gd` 已经在消费本函数 ⇒
	# 自动瞄准与屏幕外指示器**自动跳过**入场中的敌人（免费收益）；
	# 结构上的兜底是 `Hurtbox.collision_layer = 0`（子弹按 `mask = 65` 找不到它）。
	if entry_active:
		return false
	return state != State.DEAD and health != null and health.is_alive()

func can_see_player() -> bool:
	if _player == null or not is_instance_valid(_player) or not _player.health.is_alive():
		return false

	var to_player := _player.global_position - global_position
	var limit := lose_radius if (state == State.CHASE or state == State.ATTACK) else detect_radius
	if to_player.length() > limit:
		return false
	if require_line_of_sight and not has_line_of_sight():
		return false
	return true

## 视线检测：射线只打 World 层，所以掩体挡得住、其它怪挡不住
func has_line_of_sight() -> bool:
	if _player == null:
		return false
	sight.target_position = to_local(_player.global_position)
	sight.force_raycast_update()
	if sight.is_colliding():
		return sight.get_collider() == _player
	return true

# ================================================================ 移动
## 朝目标方向移动，并叠加同类排斥力
func _move(direction: Vector2, speed: float, delta: float) -> void:
	var steer := direction + _separation()
	if steer.length() > 0.01:
		steer = steer.normalized()
		velocity = velocity.move_toward(steer * speed, accel * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

func _separation() -> Vector2:
	var push := Vector2.ZERO
	for node in get_tree().get_nodes_in_group("enemies"):
		var other := node as EnemyBase
		if other == null or other == self or not is_instance_valid(other):
			continue
		var away := global_position - other.global_position
		var dist := away.length()
		if dist > 0.01 and dist < separation_radius:
			push += away / dist * (1.0 - dist / separation_radius)
	return push * separation_weight

func _face(direction: Vector2) -> void:
	if direction.length() > 0.01:
		aim_pivot.rotation = direction.angle()

# ================================================================ task-42 / G1：哥布林 8 方向层
## 【task-42 追加】`variant_id` 在**运行时也能被改**（开发者模式摆变体、测试切变体）。
## ⚠ **改了它就要调 `apply_type_hurt_radius()`**（判定半径跟型走，`D-107`）——
## 刻意**不写成 setter**：`_ready()` 之前赋的值也会走 setter，而那时 `hurtbox` 还没就绪，
## 要在 setter 里判"节点好了没"会很绕；现在由 `_ready()` + 每个**运行时赋值点**显式调用，
## 落点少且一眼能数清（`game.gd::_spawn_enemy/_spawn_dev_goblins/_spawn_boss`）。
@export var variant_id: StringName = &""
## 方向帧表的根目录。**方向名与玩家共用一套**（`PlayerController.DIR_FRAME_NAMES`）——
## 不另立第二套方向名，否则必然出现"敌人看我朝左、玩家看敌朝右"。
const GOBLIN_DIR_ROOT := "res://assets/goblin8dir"
## 单帧宽度 = **48**（组长归一化后的素材就是 48×48 单帧/方向）。**帧数一律由 `图宽 / 本值` 算** ⇒ 将来
## `idle/walk/attack`（祭祀/法师另有 `cast`）改成"每方向多帧横向帧表"时**本文件不用改**
##（与 `player.gd::_anim_sheet_for()` 同一个形状：**绝不写死单帧**）。
@export var dir_frame_w: int = 48
## 【task-23 / `Design/21 §1.2`】**非攻击动作**的自然帧率（帧/秒）—— 只是"缺值回退"，
## **不是时序来源**：`attack`/`cast` 的速率由 `attack_anim_window()` 反算（见 `_dir_anim_rate()`），
## 与玩家侧 `player.gd::ANIM_FPS` 降级为"自然帧率"是同一条口径。
@export var dir_anim_fps: float = 8.0

## 方向贴图（**代码创建**，不动场景/素材）；缺图时隐藏 ⇒ 回退 `Visual/Body`
var _dir_sprite: Sprite2D = null
var _dir_cache: Dictionary = {}
## 当前 `_dir_sprite` 用的是"哪个变体/动作/方向"的帧表 —— **换了就重置帧号到 0**（见 `_update_dir_layer`）。
var _dir_sheet_key: String = ""
## 【task-23 / `Design/21 §1.5`】已播"帧时间"（帧号单位，`floor()` 后就是帧号）。
## ⚠ **改前根本没有这个变量** ⇒ `_dir_sprite.frame` 只在换表时被写成 0、之后**永不推进** ⇒
## 新到的 6 帧 `attack`/`cast` 素材**永远停在抬手首帧**（用户那句"敌人攻击没有抬手动画"的真因）。
var _dir_anim_t: float = 0.0
## 本帧 delta。`_update_visual()` 没有参数（多处调用），所以由 `_physics_process()` 存过来；
## 直接在测试里手调 `_update_dir_layer()` 时它是 0（不推进）—— 那是测试需要的确定性。
var _visual_delta: float = 0.0

## 【Boss 空手期（`D-173`）】强制动作层目录名 —— 空串 = 不强制，走 `current_dir_action()` 的状态映射。
## 用途只有一个：手上那把大刀**离开身体**之后（Boss 掷刀），换成 `empty/` 图层 ⇒ 手里真的空了。
## ⚠ 只改贴图/帧，**不碰判定**（`aim_pivot` / hitbox 都不受影响）。
var dir_action_override: StringName = &""

## 设置/清除动作层强制名（幂等；变了才重载帧表）。
func set_dir_action_override(action: StringName) -> void:
	if dir_action_override == action:
		return
	dir_action_override = action
	_update_dir_layer()

## 【静态纯函数】**角度 → 方向名**。⚠ 验收③ 要求与玩家**逐角度一致** ⇒
## **直接复用玩家的表与函数**（`facing_index`/`DIR_FRAME_NAMES`），**不复制一份**（复制必漂）。
static func direction_name_for(angle: float) -> StringName:
	return PlayerController.facing_name(angle)

## 取"某变体 + 某动作 + 某方向"的帧表（惰性加载 + 缓存；**缺图返回 null、不报错**）。
##
## 【`Design/21 §1.8` 的新路径契约（`task-23`）】
##   新：`res://assets/goblin8dir/<变体>/<动作>/<方向>.png`（`<动作>` ∈ idle/walk/attack/cast/hurt/dead）
##   旧：`res://assets/goblin8dir/<变体>/<方向>.png`（**既有 80 张**，每方向 1 帧）
## ⚠⚠ **必须保留旧路径回退**（`Design/21 §1.8` 明文）：`<动作>/<方向>.png` **不存在** ⇒
##   自动回退到 `<变体>/<方向>.png` ⇒ **素材可陆续到、零破坏**（与 `D-27` 的"缺图静默回退"同一条纪律）。
##   ⚠ 注意回退顺序：**先动作层、后旧层** —— 反过来的话新素材永远用不上（"看着能跑其实没接上"）。
##
## 【帧数怎么来】仍然**由 `图宽 / dir_frame_w` 推导**（`_update_dir_layer()` 里算 `hframes`）⇒
##   单帧/多帧、6 帧/7 帧**都不需要改代码**（正是本文件原来预埋的形状）。
##
## ⚠ `action` 为空串 ⇒ **只走旧路径**（保持既有调用点逐字不变）。
func dir_sheet_for(variant: StringName, dir: StringName, action: StringName = &"") -> Texture2D:
	if variant.is_empty() or dir.is_empty():
		return null
	var key := "%s/%s/%s" % [variant, action, dir]
	if _dir_cache.has(key):
		return _dir_cache[key]
	var tex: Texture2D = null
	# ① 动作层（新契约）
	if not action.is_empty():
		var action_path := "%s/%s/%s/%s.png" % [GOBLIN_DIR_ROOT, variant, action, dir]
		if ResourceLoader.exists(action_path):
			tex = load(action_path) as Texture2D
	# ② 旧层回退（既有 80 张）
	if tex == null:
		var legacy_path := "%s/%s/%s.png" % [GOBLIN_DIR_ROOT, variant, dir]
		if ResourceLoader.exists(legacy_path):
			tex = load(legacy_path) as Texture2D
	_dir_cache[key] = tex
	return tex

## 当前帧该用哪个**动作层**目录名（`Design/21 §1.8` 的动作集合）。
##
## 【为什么按状态映射、而不是"敌人自己记得播哪个动作"】
## `enemy_base.gd` 已经有唯一的状态机（`State`）⇒ 动作名从状态**推导**，不新增第二个"当前动作"变量
##（两个变量必然不同步，正是"两套真相"）。
## ⚠ 攻击动作名由 `attack_action_name()` 给出：**法师/祭祀用 `cast`**（`Design/21 §1.5`：
## "`cast` 不是 `attack`，不要塞进 `attack`"）。
func current_dir_action() -> StringName:
	match state:
		State.DEAD:
			return &"dead"
		State.HURT:
			return &"hurt"
		State.ATTACK:
			return attack_action_name()
		_:
			# CHASE / IDLE：**按"这一帧真的在动吗"分**（速度阈值与 `_desired_anim()` 同源精神）
			# ⚠ 强制动作层**优先于**状态映射（Boss 空手期），但**不覆盖 DEAD/HURT** ——
			#   死亡/受击的帧表必须是真的死/受击，手里有没有刀都改变不了这一点。
			if not dir_action_override.is_empty():
				return dir_action_override
			return &"walk" if velocity.length() > 6.0 else &"idle"

## 攻击动作对应的目录名。基类 = `attack`；法师/祭祀覆写成 `cast`。
func attack_action_name() -> StringName:
	return &"attack"

## 【task-23 / `Design/21 §1.5`】攻击/施法动作的**表现窗口 `W`**（秒）——
## 这几帧素材必须**恰好铺满**它（与玩家侧 `speed_scale` **同一套时间基准**，不各算一套）。
##
## 基类 = 0（= 按 `dir_anim_fps` 自然播）；子类按**自己的三段时序**覆写：
##   战士 `startup+active+recovery` = 0.87 · 射手 `startup+recovery` = 0.75 ·
##   法师 `charge_time` = 0.5 · 祭祀 施法前 0.6。
## ⛔ `W` **不是**"把动作加长"：只影响**这几帧播多快**，判定时序一个字都不动（`D-21`/`D-22`）。
func attack_anim_window() -> float:
	return 0.0

## 【`Design/21 §1.5`】攻击动画**播到第几帧就停住**（0-based；`-1` = 自然播完停在末帧）。
## 只有祭祀要覆写：规格要求"之后 **2.4 s 停在引导帧**"（不循环、不回到抬手首帧）。
func attack_anim_hold_frame(_total_frames: int) -> int:
	return -1

## 某动作的生效帧率（帧/秒）：
##   · **攻击/施法** = `帧数 / W`（帧表铺满表现窗口 ⇒ **帧数增删不改时序**）；
##   · 其余（idle/walk/hurt/dead）= `dir_anim_fps`（自然帧率 / 缺值回退）。
func _dir_anim_rate(action: StringName, frames: int) -> float:
	if action == attack_action_name():
		var window := attack_anim_window()
		if window > 0.0 and frames > 0:
			return float(frames) / window
	return maxf(dir_anim_fps, 0.001)

## 帧号纯函数：`idle`/`walk` **循环**；其余**单次**（钳在最后一帧，攻击动作另受
## `attack_anim_hold_frame()` 约束）。
func dir_frame_index_at(action: StringName, elapsed_frames: float, frames: int) -> int:
	if frames <= 0:
		return 0
	var i := int(floorf(maxf(elapsed_frames, 0.0)))
	if action == &"idle" or action == &"walk":
		return i % frames
	var last := frames - 1
	if action == attack_action_name():
		var hold := attack_anim_hold_frame(frames)
		if hold >= 0:
			last = clampi(hold, 0, frames - 1)
	return mini(i, last)

## 【task-19 / `Design/20 §7` + `D-113`④a】这一只**是不是 Boss 型**（决定掉落档）。
## ⚠ **从数据读**（`EnemyTypeData.is_boss(type_of(variant_id))`），**不写死节点名** ——
## 写死 `name == "BossGoblinKing"` 的话，改场景/换 Boss 会**静默**退回普通掉落档。
## ⚠ `variant_id` 为空（开发者木桩等）⇒ `type_of` 为空串 ⇒ `is_boss` 为 false ⇒ 走 `NORMAL`（正确）。
func is_boss_type() -> bool:
	if variant_id.is_empty():
		return false
	return EnemyTypeData.is_boss(EnemyTypeData.type_of(variant_id))

# ================================================================ 精英档位（`D-204`）
## 【`Design/04` 04-001 **D2**】精英 = **强化版杂兵**（每 5 房 1 只，体型 48~64）。
## 本工程的精英**不是新敌型**：同一只哥布林 + 数值倍率（`game.gd` 的 `ELITE_HP_MULT` / `ELITE_DAMAGE_MULT`）
## + **金色染色 + 脚下光环**（唯一不靠数值的身份标识）。
##
## ⚠ **为什么不做运行时缩放**：`D-21`/`D-22` 明令敌人**不缩放**（渐显只动 `modulate.a`），
##   非整数缩放还会破坏像素栅格。`美术规范 §3.0` 的"精英 48~64"是**出图口径**——
##   等美术真的出了精英帧（更大画布）再自然满足，本轮不靠放大冒充。
## ⚠ **体型暂时与杂兵相同**，已记进 `Q18` 的答复备注与 `D-204`。
const ELITE_TINT := Color(1.35, 1.12, 0.55)
var is_elite: bool = false
## 【`D-260`】精英词条下标（0 狂怒 / 1 铁甲 / 2 疾风；-1 = 不是精英）。
## 只记录「是哪一条」，具体倍率由 `game.gd::_apply_elite()` 施加（⛔ 不要把倍率搬进敌人脚本）。
var elite_trait: int = -1
## 常态色：`set_tint(Color.WHITE)`（各攻击脚本的"收招复位"）会落到它而不是纯白。
## ⚠ 若不这么处理，精英的染色会被**每一次挥砍的收招**洗掉（`enemy_melee.gd:92/99` 等都写 `Color.WHITE`）。
var base_tint: Color = Color.WHITE

## 把这只变成精英：染色 + 脚下光环（数值由调用方 `game.gd` 施加，基类不碰血量/伤害）。
func set_elite() -> void:
	if is_elite:
		return
	is_elite = true
	base_tint = ELITE_TINT
	_add_elite_ring()
	set_tint(base_tint)

## 脚下金色光环（`Polygon2D` 圆盘，压在最底层）。孩子节点 ⇒ 死亡/清房自动跟着释放。
func _add_elite_ring() -> void:
	if has_node("EliteRing"):
		return
	var ring := Polygon2D.new()
	ring.name = "EliteRing"
	var pts := PackedVector2Array()
	var r := 26.0
	for i in 20:
		var a := TAU * float(i) / 20.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	ring.polygon = pts
	ring.color = Color(1.0, 0.78, 0.30, 0.30)
	add_child(ring)
	# ⚠ 不能靠 `z_index = -1`：`World`（含地面）z=0 且**先画**，-1 会沉到地板下面（等于看不见）。
	# 同 `z_index` 下"先画的在下" ⇒ 把光环挪到子节点第 0 位，就画在 `Body` / 影子之前。
	move_child(ring, 0)

## 当前应该用的方向名（朝玩家方向的 8 向量化）；未启用方向层时返回空串
func current_direction() -> StringName:
	if variant_id.is_empty():
		return &""
	return direction_name_for(aim_pivot.rotation)

## 【背刺判定（`E61` / `Design/16:159`）】攻击者若站在敌人**背后 216°** 的扇形里 ⇒ 返回 `mult`，否则 1.0。
## 口径：以敌人**正前方**为 0°，背后 60% = 216° ⇒ 半角 108°；
## 判据 = `敌人背向量`（朝向反方向）与 `敌人→攻击者向量` 的夹角 ≤ `BACKSTAB_HALF_ANGLE_DEG`。
## ⚠ 只在**近战命中那一刻**调用（不是独立触发器），且多眼敌人可置 `backstab_vulnerable = false`。
func backstab_multiplier_from(attacker_position: Vector2, mult: float = 2.0) -> float:
	if not backstab_vulnerable:
		return 1.0
	var to_attacker := attacker_position - global_position
	if to_attacker.length_squared() <= 0.0001:
		return 1.0
	var back := Vector2.RIGHT.rotated(aim_pivot.rotation + PI)
	if absf(rad_to_deg(back.angle_to(to_attacker))) <= BACKSTAB_HALF_ANGLE_DEG:
		return mult
	return 1.0

## ================================================================ 弱点（`Design/16:162` / `Design/05:569 608`）
## 命中敌人**头/胸** ⇒ 该发伤害 ×3（"+200%"，与暴击叠乘；`Design/16:27` 的 ×6 上限算式）。
## ⚠ **这里只回答"是/不是"**：倍率由**武器**的 `weakspot_multiplier` 声明（当前只有狙击 = 3.0）。
##   若这里也返回倍率，`Bullet` 会乘两遍 ⇒ ×9。这是本轮踩到的语义陷阱，别改回去。
## ⚠ 2D 俯视没有"真正的头顶"：把**朝向前方**当作正面 ⇒ 弱点圆在敌人前方，
##   从正面打才吃弱点，背后/侧面打不到（顺带满足"背刺 ≠ 弱点"）。
## ⚠ **圆心/半径都按 `Hurtbox.radius` 的比例算**，不写死像素：
##   子弹是在"受击圆 + 子弹圆"相切的位置才判定的（比敌人中心远出 `r + 子弹半径`），
##   写死 12px/7px 的话，半径 14 的敌人从正面打过去**永远够不到弱点圆**（实测：狙击只掉 26 点）。
## ⚠ 多眼敌人（`Design/05:608` ③）：把 `weakspot_enabled` 置 false（或将来换多点表）。
@export var weakspot_enabled: bool = true
## 头：圆心 = 正前方 `1.00 × r`，半径 = `0.60 × r` ⇒ 覆盖 0.40r ~ 1.60r 的正面环带
@export var weakspot_head_ratio: float = 1.00
@export var weakspot_head_radius_ratio: float = 0.60
## 胸：圆心 = 正前方 `0.35 × r`，半径 = `0.55 × r` ⇒ 覆盖 -0.20r ~ 0.90r（贴脸打也算）
@export var weakspot_chest_ratio: float = 0.35
@export var weakspot_chest_radius_ratio: float = 0.55

func _weakspot_radius() -> float:
	# ⚠ `Hurtbox` 自己**没有** radius 属性（它是 Area2D，半径在子节点 `CollisionShape2D.shape` 上）
	#   —— 直接写 `hurtbox.radius` 会 `Invalid access to property 'radius'`（实测踩坑）。
	if hurtbox == null:
		return 14.0
	var cs := hurtbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null:
		return 14.0
	var circle := cs.shape as CircleShape2D
	return circle.radius if circle != null else 14.0

func weakspot_head_center() -> Vector2:
	return global_position + Vector2.RIGHT.rotated(aim_pivot.rotation) * (_weakspot_radius() * weakspot_head_ratio)

func weakspot_chest_center() -> Vector2:
	return global_position + Vector2.RIGHT.rotated(aim_pivot.rotation) * (_weakspot_radius() * weakspot_chest_ratio)

## 命中点 `world_pos` 是否落在**头/胸**的弱点圆里（⛔ 不返回倍率，见上方说明）。
func weakspot_hit(world_pos: Vector2) -> bool:
	if not weakspot_enabled:
		return false
	var r := _weakspot_radius()
	if world_pos.distance_to(weakspot_head_center()) <= r * weakspot_head_radius_ratio:
		return true
	if world_pos.distance_to(weakspot_chest_center()) <= r * weakspot_chest_radius_ratio:
		return true
	return false

## 每帧刷新方向层（在 `_update_visual()` 末尾调用）。
## 【为什么不影响判定】只改 `_dir_sprite` 的**贴图/帧**，`aim_pivot.rotation`（朝向真相）与
## 所有碰撞/攻击逻辑**一个字节都不动**（验收⑥）。
func _update_dir_layer() -> void:
	if variant_id.is_empty():
		if _dir_sprite != null:
			_dir_sprite.visible = false
		# 【task-45】**切层纪律**：方向层不可用 ⇒ **`Body` 必须回来**（与下面"缺图"分支同一条）。
		# 原来这条分支不碰 `body.visible` ⇒ 从一个有方向表的 variant 切到空 variant 时
		# **两套视觉都不可见（敌人整个消失）**；抬升也会跟着没有可见落点。
		# ⚠ 出生时 `body.visible` 本来就是场景默认 `true` ⇒ 这条只影响"切层"路径，不改既有出生表现。
		if body != null:
			body.visible = true
		return
	if _dir_sprite == null:
		_dir_sprite = Sprite2D.new()
		_dir_sprite.name = "DirSprite"
		var vis := get_node_or_null("Visual")
		if vis == null:
			return
		vis.add_child(_dir_sprite)
		_dir_sprite.centered = true
		# ⚠⚠【task-45 **产品 bug 修复** · 教训：**`z` 有值 ≠ 画面可见**】
		# 本节点是**运行时新建**的 ⇒ 原来**从未登记**进 `visual_height` 的抬升列表；
		# 而下面（以及缺素材那条分支之外）会把 **`body.visible = false`** ⇒ 上抛/入场弧
		# 被画在**隐藏的 `Body`** 上：`z` 一路到 49.5/69.0，画面里敌人却**始终贴地**
		#（只有影子在缩）⇒ `task-42`「不同攻击不同上抛」+「敌人从黑暗中跳进来」**在真实外观上看不见**。
		# ⇒ 建好就登记（幂等）。`Visual/Body` 走组件自己的 `_body` 通路、**一直在抬**，
		#   两层互斥显示 ⇒ **谁可见都对**，不需要"切换抬升目标"。
		if visual_height != null:
			visual_height.register_visual_node(_dir_sprite)
	var dir := current_direction()
	var action := current_dir_action()
	var sheet := dir_sheet_for(variant_id, dir, action)
	if sheet == null:
		# 素材没到（**动作层和旧层都没有**）⇒ **不显示方向层**，让原来的 body 动画继续画（不会变成空白）。
		# ⚠ **必须清掉旧贴图**：只 `visible = false` 的话，`_dir_sprite.texture` 会留着**上一只敌人**的图
		#（实测：Boss 的素材没到 ⇒ 它读出了 `shaman_deep/north.png`）—— 与玩家侧 task-33 同一个坑。
		_dir_sprite.visible = false
		_dir_sprite.texture = null
		if body != null:
			body.visible = true
		return
	if _dir_sprite.texture != sheet:
		_dir_sprite.texture = sheet
		# 帧数**按图宽算**（多帧扩展位：`hframes` 自动跟上）
		_dir_sprite.hframes = maxi(1, int(sheet.get_width() / maxi(dir_frame_w, 1)))
		_dir_sprite.frame = 0
	# ⚠ **换动作/换方向时帧号必须回到 0**：不清的话从"walk 第 3 帧"切到"attack"会直接停在
	#   attack 的第 3 帧 ⇒ **抬手被跳过**（看起来就是"没有抬手"——正是本任务要修的那个症状）。
	var sheet_key := "%s|%s|%s" % [variant_id, action, dir]
	if _dir_sheet_key != sheet_key:
		_dir_sheet_key = sheet_key
		_dir_anim_t = 0.0
		_dir_sprite.frame = 0
	# 【task-23 / `Design/21 §1.5`】**逐帧推进**（改前只在这里写 frame=0、之后永不推进 ⇒
	# 6 帧 `attack`/`cast` 永远停在抬手首帧 = 用户投诉的"敌人攻击没有抬手动画"）。
	# 时间基准 = `帧数 / W`（攻击/施法）或 `dir_anim_fps`（其余）—— 与玩家侧 `speed_scale` 同源。
	var frames := maxi(_dir_sprite.hframes, 1)
	_dir_anim_t += _visual_delta * _dir_anim_rate(action, frames)
	_dir_sprite.frame = dir_frame_index_at(action, _dir_anim_t, frames)
	_dir_sprite.visible = true
	if body != null:
		body.visible = false          # 与玩家同一条纪律：**两套视觉互斥**


# ================================================================ 受击 / 死亡
## 【`Design/12-重建后工程基线.md:239`】被打掉血 ⇒ 冒一个浮动伤害数字。
## 与 `_on_damaged` **并列订阅**同一个信号（不去改它的逻辑）；位置抬到身体上方，
## 免得多只怪叠在一起时数字糊在脚下看不清。
func _on_damage_number(amount: int, _source_position: Vector2, is_crit: bool,
		_knockback_power: float = 1.0) -> void:
	DamageNumber.spawn(Fx.find_container(self), global_position + Vector2(0, -18), amount, is_crit,
		DamageNumber.COLOR_CRIT if is_crit else DamageNumber.COLOR_NORMAL)

func _on_damaged(_amount: int, source_position: Vector2, is_crit: bool,
		knockback_power: float = 1.0) -> void:
	if state == State.DEAD:
		return

	# 挨打就一定警觉：记下挨打的位置。哪怕完全看不见玩家，
	# 受击硬直结束后也会朝这个方向搜过去，而不是原地站着不动。
	_alert_position = source_position

	var away := global_position - source_position
	if away.length() < 1.0:
		away = Vector2.RIGHT

	# 【P-01】平面分量与高度分量**同源**：都乘同一个 `knockback_power`
	# （来自攻击方 `Hitbox` / `Bullet` ← `WeaponData`）。
	# 分开用两套系数的话，会出现"推得很远却没抛起来"这种不自洽的手感。
	var power := maxf(knockback_power, 0.0)
	# 【D-170】霸体：照旧闪白、照旧掉血，但⛔ 不进 `HURT`、⛔ 不吃平面击退、⛔ 不打断当前行动。
	# ⚠ **视觉上抛仍然保留**（`Design/04:126`：Boss 靠 per-instance `launch_v0 = 200` 降档表现"更沉"）
	#   —— 高度轴**只影响渲染、不参与判定**，所以抛起来不等于被打断。
	if super_armor:
		_flash((Palette.HIT_GOLD if is_crit else Palette.HIT_WHITE) * flash_boost)
		_apply_knockback_height(power)
		return

	velocity = away.normalized() * knockback_velocity * power
	_apply_knockback_height(power)

	state = State.HURT
	_timer = hurt_time
	_flash((Palette.HIT_GOLD if is_crit else Palette.HIT_WHITE) * flash_boost)

## 视觉高度上抛。**只影响渲染**，不参与任何判定。
## 没挂 `VisualHeight` 时静默跳过 —— 高度轴是可选的
## （将来某些实体如可破坏物不需要它）。
func _apply_knockback_height(power: float) -> void:
	if visual_height == null or power <= 0.0:
		return
	visual_height.launch(visual_height.launch_v0 * power)

## 落地回调。`height_from` = 本次滞空达到的**最高点**。
##
## ⚠ **本版只做可见反馈；落地伤害刻意留空不实现**（`DECISIONS.md` D-22 用户裁决）。
## 将来接落地伤害就写在这个函数里，用 `height_from` 换算。
func _on_landed(height_from: float) -> void:
	_spawn_landing_fx(height_from)
	# 【落地伤害 —— 刻意留空，不要填】

## 落地扬尘。太矮的落地不扬尘，否则小击退会一直刷特效。
func _spawn_landing_fx(height_from: float) -> void:
	if height_from < min_landing_fx_height:
		return
	Fx.spawn(Fx.find_container(self), FX_DUST, &"puff", global_position)

func _on_died() -> void:
	# 【task-28】入场中途死（测试直接 `take_damage`、或将来别的直接伤害）⇒ 先收掉入场状态，
	# 否则会留着 `entry_active = true` 与半透明的残影。
	_abort_entry()
	state = State.DEAD
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	hurtbox.set_deferred("monitorable", false)
	# P-01：死亡瞬间把高度归零，否则尸体会停在半空
	if visual_height != null:
		visual_height.reset_height()
	# 【task-23 / `Design/18 §2` #4】敌人死亡音（`enemy_die`）。⚠ 同帧多只死只响一次（`Sfx` 节流）。
	Sfx.play(&"enemy_die")
	died.emit()
	_play_death()

func _play_death() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(visual, "scale", Vector2(1.5, 0.25), 0.18)
	tween.tween_property(visual, "modulate:a", 0.0, 0.26)
	await tween.finished
	queue_free()

# ================================================================ 视觉
## 动画完全由状态机驱动。**攻击前摇就是 `attack` 动画本身** ——
## 素材已经画好了出招动作，不需要再额外染色预警（那是没有美术时的替代方案）。
func _update_visual() -> void:
	if body == null:
		return
	var want: StringName
	match state:
		State.IDLE:
			want = &"idle"
		State.PATROL, State.CHASE, State.ALERT:
			want = &"walk"
		State.ATTACK:
			want = &"attack"
		State.HURT:
			want = &"hurt"
		State.DEAD:
			want = &"dead"
		_:
			want = &"idle"
	if body.animation != want:
		body.play(want)
	# 【task-42 / G1】8 方向层（有素材就盖住 body；没有就什么都不做）
	_update_dir_layer()

## 当前需要一起染色 / 闪白 / 复位的**敌人视觉节点**：`Visual/Body` + 8 方向层 `DirSprite`。
##
## 【task-89 · 为什么必须有这个取法】`_update_dir_layer()` 在有方向表时会把 `Body` 藏起来
##（`:883-884 body.visible = false`），真正画在屏幕上的是运行时新建的 `_dir_sprite`
## ⇒ 只写 `body.modulate` 时**画面上一点变化都看不到**：二阶段狂暴变红（`enemy_boss.gd:472`）、
## 受击白闪（`:910 _flash()`）、预警/强调染色（`enemy_melee` / `enemy_ranged` / `enemy_mage` /
## `enemy_shaman` 的 `set_tint`）**全部失效**。这是 `task-45` 同一个坑的另一半
##（那次只修了"方向层没登记进 `visual_height` 的抬升列表"）。玩家侧早就这么做了：
## `scripts/actors/player.gd:1633-1645`（`task-32`，注释里写着"只闪 `Body` 时 8 方向图开启就看不到受击反馈"）。
##
## ⚠ 判空 + `is_instance_valid`：方向层是**延迟新建**的（取到方向表之前一直是 `null`），
## 死亡/换房时也可能已被释放 ⇒ 取法本身**不报错**，拿不到就少染一层。
## ⚠ 隐藏的 `Body` 也留在集合里：既有断言读的就是 `body.modulate`
##（`tests/groups/g13_boss.gd:1032/1041/1058`），它必须照旧被染 ——
## 本修复是"**再加**方向层"，⛔ 不是"改用方向层"。
func _art_nodes() -> Array[CanvasItem]:
	var out: Array[CanvasItem] = []
	if body != null and is_instance_valid(body):
		out.append(body)
	if _dir_sprite != null and is_instance_valid(_dir_sprite):
		out.append(_dir_sprite)
	return out

## 给身上**每一层可见视觉**染色（乘法语义，>1 是提亮）。
## 预警/强调用这个，受击白闪用 _flash()。为什么是"每一层"见 `_art_nodes()`（`task-89`）。
func set_tint(c: Color) -> void:
	# 【`D-204`】`Color.WHITE` 语义 = "回到常态色"：精英的常态色是 `base_tint`（金色），不是纯白。
	# 这样各攻击脚本收招时写的 `set_tint(Color.WHITE)` **一个字都不用改**，精英染色也不会被洗掉。
	var want := base_tint if c == Color.WHITE else c
	for node in _art_nodes():
		node.modulate = want

## 受击白闪：染**每一层**，再让**每一层**各自回到白色（0.18s）。
## ⛔ 不能只还原 `body`：方向层可见时会**永远停在染色态**
##（下一次 `set_tint()` 到来之前一直在闪），这正是 `task-89` 要修的画面缺陷。
func _flash(color: Color) -> void:
	var nodes := _art_nodes()
	if nodes.is_empty():
		return
	for node in nodes:
		node.modulate = color
	var tween := create_tween()
	for node in nodes:
		# 【`D-204`】闪白结束回到**常态色**（精英 = 金色），⛔ 不是无条件纯白
		tween.parallel().tween_property(node, "modulate", base_tint, 0.18)
