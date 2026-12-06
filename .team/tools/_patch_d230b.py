# -*- coding: utf-8 -*-
"""D-230 ②：装满后祈愿 ⇒ 保证抽到"未拥有的槽"（用户 2026-10-21 拍板）。"""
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


# ---- 1. ArmorSet.roll_piece 已在首轮应用（跳过）

# ---- 2. game.gd：判据 + 调用点 ----------------------------------------------
sub1('scripts/level/game.gd', [(
    'ArmorSet.roll_piece(rng, _owned_set_slots(), _wish_slot_weights())',
    '''ArmorSet.roll_piece(rng, _owned_set_slots(), _wish_slot_weights(),
					_wish_prefers_unowned())''',
), (
    '''## 【`D-229`】`set_id -> 已穿部位`（只数 13 个防具槽），喂给 `ArmorSet.roll_piece()` 做套装软保底。''',
    '''## 【`D-230` ②】装满 13 槽且祈愿非空 ⇒ 掉落要"保证抽到未拥有的槽"。
## 判据只用玩家身上穿的（`owned_slots`），⛔ 不引入"图鉴已获得"账本（存档里没有这份数据）。
func _wish_prefers_unowned() -> bool:
	if player == null or player.loadout == null:
		return false
	if player.loadout.armor_count() < SlotIds.ARMOR.size():
		return false
	return not App.save_data().wish_slots.is_empty()

## 【`D-229`】`set_id -> 已穿部位`（只数 13 个防具槽），喂给 `ArmorSet.roll_piece()` 做套装软保底。''',
)])
