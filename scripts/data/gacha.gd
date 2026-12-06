class_name Gacha
extends RefCounted

## ============================================================================
## 抽奖（`D-210`，用户 2026-10-19 给定奖池）
## ============================================================================
##
## 用户原话：「奖池为 500 局外货币一次，内容包括 50 局外货币、100 局外货币、500 局外货币、
## 1000 局外货币、+1（即不仅本次重新抽取还可以免费再抽取一次）、游侠皮肤、武士皮肤；
## 抽出皮肤概率为 10%，后续皮肤增多的话单个皮肤概率下降但是抽出皮肤的概率不变；
## +1 为 10%，其余由低到高分别为 40% 30% 7.5% 2.5%」。
##
## 【概率表】货币 80%（50→40% / 100→30% / 500→7.5% / 1000→2.5%）
##           +1 10% / 皮肤合计 10%（在当前奖池里均匀分）
## 【为什么这样分区间】纯数据驱动：改 `MONEY_TABLE` 或加皮肤行即可，⛔ 不在 UI 里写概率。
##
## 【自主决定 —— 用户没说的边界，记进 Q23】
## - **重复皮肤**：皮肤已全拥有时抽到皮肤 ⇒ 折现 `DUP_SKIN_REFUND = 500` 货币（等于退一次抽奖钱）。
## - **+1 可叠加**：免费次数记在存档 `gacha_free_pulls`，可累计。
## - **抽奖不消耗其它资源**，也不改局内金币。

const COST: int = 500
const SKIN_CHANCE: float = 0.10
const FREE_PULL_CHANCE: float = 0.10
const DUP_SKIN_REFUND: int = 500

## [金额, 概率]，按金额从低到高（用户口径 40/30/7.5/2.5）。
const MONEY_TABLE: Array = [
	[50, 0.40],
	[100, 0.30],
	[500, 0.075],
	[1000, 0.025],
]


static func money_chance() -> float:
	var total := 0.0
	for row in MONEY_TABLE:
		total += float(row[1])
	return total


## 抽一次的结果（**纯函数，不写存档**）：
## `{"kind": &"currency"|&"free_pull"|&"skin", "amount": int, "skin": StringName, "refund": bool}`
static func roll(rng: RandomNumberGenerator, owned: Array) -> Dictionary:
	var p := rng.randf()
	var acc := 0.0
	for row in MONEY_TABLE:
		acc += float(row[1])
		if p < acc:
			return {"kind": &"currency", "amount": int(row[0])}
	if p < money_chance() + FREE_PULL_CHANCE:
		return {"kind": &"free_pull"}
	# 皮肤：在当前"未拥有"的皮肤里均匀抽；全拥有 ⇒ 折现
	var owned_ids := {}
	for o in owned:
		owned_ids[StringName(o)] = true
	var available: Array[StringName] = []
	for id in Skins.pool():
		if not owned_ids.has(id):
			available.append(id)
	if available.is_empty():
		return {"kind": &"currency", "amount": DUP_SKIN_REFUND, "refund": true}
	var pick: StringName = available[rng.randi_range(0, available.size() - 1)]
	return {"kind": &"skin", "skin": pick}


## 【`D-272`】转盘的扇区表（界面照着画，⛔ 概率/金额只从这里取）。
## 每项：`{"kind": &"currency"|&"free_pull"|&"skin", "amount": int, "chance": float, "label": String}`
## 顺序即画在盘上的顺序；`chance` 之和必须 = 1.0（转盘扇区按概率成比例）。
static func sectors() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in MONEY_TABLE:
		out.append({
			"kind": &"currency",
			"amount": int(row[0]),
			"chance": float(row[1]),
			"label": "%d" % int(row[0]),
		})
	out.append({
		"kind": &"free_pull",
		"amount": 0,
		"chance": FREE_PULL_CHANCE,
		"label": "+1",
	})
	out.append({
		"kind": &"skin",
		"amount": 0,
		"chance": SKIN_CHANCE,
		"label": "皮肤",
	})
	return out


## 奖池文案（给界面用；概率不写死在 UI）。
static func odds_lines() -> Array[String]:
	var out: Array[String] = []
	for row in MONEY_TABLE:
		out.append("%d 货币 · %s%%" % [int(row[0]), _pct(float(row[1]))])
	out.append("免费再抽 +1 · %s%%" % _pct(FREE_PULL_CHANCE))
	out.append("角色皮肤 · %s%%（皮肤越多单个越低）" % _pct(SKIN_CHANCE))
	return out


static func _pct(v: float) -> String:
	var n := v * 100.0
	if is_equal_approx(n, round(n)):
		return str(int(round(n)))
	return "%.1f" % n
