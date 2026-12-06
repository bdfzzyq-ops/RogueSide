import io, os

ROOT = r'D:\Project\Game'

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
    p, s, c = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    wr(p, s, c)
    print('appended', rel)

D = '''
## D-293 · 2026-10-24 · 铁匠第三页签「回收」：背包多余防具按商人售价 50% 卖回

用户 2026-10-24：「盔甲匠处应可以售卖多余盔甲，按照商人售价的 50% 回收」

### 改前的问题

- 背包上限 25 格，第 1 关按 `D-276` 把防具掉率提到 8% 之后，**一局能捡 3 件左右**，几局下来背包必满；满包时新装备**捡不起来**（`inventory.add()` 返回 false，交互直接拒绝）。
- 唯一出口是「扔掉」（`Q` / 拖到地上），**一分钱都换不回来**；材料只能靠击杀攒，金币只能靠捡。
- 商店只卖不收（`ShopLibrary` 只有货架，没有回购），铁匠只有锻造 / 升级两个页签。

### 改法（4 落点）

| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/data/economy.gd` | `const SELL_RATE := 0.5`；`static func sell_gold_for(rarity, stage := 1) -> int` = `maxi(1, roundi(price_for(rarity, false, stage) * SELL_RATE))`。回收价**只有这一处**算，且**不叠** `WEAPON_PRICE_MULT`（那是武器售价倍率，本轮只回收防具） |
| 2 | `scripts/level/game.gd` | `func try_sell_armor(item: EquipmentData) -> Dictionary`：唯一扣物 / 加钱入口。校验 `item != null and item.is_armor()`，再校验「这件**确实还在背包里**」（`player.inventory.items.has(item)`），否则 `reason = "missing"` ⇒ 成功才 `player.inventory.remove(item)` + `run_gold += gold` + `Sfx.play(&"forge_ok")` + HUD 提示。返回 `{ok, reason, gold, display_name}` |
| 3 | `scripts/level/game.gd` | `func bag_armors() -> Array[EquipmentData]`：只列背包里的防具（已穿戴的 13 个槽位**不在清单里**，想卖先卸下）；`func sell_price_of(item) -> int`：界面展示用，转发 `Economy.sell_gold_for()` |
| 4 | `scripts/ui/forge_screen.gd` | `const TAB_SELL := 2`，`TAB_TEXTS = ["锻造", "升级", "回收"]`；`_build_sell_tab()` 把 `host.bag_armors()` 画成 5 列格子，按钮 `Sell%d`，文案 `名字（品质）` + `+N 金`；`_on_sell_pressed(item)` 只调 `host.try_sell_armor()`、把结果写进 `_message`、`rebuild()`；左右键改成**三页签循环**（原来是两页签互切） |

### 口径与取舍

- **「多余」= 背包里的**：已穿戴的装备不参与回收（不是"多余"）。要卖就先卸下 —— 这比"卖身上装备"安全得多，也避免误卖把减伤/套装拆散。
- **只收防具**：武器有品质 / 铁匠升级 / 不可用折算金币（`D-269`）三条路，回收再掺一脚会把口径搅乱；手持物（血药）本来就能用，不需要卖。
- **50% 是硬口径**：`sell_gold_for()` 里 `SELL_RATE = 0.5` 一处改全局生效；`maxi(1, ...)` 保证最便宜的普通件也至少 1 金（否则卖一件 0 金看起来像 bug）。
- **回收页禁用数字热键**：锻造页有 `1..13` 快捷键（按格子序号），回收页**故意不接** —— 卖东西不可撤销，只允许点按钮。左右键切页签仍然可用。
- **界面不碰钱**：与 `try_forge()` / `try_upgrade_weapon()` 同一条纪律 —— 校验、扣物、加钱全在 `game.gd`，界面只读结果。

### 验收

- `tests/groups/g14_rest_forge_chest.gd` 143 → **154 / 0**（新增 ⑰ 9 项：六档逐档核对「售价 × 50%」、回收价随大关系数、真实卖出一件普通胸甲金币 +N 且背包件数 −1、同一件卖第二次 `reason = missing` 且钱不动、已穿戴的不在清单里、直接卖已穿戴的 `missing`、三个页签、回收页按钮数 = 背包防具数、点按钮走真实链路）
- 权威全量 `lead175`（`-FixedFps 60`）= **2935 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0

### 踩坑

1. `GDScript 没有列表推导式`：`str([f(r) for r in 6])` 直接 `Parse Error: Expected closing "]" after array elements` —— 要拼字符串就写循环。
2. 旧的「锻造界面 = 2 个页签」断言在加页签后必红，**改断言而不是改页签**（`Tab == 3`）；这类"数量钉子"在加页签时一定会撞，写时就该用常量（`ForgeScreen.TAB_TEXTS.size()`）而不是字面量 2。
3. 界面展示价格必须有 host 侧助手（`sell_price_of()`），否则界面得自己乘 0.5 —— 会和 `Economy.sell_gold_for()` 漂移。

### 刻意不做

- 不做「一键卖所有白色」批量回收（误卖风险高，用户只要求单件回收）。
- 不做回购（卖出后买不回）——商店没有回购栏，要做等于新开一套库存记录。
- 不回收武器 / 手持物（见上）。
- 不加确认弹窗（单件、可再捡、金额小；只有数字热键被禁了）。
'''

ST = '''
## §131h · 2026-10-24 · 铁匠「回收」页签（D-293）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 回收价 = 商人同品质售价 × 50%，向下取整、最少 1 金 | `scripts/data/economy.gd::SELL_RATE` / `::sell_gold_for()` |
| 2 | 唯一扣物 / 加钱入口；`reason ∈ "" / invalid / missing`，失败逐位不变 | `scripts/level/game.gd::try_sell_armor()` |
| 3 | 回收清单 = 背包里的防具（已穿戴的 13 槽不在内）；界面价格走 host 助手 | `scripts/level/game.gd::bag_armors()` / `::sell_price_of()` |
| 4 | 铁匠三个页签（锻造 / 升级 / 回收），左右键三页循环；回收页**不接数字热键** | `scripts/ui/forge_screen.gd::TAB_TEXTS` / `::_build_sell_tab()` |
| 5 | 成功播 `forge_ok`、HUD 提示「回收「X」⇒ +N 金币」 | `scripts/level/game.gd::try_sell_armor()` |
| 6 | 测试 `g14_rest_forge_chest` 143 → 154 / 0；权威全量 `lead175`（`-FixedFps 60`）= 2935 / 0 / PASS / EXIT=0 | `_lead175_full.log` |
'''

IF = '''
## §80 · 2026-10-24 · 铁匠回收契约（D-293）

| 项 | 契约 |
|---|---|
| 回收价 | 只能来自 `Economy.sell_gold_for(rarity, stage)`（= 商人售价 × `SELL_RATE` 0.5，向下取整、`maxi(1, …)`）。⛔ 界面 / 测试不许自己乘 0.5 |
| 价格基准 | 用 `price_for(rarity, false, stage)`（**非武器**档），⛔ 不许叠 `WEAPON_PRICE_MULT` |
| 唯一交易入口 | `GameController.try_sell_armor(item) -> {ok, reason, gold, display_name}`；`reason ∈ "" / "invalid" / "missing"`。⛔ 界面不许直接 `inventory.remove()` 或 `run_gold +=` |
| 重复卖出 | 必须校验 `player.inventory.items.has(item)`；不在背包 ⇒ `missing` 且**不加钱**（双击卖同一件是最容易漏的金币漏洞） |
| 可回收范围 | 只看 `player.inventory` 里的**防具**（`is_armor()`）。已穿戴的 13 个槽位、武器、手持物都不在清单里 |
| 清单 / 展示 | 清单只来自 `GameController.bag_armors()`；价格只来自 `GameController.sell_price_of(item)`（内部转发 Economy） |
| 界面 | 第三个页签 `TAB_SELL`；按钮名 `Sell%d`（测试句柄）；左右键三页循环；回收页**禁止**数字热键（不可撤销操作只允许点击） |
| 反馈 | 成功播 `Sfx.play(&"forge_ok")` + HUD 提示；失败只写 `_message`，不播成功音 |
| 测试 | `g14_rest_forge_chest::_test_sell_armor()`：六档价格、重复卖出 `missing`、已穿戴不可卖、按钮数 = 清单数、点按钮走真实链路 |
'''

Q = '''| Q83 | **回收页的三条自定口径**：① 只回收**背包里的防具**（已穿戴的先卸下，避免误卖拆散套装）② 回收价 `maxi(1, 售价×0.5)`（最便宜的普通件也有 1 金）③ 回收页**禁用数字热键**、只能点按钮（不可撤销）—— 觉得哪条要改说一声，都是一两行。 |
'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q83' not in s
s = s.replace(anchor, Q + anchor, 1)
wr(p, s, c)
print('Q83 added')
print('docs written')
