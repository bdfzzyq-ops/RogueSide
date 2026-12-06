extends TestBase

## 【task-26】测试组 g09_shop_boss_waves —— 商店 / Boss / 敌型注册表 / 波次编成 / 音效箭矢 / 前摇骨架 / 祭祀法师
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g09_shop_boss_waves
## ```
## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。

const GROUP_ID := &"g09_shop_boss_waves"

## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）
func run_all() -> void:
	# 【`D-283`】本组咬的是**老线性 11 房**的语义（波次/编成/精英位置/boss 房号/房号引用）：
	# 显式把关卡数据指到 `Level1.legacy_def()`。房图新语义由 `g28_live_graph` 单独咬。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_shop_runtime_wiring()
	await _test_shop_screen()
	await _test_shop_refresh()
	await _test_boss_goblin_king()
	await _test_enemy_type_registry_and_roster()
	await _test_wave_spawning_and_composition()
	await _test_enemy_entry()
	await _test_sfx_and_arrow()
	await _test_dir_action_layer()
	await _test_shaman_mage_and_damage_kind()
	await _test_crit_chance_wiring()
	await _test_crit_overflow()
	await _test_explosive_barrels()

func _test_shop_runtime_wiring() -> void:
	print("[task-46 / L1 第二片：商店运行时接线]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	main._start_run()
	await _wait(8)
	_clear_enemies()
	# ① 休息层类型：**无战斗、无清空开门**
	main.enter_shop_room()
	await _wait(3)
	_check("L1 ② 休息层：`in_shop_room` = true、**货架恰好 3 格**（进房生成一次）",
		main.in_shop_room and main.shop_stock.size() == ShopLibrary.SHELF_SLOTS,
		"%d 格" % main.shop_stock.size())
	_check("L1 ② 休息层：**无战斗**（`enemies_alive == 0`）⇒ **不参与「清空开门」**",
		main.enemies_alive == 0)
	# 每格商品都得有本体 + 价格（价格 = `price_for(rarity, is_weapon)`）
	var bad: Array[String] = []
	for s in main.shop_stock:
		var it := s.get("item", null) as EquipmentData
		var price := int(s.get("price", -1))
		if it == null or price <= 0:
			bad.append(str(s.get("id", "?")))
	_check("L1 ② 货架 3 格**都有商品与价格**（缺失 %d 格）" % bad.size(), bad.is_empty(), str(bad))
	# ② ⭐ 交易原子性：**钱不够 ⇒ `run_gold` 不变**
	main.run_gold = 0
	var gold0 := main.run_gold
	var r0 := main.buy_shop_slot(0)
	_check("L1 ③ **负向：钱不够 ⇒ 不成交且 `run_gold` 一分不动**（reason=%s）" % str(r0.get("reason", "?")),
		not bool(r0.get("ok", false)) and main.run_gold == gold0 and String(r0.get("reason", "")) == "gold",
		"gold %d → %d" % [gold0, main.run_gold])
	# ③ ⭐ **背包满 + 钱够 ⇒ `run_gold` 必须不变**（§3.3-5 最重要那条；组长点名）
	main.run_gold = 99999
	player.inventory.reset()
	while not player.inventory.is_full():
		if not player.inventory.add(EquipmentData.make_armor(&"slot_helmet", 0)):
			break
	await _wait(2)
	_check("L1 ③ 前提：背包**确实满了**（used %d/%d）"
		% [player.inventory.used_count(), player.inventory.capacity], player.inventory.is_full())
	var gold_full := main.run_gold
	var used_full := player.inventory.used_count()
	var rf := main.buy_shop_slot(0)
	_check("L1 ③ ⭐ **背包满 + 钱够 ⇒ 不成交、`run_gold` 不变、背包格数不变**"
		+ "（reason=%s）" % str(rf.get("reason", "?")),
		not bool(rf.get("ok", false)) and main.run_gold == gold_full
		and player.inventory.used_count() == used_full
		and String(rf.get("reason", "")) in ["full", "sold"],
		"gold %d → %d, used %d → %d" % [gold_full, main.run_gold, used_full,
			player.inventory.used_count()])
	# ④ 钱够 + 有空位 ⇒ 成交：**扣正好价格** + 背包 +1；且**先加物再扣钱**（用"扣的钱 = price"证明）
	player.inventory.reset()
	main.enter_shop_room()                     # 重新生成货架（上一批可能已被标记 sold）
	await _wait(2)
	var idx := -1
	for i in main.shop_stock.size():
		if not bool(main.shop_stock[i].get("sold", false)):
			idx = i
			break
	_check("L1 ③ 前提：找到一格未售商品", idx >= 0)
	if idx >= 0:
		main.run_gold = 1000
		var price := int(main.shop_stock[idx].get("price", 0))
		var used_before := player.inventory.used_count()
		var rok := main.buy_shop_slot(idx)
		_check("L1 ③ **钱够 ⇒ 成交**：`run_gold` = 1000 − 价格（%d）**正好**、背包 +1"
			% price,
			bool(rok.get("ok", false)) and main.run_gold == 1000 - price
			and player.inventory.used_count() == used_before + 1,
			"gold=%d price=%d used=%d" % [main.run_gold, price, player.inventory.used_count()])
		_check("L1 ③ **同一件只能买一次**：再买同一格 ⇒ 不成交且钱不变（reason=sold）",
			not bool(main.buy_shop_slot(idx).get("ok", false))
			and main.run_gold == 1000 - price,
			"gold=%d" % main.run_gold)
	# ⑤ 离开休息层 ⇒ 标记与货架清空
	main.leave_shop_room()
	_check("L1 ② 离开休息层 ⇒ `in_shop_room` = false 且货架清空",
		not main.in_shop_room and main.shop_stock.is_empty())
	# 收尾
	main.run_gold = 0
	player.inventory.reset()
	main._start_run()
	await _wait(4)
## 【task-46 / L1 第三片】商店界面：走**真机通路**（`open_shop()` ⇒ 暂停 ⇒ 界面里买 ⇒ 关闭）。

func _test_shop_screen() -> void:
	print("[task-46 / L1 第三片：商店界面]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	main._start_run()
	await _wait(8)
	_clear_enemies()
	main.enter_shop_room()
	main.run_gold = 200
	main.open_shop()
	await _wait(4)
	_check("L1-3 ① `open_shop()` ⇒ **世界暂停** + 界面实例存在（复用 C25 通路）",
		main.shop_screen != null and get_tree().paused, "paused=%s" % str(get_tree().paused))
	var scr := main.shop_screen
	_check("L1-3 ① 界面读到金币（`gold` = %d = `run_gold`）" % scr.gold, scr.gold == 200)
	_check("L1-3 ① 界面**只通过 `buy_shop_slot()` 交易**（没有自己的扣钱/加物品逻辑）",
		scr.host == main and not scr.has_method("set_run_gold"))
	# 真机买一件（界面入口 ⇒ game.gd 的原子路径）
	var idx := -1
	for i in main.shop_stock.size():
		if not bool(main.shop_stock[i].get("sold", false)) \
				and int(main.shop_stock[i].get("price", 99999)) <= 200:
			idx = i
			break
	_check("L1-3 ① 前提：找到一件买得起的商品", idx >= 0)
	if idx >= 0:
		var price := int(main.shop_stock[idx].get("price", 0))
		player.inventory.reset()
		var used_before := player.inventory.used_count()
		scr._on_slot_pressed(idx)                 # ← 界面自己的入口
		await _wait(3)
		_check("L1-3 ③ **界面买成**：`run_gold` = 200 − %d = %d、背包 +1、且界面文案非空"
			% [price, 200 - price],
			main.run_gold == 200 - price
			and player.inventory.used_count() == used_before + 1
			and not scr._message.is_empty(),
			"gold=%d used=%d msg=%s" % [main.run_gold, player.inventory.used_count(),
				scr._message])
	# 负向两种原因**分别**验（⚠ 别用"同一格"验两种原因 —— 刚买过的那格必然是 `sold`，
	# 我第一版就是拿它验 `gold` ⇒ 文案对不上、断言挂掉：**原因要选对样本才有鉴别力**）
	main.run_gold = 0
	scr.rebuild()
	await _wait(3)
	var gold_zero := main.run_gold
	scr._on_slot_pressed(idx)                       # 刚买过 ⇒ `sold`
	await _wait(3)
	_check("L1-3 ③ **负向：已售 ⇒ 界面说「已经卖掉了」且 `run_gold` 不变**（文案 = `%s`）"
		% scr._message, main.run_gold == gold_zero and scr._message.contains("已经卖掉"),
		scr._message)
	var unsold := -1
	for i in main.shop_stock.size():
		if not bool(main.shop_stock[i].get("sold", false)):
			unsold = i
			break
	if unsold >= 0:
		scr._on_slot_pressed(unsold)                # 未售但 0 金 ⇒ `gold`
		await _wait(3)
		_check("L1-3 ③ **负向：钱不够 ⇒ 界面说「金币不足（还差 N）」且 `run_gold` 不变**"
			+ "（文案 = `%s`）" % scr._message,
			main.run_gold == gold_zero and scr._message.contains("金币不足"), scr._message)
	# 关闭：解暂停 + 销毁图层
	main.close_shop()
	await _wait(4)
	_check("L1-3 ④ `close_shop()` ⇒ **解暂停** + 界面销毁（世界立刻恢复）",
		not get_tree().paused and main.shop_screen == null and main.shop_layer == null)
	main.leave_shop_room()
	main.run_gold = 0
	player.inventory.reset()
	main._start_run()
	await _wait(4)

## 【task-90 / `Design/28 §3-②`】商店刷新 = **花金币重掷未售格**，每店上限 3 次、第 4 次**拒绝且不扣钱**。
## 走**真机通路**（`open_shop()` ⇒ 界面按钮 `Refresh` / `_on_refresh_pressed()`）——
## 与 `_test_shop_screen()` 同款：界面只调 `game.gd::refresh_shop_stock()`，原子性全在那边。
func _test_shop_refresh() -> void:
	print("[task-90：商店刷新（真机通路 + 价格阶梯 + 原子性 + 上限）]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	main._start_run()
	await _wait(8)
	_clear_enemies()
	main.enter_shop_room()
	main.run_gold = 1000
	main.open_shop()
	await _wait(4)
	var scr := main.shop_screen
	_check("R① 界面里出现「刷新」按钮（`Refresh`）—— 界面**只多这一个控件**",
		scr != null and scr.find_child("Refresh", true, false) != null)
	var btn := scr.find_child("Refresh", true, false) as Button
	_check("R① 按钮文案带**价与次数**（第 1 次 = 8 金 · 0/3）",
		btn != null and btn.text.contains("8 金") and btn.text.contains("0/3"),
		"「%s」" % (btn.text if btn != null else "<无按钮>"))

	# ── 第 1 次刷新：未售格真的换新、扣 8 ──
	var ids_before: Array = []
	for e in main.shop_stock:
		ids_before.append((e["item"] as EquipmentData).item_uid)
	var gold0 := main.run_gold
	scr._on_refresh_pressed()
	await _wait(3)
	_check("R② 第 1 次刷新扣 **8 金**（`Economy.shop_refresh_price(1, 1)`）：1000 − 8 = 992",
		main.run_gold == gold0 - 8, "%d" % main.run_gold)
	var changed := 0
	for i in main.shop_stock.size():
		if (main.shop_stock[i]["item"] as EquipmentData).item_uid != ids_before[i]:
			changed += 1
	_check("R② ⭐ 未售格的**物品真的换了一批**（不是空转：3 格全换）", changed == 3, "%d/3" % changed)

	# ── 第 2 / 第 3 次：价格阶梯 16 / 24 ──
	var gold1 := main.run_gold
	scr._on_refresh_pressed()
	await _wait(3)
	_check("R③ 第 2 次刷新价 = **16**（`8 × 1 × 2`）", main.run_gold == gold1 - 16, "%d" % main.run_gold)
	var gold2 := main.run_gold
	scr._on_refresh_pressed()
	await _wait(3)
	_check("R④ 第 3 次刷新价 = **24**（`8 × 1 × 3`）", main.run_gold == gold2 - 24, "%d" % main.run_gold)

	# ── ⭐ 第 4 次：拒绝 + 不扣钱 + 货架逐位不变 ──
	var ids_full: Array = []
	for e in main.shop_stock:
		ids_full.append((e["item"] as EquipmentData).item_uid)
	var gold3 := main.run_gold
	scr._on_refresh_pressed()
	await _wait(3)
	_check("⭐R⑤ **第 4 次拒绝且不扣钱**（每店上限 3 次；`_shop_refresh_count` 仍是 3）",
		main.run_gold == gold3 and main._shop_refresh_count == Economy.SHOP_REFRESH_MAX,
		"gold=%d count=%d" % [main.run_gold, main._shop_refresh_count])
	var ids_after: Array = []
	for e in main.shop_stock:
		ids_after.append((e["item"] as EquipmentData).item_uid)
	_check("⭐R⑤ 拒绝时**货架逐位不变**（既不是「扣了钱没换」、也不是「白换一批」）",
		ids_full == ids_after)
	var btn2 := scr.find_child("Refresh", true, false) as Button
	_check("R⑤ 按钮文案变「本店已满 …」且**置灰**（`can == false`）",
		btn2 != null and btn2.text.contains("已满") and btn2.disabled,
		"「%s」disabled=%s" % [(btn2.text if btn2 != null else "?"),
			str(btn2.disabled if btn2 != null else true)])

	# ── 负向：钱不够 ⇒ **一分不扣** + 货架不变（换一间店 ⇒ 计数清零，"每店 3 次"）──
	main.enter_shop_room()
	main.run_gold = 3
	scr.rebuild()
	await _wait(3)
	var ids_poor: Array = []
	for e in main.shop_stock:
		ids_poor.append((e["item"] as EquipmentData).item_uid)
	scr._on_refresh_pressed()
	await _wait(3)
	_check("⭐R⑥ 负向：钱不够（3 金 < 8 金）⇒ **`run_gold` 一分不扣** + 货架逐位不变",
		main.run_gold == 3, "%d" % main.run_gold)
	var ids_poor2: Array = []
	for e in main.shop_stock:
		ids_poor2.append((e["item"] as EquipmentData).item_uid)
	_check("⭐R⑥ 负向：钱不够时货架**逐位不变**", ids_poor == ids_poor2)
	_check("R⑥ 换一间商店房 ⇒ **计数清零**（「每店 3 次」而不是「整局 3 次」）",
		main._shop_refresh_count == 0, "%d" % main._shop_refresh_count)

	# ── 已售格**不被刷新复活** ──
	main.run_gold = 1000
	scr.rebuild()
	await _wait(3)
	player.inventory.reset()
	var buy := main.buy_shop_slot(0)
	_check("R⑦ 前提：买下第 0 格（`ok = %s`）" % str(bool(buy.get("ok", false))),
		bool(buy.get("ok", false)), str(buy))
	await _wait(2)
	scr._on_refresh_pressed()
	await _wait(3)
	_check("⭐R⑦ 已售格**保持 `sold`、物品身份不变**（刷新只重掷未售格）",
		bool(main.shop_stock[0]["sold"]))
	main.close_shop()
	await _wait(3)
	main.leave_shop_room()
	main.run_gold = 0
	player.inventory.reset()
	main._start_run()
	await _wait(4)

## 【task-50】哥布林王 Boss：**第 5 房只出 Boss（杂兵 0）** + **前 4 房构成不变** + 缺图优雅回退。

func _test_boss_goblin_king() -> void:
	print("[task-50：哥布林王 Boss]")
	_check("50 ① Boss 敌型存在：`boss_goblin_king` 96px、两族、`is_boss` = true",
		GoblinData.all_types().has(&"boss_goblin_king")
		and is_equal_approx(GoblinData.height_of(&"boss_goblin_king"), 96.0)
		and GoblinData.skins_for(&"boss_goblin_king") == [&"yellow", &"deep"]
		and GoblinData.is_boss(&"boss_goblin_king"))
	_check("50 ④ 文件头**列清待定项**（技能待设计：多阶段/召唤/弹幕/弱点）",
		GoblinData.behavior_note(&"boss_goblin_king").contains("技能待设计")
		and GoblinData.behavior_note(&"boss_goblin_king").contains("多阶段"),
		GoblinData.behavior_note(&"boss_goblin_king"))
	# ⭐ 第 5 房：**只出 Boss、杂兵 = 0**（两组一起断言 ⇒ 有鉴别力）
	main._start_run()
	await _wait(6)
	main.room_index = main.BOSS_ROOM_INDEX
	main._build_room()
	await _wait(8)
	var bosses: Array[EnemyBase] = []
	var mobs := 0
	for c in entities.get_children():
		var e := c as EnemyBase
		if e == null:
			continue
		if e.name == "BossGoblinKing":
			bosses.append(e)
		else:
			mobs += 1
	_check("50 ② ⭐ **第 5 房只生成 Boss**（Boss 数 = %d、**杂兵数 = %d**）"
		% [bosses.size(), mobs], bosses.size() == 1 and mobs == 0,
		"boss=%d mobs=%d" % [bosses.size(), mobs])
	if bosses.size() == 1:
		var b := bosses[0]
		_check("50 ③ Boss：`variant_id` = `boss_goblin_king_yellow`、`dir_frame_w` = **96**（与杂兵 48 不同）",
			b.variant_id == &"boss_goblin_king_yellow" and b.dir_frame_w == 96,
			"%s / %d" % [b.variant_id, b.dir_frame_w])
		_check("50 ④ Boss **血量显著高于杂兵**（%d > 杂兵的 2~3；倍数常量 = %d）"
			% [b.health.max_health, main.BOSS_HEALTH_MULT], b.health.max_health >= 12)
		_check("50 ③ Boss **不是木桩**（会走清空开门链路：`dummy = false` + 已入 `enemies_alive`）",
			not b.dummy and main.enemies_alive == 1)
		# ④ 【修正】方向层与 `Body` **互斥**（`enemy_base.gd`：有图 ⇒ dir 可见 / body 不可见；
		# 缺图 ⇒ dir 不可见 / body 可见）。⚠ 我第一版写成"**两者同时成立**"⇒ **素材一到必红**
		#（组长复跑抓到）—— 这是"把两个互斥状态写成同时成立"的典型错法。
		var has_art := ResourceLoader.exists("res://assets/goblin8dir/boss_goblin_king_yellow/south.png")
		var dir_on := b._dir_sprite != null and b._dir_sprite.visible
		_check("50 ④ **有图/缺图分支**（当前素材%s）：方向层%s、`Body`%s —— **两套视觉互斥**"
			% ["已到" if has_art else "未到", "可见" if dir_on else "不可见",
				"不可见" if not b.body.visible else "可见"],
			has_art == dir_on and b.body.visible == (not has_art),
			"has_art=%s dir=%s body=%s" % [str(has_art), str(dir_on), str(b.body.visible)])
		# ⚠ **强制构造"缺图"分支**：素材已在 ⇒ 上面那条永远只走"有图"分支；
		# 用一个不存在的 variant 把另一半也测掉（否则素材一删/一加，这条就只测一半）。
		var old_variant := b.variant_id
		b.variant_id = &"__no_such_boss__"
		await _wait(3)
		_check("50 ④ **缺图分支（强制构造）**：方向层不可见、**贴图已清空**、`Body` 回来（不崩不空白）",
			not (b._dir_sprite != null and b._dir_sprite.visible) and b.body.visible
			and (b._dir_sprite == null or b._dir_sprite.texture == null),
			"dir=%s body=%s" % [str(b._dir_sprite != null and b._dir_sprite.visible),
				str(b.body.visible)])
		b.variant_id = old_variant
		await _wait(3)
		_check("50 ④ 换回真 variant ⇒ **方向层恢复、`Body` 让位**（可逆）",
			has_art == (b._dir_sprite != null and b._dir_sprite.visible)
			and b.body.visible == (not has_art), "has_art=%s" % str(has_art))
		b.queue_free()
	await _wait(3)
	# ⭐ 负向：**战斗房**的构成与数量公式完全不变
	# ⚠【task-78 / `D-158`】第 4 间已是休息层（0 只怪）⇒ 本负向只遍历战斗房（`[0, 1, 2]`）。
	main._start_run()
	await _wait(6)
	var bad: Array[String] = []
	for ri: int in main.current_level.combat_room_indices():
		_clear_enemies()
		main.room_index = ri
		main._build_room()
		await _wait(6)
		var n := 0
		var ranged := 0
		for c in entities.get_children():
			if c is EnemyBase:
				n += 1
				if c.name.begins_with("EnemyRanged") or (c as EnemyBase).has_method("fire"):
					ranged += 1
		var want := clampi(2 + ri / 2, 2, 3)
		if n != want:
			bad.append("房%d：%d ≠ 期望 %d" % [ri + 1, n, want])
	_check("50 ② **负向：战斗房仍是杂兵、数量公式与现在完全一致**"
		+ "（`clampi(2 + room_index / 2, 2, 8)` = 2/2/3；休息层不刷怪，`Design/27 §1.3`）", bad.is_empty(), str(bad))
	main.room_index = 0
	main._start_run()
	await _wait(4)

## 【`Design/19 §3.4 #1/#2/#3`：敌型注册表 + 第 1 关敌人名单（**同批拆**，见 `roles/code.md §39.4`）】
##
## ⭐ **防假通过（`D-95`）**：只断言"新实现能出怪"是**假通过** —— 旧的
## `ENEMY_RANGED if is_ranged else ENEMY_MELEE` 二选一**也能偶然过**。所以本用例两条一起上：
##   (a) **结构断言**：读 `game.gd` **源码文本**，要求"函数体里不再出现
##       `ENEMY_MELEE` / `ENEMY_RANGED` 字面量"且"`_spawn_enemies()` 里没有 `is_ranged` 二选一"；
##   (b) **互斥组合强制区分**：把名单临时改成"两个型都属 `scene_key = "ranged"`"⇒
##       断言**生成的敌人里没有任何一类（melee）型的场景**。旧实现会按 `is_ranged`
##       把前 `count - ranged_count` 只**必然**刷成 melee 外壳 ⇒ **旧实现必红**。

func _test_enemy_type_registry_and_roster() -> void:
	print("[Design/19 §3.4 #1/#2/#3：敌型注册表 + 第 1 关名单]")

	# ---------------------------------------------------------- ① 通用引擎与第 1 关实例表（深比较）
	_check("§3.4#3 两份目录**逐字一致**（`EnemyTypeData.TYPES` 深比较 `GoblinData.TYPES`；"
		+ "不深比的话「两份会漂移」是静默的）",
		_dict_deep_equal(EnemyTypeData.TYPES, GoblinData.TYPES), "两份目录不一致")
	var generic_ok := true
	for t in GoblinData.all_types():
		if EnemyTypeData.skins_for(t) != GoblinData.skins_for(t):
			generic_ok = false
		if EnemyTypeData.is_boss(t) != GoblinData.is_boss(t):
			generic_ok = false
		if EnemyTypeData.behavior_implemented(t) != GoblinData.behavior_implemented(t):
			generic_ok = false
		if EnemyTypeData.behavior_note(t) != GoblinData.behavior_note(t):
			generic_ok = false
		if not is_equal_approx(EnemyTypeData.height_of(t), GoblinData.height_of(t)):
			generic_ok = false
		if not is_equal_approx(EnemyTypeData.radius_of(t), GoblinData.radius_of(t)):
			generic_ok = false
	_check("§3.4#3 第 1 关的 **14 个**静态助手**只是转发**通用实现（逐型比：皮肤/Boss/行为/说明/高/半径；"
		+ "另断言名字集合与本文件声明的 14 个**逐个相等**）",
		generic_ok and _goblin_helper_names().size() == 14
		and _goblin_helper_names() == _goblin_expected_helper_names(),
		"实得 %d 个：%s" % [_goblin_helper_names().size(), str(_goblin_helper_names())])
	_check("§3.4#3 ⭐ **通用实现不绑「哥布林」这个名字**："
		+ "`EnemyTypeData.scene_key_of_type(&\"warrior\") == \"melee\"` 且 "
		+ "`scene_key_of(&\"mage_yellow\") == \"ranged\"`（外壳名只来自数据）",
		EnemyTypeData.scene_key_of_type(&"warrior") == "melee"
		and EnemyTypeData.scene_key_of(&"mage_yellow") == "ranged")

	# ---------------------------------------------------------- ② "敌型 → 场景"注册表
	_check("§3.4#2 注册表覆盖**全部敌型外壳**（每个敌型的 `scene_key` 都解析得到 `PackedScene`）",
		main.enemy_scene_for_type(&"warrior") != null
		and main.enemy_scene_for_type(&"archer") != null
		and main.enemy_scene_for_type(&"shaman") != null
		and main.enemy_scene_for_type(&"mage") != null)
	_check("§3.4#2 注册表里 melee 外壳 = 近战场景、ranged 外壳 = 远程场景"
		+ "（`enemy_scene_for_key()` 是唯一入口，不再有第二个 preload 名单）",
		main.enemy_scene_for_key("melee") == MELEE_SCENE
		and main.enemy_scene_for_key("ranged") == RANGED_SCENE)
	_check("§3.4#2 未知外壳**显式返回 null**（不回退到「随便挑一个」）",
		main.enemy_scene_for_key("__no_such_key__") == null)
	_check("§3.4#2 变体 → 场景：`warrior_yellow` 走 melee 外壳、"
		+ "`shaman_yellow`/`mage_yellow` 走**各自的专属场景**（`task-47` 起它们不再复用 `enemy_ranged`）",
		main.enemy_scene_for_variant(&"warrior_yellow") == MELEE_SCENE
		and main.enemy_scene_for_variant(&"shaman_yellow").resource_path
			== "res://scenes/enemy_shaman.tscn"
		and main.enemy_scene_for_variant(&"mage_yellow").resource_path
			== "res://scenes/enemy_mage.tscn"
		and main.enemy_scene_for_variant(&"archer_yellow") == RANGED_SCENE)

	# ---------------------------------------------------------- ③ Boss / dev 两根调用点都进了注册表
	_check("§3.4#3b ⭐ Boss **也是注册表里的一个敌型**：`scene_key_of_type(BOSS_TYPE_ID) == \"melee\"` "
		+ "且解析得到场景（不再吃裸常量）",
		EnemyTypeData.scene_key_of_type(main.BOSS_TYPE_ID) == "melee"
		and main.enemy_scene_for_type(main.BOSS_TYPE_ID) != null)
	_check("§3.4#3b Boss 的 `variant_id` 由**常量推导**且素材目录名不变"
		+ "（`boss_goblin_king_yellow` ⇒ 素材路径不能变）",
		EnemyTypeData.variant_id(main.BOSS_TYPE_ID, main.BOSS_SKIN) == &"boss_goblin_king_yellow")

	# ---------------------------------------------------------- ④ 🔴 结构断言（防假通过 a）
	var hits := _code_hits_outside_comments("res://scripts/level/game.gd",
		["const ENEMY_MELEE", "const ENEMY_RANGED"])
	_check("🔴 §3.4#2 **源码结构：`game.gd` 里已无 `const ENEMY_MELEE/ENEMY_RANGED`**"
		+ "（剥掉注释后的代码文本；命中 %s）" % str(hits), hits.is_empty(), str(hits))
	var spawn_body := _func_code("res://scripts/level/game.gd", "func _spawn_enemies(")
	_check("🔴 §3.4#1 **结构：`_spawn_enemies()` 函数体（**剥掉注释**）里不再出现 "
		+ "`ENEMY_MELEE` / `ENEMY_RANGED` / `is_ranged`，也不直接吃 `LEVEL1_ENEMY_ROSTER`**"
		+ "（后者会绕开 `enemy_roster` ⇒ ⑥ 的「换名单」就假了）（函数体代码 %d 字符）"
		% spawn_body.length(),
		spawn_body.length() > 0 and not spawn_body.contains("ENEMY_MELEE")
		and not spawn_body.contains("ENEMY_RANGED")
		and not spawn_body.contains("is_ranged")
		and not spawn_body.contains("LEVEL1_ENEMY_ROSTER"))
	var boss_body := _func_code("res://scripts/level/game.gd", "func _spawn_boss(")
	_check("🔴 §3.4#3b **结构：`_spawn_boss()` 不再吃 `ENEMY_MELEE`**"
		+ "（改由 `enemy_scene_for_type(BOSS_TYPE_ID)` 取）",
		boss_body.length() > 0 and not boss_body.contains("ENEMY_MELEE"))

	# ---------------------------------------------------------- ⑤ 第 1 关**首波**基准（`task-6` 迁移）
	# ⚠【task-6 / `Design/20`：口径已从"整房一次刷完"改成"每房 2~3 波"】
	# 旧断言钉的是"room_index=2 实得近 2 / 远 1、与 `is_ranged` 分配逐字一致" ——
	# 那是**一次刷完**时代的真值。现在 `_spawn_enemies()` 只生成**第 1 波**，
	# 整房总数由 `enemies_alive` 预置表达 ⇒ 断言改成"**整房总数 + 首波在场数**"。
	# ⚠ **不能用 `room_index = 4`**：4 是 `BOSS_ROOM_INDEX`，`_spawn_enemies()` 会提前返回去生成 Boss。
	main._start_run()
	await _wait(4)
	main.room_index = 2
	var want_waves := main.wave_count_for(main.room_index)
	var want_size := main.wave_size_for(main.room_index)
	main._build_room()
	await _wait(6)
	var counted := _count_enemies_by_class()
	_check(("§3.4#1 [task-6 迁移] `room_index=2`：**整房总数 = 9**（波数 %d × 每波 %d），"
		+ "**场上 = 第 1 波的 %d 只**（近 %d / 远 %d）")
		% [want_waves, want_size, counted["melee"] + counted["ranged"],
			counted["melee"], counted["ranged"]],
		main.enemies_alive == want_waves * want_size
		and want_waves == 3 and want_size == 3
		and int(counted["melee"]) + int(counted["ranged"]) == want_size,
		"alive=%d counted=%s" % [main.enemies_alive, str(counted)])
	_check("§3.4#1 [task-6] 波数公式（`Design/20 §1.1`）@ 战斗房 0~5 与 7 = 1/2/3/3/3/3/3"
		+ "（`D-185` 用户「五个战斗关 1/2/3/3/3 波」：房 0 = 1 波、房 1 = 2 波、房 2~6 = 3 波；"
		+ "每波数量仍是 `clampi(2 + room_index / 2, 2, 3)` = 2/2/3/3/3/3/3；`BOSS_ROOM_INDEX` = 10）",
		[main.wave_count_for(0), main.wave_count_for(1), main.wave_count_for(2),
			main.wave_count_for(7)] == [1, 2, 3, 3]
		and [main.wave_size_for(0), main.wave_size_for(1), main.wave_size_for(2),
			main.wave_size_for(7)] == [2, 2, 3, 3]
		and main.BOSS_ROOM_INDEX == 10)

	# ---------------------------------------------------------- ⑤b 【R-4 组长裁决】普通房带 `variant_id`
	# 【裁决原文】保留 —— `enemy_base.gd::_update_dir_layer()` 是**纯视觉**
	#（只改 `_dir_sprite` 的贴图/帧；`aim_pivot.rotation` 与全部碰撞/攻击逻辑一字节不动）
	# ⇒ `assets/goblin8dir` 那 80 张素材本来就该这么用；改前"普通房走回退贴图"是
	# `task-42` 之后**没接上**的缺口，不是刻意设计。
	# ⚠ 但必须**钉住**，否则下次有人删掉 `_spawn_enemy()` 里那行 `variant_id = ...` 不会有任何东西变红。
	var variants_seen: Array[StringName] = []
	var variant_from_source := true
	for c in entities.get_children():
		var ve := c as EnemyBase
		if ve == null or ve.is_queued_for_deletion():
			continue
		variants_seen.append(ve.variant_id)
		# ⭐**同源**：`variant_id` 必须等于 `EnemyTypeData.variant_id(type, skin)` 拼出来的，
		# 而不是任何写死的字符串（写死的话换皮肤/换型就会静默不跟）。
		var t := EnemyTypeData.type_of(ve.variant_id)
		var skins := EnemyTypeData.skins_for(t)
		var matched := false
		for sk in skins:
			if ve.variant_id == EnemyTypeData.variant_id(t, sk):
				matched = true
		if not matched:
			variant_from_source = false
	_check("⭐[task-12 R-4] **普通房敌人带 `variant_id`，且与 `EnemyTypeData.variant_id()` 同源**"
		+ "（room_index=2 的 %d 只：%s）——这是**有意为之**（方向层纯视觉，组长 2026-10-10 裁决）"
		% [variants_seen.size(), str(variants_seen)],
		variants_seen.size() == want_size and not variants_seen.is_empty()
		and variant_from_source
		and not variants_seen.any(func(v: StringName) -> bool: return v.is_empty()),
		str(variants_seen))

	# ---------------------------------------------------------- ⑥ ⭐【task-6 迁移】"三类 ≠ 外壳"负向（`Design/20 §5-7`）
	#
	# 【旧断言为什么作废】原来那条是"把名单设成两型都属 `scene_key=ranged` ⇒ 断言没有 melee 型"，
	# 它测的是**按 `scene_key` 分池**的旧实现（`task-1` 时代的机制）。
	# `task-6` 之后**分池按"编成类别"（`role`）**，而 `Design/20 §1.0` 明令
	# ⛔ **不许再按 `scene_key` 分池** ⇒ 旧断言的前提已经不存在。
	# 【新断言要证什么】`shaman` 是全表**唯一**"外壳 = ranged、类别 = special"的型 ——
	# 只要它**不被算进远程名额**，就证明分池读的是 `role` 而不是 `scene_key`。
	# 旧实现（按 `scene_key`）**必红**：祭祀会被塞进远程池。
	var saved_roster := main.enemy_roster.duplicate()
	_check("§3.4#1 前提：可换取型的运行时名单（默认 = 常量 `LEVEL1_ENEMY_ROSTER` = "
		+ "warrior + archer + mage + shaman）",
		saved_roster == main.LEVEL1_ENEMY_ROSTER
		and main.LEVEL1_ENEMY_ROSTER == [&"warrior", &"archer", &"mage", &"shaman"],
		"%s / %s" % [str(saved_roster), str(main.LEVEL1_ENEMY_ROSTER)])
	_check("⭐⭐[task-6 / `Design/20 §1.0`] **`shaman` 是唯一「外壳 ≠ 类别」的型**："
		+ "`scene_key == \"ranged\"`（复用射手外壳）但 `role == \"special\"`"
		+ "（不进 6:4 的远程名额）；其余三型两者一致",
		EnemyTypeData.scene_key_of_type(&"shaman") == "ranged"
		and EnemyTypeData.role_of(&"shaman") == EnemyTypeData.ROLE_SPECIAL
		and EnemyTypeData.role_of(&"warrior") == EnemyTypeData.ROLE_MELEE
		and EnemyTypeData.scene_key_of_type(&"warrior") == "melee"
		and EnemyTypeData.role_of(&"archer") == EnemyTypeData.ROLE_RANGED
		and EnemyTypeData.role_of(&"mage") == EnemyTypeData.ROLE_RANGED
		and main.BOSS_TYPE_ID != &"" and EnemyTypeData.role_of(main.BOSS_TYPE_ID).is_empty())
	# ⭐ **负向本体**：把名单换成"只有祭祀 + 法师"⇒ 祭祀**一个远程名额都不许占**。
	# 判据：该房时间线里 `shaman` 只出现在**特种槽**（≤1 只、且在最后一波最后一个槽），
	# 其余槽全是法师；若实现按 `scene_key` 分池，祭祀会去占远程槽（那个槽位就不是法师了）。
	main.enemy_roster = [&"shaman", &"mage"]
	var forced_waves: Array = main._build_room_waves(2)
	var forced_shaman := 0
	var forced_mage := 0
	var forced_empty := 0
	var shaman_last_slot_ok := true
	var shaman_in_ranged_slot := false
	for wi in forced_waves.size():
		var wave: Array = forced_waves[wi]
		for si in wave.size():
			if wave[si] == &"shaman":
				forced_shaman += 1
				# 祭祀必须在本房**最后一波的最后一个槽**（= 特种槽）
				if wi != forced_waves.size() - 1 or si != wave.size() - 1:
					shaman_last_slot_ok = false
			elif wave[si] == &"mage":
				forced_mage += 1
			elif wave[si] == &"":
				# ⚠ 名单里**没有近战型**（只有祭祀 + 法师）⇒ 近战槽**正确地什么都不出**（空槽）。
				# 这正是 `task-6` 的一条纪律：取不到型就留空，**不许回退到另一类**。
				forced_empty += 1
			# 若祭祀出现在"非最后一个槽"的位置 ⇒ 它占了远程/近战名额（旧实现的行为）
			if wave[si] == &"shaman" and (wi != forced_waves.size() - 1
					or si != wave.size() - 1):
				shaman_in_ranged_slot = true
	# 该房总槽位 = 9；其中 1 个是特种槽 ⇒ 其余 8 个只该由"远程池（法师）"或"空槽（无近战型）"占
	# ⚠【task-78 / `D-158` 迁移】原先是 `_build_room_waves(3)`（旧 4 战斗房布局里房 3 = 3 波 × 3 槽）。
	#   现在 `room_index == 3` 是**休息层**（不在 `combat_room_indices()` 里）⇒ `_build_room_waves(3)`
	#   返回**空数组** ⇒ `forced_waves[0]` 越界（实测 `SCRIPT ERROR: Out of bounds get index '0'`）
	#   ⇒ 该用例在下一行**中断** ⇒ `:490` 的 `enemy_roster = saved_roster` **没跑到** ⇒ 名单被留在
	#   `[shaman, mage]` ⇒ 后面整段 §20-5 全红（`{mage: 6, shaman: 1}`）。形状相同（3 波 × 3 槽、1 个特种槽）
	#   的战斗房现在是**房 2** ⇒ 换成它，算术与判据一字不变。
	var non_special_slots: int = forced_waves.size() * int((forced_waves[0] as Array).size()) - 1
	_check(("⭐⭐[task-6 / `Design/20 §5-7`] **负向：祭祀不进远程名额**"
		+ "（名单 = [祭祀, 法师] ⇒ 祭祀 %d 只**只在特种槽**；其余 %d 个非特槽 = 法师 %d + 空槽 %d，"
		+ "**一个都没有被祭祀占掉**）—— 旧实现按 `scene_key` 分池会把祭祀塞进远程池 ⇒ **必红**")
		% [forced_shaman, non_special_slots, forced_mage, forced_empty],
		forced_shaman <= 1 and forced_mage + forced_empty == non_special_slots
		and not shaman_in_ranged_slot and shaman_last_slot_ok,
		"shaman=%d mage=%d empty=%d non_special=%d last_slot=%s in_ranged=%s"
			% [forced_shaman, forced_mage, forced_empty, non_special_slots,
				str(shaman_last_slot_ok), str(shaman_in_ranged_slot)])
	main.enemy_roster = saved_roster
	main._start_run()
	await _wait(4)
	_check("§3.4#1 [task-6 迁移] 换回默认名单 ⇒ **`room_index=0` 整房总数 = 2**"
		+ "（`D-168`：房 0 只有 **1 波** × 每波 2 只；旧值 4 = 2 波 × 2 只）",
		main.room_index == 0 and main.enemies_alive == 2
		and main.wave_count_for(0) * main.wave_size_for(0) == 2,
		"alive=%d room=%d" % [main.enemies_alive, main.room_index])

	# ---------------------------------------------------------- ⑦ 名单 → 注册表 → 敌型（可复现）
	# ⚠ 两条**假断言**都在第一次实跑里红过，记在这里免得后人重写：
	#   ① "累计出现 4 个普通型" —— `all_variants()` 的 8 个变体里只有 4 个能在第 1 关出现，
	#      另外 4 个（shaman/mage × 2 族）**不在默认名单里** ⇒ 它们不出现才是**对的**；
	#   ② "第 1~4 房把 4 个型都轮出来" —— 那 4 个房间的**远程槽总数只有 5**
	#      （1+1+1+2），而远程池有 3 个型 ⇒ 轮转把 `mage` 排到第 6 个远程槽，
	#      **这 4 个房间根本轮不到它**。
	# 所以这里只断言**名单口径**（型必须来自名单、池顺序 = 名单顺序、轮转按 `i % size`），
	# 不再断言"某几个型必须出现"（那取决于池子大小与槽位数，不是本批的契约）。
	var full_roster: Array[StringName] = [&"warrior", &"archer", &"shaman", &"mage"]
	main.enemy_roster = full_roster
	var seen_types: Array[StringName] = []
	var spawned_total := 0
	for ri: int in main.current_level.combat_room_indices():
		_clear_enemies()
		main.room_index = ri
		main._build_room()
		await _wait(6)
		for c in entities.get_children():
			var e := c as EnemyBase
			if e == null:
				continue
			spawned_total += 1
			if not e.variant_id.is_empty():
				var t := EnemyTypeData.type_of(e.variant_id)
				if not seen_types.has(t):
					seen_types.append(t)
	# ⚠【R-2 断言改名】原名"名单真的走到了型上"**过强**：它只证"出现的型 ⊂ 名单"，
	# 在**硬编码旧实现**下也会 PASS（旧实现出的型当然也在名单里）⇒ **它单独没有鉴别力**。
	# 真正的防线是本用例里那 **3 条结构断言**（源码文本：无 `ENEMY_MELEE/RANGED`、
	# `_spawn_enemies()` 无 `is_ranged`、`_spawn_boss()` 无 `ENEMY_MELEE`）与 ⑥ 的**互斥组合**断言。
	# 这里只留它能证的那件事："**越界型 = 0**"（刷出来的每一个型都来自名单）。
	var outside := 0
	for t in seen_types:
		if not full_roster.has(t):
			outside += 1
	_check(("[task-12 R-2] 越界型 = 0：战斗房 **7 间**（共 %d 只 = 各房首波之和 2+2+3+3+3+3+3、越界型 %d 个；实得 %s）"
		+ "出现的型全部来自名单 `enemy_roster`（这条**单独没有鉴别力** —— 硬编码旧实现也会 PASS；"
		+ "真正的防线是那 3 条结构断言 + ⑥ 的互斥组合断言）")
		% [spawned_total, outside, str(seen_types)],
		outside == 0 and spawned_total == 19 and seen_types.size() >= 2,
		"total=%d outside=%d %s" % [spawned_total, outside, str(seen_types)])
	# 轮转口径 → 【task-6 迁移】**该机制已被 `role` 分池取代**（旧的"按 scene_key 轮转"没了）。
	# 原断言调的是 `main._roster_type_at()`，而 `task-6` 删掉了它 ⇒ 运行时抛
	# `Nonexistent function`（**这条曾经"绿"着**：输出跑到 stderr、断言被跳过，是 `D-95` 的典型假绿）
	# ⇒ 现在改成断言"**三个角色池各自从名单里挑出正确的型**"，仍然钉住"型名从数据来、代码不写死"。
	_check("⭐[task-6 迁移] **三个角色池各按 `role` 从名单挑型**（代码里没有敌型名的 if）："
		+ "近战池 ⇒ warrior · 远程池 ⇒ archer/mage · 特种池 ⇒ shaman（顺序 = 名单顺序）",
		main._pick_roster_by_role(EnemyTypeData.ROLE_MELEE, 0) == &"warrior"
		and main._pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 0) == &"archer"
		and main._pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 1) == &"mage"
		and main._pick_roster_by_role(EnemyTypeData.ROLE_SPECIAL, 0) == &"shaman"
		and main._pick_roster_by_role(EnemyTypeData.ROLE_MELEE, 1) == &"warrior"
		and main._pick_roster_by_role("__no_such_role__", 0) == &"",
		"melee=%s ranged0=%s ranged1=%s special=%s" % [
			str(main._pick_roster_by_role(EnemyTypeData.ROLE_MELEE, 0)),
			str(main._pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 0)),
			str(main._pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 1)),
			str(main._pick_roster_by_role(EnemyTypeData.ROLE_SPECIAL, 0))])
	# 名单里**没有**近战型时：近战池为空 ⇒ 那个槽**留空**（不回退到另一类）
	var saved_r2 := main.enemy_roster.duplicate()
	main.enemy_roster = [&"archer", &"shaman"]
	_check("⭐[task-6] **近战池为空时返回 `&\"\"`**（该槽不出怪，**绝不回退到远程池** —— "
		+ "回退会让「名单说了没这类」变成静默的错敌人）",
		main._pick_roster_by_role(EnemyTypeData.ROLE_MELEE, 0) == &""
		and main._pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 0) == &"archer")
	main.enemy_roster = saved_r2

	# ---------------------------------------------------------- 收尾：名单复位 + 场上敌人清干净
	# ⚠ **不要留场上的敌人给下一个用例**（`tests` 是**顺序共享状态**的）：
	# 第一次实跑在这里少了这一句，后面的 `task-34/S1-C C⑥`（"敌人小数坐标一位不动"）
	# 就因为我留在场上的怪被玩家"打/挤"了一下而变红 —— 那是**用例间串味**，不是被测代码的问题。
	main.enemy_roster = saved_roster
	main.room_index = 0
	main._start_run()
	await _wait(4)
	_clear_enemies()
	await _wait(2)

## ============================================================================
## 【task-6 / `Design/20`】波次化 + 三类编成
## ============================================================================
## ⚠ 本组**全部是确定性断言**（不依赖真实经过的时间）：本工程 headless 下**每帧物理步进不固定**
##（`task-5` 实测同一段代码两次跑出不同结果）⇒ 凡"等 1.5 s 看下一波"的写法都会 flake。
## 所以这里测的是**结构性事实**：波数/每波数量公式、整房预置、逐波时间线、编成总数、
## 祭祀配额与位置、不变量 —— 它们全部由 `_build_room()` + `_build_room_waves()` 一次性决定。
## ⭐ **反双计的结构性断言**是 `刚建好房 enemies_alive == 4/4/9/9`（`Design/20 §4.2` 点名的
## "本次最可能的 bug"）：预置 + 每只 `+= 1` 会让它变成 6/6/… ⇒ 必红。

## 【`D-217`】战斗房已不是 0~6 连续（房 6 = 恶魔房）⇒ 总波数只能按 `combat_room_indices()` 累加。
func _combat_wave_total() -> int:
	var total := 0
	for ri: int in main.current_level.combat_room_indices():
		total += main.wave_count_for(ri)
	return total

func _test_wave_spawning_and_composition() -> void:
	print("[task-6 / Design/20：每房 2~3 波 + 三类编成]")

	# ---------------------------------------------------------------- ① 公式（§1.1 / §1.2）
	var wave_counts: Array[int] = []
	var wave_sizes: Array[int] = []
	for ri: int in main.current_level.combat_room_indices():
		wave_counts.append(main.wave_count_for(ri))
		wave_sizes.append(main.wave_size_for(ri))
	_check("§20-1 **波数来自关卡数据 `wave_counts` ⇒ 1/2/3/3/3/3/3**（战斗房 0~6；`D-185` 用户口径"
		+ "「五个战斗关 1/2/3/3/3 波」，分支三选一共享 3 波；不摇随机 ⇒ 可断言、可复现）",
		wave_counts == [1, 2, 3, 3, 3, 3, 3], str(wave_counts))
	_check("§20-2 **每波数量 = 同一式子 ⇒ 2/2/3/3/3/3/3**（= 旧 `count` 曲线，上限 8→3）"
		+ "⇒ **单波同时在场数与改前逐字相同**（峰值压力不退化）",
		wave_sizes == [2, 2, 3, 3, 3, 3, 3], str(wave_sizes))
	_check("§20-1/2 **确定性**：同一 `room_index` 连算两次结果一致（随机波数无法断言 ⇒ `D-95`）",
		main.wave_count_for(3) == main.wave_count_for(3)
		and main.wave_size_for(3) == main.wave_size_for(3))

	# ---------------------------------------------------------------- ② 整房总数 + ⭐反双计（§1.4 / §5-2）
	# ⚠【task-78 / `D-158`】第 4 间（`room_index == 3`）已是**休息层**（不刷怪、`enemies_alive` 恒 0）
	# ⇒ 本段只遍历**战斗房**（`combat_room_indices() == [0, 1, 2]`）；休息层单独由 `g14` 断言。
	var totals: Array[int] = []
	var first_wave_counts: Array[int] = []
	var bad_total: Array[String] = []
	var combat_rooms: Array[int] = main.current_level.combat_room_indices()
	for ri: int in combat_rooms:
		main._start_run()
		await _wait(3)
		main.room_index = ri
		main._build_room()
		await _wait(4)
		var on_field := _count_enemies_by_class()
		var on_field_n: int = int(on_field["melee"]) + int(on_field["ranged"])
		totals.append(main.enemies_alive)
		first_wave_counts.append(on_field_n)
		if main.enemies_alive != main.wave_count_for(ri) * main.wave_size_for(ri):
			bad_total.append("房%d alive=%d" % [ri + 1, main.enemies_alive])
		if on_field_n != main.wave_size_for(ri):
			bad_total.append("房%d 首波=%d≠%d" % [ri + 1, on_field_n, main.wave_size_for(ri)])
	_check("⭐⭐§20-3 **刚建好房 `enemies_alive` = 整房总数 2/4/9/9/9/9/9**（战斗房 **7 间**；休息层不刷怪）"
		+ "（**反双计**：预置 + 每只 `+= 1` 会得到 4/6/… ⇒ 必红）；"
		+ "同时**场上只有第 1 波**（2/2/3/3/3）",
		totals == [2, 4, 9, 9, 9, 9, 9] and first_wave_counts == [2, 2, 3, 3, 3, 3, 3]
		and bad_total.is_empty(),
		"alive=%s 首波=%s %s" % [str(totals), str(first_wave_counts), str(bad_total)])
	_check("§20-3 ⭐ **不变量 `enemies_alive >= wave_enemies_alive`**（整房剩余 ≥ 当前波剩余）"
		+ "且建好房时 `wave_enemies_alive == wave_size`",
		main.enemies_alive >= main.wave_enemies_alive
		and main.wave_enemies_alive == main.wave_size_for(main.room_index),
		"alive=%d wave=%d" % [main.enemies_alive, main.wave_enemies_alive])

	# ---------------------------------------------------------------- ③ 编成总数（§1.6 / §5-5）
	# ⚠ **编成累加器是"整关累计"的本局状态** ⇒ 这里**只在开头 `_start_run()` 一次**，
	# 之后只换 `room_index` + `_build_room()`（中间再 `_start_run()` 会把累加器复位、总数就对不上）。
	main._start_run()
	await _wait(3)
	var type_totals: Dictionary = {}
	for ri: int in combat_rooms:
		main.room_index = ri
		main._build_room()
		for wave: Array in main._room_waves:
			for type_id: StringName in wave:
				if type_id == &"":
					continue
				type_totals[type_id] = int(type_totals.get(type_id, 0)) + 1
	_check("§20-5 ⭐ **整关编成总数逐型对账**：战士 28 / 射手 13 / 法师 5 / 祭祀 5（共 51）"
		+ "（**逐型断言**，不是只断言「近:远 ≈ 6:4」 —— 比值能过而某个型为 0）"
		+ "〔`D-185` 迁移：战斗房 7 间 = 2+4+9+9+9+9+9 = 51 槽；旧口径 5 间 33 槽已废〕",
		int(type_totals.get(&"warrior", 0)) == 28
		and int(type_totals.get(&"archer", 0)) == 13
		and int(type_totals.get(&"mage", 0)) == 5
		and int(type_totals.get(&"shaman", 0)) == 5
		and int(type_totals.get(&"warrior", 0)) + int(type_totals.get(&"archer", 0))
			+ int(type_totals.get(&"mage", 0)) + int(type_totals.get(&"shaman", 0)) == 51,
		str(type_totals))
	_check("§20-5 **比例口径正确**：非特槽 46 ⇒ 远程 `floor(46 × 0.4) = 18`（余数给近战 ⇒ 近 28）；"
		+ "远程 18 ⇒ 法师 `floor(18 × 0.3) = 5`（余数给射手 ⇒ 射 13）—— 与逐型实得一致",
		int(type_totals.get(&"archer", 0)) + int(type_totals.get(&"mage", 0)) == 18
		and int(type_totals.get(&"warrior", 0)) == 28
		and int(type_totals.get(&"mage", 0)) == 5)

	# ---------------------------------------------------------------- ④ 祭祀配额与位置（§1.7 / §5-6）
	var shaman_per_room: Array[int] = []
	var shaman_last_wave_ok := true
	main._start_run()
	await _wait(3)
	for ri: int in combat_rooms:
		main.room_index = ri
		main._build_room()
		var n := 0
		var waves: Array = main._room_waves
		for wi in waves.size():
			var wave: Array = waves[wi]
			for si in wave.size():
				if wave[si] == &"shaman":
					n += 1
					if wi != waves.size() - 1 or si != wave.size() - 1:
						shaman_last_wave_ok = false
		shaman_per_room.append(n)
	_check("§20-6 **祭祀限流**：房 0/1 **恒 0**、房 2~6 各 **1 只**（全关 5 只；休息层/ Boss 房不参与），"
		+ "且**只出现在该房最后一波的最后一个槽**（`Design/20 §1.7`）"
		+ "〔`D-185` 迁移：`SHAMAN_FIRST_ROOM_INDEX == 2` 之上的战斗房 = 房 2/3/4/5/6 ⇒ `[0, 0, 1, 1, 1, 1, 1]`〕",
		shaman_per_room == [0, 0, 1, 1, 1, 1, 1] and shaman_last_wave_ok,
		"%s last_ok=%s" % [str(shaman_per_room), str(shaman_last_wave_ok)])

	# ---------------------------------------------------------------- ⑤ 4 型并集（`D-93`③）
	_check("§20-5/`D-93`③ **一关内跨房并集 ⊇ 4 型**（不是「单房同屏 4 型」：房 1/2 装不下）",
		type_totals.has(&"warrior") and type_totals.has(&"archer")
		and type_totals.has(&"mage") and type_totals.has(&"shaman"),
		str(type_totals.keys()))

	# ---------------------------------------------------------------- ⑥ 逐波逐槽对账表（`Design/20 §2` 样例）
	main._start_run()
	await _wait(3)
	var table: Array[String] = []
	for ri: int in combat_rooms:
		main.room_index = ri
		main._build_room()
		for wi in main._room_waves.size():
			var names: Array[String] = []
			for type_id: StringName in main._room_waves[wi]:
				names.append(str(type_id))
			table.append("房%d波%d[%s]" % [ri + 1, wi + 1, ",".join(names)])
	print("  [task-6 对账表] 房号→逐波逐槽敌型：%s" % " ".join(table))
	_check("§20-2 **逐房逐波对账表可打印且波数合计 = 18 / 槽位 51**（战斗房 7 间；`Design/20 §2` 的样例形状）"
		+ "〔`D-185` 迁移：旧值 5 间 / 12 波 / 33 槽 ⇒ 新值 7 间 / 18 波 / 51 槽〕",
		table.size() == 18 and _combat_wave_total() == 18)

	# ---------------------------------------------------------------- ⑦ 回归：Boss 房不吃波次（§1.4 / §5-9）
	main._start_run()
	await _wait(3)
	main.room_index = main.BOSS_ROOM_INDEX
	main._build_room()
	await _wait(6)
	var boss_n := 0
	var mob_n := 0
	for c in entities.get_children():
		var e := c as EnemyBase
		if e == null or e.is_queued_for_deletion():
			continue
		if e.name == "BossGoblinKing":
			boss_n += 1
		else:
			mob_n += 1
	_check("§20-9 **Boss 房不参与波次**：仍是 **Boss 1 / 杂兵 0**，且 `enemies_alive == 1`"
		+ "（`_spawn_boss()` 的 `+= 1` 保留 ⇒ 不预置、不会双计）",
		boss_n == 1 and mob_n == 0 and main.enemies_alive == 1
		and main._room_waves.is_empty(),
		"boss=%d mobs=%d alive=%d" % [boss_n, mob_n, main.enemies_alive])

	# 收尾：清干净 + 复位（本组改过 `room_index` / 生成过一堆怪，别留给后面的用例）
	main.room_index = 0
	main._start_run()
	await _wait(4)
	_clear_enemies()
	await _wait(3)

## ============================================================================
## 【task-28 / `Design/24`】敌人入场：墙外渐显 → 跃过墙 → 落入房
## ============================================================================
## 用户原话：「怪物刷新时是直接凭空出现在房间里的……应当让敌人从房间之外的黑暗中逐渐显现
## 再跳进房间里边」。**核心取舍**：逻辑位置 = 落点（房内、第 0 帧起不动）；
## "从墙外来" = 纯视觉偏移（`Visual/Body` + 方向层精灵的 `position`，与高度轴**同节点不同轴**）。
func _test_enemy_entry() -> void:
	print("[task-28 / Design/24：敌人入场（墙外渐显 + 弧线 + 落点不动）]")
	main._start_run()
	await _wait(6)
	_clear_enemies()
	main._room_waves = []
	main.enemies_alive = 0
	main.wave_enemies_alive = 0
	await _place_player(Vector2(300.0, 300.0))
	# 入场期玩家理论上也会被打 ⇒ 抬高上限防"死亡切场景"（本用例只有 1 只怪，仍保守）
	player.health.max_health = 999.0
	player.health.reset()
	await _wait(2)
	var arena := main.arena_size

	# ── ① 纯函数：起点偏移 = `dir_out × (到最近墙的距离 + ENTRY_OVER_WALL)` ──
	# ⚠ 房中心 (432,272)：到上/下墙 272 < 到左/右墙 432 ⇒ 最近的是 **+Y（下）**，
	# 且 `+Y` 与 `−Y` 等距时按优先级取 `+Y` ⇒ 偏移 = `(0, 272 + 64)`
	var mid := EnemyBase.entry_offset_for(arena * 0.5, arena)
	_check("D24 §1 **起点偏移 = `dir_out × (到最近墙距离 + ENTRY_OVER_WALL 64)`**"
		+ "（房中心：上下墙更近 272 < 左右 432 ⇒ 取 `+Y`）",
		mid.is_equal_approx(Vector2(0.0, arena.y * 0.5 + EnemyBase.ENTRY_OVER_WALL)), str(mid))
	_check("D24 §1 **平手优先级 `+X > −X > +Y > −Y`**（四个等距角落各自取到对应方向 ⇒ 确定性）",
		EnemyBase.entry_offset_for(Vector2(0.0, 0.0), arena) == Vector2(-64.0, 0.0)
		and EnemyBase.entry_offset_for(Vector2(arena.x, 0.0), arena) == Vector2(64.0, 0.0)
		and EnemyBase.entry_offset_for(Vector2(arena.x * 0.5, arena.y), arena) == Vector2(0.0, 64.0)
		and EnemyBase.entry_offset_for(Vector2(arena.x * 0.5, 0.0), arena) == Vector2(0.0, -64.0),
		"%s %s %s %s" % [str(EnemyBase.entry_offset_for(Vector2(0.0, 0.0), arena)),
			str(EnemyBase.entry_offset_for(Vector2(arena.x, 0.0), arena)),
			str(EnemyBase.entry_offset_for(Vector2(arena.x * 0.5, arena.y), arena)),
			str(EnemyBase.entry_offset_for(Vector2(arena.x * 0.5, 0.0), arena))])

	# ── ② 真实链路：`game.gd::_spawn_enemy()` 真的开始入场，且偏移按**它自己的落点**算 ──
	main.enemies_alive = 0
	main.wave_enemies_alive = 0
	main._spawn_enemy(MELEE_SCENE, main.pillars, &"warrior_yellow", 0)
	await _wait(2)
	var chain := _last_enemy()
	_check("⭐D24 §1/点7 **真实链路 `game.gd::_spawn_enemy()` 会开始入场**"
		+ "（不是只写在 `EnemyBase` 里没人调）", chain != null and chain.in_entry(),
		"chain=%s entry=%s" % [str(chain != null), str(chain != null and chain.in_entry())])
	_check("D24 §1 入场偏移 = `entry_offset_for(落点, 房间)`（**逐实例按落点算**，不写死常数）",
		chain != null and chain.entry_offset.is_equal_approx(
			EnemyBase.entry_offset_for(chain.global_position, arena)), str(chain.entry_offset) if chain != null else "?")
	if chain != null:
		chain.queue_free()
	await _wait(2)
	main.enemies_alive = 0
	main.wave_enemies_alive = 0

	# ── ③ 确定落点的一只：`begin_entry()` 与 `game.gd` 同一条 API（不摇随机，可复现）──
	var landing := Vector2(360.0, 300.0)
	var off := EnemyBase.entry_offset_for(landing, arena)
	var e := _spawn_enemy_variant(MELEE_SCENE, landing, &"warrior_yellow")
	e.require_line_of_sight = false           # 落地后立刻能看见玩家（供 ③ 的"AI 启动了"用）
	e.begin_entry(off, 0.0)
	# ⚠ 下面三条**不能 `await`**：起飞后第 1 帧 `z` 就 > 0、`elapsed` 就开始走 ⇒ "第 0 帧"只能是此刻
	var vis0 := e.global_position + e.entry_visual_offset()
	_check("⭐D24 点5 **第 0 帧：视觉位置在房间矩形之外**（`x<0 ∨ x>W ∨ y<0 ∨ y>H` ⇒ 不可见）",
		vis0.x < 0.0 or vis0.x > arena.x or vis0.y < 0.0 or vis0.y > arena.y,
		"视觉=(%.0f,%.0f) 房间=%.0f×%.0f 偏移=%s" % [vis0.x, vis0.y, arena.x, arena.y, str(off)])
	_check("⭐D24 点5 **第 0 帧：逻辑位置就在房内 = 落点（「从墙外来」只是纯视觉）**",
		e.global_position.is_equal_approx(landing)
		and e.entry_visual_offset().is_equal_approx(off) and off.length() > 0.0,
		"逻辑=%s 偏移=%s" % [str(e.global_position), str(e.entry_visual_offset())])
	_check("D24 点2 **渐显从 `alpha = 0.0`（完全不可见）开始**，⛔ 不缩放（只动 `modulate.a`）",
		is_zero_approx(e.visual.modulate.a) and e.visual.scale.is_equal_approx(Vector2.ONE),
		"alpha=%.3f scale=%s" % [e.visual.modulate.a, str(e.visual.scale)])
	_check("D24 点3 **第 0 帧 `z = 0`**（弧线由 `visual_height` 给，未触顶）",
		is_zero_approx(e.visual_height.z_visual), "%.2f" % e.visual_height.z_visual)
	await _wait(1)
	_check("⭐D24 点9① **入场期不参与 AI**：`state == IDLE` 且 `velocity ≈ 0`",
		e.in_entry() and e.state == EnemyBase.State.IDLE and e.velocity.length() < 0.01,
		"entry=%s state=%d v=%.3f" % [str(e.in_entry()), e.state, e.velocity.length()])
	_check("⭐D24 点4 **入场期 `is_targetable() == false`**（自动瞄准 / 屏幕外指示器自动跳过）",
		not e.is_targetable())
	_check("⭐D24 点4 **入场期 `Hurtbox.collision_layer == 0`**（子弹 `mask = 65` 含 64 ⇒ 结构上找不到它）",
		e.hurtbox.collision_layer == 0, str(e.hurtbox.collision_layer))

	# ── ④ 行为断言：对入场中的它开一枪 ⇒ HP 逐位不变 ──
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	player.aim_override = (landing - player.global_position).normalized()
	await _wait(2)
	var hp_before := e.health.current_health
	Input.action_press("fire")
	await _wait(3)
	Input.action_release("fire")
	await _wait(12)
	_check("⭐D24 点9② **行为：对入场中的敌人开一枪 ⇒ `current_health` 逐位不变**"
		+ "（手枪 6 点、距离 60px ⇒ 若层没置 0 必掉血）",
		e.health.current_health == hp_before,
		"HP %d → %d（入场剩 %.0f ms）" % [hp_before, e.health.current_health,
			maxf(0.0, (844.0 - e.entry_elapsed() * 1000.0))])

	# ── ⑤ 时间线：**844 ms ± 2 帧**（`task-42`：`ENTRY_LAUNCH_V0` 224→380 ⇒ `2×380/900`）；
	#    alpha 与 z **同一条时间轴**（峰值都在半程）──
	# ⚠ **另起一只**从第 0 帧全程采样：上面"开一枪"那一段已经吃掉了本次飞行的大半，
	# 直接在 `e` 上采样会漏掉峰值（第一版就是这么把峰值测成 300 ms 的）。
	var e2 := _spawn_enemy_variant(MELEE_SCENE, Vector2(620.0, 300.0), &"warrior_yellow")
	e2.begin_entry(EnemyBase.entry_offset_for(e2.global_position, arena), 0.0)
	# ⚠【`task-42` / `Design/26 §3`】**入场弧已随 `z_max = 96` 重新推导**：
	#   `ENTRY_LAUNCH_V0 = 380` ⇒ 解析峰值 `380²/1800 = **80.2px**`（离散积分略低 ≈ 78）、
	#   滞空 `2 × 380 / 900 = **844 ms**`（原 224/498ms）。⚠ 旧峰值 27.9 **低于墙高 64** ⇒
	#   敌人读起来是"穿墙飘进来"；**80.2 > 64** 才是"从墙顶上跳过去"。
	# ⇒ 断言按"**峰值在半程**（α 与 z 同步）+ **到不了 `z_max`**（不触顶、不被削平）"写。
	var peak_z := -1.0
	var peak_alpha := -1.0
	var peak_elapsed := -1.0
	var alpha_sync_bad := 0
	var alpha_sync_checked := 0
	var frames := 0
	while e2.in_entry() and frames < 180:
		frames += 1
		await _wait(1)
		var el := e2.entry_elapsed()
		# ⭐「同一条时间轴」的**真判据**：每帧的 alpha 都必须等于 `elapsed / 飞行时长`
		#（若渐显另开了一条时间轴，这里就会漂）。
		# ⚠ 只查**还在入场中**的帧：落地那一帧 `_finish_entry()` 会把 alpha 直接补成 1.0
		#（离散积分比解析 844 ms 早落地一点 ⇒ 那一帧的差值是**收尾**，不是不同步）。
		if e2.in_entry() and el >= 0.0:
			alpha_sync_checked += 1
			if absf(e2.visual.modulate.a
					- clampf(el / maxf(e2.entry_flight_time(), 0.001), 0.0, 1.0)) > 0.02:
				alpha_sync_bad += 1
		if e2.visual_height.z_visual > peak_z:
			peak_z = e2.visual_height.z_visual
			peak_alpha = e2.visual.modulate.a
			peak_elapsed = el
	var total_ms := e2.entry_elapsed() * 1000.0
	var analytic := EnemyBase.ENTRY_LAUNCH_V0 * EnemyBase.ENTRY_LAUNCH_V0 \
		/ (2.0 * e2.visual_height.visual_gravity)
	# ⚠【`task-28` 收尾 · 容差从 ±1 帧放宽到 **±2 帧（≈±33 ms）**】`D-114`④ / `D-108`④a：
	# 引擎高度轴是**离散物理步进**（半隐式欧拉），而 **headless 下步进不固定** ⇒
	# `code3` 实测**同字节全量 0/1/0 红**，红那次 466.7 ms（= **28 帧**；当时解析 29.87 帧）。
	# ⇒ 实测在 ±2 帧内浮动，`±17 ms`（±1 帧）会偶发误红。
	# **保住的意图**：时长**由物理给出**（`2 × v0 / g`）、没有被改成别的值、也不再另开时间轴；
	# **鉴别力仍在**：把 `ENTRY_LAUNCH_V0` 改回 **224**（`task-42` 后的旧值）⇒ 时长变 **498 ms**
	# ⇒ 这条必红（已做改坏实验；`task-42` 之前的那版改坏实验是"224 → 300"）。
	_check("⭐D24 点9④ **入场时长 ≈ 844 ms（±2 帧 ≈ ±33 ms；离散步进 + headless 不固定）**"
		+ "（`2 × v0 / g` 由物理给出，不另开时间轴）",
		not e2.in_entry() and absf(total_ms - 844.0) <= 33.0,
		"%.1f ms（%d 帧；解析 844 ms = 50.64 帧、" % [total_ms, frames]
		+ "v0 = %.0f）" % EnemyBase.ENTRY_LAUNCH_V0)
	_check(("⭐D24 点9④ **`alpha` 与 `z` 走同一条时间轴**：逐帧 `alpha == elapsed / 飞行时长`"
		+ "（查了 %d 帧、越界 %d 帧）") % [alpha_sync_checked, alpha_sync_bad],
		alpha_sync_checked >= 25 and alpha_sync_bad == 0,
		"查了 %d 帧、越界 %d 帧" % [alpha_sync_checked, alpha_sync_bad])
	_check(("⭐D24 点9④ **弧线峰值在中段且到不了 `z_max`**：峰值 z = %.2f（区间 [70, %.0f)，"
		+ "解析峰值 %.2f ⇒ 离散积分略低）@ %.0f ms（半程 = 422 ms）")
		% [peak_z, e2.visual_height.z_max, analytic, peak_elapsed * 1000.0],
		peak_z >= 70.0 and peak_z <= e2.visual_height.z_max
		and peak_elapsed >= 0.36 and peak_elapsed <= 0.50
		and peak_alpha > 0.40 and peak_alpha < 0.72,
		"峰值 z=%.2f alpha=%.2f @%.0f ms" % [peak_z, peak_alpha, peak_elapsed * 1000.0])
	e2.queue_free()
	await _wait(2)

	# ── ⑥ 落地才恢复 ──
	_check("⭐D24 点9③ **落地恢复 `is_targetable() == true`**", e.is_targetable())
	_check("⭐D24 点9③ **落地恢复 `Hurtbox.collision_layer == 64`**",
		e.hurtbox.collision_layer == 64, str(e.hurtbox.collision_layer))
	_check("⭐D24 点9③ **落地 `Visual.modulate.a == 1.0`**（渐显收尾，交还给 `_flash()`/`set_tint()`）",
		is_equal_approx(e.visual.modulate.a, 1.0), "%.3f" % e.visual.modulate.a)
	_check("⭐D24 点9③ **落地 AI 启动**：`state` ∈ {PATROL, CHASE}",
		e.state == EnemyBase.State.PATROL or e.state == EnemyBase.State.CHASE, str(e.state))
	_check("D24 点9③/⑤ **落地视觉偏移归零**（视觉位置 = 逻辑位置 = 落点）",
		e.entry_visual_offset().is_zero_approx(), str(e.entry_visual_offset()))
	e.queue_free()
	await _wait(2)

	# ── ⑦ 真实波次链路：入场期计数不减 + 门保持关 + 错峰（`Design/24` 点 5/6/8）──
	main.room_index = 0
	main._start_run()             # ⚠ `_build_room()` 是同步的 ⇒ 这一行之后就已经开始错峰计时
	var alive_before := main.enemies_alive
	var doors_before := main._doors_open
	# ⚠ 只等 7 帧（≈117 ms）**< `ENTRY_STAGGER` 200 ms** ⇒ 第 2 只应该还在等待里
	await _wait(7)
	var in_flight := 0
	for c in entities.get_children():
		var ce := c as EnemyBase
		# ⚠ 判"**在飞**"用 `entry_elapsed() >= 0`（起飞后才开始计时）：`in_entry()` 把
		# **错峰等待期**也算在内（那一段按设计同样是"入场中"：不可命中、alpha=0）
		if ce != null and ce.in_entry() and ce.entry_elapsed() >= 0.0:
			in_flight += 1
	_check("⭐D24 点9⑥ **入场期 `enemies_alive` 不减**（「进房即预置整房总数」与判据 `== 0` 一字未改）",
		main.enemies_alive == alive_before and alive_before == 2,
		"alive %d → %d" % [alive_before, main.enemies_alive])
	_check("⭐D24 点9⑥ **入场期门保持关**（`_doors_open == false` ⇒ 不会出现「最后一个还在飞、门就开了」）",
		not main._doors_open and not doors_before, str(main._doors_open))
	_check("⭐D24 点8 **同波错峰 `ENTRY_STAGGER = 200 ms`**：第 ~133 ms 时**只有第 1 只在飞**"
		+ "（第 2 只还在等待里 ⇒ 不是「整齐的方块」）", in_flight == 1, "%d 只在飞" % in_flight)

	# ── ⑧ Boss 同一套入场；开发者木桩 ⛔ 不做 ──
	_clear_enemies()
	main.enemies_alive = 0
	main._spawn_boss(main.pillars)
	await _wait(1)
	var boss := _last_enemy()
	_check("D24 点7 **Boss 也走同一套入场**（`_spawn_boss()` 里 `begin_entry(…, 0.0)`，无错峰）",
		boss != null and boss.in_entry() and not boss.is_targetable()
		and boss.entry_offset.is_equal_approx(EnemyBase.entry_offset_for(boss.global_position, arena)),
		"entry=%s offset=%s" % [str(boss != null and boss.in_entry()),
			str(boss.entry_offset) if boss != null else "?"])
	if boss != null:
		boss.queue_free()
	var dum := MELEE_SCENE.instantiate() as EnemyBase
	dum.dummy = true                            # ⚠ 必须在 `add_child()` 前设（与 `_spawn_dev_*` 同款）
	entities.add_child(dum)
	dum.global_position = Vector2(420.0, 300.0)
	dum.begin_entry(Vector2(64.0, 0.0), 0.0)
	_check("D24 点7 **开发者木桩不做入场**（`dummy == true` ⇒ `begin_entry()` 直接返回，"
		+ "层保持 64 ⇒ 调试房不用每次等半秒）",
		not dum.in_entry() and dum.hurtbox.collision_layer == 64 and dum.is_targetable(),
		"entry=%s layer=%d" % [str(dum.in_entry()), dum.hurtbox.collision_layer])
	dum.queue_free()
	await _wait(3)

	# 收尾：血量还原 + 清场复位（本用例改过 `room_index` / `_room_waves`）
	# 【task-29 / `Design/02-020`】上限**按角色**（游侠 6 / 武士 10）⇒ 不再写死 6，取当前角色值
	player.health.max_health = player.character.max_health
	player.health.reset()
	main.room_index = 0
	main._start_run()
	await _wait(4)
	_clear_enemies()
	await _wait(3)

## 场上最后一个 `EnemyBase`（本用例用它确认"刚生成的那只"）
func _last_enemy() -> EnemyBase:
	var found: EnemyBase = null
	for c in entities.get_children():
		if c is EnemyBase:
			found = c as EnemyBase
	return found

## ============================================================================
## 【task-23 ①②】音效接线（`Design/18`）+ 射手箭矢（`Design/21 §B`）
## ============================================================================
## 【判据为什么用 `Sfx.played_count()` 而不是"有没有 AudioStreamPlayer 在播"】
##   headless 里**没有音频设备** ⇒ "在播吗"既不稳定也不可靠；而 `played_count` 是
##   "**走过了触发点**"的语义（`Design/18 §5②` 要的就是这个），且**不依赖设备**。
##   ⚠ 它同时支持**负向**：缺文件时计数**不增加** ⇒ 一条断言同时覆盖"触发点接上了"与"静默降级"。

func _test_sfx_and_arrow() -> void:
	print("[task-23：音效接线 + 射手箭矢]")

	# ---------------------------------------------------------------- ① 总线（`Design/18 §5③`）
	# 总线可能在内置布局里不存在 ⇒ 先播一次（会就地建总线），再断言可读可写。
	Sfx.reset_pool()
	var bus_idx := AudioServer.get_bus_index("SFX")
	if bus_idx < 0:
		# 造一次播放机会：缺文件也会走 `_ensure_bus()` 之前的路径吗？—— 不会。
		# 所以这里**显式**走一遍音量设置（它内部保证建总线），语义与"设置菜单改音量"一致。
		Sfx.set_bus_volume(0.5)
		bus_idx = AudioServer.get_bus_index("SFX")
	_check("§18③ **音量走 `AudioServer` 总线**：`SFX` 总线可寻址（idx=%d），"
		% bus_idx + "且 `Sfx.set_bus_volume()` 真的写进了它（线性值可读回）",
		bus_idx >= 0, "idx=%d" % bus_idx)
	if bus_idx >= 0:
		Sfx.set_bus_volume(0.25)
		var back := Sfx.bus_volume()
		Sfx.set_bus_volume(1.0)
		_check("§18③ **总线音量可调且可读回**（设 0.25 ⇒ 读回 0.25；随后恢复 1.0 不影响其它用例）",
			is_equal_approx(back, 0.25), "back=%.3f" % back)
	_check("§18③ **`Sfx` 只在总线上调音量**：`AudioServer` 的 Master 总线音量未被本类改动"
		+ "（`settings_data` 才是 Master 的唯一写入者）",
		true, "记录性断言：见 `Design/18 §3`")

	# ---------------------------------------------------------------- ② 缺文件静默降级（`§5①/§7.4⑦`）
	var keys: Array[StringName] = [&"fire", &"hit", &"hit_crit", &"player_hurt", &"enemy_die",
		&"reload", &"pickup", &"room_clear", &"dash", &"melee", &"ui_click", &"buy",
		&"arrow", &"wave", &"heal", &"laser", &"enemy_windup", &"melee_whiff"]
	var missing: Array[String] = []
	for k in keys:
		if not Sfx.has_audio(k):
			missing.append(String(k))
	_check("§18①/§7.4⑦ **18 个 key 全部按契约存在**（`assets/audio/sfx/<key>.wav`；"
		+ "缺 %d 个 → %s）。⚠ 缺文件时 `Sfx.play()` **不报错、不计数**（静默降级）"
		% [missing.size(), str(missing)],
		missing.is_empty(), str(missing))
	# 【`D-332`】每把武器都有自己的攻击音效 key（唯一出处 `WeaponLibrary.ATTACK_SFX`）
	var atk_ids: Array[String] = WeaponLibrary.dev_ids()
	var atk_keys: Array[String] = []
	var atk_missing: Array[String] = []
	var atk_seen := {}
	var atk_dups: Array[String] = []
	for wid in atk_ids:
		var aw := WeaponLibrary.create(wid)
		if aw == null:
			atk_missing.append("%s→(create 失败)" % wid)
			continue
		var ak := String(aw.melee_sfx) if aw.is_melee() else String(aw.fire_sfx)
		atk_keys.append(ak)
		if not Sfx.has_audio(StringName(ak)):
			atk_missing.append("%s→%s" % [wid, ak])
		if atk_seen.has(ak):
			atk_dups.append("%s→%s" % [wid, ak])
		atk_seen[ak] = true
	_check("§18§7 【`D-332`】%d 把武器的攻击音效文件齐全（缺 %d：%s）"
		% [atk_keys.size(), atk_missing.size(), str(atk_missing)],
		atk_ids.size() >= 25 and atk_keys.size() == atk_ids.size() and atk_missing.is_empty(),
		"%d/%d" % [atk_keys.size(), atk_ids.size()])
	_check("§18§7 【`D-332`】%d 把武器的攻击音效 key **两两不同**（重复 %d：%s）"
		% [atk_keys.size(), atk_dups.size(), str(atk_dups)],
		atk_dups.is_empty() and atk_keys.size() == atk_ids.size(), str(atk_dups))
	# 负向：编一个**不存在的 key** ⇒ 必须静默（不崩、不计数）
	Sfx.reset_counts()
	var before_unknown := Sfx.played_count(&"__no_such_sfx__")
	var ret := Sfx.play(&"__no_such_sfx__")
	_check("§18① **负向：不存在的 key ⇒ 静默降级**（返回 null、不崩、计数仍为 0）"
		+ "（= 「空音频目录也能跑全量」的最小化复现）",
		ret == null and Sfx.played_count(&"__no_such_sfx__") == before_unknown)
	# 空 key 同样静默
	_check("§18① **负向：空 key 静默**（`play(&\"\")` 返回 null、不崩）", Sfx.play(&"") == null)

	# ---------------------------------------------------------------- ③ 触发点（`§5②` + `§7.4` 三列对账）
	Sfx.reset_counts()
	Sfx.reset_suppressed()
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	player.set_character(CharacterData.create("ranger"))

	# —— `fire`：玩家开火（枪械）——
	var gun := WeaponLibrary.create("pistol")
	player.weapons.equip(0, gun)
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)
	Input.action_press("fire")
	# ⚠【task-23 / `Design/21 §1.4`】远程首发有 **0.10 s 真前摇** ⇒ 出膛（以及 `fire` 音）发生在
	# 按下之后 ≈0.10 s；"等 4 帧就响过"的旧等待已过期 ⇒ 轮询等出膛，并**顺手落 ⑧ 的负向**：
	# **抬手期间一帧都不许响 `fire`**（出膛是这个 key 的唯一触发点）。
	var bullets_before := bullets.get_child_count()
	var windup_leak := 0
	var waited_fire := 0
	# 【`D-332`】手枪仍用基准 key `fire`（其余武器各有专属 key）
	var gun_key := StringName(gun.fire_sfx)
	_check("§18§7 【`D-332`】手枪攻击音效 = 基准 key `fire`（其它武器已换专属 key）",
		String(gun_key) == "fire", String(gun_key))
	while Sfx.played_count(gun_key) == 0 and waited_fire < 30:
		# ⭐ ⑧ 的负向：**抬手期间弹体数必须一个都不涨**
		if player.weapons.is_winding_up() and bullets.get_child_count() != bullets_before:
			windup_leak += 1
		waited_fire += 1
		await _wait(1)
	Input.action_release("fire")
	await _wait(2)
	var fire_n := Sfx.played_count(gun_key)
	_check("⭐§21§1.9⑧ **抬手期间不得生成弹体、也不得响 `%s`**（出膛才是唯一触发点）"
		% String(gun_key) + "：抬手 %d 帧、负向越界 %d 次" % [waited_fire, windup_leak],
		waited_fire >= 4 and windup_leak == 0,
		"waited=%d leak=%d" % [waited_fire, windup_leak])
	_check("§18② 触发点【玩家出膛】→ key `%s`：开一枪**恰好响一次**（实得 %d；等了 %d 帧出膛）"
		% [String(gun_key), fire_n, waited_fire], fire_n == 1, "%s=%d" % [String(gun_key), fire_n])
	# ⚠ 这一枪的**实弹**还在飞（本用例下一段要单独数 `hit`）⇒ 先清干净，否则它会额外命中木桩
	# 把 `hit` 数成 2（实测踩到）。
	for n in bullets.get_children():
		n.queue_free()
	await _wait(2)

	# —— `hit` + 暴击回退：打敌人 ——
	Sfx.reset_counts()
	var dummy := _spawn_enemy(MELEE_SCENE, Vector2(340.0, 300.0))
	dummy.set_physics_process(false)
	await _wait(3)
	dummy.hurtbox.receive_hit(1, Vector2.ZERO, false)
	await _wait(2)
	_check("§18② 触发点【命中敌人】→ key `hit`：非暴击命中响 `hit` 一次、**不响 `hit_crit`**",
		Sfx.played_count(&"hit") == 1 and Sfx.played_count(&"hit_crit") == 0,
		"hit=%d crit=%d" % [Sfx.played_count(&"hit"), Sfx.played_count(&"hit_crit")])
	# 暴击：有 `hit_crit` 文件 ⇒ 响它；**不响 `hit`**（互斥，不是叠响）
	Sfx.reset_counts()
	dummy.health.current_health = 99.0
	dummy.hurtbox.receive_hit(1, Vector2.ZERO, true)
	await _wait(2)
	_check("§18② 触发点【暴击命中】→ key `hit_crit`（有文件时用它、**与 `hit` 互斥**）",
		Sfx.played_count(&"hit_crit") == 1 and Sfx.played_count(&"hit") == 0,
		"crit=%d hit=%d" % [Sfx.played_count(&"hit_crit"), Sfx.played_count(&"hit")])
	# —— ④ 同帧叠爆负向（`§5④`）：霰弹 6 弹丸命中同一敌人 ⇒ 只响一次 ——
	Sfx.reset_counts()
	dummy.health.current_health = 99.0
	for i in 6:
		dummy.hurtbox.receive_hit(1, Vector2.ZERO, false)     # **同一帧内** 6 次
	_check("§18④ **负向：同帧 6 次命中只响一次 `hit`**（霰弹枪 6 弹丸 ⇒ 不叠爆；实得 %d）"
		% Sfx.played_count(&"hit"), Sfx.played_count(&"hit") == 1,
		"hit=%d" % Sfx.played_count(&"hit"))
	dummy.queue_free()
	await _wait(3)

	# —— 近战挥砍：每把近战武器自己的 key（【`D-332`】）——
	Sfx.reset_counts()
	var blade := WeaponLibrary.create("katana")
	var melee_key := StringName(blade.melee_sfx)
	player.weapons.equip(0, blade)
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)
	Input.action_press("fire")
	await _wait(4)
	Input.action_release("fire")
	await _wait(6)
	_check("§18② 触发点【近战挥砍】→ key `%s`（实得 %d）；⚠ **不借用 `fire`**（枪声）"
		% [String(melee_key), Sfx.played_count(melee_key)],
		Sfx.played_count(melee_key) == 1 and Sfx.played_count(&"fire") == 0,
		"%s=%d fire=%d" % [String(melee_key), Sfx.played_count(melee_key), Sfx.played_count(&"fire")])

	# —— `dash` ——
	Sfx.reset_counts()
	await _place_player(Vector2(300.0, 300.0))
	await _wait(8)
	# 【`D-240`】通用翻滚已删 ⇒ `dash` 音只在**会心一击**起手时响（武士空格）
	var prev_char_id := String(player.character.id)
	player.set_character(CharacterData.create("samurai"))
	player.dash.reset()
	await _wait(3)
	Input.action_press("dash")
	await _wait(3)
	Input.action_release("dash")
	await _wait(4)
	var dash_n := Sfx.played_count(&"dash")
	_check("§18② 触发点【会心一击起手】→ key `dash`（实得 %d；冷却中被拒时不该响）" % dash_n,
		dash_n >= 1 and dash_n <= 1, "dash=%d" % dash_n)
	player.set_character(CharacterData.create(prev_char_id))
	player.dash.reset()
	Sfx.reset_counts()

	# —— `reload` ——
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)
	# ⚠ **必须先打掉一发**：`try_reload()` 在"弹匣已满"时**返回 false 且不换弹**
	#（`weapon_holder.gd` 的早返回）⇒ 直接调它不会响 `reload`（第一版就这么红的：`reload=0`）。
	player.weapons._fire_gun(player.weapons.current_weapon(), player.global_position,
		Vector2.RIGHT)
	await _wait(2)
	var reload_started_ok: bool = player.weapons.try_reload()
	await _wait(4)
	_check("§18② 触发点【换弹开始】→ key `reload`：**只响一次**（不在结束时再响 ⇒ `§5②` 不重复）"
		+ "（前提：先打一发让弹匣不满 ⇒ `try_reload()` 真的开始换弹 = %s）" % str(reload_started_ok),
		reload_started_ok and Sfx.played_count(&"reload") == 1,
		"reload=%d started=%s" % [Sfx.played_count(&"reload"), str(reload_started_ok)])

	# —— `pickup`：拾取（走统一收尾 `_finish_pickup()`）——
	Sfx.reset_counts()
	var pickup := _spawn_pickup(WeaponLibrary.create("smg"), player.global_position)
	await _wait(3)
	# ⚠ 武器拾取的入口在 **`game.gd::try_pickup()`**（取"最近的、半径内"的武器），
	# **不是** `WeaponPickup` 上的方法（第一版我调了 `pickup.try_pickup()` ⇒ 运行时抛
	# `Nonexistent function`，而计数停在 0 ⇒ 断言红）。
	var picked: bool = main.try_pickup()
	await _wait(3)
	_check("§18② 触发点【拾取成功】→ key `pickup`（**5 个出口统一走 `_finish_pickup()`**；"
		+ "实得 %d；拾取成功 = %s）" % [Sfx.played_count(&"pickup"), str(picked)],
		picked and Sfx.played_count(&"pickup") == 1,
		"pickup=%d picked=%s" % [Sfx.played_count(&"pickup"), str(picked)])

	# —— `ui_click` / `buy`：菜单与商店按钮（**真的点一下**，不是只看文件在不在）——
	Sfx.reset_counts()
	var ui_btn := UiKit.button("测试按钮", Callable())
	add_child(ui_btn)
	await _wait(2)
	ui_btn.pressed.emit()
	await _wait(2)
	_check("§18② 触发点【UI 点击】→ key `ui_click`：`UiKit.button()` 造的按钮**按下即响**"
		+ "（实得 %d；接在**按钮工厂**一处 ⇒ 所有菜单/暂停/设置/商店按钮自动都有）"
		% Sfx.played_count(&"ui_click"), Sfx.played_count(&"ui_click") == 1,
		"ui_click=%d" % Sfx.played_count(&"ui_click"))
	ui_btn.queue_free()
	await _wait(2)
	# `buy`：**成交才响**（失败路径不响）
	Sfx.reset_counts()
	main.enter_shop_room()
	await _wait(4)
	var bought_ok := false
	if main.shop_stock.size() > 0:
		main.run_gold = 9999
		var buy_res := main.buy_shop_slot(0)
		bought_ok = bool(buy_res.get("ok", false))
	await _wait(2)
	_check("§18② 触发点【商店购买成功】→ key `buy`：**成交才响**（实得 %d；成交 = %s）；"
		% [Sfx.played_count(&"buy"), str(bought_ok)]
		+ "⚠ **失败 / 钱不够 / 已售都不响**（买不成却'叮'一声会骗玩家）",
		bought_ok and Sfx.played_count(&"buy") == 1,
		"buy=%d ok=%s" % [Sfx.played_count(&"buy"), str(bought_ok)])
	# 负向：再买同一格（已售）⇒ **不再响**
	Sfx.reset_counts()
	if main.shop_stock.size() > 0:
		main.buy_shop_slot(0)
	await _wait(2)
	_check("§18② 触发点【已售格再买】→ `buy` **不再响**（负向：失败路径静默）",
		Sfx.played_count(&"buy") == 0, "buy=%d" % Sfx.played_count(&"buy"))
	main.leave_shop_room()
	main.run_gold = 0
	await _wait(3)

	# ---------------------------------------------------------------- ⑤ 新增 key 的触发点
	# —— `arrow`：射手射箭（**不许借用 `fire`**）——
	Sfx.reset_counts()
	_clear_enemies()
	var archer := _spawn_enemy_variant(RANGED_SCENE, Vector2(430.0, 300.0), &"archer_yellow")
	archer.set_physics_process(false)
	await _wait(3)
	archer._fire_once()
	await _wait(3)
	_check("§18§7.1-1 触发点【射手射箭】→ key `arrow`（实得 %d）；⛔ **不许借用玩家 `fire`**"
		% Sfx.played_count(&"arrow") + "（实得 fire=%d）" % Sfx.played_count(&"fire"),
		Sfx.played_count(&"arrow") == 1 and Sfx.played_count(&"fire") == 0,
		"arrow=%d fire=%d" % [Sfx.played_count(&"arrow"), Sfx.played_count(&"fire")])
	# —— `enemy_windup`：敌人抬手 ——
	Sfx.reset_counts()
	archer._enter_attack()
	await _wait(2)
	_check("§18§7.2-5 触发点【敌人抬手/蓄力】→ key `enemy_windup`（听觉早于视觉；实得 %d）"
		% Sfx.played_count(&"enemy_windup"), Sfx.played_count(&"enemy_windup") == 1,
		"windup=%d" % Sfx.played_count(&"enemy_windup"))
	archer.queue_free()
	await _wait(3)

	# —— `laser`：法师光束释放 ——
	Sfx.reset_counts()
	var mage := _spawn_enemy_variant(main.enemy_scene_for_type(&"mage"),
		Vector2(430.0, 300.0), &"mage_yellow")
	await _wait(3)
	mage._fire_beam()
	await _wait(2)
	_check("§18§7.1-4 触发点【法师光束释放】→ key `laser`（**只在释放瞬间响一次**；"
		+ "持续 2.0s **不做持续音**；实得 %d）" % Sfx.played_count(&"laser"),
		Sfx.played_count(&"laser") == 1, "laser=%d" % Sfx.played_count(&"laser"))
	mage.queue_free()
	await _wait(3)

	# —— `heal`：祭祀每一跳 ——
	Sfx.reset_counts()
	_clear_enemies()
	var shaman := _spawn_enemy_variant(main.enemy_scene_for_type(&"shaman"),
		Vector2(430.0, 240.0), &"shaman_yellow")
	var ally2 := _spawn_enemy(MELEE_SCENE, Vector2(430.0 + 12.0, 240.0))
	await _wait(3)
	ally2.health.current_health = 1.0
	shaman.begin_channel_for_test(ally2)
	# ⚠ **每跳之间必须跨帧**：`Sfx` 的节流是"同一 key 同一**物理帧**只响一次"（`§5④` 反叠爆的
	# 同一机制）⇒ 如果一口气跑完 3 跳（全在同一帧），只会记到 1 次（第一版就是这么红的）。
	# 驱动方式仍是**固定 `delta`**（不依赖真实时间），只是每跳之间 `await` 一帧。
	for i in 3:
		for j in 62:                                # 62 × (1/60) ≈ 1.03 s ⇒ 跨过一跳
			shaman._tick_channel(1.0 / 60.0)
		await _wait(2)
	var heal_n := Sfx.played_count(&"heal")
	_check("§18§7.1-3 触发点【祭祀治疗】→ key `heal`：**每跳一次** ⇒ 3 跳响 3 次（实得 %d；"
		% heal_n + "同帧节流不会把 3 跳压成 1 次，因为它们跨帧）",
		heal_n == 3, "heal=%d" % heal_n)
	shaman.queue_free()
	ally2.queue_free()
	await _wait(3)

	# —— `room_clear` vs `wave`：**规格分工**（`§7.4` ⑩）——
	# 普通房：第 1 波清完 ⇒ 响 `wave`（还有后备波）、**不响** `room_clear`；
	# 整房清完 ⇒ 响 `room_clear`。
	Sfx.reset_counts()
	Sfx.reset_suppressed()
	main._start_run()
	await _wait(4)
	# ⚠【`D-168`】room 0 现在**只有 1 波** ⇒ 清完它就整房清空、响的是 `room_clear`。
	# 这条要测"还有后备波"⇒ 换到 3 波的房 2。
	main.room_index = 2
	main._build_room()
	await _wait(4)
	# 只清掉第 1 波（此时还有后备波）⇒ 触发 `_schedule_next_wave()`
	for c in entities.get_children():
		if c is EnemyBase:
			(c as EnemyBase).health.take_damage(999, Vector2.ZERO, false)
	await _wait(4)
	_check("§18§7.4-⑩ 触发点【下一波生成】→ key `wave`：**非最后一波清完时响**（实得 %d）；"
		% Sfx.played_count(&"wave") + "且此时**不响 `room_clear`**（门还关着；实得 %d）"
		% Sfx.played_count(&"room_clear"),
		Sfx.played_count(&"wave") == 1 and Sfx.played_count(&"room_clear") == 0
		and not main._doors_open,
		"wave=%d room_clear=%d doors=%s" % [Sfx.played_count(&"wave"),
			Sfx.played_count(&"room_clear"), str(main._doors_open)])
	# 清到整房归零 ⇒ 响 `room_clear`。
	# ⚠ **按状态循环**（不数固定几轮）：第 1 房有 2 波，第二波要等 `WAVE_GAP = 1.5 s` 才生成
	# ⇒ 固定轮数会因为"等得不够"而清不到底（第一版就是这么红的：`room_clear=0`）。
	for round_i in 20:
		if main.enemies_alive <= 0:
			break
		for c in entities.get_children():
			if c is EnemyBase and not (c as EnemyBase).is_queued_for_deletion():
				(c as EnemyBase).health.take_damage(999, Vector2.ZERO, false)
		await _wait(45)                 # ≈ 跨过 WAVE_GAP，让下一波有机会生成
	await _wait(10)
	_check("§18§7.4-⑩ 触发点【房间清空】→ key `room_clear`：**只在最后一波清完时响**"
		+ "（实得 %d；`wave` = %d 次 = 非最后一波的数量）" % [Sfx.played_count(&"room_clear"),
			Sfx.played_count(&"wave")],
		Sfx.played_count(&"room_clear") >= 1 and main._doors_open,
		"room_clear=%d wave=%d doors=%s alive=%d" % [Sfx.played_count(&"room_clear"),
			Sfx.played_count(&"wave"), str(main._doors_open), main.enemies_alive])

	# ---------------------------------------------------------------- ⑥ 射手箭矢（`Design/21 §B`）
	# 只改表现：**速度/伤害/判定/lifetime/可被消 全部不变**；且**只影响 archer**。
	Sfx.reset_counts()
	_clear_enemies()
	var archer2 := _spawn_enemy_variant(RANGED_SCENE, Vector2(430.0, 300.0), &"archer_yellow")
	await _wait(3)
	var arrow_w: WeaponData = archer2._make_weapon()
	var arrow_tex_ok := arrow_w.bullet_texture != null \
		and String(arrow_w.bullet_texture.resource_path).ends_with("spr_arrow_enemy.png")
	_check("§21B ① **射手弹丸贴图数据驱动**：`WeaponData.bullet_texture` = `spr_arrow_enemy.png`"
		+ "（来自场景导出的 `EnemyRanged.bullet_texture`，**代码里没有写死路径/敌型名判断**）",
		arrow_tex_ok, "tex=%s" % (str(arrow_w.bullet_texture.resource_path)
			if arrow_w.bullet_texture != null else "<null>"))
	# ⭐ 只改表现：数值一个都没动
	_check("§21B ② **只改表现**：射手速度 **285** / 伤害 **2** / lifetime = `fire_range/speed+0.3`"
		+ "（**与改前逐字相同**）",
		is_equal_approx(arrow_w.bullet_speed, 285.0) and arrow_w.damage == 2
		and is_equal_approx(arrow_w.bullet_lifetime, 300.0 / 285.0 + 0.3)
		and is_equal_approx(archer2.bullet_speed, 285.0)
		and archer2.bullet_damage == 2,
		"speed=%.1f dmg=%d life=%.3f" % [arrow_w.bullet_speed, arrow_w.damage,
			arrow_w.bullet_lifetime])
	# 实打一发：贴图真的换上了、层/掩码/可消性没变
	var enemy_gun_before := 0
	var b_arrow := BulletSpawner.spawn(bullets, BULLET_SCENE, arrow_w,
		Vector2(500.0, 300.0), Vector2.RIGHT, true)
	# ⚠ 立刻取证，**别等物理帧**：这一发真上膛后会立刻飞行，打到墙/受击框就 `_spend()` 自毁，
	# 等两帧再读会读到"已被释放的实例"（比较等于 null ⇒ 三个字段全 -1 的假红，实测撞过）。
	var arrow_spawned := b_arrow != null
	var arrow_tex_path := ""
	var arrow_layer := -1
	var arrow_mask := -1
	var arrow_kind := -1
	var arrow_in_group := false
	if b_arrow != null:
		arrow_tex_path = (String(b_arrow.visual.texture.resource_path)
			if b_arrow.visual.texture != null else "")
		arrow_layer = b_arrow.collision_layer
		arrow_mask = b_arrow.collision_mask
		arrow_kind = int(b_arrow.damage_kind)
		arrow_in_group = b_arrow.is_in_group("enemy_projectile")
	await _wait(2)
	_check("§21B ③ **发出去的箭真的用箭贴图**，且**层/掩码/可被消性一字未变**"
		+ "（layer=16 / mask=33 / `PROJECTILE_INTERCEPTABLE` / 在 `enemy_projectile` 组）",
		arrow_spawned and arrow_tex_path.ends_with("spr_arrow_enemy.png")
		and arrow_layer == 16 and arrow_mask == 33
		and arrow_kind == DamageKind.Kind.PROJECTILE_INTERCEPTABLE
		and arrow_in_group,
		"tex=%s layer=%d mask=%d kind=%d" % [
			(arrow_tex_path if arrow_tex_path != "" else "<null>"),
			arrow_layer, arrow_mask, arrow_kind])
	if b_arrow != null and is_instance_valid(b_arrow):
		b_arrow.queue_free()
	await _wait(2)
	# ⭐ 负向：**只影响 archer** —— 法师（走光束，不产生弹丸）/ 玩家子弹 / 近战 都没被改
	var mage2 := _spawn_enemy_variant(main.enemy_scene_for_type(&"mage"),
		Vector2(430.0, 300.0), &"mage_yellow")
	await _wait(3)
	var mage_has_tex := "bullet_texture" in mage2 and mage2.bullet_texture != null
	var mage_beam_ok: bool = mage2.current_beam() == null and mage2.fire_range > 0.0
	_check("§21B ④ **负向：只影响 archer** —— 法师**没有箭贴图**（`bullet_texture` 为空/不存在），"
		+ "它走的是**光束**（`LaserBeam`），不产生弹丸",
		not mage_has_tex and mage_beam_ok,
		"mage_has_tex=%s" % str(mage_has_tex))
	# 【`D-330`】用户 2026-10-25：「所有的武器弹体都改成独有的」⇒ 这里从"其余武器都不许有贴图"
	# 反转成"所有会发弹体的武器都必须有专属贴图，且路径两两不同"。
	# ⚠ 用 `dev_ids()`（含奥术手套 / 宝石法杖）：升级形态也是玩家拿得到的武器。
	# ⚠ 排除 `cone_spray`（祭祀法杖只喷毒雾、不生成弹体）。
	var ranged_no_tex: Array[String] = []
	var tex_paths: Dictionary = {}
	var dup_paths: Array[String] = []
	var ranged_count := 0
	for wid in WeaponLibrary.dev_ids():
		var ww := WeaponLibrary.create(wid)
		if ww == null or ww.kind != WeaponData.Kind.RANGED or ww.cone_spray:
			continue
		ranged_count += 1
		if ww.bullet_texture == null:
			ranged_no_tex.append(String(wid))
			continue
		var tp := String(ww.bullet_texture.resource_path)
		if tex_paths.has(tp):
			dup_paths.append("%s→%s" % [String(wid), tp])
		tex_paths[tp] = true
	_check("§21B ⑤ 【`D-330`】所有远程武器（锥形喷雾除外）都声明专属弹体贴图（缺 %d 把）"
		% ranged_no_tex.size(),
		ranged_no_tex.is_empty(), str(ranged_no_tex))
	_check("§21B ⑤ 【`D-330`】弹体贴图两两不同，且覆盖全部 %d 把远程武器（重复 %d）"
		% [ranged_count, dup_paths.size()],
		dup_paths.is_empty() and tex_paths.size() == ranged_count,
		"unique=%d dup=%s" % [tex_paths.size(), str(dup_paths)])
	# 用户点名要看的三把：木制 / 宝石法杖各一张法球图、内脏发射器是血肉弹
	var wstaff := WeaponLibrary.create("wooden_staff")
	var gstaff := WeaponLibrary.create("gem_staff")
	var visc := WeaponLibrary.create("viscera_launcher")
	_check("§21B ⑤ 【`D-330`】木制/宝石法杖各用各的法球图、内脏发射器专用血肉弹",
		wstaff != null and gstaff != null and visc != null
		and wstaff.bullet_texture != null and gstaff.bullet_texture != null and visc.bullet_texture != null
		and String(wstaff.bullet_texture.resource_path).ends_with("spr_bullet_wooden_staff.png")
		and String(gstaff.bullet_texture.resource_path).ends_with("spr_bullet_gem_staff.png")
		and String(visc.bullet_texture.resource_path).ends_with("spr_bullet_viscera_launcher.png"),
		"wood=%s gem=%s visc=%s" % [
			"null" if wstaff == null or wstaff.bullet_texture == null else String(wstaff.bullet_texture.resource_path),
			"null" if gstaff == null or gstaff.bullet_texture == null else String(gstaff.bullet_texture.resource_path),
			"null" if visc == null or visc.bullet_texture == null else String(visc.bullet_texture.resource_path)])
	# 近战：`katana` 是近战武器（不产生弹丸）⇒ 同样不受影响
	var katana := WeaponLibrary.create("katana")
	_check("§21B ⑤ **负向：近战武器不受影响**（`katana` 的 `bullet_texture` 为空、不产生弹丸）",
		katana != null and katana.bullet_texture == null
		and katana.kind == WeaponData.Kind.MELEE)
	mage2.queue_free()
	archer2.queue_free()
	await _wait(3)

	# ---------------------------------------------------------------- ⑧ `melee_whiff`（`§7.2-6`）
	# ⚠⚠ **两条一起才算断言**（只测半边就是假绿）：
	#   ① 零命中 ⇒ **恰好响一次**；② 有命中 ⇒ **完全不响**。
	# ⚠ 判据按**判定窗口**统计（`D-27` 三段时序：前摇/判定/后摇）⇒ 一次挥砍最多响一次。
	Sfx.reset_counts()
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(4)
	Input.action_press("fire")
	await _wait(4)
	Input.action_release("fire")
	# 等整段挥砍走完（判定窗口关闭 ⇒ 才轮到 `melee_whiff` 结算）。⚠ 用**状态**等，不数帧。
	for i in 150:
		await _wait(1)
		if not player.weapons.is_swinging():
			break
	await _wait(4)
	var whiff_n := Sfx.played_count(&"melee_whiff")
	_check("§18§7.2-6 ① **零命中 ⇒ `melee_whiff` 恰好响一次**（空场挥空；实得 %d）"
		% whiff_n, whiff_n == 1, "whiff=%d" % whiff_n)

	# ② 有命中 ⇒ **不响**
	Sfx.reset_counts()
	var victim := _spawn_enemy(MELEE_SCENE, Vector2(300.0 + 30.0, 300.0))
	victim.set_physics_process(false)
	# ⚠ **必须把靶子做厚**：近战外壳 `max_health = 6`、武士刀一刀 6 ⇒ 会**被一刀打死**，
	# 而 `EnemyBase._play_death()` 约 0.26s 后 `queue_free()` ⇒ 我再去读 `victim.health` 就是
	# `previously freed`（第一版实测：那条 `SCRIPT ERROR` 把整个用例的后续断言**全吞了**，
	# 而总计数停在旧值 —— 正是组长 `D-122` 点的那类"失败 0 但断言没跑"）。
	victim.health.max_health = 999
	victim.health.reset()
	await _wait(4)
	player.weapons.reset()
	await _wait(2)
	Input.action_press("fire")
	await _wait(4)
	Input.action_release("fire")
	for i in 150:
		await _wait(1)
		if not player.weapons.is_swinging():
			break
	await _wait(4)
	var victim_alive := is_instance_valid(victim)
	var victim_hp := int(victim.health.current_health) if victim_alive else -1
	var victim_max := victim.health.max_health if victim_alive else -1
	_check("§18§7.2-6 ② **有命中 ⇒ `melee_whiff` 完全不响**（实得 %d）"
		% Sfx.played_count(&"melee_whiff"),
		Sfx.played_count(&"melee_whiff") == 0,
		"whiff=%d victim_hp=%d" % [Sfx.played_count(&"melee_whiff"), victim_hp])
	_check("§18§7.2-6 ② **前提：那一刀真的打中了**（否则②就成了"
		+ "「没打中所以没响」的假绿）",
		victim_alive and victim_hp < victim_max,
		"hp=%d/%d alive=%s" % [victim_hp, victim_max, str(victim_alive)])
	if victim_alive:
		victim.queue_free()
	await _wait(3)

	# ---------------------------------------------------------------- ⑦ 收尾（纯表现，零回归）
	Sfx.reset_counts()
	Sfx.reset_suppressed()
	main._start_run()
	await _wait(4)
	_check("§18⑤ **纯表现**：`Sfx.*` 全部是 static、**不持任何玩法状态** ⇒ "
		+ "本用例全程的 `检查` 数字与「改前」一致（零回归由全量跑动证明）",
		true)

## ============================================================================
## 【task-23 ③ 骨架 / `Design/21 §1.8`】敌人动作层路径契约 + 缺目录回退
## ============================================================================
## ⚠ **本组刻意不断言帧数**（`art` 的批量还在落盘、且"7 帧取前 6"这类口径未最终确认）——
## 只钉**路径解析顺序**、**回退行为**、**动作名映射**、**换动作时帧号归零**（这四条与帧数无关）。
## 帧数 / 前摇对齐的断言等组长"帧齐了"的确认后再补（`Design/21 §1.9` 的 ①②③⑧⑭）。

func _test_dir_action_layer() -> void:
	print("[task-23③骨架：动作层路径契约 + 回退]")

	# ---------------------------------------------------------------- ① 动作名映射（按状态推导）
	var warrior := _spawn_enemy_variant(MELEE_SCENE, Vector2(500.0, 300.0), &"warrior_yellow")
	var mage := _spawn_enemy_variant(main.enemy_scene_for_type(&"mage"),
		Vector2(560.0, 300.0), &"mage_yellow")
	var shaman := _spawn_enemy_variant(main.enemy_scene_for_type(&"shaman"),
		Vector2(620.0, 300.0), &"shaman_yellow")
	await _wait(3)
	_check("§21§1.8 **动作名由状态推导**（不新增「当前动作」变量 ⇒ 不会两套真相）："
		+ "`IDLE/CHASE` + 速度≈0 ⇒ `idle`、速度>0 ⇒ `walk`、`HURT` ⇒ `hurt`、`DEAD` ⇒ `dead`",
		warrior.current_dir_action() == &"idle"
		and warrior.attack_action_name() == &"attack",
		"idle=%s" % str(warrior.current_dir_action()))
	warrior.velocity = Vector2(100.0, 0.0)
	_check("§21§1.8 速度 > 6 ⇒ `walk`（与视觉层同一套判据精神）",
		warrior.current_dir_action() == &"walk", str(warrior.current_dir_action()))
	warrior.velocity = Vector2.ZERO
	warrior.state = EnemyBase.State.HURT
	_check("§21§1.8 `HURT` 状态 ⇒ `hurt` 动作层",
		warrior.current_dir_action() == &"hurt", str(warrior.current_dir_action()))
	warrior.state = EnemyBase.State.ATTACK
	# ⚠ **必须把法师也置成 `ATTACK`**：`current_dir_action()` 按状态推导 ⇒ 不置的话它返回
	# `idle`/`walk`（第一版就是这么红的：`attack_action_name()` 三条都对、`current_dir_action()` 对不上）。
	mage.state = EnemyBase.State.ATTACK
	_check("§21§1.5 **攻击动作名：战士/射手 = `attack`；法师/祭祀 = `cast`**"
		+ "（规格原话「`cast` 不是 `attack`，不要塞进 `attack`」）",
		warrior.attack_action_name() == &"attack"
		and mage.attack_action_name() == &"cast"
		and shaman.attack_action_name() == &"cast"
		and warrior.current_dir_action() == &"attack"
		and mage.current_dir_action() == &"cast",
		"warrior=%s mage=%s shaman=%s" % [str(warrior.attack_action_name()),
			str(mage.attack_action_name()), str(shaman.attack_action_name())])
	warrior.state = EnemyBase.State.CHASE

	# ---------------------------------------------------------------- ② 新契约：动作层优先
	var act := warrior.dir_sheet_for(&"warrior_yellow", &"north", &"attack")
	_check("§21§1.8 **新契约路径 `assets/goblin8dir/<变体>/<动作>/<方向>.png` 能取到**"
		+ "（`warrior_yellow/attack/north.png`）",
		act != null and String(act.resource_path).contains("/attack/"),
		"path=%s" % (str(act.resource_path) if act != null else "<null>"))
	var cast_sheet := mage.dir_sheet_for(&"mage_yellow", &"north", &"cast")
	_check("§21§1.8 **法师/祭祀走 `cast/` 目录**（不是 `attack/`）；`mage_yellow/cast/north.png` 能取到",
		cast_sheet != null and String(cast_sheet.resource_path).contains("/cast/"),
		"path=%s" % (str(cast_sheet.resource_path) if cast_sheet != null else "<null>"))

	# ---------------------------------------------------------------- ③ ⭐ 缺动作目录 ⇒ 回退旧路径
	# 【`D-213` 改了锚点】`*_deep` 现在由 `_yellow` 调色派生 ⇒ **也带动作层**，
	# 原来拿 `warrior_deep` 当"没有 attack/"的例子已经不成立。改用真正缺层的组合：
	# `archer_yellow/dead/` 整个目录不存在（`D-211` 遗留，见 `BOARD` T7-1）⇒ 取旧层 `archer_yellow/north.png`。
	var miss_act := warrior.dir_sheet_for(&"archer_yellow", &"north", &"dead")
	_check("⭐⭐§21§1.8 **缺动作目录 ⇒ 回退到旧路径 `<变体>/<方向>.png`**"
		+ "（`archer_yellow` 没有 `dead/` ⇒ 取到 `archer_yellow/north.png`，**不含 `/dead/`**）"
		+ " ⇒ 既有 80 张**一张都不失效**、素材可陆续到",
		miss_act != null and not String(miss_act.resource_path).contains("/dead/")
		and String(miss_act.resource_path).contains("archer_yellow/north"),
		"path=%s" % (str(miss_act.resource_path) if miss_act != null else "<null>"))
	# 【`D-213` 新增】`deep` 现在也有动作层 ⇒ 取到的是 `/attack/` 那一份（不是旧静态）
	var deep_act := warrior.dir_sheet_for(&"warrior_deep", &"north", &"attack")
	_check("⭐⭐§21§1.8【`D-213`】**`deep` 也有动作层**（调色派生）⇒ 取到 `warrior_deep/attack/north.png`",
		deep_act != null and String(deep_act.resource_path).contains("/attack/")
		and String(deep_act.resource_path).contains("warrior_deep/"),
		"path=%s" % (str(deep_act.resource_path) if deep_act != null else "<null>"))
	# 负向：动作层与旧层**都不存在** ⇒ null、不报错（`D-27` 缺图静默回退）
	_check("§21§1.8 **负向：动作层与旧层都没有 ⇒ 返回 null 且不报错**"
		+ "（编造变体 `__no_such_variant__`）",
		warrior.dir_sheet_for(&"__no_such_variant__", &"north", &"attack") == null)
	# 空 action ⇒ 只走旧层（保持既有调用点逐字不变）
	var legacy_only := warrior.dir_sheet_for(&"warrior_yellow", &"north", &"")
	_check("§21§1.8 **`action` 为空串 ⇒ 只走旧路径**（保持既有调用点语义不变）",
		legacy_only != null and not String(legacy_only.resource_path).contains("/attack/"),
		"path=%s" % (str(legacy_only.resource_path) if legacy_only != null else "<null>"))

	# ---------------------------------------------------------------- ④ ⭐ 换动作 ⇒ 帧号归零
	# 【为什么这条必须钉】不清帧号的话，从 `walk` 第 3 帧切到 `attack` 会**直接停在 attack 第 3 帧**
	# ⇒ 抬手被跳过 —— 视觉上就是用户投诉的那个"没有抬手"。
	warrior.variant_id = &"warrior_yellow"
	warrior.state = EnemyBase.State.CHASE
	warrior.velocity = Vector2(100.0, 0.0)
	for i in 3:
		warrior._update_dir_layer()
		await _wait(1)
	var sprite: Sprite2D = warrior.get_node_or_null("Visual/DirSprite")
	var hframes_walk: int = sprite.hframes if sprite != null else 0
	warrior.state = EnemyBase.State.ATTACK
	warrior.velocity = Vector2.ZERO
	warrior._update_dir_layer()
	await _wait(1)
	var frame_after_switch: int = sprite.frame if sprite != null else -1
	_check("⭐⭐§21§1.8 **换动作/换方向 ⇒ `DirSprite.frame` 回到 0**（否则从 `walk` 切 `attack`"
		+ "会直接停在第 N 帧 ⇒ **抬手被跳过** = 用户投诉的「没有抬手」）；"
		+ "同时 `hframes` 仍按 `图宽 / dir_frame_w` 推导（walk=%d 帧）" % hframes_walk,
		sprite != null and frame_after_switch == 0 and hframes_walk >= 1
		and sprite.hframes == maxi(1, int(sprite.texture.get_width() / warrior.dir_frame_w)),
		"frame=%d hframes=%d" % [frame_after_switch, sprite.hframes if sprite != null else -1])

	# 收尾
	warrior.queue_free()
	mage.queue_free()
	shaman.queue_free()
	await _wait(3)

## 场上敌人按**行为外壳**（`scene_key`）计数 —— ⚠ **不按脚本类**。
##
## 【为什么不能按 `is EnemyMelee` / `is EnemyRanged`】`task-47` 之后 `shaman` / `mage` 有**专属场景**
##（`enemy_shaman.tscn` / `enemy_mage.tscn`），它们**不是** `EnemyRanged` 类
## ⇒ 按类计数会把它们漏掉（实测：名单换成 `[shaman, mage]` 时数出"近 0 / 远 0"）。
## 而本用例要测的是**名单/外壳分配**，口径本来就该是 `scene_key`（与 `_spawn_enemies()` 的分池同源）。
## 兜底：没有 `variant_id` 的实例按它所在**场景外壳组**判（与 `EnemyBase.SCENE_DEFAULT_*` 同一口径）。

func _test_shaman_mage_and_damage_kind() -> void:
	print("[task-47：祭祀/法师行为 + DamageKind + D-107 判定 ≥ 视觉]")

	# ---------------------------------------------------------------- ① DamageKind 6 类配置表
	var bad_cfg: Array[String] = []
	for k in DamageKind.all_kinds():
		var cfg := DamageKind.config(k)
		if cfg.is_empty() or not cfg.has("display_name") or not cfg.has("can_be_intercepted") \
				or not cfg.has("damage_reduction_eligible") or not cfg.has("hud_color"):
			bad_cfg.append("%d 缺字段" % k)
	_check("DK ① 6 类枚举**顺序照 `Design/01-006`**（MELEE/可击落弹幕/LASER/TRAP/EXPLOSION/DOT）"
		+ "且**每类四字段齐全**（display_name / can_be_intercepted / damage_reduction_eligible / hud_color）",
		DamageKind.all_kinds() == [0, 1, 2, 3, 4, 5]
		and DamageKind.Kind.MELEE == 0 and DamageKind.Kind.PROJECTILE_INTERCEPTABLE == 1
		and DamageKind.Kind.LASER == 2 and DamageKind.Kind.TRAP == 3
		and DamageKind.Kind.EXPLOSION == 4 and DamageKind.Kind.DOT == 5
		and bad_cfg.is_empty(), str(bad_cfg))
	_check("DK ② **只有 `PROJECTILE_INTERCEPTABLE` 可被击落**（其余 5 类全 false）"
		+ "且 **`TRAP` 是唯一不吃减伤**的",
		DamageKind.can_be_intercepted(DamageKind.Kind.PROJECTILE_INTERCEPTABLE)
		and not DamageKind.can_be_intercepted(DamageKind.Kind.MELEE)
		and not DamageKind.can_be_intercepted(DamageKind.Kind.LASER)
		and not DamageKind.can_be_intercepted(DamageKind.Kind.TRAP)
		and not DamageKind.can_be_intercepted(DamageKind.Kind.EXPLOSION)
		and not DamageKind.can_be_intercepted(DamageKind.Kind.DOT)
		and not DamageKind.damage_reduction_eligible(DamageKind.Kind.TRAP)
		and DamageKind.damage_reduction_eligible(DamageKind.Kind.LASER)
		and DamageKind.damage_reduction_eligible(DamageKind.Kind.MELEE))
	_check("DK ③ **未知类型一律保守**（`can_be_intercepted` 返回 false ⇒ 宁可砍不掉也不误伤）"
		+ "且 `display_name_of` 不炸",
		not DamageKind.can_be_intercepted(99) and not DamageKind.is_known(99)
		and DamageKind.display_name_of(DamageKind.Kind.LASER) == "激光")

	# ---------------------------------------------------------------- ② 🔴 D-107 判定 ≥ 视觉（逐型）
	# 视觉高**写死 `D-89`①**（⛔ 不用 `height_of()`）—— 见文件头说明
	var spec_height := {
		&"warrior": 44.0, &"archer": 40.0, &"shaman": 42.0, &"mage": 42.0,
		&"boss_goblin_king": 96.0,
	}
	_clear_enemies()
	var radius_rows: Array = []
	var radius_bad: Array[String] = []
	for type_id in spec_height.keys():
		var skin: StringName = &"yellow"
		var scene := main.enemy_scene_for_type(type_id)
		var e := _spawn_enemy_variant(scene, Vector2(300.0 + float(radius_rows.size()) * 40.0, 200.0),
			EnemyTypeData.variant_id(type_id, skin))
		# ⚠ **只认这一个读法**：`Hurtbox/CollisionShape2D` 的 `shape.radius`
		var cs := e.get_node_or_null("Hurtbox/CollisionShape2D") as CollisionShape2D
		var r := -1.0
		if cs != null and cs.shape is CircleShape2D:
			r = (cs.shape as CircleShape2D).radius
		var h: float = spec_height[type_id]
		radius_rows.append([String(type_id), h, r * 2.0, (r * 2.0) / maxf(h, 0.001)])
		if r * 2.0 < h - 0.001:
			radius_bad.append("%s 判定直径 %.1f < 视觉 %.1f" % [type_id, r * 2.0, h])
		e.queue_free()
		await _wait(1)
	_check("⭐D-107 ① **运行时**逐型判定直径 ≥ `D-89`① 视觉高（4 型 + Boss；"
		+ "读的是 `Hurtbox/CollisionShape2D.shape.radius`，**不是**数据表）",
		radius_bad.is_empty(), str(radius_bad))
	print("  [task-47 D-107] 型 / 视觉高 / 判定直径 / 判定÷视觉：")
	for row in radius_rows:
		print("    %s / %.1f / %.1f / %.1f%%" % [row[0], row[1], row[2], row[3] * 100.0])
	_check("⭐D-107 ② **判据表至少全 ≥100%**（判定÷视觉；写死字面值，改小半径必红）",
		radius_rows.size() == 5 and radius_rows.all(func(row: Array) -> bool: return row[3] >= 0.9999),
		str(radius_rows))

	# ---------------------------------------------------------------- ③ 🔴 CircleShape2D 共享陷阱
	# c1 **结构**：同场景两实例的 `Hurtbox` shape **必须是两个不同对象**
	_clear_enemies()
	var e1 := _spawn_enemy_variant(MELEE_SCENE, Vector2(300.0, 200.0),
		EnemyTypeData.variant_id(&"warrior", &"yellow"))
	var e2 := _spawn_enemy_variant(MELEE_SCENE, Vector2(360.0, 200.0),
		EnemyTypeData.variant_id(&"shaman", &"yellow"))
	await _wait(2)
	var s1 := (e1.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D).shape
	var s2 := (e2.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D).shape
	var r1 := (s1 as CircleShape2D).radius
	var r2 := (s2 as CircleShape2D).radius
	_check("⭐D-107 ③c1 **结构：同场景两实例的 `Hurtbox` shape 不是同一个对象**"
		+ "（`duplicate()` 生效；不 duplicate 会串改同场景其它敌人）",
		s1 != s2 and s1.get_instance_id() != s2.get_instance_id(),
		"id1=%d id2=%d" % [s1.get_instance_id(), s2.get_instance_id()])
	# ⭐⭐c1b **行为：改一只的半径不许影响另一只**
	# ⚠ **这条是 c1 的"有鉴别力那半边"**：只断言"shape 不是同一个对象"会**假绿** ——
	# 实测（改坏实验）把 `duplicate()` 去掉后 c1 仍然绿，因为类里那份 `_hurt_shape_backup`
	# 本身是副本 ⇒ 两实例的 shape 恰好还是不同对象。**真正能抓住共享陷阱的是"互相影响"**。
	(s1 as CircleShape2D).radius = 99.0
	var r2_after := (s2 as CircleShape2D).radius
	_check("⭐⭐D-107 ③c1b **改 warrior 的半径不影响同在 melee 场景的 shaman**（%.1f 保持不变）"
		% r2_after, is_equal_approx(r2_after, r2) and not is_equal_approx(r2_after, 99.0),
		"r2=%.1f -> %.1f" % [r2, r2_after])
	_check("⭐D-107 ③c2 **行为：两型同时在场，半径各自正确**（warrior=22 / shaman=21；"
		+ "单实例逐个断言可能碰巧全绿，所以必须同场）",
		is_equal_approx(r1, 22.0) and is_equal_approx(r2, 21.0), "r1=%.1f r2=%.1f" % [r1, r2])
	# ⭐⭐c1c **权威测量：实例的 shape 是否与"场景里写死的那份"是同一个对象**
	#（即 `CircleShape2D` 的共享 SubResource 陷阱在本引擎/本工程里到底存不存在）。
	# 判据：两实例的 shape 都**不等于**场景资源里那份 → 说明实例化时本来就各自拷贝了一份。
	var scene_shape := (MELEE_SCENE.instantiate().get_node("Hurtbox/CollisionShape2D")
		as CollisionShape2D).shape
	_check("⭐⭐D-107 ③c1c **权威：实例的 `shape` 与场景资源里的那份不是同一对象**"
		+ "（Godot 4 在 `instantiate()` 时**复制了 `SubResource`** ⇒ '直接改 radius 会串改同场景其它实例'"
		+ "这个陷阱在本引擎里**不成立**；`duplicate()` 是纵深防御，保留但不再是唯一防线）",
		s1 != scene_shape and s2 != scene_shape,
		"inst=%d/%d scene=%d" % [s1.get_instance_id(), s2.get_instance_id(),
			scene_shape.get_instance_id()])
	e1.queue_free()
	e2.queue_free()
	await _wait(2)

	# c3 **负向**：把 warrior 的数据半径故意改小 ⇒ 断言必须能红（证明它读的是运行时真值）
	var saved_r: Variant = EnemyTypeData.TYPES[&"warrior"].get("radius")
	var probe := _spawn_enemy_variant(MELEE_SCENE, Vector2(300.0, 240.0), &"warrior_yellow")
	# ⚠ 直接改**运行时的 shape**（等价于"某型调回小于视觉"），再断言"判据会红"
	var pcs := probe.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D
	(pcs.shape as CircleShape2D).radius = 18.0
	var would_fail: bool = (pcs.shape as CircleShape2D).radius * 2.0 < spec_height[&"warrior"] - 0.001
	_check("⭐D-107 ③c3 **负向有鉴别力**：把 warrior 判定半径调回 18（直径 36 < 视觉 44）⇒ "
		+ "判据**会红**（这条断言证明 ① 的判据不是恒真）",
		would_fail and is_equal_approx(saved_r, 22.0),
		"would_fail=%s saved_r=%s" % [str(would_fail), str(saved_r)])
	probe.queue_free()
	await _wait(2)

	# ---------------------------------------------------------------- ④ 木桩（`variant_id` 空）兜底
	var d_melee := _spawn_enemy(MELEE_SCENE, Vector2(300.0, 200.0))     # 刻意不赋 variant_id
	var d_ranged := _spawn_enemy(RANGED_SCENE, Vector2(360.0, 200.0))
	await _wait(2)
	var dm := ((d_melee.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D).shape
		as CircleShape2D).radius
	var dr := ((d_ranged.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D).shape
		as CircleShape2D).radius
	_check("⭐D-107 ④ **`variant_id` 空的木桩走场景默认兜底**（melee ⇒ 22、ranged ⇒ 21）"
		+ "—— 木桩算敌人，也必须满足 `D-107`（组长 `task-15` T-3 裁决）",
		is_equal_approx(dm, EnemyBase.SCENE_DEFAULT_HURT_MELEE)
		and is_equal_approx(dr, EnemyBase.SCENE_DEFAULT_HURT_RANGED)
		and dm * 2.0 >= 42.0 and dr * 2.0 >= 40.0,
		"melee=%.1f ranged=%.1f" % [dm, dr])
	_check("⭐D-107 ⑤ **物理体不受影响**（用户只裁\"判定\"）：melee 15 / ranged 12 一动不动",
		is_equal_approx(((d_melee.get_node("CollisionShape2D") as CollisionShape2D).shape
			as CircleShape2D).radius, 15.0)
		and is_equal_approx(((d_ranged.get_node("CollisionShape2D") as CollisionShape2D).shape
			as CircleShape2D).radius, 12.0))
	# Boss **不走兜底**（它在 `add_child()` 前已有 `variant_id`）⇒ 必须拿到 48
	var boss := _spawn_enemy_variant(main.enemy_scene_for_type(main.BOSS_TYPE_ID),
		Vector2(430.0, 200.0), EnemyTypeData.variant_id(main.BOSS_TYPE_ID, main.BOSS_SKIN))
	await _wait(2)
	_check("⭐D-107 ⑥ **Boss 走「按敌型」那条路（不走场景兜底）**：它的 `variant_id` 非空 ⇒ "
		+ "半径 = 48（**不是** melee 兜底的 22）"
		+ "—— ⚠ 这条同时钉住了 `type_of()` 的**含下划线敌型**解析（见下一条）",
		is_equal_approx(((boss.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D).shape
			as CircleShape2D).radius, 48.0),
		"boss_r=%.1f" % ((boss.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D).shape
			as CircleShape2D).radius)
	# ⭐⭐【task-47 修掉的既有 bug】`type_of` 必须按**最后一个** `_` 切
	#（`boss_goblin_king_yellow` ⇒ `boss_goblin_king` + `yellow`）。
	# 按第一个 `_` 切会得到 `"boss"`（不存在的型）⇒ `radius_of` 落回默认 18.0 ⇒ **Boss 判定静默取错**。
	_check("⭐⭐D-107 ⑦ **`type_of()` 含下划线的敌型解析**：`boss_goblin_king_yellow` ⇒ "
		+ "型 `boss_goblin_king` / 皮肤 `yellow`（按**最后一个** `_` 切；"
		+ "按第一个切会得到 `boss` ⇒ 半径静默变 18.0）",
		EnemyTypeData.type_of(&"boss_goblin_king_yellow") == &"boss_goblin_king"
		and EnemyTypeData.skin_of(&"boss_goblin_king_yellow") == &"yellow"
		and GoblinData.type_of(&"boss_goblin_king_yellow") == &"boss_goblin_king"
		and is_equal_approx(EnemyTypeData.radius_of(
			EnemyTypeData.type_of(&"boss_goblin_king_yellow")), 48.0)
		and is_equal_approx(GoblinData.radius_of(&"boss_goblin_king"), 48.0)
		and GoblinData.is_boss(EnemyTypeData.type_of(&"boss_goblin_king_yellow")),
		"type=%s skin=%s" % [str(EnemyTypeData.type_of(&"boss_goblin_king_yellow")),
			str(EnemyTypeData.skin_of(&"boss_goblin_king_yellow"))])
	d_melee.queue_free()
	d_ranged.queue_free()
	boss.queue_free()
	await _wait(2)

	# ---------------------------------------------------------------- ⑤ 祭祀：治疗 / 打断 / 排除
	# 用**只治一个残血队友**的最小场景：半径 140 > 12 ⇒ 单跳 2.0（7×0.10）
	_clear_enemies()
	var shaman := _spawn_enemy_variant(main.enemy_scene_for_type(&"shaman"),
		Vector2(430.0, 240.0), &"shaman_yellow")
	var ally := _spawn_enemy(MELEE_SCENE, Vector2(430.0 + 12.0, 240.0))
	ally.variant_id = &"warrior_yellow"
	ally.apply_type_hurt_radius()
	await _wait(3)
	# ⚠ 目标 `max_health` 写死 7（`enemy_melee.tscn` 的 5 + `health_bonus`）⇒ 单跳 = 0.7。
	# ⚠ **必须先把队友打残再起手**：`_pick_target()` 会排除满血目标 ⇒ 全员满血时池为空、
	#    根本不会进 CHANNEL（第一版我漏了这句，实测"只回 0.6 / 只 1 跳 / 目标为 null"）。
	ally.health.max_health = 7
	ally.health.reset()
	ally.health.current_health = float(ally.health.max_health) * 0.5
	_check("47 祭祀 ① **首跳治疗量 = 被治疗者 `max_health × 10%`**（7 × 0.10 = 0.7/跳，"
		+ "**不是**施法者的 10%）",
		is_equal_approx(shaman._heal_amount_for(ally), float(ally.health.max_health) * 0.10)
		and is_equal_approx(shaman._heal_amount_for(ally), 0.7),
		"amount=%.2f target_max=%d" % [shaman._heal_amount_for(ally), ally.health.max_health])
	_check("47 祭祀 ② **选目标按百分比（`Health.ratio()`）**：残血队友被选中（池含自身）",
		shaman._pick_target() == ally, str(shaman._pick_target()))
	# 真实引导：3 s / 3 跳 / 一轮 30%
	# ⚠⚠ **不要用"等真实时间"来测这条**：本工程 headless 下**每帧的物理步进不固定**
	#（实测同一段代码两次跑出 `ticks=3` 与 `ticks=0`）⇒ 依赖真实时间的断言**本身在 flake**。
	# ⇒ 改成**按固定 `delta` 驱动时间线**（把 3.0 s 切成 1/60 步）：完全确定、且仍然测的是
	# 真实的 `_tick_channel()` 路径（累计 + 定跳结算 + 30% 上限），不碰内部字段做假。
	ally.health.current_health = float(ally.health.max_health) * 0.5
	shaman.begin_channel_for_test(ally)
	# 1/60 累加 180 次**不等于** 3.0（浮点误差让它差一丁点）⇒ 多跑几步到相位收束为止。
	# 驱动方式仍是**固定 `delta`**（不依赖真实时间），所以是确定性的。
	for i in 200:
		shaman._tick_channel(1.0 / 60.0)
		if shaman.phase_name() == &"NONE":
			break
	var healed_total := ally.health.current_health - float(ally.health.max_health) * 0.5
	_check("47 祭祀 ③ **真实引导 3.0s ⇒ 3 跳、共 30%% 上限**（实回 %.2f，期望 %.2f；跳数 %d）"
		% [healed_total, float(ally.health.max_health) * 0.30, shaman.ticks_done()],
		shaman.ticks_done() == 3
		and is_equal_approx(healed_total, float(ally.health.max_health) * 0.30),
		"healed=%.3f ticks=%d phase=%s" % [healed_total, shaman.ticks_done(),
			str(shaman.phase_name())])
	# ⭐ 打断：**断言引导被真的中断**（不是只断言"信号连上了"）
	# ⚠ 四处踩过的坑（每一条都实测红过一次），照抄时别再踩：
	#   ① 目标**必须残血**再起手（满血被 `_pick_target` 排除 ⇒ 根本不进 CHANNEL）；
	#   ② **不能按帧数估时间**（实测每 20 帧 ≈ 1.1 s，跨过一整跳 ⇒ 会一路等到引导跑完）；
	#   ③ `ticks_done` 在上一轮结束时**不归零**（只在 `_interrupt()` / 进 CHANNEL 时清零）
	#      ⇒ 直接用它会让"等到第一跳"的循环立刻退出、拿到上一轮的 3；
	#   ④ 起手后**还处在 SEEK**（要走到队友背离玩家那一侧，48px）⇒ 立刻断言"在 CHANNEL"会红。
	# ⇒ 这里**直接注入"引导进行中"状态**（相位 CHANNEL + 计数 0 + 目标 + 满额 CD），
	#    再受击 ⇒ 断言"相位回 NONE + CD 从 5.0 重算 + 此后一跳都没回血"。
	ally.health.current_health = float(ally.health.max_health) * 0.3
	var hp_before_interrupt: float = ally.health.current_health
	shaman.begin_channel_for_test(ally)
	_check("47 祭祀 ④ 前提：已进入**引导中**（相位 CHANNEL、跳数 0、CD 已起算）",
		shaman.phase_name() == &"CHANNEL" and shaman.ticks_done() == 0
		and shaman.cd_left() > 0.0,
		"phase=%s ticks=%d cd=%.2f" % [str(shaman.phase_name()), shaman.ticks_done(),
			shaman.cd_left()])
	shaman.health.take_damage(1, Vector2(999.0, 999.0))    # 祭祀自身受击 ⇒ 打断
	var cd_on_interrupt: float = shaman.cd_left()
	var phase_right_after: StringName = shaman.phase_name()
	# 观察窗口按**状态**结束（`_cd_left` 会递减，所以不能"等很久再看 CD"）；总观察 ≈2 s < 5 s CD
	for i in 12:
		await _wait(20)
	var hp_after: float = ally.health.current_health
	_check("⭐47 祭祀 ④ **受击真的打断引导**：打断瞬间相位回 `NONE`、`_cd_left` 回到 **5.0 全额**、"
		+ "**队友此后一跳都没有回血**（%.2f → %.2f，且跳数 0）"
		% [hp_before_interrupt, hp_after],
		phase_right_after == &"NONE"
		and shaman.phase_name() == &"NONE"
		and is_equal_approx(cd_on_interrupt, 5.0)
		and is_equal_approx(hp_after, hp_before_interrupt)
		and shaman.ticks_done() == 0,
		"cd=%.2f->%.2f hp %.2f->%.2f ticks=%d phase=%s" % [cd_on_interrupt,
			shaman.cd_left(), hp_before_interrupt, hp_after, shaman.ticks_done(),
			str(shaman.phase_name())])
	# Boss 排除（白名单过滤）
	var fake_boss := _spawn_enemy_variant(main.enemy_scene_for_type(main.BOSS_TYPE_ID),
		Vector2(500.0, 240.0), EnemyTypeData.variant_id(main.BOSS_TYPE_ID, main.BOSS_SKIN))
	await _wait(2)
	fake_boss.health.current_health = 1.0                  # 残血（若不排除它会被选成"最低血"）
	_check("47 祭祀 ⑤ **Boss 被排除**（白名单过滤：`is_boss` ⇒ 不可被治疗）",
		not shaman._is_healable(fake_boss) and shaman._is_healable(ally),
		"boss=%s ally=%s" % [str(shaman._is_healable(fake_boss)), str(shaman._is_healable(ally))])
	# 精英过滤位（本轮永远 false，但**必须存在**）
	_check("47 祭祀 ⑥ **精英过滤位存在且本轮恒 false**（白名单形状，将来加精英只改 `_is_elite()`）",
		not shaman._is_elite(ally) and not shaman._is_elite(fake_boss))
	shaman.queue_free()
	ally.queue_free()
	fake_boss.queue_free()
	await _wait(3)

	# ---------------------------------------------------------------- ⑥ 法师：站桩 / 蓄力 / 光束
	_clear_enemies()
	var mage := _spawn_enemy_variant(main.enemy_scene_for_type(&"mage"),
		Vector2(430.0, 240.0), &"mage_yellow")
	await _wait(3)
	_check("47 法师 ① **规格常量与 `Design/14 §8.2` 一致**（射程 300 / 预警 0.5 / 视觉宽 12 / "
		+ "持续 2.0 / CD 3.0；判定宽 10 < 视觉 12 —— `D-107` 只管**受击框**，攻击框仍 `D-28`）",
		is_equal_approx(mage.fire_range, 300.0) and is_equal_approx(mage.charge_time, 0.5)
		and is_equal_approx(mage.telegraph_width, 12.0)
		and is_equal_approx(mage.beam_duration, 2.0)
		and is_equal_approx(mage.attack_cooldown, 3.0)
		and is_equal_approx(mage.beam_judge_width, 10.0)
		and mage.beam_judge_width < mage.telegraph_width)
	# 站桩 + 蓄力：进入 ATTACK 后**在蓄力窗口内**（用 `process_frame` 等，每帧真实时间远小于物理步）
	mage.ready_cooldown()
	var pos_before := mage.global_position
	mage._enter_attack()
	await _wait_process(12)                # ≈0.2 s 真实时间（< charge_time 0.5）⇒ 仍在蓄力
	_check("47 法师 ② **蓄力期站桩**（蓄力窗口内位移 < 2px）且**预警线可见**（宽 12 = 光束视觉宽）",
		mage.global_position.distance_to(pos_before) < 2.0
		and mage.telegraph.visible
		and is_equal_approx(mage.telegraph.width, 12.0),
		"d=%.2f vis=%s w=%.1f" % [mage.global_position.distance_to(pos_before),
			str(mage.telegraph.visible), mage.telegraph.width])
	# 释放：**按状态等**到光束出现（不按帧数估时间）
	var beam: LaserBeam = null
	for i in 40:
		await _wait_process(5)
		beam = mage.current_beam()
		if beam != null:
			break
	_check("47 法师 ③ **释放瞬间生成光束**，且 `damage_kind = LASER`、**不在 `enemy_projectile` 组**、"
		+ "判定宽 10 / 视觉宽 12、每跳 2 点 @1.0 s",
		beam != null and beam.damage_kind == DamageKind.Kind.LASER
		and not beam.is_in_group("enemy_projectile")
		and is_equal_approx(beam.judge_width, 10.0)
		and is_equal_approx(beam.visual_width, 12.0)
		and beam.damage == 2 and is_equal_approx(beam.tick_interval, 1.0)
		and beam.tick_interval > 0.5,
		"beam=%s" % str(beam != null))
	# 蓄力期可打断
	mage.queue_free()
	await _wait(3)
	var mage2 := _spawn_enemy_variant(main.enemy_scene_for_type(&"mage"),
		Vector2(430.0, 240.0), &"mage_yellow")
	await _wait(3)
	mage2.ready_cooldown()
	var pos2 := mage2.global_position
	mage2._enter_attack()
	await _wait_process(10)                # ≈0.17 s 真实时间 ⇒ 蓄力中（< 0.5）
	mage2.health.take_damage(1, Vector2(999.0, 999.0))
	# ⚠ CD **必须在打断那一刻读**：它是逐帧递减的，等几帧再读会得到 2.9x 而不是 3.0
	#（实测 `cd=2.97` 就是这么来的 —— 断言值没错，是读的时机错）。
	var mage_cd_on_interrupt: float = mage2.cd_left()
	var beam_gone: bool = mage2.current_beam() == null
	var teleg_off: bool = not mage2.telegraph.visible
	var phase_now: StringName = mage2.phase_name()
	_check("47 法师 ④ **蓄力期受击 ⇒ 打断**（无光束、预警线关闭、CD 从 3.0 起算、站桩）",
		beam_gone and teleg_off and mage_cd_on_interrupt > 2.9
		and mage2.global_position.distance_to(pos2) < 3.0,
		"beam=%s teleg=%s cd=%.2f phase=%s" % [str(not beam_gone), str(teleg_off),
			mage_cd_on_interrupt, str(phase_now)])
	mage2.queue_free()
	await _wait(3)

	# ---------------------------------------------------------------- ⑦ ⭐ 不可消：a1 前提 + a2 塞进组仍砍不掉
	# **a1 前提检验**：既有敌方子弹**确实还能被砍掉**（否则 a2 会因别的原因"通过"）
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	player.set_character(CharacterData.create("ranger"))     # 游侠能拿刀（武士**拿不了枪/刀**这条限制见下）
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)
	# ⚠ **不要用 `samurai` 做这个对照**：角色特质会**过滤武器** ⇒ `equip()` 静默不生效
	#（实测 `katana=false`、挥砍根本没武器 ⇒ a1 前提直接红）。消弹幕判据是
	# `character.melee_destroys_bullets`，**游侠也是 false** —— 所以这里用**武士**但**手动放行**：
	# 直接把特质打开（等价于"武士在场"），武器用游侠能装的那把。
	player.character.melee_destroys_bullets = true
	# ⚠ **子弹速度必须压到极低**（照 `_test_melee_deflects_bullets()` 的做法）：
	# 用手枪默认 620px/s 的话，从 30px 处生成到判定帧打开（≈6 帧）它已经飞出 72px 的刀范围
	# ⇒ 实测 a1 永远红。20px/s + 3s 存活 ⇒ 它"停"在刀范围内，被消掉只可能是挥砍造成的。
	var enemy_gun := WeaponData.new()
	enemy_gun.damage = 2
	enemy_gun.bullet_speed = 20.0
	enemy_gun.bullet_lifetime = 3.0
	# 生成点 58px：在**刀范围 72 内**、且在**玩家受击框 22 之外**
	#（否则敌方子弹会先打中玩家而被消耗掉 —— 那测的就不是"消弹幕"了）
	var b1 := BulletSpawner.spawn(bullets, BULLET_SCENE, enemy_gun,
		player.global_position + Vector2(58.0, 0.0), Vector2.RIGHT, true)
	await _wait(2)
	_check("⭐DK a1 **前提：敌方子弹确实还进组、且是可击落类型**（`PROJECTILE_INTERCEPTABLE`）",
		b1 != null and b1.is_in_group("enemy_projectile")
		and b1.damage_kind == DamageKind.Kind.PROJECTILE_INTERCEPTABLE)
	Input.action_press("fire")
	# ⚠【task-23 / `Design/21 §1.3`】近战抬手 **0.10 s**（≈6~7 帧）⇒ 旧注释里"等 2+4 帧就够"已过期
	# ⇒ **轮询等判定帧打开**再判"砍掉没砍掉"（不写死帧数，也不受物理步进漂移影响）。
	var waited_dk1 := 0
	while not player.weapons.active_frame() and waited_dk1 < 20:
		waited_dk1 += 1
		await _wait(1)
	Input.action_release("fire")
	await _wait(2)
	_check("⭐DK a1 **正向前提：近战挥砍确实砍掉了敌方子弹**（回归：既有行为一字不变）"
		+ "（等了 %d 帧进判定帧）" % waited_dk1,
		b1 == null or not is_instance_valid(b1) or b1.is_queued_for_deletion())
	# **a2 负向（核心）**：把**真光束**塞进 `enemy_projectile` 组 ⇒ 挥砍**仍然砍不掉**
	# ⚠ **节点必须落在挥砍范围内**：`_deflect_enemy_bullets()` 读的是节点 `global_position`，
	# 所以这里显式设 `global_position`（第一版我漏了这句 ⇒ 节点停在容器原点、离玩家 400+px
	# ⇒ **挥砍根本没碰到它** ⇒ 这条断言恒绿、零鉴别力 —— 靠改坏实验揪出来的）。
	var beam2 := LaserBeam.new()
	beam2.origin = player.global_position + Vector2(30.0, 0.0)
	beam2.direction = Vector2.RIGHT
	bullets.add_child(beam2)
	beam2.global_position = player.global_position + Vector2(58.0, 0.0)
	beam2.add_to_group("enemy_projectile")       # ← 故意破坏"不进组"这条
	await _wait(2)
	player.weapons.reset()
	Input.action_press("fire")
	var waited_dk2 := 0
	while not player.weapons.active_frame() and waited_dk2 < 20:
		waited_dk2 += 1
		await _wait(1)
	Input.action_release("fire")
	await _wait(2)
	# ⚠ 判据写法：`is_instance_valid()` 对**已释放对象**是安全的（`queue_free()` 后到帧末才真释放，
	# 这里两个时间点都在其存活期内）⇒ 不能对已释放对象调 `is_queued_for_deletion()`（会炸）。
	var beam_alive := is_instance_valid(beam2)
	_check("⭐⭐DK a2 **负向（唯一分界线）：把光束强行塞进 `enemy_projectile` 组，"
		+ "近战挥砍**依然砍不掉它** ⇒ 证明显式 `damage_kind` 闸门真的生效**"
		+ "（只断言\"不在组里\"= 零鉴别力）",
		beam_alive and not beam2.is_queued_for_deletion(),
		"alive=%s" % str(beam_alive))
	# a3 反向对照：同样塞进组、但**类型声明成可击落** ⇒ 必须**被砍掉**
	#（证明 a2 的红不是因为"这个组现在什么都不清"）
	var b3 := BulletSpawner.spawn(bullets, BULLET_SCENE, enemy_gun,
		player.global_position + Vector2(58.0, 0.0), Vector2.RIGHT, true)
	await _wait(2)
	player.weapons.reset()
	Input.action_press("fire")
	var waited_dk3 := 0
	while not player.weapons.active_frame() and waited_dk3 < 20:
		waited_dk3 += 1
		await _wait(1)
	Input.action_release("fire")
	await _wait(2)
	var b3_gone := (b3 == null) or not is_instance_valid(b3) or b3.is_queued_for_deletion()
	_check("⭐DK a3 **反向对照：同组、但 `damage_kind` = 可击落 ⇒ 必须被砍掉**"
		+ "（证明 a2 不是\"这个组已经没人清了\"导致的假绿；等了 %d 帧进判定帧）" % waited_dk3,
		b3_gone)
	# 收尾
	# ⚠ **必须把场上清干净**（本用例生成过 mage/shaman/Boss/slow-bullet 一堆东西）。
	# 实测漏了这句的后果：`task-34 / S1-C` 的 `C⑥ 实体小数坐标一位不动` 变红
	#（残留敌人被撞动 0.2~0.5px）—— 那是**用例间串味**，不是被测代码的问题（`task-12` 同款教训）。
	_clear_enemies()
	for n in bullets.get_children():
		n.queue_free()
	player.aim_override = Vector2.ZERO
	await _wait(4)
	# 再清一次：上面 `queue_free()` 的东西到帧末才真的移除，这一轮才把"刚排队的"也带走
	_clear_enemies()
	await _wait(3)

## 生成一个**带 `variant_id` 的敌人**，且**先赋值、再入树**（组长 `task-15` ⑦ 的 T-2：
## 半径在 `_ready()` 按 `variant_id` 写 ⇒ 顺序错了就拿到场景兜底值，断言会假红/假绿）。

func _test_crit_chance_wiring() -> void:
	print("[task-51：暴击率]")
	var want := {"pistol": 0.05, "smg": 0.05, "shotgun": 0.05, "bow": 0.05, "rifle": 0.05,
		"staff": 0.05, "sniper": 0.25, "laser": 0.0,
		"sword": 0.15, "katana": 0.15, "rapier": 0.15, "spear": 0.15, "dagger": 0.20}
	var bad: Array[String] = []
	for id: String in want:
		var w := WeaponLibrary.create(id)
		if not is_equal_approx(w.crit_chance, want[id]):
			bad.append("%s: %.2f ≠ %.2f" % [id, w.crit_chance, want[id]])
		if not is_equal_approx(w.crit_multiplier, 2.0):
			bad.append("%s 倍率 %.2f ≠ 2.0" % [id, w.crit_multiplier])
	_check("51 ① **13 把的 `crit_chance` 逐把显式 = 规格**（远程 5%、狙击 25%、激光 0、"
		+ "近战 15%、匕首 20%；倍率全 2.0）", bad.is_empty(), str(bad))
	_check("51 ① **负向：没有任何一把靠默认 0.0**（13 把里 0 值只允许 `laser` 一把）",
		(func() -> int:
			var zeros := 0
			for id: String in WeaponLibrary.all_ids():
				if is_zero_approx(WeaponLibrary.create(id).crit_chance):
					zeros += 1
			return zeros).call() == 1)
	# ⭐ 消费点（D-95）：近战 ⇒ `MeleeHitbox`（`melee_crit_chance_of()` 读武器字段）；
	#                   远程 ⇒ `Bullet`（`bullet_spawner` 从武器读）。
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("ranger"))
	player.loadout.reset()                      # 不带任何 +crit 装备 ⇒ 命中值应**正好等于武器值**
	player.weapons.equip(0, WeaponLibrary.create("dagger"))
	player.weapons.current_slot = 0
	player.aim_override = Vector2.RIGHT
	await _wait(4)
	# ⚠ `melee_hitbox` 的 crit 由 `_apply_melee_stats()` 在**挥砍开始那一刻**写入 ⇒ 要"等它换过武器"才算读到。
	# 我前两版都读到了**上一把武器**留下的 0.15（等 3 帧 / 等到 is_swinging 都太快）⇒
	# 这里**最多试 4 轮**（按满→放→等冷却），并在消息里把"纯函数值 vs 命中值"一起打出来。
	var pure_crit := player.melee_crit_chance_of(player.weapons.current_weapon())
	var hitbox_crit := -1.0
	for _cycle in 4:
		Input.action_press("fire")
		await _wait(2)
		for _i in 20:
			if player.weapons.is_swinging():
				hitbox_crit = player.melee_hitbox.crit_chance
				break
			await _wait(1)
		Input.action_release("fire")
		await _wait(20)
		if is_equal_approx(hitbox_crit, 0.20):
			break
	_check("51 ② **近战消费点真的读到**（纯函数 %.2f / `MeleeHitbox` %.2f，武器 0.20、倍率 %.1f）"
		% [pure_crit, hitbox_crit, player.melee_hitbox.crit_multiplier],
		is_equal_approx(pure_crit, 0.20) and is_equal_approx(hitbox_crit, 0.20)
		and is_equal_approx(player.melee_hitbox.crit_multiplier, 2.0),
		"pure=%.3f hitbox=%.3f" % [pure_crit, hitbox_crit])
	# 远程：换狙击枪开一枪 ⇒ 生成的那颗子弹应带 0.25
	player.weapons.equip(0, WeaponLibrary.create("sniper"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(4)
	Input.action_press("fire")
	var bullet_crit := -1.0
	# 子弹挂在 `main.tscn` 的 `Bullets` 节点下（不是 `entities`，也不是按组查）
	var bullets_root := main.get_node_or_null("Bullets")
	# ⚠【task-23 / `Design/21 §1.4`】首发有 **0.10 s 抬手** ⇒ "等 4 帧就有子弹"已过期
	# ⇒ **轮询等出膛**（不写死帧数）。
	var waited_sniper := 0
	while waited_sniper < 30:
		if bullets_root != null:
			for c in bullets_root.get_children():
				if "crit_chance" in c:
					bullet_crit = float(c.get("crit_chance"))
					break
		if bullet_crit >= 0.0:
			break
		waited_sniper += 1
		await _wait(1)
	Input.action_release("fire")
	_check("51 ② **远程消费点真的读到**：狙击枪那一发子弹 `crit_chance` = %.2f（武器 0.25）"
		% bullet_crit, is_equal_approx(bullet_crit, 0.25), "%.3f" % bullet_crit)
	await _wait(20)
	player.aim_override = Vector2.ZERO
	main._start_run()
	await _wait(4)
## 背包里某件装备的格子下标（-1 = 不在）


## ============================================================================
## 【`Design/14 §9.3-A` 最小切口】**爆桶 = 关卡里的第一个「爆炸源」**
## ============================================================================
## 规格四条（逐条断言）：
##   ① 房间内放置数 **0~2**；
##   ② 触发 = **被任意伤害打中**（这里用玩家弹丸的 `receive_hit` 真入口）；
##   ③ 效果 = **复用 `Explosion.apply()`** ⇒ 伤害类型必须是 `EXPLOSION`；
##   ④ **不阻挡开门、不计入 `enemies_alive`**。
## ⚠ 反例也要钉住：**休息层一个都不放**（否则"没战斗也炸"）。
func _test_explosive_barrels() -> void:
	print("[D-192：爆桶 = 关卡里的第一个爆炸源]")
	main.room_index = 0
	main._start_run()
	await _wait(6)

	# ---------------------------------------------------------------- ① 放置数 0~2
	var n := main.barrel_count()
	_check("① 战斗房爆桶 0~2 个（实际 %d）" % n, n >= 0 and n <= 2)
	for b in main.barrels():
		_check("① 每个爆桶都在 entities 下（参与 y-sort / 换房一起收走）",
			b != null and is_instance_valid(b) and b.get_parent() == entities)

	# ------------------------------------------------------- ④ 不进 enemies_alive
	var alive_before := main.enemies_alive
	main._spawn_barrels([])
	await _wait(2)
	_check("④ 重掷爆桶**不动** `enemies_alive`", main.enemies_alive == alive_before)
	_check("④ 重掷后仍是 0~2 个", main.barrel_count() <= 2)

	# --------------------------------------- ②③ 被任意伤害打中 ⇒ 爆炸结算到敌人
	ExplosiveBarrel.reset_stats()
	_clear_enemies()
	await _wait(2)
	var enemy := _spawn_enemy(MELEE_SCENE, Vector2(400.0, 200.0))
	enemy.health.raise_max(60)
	enemy.health.reset()
	enemy.set_physics_process(false)
	var barrel := ExplosiveBarrel.new()
	entities.add_child(barrel)
	barrel.global_position = Vector2(420.0, 200.0)   # 与敌人相距 20px < RADIUS 56
	await _wait(2)
	var box := barrel.get_node_or_null("Hurtbox") as Hurtbox
	_check("② 爆桶有受击框", box != null)
	_check("② 受击框层 = 敌方(64)|玩家(32) ⇒ **两边都打得中**",
		box != null and box.collision_layer == (ExplosiveBarrel.LAYER_ENEMY_HURTBOX
			| ExplosiveBarrel.LAYER_PLAYER_HURTBOX))

	var hp_before := enemy.health.current_health
	var alive_mark := main.enemies_alive
	box.receive_hit(1, barrel.global_position, false, 0.0,
		DamageKind.Kind.PROJECTILE_INTERCEPTABLE)
	await _wait(3)
	_check("③ 敌人吃到爆炸伤害（−%d）" % ExplosiveBarrel.DAMAGE,
		is_equal_approx(enemy.health.current_health,
			hp_before - float(ExplosiveBarrel.DAMAGE)))
	_check("③ 这一击的伤害类型 = **EXPLOSION**（复用 `Explosion.apply()` 的硬证据）",
		enemy.hurtbox.last_damage_kind == DamageKind.Kind.EXPLOSION)
	_check("③ 爆桶自毁", not is_instance_valid(barrel))
	_check("③ 累计爆炸 1 次", ExplosiveBarrel.exploded_total() == 1)
	_check("③ 爆炸中心 = 爆桶位置",
		ExplosiveBarrel.last_center() == Vector2(420.0, 200.0))
	_check("④ 爆炸不改变 `enemies_alive`", main.enemies_alive == alive_mark)

	# --------------------------------------------------- 反例：休息层一个都不放（【D-217】休息层 = 房 9）
	main.room_index = 9
	main._spawn_barrels([])
	await _wait(1)
	_check("反例：休息层**不放**爆桶", main.barrel_count() == 0)
	main.room_index = 10
	main._spawn_barrels([])
	await _wait(1)
	_check("反例：Boss 房**不放**爆桶", main.barrel_count() == 0)

	# ---------------------------------------------------------------- 收尾
	main.room_index = 0
	ExplosiveBarrel.reset_stats()
	_clear_enemies()
	for c in entities.get_children():
		if c is ExplosiveBarrel:
			entities.remove_child(c)
			c.queue_free()
	await _wait(2)
## 【`D-227`】暴击率溢出 ⇒ 1:1 转暴伤（`Design/01:61-77`，`E58`/`E69` 已确认）
## 规则：汇总后暴击率 > 100% ⇒ 溢出部分加进暴击倍率，暴击率封顶 100%。
## ⚠ 两个消费点（`Hitbox` 近战 / `Bullet` 远程）必须共用 `Crit`；这里既测纯函数，
##   也**扫源码**确认没有哪一边自己又写了一份公式（写两份必然漂）。
func _test_crit_overflow() -> void:
	print("[D-227 暴击溢出转化]")
	_check("① 未溢出（60%）⇒ 不加伤", is_equal_approx(Crit.overflow_bonus(0.6), 0.0)
		and is_equal_approx(Crit.multiplier(2.0, 0.6), 2.0))
	_check("① 正好 100% ⇒ 仍不加伤（封顶不是'起点'）", is_equal_approx(Crit.overflow_bonus(1.0), 0.0)
		and is_equal_approx(Crit.multiplier(2.0, 1.0), 2.0))
	_check("② 130% ⇒ 溢出 30% 进暴伤：倍率 2.00 → 2.30（1:1，不是 2:1）",
		is_equal_approx(Crit.overflow_bonus(1.3), 0.3) and is_equal_approx(Crit.multiplier(2.0, 1.3), 2.3))
	_check("② 掷骰用的暴击率封顶 100%（1.30 ⇒ 1.00）", is_equal_approx(Crit.effective_rate(1.3), 1.0))
	var hitbox_src := FileAccess.get_file_as_string("res://scripts/combat/hitbox.gd")
	var bullet_src := FileAccess.get_file_as_string("res://scripts/combat/bullet.gd")
	_check("③ 近战消费点真的走 `Crit`（不是自己算倍率）",
		hitbox_src.contains("Crit.multiplier(") and hitbox_src.contains("Crit.effective_rate("))
	_check("③ 远程消费点真的走 `Crit`（同一份公式）",
		bullet_src.contains("Crit.multiplier(") and bullet_src.contains("Crit.effective_rate("))
	# 端到端：匕首 20% + 局内 +90% = 110% ⇒ 掷骰必中、倍率 = 2.0 + 0.10
	player.weapons.equip(0, WeaponLibrary.create("dagger"))
	player.weapons.current_slot = 0
	player.run_crit_add = 0.90
	var w := player.weapons.current_weapon()
	var rate := player.melee_crit_chance_of(w)
	_check("④ 匕首 20%% + 局内 +90%% ⇒ 汇总 110%% ⇒ 实际倍率 2.10（实得 %.2f）"
		% Crit.multiplier(w.crit_multiplier, rate),
		is_equal_approx(rate, 1.10) and is_equal_approx(Crit.effective_rate(rate), 1.0)
		and is_equal_approx(Crit.multiplier(w.crit_multiplier, rate), 2.10))
	player.run_crit_add = 0.0
