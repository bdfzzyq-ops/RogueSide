import io
import os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    s = s.replace('\r\n', '\n')
    return p, s, c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub(s, old, new):
    assert s.count(old) == 1, (s.count(old), old[:70])
    return s.replace(old, new, 1)


G10_BODY = '''
## 【`D-270`】HUD：血条上方的经验条 + 局内/局外等级 + 右上角金币材料「+N」浮动小字
func _test_run_stats_hud() -> void:
	print("[D-270 HUD 资源 / 经验条]")
	main._start_run()
	await _wait(3)
	var hud := main.hud
	if hud == null:
		_check("① HUD 存在（前置）", false, "hud=null")
		return

	# ① 经验条在血条**上方**、同列同宽（用户原话「血条上方增加经验条」）
	var exp_rect := GameHud.exp_bar_rect()
	var hp_rect := GameHud.hp_bar_rect()
	_check("① 经验条在血条上方（不重叠）",
		exp_rect.end.y <= hp_rect.position.y, "exp=%s hp=%s" % [str(exp_rect), str(hp_rect)])
	_check("① 经验条与血条同列同宽",
		is_equal_approx(exp_rect.position.x, hp_rect.position.x)
		and is_equal_approx(exp_rect.size.x, hp_rect.size.x),
		"exp.x=%.1f w=%.1f hp.x=%.1f w=%.1f" % [exp_rect.position.x, exp_rect.size.x,
			hp_rect.position.x, hp_rect.size.x])
	_check("① 经验条比血条细（一眼区分）", exp_rect.size.y < hp_rect.size.y,
		"exp.h=%.1f hp.h=%.1f" % [exp_rect.size.y, hp_rect.size.y])

	# ② 右上角：金币 / 材料计数 + 各自的「+N」在计数**左侧**同一行
	var gold_pos := GameHud.gold_text_pos()
	var mat_pos := GameHud.materials_text_pos()
	_check("② 金币计数在右上角（右缘贴安全边距）",
		is_equal_approx(gold_pos.x + GameHud.RES_W, UiKit.VIEW.x - GameHud.MARGIN),
		"right=%.1f" % (gold_pos.x + GameHud.RES_W))
	_check("② 材料计数排在金币左边", mat_pos.x < gold_pos.x, "mat.x=%.1f gold.x=%.1f" % [mat_pos.x, gold_pos.x])
	_check("② 「+N」小字贴在对应计数左边、同一行",
		GameHud.gold_gain_pos().x < gold_pos.x
		and is_equal_approx(GameHud.gold_gain_pos().y, gold_pos.y)
		and GameHud.materials_gain_pos().x < mat_pos.x,
		"goldGain=%s matGain=%s" % [str(GameHud.gold_gain_pos()), str(GameHud.materials_gain_pos())])

	# ③ 数据下发：等级 / 经验 / 金币 / 材料都写进标签，比例进条
	hud.update_run_stats(12, 3, 3, 10, 26, 2)
	_check("③ 经验行 = 局内等级 + 局外等级 + 经验数字",
		hud._exp_label.text.contains("Lv.3") and hud._exp_label.text.contains("局外 2")
		and hud._exp_label.text.contains("10/26"), hud._exp_label.text)
	_check("③ 金币 / 材料计数", hud._gold_label.text.contains("12") and hud._mat_label.text.contains("3"),
		"%s | %s" % [hud._gold_label.text, hud._mat_label.text])
	_check("③ 经验比例 = 10/26", absf(hud._exp_ratio - 10.0 / 26.0) < 0.001, "ratio=%.3f" % hud._exp_ratio)

	# ④ 「+N」浮动小字：只动计数旁的小字，不再走屏幕中间
	hud.show_gain_gold(7)
	hud.show_gain_material(2)
	_check("④ 金币「+N」= +7", hud._gain_gold_label.text == "+7", hud._gain_gold_label.text)
	_check("④ 材料「+N」= +2", hud._gain_mat_label.text == "+2", hud._gain_mat_label.text)
	_check("④ 浮动小字已进入计时（>0 ⇒ 会往上浮 + 淡出）",
		hud._gain_gold_t > 0.0 and hud._gain_mat_t > 0.0,
		"gold=%.2f mat=%.2f" % [hud._gain_gold_t, hud._gain_mat_t])

	# ⑤ 源码钉子：拾取改走浮动小字；每帧由 game.gd 推数据
	var gsrc := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("⑤ 拾取不再用屏幕中间提示（改 show_gain_gold / show_gain_material）",
		gsrc.contains("hud.show_gain_gold(p.amount)") and gsrc.contains("hud.show_gain_material(p.amount)"),
		"found=%s/%s" % [str(gsrc.contains("hud.show_gain_gold(p.amount)")),
			str(gsrc.contains("hud.show_gain_material(p.amount)"))])
	_check("⑤ game.gd 每帧推 update_run_stats（经 _sync_run_stats）",
		gsrc.contains("_sync_run_stats()") and gsrc.contains("hud.update_run_stats("), "")
	_check("⑤ 背包界面拿到取数回调（stats_provider）",
		gsrc.contains("inventory_screen.stats_provider"), "")

	main._start_run()
	await _wait(2)
'''

G07_BODY = '''
## 【`D-270`】背包界面右上角也有 金币 / 材料 / 局内等级经验 / 局外等级
func _test_inventory_run_stats() -> void:
	print("[D-270 背包资源行]")
	main._start_run()
	await _wait(2)
	var prev_gold := main.run_gold
	var prev_mats := main.run_materials
	main.run_gold = 37
	main.run_materials = 5
	main.open_inventory()
	await _wait(3)
	var scr := main.inventory_screen
	if scr == null:
		_check("① 背包能打开（前置）", false, "inventory_screen=null")
		main.run_gold = prev_gold
		main.run_materials = prev_mats
		return
	# 每帧轮询 ⇒ 直接调一次刷新，避免依赖帧序
	scr._refresh_run_stats()
	_check("① 背包右上角显示金币 / 材料",
		scr._res_label != null and scr._res_label.text.contains("37") and scr._res_label.text.contains("5"),
		"" if scr._res_label == null else scr._res_label.text)
	_check("① 背包右上角显示局内等级 / 局外等级",
		scr._lv_label != null and scr._lv_label.text.contains("局内 Lv.") and scr._lv_label.text.contains("局外 Lv."),
		"" if scr._lv_label == null else scr._lv_label.text)
	if main.has_method("close_inventory"):
		main.close_inventory()
	main.run_gold = prev_gold
	main.run_materials = prev_mats
	main._start_run()
	await _wait(2)
'''


def main():
    p, s, c = rd('tests/groups/g10_wiring_loot.gd')
    s = sub(s, '\tawait _test_weapon_salvage()  # 【D-269】拿不了的武器折算金币\n',
            '\tawait _test_weapon_salvage()  # 【D-269】拿不了的武器折算金币\n'
            '\tawait _test_run_stats_hud()  # 【D-270】经验条 / 局内外等级 / 金币材料浮动小字\n')
    s = s + G10_BODY
    wr(p, s, c)
    print('g10 d270 added crlf=%s' % c)

    p, s, c = rd('tests/groups/g07_items_inventory.gd')
    s = sub(s, '\tawait _test_weapon_slot_icon()  # 【D-268】武器槽要有预览图\n',
            '\tawait _test_weapon_slot_icon()  # 【D-268】武器槽要有预览图\n'
            '\tawait _test_inventory_run_stats()  # 【D-270】背包右上角资源 / 等级\n')
    s = s + G07_BODY
    wr(p, s, c)
    print('g07 d270 added crlf=%s' % c)


main()
