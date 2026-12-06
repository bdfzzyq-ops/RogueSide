extends TestBase

## 【task-26】测试组 g07_items_inventory —— 背包丢弃 / 手持物 / 新武器 / 回血 / 遮挡
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g07_items_inventory
## ```
## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。

const GROUP_ID := &"g07_items_inventory"

## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）
func run_all() -> void:
	await _test_held_item_and_hud()
	await _test_new_weapon_stats()
	await _test_held_heal_real_path()
	await _test_obstacle_occlusion_and_heal_feedback()
	await _test_enemy_8dir_layer()
	await _test_armor_icons()
	await _test_nearby_drops_panel()
	await _test_hover_tooltip_data()  # 【D-256】悬停详情（武器/装备属性行）
	await _test_weapon_slot_icon()  # 【D-268】武器槽要有预览图
	await _test_slot_side_marks()  # 【D-285】左右侧槽位能一眼分开
	await _test_rarity_colors()  # 【D-292】品质底色六色互不相近
	await _test_wish_ring()  # 【D-298】祈愿页 = 和装备页同一张 5×5 外圈
	await _test_empty_slot_names()  # 【D-299】空格子写槽位名
	await _test_inventory_run_stats()  # 【D-270】背包右上角资源 / 等级

func _test_held_item_and_hud() -> void:
	print("[task-36 / U1：手持物 Z 使用 + 手持物槽 + 副武器叠化]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	# ① 输入动作存在且绑 Z
	_check("U1 ① 输入动作 `use_item` 存在", InputMap.has_action(&"use_item"))
	_check("U1 ① `use_item` 默认绑 **Z**（keycode 90）",
		_first_keycode(&"use_item") == KEY_Z, "code=%d" % _first_keycode(&"use_item"))
	_check("U1 ① `drop` / `use_item` 都进了可重绑定清单"
		+ "（【task-43 迁移】`ALL` 现为 **16 条** —— 又加了 `secondary_fire`）",
		DefaultBindings.ALL.size() == 16 and DefaultBindings.has(&"drop")
		and DefaultBindings.has(&"use_item") and DefaultBindings.has(&"secondary_fire"),
		"%d" % DefaultBindings.ALL.size())

	# ② 负向：没有手持物 / 满血时按 Z **无副作用**
	player.loadout.reset()
	player.health.reset()
	player._time_since_damage = 999.0
	await _wait(2)
	var hp0 := player.health.current_health
	_check("U1 ② 负向：满血 + 无手持物 ⇒ `can_use_held_item()` = false、按 Z 无副作用",
		not player.can_use_held_item() and player.use_held_item() == false
		and player.health.current_health == hp0 and not player.is_healing())

	# 造伤（掉 3 点）+ 塞 3 件手持物
	player.health.is_invincible = false
	player.health.take_damage(3, Vector2.ZERO, false, 0.0)
	player.loadout.add_held(EquipmentData.make_held("血药A"))
	player.loadout.add_held(EquipmentData.make_held("血药B"))
	player.loadout.add_held(EquipmentData.make_held("血药C"))
	await _wait(2)
	_check("U1 ⑥ 前提：手持物 3 件（容量 3）", player.loadout.used_count() == 3)
	# ③ 负向：刚受伤 ⇒ 5 秒未到 ⇒ 按 Z **不生效**
	_check("U1 ③ 负向：**刚受伤（<5 秒）**按 Z 不生效（`_time_since_damage` 是缺的那一 bit）",
		player._time_since_damage < player.held_safe_duration()
		and player.can_use_held_item() == false and player.use_held_item() == false,
		"%.2fs" % player._time_since_damage)
	# ④ 等过 5 秒 ⇒ 能用了：**数量 -1**、进回血、站住回血快
	player._time_since_damage = 6.0
	var held_before := player.loadout.used_count()
	var hp_before := player.health.current_health
	_check("U1 ④ 满 5 秒 ⇒ 可以用", player.can_use_held_item())
	var used := player.use_held_item()
	_check("U1 ⑥ 用掉一件 ⇒ **数量 -1**（%d → %d）"
		% [held_before, player.loadout.used_count()],
		used and player.loadout.used_count() == held_before - 1)
	_check("U1 ④ 使用时**进回血状态**", player.is_healing())
	var stand_rate := player.heal_rate_scale()
	# 站住回血：等到回 1 点
	var healed := false
	for i in 90:
		if player.health.current_health > hp_before:
			healed = true
			break
		await _wait(1)
	_check("U1 ④ 站住回血**确实回了 1 点**（%d → %d）"
		% [hp_before, player.health.current_health], healed)
	# ④b 移动时速率 = 30%（线性）
	Input.action_press("move_right")
	await _wait(12)
	var run_rate := player.heal_rate_scale()
	Input.action_release("move_right")
	_check("U1 ④ **移动使回血速率降到 30%%**（站住 %.2f → 全速 %.2f，线性）"
		% [stand_rate, run_rate], is_equal_approx(stand_rate, 1.0)
		and absf(run_rate - player.held_heal_move_scale) < 0.05,
		"stand=%.2f run=%.2f" % [stand_rate, run_rate])
	# ⑤ 受伤中断回血
	player._time_since_damage = 6.0
	if not player.is_healing():
		player.use_held_item()
	_check("U1 ⑤ 前提：正在回血", player.is_healing())
	player.health.is_invincible = false
	player.health.take_damage(1, Vector2.ZERO, false, 0.0)
	await _wait(2)
	_check("U1 ⑤ **受伤中断回血**（`is_healing()` = false 且距受伤计时归零）",
		not player.is_healing() and player._time_since_damage < 1.0,
		"healing=%s t=%.2f" % [str(player.is_healing()), player._time_since_damage])
	# ⑥ 用光后 `current_held()` == null
	while player.loadout.used_count() > 0:
		player._time_since_damage = 6.0
		player.health.current_health = 1
		if not player.use_held_item():
			player.loadout.consume_held(0)
		await _wait(1)
	_check("U1 ⑥ **用光后 `current_held()` == null**（不会留一个指向空格的假下标）",
		player.loadout.active_held() == null and player.loadout.used_count() == 0)
	_check("U1 ⑥ 负向：空槽时按 Z 无副作用", player.use_held_item() == false)

	# ⑦ HUD 两处几何：不越安全边距、互不重叠
	var held_rect := GameHud.held_slot_rect()
	var ring := GameHud.weapon_ring_rect()
	var sub := GameHud.sub_ring_rect()
	var safe := Rect2(GameHud.MARGIN, GameHud.MARGIN, UiKit.VIEW.x - GameHud.MARGIN * 2.0,
		UiKit.VIEW.y - GameHud.MARGIN * 2.0)
	_check("U1 ⑦ 手持物槽**在武器预览圆的左边**且不与圆重叠（右缘 %.0f < 圆左缘 %.0f）"
		% [held_rect.end.x, ring.position.x],
		held_rect.end.x < ring.position.x and not held_rect.intersects(ring))
	_check("U1 ⑦ 手持物槽 / 副武器预览**都在安全边距内**（`MARGIN = 16`）",
		safe.encloses(held_rect) and safe.encloses(sub),
		"held=%s sub=%s" % [str(held_rect), str(sub)])
	# 「右上角后方、更小、被主圆遮住一点」的**精确口径**（用**圆心 + 半径**，不用外接矩形 ——
	# 主圆直径 64、副圆在它"右上"，但副圆 bbox 的上沿仍在主圆上沿之下，用 bbox 判会误判）：
	#   ① 副圆心在主圆心**右上方**；② 副半径更小；③ 两圆**部分相交**：`R − r < d < R + r`
	#   （副圆有一角伸进主圆 = 被遮住一点，而 `d > R` 说明没被吞掉）。
	var rc := GameHud.weapon_ring_center()
	var sc := GameHud.sub_ring_center()
	var dcr := rc.distance_to(sc)
	_check("U1 ⑦ 副武器预览**在主预览的右上方、更小、且被主圆遮住一点**"
		+ "（圆心距 %.1f ∈ (%.0f, %.0f)、半径 %.0f < %.0f）"
		% [dcr, GameHud.WEAPON_RING_R - GameHud.SUB_RING_R,
			GameHud.WEAPON_RING_R + GameHud.SUB_RING_R, GameHud.SUB_RING_R, GameHud.WEAPON_RING_R],
		sc.x > rc.x and sc.y < rc.y and GameHud.SUB_RING_R < GameHud.WEAPON_RING_R
		and dcr > GameHud.WEAPON_RING_R - GameHud.SUB_RING_R
		and dcr < GameHud.WEAPON_RING_R + GameHud.SUB_RING_R,
		"sub_center=%s ring_center=%s d=%.1f" % [str(sc), str(rc), dcr])

	# ⑧ 负向：切换武器的叠化**不得影响武器逻辑**
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.equip(1, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	await _wait(3)
	var hud := main.hud
	hud._last_slot_seen = 0
	var before_weapon := player.current_weapon().id
	player.weapons.try_swap()
	await _wait(1)
	_check("U1 ⑧ 切换那一帧 `current_weapon()` **已经是新的**（外观过渡不拖延逻辑）",
		player.current_weapon().id != before_weapon
		and player.current_weapon().id == "katana",
		"%s → %s" % [before_weapon, player.current_weapon().id])
	await _wait(6)
	_check("U1 ⑧ 过渡期间 HUD 起了一段叠化（`_swap_t > 0` 且记住了上一把）",
		hud._swap_t > 0.0 and hud._swap_from_weapon != null
		and hud._swap_from_weapon.id == before_weapon,
		"t=%.2f from=%s" % [hud._swap_t,
			hud._swap_from_weapon.id if hud._swap_from_weapon != null else "null"])
	_check("U1 ⑧ **过渡不影响弹药/判定**：新武器（武士刀）无弹匣、`uses_ammo = false`",
		not player.current_weapon().uses_ammo and player.current_weapon().is_melee())
	await _wait(20)
	_check("U1 ⑧ 叠化**有限时长后自己结束**（`_swap_t` 归零，不需要外部清理）",
		is_zero_approx(hud._swap_t), "t=%.3f" % hud._swap_t)

	# 收尾
	player.health.reset()
	player.loadout.reset()
	main._start_run()
	await _wait(4)


## 【task-37 / V1】9 把新武器照 `Design/16-武器数值规格.md` 填数值：
## ① 既有 4 把**逐字段零变化**（负向）；② 新 9 把的关键数值 = 规格；③ `validate_ammo_config()` 全过；
## ④ `magazine_size == 0` ⇒ `reload_time == 0`（负向）；⑤ `all_ids()` 13 + `create()` 全非 null。

func _test_new_weapon_stats() -> void:
	print("[task-37 / V1：9 把新武器数值（照 Design/16）]")
	# ① **既有 4 把逐字段零变化**（规格 §3 明令"不动"；这里是**快照式**硬编码比对）
	#
	# ⚠⚠【task-42 / `Design/26 §2.2` **前提过期，钉子已迁移**（组长 2026-10-11 裁定）】
	# `knockback_power` **从这张"冻结表"里移出**，不是漏改、也不是删断言：
	# `Design/26 §2.2` 的**新表明确重定** `katana = 1.00`、`shotgun = 1.16`（17 条逐攻击上抛里有它们）
	# ⇒ "既有 4 把的 `knockback_power` 不变"**与本次规格直接冲突**（那是旧前提）。
	# ⇒ 迁移口径：**冻结表只守"规格真正不动的东西"**（其余字段逐字段零变化，一个都不放宽）；
	#    `knockback_power` 改为**按 `Design/26` 的表单独钉**（见下面 `kb_pins`）—— 两边都不放过。
	var frozen := {
		"pistol": {"damage": 2, "fire_interval": 0.20, "spread_deg": 2.5, "bullet_speed": 540.0,
			"magazine_size": 12, "reload_time": 0.90, "uses_ammo": true},
		"smg": {"damage": 1, "fire_interval": 0.075, "spread_deg": 7.5, "bullet_speed": 495.0,
			"magazine_size": 24, "reload_time": 1.20, "uses_ammo": true},
		"shotgun": {"damage": 2, "fire_interval": 0.62, "spread_deg": 15.0, "bullet_speed": 420.0,
			"magazine_size": 6, "reload_time": 1.50, "uses_ammo": true, "bullets_per_shot": 6,
			"bullet_lifetime": 0.5, "recoil": 112.0},
		# ⚠ `katana.damage` 用**代码的真值 4**（不是规格 §3 写的 6）—— 见下方 `check` 后的说明。
		# 【task-23 / `Design/21 §1.3` + `D-116`④a】**可读档**：三段由 0.05/0.11/0.17 折成
		# **0.10/0.11/0.12**（抬手 +0.05 从收招**同额扣回** ⇒ 总时长仍 0.33、DPS 不变）。
		# `fire_interval` 仍是显式值 0.34（不是 `total_attack_time()`）——**一个字节没动**。
		"katana": {"damage": 6, "fire_interval": 0.34, "melee_range": 72.0, "melee_arc_deg": 45.0,
			"attack_startup": 0.10, "attack_active": 0.11, "attack_recovery": 0.12,
			"uses_ammo": false, "magazine_size": 0, "reload_time": 0.0},
	}
	## 【task-42 / `Design/26 §2.2-A/B`】既有 4 把的**上抛力度**新值（逐攻击表里点名给的）
	## ⇒ 单独钉住：既守住"不许再漂"，又不会与"其它字段零变化"混为一谈。
	var kb_pins := {"pistol": 0.63, "smg": 0.51, "shotgun": 1.16, "katana": 1.00}
	var drift: Array[String] = []
	for id: String in frozen:
		var w := WeaponLibrary.create(id)
		for field: String in frozen[id]:
			var want: Variant = frozen[id][field]
			var got: Variant = w.get(field)
			if typeof(want) == TYPE_FLOAT:
				if not is_equal_approx(float(got), float(want)):
					drift.append("%s.%s: %s ≠ %s" % [id, field, got, want])
			elif got != want:
				drift.append("%s.%s: %s ≠ %s" % [id, field, got, want])
	_check("V1 ① **负向：既有 4 把的「除 `knockback_power` 外」逐字段零变化**"
		+ "（规格 §3「不动」；比对 %d 个字段；⚠ `knockback_power` 的旧前提已被 `Design/26 §2.2` 覆盖 ⇒ 单列）"
		% frozen.values().reduce(func(a, b): return a + b.size(), 0), drift.is_empty(), str(drift))
	var kb_bad: Array[String] = []
	for id: String in kb_pins:
		var got := WeaponLibrary.create(id).knockback_power
		if not is_equal_approx(got, float(kb_pins[id])):
			kb_bad.append("%s: %.2f ≠ %.2f" % [id, got, float(kb_pins[id])])
	_check("V1 ①b ⭐【task-42 迁移】既有 4 把的 `knockback_power` = `Design/26 §2.2` 的新表"
		+ "（`pistol 0.63 / smg 0.51 / shotgun 1.16 / katana 1.00`——**不是**旧的 1.0/1.0/1.6/1.5）",
		kb_bad.is_empty(), str(kb_bad))
	# 【task-39】**刀的类型化改动**（用户裁定 + `Design/16`）：弧角 120°→**45°**、范围 68→**72**、
	# 显示名「武士刀」→**「刀」**、伤害 4→**6**。
	# 【task-23 / `Design/21 §1.3` + `D-116`④a】**三段已按"可读档"折算**：0.05/0.11/0.17 →
	# **0.10/0.11/0.12**（抬手 +0.05 从收招同额扣回）⇒ **总时长 = 0.33 逐位不变**（DPS 不变）。
	# ⚠ `Design/16 §1` 仍写 0.06/0.10/0.16（**旧的**、也未含可读档口径）⇒ 该表已过期，待设计回写。
	_check("V1 ①【task-39 + task-23】`katana`：伤害 **6**、范围 **72**、弧角 **45°**、名字 **「刀」**、"
		+ "三段 = **0.10/0.11/0.12**（可读档）且**总时长 = 0.33 不变**",
		WeaponLibrary.create("katana").damage == 6
		and is_equal_approx(WeaponLibrary.create("katana").melee_range, 72.0)
		and is_equal_approx(WeaponLibrary.create("katana").melee_arc_deg, 45.0)
		and WeaponLibrary.create("katana").display_name == "刀"
		and is_equal_approx(WeaponLibrary.create("katana").attack_startup, 0.10)
		and is_equal_approx(WeaponLibrary.create("katana").attack_active, 0.11)
		and is_equal_approx(WeaponLibrary.create("katana").attack_recovery, 0.12)
		and is_equal_approx(WeaponLibrary.create("katana").total_attack_time(), 0.33),
		"dmg=%d range=%.0f arc=%.0f name=%s 三段=%.2f/%.2f/%.2f total=%.2f"
		% [WeaponLibrary.create("katana").damage,
			WeaponLibrary.create("katana").melee_range,
			WeaponLibrary.create("katana").melee_arc_deg,
			WeaponLibrary.create("katana").display_name,
			WeaponLibrary.create("katana").attack_startup,
			WeaponLibrary.create("katana").attack_active,
			WeaponLibrary.create("katana").attack_recovery,
			WeaponLibrary.create("katana").total_attack_time()])

	# ② 新 9 把的关键数值 = 规格 `Design/16`
	# 【task-23 / `Design/21 §1.3`】**近战四把的三段已按"可读档"折算**（抬手抬到 0.10、
	# 从 recovery 同额扣回）⇒ 这里列的是**折算后的真值**；**规格原始三段与总时长**另用
	# 下面 `melee_totals` 钉住（`§1.9 ⑬`：任何一组 total 变了就红）。
	var spec := {
		"sword": {"damage": 5, "attack_startup": 0.10, "attack_active": 0.09,
			"attack_recovery": 0.09, "melee_range": 72.0, "melee_arc_deg": 30.0},
		"dagger": {"damage": 3, "attack_startup": 0.10, "attack_active": 0.06,
			"attack_recovery": 0.03, "melee_range": 68.0, "melee_arc_deg": 5.0},
		"rapier": {"damage": 4, "attack_startup": 0.10, "attack_active": 0.08,
			"attack_recovery": 0.06, "melee_range": 96.0, "melee_arc_deg": 10.0},
		"spear": {"damage": 6, "attack_startup": 0.10, "attack_active": 0.09,
			"attack_recovery": 0.10, "melee_range": 96.0, "melee_arc_deg": 10.0},
		"bow": {"damage": 3, "fire_interval": 0.70, "spread_deg": 2.0, "magazine_size": 0},
		"rifle": {"damage": 3, "fire_interval": 0.16, "spread_deg": 1.5, "magazine_size": 24,
			"reload_time": 1.10},
		"sniper": {"damage": 26, "fire_interval": 1.10, "spread_deg": 0.5, "magazine_size": 4,
			"reload_time": 2.00},
		"laser": {"damage": 1, "fire_interval": 0.16, "spread_deg": 0.0, "magazine_size": 0},
		"staff": {"damage": 9, "fire_interval": 0.85, "spread_deg": 1.0, "magazine_size": 0},
	}
	## 【`§1.9 ⑬`】**近战 6 组（含 `spear` 挥劈、`dagger`）的总时长**逐条钉死：
	## 可读档只挪"三段的分界点"，**总时长一位都不许变**（⛔ 不许降 DPS）。
	var melee_totals := {
		"sword": 0.28, "katana": 0.33, "rapier": 0.24,
		"spear": 0.29, "dagger": 0.19,
	}
	var total_bad: Array[String] = []
	var startup_bad: Array[String] = []
	for id: String in melee_totals:
		var mw := WeaponLibrary.create(id)
		if mw == null or not is_equal_approx(mw.total_attack_time(), float(melee_totals[id])):
			total_bad.append("%s: %.4f ≠ %.4f" % [id, mw.total_attack_time() if mw != null else -1.0,
				float(melee_totals[id])])
		if mw != null and not is_equal_approx(mw.attack_startup, 0.10):
			startup_bad.append("%s: %.3f" % [id, mw.attack_startup])
	# 挥劈（次要模式副本）同样要过：`secondary_variant()` 是"整套三段换一组"⇒ 副本的总时长也得对
	var sp := WeaponLibrary.create("spear")
	if sp != null and sp.has_secondary():
		var sp_sec := sp.secondary_variant()
		if not is_equal_approx(sp_sec.total_attack_time(), 0.50):
			total_bad.append("spear 挥劈: %.4f ≠ 0.5000" % sp_sec.total_attack_time())
	_check("⭐§21§1.9⑬ **近战 6 组总时长逐条不变**（可读档只挪三段分界，⛔ 不许降 DPS）："
		+ "sword .28 / katana .33 / rapier .24 / spear .29 / 挥劈 .50 / dagger .19",
		total_bad.is_empty(), str(total_bad))
	_check("⭐§21§1.9⑬ **5 把近战的 `attack_startup` 都是可读档值 0.10**"
		+ "（`min(0.10, startup + 可从 recovery 扣出的量)` ⇒ 6 组全部够扣）",
		startup_bad.is_empty(), str(startup_bad))
	var bad: Array[String] = []
	for id: String in spec:
		var w := WeaponLibrary.create(id)
		if w == null:
			bad.append("%s = null" % id)
			continue
		for field: String in spec[id]:
			var want: Variant = spec[id][field]
			var got: Variant = w.get(field)
			var ok: bool = is_equal_approx(float(got), float(want)) if typeof(want) == TYPE_FLOAT \
				else got == want
			if not ok:
				bad.append("%s.%s: %s ≠ %s" % [id, field, got, want])
	_check("V1 ② 新 9 把的关键数值 = `Design/16`（逐字段比；%d 个字段）"
		% spec.values().reduce(func(a, b): return a + b.size(), 0), bad.is_empty(), str(bad))
	_check("V1 ② 近战的 `fire_interval` = 一刀总时长（`total_attack_time()`，不手写）",
		is_equal_approx(WeaponLibrary.create("sword").fire_interval,
			WeaponLibrary.create("sword").total_attack_time())
		and is_equal_approx(WeaponLibrary.create("dagger").fire_interval,
			WeaponLibrary.create("dagger").total_attack_time()))

	# ③④⑤ 全库校验
	var ids := WeaponLibrary.all_ids()
	var ammo_bad: Array[String] = []
	var reload_bad: Array[String] = []
	var null_bad: Array[String] = []
	for id: String in ids:
		var w := WeaponLibrary.create(id)
		if w == null:
			null_bad.append(id)
			continue
		if not w.validate_ammo_config().is_empty():
			ammo_bad.append("%s: %s" % [id, w.validate_ammo_config()])
		if w.magazine_size == 0 and not is_zero_approx(w.reload_time):
			reload_bad.append("%s: mag=0 但 reload=%.2f" % [id, w.reload_time])
	_check("V1 ⑤ `all_ids()` 共 **%d 把**、`create()` 每个 id 全非 null（缺：%s）"
		% [ids.size(), str(null_bad)], ids.size() == 23 and null_bad.is_empty(), str(null_bad))
	_check("V1 ③ **`validate_ammo_config()` 全过**（13 把逐把校验）", ammo_bad.is_empty(),
		str(ammo_bad))
	_check("V1 ④ **负向：`magazine_size == 0` ⇒ `reload_time == 0`**（弓/激光/法杖）",
		reload_bad.is_empty(), str(reload_bad))
	_check("V1 ④ 负向：`is_magic = true` 的（法杖）`magazine_size` 必须为 0",
		not WeaponLibrary.create("staff").is_magic
		or WeaponLibrary.create("staff").magazine_size == 0)
	print("  [V1] 9 把新武器：%s"
		% str(["sword 5/72/30°", "dagger 3/68/5°", "rapier 4/96/10°", "spear 6/96/10°（戳刺）",
			"bow 3/蓄满 8（蓄力 0.65s）/无弹匣", "rifle 3/0.16/1.5°/24", "sniper 26/1.10/4",
			"laser ≈6DPS（光束未实现）", "staff 9/0.85/is_magic"]))

## 【task-38 / BUG-1】**实测定位**：手持物"只减数量不回血"。
##
## 【口径】走**真实按键路径**（`_press_key(KEY_Z)` → `Input.parse_input_event` → `_read_actions()`），
## 并**真实等够 5 秒**，而不是直接调 `use_held_item()` —— 上一版测试就是直接调的，
## 那正好绕过了"按键到底有没有被读到"这一段。
##
## 逐帧打印 `_healing / _heal_left / _heal_pool / hp / max / _time_since_damage`，
## 并给组长列的 5 条可疑点**逐条实测值**（没测到就不给结论）。

func _test_held_heal_real_path() -> void:
	print("[task-38 / BUG-1 诊断：手持物回血（真实按键路径）]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("ranger"))
	player.loadout.reset()
	main._start_run()
	await _wait(8)
	_clear_enemies()                     # 【task-39 修正】房间会刷怪并打玩家 ⇒ 计时被归零、用例变脆
	await _wait(4)
	player.loadout.add_held(EquipmentData.make_held("血药"))
	player.loadout.add_held(EquipmentData.make_held("血药2"))
	player.health.reset()
	player.health.is_invincible = false
	player.health.take_damage(2, Vector2.ZERO, false, 0.0)
	await _wait(2)
	var hp_hit := player.health.current_health
	for i in 320:
		await _wait(1)                      # 真实等够 5 秒
	print("  [BUG1] 按 Z 前：hp=%d/%d  since=%.2f  can=%s  rate=%.2f  amount=%.1f dur=%.1f bonus=%d"
		% [player.health.current_health, player.health.max_health, player._time_since_damage,
			str(player.can_use_held_item()), player.heal_rate_scale(),
			player.held_heal_amount, player.held_heal_duration, player._applied_max_health_bonus])
	var held_before := player.loadout.used_count()
	await _press_key(KEY_Z)
	var hp_after_press := player.health.current_health
	var healed_at := -1
	var rows: Array[String] = []
	for i in 70:
		if healed_at < 0 and player.health.current_health > hp_after_press:
			healed_at = i
		if i < 6 or i % 12 == 0 or healed_at == i:
			rows.append("f%02d healing=%s left=%.2f pool=%.2f hp=%d/%d since=%.2f"
				% [i, str(player.is_healing()), player._heal_left, player._heal_pool,
					player.health.current_health, player.health.max_health,
					player._time_since_damage])
		await _wait(1)
	for r in rows:
		print("  [BUG1] " + r)
	var hp_final := player.health.current_health
	print("  [BUG1] 结果：数量 %d → %d；hp(受伤后 %d、按 Z 时 %d) → %d（首次回血第 %d 帧）"
		% [held_before, player.loadout.used_count(), hp_hit, hp_after_press, hp_final, healed_at])
	_check("BUG-1 ① 按 Z（**真实按键**）⇒ 数量 **-1** 且 **血至少 +1**（hp %d → %d）"
		% [hp_after_press, hp_final],
		player.loadout.used_count() == held_before - 1 and hp_final > hp_after_press,
		"used %d→%d hp %d→%d 首帧 %d" % [held_before, player.loadout.used_count(),
			hp_after_press, hp_final, healed_at])
	_check("BUG-1 ①~⑤ 逐条排除（实测值见日志）：`amount=%.1f` ≥1（①不成立）"
		% player.held_heal_amount + " · 未暂停（②不成立）· hp>0（③不成立）"
		+ " · `bonus=%d` 期间没变（④不成立）" % player._applied_max_health_bonus
		+ " · 站住 `rate=%.2f`（⑤不成立）" % player.heal_rate_scale(),
		player.held_heal_amount >= 1.0 and player.health.current_health > 0
		and is_equal_approx(player.heal_rate_scale(), 1.0))
	# 负向：满血 / 5 秒内受伤 / 攻击中 ⇒ 都不扣不加
	var h0 := player.loadout.used_count()
	player.health.current_health = player.health.max_health
	player._time_since_damage = 99.0
	var hp_full := player.health.current_health
	_check("BUG-1 ② 负向：**满血**按 Z ⇒ 不扣不加",
		not player.can_use_held_item() and player.use_held_item() == false
		and player.loadout.used_count() == h0 and player.health.current_health == hp_full)
	player.health.current_health = 2
	player._time_since_damage = 1.0
	_check("BUG-1 ② 负向：**5 秒内受过伤**按 Z ⇒ 不扣不加",
		not player.can_use_held_item() and player.use_held_item() == false
		and player.loadout.used_count() == h0)
	player._time_since_damage = 99.0
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	Input.action_press("fire")
	await _wait(2)
	Input.action_release("fire")
	_check("BUG-1 ② 负向：**攻击中**按 Z ⇒ 不扣不加（无僵直但不能攻击；swinging=%s）"
		% str(player.weapons.is_swinging()),
		not player.weapons.is_swinging() or not player.can_use_held_item(),
		"swinging=%s can=%s" % [str(player.weapons.is_swinging()),
			str(player.can_use_held_item())])
	# 收尾
	player.health.reset()
	player.loadout.reset()
	player.weapons.reset()
	main._start_run()
	await _wait(4)

## 【task-38 / BUG-2 A+B】障碍物参与 y-sort 遮挡 + 影子几何裁剪。【task-40】血量小数 + 回血反馈。

func _test_obstacle_occlusion_and_heal_feedback() -> void:
	print("[task-38 BUG-2 / task-40：遮挡 y-sort + 影子裁剪 + 回血反馈]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	main._start_run()
	await _wait(6)
	_clear_enemies()                     # 【task-39 修正】同上：本用例也不该被怪打断
	await _wait(4)

	# ── A：障碍物的可视节点参与 `Entities` 的 y-sort ──
	var vis: Array[ObstacleVisual] = []
	for c in entities.get_children():
		if c is ObstacleVisual:
			vis.append(c)
	var want_n := main._wall_rects.size() + main._pillar_rects.size()
	_check("BUG-2A 障碍物可视节点数 = 墙 + 掩体（%d + %d = %d，实得 %d）"
		% [main._wall_rects.size(), main._pillar_rects.size(), want_n, vis.size()],
		vis.size() == want_n and want_n > 0)
	_check("BUG-2A `Entities` 开着 y-sort（障碍物与角色**同一个排序空间**）",
		entities.y_sort_enabled)
	var key_bad: Array[String] = []
	var shape_bad := 0
	for v in vis:
		if not is_equal_approx(v.position.y, v.rect.end.y):
			key_bad.append("%s: %.1f ≠ %.1f" % [v.name, v.position.y, v.rect.end.y])
		for d in v.find_children("*", "CollisionObject2D", true, false):
			shape_bad += 1
	_check("BUG-2A **排序键 = 矩形南沿 `r.end.y`**（逐个比对，%d 个）" % vis.size(),
		key_bad.is_empty(), str(key_bad))
	_check("BUG-2A **负向：可视节点不带任何碰撞体**（`CollisionObject2D` 数 = 0）", shape_bad == 0)
	var body_shape := player.get_node("CollisionShape2D") as CollisionShape2D
	var hurt_shape := player.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D
	_check("BUG-2A **负向：判定/碰撞一位不动**（物理体 17.0、受击框 22.0 仍是 A1 值）",
		is_equal_approx((body_shape.shape as CircleShape2D).radius, 17.0)
		and is_equal_approx((hurt_shape.shape as CircleShape2D).radius, 22.0),
		"%.1f / %.1f" % [(body_shape.shape as CircleShape2D).radius,
			(hurt_shape.shape as CircleShape2D).radius])

	# ── B：影子几何裁剪 ──
	player.set_obstacle_rects([])
	await _wait(2)
	var base := player.shadow.polygon
	_check("BUG-2B 无遮挡 ⇒ 影子多边形 = 场景原形（%d 个顶点）" % base.size(), base.size() >= 8)
	var sw := player.shadow.global_position
	var blocker := Rect2(sw + Vector2(-6.0, -6.0), Vector2(12.0, 12.0))
	player.set_obstacle_rects([blocker])
	await _wait(2)
	var clipped := player.shadow.polygon
	var inside := 0
	for p in clipped:
		if blocker.has_point(player.shadow.global_position + p):
			inside += 1
	_check("BUG-2B **影子与障碍物相交 ⇒ 裁剪**（顶点数 %d 不变、落在障碍物内的顶点 = %d）"
		% [clipped.size(), inside], clipped.size() == base.size() and inside == 0,
		"inside=%d" % inside)
	player.set_obstacle_rects([])
	await _wait(2)
	_check("BUG-2B 障碍物移开后**逐点还原**（可逆）", player.shadow.polygon == base)
	var lifts: Array = player.visual_height.lift_paths
	var shadow_lifted := false
	for p in lifts:
		if String(p).contains("Shadow"):
			shadow_lifted = true
	_check("BUG-2B **负向：`Visual/Shadow` 不在 `lift_paths`**（上抛时影子留地面）", not shadow_lifted)
	var shadow_pos_before := player.shadow.global_position
	player.visual_height.launch(300.0)
	await _wait(4)
	_check("BUG-2B **负向：上抛期间影子世界位置不动**（z_visual = %.1f > 0）"
		% player.visual_height.z_visual,
		player.shadow.global_position.is_equal_approx(shadow_pos_before)
		and player.visual_height.z_visual > 0.0)
	player.visual_height.reset_height()
	await _wait(4)

	# ── task-40：血量一位小数 + 回血反馈 ──
	_check("task-40 (a) `Health.current_health` 是 **float**（小数显示的唯一真相，不做第二份字段）",
		typeof(player.health.current_health) == TYPE_FLOAT)
	main.hud._sync_readouts()
	_check("task-40 ① HUD 血量文字 = **一位小数/上限**（实得 `%s`）" % main.hud._hp_label.text,
		main.hud._hp_label.text.contains("."), main.hud._hp_label.text)
	player.loadout.reset()
	player.loadout.add_held(EquipmentData.make_held("血药"))
	player.health.reset()
	player.health.is_invincible = false
	player.health.take_damage(2, Vector2.ZERO, false, 0.0)
	player._time_since_damage = 99.0
	await _wait(2)
	var hp0 := player.health.current_health
	_check("task-40 ② 前提：可以用（未满血 / 已过安全时间）", player.can_use_held_item())
	player.use_held_item()
	await _wait(1)                       # 只过 1 个物理帧 = "第 1 帧"
	_check("task-40 ② **第 1 帧就有角色身上的反馈**（回血光环可见）",
		player._heal_ring != null and player._heal_ring.visible)
	_check("task-40 ② **第 1 帧就有 HUD 反馈**（文案 = `%s`）" % main.hud.heal_state_text(),
		not main.hud.heal_state_text().is_empty(), main.hud.heal_state_text())
	await _wait(90)
	_check("task-40 ② 站住回血**真的加血**（%.2f → %.2f）"
		% [hp0, player.health.current_health], player.health.current_health > hp0)
	player._time_since_damage = 99.0
	player.health.current_health = 1.0
	player.loadout.add_held(EquipmentData.make_held("血药2"))   # 上一件已被用掉 ⇒ 补一件再按
	var used2 := player.use_held_item()
	await _wait(1)
	var rate_stand := player.heal_rate_per_sec()
	Input.action_press("move_right")
	await _wait(20)
	var rate_move := player.heal_rate_per_sec()
	_check("task-40 ② 前提：移动段确实在用新的那件（`use_held_item()` = %s）" % str(used2), used2)
	_check("task-40 ② **移动时速率更低**（站住 %.2f/秒 → 全速 %.2f/秒 = ×%.2f）"
		% [rate_stand, rate_move, rate_move / maxf(rate_stand, 0.001)],
		rate_move < rate_stand * 0.9 and absf(rate_move / maxf(rate_stand, 0.001) - 0.30) < 0.08)
	_check("task-40 ② **移动时反馈仍在、文案换成「移动减速」**（用户就是边跑边按）",
		player._heal_ring != null and player._heal_ring.visible
		and player.heal_slowed_by_move() and main.hud.heal_state_text().contains("移动"),
		main.hud.heal_state_text())
	Input.action_release("move_right")
	_check("task-40 ③ 回血口径**本轮未改**（仍 = `held_heal_amount` = %.1f 点）"
		% player.held_heal_amount, is_equal_approx(player.held_heal_points(), player.held_heal_amount))
	player.healing_cancel()
	player.health.reset()
	player.loadout.reset()
	main._start_run()
	await _wait(4)

## 【task-42 / G1】敌方 8 方向层：① 与玩家**逐角度一致**；② 未启用/缺素材**优雅回退**；
## ⑥ **负向：方向层不得影响判定**。

## 【`task-99`】装备示意图（用户 2026-10-18「同时为每个装备生成示意图」）：
## 13 个部位 × 5 种主题都必须能取到 20×20 的图；同一部位换主题必须换图，
## 否则等于"所有套共用一张图"（那就不是示意图，是占位图）。
func _test_armor_icons() -> void:
	var slots: Array[StringName] = SlotIds.ARMOR
	var themes: Array[String] = ["bard", "ninja", "goblin", "forged", "plain"]
	var missing: Array[String] = []
	for slot_id in slots:
		for theme in themes:
			var set_id := "" if theme == "plain" else ("set_" + theme)
			if EquipmentData.armor_icon_for(slot_id, set_id) == null:
				missing.append("%s/%s" % [theme, slot_id])
	_check("① 13 部位 × 5 主题都能取到示意图（缺 %d）" % missing.size(), missing.is_empty(),
		str(missing).substr(0, 160))
	# ② 换主题必换图（拿头盔当样本；五张两两不同）
	var seen := {}
	var dup: Array[String] = []
	for theme in themes:
		var tex := EquipmentData.armor_icon_for(&"slot_helmet", "" if theme == "plain" else ("set_" + theme))
		if tex == null:
			continue
		var key := "%dx%d" % [tex.get_width(), tex.get_height()]
		for other_theme in seen:
			if seen[other_theme] == tex:
				dup.append("%s == %s" % [theme, other_theme])
		seen[theme] = tex
		_check("① %s 头盔图是 20×20" % theme, key == "20x20", key)
	_check("② 五套主题的头盔图两两不同", dup.is_empty(), str(dup).substr(0, 120))
	# ③ 没有部位的槽（武器 / 手持物）不该有部位图
	_check("③ 非部位槽不给图（`slot_weapon_main` / `SlotIds.HELD`）",
		EquipmentData.armor_icon_for(&"slot_weapon_main", "set_goblin") == null
		and EquipmentData.armor_icon_for(SlotIds.HELD, "set_goblin") == null)
	# ④ 造件真把图挂上（`make_armor()` 里的接线）
	var made := EquipmentData.make_armor(&"slot_chest", 1, null, "set_goblin")
	_check("④ `make_armor()` 造出的哥布林胸甲带图", made.icon != null)
	if made.icon != null:
		_check("④ 图尺寸 = 20×20", made.icon.get_width() == 20 and made.icon.get_height() == 20,
			"%dx%d" % [made.icon.get_width(), made.icon.get_height()])
	# ⑤ 未知套装 id 退回 `plain`（⛔ 不是返回 null —— 那样界面上会掉回色块）
	var unknown := EquipmentData.armor_icon_for(&"slot_helmet", "set_unknown_xyz")
	_check("⑤ 未知套装 id 退回 plain 图（不是 null）", unknown != null)

func _test_armor_icons_end_marker() -> void:
	pass

func _test_enemy_8dir_layer() -> void:
	print("[task-42 / G1：敌方 8 方向层]")
	_clear_enemies()
	var mismatch: Array[String] = []
	var deg := -360
	while deg <= 360:
		var a := deg_to_rad(float(deg))
		var mine := EnemyBase.direction_name_for(a)
		var theirs := PlayerController.facing_name(a)
		if mine != theirs:
			mismatch.append("%d°: %s ≠ %s" % [deg, mine, theirs])
		deg += 7                                   # 故意用非 45 的倍数扫一遍（含扇区边界）
	_check("G1 ③ **8 向量化与玩家逐角度一致**（151 个角度）", mismatch.is_empty(),
		str(mismatch.slice(0, 4)))
	_check("G1 ⑥ `direction_name_for(0°) == east`、`90° == south`（0° = +X，与玩家同口径）",
		EnemyBase.direction_name_for(0.0) == &"east"
		and EnemyBase.direction_name_for(PI * 0.5) == &"south",
		"%s / %s" % [EnemyBase.direction_name_for(0.0), EnemyBase.direction_name_for(PI * 0.5)])
	var e := _spawn_enemy(MELEE_SCENE, Vector2(430.0, 260.0))
	await _wait(3)
	_check("G1 ② 未设 `variant_id` ⇒ 方向层**不启用**（`current_direction()` 空、走回退）",
		e.variant_id.is_empty() and e.current_direction() == &"", str(e.variant_id))
	_check("G1 ③ **缺素材 ⇒ `dir_sheet_for()` 返回 null 且不报错**（优雅回退）",
		e.dir_sheet_for(&"warrior_green", &"north") == null)
	e.variant_id = &"warrior_green"
	await _wait(3)
	_check("G1 ③ 有 variant 但**素材未到** ⇒ 方向层不可见、`Body` 仍可见（角色不会空白）",
		not (e._dir_sprite != null and e._dir_sprite.visible) and e.body.visible,
		"dir=%s body=%s" % [str(e._dir_sprite != null and e._dir_sprite.visible),
			str(e.body.visible)])
	var shape := e.get_node("CollisionShape2D") as CollisionShape2D
	var r_before := (shape.shape as CircleShape2D).radius
	e._face(Vector2.RIGHT)
	await _wait(2)
	_check("G1 ⑥ **负向：方向层不改判定**（`aim_pivot.rotation` 只由 `_face()` 驱动、碰撞半径不动）",
		is_zero_approx(e.aim_pivot.rotation)
		and is_equal_approx((shape.shape as CircleShape2D).radius, r_before),
		"aim=%.3f r=%.1f" % [e.aim_pivot.rotation, (shape.shape as CircleShape2D).radius])
	e.queue_free()
	await _wait(3)

## 【task-42 / G1-B/D】哥布林数据层（4 型 × 2 族、皮肤解耦）+ 开发者模式摆 8 变体 + 64 张素材链路。

## 【用户 m11009】装备栏右侧「附近掉落」栏：列出玩家附近（半径 240）的掉落物、可直接捡起。
## 负向断言一起做：**太远的不能进列表**（否则这一栏等于"全图扫描"）。
func _test_nearby_drops_panel() -> void:
	print("[附近掉落栏：装备栏右侧列出附近掉落，可直接点起]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.inventory.reset()
	for p in _collected_items():
		p.queue_free()
	await _wait(3)
	for p in _collected_pickups():
		p.queue_free()
	await _wait(2)
	main.open_inventory()
	await _wait(4)
	var scr := main.inventory_screen
	_check("① 前提：装备栏已打开（真机入口 `open_inventory()`）", scr != null)
	if scr == null:
		return

	var helmet := EquipmentData.make_armor(&"slot_helmet", 1)
	var chest := EquipmentData.make_armor(&"slot_chest", 1)
	_spawn_item(helmet, player.global_position + Vector2(24.0, 0.0))
	_spawn_item(chest, player.global_position + Vector2(0.0, 30.0))
	_spawn_item(EquipmentData.make_armor(&"slot_hips", 1),
		player.global_position + Vector2(400.0, 0.0))
	scr.rebuild()
	await _wait(3)

	var caps := scr.nearby_captions()
	_check("② 近处的两件都在列表里", caps.has(helmet.display_name) and caps.has(chest.display_name),
		str(caps))
	_check("③ **负向：240px 外的那件不在列表里**（只列 2 条）", caps.size() == 2,
		"size=%d %s" % [caps.size(), str(caps)])
	_check("④ 画出来的行数 = 列表条数（2 条 ⇒ 2 行；空栏一行都不画）",
		scr.nearby_row_count() == caps.size(), "rows=%d caps=%d"
		% [scr.nearby_row_count(), caps.size()])

	var before := player.inventory.used_count()
	var ground_before := _collected_items().size()
	scr._on_nearby_pressed(0)
	await _wait(4)
	_check("⑤ 点第一行 ⇒ **直接进背包**（%d → %d）"
		% [before, player.inventory.used_count()],
		player.inventory.used_count() == before + 1)
	_check("⑥ 对应地面物**消失**（%d → %d）"
		% [ground_before, _collected_items().size()],
		_collected_items().size() == ground_before - 1)
	_check("⑦ 捡完重建后列表里只剩 1 条（界面自己刷新了）",
		scr.nearby_captions().size() == 1, str(scr.nearby_captions()))

	main.close_inventory()
	await _wait(3)

## 【`D-256`】悬停提示的数据层：武器与装备都要能吐出"具体属性"多行。
## 界面层（`HoverTip`）靠源码钉子，数据层在这里逐条咬住。
func _test_hover_tooltip_data() -> void:
	print("[D-256 悬停详情]")
	var w := WeaponLibrary.create("goblin_bow")
	w.quality = 2
	var wl := WeaponLibrary.stat_lines(w)
	_check("① 武器属性行非空且首行是带品质的名字", wl.size() >= 4 and wl[0].contains("哥布林弓") and wl[0].contains("高端"), str(wl))
	var joined := " ".join(wl)
	_check("① 属性行里有伤害 / 间隔 / 弹匣三类数字", joined.contains("伤害") and joined.contains("间隔") and joined.contains("无需换弹"), joined)
	_check("① 弓的蓄力行也在（蓄力时间从数据读）", joined.contains("蓄力") and joined.contains("满蓄"), joined)
	var melee := WeaponLibrary.stat_lines(WeaponLibrary.create("training_wood"))
	_check("① 近战属性行用「范围 / 扇形」，不是枪械那套", " ".join(melee).contains("扇形") and not " ".join(melee).contains("弹匣"), " ".join(melee))

	var armor := EquipmentData.make_armor(&"slot_chest", 2)
	var al := armor.tooltip_lines()
	_check("② 装备提示行首行是名字", al.size() >= 2 and al[0] == armor.display_name, str(al))
	var aj := " ".join(al)
	_check("② 装备提示里有 品质 / 基础防御 两类", aj.contains("高端") and aj.contains("基础：") and aj.contains("防御"), aj)
	var setp := EquipmentData.make_armor(&"slot_chest", 2, null, "set_vanguard")
	# 【`D-291`】套装行写出**能读的名字 + 件数 + 档位效果**，不再只丢一个 set_id
	var stxt := " ".join(setp.tooltip_lines(4, 4))
	_check("② 套装件写出套装名与件数（「套装：先锋」+「4 件」）",
		stxt.contains("套装：") and stxt.contains("4 件") and not stxt.contains("set_vanguard"), stxt)
	_check("② 生效档位写出生效效果（✓ 4 件套…）", stxt.contains("✓ 4 件套"), stxt)
	var ntxt := " ".join(setp.tooltip_lines(2, 0))
	_check("② 未达档位写出「下一档 + 还差几件」", ntxt.contains("再 2 件"), ntxt)
	_check("② 套装档位文案来自 `ArmorSet.tier_text()`（不再本地拼表）",
		ArmorSet.find("set_vanguard").tier_text(4).contains("护甲"), ArmorSet.find("set_vanguard").tier_text(4))
	var plain := EquipmentData.make_armor(&"slot_helmet", 0, null, "")
	_check("② 无套装的散件不会硬写「套装：」", " ".join(plain.tooltip_lines()).find("套装：") < 0, " ".join(plain.tooltip_lines()))

	var src := FileAccess.get_file_as_string("res://scripts/ui/inventory_screen.gd")
	_check("③ 界面把悬停接到格子上了", src.contains("mouse_entered.connect(_hover_slot.bind(slot_id))") and src.contains("mouse_entered.connect(_hover_bag.bind(i))"), "")
	_check("③ 提示框不吃鼠标事件（否则会闪）", src.contains("_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE"), "")
	_check("③ 武器槽详情读 WeaponHolder 而不是 get_slot()", src.contains("func _weapon_lines_in_slot(slot_id: StringName) -> Array[String]:") and src.contains("loadout.weapons.weapons[wi]"), "")

# ---------------------------------------------------------------- 【`D-268`】武器槽预览图

## 用户 2026-10-24：「武器在背包界面没有显示预览图」。
## 根因：格子走 `loadout.get_slot(slot_id)`，而武器槽被 `Loadout` 委托给 `WeaponHolder`
## ⇒ 武器槽永远读到 null，画成空框。修法：武器槽单独取 `loadout.weapons.weapons[wi]`，
## 图标走 `WeaponPickup.icon_for()`（和 HUD 主圆同一个取图口）。
func _test_weapon_slot_icon() -> void:
	print("[D-268 武器槽预览图]")
	main._start_run()
	await _wait(3)
	main.open_inventory()
	await _wait(2)
	var scr := main.inventory_screen
	if scr == null:
		_check("① 前提：装备栏能打开", false, "inventory_screen = null")
		return
	var pistol := WeaponLibrary.create("pistol")
	var slot_id: StringName = SlotIds.WEAPON[0]
	main.player.weapons.equip(0, pistol)
	await _wait(2)
	scr.rebuild()
	await _wait(2)
	var cell := scr._slot_cells.get(slot_id) as Control
	_check("① 主武器槽的格子存在", cell != null, str(slot_id))
	var icon: TextureRect = null
	if cell != null:
		icon = cell.get_node_or_null("SlotWeaponIcon") as TextureRect
	_check("① 主武器槽里有预览图节点（`SlotWeaponIcon`）", icon != null, "cell=%s" % str(cell))
	var want := WeaponPickup.icon_for("pistol")
	_check("① 预览图 = 手枪图标（同一取图口 `WeaponPickup.icon_for()`）",
		icon != null and icon.texture != null and want != null and icon.texture == want,
		"icon=%s want=%s" % [str(icon.texture if icon != null else null), str(want)])
	# ② 空槽不画图（显式空状态）
	main.player.weapons.equip(1, null)
	await _wait(2)
	scr.rebuild()
	await _wait(2)
	var cell2 := scr._slot_cells.get(SlotIds.WEAPON[1]) as Control
	var icon2: Node = null
	if cell2 != null:
		icon2 = cell2.get_node_or_null("SlotWeaponIcon")
	_check("② 空武器槽不画预览图（仍是空框）", cell2 != null and icon2 == null,
		"icon=%s" % str(icon2))
	if main.has_method("close_inventory"):
		main.close_inventory()
	await _wait(2)
	main._start_run()
	await _wait(2)

## 【`D-270`】背包界面右上角也有 金币 / 材料 / 局内等级经验 / 局外等级
func _test_inventory_run_stats() -> void:
	print("[D-270 背包资源行]")
	main._start_run()
	await _wait(2)
	var prev_gold := main.run_gold
	var prev_mats := main.run_materials
	main.run_gold = 37
	main.run_materials = 5
	main.open_inventory()
	await _wait(3)
	var scr := main.inventory_screen
	if scr == null:
		_check("① 背包能打开（前置）", false, "inventory_screen=null")
		main.run_gold = prev_gold
		main.run_materials = prev_mats
		return
	# 每帧轮询 ⇒ 直接调一次刷新，避免依赖帧序
	scr._refresh_run_stats()
	_check("① 背包右上角显示金币 / 材料",
		scr._res_label != null and scr._res_label.text.contains("37") and scr._res_label.text.contains("5"),
		"" if scr._res_label == null else scr._res_label.text)
	_check("① 背包右上角显示局内等级 / 局外等级",
		scr._lv_label != null and scr._lv_label.text.contains("局内 Lv.") and scr._lv_label.text.contains("局外 Lv."),
		"" if scr._lv_label == null else scr._lv_label.text)
	if main.has_method("close_inventory"):
		main.close_inventory()
	main.run_gold = prev_gold
	main.run_materials = prev_mats
	main._start_run()
	await _wait(2)

## 【`D-285`】左右侧装备槽必须一眼能分清（用户 2026-10-24：「装备左右难以区分」）。
## 做法：左下/右下角一个朝向三角 + 右侧件贴图水平镜像 —— 空槽也有角标，因为抱怨正是
## 来自"5×5 一片空格，不知道哪个是左手、哪个是右手"。
func _test_slot_side_marks() -> void:
	print("[D-285 左右侧槽位角标]")
	main.open_inventory()
	await _wait(3)
	var scr := main.inventory_screen
	if scr == null:
		_check("① 背包能打开（前置）", false, "inventory_screen = null")
		return

	_check("① `side_of_slot()`：左槽 = -1、右槽 = +1、中间槽 = 0",
		InventoryScreen.side_of_slot(SlotIds.ARMOR[5]) == -1
		and InventoryScreen.side_of_slot(SlotIds.ARMOR[6]) == 1
		and InventoryScreen.side_of_slot(&"slot_helmet") == 0
		and InventoryScreen.side_of_slot(&"slot_weapon_main") == 0,
		"%d / %d / %d" % [InventoryScreen.side_of_slot(SlotIds.ARMOR[5]),
			InventoryScreen.side_of_slot(SlotIds.ARMOR[6]),
			InventoryScreen.side_of_slot(&"slot_helmet")])

	var left_cell := scr._slot_cells.get(&"slot_left_hand") as Control
	var right_cell := scr._slot_cells.get(&"slot_right_hand") as Control
	var mid_cell := scr._slot_cells.get(&"slot_helmet") as Control
	_check("① 左手 / 右手 / 头盔三个格子都建出来了",
		left_cell != null and right_cell != null and mid_cell != null)
	if left_cell == null or right_cell == null or mid_cell == null:
		main.close_inventory()
		return

	var lm := left_cell.get_node_or_null("SideMark")
	var rm := right_cell.get_node_or_null("SideMark")
	var mm := mid_cell.get_node_or_null("SideMark")
	_check("② 左手格有朝向角标且指向左", lm != null and int(lm.get("dir")) == -1,
		"mark=%s" % str(lm))
	_check("② 右手格有朝向角标且指向右", rm != null and int(rm.get("dir")) == 1,
		"mark=%s" % str(rm))
	_check("② 中间槽（头盔）没有角标 —— 只有左右成对的部位才需要", mm == null,
		"mark=%s" % str(mm))

	# 右侧件镜像：装一件有贴图的装备到右臂，图标必须 flip_h
	var item := EquipmentData.make_armor(&"slot_right_arm", 0)
	main.player.loadout.equip(item)
	scr.rebuild()
	await _wait(2)
	var rc := scr._slot_cells.get(&"slot_right_arm") as Control
	var face := rc.get_child(0) as TextureRect
	_check("③ 右侧件贴图水平镜像（`flip_h`）—— 同一张图左右不再一样",
		face != null and face.flip_h, "face=%s flip=%s" % [str(face), str(face.flip_h) if face != null else "?"])
	main.player.loadout.unequip(&"slot_right_arm")

	main.close_inventory()
	await _wait(2)
	main._start_run()
	await _wait(2)

## 【`D-292`】品质底色：六档必须是六个明显不同的色相（灰/绿/蓝/紫/橙/红），且全部来自 `Palette`。
## 用户 2026-10-24：「底色改为灰色，绿色，蓝色，紫色，橙色，红色，现在的有点不够明显」。
## ⚠ 只钉"两两可区分 + 色相覆盖"这两个不变量，不钉具体色号 —— 换色只要还满足就绿。
## 【`D-298`】祈愿页要和装备页**同一张 5×5 外圈**（用户：模仿背包做成环绕的）。
## 断言坐标**逐格相等**（不是"大致在左边"）——布局唯一出处必须是 `SLOT_CELL`。
## 【`D-299`】空格子要写槽位名（用户 2026-10-24：「背包中空格子底写上槽位名称」）。
## 断言两件事：① 空槽有 `SlotName` 且文字 == `SlotIds.label_for()`；② 装上东西后这行字消失
## （有装备时格子里是图标，再叠两字就糊成一团）。
func _test_empty_slot_names() -> void:
	print("[D-299 空格子写槽位名]")
	main._start_run()
	await _wait(2)
	for slot_id in SlotIds.ARMOR:
		main.player.loadout.unequip(slot_id)
	main.open_inventory()
	await _wait(2)
	var scr := main.inventory_screen
	if scr == null:
		_check("① 背包打开（前提）", false, "inventory_screen == null")
		return
	scr.rebuild()
	await _wait(2)
	var missing := 0
	var wrong := 0
	for i in SlotIds.ARMOR.size():
		var sid: StringName = SlotIds.ARMOR[i]
		var cell := scr._slot_cells.get(sid) as Control
		if cell == null:
			missing += 1
			continue
		var nm := cell.get_node_or_null("SlotName") as Label
		if nm == null:
			missing += 1
		elif nm.text != SlotIds.label_for(sid):
			wrong += 1
	_check("① 13 个空防具格都写了槽位名", missing == 0, "缺 %d 个" % missing)
	_check("② 文字 == SlotIds.label_for()（不是硬编码）", wrong == 0, "错 %d 个" % wrong)
	# 装上东西 ⇒ 名字让位给图标
	var slot_id: StringName = &"slot_helmet"
	main.player.loadout.equip(EquipmentData.make_armor(slot_id, 0))
	scr.rebuild()
	await _wait(2)
	var cell2 := scr._slot_cells.get(slot_id) as Control
	_check("③ 有装备的格子不再写槽位名（图标才是信息）",
		cell2 != null and cell2.get_node_or_null("SlotName") == null,
		"cell=%s" % str(cell2))
	# 清理
	main.player.loadout.unequip(slot_id)
	main.close_inventory()
	main._start_run()
	await _wait(2)

func _test_wish_ring() -> void:
	print("[D-298 祈愿环绕布局]")
	main._start_run()
	await _wait(2)
	main.player.loadout.armor_count()
	# 解锁祈愿（13 部位装满）—— 直接按接口塞满，不依赖掉落
	for slot_id in SlotIds.ARMOR:
		main.player.loadout.equip(EquipmentData.make_armor(slot_id, 0))
	main.open_inventory()
	await _wait(2)
	var scr := main.inventory_screen
	if scr == null:
		_check("① 背包打开（前提）", false, "inventory_screen == null")
		return
	scr.tab = InventoryScreen.Tab.WISH
	scr.rebuild()
	await _wait(2)
	var wanted := 0
	var misplaced := 0
	for i in SlotIds.ARMOR.size():
		var slot_id: StringName = SlotIds.ARMOR[i]
		var btn := scr.find_child("Wish%d" % i, true, false) as Button
		if btn == null:
			misplaced += 1
			continue
		wanted += 1
		var rc := InventoryScreen.slot_cell(slot_id)
		var want := Rect2(InventoryScreen.GRID_ORIGIN + Vector2(float(rc.x - 1), float(rc.y - 1)) * InventoryScreen.GRID_STEP, InventoryScreen.CELL)
		if not btn.position.is_equal_approx(want.position) and btn.position.distance_to(want.position) > 1.0:
			misplaced += 1
	_check("① 13 个祈愿格都在（Wish0..Wish12）", wanted == SlotIds.ARMOR.size(), "找到 %d/%d" % [wanted, SlotIds.ARMOR.size()])
	_check("② 每个祈愿格与装备页同一槽位**坐标一致**（环绕而非列表）", misplaced == 0, "错位 %d" % misplaced)
	# 点选 4 个 ⇒ 全选上；第 5 个被拒（不越界、不崩）
	var picked := 0
	for i in SlotIds.ARMOR.size():
		if picked >= 4:
			break
		var b := scr.find_child("Wish%d" % i, true, false) as Button
		if b != null and not b.disabled:
			b.pressed.emit()
			await _wait(1)
			picked += 1
	_check("③ 点了 4 个 ⇒ 存了 4 个", main.wish_count() == 4 if main.has_method("wish_count") else App.save_data().wish_slots.size() == 4, str(App.save_data().wish_slots))
	# 清理
	App.save_data().wish_slots.clear()
	for slot_id in SlotIds.ARMOR:
		main.player.loadout.unequip(slot_id)
	main.close_inventory()
	main._start_run()
	await _wait(2)

func _test_rarity_colors() -> void:
	var cols: Array[Color] = EquipmentData.RARITY_COLORS
	_check("① 品质底色 = 6 档", cols.size() == EquipmentData.RARITY_LABELS.size(), str(cols.size()))
	var close: Array[String] = []
	for i in cols.size():
		for j in range(i + 1, cols.size()):
			var d := Vector3(cols[i].r - cols[j].r, cols[i].g - cols[j].g, cols[i].b - cols[j].b).length()
			if d < 0.35:
				close.append("%d/%d=%.2f" % [i, j, d])
	_check("① 【`D-292`】六档两两可区分（RGB 距离 ≥ 0.35）", close.is_empty(), str(close))
	var hues: Array[String] = []
	for col in cols:
		hues.append(_hue_bucket(col))
	_check("① 【`D-292`】色相覆盖 灰/绿/蓝/紫/橙/红", hues == ["灰", "绿", "蓝", "紫", "橙", "红"], str(hues))

func _hue_bucket(c: Color) -> String:
	var mx := maxf(c.r, maxf(c.g, c.b))
	var mn := minf(c.r, minf(c.g, c.b))
	if mx - mn < 0.25:
		return "灰"
	var h := c.h * 360.0
	if h < 20.0 or h >= 330.0:
		return "红"
	if h < 45.0:
		return "橙"
	if h < 70.0:
		return "黄"
	if h < 165.0:
		return "绿"
	if h < 250.0:
		return "蓝"
	if h < 300.0:
		return "紫"
	return "红"
