import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    if crlf:
        s = s.replace('\r\n', '\n')
    return s, p, crlf


def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
    print('patched', os.path.basename(p), 'crlf=%s' % crlf)


def sub1(rel, pairs):
    s, p, crlf = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    wr(p, s, crlf)


# ---------------------------------------------------------------- 1. run_upgrades.gd
sub1('scripts/data/run_upgrades.gd', [
    # 类别常量 + 中文名
    ("""const CAT_ROLE := &"role"
const CAT_NUMERIC := &"numeric"
const CAT_WEAPON := &"weapon"
""",
     """const CAT_ROLE := &"role"
const CAT_NUMERIC := &"numeric"
const CAT_WEAPON := &"weapon"
## 【`D-234` / `Design/02` E41 第三类】装备强化：没有白银档，只有黄金 / 棱彩。
const CAT_EQUIP := &"equip"
"""),
    ("""	CAT_WEAPON: "武器强化",
}
""",
     """	CAT_WEAPON: "武器强化",
	CAT_EQUIP: "装备强化",
}
"""),
    # 池子：在 WEAPON_POOL 之后插入 EQUIP_POOL
    ("""	{"id": &"w_reload", "name": "顺装", "tiers": [
		{"amount": 10.0, "desc": "换弹速度 +10%"},
		{"amount": 20.0, "desc": "换弹速度 +20%"},
		{"amount": 35.0, "desc": "换弹速度 +35%"},
	]},
]
""",
     """	{"id": &"w_reload", "name": "顺装", "tiers": [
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
"""),
    # roll_offers / _make_offers / apply_refresh 增加 has_armor
    ("""func roll_offers(rng: RandomNumberGenerator, has_weapon: bool, weapon_has_magazine: bool = true) -> void:
	refresh_used = 0
	offers = _make_offers(rng, has_weapon, weapon_has_magazine)

func _make_offers(rng: RandomNumberGenerator, has_weapon: bool,
		weapon_has_magazine: bool) -> Array[Dictionary]:""",
     """## 【`D-234`】`has_armor` = 身上至少有一件防具（否则"装备强化"这条候选没有意义，剔除）。
func roll_offers(rng: RandomNumberGenerator, has_weapon: bool, weapon_has_magazine: bool = true,
		has_armor: bool = true) -> void:
	refresh_used = 0
	offers = _make_offers(rng, has_weapon, weapon_has_magazine, has_armor)

func _make_offers(rng: RandomNumberGenerator, has_weapon: bool,
		weapon_has_magazine: bool, has_armor: bool) -> Array[Dictionary]:"""),
    ("""	for entry: Dictionary in WEAPON_POOL:
		if entry["id"] == &"w_reload" and not weapon_has_magazine:
			continue
		pool.append(entry)
""",
     """	for entry: Dictionary in WEAPON_POOL:
		if entry["id"] == &"w_reload" and not weapon_has_magazine:
			continue
		pool.append(entry)
	# 【`D-234`】装备类只在身上有防具时进池（空身时选它没有任何效果）
	if has_armor:
		pool.append_array(EQUIP_POOL)
"""),
    ("""func apply_refresh(rng: RandomNumberGenerator, has_weapon: bool,
		weapon_has_magazine: bool = true) -> void:
	refresh_used += 1
	offers = _make_offers(rng, has_weapon, weapon_has_magazine)""",
     """func apply_refresh(rng: RandomNumberGenerator, has_weapon: bool,
		weapon_has_magazine: bool = true, has_armor: bool = true) -> void:
	refresh_used += 1
	offers = _make_offers(rng, has_weapon, weapon_has_magazine, has_armor)"""),
    # _cat_of 认识装备池
    ("""	for e in WEAPON_POOL:
		if StringName(e["id"]) == id:
			return CAT_WEAPON
	return CAT_NUMERIC""",
     """	for e in WEAPON_POOL:
		if StringName(e["id"]) == id:
			return CAT_WEAPON
	for e in EQUIP_POOL:
		if StringName(e["id"]) == id:
			return CAT_EQUIP
	return CAT_NUMERIC"""),
])

# ---------------------------------------------------------------- 2. game.gd
sub1('scripts/level/game.gd', [
    ("""	return {
		"has_weapon": w != null,
		"has_magazine": w != null and w.uses_magazine(),
	}""",
     """	return {
		"has_weapon": w != null,
		"has_magazine": w != null and w.uses_magazine(),
		# 【`D-234`】身上有防具才给"装备强化"候选
		"has_armor": player != null and player.loadout != null and player.loadout.armor_count() > 0,
	}"""),
    ("""	run_upgrades.roll_offers(rng, bool(flags["has_weapon"]), bool(flags["has_magazine"]))""",
     """	run_upgrades.roll_offers(rng, bool(flags["has_weapon"]), bool(flags["has_magazine"]),
		bool(flags["has_armor"]))"""),
    ("""	run_upgrades.apply_refresh(rng, bool(flags["has_weapon"]), bool(flags["has_magazine"]))""",
     """	run_upgrades.apply_refresh(rng, bool(flags["has_weapon"]), bool(flags["has_magazine"]),
		bool(flags["has_armor"]))"""),
])
print('run_upgrades + game flags done')
