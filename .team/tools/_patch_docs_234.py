import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def p(rel):
    return os.path.join(ROOT, rel)


def app(rel, text):
    f = p(rel)
    s = io.open(f, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    if crlf:
        s = s.replace('\r\n', '\n')
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(f, 'w', encoding='utf-8', newline='').write(s)
    print('appended', rel)


D234 = """
## D-234 · 2026-10-23 · 局内升级第三类「装备强化」（E41 补齐）

**为什么**：`Design/02` E41 把三选一分三类 —— 角色 / 武器 / 装备，而代码里只有前两类 + 「数值强化」
（`D-196`）。审计 B-1 把这条列为可直接做：设计已给完整口径，零生成额度。

**口径（`Design/02` 02-005 + E41 + E58 解读 ②）**

| 档位 | 效果 |
| --- | --- |
| 白银 | **没有**（装备类不设白银档） |
| 黄金 | **随机 3 个已装部位** 品质 +1 |
| 棱彩 | **品质最高的 3 个部位直接拉满**（E58 推荐解读 ②「直接拉满」，解读 ① 会给本就强的槽再加码） |

**落点**

| # | 位置 | 做法 |
| --- | --- | --- |
| 1 | `scripts/data/run_upgrades.gd` | 新增 `CAT_EQUIP` + `CAT_NAMES` 一项「装备强化」；新增 `EQUIP_POOL`（`eq_upgrade`「淬炼」，`tiers = [null, {amount 1}, {amount 5}]` ⇒ 白银档为 `null`，`_roll_tier()` 自动只在黄金/棱彩间按 60:30 归一化） |
| 2 | 同上 | `roll_offers()` / `_make_offers()` / `apply_refresh()` 各加 `has_armor: bool = true`；`has_armor == false` 时不把 `EQUIP_POOL` 放进候选（否则选它等于空过）。`_cat_of()` 认得 `EQUIP_POOL` |
| 3 | `scripts/level/game.gd` | `_upgrade_pool_flags()` 加 `has_armor`（`player.loadout.armor_count() > 0`），两处调用点透传 |
| 4 | 同上 | `_apply_run_upgrade()` 加 `&"eq_upgrade"` 分支 ⇒ `_apply_equipment_upgrade(int(amount))`：黄金「洗牌后取 3 件 `rarity + 1`」、棱彩「按 `rarity` 排序取前 3 件设到上限」 |
| 5 | 同上 | 新增 `_equipment_rarity_cap(it)`：套装件取 `min(LootLibrary.RARITY_CAP, ArmorSet.max_rarity)`，非套装顶格 5 |
| 6 | `tests/groups/g15_run_upgrades.gd` | 新增 ⑦ 5 项：装 4 件品质 0 ⇒ 黄金恰 3 件变 1；棱彩把 0/1/2/3 变成 0/5/5/5；无防具 200 次不出该项；有防具 300 次会出且**从不给白银档**；收尾清槽复位 |

**为什么只改 `rarity` 一格就够**：`Loadout.total_stats()` 每帧按 `item.rarity_mult() * item.boss_mult()`
现算倍率（`scripts/components/loadout.gd:322`），`base_stats` 存的是原始池值 ⇒ 不需要重算 / 迁移属性表。
`player._apply_loadout_stats()` 下一物理帧自动吃掉新品质。⚠ 词条**数量**是 `make_armor()` 时按品质掷的定值，
事后升品质**不会**补词条 —— 见 Q36 ②。

**测试**：`g15_run_upgrades` 43 → 48 项 0 失败（档位分布统计改为**排除装备类**：它没有白银档，
混进去会把白银占比拉到 54.5%，看着像权重坏了，其实口径对）；权威全量 `lead103`（`-FixedFps 60`）
= **2533 / 0 / PASS / EXIT=0**。

**⛔ 刻意不做**：装备类不设白银档（设计明说）；不给「品质提升」加动画/光效；不重掷词条；
不改 `EquipmentData` 的共享默认值；不把 `eq_upgrade` 计入"空手必出 1 角色 + 2 数值"（E40 不变）。
"""

STATE86 = """
## §86 · 2026-10-23 · 局内升级第三类「装备强化」（D-234）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 三选一现在有**四类池**：角色 / 数值 / 武器 / **装备**（`CAT_EQUIP`）。装备类**无白银档**，`tiers[0] = null` | `scripts/data/run_upgrades.gd`（`EQUIP_POOL` / `CAT_NAMES`） |
| 2 | 黄金 = 随机 3 个已装部位品质 +1；棱彩 = 品质最高的 3 件拉满 | `scripts/level/game.gd::_apply_equipment_upgrade()` |
| 3 | 品质上限：套装件 `min(5, ArmorSet.max_rarity)`（哥布林套只到 2 ⇒ 强化空间小），非套装顶格 5 | `scripts/level/game.gd::_equipment_rarity_cap()`、`LootLibrary.RARITY_CAP` |
| 4 | 没有防具时这条候选**不进池**（`has_armor`），否则选了没有效果 | `_upgrade_pool_flags()` / `roll_offers(..., has_armor)` |
| 5 | 只改 `EquipmentData.rarity` 一格即可生效：`total_stats()` 每帧现算 `rarity_mult()` | `scripts/components/loadout.gd:322` |
| 6 | 测试 ⑦ 5 项（黄金 3 件 / 棱彩拉满 / 无甲不入池 / 从不白银 / 复位）；全量 `lead103` = 2533 / 0 / PASS / EXIT=0 | `tests/groups/g15_run_upgrades.gd`、`_lead103_full.log` |
"""

IFACE31 = """
## §31 · 2026-10-23 · 装备强化契约（D-234）

| 项 | 契约 |
| --- | --- |
| `RunUpgrades.CAT_EQUIP` | `&"equip"`，`CAT_NAMES` 里叫「装备强化」；⛔ 不要并入 `CAT_WEAPON` |
| `EQUIP_POOL` | 一条 `eq_upgrade`；`tiers = [null, {amount: 1.0}, {amount: 5.0}]`。⛔ 不要给白银档：E41 明确装备类无白银 |
| `roll_offers(rng, has_weapon, weapon_has_magazine := true, has_armor := true)` | `has_armor == false` ⇒ 装备池不进候选。⛔ 不要用「折算金币」之类兜底（设计没这条） |
| `GameController._apply_equipment_upgrade(n)` | `n >= 5` ⇒ 棱彩（品质最高的 3 件拉到上限）；否则黄金（洗牌取 3 件 `rarity + 1`）。数量一律来自候选的 `amount`，⛔ 不在调用点写第二份 |
| 品质上限 | `_equipment_rarity_cap(it)` = `min(LootLibrary.RARITY_CAP, ArmorSet.max_rarity)`（套装件受套限制）。⛔ 不要直接写 `rarity = 5` |
| 生效时机 | 只改 `EquipmentData.rarity`；`Loadout.total_stats()` 每帧现算倍率 ⇒ 下一物理帧自动生效，⛔ 不需要手动重算属性 |
| 词条 | 升品质**不补词条**（词条数是 `make_armor()` 时定死的）；要改见 Q36 ② |
"""

Q36 = "| Q36 | **装备强化（`D-234`）三条自定口径**：①没有防具时该候选直接不进池（不折算金币）②升品质**不补词条**（词条数是生成时定的）③棱彩上限受套装 `max_rarity` 限制（哥布林套只到 2 ⇒ 一次棱彩可能只 +1）。觉得哪条不对说一声，改一个常量。 |\n"

app('.team/DECISIONS.md', D234)
app('.team/STATE.md', STATE86)
app('.team/INTERFACE.md', IFACE31)

f = p('.team/NIGHT_QUESTIONS.md')
s = io.open(f, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
if crlf:
    s = s.replace('\r\n', '\n')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q36' not in s
s = s.replace(anchor, Q36 + '\n' + anchor)
if crlf:
    s = s.replace('\n', '\r\n')
io.open(f, 'w', encoding='utf-8', newline='').write(s)
print('patched NIGHT_QUESTIONS')
print('docs written')
