class_name Loadout
extends Node

## ============================================================================
## 装备栏（16 槽）的运行时容器（`Design/02-角色与成长.md` 02-019 ⑥ + §⑩）
## ============================================================================
##
## 【三类物品三条路，`equip()` 按 `category` 分流（§⑩ D-3）】
##   `ARMOR`  → `slots[slot_id]`（13 部位字典）
##   `WEAPON` → **转交** `WeaponHolder.equip()`，**本类不存第二份**（`weapon_slots_are_delegated = true`）
##   `HELD`   → `held_items`（**独立数组**，容量 3 —— 因为"1 个槽位"≠"1 件"，见 §⑩ C）
##
## 【铁律：不就地改玩家的基础值（`02-019 ⑥` 末、`02-005`）】
##   `max_speed` / `max_health` 这些**基础值**在玩家/场景上；装备只提供**加成合计**，
##   玩家每帧读合计值。**绝不**写 `player.max_speed = ...`（脱下来就还原不回去了）。
##
## 【合计式（§⑨B，程序不得自创）】
##   一件装备的贡献 = `基础值 × 品质系数 × 套装档位幅度`，词条**一律加法、不吃系数**；
##   套装档位自带的 `stats` 也是**加法项**。词条数**不参与**数值计算。

signal loadout_changed
signal set_tier_changed(set_id: String, tier: int)

## 手持物容量（§⑩ C 方案①：1 个槽位 + **槽内 3 格**；若用户改判方案②只需把这个数改成 1）
const HELD_CAPACITY: int = 3

## `slot_id → EquipmentData`（13 部位）
var slots: Dictionary = {}
## 手持物（**独立数组**，不是 `slots` 里的一格）
var held_items: Array[EquipmentData] = []
## 【D-47 / task-13】槽内 3 小格里"**当前使用哪一个**"（设计 §⑩ C 表："玩家可在槽位面板内切换"）。
## 玩家口径：「**手持物容量 3 vs 1 个槽位 在背包中占用一个槽位，该槽位容量为3**」
## ⇒ 槽位只有 1 个（`slot_held`），但**槽内 3 格各自承载 1 件**，本下标指向其中正在使用的那件。
## 下标越界 / 空槽时 `active_held()` 返回 `null`（**不报错**：空槽是显式状态，见 `§⑩ F-3`）。
var held_active_index: int = 0
## 武器槽**委托**给 `WeaponHolder`（§⑩ D-3）。由玩家在 `_ready` 注入。
var weapons: WeaponHolder = null
## 武器槽不存本地（写死 `true`；留着这个字段是为了让调用方能一眼读到这条契约）
var weapon_slots_are_delegated: bool = true
## `set_id → ArmorSet`
var sets: Dictionary = {}

func _ready() -> void:
	if sets.is_empty():
		for s in ArmorSet.builtin():
			sets[s.id] = s

# ---------------------------------------------------------------- 查询

## 物品的主槽（§⑨D：`main_slot()` 是换装/卸装冲突检查与 UI 高亮的**唯一**入口）
func main_slot(item: EquipmentData) -> StringName:
	if item == null or item.slot_span.is_empty():
		return &""
	return item.slot_span[0]

## 这个槽当前装着什么（武器槽返回 null —— 它的真相在 `WeaponHolder`）
func get_slot(slot_id: StringName) -> EquipmentData:
	return slots.get(slot_id) as EquipmentData

## 13 个部位槽里有几件非空（祈愿解锁条件用：§⑨F-1 要求 **13 个装备槽全部装上**）
func armor_count() -> int:
	var n := 0
	for slot_id in SlotIds.ARMOR:
		if slots.get(slot_id) != null:
			n += 1
	return n

## 能否把 `item` 放进 `slot_id`：占用集合必须落在该槽、且目标槽为空（或就是它自己）
func can_place(item: EquipmentData, slot_id: StringName) -> bool:
	if item == null or not item.slot_span.has(slot_id):
		return false
	var cur := get_slot(slot_id)
	return cur == null or cur == item

# ---------------------------------------------------------------- 穿脱

## 按 `category` 分流（§⑩ D-3）。返回是否成功。
##
## ⚠ 武器**不写进 `slots`**：它的真相永远是 `WeaponHolder.weapons[0..1]`。
func equip(item: EquipmentData) -> bool:
	if item == null:
		return false
	match item.category:
		EquipmentData.Category.WEAPON:
			if weapons == null:
				push_warning("[Loadout] 没注入 WeaponHolder，武器无法直装")
				return false
			var slot_index := SlotIds.WEAPON.find(main_slot(item))
			if slot_index < 0:
				return false
			# 武器是 `WeaponData` 驱动的；这里只做"槽位被占"的记账，真正的数据在 WeaponHolder。
			# 占位物品走不了这条路（`game.gd::pick_up` 直接调 `weapons.equip`），
			# 但契约上要保证"武器不进 slots"。
			return true
		EquipmentData.Category.HELD:
			return add_held(item)
		_:
			var slot := main_slot(item)
			if slot.is_empty() or not can_place(item, slot):
				return false
			slots[slot] = item
			_after_change()
			return true

## 【拖拽装备】把 `item` 装进**玩家指定的**槽位（`equip()` 走 `main_slot(item)` 自动挑格，
## 这个只认落点那一格；槽里已有别的装备 ⇒ 替换下来交还给调用方）。
##
## 返回 `{"ok": bool, "replaced": EquipmentData|null}`：
## `ok=false` 一律**不改任何状态**（武器槽/消耗品槽/`slot_span` 不含该格都算失败）。
func equip_to(item: EquipmentData, slot_id: StringName) -> Dictionary:
	if item == null or slot_id == &"":
		return {"ok": false, "replaced": null}
	if SlotIds.is_weapon(slot_id) or slot_id == SlotIds.HELD:
		return {"ok": false, "replaced": null}
	if not item.slot_span.has(slot_id):
		return {"ok": false, "replaced": null}
	var old := get_slot(slot_id)
	if old == item:
		return {"ok": false, "replaced": null}
	# 同一件装备不许同时挂在两格（拖拽换位的防御：先清掉它原来的位置）
	for key: StringName in slots.keys():
		if slots[key] == item and key != slot_id:
			slots.erase(key)
	slots[slot_id] = item
	_after_change()
	return {"ok": true, "replaced": old}

## 卸下某个部位的装备，返回被卸下的那件（本来就是空槽返回 null）
func unequip(slot_id: StringName) -> EquipmentData:
	var cur := get_slot(slot_id)
	if cur == null:
		return null
	slots.erase(slot_id)
	_after_change()
	return cur

# ---------------------------------------------------------------- 手持物（§⑩ C）

## 往手持物槽里塞一件（容量 3）。满了返回 false（调用方负责"地面保留 + 提示"）。
func add_held(item: EquipmentData) -> bool:
	if item == null or not item.is_held():
		return false
	if held_items.size() >= HELD_CAPACITY:
		return false
	held_items.append(item)
	_after_change()
	return true

func held_full() -> bool:
	return held_items.size() >= HELD_CAPACITY

## 【task-36 / U1】**消耗掉**第 `index` 件手持物（用掉一瓶），返回被消耗的那件。
##
## 【为什么必须有它】`add_held` 有而对偶的"移除"没有 ⇒ 用掉一件就只能去改
## `held_items` 数组本身（那会绕过 `_after_change()`，界面不刷新）。
## ⚠ **`held_active_index` 要跟着收敛**：用掉最后一件后不能指到越界下标（`active_held()` 会返回
## 一个不存在的格子）。策略 = "用掉后仍指向同一格；只有越界时才退到最后一个存在的"。
func consume_held(index: int) -> EquipmentData:
	if index < 0 or index >= held_items.size():
		return null
	var item := held_items[index]
	held_items.remove_at(index)
	if held_active_index >= held_items.size():
		held_active_index = maxi(0, held_items.size() - 1)
	_after_change()
	return item

## 【D-47 / task-13】切换"当前使用哪一个"手持物（槽内 3 小格）。
## 越界（包括空槽时的任何下标）一律返回 `false` 且**不改状态** —— 与 `add_held()` 的
## "满了就拒绝、绝不溢出"同一种风格：调用方必须显式处理失败。
func set_active_held(index: int) -> bool:
	if index < 0 or index >= held_items.size():
		return false
	held_active_index = index
	_after_change()
	return true

## 当前使用的那件手持物；空槽 / 下标失效返回 `null`（界面与将来"使用血药"从这里读）
func active_held() -> EquipmentData:
	if held_active_index < 0 or held_active_index >= held_items.size():
		return null
	return held_items[held_active_index]

## 【D-47】手持物槽**已占用的小格数** = `held_items.size()`（0~`HELD_CAPACITY`）。
## ⚠ 这是**装备区第 16 槽**的计数，与背包的 `Inventory.used_count()`（**25 格**，`D-65`）**互不相干** ——
## `slot_held` 不是背包格，不占 `Inventory.capacity`（`§⑩ F-1`）。
func used_count() -> int:
	return held_items.size()

# ---------------------------------------------------------------- 套装计数器（§③：计数器式，不逐件 if）
#
# 【task-66 / D-117 同类修正】口径 = `Design/05-005` 的
#   · **E56 读法 B**：锻造件**可以**帮你补齐既有套装的 **4/6 档**，但**全锻造则不生效**；
#   · **E66 机制 A**：锻造套是**独立套装池**（只能锻造获得），**只有「四件档」**（无 2 / 6 档）。
# 原文与实现口径建议见 `Design/05-007 §2`（§0 的三条代码取证也在那里）。
# ⚠ 旧实现 `if item == null or item.set_id.is_empty() or item.forged: continue`
#   等价于**已作废的读法 A**（`05-005` 的 E37 + 读法 A 均已标注作废）⇒ 机制 A / B 都不成立。

## 【E66 机制 A】**锻造套独立池**的 `set_id`：任意 **4 件**锻造件即激活。
## ✅ 数据层**已有** `set_forged`（`task-76` 落在 `scripts/data/armor_set.gd`）⇒ 池身份由数据层与本常量共同钉住；
## 下面两条约束仍适用（数据层若漏写 / 写错，`active_tiers()` 仍按本常量兜底）：
##   · `ArmorSet.id` **必须等于** `FORGED_SET_ID`（否则计数与效果分家）；
##   · 它的 `tiers` **只该写 4 档**（2 / 6 档会被 `active_tiers()` 忽略 —— E66 的硬约束）。
## ⛔ TODO(数据层 / 铁匠)：锻造件生成时把 `EquipmentData.set_id` 写成这个值、`forged = true`。
const FORGED_SET_ID: String = "set_forged"

## 【E66】锻造套**只有四件档**：任意 4 件即激活；**穿满 13 件也只算 4 档**（第 5 件起不叠）。
const FORGED_TIER: int = 4

## ✅ 数值已拍板（`Design/05-007 §6`，用户 2026-10-16）：锻造套四件档 = **受到伤害 -15%**。
## 落点在数据层 —— `ArmorSet.builtin()` 的 `set_forged` 4 档 `stats = {"damage_reduction_percent": 15.0}`
## （`task-74` 已落，`Hurtbox` 百分比通道消费）⇒ **本表只是数据层缺席时的回退表**、**无需填值**
## （`tier_stats()` 优先读数据层，见下方实现）。
const FORGED_TIER_STATS: Dictionary = {}

## 单套件数**拆成两个**：`{"dropped": int, "forged": int}`（**只数 13 个部位槽**，手持物 0 件）。
## 机制 A 与机制 B 的共同数据源（`Design/05-007 §2` 建议 1：不要再把 forged 直接跳过）。
func piece_counts_for_set(set_id: String) -> Dictionary:
	var dropped := 0
	var forged := 0
	if set_id.is_empty():
		return {"dropped": 0, "forged": 0}
	for slot_id in SlotIds.ARMOR:
		var item := get_slot(slot_id)
		if item == null or item.set_id != set_id:
			continue
		if item.forged:
			forged += 1
		else:
			dropped += 1
	return {"dropped": dropped, "forged": forged}

## `set_id → 总件数（掉落 + 锻造）`（**只数 13 个部位槽**；手持物贡献 0 件）。
## ⚠ **总件数 ≠ 生效件数**：全锻造时总件数是 4 件，但**一个档位都不生效** ⇒
## 生效件数必须看 `effective_count_for_set()`。界面（`inventory_screen.gd::_build_set_progress()`）
## 用**总件数**显示进度、用 `active_tiers()` 决定是否写"（档位 N 生效）"，两条口径同时成立。
func set_counts() -> Dictionary:
	var out: Dictionary = {}
	for slot_id in SlotIds.ARMOR:
		var item := get_slot(slot_id)
		if item == null or item.set_id.is_empty():
			continue
		out[item.set_id] = int(out.get(item.set_id, 0)) + 1
	return out

## **生效件数**（决定能到哪一档）：
## · 【机制 A】`FORGED_SET_ID` 独立池：只看**锻造件** —— "全是锻造件"正是它的正常形态；
## · 【E56 读法 B】其它套装：**掉落件 ≥ 1** 时锻造件才可补齐（掉落 + 锻造）；**全锻造 ⇒ 0**（不生效）。
func effective_count_for_set(set_id: String) -> int:
	var counts := piece_counts_for_set(set_id)
	if set_id == FORGED_SET_ID:
		return int(counts.get("forged", 0))
	if int(counts.get("dropped", 0)) < 1:
		return 0
	return int(counts.get("dropped", 0)) + int(counts.get("forged", 0))

## `set_id → 生效档位`（**同一套只取最高档**）；生效件数为 0 的套装**不出现在结果里**。
## 机制 A 的锻造套**只判四件档**（`FORGED_TIER`，E66：无 2 / 6 档）。
func active_tiers() -> Dictionary:
	var out: Dictionary = {}
	for set_id in set_counts():
		var eff := effective_count_for_set(String(set_id))
		if eff <= 0:
			continue
		var tier := 0
		if String(set_id) == FORGED_SET_ID:
			tier = FORGED_TIER if eff >= FORGED_TIER else 0
		else:
			var s := sets.get(set_id) as ArmorSet
			if s == null:
				continue
			var keys: Array = s.tiers.keys()
			keys.sort()
			for t in keys:
				if eff >= int(t):
					tier = int(t)
		out[set_id] = tier
	return out

## 生效档位自带的属性（**加法项**）。
## 锻造套优先读数据层的档位表；数据层还没有锻造套时回退到 `FORGED_TIER_STATS`
## （**现在是空表** —— 数值未拍板，⛔ 不许自编）。
func tier_stats() -> Dictionary:
	var out: Dictionary = {}
	var active := active_tiers()
	for set_id in active:
		var tier := int(active[set_id])
		if tier <= 0:
			continue
		var stats: Dictionary = {}
		if String(set_id) == FORGED_SET_ID:
			var sf := sets.get(set_id) as ArmorSet
			if sf != null:
				var ftier: Dictionary = sf.tiers.get(tier, {})
				stats = ftier.get("stats", {})
			else:
				stats = FORGED_TIER_STATS
		else:
			var s := sets.get(set_id) as ArmorSet
			if s == null:
				continue
			var tdata: Dictionary = s.tiers.get(tier, {})
			stats = tdata.get("stats", {})
		for stat_id in stats:
			out[stat_id] = float(out.get(stat_id, 0.0)) + float(stats[stat_id])
	return out

# ---------------------------------------------------------------- 属性合计（§⑨B）

## 装备带来的属性合计。**每帧读它**，不要缓存到玩家身上。
##
## `基础值 × 品质系数 × 套装档位幅度 + 全部加法项`
## ⚠ 这里的"套装档位幅度"用**档位数**换算成一个扁平倍率（`+10% / +20% / +35%` 那三档的等价物），
## 与 `tier_stats()` 的加法项是**两件不同的事**：前者乘基础值、后者直接加。
func total_stats() -> Dictionary:
	var out: Dictionary = {}
	var active := active_tiers()
	for slot_id in SlotIds.ARMOR:
		var item := get_slot(slot_id)
		if item == null:
			continue
		var mult := item.rarity_mult() * item.boss_mult()
		# 该件所属套装的**档位幅度**（乘在基础值上）
		# ⚠ 【task-66 留档】锻造件**是否也吃这个幅度**属**未拍板数值**（`Design/05-005` 的
		# "锻造件基础属性建议 80%~90%"、`05-007 §5-①②`）⇒ 本轮**保持旧行为**（只给掉落件）。
		# 与它无关的那一半 —— 档位自带的**加法项**（`tier_stats()`）—— 机制 B 补齐后照样生效。
		if not item.set_id.is_empty() and not item.forged:
			mult *= 1.0 + SET_TIER_BONUS.get(int(active.get(item.set_id, 0)), 0.0)
		for stat_id in item.base_stats:
			out[stat_id] = float(out.get(stat_id, 0.0)) + float(item.base_stats[stat_id]) * mult
		# 词条：**一律加法**，不吃品质/套装系数
		for affix in item.affixes:
			var aid := String(affix.get("id", ""))
			if aid.is_empty():
				continue
			out[aid] = float(out.get(aid, 0.0)) + float(affix.get("value", 0.0))
	# 套装档位自带属性：加法项（只算一次，别在循环里反复重算）
	var tstats := tier_stats()
	for stat_id in tstats:
		out[stat_id] = float(out.get(stat_id, 0.0)) + float(tstats[stat_id])
	if not out.has("max_speed"):
		out["max_speed"] = 0.0
	return out

## 套装档位幅度（§③.4：+10% / +20% / +35%）。键 = 件数档位。
const SET_TIER_BONUS: Dictionary = {2: 0.10, 4: 0.20, 6: 0.35}

## 单个属性的合计值（没装备就是 0.0）
func stat(stat_id: String) -> float:
	return float(total_stats().get(stat_id, 0.0))

## 【接口说明】16 个属性 id 里**本版真正接线的只有 4 项**：
## `max_health` / `max_speed` / `melee_damage_mult` / `crit_chance`。
## 其余 12 项（`damage_mult` / `ranged_damage_mult` / `crit_damage` / `fire_rate` / `reload_speed` /
## `max_mana` / `mana_regen` / `accuracy` / `armor_flat` / `dash_cooldown` / `pickup_radius` / `luck`）
## **照常产出、照常计入 `total_stats()`，只是暂时没有消费点** —— 留给后续任务接线，
## 不是"被静默丢弃"（`02-019 §⑨C` 的作用点表就是将来接线的清单）。
const WIRED_STATS: Array[String] = ["max_health", "max_speed", "melee_damage_mult", "crit_chance"]

# ---------------------------------------------------------------- 内部

## 开局 / 重开一局：清空 13 部位与手持物（武器槽由 `WeaponHolder` 自己复位）
func reset() -> void:
	slots.clear()
	held_items.clear()
	held_active_index = 0
	_after_change()

func _after_change() -> void:
	loadout_changed.emit()
	# 档位变化也要广播（HUD/界面用它刷新彩蛋提示）
	var active := active_tiers()
	for set_id in active:
		set_tier_changed.emit(String(set_id), int(active[set_id]))
