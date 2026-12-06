import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), ('\r\n' in s)

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new, 1)
    wr(p, s, c)
    print('patched', rel)

# g14：去掉 choice 参数（D-297 起没有"选类型"这回事）
sub('tests/groups/g14_rest_forge_chest.gd', [
    ('	var second := main.try_open_chest(_usable_choice_kind())',
     '	var second := main.try_open_chest()'),
    ('	var chest_res := main.try_open_chest(_usable_choice_kind())',
     '	var chest_res := main.try_open_chest()'),
    ('	var res := main.try_open_chest(kind)',
     '	var res := main.try_open_chest()'),
])

# g16：同一间房再开仍被拒
sub('tests/groups/g16_minigame_event.gd', [
    ('	var res: Dictionary = main.try_open_chest(&"melee")',
     '	var res: Dictionary = main.try_open_chest()'),
])
