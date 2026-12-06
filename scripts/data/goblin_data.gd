class_name GoblinData
extends RefCounted

## ============================================================================
## 【第 1 关的敌型**实例表**】哥布林变体数据层（task-42 / G1 · `Design/14 §1/§2/§2.0`）
## ============================================================================
##
## 【`Design/19 §3.4 #3` 拆完之后本文件是什么】本文件**不再**是"全工程唯一敌型表"，
## 而是**某一关的实例数据**（当前 = 第 1 关）：
##   · 通用引擎在 `scripts/data/enemy_type_data.gd`（`class_name EnemyTypeData`）：
##     "敌型 → 数值/皮肤/外壳"的**全部查询逻辑**都在那里，不绑"哥布林"这个名字；
##   · 下面 `const TYPES` 是**第 1 关**的那一份数据，形状一字未改；
##   · 本文件全部静态助手都是**转发**到 `EnemyTypeData` ⇒ **旧调用点零改动**
##     （`Design/14` 的数值表与既有测试都在引用类名 / `TYPES` / 下面这 **14** 个名字）。
## ⚠ **两份 `TYPES` 必须逐字一致**：由 `tests/auto_test.gd::_test_enemy_type_registry_and_roster()`
## 的**深比较**断言钉住（改敌型数值时两份一起改，否则那条断言当场变红，不会静默漂移）。
## ⚠ 第二关不要复制本文件改名字 —— 新加一张**自己的实例表**即可（`§4【建议】`）。
##
## 【变体 = 敌型 × 皮肤】**两者解耦**（`Design/14 §2.0.1` 的明确要求）：
## 敌型只声明 `allowed_skins`（**不硬编码颜色 / 不写死某个皮肤**），皮肤是"同一套行为换配色"。
##
## 【`task-47` 之后哪些行为已接】**祭祀的治疗 / 法师的持续光束都已实现**（各接专属脚本与场景）：
##   · 祭祀 → `scripts/actors/enemy_shaman.gd` + `scenes/enemy_shaman.tscn`（`Design/14 §7`）
##   · 法师 → `scripts/actors/enemy_mage.gd` + `scenes/enemy_mage.tscn`（`Design/14 §8`）
##   ⇒ `TYPES[*].behavior` 对他们**已是 `true`**（不再是"只接壳"）。
## ⚠ **仍属"另立任务"的部分**：`idle/walk/attack`（祭祀/法师另有 `cast`）**多帧 × 8 方向**动画
##   —— `Design/14 §3`（当前靠既有的单帧/方向素材 + 缺帧回退，`cast` 缺帧时回退 `attack`）。
##
## 【方向层】`variant_id = "<type>_<skin>"` 与素材目录名一致：
##   `assets/goblin8dir/<type>_<skin>/<direction>.png`（64 张，48×48 单帧/方向）

## 画布统一 48×48（`Design/14 §1`）
const CANVAS: Vector2i = Vector2i(48, 48)

## 4 型：`id → {名称, 视觉高, **判定半径**, 允许的皮肤, 复用场景}`
## 视觉高 / 判定半径照 `Design/14 §1`（视觉高）/ `§6.1⑤`（判定半径）抄；
## `allowed_skins` 是**数据**，加皮肤只改这一行。
## ⚠ **`radius` 的语义已升级**：`D-107`（用户 2026-10-10）之后它是**运行时受击判定半径真值**
##（由 `enemy_base.gd::apply_type_hurt_radius()` 写进每个实例的 `Hurtbox`，**每实例 `duplicate()`**），
## 不再是"设计侧预留值"。判据 = **判定直径 ≥ 该型本体视觉高** ⇒ 22/20/21/21、Boss 48。
const TYPES: Dictionary = {
	&"warrior": {"name": "哥布林战士", "height": 44.0, "radius": 22.0,
		"skins": [&"yellow", &"deep"], "scene": "melee", "role": "melee", "behavior": true, "note": "近战追击 + 挥砍（已实现）"},
	&"archer": {"name": "哥布林射手", "height": 40.0, "radius": 20.0,
		"skins": [&"yellow", &"deep"], "scene": "ranged", "role": "ranged", "behavior": true, "note": "远程射击（已实现）"},
	# ⚠ 祭祀 / 法师的行为已由 `task-47` 接上（各有专属脚本）；**外壳仍复用** melee/ranged 场景
	# ⚠⚠【`Design/20 §1.0` 的关键一点】**祭祀的 `role` = `special`，而它的 `scene` = `ranged`** ——
	# "编成类别"与"行为外壳"是**两个概念、不能互相推导**（这一处是全表唯一的差异点）。
	# ⛔ 编成分池**不许**按 `scene` 反推（否则祭祀会被算进远程名额，与 `D-111`① 冲突）。
	&"shaman": {"name": "哥布林祭祀", "height": 42.0, "radius": 21.0,
		"skins": [&"yellow", &"deep"], "scene": "ranged", "role": "special", "behavior": true,
		"note": "【task-47】治疗引导（`Design/14 §7`）：找最低血队友（含自己）→ 躲其身后 → 3s/3跳/一轮 30%、5s CD、受击即打断、Boss 无效"},
	# 【task-50】哥布林王（Boss）：**96px**、**单阶段**、两族；⚠ **技能待设计**（用户 2026-10-09 裁决：
	# "boss 技能什么的以后再定"）⇒ 当前**只有一个有威胁的基础动作 = 近战冲撞**（复用 `enemy_melee` 的突刺），
	# 血量显著高于杂兵（见 `game.gd::_spawn_boss()` 的倍数与理由）。
	# ⚠ **Boss 没有 `role`**（不走编成、不走波次，`Design/20 §1.4`）⇒ `role_of()` 对它返回空串。
	&"boss_goblin_king": {"name": "哥布林王", "height": 96.0, "radius": 48.0,
		"skins": [&"yellow", &"deep"], "scene": "melee", "behavior": true, "boss": true,
		"note": "⚠ **技能待设计**：多阶段 / 召唤 / 弹幕 / 弱点（`Design/14 §4` 与用户口径）—— 本轮**只做冲撞**"},
	&"mage": {"name": "哥布林法师", "height": 42.0, "radius": 21.0,
		"skins": [&"yellow", &"deep"], "scene": "ranged", "role": "ranged", "behavior": true,
		"note": "【task-47】站桩蓄力 0.5s → 持续光束 2.0s（每 1.0s 一跳 2 点、判定宽 10/视觉 12）、CD 3.0s；**不可被武器消除**（`DamageKind.LASER`，`Design/14 §8/§9`）"},
	# ---------------------------------------------------------------- 第 2 关：沙漠 / 木乃伊（`D-207`）
	# ⚠ 本表与 `enemy_type_data.gd::TYPES` **逐字一致**（`g09` 深比较钉住）⇒ 两边必须同步改。
	&"mummy_warrior": {"name": "木乃伊战士", "height": 44.0, "radius": 22.0,
		"skins": [&"yellow"], "scene": "melee", "role": "melee", "behavior": true,
		"note": "【D-207】近战追击 + 弯刀挥砍（复用 `EnemyMelee`；素材 8 方向 6 帧）"},
	&"mummy_archer": {"name": "木乃伊弓手", "height": 40.0, "radius": 20.0,
		"skins": [&"yellow"], "scene": "ranged", "role": "ranged", "behavior": true,
		"note": "【D-207】远程射击（复用 `EnemyRanged`；骨弓）"},
	&"mummy_priest": {"name": "木乃伊祭司", "height": 42.0, "radius": 21.0,
		"skins": [&"yellow"], "scene": "ranged", "role": "special", "behavior": true,
		"note": "【D-207】治疗引导（复用 `EnemyShaman`：找最低血 → 躲身后 → 3s/3跳）；`role = special` 同哥布林祭祀"},
	&"desert_reaper": {"name": "沙漠死神", "height": 96.0, "radius": 48.0,
		"skins": [&"yellow"], "scene": "melee", "behavior": true, "boss": true,
		"note": "【D-207】第二关 Boss：胡狼头沙漠死神；行为复用 `EnemyBoss`（冲撞/召唤/丢刀/半血档）—— ⚠ 专属技能待设计"},
}

## 【转发层】下面**全部 14 个**静态助手都只做一件事：把第 1 关的 `TYPES` 交给通用引擎。
## ⚠ **一个都不要删、不要改名**（`Design/14` 与既有测试直接引用它们）。
##
## 【R-1 · 数字口径，一次性钉住免得下一个人再数错】**14 个**，就是这 14 个（顺序 = 本文件声明序）：
##   1 `all_types`  2 `skins_for`  3 `variant_id`  4 `all_variants`  5 `all_boss_variants`
##   6 `type_of`  7 `skin_of`  8 `scene_key_of`  9 `display_name_of`  10 `is_boss`
##   11 `behavior_implemented`  12 `behavior_note`  13 `height_of`  14 `radius_of`
## ⚠ 历史记录里的"**8 个**"是**过期口径**（`roles/code.md §39.4` 记 7 个、`task-44`/`task-50`
## 之后又加了 7 个）⇒ 以本节这 **14** 个为准（`EnemyTypeData` 侧另有 4 个通用新增：
## `scene_key_of_type` / `display_name_of_type` / `_scene_key` / `_is_boss`，**不是**旧引用面）。

static func all_types() -> Array[StringName]:
	return EnemyTypeData.all_types()

## 某敌型允许的皮肤（**皮肤与敌型解耦的接口**：敌型只声明列表，不写颜色）
static func skins_for(type_id: StringName) -> Array:
	return EnemyTypeData.skins_for(type_id)

## `variant_id = "<type>_<skin>"`（与素材目录名一致）
static func variant_id(type_id: StringName, skin: StringName) -> StringName:
	return EnemyTypeData.variant_id(type_id, skin)

## 全部**普通**变体（**4 型 × 2 族 = 8**；顺序稳定，便于开发者模式分行摆放与测试断言）。
## ⚠ **Boss 不算"普通变体"**（`task-50`）：它有自己的出怪规则与体型（96px），
## 混进这个列表会让"开发者模式摆 8 个变体"和"每型素材映射"两条断言失真。
## Boss 变体走 `all_boss_variants()`。
static func all_variants() -> Array[StringName]:
	return EnemyTypeData.all_variants()

## Boss 变体（当前只有哥布林王 × 两族；开发者模式若想摆 Boss 用这个）
static func all_boss_variants() -> Array[StringName]:
	return EnemyTypeData.all_boss_variants()

## 变体 → 敌型（从 `variant_id` 反解，用于取该型的数值/场景）
static func type_of(variant: StringName) -> StringName:
	return EnemyTypeData.type_of(variant)

static func skin_of(variant: StringName) -> StringName:
	return EnemyTypeData.skin_of(variant)

## 该变体该用哪个**行为外壳**（`"melee"` / `"ranged"`）。
## ⚠ `Design/19 §3.4 #3` 之后 `game.gd` **不再**拿它索引 `ENEMY_SCENES`，
## 而是查"敌型 → 场景"注册表（`GameController.enemy_scene_for_variant()`）。
static func scene_key_of(variant: StringName) -> String:
	return EnemyTypeData.scene_key_of(variant)

static func display_name_of(variant: StringName) -> String:
	return EnemyTypeData.display_name_of(variant)

## 【task-50】这一型是不是 **Boss**（Boss 有独立的出怪规则与体型，见 `game.gd::_spawn_enemies()`）
static func is_boss(type_id: StringName) -> bool:
	return EnemyTypeData.is_boss(type_id)

## 【task-44】这一型的行为**是否已实现**（`false` = 只是"素材 + 外壳"，别当能打）
static func behavior_implemented(type_id: StringName) -> bool:
	return EnemyTypeData.behavior_implemented(type_id)

## 行为未实现时的说明（写清规格在哪，避免后人以为它是完整敌人）
static func behavior_note(type_id: StringName) -> String:
	return EnemyTypeData.behavior_note(type_id)

static func height_of(type_id: StringName) -> float:
	return EnemyTypeData.height_of(type_id)

static func radius_of(type_id: StringName) -> float:
	return EnemyTypeData.radius_of(type_id)
