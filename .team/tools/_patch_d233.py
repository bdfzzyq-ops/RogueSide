# -*- coding: utf-8 -*-
"""D-233 装备属性第二批接线：fire_rate / reload_speed / damage_mult / crit_damage / armor_flat / dash_cooldown。

原则（与 D-196 / D-190 一致）：
- 装备属性走**每帧覆盖**的增量通道（`player._apply_loadout_stats()`），⛔ 不改共享 `WeaponData` 基础值；
- 与局内三选一的 `fire_rate_mult` / `reload_speed_mult` 分开存（归因不混）；
- 倍率都是"相乘"关系，缺省 1.0 / 0.0 ⇒ 没穿装备时逐位等于改动前。
"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, s.replace('\r\n', '\n'), crlf


def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub1(rel, pairs):
    p, s, crlf = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    wr(p, s, crlf)
    print('patched', rel, 'crlf=%s' % crlf)


# ---------------------------------------------------------------- 1. BulletSpawner（已应用，跳过）
if False: sub1('scripts/combat/bullet_spawner.gd', [
    (
        "\tdamage_multiplier_fn: Callable = Callable(),\n\tcrit_add: float = 0.0\n) -> Bullet:",
        "\tdamage_multiplier_fn: Callable = Callable(),\n\tcrit_add: float = 0.0,\n"
        "\tcrit_mult_add: float = 0.0\n) -> Bullet:",
    ),
    (
        "\t# 【`D-206`】额外暴击率逐发叠加（来源 = 局外等级 / 局内升级；⛔ 不改 `WeaponData` 本身）\n"
        "\tb.crit_chance = weapon.crit_chance + crit_add\n"
        "\tb.crit_multiplier = weapon.crit_multiplier",
        "\t# 【`D-206`】额外暴击率逐发叠加（来源 = 局外等级 / 局内升级；⛔ 不改 `WeaponData` 本身）\n"
        "\tb.crit_chance = weapon.crit_chance + crit_add\n"
        "\t# 【`D-233`】暴击**倍率**同样逐发叠加（来源 = 装备 `crit_damage`；`+50%` ⇒ `+0.5`）\n"
        "\tb.crit_multiplier = weapon.crit_multiplier + crit_mult_add",
    ),
    (
        "\tdamage_multiplier_fn: Callable = Callable(),\n\tcrit_add: float = 0.0\n) -> void:",
        "\tdamage_multiplier_fn: Callable = Callable(),\n\tcrit_add: float = 0.0,\n"
        "\tcrit_mult_add: float = 0.0\n) -> void:",
    ),
    (
        "\t\tspawn(container, scene, weapon, origin, direction, is_enemy, damage_mult, base_damage_override,\n"
        "\t\t\tfrom_family, damage_multiplier_fn, crit_add)",
        "\t\tspawn(container, scene, weapon, origin, direction, is_enemy, damage_mult, base_damage_override,\n"
        "\t\t\tfrom_family, damage_multiplier_fn, crit_add, crit_mult_add)",
    ),
    (
        "\t\tspawn(container, scene, weapon, origin, direction.rotated(offset), is_enemy, damage_mult,\n"
        "\t\t\tbase_damage_override, from_family, damage_multiplier_fn, crit_add)",
        "\t\tspawn(container, scene, weapon, origin, direction.rotated(offset), is_enemy, damage_mult,\n"
        "\t\t\tbase_damage_override, from_family, damage_multiplier_fn, crit_add, crit_mult_add)",
    ),
])

# ---------------------------------------------------------------- 2. WeaponHolder（已应用，跳过）
if False: sub1('scripts/components/weapon_holder.gd', [
    (
        "var extra_crit_chance: float = 0.0",
        "var extra_crit_chance: float = 0.0\n"
        "\n"
        "## 【`D-233`】**装备**侧的三个倍率 + 暴击倍率增量（每帧由 `player._apply_loadout_stats()` 覆盖）。\n"
        "## ⚠ 与上面的 `fire_rate_mult`（局内三选一）/ `reload_speed_mult`（局内三选一）**分开存**：\n"
        "##   两条来源不同（装备 vs 局内升级），合到一个字段后就没法分别断言、也没法分别归零。\n"
        "## ⚠ 缺省 1.0 / 0.0 ⇒ 没穿装备时与改动前逐位相同。\n"
        "var gear_damage_mult: float = 1.0\n"
        "var gear_rate_mult: float = 1.0\n"
        "var gear_reload_mult: float = 1.0\n"
        "var extra_crit_mult: float = 0.0",
    ),
    (
        "\treturn w.fire_interval / maxf(fire_rate_mult * external_rate_mult, 0.01)",
        "\treturn w.fire_interval / maxf(fire_rate_mult * external_rate_mult * gear_rate_mult, 0.01)",
    ),
    (
        "\treturn w.reload_time / maxf(reload_speed_mult, 0.01)",
        "\treturn w.reload_time / maxf(reload_speed_mult * gear_reload_mult, 0.01)",
    ),
    (
        "\t_cooldown = maxf(w.fire_interval - maxf(w.charge_time, 0.0), 0.0) / maxf(fire_rate_mult * external_rate_mult, 0.01)",
        "\t_cooldown = maxf(w.fire_interval - maxf(w.charge_time, 0.0), 0.0) \\\n"
        "\t\t/ maxf(fire_rate_mult * external_rate_mult * gear_rate_mult, 0.01)",
    ),
    (
        "\tvar mult := run_damage_mult\n",
        "\tvar mult := run_damage_mult * gear_damage_mult\n",
    ),
    (
        "\t\tBulletSpawner.spawn_fan(container, bullet_scene, w, muzzle, aim_dir, w.bullets_per_shot, spread, false,\n"
        "\t\t\tranged_damage_mult, base_damage_override, &\"\", damage_multiplier_for, extra_crit_chance)",
        "\t\tBulletSpawner.spawn_fan(container, bullet_scene, w, muzzle, aim_dir, w.bullets_per_shot, spread, false,\n"
        "\t\t\tranged_damage_mult, base_damage_override, &\"\", damage_multiplier_for, extra_crit_chance,\n"
        "\t\t\textra_crit_mult)",
    ),
    (
        "\t\tBulletSpawner.spawn(container, bullet_scene, w, muzzle, aim_dir.rotated(offset), false,\n"
        "\t\t\tranged_damage_mult, base_damage_override, &\"\", damage_multiplier_for, extra_crit_chance)",
        "\t\tBulletSpawner.spawn(container, bullet_scene, w, muzzle, aim_dir.rotated(offset), false,\n"
        "\t\t\tranged_damage_mult, base_damage_override, &\"\", damage_multiplier_for, extra_crit_chance,\n"
        "\t\t\textra_crit_mult)",
    ),
])

# ---------------------------------------------------------------- 3. PlayerController
sub1('scripts/actors/player.gd', [
    (
        "\tmelee_hitbox.crit_multiplier = w.crit_multiplier",
        "\t# 【`D-233`】装备 `crit_damage`（+%）叠加到暴击倍率上；与武器基础倍率**相加**后再乘\n"
        "\t#（`Design/02`：百分比属性之间加法叠加，见 E58）。\n"
        "\tmelee_hitbox.crit_multiplier = w.crit_multiplier + (weapons.extra_crit_mult if weapons != null else 0.0)",
    ),
    (
        "\tif weapons != null:\n"
        "\t\tweapons.ranged_damage_mult = 1.0 + float(stats.get(\"ranged_damage_mult\", 0.0)) / 100.0\n",
        "\tif weapons != null:\n"
        "\t\tweapons.ranged_damage_mult = 1.0 + float(stats.get(\"ranged_damage_mult\", 0.0)) / 100.0\n"
        "\n"
        "\t# ---- 【`D-233`】装备属性第二批接线（6 项，每帧覆盖；⛔ 全部写在下面 max_health 提前 return 之前）----\n"
        "\t# `armor_flat` = 固定减伤点数（int，减伤链里的 `flat` 那一项）\n"
        "\tif hurtbox != null:\n"
        "\t\thurtbox.damage_reduction = maxi(0, int(round(float(stats.get(\"armor_flat\", 0.0)))))\n"
        "\tif weapons != null:\n"
        "\t\t# 伤害 / 射速 / 换弹：三条**装备**倍率（与局内三选一分开存，见 `weapon_holder.gd` 注释）\n"
        "\t\tweapons.gear_damage_mult = 1.0 + float(stats.get(\"damage_mult\", 0.0)) / 100.0\n"
        "\t\tweapons.gear_rate_mult = 1.0 + float(stats.get(\"fire_rate\", 0.0)) / 100.0\n"
        "\t\tweapons.gear_reload_mult = 1.0 + float(stats.get(\"reload_speed\", 0.0)) / 100.0\n"
        "\t\t# 暴击倍率增量：`crit_damage` 是百分数（+50% ⇒ +0.5），近战/远程共用这一个值\n"
        "\t\tweapons.extra_crit_mult = float(stats.get(\"crit_damage\", 0.0)) / 100.0\n"
        "\tif dash != null:\n"
        "\t\t# 冲刺冷却缩短（%）：夹到 0~60%，⛔ 不能减到 0（否则可以无限冲）\n"
        "\t\tdash.gear_cooldown_mult = 1.0 - clampf(float(stats.get(\"dash_cooldown\", 0.0)) / 100.0, 0.0, 0.6)\n",
    ),
])

# ---------------------------------------------------------------- 4. DashAbility
sub1('scripts/components/dash_ability.gd', [
    (
        "var _health: Health = null\nvar _character: CharacterData = null",
        "var _health: Health = null\nvar _character: CharacterData = null\n"
        "## 【`D-233`】装备 `dash_cooldown` 的冷却倍率（`player._apply_loadout_stats()` 每帧覆盖）。\n"
        "## 1.0 = 没有装备加成；`<1` = 更短。⚠ 倍率乘在 `CharacterData.dash_cooldown` 上，⛔ 不改资源本体。\n"
        "var gear_cooldown_mult: float = 1.0",
    ),
    (
        "\treturn clampf(_cooldown / _character.dash_cooldown, 0.0, 1.0)",
        "\treturn clampf(_cooldown / maxf(_character.dash_cooldown * gear_cooldown_mult, 0.01), 0.0, 1.0)",
    ),
    (
        "\t_cooldown = _character.dash_cooldown",
        "\t_cooldown = _character.dash_cooldown * gear_cooldown_mult",
    ),
])

print('D-233 code wired')
