class_name RoomGraph
extends RefCounted

## ============================================================================
## 【`D-280`】关卡房间图生成：侧三角、单向、每列一个房间（`Design/03` E51）
## ============================================================================
##
## 【为什么要有这个文件】`D-279` 记录过 C1 冲突：设计 E51 要求"侧过来的三角形、
## 列数 = 选择次数、单向只能向右"，而旧关卡是手写的 11 间线性 DAG（只有一个分支点）。
## 本文件把 E51 的**生成流程**落成纯函数（⛔ 不碰 `game.gd`、不碰场景）：
##
##   ① 按三角形填满格位：列 k 有 2k−1 个房间（居中，第 5 行是中心线）
##   ② 每个房间 2 个叉路口 ⇒ 列 k+1 的 **上一行 / 下一行**（"一个偏上、一个偏下"）
##   ③ 从起点（列 1 中心）做可达性分析
##   ④ 删掉不可达房间 + 删掉"走到它就走不到 BOSS"的房间，然后**重新编号**
##   ⑤ 剩余房间分配类型：列 n = BOSS、列 n−1 = 休息、列 1 = 战斗，中间列按权重抽
##
## 【为什么可达性会删掉一半房间】对称 ±1 叉路有**奇偶性**：列 k 只能到达与 k 同奇的
## 那些行。设计里 `④ 删掉不可达房间` 就是为此写的 ⇒ 第 1 关最终 **15 间**（不是 25）。
## 25 是"填满的格位数"，15 是"能走到的房间数"，两个数都要保留（`filled_count()` / `size()`）。
##
## 【一局只打 n 个房间】列数 = 选择次数 ⇒ 第 1 关 5 列 = 打 5 个房间（`rooms_per_run()`）。
##
## ⛔ 【不许在这里读存档 / 全局状态】纯函数式：给列数 + rng ⇒ 图。测试要能直接喂种子。

## 权重（`Design/03` E82 的口径；锻造房按用户 `D-280` 并入休息层 ⇒ 那一档移出，其余按比例归一）
const WEIGHT_COMBAT: int = 60   # 【`D-307`】用户 2026-10-24：一局遇到 3 次非战斗房太密 ⇒ 战斗 45→60

const WEIGHT_ELITE: int = 15
const WEIGHT_TREASURE: int = 12
const WEIGHT_MINIGAME: int = 8
const WEIGHT_DEMON: int = 5
const WEIGHT_TOTAL: int = WEIGHT_COMBAT + WEIGHT_ELITE + WEIGHT_TREASURE + WEIGHT_MINIGAME + WEIGHT_DEMON

## 中心线所在的行号（旧版固定 5；`D-284` 后按列数动态取 `center_row`，这个常量只作默认值）
const CENTER_ROW: int = 5

## 【`D-284`】列数上限：content rooms(4+stage, stage≤5) + 休息 + BOSS = 11
const MAX_COLUMNS: int = 11

var column_count: int = 5
## 【`D-284`】本图的中心行 = 列数（列 1 落在中心行、两侧对称展开）；行号范围 1..2*column_count-1
var center_row: int = CENTER_ROW
## `column_of[i]` = 节点 i 的列（1..column_count）
var column_of: Array[int] = []
## `row_of[i]` = 节点 i 的格位行（1..9）
var row_of: Array[int] = []
## `links[i]` = 节点 i 的两个出口（列 k+1 的两个节点；最右列为空）
var links: Array = []
## 【`D-281`】`edge_kinds[i]` 与 `links[i]` 一一对应：0 = 向上（楼梯）/ 1 = 向前（门）/ 2 = 向下（隧道）。
## ⚠ 每间只生成**三种方向里的两种**（用户 2026-10-24 口径），第三种不生成 ⇒ 那一路在图上也不显示。
var edge_kinds: Array = []
## `kinds[i]` = `RoomType.Kind`
var kinds: Array[int] = []
var start_node: int = 0

## 【`D-281`】出口方向编号：向上（楼梯）/ 向前（门）/ 向下（隧道）
const EDGE_UP: int = 0
const EDGE_FORWARD: int = 1
const EDGE_DOWN: int = 2
## 三种方向的行偏移（格位行）
const EDGE_ROW_DELTA: Array[int] = [-1, 0, 1]

## 填满时的格位数（列 k 有 2k−1 个 ⇒ 1+3+5+…）
var _filled_count: int = 0

## 生成一张图。`column_count` 会被夹到 1..MAX_COLUMNS。
## 【`D-284`】剪枝可能把某一列整个剪空（随机 2/3 出口的副作用）⇒ 重掷直到每列都有房间。
static func generate(columns: int, rng: RandomNumberGenerator) -> RoomGraph:
	var g := RoomGraph.new()
	g.column_count = clampi(columns, 1, MAX_COLUMNS)
	var r: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	for attempt in 64:
		g._build_cells()
		g._build_links(r)
		g._prune()
		if g._all_columns_filled():
			break
	g._assign_kinds(r)
	return g

## 第 `stage` 大关的列数：
## 【`D-284`】用户 2026-10-24「第一大关改成不包括休息层和boss关前边有五关」
## ⇒ 一局 = 内容关(休息/BOSS 之前) + 1 休息 + 1 BOSS。
## 内容关数沿用 `Design/19` 的 `n = 4 + 大关序号`（第 1 关 5 关、第 5 关 9 关），
## 所以列数 = 内容关数 + 2：第 1 关 7 列、第 5 关 11 列。
static func columns_for_stage(stage: int) -> int:
	return clampi(6 + maxi(1, stage), 1, MAX_COLUMNS)

## 一局要走几个房间 = 列数（含休息层与 BOSS）
func rooms_per_run() -> int:
	return column_count

## 【`D-284`】一局要打几个"内容关"（休息层与 BOSS 之前的那几关）
func content_rooms_per_run() -> int:
	return maxi(0, column_count - 2)

## 剪枝后每列是否都还有房间（列空 ⇒ 那种子作废，重掷）
func _all_columns_filled() -> bool:
	for k in range(1, column_count + 1):
		if nodes_in_column(k).is_empty():
			return false
	return true

func size() -> int:
	return column_of.size()

func filled_count() -> int:
	return _filled_count

func kind_of(node: int) -> int:
	if node < 0 or node >= kinds.size():
		return RoomType.Kind.COMBAT
	return kinds[node]

func targets_of(node: int) -> Array[int]:
	var out: Array[int] = []
	if node < 0 or node >= links.size():
		return out
	for t in links[node]:
		out.append(int(t))
	return out

## 某一列的所有节点（升序；越界返回空）
func nodes_in_column(column: int) -> Array[int]:
	var out: Array[int] = []
	for i in column_of.size():
		if column_of[i] == column:
			out.append(i)
	return out

## BOSS 节点（最右列）。设计 E63 的"上/中/下三档"按行号再分（见 `boss_tier_of()`）
func boss_nodes() -> Array[int]:
	return nodes_in_column(column_count)

## 休息节点（倒数第二列，全列都是休息房）
func rest_nodes() -> Array[int]:
	if column_count < 2:
		return []
	return nodes_in_column(column_count - 1)

## BOSS 三档（`Design/03` E63/E64）：行号小于中心 = 上（偏装备）、等于 = 中（最差）、大于 = 下（偏武器）
## 【`D-284`】中心行不再固定 5 ⇒ 第二个参数给中心行（默认旧口径 5，老测试不用改）。
static func boss_tier_of(row: int, center: int = CENTER_ROW) -> String:
	if row < center:
		return "top"
	if row > center:
		return "bottom"
	return "middle"

## 某个 BOSS 节点的档位（按本图的中心行算）
func boss_tier_at(node: int) -> String:
	if node < 0 or node >= row_of.size():
		return "middle"
	return boss_tier_of(row_of[node], center_row)

## 供 `LevelDef` 直接吃：类型数组
func kinds_array() -> Array[int]:
	return kinds.duplicate()

## 出口方向（与 `links` 一一对应；测试/HUD 用）
func edge_kinds_of(node: int) -> Array[int]:
	if node < 0 or node >= links.size():
		return []
	var out: Array[int] = []
	for k in edge_kinds[node]:
		out.append(int(k))
	return out

## 供 `LevelDef` 直接吃：边表（`-1` = 终点，与旧格式兼容）
func links_array() -> Array:
	var out: Array = []
	for i in links.size():
		var row: Array = []
		for t in links[i]:
			row.append(int(t))
		if row.is_empty():
			row.append(-1)
		out.append(row)
	return out

# ---------------------------------------------------------------- ①② 填格位 + 叉路

func _build_cells() -> void:
	# 【`D-284`】中心行 = 列数 ⇒ 列 1 在中心行，列 k 的行范围 center±(k−1) 恒在 1..2*column_count-1
	center_row = column_count
	column_of.clear()
	row_of.clear()
	# 列 k 的格位行 = 中心 ± (k−1)
	for k in range(1, column_count + 1):
		var half := k - 1
		for d in range(-half, half + 1):
			column_of.append(k)
			row_of.append(center_row + d)
	_filled_count = column_of.size()
	start_node = 0

## 列 k 的格位行范围（含两端）
func _row_band(column: int) -> Vector2i:
	var half := column - 1
	return Vector2i(center_row - half, center_row + half)

func _node_at(column: int, row: int) -> int:
	for i in column_of.size():
		if column_of[i] == column and row_of[i] == row:
			return i
	return -1

func _build_links(rng: RandomNumberGenerator) -> void:
	links.clear()
	edge_kinds.clear()
	links.resize(column_of.size())
	edge_kinds.resize(column_of.size())
	for i in column_of.size():
		links[i] = []
		edge_kinds[i] = []
	for i in column_of.size():
		var k: int = column_of[i]
		if k >= column_count:
			continue
		# 【`D-281`】三种方向（上/前/下）里**随机去掉一种**，剩下两种按 上→前→下 升序排，
		# 这样门位与地图顺序稳定（⛔ 不要按随机顺序排，门左右会每局乱跳）。
		var drop: int = rng.randi_range(0, 2)
		var out: Array[int] = []
		var kinds_out: Array[int] = []
		var base_row: int = row_of[i]
		var band := _row_band(k + 1)
		for dir in 3:
			if dir == drop:
				continue
			var rr := clampi(base_row + EDGE_ROW_DELTA[dir], band.x, band.y)
			var t := _node_at(k + 1, rr)
			if t < 0:
				continue
			out.append(t)
			kinds_out.append(dir)
		# 兜底：万一夹取后重复（列 1 只有 1 格时不会发生，但别留空）
		if out.size() < 2:
			for dir in 3:
				if kinds_out.has(dir):
					continue
				var rr2 := clampi(base_row + EDGE_ROW_DELTA[dir], band.x, band.y)
				var t2 := _node_at(k + 1, rr2)
				if t2 >= 0 and not out.has(t2):
					out.append(t2)
					kinds_out.append(dir)
					if out.size() >= 2:
						break
		links[i] = out
		edge_kinds[i] = kinds_out

# ---------------------------------------------------------------- ③④ 可达性 + 删除

func _prune() -> void:
	var n := column_of.size()
	if n == 0:
		return
	# 前向可达（从起点）
	var fwd := {}
	var queue: Array[int] = [start_node]
	fwd[start_node] = true
	while not queue.is_empty():
		var cur: int = queue.pop_back()
		for t in links[cur]:
			if not fwd.has(t):
				fwd[t] = true
				queue.append(int(t))
	# 反向可达（能走到最右列）
	var bwd := {}
	var back: Array[int] = []
	for i in n:
		if column_of[i] == column_count:
			bwd[i] = true
			back.append(i)
	while not back.is_empty():
		var cur: int = back.pop_back()
		for i in n:
			if bwd.has(i):
				continue
			if links[i].has(cur):
				bwd[i] = true
				back.append(i)
	# 保留 + 重新编号
	var keep: Array[int] = []
	var remap := {}
	for i in n:
		if fwd.has(i) and bwd.has(i):
			remap[i] = keep.size()
			keep.append(i)
	var new_col: Array[int] = []
	var new_row: Array[int] = []
	var new_links: Array = []
	var new_kinds: Array = []
	for old in keep:
		new_col.append(column_of[old])
		new_row.append(row_of[old])
		var row_out: Array[int] = []
		var kinds_out: Array[int] = []
		# 【`D-281`】出口方向必须**跟着边一起**剪枝/重编号，否则方向会和新的目标对不上
		# （第一版漏了这一步 ⇒ g27 "方向与行号对得上" 一跑就 6 处坏）。
		for idx in links[old].size():
			var t: int = links[old][idx]
			if remap.has(t):
				row_out.append(int(remap[t]))
				if idx < edge_kinds[old].size():
					kinds_out.append(int(edge_kinds[old][idx]))
		new_links.append(row_out)
		new_kinds.append(kinds_out)
	column_of = new_col
	row_of = new_row
	links = new_links
	edge_kinds = new_kinds
	start_node = int(remap.get(start_node, 0))

# ---------------------------------------------------------------- ⑤ 分配类型

func _assign_kinds(r: RandomNumberGenerator) -> void:
	kinds.clear()
	for i in column_of.size():
		kinds.append(RoomType.Kind.COMBAT)
	# 列 n = BOSS；列 n−1 = 休息；列 1 = 战斗（起手房不该是休息/宝箱，先打一场）
	for i in column_of.size():
		var k: int = column_of[i]
		if k == column_count:
			kinds[i] = RoomType.Kind.BOSS
		elif k == column_count - 1 and column_count >= 2:
			kinds[i] = RoomType.Kind.REST
		elif k == 1:
			kinds[i] = RoomType.Kind.COMBAT
	# 中间列按权重抽
	for k in range(2, column_count - 1):
		for i in nodes_in_column(k):
			kinds[i] = _roll_kind(r, k)
	# 【`D-307`】整关至少 1 个宝箱房（原来按列保底，一局能撞见 3~4 个）
	if not _has_kind(RoomType.Kind.TREASURE):
		var tpool: Array[int] = []
		for k in range(2, column_count - 1):
			tpool.append_array(nodes_in_column(k))
		if not tpool.is_empty():
			kinds[tpool[r.randi_range(0, tpool.size() - 1)]] = RoomType.Kind.TREASURE
	_cap_non_combat(r)

## 【`D-307`】整关的非战斗房（宝箱 / 小游戏 / 恶魔）最多 `MAX_NON_COMBAT` 间：
## 一局只走 5~9 间，玩家抱怨"一连遇到三次非战斗房"。超出的退回战斗房（多的那几间随机挑）。
const MAX_NON_COMBAT: int = 2

func _has_kind(kind: int) -> bool:
	return kinds.has(kind)

func _cap_non_combat(r: RandomNumberGenerator) -> void:
	var spare: Array[int] = []
	for i in kinds.size():
		var k := kinds[i]
		if k == RoomType.Kind.TREASURE or k == RoomType.Kind.MINIGAME or k == RoomType.Kind.EVENT:
			spare.append(i)
	while spare.size() > MAX_NON_COMBAT:
		var pick := r.randi_range(0, spare.size() - 1)
		kinds[spare[pick]] = RoomType.Kind.COMBAT
		spare.remove_at(pick)

func _roll_kind(r: RandomNumberGenerator, column: int) -> int:
	var roll := r.randi_range(1, WEIGHT_TOTAL)
	if roll <= WEIGHT_COMBAT:
		return RoomType.Kind.COMBAT
	roll -= WEIGHT_COMBAT
	if roll <= WEIGHT_ELITE:
		return RoomType.Kind.ELITE
	roll -= WEIGHT_ELITE
	if roll <= WEIGHT_TREASURE:
		return RoomType.Kind.TREASURE
	roll -= WEIGHT_TREASURE
	if roll <= WEIGHT_MINIGAME:
		return RoomType.Kind.MINIGAME
	# 恶魔房：设计 E43「只出现在精英房之后」⇒ 第 2 列还没有"之后"可言，退回战斗房
	if column < 3:
		return RoomType.Kind.COMBAT
	if _column_has(column - 1, RoomType.Kind.ELITE):
		return RoomType.Kind.EVENT
	return RoomType.Kind.COMBAT

func _column_has(column: int, kind: int) -> bool:
	for i in column_of.size():
		if column_of[i] == column and kinds[i] == kind:
			return true
	return false
