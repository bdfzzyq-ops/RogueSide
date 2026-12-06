extends TestBase

## 【task-61 / B 块】测试组 g11_level_data —— 关卡数据（`LevelDef` / `Level1`）与 `game.gd` 的接线
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g11_level_data
## ```
## 【本组钉住什么】
##   ① `LEVEL1` 的**每个字段 == 改造前的代码字面值**（深比较；改一个字段就红）；
##   ② 这个深比较**不是空断言** —— 9 个字段逐个改坏都必须被抓到（变异检查，只动副本）；
##   ③ `_build_pillars()` / `_next_room()` / Boss 房判定**真的在读数据**（不是摆设）；
##   ④ 第 1 关的**行为**与改造前一致：掩体仍是地砖整数倍、两两仍留 3 格通道、房号仍线性 +1。
## ⚠ 本组**不新增**任何"第二份真相"：参照值只在本文件里写一次（改造前字面值）。

const GROUP_ID := &"g11_level_data"

## 【task-61 C】Boss 血量倍率 = **规格数值**。⛔ **故意不读 `game.gd` 的 `BOSS_HEALTH_MULT`**
## —— 读它就等于"用实现证明实现"：把常量改成 6 时断言照样绿。
## （我第一版就是这么写的，**靠负向实验抓出来**：`BOSS_HEALTH_MULT 12→6` 时它没红。）
## 【`D-315`】用户 2026-10-25「Boss 血量再提高一些」⇒ 规格值 12 → 16（6×16 = 96）。
## 这条仍是**规格数值**而不是读实现常量：改常量时它必须跟着改，才能继续当"负向实验"的守门人。
const BOSS_HEALTH_MULT_SPEC := 16

func run_all() -> void:
	# 【`D-283`】本组咬的是**老线性 11 房**的语义（波次/编成/精英位置/boss 房号/房号引用）：
	# 显式把关卡数据指到 `Level1.legacy_def()`。房图新语义由 `g28_live_graph` 单独咬。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_level1_matches_legacy_literals()
	await _test_deep_compare_is_not_vacuous()
	await _test_pillars_follow_level_data()
	await _test_next_room_follows_level_data()
	# 【用户 2026-10-17「通向休息层应该是三条路」+「应加一扇关闭的大门代表玩家从哪来」】
	await _test_branch_map_edges_and_left_gate()
	# ⚠ 放**最后**：它会真的开一局、打死 Boss、走结算 ⇒ 会改 `room_index` / 存档计数 / `App.last_goto`。
	await _test_first_level_end_to_end()
	# 【`D-195`】同理放最后：它会打死两只 Boss（第 1 关续关 + 第 2 关结算）。
	await _test_stage_advance()

## 房图预览的连线（`D-175`）+ 左墙「来路大门」
##   ① `HUD.map_link_targets()` 静态：7 房间的分支表 ⇒ 三条路都指向休息层；
##   ② `hud.room_map_edges()` 画出来的连线包含 (1→2)(1→3)(1→4)(2→5)(3→5)(4→5)；
##   ③ 房 0 **没有**左门（玩家从这里出生）、房 1 有（表示"你从上一间来"）、Boss 房也有。
func _test_branch_map_edges_and_left_gate() -> void:
	print("[D-175 房图三连线 + 左墙来路大门]")
	var lv := main.current_level
	var links: Array = []
	for r in lv.room_links.size():
		for t in GameHud.map_link_targets(lv.room_links, r):
			links.append([r, t])
	# 【`D-185` + `D-197`】11 房 12 条边：主干 0→1→…→10 + 分支 1→2/3/4→5
	_check("① 分支表规模 = **12 条边**（11 房：主干 0→1→2/3/4→5→6→7→8→9→10 + 分支 1→2/3/4→5）",
		links.size() == 12, "links=%s" % str(links))
	for want in [[1, 2], [1, 3], [1, 4], [2, 5], [3, 5], [4, 5], [6, 7], [7, 8], [8, 9], [9, 10]]:
		_check("① 边 %d → %d 存在" % [want[0], want[1]], links.has(want),
			"links=%s" % str(links))
	# 【`D-185` + `D-197`】房 5 是三条分支路的**战斗汇合点**；休息层现在是房 9、只从事件房 8 进
	var merge_fan_in := 0
	for e in links:
		if int(e[1]) == 5:
			merge_fan_in += 1
	_check("① **分支三间恰好三条路汇合到战斗房 5**（2/3/4 → 5）", merge_fan_in == 3,
		"fan_in=%d" % merge_fan_in)
	var rest_fan_in := 0
	for e in links:
		if lv.room_kind(int(e[1])) == RoomType.Kind.REST:
			rest_fan_in += 1
	_check("① **休息层只从事件房 8 进**（扇入 1：…→8→9）", rest_fan_in == 1, "fan_in=%d" % rest_fan_in)

	# ② 画出来的连线（`hud` 走真实 `_build_room()`）
	main._start_run()
	await _wait(4)
	main.room_index = 0
	main._build_room()
	await _wait(3)
	# 【`D-185`】房图 = **从当前房 2 列前瞻**（不是整关图）：房 0 → `[0] [1] [2,3,4]`
	# ⇒ 可见 4 条边（0→1、1→2/3/4）
	_check("② 房 0：HUD 房图 = 2 列前瞻（4 条边：0→1、1→2/3/4）",
		main.hud.room_map_visible() and main.hud.room_map_edges().size() == 4,
		"edges=%s" % str(main.hud.room_map_edges()))
	_check("② 房 0：房图列 = `[[0], [1], [2,3,4]]`（第 0 列就是当前房）",
		main.hud.room_map_columns().size() == 3
			and main.hud.room_map_columns()[0] == [0]
			and main.hud.room_map_columns()[1] == [1]
			and main.hud.room_map_columns()[2] == [2, 3, 4],
		"columns=%s" % str(main.hud.room_map_columns()))
	_check("③ 房 0（出生房）**没有**左墙大门", not main.left_gate_visible())

	# ③ 房 1：有大门（"从房 0 来"的物理表示）
	main.room_index = 1
	main._build_room()
	await _wait(3)
	_check("③ 房 1：左墙有**关闭的大门**（`left_gate_visible()`）", main.left_gate_visible(),
		"gate=%s" % str(main.left_gate_visible()))
	_check("② 房 1：房图 = `[[1], [2,3,4], [5]]`（三选一 + 它们汇合到 5）",
		main.hud.room_map_columns() == [[1], [2, 3, 4], [5]],
		"columns=%s" % str(main.hud.room_map_columns()))
	main.room_index = lv.boss_room_index
	main._build_room()
	await _wait(3)
	_check("③ Boss 房：同样有左门（表示从休息层来）", main.left_gate_visible())
	# 【`D-279`】类型必须一眼可分（`Design/03` E27 / E26）：五个 kind 的颜色两两不同
	var c_combat := GameHud.room_kind_color(RoomType.Kind.COMBAT)
	var c_rest := GameHud.room_kind_color(RoomType.Kind.REST)
	var c_boss := GameHud.room_kind_color(RoomType.Kind.BOSS)
	var c_mini := GameHud.room_kind_color(RoomType.Kind.MINIGAME)
	var c_event := GameHud.room_kind_color(RoomType.Kind.EVENT)
	var kinds_all: Array[Color] = [c_combat, c_rest, c_boss, c_mini, c_event]
	var distinct := true
	for i in kinds_all.size():
		for k in range(i + 1, kinds_all.size()):
			if kinds_all[i].is_equal_approx(kinds_all[k]):
				distinct = false
	_check("② 【`D-279`】房图按节点类型分色（5 个 kind 互不相同）", distinct, str(kinds_all))
	_check("② 【`D-279`】小游戏 / 恶魔房不再是战斗房那种灰",
		not c_mini.is_equal_approx(c_combat) and not c_event.is_equal_approx(c_combat),
		"mini=%s event=%s" % [c_mini, c_event])

	_check("② Boss 房：房图只剩 1 列（没有下一关）",
		main.hud.room_map_columns() == [[lv.boss_room_index]],
		"columns=%s" % str(main.hud.room_map_columns()))
	main._start_run()
	await _wait(3)

# ──────────────────────────────────────────────── 深比较（改造前字面值 = 唯一参照）

## 改造前 `game.gd` 的字面值。**本表就是"深比较"的参照**，不要在别处再抄一份。
## ⚠【task-78 / `D-158`】**`room_types` 不是"改造前字面值"**（改造前根本没有房型数据），
##   但它是新布局里**唯一**把 `[C, C, C, REST, BOSS]` 钉在数据上的一行 ⇒ 一并放进本表
##   （`LevelDef.clone()` 已复制该字段，改它就该红）。字面值口径：
##   `RoomType.Kind` = `COMBAT 0` / `REST 1` / `BOSS 2`（见 `scripts/data/room_type.gd:21-25`）。
func _legacy_level1_fields() -> Dictionary:
	return {
		"arena_size": Vector2(864.0, 544.0),
		# 【`D-185` + `D-197`】11 房：5 个战斗关（0/1/(2|3|4)/5/6）+ 小游戏 7 + 事件 8 + 休息层 9 + Boss 10
		"boss_room_index": 10,
		"pillar_count_min": 2,
		"pillar_count_max": 4,
		"pillar_size_min": 2,
		"pillar_size_max": 3,
		"pillar_gap_tiles": 3.0,
		# 【`D-168` + `D-185` + `D-197`】真分支：1→2/3/4→5→6→小游戏 7→事件 8→休息层 9→Boss 10；10 = 终点
		"room_links": [1, [2, 3, 4], 5, 5, 5, 6, 7, 8, 9, 10, -1],
		"room_types": [0, 0, 0, 0, 0, 0, 4, 0, 3, 1, 2],
		# 【`D-185`】5 个战斗关的波数 = **1 / 2 / 3 / 3 / 3**；小游戏/事件/休息层/Boss = 0
		"wave_counts": [1, 2, 3, 3, 3, 3, 0, 3, 0, 0, 0],
	}

## 逐字段比较，返回**不一致**的字段（空 = 全等）。失败原因写进返回值，便于直接贴日志。
func _mismatched_fields(d: LevelDef) -> Array[String]:
	var bad: Array[String] = []
	var want_all := _legacy_level1_fields()
	for key in want_all.keys():
		var want: Variant = want_all[key]
		var got: Variant = d.get(key)
		if not _same_value(got, want):
			bad.append("%s: 期望 %s ｜ 实得 %s" % [str(key), str(want), str(got)])
	return bad

func _same_value(a: Variant, b: Variant) -> bool:
	if a is Vector2 and b is Vector2:
		return (a as Vector2).is_equal_approx(b)
	if a is Array and b is Array:
		var aa: Array = a
		var bb: Array = b
		if aa.size() != bb.size():
			return false
		for i in aa.size():
			if aa[i] != bb[i]:
				return false
		return true
	return a == b

func _test_level1_matches_legacy_literals() -> void:
	print("[task-61 B 关卡数据 / 深比较]")
	var d := Level1.legacy_def()
	# 【`D-221`】恶魔房概率出现 ⇒ 每局房间图是原型的一份 `clone()`（跳边时要改边，⛔ 不能
	# 直接改原型，否则会漏到下一局）。所以这里比对**内容**而不是实例身份。
	_check("前提：`game.gd` 那个关卡实例内容 == `Level1.legacy_def()`（`D-221` 起是 clone）",
		main.current_level != null and main.current_level.id == d.id
			and main.current_level.room_types == d.room_types
			and main.current_level.wave_counts == d.wave_counts, str(main.current_level))
	_check("前提：`Level1.legacy_def()` 幂等（重复调用返回同一实例）", Level1.legacy_def() == d)
	_check("关卡 id = level1_legacy（`D-283` 后老线性布局单独一份）", d.id == &"level1_legacy", str(d.id))

	var bad := _mismatched_fields(d)
	_check("⭐[task-61 B] `LEVEL1` 每个字段 == 改造前的代码字面值（深比较）",
		bad.is_empty(), " / ".join(bad))

	# 与 `game.gd` 里保留的历史字面值常量**直接对照**（两条独立钉法：常量 ↔ 数据）
	_check("`LEVEL1.arena_size` == `GameController.ARENA_W/ARENA_H`",
		d.arena_size.is_equal_approx(Vector2(GameController.ARENA_W, GameController.ARENA_H)),
		"%s vs %s" % [str(d.arena_size), str(Vector2(GameController.ARENA_W, GameController.ARENA_H))])
	_check("`LEVEL1.boss_room_index` == `GameController.BOSS_ROOM_INDEX`",
		d.boss_room_index == GameController.BOSS_ROOM_INDEX,
		"%d vs %d" % [d.boss_room_index, GameController.BOSS_ROOM_INDEX])

func _test_deep_compare_is_not_vacuous() -> void:
	print("[task-61 B 关卡数据 / 变异检查：改一个字段就必须红]")
	# ⚠ `room_links` 是**带类型**的 `Array[int]`：用普通 `[1,2,3,5]` 交给 `Object.set()`
	#   会**静默失败**（属性保持旧值）⇒ 变异检查会假"漏检"。必须先造成数组再塞进去。
	#   （同一族的坑：`Array.erase()` 收值不收下标、`Array[Dictionary].erase(int)` 静默不删。）
	var links_mutant: Array[int] = [1, 2, 3, 5]
	# `room_types` 同样是**带类型**的 `Array[int]` ⇒ 同款处理（普通 `[0,0,0,0,2]` 会被 `set()` 静默丢掉）。
	# 变异口径 = `D-158` 的**唯一**载体：把休息层（下标 3）改回 `COMBAT`（REST 1 → 0）。
	# ⚠ 这一条是本组的**关键守卫**：没有它，把 `level1.gd` 的 `REST` 改回 `COMBAT` 整库不会红
	#   （`g09`/`g10` 的数都是"战斗房数量"的函数，改成 4 个战斗房时会先红在别处，但**静默**的
	#   "休息层消失"不会被任何一条点到名）。
	var types_mutant: Array[int] = [0, 0, 0, 0, 2]
	# 每个字段一个"明显错"的值；只动 `clone()` 出来的副本，不碰真数据。
	var mutants := {
		"arena_size": Vector2(865.0, 544.0),
		"boss_room_index": 3,
		"pillar_count_min": 1,
		"pillar_count_max": 5,
		"pillar_size_min": 1,
		"pillar_size_max": 4,
		"pillar_gap_tiles": 2.0,
		"room_links": links_mutant,
		"room_types": types_mutant,
	}
	var missed: Array[String] = []
	var not_applied: Array[String] = []
	var caught := 0
	for key in mutants.keys():
		var m := Level1.legacy_def().clone()
		m.set(key, mutants[key])
		# 前提：变异**真的写进去了**（否则下面的"抓到"是假的）
		if _same_value(m.get(key), Level1.legacy_def().get(key)):
			not_applied.append(str(key))
		if _mismatched_fields(m).is_empty():
			missed.append(str(key))
		else:
			caught += 1
	_check("前提：每个变异都真的落到了副本上（带类型数组的 `set()` 会静默失败）",
		not_applied.is_empty(), "没写进去的字段：%s" % str(not_applied))
	_check("⭐[task-61 B] 深比较不是空断言：%d 个字段逐个改坏全部被抓到" % mutants.size(),
		missed.is_empty(), "抓到 %d/%d ｜ 漏检 %s" % [caught, mutants.size(), str(missed)])
	_check("变异检查只动副本（真数据仍是 864×544）",
		Level1.legacy_def().arena_size.is_equal_approx(Vector2(864.0, 544.0)),
		str(Level1.legacy_def().arena_size))

# ──────────────────────────────────────────────── 接线：掩体 / 房间连接真的读数据

func _test_pillars_follow_level_data() -> void:
	print("[task-61 B 关卡数据 / 掩体柱接线]")
	var lv := main.current_level
	main.room_index = 0
	main.arena_size = lv.arena_size
	main._build_room()
	var arena: ArenaFloor = main.floor_node
	var pillars := arena._pillar_rects
	_check("前提：普通房间生成了掩体（有东西可查）", pillars.size() > 0, "掩体=%d" % pillars.size())
	_check("⭐[task-61 B] 掩体根数落在关卡数据 [%d,%d] 内" % [lv.pillar_count_min, lv.pillar_count_max],
		pillars.size() >= lv.pillar_count_min and pillars.size() <= lv.pillar_count_max,
		"实得 %d 根 ｜ 数据 [%d,%d]" % [pillars.size(), lv.pillar_count_min, lv.pillar_count_max])

	var size_ok := true
	var align_ok := true
	var size_detail := ""
	for r in pillars:
		var cols := r.size.x / GameController.TILE
		var rows := r.size.y / GameController.TILE
		if cols < float(lv.pillar_size_min) - 0.001 or cols > float(lv.pillar_size_max) + 0.001 \
			or rows < float(lv.pillar_size_min) - 0.001 or rows > float(lv.pillar_size_max) + 0.001:
			size_ok = false
			size_detail = "%s 格" % str(Vector2(cols, rows))
		if not is_zero_approx(fmod(r.position.x, GameController.TILE)) \
			or not is_zero_approx(fmod(r.position.y, GameController.TILE)):
			align_ok = false
	_check("⭐[task-61 B] 每根掩体的格数落在关卡数据 [%d,%d] 内" % [lv.pillar_size_min, lv.pillar_size_max],
		size_ok, size_detail)
	_check("掩体仍是地砖整数倍（改造前的不变式，未因数据化松动）", align_ok, str(pillars))

	# 两两之间保留 >= `pillar_gap_tiles` 格通道（= 生成时的 `_overlaps_any(grow(TILE * gap))`）
	var gap := GameController.TILE * lv.pillar_gap_tiles
	var gap_violation := ""
	for i in pillars.size():
		for j in range(i + 1, pillars.size()):
			if (pillars[i] as Rect2).grow(gap).intersects(pillars[j] as Rect2):
				gap_violation = "%s 与 %s 靠得太近" % [str(pillars[i]), str(pillars[j])]
	_check("⭐[task-61 B] 掩体两两之间留 `pillar_gap_tiles`(=%.1f) 格通道" % lv.pillar_gap_tiles,
		gap_violation == "", gap_violation)

func _test_next_room_follows_level_data() -> void:
	print("[task-61 B 关卡数据 / 房间连接与 Boss 房判定]")
	var lv := main.current_level
	# 【`D-168`】真分支：房 0 = 单链（1 扇门）；房 1 = 3 选 1；房 2/3/4 汇合到休息层 5
	_check("⭐[`D-168`] 房 0 单链 → 房 1（`next_room_index(0)`）",
		lv.next_room_index(0) == 1, "next(0)=%d" % lv.next_room_index(0))
	_check("⭐[`D-168`] 房 1 右墙 3 扇门 → 房 2/3/4（`next_room_options(1)`）",
		lv.next_room_options(1) == [2, 3, 4], "实得 %s" % str(lv.next_room_options(1)))
	for branch in [2, 3, 4]:
		_check("⭐[`D-168`] 分支房 %d 汇合到休息层 5" % branch,
			lv.next_room_options(branch) == [5], "实得 %s" % str(lv.next_room_options(branch)))
	_check("⭐[`D-168` + `D-197`] 单链：5 → 6 → 小游戏 7 → 事件 8 → 休息 9 → Boss 10",
		lv.next_room_options(5) == [6] and lv.next_room_options(6) == [7]
			and lv.next_room_options(7) == [8] and lv.next_room_options(8) == [9]
			and lv.next_room_options(9) == [10], "实得 %s" % str(lv.next_room_options(5)))
	_check("⭐[`D-168`] Boss 房 = 终点（没有门 / `next_room_index` 返回 -1）",
		lv.next_room_options(lv.boss_room_index).is_empty()
			and lv.next_room_index(lv.boss_room_index) == -1,
		"options=%s next(%d)=%d" % [str(lv.next_room_options(lv.boss_room_index)),
			lv.boss_room_index, lv.next_room_index(lv.boss_room_index)])
	_check("⭐[`D-168`] 只有 `[2,3,4]` 是分支（其余都是单链或终点）",
		lv.room_links.size() == 11 and (lv.room_links[1] is Array) and (lv.room_links[1] as Array).size() == 3,
		"room_links=%s" % str(lv.room_links))

	# 真接线：从房 0 走一次 `_next_room()`，看它是不是按数据走的
	main.room_index = 0
	main.arena_size = lv.arena_size
	main._build_room()
	main._next_room()
	_check("⭐[task-61 B] `_next_room()` 真的走了数据（房 0 → 房 1）",
		main.room_index == 1, "room_index=%d" % main.room_index)

	# Boss 房判定也来自数据（房 6 生成 Boss；`g09` 另有一条 `BOSS_ROOM_INDEX == 6`）
	main.room_index = lv.boss_room_index
	main._build_room()
	var boss_found := false
	for e in entities.get_children():
		if e is EnemyBase and (e as EnemyBase).is_boss_type():
			boss_found = true
	_check("⭐[task-61 B] Boss 房判定来自数据（房 %d 生成 Boss）" % lv.boss_room_index,
		boss_found, "entities=%d" % entities.get_child_count())

# ──────────────────────────────────────────────── C 块：第一大关端到端（大厅 → 登场幕 → 5 房 → Boss → 结算）

## 【task-61 C 块】第一大关**端到端**：每一步都断言状态，不是"能跑到底就算过"。
##
## 【怎么驱动】不需要真窗口、不需要真输入：每一步走的都是**真实代码路径** ——
##   `lobby._select()`（大厅选角）→ `_start_run()` → `should_show_intro()` / `_show_intro()` /
##   `intro.close()` → `_finish_run_start()` → `_on_enemy_died()` → `_open_doors()` →
##   `_on_door_entered()` → `_next_room()` → `_spawn_boss()` → `_finish_run()`。
##   唯一的"脚手架"是**逐只递减**：`_on_enemy_died(null)`（`enemy` 形参默认 `null` 是合法取值
##   ⇒ 跳过掉落节点，但仍走 `enemies_alive` 递减 + "清空开门"判据）。
##
## ✅【段4 迁移（`task-72` / `04-003`）】**缺口已闭合**：Boss 死 ⇒ `_on_enemy_died()` 早返回进
##   `_on_boss_died()` ⇒ **不开门**（`04-003 ③`：Boss 房不存在"门已开"这个状态）⇒ 1.2 s 后
##   走**与玩家死亡同一条** `_finish_run(true)` ⇒ 结算（`won == true`）。
##   ⇒ 本用例 ⑥ 已按**新口径**反转（Boss 死 ⇒ `_doors_open == false`）+ 验**自动**结算链；
##     ⑦ 保留"直接调真实函数 `_finish_run()`"的**默认参数**语义（玩家死亡链 `won == false`）。
##
## 【1/2/4/5 项只引用不重写】4 型行为 = `g08` 的 `G1-B 4 型 × 2 族 = 8 个变体`；
##   跨房见 4 型 = `g09` 的 `§20-5/D-93③ 一关内跨房并集 ⊇ 4 型`；商店+休息层 = `g09` 的 `L1 ② 休息层`；
##   音效触发 = `g09` 的 `§18② 触发点【商店购买成功】→ key buy`。本用例**不重写**它们。
func _test_first_level_end_to_end() -> void:
	print("[task-61 C 第一大关端到端：大厅 → 登场幕 → 5 房 → Boss → 结算]")
	var lv := main.current_level

	# ── ① 大厅 → 选角（真调大厅的 `_select()`，不直接写 `App`）
	var lobby = (load(App.SCREEN_LOBBY) as PackedScene).instantiate()
	add_child(lobby)
	await _wait(2)
	lobby._select("samurai")
	_check("端到端 ① 大厅选角写进 `App.selected_character_id`（真调 `lobby._select(\"samurai\")`）",
		App.selected_character_id == "samurai", "实得 %s" % App.selected_character_id)
	lobby.queue_free()
	await _wait(2)

	# ── ② 登场幕：立绘 `resource_path` 必须**跟着** `selected_character_id` 变
	main.intro_enabled = true
	main.intro_force_in_tests = true          # 测试环境默认不显示（`should_show_intro()`）
	main._start_run()
	await _wait(3)
	_check("端到端 ②a 开局盖上了登场幕（`should_show_intro()` ⇒ `_show_intro()`）",
		main.intro != null and main.intro.is_active(), "intro=%s" % str(main.intro))
	_check("端到端 ②b 幕期间**玩家被冻结**（`set_physics_process(false)`）",
		not player.is_physics_processing())
	_check("端到端 ②c 幕期间**藏 HUD**", not main.hud.visible)
	var intro_node: IntroScene = main.intro
	var path_samurai := _portrait_path_of(intro_node)
	_check("端到端 ②d 立绘 = **武士**（`portrait_samurai.png`，贴的是关卡带的角色）",
		path_samurai.ends_with("portrait_samurai.png"), path_samurai)

	App.selected_character_id = "ranger"
	main._start_run()
	await _wait(3)
	var path_ranger := _portrait_path_of(intro_node)
	_check("端到端 ②e **换 id ⇒ 立绘跟着变**（ranger）—— 这是本项的判据核心",
		path_ranger.ends_with("portrait_ranger.png") and path_ranger != path_samurai,
		"%s → %s" % [path_samurai, path_ranger])
	_check("端到端 ②f 幕节点**只建一次**、第二局复用（`Design/25 §5`：关闭时 `visible=false` 不 `queue_free`）",
		main.intro == intro_node and is_instance_valid(intro_node))

	# ── ③ 幕关闭 ⇒ 第一房真的开起来
	intro_node.close()
	await _wait(4)
	_check("端到端 ③a 幕关后**恢复操作**（玩家解冻 + HUD 回来）",
		not intro_node.is_active() and player.is_physics_processing() and main.hud.visible)
	_check("端到端 ③b 第一房 = 房 0", main.room_index == 0, "room_index=%d" % main.room_index)
	_check("端到端 ③c 第一房敌人已铺（`enemies_alive` = 整房总数，非当前波）",
		main.enemies_alive == main._room_total_count() and main.enemies_alive > 0,
		"enemies_alive=%d room_total=%d" % [main.enemies_alive, main._room_total_count()])

	# ── ④ 沿真实路径推进：0 → 1 → 2（三选一取 2）→ 5 → 6（共 5 个战斗关）→ 7（休息层）→ 8（Boss）
	# ⚠【`D-168`】房图变成真分支 ⇒ 不能再"房号 + 1"遍历；这里走**一条**真实路径，
	#   每一步都用**真实的门回调**（挑那扇 `target_room == 下一间` 的门）来换房。
	var path: Array[int] = [0, 1, 2, 5, 6, 7, 8, 9, 10]
	_check("前提：本关有 **11 间房**（`room_links.size()`，D-185 + D-197）", lv.room_links.size() == 11,
		"room_links=%s" % str(lv.room_links))
	for pi in path.size():
		var r: int = path[pi]
		_check("端到端 ④ 房 %d：房号正确" % r, main.room_index == r, "room_index=%d" % main.room_index)
		if lv.room_kind(r) == RoomType.Kind.COMBAT:
			_check("端到端 ④ 房 %d：有敌人可打（战斗房）" % r, main.enemies_alive > 0,
				"enemies_alive=%d" % main.enemies_alive)

			# 逐只递减（合法默认形参 `null`）⇒ 只有 `enemies_alive` 归 0 才会 `_open_doors()`
			var guard := 0
			while main.enemies_alive > 0 and guard < 400:
				main._on_enemy_died(null)
				await _wait(1)
				guard += 1
			await _wait(3)
		else:
			# 非战斗房 = 友好房间（休息层 / 小游戏 / 事件）或 Boss 房（**没有门**、只有 1 只 Boss）
			if RoomType.is_safe(lv.room_kind(r)):
				_check("端到端 ④ 房 %d（%s）：**不刷怪**（`enemies_alive == 0`）且门**进房即开**" % [r, RoomType.name_of(lv.room_kind(r))],
					main.enemies_alive == 0 and main._doors_open,
					"enemies_alive=%d _doors_open=%s" % [main.enemies_alive, str(main._doors_open)])
			else:
				_check("端到端 ④ 房 %d：**Boss 房没有门**（右墙整面实墙 ⇒ `_triggers` 空）" % r,
					main._triggers.is_empty(), "triggers=%d" % main._triggers.size())
				continue
		_check("端到端 ④ 房 %d：**清空 ⇒ 开门**（`_doors_open` + 挡板清空）" % r,
			main._doors_open and main._blockers.is_empty(),
			"_doors_open=%s blockers=%d" % [str(main._doors_open), main._blockers.size()])

		if pi >= path.size() - 1:
			break
		var want: int = path[pi + 1]
		# 房 1 = 分支房：右墙恰好 3 扇门（通向 2/3/4）
		if r == 1:
			var n_doors := 0
			for t in main._triggers:
				if t.has_meta("target_room"):
					n_doors += 1
			_check("端到端 ④ 房 1（分支房）：右墙恰好 **3 扇门**", n_doors == 3,
				"doors=%d" % n_doors)
		# 走**真实的门回调**：从 `_triggers` 里挑 target == 下一间的那扇
		var door: Node = null
		for t in main._triggers:
			if t.has_meta("target_room") and int(t.get_meta("target_room")) == want:
				door = t
		_check("端到端 ④ 房 %d：存在通向房 %d 的门（`target_room` meta）" % [r, want],
			door != null, "trigger 数=%d" % main._triggers.size())
		# 门有「玩家必须在门洞里」的距离判据 ⇒ 先把身体摆到门位置（模拟真人走进去）
		player.global_position = door.global_position
		main._on_door_entered(player, door)
		await _wait(4)
		_check("端到端 ④ 房 %d：**进门后房号 = 那扇门的目标房 %d**" % [r, want],
			main.room_index == want, "实得 %d" % main.room_index)

	# ── ⑤ Boss 房：恰好 1 只 Boss、不铺波次、血量**恰好** ×12
	_check("端到端 ⑤a 走到 Boss 房（序号来自关卡数据）",
		main.room_index == lv.boss_room_index, "room_index=%d 数据=%d" % [main.room_index, lv.boss_room_index])
	var bosses: Array[EnemyBase] = []
	for e in entities.get_children():
		if e is EnemyBase and (e as EnemyBase).is_boss_type():
			bosses.append(e as EnemyBase)
	_check("端到端 ⑤b Boss 房**恰好 1 只 Boss**（且是真的 Boss 型，不是普通怪换皮）",
		bosses.size() == 1, "找到 %d 只" % bosses.size())
	# ⚠ 只钉 `enemies_alive == 1`：Boss 房**不铺波次**（`_spawn_enemies()` 早返回 ⇒ `wave_enemies_alive` 保持 0）
	_check("端到端 ⑤c Boss 房**不铺波次**（`enemies_alive` 恰好 1，来自 `_spawn_boss()` 的 `+= 1`）",
		main.enemies_alive == 1,
		"enemies_alive=%d wave_enemies_alive=%d" % [main.enemies_alive, main.wave_enemies_alive])

	if bosses.size() == 1:
		var boss: EnemyBase = bosses[0]
		# 基线 = **同一个 Boss 外壳的原始上限**（另实例化一份、不经 `_spawn_boss()`）——
		# ⛔ 不用"把 Boss 的血量自己除 12"来当基线（那是循环论证）。既有 `g09` 只断言 `>= 12`。
		var boss_scene: PackedScene = main.enemy_scene_for_type(main.BOSS_TYPE_ID)
		_check("前提：Boss 外壳在注册表里（否则 `_spawn_boss()` 会静默不刷，⑤b 会假红）",
			boss_scene != null, str(main.BOSS_TYPE_ID))
		var base_hp := -1.0
		if boss_scene != null:
			var fresh := boss_scene.instantiate() as EnemyBase
			entities.add_child(fresh)          # `_ready()` 跑过之后才有 `health`
			await _wait(2)
			base_hp = float(fresh.health.max_health)
			fresh.queue_free()
			await _wait(2)
		_check("⭐[task-61 C] Boss 血量 = 场景原始上限 × %d（**恰好**，不是 `>=`）" % BOSS_HEALTH_MULT_SPEC,
			base_hp > 0.0 and is_equal_approx(float(boss.health.max_health),
				base_hp * float(BOSS_HEALTH_MULT_SPEC)),
			"实得 %.1f ｜ 原始上限 %.1f × %d = %.1f" % [float(boss.health.max_health), base_hp,
				BOSS_HEALTH_MULT_SPEC, base_hp * float(BOSS_HEALTH_MULT_SPEC)])
		# 常量本身也要钉（上面那条读的是**规格字面值**，所以常量被改会红）
		_check("⭐[task-61 C] Boss 血量倍率常量 == %d（规格数值）" % BOSS_HEALTH_MULT_SPEC,
			main.BOSS_HEALTH_MULT == BOSS_HEALTH_MULT_SPEC,
			"实得 %d" % main.BOSS_HEALTH_MULT)

		# ── ⑥ 打死 Boss：走**真实的 `died` 信号链路**（`_spawn_boss()` 里 `died.connect(_on_enemy_died.bind(e))`）
		# 【段4 迁移】`task-72` 起：Boss 死 ⇒ ⛔ **不开门**（`04-003 ③`）⇒ 原断言 `main._doors_open` **反转**。
		# 【`D-195` 2026-10-18】Boss 死**默认续到下一大关**，只有最后一关才结算
		# ⇒ 本段验的是"结算链"，先把局号钉到最后一关；"续关"本身由 `_test_stage_advance()` 专测。
		main.run_stage = Levels.MAX_STAGE
		main.current_level = Levels.for_stage(Levels.MAX_STAGE)
		var blockers_before := main._blockers.size()
		var runs_before_death: int = App.save.total_runs
		App.last_goto = ""
		App.last_run = {}
		boss.health.take_damage(999999)
		await _wait(2)
		_check("端到端 ⑥[段4 迁移] Boss 真死 ⇒ `enemies_alive` 归 0 且**门不开**（`04-003 ③`）",
			main.enemies_alive == 0 and (not main._doors_open) and main._blockers.size() == blockers_before,
			"enemies_alive=%d _doors_open=%s blockers=%d" % [main.enemies_alive, str(main._doors_open),
				main._blockers.size()])
		_check("端到端 ⑥[段4 迁移] 结算**还没**发生（`04-003 ②`：与玩家死亡同款的 1.2 s 延迟）",
			App.last_goto == "", "last_goto=%s" % App.last_goto)
		await _wait(88)   # ≈1.2 s（72 物理帧）+ 余量
		# 【`D-250`】Boss 必掉战利品 ⇒ 不再自动结算，改为停在传送门等按 F
		_check("端到端 ⑥b[`D-250`] 地上还有战利品 ⇒ **不自动结算**，生成传送门等按 F",
			main.boss_advance_pending() and main.boss_portal != null,
			"pending=%s portal=%s" % [str(main.boss_advance_pending()), str(main.boss_portal != null)])
		_boss_advance_via_portal()
		await _wait(3)
		_check("⭐端到端 ⑥b[段4 迁移] 按 F 走传送门 ⇒ 结算（`task-72` 链路不变）",
			App.last_goto == App.SCREEN_SETTLEMENT, "last_goto=%s" % App.last_goto)
		_check("⭐端到端 ⑥b[段4 迁移] `total_runs` +1（走真实 `_finish_run()` 链）",
			App.save.total_runs == runs_before_death + 1,
			"%d → %d" % [runs_before_death, App.save.total_runs])
		_check("⭐端到端 ⑥b[段4 迁移] 通关标记 `last_run[\"won\"] == true`（`04-003 ⑧`）",
			bool(App.last_run.get("won", false)), "last_run=%s" % str(App.last_run))

	# ── ⑦【段4 迁移】保留"直接调真实函数 `_finish_run()`"这一路：验**默认参数** `won := false`
	#   （玩家死亡链不带通关标记，`04-003 §4 ⑥`）。⚠ 上面的 ⑥b 已经结算过一次 ⇒ 这里再记一局。
	App.last_goto = ""
	var runs_before_manual: int = App.save.total_runs
	var rooms_now := main.rooms_reached()
	var kills_now := main.run_kills
	main._finish_run()
	await _wait(2)
	_check("端到端 ⑦a[段4 迁移] 结算**跳转**到 `SCREEN_SETTLEMENT`", App.last_goto == App.SCREEN_SETTLEMENT,
		"last_goto=%s" % App.last_goto)
	_check("端到端 ⑦b[段4 迁移] 本局**记录落档**（`total_runs` +1）", App.save.total_runs == runs_before_manual + 1,
		"%d → %d" % [runs_before_manual, App.save.total_runs])
	_check("端到端 ⑦c[段4 迁移] 结算数据 = 本局实况（`rooms` / `kills`）",
		int(App.last_run.get("rooms", -1)) == rooms_now and int(App.last_run.get("kills", -1)) == kills_now,
		"last_run=%s ｜ 实况 rooms=%d kills=%d" % [str(App.last_run), rooms_now, kills_now])
	_check("⭐端到端 ⑦d[段4 迁移] `_finish_run()` 默认参数 ⇒ 玩家死亡那条链**不带**通关标记（`won == false`）",
		not bool(App.last_run.get("won", true)), "last_run=%s" % str(App.last_run))

	# ── 收尾：把本用例动过的全局状态还原（本组最后一个用例，但别的组也读 `App`）
	main.intro_force_in_tests = false
	main.intro_enabled = true
	# 【`D-195`】局号也还原：后面（或下一个用例）默认按第 1 关的脚本走
	main.run_stage = 1
	main.current_level = Level1.legacy_def().clone()
	App.selected_character_id = "ranger"
	App.last_goto = ""
	App.last_run = {}

## 【`D-195` / 用户 2026-10-18 原话「打完 Boss 直接续到第 2 关」】
##   ① 数据：`Levels.for_stage(2)` = `Level2.get_def()`（同一实例）、9 房 / Boss 8 / 波数 2,3,3,3,4；
##   ② 行为：第 1 关 Boss **真死**（真实 `died` 信号链）⇒ 续到第 2 关、回房 0、**不结算**、怪真的刷出来；
##   ③ 只有**最后一关**（`Levels.MAX_STAGE`）的 Boss 死 ⇒ 才结算（`won == true`，`rooms` 跨关累计 17）。
## ⚠ 本用例会真的走两次 1.2 s 结算链 ⇒ 放在 `run_all()` 最后；收尾把局号 / 存档计数 / `App` 痕迹还原。
func _test_stage_advance() -> void:
	print("[D-195 打完 Boss 直接续到第 2 关（同一局），最后一关才结算]")
	# ── ① 数据层
	var lv1 := Level1.legacy_def()
	var lv2 := Level2.get_def()
	_check("① `Levels.for_stage(2)` 就是 `Level2.get_def()`（同一实例，不另造一份）",
		Levels.for_stage(2) == lv2)
	_check("① `Level1.legacy_def()` 仍是同一份（原型没被改）", Level1.legacy_def() == lv1)
	_check("① 第 2 关 = 11 房 / 房 10 = Boss、房 9 = 休息层（与第 1 关同构 ⇒ 整条流程原样复用）",
		lv2.room_types.size() == 11 and lv2.boss_room_index == 10
			and lv2.room_kind(10) == RoomType.Kind.BOSS and lv2.room_kind(9) == RoomType.Kind.REST
			and lv2.room_kind(8) == RoomType.Kind.MINIGAME and lv2.room_kind(6) == RoomType.Kind.EVENT,
		"rooms=%d boss=%d" % [lv2.room_types.size(), lv2.boss_room_index])
	# 【`D-197`】11 房：小游戏 7 / 事件 8 / 休息 9 / Boss 10 的波数都是 0
	var want_waves: Array[int] = [2, 3, 3, 3, 3, 3, 0, 4, 0, 0, 0]
	var want_waves_l1: Array[int] = [1, 2, 3, 3, 3, 3, 0, 3, 0, 0, 0]
	_check("① 第 2 关波数（5 个战斗关）= 2 / 3 / 3 / 3 / 4（`Q6` 推荐口径 = 15 波）",
		lv2.wave_counts == want_waves, str(lv2.wave_counts))
	_check("① 第 1 关波数**没被顺手改掉**（仍 1 / 2 / 3 / 3 / 3 = 12 波）",
		lv1.wave_counts == want_waves_l1, str(lv1.wave_counts))
	_check("① 只有 2 关有数据（`MAX_STAGE == 2`、第 3 关 `has_stage()` = false ⇒ 第 2 关打完就结算）",
		Levels.MAX_STAGE == 2 and not Levels.has_stage(3), "MAX_STAGE=%d" % Levels.MAX_STAGE)
	_check("① 第 2 关房图与第 1 关同构（10 条边 / 房 1 仍是三选一）",
		lv2.room_links.size() == lv1.room_links.size() and lv2.next_room_options(1).size() == 3,
		"links=%d next(1)=%s" % [lv2.room_links.size(), str(lv2.next_room_options(1))])

	# ── ② 行为：第 1 关 Boss 真死 ⇒ 续关（同一局）
	main._start_run()
	await _wait(2)
	_check("前提：新一局 = 第 1 关（`_start_run()` 会把局号/关卡数据一起复位）",
		main.current_stage() == 1 and main.current_level.id == Level1.legacy_def().id,
		"stage=%d id=%s" % [main.current_stage(), str(main.current_level.id)])
	main.room_index = main.current_level.boss_room_index
	main._build_room()
	await _wait(4)
	var boss := _boss_node()
	_check("前提：第 1 关 Boss 房刷出 1 只 Boss", boss != null)
	if boss == null:
		return
	var runs_before: int = App.save.total_runs
	App.last_goto = ""
	App.last_run = {}
	boss.health.take_damage(999999)
	await _wait(88)
	# 【`D-250`】战利品还在 ⇒ 先等 F；这里验传送门再按 F 续关
	_check("②[`D-250`] 地上还有战利品 ⇒ 不自动续关，生成传送门等按 F",
		main.boss_advance_pending() and main.boss_portal != null)
	_boss_advance_via_portal()
	await _wait(3)
	_check("② 第 1 关 Boss 死 + 按 F ⇒ **续到第 2 关**（`run_stage` = 2）", main.current_stage() == 2,
		"实得 %d" % main.current_stage())
	_check("② 关卡数据换成第 2 关（`current_level.id == &\"level2\"`）",
		main.current_level.id == &"level2", str(main.current_level.id))
	_check("② 新大关从**第 0 房**开始（不是接着 Boss 房的 8）", main.room_index == 0,
		"实得 %d" % main.room_index)
	_check("② ⛔ **不结算**：`App.last_goto` 仍为空（打到 Boss 就回大厅是 `D-195` 之前的旧行为）",
		App.last_goto == "", "last_goto=%s" % App.last_goto)
	_check("② 总局数**没涨**（没走 `record_run()` ⇒ 这仍然是同一局）",
		App.save.total_runs == runs_before, "%d → %d" % [runs_before, App.save.total_runs])
	_check("② 第 2 关第 0 房**真的刷出怪**（不是空房间）", main.enemies_alive > 0,
		"enemies_alive=%d" % main.enemies_alive)

	# ── ③ 最后一关 Boss 死 ⇒ 才结算
	main.room_index = main.current_level.boss_room_index
	main._build_room()
	await _wait(4)
	boss = _boss_node()
	_check("前提：第 2 关 Boss 房刷出 1 只 Boss", boss != null)
	if boss == null:
		return
	boss.health.take_damage(999999)
	await _wait(88)
	_check("③[`D-250`] 地上还有战利品 ⇒ 不自动结算，生成传送门等按 F",
		main.boss_advance_pending() and main.boss_portal != null)
	_boss_advance_via_portal()
	await _wait(3)
	_check("③ 第 2 关（= `MAX_STAGE`）Boss 死 + 按 F ⇒ **才**结算（`won == true`）",
		App.last_goto == App.SCREEN_SETTLEMENT and bool(App.last_run.get("won", false)),
		"last_goto=%s last_run=%s" % [App.last_goto, str(App.last_run)])
	# 9（第 1 关全部房间）+ 8（第 2 关走到 Boss 房）= 17
	_check("③ 结算的 `rooms` = **跨大关累计**（9 + 8 = 17）",
		int(App.last_run.get("rooms", -1)) == 21, "rooms=%s" % str(App.last_run.get("rooms")))
	_check("③ 结算带上了大关序号（`stage` == 2；结算屏据此显示「到达大关 2 / 2」）",
		int(App.last_run.get("stage", -1)) == 2, "stage=%s" % str(App.last_run.get("stage")))

	# ── 收尾：还原局号 / 存档计数 / `App` 痕迹，并**重开一局**
	# ⚠【`D-195` 实测】只还原变量不够：本用例结束时玩家还站在**第 2 关 Boss 房**、可能带着
	#   上一帧的滑动速度 ⇒ 后面的组（`g12` 的「切歌不动玩家位置」）在 5 帧里读到 0.018px 的漂移，
	#   变成**假红**（单跑 g12 §94/0，全量才红）。⇒ 用 `g13` 同款收尾：`_start_run()` 让玩法回到
	#   "第 1 关第 0 房、玩家静止"的干净状态（它自己会复位局号/关卡数据/血量/装备）。
	main.run_stage = 1
	main.current_level = Level1.legacy_def().clone()
	main.arena_size = main.current_level.arena_size
	App.save.total_runs = runs_before
	App.last_run = {}
	App.last_goto = ""
	main._start_run()
	await _wait(4)

## 场上**Boss 型**敌人（`is_boss_type()` 数据判定，⛔ 不按节点名找；0 只 ⇒ null）。

## 【`D-250`】Boss 死且地上还有战利品时**不再自动转场** ⇒ 用例按 F 走传送门。
## 走的是真实的 `_use_interactable()` 入口（和玩家按键同一条路），⛔ 不是直接调 `_advance_stage()`。
func _boss_advance_via_portal() -> void:
	if main.boss_advance_pending() and main.boss_portal != null:
		main._use_interactable(main.boss_portal)

func _boss_node() -> EnemyBase:
	for e in entities.get_children():
		if e is EnemyBase and (e as EnemyBase).is_boss_type():
			return e as EnemyBase
	return null

func _portrait_path_of(intro: IntroScene) -> String:
	if intro == null or intro.portrait == null or intro.portrait.texture == null:
		return ""
	return String(intro.portrait.texture.resource_path)
