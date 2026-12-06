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

# g06
sub1('tests/groups/g06_anim_terrain.gd', [(
    '_check("① `WeaponLibrary.all_ids()` = 15 把（旧 4 + 新 9 + 奥术发射器 + 训练木剑）", all_ids.size() == 15, str(all_ids))',
    '_check("① `WeaponLibrary.all_ids()` = 16 把（旧 4 + 新 9 + 奥术发射器 + 训练木剑 + 木制法杖）",\n'
    '\t\tall_ids.size() == 16, str(all_ids))',
), (
    '_check("① **14 把都有手持贴图**（逐 id 解析；缺：%s）" % ("无" if missing.is_empty() else str(missing)),',
    '_check("① **16 把都有手持贴图**（逐 id 解析；缺：%s）" % ("无" if missing.is_empty() else str(missing)),',
), (
    '_check("① 手持贴图 id 全集 = 14，且挂点口径仍是 `centered=false` + `offset=(−8,−4)`",\n'
    '\t\tPlayerController.held_texture_ids().size() == 15',
    '_check("① 手持贴图 id 全集 = 16，且挂点口径仍是 `centered=false` + `offset=(−8,−4)`",\n'
    '\t\tPlayerController.held_texture_ids().size() == 16',
)])

# g07
sub1('tests/groups/g07_items_inventory.gd', [(
    '_check("V1 ⑤ `all_ids()` 仍 **14 把**、`create()` **14 个 id 全非 null**（缺：%s）"\n'
    '\t\t% str(null_bad), ids.size() == 15 and null_bad.is_empty(), str(null_bad))',
    '_check("V1 ⑤ `all_ids()` 仍 **16 把**、`create()` **16 个 id 全非 null**（缺：%s）"\n'
    '\t\t% str(null_bad), ids.size() == 16 and null_bad.is_empty(), str(null_bad))',
)])

# g08
sub1('tests/groups/g08_enemy_types.gd', [(
    'and WeaponLibrary.all_ids().size() == 15,',
    'and WeaponLibrary.all_ids().size() == 16,',
)])

# g24: \u6cd5\u5e08\u521d\u59cb\u6b66\u5668 + \u65b0\u6b66\u5668\u6570\u636e
sub1('tests/groups/g24_mage.gd', [(
    '_check("① 开局武器 = 法杖（法术武器，不触发被动）", m.base_weapon_id == "staff",\n'
    '\t\tm.base_weapon_id)',
    '# \u3010`D-248`\u3011\u6cd5\u5e08\u5f00\u5c40 = \u6728\u5236\u6cd5\u6756\uff08\u4e09\u53d1\u5f31\u8ffd\u8e2a + \u6bcf\u53d1 5 \u70b9\u6cd5\u529b\uff09\n'
    '\t_check("① 开局武器 = 木制法杖（法术武器，不触发被动）", m.base_weapon_id == "wooden_staff",\n'
    '\t\tm.base_weapon_id)\n'
    '\tvar ws := WeaponLibrary.create("wooden_staff")\n'
    '\t_check("① 木制法杖：法术武器 / 三发 / 每发耗 5 法力 / 不换弹",\n'
    '\t\tws != null and ws.type_tag == "magic" and ws.is_magic\n'
    '\t\t\tand ws.bullets_per_shot == 3 and ws.mana_cost == 5\n'
    '\t\t\tand ws.magazine_size == 0 and ws.reload_time == 0.0\n'
    '\t\t\tand ws.homing_turn > 0.0 and ws.homing_range > 0.0,\n'
    '\t\t"" if ws == null else "shots=%d mana=%d homing=%.2f/%.0f" % [ws.bullets_per_shot, ws.mana_cost, ws.homing_turn, ws.homing_range])',
)])

print('tests patched')
