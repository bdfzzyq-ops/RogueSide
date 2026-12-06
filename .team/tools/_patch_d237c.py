# -*- coding: utf-8 -*-
"""D-237 武士：角色数据 + 玩家侧会心一击/久经磨练。"""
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


sub1('scripts/data/character_data.gd', [(
    '''@export var exp_bonus: float = 0.0
''',
    '''@export var exp_bonus: float = 0.0
## 【`D-237`】武士被动「久经磨练」：按**伤害类型**减伤（0.10 = 受该类伤害 −10%）。
## 消费点 = `player.gd::_apply_loadout_stats()` 写 `Hurtbox.damage_kind_resist`（每帧重写）。
@export var resist_melee_pct: float = 0.0
@export var resist_ranged_pct: float = 0.0
## 【`D-237`】武士被动二档「受伤后 3 秒内造成伤害 +75%」：0.75 = +75%（0 = 无此被动）。
@export var rage_damage: float = 0.0
'''), (
    '''	if exp_bonus > 0.0:
		out.append("被动：局内经验 +%.0f%%" % (exp_bonus * 100.0))
''',
    '''	if exp_bonus > 0.0:
		out.append("被动：局内经验 +%.0f%%" % (exp_bonus * 100.0))
	# 【`D-237`】武士：按伤害类型减伤 + 受伤后增伤
	if resist_melee_pct > 0.0:
		out.append("被动：受近战伤害 −%.0f%% / 受远程伤害 −%.0f%%" % [
			resist_melee_pct * 100.0, resist_ranged_pct * 100.0])
	if rage_damage > 0.0:
		out.append("被动二档：受伤后 %.0f 秒内造成伤害 +%.0f%%" % [3.0, rage_damage * 100.0])
'''), (
    '''	c.melee_damage_multiplier = 1.6
	c.move_speed_multiplier = 1.06
''',
    '''	c.melee_damage_multiplier = 1.6
	c.move_speed_multiplier = 1.2
'''), (
    '''	c.max_mana = 0.0
	# 【`D-209`】武士皮肤 = 蕾丝忍者''',
    '''	c.max_mana = 0.0
	# 【`D-237`】主动 = 会心一击（冲刺斩，⛔ 不是位移技能）；被动 = 久经磨练（按类型减伤）
	c.active_skill = "strike"
	c.resist_melee_pct = 0.10
	c.resist_ranged_pct = 0.05
	c.rage_damage = 0.75
	# 【`D-209`】武士皮肤 = 蕾丝忍者''')])
print('character_data patched')
