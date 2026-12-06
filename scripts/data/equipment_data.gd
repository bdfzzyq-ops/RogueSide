class_name EquipmentData
extends Resource

## ============================================================================
## 装备 / 武器 / 手持物的**实例数据**（`Design/02-角色与成长.md` 02-019 ⑥ + §⑨D）
## ============================================================================
##
## 【三类物品走三条路，别混】
##   `WEAPON` → 直装 `WeaponHolder`（`slot_span[0]` 决定主/副槽），**永远不进背包**
##   `ARMOR`  → `Loadout.slots[slot_id]`（13 部位）+ **只有它能进背包**（`Inventory` 只收 ARMOR）
##   `HELD`   → `Loadout.held_items`（容量 3）；`slot_held` 只是它在 UI 上的入口
##
## 【属性合计口径（§⑨B，程序不得自创）】
##   最终值 = **基础值 × 品质系数 × 套装档位幅度** + **全部加法项（词条 + 局内升级 + 局外加点）**
##   ⚠ 乘法项**永远只有 2 个**：品质、套装。词条值**一律加法**，不吃任何系数；
##     词条数**不参与数值计算**（它只是 `affixes.size()` 的生成规则）。
##
## 【生成规则（§⑨D 末）】基础属性 = **部位池第 1 项、固定 1 条、不随机**；
## 词条 = 从池里再抽 `词条数` 条、**同名不重复、不与基础属性重名**；
## `slot_span.size() > 1`（Boss 件）⇒ 词条上限 **7**、基础属性 **×1.25 / ×1.50**。
##
## ⚠ **数值是"程序侧初值"**：`STAT_POOLS` 是设计侧留白处我按结构填的可用值，
## 设计定稿后**只改这张表**（结构、字段名、合计式都不动）。

enum Category { WEAPON, ARMOR, HELD }

## 品质 6 档系数（§② / 05-001）。**只乘 `base_stats`**。
const RARITY_MULT: Array[float] = [1.00, 1.20, 1.45, 1.75, 2.10, 2.50]
## 品质 → 词条数（§②：0~5 档；Boss 件另有上限 7）
const RARITY_AFFIXES: Array[int] = [0, 1, 2, 3, 4, 5]
## 品质 6 档名（**下标 0~5**）。⚠ 2026-10-09 **`D-62`（用户裁决）**：
## 「就用代码现在的吧……最后六种从低到高是 **普通 精良 高端 史诗 传说 神话**」
## ⇒ **只把下标 2 的「稀有」改成「高端」**，其余五档不动；**数值一律不变**
##（`RARITY_MULT` / `RARITY_AFFIXES` / 各套掉落权重 / 下限 / 阶段上移全部照旧）。
## ⚠ 与 `Design/05-001` 的"粗劣/普通/稀有/高端/罕见/传说"**不再逐字对应**：
## 设计侧的名字是**旧的**，代码这套是**用户确认过的** ⇒ 引用档位时**以本数组为准**。
const RARITY_LABELS: Array[String] = ["普通", "精良", "高端", "史诗", "传说", "神话"]
## 【`D-292`】品质底色：用户 2026-10-24「底色改为灰色，绿色，蓝色，紫色，橙色，红色，现在的有点不够明显」
## ⇒ 六档固定六个**互不相邻的色相**（以前两档都是蓝、两档都在黄橙区，格子里分不出来）。
## ⚠ 仍然全部取自 `Palette`（《美术规范》§六），不新造颜色。
const RARITY_COLORS: Array[Color] = [
	Palette.STEEL_LIGHT,    # 0 普通：灰（低饱和才认成"灰"，STEEL_MID 会被看成蓝）
	Palette.GOBLIN_Y_MID,   # 1 精良：绿
	Palette.PLAYER_MID,     # 2 高端：蓝
	Palette.PORTAL_MID,     # 3 史诗：紫
	Palette.HIT_GOLD,       # 4 传说：橙（HIT_ORANGE 和神话红只差 0.28，分不出来）
	Palette.ENEMY_MID,      # 5 神话：红
]

## 部位属性池（**每个部位的第 1 项就是它的基础属性**，后续项是词条候选）。
## 13 个部位池（§⑨C 的 16 个 id 白名单的子集）。
## 【`D-253`】**第 1 项 = 该部位的基础属性「防御值」**（百分比减伤，用户 2026-10-24：「装备没有基础属性只有套装效果，加入基础属性即防御值」）；
## 第 2~3 项只是词条候选，⛔ 不再当前者用（以前第 1 项是 生命/移速 之类，用户看不出"基础属性"）。
const STAT_POOLS: Dictionary = {
	&"slot_helmet": [["defense", 1.5], ["armor_flat", 1.0], ["luck", 3.0]],
	&"slot_glasses": [["defense", 0.5], ["crit_chance", 3.0], ["pickup_radius", 4.0]],
	&"slot_mask": [["defense", 1.0], ["luck", 2.0], ["armor_flat", 1.0]],
	&"slot_chest": [["defense", 2.0], ["max_health", 2.0], ["max_speed", 4.0]],
	&"slot_hips": [["defense", 1.5], ["max_health", 1.0], ["dash_cooldown", 4.0]],
	&"slot_left_hand": [["defense", 0.75], ["crit_chance", 3.0], ["damage_mult", 3.0]],
	&"slot_right_hand": [["defense", 0.75], ["crit_damage", 8.0], ["damage_mult", 3.0]],
	&"slot_left_arm": [["defense", 0.75], ["ranged_damage_mult", 5.0], ["fire_rate", 4.0]],
	&"slot_right_arm": [["defense", 0.75], ["damage_mult", 4.0], ["accuracy", 4.0]],
	&"slot_left_leg": [["defense", 1.0], ["dash_cooldown", 5.0], ["max_health", 1.0]],
	&"slot_right_leg": [["defense", 1.0], ["dash_cooldown", 5.0], ["max_health", 1.0]],
	&"slot_left_foot": [["defense", 1.0], ["dash_cooldown", 6.0], ["luck", 2.0]],
	&"slot_right_foot": [["defense", 1.0], ["dash_cooldown", 6.0], ["luck", 2.0]],
}

## 实例唯一 id 的发号器（§⑨D：**运行时**用，⑦ 为将来存档预留）。
## ⚠ 用**自己的**发号器，不用 `instance_id()`（那个是引擎内存地址，不保证稳定/可序列化）。
static var _next_item_uid: int = 1

## 定义 id（如 `proto_slot_helmet_2`；正式物品定义表还没落地）
@export var id: String = ""
@export var display_name: String = ""
## `Category`：WEAPON / ARMOR / HELD
@export var category: int = Category.ARMOR
## **占用的槽 id 集合**（唯一占用表达；普通件 1 个、Boss 件 2~3 个）
@export var slot_span: Array[StringName] = []
## 主槽（= `slot_span[0]`）的缓存，便于界面/索引；**必须与 `slot_span[0]` 一致**（§⑨D）
@export var slot_id: StringName = &""
## 空串 = 不参与套装
@export var set_id: String = ""
## 锻造件不触发套装（05-005 E37）
@export var forged: bool = false
## 0~5，对齐 05-001 六档
@export var rarity: int = 0
## `stat_id → float`（按部位池第 1 项，固定 1 条）
@export var base_stats: Dictionary = {}
## `[{ "id": String, "value": float }]`，长度 = 品质词条数（Boss 件 ≤ 7）
@export var affixes: Array = []
## v1 允许为空 ⇒ 用 `icon_placeholder` 色块 + 品名首字占位
@export var icon: Texture2D = null
@export var icon_placeholder: Color = Palette.TERRAIN_MID
## 实例唯一 id（§⑨D）
@export var item_uid: int = 0
## 【`D-294`】物品级特效 id（空串 = 无特效）。与套装档位效果（`ArmorSet.tiers`）是两套东西：
## 这一条**穿上就生效**，与件数无关；文案统一在 `ItemEffects.text()`。
@export var effect_id: StringName = &""

# ---------------------------------------------------------------- 查询

func is_weapon() -> bool:
	return category == Category.WEAPON

func is_armor() -> bool:
	return category == Category.ARMOR

func is_held() -> bool:
	return category == Category.HELD

## 品质系数（越界返回 1.0，不要崩）
func rarity_mult() -> float:
	return RARITY_MULT[clampi(rarity, 0, RARITY_MULT.size() - 1)]

func rarity_label() -> String:
	return RARITY_LABELS[clampi(rarity, 0, RARITY_LABELS.size() - 1)]

func rarity_color() -> Color:
	return RARITY_COLORS[clampi(rarity, 0, RARITY_COLORS.size() - 1)]

## Boss 件的基础属性额外倍率：`×(1 + 0.25 × (span - 1))`（§⑨B：乘在**该件**上，不进全局合计）
func boss_mult() -> float:
	return 1.0 + 0.25 * float(maxi(0, slot_span.size() - 1))

## 【`D-253`】属性 id → 中文名（背包/装备面板与测试共用，⛔ 不要再各写一份）。
const STAT_LABELS: Dictionary = {
	"max_health": "生命上限", "max_speed": "移速", "melee_damage_mult": "近战伤害",
	"crit_chance": "暴击率", "damage_reduction_percent": "减伤", "armor_flat": "护甲",
	"damage_mult": "伤害", "fire_rate": "攻速", "reload_speed": "换弹速度",
	"crit_damage": "暴击伤害", "dash_cooldown": "闪避冷却", "accuracy": "精准",
	"luck": "幸运", "pickup_radius": "拾取范围", "max_mana": "法力上限",
	"mana_regen": "法力回复", "defense": "防御",
}
## 以"百分比"显示的属性（其余按点数）。
const PCT_STATS: Array[String] = [
	"defense", "damage_reduction_percent", "crit_chance", "crit_damage", "damage_mult",
	"ranged_damage_mult", "melee_damage_mult", "fire_rate", "reload_speed", "dash_cooldown",
	"accuracy", "move_speed_percent",
]
## 单条属性的中文文案（"防御 +1.5%" / "移速 +4"）。
static func stat_text(stat_id: String, value: float) -> String:
	var label: String = String(STAT_LABELS.get(stat_id, stat_id))
	if PCT_STATS.has(stat_id):
		return "%s +%.1f%%" % [label, value]
	return "%s +%.1f" % [label, value]

## 主要属性 id（基础属性的第一项）。没有基础属性返回空串。
func base_stat_id() -> String:
	for k in base_stats.keys():
		return String(k)
	return ""

## 主属性文案（详情面板用）
func stat_summary() -> String:
	var parts: Array[String] = []
	for stat_id in base_stats:
		parts.append(stat_text(String(stat_id), float(base_stats[stat_id])))
	for affix in affixes:
		parts.append(stat_text(String(affix.get("id", "")), float(affix.get("value", 0.0))))
	return "  ".join(parts)

## 【`D-256`】悬停提示：名字 / 品质 / 基础属性 / 词条 / 套装（多行）。
func tooltip_lines(set_count: int = 0, set_tier: int = 0) -> Array[String]:
	var out: Array[String] = []
	out.append(display_name)
	var kind := "装备"
	if is_weapon():
		kind = "武器"
	elif is_held():
		kind = "消耗品"
	out.append("%s · %s" % [rarity_label(), kind])
	for stat_id in base_stats:
		out.append("基础：" + stat_text(String(stat_id), float(base_stats[stat_id])))
	for affix in affixes:
		out.append("词条：" + stat_text(String(affix.get("id", "")), float(affix.get("value", 0.0))))
	# 【`D-294`】物品级特效（例：哥布林王王冠的召唤）——单独一行，⛔ 不写进套装行
	var fx_text := ItemEffects.text(effect_id)
	if not fx_text.is_empty():
		out.append("特效：" + fx_text)
	if forged:
		out.append("锻造品（4 件套：减伤 +15%%）")
	elif not set_id.is_empty():
		# 【`D-291`】写出**能读的名字** + 当前件数 + 生效档位给什么（⛔ 别只丢一个 set_id）
		var sdef := ArmorSet.find(set_id)
		var sname := sdef.display_name if sdef != null else String(set_id)
		out.append("套装：%s（%d 件）" % [sname, maxi(0, set_count)])
		if sdef != null:
			if set_tier > 0:
				out.append("✓ %d 件套：%s" % [set_tier, sdef.tier_text(set_tier)])
			var nxt := sdef.next_tier(maxi(0, set_count))
			if nxt > 0:
				out.append("%d 件套：%s（再 %d 件）" % [nxt, sdef.tier_text(nxt), nxt - maxi(0, set_count)])
	return out

## 【`D-294`】哥布林王王冠：哥布林王专属掉落（`Boss` 死时由 `game.gd` 生成拾取物）。
## 口径：占**头盔**槽、神话品质、**不参与任何套装**（`set_id` 空 ⇒ 不影响哥布林套件数），
## 自己带 `summon_goblin` 物品特效。基础属性只给一条防御（神话品质会按 `RARITY_MULT` 放大）。
static func make_goblin_king_crown() -> EquipmentData:
	var item := make_armor(&"slot_helmet", RARITY_MULT.size() - 1)
	item.id = "goblin_king_crown"
	item.display_name = "哥布林王王冠"
	item.set_id = ""
	item.effect_id = ItemEffects.SUMMON_GOBLIN
	var crown_icon := "res://assets/sprites/icon_equip_goblin_king_crown.png"
	if ResourceLoader.exists(crown_icon):
		item.icon = load(crown_icon) as Texture2D
	return item

# ---------------------------------------------------------------- 生成（§⑨D 生成规则）

## 造一件**部位装备**（ARMOR）。`rarity` 0~5；`slot_span` 默认只占 `slot_id` 一个槽。
##
## 【确定性】同样的 `(slot_id, rarity)` 造出来的基础属性与数值**完全一致** —— 没有随机器。
## 随机只在"抽哪几条词条"上（用传入的 `rng`，默认自建）—— 这样测试可固定种子复现。
static func make_armor(slot: StringName, rarity: int = 0, rng: RandomNumberGenerator = null,
		set_id: String = "", span: Array[StringName] = []) -> EquipmentData:
	var item := EquipmentData.new()
	item.category = Category.ARMOR
	item.rarity = clampi(rarity, 0, RARITY_MULT.size() - 1)
	# 【`D-190` 哥布林套装】套装有"能出的最高品质"⇒ 在这里**夹死一次**：
	# 掉落 / 商店 / 铁匠 / 宝箱四条路都经过 `make_armor()` ⇒ 一处生效，不必挨个改。
	# ⚠ 只夹上限（例：哥布林套 `max_rarity = 2` 时传 5 也落成 2），不抬下限；`set_id` 空或未知套不动。
	var set_clamp := ArmorSet.find(set_id)
	if set_clamp != null:
		item.rarity = mini(item.rarity, set_clamp.max_rarity)
	item.slot_id = slot
	if span.is_empty():
		var only_slot: Array[StringName] = [slot]
		item.slot_span = only_slot
	else:
		item.slot_span = span
	item.set_id = set_id
	var pool: Array = STAT_POOLS.get(slot, [])
	if pool.is_empty():
		push_warning("[EquipmentData] 部位池里没有 %s，基础属性留空" % slot)
	else:
		# 基础属性 = 池内**第 1 项**、固定 1 条、不随机
		var head: Array = pool[0]
		item.base_stats = {String(head[0]): float(head[1])}
		# 词条 = 从池里再抽 N 条（**不与基础属性重名**、不重复）
		var count := RARITY_AFFIXES[item.rarity]
		if item.slot_span.size() > 1:
			count = mini(count + 2, 7)          # Boss 件词条上限 7（§②.2）
		var candidates: Array = []
		for i in range(1, pool.size()):
			candidates.append(pool[i])
		if rng != null:
			candidates.shuffle()
		for i in mini(count, candidates.size()):
			var entry: Array = candidates[i]
			item.affixes.append({"id": String(entry[0]), "value": float(entry[1])})
	item.id = "proto_%s_%d" % [slot, item.rarity]
	item.display_name = "%s·%s" % [SlotIds.label_for(slot), item.rarity_label()]
	# 【套装件命名】`set_id` 有值且该套给了这件专属名 ⇒ 用专属名（品质仍由颜色/后缀体现）
	# ⚠ 同名多件时补部位后缀：「吟游诗人的皮靴（左脚）」/「（右脚）」—— 否则背包里两件一模一样分不清。
	var set_def := ArmorSet.find(set_id)
	if set_def != null:
		var pname := set_def.piece_name(slot)
		if not pname.is_empty():
			item.id = "set_%s_%s" % [set_id.trim_prefix("set_"), slot]
			item.display_name = pname
			if set_def.piece_name_has_duplicates(slot):
				item.display_name = "%s（%s）" % [pname, SlotIds.label_for(slot)]
	item.icon_placeholder = item.rarity_color()
	# 【示意图】用户 2026-10-18「同时为每个装备生成示意图」⇒ 部位 + 主题决定一张 20×20 的像素图
	#   （`assets/sprites/items/icon_armor_<theme>_<部位>.png`，由 `.team/tools/_gen_armor_icons3.py` 生成）。
	#   ⚠ 与 `icon_placeholder` **两者都留**：找不到图时界面仍能退回色块+首字那套老口径。
	item.icon = armor_icon_for(slot, set_id)
	item.item_uid = _new_uid()
	return item


## 部位 → 图标名的映射（同一套的左/右部位共用一张图：护手不分左右手）。
static func armor_icon_key(slot: StringName) -> String:
	match slot:
		&"slot_helmet":
			return "helmet"
		&"slot_glasses":
			return "glasses"
		&"slot_mask":
			return "mask"
		&"slot_chest":
			return "chest"
		&"slot_hips":
			return "hips"
		&"slot_left_arm", &"slot_right_arm":
			return "arm"
		&"slot_left_hand", &"slot_right_hand":
			return "hand"
		&"slot_left_leg", &"slot_right_leg":
			return "leg"
		&"slot_left_foot", &"slot_right_foot":
			return "foot"
	return ""


## 套装 id → 主题名（决定配色）；未知/空套退回 `plain`（钢灰）。
static func armor_theme(set_id: String) -> String:
	if set_id.is_empty():
		return "plain"
	var t := set_id.trim_prefix("set_")
	if t in ["bard", "ninja", "goblin", "forged"]:
		return t
	return "plain"


const ARMOR_ICON_DIR := "res://assets/sprites/items/"

## 图标缓存：`make_armor()` 每次造件都会问一次，`load()` 必须只发生一次。
static var _icon_cache: Dictionary = {}


## 取一件部位装备的示意图；没有素材返回 null（界面退回色块+首字）。
static func armor_icon_for(slot: StringName, set_id: String) -> Texture2D:
	var key := armor_icon_key(slot)
	if key.is_empty():
		return null
	var path := "%sicon_armor_%s_%s.png" % [ARMOR_ICON_DIR, armor_theme(set_id), key]
	if _icon_cache.has(path):
		return _icon_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_icon_cache[path] = tex
	return tex

## 造一件**武器类**占位物品（只为走"武器不进背包"这条验证路径；真正的武器数据仍在 `WeaponData`）。
static func make_weapon(slot: StringName = &"slot_weapon_main", rarity: int = 0) -> EquipmentData:
	var item := EquipmentData.new()
	item.category = Category.WEAPON
	item.rarity = clampi(rarity, 0, RARITY_MULT.size() - 1)
	item.slot_id = slot
	var span: Array[StringName] = [slot]
	item.slot_span = span
	item.id = "proto_weapon"
	item.display_name = "武器占位"
	# 暖色统一取 `Palette.BULLET_MAIN`：`Design/02-019 §⑩ E` 原文写的 `Palette.BULLET` **不存在**
	#（`palette.gd:46-47` 只有 `BULLET_MAIN` / `BULLET_ALT`）—— 组长已确认是规格笔误并派设计侧修。
	item.icon_placeholder = Palette.BULLET_MAIN
	item.item_uid = _new_uid()
	return item

## 造一件**手持物**（消耗品；**不参与品质/词条/套装**，§⑩ C）
static func make_held(display_name: String = "血药") -> EquipmentData:
	var item := EquipmentData.new()
	item.category = Category.HELD
	item.rarity = 0
	item.slot_id = SlotIds.HELD
	var span: Array[StringName] = [SlotIds.HELD]
	item.slot_span = span
	item.id = "proto_held"
	item.display_name = display_name
	item.icon_placeholder = Palette.PLAYER_MID
	item.item_uid = _new_uid()
	return item

static func _new_uid() -> int:
	var uid := _next_item_uid
	_next_item_uid += 1
	return uid
