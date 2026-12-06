import io, os
ROOT = r'D:\Project\Game'
p = os.path.join(ROOT, 'tests', 'groups', 'g06_anim_terrain.gd')
s = io.open(p, encoding='utf-8', newline='').read()
c = '\r\n' in s
s = s.replace('\r\n', '\n')

pairs = [
    ('全库 20 把武器逐把显式写 `attack_startup`**（远程 **%d** 把：12 把 = 0.10、',
     '全库 22 把武器逐把显式写 `attack_startup`**（远程 **%d** 把：13 把 = 0.10、'),
    ('近战 7 把 = 可读档 0.10；**无一掉到 `WeaponData` 的默认 %.2f**）" % default_startup,\n'
     '\t\tstartup_bad.is_empty() and ranged_ids.size() == 12,',
     '近战 9 把 = 可读档 0.10；**无一掉到 `WeaponData` 的默认 %.2f**）" % default_startup,\n'
     '\t\tstartup_bad.is_empty() and ranged_ids.size() == 13,'),
]
for old, new in pairs:
    n = s.count(old)
    assert n == 1, (n, old[:60])
    s = s.replace(old, new, 1)

if c:
    s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('startup pin updated')
