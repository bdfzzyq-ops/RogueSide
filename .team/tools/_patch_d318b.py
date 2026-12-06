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

# ① 掉落池按大关分开：第 1 关只出哥布林四把，第 2 关出木乃伊两把，第 3 关起全池
sub('scripts/data/weapon_library.gd', [
    ('const STAGE1_DROP_IDS: Array[String] = ["goblin_short_sword", "goblin_spear", "goblin_bow", "goblin_shaman_staff",\n'
     '\t\t"mummy_staff", "mummy_limb"]',
     'const STAGE1_DROP_IDS: Array[String] = ["goblin_short_sword", "goblin_spear", "goblin_bow", "goblin_shaman_staff"]\n'
     '## 【`D-318`】第二关（沙漠/木乃伊）的掉落池\n'
     'const STAGE2_DROP_IDS: Array[String] = ["mummy_staff", "mummy_limb"]'),
    ('\tif stage <= 1:\n\t\treturn STAGE1_DROP_IDS.duplicate()\n\treturn all_ids()',
     '\tif stage <= 1:\n\t\treturn STAGE1_DROP_IDS.duplicate()\n'
     '\tif stage == 2:\n\t\treturn STAGE2_DROP_IDS.duplicate()\n'
     '\treturn all_ids()'),
])

# ② 金币/材料现在会飞向玩家 ⇒ 悬停断言改成「数据口径不变」+「真的自动飞进包里」
sub('tests/groups/g10_wiring_loot.gd', [
    ('\tvar gl := main.ground_tip_lines_at(gpos)\n'
     '\t_check("⑤ 悬停金币 ⇒ 显示数量", gl.size() == 1 and String(gl[0]).contains("金币") and String(gl[0]).contains("17"), str(gl))\n'
     '\tvar ml := main.ground_tip_lines_at(mpos)',
     '\t# 【`D-318`】金币/材料落地即飞向玩家，不再躺在地上等人悬停 ⇒ 这里验「数据口径」而不是「悬停命中」\n'
     '\tvar gl := main._ground_item_lines(gp)\n'
     '\t_check("⑤ 金币说明行（数据口径不变，只是不再需要悬停）", gl.size() == 1 and String(gl[0]).contains("金币") and String(gl[0]).contains("17"), str(gl))\n'
     '\tvar ml := main._ground_item_lines(mp)'),
    ('\t_check("⑤ 悬停材料 ⇒ 显示名字与数量"',
     '\t_check("⑤ 材料说明行（数据口径不变）"'),
])
