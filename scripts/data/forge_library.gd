class_name ForgeLibrary
extends RefCounted

## ============================================================================
## 锻造的**唯一数值来源**（`Design/27-休息层与锻造房规格.md` §3.1 / §3.2；`task-78`）
## ============================================================================
##
## 【为什么单独立一个文件】同一套规则有**三个消费点**：
##   ① 铁匠界面（`forge_screen.gd` 要显示"消耗 / 概率 / 保底封顶"）
##   ② 交易入口（`game.gd::try_forge()` 要按消耗扣、按权重掷品质）
##   ③ 测试（`g14` 要用固定 seed 采样 1000 次验 75/20/5 且**永不出神话**）
## ⇒ 如果各写一份，就是 `D-131`（同一条规则实现两遍）的经典形态：UI 显示 5 金、
## 逻辑扣 8 金，两边都"绿"。所以数值**只在这里写一次**，另外两处只读。
##
## ⛔ 【数值出处】全部来自规格，**没有一个是我拍的**：
##   §3.1-步4 / §3.2 = 材料 **2** + 金币 **5**/件 · 品质 下标2 **75%** / 下标3 **20%** / 下标4 **5%**
##   §3.2 = 保底 **下标 2**、封顶 **下标 4**（⛔ **永不出下标 5（神话）** —— 神话只能掉落，`D-147`）
##   §3.2 末 = 回收汇率 材料 1 = 金币 **2**（已定，但**本轮不做回收 UI**）
##
## ⚠ 【升级不在本文件】`Design/05-002` 的升级消耗曲线（待定项 ①~⑦）**尚未定案**
## ⇒ 界面上「升级」页只做"页签 + 入口 + 置灰"，⛔ 这里**不许**凭空造一个升级价格。

## 【`D-319`】**可锻造条目**：界面据此生成格子与右侧详情。
## ⚠ 以后要加「能锻造的武器 / 手持物」，**只往这里加条目**（`kind` 留字段），
##   ⛔ 不要在 `forge_screen.gd` 里再写一份"哪些部位能造"。
## `kind`：`&"armor"` = 13 个装备槽（当前的唯一实现）。
static func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot_id in SlotIds.ARMOR:
		out.append({"slot_id": slot_id, "kind": &"armor", "label": SlotIds.label_for(slot_id)})
	return out

## 【`D-319`】某个格子的**可打造内容预览**（右侧详情只吃这一份）。
## 返回 `{ok, kind, slot_id, display_name, lines, material_cost, gold_cost}`。
## ⚠ 数值全部来自本文件与 `Economy`，界面⛔不许自己算价格。
static func plan_for(slot_id: StringName, stage: int = 1) -> Dictionary:
	if not is_forgeable_slot(slot_id):
		return {"ok": false, "kind": &"", "slot_id": slot_id, "display_name": "",
			"lines": [], "material_cost": 0, "gold_cost": 0}
	var set_def := ArmorSet.find(Loadout.FORGED_SET_ID)
	var item_name := "%s·%s" % [String(set_def.display_name) if set_def != null else "锻造件",
		SlotIds.label_for(slot_id)]
	var odds := "品质：高端 %d%% / 史诗 %d%% / 传说 %d%%" % [
		int(RARITY_WEIGHTS.get(2, 0)), int(RARITY_WEIGHTS.get(3, 0)), int(RARITY_WEIGHTS.get(4, 0))]
	var lines: Array[String] = []
	lines.append("部位：%s" % SlotIds.label_for(slot_id))
	lines.append("品质区间：高端 ~ 传说（永不神话）")
	lines.append(odds)
	if set_def != null and set_def.tier_text(4) != "":
		lines.append("套装：%s（4 件 −15%% 减伤）" % String(set_def.display_name))
	lines.append("消耗：材料 %d ／ 金币 %d" % [MATERIAL_COST, Economy.forge_gold(stage)])
	return {"ok": true, "kind": &"armor", "slot_id": slot_id, "display_name": item_name,
		"lines": lines, "material_cost": MATERIAL_COST, "gold_cost": Economy.forge_gold(stage)}

## 单件锻造消耗：材料 2 + 金币 5（规格 §3.1-步4 / §3.2）
const MATERIAL_COST: int = 2
const GOLD_COST: int = 5

## 品质区间：保底 = 下标 2（高端）、封顶 = 下标 4（传说）
const RARITY_MIN: int = 2
const RARITY_MAX: int = 4

## 品质权重（下标 → 权重）。⚠ **键顺序 = 抽取顺序**（Godot 4 的 Dictionary 保序）
const RARITY_WEIGHTS: Dictionary = {
	2: 75,
	3: 20,
	4: 5,
}

## 回收汇率（材料 1 = 金币 2）。规格 §3.2 说"汇率已定但本轮不做回收 UI" ⇒ 只留常量与注释，
## ⛔ 界面上**不出现**回收按钮。
const RECYCLE_GOLD_PER_MATERIAL: int = 2

## 这个部位能不能锻造。⭐ 规则 = **只有 `SlotIds.ARMOR` 的 13 个装备槽**，
## ⛔ **武器不能锻造**（用户 2026-10-16 已确认）；手持物/消耗品同理不在内。
## ⚠ 这是"允许集"的**唯一实现**（负向变异就打在它上面：换成 `SlotIds.ALL` ⇒ 必红）。
static func is_forgeable_slot(slot_id: StringName) -> bool:
	return SlotIds.ARMOR.has(slot_id)

## 按权重掷一次品质。返回**保证落在 `[RARITY_MIN, RARITY_MAX]` 内**。
## ⚠ 用**累计权重**而不是"每档等概率"：直接把权重表读进来，改表即改行为（无第二处硬编码）。
static func roll_rarity(rng: RandomNumberGenerator) -> int:
	if rng == null:
		return RARITY_MIN
	var total := 0
	for k in RARITY_WEIGHTS.keys():
		total += int(RARITY_WEIGHTS[k])
	if total <= 0:
		return RARITY_MIN
	var roll := rng.randi_range(1, total)
	var acc := 0
	for k in RARITY_WEIGHTS.keys():
		acc += int(RARITY_WEIGHTS[k])
		if roll <= acc:
			# 双保险：权重表若被人改出区间外的键，这里夹回合法区间（⛔ 不许产出神话）
			return clampi(int(k), RARITY_MIN, RARITY_MAX)
	return RARITY_MAX
