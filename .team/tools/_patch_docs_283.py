import io, os
ROOT = r'D:\Project\Game'
def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c
def wr(p, s, c):
    if c: s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
def app(rel, text):
    p, s, c = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text + '\n'
    wr(p, s, c); print('appended', rel)

D283 = '''## D-283 · 2026-10-24 · 第 1 关换成房图（C1/C2/C3/C4 落地）· 老线性关卡降级为测试夹具

用户裁决（2026-10-24，回应 `D-279` 的四处冲突）：C1 按 design（E51 侧三角房图）、C2 锻造挪进休息房 + 宝箱房单独增加、C3 按 design（E82 中间列按权重抽）、C4 已走过的保留显示。

**改前**：第 1 关是手写 11 房单链（`0→1→(2|3|4)→5→6→7→8→9→10`），`room_index` 线性递增，`boss_room_index = 10`，51 槽编成 28/13/5/5 靠"整关波次表 + 起始偏移"累加。

**改后**：第 1 关由 `RoomGraph.generate()` 生成（5 列一局走 5 间），`room_index` 变成图节点号。

| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/data/room_graph.gd` | 生成器（`D-280`/`D-281` 已完成）：三角格位、每房 2 个出口（上/前/下三选二）、双向剪枝、按权重分类型、`edge_kinds` 与 `links` 平行 |
| 2 | `scripts/data/level1.gd::get_def()` | 改成房图数据（`rng.seed = 20261024`，`columns_for_stage(1) = 5`）；`elite_room_index = -1`（精英变节点类型）；`boss_room_index` = 最后一列第一个节点 |
| 3 | `scripts/data/level1.gd::legacy_def()`（新） | 老 11 房线性关卡原样保留，id `level1_legacy`，**只给测试/回退用**：⛔ 不是"第 1 关" |
| 4 | `scripts/data/level_def.gd` | 新增 `room_column` / `room_row` / `room_edge_dirs` + `column_of_node()` / `row_of_node()` / `nodes_in_column()` / `edge_dirs_of()` / `is_graph_level()`；`clone()` 深拷贝 |
| 5 | `scripts/level/game.gd::debug_level_override`（新，测试缝） | 非 null 时 `_layout_for_stage()` 直接返回它的克隆；`tests/auto_test.gd` 每组开头清空 ⇒ ⛔ 正式流程绝不设它 |
| 6 | `scripts/level/game.gd::_build_graph_walls()` | 三面墙按 `edge_dirs_of()` 开门：上墙=楼梯、右墙=门、下墙=隧道；`_door_targets()` 走 `next_room_options()` |
| 7 | `scripts/level/game.gd::_build_graph_room_waves()` / `_graph_wave_count` | 波次按**列**生成（列 1~2 各 1/2 波，列 ≥3 为 3 波），不再"整关表 + 偏移" |
| 8 | `scripts/level/game.gd::in_boss_room()` | 房图关卡按 `RoomType.Kind.BOSS` 判定（不再只比 `boss_room_index`）；`_elite_room_list()` 扫全图所有 ELITE 节点 |
| 9 | `scripts/level/game.gd::_build_treasure_room()`（新） | C2 的宝箱房：`_build_quiet_room("宝箱房…", CHEST, …)`，一只怪不刷、进房即开门 |
| 10 | `scripts/level/game.gd::_visited_rooms` + `_room_map_columns()` | C4：换房时 append 房号，`_room_map_columns()` 把走过的每一间作为**单格列**前置 ⇒ HUD 老的 `ci < cur_col` 变暗分支自然生效（`MAP_DIM_ALPHA = 0.35`） |
| 11 | `scripts/level/game.gd::rooms_reached()` | 改成 `_rooms_before_stage + room_index`，`_advance_stage()` 累加、`_start_run()` 清零 —— ⛔ 不再反查 `Levels.for_stage(s)`（测试缝下官方表与实际关卡不是同一份） |
| 12 | `tests/groups/g28_live_graph.gd`（新） | 14 项：活关卡是房图、列数 5、边只往右、末列全 BOSS、倒数第二列全 REST、起始房 COMBAT、存在 TREASURE、起始房 2 出口、`_visited_rooms` 是 C4 数据源（源码钉）、房图第一列是走过的起点、`MAP_DIM_ALPHA == 0.35` |

**为什么老线性关卡不删**：第 2 关还没迁；`g11_level_data` 等约 30 条断言钉的是"老线性布局契约"（11 房、51 槽、单链右墙 1 扇门）。删掉等于把"两种布局都正确"变成"只剩新布局"，回归覆盖反而变薄。⇒ 用测试缝 `debug_level_override = Level1.legacy_def()` 让那批组继续验老契约，新房图契约由 `g27`（生成器）+ `g28`（活关卡）覆盖。这条已是既定范式：**"布局契约"与"生成器契约"分开测**。

**自定口径（记 Q74）**
1. 宝箱房同时保留了休息层的那个箱子（用户说"单独再增加"，没说从休息层删）；若要去重，删 `_spawn_interactables()` 里 CHEST 那一条即可。
2. 恶魔房规则（`D-281`）：第 3 列起、且**上一列出现过精英房**才成立 —— E43 原文只说"精英房之后"，图上无法保证同一路径上必然有精英。
3. 宝箱保底**按列**（每中间列 ≥1 个宝箱房），不保证一局必遇（受选路影响）。
4. 老线性关卡 id 定为 `level1_legacy`。

**刻意不做**：三 Boss（E63/E64，`boss_tier_of()` 已能判上/中/下，实际仍共用一个 Boss 类型）；第 2 关迁房图；上/下墙门美术（先用同一种门贴图，`Q73`）。

**验收**：`g27_room_graph` 25/0、`g28_live_graph` 14/0、`g11_level_data` 137/0（老契约）；权威全量 `lead165`（`-FixedFps 60`）= **2893 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**
1. 改 `level1` 数据但没接 `game.gd` 的那几处判定 ⇒ 全量一次挂 113 项，且大量是"换弹被打断""相机没归零"这种**次生失败**（`_next_room()` 提前 return 导致根本没换房）。先让玩法层认识新数据，再切数据。
2. `_clear_room()` 里忘了重置 `_room_hp_drop` ⇒ 友好房间（休息/小游戏/事件/宝箱）走 `_build_quiet_room()` 提前 return，永远走不到普通房那段复位 ⇒ "完美通关"标记带进新房间（g15 一条红）。
3. 测试里直接 `main._next_room(target)` 会真的重建房间，在测试上下文里静默崩掉（**没有堆栈**，且 harness 仍报 `RESULT: PASS`）⇒ 换房语义只能走"源码钉 + 手动置 `_visited_rooms`"，⛔ 别在测试里跑真实换房。
4. 引用基线必须带 `-FixedFps 60`。'''

ST = '''## §129 · 2026-10-24 · 第 1 关 = 侧三角房图（D-283）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 第 1 关是 `RoomGraph` 生成图（5 列，一局走 5 间）；老 11 房线性关卡保留为 `level1_legacy`，只给测试/回退 | `scripts/data/level1.gd::get_def()` / `::legacy_def()` |
| 2 | 房图数据挂在 `LevelDef.room_column / room_row / room_edge_dirs`；`is_graph_level()` 区分两种关卡 | `scripts/data/level_def.gd` |
| 3 | 三面墙开门：上墙=楼梯、右墙=门、下墙=隧道 | `scripts/level/game.gd::_build_graph_walls()`、`RoomGraph.EDGE_*` |
| 4 | 波次按列生成（列 1~2 = 1/2 波，列 ≥3 = 3 波），不再"整关表 + 起始偏移" | `scripts/level/game.gd::_build_graph_room_waves()` |
| 5 | Boss 按 `RoomType.Kind.BOSS` 判定；精英是节点类型（可以有多个） | `scripts/level/game.gd::in_boss_room()` / `_elite_room_list()` |
| 6 | 宝箱房是独立节点类型（C2），一只怪不刷、进房即开门 | `scripts/level/game.gd::_build_treasure_room()` |
| 7 | 小地图显示走过的房间（C4）：走过的每间作为单格列前置，靠 HUD 既有变暗分支 | `scripts/level/game.gd::_visited_rooms` / `_room_map_columns()` |
| 8 | 测试缝 `debug_level_override`：非 null 时 `_layout_for_stage()` 返回它的克隆，测试组开头清空 | `scripts/level/game.gd::debug_level_override`、`tests/auto_test.gd` |
| 9 | 验收：g27 25/0、g28 14/0、g11 137/0；权威 `lead165`（`-FixedFps 60`）= 2893 / 0 / PASS / EXIT=0 | `_lead165_full.log` |'''

IF = '''## §71 · 2026-10-24 · 房图关卡契约（D-283）

| 项 | 契约 |
|---|---|
| 关卡两种形态 | `LevelDef.is_graph_level()` 为真 = 房图关卡（第 1 关）；为空 = 老线性关卡（第 2 关、`level1_legacy`）。⛔ 任何按 `room_index + 1` 推下一间/推列号的代码都算过期 |
| 下一间 | 只走 `next_room_options()` / 门的 `target_room`；⛔ 不许 `room_index + 1` |
| 列/行 | 只从 `LevelDef.column_of_node()` / `row_of_node()` / `nodes_in_column()` 取；⛔ 不许用 `room_index / N` 反推 |
| 门的朝向 | 只从 `LevelDef.edge_dirs_of()` 取，方向常量只从 `RoomGraph.EDGE_UP / EDGE_FORWARD / EDGE_DOWN` 取（0/1/2） |
| Boss 判定 | 用 `in_boss_room()`（房图按 kind，老关卡按 `boss_room_index`）；⛔ 不要新写 `room_index == current_level.boss_room_index` |
| 精英 | 房图关卡：`RoomType.Kind.ELITE` 节点，可能有多个 ⇒ 用 `_elite_room_list()`；老关卡仍用 `elite_room_index` |
| 宝箱房 | `RoomType.Kind.TREASURE` ⇒ 走 `_build_treasure_room()`：不刷怪、`enemies_alive = 0`、进房即开门 |
| 友好房间复位 | 任何"进房就该清掉"的按房状态（如 `_room_hp_drop`）必须写在 `_clear_room()` 里 —— ⛔ 只写在普通房那段（友好房间会提前 return 跳过） |
| 测试缝 | `debug_level_override` 只许测试设；`tests/auto_test.gd` 每组开头置 null。⛔ 正式流程禁止读它 |
| 测试分工 | 生成器契约 → `g27_room_graph`；活关卡契约 → `g28_live_graph`；老线性布局契约 → `g11_level_data` + 各组的 `debug_level_override = Level1.legacy_def()`。⛔ 别在测试里调 `_next_room()`（会真建房并在测试上下文静默崩，且 harness 仍报 PASS） |'''

Q = '''| Q74 | **`D-283` 房图落地时我自己定的四条口径**：①宝箱房加上后，休息层那个箱子**还留着**（你说"单独再增加"，没说从休息层删）②恶魔房 = 第 3 列起 + 上一列出现过精英房（E43 只说"精英房之后"，图上无法保证同路径必然有）③宝箱保底按**列**（每中间列 ≥1），不保证一局必遇 ④老线性关卡 id 定为 `level1_legacy`。哪条不对说一声，改一处即可。 |'''

app('.team/DECISIONS.md', D283)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)
p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q74' not in s
s = s.replace(anchor, Q + '\n\n' + anchor, 1)
wr(p, s, c); print('Q74 added')
print('docs written')
