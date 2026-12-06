# -*- coding: utf-8 -*-
"""D-244 文档：法师被动数值（用户 2026-10-23 定稿）。"""
import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def app(rel, text):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    nl = '\r\n' if '\r\n' in s else '\n'
    s = s.rstrip('\n') + nl + nl + text.replace('\n', nl) + nl
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
    print('appended', rel)


def patch_q40():
    rel = '.team/NIGHT_QUESTIONS.md'
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    nl = '\r\n' if '\r\n' in s else '\n'
    lines = s.split(nl)
    hit = -1
    for i, ln in enumerate(lines):
        if ln.startswith('| Q40 |'):
            hit = i
            break
    assert hit >= 0, 'Q40 row not found'
    lines[hit] = ('| Q40 | ~~法杖回蓝倍率 1.5~~ ✅ **已由用户 2026-10-23 正式口径取代（`D-244`）**：'
                  '法术武器回蓝 升前 +15% / 升后 +25%；非法术远程 射速 +5%/+10%、换弹 +10%/+20%、'
                  '耗 20/10 点每秒。原自定 1.5 倍已删除。 |')
    io.open(p, 'w', encoding='utf-8', newline='').write(nl.join(lines))
    print('Q40 closed')


DEC = """## D-244 · 2026-10-23 · 法师被动数值改版（法杖回蓝 +15%/+25%；非法术远程 +5%/+10% 射速）

**用户原话（2026-10-23）**
- 被动（升级前）：当使用法术武器时，法力恢复速度 +15%；当使用非法术武器的远程武器时，会使用法力来强化该武器，使该武器射击速度 +5%，换弹速度 +10%，射击时每秒消耗 20 点法力，此处的射击时包括射击前摇后摇防止玩家通过单点减少法力消耗。
- 被动（升级后）：法术武器回蓝 +25%；非法术远程武器 射速 +10%、换弹 +20%、射击时每秒消耗 10 点法力（同样包含前摇后摇）。

**落点**
| # | 位置 | 做法 |
|---|---|---|
| 1 | `scripts/data/character_data.gd` | 新增升后系数常量 `MANA_T2_FIRE_MULT = 2.0` / `MANA_T2_RELOAD_MULT = 2.0` / `MANA_T2_DRAIN_MULT = 0.5`；新增回蓝加成常量 `MANA_REGEN_BONUS_T1 = 0.15` / `MANA_REGEN_BONUS_T2 = 0.25`；法师工厂改成升前口径 `mana_boost_fire = 0.05` / `mana_boost_reload = 0.10` / `mana_drain_per_sec = 20.0` |
| 2 | `scripts/actors/player.gd::mana_boost_values()` | 三个倍率改读 `CharacterData.MANA_T2_*`（升后 ⇒ 10% / 20% / 10 点每秒），⛔ 不再写第二份数字 |
| 3 | `scripts/actors/player.gd` | 删 `STAFF_MANA_REGEN_MULT = 1.5`（`D-243` 自定值），改为 `func mana_regen_bonus() -> float`（升前 0.15 / 升后 0.25），`mana_regen_rate()` 里 `base *= 1.0 + mana_regen_bonus()` |
| 4 | `scripts/data/character_data.gd::trait_lines()` | 详细档被动行改为两档都写：法术武器回蓝 +15%（升后 +25%）；非法术远程 射速 +5%/+10%、换弹 +10%/+20%、耗 20/10 点每秒 |
| 5 | `tests/groups/g24_mage.gd` | ①升前 0.05/0.10/20 与五个常量；②武器倍率 1.05 / 1.10；②升前拿法杖回蓝 6.0×1.15；④升后 1.10 / 1.20 / 耗蓝 10；⑤升后拿法杖 ×1.25 |
| 6 | 大厅「大致」档 | 文案不变（大致档只写"做什么"，⛔ 不写数值）：`被动：使用法力强化武器，利用法杖加快法力恢复速度` 仍是正确描述 |

**为什么系数存 `CharacterData`**：`mana_boost_values()`（玩家侧）与大堂详细档（无 player 节点）都要读同一份；存一份常量，⛔ 两处各写一份必然漂移。升前一档仍存 `@export`（角色可不同），升后一档用统一系数（用户只给了法师一套）。

**`Q40` 关闭**：`D-243` 里"法杖回蓝 1.5 倍"是本轮自定值，已被用户正式口径（+15%/+25%）取代，常量删除。

**验收**：`g24_mage` 31 → **35 / 0**；权威全量 `lead112`（`-FixedFps 60`）= **2634 / 0 / PASS / EXIT=0**。

**踩坑**
1. GDScript 不支持 `\\` 续行 ⇒ 多行 return 必须用括号或先写局部变量（本补丁第一版写成续行，parse error）。
2. `CharacterData` 常量的引用要用 `CharacterData.MANA_T2_FIRE_MULT`（类名），⛔ 不要 `character.MANA_...`。
"""

ST = """## §95 · 2026-10-23 · 法师被动数值改版（D-244）

| # | 事实 | 锚 |
|---|---|---|
| 1 | 法术武器（`type_tag == "magic"`）回蓝加成：升前 **+15%**、升后 **+25%**（`CharacterData.MANA_REGEN_BONUS_T1/T2`） | `scripts/data/character_data.gd` |
| 2 | 非法术远程：升前 射速 +5% / 换弹 +10% / 耗 **20** 点每秒；升后 射速 +10% / 换弹 +20% / 耗 **10** 点每秒 | `mana_boost_values()` |
| 3 | 升后由系数推：`MANA_T2_FIRE_MULT 2.0` / `MANA_T2_RELOAD_MULT 2.0` / `MANA_T2_DRAIN_MULT 0.5` | `scripts/data/character_data.gd` |
| 4 | 耗蓝仍按"射击窗口"逐帧扣（前摇/后摇/换弹都算），⛔ 单点省不了蓝 | `player.gd::in_shooting_window()` |
| 5 | 详细档被动行两档都写；大厅「大致」档不写数值 | `trait_lines()` / `lobby._short_text_lines()` |
| 6 | 测试 `g24_mage` 35/0；权威全量 `lead112`（`-FixedFps 60`）= **2634 / 0 / PASS / EXIT=0** | `_lead112_full.log` |
"""

IF = """## §36 · 2026-10-23 · 法师被动契约（D-244）

| 项 | 契约 |
|---|---|
| `CharacterData.mana_boost_fire / mana_boost_reload / mana_drain_per_sec` | 只存**升前一档**（0.05 / 0.10 / 20.0） |
| `CharacterData.MANA_T2_FIRE_MULT / MANA_T2_RELOAD_MULT / MANA_T2_DRAIN_MULT` | 升后系数（2.0 / 2.0 / 0.5），⛔ 不要在播放处再乘一遍 |
| `CharacterData.MANA_REGEN_BONUS_T1 / _T2` | 持法术武器时的回蓝加成（0.15 / 0.25） |
| `PlayerController.mana_boost_values()` | 唯一出口 `{fire, reload, drain}`；⛔ UI/测试不要自己按档乘 |
| `PlayerController.mana_regen_bonus()` | 当前档位回蓝加成；`mana_regen_rate()` 里 `base * (1 + bonus)` |
| ⛔ | 已删除 `STAFF_MANA_REGEN_MULT`（`D-243` 自定 1.5 倍）—— 旧的引用一律视为过期 |
"""

app('.team/DECISIONS.md', DEC)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)
patch_q40()
print('docs written')
