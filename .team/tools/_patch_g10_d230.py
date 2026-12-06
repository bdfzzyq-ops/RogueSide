# -*- coding: utf-8 -*-
"""D-230 测试：g10 增 _test_wish_bias()。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, 'tests/groups/g10_wiring_loot.gd')
s = io.open(P, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
s = s.replace('\r\n', '\n')

old = '\tawait _test_goblin_set()\n'
assert s.count(old) == 1, s.count(old)
s = s.replace(old, old + '\tawait _test_wish_bias()  # 【D-230】祈愿影响掉落\n')

add = '''
## 【`D-230` 祈愿】`Design/02` 02-019 ⑩ / E35：
##   ① 13 个防具槽没装满 ⇒ 掉落**按空槽加权**（空槽 ×3、已装 ×1）；
##   ② 装满后许愿 4 槽 ⇒ 下一件**必定**落在那 4 个槽里（其余 ×0）；
##   ③ 祈愿对 **Boss 掉落无效**（`_wish_slot_weights()` 在 Boss 房返回 `{}`）。
## ⛔ 只断言纯函数 + 代码接线，不做统计抽样：抽样失败率会随种子飘。
func _test_wish_bias() -> void:
	print("[D-230 祈愿影响掉落]")
	var slots := SlotIds.ARMOR

	# ① 没装满：空槽 ×3、其余 ×1
	var empty_only: Array = [0, 3]
	var w1 := ArmorSet.slot_weights(false, empty_only, [])
	_check("① 没装满 ⇒ 权重表覆盖全部 %d 个部位" % slots.size(),
		w1.size() == slots.size(), "size=%d" % w1.size())
	_check("① 没装满 ⇒ 空槽 ×3",
		is_equal_approx(float(w1.get(slots[0], 0.0)), 3.0)
			and is_equal_approx(float(w1.get(slots[3], 0.0)), 3.0),
		"slot0=%.2f slot3=%.2f" % [float(w1.get(slots[0], 0.0)), float(w1.get(slots[3], 0.0))])
	_check("① 没装满 ⇒ 已装 ×1",
		is_equal_approx(float(w1.get(slots[1], 0.0)), 1.0),
		"slot1=%.2f" % float(w1.get(slots[1], 0.0)))

	# ② 装满：只留祈愿 4 槽
	var wish: Array = [1, 2, 5, 7]
	var w2 := ArmorSet.slot_weights(true, [], wish)
	var bad := 0
	for i in slots.size():
		var want := 1.0 if wish.has(i) else 0.0
		if not is_equal_approx(float(w2.get(slots[i], -1.0)), want):
			bad += 1
	_check("② 装满 ⇒ 祈愿槽 1.0、其余 0.0（%d 个部位逐个对）" % slots.size(), bad == 0, "错的=%d" % bad)

	# ③ 真抽：祈愿单槽 ⇒ 抽 40 次全部落在那一个槽
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261021
	var only: Array = [2]
	var w3 := ArmorSet.slot_weights(true, [], only)
	var wrong := 0
	var got := 0
	for i in 40:
		var piece := ArmorSet.roll_piece(rng, {}, w3)
		if piece.is_empty():
			continue
		got += 1
		if StringName(piece.get("slot", &"")) != slots[2]:
			wrong += 1
	_check("③ 装满 + 只许愿 %s ⇒ 40 次抽取全落在该槽（抽到 %d 件）" % [String(slots[2]), got],
		got > 0 and wrong == 0, "抽到=%d 错的=%d" % [got, wrong])

	# ④ 不传权重表 ⇒ 老口径不变（13 个槽都会被抽到，至少两个不同槽）
	var seen := {}
	for i in 60:
		var piece := ArmorSet.roll_piece(rng, {})
		if piece.is_empty():
			continue
		seen[StringName(piece.get("slot", &""))] = true
	_check("④ 不传权重表 ⇒ 仍是 13 槽随机（60 次抽到 ≥2 个不同槽）",
		seen.size() >= 2, "不同槽=%d" % seen.size())

	# ⑤ 接线：掉落点真的把祈愿权重传进去，且 Boss 房不吃
	var src := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("⑤ 掉落点传第三个参数（`_wish_slot_weights()`）",
		src.contains("ArmorSet.roll_piece(rng, _owned_set_slots(), _wish_slot_weights())"))
	_check("⑤ Boss 房不吃祈愿（`_wish_slot_weights()` 遇到 boss_room_index 返回空表）",
		src.contains("func _wish_slot_weights() -> Dictionary:")
			and src.contains("room_index == current_level.boss_room_index"))
	_check("⑤ 祈愿偏好落在存档里（`SaveData.wish_slots`）",
		"wish_slots" in SaveData.new())
'''

s = s.rstrip('\n') + '\n' + add
if crlf:
    s = s.replace('\n', '\r\n')
io.open(P, 'w', encoding='utf-8', newline='').write(s)
print('g10 patched crlf=%s' % crlf)
