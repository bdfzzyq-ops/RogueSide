import io, os

ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, s.replace('\r\n', '\n'), crlf

def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        if n == 0 and s.count(new) >= 1:
            continue
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new, 1)
    wr(p, s, c)
    print('patched', rel, 'crlf=%s' % c)

# 注册新用例
sub('tests/groups/g14_rest_forge_chest.gd', [(
"""	await _test_weapon_quality_upgrade()  # 【D-246】武器品质：普通 ⇒ 高端""",
"""	await _test_weapon_quality_upgrade()  # 【D-246】武器品质：普通 ⇒ 高端
	await _test_sell_armor()  # 【D-293】铁匠回收：背包多余防具按商人售价 50%"""
)])

body = '''

# ================================================================
# 【`D-293`】铁匠回收：背包里的多余防具按**商人售价的 50%** 卖回
# 用户 2026-10-24：「盔甲匠处应可以售卖多余盔甲，按照商人售价的 50% 回收」
# ================================================================
func _test_sell_armor() -> void:
	print("[D-293 ⑰ 铁匠回收页]")
	main._start_run()
	await _wait(3)

	# ① 汇率 = 商人售价 × 50%（唯一出处 `Economy.sell_gold_for()`）
	var ok_rate := true
	for r in 6:
		var shop := Economy.price_for(r, false, 1)
		var sell := Economy.sell_gold_for(r, 1)
		if sell != maxi(1, roundi(float(shop) * 0.5)):
			ok_rate = false
	_check("⑰ 回收价 = 商人售价 × 50%%（第 1 关六档逐档核对：普通 %d⇒%d、神话 %d⇒%d）"
		% [Economy.price_for(0, false, 1), Economy.sell_gold_for(0, 1),
			Economy.price_for(5, false, 1), Economy.sell_gold_for(5, 1)], ok_rate,
		"卖价 %s" % str([Economy.sell_gold_for(r, 1) for r in 6]))
	_check("⑰ 回收价随大关系数走（第 3 关 ≥ 第 1 关）",
		Economy.sell_gold_for(2, 3) >= Economy.sell_gold_for(2, 1),
		"%d / %d" % [Economy.sell_gold_for(2, 1), Economy.sell_gold_for(2, 3)])

	# ② 真实回收：背包里放一件普通胸甲 ⇒ 卖掉、钱加上、物品消失
	var chest := EquipmentData.make_armor(&"slot_chest", 0)
	main.player.inventory.add(chest)
	await _wait(2)
	var before := main.run_gold
	var lines_before := main.bag_armors().size()
	var res: Dictionary = main.try_sell_armor(chest)
	var want := Economy.sell_gold_for(0, main.current_stage())
	_check("⑰ 卖出一件普通胸甲 ⇒ ok、金币 +%d" % want,
		bool(res.get("ok", false)) and main.run_gold == before + want, str(res))
	_check("⑰ 卖出后背包里那件消失",
		main.bag_armors().size() == lines_before - 1 and not main.player.inventory.items.has(chest),
		"%d → %d" % [lines_before, main.bag_armors().size()])

	# ③ 同一件卖第二次 ⇒ missing、不刷钱（"点两下卖同一件"是最容易漏的漏洞）
	var gold_after := main.run_gold
	var again: Dictionary = main.try_sell_armor(chest)
	_check("⑰ 同一件卖第二次 ⇒ reason=missing、钱不动",
		not bool(again.get("ok", false)) and String(again.get("reason", "")) == "missing"
			and main.run_gold == gold_after, str(again))

	# ④ 已穿戴的装备不在回收清单里（"多余"才卖）
	var worn := EquipmentData.make_armor(&"slot_helmet", 0)
	main.player.loadout.equip(worn)
	await _wait(2)
	var has_worn := false
	for it in main.bag_armors():
		if it == worn:
			has_worn = true
	_check("⑰ 已穿戴的头盔不在回收清单里（想卖先卸下）", not has_worn,
		"清单 %d 件" % main.bag_armors().size())
	_check("⑰ 直接卖已穿戴的 ⇒ missing（拦截在 host 侧）",
		String(main.try_sell_armor(worn).get("reason", "")) == "missing", "worn")
	main.player.loadout.unequip(&"slot_helmet")

	# ⑤ 界面侧：第三个页签存在、按钮数 = 背包防具数（点按钮走真实路径）
	var items_before := main.player.inventory.used_count()
	main.player.inventory.add(EquipmentData.make_armor(&"slot_hips", 1))
	main.open_forge()
	await _wait(2)
	var fs := main.forge_screen
	_check("⑰ 铁匠三个页签（锻造 / 升级 / 回收）",
		fs != null and ForgeScreen.TAB_TEXTS.size() == 3, str(fs))
	if fs != null:
		fs._set_tab(ForgeScreen.TAB_SELL)
		await _wait(2)
		var btns := fs.find_children("Sell*", "Button", true, false)
		_check("⑰ 回收页按钮数 = 背包防具数",
			btns.size() == main.bag_armors().size() and btns.size() >= 1,
			"按钮 %d / 防具 %d" % [btns.size(), main.bag_armors().size()])
		if btns.size() >= 1:
			var gold0 := main.run_gold
			var cnt0 := main.bag_armors().size()
			(btns[0] as Button).pressed.emit()
			await _wait(2)
			_check("⑰ 点「回收」按钮 ⇒ 走 try_sell_armor()、金币增加、防具减少",
				main.run_gold > gold0 and main.bag_armors().size() == cnt0 - 1,
				"%d→%d 金 / %d→%d 件" % [gold0, main.run_gold, cnt0, main.bag_armors().size()])
	main.close_forge()
	await _wait(2)

	# ⑥ 非防具 / 空 ⇒ 拒绝（武器不由铁匠回收）
	_check("⑰ 传空 / 非防具 ⇒ reason=invalid",
		String(main.try_sell_armor(null).get("reason", "")) == "invalid", "null")

	# 收尾：清空背包、重开一局
	for it in main.player.inventory.items.duplicate():
		if it != null:
			main.player.inventory.remove(it)
	main._start_run()
	await _wait(2)
'''
p, s, c = rd('tests/groups/g14_rest_forge_chest.gd')
assert '\nfunc _test_sell_armor(' not in s
s = s.rstrip('\n') + body
wr(p, s, c)
print('g14 sell test appended crlf=%s' % c)
