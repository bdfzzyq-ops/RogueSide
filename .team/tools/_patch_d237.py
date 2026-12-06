# -*- coding: utf-8 -*-
"""D-237 武士重做：会心一击（冲刺变招）+ 久经磨练（按类型减伤 / 受伤后增伤）。
用法：python .team/tools/_patch_d237.py
"""
import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, (s.replace('\r\n', '\n') if crlf else s), crlf


def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub1(rel, pairs):
    p, s, crlf = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    wr(p, s, crlf)
    print('patched', rel, 'crlf=%s' % crlf)


# ---------------- 1. Hurtbox：按伤害类型的抗性 ----------------
sub1('scripts/combat/hurtbox.gd', [(
    '''	var extra_percent := 0.0
	if not from_family.is_empty():
		extra_percent = float(family_damage_resist.get(from_family, 0.0))
''',
    '''	var extra_percent := 0.0
	if not from_family.is_empty():
		extra_percent = float(family_damage_resist.get(from_family, 0.0))
	# 【`D-237`】按**伤害类型**的抗性（武士被动「久经磨练」）：键是 `DamageKind.Kind`。
	# ⚠ 与族属抗性叠加，都进同一条 `apply_reduction()`（⛔ 不许各自再乘一遍）。
	if damage_kind >= 0:
		extra_percent += float(damage_kind_resist.get(damage_kind, 0.0))
'''), (
    '''var family_damage_resist: Dictionary = {}
''',
    '''var family_damage_resist: Dictionary = {}
## 【`D-237`】`DamageKind.Kind -> 抗性百分比(0.10 = 减 10%)`。唯一写者
## `PlayerController._apply_loadout_stats()`（每帧重写，脱装备/换角色自动归零）。
var damage_kind_resist: Dictionary = {}
''')])

# ---------------- 2. WeaponHolder：受伤后增伤通道 ----------------
sub1('scripts/components/weapon_holder.gd', [(
    '''	var mult := run_damage_mult * gear_damage_mult
''',
    '''	# 【`D-237`】武士二档「受伤后 3 秒伤害 +75%」：单独字段，⛔ 不并进 `run_damage_mult`
	# （那是三选一通道，混存就分不清加成来源；每帧由 `player._apply_loadout_stats()` 重写）
	var mult := run_damage_mult * gear_damage_mult * rage_damage_mult
'''), (
    '''var gear_damage_mult: float = 1.0
''',
    '''var gear_damage_mult: float = 1.0
## 【`D-237`】武士被动二档：受伤后短时间内的**输出**倍率（1.75 = +75%）。
var rage_damage_mult: float = 1.0
''')])

# ---------------- 3. DashAbility：会心一击模式 ----------------
sub1('scripts/components/dash_ability.gd', [(
    '''var gear_cooldown_mult: float = 1.0
''',
    '''var gear_cooldown_mult: float = 1.0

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
'''), (
    '''func try_start(direction: Vector2) -> bool:
	if not is_ready() or _character == null or _health == null:
		return false
''',
    '''## 【`D-237`】会心一击：沿 `direction` 冲刺 `dash_distance`，技能期间按档位给减伤/无敌。
## 自带冷却 `cd_seconds`（而不是 `dash_cooldown`），因为它和普通冲刺不是同一套节奏。
func try_strike(direction: Vector2, cd_seconds: float, invuln: bool, reduction: float) -> bool:
	if not enabled or _character == null or _health == null:
		return false
	if _timer > 0.0 or _cooldown > 0.0:
		return false
	var dir := direction.normalized()
	if dir.length() < 0.01:
		return false
	strike_mode = true
	strike_invuln = invuln
	strike_reduction = clampf(reduction, 0.0, 1.0)
	strike_cd = maxf(cd_seconds, 0.01)
	last_cd_total = strike_cd
	_direction = dir
	_total = maxf(_character.dash_duration, 0.01)
	_timer = _total
	_cooldown = strike_cd
	_reduction_timer = 0.0
	# 无敌用 `damage_multiplier = 0.0`（⛔ 不用 `invincible_time`：那会让受击开始
	# 一个 0.5s 无敌窗口，反而把冲刺免疫拖长/打乱时间轴，见文件头注释）。
	_health.damage_multiplier = 0.0 if invuln else strike_reduction
	started.emit(_direction, _total)
	return true

## 【`D-237`】返还冷却（会被受击/击杀事件调用）：`amount` 秒，夹到 [0, strike_cd]。
func refund_strike_cooldown(amount: float) -> void:
	if strike_cd <= 0.0 or amount <= 0.0:
		return
	_cooldown = clampf(_cooldown - amount, 0.0, strike_cd)


func try_start(direction: Vector2) -> bool:
	if not is_ready() or _character == null or _health == null:
		return false
'''), (
    '''	_cooldown = _character.dash_cooldown * gear_cooldown_mult
	_health.damage_multiplier = 0.0
''',
    '''	last_cd_total = _character.dash_cooldown * gear_cooldown_mult
	_cooldown = last_cd_total
	_health.damage_multiplier = 0.0
'''), (
    '''func get_cooldown_ratio() -> float:
	return clampf(_cooldown / maxf(_character.dash_cooldown * gear_cooldown_mult, 0.01), 0.0, 1.0)
''',
    '''func get_cooldown_ratio() -> float:
	var total := last_cd_total
	if total <= 0.0 and _character != null:
		total = _character.dash_cooldown * gear_cooldown_mult
	return clampf(_cooldown / maxf(total, 0.01), 0.0, 1.0)


## 【`D-237`】会心一击是否正在冲刺中（伤害扫描用）。
func is_striking() -> bool:
	return strike_mode and _timer > 0.0
'''), (
    '''			_health.damage_multiplier = _character.dash_damage_multiplier
			_reduction_timer = _character.dash_reduction_time
''',
    '''			# 【`D-237`】会心一击期间保持整段减伤/无敌，不走"前 60% 免疫"这条老时间轴
			if not strike_mode:
				_health.damage_multiplier = _character.dash_damage_multiplier
				_reduction_timer = _character.dash_reduction_time
'''), (
    '''func _finish() -> void:
	_timer = 0.0
''',
    '''func _finish() -> void:
	_timer = 0.0
	if strike_mode:
		# 技能结束 ⇒ 减伤/无敌立刻收掉（口径：只有技能期间有效），冷却按 `try_strike` 设的值走
		_restore_multiplier()
		_reduction_timer = 0.0
		finished.emit()
		return
'''), (
    '''func cancel() -> void:
''',
    '''func cancel() -> void:
	strike_mode = false
'''), (
    '''func reset() -> void:
''',
    '''func reset() -> void:
	strike_mode = false
	strike_cd = 0.0
	last_cd_total = 0.0
''')])

print('code patched')
