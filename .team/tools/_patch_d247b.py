# -*- coding: utf-8 -*-
"""D-247：把「武器总数 14」的钉子改成 15（新增训练木剑），并给 g26 加用例。"""
import io, os

ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, s.replace('\r\n', '\n'), crlf

def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub1(rel, pairs):
    p, s, crlf = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        if n == 0 and s.count(new) >= 1:
            continue
        assert n == 1, (rel, n, old[:80])
        s = s.replace(old, new)
    wr(p, s, crlf)
    print('patched', rel, 'crlf=%s' % crlf)

# ---- 1. 数量钉子 14 -> 15
sub1('tests/groups/g06_anim_terrain.gd', [
    ('_check("① `WeaponLibrary.all_ids()` = 14 把（旧 4 + 新 9 + 奥术发射器）", all_ids.size() == 14, str(all_ids))',
     '_check("① `WeaponLibrary.all_ids()` = 15 把（旧 4 + 新 9 + 奥术发射器 + 训练木剑）", all_ids.size() == 15, str(all_ids))'),
    ('PlayerController.held_texture_ids().size() == 14',
     'PlayerController.held_texture_ids().size() == 15'),
])
sub1('tests/groups/g07_items_inventory.gd', [
    ('ids.size() == 14 and null_bad.is_empty()',
     'ids.size() == 15 and null_bad.is_empty()'),
])
sub1('tests/groups/g08_enemy_types.gd', [
    ('and WeaponLibrary.all_ids().size() == 14,',
     'and WeaponLibrary.all_ids().size() == 15,'),
])
print('counts patched')
