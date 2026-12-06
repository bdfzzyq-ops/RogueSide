# -*- coding: utf-8 -*-
"""D-247：g26 用例修正——其它伤害通道（怒/专注/三选一/装备）会混进 _melee_multiplier_for，
断言前先清零，才能只量「近战伤害增幅」这一项。"""
import io, os

ROOT = r'D:\Project\Game'
p = os.path.join(ROOT, 'tests/groups/g26_samurai.gd')
s = io.open(p, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
s = s.replace('\r\n', '\n')

old = '''\tplayer.weapons.equip(0, w)
\tawait _wait(2)
\t_check("② 增幅初始为 0", is_zero_approx(player.melee_amp()), "amp=%.2f" % player.melee_amp())
'''
new = '''\tplayer.weapons.equip(0, w)
\tawait _wait(2)
\t# ⚠ 别的通道（会心一击的怒、聚精会神、三选一、装备）都会乘进 `_melee_multiplier_for()`，
\t# 本用例只量「近战伤害增幅」⇒ 先把它们清零，否则断言的是乘积不是这一项。
\tplayer._rage_left = 0.0
\tplayer.set("_focus_left", 0.0)
\tplayer.set("_focus_cd", 0.0)
\tplayer.run_melee_damage_mult = 1.0
\tplayer.weapons.run_damage_mult = 1.0
\tplayer.weapons.gear_damage_mult = 1.0
\tplayer.weapons.rage_damage_mult = 1.0
\tplayer.weapons.damage_vs_goblin_mult = 1.0
\tawait _wait(2)
\t_check("② 增幅初始为 0", is_zero_approx(player.melee_amp()), "amp=%.2f" % player.melee_amp())
'''
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

# 每次循环后也要压住怒（受击/暴击可能重新点亮），改完 10 次再清一次
old2 = '''\t_check("② 命中 10 次 ⇒ 增幅 10%%（每次 +1%%）", is_equal_approx(player.melee_amp(), 0.10),
\t\t"amp=%.3f" % player.melee_amp())
\tvar mult := player._melee_multiplier_for(e.hurtbox)'''
new2 = '''\t_check("② 命中 10 次 ⇒ 增幅 10%%（每次 +1%%）", is_equal_approx(player.melee_amp(), 0.10),
\t\t"amp=%.3f" % player.melee_amp())
\tplayer.weapons.rage_damage_mult = 1.0
\tvar mult := player._melee_multiplier_for(e.hurtbox)'''
assert s.count(old2) == 1
s = s.replace(old2, new2)

old3 = '''\t_check("② 封顶 +100%%（mult 最多 2.0）",'''
new3 = '''\tplayer.weapons.rage_damage_mult = 1.0
\t_check("② 封顶 +100%%（mult 最多 2.0）",'''
assert s.count(old3) == 1
s = s.replace(old3, new3)

io.open(p, 'w', encoding='utf-8', newline='').write(s.replace('\n', '\r\n') if crlf else s)
print('g26 amp cleanup patched crlf=%s' % crlf)
