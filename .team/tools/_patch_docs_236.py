# -*- coding: utf-8 -*-
"""写 D-236（游侠）三件套：DECISIONS / STATE §88 / INTERFACE §33 / Q38。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    p = os.path.join(ROOT, rel.replace('/', os.sep))
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, s.replace('\r\n', '\n'), crlf


def app(rel, text):
    p, s, crlf = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
    print('appended', rel)


D236 = """
## D-236 · 2026-10-23 · 游侠三件套（特质 / 主动「聚精会神」 / 被动「经验老道」）

用户原话（2026-10-23）：初始血量 6；特质 = 受伤后无敌时间翻倍；主动「聚精会神」CD 10s（升级后 8s），
持续 15s —— 手持远程武器：精准 +20% / 移速 −5% / 射速 +10% / 换弹 +10%，受击时持续时间 −3s，
**CD 从技能结束后开始算**；手持近战武器：暴击 +25%（升级后 +30%）/ 移速 +5% / 攻击速度 −5%（升级后没有这条）/ 近战伤害 +10%（升级后 +15%）；
被动「经验老道」：局内经验 +5%；升级后额外 = 用恢复品时移动不减速 + 暴击后移速 +5%。

| # | 落点 | 做法 |
|---|---|---|
| 1 | `scripts/data/character_data.gd` | 新 `invincible_multiplier`（游侠 2.0）/ `exp_bonus`（0.05）/ 游侠 `active_skill = "focus"`；`trait_lines()` 多两行 |
| 2 | `scripts/actors/player.gd` | `set_character()` 与 `reset_run_bonuses()` 都写 `health.invincible_time = hit_invincible_time * invincible_multiplier`（⛔ 只改一处会在开新局时丢特质） |
| 3 | `scripts/actors/player.gd` | `skill_tier_now()`（局外满级 = 2）；`mana_passive_tier_now()` 改为委托它 —— 法师/游侠共用同一档位口径 |
| 4 | `scripts/actors/player.gd` | `focus_values_for(ranged, tier2)` **静态**函数：所有数值只在这里出一次，UI/测试都读它（大厅没有 player 节点也能读） |
| 5 | `scripts/actors/player.gd` | `_use_focus()`：按**施放时手里那把武器**分档（近战 `type_tag == "melee"` ⇒ 近战档；空手也算近战档）；远程档精准 +20% 落到 `auto_aim.strength`（工程无散布系统，见 `Q35`） |
| 6 | `scripts/actors/player.gd` | `_end_focus()`：清状态并把 `_focus_cd = focus_cd_total()` ⇒ 远程档「CD 从结束算」靠这条，不管技能是被 15s 到时还是被打断 |
| 7 | `scripts/actors/player.gd` | `_on_damaged()`：`_focus_left × focus_ranged` 时减 `FOCUS_HURT_CUT = 3.0`，减到 0 立刻 `_end_focus()`（只有远程档有这条） |
| 8 | `scripts/components/weapon_holder.gd` | `focus_fire_mult` / `focus_reload_mult` / `focus_melee_rate_mult` 三个通道，与 `trait_*`（法师）/ `gear_*`（装备）/ `mana_*`（法师被动）**分开存、相乘**；由 `_apply_loadout_stats()` 每帧重写 ⇒ 技能结束下一帧自然回 1.0 |
| 9 | `scripts/combat/{hitbox,bullet,bullet_spawner}.gd` + `weapon_holder.gd` | 暴击落地回调 `crit_notify: Callable`：近战 `Hitbox`、子弹 `Bullet` 各自只在 `is_crit` 为真时 `call()`；`BulletSpawner.spawn/spawn_fan` 尾参透传 |
| 10 | `scripts/actors/player.gd` | `on_crit_landed()`：被动二档才给 `_crit_speed_left = 3.0`（暴击后移速 +5%，`effective_max_speed()` 里乘） |
| 11 | `scripts/actors/player.gd` | `heal_rate_scale()`：被动二档直接 `return 1.0`（用恢复品时移动不减速） |
| 12 | `scripts/level/game.gd` | `_gain_run_exp()` 在进 `RunUpgrades.add_exp()` **之前**乘 `player.exp_bonus_mult()`（⛔ 不改 `add_exp()`：等级曲线是全局的） |
| 13 | `scripts/ui/lobby.gd` | `_skill_text()` 加 `focus` 分支，数值全读 `PlayerController.focus_values_for(...)` 与常量，⛔ 不写第二份数字 |

**自定口径（用户没给，记 `Q38`）**：①「精准 +20%」在本工程没有散布系统 ⇒ 折成 `auto_aim.strength + 0.20`（上限 1.0，技能结束时还原备份值）；
②「暴击后移速 +5%」没给持续时间 ⇒ 按 3 秒（`CRIT_SPEED_TIME`）、每次暴击刷新；③「近战档攻击速度 −5%」用独立字段 `focus_melee_rate_mult = 1.05`，
⛔ 没有复用 `trait_melee_rate_mult`（那是法师特质的 −75%，混用会归因不清）；④空手/法术武器都归近战档（非 `melee` 的枪械才算远程档）。

**刻意不做**：不给聚精会神加视觉光效/音效（只有 `Sfx.play(&"ui_click")`）；不做技能图标独立帧；法师/武士的主动技能槽不跟着改（各自已有 `lightning` / `dash`）。

**踩坑**：①`weapons.focus_*` 若只在施放/结束时写一次，技能结束那一刻不会自动归 1.0 —— 必须挪进每帧跑的 `_apply_loadout_stats()`，
且要写在 `max_health` 提前 `return` **之前**（task-74 老坑）；②`crit_notify` 必须同时挂在 `weapons`（远程）与 `melee_hitbox`（近战）两处，
`weapon_holder` 只管远程，漏一处就是「近战暴击不触发被动」；③GDScript 里 `assert` 不带括号会 parse error。

**验收**：新组 `g25_ranger` 33 项 0 失败（数据层 / 特质无敌 ×2 / 经验 +5% / 远程档 / 近战档 / 二档）；
`g24_mage` 27/0 未回归；权威全量 `lead106`（`-FixedFps 60`）= **2593 / 0 / PASS / EXIT=0**。
"""

STATE88 = """
## §88 · 2026-10-23 · 游侠三件套（D-236）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 游侠：血量 6 / 特质「受伤后无敌 ×2」/ 主动「聚精会神」/ 被动「经验老道 +5%」 | `scripts/data/character_data.gd::_ranger()` |
| 2 | 无敌倍率必须在 `set_character()` 与 `reset_run_bonuses()` **两处**都乘，否则开新局丢特质 | `scripts/actors/player.gd` |
| 3 | 技能档位统一口径 = 局外满级（`skill_tier_now()`），法师法力被动与游侠三件套共用 | `scripts/actors/player.gd::skill_tier_now()` |
| 4 | 聚精会神按**施放时手持武器**分档：枪械 ⇒ 精准/射速/换弹/移速 −5%；近战（含空手、法杖）⇒ 暴击/移速/近战伤害（一档还带攻速 −5%） | `focus_values_for()` |
| 5 | 远程档：受击 −3s、CD 从结束算；近战档：没有这两条 | `_on_damaged()` / `_end_focus()` |
| 6 | 被动二档：恢复品移动不减速（`heal_rate_scale() == 1.0`）+ 暴击后移速 +5%（3 秒，`crit_notify` 回调） | `on_crit_landed()` |
| 7 | 局内经验加成在 `_gain_run_exp()` 入口乘，⛔ 不动全局等级曲线 | `scripts/level/game.gd` |
| 8 | 测试：`g25_ranger` 33/0、`g24_mage` 27/0；权威全量 `lead106`（`-FixedFps 60`）= 2593 / 0 / PASS / EXIT=0 | `_lead106_full.log` |
"""

IFACE33 = """
## §33 · 2026-10-23 · 游侠契约（D-236）

| 项 | 契约 |
|---|---|
| `CharacterData.invincible_multiplier` | `float`，1.0 = 不变；玩家写 `health.invincible_time` 时乘上它，⛔ 不要在 `player.gd` 里硬编码 2.0 |
| `CharacterData.exp_bonus` | `float`，0.05 = +5%；只在 `_gain_run_exp()` 入口乘，⛔ 不要改 `RunUpgrades.add_exp()`（等级曲线全局） |
| `PlayerController.skill_tier_now()` | 1 / 2；判据 = 局外等级 ≥ `MetaProgress.MAX_LEVEL`。法师法力被动已改为委托它，新角色按同一口径 |
| `focus_values_for(ranged: bool, tier2: bool) -> Dictionary` | **静态**，档位数值唯一出处；远程键 `accuracy/move/fire/reload`，近战键 `crit/move/melee_rate/melee_dmg`。⛔ UI/测试不得写第二份数字 |
| `focus_active()` / `focus_left()` / `focus_cd_left()` / `focus_ranged_mode()` | 只读访问器；HUD 技能环读 `active_skill_ratio()` |
| `WeaponHolder.focus_fire_mult` / `focus_reload_mult` / `focus_melee_rate_mult` | 由 `player._apply_loadout_stats()` **每帧**重写；⛔ 不要在别处改（技能结束靠下一帧自然归 1.0） |
| `crit_notify: Callable`（`Hitbox` / `Bullet` / `WeaponHolder`） | 只在 `is_crit` 真时 `call()`；空 `Callable()` = 不调用 = 零成本。玩家在 `weapons` 与 `melee_hitbox` 两处都要挂 |
| 精准 | 本工程无散布系统（`Q35`）⇒ 折成 `auto_aim.strength`；⛔ 不要为此新造 spread 字段 |
"""

Q38 = "| Q38 | **游侠（`D-236`）四条自定口径**：①「精准 +20%」工程无散布 ⇒ 折成辅助瞄准 `strength + 0.20`（上限 1.0）；②「暴击后移速 +5%」没有持续时间 ⇒ 取 3 秒、每次暴击刷新；③「近战档攻速 −5%」用独立字段（未复用法师特质倍率）；④空手/法杖算近战档。哪条不对说一声，都是一个常量。 |"

app('.team/DECISIONS.md', D236)
app('.team/STATE.md', STATE88)
app('.team/INTERFACE.md', IFACE33)

p, s, crlf = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q38' not in s
s = s.replace(anchor, Q38 + '\n' + anchor)
if crlf:
    s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('patched .team/NIGHT_QUESTIONS.md')
print('docs written')
