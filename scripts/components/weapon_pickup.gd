class_name WeaponPickup
extends Node2D

## ============================================================================
## 地面武器（C26 · 开发者模式的"地上摆满武器" / B4 拾取高亮）
## ============================================================================
##
## 【需求原文】「开发者模式应该是一个大房间，里边地上放着所有的武器可以 F 键捡起来。」
## +（task-11）「靠近地上武器要高亮 + 显示'可拾取'字样」。
##
## 【为什么不是"直接把武器塞进槽里"】那样测不出**拾取**这件事本身：
## 走位、靠近、按 F、看提示 —— 这一串才是要测的"手感入口"。
## 所以武器是**场景里的实体对象**，`interact`(F) 是唯一的消费方式。
##
## 【拾取判定】按下 F 时由 `game.gd` 在**所有地面武器**里找最近的一个，
## 距离必须 ≤ `pickup_radius`。判定范围就画在地上（那个淡淡的圈），
## 玩家不用猜"站多近才能捡"—— 与 `INTERFACE.md §1` 的"信息必须可见"同一意图。
## **本组件的高亮判定用的是同一个 `pickup_radius`**（不另加一套半径，见 §7.9.4-1）。
##
## 【素材（task-11 起）】武器标记不再是程序画的色块，而是美术的
## `assets/sprites/icon_weapon_<id>.png`（**16×16、锚点 = 画布中心、按 `WeaponData.id` 取图**，
## `《美术规范》§7.8.1`）。找不到图标时**回退**程序色块（老行为），不会画出一片空白。
##
## 【两态（`《美术规范》§7.9`）】**只有 idle / active 两个状态**，不要发明第三态：
##   idle（玩家在 `pickup_radius` 外）= 现状逐像素不变；
##   active（玩家在 `pickup_radius` 内）= 底色 `#59B8FF`、内描边 `#4A5474`、范围圈 0.22→0.45、
##   外环 `#EAF6FF` **脉冲**、底座上方多一行"可拾取"。
##   ⚠ 武器标记与武器名**两态都不换色**（避免"高亮的是标记不是底座"的误读）。

## 全部分组名。`game.gd` 靠它找地面武器，测试也读它。
const GROUP := "weapon_pickups"

## 【§7.9.2】外环脉冲频率（Hz）。**硬上限 < 3 Hz**（无障碍 / 光敏风险），规范定 1.5。
const PULSE_HZ: float = 1.5
## 外环之外的整体尺寸：底座 18×18（−9..9）⇒ 外环画在 **20×20**（−10..10），即方块外侧 1px。
const BASE_HALF := 9.0
const RING_HALF := 10.0

## 【§7.9.1 的两态配色】**全部取自 `palette.gd`，不新增颜色**；抽成常量是为了能被测试直接钉住
##（"底色必须恰好是 #59B8FF" 这种事，写在 `_draw` 里就没法断言了）。
const IDLE_BASE := Palette.TERRAIN_MID        # #2A3145（现状，不变）
const IDLE_BORDER := Palette.OUTLINE          # #0B0E17（现状，不变）
const ACTIVE_BASE := Palette.PLAYER_MID       # #59B8FF
const ACTIVE_BORDER := Palette.TERRAIN_LIGHT  # #4A5474
const ACTIVE_RING := Palette.PLAYER_HILIGHT   # #EAF6FF
const IDLE_RANGE_ALPHA := 0.22                # 范围圈（现状，不变）
const ACTIVE_RANGE_ALPHA := 0.45              # 同一色，只提亮
## 【§7.9.3】文字基线：hint 在上、武器名在下 ⇒ 垂直净空 40px，永不重叠。
const TEXT_HINT_Y := -16.0
const TEXT_NAME_Y := 24.0
## 【task-35】落地反馈时长（秒）—— 底座提亮一档，肉眼能看出"落地了"
const LAND_FX_TIME: float = 0.16

## 武器 id。允许在检查器里填 id 让它自己建数据（见 `_ready`）。
@export var weapon_id: String = ""
## 离玩家多近才能捡。**画出来的圈就是这个值**，判定与视觉同源。
@export var pickup_radius: float = 26.0

## 拾取后要装备的武器数据。由 `game.gd` 在生成时赋值。
var weapon: WeaponData = null
## 【§7.9】玩家是否在 `pickup_radius` 内。只有两态，这个变量**就是**那个状态。
var active: bool = false

## 图标缓存（静态：一局里最多 4 张图，不用每个实例各 load 一次）
static var _icon_cache: Dictionary = {}

func _ready() -> void:
	add_to_group(GROUP)
	if weapon == null and not weapon_id.is_empty():
		weapon = WeaponLibrary.create(weapon_id)
	active = _player_in_range()
	set_process(true)
	queue_redraw()

## 【task-35 / T1-rev4】地面物的**上抛表现**（用户：「丢弃时物品不应该突然出现在地上，而是以抛物线
## 向上丢出再落地」）。
##
## 【为什么用"挂一个 `VisualHeight` 子节点 + 绘制时整体上移"】
## ① 上抛/落地的时间积分与"归零那一帧发 `landed`"这套机制**已经存在**（`visual_height.gd`，
##    玩家被击退用的同一套），重写一份必然走偏；
## ② ⚠ **不能挪节点自己的 `position`**：地面位置必须**飞行期间一动不动**
##    （判定/拾取半径按地面坐标走，`D-21`/`D-22`：视觉扩展只影响渲染）⇒
##    所以把 `-z_visual` 做成**绘制变换的 y 偏移**，节点坐标全程不变。
##
## ⚠ **本把/本件"未实现"的机制**：抛物线**只有垂直分量**（水平落点仍由丢出时的地面坐标决定）；
## 落地反馈见 `_on_toss_landed()`。
const TOSS_V0: float = 260.0

## 上抛器（**被丢出时才创建**；平时为 null，不产生任何每帧开销）
var _height: VisualHeight = null
## 落地后的短暂"尘土"高亮（秒）；`> 0` 时底座画亮一档
var _land_fx: float = 0.0

func setup(w: WeaponData, radius: float = 26.0) -> void:
	weapon = w
	weapon_id = w.id if w != null else ""
	pickup_radius = radius
	queue_redraw()

## 【task-35】把这一件**抛出去**（只做表现）。
## 挂 `VisualHeight` → `launch(v0)` → 在 `_draw()` 里整体上移 `-z_visual`；落地给一次反馈。
func toss(v0: float = TOSS_V0) -> void:
	if _height == null:
		_height = VisualHeight.new()
		_height.name = "TossHeight"
		add_child(_height)                       # `_ready()` 里它会 `set_process(false)`
		_height.landed.connect(_on_toss_landed)
	_height.launch(v0)
	set_process(true)
	queue_redraw()

## 落地那一帧：给一次**轻弹跳式的高亮**（不引入新素材/新音效，纯渲染）。
## 上抛器自己会把 `z_visual` 归零，这里只负责"啪一下"的反馈。
func _on_toss_landed(_h: float) -> void:
	_land_fx = LAND_FX_TIME
	queue_redraw()

## 绘制用的 y 偏移 = **离地高度**（负值 = 往上）——只在 `_draw()` 里用，不碰节点坐标
func draw_lift() -> float:
	return -(_height.z_visual if _height != null else 0.0)

func display_name() -> String:
	# 【`D-255`】地上必须看得见品质（掉落 普通/精良）；普通（0）不加后缀。
	return WeaponLibrary.display_full(weapon) if weapon != null else weapon_id

## 本拾取物对应的武器 id（`weapon` 优先，其次 `weapon_id`）
func item_id() -> String:
	if weapon != null:
		return weapon.id
	return weapon_id

# ---------------------------------------------------------------- 图标（§7.8.1）

## 按 **`WeaponData.id`** 取 16×16 图标（**不按槽位序号**）。
## 文件不存在时返回 null，`_draw()` 会回退成程序色块（不会画成空白）。
static func icon_for(id: String) -> Texture2D:
	if id.is_empty():
		return null
	if _icon_cache.has(id):
		return _icon_cache[id] as Texture2D
	var path := "res://assets/sprites/icon_weapon_%s.png" % id
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_icon_cache[id] = tex
	return tex

# ---------------------------------------------------------------- 两态判定（§7.9.1）

## 【判定边界】`distance(player, pickup) ≤ pickup_radius` —— 与 `game.gd::try_pickup()`
## 的判定**同一个数、同一个比较符**（`≤` 而不是 `<`），否则会出现"圈亮着却捡不到"。
func _player_in_range() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return false
	return global_position.distance_to(p.global_position) <= pickup_radius

## 每帧刷新两态。**只在 active 态连续重画**（脉冲需要），idle 态一次都不重画。
func _process(delta: float) -> void:
	var now := _player_in_range()
	if now != active:
		active = now
		queue_redraw()
	elif active:
		queue_redraw()
	# 【task-35】抛物线在飞 / 落地反馈未结束 ⇒ 必须继续重绘
	if _height != null and (_height.z_visual > 0.0 or _land_fx > 0.0):
		queue_redraw()
	if _land_fx > 0.0:
		_land_fx = maxf(0.0, _land_fx - delta)

# ---------------------------------------------------------------- 脉冲（§7.9.2）

## 外环 alpha 曲线：`0.30 + 0.70 × (0.5 + 0.5 × sin(TAU × 1.5 × t))` ⇒ 在 **0.30 ~ 1.00** 之间循环。
##
## 【为什么用 `Time.get_ticks_msec()` 而不是每个实例自己累加】规范要求**所有拾取物的相位相同**
##（同屏多个不同步的闪会显得脏）。用全局时钟推导即天然同相；实例各自累加会因为生成时刻不同而错开。
static func pulse_alpha(t: float) -> float:
	return 0.30 + 0.70 * (0.5 + 0.5 * sin(TAU * PULSE_HZ * t))

static func pulse_time() -> float:
	return float(Time.get_ticks_msec()) / 1000.0

# ---------------------------------------------------------------- 绘制

## 画：范围圈 + （active 才有）外脉冲环 + 底座 + 内描边 + 图标 + 名字 +（active 才有）"可拾取"。
## 全部走 `draw_*`（矢量绘制）：这样"画出来的范围"和"判定用的 `pickup_radius`"是**同一个数**，
## 而且脉冲改的是 `Color.a`，**不涉及 PNG 像素**（与 §二"半透明只允许用于特效"不冲突，见 §7.9.2 注）。
func _draw() -> void:
	# 【task-35】抛物线：**整体上移**（`draw_set_transform` 只影响后续绘制，不动节点坐标）
	draw_set_transform(Vector2(0.0, draw_lift()), 0.0, Vector2.ONE)
	# ① 【`D-323`】范围圈**不再画**（用户 2026-10-25：取消拾取范围的提示圈）。
	# `pickup_radius` 仍是判定半径，只是不再把它画成圈。

	# ② 外脉冲环：**只在 active 态画**，且**只有它闪**（底座/描边/标记/名字都不闪）
	if active:
		var a := pulse_alpha(pulse_time())
		draw_rect(Rect2(Vector2(-RING_HALF, -RING_HALF), Vector2(RING_HALF * 2.0, RING_HALF * 2.0)),
			Color(ACTIVE_RING.r, ACTIVE_RING.g, ACTIVE_RING.b, a), false, 1.0)

	# ③ 底座 + 内描边（贴着方块）
	var base := Rect2(Vector2(-BASE_HALF, -BASE_HALF), Vector2(BASE_HALF * 2.0, BASE_HALF * 2.0))
	# 【task-35】落地反馈：底座短促提亮一档（`_land_fx` 归零后自动恢复）
	var base_col := ACTIVE_BASE if active else IDLE_BASE
	if _land_fx > 0.0:
		base_col = ACTIVE_RING if not active else Palette.PLAYER_HILIGHT
	draw_rect(base, base_col)
	draw_rect(base, ACTIVE_BORDER if active else IDLE_BORDER, false, 1.0)

	# ④ 武器标记：优先用美术的 16×16 图标（画在底座中央，两侧各 1px 余量）
	var icon := icon_for(item_id())
	if icon != null:
		draw_texture(icon, Vector2(-8.0, -8.0))
	else:
		_draw_fallback_mark()

	# ⑤ 文字：active 时"可拾取"在上（基线 −16），武器名一直在下（基线 +24）
	#    ⇒ 12px 字高 + 40px 垂直净空，**两者永不重叠**
	if active:
		draw_string(UiKit.font(), Vector2(-40.0, TEXT_HINT_Y), "可拾取",
			HORIZONTAL_ALIGNMENT_CENTER, 80.0, UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	# `draw_string` 的 pos 是**基线**，所以往下留 24px
	draw_string(UiKit.font(), Vector2(-40.0, TEXT_NAME_Y), display_name(),
		HORIZONTAL_ALIGNMENT_CENTER, 80.0, UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)

## 图标缺失时的兜底：程序绘制的枪身/斜刃（**老行为**，颜色用 `weapon.color`）。
## 有图标时这段不执行 —— 保留它是为了"美术少交一张图也不会看出空白"。
func _draw_fallback_mark() -> void:
	var color := weapon.color if weapon != null else Palette.PLAYER_MID
	if weapon != null and weapon.is_melee():
		draw_line(Vector2(-6.0, 6.0), Vector2(6.0, -6.0), color, 2.0)
	else:
		draw_rect(Rect2(Vector2(-7.0, -2.0), Vector2(14.0, 4.0)), color)
