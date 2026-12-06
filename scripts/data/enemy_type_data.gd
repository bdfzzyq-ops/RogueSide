class_name EnemyTypeData
extends RefCounted

## ============================================================================
## 敌型数据层（**通用**：不绑任何一族/任何一关）—— `Design/19 §3.4 #3`
## ============================================================================
##
## 【这一层解决什么】原先 `goblin_data.gd::TYPES` 是**全工程唯一一张敌型表**，
## 而且类名把"敌型"绑死在"哥布林"这个**族**上 ⇒ 加第二关时无处可放（`Design/19 §3.2` 第 3 行）。
## 现在拆成两层，**数据形状不变**，只是把"表 + 查询"通用化：
##
##   · `EnemyTypeData`（本文件）= **通用引擎**：一份 `TYPES` 目录 + 全部静态查询。
##     它**不知道**"哥布林"是谁 —— 换一族只需换一份目录。
##   · 族/关实例表（如 `goblin_data.gd`) = **某一关的实例数据**：自己的一份 `TYPES`
##     + 每个静态助手**转发**到本文件 ⇒ 老调用点零改动。
##
## 【为什么目录是"一份"而不是"每关一份"】本文件是**引擎**，需要一份能独立跑通的目录
## （`all_types()` 之类的查询总要读点什么）。族实例表与它**逐字对齐**，
## 由 `tests/auto_test.gd::_test_enemy_type_registry_and_roster()` 用
## **深比较**（字典 + 数组逐元素）钉住 —— 这是"两份会漂移"的**唯一**防线。
## ⚠ 改敌型数值时**两份都要改**（改完那条断开会当场变红，不会静默漂移）。
##
## 【字段契约（每条敌型一条字典）】
##   · `id`        —— 键本身（`StringName`），如 `&"warrior"`
##   · `scene_key` —— 行为外壳名（`"melee"` / `"ranged"`），由 `game.gd` 的
##                    "敌型 → 场景"注册表解析成 `PackedScene`
##   · `skins`     —— **允许的皮肤**（敌型只声明列表、不写颜色：`Design/14 §2.0.1`）
##   · `behavior`  —— 该型的行为**是否已实现**（`task-47` 之后祭祀/法师已是 `true`）
##   · `note`      —— 规格出处 / 未实现时的说明（避免后人以为它是完整敌人）
##   · `is_boss`   —— 是不是 Boss（Boss 有独立出怪规则与体型）
##   · `height`    —— **视觉高**（`Design/14 §6.1④` / `D-89`①：44/40/42/42、Boss 96）
##   · `radius`    —— **运行时受击判定半径真值**（`task-47` / `D-107` 升级；判据 = 直径 ≥ 视觉高）
##   · `name`      —— 显示名
## ⚠ 旧表用的是 `scene` / `boss` 两个**短键名**（`Design/14` 与既有测试都在读），
## 所以本文件**同时接受两种键**（`_scene_key()` / `_is_boss()` 先读新键、再读旧键）——
## 这样"目录逐字搬运"与"字段名通用化"可以同时成立，不需要改任何既有数据。

## 变体画布统一 48×48（`Design/14 §1`）。
## ⚠ 这是**族实例**的常量；本文件给的是引擎默认值，族表可以有自己的同名字段。
const CANVAS: Vector2i = Vector2i(48, 48)

## ---------------------------------------------------------------- 编成类别（`Design/20 §1.0`）
## 【与"外壳"（`scene_key`）的区别 —— 这是两件事，不能互相推导】
##   · `scene_key` = **行为/场景外壳**（决定复用哪个 `.tscn` 与哪套 AI）；
##   · `role`      = **编成类别**（决定它在 6:4 / 3:7 的**哪个名额池**里）。
## ⚠ **唯一差异点是 `shaman`**：`scene = "ranged"` 但 `role = "special"`。
## ⇒ 编成分池**只能**读 `role`，**不许**读 `scene_key`（否则祭祀会被算进远程名额，
##   与 `D-111`①「祭祀不与射手/法师同算」直接冲突）。
const ROLE_MELEE: String = "melee"
const ROLE_RANGED: String = "ranged"
const ROLE_SPECIAL: String = "special"

## 某一型的**编成类别**。Boss 等没有 `role` 的型返回空串（≠ 任何池 ⇒ 不会被抽中）。
static func role_of(type_id: StringName) -> String:
	return String(TYPES.get(type_id, {}).get("role", ""))

## 敌型目录：`id → {name, height, radius, skins, scene_key|scene, behavior, note, is_boss|boss}`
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
	# 【用户 2026-10-19 口径】第二大关 = **沙漠主题 + 木乃伊系列小怪 + 沙漠死神 Boss**。
	# ⚠ 行为脚本**不改**：木乃伊战士 = 近战、弓手 = 远程、祭司 = 祭祀（治疗引导）
	#   ⇒ 直接在 `game.gd::ENEMY_SCENE_REGISTRY` 里按**敌型 id** 精确命中已有场景
	#   （`Design/19 §3.3` "第二关复用行为脚本，只换素材/数值"）。
	# ⚠ 皮肤只有 `yellow` 一族：木乃伊没有第二套换色素材（`Design/14 §2.0.1` 一个族就够）。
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

## 全部敌型 id（**顺序稳定**：目录声明顺序，便于开发者模式分行摆放与测试断言）。
static func all_types() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in TYPES:
		out.append(k)
	return out

## 某敌型允许的皮肤（**皮肤与敌型解耦的接口**：敌型只声明列表，不写颜色）
static func skins_for(type_id: StringName) -> Array:
	return TYPES.get(type_id, {}).get("skins", [])

## `variant_id = "<type>_<skin>"`（与素材目录名一致）
static func variant_id(type_id: StringName, skin: StringName) -> StringName:
	return StringName("%s_%s" % [type_id, skin])

## 全部**普通**变体（**顺序稳定**）。
## ⚠ **Boss 不算"普通变体"**：它有自己的出怪规则与体型（96px），
## 混进这个列表会让"开发者模式摆 N 个变体"和"每型素材映射"两条断言失真。
## Boss 变体走 `all_boss_variants()`。
static func all_variants() -> Array[StringName]:
	var out: Array[StringName] = []
	for t in all_types():
		if _is_boss(t):
			continue
		for s in skins_for(t):
			out.append(variant_id(t, s))
	return out

## Boss 变体（开发者模式若想摆 Boss 用这个）
static func all_boss_variants() -> Array[StringName]:
	var out: Array[StringName] = []
	for t in all_types():
		if not _is_boss(t):
			continue
		for s in skins_for(t):
			out.append(variant_id(t, s))
	return out

## 变体 → 敌型（从 `variant_id` 反解，用于取该型的数值/场景）。
##
## ⚠⚠【`task-47` 修掉的**既有 bug**】**必须按**最后一个**下划线切**，不能按第一个：
## `variant_id = "<type>_<skin>"`，而**敌型名自己就含下划线** ——
## `boss_goblin_king_yellow` 按第一个 `_` 切会得到 `"boss"`（**不存在的型**）⇒
## `radius_of("boss")`/`skins_for("boss")` 全部落回默认值（18.0）⇒ **Boss 的判定半径静默取错**。
## 按**最后一个** `_` 切才对：`boss_goblin_king` + `yellow`。
## 【为什么"最后一个"总是安全】皮肤名是**单一标识符**（`yellow` / `deep`，见 `TYPES[*].skins`），
## 本身不含下划线 ⇒ 最后一个 `_` 一定是"型 / 皮肤"的分界。
## 【这个 bug 为什么以前没爆】旧代码从来没有对 Boss 的 `variant_id` 调过 `type_of()`
## ——`_spawn_boss()` 只把 `variant_id` 写进去给方向层取图，没走"按型查表"。
## `task-47` 的 `D-107`（按型设判定半径）+ 祭祀的 `is_boss` 过滤**第一次**真的去查了 ⇒ 当场暴露。
static func type_of(variant: StringName) -> StringName:
	var s := String(variant)
	var idx := s.rfind("_")
	return StringName(s.substr(0, idx)) if idx > 0 else variant

static func skin_of(variant: StringName) -> StringName:
	var s := String(variant)
	var idx := s.rfind("_")
	return StringName(s.substr(idx + 1)) if idx > 0 else &""

## 敌型的**行为外壳名**（`"melee"` / `"ranged"`；`game.gd` 用它在"敌型 → 场景"注册表里取值）。
## 接受 `"scene_key"`（新）与 `"scene"`（旧短键）两种写法。
static func scene_key_of_type(type_id: StringName) -> String:
	return _scene_key(type_id)

## 该**变体**该用哪个行为外壳（`"melee"` / `"ranged"`）
static func scene_key_of(variant: StringName) -> String:
	return scene_key_of_type(type_of(variant))

## 变体显示名；未知敌型回退成 `variant` 本身
static func display_name_of(variant: StringName) -> String:
	return display_name_of_type(type_of(variant), String(variant))

static func display_name_of_type(type_id: StringName, fallback: String = "") -> String:
	return String(TYPES.get(type_id, {}).get("name", fallback))

## 这一型是不是 **Boss**（Boss 有独立的出怪规则与体型）
static func is_boss(type_id: StringName) -> bool:
	return _is_boss(type_id)

## 这一型的行为**是否已实现**（`false` = 只是"素材 + 外壳"，别当能打）
static func behavior_implemented(type_id: StringName) -> bool:
	return bool(TYPES.get(type_id, {}).get("behavior", false))

## 行为未实现时的说明（写清规格在哪，避免后人以为它是完整敌人）
static func behavior_note(type_id: StringName) -> String:
	return String(TYPES.get(type_id, {}).get("note", ""))

static func height_of(type_id: StringName) -> float:
	return float(TYPES.get(type_id, {}).get("height", 32.0))

static func radius_of(type_id: StringName) -> float:
	return float(TYPES.get(type_id, {}).get("radius", 18.0))

## ---------------------------------------------------------------- 键名兼容（私有）
## 【为什么要这两个】旧表用 `scene` / `boss` 两个短键名，而通用字段名是
## `scene_key` / `is_boss`。**两种都读** ⇒ 族表可以逐字搬运（零改动），
## 新表可以写通用名，`game.gd` / 测试两边都只调函数、不直接摸键。
static func _scene_key(type_id: StringName) -> String:
	var entry: Dictionary = TYPES.get(type_id, {})
	return String(entry.get("scene_key", entry.get("scene", "melee")))

static func _is_boss(type_id: StringName) -> bool:
	var entry: Dictionary = TYPES.get(type_id, {})
	return bool(entry.get("is_boss", entry.get("boss", false)))
