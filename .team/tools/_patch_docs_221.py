import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def p(rel):
    return ROOT + os.sep + rel

def app(rel, text):
    s = io.open(p(rel), encoding='utf-8', newline='\n').read()
    s = s.rstrip('\n') + '\n\n' + text.rstrip('\n') + '\n'
    io.open(p(rel), 'w', encoding='utf-8', newline='\n').write(s)
    print('appended', rel)

D221 = '''## D-221 · 2026-10-20 · 恶魔房改成**概率出现**（不再必定出现）

**用户口径（原话）**：2026-10-20「恶魔房是概率出现而非必定出现」。

### 为什么这样实现：跳边不跳点
`Design/03 03-005`（E43）只说「恶魔设施只出现在精英房之后」，没给概率。第 1 关原布局是
`0 → 1 → [2,3,4] → 5(精英) → 6(事件/恶魔) → 7(战斗) → 8(小游戏) → 9(休息) → 10(Boss)`。

三种做法里选了**只改一条边**（`5 —— 6` 换成 `5 —— 7`）：
- ⛔ 改成"把房 6 换成战斗房"：房间数 / 编成槽位（51 槽、28/13/5/5）全变，钉死这些的测试一大片要改，而且"恶魔房"这个概念就从数据里消失了；
- ⛔ 改成"空事件房"：玩家白走一间，还会以为遇到 bug；
- ✅ 跳边：房号、`boss_room_index`、`wave_counts`、`combat_room_indices()` 一律不动 ⇒ 波次起点累加与编成统计零影响；事件房留在 `room_types` 里**但不可达**（`_room_map_columns()` 是从当前房 BFS，走不到就不画，所以房图也不会冒出个到不了的事件格）。

### 落地
| # | 位置 | 内容 |
| --- | --- | --- |
| 1 | `scripts/level/game.gd:2665` | `const DEMON_ROOM_CHANCE: float = 0.35`（设计没给概率 ⇒ 我先定 0.35，见 `Q30`） |
| 2 | `scripts/level/game.gd:344` | `var demon_chance_override: float = -1.0` 测试缝：`<0` 正常掷、`0.0` 永不、`1.0` 必定 |
| 3 | `scripts/level/game.gd:1780` | 新 `_layout_for_stage(stage)`：`Levels.for_stage(stage).clone()` 后再掷概率，掷不到就 `_skip_event_room()` |
| 4 | `scripts/level/game.gd` | 新 `_skip_event_room(lv)`：找 EVENT 房号 `ev`，把所有指向 `ev` 的边（int 与 `Array` 分支两种形态）改指 `next_room_options(ev)`；`ev` 是终点就改成 `-1` |
| 5 | `scripts/level/game.gd:1858` / `:3964` | `_start_run()` 与 `_advance_stage()` 都改调 `_layout_for_stage()`（⛔ 不能再用 `Levels.for_stage()` 直接赋值） |
| 6 | `tests/auto_test.gd:71` 一带 | 全量测试固定 `main.demon_chance_override = 1.0`（老用例都假设房 6 = 事件房；不钉死会随机红） |
| 7 | `tests/groups/g16_minigame_event.gd` | 新 `_test_demon_room_chance()` 6 项：常量 ∈ (0,1)；override 0 ⇒ `next_room_options(5) == [7]`、房 6 不可达、其余房号不变；override 1 ⇒ `== [6]`、原型未被污染 |

### 为什么必须 `clone()`
`Levels.for_stage()` 返回的是**缓存的同一份** `LevelDef`。跳过恶魔房要改 `room_links` ⇒ 直接改会漏到下一局（甚至漏进 `Level1.get_def()` 深比较测试）。`LevelDef.clone()` 里 `room_links` 是 `duplicate(true)`、`room_types`/`wave_counts`/`enemy_roster` 是 `duplicate()`，够用。

### 验收
`g16` 42 → **48 项 0 失败**；`g11` 132/0（身份断言改成内容断言，见踩坑）；`g14` 129/0、`g18` 21/0、`g09` 192/0、`g22` 20/0；权威全量 **`lead91`（`-FixedFps 60`）= 2476 / 0 / PASS / EXIT=0**。

### 踩坑
1. `Array[int]` 与字面量 `[7]` 不能写成 `x == [7] as Array[int]` —— `as` 的优先级会把整条表达式搅成 `Invalid cast. Cannot convert from "bool" to "Array[int]"`。比较房间号数组统一走 `_same_ints()`。
2. `g11` 原来钉的是「`main.current_level` 就是 `Level1.get_def()` 这**一份**」；`D-221` 起每局是 clone ⇒ 该断言改成比内容（`id` / `room_types` / `wave_counts`），否则每跑必红。
3. 测试不钉 `demon_chance_override` 就会随机红：掷不到恶魔房时房 6 不在路径上，所有按「房 6 = 事件房」写的用例都会挂。

**⛔ 刻意不做**：概率按大关递增（设计没提）；`房间图 UI` 上标注"这局有/没有恶魔房"（走不到就不画，已经等于没有）。
'''

STATE76 = '''## §76 · 2026-10-20 · 恶魔房概率出现（D-221）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 恶魔房（EVENT）不再必定出现：`DEMON_ROOM_CHANCE = 0.35`，每局起跑时掷一次 | `scripts/level/game.gd:2665` |
| 2 | 实现是**跳边不跳点**：掷不到就把 `5 —— 6` 改成 `5 —— 7`，房号 / Boss 号 / 波数 / 编成槽位一律不动 | `_skip_event_room()` |
| 3 | 每局的关卡数据是 `Levels.for_stage(stage).clone()`（⛔ 不能直接改原型，否则漏到下一局） | `_layout_for_stage()` |
| 4 | 测试缝 `demon_chance_override`：`<0` 正常掷 / `0.0` 永不 / `1.0` 必定；全量测试固定在 `1.0` | `tests/auto_test.gd` |
| 5 | 测试：`g16` 48/0（含 6 项概率用例）、`g11` 132/0（身份断言改内容断言）；权威全量 **`lead91`（`-FixedFps 60`）= 2476 / 0 / PASS / EXIT=0** | `_lead91_full.log` |
| 6 | 概率 0.35 是自定值（设计只写"精英房之后"没给概率）⇒ `Q30` 待用户拍板 | `.team/NIGHT_QUESTIONS.md` |
'''

IFACE22 = '''## §22 · 2026-10-20 · 关卡实例与恶魔房概率契约（D-221）

| 项 | 契约 |
| --- | --- |
| 关卡数据来源 | 每局/每次续关必须是 `GameController._layout_for_stage(stage)` 给的**实例**；`Levels.for_stage(stage)` 返回的是缓存原型，只读 |
| ⛔ 禁止 | 直接 `current_level = Levels.for_stage(stage)`（会跳过恶魔房掷点，且后续改边会污染原型） |
| ⛔ 禁止 | 修改 `Levels.for_stage()` / `Level1.get_def()` / `Level2.get_def()` 返回对象的 `room_links`（要用先 `clone()`） |
| 概率 | `DEMON_ROOM_CHANCE`（默认 0.35）；`demon_chance_override < 0` 才真掷，测试要显式钉 0/1 |
| 跳过规则 | 掷不到 ⇒ 所有指向 EVENT 房间号的边改指 `next_room_options(EVENT)`；EVENT 是终点则置 `-1`。房号、`boss_room_index`、`wave_counts`、`combat_room_indices()` 不变 |
| 房图 | 不可达的 EVENT 房不会被画（`_room_map_columns()` 从当前房 BFS）⇒ 无需 UI 特判 |
'''

app('.team/DECISIONS.md', D221)
app('.team/STATE.md', STATE76)
app('.team/INTERFACE.md', IFACE22)

q30 = '| Q30 | **恶魔房概率**（`D-221`）：设计只说"精英房之后"，没给概率 ⇒ 我先定 **35%**（`DEMON_ROOM_CHANCE`）。要改就直接改这个常量；要不要按大关递增（第 1 关 35% → 后面更高）也一并说。 |\n'
rel = '.team/NIGHT_QUESTIONS.md'
s = io.open(p(rel), encoding='utf-8', newline='\n').read()
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q30' not in s
s = s.replace(anchor, q30 + anchor)
io.open(p(rel), 'w', encoding='utf-8', newline='\n').write(s)
print('patched NIGHT_QUESTIONS')
print('docs written')
