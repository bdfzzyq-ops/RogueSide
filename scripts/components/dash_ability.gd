class_name DashAbility
extends Node

## ============================================================================
## 位移技能组件（闪现 / 翻滚）
## ============================================================================
##
## 【职责】一次有明确时长和无敌窗口的位移。所有数值来自 CharacterData，
## 所以"不同角色位移手感不同"不需要改这个文件。
##
## 【无敌帧怎么实现的 —— 这是最容易写错的地方】
## 用 Health.damage_multiplier = 0.0（完全免疫），**不要**用 Health.invincible_time。
## 两者语义不同（见 health.gd 的说明），混用会互相干扰：
## 位移中挨打会启动"受击无敌"，反过来把位移的无敌窗口吃掉。
##
## 【时间线】
##   0%  ~ 60%   完全免疫（damage_multiplier = 0）
##   60% ~ 100%  转为减伤（damage_multiplier = character.dash_damage_multiplier）
##   结束后      继续减伤 character.dash_reduction_time 秒
##
## 【装配方式】挂在玩家场景下。
## 不用 @export 调参是因为数值属于角色（CharacterData），
## 放这里会和角色数据打架。

## 位移开始/结束时广播，供特效、音效、动画订阅
signal started(direction: Vector2, duration: float)
signal finished

@export var enabled: bool = true

var _timer: float = 0.0
var _total: float = 0.1
var _cooldown: float = 0.0
var _direction: Vector2 = Vector2.RIGHT
var _reduction_timer: float = 0.0

var _health: Health = null
var _character: CharacterData = null
## 【`D-233`】装备 `dash_cooldown` 的冷却倍率（`player._apply_loadout_stats()` 每帧覆盖）。
## 1.0 = 没有装备加成；`<1` = 更短。⚠ 倍率乘在 `CharacterData.dash_cooldown` 上，⛔ 不改资源本体。
var gear_cooldown_mult: float = 1.0

## —— 【`D-237`】会心一击（武士主动）：把冲刺这一段改成"有伤害 / 有减伤 / 独立 CD"的变招。
## ⛔ 不改正 `try_start()` 与 `tick()` 的默认时间轴：`g02` 钉着
##    「前 60% 完全免疫 → 之后 `dash_damage_multiplier`」那条老口径。
var strike_mode: bool = false
var strike_invuln: bool = false
var strike_reduction: float = 0.2
## 本次技能的总冷却（秒）：`strike` 有自己的一档（15 / 12.5），与 `dash_cooldown` 无关。
var strike_cd: float = 0.0
## 上一次冲刺/技能用的总冷却，供 `cooldown_ratio()` 换算（⛔ 别拿 `dash_cooldown` 硬算）。
var last_cd_total: float = 0.0
## 【`D-238`】会心一击期间累计的返还量：冷却从技能**结束**才开始走（用户 2026-10-23 口径：
## "cd 都是技能结束后再算"），所以冲刺途中挨打/击杀先记在这里，结束时一次性冲抵 `strike_cd`。
var _strike_refund: float = 0.0

## 由 PlayerController 在 _ready 和换角色时调用
func setup(health: Health, character: CharacterData) -> void:
	_health = health
	_character = character
	_timer = 0.0
	_cooldown = 0.0
	_reduction_timer = 0.0
	_restore_multiplier()

# ============================================================ 查询
func is_dashing() -> bool:
	return _timer > 0.0

func is_ready() -> bool:
	return enabled and _cooldown <= 0.0 and _timer <= 0.0

## 【`D-238`】HUD 调的是这个名字（`hud.gd:319`）⇒ 保留别名，⛔ 别再改回去。
func cooldown_ratio() -> float:
	return get_cooldown_ratio()

func get_cooldown_ratio() -> float:
	var total := last_cd_total
	if total <= 0.0 and _character != null:
		total = _character.dash_cooldown * gear_cooldown_mult
	if total <= 0.0:
		return 0.0
	return clampf(_cooldown / maxf(total, 0.01), 0.0, 1.0)


## 【`D-237`】会心一击是否正在冲刺中（伤害扫描用）。
func is_striking() -> bool:
	return strike_mode and _timer > 0.0

func direction() -> Vector2:
	return _direction

## 位移速度曲线 0~1；均值为 1，所以总位移距离≈character.dash_distance
func speed_scale() -> float:
	if _timer <= 0.0:
		return 0.0
	var t := clampf(1.0 - _timer / _total, 0.0, 1.0)
	return 1.5 - t

## 这一帧应该施加的速度（像素/秒）。玩家直接 velocity = direction * current_speed()。
func current_speed() -> float:
	if _timer <= 0.0 or _character == null or _total <= 0.0:
		return 0.0
	return (_character.dash_distance / _total) * speed_scale()

# ============================================================ 驱动
## 【`D-237`】会心一击：沿 `direction` 冲刺 `dash_distance`，技能期间按档位给减伤/无敌。
## 自带冷却 `cd_seconds`（而不是 `dash_cooldown`），因为它和普通冲刺不是同一套节奏。
func try_strike(direction: Vector2, cd_seconds: float, invuln: bool, reduction: float) -> bool:
	if not enabled or _character == null or _health == null:
		return false
	if _timer > 0.0 or _cooldown > 0.0:
		return false
	if direction.length() < 0.01:
		return false
	strike_mode = true
	strike_invuln = invuln
	strike_reduction = clampf(reduction, 0.0, 1.0)
	strike_cd = maxf(cd_seconds, 0.01)
	last_cd_total = strike_cd
	_direction = direction.normalized()
	_total = maxf(_character.dash_duration, 0.01)
	_timer = _total
	# 【`D-238`】CD 从技能结束起算 ⇒ 起手时冷却为 0，结束才写进去
	_cooldown = 0.0
	_strike_refund = 0.0
	_reduction_timer = 0.0
	# 无敌用 `damage_multiplier = 0.0`（⛔ 不用 `invincible_time`：那会另开一个 0.5s 无敌窗口）
	_health.damage_multiplier = 0.0 if invuln else strike_reduction
	started.emit(_direction, _total)
	return true


## 【`D-237`】返还冷却（受击 / 击杀事件调用）：`amount` 秒，夹到 [0, strike_cd]。
## 斩击剩余冷却秒数（0 = 可用）。测试 / 击杀返还得用它，⛔ 别直接读私有 `_cooldown`。
func strike_cooldown_left() -> float:
	# 冲刺途中 CD 尚未起算（D-238）⇒ 报 0，HUD 环也在技能期间显示 0
	if strike_mode:
		return 0.0
	return maxf(0.0, _cooldown) if strike_cd > 0.0 else 0.0

func refund_strike_cooldown(amount: float) -> void:
	if strike_cd <= 0.0 or amount <= 0.0:
		return
	if strike_mode:
		# 【`D-238`】冲刺途中：CD 还没开始走 ⇒ 先累积，等 `_finish()` 一次性冲抵
		_strike_refund = clampf(_strike_refund + amount, 0.0, strike_cd)
		return
	_cooldown = clampf(_cooldown - amount, 0.0, strike_cd)


## 尝试起手。返回 true 表示位移真的开始了。
func try_start(direction: Vector2) -> bool:
	if not is_ready() or _character == null or _health == null:
		return false
	if direction.length() < 0.01:
		return false

	_direction = direction.normalized()
	_total = maxf(_character.dash_duration, 0.01)
	_timer = _total
	last_cd_total = _character.dash_cooldown * gear_cooldown_mult
	_cooldown = last_cd_total
	_reduction_timer = 0.0
	# 完全免疫：见文件头说明
	_health.damage_multiplier = 0.0

	started.emit(_direction, _total)
	return true

## 每帧调用。返回 true 表示这一帧仍在位移中（玩家应该把控制权交出来）。
func tick(delta: float) -> bool:
	_cooldown = maxf(0.0, _cooldown - delta)

	if _timer > 0.0:
		_timer -= delta
		var t := clampf(1.0 - _timer / _total, 0.0, 1.0)

		# 前 60% 完全免疫，之后转为减伤窗口
		# 【`D-237`】会心一击整段保持恒定减伤/无敌，⛔ 不走这条老时间轴
		if not strike_mode and t >= 0.6 and _health != null and _health.damage_multiplier == 0.0:
			_health.damage_multiplier = _character.dash_damage_multiplier
			_reduction_timer = _character.dash_reduction_time

		if _timer <= 0.0:
			_finish()
		return _timer > 0.0

	# 位移结束后的减伤窗口倒计时
	if _reduction_timer > 0.0:
		_reduction_timer = maxf(0.0, _reduction_timer - delta)
		if _reduction_timer <= 0.0:
			_restore_multiplier()

	return false

## 强制中止（死亡时）
func cancel() -> void:
	strike_mode = false
	if _timer > 0.0:
		_timer = 0.0
		_finish()

func reset() -> void:
	strike_mode = false
	strike_cd = 0.0
	last_cd_total = 0.0
	_timer = 0.0
	_cooldown = 0.0
	_reduction_timer = 0.0
	_restore_multiplier()

# ============================================================ 内部
func _finish() -> void:
	_timer = 0.0
	if strike_mode:
		# 【`D-237`】会心一击：整段恒定减伤/无敌 ⇒ 结束立刻回 1.0，⛔ 不走"冲刺后仍保持减伤"的老尾巴。
		_restore_multiplier()
		_reduction_timer = 0.0
		# 【`D-238`】CD 现在才起算，并抵掉途中累计的返还（受击 50%/全返、击杀 25% 剩余）
		_cooldown = clampf(strike_cd - _strike_refund, 0.0, strike_cd)
		_strike_refund = 0.0
		# ⚠ 必须复位，否则 `is_striking()` 永远为真（CD 读不到、也放不了下一次）
		strike_mode = false
		finished.emit()
		return
	if _health != null and _health.damage_multiplier == 0.0:
		_health.damage_multiplier = _character.dash_damage_multiplier
	_reduction_timer = _character.dash_reduction_time
	finished.emit()

func _restore_multiplier() -> void:
	if _health != null:
		_health.damage_multiplier = 1.0
