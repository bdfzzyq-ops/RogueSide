class_name LevelDef
extends RefCounted

## ============================================================================
## 关卡定义（`Design/19-关卡模板规格.md §3.4` 第 4/5 行 · `task-61` B 块）
## ============================================================================
##
## 【它是什么】一关的**场地与流程参数**：场地尺寸、掩体柱的生成范围、Boss 房序号、
## 房间之间的连接。`game.gd` 生成房间时**只读它**，不再读写死的字面值。
##
## 【为什么是 `RefCounted` 而不是 `Resource`】本期不落 `.tres` 资源文件（没有编辑器
## 流程可依赖），数据由 `scripts/data/level1.gd` 这类**代码关卡**给出 ⇒ 用最轻的基类。
## 将来要做"每关一个 `.tres`"时，把基类换成 `Resource` 即可，字段形状不用动。
##
## ⚠ 硬约束（`task-61` 验收）：**第 1 关（`level1.gd`）的每个字段都必须等于改造前的
##   代码字面值**，且逐字段被 `tests/groups/g11_level_data.gd` 的深比较断言钉住
##   （改一个字段就红）。
##
## 【2026-10-17 `D-168`】**房间连接改成"真分支"**：`room_links[i]` 允许是
## `int`（单链）或 `Array[int]`（分支：右墙 N 扇门 → N 间）。用户实机裁决
## "第二房间右墙开三个入口、分别通向三个不同房间" ⇒ 第 1 关：
##   0 → 1（单链）→ [2,3,4]（三选一）→ 5（三间都汇合到休息层）→ 6（Boss）
## ⚠ Boss 房（6）写 **`-1`**：终点，`next_room_index()` 返回 -1 表示"没有下一间"
##（`game.gd::_next_room()` 见到负数就不换房 —— 不再靠"序号 + 1"的兜底）。

## 关卡 id（`Design/19 §3.2` 的关卡标识；也是将来存档/选关的键）。
var id: StringName = &""

## 普通房间尺寸（px）。改造前 = `game.gd::ARENA_W/ARENA_H`（864×544）。
## ⚠ 开发者模式的 `DEV_ARENA_*` **不走这里**：它是"临时大场子"，仍由 `game.gd` 自己管。
var arena_size: Vector2 = Vector2.ZERO

## Boss 房序号（0-based）。
var boss_room_index: int = -1
## 【`D-217`】**精英房**房号（`-1` = 本关没有精英房）。
## ⚠ 恶魔房（`EVENT`）只允许出现在 `elite_room_index + 1`（`Design/03 03-005` E43：
##   "只出现在精英房后边"）——布局与断言都以这个字段为准，⛔ 不要再按 `房号 % 5` 硬算。
var elite_room_index: int = -1

## 掩体柱：本关每房生成几根（闭区间，改造前 `rng.randi_range(2, 4)`）。
var pillar_count_min: int = 0
var pillar_count_max: int = 0

## 掩体柱：每根的格数范围（闭区间，改造前 cols/rows 各自 `rng.randi_range(2, 3)`）。
var pillar_size_min: int = 0
var pillar_size_max: int = 0

## 掩体柱之间保留的通道宽度（**格**）。改造前 = `_overlaps_any(rect.grow(TILE * 3.0))`。
var pillar_gap_tiles: float = 0.0

## 房间连接：`room_links[i]` = 从第 i 房的门进去**到达的房号**。
## 【元素形状（`D-168` 后）】`int` = 单链（1 扇门）；`Array[int]` = 分支（右墙 N 扇门，
## 第 k 扇 → `room_links[i][k]`）；`-1` = 终点（Boss 房，没有门）。
## 【为什么是表而不是式子】改造前是 `room_index += 1`（线性）；房图落地后
## 只需要**改这张表**，不用再动 `game.gd` 的门几何。
## ⚠ 未声明的房号走 `next_room_index()` 的兜底（= 旧的"序号 + 1"），
##   保证"没声明房图的关卡"与改造前**逐字同行为**。
var room_links: Array = []

## 每间房的**类型**（`RoomType.Kind`），下标 = `room_index`。
## 【task-78 / `Design/27 §1.2` + `D-168`】第 1 关 = `[C,C,C,C,C,R,B]`
## ⇒ 战斗房 **0/1/2/3/4**（2/3/4 是三选一的分支房）、休息层 **5**、Boss 房 **6**。
## 【缺省语义】空表 / 越界 ⇒ 一律按 `COMBAT` ⇒ 没声明房型的关卡行为与改造前逐位相同。
var room_types: Array[int] = []

## 【`D-280`】房图坐标：`room_column[i]` / `room_row[i]`（1-based 列与行，行 5 = 中线）。
## 只有"按图生成的关卡"才填；线性老关卡留空 ⇒ 兜底为空数组，画面/逻辑都退回旧行为。
## ⛔ 别用 `room_index / 5` 反推列号：剪枝过的图节点号与列号不是线性关系。
var room_edge_dirs: Array = []
var room_column: Array[int] = []
var room_row: Array[int] = []

## 每间房的**波数**（`D-168` 用户实机："前三个战斗关的波数分别改为 1 2 3 波"）。
## 下标 = `room_index`；越界 / 空表 ⇒ 走旧的 `clampi(2 + room / 2, 2, 3)` 兜底。
var wave_counts: Array[int] = []

## 【`D-207`】**本关敌人名单**（`Design/19 §4` 的 `LevelDef.enemy_roster`）。
## 为空 ⇒ `game.gd` 回退第 1 关名单（保持"没声明名单的关卡行为不变"）。
## ⚠ 名单里**不放 Boss**：Boss 走 `boss_type_id`（不走波次/编成）。
var enemy_roster: Array[StringName] = []

## 【`D-207`】**本关 Boss 的敌型 id**（默认 = 第 1 关哥布林王）。
## `game.gd::_spawn_boss()` 从它取外壳与素材变体；换 Boss 只改这一行。
var boss_type_id: StringName = &"boss_goblin_king"

## 从 `from_room` 的门过去是哪一房（**单链口径**）。
## 表里声明了 int → 用表；声明了 Array（分支）/ `-1`（终点）→ 返回 **-1**
##（调用方必须改用 `next_room_options()`）；没声明（含越界）→ 沿用改造前的 `from_room + 1`。
func next_room_index(from_room: int) -> int:
	if from_room >= 0 and from_room < room_links.size():
		var link: Variant = room_links[from_room]
		if link is int:
			return int(link)
		return -1
	return from_room + 1

## 从 `from_room` 的右墙能去的**全部**房号（0 个 = 本房没有门）。
## `game.gd::_build_walls()` 用它决定右墙开几个门洞；每扇门记住自己的 `target_room`。
func next_room_options(from_room: int) -> Array[int]:
	var out: Array[int] = []
	if from_room < 0:
		return out
	if from_room >= room_links.size():
		# 未声明：旧行为是"下一房"，前提是那间房真的存在（Boss 房以外）
		var nxt: int = from_room + 1
		if boss_room_index >= 0 and nxt > boss_room_index:
			return out
		out.append(nxt)
		return out
	var link: Variant = room_links[from_room]
	if link is int:
		if int(link) >= 0:
			out.append(int(link))
		return out
	var arr: Array = link
	for v in arr:
		if int(v) >= 0:
			out.append(int(v))
	return out

## 第 `room_index` 间房的类型（`Design/27 §1.2`）。
## 越界 / 表为空 ⇒ `COMBAT`（= 改造前的"每间都是战斗房"）。
func room_kind(room_index: int) -> int:
	if room_index >= 0 and room_index < room_types.size():
		return room_types[room_index]
	return RoomType.Kind.COMBAT

## 本关**战斗房**的序号表（升序）。
## 【缺省】`room_types` 为空 ⇒ 旧的"4 个战斗房"（`0..3`），与改造前逐位一致。
func combat_room_indices() -> Array[int]:
	var out: Array[int] = []
	if room_types.is_empty():
		out = [0, 1, 2, 3]
		return out
	for i in room_types.size():
		if RoomType.is_combat(room_types[i]):
			out.append(i)
	return out

## 第 `room_index` 间房的波数（`D-168` 用户口径：前三个战斗关 = 1 / 2 / 3 波）。
## 表里声明了 → 用表；否则回落到旧式子（保证未声明波数的关卡行为不变）。
func wave_count_for(room_index: int) -> int:
	if room_index >= 0 and room_index < wave_counts.size():
		return maxi(1, wave_counts[room_index])
	return clampi(2 + room_index / 2, 2, 3)

## 逐字段副本。测试用它做"改一个字段就必须红"的变异检查（⛔ 不改真数据）。
## 【`D-280`】某间房在第几列（1-based）；没填坐标 ⇒ 返回 -1。
## 【`D-283`】某一列的所有房号（房图关卡专用；老线性关卡 `room_column` 为空 ⇒ 返回空数组）。
func nodes_in_column(column: int) -> Array[int]:
	var out: Array[int] = []
	for i in room_column.size():
		if int(room_column[i]) == column:
			out.append(i)
	return out

func column_of_node(node: int) -> int:
	if node < 0 or node >= room_column.size():
		return -1
	return room_column[node]

## 【`D-280`】某间房在哪一行（1-based，5 = 中线）；没填坐标 ⇒ 返回 -1。
func row_of_node(node: int) -> int:
	if node < 0 or node >= room_row.size():
		return -1
	return room_row[node]

## 【`D-280`】本关是不是"按图生成"的（有列坐标才算）。
## 【`D-283`】房图关卡：`room_edge_dirs[i]` 与 `room_links[i]` 一一对应（0 上 / 1 前 / 2 下）。
func edge_dirs_of(node: int) -> Array[int]:
	var out: Array[int] = []
	if node < 0 or node >= room_edge_dirs.size():
		return out
	var row: Variant = room_edge_dirs[node]
	if row is Array:
		for v in row:
			out.append(int(v))
	elif int(row) >= 0:
		out.append(int(row))
	return out

func is_graph_level() -> bool:
	return not room_column.is_empty()

func clone() -> LevelDef:
	var d := LevelDef.new()
	d.id = id
	d.arena_size = arena_size
	d.boss_room_index = boss_room_index
	d.elite_room_index = elite_room_index
	d.pillar_count_min = pillar_count_min
	d.pillar_count_max = pillar_count_max
	d.pillar_size_min = pillar_size_min
	d.pillar_size_max = pillar_size_max
	d.pillar_gap_tiles = pillar_gap_tiles
	d.room_links = room_links.duplicate(true)
	d.room_types = room_types.duplicate()
	d.wave_counts = wave_counts.duplicate()
	d.room_edge_dirs = room_edge_dirs.duplicate(true)
	d.room_column = room_column.duplicate()
	d.room_row = room_row.duplicate()
	d.enemy_roster = enemy_roster.duplicate()
	d.boss_type_id = boss_type_id
	return d
