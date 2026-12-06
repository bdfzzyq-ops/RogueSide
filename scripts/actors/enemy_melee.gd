class_name EnemyMelee
extends EnemyBase

## ============================================================================
## 近战冲锋兵
## ============================================================================
##
## 【行为】追向玩家，进入距离后有一个**明显的前摇**（变橙色预警），
## 然后向前突刺一次，打中后收招、冷却，再继续追。
##
## 【为什么前摇必须长】这是敌人"能不能被躲开"的唯一保证。
## 玩家要有时间做决定（后撤 / 位移 / 反打）。前摇低于 0.25 秒，
## 战斗会从"读招"退化成"比谁手快"。
##
## 【子类需要覆写的只有两个函数】_can_attack 和 _tick_attack。

@export_group("近战攻击")
@export var attack_startup: float = 0.35
@export var attack_active: float = 0.12
@export var attack_recovery: float = 0.4
@export var attack_cooldown: float = 0.5
## 【task-42 / `Design/26 §2.2-C`】**战士挥砍打在玩家身上的上抛/击退力度 = 0.77**
##（峰值 `50 × 0.77² = 29.6px`，中档；贴身近战**比远程推得远** = "被砍飞"的手感）。
## ⚠ 落点选在这里而不是 `enemy_melee.tscn`：`scenes/**` 不在本任务写作用域，且 `_ready()` 写一次
##   就能覆盖场景默认值（`AttackHitbox` 的 `knockback_power` 场景默认是 1.0）。
## ⚠ Boss 复用同一外壳 ⇒ 也用 0.77（`Design/26 §2.2-D`）；Boss 的**高度**降档走 `visual_height.launch_v0`。
@export var attack_knockback_power: float = 0.77
## 突刺速度。被打中或被躲开后会有很长的硬直，这就是玩家的输出窗口。
@export var lunge_speed: float = 225.0
@export var telegraph_color: Color = Palette.HIT_ORANGE

@onready var attack_hitbox: Hitbox = $AimPivot/AttackHitbox

var _active: bool = false

func _ready() -> void:
	super._ready()          # 必须调用：血量/感知/分组都在基类 _ready 里初始化
	# 【C33】爪是纯视觉：被击退上抛时跟着抬起来。
	# ⚠ 同一 pivot 下的 `AttackHitbox` 不登记 —— 攻击判定留在 2D 平面。
	var lifts: Array[NodePath] = [NodePath("AimPivot/Claw")]
	register_visual_lifts(lifts)
	# 【task-42 / `Design/26 §2.2-C`】逐攻击上抛力度落到判定框上（场景默认是 1.0）
	attack_hitbox.knockback_power = attack_knockback_power
	# 【task-62 / `Design/01-006` 待定项④】敌人的挥砍**显式声明 `MELEE`**（原来没标注 ⇒ 受击方读不到类型）。
	# ⚠ 写在这里而不是场景里：场景默认值仍然是"未声明"（`-1`），保证"忘了标注"不会被误当成近战。
	attack_hitbox.damage_kind = DamageKind.Kind.MELEE
	# 【`D-190` 哥布林套装】这一刀**是谁砍的族属**（基类 `family`，第 1 关 = `goblin`）：
	# 玩家穿了「受哥布林伤害 −5%」时，受击框按这个键查抗性（空串 = 不吃族属抗性）。
	# ⚠ Boss 复用本外壳（`enemy_boss.gd` 也走这里）⇒ 冲撞判定框自动一起覆盖。
	attack_hitbox.from_family = damage_family()
	attack_hitbox.deactivate()

func _can_attack(distance: float) -> bool:
	return distance <= attack_range and _cooldown <= 0.0

## 【task-23 / `Design/21 §1.5`】战士 `attack` 的表现窗口 = **三段总时长 0.87 s**（2/1/3 分段）：
## 6 帧素材铺满它 ⇒ 抬手 2 帧 ≈ 0.29 s、出招 ≈ 0.145 s、收招 ≈ 0.435 s。
## ⚠ **不是"把动作加长"**：判定时序仍只由 `attack_startup/active/recovery` 决定（`D-21`/`D-22`）。
func attack_anim_window() -> float:
	return attack_startup + attack_active + attack_recovery

func _enter_attack() -> void:
	super._enter_attack()
	_active = false
	attack_hitbox.deactivate()
	# 【task-23 / `Design/18 §7.2-5】敌人抬手音（`enemy_windup`）—— 见 `enemy_ranged.gd` 同名注释。
	Sfx.play(&"enemy_windup")

func _tick_attack(delta: float) -> void:
	_timer += delta
	var active_end := attack_startup + attack_active

	if _timer < attack_startup:
		# 前摇：`attack` 动画本身就是出招动作（见 enemy_base._update_visual），
		# 这里再加一层染色提亮，把"要打了"的信号拉满
		set_tint(telegraph_color * 2.0)
		velocity = velocity.move_toward(Vector2.ZERO, friction * 2.0 * delta)

	elif _timer < active_end:
		# 判定帧：向前突刺
		if not _active:
			_active = true
			attack_hitbox.activate()
		set_tint(Palette.HIT_WHITE * 2.6)
		velocity = Vector2.RIGHT.rotated(aim_pivot.rotation) * lunge_speed

	else:
		# 后摇：收招，这是玩家的输出窗口
		if _active:
			_active = false
			attack_hitbox.deactivate()
		set_tint(Color.WHITE)
		velocity = velocity.move_toward(Vector2.ZERO, friction * 1.5 * delta)

	if _timer >= active_end + attack_recovery:
		if _active:
			_active = false
			attack_hitbox.deactivate()
		set_tint(Color.WHITE)
		# 【`D-312`】被减速时出手也更慢
		_cooldown = attack_cooldown / maxf(0.1, speed_scale())
		_enter_chase()
