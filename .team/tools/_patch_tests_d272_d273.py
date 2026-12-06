import io, os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), ('\r\n' in s)


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


# ---------------- g20：转盘（D-272）
REL = 'tests/groups/g20_gacha.gd'
BODY = '''

## 【`D-272`】抽奖界面改转盘：扇区表 / 屏幕构建 / 结果→扇区反查 独立一条
func _test_wheel_screen() -> void:
	print("[D-272 抽奖转盘]")
	# ① 扇区表：概率和为 1，金额/皮肤/免费抽都在，标签非空
	var rows := Gacha.sectors()
	var total := 0.0
	var kinds: Array = []
	for r in rows:
		total += float(r.get("chance", 0.0))
		kinds.append(StringName(r.get("kind", &"")))
	_check("① 扇区表概率和 = 1.0（%.4f）" % total, is_equal_approx(total, 1.0), "rows=%d" % rows.size())
	_check("① 扇区含 货币 / 免费抽 / 皮肤 三类",
		kinds.has(&"currency") and kinds.has(&"free_pull") and kinds.has(&"skin"),
		str(kinds))
	var label_ok := true
	for r in rows:
		if String(r.get("label", "")).is_empty():
			label_ok = false
	_check("① 每个扇区都有标签（画在盘面上）", label_ok and rows.size() >= 4, "rows=%d" % rows.size())
	# ② 屏幕能构建：转盘 + 指针 + 拉杆按钮都在（指针不能在 Wheel 里，否则跟着转）
	var inst := (load(App.SCREEN_GACHA) as PackedScene).instantiate() as Control
	add_child(inst)
	await _wait(2)
	var wheel := inst.find_child("Wheel", true, false) as Control
	var pointer := inst.find_child("Pointer", true, false) as Control
	var pull := inst.find_child("PullButton", true, false) as Button
	_check("② 转盘屏构建：Wheel / Pointer / PullButton 都在",
		wheel != null and pointer != null and pull != null,
		"wheel=%s ptr=%s pull=%s" % [str(wheel), str(pointer), str(pull)])
	_check("② 指针是**独立节点**（⛔ 不挂在转盘下，否则跟着转）",
		pointer != null and pointer.get_parent() != wheel,
		"parent=%s" % str(pointer.get_parent() if pointer != null else null))
	# ③ 结果 → 扇区反查：货币按金额匹配，不按顺序猜
	var idx50 := inst._sector_index_for({"kind": &"currency", "amount": 50})
	var idx1000 := inst._sector_index_for({"kind": &"currency", "amount": 1000})
	var idx_skin := inst._sector_index_for({"kind": &"skin"})
	_check("③ 结果反查：50 金 / 1000 金 落在不同扇区",
		idx50 >= 0 and idx1000 >= 0 and idx50 != idx1000, "%d / %d" % [idx50, idx1000])
	_check("③ 结果反查：皮肤扇区可定位",
		idx_skin >= 0 and StringName(rows[idx_skin].get("kind", &"")) == &"skin", "%d" % idx_skin)
	remove_child(inst)
	inst.queue_free()
	await _wait(1)
'''

p, s, c = rd(REL)
anchor = '\tawait _test_currency_faucet()'
n = s.count(anchor)
assert n == 1, ('anchor', n)
s = s.replace(anchor, anchor + '\n\tawait _test_wheel_screen()  # 【D-272】抽奖转盘', 1)
assert '\nfunc _test_wheel_screen(' not in s
s = s.rstrip('\n') + '\n' + BODY
wr(p, s, c)
print('g20 wheel test added')

# ---------------- g16：老虎机界面（D-273）
REL2 = 'tests/groups/g16_minigame_event.gd'
BODY2 = '''

## 【`D-273`】老虎机改成真机台界面：F 开屏 / 屏幕拉杆才掷 / 关屏解暂停 / 次数用完锁杆
func _test_slot_screen_ui() -> void:
	print("[D-273 老虎机界面]")
	main._start_run()
	await _wait(3)
	main._build_room()
	await _wait(3)
	var machines := _interactables(RoomType.Kind.MINIGAME)
	if machines.is_empty():
		_check("① 前提：小游戏房里有老虎机", false)
		return
	main.run_gold = 200
	main.open_slot_machine()
	await _wait(3)
	var scr = main.slot_screen
	_check("① `open_slot_machine()` ⇒ 屏幕存在且树已暂停",
		scr != null and get_tree().paused, "screen=%s paused=%s" % [str(scr), str(get_tree().paused)])
	if scr == null:
		return
	# ② 拉杆按钮 → 真的走规则层（金币变化 + 次数 +1），并且结果来自 game.last_slot_result
	var before := main.run_gold
	var plays0 := main.slot_plays()
	var lever := scr.find_child("Lever", true, false) as Button
	if lever == null:
		lever = scr.find_child("LeverButton", true, false) as Button
	_check("② 屏幕里有拉杆按钮", lever != null, "lever=%s" % str(lever))
	if lever != null:
		lever.pressed.emit()
		await _wait(2)
		_check("② 拉杆 ⇒ 规则层真的掷了一把（次数 +1）",
			main.slot_plays() == plays0 + 1, "plays %d → %d" % [plays0, main.slot_plays()])
		_check("② 拉杆 ⇒ 金币按押注档变化（10% 档，±10）",
			absi(main.run_gold - before) == int(floor(float(before) * 0.10)),
			"%d → %d" % [before, main.run_gold])
	# ③ 关屏：解除暂停 + 清空引用（顺序：先解暂停再销毁，C25 教训）
	main.close_slot_machine()
	await _wait(3)
	_check("③ 关屏 ⇒ 暂停解除、slot_screen 置空",
		not get_tree().paused and main.slot_screen == null,
		"paused=%s screen=%s" % [str(get_tree().paused), str(main.slot_screen)])
	# ④ 次数用完 ⇒ 拉杆禁用（界面读的是规则层计数）
	main.run_gold = 200
	main.open_slot_machine()
	await _wait(3)
	var scr2 = main.slot_screen
	if scr2 != null:
		while main.slot_plays() < GameController.SLOT_MAX_PLAYS and main.run_gold > 0:
			if not main.play_slot_machine():
				break
		scr2._refresh()
		await _wait(2)
		var lever2 := scr2.find_child("Lever", true, false) as Button
		if lever2 == null:
			lever2 = scr2.find_child("LeverButton", true, false) as Button
		_check("④ 次数用完 ⇒ 拉杆禁用",
			lever2 != null and lever2.disabled, "plays=%d disabled=%s" % [main.slot_plays(), str(lever2.disabled if lever2 != null else null)])
		main.close_slot_machine()
		await _wait(2)
	main._start_run()
	await _wait(2)
'''

p2, s2, c2 = rd(REL2)
anchor2 = '\tawait _test_slot_machine_spec()'
if s2.count(anchor2) == 1:
    s2 = s2.replace(anchor2, anchor2 + '\n\tawait _test_slot_screen_ui()  # 【D-273】老虎机界面', 1)
else:
    # 退路：挂在第一个 await 之后
    t = '\tawait _test_room_data()'
    assert s2.count(t) == 1
    s2 = s2.replace(t, t + '\n\tawait _test_slot_screen_ui()  # 【D-273】老虎机界面', 1)
assert '\nfunc _test_slot_screen_ui(' not in s2
s2 = s2.rstrip('\n') + '\n' + BODY2
wr(p2, s2, c2)
print('g16 slot screen test added')
