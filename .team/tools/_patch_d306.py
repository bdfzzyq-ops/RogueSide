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


# 1) WeaponData：弹速加速度（px/s²）
sub('scripts/data/weapon_data.gd', [
    (
        '@export var poison_dps: int = 0',
        '## 【`D-306`】弹速加速度（px/s²）：> 0 时子弹边飞边加速（木制/宝石法杖「由慢到快」）\n'
        '@export var bullet_accel: float = 0.0\n'
        '@export var poison_dps: int = 0',
    ),
])

# 2) 木制法杖 / 宝石法杖：由慢到快
sub('scripts/data/weapon_library.gd', [
    (
        '\t# 【`D-303`】飞出去一小段才开始追踪（近距离时三颗各走各的，看得出是几颗）',
        '\t# 【`D-306`】用户 2026-10-24：弹速改为「由慢到快」——起手 360，越飞越快\n'
        '\tw.bullet_accel = 520.0\n'
        '\t# 【`D-303`】飞出去一小段才开始追踪（近距离时三颗各走各的，看得出是几颗）',
    ),
])

# 3) 子弹：加速（只在 accel > 0 时生效，其它武器逐位不变）
sub('scripts/combat/bullet.gd', [
    (
        '@export var speed: float = 620.0',
        '@export var speed: float = 620.0\n'
        '## 【`D-306`】由慢到快：> 0 时每帧 `speed += bullet_accel * delta`（默认 0 ⇒ 旧行为等价）\n'
        '@export var bullet_accel: float = 0.0',
    ),
    (
        '\tglobal_position += direction * speed * delta\n',
        '\tif bullet_accel > 0.0:\n'
        '\t\tspeed += bullet_accel * delta\n'
        '\tglobal_position += direction * speed * delta\n',
    ),
])

print('code ok')
