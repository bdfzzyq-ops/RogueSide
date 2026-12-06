class_name Economy
extends RefCounted

## ============================================================================
## 金币经济**单一事实源**（`D-161` / `D-163` / `D-166`）
## ============================================================================
##
## 【权威规格】`Design/28-金币经济与关卡系数.md`
##   · §1   = **基准值全表**（= "当前第 1 关"的实际值）—— 本文件是它**唯一的字面值落点**；
##   · §2.2 = `COEFF[stage]`（`D-166` 冻结值：用户睡前授权"按 `Design/28 §6` 推荐默认执行"）；
##   · §2.3 = 掷点规则：**先掷基准整数、再乘系数取整**（见 `roll_gold()`）；
##   · §4.1 = 函数清单；§4.2 = 调用点（⛔ 不许各写一份）；§4.3 = "改了系数 ⇒ 哪条断言会红"。
##
## 【为什么要有它】用户 `D-161`：**所有金币消耗与获取 = 固定数值 × 关卡系数**。
##   把"第 1 关现值"收成一处基准值、再乘一张系数表 ⇒ ① `stage 1` 恒等（**零行为变化**，
##   可断言）；② 后续大关自动同步（不会"越打越穷"或"钱多到没处花"）；③ **只有一个地方**能改数值。
##
## ⚠【与 `LootLibrary.STAGE_MULT` 的关系】**同一序列**（`Design/28 §2.2` 推导依据第 1 条）。
##   那一份服务**装备属性倍率**（`LootLibrary.stage_stat_mult()`），取值**一字不动**；
##   本文件这一份服务**金币**。两者必须**逐位相等** ⇒ `tests/groups/g10_wiring_loot.gd` 有
##   **钉子断言** `Economy.COEFF == LootLibrary.STAGE_MULT`（防将来有人只改一处）。
##
## ⚠【本文件只给"数值"，不含任何"玩法规则"】商店刷新上限、锻造失败三分支等**规则**分别住在
##   `ShopLibrary` / `game.gd`；这里只有"基准 × 系数"的数学与表。

## 关卡系数（`Design/28 §2.2` = `D-166` 冻结值；⚠ 与 `LootLibrary.STAGE_MULT` 逐位相同）
const COEFF: Array[float] = [1.00, 1.20, 1.45, 1.75, 2.10]
## 系数覆盖的大关范围（1-based）。越界**夹取**、**不外推**（大关 6 仍按 5 算）—— 与
## `LootLibrary.stage_index()` 同口径（"两条曲线的夹取方式也一致"是同一序列的一部分）。
const STAGE_MIN := 1
const STAGE_MAX := 5

# ============================================================
# 基准值全表（= 第 1 关现值，`Design/28 §1`）—— ⛔ **全工程只有这一处写字面值**
# ============================================================
## G1 普通怪击杀掉落（均匀，**均值 2.0 / 只**；`Design/28 §1.1`）
const GOLD_NORMAL_BASE := Vector2i(1, 3)
## G2 精英怪掉落（均值 32.5；同上 §1.1）
const GOLD_ELITE_BASE := Vector2i(25, 40)
## C1 商店价目（下标 = `EquipmentData.rarity` 0..5；= `Design/20 §7.3` 现值，⛔ 不许改）
const PRICE_BY_RARITY_BASE: Array[int] = [8, 16, 32, 64, 128, 256]
## C2 武器加价倍率（⚠ 这是**倍率**、**不随关** —— 别把它塞进 `COEFF`，`Design/28 §3-①` 警告过）
const WEAPON_PRICE_MULT := 1.5
## C5 铁匠锻造金币（`Design/05-007 §1`：材料 **2** + 金币 **5** / 件）
const FORGE_GOLD_BASE := 5
## 【`D-246`】武器品质升级（普通 ⇒ 高端）的金币**基准**：25（第 1 关 25，之后 × `COEFF`）。
## ⚠ 自定值（用户没给数字）⇒ 见 `Q42`；改这一行即可。
const WEAPON_UPGRADE_GOLD_BASE := 25
## C4 商店刷新**基准**价（`Design/28 §3-②`：刷新价 = `8 × COEFF × n`）
const SHOP_REFRESH_BASE_GOLD := 8
## 每个商店房最多刷新次数（`Design/28 §3-②`：第 4 次**拒绝且不扣钱**）
const SHOP_REFRESH_MAX := 3
## C6 回收汇率（`Design/05-007 §5④`：**材料 1 = 金币 2**；⚠ 本轮**不做回收 UI** ⇒ 只登记）
const RECYCLE_GOLD_PER_MATERIAL_BASE := 2

# ============================================================
# 数学：基准 × 系数
# ============================================================
## 大关号 → 系数。越界**夹取**（`< 1` ⇒ 首项、`> 5` ⇒ 末项），⛔ 不报错、不外推。
static func coeff(stage: int) -> float:
	return COEFF[clampi(stage - STAGE_MIN, 0, COEFF.size() - 1)]

## 基准值 → 本关实际值（`Design/28 §2.1`：`roundi(基准值 × COEFF[stage])`）。
## ⚠ `COEFF[1] == 1.0` ⇒ `scale(x, 1) == x` **逐位**（"第 1 关零行为变化"的数学基础）。
static func scale(base: int, stage: int) -> int:
	return roundi(float(base) * coeff(stage))

# ============================================================
# 金币：获取（`§1.1` G1 / G2）
# ============================================================
## 某来源的**基准**金币区间（**未缩放**）。清房**不额外给** ⇒ 没有"清房"这一档（`§1.1` G4）。
## ⚠ 掷点请用 `roll_gold()` —— ⛔ **不要**拿本函数的端点自己去乘系数（`§2.3`：缩放端点会
##   把低端压平，`1 × 1.20 → 1` ⇒ 均值增长落后名义系数）。
static func gold_base_range(kind: int) -> Vector2i:
	if kind == LootTable.SourceKind.ELITE:
		return GOLD_ELITE_BASE
	return GOLD_NORMAL_BASE

## 某来源在某关的**已缩放**金币区间。⚠ **仅供显示 / 期望值估计**（⛔ 不用它掷点，见上）。
static func gold_range(kind: int, stage: int = 1) -> Vector2i:
	var base := gold_base_range(kind)
	return Vector2i(scale(base.x, stage), scale(base.y, stage))

## 掷一只怪的金币（`§2.3` **推荐口径**）：**先掷基准整数、再乘系数取整**。
## ⇒ 同种子下 `stage == 1` 与改造前**逐位相同**；`stage == n` 时 `== scale(基准, n)`。
static func roll_gold(kind: int, rng: RandomNumberGenerator, stage: int = 1) -> int:
	var base := gold_base_range(kind)
	return scale(rng.randi_range(base.x, base.y), stage)

# ============================================================
# 金币：消耗（`§1.2` C1 / C2 / C4 / C5 / C6）
# ============================================================
## 商店单价（`Design/28 §3-①`）：`roundi(品质价 × 武器倍率 × COEFF[stage])`。
## ⚠ 顺序：**先**乘武器倍率、**再**乘关卡系数、**最后**一次取整（与规格式子逐字对应）。
## 越界品质**夹取**（`-3 ⇒ 下标 0`、`99 ⇒ 下标 5`），不崩 —— 与改动前同款。
static func price_for(rarity: int, is_weapon: bool = false, stage: int = 1) -> int:
	var base := PRICE_BY_RARITY_BASE[clampi(rarity, 0, PRICE_BY_RARITY_BASE.size() - 1)]
	var raw := float(base)
	if is_weapon:
		raw *= WEAPON_PRICE_MULT
	return roundi(raw * coeff(stage))

## 【`D-293`】回收价 = 商人售价 × 50%（用户 2026-10-24 口径：「按照商人售价的 50% 回收」）。
## ⚠ 只乘一次、最后取整；**不叠加** `WEAPON_PRICE_MULT`（那属于武器，回收只针对防具）。
## ⚠ 保底 1 金币：否则第 1 关的普通装备（售价 8 × 0.5 = 4 还好）在高关低品质也不会归零。
const SELL_RATE: float = 0.5

static func sell_gold_for(rarity: int, stage: int = 1) -> int:
	return maxi(1, roundi(float(price_for(rarity, false, stage)) * SELL_RATE))

## 【`D-269`】拿不了的武器折算成金币的**基准**：10 + 6 × 武器品质（普通 10 / 精良 16 / 高端 22 /
## 史诗 28 / 传说 34 / 神话 40），再 × `COEFF[stage]`。
## 依据 `Design/02-012` + `Design/28 §G7`（"不可用武器折算金币"）——设计只给了机制没给数值，
## 这三个数按"比同品质商店价（8/16/32…）低一档"取，避免刷掉落比卖商店更赚（`Q62`）。
const WEAPON_SALVAGE_GOLD_BASE := 10
const WEAPON_SALVAGE_GOLD_STEP := 6

## 拿不了的武器 ⇒ 金币。`quality` 越界夹取（与 `WeaponLibrary.quality_mult()` 同口径）。
static func weapon_salvage_gold(quality: int, stage: int = 1) -> int:
	var q := clampi(quality, 0, WeaponLibrary.QUALITY_CAP)
	return scale(WEAPON_SALVAGE_GOLD_BASE + WEAPON_SALVAGE_GOLD_STEP * q, stage)

## 铁匠锻造的**金币**消耗（基准 5 × 系数）。材料消耗不在这里（`ForgeLibrary.MATERIAL_COST`，
## 那属 `Design/05-007 §1` 的另一半；`g10` 有一条**钉子断言**把两者的基准钉在一起）。
static func forge_gold(stage: int = 1) -> int:
	return scale(FORGE_GOLD_BASE, stage)

## 【`D-246`】武器品质升级价（第 1 关 = 25 金币）
static func weapon_upgrade_gold(stage: int = 1) -> int:
	return scale(WEAPON_UPGRADE_GOLD_BASE, stage)

## 商店刷新价（`Design/28 §3-②`：`刷新价 = 8 × COEFF[stage] × n`，`n` = 本店第几次刷新、1-based）。
## ⚠ 取整**只做一次**（把三个因子乘完再 `roundi`）—— 与规格式子逐字一致；第 1 关依次 **8 / 16 / 24**。
static func shop_refresh_price(stage: int, n: int) -> int:
	return roundi(float(SHOP_REFRESH_BASE_GOLD) * coeff(stage) * float(maxi(n, 0)))

## 回收换到的金币（**材料数 × 2**，再乘系数）。⚠ 本轮**不做回收 UI** ⇒ 只登记（`Design/28 §1.2` C6）。
static func recycle_gold_for(materials: int, stage: int = 1) -> int:
	return scale(RECYCLE_GOLD_PER_MATERIAL_BASE * maxi(materials, 0), stage)
