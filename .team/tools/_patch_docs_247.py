# -*- coding: utf-8 -*-
"""D-247 文档落档：DECISIONS D-247 / STATE §98 / INTERFACE §39 / Q43。"""
import io, os

ROOT = r'D:\Project\Game'

def app(rel, text):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    nl = '\r\n' if '\r\n' in s else '\n'
    body = s.rstrip('\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(body + nl + nl + text.replace('\n', nl) + nl)
    print('appended', rel)

d247 = '''## D-247 · 2026-10-23 · 武士初始武器「训练木剑」+ 近战伤害增幅（单把武器特例）

用户口径（2026-10-23）：「武士的初始武器为：训练木剑，种类为刀；特性为近战伤害增幅，每次攻击到敌方 +1% 近战伤害增幅，最高 100%」。

| # | 落点 | 做法 |
|---|---|---|
| 1 | `scripts/data/weapon_library.gd` | 第 15 把武器 `training_wood`（`display_name = "训练木剑"`、`kind = MELEE`、`type_tag = "melee"`）：伤害 4（比刀 6 低一档）、`fire_interval 0.34`、`melee_range 72.0`、`melee_arc_deg 45.0`、`_readable_melee_window(0.05, 0.17)`、`attack_active 0.11`、`knockback_power 0.85`（木比钢轻）、`crit_chance 0.10`、`shake 0.4`、无弹匣无换弹 |
| 2 | `scripts/data/character_data.gd` | 武士 `base_weapon_id`：`"katana"` → `"training_wood"` |
| 3 | `scripts/actors/player.gd` | 新字段 `_melee_amp: float = 0.0`（0..1.0）+ 访问器 `melee_amp()`；`_melee_multiplier_for()` 末尾按 `current_weapon().id == "training_wood"` 判断：**先** `_melee_amp = minf(1.0, _melee_amp + 0.01)` 再 `mult *= 1.0 + _melee_amp`；`reset_run_bonuses()` 里归零 |
| 4 | `scripts/actors/player.gd` | `HELD_TEXTURE_CANDIDATES` 加 `"training_wood"` → `weapon_training_wood_held.png` |
| 5 | `assets/sprites/` | `weapon_training_wood_held.png` 40×8 / `icon_weapon_training_wood.png` 16×16：由刀的贴图调木色（钢色→木/皮革棕），**未消耗生成额度** |
| 6 | 测试 | `g26_samurai::_test_training_wood()` 8 项；武器总数钉子 14 → 15（g06 两处、g07、g08）；g10 三处「武士手里是刀」改成训练木剑 |

**口径**
- 「每次攻击到敌方 +1%」按**命中次数**计（`Hitbox._try_hit` 每个目标调一次 `damage_multiplier_fn` ⇒ 天然一目标一次）。
- 叠加**含本次命中**：第 1 下即 ×1.01；第 100 下起封顶 ×2.00。
- 只挂在训练木剑上（`D-245` 同款纪律：单把武器特例，⛔ 不做成通用规则）；换别的近战武器立刻不叠（但已叠的层数**保留到本局结束**）。
- 增幅只吃**普通近战命中**；会心一击（`_strike_hit_scan` 直接走 `hurtbox.receive_hit`）**不计层**。
- 跨局清零（`reset_run_bonuses()`）。

**验收**：`g26_samurai` 33/0；权威全量 `lead116`（`-FixedFps 60`）= **2663 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**
1. 倍率通道会**相乘**：`_melee_multiplier_for()` 里还叠着会心一击的怒（×1.75）、聚精会神、三选一、装备。测试若不清这些，断言实际量的是乘积（实测 1.942 而非 1.11）。
2. 补丁脚本的锚点必须照抄真实缩进：`all_ids` 是**多行数组**且最后一行是 `"arcane_launcher"]`（`]` 与最后一项同行、无尾逗号），`_make` 的 `match` 分支也是两行。

**⛔ 刻意不做**：训练木剑不做独立品质档（走 `D-246` 那套 4 档）；不给增幅加 UI 数值/特效；掉落表与商店不产出训练木剑（它只是武士的初始武器）。'''

st98 = '''## §98 · 2026-10-23 · 武士初始武器「训练木剑」+ 近战伤害增幅（D-247）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 第 **15** 把武器 `training_wood`（训练木剑，刀类、伤害 4、无弹匣） | `scripts/data/weapon_library.gd` |
| 2 | 武士开局武器 = 训练木剑（不再是刀） | `scripts/data/character_data.gd` |
| 3 | 增幅：每命中一次 +1%，封顶 +100%（倍率 2.0），**含本次** | `scripts/actors/player.gd::_melee_multiplier_for()` |
| 4 | 只认 `training_wood`；换武器不再叠（已叠层数保留）；跨局清零 | 同上 + `reset_run_bonuses()` |
| 5 | 会心一击（斩击）不计层（不走 hitbox 通道） | `scripts/actors/player.gd::_strike_hit_scan()` |
| 6 | 贴图：刀的调木色版（40×8 手持 / 16×16 图标），零生成额度 | `assets/sprites/weapon_training_wood_held.png` |
| 7 | 测试：`g26_samurai` 33/0（含 8 项新用例）；权威全量 `lead116`（`-FixedFps 60`）= 2663 / 0 / PASS / EXIT=0 | `_lead116_full.log` |'''

iface39 = '''## §39 · 2026-10-23 · 近战伤害增幅契约（D-247）

| 项 | 契约 |
|---|---|
| `WeaponLibrary` 新武器 | 必须**同时**加 `all_ids()` 与 `create()` 的 `match` 分支（少一处 = 武器存在但拿不到） |
| `PlayerController.melee_amp()` | 当前增幅（0.0 ~ 1.0），只读；⛔ 不要在 UI 里重算 |
| 层数来源 | 只在 `_melee_multiplier_for()` 里加：`_melee_amp = minf(1.0, _melee_amp + 0.01)`，**先加再乘** ⇒ 本次命中即生效 |
| 倍率合成 | `mult *= 1.0 + _melee_amp`，与 `run_melee_damage_mult` / 怒 / 聚精会神 / 装备**相乘**（各自独立字段，⛔ 不合并） |
| 生效范围 | 仅 `current_weapon().id == "training_wood"`；⛔ 不做成通用规则；换武器后已叠层数**保留**到本局结束 |
| 不计层 | 会心一击斩击（`_strike_hit_scan` 直接 `hurtbox.receive_hit`，不经 hitbox 回调） |
| 清零 | `reset_run_bonuses()`（开新局 / 重开本局） |
| 测试纪律 | 断言前必须清掉其它倍率通道（`_rage_left`、`_focus_left/_focus_cd`、`run_melee_damage_mult`、`weapons.run/gear/rage_damage_mult`、`damage_vs_goblin_mult`），否则量到的是乘积 |'''

app('.team/DECISIONS.md', d247)
app('.team/STATE.md', st98)
app('.team/INTERFACE.md', iface39)

# Q43：插在 "## 三、" 之前
p = os.path.join(ROOT, '.team/NIGHT_QUESTIONS.md')
s = io.open(p, encoding='utf-8', newline='').read()
nl = '\r\n' if '\r\n' in s else '\n'
flat = s.replace('\r\n', '\n')
anchor = '## 三、'
assert flat.count(anchor) == 1 and 'Q43' not in flat
q43 = '| Q43 | **训练木剑的三处自己拍的**（`D-247`）：①伤害 4 / 暴击 10% / 击退 0.85 / 间隔 0.34（比刀低一档）②增幅**含本次命中**（第 1 下就 ×1.01，第 100 下封顶 ×2.00）③会心一击斩击不计层。觉得哪条不对说一声，改常量即可。 |'
flat = flat.replace(anchor, q43 + '\n' + anchor, 1)
io.open(p, 'w', encoding='utf-8', newline='').write(flat.replace('\n', nl) if nl == '\r\n' else flat)
print('Q43 added')
print('docs written')
