# -*- coding: utf-8 -*-
"""D-230 ② 测试修正：祈愿槽要选**套装里真有的部位**（`slot_glasses` 没有套装有 ⇒ 会被权重表清零而只剩头盔）。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def sub1(rel, pairs):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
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
    '''	var owned_first: Dictionary = {}
	for s in ArmorSet.builtin():
		owned_first[s.id] = [slots[0]]
	var w_two := ArmorSet.slot_weights(true, [], [0, 1])''',
    '''	# ⚠ 只能挑**套装里真有的部位**：`slot_glasses` / `slot_leg` 之类没有套装配 ⇒ 权重表把它们清零后
	#   候选里只剩头盔，测出来像是"过滤没生效"。这里用头盔 + 胸甲（哥布林套有胸甲）。
	var i_hel := slots.find(&"slot_helmet")
	var i_chest := slots.find(&"slot_chest")
	_check("⑥ 前提：头盔 / 胸甲都在 `SlotIds.ARMOR` 里", i_hel >= 0 and i_chest >= 0,
		"helmet=%d chest=%d" % [i_hel, i_chest])
	var owned_first: Dictionary = {}
	for s in ArmorSet.builtin():
		owned_first[s.id] = [slots[i_hel]]
	var w_two := ArmorSet.slot_weights(true, [], [i_hel, i_chest])''',
), (
    '''		if StringName(pc.get("slot", &"")) != slots[1]:
			only_unowned += 1
	_check("⑥ 祈愿 [%s, %s] 且全套都已有 %s ⇒ 40 次全落未拥有的 %s（抽到 %d 件）"
			% [String(slots[0]), String(slots[1]), String(slots[0]), String(slots[1]), got6],''',
    '''		if StringName(pc.get("slot", &"")) != slots[i_chest]:
			only_unowned += 1
	_check("⑥ 祈愿 [%s, %s] 且全套都已有 %s ⇒ 40 次全落未拥有的 %s（抽到 %d 件）"
			% [String(slots[i_hel]), String(slots[i_chest]), String(slots[i_hel]),
				String(slots[i_chest]), got6],''',
), (
    '''	var w_one := ArmorSet.slot_weights(true, [], [0])''',
    '''	var w_one := ArmorSet.slot_weights(true, [], [i_hel])''',
)])
