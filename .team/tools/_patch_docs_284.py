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
    print('appended', rel)

D = '''## D-284 · 2026-10-24 · 第 1 关 = 5 关内容 + 休息 + BOSS（7 列）

**用户原话（2026-10-24）**：「第一大关改成不包括休息层和boss关前边有五关吧」

**改前**：`RoomGraph.columns_for_stage(stage) = 4 + stage`（夹 1..9）⇒ 第 1 关 5 列，一局只走 5 间，
其中列 1 战斗、列 2~3 随机、列 4 休息、列 5 BOSS ⇒ **前面只有 3 个内容关**（`D-283`）。

**改后**：列数 = 内容关数 + 休息 + BOSS。

| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/data/room_graph.gd::columns_for_stage()` | `clampi(6 + maxi(1, stage), 1, MAX_COLUMNS)`；内容关数仍沿用 `Design/19` 的 `4 + 大关序号` ⇒ 第 1 关 **7 列**（5 关 + 休息 + BOSS），第 5 关 **11 列**（9 关 + 休息 + BOSS） |
| 2 | 同文件 `const MAX_COLUMNS: int = 11` | 列数上限从写死的 9 提到 11；`generate()` 的夹取也改用它 |
| 3 | 同文件 `var center_row: int` + `_build_cells()` | 中心行从常量 5 改成**按列数动态取** `center_row = column_count`（列 k 的行范围 center±(k−1) 恒落在 1..2n−1）；`_row_band()` 同步 |
| 4 | 同文件 `_all_columns_filled()` + `generate()` 重掷 | 三选二出口会让剪枝偶尔把某列整列剪空（那样休息层消失）⇒ 同一 rng 流最多重掷 64 次，直到每列都有房间 |
| 5 | 同文件 `content_rooms_per_run()` | `maxi(0, column_count - 2)`；`rooms_per_run()` 仍 = 列数（含休息+BOSS） |
| 6 | 同文件 `boss_tier_of(row, center := CENTER_ROW)` + `boss_tier_at(node)` | 中心行不再恒 5 ⇒ 静态版加可选中心行参数（老调用不用改），实例版按本图 `center_row` 算 |
| 7 | `tests/groups/g27_room_graph.gd` | 23 → 27 项：第 1 关 7 列 / 第 5 关 11 列 / 夹取 7·11 / 7 列时 `rooms_per_run()==7` 且 `content_rooms_per_run()==5` / 每列非空；起始节点改比 `g.center_row` |
| 8 | `tests/groups/g28_live_graph.gd` | 活关卡断言 5 列 → 7 列；BOSS 列由 `columns_for_stage(1)` 推；房间数下限 = 列数 |

**级联效果**：`level1.gd` 用的是 `RoomGraph.columns_for_stage(1)`，所以自动变 7 列；
第 1 关跑图从「30 间可走中的 5 间」变成「**49 格位填满、剪枝后 30 间、一局 7 间**」。
波次仍按列：列 1..5 = 1/2/3/3/3 波，休息列不刷怪、BOSS 列只出 Boss（既有分支，无需改）。

**验收**：`g27_room_graph` 27/0、`g28_live_graph` 14/0；
权威全量 `lead166`（`-FixedFps 60`）= **2895 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**：
1. 中心行写死 5 时列数一过 5 就出界（列 7 的行范围会变成 −1..11）——凡是"跟列数一起变大"的几何量都必须动态化。
2. 剪枝可能整列清空：`_prune()` 只保留"起点能到 + 能到 BOSS"的节点，随机 2/3 出口下某些种子会让中间某列全军覆没；不重掷就会出现"这一关没有休息层"。
3. mock 配色表把 `REST=1` 当成精英上成金色，看图才发现（类型枚举顺序：COMBAT 0 / REST 1 / BOSS 2 / MINIGAME 3 / EVENT 4 / ELITE 5 / TREASURE 6，⛔ 追加后永远按这个顺序读）。

**刻意不做**：三 Boss（E63/E64）仍未做；第 2 大关仍走老线性关卡；`content_rooms_per_run()` 暂不参与难度/掉落缩放（只用于断言与显示）。'''

ST = '''## §130 · 2026-10-24 · 第 1 关 7 列 = 5 关 + 休息 + BOSS（D-284）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 列数 = 内容关数 + 2：第 1 关 7 列（5 关 + 休息 + BOSS），第 5 关 11 列 | `scripts/data/room_graph.gd::columns_for_stage()` |
| 2 | 列数上限 11（原写死 9） | `scripts/data/room_graph.gd::MAX_COLUMNS` |
| 3 | 中心行按列数动态 = `column_count`（原固定 5） | `room_graph.gd::center_row` / `_build_cells()` / `_row_band()` |
| 4 | 剪枝会整列清空 ⇒ 生成时最多重掷 64 次直到每列都有房间 | `room_graph.gd::_all_columns_filled()` / `generate()` |
| 5 | 一局 7 间：内容 5 关（列 1~5）+ 休息（列 6）+ BOSS（列 7）；`content_rooms_per_run()` = 列数−2 | `room_graph.gd::content_rooms_per_run()` |
| 6 | Boss 三档按本图中心行判定（静态 `boss_tier_of(row, center)` / 实例 `boss_tier_at(node)`） | `room_graph.gd` |
| 7 | 第 1 关实测：49 格位填满、剪枝后 30 间可走、一局 7 间（seed 20261024） | `.team/tools/_d284_dump.log` |
| 8 | 测试：g27 27/0、g28 14/0；权威全量 `lead166`（`-FixedFps 60`）= 2895 / 0 / PASS / EXIT=0 | `_lead166_full.log` |'''

IF = '''## §72 · 2026-10-24 · 房图列数契约（D-284）

| 项 | 契约 |
|---|---|
| 列数唯一出处 | `RoomGraph.columns_for_stage(stage)`（= 内容关数 + 2，夹 1..`MAX_COLUMNS`）；⛔ 任何地方不许再写 `4 + stage` / `5` / `7` 这类字面量 |
| 内容关数 | `RoomGraph.content_rooms_per_run()` = `column_count - 2`（休息与 BOSS 不算"关"） |
| 中心行 | `room_graph.center_row`（= `column_count`）；⛔ 不许再用常量 `CENTER_ROW` 判几何/档位 |
| BOSS 档位 | 单个节点用 `boss_tier_at(node)`；只有"给一个裸行号"时才用静态 `boss_tier_of(row, center)` |
| 每列非空 | 生成器内部重掷保证；调用方可以断言 `nodes_in_column(k)` 非空，⛔ 不要自己补房间 |
| 波次 | 仍按列号（列 1..5 = 1/2/3/3/3 波）；休息列不刷怪、BOSS 列只出 Boss |
| 老线性关卡 | 不受影响：`RoomType`/`LevelDef` 的字段没变，`Level1.legacy_def()` 仍是 11 房线性 |
| 测试 | g27 管生成器（含列数与每列非空）、g28 管活关卡（7 列 + BOSS 在末列）|'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

# NIGHT_QUESTIONS 插入
p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q75' not in s
Q = ('| Q75 | **第 1 关现在是 7 列（5 关 + 休息 + BOSS）**：内容关数沿用 `Design/19` 的 `4 + 大关序号`，'
     '所以第 2 大关是 8 列（6 关 + 休息 + BOSS）。三条自定：① 内容关数按设计表走，不按"每关都要变长"的直觉；'
     '② 7 列后每局仍是 5 个战斗类房间，随机只有列 2~5 四次；③ 休息层与 BOSS 列不参与难度列号（波次仍按列 1..5 算）。'
     '要调就是 `columns_for_stage()` 里一个常量。 |')
s = s.replace(anchor, Q + '\n' + anchor, 1)
wr(p, s, c)
print('Q75 added')
