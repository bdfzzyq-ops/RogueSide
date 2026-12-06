import io, os

ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    if crlf:
        s = s.replace('\r\n', '\n')
    return p, s, crlf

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

# 木制法杖手持贴图（D-248）
sub1('scripts/actors/player.gd', [(
    '\t"arcane_launcher": ["res://assets/sprites/weapon_arcane_launcher_held.png"],',
    '\t"arcane_launcher": ["res://assets/sprites/weapon_arcane_launcher_held.png"],\n'
    '\t# 【`D-248`】木制法杖：法杖贴图调木色（未额外消耗生成额度）\n'
    '\t"wooden_staff": ["res://assets/sprites/weapon_wooden_staff_held.png"],',
)])

# g06：全库 14→16 把、远程 8→9 把 = 0.10、ranged_ids 9→10
sub1('tests/groups/g06_anim_terrain.gd', [(
    '_check("⭐§1.9⑫ **全库 14 把武器逐把显式写 `attack_startup`**（远程 **%d** 把：8 把 = 0.10、"',
    '_check("⭐§1.9⑫ **全库 16 把武器逐把显式写 `attack_startup`**（远程 **%d** 把：10 把 = 0.10、"',
), (
    'startup_bad.is_empty() and ranged_ids.size() == 9, str(startup_bad))   # 【`D-245`】奥术发射器也走 0.10',
    'startup_bad.is_empty() and ranged_ids.size() == 10, str(startup_bad))   # 【`D-245`】奥术发射器 / 【`D-248`】木制法杖 也走 0.10',
)])

print('done')
