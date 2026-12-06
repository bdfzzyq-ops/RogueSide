## 【`D-237`】武士角色：主动「会心一击」（冲刺斩）+ 被动「久经磨练」（按伤害类型减伤 / 受伤后增伤）。
##
## 用户 2026-10-23 口径：
##   · 特质：不能用远程/法术武器，近战伤害 +60%、移速 +20%；初始血量 10；
##   · 主动「会心一击」：冲刺向鼠标（距离不超过翻滚距离），一档 CD 15s、期间 80% 减伤、
##     首个敌人 ×1.0 / 后续 ×0.5、每受一次非 DOT 伤害返 50% CD；
##     二档 CD 12.5s、期间无敌、首 ×1.5 / 后续 ×1.0、受非 DOT 伤害返全部 CD、击杀返剩余 CD 的 25%；
##   · 被动「久经磨练」：一档 受远程 −5% / 受近战 −10%；二档 −10% / −15%，且受伤后 3s 内造成伤害 +75%。
##
## 单独跑：& 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' \
##            res://tests/auto_test.tscn -- --group=g26_samurai
extends TestBase

const GROUP_ID := &"g26_samurai"


func run_all() -> void:
	await _test_data_layer()
	await _test_strike_cast()
	await _test_strike_damage()
	await _test_resist_and_refund()
	await _test_tier_two()
	await _test_training_wood()  # 【D-247】训练木剑 · 近战伤害增幅
	main.player.set_character(CharacterData.create("ranger"))
	App.save_data().character_levels["samurai"] = 1
	main._start_run()
	await _wait(3)


func _tier2(on: bool) -> void:
	App.save_data().character_levels["samurai"] = MetaProgress.MAX_LEVEL if on else 1


func _enemy_at(offset: Vector2) -> EnemyBase:
	var e := _spawn_enemy(load("res://scenes/enemy_melee.tscn"), player.global_position + offset)
	e.variant_id = &"warrior_yellow"
	e.health.reset()
	return e


func _test_data_layer() -> void:
	print("[D-237 ① 武士数据层]")
	var s := CharacterData.create("samurai")
	_check("① 初始血量 10", s.max_health == 10, "hp=%d" % s.max_health)
	_check("① 移速倍率 1.2（原位 1.06）", is_equal_approx(s.move_speed_multiplier, 1.2),
		"%.2f" % s.move_speed_multiplier)
	_check("① 近战伤害倍率 1.6", is_equal_approx(s.melee_damage_multiplier, 1.6),
		"%.2f" % s.melee_damage_multiplier)
	_check("① 主动技能 = 会心一击（strike）", s.active_skill == "strike", s.active_skill)
	_check("① 被动：受近战 −10% / 受远程 −5%",
		is_equal_approx(s.resist_melee_pct, 0.10) and is_equal_approx(s.resist_ranged_pct, 0.05),
		"%.2f / %.2f" % [s.resist_melee_pct, s.resist_ranged_pct])
	_check("① 二档增伤值 = +75%", is_equal_approx(s.rage_damage, 0.75), "%.2f" % s.rage_damage)
	_check("① 只能用近战武器", s.allowed_weapon_types == ["melee"], str(s.allowed_weapon_types))


func _test_strike_cast() -> void:
	print("[D-237 ② 会心一击：施放]")
	_tier2(false)
	player.set_character(CharacterData.create("samurai"))
	main._start_run()
	await _wait(3)
	_check("② 起始 CD 已就绪", is_equal_approx(player.active_skill_ratio(), 1.0),
		"%.2f" % player.active_skill_ratio())
	player.aim_direction = Vector2.RIGHT
	var ok := player.use_active_skill()
	_check("② dash 键 = 放会心一击（不是普通位移）", ok and player.dash.is_striking())
	_check("② 一档冲刺期间受 80% 减伤（damage_multiplier = 0.2）",
		is_equal_approx(player.health.damage_multiplier, 0.2),
		"%.2f" % player.health.damage_multiplier)
	_check("② 技能 CD = 15s（一档）", is_equal_approx(player.strike_cd_total(), 15.0),
		"%.1f" % player.strike_cd_total())
	await _wait(20)
	_check("② 冲刺结束后减伤归位", is_equal_approx(player.health.damage_multiplier, 1.0),
		"%.2f" % player.health.damage_multiplier)
	_check("② 落地后 CD 还在转（比刚放时少）",
		player.strike_cd_left() > 0.0 and player.strike_cd_left() < 15.0,
		"%.1f" % player.strike_cd_left())
	player.dash.reset()
	await _wait(2)


func _test_strike_damage() -> void:
	print("[D-237 ③ 会心一击：首个 100% / 后续 50%]")
	_tier2(false)
	player.set_character(CharacterData.create("samurai"))
	main._start_run()
	await _wait(3)
	var a := _enemy_at(Vector2(16.0, 0.0))
	var b := _enemy_at(Vector2(-16.0, 0.0))
	# 【`D-237`】杂兵只有 6 血 ⇒ 会把伤害截断（10 点也只掉 6）⇒ 抬高上限再测实扣
	for foe in [a, b]:
		foe.health.max_health = 200
		foe.health.reset()
	await _wait(2)
	var ha0 := a.health.current_health
	var hb0 := b.health.current_health
	var base := player.melee_damage_of(player.current_weapon())
	player.aim_direction = Vector2.RIGHT
	player.use_active_skill()
	await _wait(6)
	var da := ha0 - a.health.current_health
	_check("③ 第一个敌人受手持武器 100%% 伤害（%d 点）" % base,
		is_equal_approx(da, float(base)), "实扣 %.0f" % da)
	var db := hb0 - b.health.current_health
	_check("③ 后续敌人只受 50% 伤害", is_equal_approx(db, round(float(base) * 0.5)),
		"实扣 %.0f（期望 %.0f）" % [db, round(float(base) * 0.5)])
	a.queue_free()
	b.queue_free()
	player.dash.reset()
	await _wait(2)


func _test_resist_and_refund() -> void:
	print("[D-237 ④ 被动减伤 + 受击返 CD]")
	_tier2(false)
	player.set_character(CharacterData.create("samurai"))
	main._start_run()
	await _wait(3)
	# 武士只有 10 血 ⇒ 100 点两发会直接打死玩家（`_on_damaged` 在 DEAD 时提前 return，
	# 后面的返 CD 就测不到了）。先把上限抬高，只验减伤链。
	player.health.max_health = 400
	player.health.reset()
	player.hurtbox.damage_kind_resist = {
		DamageKind.Kind.MELEE: 0.10,
		DamageKind.Kind.PROJECTILE_INTERCEPTABLE: 0.05,
		DamageKind.Kind.LASER: 0.05,
	}
	player.hurtbox.damage_reduction = 0
	player.hurtbox.damage_reduction_percent = 0.0
	player.hurtbox.damage_reduction_pool = 0.0
	player.hurtbox.apply_damage(100, Vector2.ZERO, false, 0.0, DamageKind.Kind.MELEE)
	_check("④ 近战伤害 −10%（100 ⇒ 90）", player.hurtbox.last_dealt_amount == 90,
		"dealt=%d" % player.hurtbox.last_dealt_amount)
	player.hurtbox.apply_damage(100, Vector2.ZERO, false, 0.0, DamageKind.Kind.PROJECTILE_INTERCEPTABLE)
	_check("④ 远程伤害 −5%（100 ⇒ 95）", player.hurtbox.last_dealt_amount == 95,
		"dealt=%d" % player.hurtbox.last_dealt_amount)
	# 受击返 CD：先放一次让 CD 转起来
	player.aim_direction = Vector2.RIGHT
	player.use_active_skill()
	await _wait(40)  # 等受击无敌过去，否则这次伤害会被 i-frames 吃掉、不发 damaged 信号
	var cd0 := player.strike_cd_left()
	player.hurtbox.apply_damage(1, Vector2.ZERO, false, 0.0, DamageKind.Kind.MELEE)
	_check("④ 一档：受非 DOT 伤害返 50%% 剩余 CD（%.1f ⇒ %.1f）" % [cd0, player.strike_cd_left()],
		absf(player.strike_cd_left() - cd0 * 0.5) < 0.2, "%.1f" % player.strike_cd_left())
	var cd1 := player.strike_cd_left()
	player.hurtbox.apply_damage(1, Vector2.ZERO, false, 0.0, DamageKind.Kind.DOT)
	_check("④ DOT 伤害不返 CD", is_equal_approx(player.strike_cd_left(), cd1),
		"%.1f → %.1f" % [cd1, player.strike_cd_left()])
	player.dash.reset()
	await _wait(2)


func _test_tier_two() -> void:
	print("[D-237 ⑤ 二档：无敌 / 全返 / 击杀返 25% / 受伤后增伤]")
	_tier2(true)
	player.set_character(CharacterData.create("samurai"))
	main._start_run()
	await _wait(3)
	_check("⑤ 二档 CD = 12.5s", is_equal_approx(player.strike_cd_total(), 12.5),
		"%.1f" % player.strike_cd_total())
	var e := _enemy_at(Vector2(16.0, 0.0))
	await _wait(2)
	# 同上：伤害可能超过杂兵上限
	e.health.max_health = 200
	e.health.reset()
	var hp0 := e.health.current_health
	var base := player.melee_damage_of(player.current_weapon())
	player.aim_direction = Vector2.RIGHT
	player.use_active_skill()
	_check("⑤ 二档冲刺期间无敌（damage_multiplier = 0）",
		is_equal_approx(player.health.damage_multiplier, 0.0),
		"%.2f" % player.health.damage_multiplier)
	await _wait(6)
	var dealt := hp0 - e.health.current_health
	_check("⑤ 二档首个敌人 ×1.5", is_equal_approx(dealt, round(float(base) * 1.5)),
		"实扣 %.0f（期望 %.0f）" % [dealt, round(float(base) * 1.5)])
	await _wait(20)
	var cd0 := player.strike_cd_left()
	player.hurtbox.apply_damage(1, Vector2.ZERO, false, 0.0, DamageKind.Kind.MELEE)
	_check("⑤ 二档：受非 DOT 伤害返全部 CD", is_equal_approx(player.strike_cd_left(), 0.0),
		"%.1f → %.1f" % [cd0, player.strike_cd_left()])
	await _wait(2)  # `_apply_loadout_stats()` 每帧重写倍率 ⇒ 等一帧再读
	_check("⑤ 二档：受伤后 3s 增伤计时启动（+75% 倍率）",
		player.rage_left() > 0.0 and is_equal_approx(player.weapons.rage_damage_mult, 1.75),
		"rage=%.1f mult=%.2f" % [player.rage_left(), player.weapons.rage_damage_mult])
	if is_instance_valid(e):
		e.queue_free()
	player.dash.reset()
	await _wait(2)


# ================================================================ D-247 训练木剑
func _test_training_wood() -> void:
	print("[D-247 训练木剑 · 近战伤害增幅]")
	var w := WeaponLibrary.create("training_wood")
	_check("① 训练木剑存在且是刀类（melee / 近战）",
		w != null and String(w.type_tag) == "melee" and w.kind == WeaponData.Kind.MELEE,
		str(w))
	_check("① 训练木剑比「刀」低一档（伤害 %d < %d）" % [w.damage, WeaponLibrary.create("katana").damage],
		w.damage < WeaponLibrary.create("katana").damage, "dmg=%d" % w.damage)
	_check("① 武士初始武器 = 训练木剑",
		String(CharacterData.create("samurai").base_weapon_id) == "training_wood",
		String(CharacterData.create("samurai").base_weapon_id))

	# 装上木剑，命中同一只木桩木桩，看叠加
	main.player.set_character(CharacterData.create("samurai"))
	await _wait(2)
	player.weapons.equip(0, w)
	await _wait(2)
	# ⚠ 别的通道（会心一击的怒、聚精会神、三选一、装备）都会乘进 `_melee_multiplier_for()`，
	# 本用例只量「近战伤害增幅」⇒ 先把它们清零，否则断言的是乘积不是这一项。
	player._rage_left = 0.0
	player.set("_focus_left", 0.0)
	player.set("_focus_cd", 0.0)
	player.run_melee_damage_mult = 1.0
	player.weapons.run_damage_mult = 1.0
	player.weapons.gear_damage_mult = 1.0
	player.weapons.rage_damage_mult = 1.0
	player.weapons.damage_vs_goblin_mult = 1.0
	await _wait(2)
	_check("② 增幅初始为 0", is_zero_approx(player.melee_amp()), "amp=%.2f" % player.melee_amp())

	var e := _enemy_at(Vector2(30.0, 0.0))
	await _wait(2)
	var hp0: float = e.health.current_health
	# 直接调用结算回调（等价于「命中一次」）：每次 +1%
	for i in 10:
		player._melee_multiplier_for(e.hurtbox)
	_check("② 命中 10 次 ⇒ 增幅 10%%（每次 +1%%）", is_equal_approx(player.melee_amp(), 0.10),
		"amp=%.3f" % player.melee_amp())
	player.weapons.rage_damage_mult = 1.0
	var mult := player._melee_multiplier_for(e.hurtbox)
	_check("② 第 11 次：倍率 = 1.11（含本次，上限前）",
		absf(mult - 1.11) < 0.02, "mult=%.3f amp=%.3f" % [mult, player.melee_amp()])

	# 打满上限：+100% 封顶，不无限涨
	for i in 200:
		player._melee_multiplier_for(e.hurtbox)
	player.weapons.rage_damage_mult = 1.0
	_check("② 封顶 +100%%（mult 最多 2.0）",
		is_equal_approx(player.melee_amp(), 1.0) and absf(player._melee_multiplier_for(e.hurtbox) - 2.0) < 0.001,
		"amp=%.3f" % player.melee_amp())

	# 换别的近战武器 ⇒ 不叠加
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	await _wait(2)
	var amp_before := player.melee_amp()
	player._melee_multiplier_for(e.hurtbox)
	_check("③ 拿「刀」时不再叠加（单把武器特例）",
		is_equal_approx(player.melee_amp(), amp_before), "amp=%.3f" % player.melee_amp())

	# 开新局清零
	main._start_run()
	await _wait(3)
	_check("④ 开新局 ⇒ 增幅回 0", is_zero_approx(player.melee_amp()), "amp=%.2f" % player.melee_amp())
	if is_instance_valid(e):
		e.queue_free()
	await _wait(2)
