# -*- coding: utf-8 -*-
"""D-237 武士会心一击：player.gd 侧（分派 / 施放 / 伤害扫描 / 受伤返 CD / 增伤计时 / HUD 比例）。"""
import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    if crlf:
        s = s.replace('\r\n', '\n')
    return p, s, crlf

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

sub1('scripts/actors/player.gd', [
    # 1) dash 键分派：闪电 + 斩击都吃掉 dash 键
    ('''	if Input.is_action_just_pressed("dash") and _is_lightning_caster():''',
     '''	if Input.is_action_just_pressed("dash") and _uses_skill_on_dash():'''),
    # 2) 每帧 tick：rage 计时
    ('''	_tick_focus(delta)''',
     '''	_tick_focus(delta)
	_tick_rage(delta)
	if dash != null and dash.is_striking():
		_strike_hit_scan()'''),
    # 3) 常量 + 状态字段
    ('''const LIGHTNING_CD: float = 3.0''',
     '''const LIGHTNING_CD: float = 3.0

# ============================================================ 【`D-237`】武士「会心一击」
## 口径（用户 2026-10-23）：冲刺斩 = 主动技能槽（⛔ 不是位移技能）。
## 一档：CD 15s，冲刺期间受 80% 减伤（`damage_multiplier = 0.2`）；首个敌人 ×1.0、后续 ×0.5；
##       每受一次非 DOT 伤害返 50% CD。二档：CD 12.5s，冲刺期间无敌；首 ×1.5、后续 ×1.0；
##       受非 DOT 伤害返**全部** CD；击杀返剩余 CD 的 25%。
const STRIKE_CD_BASE: float = 15.0
const STRIKE_CD_T2: float = 12.5
const STRIKE_HIT_RADIUS: float = 34.0
const RAGE_TIME: float = 3.0
var _strike_first_used: bool = false
var _rage_left: float = 0.0


## 主动技能是否占用 dash 键（闪电：不位移；斩击：位移+伤害）。
func _uses_skill_on_dash() -> bool:
	return character != null and (character.active_skill == "lightning" or character.active_skill == "strike")

func _is_strike_caster() -> bool:
	return character != null and character.active_skill == "strike"

## 斩击 CD 总长（一档 15 / 二档 12.5）。
func strike_cd_total() -> float:
	return STRIKE_CD_T2 if skill_tier_now() >= 2 else STRIKE_CD_BASE

func strike_active() -> bool:
	return dash != null and dash.is_striking()

func strike_cd_left() -> float:
	return 0.0 if dash == null else dash.strike_cooldown_left()

## 斩击进行中：每帧扫一次近身敌人（同一次冲刺里同一个敌人只吃一次）。
func _strike_hit_scan() -> void:
	if not strike_active() or state == State.DEAD:
		return
	var w := current_weapon()
	var base := melee_damage_of(w)
	var tier2 := skill_tier_now() >= 2
	for node in get_parent().get_children():
		var enemy := node as EnemyBase
		if enemy == null or not is_instance_valid(enemy) or not enemy.is_alive() or not enemy.is_targetable():
			continue
		if enemy.global_position.distance_to(global_position) > STRIKE_HIT_RADIUS + enemy.separation_radius * 0.5:
			continue
		var mult := 0.5
		if not _strike_first_used:
			mult = 1.0
			_strike_first_used = true
			if tier2:
				mult = 1.5
		elif tier2:
			mult = 1.0
		var amount := int(round(float(base) * mult * weapons.damage_multiplier_for(null)))
		var hb: Hurtbox = enemy.hurtbox
		if hb == null:
			continue
		hb.apply_damage(maxi(1, amount), global_position, false, 0.8, DamageKind.Kind.MELEE, &"")
		if tier2 and not enemy.is_alive() and dash != null:
			# 击杀 ⇒ 返**剩余** CD 的 25%
			dash.refund_strike_cooldown(dash.strike_cooldown_left() * 0.25)

## 受伤后增伤计时（武士二档：3s 内造成伤害 +75%）。
func _tick_rage(delta: float) -> void:
	if _rage_left > 0.0:
		_rage_left = maxf(0.0, _rage_left - delta)

func rage_left() -> float:
	return _rage_left

## 放会心一击：方向朝鼠标，距离由 `dash_distance` 决定（⛔ 不是固定 180）。
func _use_strike() -> bool:
	if dash == null or character == null:
		return false
	if dash.is_dashing():
		return false
	var tier2 := skill_tier_now() >= 2
	_strike_first_used = false
	var ok := dash.try_strike(aim_direction, strike_cd_total(), tier2, 0.2)
	if ok:
		_interrupt_melee()
		Sfx.play(&"dash")
	return ok'''),
    # 4) 受伤：返 CD + 触发增伤
    ('''	if _focus_left > 0.0 and _focus_ranged:
		_focus_left = maxf(0.0, _focus_left - FOCUS_HURT_CUT)
		if _focus_left <= 0.0:
			_end_focus()''',
     '''	if _focus_left > 0.0 and _focus_ranged:
		_focus_left = maxf(0.0, _focus_left - FOCUS_HURT_CUT)
		if _focus_left <= 0.0:
			_end_focus()
	# 【`D-237`】武士：受**非 DOT** 伤害 ⇒ 返斩击 CD（一档 50% / 二档全部）；二档另触发 3s 增伤。
	if _is_strike_caster() and hurtbox != null and hurtbox.last_damage_kind != DamageKind.Kind.DOT:
		if dash != null:
			var refund: float = dash.strike_cooldown_left()
			dash.refund_strike_cooldown(refund if skill_tier_now() >= 2 else refund * 0.5)
		if skill_tier_now() >= 2 and character != null and character.rage_damage > 0.0:
			_rage_left = RAGE_TIME'''),
    # 5) 每帧把类型抗性 + 增伤倍率写进通道（必须写在 max_health 提前 return 之前）
    ('''		dash.gear_cooldown_mult = 1.0 - clampf(float(stats.get("dash_cooldown", 0.0)) / 100.0, 0.0, 0.6)''',
     '''		dash.gear_cooldown_mult = 1.0 - clampf(float(stats.get("dash_cooldown", 0.0)) / 100.0, 0.0, 0.6)
	# 【`D-237`】武士被动：按**伤害类型**减伤（近战 / 远程分开），与族属抗性叠在同一条结算式里。
	if hurtbox != null:
		if character != null and (character.resist_melee_pct > 0.0 or character.resist_ranged_pct > 0.0):
			hurtbox.damage_kind_resist = {
				DamageKind.Kind.MELEE: character.resist_melee_pct,
				DamageKind.Kind.PROJECTILE_INTERCEPTABLE: character.resist_ranged_pct,
				DamageKind.Kind.LASER: character.resist_ranged_pct,
			}
		else:
			hurtbox.damage_kind_resist = {}
	if weapons != null:
		weapons.rage_damage_mult = 1.0 + (character.rage_damage if (_rage_left > 0.0 and character != null) else 0.0)'''),
    # 6) HUD / 测试：斩击的冷却比例
    ('''	return 1.0 if _lightning_cd <= 0.0 else 1.0 - clampf(_lightning_cd / LIGHTNING_CD, 0.0, 1.0)''',
     '''	if _is_strike_caster():
		if dash != null and dash.is_striking():
			return 0.0
		return 1.0 - dash.get_cooldown_ratio() if dash != null else 1.0
	return 1.0 if _lightning_cd <= 0.0 else 1.0 - clampf(_lightning_cd / LIGHTNING_CD, 0.0, 1.0)'''),
    # 7) 放技能分派
    ('''	if character != null and character.active_skill == "focus":
		return _use_focus()
	if not _is_lightning_caster() or _lightning_cd > 0.0:''',
     '''	if character != null and character.active_skill == "focus":
		return _use_focus()
	if _is_strike_caster():
		return _use_strike()
	if not _is_lightning_caster() or _lightning_cd > 0.0:'''),
])

print('player patched')
