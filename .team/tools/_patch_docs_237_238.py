#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""D-237 / D-238 落档：DECISIONS + STATE + INTERFACE + NIGHT_QUESTIONS。"""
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


def app(rel, text):
    p, s, crlf = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    wr(p, s, crlf)
    print('appended', rel)


D237 = """## D-237 · 2026-10-23 · 武士重做：会心一击（冲刺斩）+ 久经磨练（按类型减伤）

**用户口径（2026-10-23 原话要点）**：初始血量 10；特质「无法使用远程 / 法术武器，但近战伤害 +60%、移速 +20%」；
主动「会心一击」= 朝鼠标冲刺（不超过当前翻滚距离），期间吃减伤，**第一个**接触到的敌人吃手持武器 100% 伤害、
后续只吃 50%，每次受**非 DOT** 伤害返还一半 CD；升级后 CD 15s→12.5s、期间**无敌**、伤害 150% / 100%、
受非 DOT 伤害返**全部** CD、**击杀**返还「当前剩余 CD 的 25%」；被动「久经磨练」受远程 −5% / 受近战 −10%，
升级后 −10% / −15%，且**受伤后 3s 内造成伤害 +75%**。

**落地表**

| # | 落点 | 做法 |
|---|---|---|
| 1 | `scripts/data/character_data.gd::_samurai()` | `move_speed_multiplier 1.06 → 1.20`（近战 ×1.6 保持）；`active_skill = "strike"`；新字段 `resist_melee_pct 0.10` / `resist_ranged_pct 0.05` / `rage_damage 0.75` |
| 2 | `scripts/components/dash_ability.gd` | 新「斩击模式」：`try_strike(dir, cd, invuln, reduction)` / `is_striking()` / `strike_cooldown_left()` / `refund_strike_cooldown(amount)`；斩击期间倍率**恒定**（一档 0.2 = −80% 伤害，二档 0.0 = 无敌），不走普通冲刺「前 60% 免疫 → 之后 `dash_damage_multiplier`」的时间轴（`g02` 钉着老口径） |
| 3 | `scripts/actors/player.gd::_strike_hit_scan()` | 每物理帧扫 `STRIKE_HIT_RADIUS = 34` 内的敌人；**同一敌人只结算一次**（`_strike_hit` 数组，⛔ 逐帧重复结算会打出 3 倍伤害）；首个 ×1.0（二档 ×1.5）、后续 ×0.5（二档 ×1.0），基数 `melee_damage_of(当前武器)` |
| 4 | 同上 `_on_damaged()` | `hurtbox.last_damage_kind != DOT` ⇒ 返 CD：一档 `剩余 × 0.5`、二档 `剩余 × 1.0`；二档另 `_rage_left = RAGE_TIME = 3.0` |
| 5 | 同上 `_apply_loadout_stats()` | `hurtbox.damage_kind_resist = {MELEE: 10%, PROJECTILE_INTERCEPTABLE: 5%, LASER: 5%}`（二档 15/10/10）；`weapons.rage_damage_mult = 1.0 + rage_damage if _rage_left > 0 else 1.0` |
| 6 | `scripts/combat/hurtbox.gd` | 新 `damage_kind_resist: Dictionary`（kind → 比例），与 `family_damage_resist` **一起**并进 `extra_percent`，同一条 `DamageKind.apply_reduction()`，⛔ 不许各乘一遍 |
| 7 | `scripts/components/weapon_holder.gd` | 新 `rage_damage_mult: float = 1.0`，单独字段（⛔ 不并进 `run_damage_mult`），只乘在 `damage_multiplier_for()` |
| 8 | `scripts/ui/hud.gd` | 主动环按 `active_skill_ratio()` 的 strike 分支显示 CD 进度 |
| 9 | 测试 | 新组 `tests/groups/g26_samurai.gd` 24 项：数据层 / 施放与减伤 / 100%–50% 伤害 / 减伤链与返 CD / 二档无敌·全返·击杀返 25%·增伤 |

**自定口径（Q39）**：①「接触」按圆形半径 34（玩家体 34 + 敌人半径的一半）判，不另开判定框；②「击杀返剩余 25%」在伤害结算后立即判 `current_health <= 0`；③`EXPLOSION` 未归入近战/远程抗性（工程里玩家只受近战/弹幕/激光）；④「受伤后 3s 增伤」从最近一次**非 DOT** 受伤重新计时，不叠加。

**刻意不做**：斩击专属特效/音效（复用 `dash`）；斩击换成独立按键（`Design/02-017`：一个主动技能位，冲刺键即技能键）；远程/法术武器仍按 `allowed_weapon_types` 硬禁。

**踩坑**：①GDScript **没有**反斜杠续行（`\\` + 换行 ⇒ `Parse Error: Expected new line after "\\"`），多行条件必须用括号；②`EnemyBase` 没有 `is_alive()`，判死要用 `health != null and health.current_health <= 0.0`；③斩击扫描必须自己记「已结算」集合，否则同一敌人在多帧里被反复扣血（实测 10 点打出 35 点）；④`_finish()` 里必须 `strike_mode = false`，否则 `is_striking()` 永真、CD 读不到也放不出下一次；⑤`dash_ability.gd` 必须保留 `cooldown_ratio()` 别名（`hud.gd:319` 调它，删了就是每帧 error 风暴）。
"""

D238 = """## D-238 · 2026-10-23 · 平衡口径三条：法师闪电 CD/法力、游侠二档移速、CD 一律从技能结束算

**用户口径（2026-10-23 原话要点）**：法师主动技能 CD 升级前 8s / 升级后 6s，每次消耗 25 点法力；游侠二档（升级后）手持远程武器时**不再**有 −5% 移速；**所有 CD 都从技能结束后才开始计时**。

| # | 落点 | 做法 |
|---|---|---|
| 1 | `scripts/actors/player.gd` | `LIGHTNING_CD` 拆成 `LIGHTNING_CD_BASE = 8.0` / `LIGHTNING_CD_UPGRADED = 6.0` + `lightning_cd_total()`（按 `skill_tier_now()` 取档）；新 `LIGHTNING_MANA_COST = 25.0`，法力不足 ⇒ 不施放、不进 CD（与「没目标不施放」同一口径）；施放成功扣蓝并重置 `mana_regen_left = character.mana_regen_delay` |
| 2 | 同上 `focus_values_for()` | 远程档 `move: 1.0 if tier2 else 0.95` ⇒ 二档取消 −5% 移速惩罚 |
| 3 | `scripts/components/dash_ability.gd` | 斩击 CD 改为**结束时**才计时：施放时 `_cooldown = 0`，期间受击返还累积进 `_strike_refund`，`_finish()` 里 `_cooldown = clampf(strike_cd - _strike_refund, 0, strike_cd)`；`strike_cooldown_left()` 在斩击中返回 0（HUD 环显示「技能进行中」） |
| 4 | 测试 | `g24_mage` 30 项（CD 8s / 6s、扣 25 蓝、击杀回蓝）；`g25_ranger` 34 项（新增「二档远程移速 ×1.00」）；`g26_samurai` 24 项（CD 从结束算 ⇒ 受击返还按结束时结算） |

**法师闪电保持「瞬发」**：施放到生效之间没有时间轴 ⇒ 「从结束算」与「从施放算」等价，不额外造计时器。

**踩坑**：①`g06` 的百分比减伤池用例原本拿武士当「通用角色」，武士现在自带按类型减伤 ⇒ 会叠进池子（15% + 10% 把 20 点算成减 5 而不是 3）；处置：该用例显式用一份 `resist_melee_pct = 0` 的武士，⛔ 不放宽断言；②断言 CD 时不能拿 `is_equal_approx(8.0)`：施放到断言之间已经过了几帧 ⇒ 改用「> 7.5 且 ≤ 8.0」的窗口。
"""

STATE89 = """## §89 · 2026-10-23 · 武士重做（D-237）

| # | 事实 | 锚 |
|---|---|---|
| 1 | 武士：血 10、移速 ×1.20、近战 ×1.6、`active_skill = "strike"`、禁远程/法术 | `scripts/data/character_data.gd::_samurai()` |
| 2 | 主动「会心一击」= 冲刺斩：一档 CD 15s / 减伤 80% / 伤害 100%·50%；二档 CD 12.5s / 无敌 / 150%·100% | `scripts/components/dash_ability.gd`、`player.gd::_use_strike()` |
| 3 | 同一敌人每刀只结算一次（`_strike_hit` 去重）；半径 `STRIKE_HIT_RADIUS = 34` | `scripts/actors/player.gd::_strike_hit_scan()` |
| 4 | 受**非 DOT** 伤害返 CD：一档 50% 剩余 / 二档全部；二档击杀另返剩余 25%；二档受伤触发 3s +75% 增伤 | `player.gd::_on_damaged()`、`weapon_holder.gd::rage_damage_mult` |
| 5 | 被动「久经磨练」按伤害类型减伤：一档 近战 −10% / 远程 −5%，二档 −15% / −10% | `hurtbox.damage_kind_resist`（唯一写者 `_apply_loadout_stats()`） |
| 6 | 测试 `g26_samurai` 24 项 0 失败；权威全量 **`lead107`（`-FixedFps 60`）= 2621 / 0 / PASS / EXIT=0** | `_lead107_full.log` |
"""

STATE90 = """## §90 · 2026-10-23 · 平衡三条（D-238）

| # | 事实 | 锚 |
|---|---|---|
| 1 | 法师闪电：CD 8s（二档 6s，`lightning_cd_total()`）、每次 25 法力，法力不足不施放也不进 CD | `player.gd::use_active_skill()` |
| 2 | 游侠二档持远程武器不再 −5% 移速（`focus_values_for(true, true).move == 1.0`） | `player.gd::focus_values_for()` |
| 3 | 武士斩击 CD 从技能**结束**才开始计时，受击返还先累积（`_strike_refund`）再在 `_finish()` 结算 | `dash_ability.gd` |
| 4 | 法师闪电是瞬发 ⇒ 「从结束算」与「从施放算」等价，无额外计时器 | 同上 |
| 5 | 测试：`g24_mage` 30/0、`g25_ranger` 34/0、`g26_samurai` 24/0；权威全量 `lead107`（`-FixedFps 60`）= 2621 / 0 | `_lead107_full.log` |
"""

IFACE34 = """## §34 · 2026-10-23 · 武士契约（D-237 / D-238）

| 项 | 契约 |
|---|---|
| `CharacterData.resist_melee_pct` / `resist_ranged_pct` | 0.10 / 0.05 = 一档；二档由 `skill_tier_now() >= 2` 翻成 0.15 / 0.10（**写在 `_apply_loadout_stats()`**，⛔ 不要在测试或 UI 里改） |
| `CharacterData.rage_damage` | 0.75 = 受伤后 3s 增伤幅度；由 `WeaponHolder.rage_damage_mult` 表达，⛔ 不并进 `run_damage_mult` |
| `Hurtbox.damage_kind_resist` | `DamageKind.Kind -> 比例`；唯一写者 `PlayerController._apply_loadout_stats()`（每帧覆盖，换角色自动清空）；与 `family_damage_resist` 一起并入同一条 `apply_reduction()` |
| `DashAbility.try_strike(direction, cd_seconds, invuln, reduction)` | 斩击模式入口；斩击期间倍率恒定（invuln ⇒ 0.0，否则 `reduction`），⛔ 不要复用到普通 `try_start()` 的时间轴（`g02` 钉着老口径） |
| `DashAbility.refund_strike_cooldown(amount)` | 斩击中累积到 `_strike_refund`，`_finish()` 一次性结算；斩击外直接扣 `_cooldown` |
| `DashAbility.strike_cooldown_left()` | 斩击中返回 0（CD 尚未开始），结束后返回真实剩余 |
| `PlayerController.strike_active()` / `strike_cd_left()` / `strike_cd_total()` | 只读访问器（HUD / 测试用） |
| `DashAbility.cooldown_ratio()` | `hud.gd:319` 调这个名字 ⇒ 必须保留（别名到 `get_cooldown_ratio()`） |
| 主动技能与冲刺 | 冲刺键 = 主动技能键（`Design/02-017`：一个主动槽）；`active_skill in ["lightning", "strike"]` 时冲刺键转发给 `use_active_skill()` |
"""

IFACE35 = """## §35 · 2026-10-23 · 主动技能 CD / 法力契约（D-238）

| 项 | 契约 |
|---|---|
| `PlayerController.LIGHTNING_CD_BASE` / `LIGHTNING_CD_UPGRADED` | 8.0 / 6.0；⛔ 不要再写单个 `LIGHTNING_CD`（已拆档，UI 用 `lightning_cd_total()` 或 `_BASE`） |
| `PlayerController.LIGHTNING_MANA_COST` | 25.0；法力不足 ⇒ `use_active_skill()` 返回 false、不进 CD、不结算 |
| 技能 CD 起点 | 统一口径：从技能**结束**开始计时。武士斩击用 `_strike_refund` + `_finish()` 结算；法师闪电瞬发，等价于从施放算 |
| 断言纪律 | CD 断言要用窗口（如 `> 7.5 and <= 8.0`），⛔ 不用 `is_equal_approx(8.0)`（施放到断言之间已过几帧） |
"""

Q39 = """| Q39 | **武士四条自定口径**（`D-237`）：①「接触敌人」按半径 34 的圆判（不是判定框）②「击杀返剩余 25%」在伤害结算后立刻判 `current_health <= 0` ③`EXPLOSION` 不归入近战/远程抗性 ④「受伤后 3s 增伤」从最近一次非 DOT 受伤重新计时、不叠加。另外 `D-238` 把法师闪电的 CD 改 8s/6s + 25 法力（原 3s / 0 法力）。觉得哪条不对说一声，各是一个常量。 |
"""

app('.team/DECISIONS.md', D237)
app('.team/DECISIONS.md', D238)
app('.team/STATE.md', STATE89)
app('.team/STATE.md', STATE90)
app('.team/INTERFACE.md', IFACE34)
app('.team/INTERFACE.md', IFACE35)

p, s, crlf = rd('.team/NIGHT_QUESTIONS.md')
assert s.count('## 三、') == 1 and 'Q39' not in s
s = s.replace('## 三、', Q39 + '\n## 三、')
wr(p, s, crlf)
print('patched NIGHT_QUESTIONS')
print('docs written')
