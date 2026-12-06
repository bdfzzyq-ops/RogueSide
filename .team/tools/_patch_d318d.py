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

sub('tests/groups/g06_anim_terrain.gd', [
    ('\t# 【`D-316`】21 = 20 + 木乃伊法杖（第二关掉落）\n'
     '\t_check("① `WeaponLibrary.all_ids()` = 21 把（16 + `D-249` 四把哥布林武器 + 木乃伊法杖）",\n'
     '\t\tall_ids.size() == 21, str(all_ids))',
     '\t# 【`D-316`/`D-317`】22 = 20 + 木乃伊法杖 / 木乃伊断肢（第二关掉落）\n'
     '\t_check("① `WeaponLibrary.all_ids()` = 22 把（16 + `D-249` 四把哥布林武器 + 两把木乃伊武器）",\n'
     '\t\tall_ids.size() == 22, str(all_ids))'),
    ('\t_check("① **21 把都有手持贴图**（逐 id 解析；缺：%s）"', '\t_check("① **22 把都有手持贴图**（逐 id 解析；缺：%s）"'),
    ('\t# 【`D-302`】23 = 21 把可掉落/初始武器（`D-316` 加木乃伊法杖）+ 2 个升级链产物（不进 `all_ids`）\n'
     '\t_check("① 手持贴图 id 全集 = 23，且挂点口径仍是 `centered=false` + `offset=(−8,−4)`",\n'
     '\t\tPlayerController.held_texture_ids().size() == 23',
     '\t# 【`D-302`】24 = 22 把可掉落/初始武器（`D-316`/`D-317` 加两把木乃伊武器）+ 2 个升级链产物（不进 `all_ids`）\n'
     '\t_check("① 手持贴图 id 全集 = 24，且挂点口径仍是 `centered=false` + `offset=(−8,−4)`",\n'
     '\t\tPlayerController.held_texture_ids().size() == 24'),
])

sub('tests/groups/g07_items_inventory.gd', [
    ('\t_check("V1 ⑤ `all_ids()` 仍 **16 把**、`create()` **16 个 id 全非 null**（缺：%s）"\n'
     '\t\t% str(null_bad), ids.size() == 20 and null_bad.is_empty(), str(null_bad))',
     '\t_check("V1 ⑤ `all_ids()` 共 **%d 把**、`create()` 每个 id 全非 null（缺：%s）"\n'
     '\t\t% [ids.size(), str(null_bad)], ids.size() == 22 and null_bad.is_empty(), str(null_bad))'),
])

sub('tests/groups/g08_enemy_types.gd', [
    ('\t# 【`D-316`】21 把（含木乃伊法杖）\n'
     '\t_check("G1-D **⛔ 不动武器那一排**：地上武器数 = `WeaponLibrary.all_ids()` = 21",\n'
     '\t\t_collected_pickups().size() == WeaponLibrary.all_ids().size()\n'
     '\t\tand WeaponLibrary.all_ids().size() == 21,',
     '\t# 【`D-316`/`D-317`】22 把（含木乃伊法杖 / 断肢）\n'
     '\t_check("G1-D **⛔ 不动武器那一排**：地上武器数 = `WeaponLibrary.all_ids()` = 22",\n'
     '\t\t_collected_pickups().size() == WeaponLibrary.all_ids().size()\n'
     '\t\tand WeaponLibrary.all_ids().size() == 22,'),
])

sub('tests/groups/g09_shop_boss_waves.gd', [
    ('var dedicated: Array[String] = ["goblin_shaman_staff"]',
     'var dedicated: Array[String] = ["goblin_shaman_staff", "mummy_staff"]'),
])
