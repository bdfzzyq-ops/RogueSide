# -*- coding: utf-8 -*-
"""D-247：武士初始武器从「刀」改成「训练木剑」⇒ 三处把 katana/刀 的钉子改成 training_wood/训练木剑。"""
import io, os

ROOT = r'D:\Project\Game'
p = os.path.join(ROOT, 'tests/groups/g10_wiring_loot.gd')
s = io.open(p, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
s = s.replace('\r\n', '\n')

pairs = [
 ('\t_check("前提：武士刀在手且 `uses_magazine_now() = false`",\n\t\tplayer.current_weapon() != null and player.current_weapon().id == "katana"',
  '\t_check("前提：训练木剑在手且 `uses_magazine_now() = false`",\n\t\t# 【`D-247`】武士初始武器改成训练木剑（id = training_wood）\n\t\tplayer.current_weapon() != null and player.current_weapon().id == "training_wood"'),
 ('\t_check("近战：武器名仍在右下圆圈里（文字 = 刀）",\n\t\tmain.hud._weapon_name_label.text == "刀", main.hud._weapon_name_label.text)',
  '\t_check("近战：武器名仍在右下圆圈里（文字 = 训练木剑）",\n\t\tmain.hud._weapon_name_label.text == "训练木剑", main.hud._weapon_name_label.text)'),
 ('\t_check("近战：右下圆里的名字跟着换（刀）",\n\t\tmain.hud._weapon_name_label.text == "刀", main.hud._weapon_name_label.text)',
  '\t_check("近战：右下圆里的名字跟着换（训练木剑）",\n\t\tmain.hud._weapon_name_label.text == "训练木剑", main.hud._weapon_name_label.text)'),
]
for old, new in pairs:
    n = s.count(old)
    if n == 0 and s.count(new) >= 1:
        continue
    assert n == 1, (n, old[:60])
    s = s.replace(old, new)

io.open(p, 'w', encoding='utf-8', newline='').write(s.replace('\n', '\r\n') if crlf else s)
print('g10 samurai weapon pins patched crlf=%s' % crlf)
