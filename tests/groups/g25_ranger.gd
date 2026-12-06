## 【`D-236`】游侠角色：特质（受伤无敌翻倍）/ 主动（聚精会神）/ 被动（经验老道）。
##
## 用户 2026-10-23 口径：
##   · 初始血量 6；特质：受伤后的无敌时间翻倍；
##   · 主动「聚精会神」持续 15s，按**施放时手里的武器**分两档：
##       远程 ⇒ 精准 +20%、移速 −5%、射速 +10%、换弹 +10%，受击时持续时间 −3s，CD 从技能结束后算；
##       近战 ⇒ 暴击 +25%（升级后 +30%）、移速 +5%、攻速 −5%（升级后不再减）、近战伤害 +10%（升级后 +15%）；
##       CD 10s（升级后 8s）；
##   · 被动「经验老道」：局内经验 +5%；升级后再加「用恢复品时移动不减速」「暴击后移速 +5%」。
##
## 单独跑：& 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' \
##            res://tests/auto_test.tscn -- --group=g25_ranger
extends TestBase

const GROUP_ID := &"g25_ranger"


func run_all() -> void:
	await _test_data_layer()
	await _test_trait_and_exp()
	await _test_focus_ranged()
	await _test_focus_melee()
	await _test_tier_two()
	# 收尾：换回游侠 + 开新局
	main.player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)


func _test_data_layer() -> void:
	print("[D-236 ① 游侠数据层]")
	var r := CharacterData.create("ranger")
	_check("① 初始血量 6（用户口径）", r.max_health == 6, "hp=%d" % r.max_health)
	_check("① 主动技能 = 聚精会神（不是冲刺）", r.active_skill == "focus", r.active_skill)
	_check("① 特质：无敌时间 ×2", is_equal_approx(r.invincible_multiplier, 2.0),
		"%.1f" % r.invincible_multiplier)
	_check("① 被动：局内经验 +5%", is_equal_approx(r.exp_bonus, 0.05), "%.2f" % r.exp_bonus)
	var lines := "\n".join(r.trait_lines())
	_check("① 特性文案里有特质与被动（选人界面要显示）",
		lines.contains("无敌时间") and lines.contains("局内经验"), lines)


func _test_trait_and_exp() -> void:
	print("[D-236 ② 特质无敌 + 被动经验]")
	var p := player
	p.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)
	_check("② 游侠：Health.invincible_time = 0.5 × 2 = 1.0",
		is_equal_approx(p.health.invincible_time, p.hit_invincible_time * 2.0),
		"%.2f" % p.health.invincible_time)
	p.set_character(CharacterData.create("samurai"))
	main._start_run()
	await _wait(3)
	_check("② 武士：无敌时间仍是 1 倍（特质只属于游侠）",
		is_equal_approx(p.health.invincible_time, p.hit_invincible_time),
		"%.2f" % p.health.invincible_time)

	# 经验 +5%：10 点 ⇒ round(10 × 1.05) = 11
	p.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)
	_check("② exp_bonus_mult = 1.05", is_equal_approx(p.exp_bonus_mult(), 1.05),
		"%.3f" % p.exp_bonus_mult())
	# 1 级升 2 级要 8 点：10 × 1.05 = 10.5 ⇒ round 11 ⇒ 升到 2 级后余 3
	#（没有 +5% 时是 10 ⇒ 余 2，这条就是差别的判据）
	main._gain_run_exp(10, false)
	_check("② 10 点经验 ⇒ 实得 11（+5%）：升到 2 级后余 3（无加成为 2）",
		main.run_upgrades.level == 2 and main.run_upgrades.exp == 3,
		"lv=%d exp=%d" % [main.run_upgrades.level, main.run_upgrades.exp])
	if main.upgrade_screen != null:
		main._close_upgrade()


func _test_focus_ranged() -> void:
	print("[D-236 ③ 聚精会神：远程档]")
	var p := player
	p.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)
	p.weapons.equip(0, WeaponLibrary.create("pistol"))
	await _wait(2)

	var v: Dictionary = PlayerController.focus_values_for(true, false)
	_check("③ 远程档数值：精准 +20% / 移速 ×0.95 / 射速 ×1.10 / 换弹 ×1.10",
		is_equal_approx(float(v.get("accuracy", 0.0)), 0.20)
			and is_equal_approx(float(v.get("move", 1.0)), 0.95)
			and is_equal_approx(float(v.get("fire", 1.0)), 1.10)
			and is_equal_approx(float(v.get("reload", 1.0)), 1.10), str(v))

	var ok: bool = p.use_active_skill()
	await _wait(2)
	_check("③ 按主动 ⇒ 进入聚精会神（15s）", ok and p.focus_active() and p.focus_ranged_mode(),
		"ok=%s left=%.1f" % [str(ok), p.focus_left()])
	_check("③ 时长 = 15s", p.focus_left() > 14.0, "%.1f" % p.focus_left())
	_check("③ 远程档 ⇒ 武器倍率：射速 1.10 / 换弹 1.10 / 近战攻速不变",
		is_equal_approx(p.weapons.focus_fire_mult, 1.10)
			and is_equal_approx(p.weapons.focus_reload_mult, 1.10)
			and is_equal_approx(p.weapons.focus_melee_rate_mult, 1.0),
		"%.2f/%.2f/%.2f" % [p.weapons.focus_fire_mult, p.weapons.focus_reload_mult,
			p.weapons.focus_melee_rate_mult])
	var spd: float = p.effective_max_speed()
	_check("③ 远程档 ⇒ 移速 ×0.95（focus_move_mult）",
		is_equal_approx(p.focus_move_mult(), 0.95), "%.2f spd=%.1f" % [p.focus_move_mult(), spd])
	_check("③ 持续期间不能再按（且冷却尚未开始）",
		not p.use_active_skill() and is_zero_approx(p.focus_cd_left()), "%.2f" % p.focus_cd_left())

	# 受击 ⇒ 持续时间 −3s
	var before: float = p.focus_left()
	p.hurtbox.apply_damage(1, p.global_position, false, 0.0, DamageKind.Kind.MELEE, &"")
	await _wait(2)
	var cut: float = before - p.focus_left()
	_check("③ 受击 ⇒ 持续时间 −3s（实测 −%.2fs）" % cut, cut > 2.5 and cut < 3.6,
		"%.2f → %.2f" % [before, p.focus_left()])

	# 结束 ⇒ 冷却现在才开始，时长 10s（升级前）
	p.set("_focus_left", 0.01)
	await _wait(3)
	_check("③ 技能结束 ⇒ 冷却开始（10s）",
		not p.focus_active() and p.focus_cd_left() > 9.0, "%.2f" % p.focus_cd_left())
	_check("③ 结束后武器倍率回 1.0",
		is_equal_approx(p.weapons.focus_fire_mult, 1.0)
			and is_equal_approx(p.weapons.focus_reload_mult, 1.0),
		"%.2f/%.2f" % [p.weapons.focus_fire_mult, p.weapons.focus_reload_mult])
	_check("③ 冷却中再按不生效", not p.use_active_skill(), "%.2f" % p.focus_cd_left())


func _test_focus_melee() -> void:
	print("[D-236 ④ 聚精会神：近战档]")
	var p := player
	p.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)
	p.weapons.equip(0, WeaponLibrary.create("sword"))
	await _wait(2)

	var before: float = p.melee_crit_chance_of(p.current_weapon())
	p.set("_focus_cd", 0.0)
	var ok: bool = p.use_active_skill()
	await _wait(2)
	_check("④ 近战武器 ⇒ 近战档（不是远程档）", ok and p.focus_active() and not p.focus_ranged_mode(),
		"ok=%s ranged=%s" % [str(ok), str(p.focus_ranged_mode())])
	_check("④ 近战档 ⇒ 暴击 +25%（.25）",
		is_equal_approx(p.melee_crit_chance_of(p.current_weapon()) - before, 0.25),
		"%.2f → %.2f" % [before, p.melee_crit_chance_of(p.current_weapon())])
	_check("④ 近战档 ⇒ 攻速惩罚 ×1.05（升级前）",
		is_equal_approx(p.weapons.focus_melee_rate_mult, 1.05),
		"%.2f" % p.weapons.focus_melee_rate_mult)
	_check("④ 近战档 ⇒ 不给射击/换弹加成",
		is_equal_approx(p.weapons.focus_fire_mult, 1.0)
			and is_equal_approx(p.weapons.focus_reload_mult, 1.0),
		"%.2f/%.2f" % [p.weapons.focus_fire_mult, p.weapons.focus_reload_mult])
	_check("④ 近战档 ⇒ 移速 ×1.05", is_equal_approx(p.focus_move_mult(), 1.05),
		"%.2f" % p.focus_move_mult())
	var dmg: float = p._melee_multiplier_for(null)
	_check("④ 近战档 ⇒ 近战伤害 ×1.10", dmg >= 1.09 and dmg <= 1.11, "%.3f" % dmg)

	# 近战档没有"受击 −3s"这条
	var b2: float = p.focus_left()
	p.hurtbox.apply_damage(1, p.global_position, false, 0.0, DamageKind.Kind.MELEE, &"")
	await _wait(2)
	_check("④ 近战档受击**不**扣时长（只有远程档有这条）", b2 - p.focus_left() < 0.2,
		"%.2f → %.2f" % [b2, p.focus_left()])
	main._start_run()
	await _wait(2)


func _test_tier_two() -> void:
	print("[D-236 ⑤ 升级后（第二档）]")
	var s := App.save_data()
	var prev := int(s.character_levels.get("ranger", 1))
	s.character_levels["ranger"] = MetaProgress.MAX_LEVEL
	var p := player
	p.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)

	_check("⑤ 局外等级满 ⇒ 技能第二档", p.skill_tier_now() == 2, "tier=%d" % p.skill_tier_now())
	var v2: Dictionary = PlayerController.focus_values_for(false, true)
	# 【`D-238`】用户 2026-10-23：升级后远程档不再带 −5% 移速
	var r2: Dictionary = PlayerController.focus_values_for(true, true)
	_check("⑤ 远程档升级后：移速惩罚取消（×1.00）", is_equal_approx(float(r2.get("move", 0.0)), 1.0), str(r2))
	_check("⑤ 近战档升级后：暴击 +30% / 攻速不再惩罚 / 近战伤害 +15%",
		is_equal_approx(float(v2.get("crit", 0.0)), 0.30)
			and is_equal_approx(float(v2.get("melee_rate", 0.0)), 1.0)
			and is_equal_approx(float(v2.get("melee_dmg", 0.0)), 1.15), str(v2))
	_check("⑤ 升级后 CD 8s", is_equal_approx(p.focus_cd_total(), 8.0), "%.1f" % p.focus_cd_total())

	# 被动升级：恢复时移动不减速（把速度拉到上限，第一档会被拖慢到 0.30）
	p.velocity = Vector2(p.max_speed, 0.0)
	await _wait(2)
	var moving2: float = p.heal_rate_scale()
	_check("⑤ 恢复中移动 ⇒ 恢复速度不衰减（= 1.0；第一档是 0.30）",
		is_equal_approx(moving2, 1.0), "%.2f" % moving2)
	s.character_levels["ranger"] = 1
	var moving1: float = p.heal_rate_scale()
	_check("⑤ 对照：第一档移动中确实会被拖慢（< 0.95）", moving1 < 0.95, "%.2f" % moving1)
	s.character_levels["ranger"] = MetaProgress.MAX_LEVEL
	p.velocity = Vector2.ZERO

	# 被动升级：暴击后移速 +5%
	var base: float = p.effective_max_speed()
	p.on_crit_landed()
	_check("⑤ 暴击后移速 +5%",
		is_equal_approx(p.effective_max_speed(), base * 1.05),
		"%.1f → %.1f" % [base, p.effective_max_speed()])
	var left: float = p.get("_crit_speed_left")
	_check("⑤ 加速有持续时间（3s）", left > 2.0, "%.2f" % left)

	# 还原
	s.character_levels["ranger"] = prev
	p.set("_crit_speed_left", 0.0)
	main._start_run()
	await _wait(2)
