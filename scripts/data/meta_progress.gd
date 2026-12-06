class_name MetaProgress
extends RefCounted

## ============================================================================
## 【`Design/02` 02-015 / A4】局外成长：角色 1~4 级每级给**固定**加成（用户 2026-10-19 定值）
## ============================================================================
##
## 【为什么是一张表，不是 `match level:`】`Design/02` 明文要求"等级表必须数据驱动"
## （换数值只改这一处、不碰流程）。`D-166` 的授权下数值按用户 2026-10-19 给的定值落地。
##
## 【"初始"的含义】这些加成在**每局开局**由 `game.gd::_apply_meta_progress()` 施加一次，
## 与局内三选一（`RunUpgrades`）**同一批接缝**（`player.add_run_*` / `weapons.fire_rate_mult`），
## 但**来源不同**：局外等级是"这局一开始就有的"，局内升级是"这局打出来的"。
## ⚠ 玩家死亡/通关后 `reset_run_bonuses()` 会把这些一并清掉，下一局按当前等级**重新施一次**
##   ⇒ 不会跨局叠加。
##
## 【等级来源】`SaveData.character_levels`（缺省 1 级）；`character_exp` 目前**没有生产端**
## （`Design/02` 02-015 的数值未给），本轮只做"等级 → 加成"，不做加经验。
##
## 【词表】`hp` / `attack_speed_pct` / `move_speed_pct` / `crit_pct` / `melee_damage_pct`，
## 未出现的键 = 该级不给这一项。查询一律走 `bonus_for()`（**累计 1..level**）。

## 表：角色 id → 等级 → 该级新增的加成
const TABLE := {
	&"ranger": {
		1: {"hp": 2},
		2: {"attack_speed_pct": 5.0},
		3: {"move_speed_pct": 2.5},
		4: {"crit_pct": 5.0},
	},
	&"samurai": {
		1: {"hp": 4},
		2: {"attack_speed_pct": 10.0},
		3: {"move_speed_pct": 5.0},
		4: {"melee_damage_pct": 5.0},
	},
	## 【`D-265`】法师：`D-235` 新角色没有局外表 ⇒ 用同样的四类加成补一份（数值自定，见 Q58）
	&"mage": {
		1: {"hp": 2},
		2: {"attack_speed_pct": 5.0},
		3: {"move_speed_pct": 3.0},
		4: {"crit_pct": 5.0},
	},
}

const MAX_LEVEL: int = 4

## 【`D-265`】局外升级价格：`LEVEL_COST_BASE × 当前等级`（1→2 花 100、2→3 花 200、3→4 花 300）。
## 只花 `premium_currency`（局外货币）。⛔ 别在 UI 里再写死价格，统一走 `level_cost()`。
const LEVEL_COST_BASE: int = 100

## 【`D-274`】局外**角色**经验：按本局进度发（用户 2026-10-24 口径「角色也会根据局内通关进度获得局外经验」）。
## `rooms` = 本局累计到达的房间数（跨大关累计）、`stage` = 打到的第几关、`won` = 是否通关。
## ⚠ 这里只算"发多少"，加经验/升级在 `SaveData.add_character_exp()` 里做（单一出口）。
const EXP_PER_ROOM: int = 8
const EXP_PER_STAGE: int = 20
const EXP_WIN_BONUS: int = 60

## 从 `level` 升到 `level+1` 所需的**角色经验**；已满级返回 -1（和 `level_cost()` 同约定）。
## 120 / 240 / 360 ⇒ 一局第 1 关正常推进（≈9 房 + 通关）约升 1 级。
const EXP_NEED_BASE: int = 120

static func exp_need(level: int) -> int:
	var lv := clampi(level, 1, MAX_LEVEL)
	if lv >= MAX_LEVEL:
		return -1
	return EXP_NEED_BASE * lv

## 本局应发的角色经验（纯函数，⛔ 不读存档）。
static func run_exp(rooms: int, stage: int, won: bool) -> int:
	var out := maxi(0, rooms) * EXP_PER_ROOM + maxi(1, stage) * EXP_PER_STAGE
	if won:
		out += EXP_WIN_BONUS
	return out

## 从 `level` 升到 `level+1` 的价格；已满级返回 -1。
static func level_cost(level: int) -> int:
	var lv := clampi(level, 1, MAX_LEVEL)
	if lv >= MAX_LEVEL:
		return -1
	return LEVEL_COST_BASE * lv

## 某角色到 `level` 级为止的**累计**加成（`level` 会被夹到 0..MAX_LEVEL）。
## 返回的字典只含表里出现过的键；调用方用 `get(key, 0)` 读。
static func bonus_for(character_id: StringName, level: int) -> Dictionary:
	var out := {}
	var rows: Dictionary = TABLE.get(character_id, {})
	var top := clampi(level, 0, MAX_LEVEL)
	for lv in range(1, top + 1):
		var row: Dictionary = rows.get(lv, {})
		for k in row.keys():
			out[k] = float(out.get(k, 0.0)) + float(row[k])
	return out

## 某级**新给**的加成（UI 显示"这一级升了什么"用；越界返回空字典）。
static func level_up_bonus(character_id: StringName, level: int) -> Dictionary:
	var rows: Dictionary = TABLE.get(character_id, {})
	if level < 1 or level > MAX_LEVEL:
		return {}
	return (rows.get(level, {}) as Dictionary).duplicate()

## 人话描述（大厅/收藏室将来要展示时直接用；⛔ 不要再复制一份文案）。
static func describe(key: String, amount: float) -> String:
	match key:
		"hp":
			return "初始生命上限 +%d" % int(amount)
		"attack_speed_pct":
			return "初始攻速 +%s%%" % _fmt(amount)
		"move_speed_pct":
			return "初始移速 +%s%%" % _fmt(amount)
		"crit_pct":
			return "暴击率 +%s%%" % _fmt(amount)
		"melee_damage_pct":
			return "近战武器伤害 +%s%%" % _fmt(amount)
		_:
			return "%s +%s" % [key, _fmt(amount)]

static func _fmt(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return String.num(v, 1)

## 悬停提示用：把累计加成拼成多行文本（大厅角色卡用；空加成返回"暂无"）。
static func tooltip_for(character_id: String, level: int) -> String:
	var bonus := bonus_for(StringName(character_id), level)
	if bonus.is_empty():
		return "等级 %d：暂无加成" % level
	var parts := PackedStringArray()
	for k in bonus.keys():
		parts.append(describe(String(k), float(bonus[k])))
	return "等级 %d 累计加成：\n%s" % [level, "\n".join(parts)]
