import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def p(rel):
    return os.path.join(ROOT, rel)

def rd(rel):
    return io.open(p(rel), encoding='utf-8', newline='\n').read()

def wr(rel, s):
    io.open(p(rel), 'w', encoding='utf-8', newline='\n').write(s)

def app(rel, text):
    s = rd(rel).rstrip('\n')
    wr(rel, s + '\n\n' + text.strip('\n') + '\n')

D229 = '''## D-229 · 2026-10-21 · 套装软保底：只差一件时那一件的掉落权重 ×2

**设计依据**：`Design/05-道具与掉落.md` 05-002（C6 用户原话）「**当套装仅差一件时翻倍该装备爆率**」。
文档明确是**软保底**（翻倍 ≠ 必出），触发条件 = "当前已装备该套装几件 / 共几件" 的实时计数（复用 02-014 的套装计数器）。

**为什么现在做**：`DESIGN_AUDIT_2026-10-20.md` §3 B-1 第 4 条（套装"只差一件 ⇒ 该件 ×2"未实现）。
这一条数值在文档里给全了（×2、触发条件），不需要用户拍板。

**落地**
| # | 落点 | 说明 |
| --- | --- | --- |
| 1 | `scripts/data/armor_set.gd::pity_weight(set_id, slot, owned_slots) -> float` | 纯函数：该套 `piece_slots()` 里"没穿的"恰好只剩 1 个且正是这个部位 ⇒ `2.0`，否则 `1.0` |
| 2 | `scripts/data/armor_set.gd::roll_piece(rng, owned_slots := {})` | 参数新增、自带默认值 ⇒ 老调用点零改动。实现改成**先展开 (套, 部位) 候选再按权重抽**，⛔ 不再是"先抽套再抽部位"两段 |
| 3 | `scripts/level/game.gd::_owned_set_slots() -> Dictionary` | 遍历 `SlotIds.ARMOR` 读 `player.loadout.get_slot()`，把 `set_id → Array[StringName]` 的"已穿部位"整理出来 |
| 4 | `scripts/level/game.gd::_spawn_loot()` 装备分支 | `ArmorSet.roll_piece(rng, _owned_set_slots())` —— 宝箱走同一函数，所以地上与宝箱都吃保底 |
| 5 | `tests/groups/g10_wiring_loot.gd::_test_set_pity()` | 6 项：空字典 1.0 / 只差一件 2.0 / 同套其它件 1.0 / 差两件 1.0 / 集齐 1.0 / 同种子 600 次抽样"该件出现次数 ≈ 不保底的 2 倍" + 源码钉住 `roll_piece(rng, _owned_set_slots())` |

**为什么不按"先抽套、再抽部位"加权**（⛔ 关键）
两段概率下，把部位的权重 ×2，最终该件的绝对概率只从 `P(套)×P(部位)` 涨到 `P(套)×2P(部位)`，
但**只差一件时抽到的概率**其实还取决于套被抽中的概率 —— 表面上"翻了"、实际被套的概率摊薄。
把 (套, 部位) 展开成一张候选表再加权，才是"该件绝对出现率 ×2"。
副作用：套的分布会轻微偏移（只差一件的套略占优），符合"临门一脚给推力"的设计意图。

**范围**：只作用于**玩家地面掉落 + 宝箱**；商店（`scripts/data/shop_library.gd::roll_stock()`）与开发者房间展示台不传 `owned_slots`，行为不变（文档只说"掉落"，没说商店）。

**验收**：`g10_wiring_loot` 564 → **570 项 0 失败**；权威全量 `lead96`（`-FixedFps 60`）= **2504 / 0 / PASS / EXIT=0**（`_lead96_full.log`）。

**踩坑**：第一版统计断言写成"那一件的次数 > 同套其它件之和" —— 其它件有 4 个、各自 1.0 权重，和起来天然更多（实测 50 vs 120）。
正确比法是 **同种子、同次数，跑两遍（传 / 不传 `owned_slots`）** 比较同一件出现次数。

**⛔ 刻意不做**：保底只做"×2"（不叠"差 2 件 ×1.5"之类）；商店/锻造不参与；不弹"保底生效"提示（玩家不该看见概率）。
另外 05-002 的**另一个机制**（铁匠处升级武器装备品质以跟上关卡数值）仍未做，它和铁匠升级 7 条待定数值绑在一起。'''

STATE81 = '''## §81 · 2026-10-21 · 套装软保底（D-229）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 只差一件时那一件的掉落权重 = 2.0，其余 1.0；差两件/集齐不触发 | `scripts/data/armor_set.gd::pity_weight()` |
| 2 | `roll_piece(rng, owned_slots := {})` 改为展开 (套, 部位) 候选后按权重抽，⛔ 不再两段抽 | `scripts/data/armor_set.gd` |
| 3 | 玩家"已穿部位"由 `GameController._owned_set_slots()` 从 `loadout` 现读 | `scripts/level/game.gd` |
| 4 | 生效范围 = 地上掉落 + 宝箱；商店/开发房展示台不传，行为不变 | `_spawn_loot()` / `shop_library.gd` |
| 5 | 测试 `g10` 564 → 570 项；权威全量 `lead96`（`-FixedFps 60`）= 2504 / 0 / PASS / EXIT=0 | `_lead96_full.log` |
| 6 | 05-002 的另一半（铁匠升级装备品质）仍未做，等铁匠 7 条数值 | `DESIGN_AUDIT_2026-10-20.md` §3 B-1 |'''

IFACE26 = '''## §26 · 2026-10-21 · 套装软保底契约（D-229）

| 项 | 契约 |
| --- | --- |
| `ArmorSet.pity_weight(set_id, slot, owned_slots)` | 纯函数，返回 `1.0` / `2.0`；`owned_slots` 形如 `{ "set_bard": Array[StringName] }` |
| `ArmorSet.roll_piece(rng, owned_slots := {})` | 第二参数可选；不传 = 不保底（商店、开发房展示台就是这种） |
| ⛔ 抽套装件的唯一入口 | 地上掉落/宝箱一律走 `roll_piece()`；⛔ 不许自己"先 `randi` 抽套再 `randi` 抽部位" —— 那会把保底摊薄 |
| 保底口径 | 只判"该套 `piece_slots()` 里没穿的只剩 1 个且正是当前候选件" ⇒ ×2；差 2 件及以上不触发 |
| 谁提供 `owned_slots` | `GameController._owned_set_slots()`（从 `player.loadout` 现读，不加缓存 —— 换装要立刻生效） |
| 范围 | 地面掉落 + 宝箱（同一 `_spawn_loot` 路径）；商店 `roll_stock()` 不参与；⛔ 别把保底塞进商店除非设计改口径 |
| 调参 | 权重写在 `pity_weight()` 里（现在只有 `2.0` 一个魔法数）；要加"差 2 件 ×1.5"之类必须先有设计依据 |'''

app('.team/DECISIONS.md', D229)
app('.team/STATE.md', STATE81)
app('.team/INTERFACE.md', IFACE26)
print('D-229 docs written')
