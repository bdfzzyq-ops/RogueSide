# -*- coding: utf-8 -*-
"""D-230：祈愿影响掉落（E35 / Design/02 02-019 ⑩）。只改 3 个文件 + g10 测试。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rw(rel, pairs):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    s = s.replace('\r\n', '\n')
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:60])
        s = s.replace(old, new)
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
    print('patched', rel, 'crlf=%s' % crlf)


# 1. 存档字段
rw('scripts/data/save_data.gd', [
    ('@export var starter_weapons: Dictionary = {}\n',
     '@export var starter_weapons: Dictionary = {}\n'
     '\n'
     '## 【`D-230` 祈愿】玩家选中的 4 个防具槽（下标指向 `SlotIds.ARMOR`，0..12）。\n'
     '## ⚠ 这是**持续生效的偏好**（`Design/02` E35：「祈愿次数无限可以随时修改」）⇒ 存盘；\n'
     '## ⛔ 不要跟"本局装备"混在一起（本局装备不进存档）。\n'
     '@export var wish_slots: Array[int] = []\n'),
])

# 2. ArmorSet：部位权重 + roll_piece 第三参
rw('scripts/data/armor_set.gd', [
    ('static func roll_piece(rng: RandomNumberGenerator, owned_slots: Dictionary = {}) -> Dictionary:\n',
     '## 【`D-230` 祈愿】部位权重表（`SlotIds.ARMOR` 槽 id → 倍率）。\n'
     '## 口径来自 `Design/02` 02-019 ⑩ / E35：\n'
     '##   ① 13 个防具槽**没装满** ⇒ 掉落按空槽偏置：空槽 ×3、已装 ×1（加权，⛔ 不是硬过滤）；\n'
     '##   ② 装满了 ⇒ 下一件**必定**落在祈愿的 4 个槽里：祈愿槽 ×1、其余 ×0；\n'
     '##   ③ 祈愿对 **Boss 掉落无效** ⇒ 调用方不传权重表（空字典）就是不吃祈愿。\n'
     '## 返回 `{}` = 不吃祈愿（`get()` 默认 1.0 ⇒ 与原口径逐位相同）。\n'
     'static func slot_weights(all_equipped: bool, empty_indices: Array, wish_indices: Array) -> Dictionary:\n'
     '\tvar out: Dictionary = {}\n'
     '\tfor i in SlotIds.ARMOR.size():\n'
     '\t\tvar sid: StringName = SlotIds.ARMOR[i]\n'
     '\t\tif all_equipped:\n'
     '\t\t\tout[sid] = 1.0 if wish_indices.has(i) else 0.0\n'
     '\t\telse:\n'
     '\t\t\tout[sid] = 3.0 if empty_indices.has(i) else 1.0\n'
     '\treturn out\n'
     '\n'
     'static func roll_piece(rng: RandomNumberGenerator, owned_slots: Dictionary = {},\n'
     '\t\tslot_weights: Dictionary = {}) -> Dictionary:\n'),
    ('\t\t\tvar w := pity_weight(s.id, slot_id, owned_slots)\n',
     '\t\t\tvar w := pity_weight(s.id, slot_id, owned_slots)\n'
     '\t\t\t# 【`D-230`】祈愿 / 空槽偏置：权重表里有这个部位就乘上去（0 = 这一件永不掉）。\n'
     '\t\t\tw *= maxf(0.0, float(slot_weights.get(slot_id, 1.0)))\n'
     '\t\t\tif w <= 0.0:\n'
     '\t\t\t\tcontinue\n'),
])

# 3. game.gd：权重计算 + 传参 + 注入祈愿槽
rw('scripts/level/game.gd', [
    ('\t\t\t\t\tvar piece := ArmorSet.roll_piece(rng, _owned_set_slots())\n',
     '\t\t\t\t\t# 【`D-230`】祈愿 / 空槽偏置（`Design/02` E35）；Boss 房不吃祈愿。\n'
     '\t\t\t\t\tvar piece := ArmorSet.roll_piece(rng, _owned_set_slots(), _wish_slot_weights())\n'),
    ('## 【`D-229`】`set_id -> 已穿部位`（只数 13 个防具槽），喂给 `ArmorSet.roll_piece()` 做套装软保底。\n',
     '## 【`D-230`】祈愿 / 空槽偏置的部位权重表（`ArmorSet.roll_piece()` 第三参）。\n'
     '## Boss 房返回空字典（E35：「对 BOSS 掉落无效」）；否则 13 槽没装满 ⇒ 空槽 ×3，装满 ⇒ 只留祈愿 4 槽。\n'
     'func _wish_slot_weights() -> Dictionary:\n'
     '\tif current_level == null or room_index == current_level.boss_room_index:\n'
     '\t\treturn {}\n'
     '\tif player == null or player.loadout == null:\n'
     '\t\treturn {}\n'
     '\tvar empty: Array = []\n'
     '\tfor i in SlotIds.ARMOR.size():\n'
     '\t\tif player.loadout.get_slot(SlotIds.ARMOR[i]) == null:\n'
     '\t\t\tempty.append(i)\n'
     '\tvar wish: Array = []\n'
     '\tfor v in App.save_data().wish_slots:\n'
     '\t\tvar idx := int(v)\n'
     '\t\tif idx >= 0 and idx < SlotIds.ARMOR.size():\n'
     '\t\t\twish.append(idx)\n'
     '\treturn ArmorSet.slot_weights(empty.is_empty(), empty, wish)\n'
     '\n'
     '## 【`D-229`】`set_id -> 已穿部位`（只数 13 个防具槽），喂给 `ArmorSet.roll_piece()` 做套装软保底。\n'),
    ('\t\tinventory_screen.nearby_pickup = Callable(self, "nearby_drop_pick")\n',
     '\t\tinventory_screen.nearby_pickup = Callable(self, "nearby_drop_pick")\n'
     '\t\t# 【`D-230`】祈愿槽直接挂存档里那份（`Array` 是引用类型 ⇒ 界面里改的就是存档里的）\n'
     '\t\tinventory_screen.wish_slots = App.save_data().wish_slots\n'),
])
print('code patched')
