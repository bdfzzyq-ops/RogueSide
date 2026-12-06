class_name RoomType
extends RefCounted

## ============================================================================
## 房间类型（`Design/27-休息层与锻造房规格.md` §1.1；用户裁决 `D-158`）
## ============================================================================
##
## 【为什么要它】第 1 关从"4 个战斗房 + BOSS"改成 **5 间**：
##   `room_index` **0/1/2 = 战斗** · **3 = 休息层**（一间房：商人 + 铁匠 + 奖励箱）· **4 = BOSS**。
## 在这之前"房间类型"是**隐式**的（`game.gd` 里到处是 `for ri in 4` / `room_index == boss_room_index`），
## 没有一处显式数据 ⇒ 加一种房间就得改一堆散落的条件。本文件把类型变成**数据**。
##
## 【值一旦写进 `LevelDef` 就不许改名】`LevelDef.clone()` 与测试的深比较会把它钉住
##（`g11_level_data` 的"改一字段就红"变异测试）⇒ 改名 = 让钉住它的断言全部失去意义。
##
## ⛔ 【**不新增**`combat_ordinal()` / `combat_room_count()`】规格 §1.1 明令禁止：
## 那是 v1"8 间房"设计的产物；本布局下**三个战斗房是连续的 `0/1/2`**、
## 序号**就等于 `room_index`` ⇒ 多一层"战斗序号"映射只会多一处漂移面
##（`wave_count_for()` / `_build_room_waves()` 全都按 `room_index` 取值，这一层必须保持唯一）。

enum Kind {
	COMBAT,   ## 战斗房：刷怪、清空才开门
	REST,     ## 休息层：一只怪都不刷、门进房即开、房内三设施（商人 / 铁匠 / 奖励箱）
	BOSS,     ## BOSS 房：`_spawn_boss()` + 段3/段4 接线（`BOSS_ROOM_INDEX` 仍 = 4）
	MINIGAME, ## 【`D-197`】小游戏房：老虎机（`Design/03` E62/E74），无怪、进房即开门
	EVENT,    ## 【`D-197`】事件房：恶魔祭坛（`Design/03` 03-005），献祭生命上限换一次三选一
	ELITE,    ## 【`D-280`】精英房：和战斗房同流程，但那只怪是精英（`Design/03` E82 中间列 15%）
	TREASURE, ## 【`D-280`】宝箱房：一间房一个宝箱、无怪（锻造房按用户 `D-280` 并回休息层）
}

## 中文名（HUD / 日志 / 断言失败信息用；⛔ 不用它做判据）
static func name_of(kind: int) -> String:
	match kind:
		Kind.REST:
			return "休息层"
		Kind.BOSS:
			return "BOSS 房"
		Kind.MINIGAME:
			return "小游戏房"
		Kind.EVENT:
			return "事件房"
		Kind.ELITE:
			return "精英房"
		Kind.TREASURE:
			return "宝箱房"
		_:
			return "战斗房"

## 是不是"要打的房间"。
## ⚠ BOSS 房**不算** `is_combat`：它的刷怪与开门路径与普通战斗房不同
##（`_spawn_boss()` / `_on_boss_died()`），混在一起判会把 Boss 区也当成普通房。
static func is_combat(kind: int) -> bool:
	## 【`D-280`】精英房也是"要打的房间"：刷怪、清空才开门，只是那只怪带精英词条
	return kind == Kind.COMBAT or kind == Kind.ELITE

## 【`D-283`】Boss 房判定：房图关卡可能有多个 Boss 节点 ⇒ 一律按**房型**判，⛔ 别再比房号。
static func is_boss(kind: int) -> bool:
	return kind == Kind.BOSS

## 是不是"非战斗的友好房间"（进房即开门、一只怪不刷）：休息层 / 小游戏 / 事件。
## ⚠ BOSS 房**不**算：它没有门，且不参与"清空开门"。
static func is_safe(kind: int) -> bool:
	## 【`D-280`】宝箱房也是友好房间：进房即开门、一只怪不刷（只是多一个宝箱）
	return kind == Kind.REST or kind == Kind.MINIGAME or kind == Kind.EVENT or kind == Kind.TREASURE
