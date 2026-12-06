from __future__ import annotations

import io
import os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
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


# ---- 1) 小地图：宝箱房要有自己的颜色；小游戏房改成红色 777 ----
sub('scripts/ui/hud.gd', [
    (
        '\tif kind == RoomType.Kind.EVENT:\n'
        '\t\treturn Palette.ENEMY_MID             # 红 = 恶魔房（事件）\n'
        '\treturn Color(0.62, 0.62, 0.70)          # 灰 = 普通战斗房\n',
        '\tif kind == RoomType.Kind.EVENT:\n'
        '\t\treturn Palette.ENEMY_MID             # 红 = 恶魔房（事件）\n'
        '\tif kind == RoomType.Kind.TREASURE:\n'
        '\t\treturn Color(0.95, 0.82, 0.35)       # 【`D-307`】金 = 宝箱房（以前和战斗房同灰，玩家看不到）\n'
        '\tif kind == RoomType.Kind.ELITE:\n'
        '\t\treturn Color(0.74, 0.70, 0.56)       # 精英房：偏暖的灰（外边另有金框，见 D-223）\n'
        '\treturn Color(0.62, 0.62, 0.70)          # 灰 = 普通战斗房\n',
    ),
    (
        '\tif kind == RoomType.Kind.MINIGAME:\n'
        '\t\t_status.draw_circle(c, 2.5, Color(Palette.HIT_GOLD.r, Palette.HIT_GOLD.g, Palette.HIT_GOLD.b, alpha))\n',
        '\tif kind == RoomType.Kind.MINIGAME:\n'
        '\t\t# 【`D-307`】用户 2026-10-24：小游戏房用**红色 777**表示（12px 格子画不下字，用三段"7"形横杠）\n'
        '\t\tvar red := Color(Palette.ENEMY_MID.r, Palette.ENEMY_MID.g, Palette.ENEMY_MID.b, alpha)\n'
        '\t\tfor i in 3:\n'
        '\t\t\tvar bx := c.x - 4.0 + float(i) * 3.0\n'
        '\t\t\t_status.draw_rect(Rect2(bx, c.y - 3.0, 2.0, 1.0), red, true)\n'
        '\t\t\t_status.draw_rect(Rect2(bx + 1.0, c.y - 2.0, 1.0, 4.0), red, true)\n'
        '\telif kind == RoomType.Kind.TREASURE:\n'
        '\t\t# 【`D-307`】宝箱房：小箱子记号（深色箱体 + 金色锁扣）\n'
        '\t\tvar dark := Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, alpha)\n'
        '\t\t_status.draw_rect(Rect2(c.x - 3.0, c.y - 2.0, 6.0, 5.0), dark, false)\n'
        '\t\t_status.draw_rect(Rect2(c.x - 1.0, c.y, 2.0, 2.0), dark, true)\n',
    ),
])

# ---- 2) 生成器：降低非战斗房密度（每局最多 2 间），权重上调战斗 ----
sub('scripts/data/room_graph.gd', [
    (
        'const WEIGHT_COMBAT: int = 45',
        'const WEIGHT_COMBAT: int = 60   # 【`D-307`】用户 2026-10-24：一局遇到 3 次非战斗房太密 ⇒ 战斗 45→60\n',
    ),
    (
        'const WEIGHT_TREASURE: int = 15',
        'const WEIGHT_TREASURE: int = 12',
    ),
    (
        'const WEIGHT_MINIGAME: int = 10',
        'const WEIGHT_MINIGAME: int = 8',
    ),
    (
        '\t# 中间列按权重抽\n'
        '\tfor k in range(2, column_count - 1):\n'
        '\t\tfor i in nodes_in_column(k):\n'
        '\t\t\tkinds[i] = _roll_kind(r, k)\n'
        '\t\t# 保底：每个中间列至少一个宝箱房（设计 E82 的"≥1 奖励"在图上的可行口径）\n'
        '\t\tif not _column_has(k, RoomType.Kind.TREASURE):\n'
        '\t\t\tvar pool := nodes_in_column(k)\n'
        '\t\t\tif not pool.is_empty():\n'
        '\t\t\t\tkinds[pool[r.randi_range(0, pool.size() - 1)]] = RoomType.Kind.TREASURE\n',
        '\t# 中间列按权重抽\n'
        '\tfor k in range(2, column_count - 1):\n'
        '\t\tfor i in nodes_in_column(k):\n'
        '\t\t\tkinds[i] = _roll_kind(r, k)\n'
        '\t# 【`D-307`】整关至少 1 个宝箱房（原来按列保底，一局能撞见 3~4 个）\n'
        '\tif not _has_kind(RoomType.Kind.TREASURE):\n'
        '\t\tvar tpool: Array[int] = []\n'
        '\t\tfor k in range(2, column_count - 1):\n'
        '\t\t\ttpool.append_array(nodes_in_column(k))\n'
        '\t\tif not tpool.is_empty():\n'
        '\t\t\tkinds[tpool[r.randi_range(0, tpool.size() - 1)]] = RoomType.Kind.TREASURE\n'
        '\t_cap_non_combat(r)\n',
    ),
    (
        'func _roll_kind(r: RandomNumberGenerator, column: int) -> int:',
        '## 【`D-307`】整关的非战斗房（宝箱 / 小游戏 / 恶魔）最多 `MAX_NON_COMBAT` 间：\n'
        '## 一局只走 5~9 间，玩家抱怨"一连遇到三次非战斗房"。超出的退回战斗房（多的那几间随机挑）。\n'
        'const MAX_NON_COMBAT: int = 2\n'
        '\n'
        'func _has_kind(kind: int) -> bool:\n'
        '\treturn kinds.has(kind)\n'
        '\n'
        'func _cap_non_combat(r: RandomNumberGenerator) -> void:\n'
        '\tvar spare: Array[int] = []\n'
        '\tfor i in kinds.size():\n'
        '\t\tvar k := kinds[i]\n'
        '\t\tif k == RoomType.Kind.TREASURE or k == RoomType.Kind.MINIGAME or k == RoomType.Kind.EVENT:\n'
        '\t\t\tspare.append(i)\n'
        '\twhile spare.size() > MAX_NON_COMBAT:\n'
        '\t\tvar pick := r.randi_range(0, spare.size() - 1)\n'
        '\t\tkinds[spare[pick]] = RoomType.Kind.COMBAT\n'
        '\t\tspare.remove_at(pick)\n'
        '\n'
        'func _roll_kind(r: RandomNumberGenerator, column: int) -> int:',
    ),
])

print('code ok')
