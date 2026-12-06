import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, *rel.split('/'))
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def app(rel, text):
    p, s, c = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    wr(p, s, c)
    print('appended', rel)

def ins_before(rel, anchor, text):
    p, s, c = rd(rel)
    assert s.count(anchor) == 1, (rel, s.count(anchor))
    assert text.split('\n')[0] not in s, 'already there'
    s = s.replace(anchor, text.strip('\n') + '\n\n' + anchor, 1)
    wr(p, s, c)
    print('inserted', rel)

D = '''
## D-319 · 2026-10-25 · 锻造页改版：与背包同一张 5×5 外圈 + 右侧详情 + 独立「锻造」按钮

用户（2026-10-25）：「锻造页面也应当优化，ui仿照背包中的ui按位置分布，点击的时候在屏幕右侧显示当前槽位可打造装备名称和属性和消耗材料，后续可能加入更多可以通过锻造获得的武器装备留出接口」

### 改前
- 锻造页是**一列 5 列 × 3 行的横条按钮**（`SLOT_W 112 × SLOT_H 40`），和背包的 5×5 外圈是两套几何 —— 玩家要重新记一遍"哪个格子是胸甲"。
- 点格子 = **立刻下单**：没有预览，也没有"先看一眼要花多少材料/金币"的机会；属性/概率/消耗只写在顶部一行小字里。

### 改后
| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/data/forge_library.gd` | 新增 `entries()`（可锻造条目清单，每条 `{slot_id, kind, label}`）与 `plan_for(slot_id, stage)`（返回 `ok / kind / display_name / lines / material_cost / gold_cost`）。**界面不自己算价钱**，全部从这一份读（延续 `D-131` 单一出处纪律）。`kind` 就是"以后加武器/手持物可锻造"的扩展字段。 |
| 2 | `scripts/ui/forge_screen.gd` | 锻造页 13 格改成**和背包完全同一张 5×5 外圈**：坐标只从 `InventoryScreen.slot_cell()` / `GRID_ORIGIN` / `GRID_STEP` / `CELL` 推（`D-298` 同一手法），⛔ 不再自算一套。 |
| 3 | `scripts/ui/forge_screen.gd` | 新增右侧详情面板 `ForgeDetail`（`Rect2(196, 64, 300, 168)`）：标题 `ForgeDetailTitle` + 属性行 `ForgeDetailLine%d` + 底部 `ForgeButton`「锻造」。未选部位时标题提示「可打造装备（点左侧部位查看）」且按钮**禁用**。 |
| 4 | `scripts/ui/forge_screen.gd` | 点格子只做**选中**（`_on_slot_selected`：设 `_forge_sel`、清消息、重建），真下单走 `ForgeButton` → `_on_forge_pressed()` → 仍调 `_on_slot_pressed(_forge_sel)` → `game.gd::try_forge()`。数字键 1..9 也从"下单"改成"选中"。 |
| 5 | `tests/groups/g14_rest_forge_chest.gd` | 新增 `_test_forge_ring_ui()`：13 条目 / 条目自带 kind+label / `plan_for` 预览文案与消耗等于 `ForgeLibrary.MATERIAL_COST` 与 `Economy.forge_gold()` / 武器槽不可锻造 / **13 格坐标与背包同一槽位误差 ≤1px** / 未选禁用 / 点第 3 格标题变部位且按钮可用 / 属性行非空。`_press_forge_slot()` 改成"先选中、再按锻造"（保持旧用例语义不变）。 |

### 口径与理由
1. **点格子 = 选中，不直接下单**：用户要的是"点一下看右边显示什么"；直接下单会让"想看看"变成"被扣材料"。
2. 排版只认 `InventoryScreen` 的几何常量：以后背包外圈改了，锻造页跟着走，不会再出现"两页不一致"。
3. 扩展接口放**数据层**（`ForgeLibrary.entries()` / `plan_for()`，带 `kind`），不放界面层：加"可锻造武器"时只加一条数据 + `plan_for` 的一个分支，界面不用动。
4. 没有选中也允许打开页面（只是按钮禁用）——比"必须选一个才让进"少一次操作。

### 验收
- `g14_rest_forge_chest` 154 → **164 / 0**（新增 9 项 + 原有用例经新 helper 仍全绿）
- 权威全量 `lead209`（`-FixedFps 60`）= **3046 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0

### 踩坑
1. `_press_forge_slot()` 里加 `await _wait()` 会把 helper 变成协程 ⇒ 两处调用点全部报 `Function "_press_forge_slot()" is a coroutine, so it must be called with "await"`。`rebuild()` 本身是同步的（旧按钮 remove_child + queue_free、新树已建好），helper 内不需要等帧。
2. 我的用例插在 `⑩ 界面点击` 与 `⑩ 界面读到了结果` 之间 ⇒ 选中动作把 `_message` 清空，后面"状态行出现「锻造成功」"变假红。顺序：**先断言消息、再做会重建界面的操作**。
3. 用例结束就 `close_forge()` ⇒ 后面的用例读 `main.forge_screen._tab` 拿到 Nil（`Invalid access to property or key '_tab' on a base object of type 'Nil'`）。同一条大用例内不要提前关界面。
4. "未选必定禁用"这条断言必须**自己清选中态**（`_forge_sel = -1` + `rebuild()`），否则会继承上一条用例的选中而假红。

### 刻意不做
- 不做批量锻造；不做"材料不够就把按钮变灰"（现在是点了才提示还差多少，与既有交互一致）；不把 `plan_for` 的文案搬进界面。
'''

ST = '''
## §131ag · 2026-10-25 · 锻造页环形布局 + 右侧详情（D-319）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 可锻造条目清单（当前 13 个防具槽，每条带 `kind` 供扩展） | `scripts/data/forge_library.gd::entries()` |
| 2 | 单部位预览（名字/属性行/消耗），界面唯一预览来源 | `scripts/data/forge_library.gd::plan_for()` |
| 3 | 13 格坐标只从背包几何推（误差 ≤1px） | `scripts/ui/forge_screen.gd::_build_slot_button()` |
| 4 | 右侧详情 `ForgeDetail` / 标题 `ForgeDetailTitle` / 行 `ForgeDetailLine%d` / `ForgeButton` | `scripts/ui/forge_screen.gd::_build_forge_detail()` |
| 5 | 点格 = 选中；下单只经 `ForgeButton`；数字键 = 选中 | `scripts/ui/forge_screen.gd::_on_slot_selected()` / `::_on_forge_pressed()` |
| 6 | 测试 9 项（含坐标对齐、未选禁用、预览文案） | `tests/groups/g14_rest_forge_chest.gd::_test_forge_ring_ui()` |
| 7 | g14 164/0；权威全量 `lead209` 3046/0/PASS/EXIT=0 | `.team/tools/_lead209_full.log` |
'''

IF = '''
## §102 · 2026-10-25 · 锻造页布局 / 预览契约（D-319）

| # | 契约 |
|---|---|
| 1 | 锻造页格子坐标**只能**由 `InventoryScreen.slot_cell()` + `GRID_ORIGIN` + `GRID_STEP` + `CELL` 推出，⛔ 不许在 `forge_screen.gd` 里另算一套 |
| 2 | 可锻造清单只能来自 `ForgeLibrary.entries()`；`kind` 是"以后加武器/手持物"的扩展位，⛔ 不许在界面里硬编码 `SlotIds.ARMOR` |
| 3 | 预览文案与消耗只能来自 `ForgeLibrary.plan_for()`；⛔ 界面不许自己乘 `Economy.forge_gold()` |
| 4 | 点格子 = **选中**（`_on_slot_selected`），真下单只经 `ForgeButton` → `_on_slot_pressed()` → `game.gd::try_forge()`；⛔ 界面不许动材料/金币 |
| 5 | 未选部位时 `ForgeButton` 必须 `disabled`；数字键 1..9 只能选不能下单 |
| 6 | 节点名契约：`Slot%d` / `Tab%d` / `ForgeDetail` / `ForgeDetailTitle` / `ForgeDetailLine%d` / `ForgeButton`（测试句柄，改名要同步 `g14`） |
| 7 | 同一条大用例内**不要提前 `close_forge()`**，后面还要读 `_tab`；"未选禁用"类断言必须自己清 `_forge_sel` |
| 8 | 测试锚 `tests/groups/g14_rest_forge_chest.gd::_test_forge_ring_ui()`，`_press_forge_slot()` 语义固定为"选中并下单"且**不得加 `await`**（否则所有调用点变协程） |
'''

Q = '''| Q99 | **锻造页改版的三条自定口径**：① 点格子只选中、下单走右侧「锻造」按钮（⛔ 不是点了就扣材料）② 详情面板固定在右侧 `Rect2(196, 64, 300, 168)`，未选时提示一句且按钮禁用 ③ 扩展接口放数据层 `ForgeLibrary.entries()` / `plan_for()`（带 `kind` 字段），界面不再硬编码 13 个防具槽。哪条不合适说一声，都是几行的事。 |'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)
ins_before('.team/NIGHT_QUESTIONS.md', '## 三、', Q)
print('docs written')
