extends TestBase

## ============================================================================
## g27_room_graph — 【`D-280`】侧三角房间图生成（`Design/03` E51）
## ============================================================================
##
## 用户 2026-10-24 裁决（C1/C2/C3）：
##   C1 按 design 来（侧三角、单向、列数 = 选择次数）
##   C2 锻造并入休息房，另加"宝箱房"独立节点
##   C3 中间列按 design 权重抽（战斗 45 / 精英 15 / 奖励 15 / 小游戏 10 / 恶魔 5）
##
## 单独跑：
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g27_room_graph

const GROUP_ID := &"g27_room_graph"

func run_all() -> void:
	_test_shape()
	_test_forward_only()
	_test_forks()
	_test_reachability()
	_test_kinds()
	await _wait(1)

func _gen(columns: int, seed_value: int) -> RoomGraph:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return RoomGraph.generate(columns, rng)

func _test_shape() -> void:
	print("[D-280 ① 形状：列数 = 4 + 大关序号，三角形填满后再删不可达]")
	# 【`D-284`】列数 = 内容关数(4+stage) + 休息 + BOSS
	_check("① 第 1 关 = 7 列（5 关 + 休息 + BOSS）", RoomGraph.columns_for_stage(1) == 7, str(RoomGraph.columns_for_stage(1)))
	_check("① 第 5 关 = 11 列（9 关 + 休息 + BOSS）", RoomGraph.columns_for_stage(5) == 11, str(RoomGraph.columns_for_stage(5)))
	_check("① 列数被夹住（0 关 / 99 关都不越界）",
		RoomGraph.columns_for_stage(0) == 7 and RoomGraph.columns_for_stage(99) == 11,
		"%d / %d" % [RoomGraph.columns_for_stage(0), RoomGraph.columns_for_stage(99)])
	var g7 := _gen(7, 20261024)
	_check("① 一局 7 间 = 5 关 + 休息 + BOSS（`content_rooms_per_run` = 5）",
		g7.rooms_per_run() == 7 and g7.content_rooms_per_run() == 5,
		"%d / %d" % [g7.rooms_per_run(), g7.content_rooms_per_run()])
	_check("① 7 列时每列都有房间（剪枝不许把整列删空）", _all_filled(g7),
		str(g7.size()))

	var g := _gen(5, 20261024)
	_check("① 填满格位 = 1+3+5+7+9 = 25", g.filled_count() == 25, str(g.filled_count()))
	# 【`D-281`】每间从 上/前/下 三种方向里随机去掉一种 ⇒ 不再是 ±1 的奇偶图，
	# 可达房间数随种子变化（60 个种子实测 10..21 间），所以只钉"格位 25、一局 5 间"和单调下限。
	var per_col: Array[int] = []
	for k in range(1, 6):
		per_col.append(g.nodes_in_column(k).size())
	_check("① 剪枝后每列都有房间，且总数在 5..25 之间（实测 10~21）",
		g.size() >= 5 and g.size() <= 25 and per_col[0] == 1 and per_col[4] >= 1,
		"%s / %d" % [str(per_col), g.size()])
	_check("① 一局打 5 个房间（= 列数）", g.rooms_per_run() == 5, str(g.rooms_per_run()))
	_check("① 起点 = 列 1 中心行、列 1 只有一个房间",
		g.column_of[g.start_node] == 1 and g.row_of[g.start_node] == g.center_row
			and g.nodes_in_column(1).size() == 1,
		"node=%d col=%d row=%d" % [g.start_node, g.column_of[g.start_node], g.row_of[g.start_node]])

func _test_forward_only() -> void:
	print("[D-280 ② 单向：所有边只指向下一列，没有回头/横走]")
	var g := _gen(5, 777)
	var bad_back := 0
	var bad_step := 0
	for i in g.size():
		for t in g.targets_of(i):
			if g.column_of[t] != g.column_of[i] + 1:
				bad_step += 1
			if g.column_of[t] <= g.column_of[i]:
				bad_back += 1
	_check("② 每条边都指向**下一列**（列号 +1）", bad_step == 0, "坏边=%d" % bad_step)
	_check("② 没有回头边 / 横走边", bad_back == 0, "坏边=%d" % bad_back)
	_check("② 最右列没有出边（= BOSS 房，走到就结算）",
		_all_empty(g, g.nodes_in_column(5)), "")

## 每列是否都还有房间
func _all_filled(g: RoomGraph) -> bool:
	for k in range(1, g.column_count + 1):
		if g.nodes_in_column(k).is_empty():
			return false
	return true

func _all_empty(g: RoomGraph, nodes: Array[int]) -> bool:
	for n in nodes:
		if not g.targets_of(n).is_empty():
			return false
	return true

func _test_forks() -> void:
	print("[D-280 ③ 叉路：除最右列外，每个房间恰好两个不同目标]")
	var g := _gen(5, 4242)
	var bad := 0
	var one_fork := 0
	for i in g.size():
		if g.column_of[i] >= 5:
			continue
		var ts := g.targets_of(i)
		if ts.size() != 2:
			if ts.size() == 1:
				one_fork += 1
			bad += 1
		elif ts[0] == ts[1]:
			bad += 1
	_check("③ 中间房间都是 2 个互不相同的叉路", bad == 0, "坏=%d（其中单叉=%d）" % [bad, one_fork])
	# 【`D-281`】三种方向（上=楼梯 / 前=门 / 下=隧道）里只生成两种 ⇒
	# 两个出口的方向必须互不相同、按 上<前<下 升序排，且真的对应行号 -1 / 0 / +1。
	var dir_bad := 0
	var order_bad := 0
	var row_bad := 0
	for i in g.size():
		if g.column_of[i] >= 5:
			continue
		var dirs := g.edge_kinds_of(i)
		if dirs.size() != 2 or dirs[0] == dirs[1]:
			dir_bad += 1
			continue
		if dirs[0] > dirs[1]:
			order_bad += 1
		for idx in 2:
			var t: int = g.links[i][idx]
			var want: int = g.row_of[i] + RoomGraph.EDGE_ROW_DELTA[dirs[idx]]
			if g.row_of[t] != want:
				row_bad += 1
				break
	_check("③ 每间恰好 2 个出口，方向互不相同（三选二）", dir_bad == 0, "坏=%d" % dir_bad)
	_check("③ 出口按 上→前→下 升序排（门位与地图顺序稳定）", order_bad == 0, "坏=%d" % order_bad)
	_check("③ 出口方向与行号对得上（上=行−1 / 前=同行 / 下=行+1）", row_bad == 0, "坏=%d" % row_bad)

func _test_reachability() -> void:
	print("[D-280 ④ 可达性：每个留下的房间都能从起点走到、也都能走到 BOSS]")
	var g := _gen(5, 999)
	var fwd := {g.start_node: true}
	var q: Array[int] = [g.start_node]
	while not q.is_empty():
		var cur: int = q.pop_back()
		for t in g.targets_of(cur):
			if not fwd.has(t):
				fwd[t] = true
				q.append(int(t))
	var bosses := g.boss_nodes()
	var bwd := {}
	var back: Array[int] = []
	for b in bosses:
		bwd[b] = true
		back.append(b)
	while not back.is_empty():
		var cur: int = back.pop_back()
		for i in g.size():
			if bwd.has(i):
				continue
			if g.targets_of(i).has(cur):
				bwd[i] = true
				back.append(i)
	_check("④ 所有房间都从起点可达", fwd.size() == g.size(), "%d/%d" % [fwd.size(), g.size()])
	_check("④ 所有房间都能走到 BOSS 列", bwd.size() == g.size(), "%d/%d" % [bwd.size(), g.size()])
	_check("④ BOSS 列 = 最右列全部房间", g.boss_nodes().size() == g.nodes_in_column(5).size() and g.boss_nodes().size() >= 1, "列=%d" % g.nodes_in_column(5).size())
	_check("④ 休息列 = 倒数第二列全部房间", g.rest_nodes().size() == g.nodes_in_column(4).size() and g.rest_nodes().size() >= 1, "列=%d" % g.nodes_in_column(4).size())

func _test_kinds() -> void:
	print("[D-280 ⑤ 类型：BOSS 列 / 休息列 / 起手战斗 / 中间列按权重抽 + 宝箱保底]")
	var g := _gen(5, 31415)
	var boss_ok := true
	var rest_ok := true
	for i in g.size():
		if g.column_of[i] == 5 and g.kind_of(i) != RoomType.Kind.BOSS:
			boss_ok = false
		if g.column_of[i] == 4 and g.kind_of(i) != RoomType.Kind.REST:
			rest_ok = false
	_check("⑤ 最右列全是 BOSS 房", boss_ok, "")
	_check("⑤ 倒数第二列全是休息房（锻造并入休息层）", rest_ok, "")
	_check("⑤ 起手房是战斗房（第一列不该是休息/宝箱）",
		g.kind_of(g.start_node) == RoomType.Kind.COMBAT, RoomType.name_of(g.kind_of(g.start_node)))
	# 中间列（2、3）至少各一个宝箱房
	var t2 := false
	var t3 := false
	for i in g.size():
		if g.kind_of(i) == RoomType.Kind.TREASURE:
			if g.column_of[i] == 2:
				t2 = true
			if g.column_of[i] == 3:
				t3 = true
	# 【`D-307`】保底改成"整关至少 1 个"（原来按列保底 ⇒ 一局能撞见 3~4 个非战斗房）
	var tr_total := 0
	var nc_total := 0
	for i in g.size():
		var k: int = g.kind_of(i)
		if k == RoomType.Kind.TREASURE:
			tr_total += 1
		if k == RoomType.Kind.TREASURE or k == RoomType.Kind.MINIGAME or k == RoomType.Kind.EVENT:
			nc_total += 1
	_check("⑤ 整关至少一个宝箱房（宝箱保底）", tr_total >= 1, "tr=%d" % tr_total)
	_check("⑤ 非战斗房整关最多 2 间（用户：一局撞三次太密）", nc_total <= 2, "nc=%d" % nc_total)
	# 恶魔房不允许出现在第 2 列（设计 E43「只出现在精英房之后」）
	var demon_col2 := 0
	for i in g.size():
		if g.kind_of(i) == RoomType.Kind.EVENT and g.column_of[i] < 3:
			demon_col2 += 1
	_check("⑤ 恶魔房不出现在第 2 列（精英之后才有）", demon_col2 == 0, str(demon_col2))
	# 多次生成：类型只可能来自 6 种，且不会出现旧的线性布局
	var allowed := [RoomType.Kind.COMBAT, RoomType.Kind.ELITE, RoomType.Kind.TREASURE,
		RoomType.Kind.MINIGAME, RoomType.Kind.REST, RoomType.Kind.BOSS, RoomType.Kind.EVENT]
	var bad_kind := 0
	for s in 20:
		var gg := _gen(5, 1000 + s)
		for i in gg.size():
			if not allowed.has(gg.kind_of(i)):
				bad_kind += 1
	_check("⑤ 20 张图里没有非法类型", bad_kind == 0, str(bad_kind))
	# BOSS 三档（E63/E64）
	_check("⑤ BOSS 三档按行号分（上/中/下）",
		RoomGraph.boss_tier_of(1) == "top" and RoomGraph.boss_tier_of(RoomGraph.CENTER_ROW) == "middle"
			and RoomGraph.boss_tier_of(9) == "bottom",
		"%s / %s / %s" % [RoomGraph.boss_tier_of(1), RoomGraph.boss_tier_of(RoomGraph.CENTER_ROW),
			RoomGraph.boss_tier_of(9)])
