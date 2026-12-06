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


rel = 'tests/groups/g15_run_upgrades.gd'
s, p, crlf = rd(rel)

old_reg = """	await _test_tiers()
	await _test_perfect_clear()
"""
new_reg = """	await _test_tiers()
	await _test_perfect_clear()
	await _test_equipment_upgrade()
"""
assert s.count(old_reg) == 1, s.count(old_reg)
s = s.replace(old_reg, new_reg)

test = """

## 【`D-234`】E41 第三类「装备强化」：黄金 = 随机 3 个部位品质 +1；棱彩 = 品质最高的 3 个部位拉满。
## 也钉住"没有防具时这条候选不进池"（否则选它没有任何效果）。
func _test_equipment_upgrade() -> void:
	print("[D-234 ⑦ 装备强化]")
	main.upgrade_force_in_tests = true
	main._start_run()
	await _wait(3)
	var lo := player.loadout
	# 先清空 13 个防具槽，再装 4 件低品质件（品质 0）
	for slot_id: StringName in SlotIds.ARMOR:
		lo.slots[slot_id] = null
	var slots4: Array[StringName] = [&"slot_helmet", &"slot_chest", &"slot_left_arm", &"slot_right_arm"]
	for slot_id in slots4:
		lo.equip(EquipmentData.make_armor(slot_id, 0))
	_check("⑦ 前提：装了 4 件品质 0 的防具", lo.armor_count() == 4, "armor=%d" % lo.armor_count())

	# ① 黄金：随机 3 件各 +1，第 4 件不动
	main._apply_run_upgrade({"id": &"eq_upgrade", "amount": 1.0})
	var up := 0
	for slot_id in slots4:
		var it: EquipmentData = lo.get_slot(slot_id)
		if it != null and it.rarity == 1:
			up += 1
	_check("⑦ 黄金档：恰好 3 件品质 0 → 1（剩下 1 件不动）", up == 3, "up=%d" % up)

	# ② 棱彩：品质最高的 3 件拉满（把 4 件设成 0/1/2/3，最高三件应变 5）
	var i := 0
	for slot_id in slots4:
		var it: EquipmentData = lo.get_slot(slot_id)
		if it != null:
			it.rarity = i
			i += 1
	main._apply_run_upgrade({"id": &"eq_upgrade", "amount": 5.0})
	var rarities: Array[int] = []
	for slot_id in slots4:
		var it: EquipmentData = lo.get_slot(slot_id)
		if it != null:
			rarities.append(it.rarity)
	rarities.sort()
	_check("⑦ 棱彩档：品质最高的 3 件拉满到 5、最差那件保持原样",
		rarities == [0, 5, 5, 5], str(rarities))

	# ③ 没有防具 ⇒ 候选池里不该出现 eq_upgrade
	for slot_id: StringName in SlotIds.ARMOR:
		lo.slots[slot_id] = null
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261023
	var seen_eq := false
	for k in 200:
		var u := RunUpgrades.new()
		u.roll_offers(rng, true, true, false)
		for o in u.offers:
			if StringName(o.get("id", &"")) == &"eq_upgrade":
				seen_eq = true
	_check("⑦ 没有防具 ⇒ 200 次三选一都不出「装备强化」", not seen_eq)

	# ④ 有防具 ⇒ 会出现，且永远不是白银档（E41：装备类没白银）
	lo.equip(EquipmentData.make_armor(&"slot_chest", 0))
	var seen_eq2 := false
	var silver := 0
	var prism := 0
	for k in 300:
		var u := RunUpgrades.new()
		u.roll_offers(rng, true, true, true)
		for o in u.offers:
			if StringName(o.get("id", &"")) == &"eq_upgrade":
				seen_eq2 = true
				var t := int(o.get("tier", 0))
				if t == 0:
					silver += 1
				elif t == 2:
					prism += 1
	_check("⑦ 有防具 ⇒ 会出「装备强化」，且从不给白银档（抽到 %d 次，其中棱彩 %d 次）" % [silver + prism, prism],
		seen_eq2 and silver == 0 and prism > 0)

	for slot_id: StringName in SlotIds.ARMOR:
		lo.slots[slot_id] = null
	main.upgrade_force_in_tests = false
	main._start_run()
	await _wait(2)
"""

anchor = '	_check("⑥ 生命档是百分比 2.5 / 5 / 15（E41），不是固定 +2 点", hp_pct_ok and seen.size() >= 2,\n\t\t"amounts=%s" % str(seen.keys()))\n'
assert s.count(anchor) == 1, s.count(anchor)
s = s.replace(anchor, anchor + test)

wr(p, s, crlf)
print('g15 equipment upgrade test added')
