# -*- coding: utf-8 -*-
import io, os
ROOT = r'D:\Project\Game'
p = os.path.join(ROOT, 'tests/groups/g10_wiring_loot.gd')
s = io.open(p, encoding='utf-8', newline='').read()
c = '\r\n' in s
s = s.replace('\r\n', '\n')

anchor = '\tawait _test_run_stats_hud()  # 【D-270】经验条 / 局内外等级 / 金币材料浮动小字\n'
assert s.count(anchor) == 1
s = s.replace(anchor, anchor + '\tawait _test_ground_weapon_tip()  # 【D-286】地面武器悬停显示信息\n')

body = '''
## 【`D-286`】地面掉落武器：鼠标悬停显示说明（用户 2026-10-24：「掉落在地上的武器在鼠标悬停时也应当显示信息」）
func _test_ground_weapon_tip() -> void:
	print("[D-286 地面武器悬停说明]")
	main._start_run()
	await _wait(3)
	var pos := Vector2(320.0, 260.0)
	var wp := WeaponPickup.new()
	wp.setup(WeaponLibrary.create("goblin_bow"), 26.0)
	main.entities.add_child(wp)
	wp.global_position = pos
	await _wait(3)
	# ① 判定：光标压在这把武器上 ⇒ 有说明行，且首行就是带品质的名字
	var hit := main.ground_tip_lines_at(pos)
	_check("① 悬停在武器上 ⇒ 有说明行（%d 行）" % hit.size(), hit.size() > 0, str(hit))
	_check("① 首行是武器名（带品质后缀口径）", hit.size() > 0 and String(hit[0]).contains("哥布林弓"), str(hit))
	# ② 离得远 ⇒ 不弹（半径真的在生效）
	var far := main.ground_tip_lines_at(pos + Vector2(120.0, 0.0))
	_check("② 离远 120px ⇒ 不显示（半径 %0.0f px）" % main.GROUND_TIP_RADIUS, far.is_empty(), str(far))
	# ③ HUD 两个入口：设置后可见、清掉后不可见
	main.hud.set_ground_tip(["甲", "乙"], Vector2(200.0, 160.0))
	_check("③ HUD 收到说明 ⇒ 可见且行数对", main.hud.ground_tip_visible() and main.hud.ground_tip_lines().size() == 2, str(main.hud.ground_tip_lines()))
	main.hud.clear_ground_tip()
	_check("③ 清掉 ⇒ 不可见", not main.hud.ground_tip_visible())
	# ④ 接线钉子：每帧刷新 + 数据唯一出处 `stat_lines()`
	var gsrc := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	var hsrc := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	_check("④ 每帧刷新（`_update_ground_tip()` 挂在 `_process`）", gsrc.contains("_update_ground_tip()") and gsrc.contains("WeaponLibrary.stat_lines(best.weapon)"))
	_check("④ HUD 真的画了（`_draw_ground_tip()`）", hsrc.contains("_draw_ground_tip()") and hsrc.contains("func set_ground_tip("))
	wp.queue_free()
	await _wait(2)
	main.hud.clear_ground_tip()
	main._start_run()
	await _wait(3)
'''

marker = 'func _test_run_stats_hud() -> void:'
assert s.count(marker) == 1
s = s.replace(marker, body.strip('\n') + '\n\n' + marker)

# 注册体放在文件末尾附近不安全，这里把新函数插在 marker 之前即可（上面已做）
if c:
    s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('g10 D-286 test added crlf=%s' % c)
