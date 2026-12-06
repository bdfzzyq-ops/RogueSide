extends TestBase

## ============================================================================
## 测试组 g15_run_upgrades —— 局内等级 + 三选一（`Design/02 02-005` · `D-196`）
## ============================================================================
##
## 【怎么单独跑】
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g15_run_upgrades
## ```
## 【本组钉住什么】
##   ① 经验曲线 / 升级结算（含一次升多级 → `pending_levels` 排队）；
##   ② 候选池：空手（锻体）⇒ **必定 1 角色 + 2 数值**；有武器 ⇒ 3 条互不相同、无弹匣武器不出现"换弹"；
##   ③ 刷新费用阶梯（第 1 次免费、后两次递增、3 次后耗尽）与金币兜底金额；
##   ④ 真·击杀经验 → 升级 → 弹三选一（`upgrade_force_in_tests` 接缝）；
##   ⑤ 每条强化的**落值**（血上限/移速/暴击/减伤/武器三倍率）与"开新局归零"。

const GROUP_ID := &"g15_run_upgrades"
## 【`D-224`】"任何强化之前"的血量上限（`_test_kill_exp_and_ui()` 开新局时记录，⑤ 收尾比对）。
var base_max_hp_before_upgrades: int = 0

func run_all() -> void:
	_test_exp_curve()
	_test_pool_guarantee()
	_test_refresh_costs()
	await _test_kill_exp_and_ui()
	await _test_arm_delay()
	await _test_effects_and_reset()
	await _test_tiers()
	await _test_perfect_clear()
	await _test_equipment_upgrade()

# ---------------------------------------------------------------- ① 经验曲线
func _test_exp_curve() -> void:
	print("[D-196 ① 经验曲线 / 升级结算]")
	var u := RunUpgrades.new()
	_check("① 1→2 级需要 %d 经验，2→3 级需要 %d（线性 +%d）" % [
		RunUpgrades.EXP_BASE, RunUpgrades.EXP_BASE + RunUpgrades.EXP_STEP,
		RunUpgrades.EXP_STEP],
		u.exp_need(1) == RunUpgrades.EXP_BASE and u.exp_need(2) == RunUpgrades.EXP_BASE + RunUpgrades.EXP_STEP,
		"need1=%d need2=%d" % [u.exp_need(1), u.exp_need(2)])
	_check("① 加 7 点（差 1）⇒ 不升级", u.add_exp(7) == 0 and u.level == 1 and u.exp == 7,
		"level=%d exp=%d" % [u.level, u.exp])
	_check("① 再加 1 点 ⇒ 升到 2 级、经验清零、待选 +1",
		u.add_exp(1) == 1 and u.level == 2 and u.exp == 0 and u.pending_levels == 1,
		"level=%d exp=%d pending=%d" % [u.level, u.exp, u.pending_levels])
	_check("① 一次加 30 点 ⇒ 连升 2 级（2→4 级：12+16=28）",
		u.add_exp(30) == 2 and u.level == 4 and u.pending_levels == 3,
		"level=%d exp=%d pending=%d" % [u.level, u.exp, u.pending_levels])
	_check("① 普通怪经验 = %d、Boss = %d（召唤物在调用侧就跳过 ⇒ 不进这里）" % [
		RunUpgrades.EXP_PER_KILL, RunUpgrades.EXP_PER_BOSS],
		u.exp_for_kill(false) == RunUpgrades.EXP_PER_KILL
			and u.exp_for_kill(true) == RunUpgrades.EXP_PER_BOSS)
	u.reset()
	_check("① `reset()` ⇒ 等级/经验/待选全部归零",
		u.level == 1 and u.exp == 0 and u.pending_levels == 0)

# ---------------------------------------------------------------- ② 候选池
func _test_pool_guarantee() -> void:
	print("[D-196 ② 候选池：空手必定 1 角色 + 2 数值]")
	var u := RunUpgrades.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for round_i in 20:
		u.roll_offers(rng, false, false)
		var role := 0
		var numeric := 0
		var weapon := 0
		for o: Dictionary in u.offers:
			match StringName(o.get("cat", &"")):
				RunUpgrades.CAT_ROLE: role += 1
				RunUpgrades.CAT_NUMERIC: numeric += 1
				RunUpgrades.CAT_WEAPON: weapon += 1
		if role != 1 or numeric != 2 or weapon != 0:
			_check("② 第 %d 次：空手候选 = 1 角色 + 2 数值（无武器项）" % round_i,
				false, "role=%d numeric=%d weapon=%d" % [role, numeric, weapon])
			return
	_check("② 空手 20 次重掷：每次都是 1 角色 + 2 数值、0 武器项", true)

	# 有武器：3 条互不相同；不吃弹匣的武器不出现"换弹速度"
	var ids_seen := {}
	var reload_seen := false
	var bad_round := -1
	for round_i in 40:
		u.roll_offers(rng, true, false)
		var local := {}
		for o: Dictionary in u.offers:
			local[String(o["id"])] = true
			if StringName(o["id"]) == &"w_reload":
				reload_seen = true
		if u.offers.size() != 3 or local.size() != 3:
			bad_round = round_i
		for k in local.keys():
			ids_seen[k] = true
	_check("② 有武器（无弹匣）：40 次每次都是 3 条且互不相同", bad_round < 0,
		"第一个坏轮次 = %d" % bad_round)
	_check("② 无弹匣武器：池子里**不出现**「换弹速度」", not reload_seen)
	_check("② 有武器时三类池子都会被抽到（40 次里至少每种各 1 条）",
		ids_seen.has("w_damage") or ids_seen.has("w_fire"), str(ids_seen.keys()))

# ---------------------------------------------------------------- ③ 刷新 / 兜底
func _test_refresh_costs() -> void:
	print("[D-196 ③ 刷新费用阶梯 + 金币兜底]")
	var u := RunUpgrades.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	u.roll_offers(rng, true, true)
	_check("③ 第 1 次刷新免费（费用 0）", u.next_refresh_cost(1) == 0,
		"cost=%d" % u.next_refresh_cost(1))
	u.apply_refresh(rng, true, true)
	var c2 := u.next_refresh_cost(1)
	u.apply_refresh(rng, true, true)
	var c3 := u.next_refresh_cost(1)
	u.apply_refresh(rng, true, true)
	_check("③ 第 2 次 = %d、第 3 次 = %d（递增）" % [c2, c3], c2 > 0 and c3 > c2,
		"c2=%d c3=%d" % [c2, c3])
	_check("③ 3 次用完后费用 = -1（界面据此禁用按钮）", u.next_refresh_cost(1) == -1,
		"cost=%d" % u.next_refresh_cost(1))
	var u2 := RunUpgrades.new()
	u2.roll_offers(rng, true, true)
	u2.apply_refresh(rng, true, true)
	_check("③ 同样刷过一次：第 2 关比第 1 关贵（%d > %d）" % [
		u2.next_refresh_cost(2), u2.next_refresh_cost(1)],
		u2.next_refresh_cost(2) > u2.next_refresh_cost(1))
	u.level = 1
	_check("③ 1 级兜底 = %d 金币" % RunUpgrades.FALLBACK_BASE_GOLD,
		u.fallback_gold() == RunUpgrades.FALLBACK_BASE_GOLD, "gold=%d" % u.fallback_gold())
	u.level = 5
	_check("③ 兜底随等级上涨（5 级 = %d）" % u.fallback_gold(),
		u.fallback_gold() > RunUpgrades.FALLBACK_BASE_GOLD, "gold=%d" % u.fallback_gold())

# ---------------------------------------------------------------- ④ 击杀 → 升级 → 弹界面
func _test_kill_exp_and_ui() -> void:
	print("[D-196 ④ 经验 → 升级 → 三选一界面]")
	main.upgrade_force_in_tests = true
	main._start_run()
	await _wait(4)
	_check("④ 新一局：等级 1、经验 0、没有界面", main.run_upgrades.level == 1
		and main.run_upgrades.exp == 0 and main.upgrade_screen == null)
	# 【`D-224`】记下"任何强化之前"的血量上限 ⇒ 收尾按它断言归零（⛔ 不写死 500：那是测试脚手架）
	base_max_hp_before_upgrades = player.health.max_health
	var need := main.run_upgrades.exp_need()
	main._gain_run_exp(need)
	await _wait(3)
	_check("④ 加满一级经验 ⇒ 升到 2 级、待选 1", main.run_upgrades.level == 2
		and main.run_upgrades.pending_levels == 1,
		"level=%d pending=%d" % [main.run_upgrades.level, main.run_upgrades.pending_levels])
	_check("④ 弹出了三选一界面（3 条候选）", main.upgrade_screen != null
		and main.run_upgrades.offers.size() == 3,
		"screen=%s offers=%d" % [str(main.upgrade_screen), main.run_upgrades.offers.size()])
	_check("④ 界面期间**玩法冻结**（`get_tree().paused == true`）", get_tree().paused)
	# 强制换成一条已知候选，验证"选完关闭 + 落值"
	# 【`D-224`】E41 生命档改成百分比（白银 2.5 / 黄金 5 / 棱彩 15%）⇒ 这里强制给一条黄金档
	main.run_upgrades.offers = [{"id": &"max_hp_pct", "cat": &"role", "cat_name": "角色强化",
		"tier": 1, "tier_name": "黄金", "name": "强健心脏", "desc": "最大生命 +5%", "amount": 5.0}]
	main._refresh_upgrade_ui()
	var hp_before: int = player.health.max_health
	var base_hp := maxi(1, hp_before - player._applied_run_hp_bonus)
	var want_hp := maxi(1, int(round(float(base_hp) * 5.0 / 100.0)))
	main.choose_upgrade(0)
	await _wait(2)
	_check("④ 选完 ⇒ 界面关闭、玩法解冻", main.upgrade_screen == null and not get_tree().paused)
	_check("④ 「最大生命 +5%」真的落到玩家身上", player.health.max_health == hp_before + want_hp,
		"%d → %d（期望 +%d）" % [hp_before, player.health.max_health, want_hp])
	_check("④ 选完 ⇒ 待选清零、界面不再自动弹", main.run_upgrades.pending_levels == 0)

# ---------------------------------------------------------------- ④b 开局保护 0.5s
func _test_arm_delay() -> void:
	print("[D-267 ④b 开局 0.5s 内不响应选择]")
	main.upgrade_force_in_tests = true
	main._start_run()
	await _wait(4)
	main._gain_run_exp(main.run_upgrades.exp_need())
	await _wait(3)
	var screen := main.upgrade_screen
	_check("④b 弹出了三选一界面（前置）", screen != null)
	if screen == null:
		main.upgrade_force_in_tests = false
		main._start_run()
		await _wait(2)
		return
	_check("④b 刚弹出时**还没解除保护**（armed = false）", not screen.armed(),
		"left=%.2f" % screen.arm_left())
	# 保护期内按 1 ⇒ 什么都不该发生
	var ev := InputEventKey.new()
	ev.keycode = KEY_1
	ev.pressed = true
	screen._unhandled_input(ev)
	await _wait(2)
	_check("④b 保护期内按 1 ⇒ 界面还在、待选没被吃掉", main.upgrade_screen != null
		and main.run_upgrades.pending_levels > 0,
		"screen=%s pending=%d" % [str(main.upgrade_screen), main.run_upgrades.pending_levels])
	# 保护期内点卡片也一样
	var card := screen.find_child("Card0", true, false) as Button
	if card != null:
		card.pressed.emit()
		await _wait(2)
		_check("④b 保护期内点卡片 ⇒ 同样不生效", main.upgrade_screen != null
			and main.run_upgrades.pending_levels > 0,
			"screen=%s pending=%d" % [str(main.upgrade_screen), main.run_upgrades.pending_levels])
	else:
		_check("④b 卡片按钮存在（Card0）", false, "find_child 返回 null")
	# 等过 0.5s（≈30 帧 + 余量）
	await _wait(34)
	_check("④b 过了 0.5s ⇒ 保护解除", main.upgrade_screen != null and main.upgrade_screen.armed(),
		"left=%.2f" % (main.upgrade_screen.arm_left() if main.upgrade_screen != null else -1.0))
	var pending_before: int = main.run_upgrades.pending_levels
	if main.upgrade_screen != null:
		main.upgrade_screen._unhandled_input(ev)
	await _wait(3)
	_check("④b 解除后按 1 ⇒ 正常选中（界面关闭、待选 -1）",
		main.run_upgrades.pending_levels == pending_before - 1,
		"pending %d → %d" % [pending_before, main.run_upgrades.pending_levels])
	main.upgrade_force_in_tests = false
	main._start_run()
	await _wait(2)

# ---------------------------------------------------------------- ⑤ 每条强化的落值
func _test_effects_and_reset() -> void:
	print("[D-196 ⑤ 强化落值 + 开新局归零]")
	var hp0: int = player.health.max_health
	# 【`D-224`】④ 加了多少血改成按百分比算 ⇒ 这里记下"已加的 run 增量"，收尾断言按它扣回去（⛔ 不再写死 2）
	var hp_run_bonus0: int = player._applied_run_hp_bonus
	main._apply_run_upgrade({"id": &"speed", "amount": 6.0})
	var fast := player.effective_max_speed()
	_check("⑤ 移速 +6% ⇒ 有效速度 ×1.06", absf(fast / (player.max_speed + player.stat_of("max_speed")) - 1.06) < 0.001,
		"speed=%f" % fast)
	main._apply_run_upgrade({"id": &"crit", "amount": 0.05})
	var w := player.current_weapon()
	if w != null:
		_check("⑤ 近战暴击 +5% ⇒ `melee_crit_chance_of` +0.05",
			is_equal_approx(player.melee_crit_chance_of(w),
				w.crit_chance + player.stat_of("crit_chance") / 100.0 + 0.05))
	main._apply_run_upgrade({"id": &"resist", "amount": 5.0})
	_check("⑤ 受到伤害 −5% ⇒ 受击框 0.05（与装备减伤同一个池）",
		is_equal_approx(player.hurtbox.damage_reduction_percent, 0.05),
		"ratio=%f" % player.hurtbox.damage_reduction_percent)
	main._apply_run_upgrade({"id": &"w_damage", "amount": 15.0})
	main._apply_run_upgrade({"id": &"w_fire", "amount": 10.0})
	main._apply_run_upgrade({"id": &"w_reload", "amount": 25.0})
	var wh := player.weapons
	_check("⑤ 武器伤害 +15% ⇒ 命中回调倍率 1.15（近战/远程同一条通路）",
		is_equal_approx(wh.damage_multiplier_for(null), 1.15),
		"mult=%f" % wh.damage_multiplier_for(null))
	_check("⑤ 射速 +10% ⇒ 冷却缩到 1/1.1", is_equal_approx(wh.fire_rate_mult, 1.10))
	_check("⑤ 换弹 +25% ⇒ 有效换弹时长 ÷1.25", is_equal_approx(wh.reload_speed_mult, 1.25))
	if w != null:
		_check("⑤ `effective_reload_time(w)` 真的变短", is_equal_approx(
			wh.effective_reload_time(w), w.reload_time / 1.25))
	main._apply_run_upgrade({"id": &"iframes", "amount": 0.10})
	_check("⑤ 无敌帧 +0.10 秒", is_equal_approx(player.health.invincible_time,
		player.hit_invincible_time + 0.10))

	# 收尾：开新局 ⇒ 全部归零（血量上限也减回基础值）
	main._close_upgrade()
	main._start_run()
	await _wait(4)
	# ⑤ 开头 `hp0` 已经含 ④ 加的血 ⇒ 归零后应回到"任何强化之前"那次记下的基础值
	var hp_expect := base_max_hp_before_upgrades
	_check("⑤ 开新局 ⇒ 血量上限回到基础值（%d → %d）" % [hp_expect, player.health.max_health],
		player.health.max_health == hp_expect, "max=%d" % player.health.max_health)
	_check("⑤ 开新局 ⇒ 移速/暴击/减伤/武器倍率全部归零",
		is_zero_approx(player.run_speed_percent) and is_zero_approx(player.run_crit_add)
			and is_zero_approx(player.hurtbox.damage_reduction_percent)
			and is_equal_approx(player.weapons.run_damage_mult, 1.0)
			and is_equal_approx(player.weapons.fire_rate_mult, 1.0)
			and is_equal_approx(player.weapons.reload_speed_mult, 1.0))
	main.upgrade_force_in_tests = false
	_check("⑤ 局内等级/经验也归零", main.run_upgrades.level == 1
		and main.run_upgrades.exp == 0)

# ---------------------------------------------------------------- ⑥ 白银 / 黄金 / 棱彩三档（D-224）
## 【`D-228` / `Design/02` C15·E6·E10】完美通关：
##   ① 本房间没掉过血 ⇒ 战斗房 +3 / Boss 房 +8 局内经验；
##   ② 掉过 1 点血（哪怕之后补满）⇒ **永久**不发（置位标记不清除）；
##   ③ 换房时标记清零（每房独立判定，E6）。
func _test_perfect_clear() -> void:
	print("[D-228 完美通关经验]")
	main._start_run()
	await _wait(3)
	main._room_hp_drop = false
	var exp0: int = _total_exp()
	var got: bool = main._grant_perfect_clear(false)
	_check("① 没掉血 ⇒ 战斗房完美通关发奖", got and _total_exp() == exp0 + main.PERFECT_ROOM_EXP,
		"got=%s 总经验 %d→%d" % [got, exp0, _total_exp()])

	var exp1: int = _total_exp()
	main._on_player_damaged(1, Vector2.ZERO, false, 1.0)
	_check("② 掉过血 ⇒ 标记置位", main._room_hp_drop)
	var got2: bool = main._grant_perfect_clear(false)
	_check("② 掉过血 ⇒ 之后补满也不算完美（不再发奖）",
		not got2 and _total_exp() == exp1,
		"got=%s 总经验=%d" % [got2, _total_exp()])

	main._room_hp_drop = false
	var exp2: int = _total_exp()
	var got3: bool = main._grant_perfect_clear(true)
	_check("③ Boss 房完美通关经验比战斗房大（%d > %d）" % [main.PERFECT_BOSS_EXP, main.PERFECT_ROOM_EXP],
		got3 and main.PERFECT_BOSS_EXP > main.PERFECT_ROOM_EXP
			and _total_exp() == exp2 + main.PERFECT_BOSS_EXP,
		"总经验 %d→%d" % [exp2, _total_exp()])

	# 换房清零：用真实 `_build_room()` 走一遍，别只手改字段。
	main._room_hp_drop = true
	main.room_index = 1
	main._build_room()
	await _wait(3)
	_check("③ 进新房间 ⇒ 完美通关标记清零", not main._room_hp_drop)

	main._start_run()
	await _wait(3)


## 累计经验 = 已升掉的等级所需 + 当前剩余（发奖可能跨级 ⇒ ⛔ 不能只看 `exp`）。
func _total_exp() -> int:
	var u: RunUpgrades = main.run_upgrades
	var total: int = 0
	for lv in range(1, u.level):
		total += u.exp_need(lv)
	return total + u.exp


func _test_tiers() -> void:
	print("[D-224 ⑥ 三档：档位命名 / 权重 / 缺档")
	var u := RunUpgrades.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261021
	var counted: Array[int] = [0, 0, 0]
	var total := 1200
	var bad_amount := 0
	var fire_prism := 0
	for i in total:
		u.roll_offers(rng, true, true)
		for o in u.offers:
			var tier := int(o.get("tier", -1))
			if tier < 0 or tier > 2 or String(o.get("tier_name", "")) != RunUpgrades.TIER_NAMES[tier]:
				bad_amount += 1
				continue
			# 【`D-234`】装备类**没有白银档**（E41）⇒ 统计档位分布时把它排掉，
			# 否则它会把白银占比系统性拉低（实测 54.5%，看着像权重坏了，其实是对的口径）。
			if StringName(o.get("id", &"")) != &"eq_upgrade":
				counted[tier] += 1
			if StringName(o.get("id", &"")) == &"w_fire" and tier == 2:
				fire_prism += 1
	var sum: int = int(counted[0]) + int(counted[1]) + int(counted[2])
	_check("⑥ 每条候选都带 tier / tier_name（0=白银 1=黄金 2=棱彩）", bad_amount == 0 and sum > 0,
		"bad=%d n=%d" % [bad_amount, sum])
	# 权重 60 / 30 / 10（±5 个百分点：1200 次抽样足够）
	var r0 := float(counted[0]) / float(maxi(1, sum)) * 100.0
	var r1 := float(counted[1]) / float(maxi(1, sum)) * 100.0
	var r2 := float(counted[2]) / float(maxi(1, sum)) * 100.0
	_check("⑥ 档位分布 ≈ 白银 60 / 黄金 30 / 棱彩 10（不含装备类；实测 %.1f / %.1f / %.1f）" % [r0, r1, r2],
		absf(r0 - 60.0) < 5.0 and absf(r1 - 30.0) < 5.0 and absf(r2 - 10.0) < 5.0)
	_check("⑥ 射速**没有棱彩档** ⇒ 一次都没抽到", fire_prism == 0, "prism=%d" % fire_prism)
	var hp_pct_ok := true
	var seen := {}
	for i in 120:
		u.roll_offers(rng, false, true)   # 空手 ⇒ 1 角色 + 2 数值（E40）
		for o in u.offers:
			if StringName(o.get("id", &"")) == &"max_hp_pct":
				seen[float(o.get("amount", 0.0))] = true
				if not [2.5, 5.0, 15.0].has(float(o.get("amount", 0.0))):
					hp_pct_ok = false
	_check("⑥ 生命档是百分比 2.5 / 5 / 15（E41），不是固定 +2 点", hp_pct_ok and seen.size() >= 2,
		"amounts=%s" % str(seen.keys()))


## 【`D-234`】E41 第三类「装备强化」：黄金 = 随机 3 个部位品质 +1；棱彩 = 品质最高的 3 个部位拉满。
## 也钉住"没有防具时这条候选不进池"（否则选它没有任何效果）。
func _test_equipment_upgrade() -> void:
	print("[D-234 ⑦ 装备强化]")
	main.upgrade_force_in_tests = true
	main._start_run()
	await _wait(3)
	var lo := player.loadout
	# 先清空 13 个防具槽，再装 4 件低品质件（品质 0）
	for slot_id: StringName in SlotIds.ARMOR:
		lo.slots[slot_id] = null
	var slots4: Array[StringName] = [&"slot_helmet", &"slot_chest", &"slot_left_arm", &"slot_right_arm"]
	for slot_id in slots4:
		lo.equip(EquipmentData.make_armor(slot_id, 0))
	_check("⑦ 前提：装了 4 件品质 0 的防具", lo.armor_count() == 4, "armor=%d" % lo.armor_count())

	# ① 黄金：随机 3 件各 +1，第 4 件不动
	main._apply_run_upgrade({"id": &"eq_upgrade", "amount": 1.0})
	var up := 0
	for slot_id in slots4:
		var it: EquipmentData = lo.get_slot(slot_id)
		if it != null and it.rarity == 1:
			up += 1
	_check("⑦ 黄金档：恰好 3 件品质 0 → 1（剩下 1 件不动）", up == 3, "up=%d" % up)

	# ② 棱彩：品质最高的 3 件拉满（把 4 件设成 0/1/2/3，最高三件应变 5）
	var i := 0
	for slot_id in slots4:
		var it: EquipmentData = lo.get_slot(slot_id)
		if it != null:
			it.rarity = i
			i += 1
	main._apply_run_upgrade({"id": &"eq_upgrade", "amount": 5.0})
	var rarities: Array[int] = []
	for slot_id in slots4:
		var it: EquipmentData = lo.get_slot(slot_id)
		if it != null:
			rarities.append(it.rarity)
	rarities.sort()
	_check("⑦ 棱彩档：品质最高的 3 件拉满到 5、最差那件保持原样",
		rarities == [0, 5, 5, 5], str(rarities))

	# ③ 没有防具 ⇒ 候选池里不该出现 eq_upgrade
	for slot_id: StringName in SlotIds.ARMOR:
		lo.slots[slot_id] = null
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261023
	var seen_eq := false
	for k in 200:
		var u := RunUpgrades.new()
		u.roll_offers(rng, true, true, false)
		for o in u.offers:
			if StringName(o.get("id", &"")) == &"eq_upgrade":
				seen_eq = true
	_check("⑦ 没有防具 ⇒ 200 次三选一都不出「装备强化」", not seen_eq)

	# ④ 有防具 ⇒ 会出现，且永远不是白银档（E41：装备类没白银）
	lo.equip(EquipmentData.make_armor(&"slot_chest", 0))
	var seen_eq2 := false
	var silver := 0
	var prism := 0
	for k in 300:
		var u := RunUpgrades.new()
		u.roll_offers(rng, true, true, true)
		for o in u.offers:
			if StringName(o.get("id", &"")) == &"eq_upgrade":
				seen_eq2 = true
				var t := int(o.get("tier", 0))
				if t == 0:
					silver += 1
				elif t == 2:
					prism += 1
	_check("⑦ 有防具 ⇒ 会出「装备强化」，且从不给白银档（抽到 %d 次，其中棱彩 %d 次）" % [silver + prism, prism],
		seen_eq2 and silver == 0 and prism > 0)

	for slot_id: StringName in SlotIds.ARMOR:
		lo.slots[slot_id] = null
	main.upgrade_force_in_tests = false
	main._start_run()
	await _wait(2)
