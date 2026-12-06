class_name Levels
extends RefCounted

## ============================================================================
## 关卡注册表：**大关序号 → 关卡数据**（`D-195`，2026-10-18 用户口径）
## ============================================================================
##
## 【为什么有这个文件】用户 2026-10-18 裁决「打完 Boss 直接续到第 2 关」⇒ 一局里会出现
## **多个 `LevelDef`**。`game.gd` 只调本文件的 `for_stage()`，⛔ 不写 `if stage == 2:` ——
## 加第 3 关时"新建 `level3.gd` + 这里补一行 + `MAX_STAGE` +1"，`game.gd` 一个字都不用改。
##
## 【为什么现在只有 2 关】第 3 关起没有数据（`.team/NIGHT_QUESTIONS.md` **Q6**：第二大关的
## 主题/敌人族/波数只是"推荐默认"，尚未定稿；第三关连推荐都没有）⇒ `MAX_STAGE = 2`：
## **打完第 2 关 Boss 才结算**。⚠ 这个常量同时是 `game.gd::_on_boss_died()` 的分叉判据
## （`current_stage() < Levels.MAX_STAGE` ⇒ 续关，否则结算）。
##
## 【实例语义】`for_stage()` 返回**该关的唯一实例**（`Level1/Level2.get_def()` 有缓存）——
## 测试拿到的就是游戏在用的那一份（与 `Level1._cached` 同一条纪律）。⛔ 不要在调用方改它；
## 要变异检查请用 `LevelDef.clone()`。

## 现有数据的最后一大关（⚠ 改这里 = 改"一局打到第几关才结算"）。
const MAX_STAGE: int = 2

## 第 `stage` 大关的关卡数据。越界**夹取**：`< 1` ⇒ 第 1 关；`> MAX_STAGE` ⇒ 最后一关。
## ⚠ 夹取不是"兜底随便给一份"：`game.gd::current_stage()` 也有同一套下限夹取，
##   两处上限/下限必须一致，否则"打到第 3 关"会在数据侧悄悄变成第 2 关而流程侧不结算。
static func for_stage(stage: int) -> LevelDef:
	if stage <= 1:
		return Level1.get_def()
	if stage >= MAX_STAGE:
		return Level2.get_def()
	return Level1.get_def()

## 这个关号**有没有数据**（`false` ⇒ 玩法上不该走到它）。
static func has_stage(stage: int) -> bool:
	return stage >= 1 and stage <= MAX_STAGE
