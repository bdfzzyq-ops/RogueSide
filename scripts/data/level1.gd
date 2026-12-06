class_name Level1
extends RefCounted

## ============================================================================
## 第一大关的参数（`Design/19-关卡模板规格.md §3.4` 第 4/5 行 · `task-61` B 块）
## ============================================================================
##
## 【文件的唯一职责】给出 `LevelDef` 的**第 1 关取值**。这里**不做任何逻辑**。
## `game.gd` 生成房间时读它，`tests/groups/g11_level_data.gd` 用它做深比较断言。
##
## 【为什么缓存】`game.gd` 成员初始化与 `_reset_arena()` 都要读它 ⇒ 同一个实例够用，
## 避免每次换房都新建一份数据（也让测试能拿到"就是游戏在用的那一份"）。
##
## 【`D-168` 房图：真分支 + 【`D-185`】一局 5 个战斗关 + 【`D-197`】小游戏/事件房】
##   房号:      0      1        2 3 4        5      6      7        8        9        10
##   类型:    战斗    战斗     战斗×3       战斗    战斗   小游戏    事件     休息层    Boss
##   波数:      1      2        3 3 3        3      3      —        —        —        —
##   连接:    0→1    1→[2,3,4] 2/3/4→5     5→6     6→7    7→8      8→9      9→10     10→-1
## ⇒ **一局打 0 → 1 → (2|3|4) → 5 → 6 → 老虎机 7 → 恶魔祭坛 8 → 休息层 9 → Boss 10**：
##   中间**恰好 5 个战斗关**、波数 **1 / 2 / 3 / 3 / 3**（用户 2026-10-17 实机口径，`D-185`）。
## ⚠ 房 2/3/4 是**三选一**（布局各不相同），选哪间都只是"第 3 个战斗关"的三种长相 ——
##   所以它们**必须共享同一个波数 3**，否则"选简单的路"会变成选难度。
## ⚠ 只有右墙有门（单向）；上/下/左三面是整面实墙 ⇒ "不能向左回到上一关"。
## 【历史口径（已作废，留档）】`D-168` 修正是"7 间、一局 3 个战斗关（1/2/3 波）"——
##   那是**只算到分支就进休息层**的版本；用户 2026-10-17 更正为"一局 5 个战斗关，波数 1/2/3/3/3"。

static var _cached: LevelDef = null

## 取第 1 关的定义（首次调用构造，之后返回同一实例）。
## 【`D-283`】改造前的**线性 11 房**布局，原样保留：
## 0→1→(2|3|4)→5(精英)→6(恶魔)→7→8(小游戏)→9(休息)→10(Boss)，51 槽编成 28/13/5/5。
## 房图关卡上线后它仍是受支持的代码路径（第 2 关迁移前走的就是线性），
## 老测试组（g09 编成 / g14 槽位 / g16 房号）用 `debug_level_override` 显式指向它。
## ⛔ 不要拿它当"第 1 关"用：正式关卡是上面的房图版本。
static var _legacy_cached: LevelDef = null

static func legacy_def() -> LevelDef:
	if _legacy_cached == null:
		_legacy_cached = _make_legacy()
	return _legacy_cached

static func _make_legacy() -> LevelDef:
	var d := LevelDef.new()
	d.id = &"level1_legacy"
	d.arena_size = Vector2(864.0, 544.0)
	d.boss_room_index = 10
	d.pillar_count_min = 2
	d.pillar_count_max = 4
	d.pillar_size_min = 2
	d.pillar_size_max = 3
	d.pillar_gap_tiles = 3.0
	d.room_links = [1, [2, 3, 4], 5, 5, 5, 6, 7, 8, 9, 10, -1]
	d.enemy_roster = [&"warrior", &"archer", &"mage", &"shaman"]
	d.boss_type_id = &"boss_goblin_king"
	d.elite_room_index = 5
	d.room_types = [
		RoomType.Kind.COMBAT, RoomType.Kind.COMBAT, RoomType.Kind.COMBAT,
		RoomType.Kind.COMBAT, RoomType.Kind.COMBAT, RoomType.Kind.COMBAT,
		RoomType.Kind.EVENT, RoomType.Kind.COMBAT, RoomType.Kind.MINIGAME,
		RoomType.Kind.REST, RoomType.Kind.BOSS,
	]
	d.wave_counts = [1, 2, 3, 3, 3, 3, 0, 3, 0, 0, 0]
	return d

static func get_def() -> LevelDef:
	if _cached == null:
		_cached = _make()
	return _cached

## 第 1 关的取值 = 改造前 `game.gd` 里的字面值，逐条对应：
##   864×544   ← `ARENA_W/ARENA_H`
##   2~4 根    ← `_build_pillars()` 的 `rng.randi_range(2, 4)`
##   2~3 格    ← 每根 `cols/rows` 的 `rng.randi_range(2, 3)`
##   3 格通道  ← `rect.grow(TILE * 3.0)`
##   `[1, [2,3,4], 5, 5, 5, 6, 7, 8, -1]` ← 【`D-168` + `D-185`】真分支房图（9 间）
##   `[C,C,C,C,C,C,C,R,B]`               ← 战斗 0~6、休息层 7、Boss 8
static func _make() -> LevelDef:
	# 【`D-283`】第 1 关改用**侧三角房图**（`Design/03` E51）：5 列 ⇒ 一局走 5 间。
	# 生成是纯函数、种子固定 ⇒ 同一版本每次都长一样（可测），每局的变化走 `run_seed` 的后续工作。
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261024
	var g := RoomGraph.generate(RoomGraph.columns_for_stage(1), rng)
	var d := LevelDef.new()
	d.id = &"level1"
	d.arena_size = Vector2(864.0, 544.0)
	d.pillar_count_min = 2
	d.pillar_count_max = 4
	d.pillar_size_min = 2
	d.pillar_size_max = 3
	d.pillar_gap_tiles = 3.0
	d.enemy_roster = [&"warrior", &"archer", &"mage", &"shaman"]
	d.boss_type_id = &"boss_goblin_king"
	d.room_links = g.links_array()
	d.room_edge_dirs = g.edge_kinds.duplicate(true)
	d.room_types = g.kinds_array()
	d.room_column = g.column_of.duplicate()
	d.room_row = g.row_of.duplicate()
	# Boss 节点可能有多个（上/中/下），Boss 判定按房型走；这里只留一个兼容用的首节点。
	var bosses := g.boss_nodes()
	d.boss_room_index = bosses[0] if not bosses.is_empty() else -1
	d.elite_room_index = -1
	var waves: Array[int] = []
	for node in d.room_types.size():
		if RoomType.is_combat(int(d.room_types[node])):
			var col := g.column_of[node]
			waves.append(clampi(col, 1, 3))
		else:
			waves.append(0)
	d.wave_counts = waves
	return d
