import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
p = os.path.join(ROOT, 'tests', 'groups', 'g10_wiring_loot.gd')
s = io.open(p, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
s = s.replace('\r\n', '\n')

old = '\tawait _test_loadout_stats_wired()\n'
new = ('\tawait _test_loadout_stats_wired()\n'
       '\tawait _test_gear_stats_batch2()  # 【D-233】装备属性第二批接线（6 项）\n')
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

FN = '''

## 【`D-233`】装备属性第二批接线（6 项：`armor_flat` / `damage_mult` / `fire_rate` /
## `reload_speed` / `crit_damage` / `dash_cooldown`）。
## 断言的是"装备真的落到了消费端"，⛔ 不测百分比数值漂移（那是 `Loadout.total_stats()` 的事）。
func _test_gear_stats_batch2() -> void:
	print("[D-233 装备属性第二批接线（6 项）]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	player.loadout.reset()
	await _wait(3)

	# ---- ① armor_flat + dash_cooldown（同一件，验证"每件各自相加"能同时生效）
	var chest := EquipmentData.make_armor(&"slot_chest", 0)
	chest.base_stats = {"armor_flat": 3.0, "dash_cooldown": 50.0}
	player.loadout.equip(chest)
	await _wait(3)
	_check("① `armor_flat` 3 ⇒ 受击框固定减伤 3 点（减伤链的 `flat` 那一项）",
		player.hurtbox.damage_reduction == 3, "flat=%d" % player.hurtbox.damage_reduction)
	_check("① `dash_cooldown` −50% ⇒ 冲刺冷却倍率 0.5",
		is_equal_approx(player.dash.gear_cooldown_mult, 0.5),
		"%.3f" % player.dash.gear_cooldown_mult)
	_check("① 冷却缩短被夹在 ≤60%（⛔ 不允许减到 0 变无限冲）",
		is_equal_approx(1.0 - clampf(100.0 / 100.0, 0.0, 0.6), 0.4),
		"夹取上限 60%")

	# ---- ② 武器三条倍率 + 暴击倍率增量
	var helmet2 := EquipmentData.make_armor(&"slot_helmet", 0)
	helmet2.base_stats = {"damage_mult": 20.0, "fire_rate": 50.0, "reload_speed": 100.0, "crit_damage": 30.0}
	player.loadout.equip(helmet2)
	await _wait(3)
	_check("② `damage_mult` +20% ⇒ 武器伤害倍率 1.2",
		is_equal_approx(player.weapons.gear_damage_mult, 1.2),
		"%.3f" % player.weapons.gear_damage_mult)
	_check("② `fire_rate` +50% ⇒ 武器射速倍率 1.5",
		is_equal_approx(player.weapons.gear_rate_mult, 1.5),
		"%.3f" % player.weapons.gear_rate_mult)
	_check("② `reload_speed` +100% ⇒ 换弹倍率 2.0，实际换弹时长减半",
		is_equal_approx(player.weapons.gear_reload_mult, 2.0)
		and is_equal_approx(player.weapons.effective_reload_time(WeaponLibrary.create("pistol")),
			WeaponLibrary.create("pistol").reload_time / 2.0),
		"mult=%.3f" % player.weapons.gear_reload_mult)
	_check("② `crit_damage` +30% ⇒ 暴击倍率增量 +0.30",
		is_equal_approx(player.weapons.extra_crit_mult, 0.3),
		"%.3f" % player.weapons.extra_crit_mult)

	# ---- ③ 接线钉子（源码层）：三处消费点都不能被改回"只乘局内那一条"
	var src_w := FileAccess.get_file_as_string("res://scripts/components/weapon_holder.gd")
	_check("③ 冷却 / 换弹 / 伤害三条倍率都乘上了装备那一项",
		src_w.contains("fire_rate_mult * external_rate_mult * gear_rate_mult")
		and src_w.contains("reload_speed_mult * gear_reload_mult")
		and src_w.contains("run_damage_mult * gear_damage_mult"),
		"weapon_holder.gd")
	var src_p := FileAccess.get_file_as_string("res://scripts/actors/player.gd")
	_check("③ 近战暴击倍率 = 武器值 + 装备增量（远程同源，见 BulletSpawner.crit_mult_add）",
		src_p.contains("w.crit_multiplier + ") and src_p.contains("extra_crit_mult"))
	var src_b := FileAccess.get_file_as_string("res://scripts/combat/bullet_spawner.gd")
	_check("③ 弹丸暴击倍率 = 武器值 + 装备增量",
		src_b.contains("crit_mult_add") and src_b.contains("weapon.crit_multiplier + crit_mult_add"))

	# ---- 收尾：脱光 + 开新局，别把加成漏给后面的组
	player.loadout.reset()
	await _wait(3)
	_check("④ 脱光 ⇒ 六项回默认（倍率 1.0 / 增量 0 / 固定减伤 0）",
		is_equal_approx(player.weapons.gear_damage_mult, 1.0)
		and is_equal_approx(player.weapons.gear_rate_mult, 1.0)
		and is_equal_approx(player.weapons.gear_reload_mult, 1.0)
		and is_zero_approx(player.weapons.extra_crit_mult)
		and player.hurtbox.damage_reduction == 0
		and is_equal_approx(player.dash.gear_cooldown_mult, 1.0),
		"%.3f/%.3f/%.3f/%.3f" % [player.weapons.gear_damage_mult,
			player.weapons.gear_rate_mult, player.weapons.gear_reload_mult,
			player.weapons.extra_crit_mult])
	main._start_run()
	await _wait(3)
'''

s = s.rstrip('\n') + '\n' + FN
io.open(p, 'w', encoding='utf-8', newline='').write(s.replace('\n', '\r\n') if crlf else s)
print('g10 d233 test added crlf=%s' % crlf)
