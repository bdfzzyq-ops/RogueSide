# -*- coding: utf-8 -*-
"""D-237 武士：DashAbility 会心一击模式（第二批）。"""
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
    '''func cooldown_ratio() -> float:
	if _character == null or _character.dash_cooldown <= 0.0:
		return 0.0
	return clampf(_cooldown / maxf(_character.dash_cooldown * gear_cooldown_mult, 0.01), 0.0, 1.0)
''',
    '''func get_cooldown_ratio() -> float:
	var total := last_cd_total
	if total <= 0.0 and _character != null:
		total = _character.dash_cooldown * gear_cooldown_mult
	if total <= 0.0:
		return 0.0
	return clampf(_cooldown / maxf(total, 0.01), 0.0, 1.0)


## 【`D-237`】会心一击是否正在冲刺中（伤害扫描用）。
func is_striking() -> bool:
	return strike_mode and _timer > 0.0
'''), (
    '''# ============================================================ 驱动
## 尝试起手。返回 true 表示位移真的开始了。
func try_start(direction: Vector2) -> bool:
''',
    '''# ============================================================ 驱动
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
	_cooldown = strike_cd
	_reduction_timer = 0.0
	# 无敌用 `damage_multiplier = 0.0`（⛔ 不用 `invincible_time`：那会另开一个 0.5s 无敌窗口）
	_health.damage_multiplier = 0.0 if invuln else strike_reduction
	started.emit(_direction, _total)
	return true


## 【`D-237`】返还冷却（受击 / 击杀事件调用）：`amount` 秒，夹到 [0, strike_cd]。
func refund_strike_cooldown(amount: float) -> void:
	if strike_cd <= 0.0 or amount <= 0.0:
		return
	_cooldown = clampf(_cooldown - amount, 0.0, strike_cd)


## 尝试起手。返回 true 表示位移真的开始了。
func try_start(direction: Vector2) -> bool:
'''), (
    '''	_cooldown = _character.dash_cooldown * gear_cooldown_mult
	_reduction_timer = 0.0
''',
    '''	last_cd_total = _character.dash_cooldown * gear_cooldown_mult
	_cooldown = last_cd_total
	_reduction_timer = 0.0
'''), (
    '''		# 前 60% 完全免疫，之后转为减伤窗口
		if t >= 0.6 and _health != null and _health.damage_multiplier == 0.0:
''',
    '''		# 前 60% 完全免疫，之后转为减伤窗口
		# 【`D-237`】会心一击整段保持恒定减伤/无敌，⛔ 不走这条老时间轴
		if not strike_mode and t >= 0.6 and _health != null and _health.damage_multiplier == 0.0:
'''), (
    '''func cancel() -> void:
	if _timer > 0.0:
''',
    '''func cancel() -> void:
	strike_mode = false
	if _timer > 0.0:
'''), (
    '''func reset() -> void:
	_timer = 0.0
	_cooldown = 0.0
''',
    '''func reset() -> void:
	strike_mode = false
	strike_cd = 0.0
	last_cd_total = 0.0
	_timer = 0.0
	_cooldown = 0.0
''')])

print('dash patched')
