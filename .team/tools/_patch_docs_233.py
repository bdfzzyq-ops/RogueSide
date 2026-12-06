# -*- coding: utf-8 -*-
"""D-233 落档：装备属性第二批接线（6 项）。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    with io.open(os.path.join(ROOT, rel), encoding='utf-8', newline='') as f:
        s = f.read()
    return s.replace('\r\n', '\n')


def wr(rel, s):
    with io.open(os.path.join(ROOT, rel), 'w', encoding='utf-8', newline='\n') as f:
        f.write(s)


def app(rel, text):
    s = rd(rel).rstrip('\n') + '\n\n' + text.rstrip('\n') + '\n'
    wr(rel, s)
    print('appended', rel)


D233 = u"""## D-233 · 2026-10-21 · 装备属性第二批接线（`armor_flat` / `damage_mult` / `fire_rate` / `reload_speed` / `crit_damage` / `dash_cooldown`）

**为什么**：`Loadout` 的 16 个属性 id 里此前只有 4 项真接线（`max_health` / `max_speed` / `melee_damage_mult` / `crit_chance`）+ 第 5 项 `damage_reduction_percent`（task-74）。其余 12 项只出现在 `total_stats()` 里、没有任何消费端 ⇒ 装备词条"看得见吃不到"。本批接掉 6 项，剩下 6 项逐条记理由（见 `Q35`）。

**口径（继承 D-190 / D-196 的三条纪律）**
1. 装备增益一律走 `player._apply_loadout_stats()` 的**每帧覆盖**通道，⛔ 不改共享 `WeaponData` 基础值（卸装无法还原）。
2. 与局内三选一的字段分开存：`gear_rate_mult` / `gear_reload_mult` / `gear_damage_mult` 是**装备**通道，`fire_rate_mult` / `reload_speed_mult` / `run_damage_mult` 是**局内升级**通道，两者相乘、归因各自独立。
3. 默认值必须是"没穿装备 ⇒ 逐位等价改动前"：倍率 1.0、加法 0.0、固定减伤 0。

**落地表**

| # | 属性 | 消费点 | 实现 |
| --- | --- | --- | --- |
| 1 | `armor_flat` | `Hurtbox.damage_reduction`（固定点数通道） | `player.gd::_apply_loadout_stats()`：`hurtbox.damage_reduction = maxi(0, int(round(stats.armor_flat)))` |
| 2 | `damage_mult` | 全局伤害倍率（近战 + 子弹） | 新增 `WeaponHolder.gear_damage_mult`；`damage_multiplier_for()` 里 `run_damage_mult * gear_damage_mult` |
| 3 | `fire_rate` | 攻速 | 新增 `WeaponHolder.gear_rate_mult`；`_cooldown_for()` 与蓄力释放冷却都除以 `fire_rate_mult * external_rate_mult * gear_rate_mult` |
| 4 | `reload_speed` | 换弹时长 | 新增 `WeaponHolder.gear_reload_mult`；`effective_reload_time()` 除以 `reload_speed_mult * gear_reload_mult` |
| 5 | `crit_damage` | 暴击倍率（近战 Hitbox + 子弹 Bullet，加法叠加） | 新增 `WeaponHolder.extra_crit_mult`；近战 `melee_hitbox.crit_multiplier = w.crit_multiplier + extra_crit_mult`；远程给 `BulletSpawner.spawn/spawn_fan` 加尾参 `crit_mult_add`，`b.crit_multiplier = weapon.crit_multiplier + crit_mult_add` |
| 6 | `dash_cooldown` | 闪避冷却 | 新增 `DashAbility.gear_cooldown_mult`；`cooldown_ratio()` 与冷却重置共用 `dash_cooldown * gear_cooldown_mult`，**夹到 ≤60% 减免**（⛔ 不能到 0，否则无限闪避） |

**刻意不做（记 `Q35`）**：`accuracy`（需要新增"散布"字段，且自动瞄准开关的 +30% 精度走的是 `SettingsData.accuracy_multiplier()`，要先统一成"一个精度乘数"）、`luck`（要改掉落品质权重 API `LootLibrary.roll_rarity_at_stage()`）、`pickup_radius`（拾取半径在生成时写进 `ItemPickup`，逐帧改半径语义怪）、`max_mana` / `mana_regen`（工程里根本没有法力系统，`has_mana = false`）、`max_health` 之外的 `damage_reduction_percent` 已由 task-74 接完。

**测试**：`tests/groups/g10_wiring_loot.gd::_test_gear_stats_batch2()` 9 项 —— ① `armor_flat 3` ⇒ 固定减伤 3、`dash_cooldown 50` ⇒ 0.5；② 夹取（100% ⇒ 0.4，永远打不到 0）；③ 武器四条倍率（伤害 1.2 / 攻速 1.5 / 换弹 2.0 且 `effective_reload_time` 真的减半 / 暴击 +0.30）；④ 三条源码钉子（攻速三项相乘 / 换弹两项相乘 / 伤害两项相乘 / 近战与子弹的暴击倍率都做加法）；⑤ 卸装 ⇒ 六项全回默认。

**踩坑**
1. `_apply_loadout_stats()` 里所有非血量通道**必须写在 `max_health` 的提前 `return` 之前**——`return` 只在血量上限没变时触发，写后面会在"换装但血量上限不变"时静默失效（task-74 踩过同一个坑）。
2. `armor_flat` 一接线，**所有自带部位基础属性的测试都会变**：`g06` 的百分比减伤组（锻造件胸甲 +2 把 2 点伤害全吃掉）、`g10` 的哥布林套装组（头盔 +1 / 胸甲 +2、手臂 `damage_mult 4`）都红了。处置一律是**给被测件清空 `base_stats`**（`item.base_stats = {}`），让每组只验自己那条通道，⛔ 不要去放宽断言或改生产数值。
3. 补丁脚本不幂等：`sub1()` 断言 `count == 1`，重跑时已应用过的段会以 `AssertionError(rel, 0, ...)` 失败（报 **0** 不是 >1）——重跑前先 `grep` 新符号，确认后用 `if False:` 关掉已应用段。

**验收**：`g06_anim_terrain` 401/0、`g10_wiring_loot` 593/0；权威全量 `lead102`（`-FixedFps 60`）= **2528 / 0 / PASS / EXIT=0**。生成额度未动（余额 326，暂停线 300）。"""

STATE85 = u"""## §85 · 2026-10-21 · 装备属性第二批接线（D-233）

| # | 事实 | 锚 |
| --- | --- | --- |
| 1 | 16 属性已接线 11 项：原 4 项（`max_health` / `max_speed` / `melee_damage_mult` / `crit_chance`）+ `damage_reduction_percent`（task-74）+ 本批 6 项（`armor_flat` / `damage_mult` / `fire_rate` / `reload_speed` / `crit_damage` / `dash_cooldown`） | `Loadout.WIRED_STATS`、`player.gd::_apply_loadout_stats()` |
| 2 | 装备通道与局内升级通道**分字段**：`gear_damage_mult` / `gear_rate_mult` / `gear_reload_mult` / `extra_crit_mult`（装备） × `fire_rate_mult` / `reload_speed_mult` / `run_damage_mult`（局内三选一）；两者相乘 | `weapon_holder.gd` |
| 3 | 固定减伤 = `armor_flat` 取整（`maxi(0, int(round(...)))`），写入 `Hurtbox.damage_reduction`；与百分比通道（`damage_reduction_percent` + 小数池）**各自独立、同一条结算式** | `player.gd`、`hurtbox.gd`、`damage_kind.gd` |
| 4 | 暴击倍率 = 武器基础 ×…（实为加法）：近战 `w.crit_multiplier + extra_crit_mult`，远程 `weapon.crit_multiplier + crit_mult_add`；百分比属性按 `Design/02` E58 是**加法** | `player.gd`、`bullet_spawner.gd` |
| 5 | 闪避冷却减免夹到 ≤60%（`gear_cooldown_mult` 下限 0.4），⛔ 不允许 0 | `dash_ability.gd` |
| 6 | 未接线 5 项及理由记 `Q35`：`accuracy`（要统一精度乘数）、`luck`（要改品质权重 API）、`pickup_radius`（生成时定半径）、`max_mana` / `mana_regen`（无系统） | `.team/NIGHT_QUESTIONS.md` |
| 7 | 测试：`g10_wiring_loot::_test_gear_stats_batch2()` 9 项；`g06` 401/0、`g10` 593/0；权威全量 `lead102`（`-FixedFps 60`）= 2528 / 0 / PASS / EXIT=0 | `_lead102_full.log` |"""

IFACE30 = u"""## §30 · 2026-10-21 · 装备属性消费端契约（D-233）

| 项 | 契约 |
| --- | --- |
| `WeaponHolder.gear_damage_mult` | 装备 `damage_mult` 的倍率（`1 + %/100`）；⛔ 与 `run_damage_mult`（局内三选一）混存会丢归因，两者相乘 |
| `WeaponHolder.gear_rate_mult` | 装备 `fire_rate`；消费点是 `_cooldown_for()` 与蓄力释放冷却（三处都乘上） |
| `WeaponHolder.gear_reload_mult` | 装备 `reload_speed`；消费点 `effective_reload_time()`（`reload_progress()` / `_start_reload()` / `_advance_reload()` 都读它） |
| `WeaponHolder.extra_crit_mult` | 装备 `crit_damage` 的**加法**增量（`0.30` = +30%）；近战直接加到 `Hitbox.crit_multiplier`，远程经 `BulletSpawner.spawn(..., crit_mult_add)` |
| `Hurtbox.damage_reduction` | 固定点数减伤，唯一写者仍是 `player.gd::_apply_loadout_stats()`；与 `damage_reduction_percent` 同一结算式（`DamageKind.apply_reduction()`） |
| `DashAbility.gear_cooldown_mult` | 闪避冷却倍率，写者 `player.gd`；⛔ 必须 `clampf(…, 0.4, 1.0)`，0 等于无限闪避 |
| 每帧覆盖 | 以上字段**全部由 `_apply_loadout_stats()` 每帧重写**，⛔ 不要在别处累加；重置（`reset_run_bonuses()`）后下一帧会自愈 |
| 测试纪律 | 只验某一条通道时，被测件要清 `base_stats`（`item.base_stats = {}`）——否则 `armor_flat` / `damage_mult` 会串台（D-233 踩坑 ②） |"""

Q35 = u"""| Q35 | **装备属性还没接的 5 项**（`D-233` 第二批只接了 6 项）：① `accuracy`（要先定"散布"字段，并把自动瞄准那 +30% 精度与装备精度统一成一个乘数）② `luck`（掉落品质权重 `LootLibrary.roll_rarity_at_stage()` 要加"幸运"参数，涉及 D-53/D-56 那四张权重表）③ `pickup_radius`（拾取半径在 `ItemPickup` 生成时定，逐帧改语义别扭）④ `max_mana` / `mana_regen`（工程里**没有法力系统**，两角色 `has_mana = false`）。要说先做哪个，我照做。 |"""


def main():
    app('.team/DECISIONS.md', D233)
    app('.team/STATE.md', STATE85)
    app('.team/INTERFACE.md', IFACE30)
    # Q35：插到「## 三、」锚点之前
    s = rd('.team/NIGHT_QUESTIONS.md')
    anchor = '## 三、'
    assert s.count(anchor) == 1, s.count(anchor)
    assert 'Q35' not in s, 'Q35 already present'
    s = s.replace(anchor, Q35 + '\n' + anchor)
    wr('.team/NIGHT_QUESTIONS.md', s)
    print('patched .team/NIGHT_QUESTIONS.md')
    print('docs written')


main()
