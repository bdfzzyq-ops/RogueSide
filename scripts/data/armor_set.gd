class_name ArmorSet
extends Resource

## ============================================================================
## 套装定义（`Design/02-角色与成长.md` 02-019 ③ + §⑨D）
## ============================================================================
##
## 【为什么独立成资源而不是塞进 `EquipmentData`】套装是**跨件**概念：
## 同一套的 13 件共用一份档位表。塞进每件里会导致"改了 A 件忘了改 B 件"，
## 而且套装档位的重算（`Loadout.active_tiers()`）需要按 `set_id` 聚合。
##
## 【`tiers` 的键是 `int`（§⑨D）】`{ 2: {...}, 4: {...}, 6: {...}, 8: {...}, 13: {...} }`
## 值 = `{"stats": {stat_id: float}, "effect_id": String}`；`effect_id` 空串 = **该档只有属性**。
## 2/4/6 是正式档位；**8 / 13 是彩蛋占位**（设计侧未定效果，本轮只留结构）。
## ⚠ **例外**：锻造套（`set_forged`）**只写 4 档**（E66 硬约束，`task-76`）——
## 2 / 6 / 8 / 13 档对它是**非法结构**，不要为了"看起来完整"补齐。

@export var id: String = ""
@export var display_name: String = ""
## 档位表：键 = 需要的件数（int），值 = {"stats": {...}, "effect_id": String}
@export var tiers: Dictionary = {}
## 部位名（`slot_id -> 该件在套装里的名字`，如 `&"slot_helmet": "吟游诗人的帽子"`）。
## 空 = 这套没有专门命名（回落到 "部位·品质" 的通用名）。
@export var piece_names: Dictionary = {}
## 【`D-190` 哥布林套装】**这套件能出的最高品质**（`EquipmentData.rarity` 的 1~6 档；默认 6 = 不限）。
## 用途：哥布林套装只给最低两档（普通 1 / 精良 2）⇒ `max_rarity = 2`，
## 由 `EquipmentData.make_armor()` 落件时**夹取**（数据层一处钳死，掉落/商店/铁匠三条路都自动生效）。
## ⚠ 只夹"能出多高"，**不改已有件的品质**（存档里的老件原样保留）。
@export var max_rarity: int = 6

## 该档位是否只给属性（没有特殊效果）
static func tier_has_effect(tier_data: Dictionary) -> bool:
	return not String(tier_data.get("effect_id", "")).is_empty()

## 内置套装（**程序侧初值**；设计定稿后只改这里的数据，结构不动）
##
## 套装幅度口径（§③.4）：**同一套只取最高档**、多套相乘；幅度写进 `stats` 里
## 由 `Loadout` 汇总 —— 这样"幅度"和"档位属性"走同一条总和路径，不会两套账。
static func builtin() -> Array[ArmorSet]:
	var out: Array[ArmorSet] = []
	out.append(_make("set_vanguard", "先锋", {
		2: {"stats": {"max_health": 1.0}, "effect_id": ""},
		4: {"stats": {"armor_flat": 2.0}, "effect_id": ""},
		6: {"stats": {"max_health": 2.0, "max_speed": 6.0}, "effect_id": "vanguard_6"},
		8: {"stats": {}, "effect_id": ""},
		13: {"stats": {}, "effect_id": ""},
	}))
	out.append(_make("set_striker", "疾行", {
		2: {"stats": {"max_speed": 5.0}, "effect_id": ""},
		4: {"stats": {"crit_chance": 4.0}, "effect_id": ""},
		6: {"stats": {"max_speed": 8.0, "crit_damage": 10.0}, "effect_id": "striker_6"},
		8: {"stats": {}, "effect_id": ""},
		13: {"stats": {}, "effect_id": ""},
	}))
	# 【task-76】锻造套（`Design/05-005` 的 **E66**：**独立池、只有「四件档」** + `Design/05-007 §6.2`）。
	#
	# ⚠ `id` 必须**精确等于** `Loadout.FORGED_SET_ID`（`"set_forged"`）—— 两边是**同一个字符串**，
	# 靠 `Loadout::set_counts()` / `active_tiers()` 聚合；不一致 ⇒ 锻造套永远不激活（且界面印裸 id）。
	# 数据层不反向依赖 `components/`，所以这里是**字面量**，由 `g10` 的断言钉住"两边相等"。
	#
	# ⚠ **只写 4 档**：E66 定了"锻造套无 2 件 / 无 6 件档，穿满 13 件也只触发四件套"；
	# `Loadout.active_tiers()` 对锻造套也只判 4 档（两侧各有一道闸门 ⇒ 多写档位不会生效）。
	#
	# 【task-74】四件档的**效果数值落值**（`task-76` 留的空表到此填上；`05-007 §6.2` 已由用户拍板）：
	# **受到伤害 −15%** ⇒ 数据层写**百分数** `15.0`（与 `crit_chance: 4.0` 同口径），
	# 由 `player.gd::_apply_damage_reduction_percent()` 折成 `0~1` 写进 `Hurtbox.damage_reduction_percent`，
	# 再经 `DamageKind.apply_reduction(kind, amount, flat, percent)` 的 **(C) 累积小数池** 结算。
	# ⚠ `Loadout.FORGED_TIER_STATS`（回退表）**保持空**：数据层有这套 ⇒ `tier_stats()` 走数据层分支。
	out.append(_make("set_forged", "锻造", {
		4: {"stats": {"damage_reduction_percent": 15.0}, "effect_id": ""},
	}))

	# 【用户 2026-10-17 需求】吟游诗人套 / 忍者套 —— **五件档制**（用户口径：2 件 + 5 件）
	#
	# ⚠ 与上面三套的差别有两处，都是**结构级**的，不要"顺手补齐"：
	#   ① 只有 **2 / 5** 两档（用户明确"2件套…5件套…"，没提到的 4 / 6 / 8 / 13 **不写**）；
	#   ② 5 件 = **不是 13 件的子集**，是靠 `piece_names` 点名的具体部位拼出来的。
	#
	# 【吟游诗人】帽子(头盔) · 皮靴(左/右脚) · 臂甲(左/右臂) = 5 件
	#   2 件：移动速度 **+5%**（`move_speed_percent` = 百分数口径，`player.effective_max_speed()` 折算）
	#   5 件：造成的**远程**伤害 **+20%**（`ranged_damage_mult`，由 `WeaponHolder.ranged_damage_mult` 落到弹丸）
	# 【忍者】面罩(面具) · 护手(左/右手) · 足具(左/右脚) = 5 件
	#   2 件：移动速度 **+5%**
	#   5 件：**1.5 s 未受伤 ⇒ 下次近战伤害 +100%**，触发后 **CD 3 s**（`effect_id = "ninja_5"`，
	#        运行时状态在 `player.gd`；**不能**用 stats 表达，它是"条件一次性"效果）
	# ⚠【为什么 5 件档里又写了一遍 `move_speed_percent: 5`】`active_tiers()` 的规则是
	#   「**同一套只取最高档**」（`Design/02-019 §③.4`）—— 5 件时 2 件档**不再生效**。
	#   用户口径是"2 件套 +5% 移速、5 件套 +20% 远程"，两者**应当同时存在**
	#   ⇒ 在数据里把 2 件档的属性**重述进** 5 件档（不引入"累积档位"引擎改动，老套行为一点不动）。
	out.append(_make("set_bard", "吟游诗人", {
		2: {"stats": {"move_speed_percent": 5.0}, "effect_id": ""},
		5: {"stats": {"move_speed_percent": 5.0, "ranged_damage_mult": 20.0}, "effect_id": ""},
	}, {
		&"slot_helmet": "吟游诗人的帽子",
		&"slot_left_arm": "吟游诗人的臂甲",
		&"slot_right_arm": "吟游诗人的臂甲",
		&"slot_left_foot": "吟游诗人的皮靴",
		&"slot_right_foot": "吟游诗人的皮靴",
	}))
	out.append(_make("set_ninja", "忍者", {
		2: {"stats": {"move_speed_percent": 5.0}, "effect_id": ""},
		5: {"stats": {"move_speed_percent": 5.0}, "effect_id": "ninja_5"},
	}, {
		&"slot_mask": "忍者的面罩",
		&"slot_left_hand": "忍者的护手",
		&"slot_right_hand": "忍者的护手",
		&"slot_left_foot": "忍者足具",
		&"slot_right_foot": "忍者足具",
	}))
	out.append(_make("set_goblin", "哥布林", {
		2: {"stats": {"goblin_damage_resist_percent": 5.0}, "effect_id": ""},
		5: {"stats": {"goblin_damage_resist_percent": 5.0, "goblin_damage_mult": 10.0},
			"effect_id": ""},
	}, {
		&"slot_helmet": "哥布林的头盔",
		&"slot_chest": "哥布林的胸甲",
		&"slot_left_arm": "哥布林的臂甲",
		&"slot_right_arm": "哥布林的臂甲",
		&"slot_left_hand": "哥布林的护手",
		&"slot_right_hand": "哥布林的护手",
		&"slot_left_leg": "哥布林的护腿",
		&"slot_right_leg": "哥布林的护腿",
		&"slot_left_foot": "哥布林的鞋子",
		&"slot_right_foot": "哥布林的鞋子",
	}, 2))   # 【D-190】只有最低两档品质（普通 / 精良）
	return out

## 按 id 找套装（找不到返回 null）。走 `builtin()` 的缓存，避免每次造件都重建 5 个 Resource。
## 【`D-291`】档位文案的**唯一出处**：属性 → 中文、`effect_id` → 人话。
## 背包套装面板、装备悬停、地面悬停都读这里，⛔ 不要各处再抄一份。
const STAT_TEXT := {
	"move_speed_percent": "移速 +%.0f%%",
	"max_speed": "移速 +%.0f",
	"ranged_damage_mult": "远程伤害 +%.0f%%",
	"melee_damage_mult": "近战伤害 +%.0f%%",
	"max_health": "生命 +%.0f",
	"armor_flat": "护甲 +%.0f",
	"defense": "防御 +%.1f%%",
	"crit_chance": "暴击率 +%.0f%%",
	"crit_damage": "暴击伤害 +%.0f%%",
}
const EFFECT_TEXT := {
	"ninja_5": "受伤 1.5s 后下一刀 +100%%（CD 3s）",
	"vanguard_6": "低血时减伤（见 `D-96`）",
}

## 某个档位到底给什么（属性 + 特有效果），例如「移速 +5% · 远程伤害 +20%」。
func tier_text(tier: int) -> String:
	if not tiers.has(tier):
		return ""
	var data: Dictionary = tiers[tier]
	var parts: Array[String] = []
	var stats: Dictionary = data.get("stats", {})
	for stat_id in stats:
		var fmt: String = STAT_TEXT.get(String(stat_id), "")
		if not fmt.is_empty():
			parts.append(fmt % float(stats[stat_id]))
	var eff := String(data.get("effect_id", ""))
	if not eff.is_empty():
		parts.append(EFFECT_TEXT.get(eff, eff))
	return " · ".join(parts)

## 下一档需要几件（没有更高档 ⇒ 0）。
func next_tier(count: int) -> int:
	var best := 0
	for k in tiers:
		var need := int(k)
		if need > count and (best == 0 or need < best):
			best = need
	return best

static func find(set_id: String) -> ArmorSet:
	if set_id.is_empty():
		return null
	for s in _cached():
		if s.id == set_id:
			return s
	return null

static var _builtin_cache: Array[ArmorSet] = []

static func _cached() -> Array[ArmorSet]:
	if _builtin_cache.is_empty():
		_builtin_cache = builtin()
	return _builtin_cache

## 该部位是不是有"套装专属名"；同名多于一个槽 ⇒ 界面名要加部位后缀
##（例：吟游诗人的皮靴 有两件 ⇒ 显示成「吟游诗人的皮靴（左脚）」「…（右脚）」）。
func piece_name(slot_id: StringName) -> String:
	return String(piece_names.get(slot_id, ""))

func piece_name_has_duplicates(slot_id: StringName) -> bool:
	var n := piece_name(slot_id)
	if n.is_empty():
		return false
	var same := 0
	for k in piece_names:
		if String(piece_names[k]) == n:
			same += 1
	return same > 1

## 这套包含哪些部位（按 `SlotIds.ARMOR` 的顺序，供掉落/图鉴用）
func piece_slots() -> Array[StringName]:
	var out: Array[StringName] = []
	for slot_id in SlotIds.ARMOR:
		if piece_names.has(slot_id):
			out.append(slot_id)
	return out

## 【掉落】一件装备里有 **多大比例** 是"套装件"（用户 2026-10-17：先出吟游诗人/忍者两套）。
## ⚠ 用户 2026-10-18 改口径：**"未特殊写出的普通（散件）装备不再在正常流程和商人商店中可获取"**
## ⇒ 从 `0.35` 提到 **`1.0`**：正常流程（地上掉落 / 宝藏 / 奖励箱）与商店里**只出套装件**。
## 散件的生成函数 `EquipmentData.make_armor(..., set_id = "")` 仍在，但只有两处还会用到：
## ① 开发者房间（F12）的展示台；② 测试/工具脚本。**产品路径一律走 `roll_piece()`**。
## ⚠ 只有带 `piece_names` 的套才参与抽签（锻造套 `set_forged` 是锻造产物，不在地上掉）。
const PIECE_DROP_CHANCE: float = 1.0

## 【`D-229` 套装软保底】**越接近集齐越容易补**（`Design/05-002` C6 原话「当套装仅差一件时翻倍该
## 装备爆率」；`D-276` 起分档）：差 1 件 ×3、差 2 件 ×2（这两件都算加权）。
## ⚠ 软保底不是硬保底：加权 ≠ 必出。
## `owned_slots`：`set_id -> Array[StringName]`（玩家身上该套已穿的部位）；空 = 不启用保底。
## 返回 1.0 / 2.0，供 `roll_piece()` 加权，也方便测试直接断言权重。
static func pity_weight(set_id: String, slot: StringName, owned_slots: Dictionary) -> float:
	if set_id.is_empty() or owned_slots.is_empty():
		return 1.0
	var set_def := find(set_id)
	if set_def == null:
		return 1.0
	var all_slots := set_def.piece_slots()
	if all_slots.size() < 2:
		return 1.0
	var have: Array = owned_slots.get(set_id, [])
	var missing: Array[StringName] = []
	for s in all_slots:
		if not have.has(s):
			missing.append(s)
	## 【`D-276`】分档：差 1 件 ×3、差 2 件 ×2（原来只有"差 1 件 ×2"）。
	## 用户 2026-10-24：整套太难凑 —— 越接近集齐加权越高。
	if missing.size() == 1:
		return 3.0 if missing[0] == slot else 1.0
	if missing.size() == 2:
		return 2.0
	return 1.0

## 滚一件套装件：返回 `{"set_id": String, "slot": StringName}`；不中则 `{}`。
## ⚠ 抽**部位**只在这套的 `piece_slots()` 里抽 —— 否则会出现"忍者的面罩占在头盔槽"这种不存在的件。
## 【`D-229`】`owned_slots` 非空时按"只差一件 ×2"加权（见 `pity_weight()`）。
## 【`D-230` 祈愿】部位权重表（`SlotIds.ARMOR` 槽 id → 倍率）。
## 口径来自 `Design/02` 02-019 ⑩ / E35：
##   ① 13 个防具槽**没装满** ⇒ 掉落按空槽偏置：空槽 ×3、已装 ×1（加权，⛔ 不是硬过滤）；
##   ② 装满了 ⇒ 下一件**必定**落在祈愿的 4 个槽里：祈愿槽 ×1、其余 ×0；
##   ③ 祈愿对 **Boss 掉落无效** ⇒ 调用方不传权重表（空字典）就是不吃祈愿。
## 返回 `{}` = 不吃祈愿（`get()` 默认 1.0 ⇒ 与原口径逐位相同）。
static func slot_weights(all_equipped: bool, empty_indices: Array, wish_indices: Array) -> Dictionary:
	var out: Dictionary = {}
	for i in SlotIds.ARMOR.size():
		var sid: StringName = SlotIds.ARMOR[i]
		if all_equipped:
			out[sid] = 1.0 if wish_indices.has(i) else 0.0
		else:
			out[sid] = 3.0 if empty_indices.has(i) else 1.0
	return out

## `prefer_unowned`：【`D-230` ② 用户 2026-10-21 拍板】装满 13 槽后祈愿 ⇒ **保证抽到未拥有的槽**。
## 判据是 (套, 部位) 这一件：`owned_slots` 里有它就算"已拥有"，优先剔掉；若剔完一件不剩
## （祈愿的 4 槽你已经全有了）则退回只按祈愿槽抽 —— ⛔ 不能因此掉不出东西。
static func roll_piece(rng: RandomNumberGenerator, owned_slots: Dictionary = {},
		slot_weights: Dictionary = {}, prefer_unowned: bool = false) -> Dictionary:
	if rng == null or rng.randf() >= PIECE_DROP_CHANCE:
		return {}
	var pool: Array[ArmorSet] = []
	for s in _cached():
		if not s.piece_names.is_empty():
			pool.append(s)
	if pool.is_empty():
		return {}
	# 先把 (套, 部位) 展开成候选，再按权重抽 —— 保底权重作用在"那一件"上，
	# ⛔ 不要去调"先抽套、再抽部位"的两段概率，否则 ×2 会被套的抽取率摊薄。
	var cands: Array = []
	var weights: Array[float] = []
	var total := 0.0
	for s in pool:
		for slot_id in s.piece_slots():
			var w := pity_weight(s.id, slot_id, owned_slots)
			# 【`D-230`】祈愿 / 空槽偏置：权重表里有这个部位就乘上去（0 = 这一件永不掉）。
			w *= maxf(0.0, float(slot_weights.get(slot_id, 1.0)))
			if w <= 0.0:
				continue
			cands.append({"set_id": s.id, "slot": slot_id})
			weights.append(w)
			total += w
	if prefer_unowned and not cands.is_empty():
		var keep: Array = []
		var keep_w: Array[float] = []
		for i in cands.size():
			var arr: Array = owned_slots.get(cands[i]["set_id"], [])
			if arr.has(cands[i]["slot"]):
				continue
			keep.append(cands[i])
			keep_w.append(weights[i])
		if not keep.is_empty():
			cands = keep
			weights = keep_w
			total = 0.0
			for wv in weights:
				total += wv
	if cands.is_empty() or total <= 0.0:
		return {}
	var roll := rng.randf() * total
	for i in cands.size():
		roll -= weights[i]
		if roll <= 0.0:
			return cands[i]
	return cands[cands.size() - 1]

static func _make(set_id: String, display_name: String, tiers: Dictionary,
		piece_names: Dictionary = {}, max_rarity: int = 6) -> ArmorSet:
	var s := ArmorSet.new()
	s.id = set_id
	s.display_name = display_name
	s.tiers = tiers
	s.piece_names = piece_names
	s.max_rarity = max_rarity
	return s
