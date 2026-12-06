class_name DesertReaper
extends EnemyMelee

## ============================================================================
## 沙漠死神（第二大关 Boss · `D-215`）
## ============================================================================
##
## 【用户 2026-10-20 规格（逐条落地）】
##   · 一阶段三招：①枯萎（移速/攻速 −50%，3 s 内"先快后慢"衰减回 0）
##                 ②召唤法阵（阵内 +30% 受伤 + 5% 最大生命/秒凋零）
##                 ③法杖激光**追踪**玩家
##   · 血量 ≤ 50% ⇒ 二阶段：雷光劈下、带电漂浮形态，**不再使用一阶段的两个技能**
##     （枯菱 + 法阵下线，激光保留；雷球 / 棺材 / 法老属 Slice 2）
##   · 血量 < 15% ⇒ 斩杀（一次）：若玩家血量百分比 > 50%，直接扣玩家 50% 最大生命，
##     同时自己回到 25% 血量；**前摇内被击杀则不生效**（"前摇"天然由死亡中断实现）
##
## 【为什么不继承 `EnemyBoss`（哥布林王）】那把脚本的冲撞/召唤/丢刀/捡刀是一套
## 紧耦合的剑状态机（`BLADE_HELD/FLYING/GROUND`），二阶段还要覆盖掉它大部分字段；
## 直接继承 `EnemyMelee`、自建招式表更干净（基类文档写明"子类只需覆写 `_can_attack`/`_tick_attack`"）。
##
## 【伤害口径】全部走 `Hurtbox.apply_damage()` / `Hitbox`（单一出口）；族属 `undead`
## ⇒ `D-190` 那套"受某族伤害 −N%"的抗性表以后也能直接扩到木乃伊族。
## 【不可打断】`super_armor = true`（`D-170`）：开场 0.5~0.7 s 的长前摇如果会被
## 高频武器打断，Boss 会永远抬不起手。

# ---------------------------------------------------------------- 招式数值
const WITHER_RANGE: float = 320.0
const WITHER_STARTUP: float = 0.5
const WITHER_CD: float = 7.0
## 枯萎幅度（%）与衰减时长（秒）。
const WITHER_PERCENT: float = 50.0
const WITHER_TIME: float = 3.0

const CIRCLE_RANGE: float = 240.0
const CIRCLE_STARTUP: float = 0.7
const CIRCLE_CD: float = 12.0
const CIRCLE_RADIUS: float = 110.0
const CIRCLE_DURATION: float = 6.0

const LASER_RANGE: float = 340.0
const LASER_STARTUP: float = 0.6
const LASER_CD: float = 9.0
const LASER_DURATION: float = 1.6
const LASER_TICK_DAMAGE: int = 2
const LASER_MUZZLE: float = 26.0

const MELEE_RANGE: float = 60.0
const MELEE_STARTUP: float = 0.45
const MELEE_CD: float = 0.9

## 二阶段门槛（血量比例）与切换时长。
const PHASE2_RATIO: float = 0.5
const TRANSITION_TIME: float = 1.0
## 斩杀门槛（血量比例）、前摇、一次上限。
const EXECUTE_RATIO: float = 0.15
const EXECUTE_WINDUP: float = 0.9
const EXECUTE_PLAYER_CUT: float = 0.5
const EXECUTE_HEAL_TO: float = 0.25

## 二阶段带电形态的染色（复用调色板里的电光蓝，⛔ 不自造色）。
const PHASE2_TINT: Color = Color(0.72, 0.90, 1.45)

# ---------------------------------------------------------------- 状态
var _phase: int = 1
var _skill: StringName = &""
var _seen_distance: float = 1.0e9
var _cd_wither: float = 0.0
var _cd_circle: float = 0.0
var _cd_laser: float = 0.0
var _circle: ReaperCircle = null
var _laser: LaserBeam = null
var _effect_done: bool = false
var _transition_left: float = 0.0
var _execute_used: bool = false
var _execute_left: float = 0.0

func _ready() -> void:
	super_armor = true
	super._ready()
	attack_hitbox.damage = 3
	attack_hitbox.knockback_power = 0.77
	attack_hitbox.deactivate()

# ---------------------------------------------------------------- 读口（测试用）
func phase_no() -> int:
	return _phase

func skill_name() -> StringName:
	return _skill

func circle_active() -> bool:
	return _circle != null and is_instance_valid(_circle)

func laser_active() -> bool:
	return _laser != null and is_instance_valid(_laser)

func execute_triggered() -> bool:
	return _execute_used


## 斩杀前摇剩余秒数（0 = 没在吟唱）。测试用它断言"进了前摇"。
func execute_windup_left() -> float:
	return _execute_left

func wither_cd_left() -> float:
	return _cd_wither

func circle_cd_left() -> float:
	return _cd_circle

func laser_cd_left() -> float:
	return _cd_laser

# ---------------------------------------------------------------- 冷却推进
func _process_cooldown(delta: float) -> void:
	_cd_wither = maxf(_cd_wither - delta, 0.0)
	_cd_circle = maxf(_cd_circle - delta, 0.0)
	_cd_laser = maxf(_cd_laser - delta, 0.0)

# ---------------------------------------------------------------- 状态机入口
func _physics_process(delta: float) -> void:
	# 切换/斩杀前摇期间：站定、不走状态机（但受击、死亡照旧）。
	if _transition_left > 0.0:
		_transition_left -= delta
		velocity = Vector2.ZERO
		_update_visual()
		if _transition_left <= 0.0:
			_enter_phase_two()
		_check_phase()
		return
	if _execute_left > 0.0:
		_execute_left -= delta
		velocity = Vector2.ZERO
		_update_visual()
		if _execute_left <= 0.0:
			_finish_execute()
		return
	super._physics_process(delta)
	_check_phase()

## 血量 ≤ 50% ⇒ 进二阶段（只一次）。
func _check_phase() -> void:
	if _phase >= 2 or _transition_left > 0.0:
		return
	if health == null or health.ratio() > PHASE2_RATIO:
		return
	# 正在放招就中断掉（一阶段的两个技能二阶段不许再用）
	_abort_attack()
	_transition_left = TRANSITION_TIME
	velocity = Vector2.ZERO
	set_tint(Palette.HIT_WHITE * 2.6)
	Sfx.play(&"enemy_windup")

func _enter_phase_two() -> void:
	_phase = 2
	cd_override_all()
	# 闪白 tween 会回到 `base_tint` ⇒ 二阶段的常态色必须一起改，否则闪一下又变回去。
	base_tint = PHASE2_TINT
	set_tint(PHASE2_TINT)
	# 带电漂浮：纯视觉抬 6 px（判定仍留在 2D 平面，`D-21`/`D-22`）
	if body != null:
		body.position.y = -6.0
	_clear_circle()

## 二阶段把一阶段的 CD 全部打进冷却（别一进二阶段立刻连放）。
func cd_override_all() -> void:
	_cd_wither = WITHER_CD
	_cd_circle = CIRCLE_CD
	_cd_laser = LASER_CD * 0.5

# ---------------------------------------------------------------- 出招表
func _can_attack(distance: float) -> bool:
	if _transition_left > 0.0 or _execute_left > 0.0:
		return false
	_seen_distance = distance
	return _available_skill(distance) != &""

## 优先级：法阵 > 枯萎 > 激光 > 近战（前两个在二阶段下线）。
func _available_skill(distance: float) -> StringName:
	if _phase == 1:
		if distance <= CIRCLE_RANGE and _cd_circle <= 0.0:
			return &"circle"
		if distance <= WITHER_RANGE and _cd_wither <= 0.0:
			return &"wither"
	if distance <= LASER_RANGE and _cd_laser <= 0.0:
		return &"laser"
	if distance <= MELEE_RANGE and _cooldown <= 0.0:
		return &"melee"
	return &""

func _enter_attack() -> void:
	_skill = _available_skill(_seen_distance)
	_effect_done = false
	attack_startup = _startup_of(_skill)
	super._enter_attack()
	match _skill:
		&"circle", &"wither", &"laser":
			set_tint(telegraph_color * 2.0)
		_:
			pass

func _startup_of(skill: StringName) -> float:
	match skill:
		&"circle":
			return CIRCLE_STARTUP
		&"wither":
			return WITHER_STARTUP
		&"laser":
			return LASER_STARTUP
	return MELEE_STARTUP

func _cooldown_of(skill: StringName) -> float:
	match skill:
		&"circle":
			return CIRCLE_CD
		&"wither":
			return WITHER_CD
		&"laser":
			return LASER_CD
	return MELEE_CD

func attack_anim_window() -> float:
	# 素材是 6 帧 `attack`：取最长的那招（法阵 0.7 + 0.12 + 0.4）给方向层铺帧。
	return CIRCLE_STARTUP + attack_active + attack_recovery

func _tick_attack(delta: float) -> void:
	if _skill == &"melee":
		super._tick_attack(delta)
		return
	_timer += delta
	var startup := _startup_of(_skill)
	if _timer < startup:
		velocity = velocity.move_toward(Vector2.ZERO, friction * 2.0 * delta)
		return
	if not _effect_done:
		_effect_done = true
		_cast_effect(_skill)
	velocity = velocity.move_toward(Vector2.ZERO, friction * 2.0 * delta)
	if _timer >= startup + attack_recovery:
		attack_hitbox.deactivate()
		set_tint(PHASE2_TINT if _phase == 2 else Color.WHITE)
		_cooldown = 0.1   # 招式间的空隙由各招 CD 控制，基类 CD 只留一点点
		_enter_chase()

func _cast_effect(skill: StringName) -> void:
	match skill:
		&"wither":
			_cast_wither()
		&"circle":
			_cast_circle()
		&"laser":
			_cast_laser()
		_:
			pass

func _cast_wither() -> void:
	_cd_wither = WITHER_CD
	if _player != null and is_instance_valid(_player):
		_player.apply_wither(WITHER_PERCENT, WITHER_TIME)
		var ring := ReaperCircle.new()
		ring.radius = 90.0
		ring.duration = 0.35
		ring.damage_bonus = 0.0
		ring.dot_ratio = 0.0
		ring.global_position = global_position
		get_parent().add_child(ring)

func _cast_circle() -> void:
	_cd_circle = CIRCLE_CD
	_clear_circle()
	var c := ReaperCircle.new()
	c.radius = CIRCLE_RADIUS
	c.duration = CIRCLE_DURATION
	c.damage_bonus = 0.30
	c.dot_ratio = 0.05
	c.from_family = damage_family()
	c.global_position = _aim_point()
	get_parent().add_child(c)
	_circle = c

func _cast_laser() -> void:
	_cd_laser = LASER_CD
	_free_laser()
	var dir := _aim_dir()
	var beam := LaserBeam.new()
	beam.name = "ReaperLaser"
	beam.origin = global_position + dir * LASER_MUZZLE
	beam.direction = dir
	beam.damage = LASER_TICK_DAMAGE
	beam.tick_interval = 1.0
	beam.duration = LASER_DURATION
	beam.range = LASER_RANGE
	beam.judge_width = 8.0
	beam.visual_width = 10.0
	beam.damage_kind = DamageKind.Kind.LASER
	beam.from_family = damage_family()
	beam.track_target = _player
	beam.track_speed = 3.0
	get_parent().add_child(beam)
	_laser = beam
	Sfx.play(&"laser")

## 法阵落点 = 玩家当前位置（读招期不长，玩家能靠位移走出去）。
func _aim_point() -> Vector2:
	if _player != null and is_instance_valid(_player):
		return _player.global_position
	return global_position + Vector2.DOWN * 80.0

func _aim_dir() -> Vector2:
	if _player != null and is_instance_valid(_player):
		var d := _player.global_position - global_position
		if d.length_squared() > 1.0:
			return d.normalized()
	return Vector2.DOWN

func _abort_attack() -> void:
	if state != State.ATTACK:
		return
	attack_hitbox.deactivate()
	_free_laser()
	_skill = &""
	set_tint(PHASE2_TINT if _phase == 2 else Color.WHITE)
	_enter_chase()

func _free_laser() -> void:
	if _laser != null and is_instance_valid(_laser):
		_laser.queue_free()
	_laser = null

func _clear_circle() -> void:
	if _circle != null and is_instance_valid(_circle):
		_circle.queue_free()
	_circle = null

# ---------------------------------------------------------------- 斩杀
func _on_damaged(amount: int, source_position: Vector2, is_crit: bool,
		knockback_power: float = 1.0) -> void:
	super._on_damaged(amount, source_position, is_crit, knockback_power)
	_check_execute()

func _check_execute() -> void:
	if _execute_used or _execute_left > 0.0 or _phase < 2:
		return
	if health == null or health.ratio() > EXECUTE_RATIO:
		return
	_execute_left = EXECUTE_WINDUP
	_abort_attack()
	velocity = Vector2.ZERO
	set_tint(Palette.HIT_ORANGE * 2.4)
	Sfx.play(&"enemy_windup")

func _finish_execute() -> void:
	_execute_used = true
	if health == null or not health.is_alive():
		return
	# 玩家血量百分比 > 50% 才结算；否则这刀"打空气"（只恢复自己）。
	if _player != null and is_instance_valid(_player) and _player.health != null:
		if _player.health.ratio() > 0.5 and _player.hurtbox != null:
			var dmg := int(round(float(_player.health.max_health) * EXECUTE_PLAYER_CUT))
			_player.hurtbox.apply_damage(dmg, global_position, false, 0.7,
				DamageKind.Kind.MELEE, damage_family())
	var target := float(health.max_health) * EXECUTE_HEAL_TO
	if health.current_health < target:
		health.heal(target - health.current_health)
	set_tint(PHASE2_TINT)

func _exit_tree() -> void:
	_free_laser()
	_clear_circle()
