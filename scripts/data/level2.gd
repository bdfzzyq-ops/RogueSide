class_name Level2
extends RefCounted

## ============================================================================
## 第二（大）关的参数（`D-195`，2026-10-18 用户口径「打完 Boss 直接续到第 2 关」）
## ============================================================================
##
## 【文件的唯一职责】给出 `LevelDef` 的**第 2 关取值**，⛔ 不做任何逻辑
## （与 `level1.gd` 同一个形状：`game.gd` 生成房间时读它，`tests/groups/g11_level_data.gd` 断言它）。
##
## 【房图 = 与第 1 关同构】9 间、房 1 右墙三选一、休息层 7、Boss 房 8：
##   房号:      0      1        2 3 4        5      6        7        8
##   类型:    战斗    战斗     战斗×3       战斗    战斗     休息层    Boss
##   波数:      2      3        3 3 3        3      4        —        —
##   连接:    0→1    1→[2,3,4] 2/3/4→5     5→6     6→7      7→8      8→-1（终点）
## ⇒ 一局在第 2 关**恰好 5 个战斗关**、波数 **2 / 3 / 3 / 3 / 4 = 15 波**
##   （第 1 关是 1 / 2 / 3 / 3 / 3 = 12 波）。
##
## 【"同族强化"的边界（⚠ 只做到这里，别脑补数值）】`.team/NIGHT_QUESTIONS.md` **Q6** 的推荐
## 口径是"**石墙主题 + 同族强化**"。本轮落地的是**能落地的两半**：
##   ① **同族**：敌人名单仍是哥布林 4 型（`warrior/archer/mage/shaman`）+ 哥布林王（Boss）
##      ⇒ `game.gd` 不用换名单，皮肤/族属/掉落全部沿用（`D-190` 的哥布林族属伤害管线照旧生效）；
##   ② **强化 = 波数上调**（2/3/3/3/4，见上）—— 这是**结构**上的加压，不掺改数值。
## ⛔ **没做**：敌人血量/伤害的关卡倍率。设计侧还没给值（`Design/19` 只写了"同族强化"四个字），
##   自造倍率会把"第 2 关难度"这件事锁死在一个没人拍板的数上 ⇒ 留待 Q6 定稿。
##
## 【石墙主题】`Palette.STAGE_TERRAIN` 已有第 2 行（`stage_color(2, key)`），但 `Design/22 §6`
## 明写**具体色值未定** ⇒ 该行现在与第 1 关**逐位相同**（不自造颜色）。美术给值后只改 `palette.gd`
## 那一行，本文件与 `game.gd` 一个字都不用动。

static var _cached: LevelDef = null

## 取第 2 关的定义（首次调用构造，之后返回同一实例）。
static func get_def() -> LevelDef:
	if _cached == null:
		_cached = _make()
	return _cached

static func _make() -> LevelDef:
	var d := LevelDef.new()
	d.id = &"level2"
	# 单屏房间尺寸与第 1 关相同：`Design/19 §3.4` 没有"每关不同场地尺寸"这一条，
	# 而镜头 limit / 房间图 / 敌人生成点全是按 `arena_size` 算的 ⇒ 换尺寸属于新规格，不在本轮。
	d.arena_size = Vector2(864.0, 544.0)
	d.boss_room_index = 10
	# 掩体规则沿用第 1 关（石墙主题只影响**配色**，不影响"几根、多大" ⇒ `Design/22` 只管颜色）
	d.pillar_count_min = 2
	d.pillar_count_max = 4
	d.pillar_size_min = 2
	d.pillar_size_max = 3
	d.pillar_gap_tiles = 3.0
	# 与第 1 关**同构**的房图（11 房 / 房 1 三选一 / 精英 5 / 恶魔 6 / 小游戏 8 / 休息层 9 / Boss 10）
	d.room_links = [
		1,
		[2, 3, 4],
		5,
		5,
		5,
		6,
		7,
		8,
		9,
		10,
		-1,
	]
	# 【`D-207` 用户口径】第二大关 = **沙漠 / 木乃伊系列 / Boss 沙漠死神**
	# ⚠ 与第 1 关"同族强化"的口径**作废**：敌人换族，不再复用哥布林 4 型。
	d.enemy_roster = [&"mummy_warrior", &"mummy_archer", &"mummy_priest"]
	d.boss_type_id = &"desert_reaper"
	d.elite_room_index = 5
	# 【`D-217`】房 6 = 恶魔（**紧跟在精英房 5 之后**，E43）；原战斗房 6 挪到 7，小游戏挪到 8
	d.room_types = [
		RoomType.Kind.COMBAT,
		RoomType.Kind.COMBAT,
		RoomType.Kind.COMBAT,
		RoomType.Kind.COMBAT,
		RoomType.Kind.COMBAT,
		RoomType.Kind.COMBAT,
		RoomType.Kind.EVENT,
		RoomType.Kind.COMBAT,
		RoomType.Kind.MINIGAME,
		RoomType.Kind.REST,
		RoomType.Kind.BOSS,
	]
	# 【Q6 推荐口径】一局在第 2 关的 **5 个战斗关 = 2 / 3 / 3 / 3 / 4 波**（合计 15 波）
	#（房 2/3/4 三选一共享 3 波；休息层 / Boss 房不参与波次，写 0）
	# 【`D-217`】战斗房 = 0/1/(2|3|4)/5/7 ⇒ 波数 2 / 3 / 3 / 3 / 4；恶魔 6 与小游戏 8 恒 0
	d.wave_counts = [2, 3, 3, 3, 3, 3, 0, 4, 0, 0, 0]
	return d
