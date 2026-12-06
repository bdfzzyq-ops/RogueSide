import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(s, old, new, n=1):
    got = s.count(old)
    assert got == n, (old[:70], got)
    return s.replace(old, new)

p, s, c = rd('tests/groups/g10_wiring_loot.gd')

BODY = '''## 【`D-276`】同槽 + 同套 + 同品质的两件护甲自动合成一件（品质 +1，可级联）。
## 用户 2026-10-24：「同类型同品阶装备会自动两个合成一个更高级的，调高装备爆率现在很难凑齐整套」
func _test_auto_merge_armor() -> void:
	print("[D-276 同槽同套同品质自动合成]")
	main._start_run()
	await _wait(3)
	var inv := main.player.inventory
	while inv.used_count() > 0:
		var cleared := false
		for i in inv.items.size():
			if inv.items[i] != null:
				inv.remove(inv.items[i])
				cleared = true
				break
		if not cleared:
			break
	# ① 两件同槽同套同品质 ⇒ 合一件、品质 +1
	var a := EquipmentData.make_armor(&"slot_chest", 1, null, "set_vanguard")
	var b := EquipmentData.make_armor(&"slot_chest", 1, null, "set_vanguard")
	inv.add(a)
	inv.add(b)
	var merged := main._auto_merge_armor()
	_check("① 同槽同套同品质 ⇒ 合成 1 次、背包少一件", merged == 1 and inv.used_count() == 1,
		"merged=%d used=%d" % [merged, inv.used_count()])
	var left: EquipmentData = null
	for i in inv.items.size():
		if inv.items[i] != null:
			left = inv.items[i]
			break
	_check("① 合成结果：同槽同套、品质 1 → 2",
		left != null and left.slot_id == &"slot_chest" and left.set_id == "set_vanguard" and left.rarity == 2,
		"left=%s" % ("null" if left == null else "%s/%s/%d" % [left.slot_id, left.set_id, left.rarity]))
	# ② 品质不同 ⇒ 不合
	for i in inv.items.size():
		if inv.items[i] != null:
			inv.remove(inv.items[i])
	inv.add(EquipmentData.make_armor(&"slot_chest", 1, null, "set_vanguard"))
	inv.add(EquipmentData.make_armor(&"slot_chest", 2, null, "set_vanguard"))
	_check("② 品质不同 ⇒ 不合成", main._auto_merge_armor() == 0 and inv.used_count() == 2)
	# ③ 套装不同 ⇒ 不合
	for i in inv.items.size():
		if inv.items[i] != null:
			inv.remove(inv.items[i])
	inv.add(EquipmentData.make_armor(&"slot_chest", 1, null, "set_vanguard"))
	inv.add(EquipmentData.make_armor(&"slot_chest", 1, null, "set_striker"))
	_check("③ 套装不同 ⇒ 不合成", main._auto_merge_armor() == 0 and inv.used_count() == 2)
	# ④ 到套装上限（哥布林套 max_rarity = 2）⇒ 不再合
	for i in inv.items.size():
		if inv.items[i] != null:
			inv.remove(inv.items[i])
	inv.add(EquipmentData.make_armor(&"slot_chest", 2, null, "set_goblin"))
	inv.add(EquipmentData.make_armor(&"slot_chest", 2, null, "set_goblin"))
	_check("④ 已到套装品质上限（哥布林套 2）⇒ 不合成",
		main._auto_merge_armor() == 0 and inv.used_count() == 2)
	# ⑤ 级联：4 件同款 0 品 ⇒ 一路合到 2 品、只剩一件
	for i in inv.items.size():
		if inv.items[i] != null:
			inv.remove(inv.items[i])
	for i in 4:
		inv.add(EquipmentData.make_armor(&"slot_helm", 0, null, "set_bard"))
	var cascade := main._auto_merge_armor()
	var final_rarity := -1
	var final_count := inv.used_count()
	for i in inv.items.size():
		if inv.items[i] != null:
			final_rarity = inv.items[i].rarity
	_check("⑤ 级联合成：4 件 0 品 ⇒ 1 件 2 品（合成 3 次）",
		cascade == 3 and final_count == 1 and final_rarity == 2,
		"merged=%d used=%d rarity=%d" % [cascade, final_count, final_rarity])
	# 收尾：清包 + 重开
	while inv.used_count() > 0:
		var cleared2 := false
		for i in inv.items.size():
			if inv.items[i] != null:
				inv.remove(inv.items[i])
				cleared2 = true
				break
		if not cleared2:
			break
	main._start_run()
	await _wait(2)

'''

anchor = 'func _test_set_pity() -> void:'
s = sub(s, anchor, BODY + anchor)
s = sub(s,
        '\tawait _test_set_pity()\n',
        '\tawait _test_auto_merge_armor()  # 【D-276】同槽同套同品质自动合成\n'
        '\tawait _test_set_pity()\n')
wr(p, s, c)
print('merge test added crlf=%s' % c)
