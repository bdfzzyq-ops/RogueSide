class_name LootLibrary
extends RefCounted

## ============================================================================
## 掉落库：**纯数据 + 纯函数**（`Design/05-001`「📌 掉落定值总览」+ `D-53`~`D-61`）
## ============================================================================
##
## 【落地口径的唯一来源】就是 `05-001` 的那张 12 行总览表；本文件每条常量都写了出处
## （行号 / 决策号），改数值只改这里（`D-56` ⑤ 的"数值集中不散落"）。
##
## 【三件正交的事，别混】
##   ① **抽档**（`roll_rarity`）：按来源权重抽 0..5，再夹到来源下限；
##   ② **阶段上移**（`apply_stage`）：大关 1~5 ⇒ 档位 `+0/+1/+1~2/+2~3/+3`（**封顶传说**）；
##   ③ **阶段系数**（`stage_stat_mult`）：×1.00/1.20/1.45/1.75/2.10 —— **乘在属性上，不参与抽档**。
## ⚠ **顺序定死（`D-58` ⑤）**：先按来源权重抽档 → 再按大关上移 → 最后乘系数。
## ⚠ **内容（出几件 / 出什么）与品质是两层**：`plan_for()` 只回答前者。
##
## 【⚠ 品质档位一律用下标 `0..5`；`D-62` 后的唯一套名字】
## `EquipmentData.RARITY_LABELS`（用户 2026-10-09 裁决）= 普通 / 精良 / **高端** / 史诗 / 传说 / 神话：
##   下标 0 = 普通 · 1 = 精良 · 2 = **高端** · 3 = 史诗 · 4 = 传说 · 5 = 神话
## ⚠ `Design/05-001` 里那套"粗劣 / 普通 / 稀有 / 高端 / 罕见 / 传说"是**旧命名**（已被 `D-62` 取代），
## 而且**下标还错位**（旧"稀有"= 现在下标 2「高端」、旧"高端"= 现在下标 3「史诗」）——
## 读旧规格时务必对照，别把"宝藏房下限 = 稀有"错读成下标 3。本文件**只按下标算、不引用名字**。

## 档位常数：6 档，下标 0..5
const RARITY_COUNT := 6
## `D-58`：上移**封顶「传说」**（下标 5）—— 不下移、不超过它
const RARITY_CAP := 5

## ============================================================
## ① 基础权重表（`D-53` / `D-58` / `D-60`）—— **不随关卡变化**
## ============================================================
## 下标含义（`D-62` 后的名字）：0 普通 · 1 精良 · **2 高端** · 3 史诗 · 4 传说 · 5 神话
const W_NORMAL: Array[float] = [40.0, 30.0, 15.0, 10.0, 4.0, 1.0]
## 精英：同一套**去掉最低档**（`D-53` ②：50/25/17/7/2）
const W_ELITE: Array[float] = [0.0, 50.0, 25.0, 17.0, 7.0, 2.0]
## 宝藏房：**从下标 2（高端）起**、逐档 20/35/30/15（`D-60`；旧文里这一档叫"稀有"）
const W_TREASURE: Array[float] = [0.0, 0.0, 20.0, 35.0, 30.0, 15.0]
## Boss：**必定下标 3（史诗）及以上**、相对权重 10:4:1（`D-53` ③；旧文里是"必定高端及以上"）
const W_BOSS: Array[float] = [0.0, 0.0, 0.0, 10.0, 4.0, 1.0]
## 商店：`D-61` ⑤ 只定了"买新武器时旧武器落地"，**库存品质分布未定** ⇒ 先复用普通怪那一套并标 `⏳ 待设计给数`
const W_SHOP: Array[float] = [40.0, 30.0, 15.0, 10.0, 4.0, 1.0]

const MIN_NORMAL := 0
const MIN_ELITE := 1
const MIN_TREASURE := 2
const MIN_BOSS := 3
const MIN_SHOP := 0

## ============================================================
## ② 阶段上移（`D-58` ⑤；标 `（初值，待数值验证）`）
## ============================================================
const STAGE_MIN := 1
const STAGE_MAX := 5
## 阶段系数：乘在**属性**上（不参与抽档）
const STAGE_MULT: Array[float] = [1.00, 1.20, 1.45, 1.75, 2.10]
## 档位上移区间（闭区间，逐关）：`+0 / +1 / +1~2 / +2~3 / +3`
const STAGE_SHIFT_LO: Array[int] = [0, 1, 1, 2, 3]
const STAGE_SHIFT_HI: Array[int] = [0, 1, 2, 3, 3]

## ============================================================
## ③ 内容规则（`D-61`，与品质**正交**）
## ============================================================
## 普通怪：10% 血药 / 5% 掉"武器或装备"（`D-61` ①）
## 【`Design/20 §7` / `task-19`】普通怪单只产出（**经济下调**：波次化后金币不膨胀）
##
## ⚠ **这些是"第 1 关"的档（`D-112`④a）**：金币 `(3,8)→(1,3)`、血药 `0.10→0.04`、
## 掉落 `0.05→0.02`、材料改"每 17 只 10 个"（见 `MATERIAL_NORMAL_NUM/DEN`；**`D-159`**）。
## ⛔ **不许动**：`NORMAL_LOOT_EQUIPMENT_SHARE` / `W_NORMAL` / `STAGE_MULT` /
## `STAGE_SHIFT_LO/HI` / `PRICE_BY_RARITY` / `WEAPON_PRICE_MULT`（商店价格**一位不动**）。
const NORMAL_POTION_CHANCE := 0.04
## 【`D-276`】用户 2026-10-24：「调高装备爆率现在很难凑齐整套」⇒ 0.02 → 0.08。
## 只提"掉不掉装备"这一环：`NORMAL_LOOT_EQUIPMENT_SHARE` 仍是 7:3（⛔ 不动）。
const NORMAL_LOOT_CHANCE := 0.08
## 【`D-63` / 用户 2026-10-09 裁决】那 5% 里"**武器 : 装备 = 3 : 7**"（**装备 70% / 武器 30%**）。
## 用户原话：「**7：3，我希望武器更为少见**」⇒ 与 `D-55`（武器主要来自宝藏房 / Boss）一致，
## 普通怪只是**低概率补充渠道**。⚠ `⏳ 暂定`；改这里会同时改 `plan_for()` 的产出与 `auto_test` 的统计断言。
const NORMAL_LOOT_EQUIPMENT_SHARE := 0.7
## 精英：必掉 2 件装备 + 1 把同类型武器 + 1 个血药（`D-61` ② + `D-57`）
const ELITE_EQUIPMENT := 2
const ELITE_POTION := 1
## 宝藏房：近战/远程二选一 + 2 件装备（`D-61` ③）
const TREASURE_EQUIPMENT := 2
## Boss：**恒 2 把（1 近战 + 1 远程）** + 装备（`D-61` ④ + `D-59` ①：**不是 4 把**）
const BOSS_WEAPON_MELEE := 1
const BOSS_WEAPON_RANGED := 1
const BOSS_EQUIPMENT := 3

## ============================================================
## ④ 金币 / 材料（`D-56` / `05-005`；标 `⏳ 可调`）
## ============================================================
## ⚠ **金币数值的唯一的字面值落点已搬到 `scripts/data/economy.gd`**（`D-161`：金币 =
## **固定数值 × 关卡系数**）—— 这两行现在是它的**别名**（名字保留 ⇒ 既有引用一行都不用改）。
## ⚠ 【`Design/20 §7` / `task-19`】**金币下调 `(3,8) → (1,3)`**（一关 26 只 ⇒ 期望 52，原为 143）；
## 【`Design/28 §1.1`】**这两个区间就是"第 1 关现值"= 基准值**，随关缩放由 `Economy.scale()` 完成。
const GOLD_NORMAL: Vector2i = Economy.GOLD_NORMAL_BASE
const GOLD_ELITE: Vector2i = Economy.GOLD_ELITE_BASE
## 材料：`05-005` 原文"每只小怪都掉"被 **`Design/20 §7` 覆盖**为
## **"每 17 只掉 10 个"**（`MATERIAL_NORMAL` 保持不变 = **每次掉 1 个**，"每 17 只掉 10 次"）。
## 【**`D-159`（用户 2026-10-17 追认）**】一关 **17 杀**（`D-158` 五间口径 = 4/4/9）⇒ **恰好 10 个**
##（`floor(17 × 10 / 17) = 10`）⇒ 按"材料 2 元/件"**一关正好锻 5 件**（`E36` 成立）。
## 逐房差分（房大小 4/4/9）= **2 / 2 / 6** —— 玩家进休息层时手里**正好 10 个材料**。
## ⚠ 频率规则是**纯函数**（见 `material_count_for_kills` / `material_drop_for_kill`）：
## **累加器（已击杀总数）放调用方**（`game.gd::run_kills`）—— **库不持有任何状态**
##（规格硬要求：`LootLibrary` 必须保持纯函数，测试才好断言、也不会跨局串味）。
const MATERIAL_NORMAL := 1
## 【`Design/20 §7` + **`D-159`**】材料频率 = `MATERIAL_NORMAL_NUM / MATERIAL_NORMAL_DEN` = **10 / 17**。
## ⚠ **两个常量分开写**（不是算好的 0.588…）：断言要的就是 `floor(kills × 10 / 17)` 这个**整数规则**，
## 而 4/8/17/26 ⇒ **2/4/10/15** 正是它区别于"每 N 只 1 个"这类近似的判据（`task-19` 钉子）。
const MATERIAL_NORMAL_NUM := 10
const MATERIAL_NORMAL_DEN := 17
const MATERIAL_ELITE := 2
const MATERIAL_BOSS := 3

## 【纯函数】累计击杀 `kills` 只时，材料**应当累计掉落**的总个数 = `floor(kills × NUM / DEN)`。
## ⚠ 整数除法在非负数上就是 `floor`（GDScript 的 `/` 对 int 截断向零）⇒ 不要写成浮点再 `int()`
##（浮点会在 17×10/17 = 10.0 这种"刚好整除"的点位上给出同样的值，但**规则表达**不清晰）。
static func material_count_for_kills(kills: int) -> int:
	return (maxi(kills, 0) * MATERIAL_NORMAL_NUM) / MATERIAL_NORMAL_DEN

## 【纯函数】第 `kills` 只（**1-based**）死亡时**本次**应掉几个材料
##（= 累计差分 ⇒ 总掉落永远恰好等于 `material_count_for_kills()`，不会"每只都掷一次"而漂）。
static func material_drop_for_kill(kills: int) -> int:
	return material_count_for_kills(kills) - material_count_for_kills(kills - 1)

# ============================================================ 表
## 全部掉落表（id → `LootTable`）。**四张怪/房表 + Boss 完美表 + 商店表**
static func tables() -> Dictionary:
	var out: Dictionary = {}
	out["normal"] = LootTable.new("normal", LootTable.SourceKind.NORMAL, MIN_NORMAL, W_NORMAL)
	out["elite"] = LootTable.new("elite", LootTable.SourceKind.ELITE, MIN_ELITE, W_ELITE)
	out["treasure"] = LootTable.new("treasure", LootTable.SourceKind.TREASURE, MIN_TREASURE, W_TREASURE)
	out["boss"] = LootTable.new("boss", LootTable.SourceKind.BOSS, MIN_BOSS, W_BOSS)
	var perfect := LootTable.new("boss_perfect", LootTable.SourceKind.BOSS_PERFECT, MIN_BOSS, W_BOSS)
	perfect.is_perfect = true
	out["boss_perfect"] = perfect
	out["shop"] = LootTable.new("shop", LootTable.SourceKind.SHOP, MIN_SHOP, W_SHOP)
	return out

## 按来源种类取表
static func table_for(kind: int) -> LootTable:
	match kind:
		LootTable.SourceKind.ELITE:
			return tables()["elite"]
		LootTable.SourceKind.TREASURE:
			return tables()["treasure"]
		LootTable.SourceKind.BOSS:
			return tables()["boss"]
		LootTable.SourceKind.BOSS_PERFECT:
			return tables()["boss_perfect"]
		LootTable.SourceKind.SHOP:
			return tables()["shop"]
		_:
			return tables()["normal"]

# ============================================================ ① 抽档（纯）
## 按来源权重抽一个品质档（**不含阶段上移**，含来源下限夹取）。
## 返回 `0..5`；权重配错（总和 ≤ 0）时返回该表的 `min_rarity`（不崩）。
static func roll_rarity(kind: int, rng: RandomNumberGenerator) -> int:
	var table := table_for(kind)
	var total := table.weight_total()
	if total <= 0.0:
		return table.min_rarity
	var pick := rng.randf() * total
	var acc := 0.0
	for i in table.weights.size():
		acc += table.weights[i]
		if pick < acc:
			return maxi(i, table.min_rarity)
	return maxi(table.weights.size() - 1, table.min_rarity)

# ============================================================ ② 阶段（纯）
## 大关序号（1~5）→ 阶段下标（0~4），越界夹取（**不外推**：大关 6 仍按 5 处理）
static func stage_index(stage: int) -> int:
	return clampi(stage - STAGE_MIN, 0, STAGE_MAX - STAGE_MIN)

## 阶段系数（乘在**属性**上；`D-58` ⑤）
static func stage_stat_mult(stage: int) -> float:
	return STAGE_MULT[stage_index(stage)]

## 本阶段的档位上移量（在 `[LO, HI]` 内均匀随机；`rng` 传 `null` 取 `LO`，便于期望值计算）
static func stage_shift(stage: int, rng: RandomNumberGenerator = null) -> int:
	var idx := stage_index(stage)
	var lo := STAGE_SHIFT_LO[idx]
	var hi := STAGE_SHIFT_HI[idx]
	if hi <= lo or rng == null:
		return lo
	return rng.randi_range(lo, hi)

## **完整的一次抽档**（`D-58` ⑤ 的顺序：权重抽档 → 大关上移 → 夹下限/封顶）
## ⚠ 阶段**系数**不在这里（它是乘属性的，见 `stage_stat_mult()`）—— 顺序上是"最后一步"，
## 但它作用在**属性**上而不是档位上，所以不进这个函数。
static func roll_rarity_at_stage(kind: int, stage: int, rng: RandomNumberGenerator, luck: float = 0.0) -> int:
	var base := roll_rarity(kind, rng)
	var min_r := table_for(kind).min_rarity
	var shifted := base + stage_shift(stage, rng)
	# 完美通关（`D-59`）：**内容相同、品质更高** —— 再上移一档（同样封顶/夹下限）
	if table_for(kind).is_perfect:
		shifted += 1
	# 【`D-259`】幸运（`luck` 词条）：每 1 点 = 1% 概率再上移一档。
	# ⚠ 只在 luck > 0 时**额外掷一次** ⇒ luck = 0 的随机序列与改前逐位相同（老种子/老测试不受影响）。
	if luck > 0.0 and rng != null and rng.randf() < clampf(luck / 100.0, 0.0, 1.0):
		shifted += 1
	# 夹取顺序很重要：**先夹下限、再封顶**，否则"下限本身就是传说"的极端配置会被封顶压坏
	return clampi(shifted, min_r, RARITY_CAP)

## 某来源在某阶段的**品质期望值**（纯函数、不抽样）—— 测试用它证明"阶段 5 > 阶段 1"
## 用的是上移区间的**下界**（保守），所以它绝不会高估。
static func expected_rarity(kind: int, stage: int) -> float:
	var table := table_for(kind)
	var total := table.weight_total()
	if total <= 0.0:
		return float(table.min_rarity)
	var ev := 0.0
	for i in table.weights.size():
		if table.weights[i] <= 0.0:
			continue
		var p := table.weights[i] / total
		var r := maxi(i, table.min_rarity) + STAGE_SHIFT_LO[stage_index(stage)]
		if table.is_perfect:
			r += 1
		ev += p * float(clampi(r, table.min_rarity, RARITY_CAP))
	return ev

# ============================================================ ③ 内容规则（纯）
## 生成"这一只怪 / 这个节点**掉什么内容**"的清单（与品质正交）。
##
## 返回 `Array[Dictionary]`，每项形如：
##   `{ "type": "equipment"|"weapon"|"held", "count": int, "kind": "melee"|"ranged"|"choice"|"" }`
##   * 普通怪那 5% 已经在**这里**按 `D-63`（装备 70% / 武器 30%）落成 `equipment` 或 `weapon`，
##     **不再是"待定的 loot"** ⇒ 上层可以无条件按 `type` 发放。
##   * `kind = "choice"` = 宝藏房的"近战 / 远程二选一"（`D-61` ③：其中一个箱子在被选后消失）。
##
## `held_kind`：玩家**当前手持**的武器类型（`WeaponData.Kind`；-1 = 未知）——
## 精英的"1 把同类型武器"（`D-61` ②）用它；未知时退化成"不指定类型"（交给上层）。
static func plan_for(kind: int, rng: RandomNumberGenerator, held_kind: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match kind:
		LootTable.SourceKind.NORMAL:
			if rng.randf() < NORMAL_POTION_CHANCE:
				out.append({"type": "held", "count": 1, "kind": ""})
			if rng.randf() < NORMAL_LOOT_CHANCE:
				# 【`D-63`】5% 触发后：**装备 70% / 武器 30%**（`randf() < 0.7` ⇒ 出装备）
				if rng.randf() < NORMAL_LOOT_EQUIPMENT_SHARE:
					out.append({"type": "equipment", "count": 1, "kind": ""})
				else:
					out.append({"type": "weapon", "count": 1, "kind": ""})
		LootTable.SourceKind.ELITE:
			out.append({"type": "equipment", "count": ELITE_EQUIPMENT, "kind": ""})
			var wkind := ""
			if held_kind == 0:
				wkind = "ranged"
			elif held_kind == 1:
				wkind = "melee"
			out.append({"type": "weapon", "count": 1, "kind": wkind})
			out.append({"type": "held", "count": ELITE_POTION, "kind": ""})
		LootTable.SourceKind.TREASURE:
			out.append({"type": "weapon", "count": 1, "kind": "choice"})
			out.append({"type": "equipment", "count": TREASURE_EQUIPMENT, "kind": ""})
		LootTable.SourceKind.BOSS, LootTable.SourceKind.BOSS_PERFECT:
			# ⚠ **恒 2 把**（1 近战 + 1 远程），完美通关只换品质表（`D-59` ①②）
			out.append({"type": "weapon", "count": BOSS_WEAPON_MELEE, "kind": "melee"})
			out.append({"type": "weapon", "count": BOSS_WEAPON_RANGED, "kind": "ranged"})
			out.append({"type": "equipment", "count": BOSS_EQUIPMENT, "kind": ""})
		_:
			pass  # 商店：内容由商店自己的库存逻辑给（`D-61` ⑤ 只定了"旧武器落地"）
	return out

# ============================================================ ④ 金币 / 材料（纯）
## 金币**基准**区间（`D-56`）。清房**不额外给** ⇒ 没有"清房"这一档。
## 【`D-161` / `Design/28 §1.1`】数值本身住在 `Economy`（单一事实源）⇒ 这里只是**转发**；
## 本函数返回的是**未缩放**的基准区间（掷点用 `roll_gold()`，⛔ 别拿端点自己乘系数）。
static func gold_range(kind: int) -> Vector2i:
	return Economy.gold_base_range(kind)

## 掷一只怪的金币（均匀随机、**每只独立掷点**）。
## 【`D-161` / `Design/28 §2.3`】**先掷基准整数、再乘关卡系数取整** ⇒ `stage == 1` 与改造前
## **逐位相同**（`COEFF[1] = 1.0`），`stage == n` 时 == `roundi(基准 × COEFF[n])`。
## ⚠ `stage` **有默认值 1** ⇒ 既有调用点（`game.gd` / `tests/`）一行都不用改，行为也不变。
static func roll_gold(kind: int, rng: RandomNumberGenerator, stage: int = 1) -> int:
	return Economy.roll_gold(kind, rng, stage)

## 材料数（`05-005`：每只小怪都掉；BOSS 前能锻 5 件）
static func material_count(kind: int) -> int:
	match kind:
		LootTable.SourceKind.ELITE:
			return MATERIAL_ELITE
		LootTable.SourceKind.BOSS, LootTable.SourceKind.BOSS_PERFECT:
			return MATERIAL_BOSS
		LootTable.SourceKind.TREASURE, LootTable.SourceKind.SHOP:
			return 0
		_:
			return MATERIAL_NORMAL
