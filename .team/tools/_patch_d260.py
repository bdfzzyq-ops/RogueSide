# -*- coding: utf-8 -*-
"""D-260 精英房多样化：精英词条（狂怒 / 铁甲 / 疾风）。

写盘前每处断言 old 只出现一次；已打过则跳过（可重跑）。CRLF 原样保留。
"""
import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def p(rel):
    return os.path.join(ROOT, rel)


def rd(rel):
    s = io.open(p(rel), encoding='utf-8', newline='').read()
    return s, '\r\n' in s


def wr(rel, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p(rel), 'w', encoding='utf-8', newline='').write(s)


def sub(rel, pairs):
    s, crlf = rd(rel)
    s = s.replace('\r\n', '\n')
    for old, new in pairs:
        n = s.count(old)
        if n == 0 and s.count(new) >= 1:
            continue
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new, 1)
    wr(rel, s, crlf)
    print('patched', rel, 'crlf=%s' % crlf)


# ---- 1. EnemyBase：精英词条下标字段
sub('scripts/actors/enemy_base.gd', [(
    'var is_elite: bool = false',
    'var is_elite: bool = false\n'
    '## 【`D-260`】精英词条下标（0 狂怒 / 1 铁甲 / 2 疾风；-1 = 不是精英）。\n'
    '## 只记录「是哪一条」，具体倍率由 `game.gd::_apply_elite()` 施加（⛔ 不要把倍率搬进敌人脚本）。\n'
    'var elite_trait: int = -1',
)])

# ---- 2. game.gd：词条表 / 本间词条 / 进房掷定 / 施加
sub('scripts/level/game.gd', [
    (
        'const ELITE_DAMAGE_MULT: float = 1.3',
        'const ELITE_DAMAGE_MULT: float = 1.3\n'
        '## 【`D-260`】精英**词条**：精英房每次只带一条，让精英房不再千篇一律。\n'
        '## 0 狂怒（更快更狠）/ 1 铁甲（更肉 + 减伤）/ 2 疾风（极快出手）。\n'
        'const ELITE_TRAIT_NAMES: Array[String] = ["狂怒", "铁甲", "疾风"]',
    ),
    (
        'var _elite_spawned: bool = false',
        'var _elite_spawned: bool = false\n'
        '## 【`D-260`】本间精英的词条下标（-1 = 没掷 / 不是精英房）。\n'
        'var _elite_trait: int = -1',
    ),
    (
        '\t_elite_spawned = false',
        '\t_elite_spawned = false\n\t_elite_trait = -1',
    ),
    (
        '\tif _is_elite_room():\n'
        '\t\thud.show_message("精英房 · 本关唯一一只金色精英", 2.2)',
        '\tif _is_elite_room():\n'
        '\t\t# 【`D-260`】词条在**进房时**定好：不消耗 `rng`（用种子哈希 ⇒ 同一局固定、换种子才换），\n'
        '\t\t# 这样播报能报出词条名；⛔ 别改到 `_apply_elite()` 里掷（那时播报已经过去了）。\n'
        '\t\t_elite_trait = _elite_trait_index()\n'
        '\t\thud.show_message("精英房 · 金色精英（%s）" % ELITE_TRAIT_NAMES[_elite_trait], 2.2)',
    ),
    (
        'func _apply_elite(enemy: EnemyBase) -> void:\n'
        '\t_elite_spawned = true\n'
        '\tenemy.set_elite()',
        'func _apply_elite(enemy: EnemyBase) -> void:\n'
        '\t_elite_spawned = true\n'
        '\tenemy.set_elite()\n'
        '\tenemy.elite_trait = maxi(0, _elite_trait)\n'
        '\t_apply_elite_trait(enemy, enemy.elite_trait)',
    ),
    (
        'func _pick_spawn_position(pillars: Array[Rect2]) -> Vector2:',
        '## 【`D-260`】本间精英带哪条词条：种子哈希取模 ⇒ 同一局同一关固定、换种子才换。\n'
        '## ⛔ 不用 `rng`：精英房里 `rng` 的取数顺序会影响掩体/波次，动它等于改所有老种子。\n'
        'func _elite_trait_index() -> int:\n'
        '\tvar h := absi(hash("%d/%d/%d" % [run_seed, run_stage, room_index]))\n'
        '\treturn h % ELITE_TRAIT_NAMES.size()\n'
        '\n'
        '## 施加精英词条。基础档（血量 ×2.5 / 伤害 ×1.3）已由 `_apply_elite()` 加过，这里是**第二层**。\n'
        '## 每次改动都只动既有出口（移动速度 / 出手间隔 / 血量 / 减伤），⛔ 不新开伤害通道。\n'
        'func _apply_elite_trait(enemy: EnemyBase, trait_index: int) -> void:\n'
        '\tmatch trait_index:\n'
        '\t\t0:\n'
        '\t\t\t# 狂怒：更快更狠，出手更密。\n'
        '\t\t\tenemy.move_speed *= 1.35\n'
        '\t\t\t_scale_enemy_attack_cooldown(enemy, 0.75)\n'
        '\t\t1:\n'
        '\t\t\t# 铁甲：更肉 + 吃减伤（走既有 `Hurtbox.damage_reduction_percent` 小数池）。\n'
        '\t\t\tenemy.health.max_health = int(round(float(enemy.health.max_health) * 1.4))\n'
        '\t\t\tenemy.health.reset()\n'
        '\t\t\tif enemy.hurtbox != null:\n'
        '\t\t\t\tenemy.hurtbox.damage_reduction_percent = clampf(\n'
        '\t\t\t\t\tenemy.hurtbox.damage_reduction_percent + 0.25, 0.0, 0.8)\n'
        '\t\t2:\n'
        '\t\t\t# 疾风：移速略快、出手极快。\n'
        '\t\t\tenemy.move_speed *= 1.15\n'
        '\t\t\t_scale_enemy_attack_cooldown(enemy, 0.60)\n'
        '\n'
        '## 缩小敌人出手冷却（只对近战/远程这类有 `attack_cooldown` 的生效；法师/祭祀用自己的字段）。\n'
        'func _scale_enemy_attack_cooldown(enemy: EnemyBase, mult: float) -> void:\n'
        '\tvar cd: Variant = enemy.get("attack_cooldown")\n'
        '\tif cd != null:\n'
        '\t\tenemy.set("attack_cooldown", maxf(0.05, float(cd) * mult))\n'
        '\n'
        'func _pick_spawn_position(pillars: Array[Rect2]) -> Vector2:',
    ),
])
print('done')
