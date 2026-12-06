# -*- coding: utf-8 -*-
"""Q33 三条拍板落档：② 保证抽到未拥有的槽（实现）/ ③ 只影响部位（不变）/ ④ 叠加有意（不变）。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    return s, ('\r\n' in s), p


def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def app(rel, text):
    s, crlf, p = rd(rel)
    s = s.replace('\r\n', '\n').rstrip('\n') + '\n\n' + text.rstrip('\n') + '\n'
    wr(p, s, crlf)
    print('appended', rel)


app('.team/DECISIONS.md', '''## D-231 · 2026-10-21 · 祈愿三条口径拍板（修订 `D-230`）

用户 2026-10-21 对 `Q33` 的三条答复，② 需要改代码，③④ 是「保持现状」的确认。

| # | 口径 | 落地 |
| --- | --- | --- |
| ② | **保证抽到未拥有的槽** | `ArmorSet.roll_piece()` 新增第 4 参 `prefer_unowned: bool = false`；装满 13 槽且祈愿非空时由 `GameController._wish_prefers_unowned()` 传 `true`。判据是 **(套, 部位) 这一件**：`owned_slots[set_id]` 里已有该部位 ⇒ 该候选剔除；若剔完一件不剩（祈愿的槽你已全有）则**退回只按祈愿槽抽** —— ⛔ 不能因此掉不出东西。锚 `scripts/data/armor_set.gd:216-266`（保留循环在 `:244-258`） |
| ③ | **只影响部位** | 不改：祈愿不碰品质 / 套装（`E35` 原文只说「装备类型」） |
| ④ | **与 `D-229` 软保底叠加是有意** | 不改：候选权重 = `pity × 槽权重`，最大可到 ×6 |

测试（`tests/groups/g10_wiring_loot.gd::_test_wish_bias()`）：⑥ 祈愿 `[头盔, 胸甲]` 且所有套都已有头盔 ⇒ 40 次抽取**全落胸甲**；⑥b 祈愿槽全已拥有 ⇒ **仍会掉**（退路生效，不掉空）；⑤ 源码断言改为认 `_wish_slot_weights(),` + `_wish_prefers_unowned())` 两个稳定子串（⛔ 不再钉完整调用串 —— 加参数就红过一次）。

验收：`g10_wiring_loot` 582 / 0 / PASS；权威全量 `lead98`（`-FixedFps 60`）= **2516 / 0 / PASS / EXIT=0**。

⚠ 测试踩坑：祈愿槽必须挑**套装里真有的部位**。`slot_glasses` / `slot_leg` 之类没有任何套装配 ⇒ 权重表把它们清零后候选只剩头盔，看起来像「未拥有过滤没生效」。现用头盔 + 胸甲，且先用 `slots.find()` 断言前提。''')

app('.team/STATE.md', '''## §83 · 2026-10-21 · 祈愿②未拥有保证（D-231）

| # | 事实 | 锚 |
| --- | --- | --- |
| 1 | 装满 13 槽 + 祈愿非空 ⇒ 掉落**优先未拥有**的 (套, 部位) | `ArmorSet.roll_piece(..., prefer_unowned)` 在 `scripts/data/armor_set.gd:244-258` |
| 2 | 判定来源 `GameController._wish_prefers_unowned()`（未装满 / 无玩家 / 祈愿空 ⇒ false） | `scripts/level/game.gd` |
| 3 | 剔完无候选 ⇒ 退回只按祈愿槽抽，⛔ 不掉空 | 同上 `:253-258` |
| 4 | ③ 只影响部位、④ 与 `D-229` 叠加有意 = 保持现状（用户 2026-10-21 拍板） | `D-231` / `Q33` |
| 5 | 测试 `g10` 582/0；权威全量 `lead98`（`-FixedFps 60`）= 2516 / 0 / PASS / EXIT=0 | `_lead98_full.log` |''')

app('.team/INTERFACE.md', '''## §28 · 2026-10-21 · 祈愿「未拥有」契约（D-231）

| 项 | 契约 |
| --- | --- |
| `ArmorSet.roll_piece(rng, owned_slots = {}, slot_weights = {}, prefer_unowned = false)` | 第 3 参：部位权重表（0 = 这一件永不掉）；第 4 参：装满后优先**没拥有过**的 (套, 部位) |
| `owned_slots` 形状 | `{set_id(String): Array[slot_id(StringName)]}` —— 由 `game.gd::_owned_set_slots()` 从 13 个防具槽现算 |
| ⛔ 只在 `roll_piece()` 里过滤 | 不要在 `slot_weights()` 里做「未拥有」判断：它是**套无关**的（只有部位），套与部位的组合只有候选级才看得到 |
| ⛔ 过滤后不许返回空 | 剔完没候选 ⇒ 退回原祈愿池（`prefer_unowned` 只改优先级，不改变「该掉还得掉」） |
| 触发条件 | `loadout.armor_count() >= SlotIds.ARMOR.size()` 且 `SaveData.wish_slots` 非空；Boss 房仍整表为空（`E35`） |
| ③ 只影响部位 | 品质 / 套装抽取逻辑与 `D-230` 逐位一致，⛔ 别顺手给祈愿加品质权重 |
| ④ 叠加 | 候选权重 = `pity_weight × 槽权重`，最大 ×6；用户已确认有意，⛔ 别加去重上限 |''')

# Q33 收口
s, crlf, p = rd('.team/NIGHT_QUESTIONS.md')
s = s.replace('\r\n', '\n')
old = '| Q33 |'
i = s.index(old)
j = s.index('\n', i)
row = ('| Q33 | ~~**祈愿四条口径**（`D-230`）~~ ✅ 2026-10-21 用户拍板：② **保证抽到未拥有的槽** ⇒ 已实现 '
       '`prefer_unowned`（`D-231`）；③ **只影响部位**（不改）；④ **与 `D-229` 叠加有意**（不改）；'
       '① 空槽偏置 ×3 未否认 ⇒ 按现口径留。 |')
s = s[:i] + row + s[j:]
wr(p, s, crlf)
print('patched NIGHT_QUESTIONS Q33')
