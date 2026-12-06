import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(s, old, new, n=1):
    assert s.count(old) == n, (old[:60], s.count(old))
    return s.replace(old, new)

# ---------------- room_graph.gd
p, s, c = rd('scripts/data/room_graph.gd')
s = sub(s, '## 中心线所在的行号（1..9 的 5）\nconst CENTER_ROW: int = 5\n',
        '## 中心线所在的行号（旧版固定 5；`D-284` 后按列数动态取 `center_row`，这个常量只作默认值）\nconst CENTER_ROW: int = 5\n\n'
        '## 【`D-284`】列数上限：content rooms(4+stage, stage≤5) + 休息 + BOSS = 11\nconst MAX_COLUMNS: int = 11\n')
s = sub(s, 'var column_count: int = 5\n',
        'var column_count: int = 5\n'
        '## 【`D-284`】本图的中心行 = 列数（列 1 落在中心行、两侧对称展开）；行号范围 1..2*column_count-1\n'
        'var center_row: int = CENTER_ROW\n')
s = sub(s, '''## 生成一张图。`column_count` 会被夹到 1..9。
static func generate(columns: int, rng: RandomNumberGenerator) -> RoomGraph:
	var g := RoomGraph.new()
	g.column_count = clampi(columns, 1, 9)
	var r: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	g._build_cells()
	g._build_links(r)
	g._prune()
	g._assign_kinds(r)
	return g

## 第 `stage` 大关的列数：`n = 4 + 大关序号`（`Design/19`；第 1 关 5 列、第 5 关 9 列）
static func columns_for_stage(stage: int) -> int:
	return clampi(4 + maxi(1, stage), 1, 9)''',
'''## 生成一张图。`column_count` 会被夹到 1..MAX_COLUMNS。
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
	return clampi(6 + maxi(1, stage), 1, MAX_COLUMNS)''')
s = sub(s, '''## 一局要打几个房间 = 列数
func rooms_per_run() -> int:
	return column_count''',
'''## 一局要走几个房间 = 列数（含休息层与 BOSS）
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
	return true''')
s = sub(s, '''## BOSS 三档（`Design/03` E63/E64）：行号小于中心 = 上（偏装备）、等于 = 中（最差）、大于 = 下（偏武器）
static func boss_tier_of(row: int) -> String:
	if row < CENTER_ROW:
		return "top"
	if row > CENTER_ROW:
		return "bottom"
	return "middle"''',
'''## BOSS 三档（`Design/03` E63/E64）：行号小于中心 = 上（偏装备）、等于 = 中（最差）、大于 = 下（偏武器）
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
	return boss_tier_of(row_of[node], center_row)''')
s = sub(s, '''		row_of.append(CENTER_ROW + d)''',
        '''		row_of.append(center_row + d)''')
s = sub(s, '''	return Vector2i(CENTER_ROW - (column_count_half_placeholder), 0)''',
        '''	return Vector2i(center_row - (column - 1), center_row + (column - 1))''') if False else s
s = sub(s, '''	return Vector2i(CENTER_ROW - half, CENTER_ROW + half)''',
        '''	return Vector2i(center_row - half, center_row + half)''')
# _build_cells 里先定中心行
s = sub(s, '''func _build_cells() -> void:
	column_of.clear()''',
'''func _build_cells() -> void:
	# 【`D-284`】中心行 = 列数 ⇒ 列 1 在中心行，列 k 的行范围 center±(k−1) 恒在 1..2*column_count-1
	center_row = column_count
	column_of.clear()''')
wr(p, s, c)
print('room_graph patched')

# ---------------- g27
p, s, c = rd('tests/groups/g27_room_graph.gd')
s = sub(s, '''	_check("① 第 1 关 = 5 列", RoomGraph.columns_for_stage(1) == 5, str(RoomGraph.columns_for_stage(1)))
	_check("① 第 5 关 = 9 列", RoomGraph.columns_for_stage(5) == 9, str(RoomGraph.columns_for_stage(5)))
	_check("① 列数被夹住（0 关 / 99 关都不越界）",
		RoomGraph.columns_for_stage(0) == 5 and RoomGraph.columns_for_stage(99) == 9,
		"%d / %d" % [RoomGraph.columns_for_stage(0), RoomGraph.columns_for_stage(99)])''',
'''	# 【`D-284`】列数 = 内容关数(4+stage) + 休息 + BOSS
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
		str(g7.size()))''')
s = sub(s, '''func _all_empty(g: RoomGraph, nodes: Array[int]) -> bool:''',
'''## 每列是否都还有房间
func _all_filled(g: RoomGraph) -> bool:
	for k in range(1, g.column_count + 1):
		if g.nodes_in_column(k).is_empty():
			return false
	return true

func _all_empty(g: RoomGraph, nodes: Array[int]) -> bool:''')
s = sub(s, '''		g.column_of[g.start_node] == 1 and g.row_of[g.start_node] == RoomGraph.CENTER_ROW''',
        '''		g.column_of[g.start_node] == 1 and g.row_of[g.start_node] == g.center_row''')
wr(p, s, c)
print('g27 patched')

# ---------------- g28
p, s, c = rd('tests/groups/g28_live_graph.gd')
s = sub(s, '''	_check("① 列数 = 5（第 1 关 `columns_for_stage(1)`）", RoomGraph.columns_for_stage(1) == 5, str(RoomGraph.columns_for_stage(1)))
	_check("① 房间数 ≥ 5（剪枝后随种子 10~21）", lv != null and lv.room_types.size() >= 5 and lv.room_types.size() <= 25, str(lv.room_types.size()))''',
'''	# 【`D-284`】第 1 关 = 5 关内容 + 休息 + BOSS = 7 列
	_check("① 列数 = 7（5 关 + 休息 + BOSS）", RoomGraph.columns_for_stage(1) == 7, str(RoomGraph.columns_for_stage(1)))
	var cols_max := RoomGraph.columns_for_stage(1)
	_check("① 房间数 ≥ 列数（剪枝后每列至少一间）", lv != null and lv.room_types.size() >= cols_max, str(lv.room_types.size()))''')
s = sub(s, '''	var last := 5''', '''	var last := RoomGraph.columns_for_stage(1)''')
wr(p, s, c)
print('g28 patched')
