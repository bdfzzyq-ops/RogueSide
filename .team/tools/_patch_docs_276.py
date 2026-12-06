import io, os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def app(rel, text):
    p, s, c = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text + '\n'
    wr(p, s, c)
    print('appended ' + rel)


D = '''## D-276 · 2026-10-24 · 装备自动合成 + 装配率调高 + 套装软保底分档

**用户原话（2026-10-24）**：「同类型同品阶装备会自动两个合成一个更高级的，调高装备爆率现在很难凑齐整套」

**改前的问题**：装备掉落率只有 2%（`task-19` 从 5% 下调后的值），一局 51 只小兵期望 1 件左右 ⇒ 整套（同一套装的 5~10 个部位）实际上永远凑不齐；而重复的同部位同品质部件纯属白占背包。

**落点（3 组改动）**

| # | 落点 | 做法 |
|---|---|---|
| 1 | `scripts/data/loot_library.gd::NORMAL_LOOT_CHANCE` | 0.02 → **0.08**（4 倍）。`NORMAL_LOOT_EQUIPMENT_SHARE` 仍是 7:3 **不动**（`D-63` 口径：那 8% 里装备 ≈70%、武器 ≈30%）⇒ 每杀装配率 ≈5.6% 装备 + 2.4% 武器 |
| 2 | `scripts/data/armor_set.gd::pity_weight()` | 套装软保底分档：只差 1 件 ⇒ 那一件 ×3；只差 2 件 ⇒ 那两件 ×2；差 3 件以上不加权（`D-229` 原来只有「差 1 件 ×2」一档） |
| 3 | `scripts/level/game.gd::_auto_merge_armor()` + `_armor_rarity_cap()` | 同 `slot_id` + 同 `set_id` + 同 `rarity` 的两件合成一件 `rarity + 1`（品质只放大伤害/属性，见 `D-246`），级联合成（AABB 四件 ⇒ 一件 +2），直到没有可合的 |
| 4 | `scripts/level/game.gd` 四处入包点 | 商店买到 / 锻造成功 / 宝箱发放 / 地面捡起 —— 每次装备**成功进包**后调 `_auto_merge_armor()`；`_auto_merge_armor()` 是幂等纯函数（不满足条件就合不动） |

**合成口径（自动拍板，见 `Q68`）**
- 判定用 `slot_id`（13 个防具槽）+ `set_id` + `rarity` 三个都相同；`slot_span.size() > 1` 的 Boss 多槽位件**不参与**（`make_armor()` 会丢掉 `slot_span`，合出来会变成单槽件）。
- 上限：`LootLibrary.RARITY_CAP`（5）与套装 `max_rarity` 取小（哥布林套上限 2 ⇒ 合到 2 就不再合）；`forged` 件另受 `ForgeLibrary.RARITY_MAX`（4）限制，保持「锻造永不出神话」（`D-246`）。
- 合成**不花钱**、不掉落、不换槽位、不自动装备；成功后一条 HUD 提示「装备合成：A + B ⇒ C」。
- 合出来的件 `forged = a.forged and b.forged`（只有两件都是锻造品才算锻造品）。

**为什么合成要挂在「入包」而不是「掉落时」**：掉落时玩家还没决定捡不捡；入包才是「东西真的归你了」。商店/锻造/宝箱/地面捡四条路各自入包，集中在这四个点调用一次即可，⛔ 不要在 `ItemPickup` 里做。

**验收**
- `tests/groups/g10_wiring_loot.gd` 645 → **667 / 0 PASS**
  - 新增 `_test_auto_merge_armor()`：同槽同套同品质两件 ⇒ 合 1 件且 r+1；品质不同/套装不同 ⇒ 不合；哥布林套两件 r2 ⇒ 不合（`max_rarity` 卡住）；四件 r0 同套 ⇒ 级联合成 3 次、最后 1 件 r2。
  - `_test_set_pity()` 更新为分档：差 1 件 ⇒ 3.0、差 2 件 ⇒ 2.0、差 3 件 ⇒ 1.0；统计项阈值提到 `≥ 2.0 ×`。
  - 装配率期望 2% ⇒ 8%（26 杀样本 2.08 ± 0.6、2000 杀样本 80~240）。
- 权威全量 `lead150`（`-FixedFps 60`）= **2851 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**
1. 提高装配率后，「Boss 金币 ∈[25,40]」这条**红了**：实测 55。查了半天不是阶段系数错，而是 Boss 战利品里那件武器当前角色拿不了 ⇒ 被 `D-269` 折算成金币（39 + 16）。断言改成「地上还有武器 ⇒ [25,40]；地上没武器 ⇒ [25,80]」，⛔ 不要为了让它绿而放宽到 [25,80] 了事（会丢掉鉴别力）。
2. 抬高掉落率会**放大测试里的地面残留**：某段留下的金币拾取物在后面的段落被自动捡走，读到的钱就成了「Boss 收入 + 残留」。修法是测量前先 `await _purge_ground_loot()`（清掉**所有** `ItemPickup`/`WeaponPickup`）再 drain 再清零，⛔ 不要只清「非交互残留」。
3. `var x := dict.get(...)` 在开 warnings-as-errors 的工程里必报 `The variable type is being inferred from a Variant value` ⇒ 写显式类型。

**刻意不做**：不做手动合成界面（自动就够，玩家不需要管理）；不做「合成消耗金币」；不改宝箱/精英的必出件数（仍 2/2）；不改商店品质分布；不给合成加特效/音效。
'''

ST = '''## §124 · 2026-10-24 · 装备合成 + 装配率 8% + 套装软保底分档（D-276）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 普通怪装配率 2% → **8%**（装备:武器仍 7:3，`D-63` 不动） | `scripts/data/loot_library.gd::NORMAL_LOOT_CHANCE` |
| 2 | 套装软保底分档：差 1 件 ×3、差 2 件 ×2、差 ≥3 件 ×1 | `scripts/data/armor_set.gd::pity_weight()` |
| 3 | 同槽 + 同套 + 同品质的两件自动合成一件 `rarity + 1`，级联合成 | `scripts/level/game.gd::_auto_merge_armor()` |
| 4 | 合成上限 = `min(RARITY_CAP, 套装 max_rarity)`，锻造品另受 `ForgeLibrary.RARITY_MAX`（4） | `scripts/level/game.gd::_armor_rarity_cap()` |
| 5 | 四个入包点（商店 / 锻造 / 宝箱 / 地面捡起）成功后各调一次；合成不花钱、不换槽、不自动装备 | `scripts/level/game.gd` 四处 `_auto_merge_armor()` |
| 6 | 测试：g10 645 → 667/0（合成 6 项、软保底分档、装配率期望）；权威全量 `lead150`（`-FixedFps 60`）= 2851 / 0 / PASS / EXIT=0 | `_lead150_full.log` |
'''

IF = '''## §65 · 2026-10-24 · 装备合成与装配率契约（D-276）

| 项 | 契约 |
|---|---|
| 装配率 | 唯一出处 `LootLibrary.NORMAL_LOOT_CHANCE`（现 0.08）；⛔ 别在掉落调用点乘第二次 |
| 装备:武器 | `NORMAL_LOOT_EQUIPMENT_SHARE = 0.7` 保持不变（`D-63`）；要调先问 |
| 软保底 | 只走 `ArmorSet.pity_weight(set_id, slot, owned_slots)`：差 1 件 3.0、差 2 件 2.0、其余 1.0；⛔ 不要在掉落点自己写权重表 |
| 合成判定 | `slot_id` 相同 + `set_id` 相同 + `rarity` 相同 + 双方 `slot_span.size() <= 1`；⛔ 不要跨槽/跨套/跨品质合 |
| 合成上限 | 只走 `GameController._armor_rarity_cap(item)`：`min(LootLibrary.RARITY_CAP, 套装 max_rarity)`，`forged` 再 `min(ForgeLibrary.RARITY_MAX)`；⛔ 不要在别处硬写 5 或 2 |
| 触发点 | 商店 / 锻造 / 宝箱 / 地面捡起四条入包路径各调一次 `_auto_merge_armor()`；⛔ 不要在 `ItemPickup` 或掉落生成时调 |
| 合成产物 | `EquipmentData.make_armor(slot_id, rarity + 1, null, set_id)`，`forged = a.forged and b.forged`；不花钱、不掉落、不换槽、不自动装备 |
| 幂等 | `_auto_merge_armor()` 可重复调用：没有可合的就合不动（返回 0）；级联用 `while` + 上限保护 |
| 测试 | 合成用例必须覆盖「同槽同套同品质 ⇒ 合」「不同品质/不同套 ⇒ 不合」「上限卡住 ⇒ 不合」「四件级联 ⇒ 一件 r+2」 |
'''

Q = '''| Q68 | **装备合成 / 爆率 / 软保底三处数值都是我拍的**（`D-276`）：①普通怪装配率 **8%**（原 2%）②同槽同套同品质 **2 合 1**、品质 +1、级联、不花钱 ③套装软保底 **差 1 件 ×3 / 差 2 件 ×2**。三处都是常量：`NORMAL_LOOT_CHANCE`、`pity_weight()` 里的两个倍数、`_auto_merge_armor()` 的判定条件。觉得哪条不对说一声。 |
'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q68' not in s
s = s.replace(anchor, Q + '\n' + anchor, 1)
wr(p, s, c)
print('Q68 added')
print('docs written')
