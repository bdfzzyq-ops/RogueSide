# -*- coding: utf-8 -*-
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
    print('appended %s' % rel)

D = '''## D-285 · 2026-10-24 · 背包里左右侧装备一眼可分（角标 + 镜像）

**用户原话（2026-10-24）**：「装备左右难以区分」。

**改前为什么分不出**：背包 5×5 环上的 16 个槽位**只画图标、不画任何文字**（`scripts/ui/inventory_screen.gd::_make_slot_cell()`）——
`SlotIds.label_for()` 只在悬停提示、拖拽消息、详情面板里用。于是：
1. **空槽**：左手 / 右手、左臂 / 右臂、左腿 / 右腿、左脚 / 右脚 在格子里是**一模一样的空框**，只能靠位置猜；
2. **有装备**：左右两件用的是同一张图标，24×24 里左右各一个同色方块，仍然只能靠位置猜；
3. 悬停能看到名字（`D-256`），但"先悬停 8 个格子才能确认哪个是左手"本身就是问题。

**改法（3 处，`scripts/ui/inventory_screen.gd`）**

| # | 落点 | 内容 |
|---|---|---|
| 1 | 新内嵌类 `SideMark extends Control` | 24×24 透明控件，`_draw()` 画一个 3px 朝向三角：左槽画在**左下角、尖端朝左**，右槽画在**右下角、尖端朝右** |
| 2 | 新 `static func side_of_slot(slot_id) -> int` | `slot_left_*` ⇒ **−1**、`slot_right_*` ⇒ **+1**、其余 ⇒ 0（⛔ 不按 `SlotIds.ARMOR` 下标猜，顺序会变） |
| 3 | `_make_slot_cell()` | 取 `side`，**右侧件图标 `flip_h = true`**（武器 `TextureRect` 与装备 `UiKit.item_face()` 两条路都处理，注意后者没 icon 时返回 `Label`、没有 `flip_h`）；最后对 `side != 0` 的格子挂 `SideMark` |

**为什么不做文字「左/右」**：格子只有 24×24，字体只有 12/24 两档（《美术规范》§九），12 号字塞进去会把 20×20 的图标压掉一半。

**为什么不用边框颜色区分左右**：边框已经承担「武器=蓝 / 消耗品=紫 / 其余=描边」，再叠一层颜色，玩家分不清"蓝边是武器还是左手"。

**为什么角标空槽也画**：抱怨的正是"一片空格分不出左右"，只在有装备时提示等于没解决。

**验收**
- `tests/groups/g07_items_inventory.gd` 99 → **105 / 0**（新增 6 项：`side_of_slot()` 三种返回值；左手格有 `SideMark` 且 `dir == -1`；右手格 `dir == 1`；中间槽（头盔）**没有**角标；右臂装上装备后图标 `flip_h == true`）
- 权威全量 `lead167`（`-FixedFps 60`）= **2901 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0

**踩坑**
1. `UiKit.item_face()` 在没有 `icon` 时返回的是 **`Label`**，没有 `flip_h` 属性 ⇒ 必须先 `as TextureRect` 判类型，否则运行时报"不存在的属性"。
2. 角标必须 `MOUSE_FILTER_IGNORE` —— 它盖住整格，否则 24×24 的格子点不动（`D-268` 图标那次同样的坑）。
3. `side_of_slot()` 用字符串前缀判断而不是下标 —— `SlotIds.ARMOR` 的顺序是给 UI 环位用的，将来增删部位时下标会漂。

**刻意不做**：不给左右件画两套不同图标（要美术额度，且"同款不同侧"本来就是同一件东西）；不在格子里画部位文字（同上，24×24 放不下）；不改 `SLOT_CELL` 环位布局（`D-64` 与 g07 几何断言钉着）。
'''

ST = '''## §131 · 2026-10-24 · 背包左右侧槽位可分辨（D-285）

| 项 | 事实 | 锚点 |
|---|---|---|
| 1 | 左右侧判定唯一出处：`slot_left_*` ⇒ −1、`slot_right_*` ⇒ +1、其余 0 | `scripts/ui/inventory_screen.gd::side_of_slot()` |
| 2 | 角标 = 24×24 透明 `SideMark`，左下/右下 3px 三角，`MOUSE_FILTER_IGNORE` | `scripts/ui/inventory_screen.gd::class SideMark` |
| 3 | 右侧件图标水平镜像（武器 `TextureRect` 与装备 `UiKit.item_face()` 两条路） | `scripts/ui/inventory_screen.gd::_make_slot_cell()` |
| 4 | 空槽也画角标（抱怨来自空格分不出左右），中间槽不画 | 同上 |
| 5 | `UiKit.item_face()` 无 icon 时返回 `Label`（没有 `flip_h`）⇒ 必须先 `as TextureRect` | `scripts/ui/ui_kit.gd::item_face()` |
| 6 | 测试 `g07_items_inventory` 99 → 105 / 0；权威全量 `lead167`（`-FixedFps 60`）= 2901 / 0 / PASS / EXIT=0 | `_lead167_full.log` |
'''

IF = '''## §73 · 2026-10-24 · 背包左右侧槽位契约（D-285）

| 项 | 契约 |
|---|---|
| 1 | 左右侧只许用 `InventoryScreen.side_of_slot(slot_id)` 判（−1 / 0 / +1），⛔ 不许按 `SlotIds.ARMOR` 下标推断 |
| 2 | 侧向视觉提示只有两种：`SideMark`（左下/右下 3px 三角）与右侧件 `flip_h`；⛔ 不要为此改边框颜色（边框已承载武器/消耗品语义） |
| 3 | `SideMark` 必须 `MOUSE_FILTER_IGNORE`，且空槽也要挂（只在有装备时提示 = 没解决抱怨） |
| 4 | 中间槽（头盔/眼镜/面具/胸甲/胯/消耗品/武器）不挂角标 |
| 5 | 给装备图标做镜像前必须 `as TextureRect` —— `UiKit.item_face()` 可能返回 `Label` |
| 6 | ⛔ 不要为左右件改图标资源/加新素材；同一件装备左右两侧本来就是同一张图 |
| 7 | 环位布局（`SLOT_CELL`）与格子尺寸（24×24 / `GRID_STEP` 26）不动 —— `D-64` 与 g07 几何断言钉着 |
| 8 | 测试：`g07_items_inventory::_test_slot_side_marks()` 覆盖三种 `side_of_slot()` 返回值、角标存在性与方向、中间槽无角标、右侧件 `flip_h` |
'''

Q = '| Q76 | **左右侧角标的三条自定口径**：① 用「左下/右下三角」而不是文字（24×24 放不下 12 号字）② 右侧件图标水平镜像（同一张图翻转，不是两套素材）③ 空槽也画角标。觉得哪条别扭说一声，都是 `_make_slot_cell()` 里一两行。 |'

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q76' not in s
s = s.replace(anchor, Q + '\n\n' + anchor, 1)
wr(p, s, c)
print('Q76 added')
print('docs written')
