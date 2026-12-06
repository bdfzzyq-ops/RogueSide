# -*- coding: utf-8 -*-
"""D-230 ②（用户 2026-10-21 拍板）：装满后保证抽到未拥有的槽 —— g10 断言补丁。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    return s, ('\r\n' in s), p


def sub1(rel, pairs):
    s, crlf, p = rd(rel)
    s = s.replace('\r\n', '\n')
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
    print('patched %s crlf=%s' % (rel, crlf))


sub1('tests/groups/g10_wiring_loot.gd', [(
    '''	_check("⑤ 掉落点传第三个参数（`_wish_slot_weights()`）",
		src.contains("ArmorSet.roll_piece(rng, _owned_set_slots(), _wish_slot_weights())"))''',
    '''	_check("⑤ 掉落点传第三、四个参数（祈愿权重 + 未拥有判定）",
		src.contains("_wish_slot_weights(),")
			and src.contains("_wish_prefers_unowned())"))''',
), (
    '''	_check("⑤ 祈愿偏好落在存档里（`SaveData.wish_slots`）",
		"wish_slots" in SaveData.new())''',
    '''	_check("⑤ 祈愿偏好落在存档里（`SaveData.wish_slots`）",
		"wish_slots" in SaveData.new())

	# ⑥ 【`D-230` ② 用户 2026-10-21 拍板】装满后祈愿 ⇒ **保证抽到未拥有的槽**。
	#    判据是 (套, 部位)：`owned_slots` 里有这一件就算已拥有，优先剔掉。
	var owned_first: Dictionary = {}
	for s in ArmorSet.builtin():
		owned_first[s.id] = [slots[0]]
	var w_two := ArmorSet.slot_weights(true, [], [0, 1])
	var only_unowned := 0
	var got6 := 0
	for i in 40:
		var pc := ArmorSet.roll_piece(rng, owned_first, w_two, true)
		if pc.is_empty():
			continue
		got6 += 1
		if StringName(pc.get("slot", &"")) != slots[1]:
			only_unowned += 1
	_check("⑥ 祈愿 [%s, %s] 且全套都已有 %s ⇒ 40 次全落未拥有的 %s（抽到 %d 件）"
			% [String(slots[0]), String(slots[1]), String(slots[0]), String(slots[1]), got6],
		got6 > 0 and only_unowned == 0, "抽到=%d 落到已拥有的=%d" % [got6, only_unowned])

	# ⑥b 祈愿槽已经全都拥有 ⇒ 不能因此掉不出东西（退回只按祈愿槽抽）
	var w_one := ArmorSet.slot_weights(true, [], [0])
	var fallback_got := 0
	for i in 30:
		var pc2 := ArmorSet.roll_piece(rng, owned_first, w_one, true)
		if not pc2.is_empty():
			fallback_got += 1
	_check("⑥b 祈愿槽全已拥有 ⇒ 仍会掉（退回只按祈愿槽抽，不掉空）",
		fallback_got > 0, "抽到=%d" % fallback_got)''',
)])
