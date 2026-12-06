class_name ShopLibrary
extends RefCounted

## ============================================================================
## 商店（休息层）的**纯数据 + 纯逻辑**：定价 / 货架生成 / **原子交易**
## ============================================================================
##
## 【权威规格】`Design/17-商店与休息层规格.md`（§3.2 定价 / §3.3 交易规则 / §5 验收）
## 【为什么单独一个纯文件】§3.3 第 5 条把"**交易原子性**"列为本规格**最重要的负向要求**
##（"背包满 ⇒ 钱扣了物没给"是玩家会直接投诉的那类 bug）。把它做成**纯函数**：
##   `try_buy()` **不碰任何全局状态**，只在**全部条件都满足**时返回 `new_gold` ——
##   调用方拿 `new_gold` 去写，**结构上不可能**出现"钱扣了物没给"。
##   同时这也让 §5 的 ④（背包满不扣钱）/ ③（钱不够不变）/ ⑤（不能买两次）能在**纯抽样**里断言。
##
## 【⚠ 本文件不动任何既有文件】`Design/17 §1` 已核实：金币（`game.gd:run_gold`）与
## `LootTable.SourceKind.SHOP`（`loot_library.gd` 的 `W_SHOP = [40,30,15,10,4,1]`、`MIN_SHOP = 0`）
## **都已存在** ⇒ **不新建掉落表**、不改权重。
##
## 【⚠ §4 六项待设计定案，程序不拍板】本文件里凡是"规格没给死"的地方都标了 `⏳ §4-①..⑥`：
##   ① 休息层第几间（本文件不涉及房间排布）
##   ② 货架构成（见 `STOCK_PLAN`，**占位实现**）
##   ③ 血药进不进商店（组长口径：**进** ⇒ `STOCK_PLAN` 含 1 个 `held`）
##   ④ ✅ **已定案**（`task-90` / `D-163`① / `Design/28 §3-①`）：**定价随关涨** ——
##      `price_for(rarity, is_weapon, stage)` = `roundi(品质价 × 武器倍率 × COEFF[stage])`；
##      `stage` 默认 1 ⇒ 第 1 关与定案前**逐位相同**。
##   ⑤ ✅ **已定案**（`task-90` / `D-163`② / `Design/28 §3-②`）：**同房不重掷**、进新商店房才出
##      新货架，**花金币刷新**（`reroll_unsold()`，只重掷未售格；单价与次数上限见 `Economy` + `game.gd`）。
##   ⑥ 材料消费（**归铁匠，本文件不含**）

## ============================================================
## 定价（`Design/17 §3.2`）
## ============================================================
## 品质档 → 建议价。**下标 = `EquipmentData.rarity`（0..5）**，不是"棱彩弹匣"那套（§3.2 注）。
## 【`task-90` / `D-161`】数值本身住在 `scripts/data/economy.gd`（单一事实源：基准值 × 关卡系数）
## —— 本行是它的**别名**（名字保留 ⇒ 既有引用一行都不用改）。
const PRICE_BY_RARITY: Array[int] = Economy.PRICE_BY_RARITY_BASE
## 武器定价 = 同档装备 **×1.5**（§3.2：武器更稀缺）。
## ⚠ 【`Design/28 §3-①`】这是**倍率**（**不**随关涨），`COEFF` 才是关卡项，两者**相乘**。
const WEAPON_PRICE_MULT := Economy.WEAPON_PRICE_MULT

## 单个品质档的价格（越界档位夹取，不崩）。
## 【`task-90` / `Design/28 §3-①`】`stage` = 大关号（1-based）⇒ `roundi(品质价 × 武器倍率 × COEFF[stage])`。
## ⚠ `stage` **有默认值 1** ⇒ 既有调用点（`roll_stock()` / `tests/`）行为**逐位不变**（`COEFF[1] = 1.0`）。
static func price_for(rarity: int, is_weapon: bool = false, stage: int = 1) -> int:
	return Economy.price_for(rarity, is_weapon, stage)

## ============================================================
## 货架（`Design/17 §3.1`）
## ============================================================
## 货架格数（§3.1：**3 格**，提问值；§4-② 把"每格卖什么"列为待定 —— 但**格数**是规格给的）
const SHELF_SLOTS := 3
## 货架品质**只能**走这条表（§3.1）。⚠ 断言用：**不许**用 `NORMAL`（§5-⑦ 的负向要求）
const STOCK_SOURCE: int = LootTable.SourceKind.SHOP
## ⏳ **§4-② 待设计定案**：3 格分别卖什么。当前占位 = **装备 ×2 + 血药 ×1**
##   （血药进店是组长 2026-10-09 的口径，对应 §4-③ 的"倾向进"）。
##   ⚠ 改这一行就改了整个商店的构成 —— 设计定案后只改这里。
const STOCK_PLAN: Array[String] = ["equipment", "equipment", "held"]

## 生成一次货架（§3.1：**进房间生成一次**）。
## 【`task-90` / `Design/28 §3-②` 定案，覆盖原来的"不刷新"】**同一商店房内不重掷**（多次开关面板
##   货架与已售状态都保持）、**进入一个新的商店房才生成新货架**；花金币的刷新走 `reroll_unsold()`。
##
## 返回 `Array[Dictionary]`，每格：
##   `{ "kind": "equipment"|"held", "item": EquipmentData, "price": int, "sold": false }`
## ⚠ 装备的品质走 `STOCK_SOURCE`（`SourceKind.SHOP`）；血药是 `rarity = 0` 的消耗品
## ⇒ 按 §3.2 的表落到 **8**（§3.2 只按品质定价，**没有单列血药** —— 已回报组长）。
## 【`task-90` / `Design/28 §3-①`】`stage`（默认 1）⇒ 价目随关涨；第 1 关与改造前**逐位相同**。
static func roll_stock(rng: RandomNumberGenerator, stage: int = 1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in SHELF_SLOTS:
		out.append(_roll_entry(_plan_at(i), rng, stage))
	return out

## ⭐ 重掷**所有未售出**的格子（`Design/28 §3-②` 的"花金币刷新"）。
##   · 已售格**保持 `sold = true`、不被刷新复活**（否则"买掉最差的那格再刷"能绕过价格体系）；
##   · 逻辑放**纯数据层**（⛔ `game.gd` 不许复制一份 —— `D-131` 式双实现是漂移源）；
##   · 返回**实际重掷的格数**（`0` = 全卖光了 ⇒ 调用方据此**不扣钱**，见 `game.gd::refresh_shop_stock()`）。
static func reroll_unsold(stock: Array, rng: RandomNumberGenerator, stage: int = 1) -> int:
	var rerolled := 0
	for i in stock.size():
		var entry: Dictionary = stock[i]
		if bool(entry.get("sold", false)):
			continue
		stock[i] = _roll_entry(_plan_at(i), rng, stage)
		rerolled += 1
	return rerolled

## 第 `index` 格该卖什么（`STOCK_PLAN` 越界 ⇒ 装备，防御式）
static func _plan_at(index: int) -> String:
	return STOCK_PLAN[index] if index < STOCK_PLAN.size() else "equipment"

## 掷**一格**商品（`roll_stock()` 与 `reroll_unsold()` **共用** —— 一处逻辑、两处调用）
static func _roll_entry(plan: String, rng: RandomNumberGenerator, stage: int) -> Dictionary:
	if plan == "held":
		var potion := EquipmentData.make_held("血药")
		return {"kind": "held", "item": potion, "price": price_for(0, false, stage), "sold": false}
	var rarity := LootLibrary.roll_rarity(STOCK_SOURCE, rng)
	var slot: StringName = SlotIds.ARMOR[rng.randi_range(0, SlotIds.ARMOR.size() - 1)]
	# 【套装件】商店与地上掉落**同一口径**（`ArmorSet.roll_piece`）。
	# ⚠ 用户 2026-10-18：**普通（散件）装备不再在商人商店中出现** ⇒ 这里必然抽中一套（见 `PIECE_DROP_CHANCE = 1.0`）。
	var piece := ArmorSet.roll_piece(rng)
	var set_id: String = ""
	if not piece.is_empty():
		set_id = String(piece.get("set_id", ""))
		slot = piece.get("slot", slot)
	var item := EquipmentData.make_armor(slot, rarity, rng, set_id)
	return {"kind": "equipment", "item": item,
		"price": price_for(rarity, false, stage), "sold": false}

## ============================================================
## 交易（`Design/17 §3.3`）—— ⭐ **原子性在这里**
## ============================================================
## 试买一格。**纯函数**：读入 `gold` / `used` / `capacity`，返回**结果字典**，不写任何外部状态。
##
## 返回：`{ "ok": bool, "reason": String, "new_gold": int, "shortfall": int, "price": int }`
##   `reason`：`""`（成交）· `"sold"`（**同一件不能买两次**，§3.3-3）
##             · `"gold"`（钱不够，§3.3-1 ⇒ `shortfall` = **差价**，要显示给玩家）
##             · `"full"`（**容器满**，§3.3-2/5 ⇒ **一分钱都不扣**）
##             · `"bad_index"`（越界，防御）
##
## 【调用契约（很重要）】`used` / `capacity` 指的是**物品将要进去的那个容器**：
##   装备 → `Inventory`（`used = inventory.used_count()`，`capacity = inventory.capacity`）；
##   血药 → `Loadout.held_items`（`used = loadout.used_count()`，`capacity = HELD_CAPACITY = 3`）。
##   ⚠ 血药**不进背包**（`D-47`/`§⑩ F-1`）⇒ 用背包容量判它会是错的。
## 【成交后怎么发放】调用方拿 `ok == true` ⇒ **先 `add()` 物品、再把 `run_gold = new_gold`**。
##   容量已在判定里核过、且单线程 ⇒ `add()` 必然成功；即使将来 `add()` 返回 false，
##   也**必须先看到它的返回值再扣钱**（契约写在这里，别在调用方凭感觉写）。
static func try_buy(stock: Array, index: int, gold: int, used: int, capacity: int) -> Dictionary:
	if index < 0 or index >= stock.size():
		return {"ok": false, "reason": "bad_index", "new_gold": gold, "shortfall": 0, "price": 0}
	var entry: Dictionary = stock[index]
	var price := int(entry.get("price", 0))
	if bool(entry.get("sold", false)):
		return {"ok": false, "reason": "sold", "new_gold": gold, "shortfall": 0, "price": price}
	if gold < price:
		return {"ok": false, "reason": "gold", "new_gold": gold, "shortfall": price - gold, "price": price}
	if used >= capacity:
		return {"ok": false, "reason": "full", "new_gold": gold, "shortfall": 0, "price": price}
	return {"ok": true, "reason": "", "new_gold": gold - price, "shortfall": 0, "price": price}

## 成交标记（**只改货架这一格**；`sold = true` ⇒ 后续 `try_buy()` 一律 `"sold"`）。
static func mark_sold(stock: Array, index: int) -> bool:
	if index < 0 or index >= stock.size():
		return false
	(stock[index] as Dictionary)["sold"] = true
	return true
