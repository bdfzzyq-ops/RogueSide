# -*- coding: utf-8 -*-
"""D-260 测试：精英词条（狂怒 / 铁甲 / 疾风）+ 词条挑选的确定性。"""
import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    s = io.open(os.path.join(ROOT, rel), encoding='utf-8', newline='').read()
    return s, '\r\n' in s


def wr(rel, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(os.path.join(ROOT, rel), 'w', encoding='utf-8', newline='').write(s)


rel = 'tests/groups/g08_enemy_types.gd'
s, crlf = rd(rel)
s = s.replace('\r\n', '\n')

anchor = '\t# 收尾：回到干净状态（`D-195` 的教训：别把非默认状态留给后面的组）'
assert s.count(anchor) == 1, s.count(anchor)

block = '''	# ⑤ 三条词条各自生效（直接喂下标，不靠掷；`D-260`）
	var trait_ok: Array[bool] = []
	var trait_msg: Array[String] = []
	for t in 3:
		var probe := _spawn_enemy_variant(MELEE_SCENE, Vector2(300.0, 300.0), &"warrior_yellow")
		await _wait(2)
		var hp0: int = probe.health.max_health
		var sp0: float = probe.move_speed
		var cd0: Variant = probe.get("attack_cooldown")
		var dr0: float = probe.hurtbox.damage_reduction_percent if probe.hurtbox != null else 0.0
		main._apply_elite_trait(probe, t)
		if t == 0:
			trait_ok.append(is_equal_approx(probe.move_speed, sp0 * 1.35)
				and cd0 != null and is_equal_approx(float(probe.get("attack_cooldown")), float(cd0) * 0.75))
			trait_msg.append("移速 %.1f→%.1f" % [sp0, probe.move_speed])
		elif t == 1:
			var want_hp := int(round(float(hp0) * 1.4))
			trait_ok.append(probe.health.max_health == want_hp
				and probe.hurtbox != null
				and probe.hurtbox.damage_reduction_percent >= dr0 + 0.25 - 0.001)
			trait_msg.append("血 %d→%d 减伤 %.2f" % [hp0, probe.health.max_health,
				probe.hurtbox.damage_reduction_percent if probe.hurtbox != null else -1.0])
		else:
			trait_ok.append(is_equal_approx(probe.move_speed, sp0 * 1.15)
				and cd0 != null and is_equal_approx(float(probe.get("attack_cooldown")), float(cd0) * 0.60))
			trait_msg.append("移速 %.1f→%.1f" % [sp0, probe.move_speed])
		probe.queue_free()
		await _wait(2)
	_check("⑤ 精英词条三条各自生效（0 狂怒 / 1 铁甲 / 2 疾风）",
		trait_ok.size() == 3 and trait_ok[0] and trait_ok[1] and trait_ok[2],
		" / ".join(trait_msg))

	# ⑥ 词条挑选：同局同关固定、换种子会变（哈希取模，不消耗 rng）
	main.room_index = 5
	main.run_seed = 12345
	var t_a: int = main._elite_trait_index()
	var t_b: int = main._elite_trait_index()
	var seen := {}
	for seed_i in 40:
		main.run_seed = 7000 + seed_i
		seen[main._elite_trait_index()] = true
	_check("⑥ 词条挑选确定 ⇒ 同种子同结果、40 个种子至少出现 2 条不同词条",
		t_a == t_b and t_a >= 0 and t_a < 3 and seen.size() >= 2,
		"同种子 %d/%d · 40 种子见 %d 种" % [t_a, t_b, seen.size()])

'''
s = s.replace(anchor, block + anchor, 1)
wr(rel, s, crlf)
print('g08 d260 tests added crlf=%s' % crlf)
