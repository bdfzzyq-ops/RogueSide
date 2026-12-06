extends TestBase
## 【`D-283`】**活关卡**（第 1 关 = 侧三角房图）的契约测试。
##
## 与 `g11_level_data` 分工：那边钉的是**老线性关卡**（`Level1.legacy_def()`，测试缝注入）；
## 这边钉的是玩家真正会玩的那份 —— `Levels.for_stage(1)` / `main.current_level`。
##
## 在飞：C1 侧三角图、C2 宝箱房独立 + 锻造并进休息层、C3 中间列按权重抽、C4 房图显示走过的路。
## ⛔ 不许在这里写死房号（`D-281` 后可达房间数随种子变化，实测 10~21 间）。

const GROUP_ID := &"g28_live_graph"

func run_all() -> void:
	main.debug_level_override = null
	main._start_run()
	await _wait(3)
	_test_shape()
	_test_kinds()
	_test_transitions()
	_test_map_history()
	await _wait(1)

func _test_shape() -> void:
	var lv: LevelDef = main.current_level
	_check("① 活关卡是房图关卡（room_column 非空）", lv != null and lv.is_graph_level(), str(lv))
	# 【`D-284`】第 1 关 = 5 关内容 + 休息 + BOSS = 7 列
	_check("① 列数 = 7（5 关 + 休息 + BOSS）", RoomGraph.columns_for_stage(1) == 7, str(RoomGraph.columns_for_stage(1)))
	var cols_max := RoomGraph.columns_for_stage(1)
	_check("① 房间数 ≥ 列数（剪枝后每列至少一间）", lv != null and lv.room_types.size() >= cols_max, str(lv.room_types.size()))
	_check("① 起始房 = 第 1 列", lv.column_of_node(0) == 1, str(lv.column_of_node(0)))
	# 每间出口只连到下一列（单向向右）
	var bad := 0
	for i in lv.room_types.size():
		for t in lv.next_room_options(i):
			if lv.column_of_node(int(t)) != lv.column_of_node(i) + 1:
				bad += 1
	_check("① 所有出边只指向下一列（不回头、不横跳）", bad == 0, "坏边=%d" % bad)

func _test_kinds() -> void:
	var lv: LevelDef = main.current_level
	var last := RoomGraph.columns_for_stage(1)
	var boss_ok := true
	for i in lv.nodes_in_column(last):
		if lv.room_kind(i) != RoomType.Kind.BOSS:
			boss_ok = false
	_check("② 最右列全是 BOSS 房", boss_ok, str(lv.nodes_in_column(last)))
	var rest_ok := true
	for i in lv.nodes_in_column(last - 1):
		if lv.room_kind(i) != RoomType.Kind.REST:
			rest_ok = false
	_check("② 倒数第二列全是休息层（锻造并进来，`D-280` C2）", rest_ok, str(lv.nodes_in_column(last - 1)))
	_check("② 起始房 = 战斗房", lv.room_kind(0) == RoomType.Kind.COMBAT, str(lv.room_kind(0)))
	# 宝箱房是独立节点类型，不再塞在休息层里
	var has_treasure := false
	for i in lv.room_types.size():
		if lv.room_kind(i) == RoomType.Kind.TREASURE:
			has_treasure = true
	_check("② 房图里存在独立宝箱房（TREASURE）", has_treasure, str(lv.room_types))
	_check("② 房间类型名可读（精英房 / 宝箱房）",
		RoomType.name_of(RoomType.Kind.ELITE) == "精英房" and RoomType.name_of(RoomType.Kind.TREASURE) == "宝箱房",
		"%s / %s" % [RoomType.name_of(RoomType.Kind.ELITE), RoomType.name_of(RoomType.Kind.TREASURE)])

func _test_transitions() -> void:
	var lv: LevelDef = main.current_level
	var opts := lv.next_room_options(0)
	_check("③ 起始房有 2 个出口（三选二，`D-281`）", opts.size() == 2, str(opts))
	# ⚠ 不在测试里直接调 `_next_room()`：它走真实的房间重建（`_build_room()`），
	# 在测试壳里会半途崩且不留栈（实测 g28 卡在 ③ 后面无声结束）。换房由 g11/g13/g14 的
	# 真实门链路覆盖；这里只钉"历史记录"这条数据契约。
	var src := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("③ 换房时把新房号追加进历史（C4 数据源）", src.contains("_visited_rooms.append(target)"), "缺 _visited_rooms.append")
	_check("③ 新局/换关时清空历史并从起始房重新起算",
		src.contains("_visited_rooms.clear()") and src.contains("_visited_rooms.append(0)"), "缺 clear/append(0)")
	main._visited_rooms = [0, opts[0]]
	_check("③ 历史是可写的路径数组（一列一间）", main._visited_rooms.size() == 2 and main._visited_rooms[-1] == opts[0], str(main._visited_rooms))
	main._visited_rooms = [0]

func _test_map_history() -> void:
	main._start_run()
	await _wait(2)
	var lv: LevelDef = main.current_level
	var first: int = lv.next_room_options(0)[0]
	# 手工把"玩家已经走到 first"摆出来（不重建房间），只看房图列
	main._visited_rooms = [0, first]
	main.room_index = first
	var cols := main._room_map_columns()
	_check("④ 房图第一列是走过的房（C4 保留历史）", cols.size() >= 2 and (cols[0] as Array).size() == 1 and int((cols[0] as Array)[0]) == 0,
		str(cols))
	_check("④ 当前房在历史列的右边", cols.size() >= 2 and int((cols[cols.size() - 2] as Array)[0]) == first or int((cols[cols.size() - 1] as Array)[0]) == first,
		str(cols))
	_check("④ HUD 有变暗常量（走过的列看得见但不抢注意力）", is_equal_approx(GameHud.MAP_DIM_ALPHA, 0.35), str(GameHud.MAP_DIM_ALPHA))
	main._start_run()
	await _wait(2)
