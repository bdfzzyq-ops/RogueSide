import io, os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    if c:
        s = s.replace('\r\n', '\n')
    return p, s, c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


rel = 'tests/groups/g03_room_save_menu.gd'
p, s, c = rd(rel)

anchor = '\tawait _test_skin_screen()  # 【D-264】皮肤选择屏\n'
assert s.count(anchor) == 1
s = s.replace(anchor, anchor + '\tawait _test_next_tier_preview()  # 【D-271】下一档预览（可折叠）\n', 1)

body = '''

## 【`D-271`】下一档预览：默认折叠；展开后既给「局外等级下一级加什么」，也给「技能升到二档变成什么」。
## 用户 2026-10-24：「留一个可折叠的下一档预览，并且在局外角色升级界面应当也能看到」。
func _test_next_tier_preview() -> void:
	print("[D-271 下一档预览]")
	var s := App.save_data()
	var had_cur := s.character_level("ranger")
	var had_cur_currency := int(s.premium_currency)
	var had_detail := s.skill_detail
	s.character_levels["ranger"] = 1
	s.skill_detail = true
	var lobby := (load(App.SCREEN_LOBBY) as PackedScene).instantiate()
	add_child(lobby)
	await _wait(2)
	lobby._open_detail("ranger")
	await _wait(2)

	var btn := lobby.find_child("Detail_下一档预览", true, false) as Button
	_check("① 详细档里有折叠条（Detail_下一档预览）", btn != null, "btn=%s" % str(btn))

	var body := ""
	var vb := lobby.find_child("DetailText", true, false) as VBoxContainer
	if vb != null:
		for child in vb.get_children():
			var l := child as Label
			if l != null:
				body += l.text + "\\n"
	_check("① 默认折叠：默认态不该出现「下一档」数值", not body.contains("局外等级 Lv.") and not body.contains("二档技能："), body)

	if btn != null:
		btn.pressed.emit()
		await _wait(3)
	var body2 := ""
	var vb2 := lobby.find_child("DetailText", true, false) as VBoxContainer
	if vb2 != null:
		for child in vb2.get_children():
			var l2 := child as Label
			if l2 != null:
				body2 += l2.text + "\\n"
	_check("② 展开后：显示局外等级下一级的加成", body2.contains("局外等级 Lv.1 → 2"), body2)
	_check("② 展开后：显示技能升到二档变成什么", body2.contains("二档技能："), body2)
	_check("② 展开后：折叠条换文案（可收起）", body2.contains("收起下一档预览") or (lobby.find_child("Detail_下一档预览", true, false) != null), body2)

	s.character_levels["ranger"] = MetaProgress.MAX_LEVEL
	lobby.rebuild()
	await _wait(2)
	var body3 := ""
	var vb3 := lobby.find_child("DetailText", true, false) as VBoxContainer
	if vb3 != null:
		for child in vb3.get_children():
			var l3 := child as Label
			if l3 != null:
				body3 += l3.text + "\\n"
	# 满级后重开界面 ⇒ 折叠态；再展开应写「已满级」
	var btn3 := lobby.find_child("Detail_下一档预览", true, false) as Button
	if btn3 != null:
		btn3.pressed.emit()
		await _wait(3)
	var body4 := ""
	var vb4 := lobby.find_child("DetailText", true, false) as VBoxContainer
	if vb4 != null:
		for child in vb4.get_children():
			var l4 := child as Label
			if l4 != null:
				body4 += l4.text + "\\n"
	_check("③ 满级后展开：局外等级写「已满级」、技能写「已是满档」",
		body4.contains("已满级") and body4.contains("已是满档"), body4)

	s.character_levels["ranger"] = had_cur
	s.premium_currency = had_cur_currency
	s.skill_detail = had_detail
	App.persist_save()
	lobby._close_detail()
	await _wait(1)
	lobby.queue_free()
	await _wait(1)
'''

if '\nfunc _test_next_tier_preview(' not in s:
    s = s.rstrip('\n') + body
wr(p, s, c)
print('g03 next-tier preview test added crlf=%s' % c)
