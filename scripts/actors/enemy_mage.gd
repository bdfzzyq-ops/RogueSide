class_name EnemyMage
extends EnemyBase

## ============================================================================
## 哥布林法师（`Design/14 §8` · `task-47`）
## ============================================================================
##
## 【行为】**站桩**蓄力（预警线实时跟瞄）→ **释放持续光束**（锁定方向、2.0 s、每 1.0 s 一跳 2 点）
## → CD 3.0 s。与射手的关键区别：射手"打一轮子弹"，法师"蓄力后锁死方向射一条不可消的光束"。
##
## 【为什么必须站桩】`Design/14 §4.4`：法师是**站桩**蓄力 → 释放。
## 站桩 + 可预警 = 给玩家"优先击杀判据"；否则不可消 + 可移动就变成无法处理的威胁。
##
## 【数值全部照 §8.2，一个都不自己拍】射程 300（同射手）· 预警 0.5 · 视觉/预警宽 12 ·
## 判定宽 10 · 持续 2.0 · 每跳 2 点 @1.0 s（DPS 2.0）· CD 3.0。
##
## 【可打断 vs 不可打断（`Design/14 §8.1`）】
##   · **蓄力期受击 ⇒ 打断**（进 CD，`_cd_left = 3.0` 起算）—— 否则"不可消 + 不可断"显得无解；
##   · **释放期受击 ⇒ 不打断**（光束画完 2.0 s），只有**死亡**终止。
## ⚠ **不要**把 `_interrupt()` 挂到释放期 —— 那会让"站桩"变成"被打一下就白给"。

## 射程（px）＝ **300**，与 `enemy_ranged.gd::fire_range` 同值（同一个"中远距离"口径，不新造数）
@export var fire_range: float = 300.0
## 蓄力（预警）时长（s）＝ **0.5**（§4.1 给 0.4~0.6，取中点）
@export var charge_time: float = 0.5
## 每跳伤害（int，`take_damage()` 只收 int）＝ **2** ⇒ DPS = 2.0（跳间隔固定 1.0 s）
@export var beam_tick_damage: int = 2
## **判定宽**（px）＝ **10** < 视觉 12（`D-28`：敌方**攻击框**仍是"判定 ≤ 视觉"）
@export var beam_judge_width: float = 10.0
## 预警线宽（px）＝ **12**（= 光束视觉宽，§4.1「光束宽度与预警线宽度一致」）
@export var telegraph_width: float = 12.0
## 光束持续时间（s）＝ **2.0**
@export var beam_duration: float = 2.0
## 【task-42 / `Design/26 §2.2-C`】**光束每跳打在玩家身上的上抛/击退力度 = 0.59**
##（峰值 `50 × 0.59² = 17.4px`，轻档；介于箭矢 0.57 与战士挥砍 0.77 之间）。
@export var beam_knockback_power: float = 0.59
## CD（s）＝ **3.0**，**从释放结束起算**（周期 ≈ 3.0 + 0.5 + 2.0 = 5.5 s）
@export var attack_cooldown: float = 3.0
## 【`D-278`】光束头部飞行速度（px/s）＝ **900** ⇒ 300px 射程要约 0.33s 才长到头。
## 用户 2026-10-24：「给法师的激光弹道加上飞行速度，现在只要出手就无法躲避了」。
## ⚠ 预警线（0.5s）仍然照旧先亮，这条只是给"出招后"再留一段能横移的反应时间。
@export var beam_travel_speed: float = 900.0
## 出膛点前移（px）：光束起点在法师**身前**（也因此打不到自己）
@export var muzzle_offset: float = 21.0
## 【task-7 迁移提醒】`cast` 帧在素材侧属**新增**需求（`Design/14 §3`：祭祀/法师另有 `cast`）。
## 现阶段素材可能还没有 ⇒ 缺帧时**回退 `attack`**（`_play_cast_anim()` 先查再播，不硬报错）。
@export var cast_anim: StringName = &"cast"

@onready var telegraph: Line2D = $Telegraph

var _beam: LaserBeam = null
var _locked_direction: Vector2 = Vector2.RIGHT

func _ready() -> void:
	super._ready()
	# 【C33】炮管/法杖是纯视觉：被击退上抛时跟着抬起来。判定/出膛点仍按**平面**算。
	register_visual_lifts([NodePath("AimPivot/Barrel")])
	if telegraph != null:
		telegraph.visible = false
		telegraph.width = telegraph_width

# ================================================================ 攻击
## 【`Design/21 §1.5`】法师的动作目录是 **`cast`**（不是 `attack`）——
## 规格原话："`cast` 不是 `attack`，不要塞进 `attack`（否则将来两族动作会分不开）"。
func attack_action_name() -> StringName:
	return &"cast"

func _can_attack(distance: float) -> bool:
	return distance <= fire_range and _cooldown <= 0.0 and has_line_of_sight()

## 【task-23 / `Design/21 §1.5`】法师 `cast` 的表现窗口 = **`charge_time` = 0.5 s**（5/1/0 分段）：
## 6 帧铺满它 ⇒ 抬手 5 帧 ≈ 0.417 s、出招 1 帧 ≈ 0.083 s。
## ⚠ **光束 2.0 s 不做动画**（`LaserBeam` 是独立绘制）⇒ 光束期间 `cast` 单次钳在末帧。
func attack_anim_window() -> float:
	return charge_time

## 起手 = 进入 `CHARGE`：站桩 + 亮预警线（**实时跟瞄**，见 `_tick_attack` 的早返回）
func _enter_attack() -> void:
	super._enter_attack()
	velocity = Vector2.ZERO
	# 【task-23 / `Design/18 §7.2-5】敌人蓄力音（`enemy_windup`）—— 法师的 0.5 s 蓄力是最长的前摇，
	# 听觉提示在**这一帧**就响（早于视觉）。
	Sfx.play(&"enemy_windup")
	_locked_direction = (_player.global_position - global_position).normalized() if _player != null \
		else Vector2.RIGHT
	if telegraph != null:
		telegraph.visible = true
		telegraph.width = telegraph_width
		telegraph.points = PackedVector2Array([Vector2.ZERO, _locked_direction * fire_range])
	_play_cast_anim()

func _tick_attack(delta: float) -> void:
	_timer += delta
	velocity = velocity.move_toward(Vector2.ZERO, friction * 2.0 * delta)   # **站桩**

	if _timer < charge_time:
		# ---- CHARGE：预警线**实时跟随玩家**（这正是"给走位窗口"的意义）----
		var to_player := (_player.global_position - global_position) if _player != null \
			else _locked_direction
		if to_player.length() > 0.01:
			_face(to_player)
		_locked_direction = to_player.normalized()
		if telegraph != null:
			telegraph.points = PackedVector2Array([Vector2.ZERO, _locked_direction * fire_range])
			var c := telegraph.modulate
			c.a = 0.25 + 0.55 * (_timer / maxf(charge_time, 0.001))
			telegraph.modulate = c
		set_tint(Palette.HIT_ORANGE * 2.0)
		return

	# ---- FIRING：**释放瞬间锁定方向**，之后不再转向（§8.1）----
	if _beam == null:
		_fire_beam()
	if _timer >= charge_time + beam_duration:
		_finish_attack()

## 释放（在 `FIRING` 的第一帧调用一次）
func _fire_beam() -> void:
	velocity = Vector2.ZERO
	# 【task-23 / `Design/18 §7.1-4】光束释放瞬间音（`laser`）。
	# ⚠ **持续 2.0 s 的光束不做持续音**（`laser_loop` 本轮明确不做）⇒ 只在**释放瞬间**响一次。
	# ⚠ 与"命中玩家"的将来项 `hit_laser`（`§4` 的 `hit_<kind>` 口子）**是两个 key**，别混。
	Sfx.play(&"laser")
	if telegraph != null:
		telegraph.visible = false
	set_tint(Color.WHITE)
	var start := global_position + _locked_direction * muzzle_offset
	_beam = LaserBeam.new()
	_beam.name = "LaserBeam"
	_beam.origin = start
	_beam.direction = _locked_direction
	_beam.damage = beam_tick_damage
	_beam.tick_interval = 1.0
	_beam.duration = beam_duration
	_beam.range = fire_range
	_beam.judge_width = beam_judge_width
	_beam.visual_width = telegraph_width
	# 【task-42 / `Design/26 §2.2-C`】**每跳的上抛/击退力度 = 0.59**（峰值 17.4px，轻档）
	_beam.knockback_power = beam_knockback_power
	# 【`D-278`】头部飞行速度（0 会退回"瞬间全长"的旧行为）
	_beam.travel_speed = beam_travel_speed
	# ⚠ **显式 `LASER`**（不是默认值、不是"看它在不在某个组"）—— `Design/01-006` 做法 1
	_beam.damage_kind = DamageKind.Kind.LASER
	# 【`D-190` 哥布林套装】光束**也声明族属**（第 1 关法师 = goblin）：
	# 玩家穿「受哥布林伤害 −5%」时光束照样吃，否则会出现"箭矢吃抗性、光束不吃"的两套口径。
	_beam.from_family = damage_family()
	add_child(_beam)

func _finish_attack() -> void:
	var b := _beam
	_beam = null
	if b != null and is_instance_valid(b):
		b.queue_free()
	if telegraph != null:
		telegraph.visible = false
	set_tint(Color.WHITE)
	_cooldown = attack_cooldown
	_enter_chase()

# ================================================================ 打断（只有蓄力期）
## 蓄力期受击 ⇒ 整轮放弃 + `_cd_left = 3.0` 重算；**释放期不打断**（`Design/14 §8.1`）。
func _on_damaged(amount: int, source_position: Vector2, is_crit: bool,
		knockback_power: float = 1.0) -> void:
	if state == State.DEAD:
		return
	if state == State.ATTACK and _timer >= charge_time and _beam != null:
		# 释放期：**只吃基础受击表现**（击退/闪白/硬直），光束继续画完
		super._on_damaged(amount, source_position, is_crit, knockback_power)
		return
	if state == State.ATTACK:
		_interrupt()
	super._on_damaged(amount, source_position, is_crit, knockback_power)

func _interrupt() -> void:
	if _beam != null and is_instance_valid(_beam):
		_beam.queue_free()
	_beam = null
	if telegraph != null:
		telegraph.visible = false
	set_tint(Color.WHITE)
	_cooldown = attack_cooldown        # ← 打断后**从被打断那一刻**重新计时（§8.1）
	_enter_chase()

# ================================================================ 视觉
## `cast` 帧缺失时回退 `attack`（素材是新增需求，见 `cast_anim` 的说明）。
func _play_cast_anim() -> void:
	if body == null:
		return
	var frames := body.sprite_frames
	if frames != null and frames.has_animation(cast_anim):
		body.play(cast_anim)
	elif frames != null and frames.has_animation(&"attack"):
		body.play(&"attack")

## 【查询】当前是否在释放光束（测试/调试用；不参与玩法）
func beam_active() -> bool:
	return _beam != null and is_instance_valid(_beam)

## 【查询】当前光束节点（测试用）
func current_beam() -> LaserBeam:
	return _beam

## 【查询】当前相位名（`CHARGE` = 蓄力预警中，`FIRING` = 正在释放光束，`NONE` = 其它）
## ⚠ 法师的 CD 复用基类的 `_cooldown` 字段（没有第二个计时器），所以这里一并暴露访问器 ——
## 测试**不要**直接写 `_cooldown` / `_cd_left`：下划线属性在 GDScript 里跨类赋值会**运行时报错**
##（实测：`Invalid assignment of property or key '_cd_left' ... on EnemyMage` ⇒ 整个用例静默中止）。
func phase_name() -> StringName:
	if state != State.ATTACK:
		return &"NONE"
	if _timer < charge_time:
		return &"CHARGE"
	return &"FIRING" if _beam != null else &"FIRING_PENDING"

func cd_left() -> float:
	return _cooldown

## 【测试/调试用】把 CD 就绪（不要在生产路径调用）
func ready_cooldown() -> void:
	_cooldown = 0.0
