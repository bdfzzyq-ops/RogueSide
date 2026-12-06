# -*- coding: utf-8 -*-
## D-285 测试：左右侧槽位的角标 + 右侧件镜像
import io, os
ROOT = r'D:\Project\Game'
p = os.path.join(ROOT, 'tests/groups/g07_items_inventory.gd')
s = io.open(p, encoding='utf-8', newline='').read()
c = '\r\n' in s
s = s.replace('\r\n', '\n')

anchor = '\tawait _test_weapon_slot_icon()  # 【D-268】武器槽要有预览图\n'
assert s.count(anchor) == 1, s.count(anchor)
s = s.replace(anchor, anchor + '\tawait _test_slot_side_marks()  # 【D-285】左右侧槽位能一眼分开\n', 1)

body = '''

## 【`D-285`】左右侧装备槽必须一眼能分清（用户 2026-10-24：「装备左右难以区分」）。
## 做法：左下/右下角一个朝向三角 + 右侧件贴图水平镜像 —— 空槽也有角标，因为抱怨正是
## 来自"5×5 一片空格，不知道哪个是左手、哪个是右手"。
func _test_slot_side_marks() -> void:
	print("[D-285 左右侧槽位角标]")
	main.open_inventory()
	await _wait(3)
	var scr := main.inventory_screen
	if scr == null:
		_check("① 背包能打开（前置）", false, "inventory_screen = null")
		return

	_check("① `side_of_slot()`：左槽 = -1、右槽 = +1、中间槽 = 0",
		InventoryScreen.side_of_slot(SlotIds.ARMOR[5]) == -1
		and InventoryScreen.side_of_slot(SlotIds.ARMOR[6]) == 1
		and InventoryScreen.side_of_slot(&"slot_helmet") == 0
		and InventoryScreen.side_of_slot(&"slot_weapon_main") == 0,
		"%d / %d / %d" % [InventoryScreen.side_of_slot(SlotIds.ARMOR[5]),
			InventoryScreen.side_of_slot(SlotIds.ARMOR[6]),
			InventoryScreen.side_of_slot(&"slot_helmet")])

	var left_cell := scr._slot_cells.get(&"slot_left_hand") as Control
	var right_cell := scr._slot_cells.get(&"slot_right_hand") as Control
	var mid_cell := scr._slot_cells.get(&"slot_helmet") as Control
	_check("① 左手 / 右手 / 头盔三个格子都建出来了",
		left_cell != null and right_cell != null and mid_cell != null)
	if left_cell == null or right_cell == null or mid_cell == null:
		main.close_inventory()
		return

	var lm := left_cell.get_node_or_null("SideMark")
	var rm := right_cell.get_node_or_null("SideMark")
	var mm := mid_cell.get_node_or_null("SideMark")
	_check("② 左手格有朝向角标且指向左", lm != null and int(lm.get("dir")) == -1,
		"mark=%s" % str(lm))
	_check("② 右手格有朝向角标且指向右", rm != null and int(rm.get("dir")) == 1,
		"mark=%s" % str(rm))
	_check("② 中间槽（头盔）没有角标 —— 只有左右成对的部位才需要", mm == null,
		"mark=%s" % str(mm))

	# 右侧件镜像：装一件有贴图的装备到右臂，图标必须 flip_h
	var item := EquipmentData.make_armor(&"slot_right_arm", 0)
	main.player.loadout.equip(item)
	scr.rebuild()
	await _wait(2)
	var rc := scr._slot_cells.get(&"slot_right_arm") as Control
	var face := rc.get_child(0) as TextureRect
	_check("③ 右侧件贴图水平镜像（`flip_h`）—— 同一张图左右不再一样",
		face != null and face.flip_h, "face=%s flip=%s" % [str(face), str(face.flip_h) if face != null else "?"])
	main.player.loadout.unequip(&"slot_right_arm")

	main.close_inventory()
	await _wait(2)
	main._start_run()
	await _wait(2)
'''

s = s.rstrip('\n') + body + '\n'
if c:
	s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('g07 side-mark test added crlf=%s' % c)
