# -*- coding: utf-8 -*-
"""D-247：g26 加「训练木剑 + 近战伤害增幅」用例。"""
import io, os

ROOT = r'D:\Project\Game'
p = os.path.join(ROOT, 'tests/groups/g26_samurai.gd')
s = io.open(p, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
s = s.replace('\r\n', '\n')

# 1) run_all 里注册（放在 _test_tier_two 之后、收尾之前）
old = '\tawait _test_tier_two()\n'
new = '\tawait _test_tier_two()\n\tawait _test_training_wood()  # 【D-247】训练木剑 · 近战伤害增幅\n'
assert s.count(old) == 1
s = s.replace(old, new)

# 2) 追加测试函数
add = '''

# ================================================================ D-247 训练木剑
func _test_training_wood() -> void:
\tprint("[D-247 训练木剑 · 近战伤害增幅]")
\tvar w := WeaponLibrary.create("training_wood")
\t_check("① 训练木剑存在且是刀类（melee / 近战）",
\t\tw != null and String(w.type_tag) == "melee" and w.kind == WeaponData.Kind.MELEE,
\t\tstr(w))
\t_check("① 训练木剑比「刀」低一档（伤害 %d < %d）" % [w.damage, WeaponLibrary.create("katana").damage],
\t\tw.damage < WeaponLibrary.create("katana").damage, "dmg=%d" % w.damage)
\t_check("① 武士初始武器 = 训练木剑",
\t\tString(CharacterData.create("samurai").base_weapon_id) == "training_wood",
\t\tString(CharacterData.create("samurai").base_weapon_id))

\t# 装上木剑，命中同一只木桩木桩，看叠加
\tmain.player.set_character(CharacterData.create("samurai"))
\tawait _wait(2)
\tplayer.weapons.equip(0, w)
\tawait _wait(2)
\t_check("② 增幅初始为 0", is_zero_approx(player.melee_amp()), "amp=%.2f" % player.melee_amp())

\tvar e := _enemy_at(Vector2(30.0, 0.0))
\tawait _wait(2)
\tvar hp0: float = e.health.current_health
\t# 直接调用结算回调（等价于「命中一次」）：每次 +1%
\tfor i in 10:
\t\tplayer._melee_multiplier_for(e.hurtbox)
\t_check("② 命中 10 次 ⇒ 增幅 10%%（每次 +1%%）", is_equal_approx(player.melee_amp(), 0.10),
\t\t"amp=%.3f" % player.melee_amp())
\tvar mult := player._melee_multiplier_for(e.hurtbox)
\t_check("② 第 11 次：倍率 = 1.11（含本次，上限前）",
\t\tabsf(mult - 1.11) < 0.02, "mult=%.3f amp=%.3f" % [mult, player.melee_amp()])

\t# 打满上限：+100% 封顶，不无限涨
\tfor i in 200:
\t\tplayer._melee_multiplier_for(e.hurtbox)
\t_check("② 封顶 +100%%（mult 最多 2.0）",
\t\tis_equal_approx(player.melee_amp(), 1.0) and absf(player._melee_multiplier_for(e.hurtbox) - 2.0) < 0.001,
\t\t"amp=%.3f" % player.melee_amp())

\t# 换别的近战武器 ⇒ 不叠加
\tplayer.weapons.equip(0, WeaponLibrary.create("katana"))
\tawait _wait(2)
\tvar amp_before := player.melee_amp()
\tplayer._melee_multiplier_for(e.hurtbox)
\t_check("③ 拿「刀」时不再叠加（单把武器特例）",
\t\tis_equal_approx(player.melee_amp(), amp_before), "amp=%.3f" % player.melee_amp())

\t# 开新局清零
\tmain._start_run()
\tawait _wait(3)
\t_check("④ 开新局 ⇒ 增幅回 0", is_zero_approx(player.melee_amp()), "amp=%.2f" % player.melee_amp())
\tif is_instance_valid(e):
\t\te.queue_free()
\tawait _wait(2)
'''
s = s.rstrip('\n') + '\n' + add
io.open(p, 'w', encoding='utf-8', newline='').write(s.replace('\n', '\r\n') if crlf else s)
print('g26 patched crlf=%s' % crlf)
