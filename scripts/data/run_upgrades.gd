class_name RunUpgrades
extends RefCounted

## ============================================================================
## 局内等级 + 三选一（`Design/02 02-005` · E5 / E40 / E57；`D-196`）
## ============================================================================
##
## 【职责】**纯规则 + 纯数据**：经验、等级、候选池、刷新费用、兜底金币。
## 一个节点都不碰 —— 选项的"落值"由 `game.gd::_apply_run_upgrade()` 做（它才持有玩家/金币）。
##
## 【规格里**有**的（不许偏离）】
##   · 局内经验 → 局内等级 → **玩家自己从选项里选**（C12：不是自动固定加点）；
##   · 三大类：角色强化 / 武器强化 / 数值强化；
##   · 每次升级**随机出现** 3 个候选（不是固定一类一个）；
##   · 每次升级 **3 次刷新机会**，第 1 次**免费**，后两次**消耗递增金币**，且随关卡/等级变贵；
##   · 三选一都烂 ⇒ 可**放弃本次升级换金币**（金币兜底）；
##   · 空手（`E81`：= 锻体态）⇒ **必定「1 个角色强化 + 2 个数值强化」**。
##
## 【规格里**没有**、本文件按 `D-166` 先给推荐默认值的（待拍板，见 `NIGHT_QUESTIONS Q15`）】
##   · 每级所需经验曲线 / 单只怪给多少经验；
##   · 每条强化的具体数值；
##   · 刷新的金币数、兜底的金币数。
## ⇒ 全部集中在下面这几个 `const` / `POOL` 里，改值只改这一处（不许散到调用点）。
##
## 【⛔ 刻意不做（等设计定稿）】
##   · 锻体态的**进入/退出**判定（`E57` 的"本局不可逆"）+ 锻体专属装备 + 锻体商店位；
##     本轮只兑现 E40 的**池子保证**：判定用 `has_weapon`，注释里写明"锻体落地后换成
##     `is_body_refining`"。
##   · 恶魔重选（`03-005`）、装备强化（还没有装备强化系统）。

# ---------------------------------------------------------------- 数值（默认值）
## 升到下一级所需经验 = `EXP_BASE + EXP_STEP × (当前等级 - 1)`（线性，直观、易解释）。
const EXP_BASE: int = 8
const EXP_STEP: int = 4
## 等级上限：一局打到 30 级 ≈ 需要 1898 点经验（远超一局产出），实际是"不设硬墙"。
const MAX_LEVEL: int = 30

## 单只普通怪 / Boss 的经验。
const EXP_PER_KILL: int = 1
const EXP_PER_BOSS: int = 5

## 每次升级最多刷新 3 次（第 1 次免费）。费用 = `REFRESH_BASE_COST + REFRESH_COST_STEP × 已刷新次数`
## `+ REFRESH_STAGE_STEP × (大关 - 1)`：越往后越贵。
const REFRESH_MAX: int = 3
const REFRESH_BASE_COST: int = 8
const REFRESH_COST_STEP: int = 4
const REFRESH_STAGE_STEP: int = 2

## 金币兜底 = `FALLBACK_BASE_GOLD + FALLBACK_STEP_GOLD × (等级 - 1)`。
const FALLBACK_BASE_GOLD: int = 10
const FALLBACK_STEP_GOLD: int = 5

## 【`D-224` / `Design/02` E41】每种升级分三档：白银 / 黄金 / 棱彩。
## 设计文件只给了**每档的数值**，没给出现概率 ⇒ 暂定 60 / 30 / 10（`Q28` 待拍板；要改只改这里）。
## `tiers` 里 `null` = 该档不提供这条（例：射速没有棱彩档、弹匣只有棱彩档）。
const TIER_NAMES: Array[String] = ["白银", "黄金", "棱彩"]
const TIER_WEIGHTS: Array[int] = [60, 30, 10]

## 候选池：`id` 是 `game.gd::_apply_run_upgrade()` 的 switch 键。
## 角色类数值取 `Design/02` E41 表：生命上限 2.5/5/15%、移速 1/2/5%、暴击率 5/10/25%；
## 设计没给的三条（无敌时间 / 吸血 / 抗性）按同档位量级自定，记 `Q31`。
const ROLE_POOL: Array = [
	{"id": &"max_hp_pct", "name": "强健心脏", "tiers": [
		{"amount": 2.5, "desc": "最大生命 +2.5%"},
		{"amount": 5.0, "desc": "最大生命 +5%"},
		{"amount": 15.0, "desc": "最大生命 +15%"},
	]},
	{"id": &"iframes", "name": "铁皮", "tiers": [
		{"amount": 0.05, "desc": "受击无敌时间 +0.05 秒"},
		{"amount": 0.10, "desc": "受击无敌时间 +0.10 秒"},
		{"amount": 0.20, "desc": "受击无敌时间 +0.20 秒"},
	]},
	{"id": &"lifesteal", "name": "饮血", "tiers": [
		{"amount": 1.0, "desc": "每次击杀回复 1 点生命"},
		{"amount": 2.0, "desc": "每次击杀回复 2 点生命"},
		{"amount": 3.0, "desc": "每次击杀回复 3 点生命"},
	]},
]
const NUMERIC_POOL: Array = [
	{"id": &"speed", "name": "疾行", "tiers": [
		{"amount": 1.0, "desc": "移动速度 +1%"},
		{"amount": 2.0, "desc": "移动速度 +2%"},
		{"amount": 5.0, "desc": "移动速度 +5%"},
	]},
	{"id": &"crit", "name": "锐目", "tiers": [
		{"amount": 0.05, "desc": "近战暴击率 +5%"},
		{"amount": 0.10, "desc": "近战暴击率 +10%"},
		{"amount": 0.25, "desc": "近战暴击率 +25%"},
	]},
	{"id": &"resist", "name": "硬壳", "tiers": [
		{"amount": 5.0, "desc": "受到伤害 −5%（上限 −40%）"},
		{"amount": 10.0, "desc": "受到伤害 −10%（上限 −40%）"},
		{"amount": 20.0, "desc": "受到伤害 −20%（上限 −40%）"},
	]},
]
const WEAPON_POOL: Array = [
	{"id": &"w_damage", "name": "磨刀", "tiers": [
		{"amount": 5.0, "desc": "当前武器伤害 +5%"},
		{"amount": 10.0, "desc": "当前武器伤害 +10%"},
		{"amount": 30.0, "desc": "当前武器伤害 +30%"},
	]},
	{"id": &"w_fire", "name": "快机", "tiers": [
		{"amount": 10.0, "desc": "射速 +10%"},
		{"amount": 20.0, "desc": "射速 +20%"},
		null,
	]},
	{"id": &"w_reload", "name": "顺装", "tiers": [
		{"amount": 10.0, "desc": "换弹速度 +10%"},
		{"amount": 20.0, "desc": "换弹速度 +20%"},
		{"amount": 35.0, "desc": "换弹速度 +35%"},
	]},
]

## 【`D-234` / `Design/02` E41】装备类强化：**没有白银档**（设计原话）。
## 黄金 = 随机 3 个部位品质 +1；棱彩 = 品质最高的 3 个部位**直接拉满**（`E58` 推荐解读 ②）。
## `amount` 是"品质 +N"：1 = 黄金那一档，5 = 拉到上限（`EquipmentData.rarity` 顶格 5）。
const EQUIP_POOL: Array = [
	{"id": &"eq_upgrade", "name": "淬炼", "tiers": [
		null,
		{"amount": 1.0, "desc": "随机 3 个部位品质 +1"},
		{"amount": 5.0, "desc": "品质最高的 3 个部位直接拉满"},
	]},
]

const CAT_ROLE := &"role"
const CAT_NUMERIC := &"numeric"
const CAT_WEAPON := &"weapon"
## 【`D-234` / `Design/02` E41 第三类】装备强化：没有白银档，只有黄金 / 棱彩。
const CAT_EQUIP := &"equip"

## 类别中文名（界面用）。
const CAT_NAMES: Dictionary = {
	CAT_ROLE: "角色强化",
	CAT_NUMERIC: "数值强化",
	CAT_WEAPON: "武器强化",
	CAT_EQUIP: "装备强化",
}

# ---------------------------------------------------------------- 状态
var level: int = 1
var exp: int = 0
## 已经升级、但玩家还没做选择的次数（>0 ⇒ 该开三选一）
var pending_levels: int = 0
## 本次升级的候选（`begin_choice()` 之后有效）
var offers: Array[Dictionary] = []
## 本次升级已经刷新了几次（0 = 还没刷过 ⇒ 下一次免费）
var refresh_used: int = 0
## 本次升级是否正开着三选一界面
var choice_open: bool = false

## 累计选择次数（按 id 统计；测试/统计用）
var chosen_counts: Dictionary = {}

# 累计加成（一局一清；由 `game.gd` 在开新局时 `reset()`）
var hp_bonus: int = 0
var speed_percent: float = 0.0
var crit_add: float = 0.0
var resist_percent: float = 0.0
var iframes_add: float = 0.0
var lifesteal: int = 0
## 武器百分比加成（0 = 没有；`game.gd` 折成倍率写给 `WeaponHolder`）
var weapon_damage_percent: float = 0.0
var weapon_fire_rate_percent: float = 0.0
var weapon_reload_percent: float = 0.0

func reset() -> void:
	level = 1
	exp = 0
	pending_levels = 0
	offers.clear()
	refresh_used = 0
	choice_open = false
	chosen_counts.clear()
	hp_bonus = 0
	speed_percent = 0.0
	crit_add = 0.0
	resist_percent = 0.0
	iframes_add = 0.0
	lifesteal = 0
	weapon_damage_percent = 0.0
	weapon_fire_rate_percent = 0.0
	weapon_reload_percent = 0.0

# ---------------------------------------------------------------- 经验 / 等级
## 从 `level` 升到 `level + 1` 需要多少经验。
func exp_need(lv: int = -1) -> int:
	var at: int = level if lv < 0 else lv
	return EXP_BASE + EXP_STEP * (at - 1)

## 还差多少经验升级（界面用）。
func exp_to_next() -> int:
	if level >= MAX_LEVEL:
		return 0
	return maxi(0, exp_need() - exp)

## 加经验并结算升级。返回**本次升了几级**（0 = 没升）。
func add_exp(amount: int) -> int:
	if amount <= 0 or level >= MAX_LEVEL:
		return 0
	exp += amount
	var gained := 0
	while level < MAX_LEVEL and exp >= exp_need():
		exp -= exp_need()
		level += 1
		pending_levels += 1
		gained += 1
	if level >= MAX_LEVEL:
		exp = 0
	return gained

## 单只怪的经验（召唤物在调用侧就已跳过 —— 与掉落同口径：零产出）。
func exp_for_kill(is_boss: bool) -> int:
	return EXP_PER_BOSS if is_boss else EXP_PER_KILL

# ---------------------------------------------------------------- 三选一：候选池
## 生成一次候选。`has_weapon` = 手上**有**武器（锻体落地后换成 `is_body_refining` 的反面）。
## `weapon_has_magazine` = 当前武器吃弹匣（否则"换弹速度"这条候选没有意义，剔除）。
## 【`D-234`】`has_armor` = 身上至少有一件防具（否则"装备强化"这条候选没有意义，剔除）。
func roll_offers(rng: RandomNumberGenerator, has_weapon: bool, weapon_has_magazine: bool = true,
		has_armor: bool = true) -> void:
	refresh_used = 0
	offers = _make_offers(rng, has_weapon, weapon_has_magazine, has_armor)

func _make_offers(rng: RandomNumberGenerator, has_weapon: bool,
		weapon_has_magazine: bool, has_armor: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not has_weapon:
		# 【E40 / E81】空手（锻体）⇒ 必定「1 角色 + 2 数值」。
		out.append(_pick_one(rng, ROLE_POOL, CAT_ROLE, out))
		out.append(_pick_one(rng, NUMERIC_POOL, CAT_NUMERIC, out))
		out.append(_pick_one(rng, NUMERIC_POOL, CAT_NUMERIC, out))
		return out

	var pool: Array = []
	pool.append_array(ROLE_POOL)
	pool.append_array(NUMERIC_POOL)
	for entry: Dictionary in WEAPON_POOL:
		if entry["id"] == &"w_reload" and not weapon_has_magazine:
			continue
		pool.append(entry)
	# 【`D-234`】装备类只在身上有防具时进池（空身时选它没有任何效果）
	if has_armor:
		pool.append_array(EQUIP_POOL)
	# 3 个**互不相同**的候选（同一条强化不重复出现）
	var guard := 0
	while out.size() < 3 and guard < 200:
		guard += 1
		var e := _pick_one(rng, pool, &"", out)
		if e.is_empty():
			continue
		out.append(e)
	return out

## 从池子里随机取一条**本次还没出现过**的，并补上类别字段。
func _pick_one(rng: RandomNumberGenerator, pool: Array, cat: StringName,
		used: Array) -> Dictionary:
	if pool.is_empty():
		return {}
	for _try in 64:
		var i := rng.randi_range(0, pool.size() - 1)
		var src: Dictionary = pool[i]
		if _offers_has(used, String(src["id"])):
			continue
		var entry: Dictionary = src.duplicate(true)
		if cat != &"":
			entry["cat"] = cat
		else:
			entry["cat"] = _cat_of(StringName(src["id"]))
		entry["cat_name"] = CAT_NAMES.get(entry["cat"], "强化")
		var tier := _roll_tier(rng, src.get("tiers", []))
		if tier < 0:
			continue
		var tv: Dictionary = src["tiers"][tier]
		entry["tier"] = tier
		entry["tier_name"] = TIER_NAMES[tier]
		entry["amount"] = float(tv.get("amount", 0.0))
		entry["desc"] = String(tv.get("desc", ""))
		return entry
	return {}

## 【`D-224`】按 `TIER_WEIGHTS` 掷一档；返回档位下标，-1 = 这条没有可用档。
## 只在该条**可提供的档**之间按权重归一（例：射速没有棱彩 ⇒ 只在白银/黄金之间按 60:30 分）。
static func _roll_tier(rng: RandomNumberGenerator, tiers: Array) -> int:
	var avail: Array[int] = []
	var total := 0
	for i in tiers.size():
		if tiers[i] == null:
			continue
		avail.append(i)
		total += TIER_WEIGHTS[i]
	if avail.is_empty() or total <= 0:
		return -1
	var roll := rng.randi_range(0, total - 1)
	var acc := 0
	for i in avail:
		acc += TIER_WEIGHTS[i]
		if roll < acc:
			return i
	return avail[avail.size() - 1]

func _offers_has(arr: Array, id: String) -> bool:
	for e in arr:
		if String(e.get("id", "")) == id:
			return true
	return false

static func _cat_of(id: StringName) -> StringName:
	for e in ROLE_POOL:
		if StringName(e["id"]) == id:
			return CAT_ROLE
	for e in WEAPON_POOL:
		if StringName(e["id"]) == id:
			return CAT_WEAPON
	for e in EQUIP_POOL:
		if StringName(e["id"]) == id:
			return CAT_EQUIP
	return CAT_NUMERIC

# ---------------------------------------------------------------- 刷新 / 兜底
## 下一次刷新的金币价；**0 = 免费**；-1 = 三次刷新已经用完。
func next_refresh_cost(stage: int = 1) -> int:
	if refresh_used >= REFRESH_MAX:
		return -1
	if refresh_used == 0:
		return 0
	return REFRESH_BASE_COST + REFRESH_COST_STEP * (refresh_used - 1) \
		+ REFRESH_STAGE_STEP * maxi(0, stage - 1)

## 金币兜底的量（放弃本次升级）。
func fallback_gold() -> int:
	return FALLBACK_BASE_GOLD + FALLBACK_STEP_GOLD * (level - 1)

## 记一次刷新（费用由调用方扣；这里只记账 + 重掷候选）。
func apply_refresh(rng: RandomNumberGenerator, has_weapon: bool,
		weapon_has_magazine: bool = true, has_armor: bool = true) -> void:
	refresh_used += 1
	offers = _make_offers(rng, has_weapon, weapon_has_magazine, has_armor)

## 玩家选中第 `index` 个候选 ⇒ 记入累计、扣掉一次待选。
func take_offer(index: int) -> Dictionary:
	if index < 0 or index >= offers.size():
		return {}
	var choice: Dictionary = offers[index]
	var id := String(choice.get("id", ""))
	chosen_counts[id] = int(chosen_counts.get(id, 0)) + 1
	pending_levels = maxi(0, pending_levels - 1)
	offers.clear()
	refresh_used = 0
	choice_open = false
	return choice

## 本局一共做过多少次三选一（`E59`：恶魔按这个数字发"额外选择"，且**不扣**已获属性）。
func total_chosen() -> int:
	var n := 0
	for v in chosen_counts.values():
		n += int(v)
	return n

## 放弃本次升级 ⇒ 换金币。返回应发的金币数（0 = 没有待选，什么也不做）。
func take_fallback() -> int:
	if pending_levels <= 0:
		return 0
	var gold := fallback_gold()
	pending_levels -= 1
	offers.clear()
	refresh_used = 0
	choice_open = false
	return gold
