import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def p(rel):
    return os.path.join(ROOT, rel)

def rd(rel):
    return io.open(p(rel), encoding='utf-8', newline='').read()

def wr(rel, s):
    io.open(p(rel), 'w', encoding='utf-8', newline='').write(s)

# ---------------- 1. run_upgrades.gd：三档池 + 掷档
rel = r'scripts\data\run_upgrades.gd'
s = rd(rel)
start = s.index('## 候选池：`id` 是 `game.gd::_apply_run_upgrade()` 的 switch 键。')
end = s.index('const CAT_ROLE := &"role"')
new_pools = '''## 【`D-224` / `Design/02` E41】每种升级分三档：白银 / 黄金 / 棱彩。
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

'''
s = s[:start] + new_pools + s[end:]

old_pick = '''		var entry: Dictionary = src.duplicate(true)
		if cat != &"":
			entry["cat"] = cat
		else:
			entry["cat"] = _cat_of(StringName(src["id"]))
		entry["cat_name"] = CAT_NAMES.get(entry["cat"], "强化")
		return entry'''
new_pick = '''		var entry: Dictionary = src.duplicate(true)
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
		return entry'''
assert s.count(old_pick) == 1
s = s.replace(old_pick, new_pick)

anchor = 'func _offers_has(arr: Array, id: String) -> bool:'
helper = '''## 【`D-224`】按 `TIER_WEIGHTS` 掷一档；返回档位下标，-1 = 这条没有可用档。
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

'''
assert s.count(anchor) == 1
s = s.replace(anchor, helper + anchor)
wr(rel, s)
print('run_upgrades tiered')

# ---------------- 2. player.gd：按基础上限的百分比加生命
rel = r'tscripts\actors\player.gd'.replace('t', 's', 1)
s = rd(rel)
anchor = 'func add_run_max_hp(n: int) -> void:'
helper = '''## 【`D-224`】按**基础**生命上限的百分比加血（`Design/02` E41 生命档：2.5/5/15%）。
## 基值 = 当前上限 − 已加的 run 增量 ⇒ 与顺序无关、可重复叠加。
func add_run_max_hp_percent(pct: float) -> void:
	if health == null or pct <= 0.0:
		return
	var base := maxi(1, health.max_health - _applied_run_hp_bonus)
	add_run_max_hp(maxi(1, int(round(float(base) * pct / 100.0))))

'''
assert s.count(anchor) == 1
s = s.replace(anchor, helper + anchor)
wr(rel, s)
print('player pct hp')

# ---------------- 3. game.gd：apply 换 id
rel = r'scripts\level\game.gd'
s = rd(rel)
old = '''		&"max_hp":
			run_upgrades.hp_bonus += int(amount)
			player.add_run_max_hp(int(amount))'''
new = '''		&"max_hp_pct":
			# 【`D-224`】E41 生命档是**百分比**：折成整数点后记进 `hp_bonus`（新局按这个数扣回去）。
			var base := maxi(1, player.health.max_health - player._applied_run_hp_bonus)
			var add_hp := maxi(1, int(round(float(base) * amount / 100.0)))
			run_upgrades.hp_bonus += add_hp
			player.add_run_max_hp(add_hp)'''
assert s.count(old) == 1
s = s.replace(old, new)
wr(rel, s)
print('game apply pct')

# ---------------- 4. upgrade_screen：候选行显示档位
rel = r'scripts\ui\upgrade_screen.gd'
s = rd(rel)
old = '"%d   【%s】%s：%s" % [i + 1, String(o.get("cat_name", "强化")), String(o.get("name", "")), String(o.get("desc", ""))]'
new = '"%d   【%s·%s】%s：%s" % [i + 1, String(o.get("tier_name", "白银")), String(o.get("cat_name", "强化")), String(o.get("name", "")), String(o.get("desc", ""))]'
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
wr(rel, s)
print('upgrade_screen tier label')
