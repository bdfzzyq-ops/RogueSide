extends TestBase

## ============================================================================
## 测试组 g16_minigame_event —— 小游戏房 / 事件房（`D-197`）
## ============================================================================
##
## 【怎么单独跑】
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g16_minigame_event
## ```
## 【本组钉住什么】
##   ① 房间数据：房 7 = 小游戏、房 8 = 事件、房 9 = 休息、房 10 = Boss；两者波数 0；
##   ② 小游戏房：一只怪不刷、门进房即开、房里有且只有一台老虎机；
##   ③ 老虎机按 `Design/03 E62` 的**规格数值**执行：10% / 50% / 100%，75% / 30% / 10%，最多 3 把；
##      成功净 +100% 投入、失败净 −100%；金币不足 / 第 4 把都**不扣钱**；
##   ④ 事件房：恶魔祭坛献祭 2 点生命上限 ⇒ 一次三选一；每间只能用一次；开新局上限还原；
##   ⑤ 走的是**真实 F 链路**（`try_pickup()` → `_use_interactable()`），不是直接调业务函数。

const GROUP_ID := &"g16_minigame_event"

func run_all() -> void:
	# 【`D-283`】本组咬的是**老线性 11 房**的房号语义（小游戏 8 / 事件 6 / 休息 9）：
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	_test_room_data()
	await _test_minigame_room()
	await _test_slot_machine_spec()
	await _test_slot_screen_ui()  # 【D-273】老虎机界面
	await _test_event_room_altar()
	await _test_new_run_restores()
	await _test_demon_room_chance()  # 【D-221】恶魔房 = 概率出现
	await _test_chest_per_room()  # 【D-296】宝箱是一间房一次，不是一局一次

# ------------------------------------------- ⑥ 恶魔房概率（`D-221`）
## 用户 2026-10-20：「恶魔房是概率出现而非必定出现」。
## 实现选的是**跳边不跳点**：房号 / boss 号 / 编成一律不动，只把 `5 —— 6` 那条边改成 `5 —— 7`
## ⇒ 事件房留在数组里但不可达（`_room_map_columns()` 从当前房 BFS，走不到就不画）。
func _test_demon_room_chance() -> void:
	print("[D-221 / D-283 ⑥ 恶魔房：从「按概率跳过一条边」改成「房图里的一个节点类型」]")
	# 旧机制（D-221）：线性 11 房里随机把边 5→6 改成 5→7，事件房不可达。
	# 房图（D-280/D-283）里恶魔房是 `RoomType.Kind.EVENT` 节点，位置由生成器规则决定：
	# 第 3 列起、且上一列出现过精英房（Design/03 E43），不再有"跳过"这一步。
	main.debug_level_override = null
	main._start_run()
	await _wait(2)
	var lv: LevelDef = main.current_level
	var bad_col := 0
	var bad_after := 0
	for i in lv.room_types.size():
		if lv.room_kind(i) != RoomType.Kind.EVENT:
			continue
		if lv.column_of_node(i) < 3:
			bad_col += 1
		var prev: int = lv.column_of_node(i) - 1
		var has_elite := false
		for j in lv.room_types.size():
			if lv.column_of_node(j) == prev and lv.room_kind(j) == RoomType.Kind.ELITE:
				has_elite = true
				break
		if not has_elite:
			bad_after += 1
	_check("⑥ 正式关卡是房图（有列号），恶魔房只出现在第 3 列及以后", lv.is_graph_level() and bad_col == 0,
		"graph=%s 越界=%d" % [str(lv.is_graph_level()), bad_col])
	_check("⑥ 恶魔房只出现在「上一列有精英房」之后（E43）", bad_after == 0, "违反=%d" % bad_after)
	_check("⑥ 20 个种子的生成器里同样成立（规则写在生成器，不是运行时补丁）", _gen_event_rule_ok(),
		"抽样 20 个种子")
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	main._start_run()
	await _wait(2)

## 【`D-283`】生成器侧抽样：任意种子下 EVENT 都满足"第 3 列起 + 上一列有精英"。
func _gen_event_rule_ok() -> bool:
	for k in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9000 + k
		var g: RoomGraph = RoomGraph.generate(5, rng)
		for i in g.size():
			if g.kind_of(i) != RoomType.Kind.EVENT:
				continue
			var col: int = g.column_of[i]
			if col < 3:
				return false
			var ok := false
			for j in g.size():
				if g.column_of[j] == col - 1 and g.kind_of(j) == RoomType.Kind.ELITE:
					ok = true
					break
			if not ok:
				return false
	return true

## 【`D-221`】比较 "房间号数组"：`Array[int]` 与字面量 `[7]` 不能直接 `==`（类型不同会让
## `as Array[int]` 的优先级搅坏整条表达式，实测报 `Invalid cast. Cannot convert from "bool"`）。
func _same_ints(got: Array, want: Array) -> bool:
	if got.size() != want.size():
		return false
	for i in got.size():
		if int(got[i]) != int(want[i]):
			return false
	return true

func _reachable(lv: LevelDef, from_room: int) -> Array[int]:
	var seen: Array[int] = [from_room]
	var queue: Array[int] = [from_room]
	while not queue.is_empty():
		var r: int = queue.pop_front()
		for t in lv.next_room_options(r):
			if not seen.has(t) and t >= 0:
				seen.append(t)
				queue.append(t)
	return seen

# ---------------------------------------------------------------- ① 数据层
func _test_room_data() -> void:
	print("[D-197 ① 房间数据：小游戏 / 事件]")
	var lv := Level1.legacy_def()
	_check("① 房 8 = 小游戏房（`RoomType.Kind.MINIGAME`）",
		lv.room_kind(8) == RoomType.Kind.MINIGAME, RoomType.name_of(lv.room_kind(8)))
	_check("① 房 6 = 事件房（`RoomType.Kind.EVENT`）",
		lv.room_kind(6) == RoomType.Kind.EVENT, RoomType.name_of(lv.room_kind(6)))
	# 【`D-217`】恶魔房只能紧跟精英房（`Design/03 03-005` E43："只出现在精英房后边"）
	_check("① 恶魔房房号 == 精英房房号 + 1（E43：只出现在精英房后边）",
		lv.elite_room_index >= 0 and lv.room_kind(lv.elite_room_index + 1) == RoomType.Kind.EVENT,
		"elite=%d" % lv.elite_room_index)
	_check("① 小游戏/事件房**不参与波次**（`wave_counts` = 0）",
		lv.wave_counts[8] == 0 and lv.wave_counts[6] == 0,
		"%d / %d" % [lv.wave_counts[8], lv.wave_counts[6]])
	_check("① `RoomType.is_safe()` 认休息层/小游戏/事件、**不认**战斗房与 Boss 房",
		RoomType.is_safe(RoomType.Kind.REST) and RoomType.is_safe(RoomType.Kind.MINIGAME)
			and RoomType.is_safe(RoomType.Kind.EVENT)
			and not RoomType.is_safe(RoomType.Kind.COMBAT)
			and not RoomType.is_safe(RoomType.Kind.BOSS))
	_check("① 中文名（HUD/日志用）", RoomType.name_of(RoomType.Kind.MINIGAME) == "小游戏房"
		and RoomType.name_of(RoomType.Kind.EVENT) == "事件房")

# ---------------------------------------------------------------- ② 小游戏房
func _test_minigame_room() -> void:
	print("[D-197 ② 小游戏房：不刷怪 + 进房即开门 + 一台老虎机]")
	main.upgrade_force_in_tests = true
	main._start_run()
	await _wait(4)
	main.room_index = 8
	main._build_room()
	await _wait(4)
	_check("② 小游戏房**一只怪都不刷**（`enemies_alive == 0`）", main.enemies_alive == 0,
		"alive=%d" % main.enemies_alive)
	_check("② 门**进房即开**", main._doors_open)
	_check("② 波次状态被清空（`_room_waves` 空、`wave_enemies_alive == 0`）",
		main._room_waves.is_empty() and main.wave_enemies_alive == 0)
	var machines := _interactables(RoomType.Kind.MINIGAME)
	_check("② 房里有且只有**一台老虎机**（`Interactable.Kind.SLOT_MACHINE`）",
		machines.size() == 1, "找到 %d 个" % machines.size())
	_check("② 老虎机用**真贴图** `spr_slot_machine.png`（48×48；`D-197` 的占位方块已退役）",
		machines.size() == 1 and machines[0].display_texture != null \
		and machines[0].display_texture.resource_path == "res://assets/sprites/spr_slot_machine.png" \
		and machines[0].get_node_or_null("PlaceholderVisual") == null,
		"" if machines.is_empty() else str(machines[0].display_texture))
	_check("② 房图/BGM 走友好房间口径（BGM key = `rest`）",
		main._bgm_key_for_room() == &"rest", String(main._bgm_key_for_room()))

# ---------------------------------------------------------------- ③ 老虎机数值
func _test_slot_machine_spec() -> void:
	print("[D-197 ③ 老虎机：10/50/100% + 75/30/10% + 最多 3 把]")
	# ⚠ 逐元素比：`Array[float]` 与无类型字面量数组直接 `==` 在 GDScript 里不可靠
	var bet_ok := GameController.SLOT_BET_PERCENT.size() == 3 \
		and is_equal_approx(GameController.SLOT_BET_PERCENT[0], 0.10) \
		and is_equal_approx(GameController.SLOT_BET_PERCENT[1], 0.50) \
		and is_equal_approx(GameController.SLOT_BET_PERCENT[2], 1.00)
	var succ_ok := GameController.SLOT_SUCCESS.size() == 3 \
		and is_equal_approx(GameController.SLOT_SUCCESS[0], 0.75) \
		and is_equal_approx(GameController.SLOT_SUCCESS[1], 0.30) \
		and is_equal_approx(GameController.SLOT_SUCCESS[2], 0.10)
	_check("③ 押注三档 10%/50%/100% + 最多 3 把（`SLOT_SUCCESS` 是 D-322 前的历史常量，仍保留）",
		bet_ok and succ_ok and GameController.SLOT_MAX_PLAYS == 3,
		"bet=%s succ=%s max=%d" % [str(GameController.SLOT_BET_PERCENT),
			str(GameController.SLOT_SUCCESS), GameController.SLOT_MAX_PLAYS])
	# 【`D-322`】现在的玩法：五符号、三个相同才中、倍率表是唯一数值出处
	var mult_ok := GameController.SLOT_MULTS.size() == GameController.SLOT_SYMBOL_COUNT 		and is_equal_approx(GameController.SLOT_MULTS[0], 0.5) 		and is_equal_approx(GameController.SLOT_MULTS[1], 2.0) 		and is_equal_approx(GameController.SLOT_MULTS[2], 3.0) 		and is_equal_approx(GameController.SLOT_MULTS[3], 5.0) 		and is_equal_approx(GameController.SLOT_MULTS[4], 100.0) 		and GameController.SLOT_SYMBOL_NAMES.size() == GameController.SLOT_MULTS.size()
	_check("③ 【`D-322`】五符号倍率 0.5/2/3/5/100（香蕉/樱桃/草莓/桃子/7）",
		mult_ok, "mults=%s names=%s" % [str(GameController.SLOT_MULTS), str(GameController.SLOT_SYMBOL_NAMES)])
	# 真实 F 链路：站到老虎机旁边，按 F（`try_pickup()` 的最近交互分派）
	var machine := _interactables(RoomType.Kind.MINIGAME)
	if machine.is_empty():
		_check("③ 前提：老虎机存在", false)
		return
	main.run_gold = 100
	main.rng.seed = 20261019
	var it: Interactable = machine[0]
	player.global_position = it.global_position
	await _wait(2)
	var g0 := main.run_gold
	# 【`D-273`】F 键已改成"打开老虎机界面"，界面里拉杆才调 `play_slot_machine()`
	# ⇒ 数值仍从规则层直调，界面链路单独在下面验一次。
	main.play_slot_machine()
	await _wait(2)
	_check("③ 第 1 把：押 10% ⇒ 金币只变化**恰好 ±10**（输 −10 / 赢 +10）",
		absi(main.run_gold - g0) == 10, "%d → %d" % [g0, main.run_gold])
	_check("③ 第 1 把后计数 = 1", main.slot_plays() == 1, "plays=%d" % main.slot_plays())
	var g1 := main.run_gold
	var bet2 := int(floor(float(g1) * 0.50))
	main.play_slot_machine()
	await _wait(2)
	_check("③ 第 2 把：押 50%%（%d）⇒ 金币变化恰好 ±%d" % [bet2, bet2],
		absi(main.run_gold - g1) == bet2, "%d → %d" % [g1, main.run_gold])
	_check("③ 第 2 把后计数 = 2", main.slot_plays() == 2)
	var g2 := main.run_gold
	main.play_slot_machine()
	await _wait(2)
	_check("③ 第 3 把：押 100%% ⇒ 要么翻倍（%d）、要么归零" % (g2 * 2),
		main.run_gold == g2 * 2 or main.run_gold == 0, "%d → %d" % [g2, main.run_gold])
	_check("③ 第 3 把后计数 = 3", main.slot_plays() == 3)
	var g3 := main.run_gold
	var played := main.play_slot_machine()
	await _wait(2)
	_check("③ 第 4 把**被拒**且不扣钱", not played and main.run_gold == g3 and main.slot_plays() == 3,
		"played=%s gold %d → %d" % [str(played), g3, main.run_gold])

	# 【`D-273`】F 链路：现在打开的是老虎机界面（暂停 + 遮罩层），不是直接掷骰
	main._build_room()
	await _wait(3)
	main.run_gold = 100
	var m2 := _interactables(RoomType.Kind.MINIGAME)
	if not m2.is_empty():
		player.global_position = (m2[0] as Interactable).global_position
		await _wait(2)
		main.try_pickup()
		await _wait(2)
		_check("③ F 键 ⇒ 打开老虎机界面（⛔ 不直接掷骰）",
			main.slot_screen != null and main.slot_plays() == 0,
			"screen=%s plays=%d" % [str(main.slot_screen), main.slot_plays()])
		main.close_slot_machine()
		await _wait(2)
		_check("③ 关界面 ⇒ 解除暂停（C25 教训：先解暂停再销毁图层）",
			not get_tree().paused, "paused=%s" % str(get_tree().paused))

	# 金币不足：重进一次房（计数归零），0 金币 ⇒ 拒绝、计数不变
	main._build_room()
	await _wait(3)
	main.run_gold = 0
	var ok := main.play_slot_machine()
	_check("③ 0 金币 ⇒ 拒绝（不扣钱、计数仍 0）",
		not ok and main.slot_plays() == 0 and main.run_gold == 0)

# ---------------------------------------------------------------- ④ 事件房：恶魔交易
## 【`D-200`】按 `Design/03 03-005`（E43/E59/E70）：代价 = 66.6% 生命上限；
##   回报 = 本局已选次数的额外三选一；刷新 1 次免费；不能金币兜底；一局一次。
var _hp_before_trade: int = 0
var _trade_cost: int = 0

func _test_event_room_altar() -> void:
	print("[D-200 ④ 事件房：恶魔交易（66.6% 上限 ⇒ 额外 N 次三选一）]")
	# 【`D-217`】恶魔房 = 房 6（紧跟在精英房 5 之后，E43）
	main.room_index = 6
	main._build_room()
	await _wait(4)
	_check("④ 事件房**一只怪都不刷**且门进房即开",
		main.enemies_alive == 0 and main._doors_open)
	var altars := _interactables(RoomType.Kind.EVENT)
	_check("④ 房里有且只有**一座恶魔祭坛**", altars.size() == 1, "找到 %d 个" % altars.size())
	if altars.is_empty():
		return
	_check("④ 祭坛用**真贴图** `spr_altar.png`（48×48；占位方块已退役）",
		altars[0].display_texture != null \
		and altars[0].display_texture.resource_path == "res://assets/sprites/spr_altar.png" \
		and altars[0].get_node_or_null("PlaceholderVisual") == null,
		str(altars[0].display_texture))

	# ── 代价：66.6% 上限 + 下限保底（E59 待定项②的推荐默认：至少留 1 点）
	_hp_before_trade = player.health.max_health
	var want_cost := int(floor(float(_hp_before_trade) * GameController.DEMON_HP_SACRIFICE))
	_check("④ 代价 = **66.6%% 生命上限**（不是固定点数）：%d × 0.666 = %d"
		% [_hp_before_trade, want_cost], main.demon_hp_cost() == want_cost,
		"cost=%d" % main.demon_hp_cost())
	var saved_max := player.health.max_health
	player.health.max_health = 3
	_check("④ 下限保底：上限 3 ⇒ 只扣 1 点（至少留 1 点）", main.demon_hp_cost() == 1,
		"cost=%d" % main.demon_hp_cost())
	player.health.max_health = 1
	_check("④ 上限 1 ⇒ 不能交易（cost = 0）", main.demon_hp_cost() == 0)
	player.health.max_health = saved_max

	# ── 还没做过任何三选一 ⇒ 拒绝（E59 按"已选次数"发额外选择）
	var it: Interactable = altars[0]
	player.global_position = it.global_position
	await _wait(2)
	var none_ok := main.open_altar()
	_check("④ 本局**还没选过强化** ⇒ 拒绝交易（不扣上限）",
		not none_ok and player.health.max_health == _hp_before_trade)

	# ── 已选 3 次（测试接缝：直接记 3 笔，验证"额外选择数 = 已选次数"）
	main.run_upgrades.chosen_counts[&"speed"] = 3
	main.upgrade_force_in_tests = true
	main.try_pickup()
	await _wait(3)
	_trade_cost = want_cost
	_check("④ 献祭 66.6%% 上限（%d → %d）" % [_hp_before_trade, player.health.max_health],
		player.health.max_health == _hp_before_trade - _trade_cost,
		"max=%d" % player.health.max_health)
	_check("④ 回报 = **已选次数的额外选择**（3 次 ⇒ `pending_levels == 3`）",
		main.run_upgrades.pending_levels == 3, "pending=%d" % main.run_upgrades.pending_levels)
	_check("④ 进入恶魔会话（`_demon_mode` 真、`_demon_pending == 3`）",
		main._demon_mode and main._demon_pending == 3)
	_check("④ 三选一界面已弹出（测试接缝 `upgrade_force_in_tests`）",
		main.upgrade_screen != null, str(main.upgrade_screen))
	# ⚠【D-216】只断言"界面非 null"是抓不到真 bug 的：界面可能**空着**（一条候选都没排）。
	# 恶魔交易里空界面会软锁（Esc 不关 + 不能兜底 + 刷新只有 1 次）⇒ 这里数**真排出来的候选按钮**。
	# ⛔ 不能只查 `upgrade_screen.offers.size()`：那个字段是 `setup()` 赋的，即使 `_build()` 在
	#    赋值前已经跑完（= 真 bug 的形态）它也等于 3 ⇒ 断言会假绿。
	_check("④ 界面**真排出了** 3 个候选按钮（不是空界面）",
		_option_button_count(main.upgrade_screen) == 3,
		"按钮数=%d" % _option_button_count(main.upgrade_screen))

	# ── E70：刷新只有 1 次免费（不共享平时的 3 次）；E59：不能金币兜底
	var gold0 := main.run_gold
	var r1 := main.refresh_upgrade_offers()
	var r2 := main.refresh_upgrade_offers()
	_check("④ 恶魔处刷新：**第 1 次免费成功、第 2 次被拒**（E70）",
		r1 and not r2 and main.run_gold == gold0, "gold %d → %d" % [gold0, main.run_gold])
	var pending0 := main.run_upgrades.pending_levels
	main.take_upgrade_fallback()
	await _wait(1)
	_check("④ 恶魔交易**不能用金币兜底**（E59）：待选与金币都不变",
		main.run_upgrades.pending_levels == pending0 and main.run_gold == gold0)

	# ── 连选 3 次（每次选完自动弹下一次）
	for i in 3:
		# 【D-216】每次重开的界面也必须**重新排上 3 条候选**（复现"第二次交易空界面软锁"）
		if i < 2:
			await _wait(2)
			_check("④ 第 %d 次重开的界面也真排出 3 个候选按钮" % (i + 2),
				_option_button_count(main.upgrade_screen) == 3,
				"按钮数=%d" % _option_button_count(main.upgrade_screen))
		main.choose_upgrade(0)
		await _wait(2)
	_check("④ 3 次选完 ⇒ 待选清零、会话结束、界面关闭",
		main.run_upgrades.pending_levels == 0 and not main._demon_mode \
		and main.upgrade_screen == null)
	_check("④ 已获属性**不扣**（`total_chosen` = 3 笔记录 + 3 次实际选择 = 6）",
		main.run_upgrades.total_chosen() == 6, "total=%d" % main.run_upgrades.total_chosen())

	# ── E59：一局只能触发一次
	var hp1 := player.health.max_health
	var again := main.open_altar()
	await _wait(2)
	_check("④ 一局**只能交易一次**（第二次拒绝、不扣上限）",
		not again and player.health.max_health == hp1)

# ---------------------------------------------------------------- ⑤ 新局复位
func _test_new_run_restores() -> void:
	print("[D-200 ⑤ 开新局：献祭掉的生命上限加回来]")
	main._start_run()
	await _wait(4)
	_check("⑤ 开新局 ⇒ 生命上限回到交易前的基础值（%d）" % _hp_before_trade,
		player.health.max_health == _hp_before_trade,
		"max=%d" % player.health.max_health)
	_check("⑤ 开新局 ⇒ 老虎机计数 / 祭坛标记 / 恶魔会话全部归零",
		main.slot_plays() == 0 and not main._altar_used \
		and not main._demon_mode and main._demon_pending == 0)
	main.upgrade_force_in_tests = false

# ---------------------------------------------------------------- 工具
## 场上指定用途的交互物（`kind` 精确匹配）。
func _interactables(kind: int) -> Array:
	var out: Array = []
	for c in entities.get_children():
		var it := c as Interactable
		if it != null and is_instance_valid(it) and it.kind == kind:
			out.append(it)
	return out

## 【`D-216`】三选一界面里**真正排出来**的候选按钮数。
## 【`D-251`】候选改成整卡透明按钮（`Card0`/`Card1`/`Card2`）⇒ 按名字前缀认，刷新/兜底按钮不带这个前缀。
func _option_button_count(screen: Control) -> int:
	if screen == null or not is_instance_valid(screen):
		return 0
	var n := 0
	for c in screen.get_children():
		var b := c as Button
		if b != null and is_instance_valid(b) and String(b.name).begins_with("Card"):
			n += 1
	return n


## 【`D-273`】老虎机改成真机台界面：F 开屏 / 屏幕拉杆才掷 / 关屏解暂停 / 次数用完锁杆
func _test_slot_screen_ui() -> void:
	print("[D-273 老虎机界面]")
	main._start_run()
	await _wait(3)
	# 进小游戏房（房号从关卡数据里找，⛔ 别写死）
	for ri in main.current_level.room_types.size():
		if int(main.current_level.room_kind(ri)) == RoomType.Kind.MINIGAME:
			main.room_index = ri
			break
	main._build_room()
	await _wait(3)
	var machines := _interactables(RoomType.Kind.MINIGAME)
	if machines.is_empty():
		_check("① 前提：小游戏房里有老虎机", false)
		return
	main.run_gold = 200
	main.open_slot_machine()
	await _wait(3)
	var scr = main.slot_screen
	_check("① `open_slot_machine()` ⇒ 屏幕存在且树已暂停",
		scr != null and get_tree().paused, "screen=%s paused=%s" % [str(scr), str(get_tree().paused)])
	if scr == null:
		return
	# ② 拉杆按钮 → 真的走规则层（金币变化 + 次数 +1），并且结果来自 game.last_slot_result
	var before := main.run_gold
	var plays0 := main.slot_plays()
	var lever := scr.find_child("Lever", true, false) as Button
	if lever == null:
		lever = scr.find_child("LeverButton", true, false) as Button
	_check("② 屏幕里有拉杆按钮", lever != null, "lever=%s" % str(lever))
	if lever != null:
		lever.pressed.emit()
		await _wait(2)
		_check("② 拉杆 ⇒ 规则层真的掷了一把（次数 +1）",
			main.slot_plays() == plays0 + 1, "plays %d → %d" % [plays0, main.slot_plays()])
		# 【`D-322`】金币变化 = 押注 + 实付：押了就扣 bet；三个相同则加 payout（倍率见 `SLOT_MULTS`）
		var res_bet := int(main.last_slot_result.get("bet", 0))
		var res_payout := int(main.last_slot_result.get("payout", 0))
		var res_syms: Array = main.last_slot_result.get("symbols", [])
		_check("② 拉杆 ⇒ 金币变化 = 实付 − 押注（含倍率）",
			res_bet > 0 and main.run_gold == before - res_bet + res_payout,
			"before=%d bet=%d payout=%d now=%d" % [before, res_bet, res_payout, main.run_gold])
		_check("② 三个符号都落在 [0, SLOT_SYMBOL_COUNT) 且中奖当且仅当三格相同",
			res_syms.size() == 3
				and int(res_syms[0]) >= 0 and int(res_syms[0]) < GameController.SLOT_SYMBOL_COUNT
				and bool(main.last_slot_result.get("win", false)) == (int(res_syms[0]) == int(res_syms[1]) and int(res_syms[1]) == int(res_syms[2])),
			"syms=%s win=%s" % [str(res_syms), str(main.last_slot_result.get("win", false))])
	# ③ 关屏：解除暂停 + 清空引用（顺序：先解暂停再销毁，C25 教训）
	main.close_slot_machine()
	await _wait(3)
	_check("③ 关屏 ⇒ 暂停解除、slot_screen 置空",
		not get_tree().paused and main.slot_screen == null,
		"paused=%s screen=%s" % [str(get_tree().paused), str(main.slot_screen)])
	# ④ 次数用完 ⇒ 拉杆禁用（界面读的是规则层计数）
	main.run_gold = 200
	main.open_slot_machine()
	await _wait(3)
	var scr2 = main.slot_screen
	if scr2 != null:
		while main.slot_plays() < GameController.SLOT_MAX_PLAYS and main.run_gold > 0:
			if not main.play_slot_machine():
				break
		scr2._refresh()
		await _wait(2)
		var lever2 := scr2.find_child("Lever", true, false) as Button
		if lever2 == null:
			lever2 = scr2.find_child("LeverButton", true, false) as Button
		_check("④ 次数用完 ⇒ 拉杆禁用",
			lever2 != null and lever2.disabled, "plays=%d disabled=%s" % [main.slot_plays(), str(lever2.disabled if lever2 != null else null)])
		main.close_slot_machine()
		await _wait(2)
	main._start_run()
	await _wait(2)

# ------------------------------------------- ⑦ 宝箱：一间房一次（`D-296`）
## 用户 2026-10-24 实测：一局里遇到两间宝箱房，第二间的箱子打不开。
## 根因是 `chest_opened` 被当成"一局一次"的旗子（`task-78` 时代休息层只有一个奖励箱），
## 而宝箱房入了房图后一局可能走两间 ⇒ 第二间永远拒绝。现在复位点挪到 `_clear_room()`
##（换房即复位），仍保留每房只弹一次的语义。
func _test_chest_per_room() -> void:
	print("[D-296 宝箱：一间房一次]")
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _wait(3)
	main.chest_opened = true
	main._chest_node = null
	main._clear_room()
	await _wait(1)
	_check("⑦ 【`D-296`】换房后宝箱状态复位（第二间宝箱房也能开）",
		not main.chest_opened, "chest_opened=%s" % str(main.chest_opened))
	# 房内仍然是"开过一次就不再弹"：`open_chest()` 与 `try_open_chest()` 都看这个旗子
	main.chest_opened = true
	var res: Dictionary = main.try_open_chest()
	_check("⑦ 同一间房内再开一次 ⇒ 仍被拒（每房一次不变）",
		not bool(res.get("ok", false)), str(res))
	main.chest_opened = false
	main._start_run()
	await _wait(2)
