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
    assert s.count(old) == n, (s.count(old), old[:70])
    return s.replace(old, new, 1)

# ---------------- g17：角色局外经验 ----------------
rel = 'tests/groups/g17_meta_progress.gd'
p, s, c = rd(rel)
s = sub(s, '''## 本组只验"表 → 开局施加 → 不跨局叠加"这条链，⛔ 不验升级经验（没有生产端）。''',
          '''## 本组验"表 → 开局施加 → 不跨局叠加"这条链；【`D-274`】起角色局外经验有生产端，另验经验曲线/升级/满级封顶。''')
s = sub(s, '''	await _test_default_level()
''', '''	await _test_default_level()
	await _test_character_exp()  # 【D-274】角色局外经验（按本局进度发）
''')
s = sub(s, '''	# 收尾：还原存档等级 + 回到干净的一局（`D-195` 的教训：非默认状态收尾会污染后面的组）
	App.save.character_levels = _saved_levels''',
        '''	# 收尾：还原存档等级 + 回到干净的一局（`D-195` 的教训：非默认状态收尾会污染后面的组）
	App.save.character_levels = _saved_levels
	App.save.character_exp = _saved_exp.duplicate(true)''')
s = sub(s, '''var _saved_levels: Dictionary = {}''',
        '''var _saved_levels: Dictionary = {}
var _saved_exp: Dictionary = {}''')
s = sub(s, '''	_saved_levels = App.save.character_levels.duplicate(true)''',
        '''	_saved_levels = App.save.character_levels.duplicate(true)
	_saved_exp = App.save.character_exp.duplicate(true)''')
s = s.rstrip('\n') + '''


## 【`D-274`】角色局外经验：曲线 / 公式 / 累加升级 / 满级封顶。
## 用户 2026-10-24：「角色也会根据局内通关进度获得局外经验」。
func _test_character_exp() -> void:
	print("[D-274 角色局外经验]")
	# ① 升级所需经验：120 / 240 / 360，满级 -1（和 level_cost() 同约定）
	_check("① 升 1→2 需要 120 经验", MetaProgress.exp_need(1) == 120, str(MetaProgress.exp_need(1)))
	_check("① 升 2→3 需要 240", MetaProgress.exp_need(2) == 240, str(MetaProgress.exp_need(2)))
	_check("① 升 3→4 需要 360", MetaProgress.exp_need(3) == 360, str(MetaProgress.exp_need(3)))
	_check("① 满级没有下一级（-1）", MetaProgress.exp_need(MetaProgress.MAX_LEVEL) == -1,
		str(MetaProgress.exp_need(MetaProgress.MAX_LEVEL)))

	# ② 本局应发：房间 × 8 + 关卡 × 20 + 通关 60
	_check("② 9 房 / 第 1 关 / 没通关 = 72 + 20 = 92", MetaProgress.run_exp(9, 1, false) == 92,
		str(MetaProgress.run_exp(9, 1, false)))
	_check("② 通关额外 +60（9 房第 1 关通关 = 152）", MetaProgress.run_exp(9, 1, true) == 152,
		str(MetaProgress.run_exp(9, 1, true)))
	_check("② 打到第 2 关才算第 2 关的份（stage 项 ×20）",
		MetaProgress.run_exp(0, 2, false) == 40, str(MetaProgress.run_exp(0, 2, false)))

	# ③ 累加 + 自动升级：一局 152 经验 ⇒ 升到 2 级，余 32
	var sid := "ranger"
	App.save.character_levels[sid] = 1
	App.save.character_exp[sid] = 0
	var gained := App.save.add_character_exp(sid, MetaProgress.run_exp(9, 1, true))
	_check("③ 152 经验 ⇒ 升 1 级、到 Lv.2", gained == 1 and App.save.character_level(sid) == 2,
		"gained=%d lv=%d" % [gained, App.save.character_level(sid)])
	_check("③ 扣掉 120 后余 32", App.save.character_exp_of(sid) == 32, str(App.save.character_exp_of(sid)))

	# ④ 一次给很多 ⇒ 连升多级，且不会超过 MAX_LEVEL
	App.save.character_levels[sid] = 1
	App.save.character_exp[sid] = 0
	var many := App.save.add_character_exp(sid, 100000)
	_check("④ 一次给 10 万 ⇒ 连升到满级（不越界）",
		App.save.character_level(sid) == MetaProgress.MAX_LEVEL and many == MetaProgress.MAX_LEVEL - 1,
		"gained=%d lv=%d" % [many, App.save.character_level(sid)])
	_check("④ 满级后经验清零、不再攒", App.save.character_exp_of(sid) == 0, str(App.save.character_exp_of(sid)))
	var again := App.save.add_character_exp(sid, 500)
	_check("④ 满级后再加 ⇒ 不升级也不攒", again == 0 and App.save.character_exp_of(sid) == 0,
		"gained=%d exp=%d" % [again, App.save.character_exp_of(sid)])

	# ⑤ 接线钉子：结算里真的发了，且唯一累加点是 add_character_exp()
	var src := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("⑤ 结算按进度发角色经验（`MetaProgress.run_exp()`）",
		src.contains("MetaProgress.run_exp(rooms_total, current_stage(), won)"), "")
	_check("⑤ 累加只走 `add_character_exp()`",
		src.contains("add_character_exp(char_id, char_exp)"), "")
	_check("⑤ 结算结果塞进 `last_run` 给结算屏显示",
		src.contains('rewards["character_exp"] = char_exp'), "")

	App.save.character_levels[sid] = 1
	App.save.character_exp[sid] = 0
'''
wr(p, s, c)
print('g17 patched crlf=%s' % c)

# ---------------- g03：大厅经验进度显示 ----------------
rel = 'tests/groups/g03_room_save_menu.gd'
p, s, c = rd(rel)
anchor = '''	_check("④ 详细档里不再用「/」当分隔符（改「、」）", not dtext.contains(" / "), dtext)'''
assert s.count(anchor) == 1
add = anchor + '''

	# 【`D-274`】局外升级行要带"当前等级内的经验进度"
	App.save.character_levels["ranger"] = 1
	App.save.character_exp["ranger"] = 40
	lobby._open_detail("ranger")
	await _wait(2)
	var et := ""
	var eb := lobby.find_child("DetailText", true, false) as VBoxContainer
	if eb != null:
		for ec in eb.get_children():
			var el := ec as Label
			if el != null:
				et += el.text + "\\n"
	_check("④ 局外升级行带角色经验进度（40/120）", et.contains("经验 40/120"), et)
	App.save.character_exp["ranger"] = 0'''
s = s.replace(anchor, add, 1)
wr(p, s, c)
print('g03 patched crlf=%s' % c)
print('tests patched')
