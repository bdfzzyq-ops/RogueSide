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


# 1) WeaponData：命中附带毒（D-305）
sub('scripts/data/weapon_data.gd', [
    (
        '@export var vfx_gold: bool = false',
        '@export var vfx_gold: bool = false\n'
        '## 【`D-305`】命中附带毒：每秒伤害 / 持续跳数（0 = 不带毒）。祭祀法杖 = 3 / 3\n'
        '@export var poison_dps: int = 0\n'
        '@export var poison_ticks: int = 0',
    ),
])

# 2) 祭祀法杖：改成绿色毒雾喷枪 + 右键回血法阵；木制法杖追踪延迟 0.5 -> 0.25
sub('scripts/data/weapon_library.gd', [
    (
        '\tw.bullet_speed = 340.0\n\tw.knockback_power = 0.80\n\tw.shake = 0.45\n'
        '\t# 【`D-301`】哥布林系列武器技能：毒刃（右键）\n'
        '\tw.skill_id = &"poison_edge"\n\tw.skill_cooldown = 8.0\n',
        '\t# 【`D-305`】用户 2026-10-24：像喷火枪一样持续喷绿色毒雾\n'
        '\t# 喷枪做法 = 全自动 + 极短间隔 + 极短寿命（射程短）+ 宽散布 + 低单发伤害\n'
        '\tw.automatic = true\n'
        '\tw.fire_interval = 0.06\n'
        '\tw.damage = 1\n'
        '\tw.bullet_speed = 320.0\n'
        '\tw.bullet_lifetime = 0.20\n'
        '\tw.spread_deg = 16.0\n'
        '\tw.color = Palette.GOBLIN_Y_MID\n'
        '\t# 命中附毒：3 /秒，持续 3 跳（叠层由玩家侧按 0.5s 一层的节奏加，见 D-305）\n'
        '\tw.poison_dps = 3\n'
        '\tw.poison_ticks = 3\n'
        '\tw.knockback_power = 0.35\n'
        '\tw.shake = 0.30\n'
        '\t# 【`D-305`】右键 = 回血法阵（法阵内每秒回 3 点，存在 3s，CD 20s）\n'
        '\tw.skill_id = &"heal_circle"\n'
        '\tw.skill_cooldown = 20.0\n',
    ),
    (
        '\t# 【`D-303`】飞出去 0.5s 才开始追踪（近距离时三颗各走各的，看得出是几颗）\n'
        '\tw.homing_delay = 0.5\n',
        '\t# 【`D-303`】飞出去一小段才开始追踪（近距离时三颗各走各的，看得出是几颗）\n'
        '\t# 【`D-305`】用户 2026-10-24：0.5 -> 0.25\n'
        '\tw.homing_delay = 0.25\n',
    ),
])

# 3) 玩家侧：毒雾叠层 + 回血法阵
sub('scripts/actors/player.gd', [
    (
        'var _poison_charges: int = 0\nvar _skill_cd_left: float = 0.0',
        'var _poison_charges: int = 0\nvar _skill_cd_left: float = 0.0\n'
        '## 【`D-305`】毒雾叠层：每 0.5s 最多加一层，最多 6 层同时存在\n'
        '## （一层活 3s、每 0.5s 来一层 ⇒ 3 / 0.5 = 6）\n'
        'const POISON_STACK_SLOTS: int = 6\n'
        'const POISON_STACK_GAP_MS: int = 500\n'
        'var _poison_slot: int = 0',
    ),
    (
        '\tif w.skill_id == &"orb_ring":\n'
        '\t\tweapons.fire_orb_ring(global_position, w.skill_orb_count, w.skill_homing_mult)\n'
        '\t\t_skill_cd_left = maxf(0.4, w.skill_cooldown)\n'
        '\t\treturn true\n'
        '\treturn false\n',
        '\tif w.skill_id == &"orb_ring":\n'
        '\t\tweapons.fire_orb_ring(global_position, w.skill_orb_count, w.skill_homing_mult)\n'
        '\t\t_skill_cd_left = maxf(0.4, w.skill_cooldown)\n'
        '\t\treturn true\n'
        '\t# 【`D-305`】祭祀法杖：在脚下开回血法阵（自身 3s、每秒 3 点、CD 20s）\n'
        '\tif w.skill_id == &"heal_circle":\n'
        '\t\t_cast_heal_circle()\n'
        '\t\t_skill_cd_left = maxf(0.4, w.skill_cooldown)\n'
        '\t\treturn true\n'
        '\treturn false\n\n'
        '## 【`D-305`】回血法阵：挂在房间 `entities` 下（换房自动清），自己不掉血\n'
        'func _cast_heal_circle() -> void:\n'
        '\tvar host := get_parent()\n'
        '\tif host == null:\n'
        '\t\treturn\n'
        '\tvar c := HealCircle.new()\n'
        '\tc.global_position = global_position\n'
        '\thost.add_child(c)\n',
    ),
    (
        'func _on_weapon_hit(area: Area2D) -> void:\n'
        '\tif _poison_charges <= 0 or area == null or area is not Hurtbox:\n'
        '\t\treturn\n'
        '\tvar victim := area.get_parent()\n'
        '\tif victim == null or not is_instance_valid(victim):\n'
        '\t\treturn\n'
        '\tDotSource.apply_to(victim, area as Hurtbox, POISON_DAMAGE, POISON_TICKS,\n'
        '\t\tPOISON_INTERVAL, &"weapon_poison", global_position)\n'
        '\t_poison_charges -= 1\n',
        'func _on_weapon_hit(area: Area2D) -> void:\n'
        '\tif area == null or area is not Hurtbox:\n'
        '\t\treturn\n'
        '\tvar victim := area.get_parent()\n'
        '\tif victim == null or not is_instance_valid(victim):\n'
        '\t\treturn\n'
        '\t# 【`D-305`】毒雾：每 0.5s 最多叠一层（靠错开 source_key 让 DotSource 并存）\n'
        '\tvar w := current_weapon()\n'
        '\tif w != null and w.poison_dps > 0 and w.poison_ticks > 0:\n'
        '\t\tvar now := Time.get_ticks_msec()\n'
        '\t\tvar last := int(victim.get_meta("poison_last_ms", 0))\n'
        '\t\tif now - last >= POISON_STACK_GAP_MS:\n'
        '\t\t\tvictim.set_meta("poison_last_ms", now)\n'
        '\t\t\tvar key := StringName("poison_stack_%d" % _poison_slot)\n'
        '\t\t\t_poison_slot = (_poison_slot + 1) % POISON_STACK_SLOTS\n'
        '\t\t\tDotSource.apply_to(victim, area as Hurtbox, w.poison_dps, w.poison_ticks,\n'
        '\t\t\t\t1.0, key, global_position)\n'
        '\t# 【`D-301`】毒刃：接下来 N 次命中附带毒\n'
        '\tif _poison_charges > 0:\n'
        '\t\tDotSource.apply_to(victim, area as Hurtbox, POISON_DAMAGE, POISON_TICKS,\n'
        '\t\t\tPOISON_INTERVAL, &"weapon_poison", global_position)\n'
        '\t\t_poison_charges -= 1\n',
    ),
])

print('code ok')
