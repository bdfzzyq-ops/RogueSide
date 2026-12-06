import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, *rel.split('/'))
    s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), '\r\n' in s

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

# ① 库：去掉重复 match 分支；木乃伊断肢进 all_ids；法杖显式写前摇
sub('scripts/data/weapon_library.gd', [
    ('\t\t"mummy_limb":\n\t\t\treturn _mummy_limb()\n\t\t"mummy_staff":\n\t\t\treturn _mummy_staff()\n',
     '\t\t"mummy_limb":\n\t\t\treturn _mummy_limb()\n'),
    ('\t\t# 【`D-316`】第二关（沙漠）掉落：木乃伊法杖\n\t\t"mummy_staff"]',
     '\t\t# 【`D-316`/`D-317`】第二关（沙漠）掉落：木乃伊法杖 / 木乃伊断肢\n\t\t"mummy_staff", "mummy_limb"]'),
    ('\tw.homing_delay = 0.1\n',
     '\tw.attack_startup = RANGED_WINDUP  # `Design/21 §1.4`：远程一律显式写前摇\n'
     '\tw.homing_delay = 0.1\n'),
])

# ② 手持贴图表
sub('scripts/actors/player.gd', [
    ('\t"training_wood": ["res://assets/sprites/weapon_training_wood_held.png"],',
     '\t"training_wood": ["res://assets/sprites/weapon_training_wood_held.png"],\n'
     '\t"mummy_staff": ["res://assets/sprites/weapon_mummy_staff_held.png"],\n'
     '\t"mummy_limb": ["res://assets/sprites/weapon_mummy_limb_held.png"],'),
])

# ③ g06：武器数 21→22、手持贴图 23→24
sub('tests/groups/g06_anim_terrain.gd', [
    ('= 21 把（16 + `D-249` 四把哥布林武器 + 木乃伊法杖）", all_ids.size() == 21',
     '= 22 把（16 + `D-249` 四把哥布林武器 + 木乃伊法杖 / 断肢）", all_ids.size() == 22'),
    ('"① **21 把都有手持贴图**', '"① **22 把都有手持贴图**'),
    ('`D-302`】23 = 21 把可掉落/初始武器', '`D-302`】24 = 22 把可掉落/初始武器'),
    ('held_texture_ids().size() == 23', 'held_texture_ids().size() == 24'),
])

# ④ g07：V1 ⑤ 的 20→22
sub('tests/groups/g07_items_inventory.gd', [
    ('_check("V1 ⑤ `all_ids()` 仍 **16 把**、`create()` **16 个 id 全非 null**（缺：%s）"\n'
     '\t\t% str(null_bad), ids.size() == 20 and null_bad.is_empty(), str(null_bad))',
     '_check("V1 ⑤ `all_ids()` 共 **%d 把**、`create()` 每个 id 全非 null（缺：%s）"\n'
     '\t\t% [ids.size(), str(null_bad)], ids.size() == 22 and null_bad.is_empty(), str(null_bad))'),
])

# ⑤ g08：21→22
sub('tests/groups/g08_enemy_types.gd', [
    ('# 【`D-316`】21 把（含木乃伊法杖）', '# 【`D-316`/`D-317`】22 把（含木乃伊法杖 / 断肢）'),
    ('WeaponLibrary.all_ids().size() == 21', 'WeaponLibrary.all_ids().size() == 22'),
])

# ⑥ g09：专属弹道贴图白名单加木乃伊法杖
sub('tests/groups/g09_shop_boss_waves.gd', [
    ('var dedicated: Array[String] = ["goblin_shaman_staff"]',
     'var dedicated: Array[String] = ["goblin_shaman_staff", "mummy_staff"]'),
])
