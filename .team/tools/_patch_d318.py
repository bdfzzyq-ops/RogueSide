import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, *rel.split('/'))
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c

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

sub('scripts/data/loot_icons.gd', [
    ('const MAT_SCRAP: Texture2D = preload("res://assets/sprites/loot_mat_scrap.png")\n',
     'const MAT_SCRAP: Texture2D = preload("res://assets/sprites/loot_mat_scrap.png")\n'
     '## 【`D-318`】第二关：木乃伊碎块（绷带布片 + 碎骨）\n'
     'const MAT_MUMMY: Texture2D = preload("res://assets/sprites/loot_mat_mummy.png")\n'),
    ('const MAT_BY_STAGE: Dictionary = {\n\t1: MAT_SCRAP,\n}',
     'const MAT_BY_STAGE: Dictionary = {\n\t1: MAT_SCRAP,\n\t2: MAT_MUMMY,\n}'),
    ('\t1: "废弃物资",\n}',
     '\t1: "废弃物资",\n\t2: "木乃伊碎块",\n}'),
])

sub('scripts/level/game.gd', [
    ('\t_tick_auto_pickups()', '\t_tick_auto_pickups(delta)'),
    ('func _tick_auto_pickups() -> void:\n'
     '\tif player == null or not is_instance_valid(player):\n'
     '\t\treturn\n'
     '\tvar best: ItemPickup = null',
     '## 【`D-318`】金币/材料落地即飞向玩家（用户 2026-10-25：不再需要走过去捡）。\n'
     '## 手持物仍是「靠近自动」，所以下面单独走原来的最近优先逻辑。\n'
     'const LOOT_FLY_SPEED: float = 520.0\n'
     'const LOOT_FLY_GRAB: float = 10.0\n\n'
     'func _tick_auto_pickups(delta: float) -> void:\n'
     '\tif player == null or not is_instance_valid(player):\n'
     '\t\treturn\n'
     '\t# ① 金币 / 材料：无视半径，直接朝玩家飞，够近就入账\n'
     '\tfor node in get_tree().get_nodes_in_group(ItemPickup.GROUP):\n'
     '\t\tvar lp := node as ItemPickup\n'
     '\t\tif lp == null or not is_instance_valid(lp):\n'
     '\t\t\tcontinue\n'
     '\t\tif lp.loot_kind != ItemPickup.LootKind.GOLD and lp.loot_kind != ItemPickup.LootKind.MATERIAL:\n'
     '\t\t\tcontinue\n'
     '\t\tvar to := player.global_position - lp.global_position\n'
     '\t\tif to.length() <= LOOT_FLY_GRAB:\n'
     '\t\t\tif lp.loot_kind == ItemPickup.LootKind.GOLD:\n'
     '\t\t\t\t_pick_up_gold(lp)\n'
     '\t\t\telse:\n'
     '\t\t\t\t_pick_up_material(lp)\n'
     '\t\t\tcontinue\n'
     '\t\tlp.global_position += to.normalized() * LOOT_FLY_SPEED * delta\n'
     '\t# ② 手持物：仍然是「靠近自动拾取」\n'
     '\tvar best: ItemPickup = null'),
    ('\t\tif p == null or not is_instance_valid(p) or p.needs_interact():\n'
     '\t\t\tcontinue\n',
     '\t\tif p == null or not is_instance_valid(p) or p.needs_interact():\n'
     '\t\t\tcontinue\n'
     '\t\tif p.loot_kind == ItemPickup.LootKind.GOLD or p.loot_kind == ItemPickup.LootKind.MATERIAL:\n'
     '\t\t\tcontinue\n'),
])
