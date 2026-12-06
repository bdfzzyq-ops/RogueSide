# -*- coding: utf-8 -*-
"""D-230 落档：DECISIONS / STATE / INTERFACE / NIGHT_QUESTIONS。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def p(rel):
    return os.path.join(ROOT, rel)


def rd(rel):
    return io.open(p(rel), encoding='utf-8', newline='').read().replace('\r\n', '\n')


def wr(rel, s):
    io.open(p(rel), 'w', encoding='utf-8', newline='\n').write(s)


def app(rel, text):
    s = rd(rel).rstrip('\n')
    s += '\n\n' + text.strip('\n') + '\n'
    wr(rel, s)
    print('appended', rel)


DEC = '''
## D-230 · 2026-10-21 · 祈愿影响掉落（`Design/02` 02-019 ⑩ / E35）

**用户口径**（`Design/02` E35 原话）：「13个槽位未满时随机掉落，满了之后可以在装备栏选择四个栏位进行祈愿，下一个掉落的装备类型必定在这四个槽位之中，祈愿次数无限可以随时修改，对BOSS掉落无效」

祈愿界面（`inventory_screen.gd` 祈愿页）早就画好了，但**只是内存里的一份列表**：不落盘、不参与掉落 ⇒ 选了没用。

**实现**（4 处）

| # | 落点 | 做法 |
| --- | --- | --- |
| 1 | `scripts/data/save_data.gd` | 新 `@export var wish_slots: Array[int] = []`（下标指向 `SlotIds.ARMOR`，0..12）。祈愿是**持续生效的偏好**（E35「随时修改」）⇒ 存盘；本局装备仍不进存档 |
| 2 | `scripts/data/armor_set.gd` | 新纯函数 `static func slot_weights(all_equipped, empty_indices, wish_indices) -> Dictionary`：没装满 ⇒ 空槽 `3.0` / 已装 `1.0`（**加权偏置**，⛔ 不是硬过滤）；装满 ⇒ 祈愿槽 `1.0` / 其余 `0.0`（**硬保证**）。`roll_piece()` 加第三参 `slot_weights: Dictionary = {}`，候选权重 `pity × slot_weights.get(slot, 1.0)`，为 0 的候选直接 `continue` |
| 3 | `scripts/level/game.gd` | 新 `_wish_slot_weights()`：**Boss 房返回 `{}`**（E35「对BOSS掉落无效」）、无玩家返回 `{}`；否则按 13 槽空/满算表并把存档祈愿下标洗成 `Array`。掉落点 `ArmorSet.roll_piece(rng, _owned_set_slots(), _wish_slot_weights())` |
| 4 | `scripts/ui/inventory_screen.gd` | 切祈愿槽后 `App.persist_save()`；`game.gd` 建界面时 `inventory_screen.wish_slots = App.save_data().wish_slots`（`Array` 是引用类型 ⇒ 界面里改的就是存档那份） |

**为什么空槽偏置是 ×3 而不是 ×2**：D-229 的套装软保底已经给"只差一件"的部位 ×2；空槽偏置如果也 ×2，两者叠起来仍只是 ×2（乘起来 ×4 又会让"差一件 + 空槽"独大）。×3 是本轮自定值，见 `Q33 ①`。

**测试**（`tests/groups/g10_wiring_loot.gd::_test_wish_bias()`，8 项）
① 没装满 ⇒ 空槽 ×3、已装 ×1、覆盖 13 槽；② 装满 ⇒ 祈愿槽 1.0、其余 0.0（13 个逐个）；③ 装满 + 单槽祈愿 ⇒ 40 次抽取全落在该槽；④ 不传权重表 ⇒ 老口径（60 次抽到 ≥2 个不同槽）；⑤ 接线三条（掉落点传第三参 / `_wish_slot_weights()` 认 Boss 房 / `SaveData` 有该字段）。⛔ 不做统计抽样断言（失败率随种子飘）。

**验收**：`g10_wiring_loot` **579 / 0**；权威全量 `lead97`（`-FixedFps 60`）= **2513 / 0 / PASS / EXIT=0**。

**刻意不做**：装备强化池（`Design/02` E41 第三类"装备提升 3 部位"仍未做，见审计 B-1）；祈愿对品质/套装加权（E35 只说"装备类型"）；Boss 掉落口径仍是 ELITE（待用户拍板 (a)/(b)/(c)）。
'''

STATE = '''
## §82 · 2026-10-21 · 祈愿影响掉落（D-230）

| # | 事实 | 锚 |
| --- | --- | --- |
| 1 | 祈愿是**存档里的持续偏好**：`SaveData.wish_slots: Array[int]`（0..12，指向 `SlotIds.ARMOR`） | `scripts/data/save_data.gd` |
| 2 | 13 槽没装满 ⇒ 掉落**加权偏向空槽**（空槽 ×3、已装 ×1）；装满了 ⇒ 下一件**必定**落祈愿 4 槽 | `ArmorSet.slot_weights()` |
| 3 | 权重乘法：`pity(D-229) × slot_weights`，为 0 直接跳过 ⇒ 与 D-229 软保底可叠加 | `scripts/data/armor_set.gd::roll_piece()` |
| 4 | **Boss 房不吃祈愿**（E35 原文「对BOSS掉落无效」）：`_wish_slot_weights()` 在 Boss 房返回 `{}` | `scripts/level/game.gd::_wish_slot_weights()` |
| 5 | 祈愿界面改完立即 `App.persist_save()`；界面拿的是存档那份 `Array` 引用 | `scripts/ui/inventory_screen.gd::_build_wish()` |
| 6 | 测试 `g10_wiring_loot` 579 / 0（新增 `_test_wish_bias()` 8 项）；权威全量 `lead97`（`-FixedFps 60`）= 2513 / 0 / PASS / EXIT=0 | `_lead97_full.log` |
'''

IFACE = '''
## §27 · 2026-10-21 · 祈愿契约（D-230）

| 项 | 契约 |
| --- | --- |
| 存档 | `SaveData.wish_slots: Array[int]`，存 `SlotIds.ARMOR` 的**下标**（0..12），最多 4 个；⛔ 不存槽 id 字符串（换槽顺序会错位） |
| 纯函数 | `ArmorSet.slot_weights(all_equipped: bool, empty_indices: Array, wish_indices: Array) -> Dictionary`（槽 id → 倍率）；`all_equipped ⇒ 祈愿 1.0 / 其余 0.0`，否则 `空槽 3.0 / 已装 1.0` |
| 抽取 | `ArmorSet.roll_piece(rng, owned_slots := {}, slot_weights := {})`：权重 `pity × slot_weights.get(slot, 1.0)`；空表 ⇒ 与老口径逐位一致 |
| ⛔ 禁止 | 不要在 `roll_piece()` 里读存档（纯函数，测试要能直接喂参数）；不要在 Boss 房传权重表（E35：对 Boss 掉落无效） |
| 界面 | 祈愿页只改 `wish_slots`（引用存档那份）＋ `App.persist_save()`；解锁判据 = `loadout.armor_count() >= SlotIds.ARMOR.size()` |
| 数值待定 | 空槽偏置倍率（现 ×3）与"祈愿是否保证未拥有槽"等 4 条口径见 `Q33` |
'''

Q33 = '''| Q33 | **祈愿的 4 条口径**（`D-230`，`Design/02` E35 只写了机制）：① 空槽偏置倍率现自定 **×3**（已装 ×1）；② 祈愿 4 槽里若包含**已装满**的槽，是否保证抽到未拥有的槽？现按"只认槽位，不认是否拥有"；③ 祈愿是否也影响**品质/套装**？现只影响部位；④ 与 `D-229` 软保底叠加（`pity × 槽权重`，可乘到 ×6）是否有意？ |
'''

app('.team/DECISIONS.md', DEC)
app('.team/STATE.md', STATE)
app('.team/INTERFACE.md', IFACE)

s = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q33' not in s
s = s.replace(anchor, Q33 + '\n' + anchor)
wr('.team/NIGHT_QUESTIONS.md', s)
print('patched NIGHT_QUESTIONS')
print('docs written')
