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
    wr(p, s.rstrip('\n') + '\n\n' + text + '\n', c)
    print('appended', rel)

D = """## D-277 · 2026-10-24 · 老虎机转轮改成平滑滚动（错开停轮）

**用户 2026-10-24 原话**：「老虎机换成平滑动画现在直接切换太死板了」

**改前**（`D-273`）：`SlotScreen._process` 每 `TICK = 0.06s` 把三格的 `symbol` 直接改成
`randi() % 4` —— 画面是"每 0.06 秒跳一张图"，没有位移感，像幻灯片而不像老虎机转轮。

**改后**：转轮**连续滚动**，到点逐格减速停到目标符号上。

| # | 落点 | 做法 |
|---|---|---|
| 1 | `scripts/ui/slot_screen.gd::class Strip`（新） | 符号带：`scroll` 是已滚像素，`_draw()` 画三格（上一格探进来、正中、下一格），符号由 `posmod(base + k, 4)` 取，**滚动时画面连续** |
| 2 | `scripts/ui/slot_screen.gd::class Reel` | 外层负责裁切与边框；`setup()` 里 `clip_contents = true` + 挂 `Strip`（`PRESET_FULL_RECT`）；`begin_spin()` 设速度、`request_stop(sym)` 求"往后至少 2 格且同余"的落点、`tick(delta)` 用 `lerpf` 减速并在差 < 0.6px 时吸附 |
| 3 | `scripts/ui/slot_screen.gd::STOP_AT` | 三格错开停：`[0.55, 0.72, 0.89]` 秒（越右越晚）—— 一起停像"整排跳变"，错开才像机器 |
| 4 | `scripts/ui/slot_screen.gd::_process` | 改为"到点发停轮指令 → 每格 tick → 三格全停才结算"，不再随机换图 |
| 5 | `scripts/ui/slot_screen.gd::_finish_spin` | 不再决定符号（符号在停轮时已吸附到位），只亮金边、出结果、解锁拉杆、`_refresh()` |

**为什么必须两层（`Reel` + `Strip`）**：Godot 4 的 `Control.clip_contents` 只裁**子节点**的绘制，
不裁自己的 `_draw()`。若把滚动内容画在 `Reel` 自己身上，符号会溢出格子盖到机柜上。
所以裁切开在外层、内容画在内层子节点。

**纪律（⛔ 不许破）**
- 输赢仍是 `game.gd` 说了算：拉杆只调 `host.play_slot_machine()`，再读 `host.last_slot_result`；
  转轮只是在"演"已经定好的结果，⛔ 不允许在 UI 里再抽一次随机数。
- 规则层在**按下拉杆当帧**就落账（`slot_plays` / `run_gold` 立即变），动画只影响观看，
  不影响结算 —— `g16` 用例按 2 帧后就断言，动画不能拖住规则。
- 押注比例、成功率、次数上限仍只从 `host.SLOT_BET_PERCENT` / `host.SLOT_MAX_PLAYS` 读。
- `Reel` / `Strip` 一律 `MOUSE_FILTER_IGNORE`，否则会挡住拉杆以外的点击与焦点。

**验收**：`g16_minigame_event` 56 / 0 PASS（原用例未改一行：`LeverButton` 名字、2 帧后
`slot_plays() + 1`、金币变化、关屏解暂停都照旧）；权威全量 `lead151`（`-FixedFps 60`）=
2851 / 0 / PASS / EXIT=0，SCRIPT ERROR 0。

**踩坑**
1. `clip_contents` 只裁子节点（见上），一开始想单层 `Reel._draw()` 画滚动带，符号会漏出格子。
2. 停轮落点必须"同余且至少再走 2 格"：只往前 1 格会看起来像"刚滚起来就停住"，很假。
3. 减速用 `lerpf` 每帧逼近而非固定时长补间：帧率变化时手感一致，且吸附阈值（0.6px）保证
   最终一定停在整格上，不会留半格。

**刻意不做**：不做模糊拖影（像素画糊成一片反而差）、不做滚动音效（当前没有可用素材）、
不改机柜美术、不改任何数值。
"""

ST = """## §125 · 2026-10-24 · 老虎机转轮平滑滚动（D-277）

| # | 事实 | 出处 |
|---|---|---|
| 1 | 转轮=连续滚动，不再每 0.06s 直接换图 | `scripts/ui/slot_screen.gd::class Strip` |
| 2 | 裁切开在外层 `Reel`（`clip_contents = true`），内容画在内层 `Strip`（子节点才会被裁） | `scripts/ui/slot_screen.gd::class Reel::setup()` |
| 3 | 三格错开停：0.55 / 0.72 / 0.89 秒 | `scripts/ui/slot_screen.gd::STOP_AT` |
| 4 | 减速 `lerpf(scroll, target, delta*9)`，差 < 0.6px 吸附到整格 | `scripts/ui/slot_screen.gd::Reel::tick()` |
| 5 | 输赢与金钱仍只由 `game.gd` 决定；UI 只演结果 | `scripts/ui/slot_screen.gd::_on_pull()` / `host.last_slot_result` |
| 6 | 测试：`g16_minigame_event` 56 / 0；权威全量 `lead151` = 2851 / 0 / PASS / EXIT=0 | `_lead151_full.log` |
"""

IF = """## §66 · 2026-10-24 · 老虎机转轮动画契约（D-277）

| 项 | 契约 |
|---|---|
| 裁切 | 滚动内容必须画在 `Reel` 的**子节点**上（`Strip`），`Reel.clip_contents = true`；⛔ 不要把滚动带画在 `Reel._draw()` 里（`clip_contents` 不裁自身绘制，会溢出格子） |
| 状态 | `Strip.scroll` 是唯一位置真相（像素）；`Reel.request_stop(sym)` 求"同余且至少再走 2 格"的落点，`Reel.tick(delta)` 是唯一推进口 |
| 停轮时机 | 三格错开（`STOP_AT`），⛔ 不要改成同时停（一起跳变像假动画） |
| 结算 | 规则层在拉杆当帧落账；`_finish_spin()` 只负责亮边/出字/解锁拉杆，⛔ 不要在动画结束时再改 `slot_plays` 或 `run_gold` |
| 随机 | UI ⛔ 不得自带随机：符号由 `last_slot_result["index"]` 推出（赢=三同，输=两同一异） |
| 交互 | `Reel` / `Strip` 必须 `MOUSE_FILTER_IGNORE`，按钮名 `LeverButton` / `CloseButton` 是测试句柄，改名要同步 `g16` |
"""

Q = """| Q69 | **老虎机转轮的手感参数**（`D-277`）：滚动 13 格/秒、三格 0.55 / 0.72 / 0.89 秒停、减速系数 9、吸附阈值 0.6px —— 都是我拍的。觉得太快/太慢/停轮间隔不对说一声，改 `SPIN_CELLS_PER_SEC` / `STOP_AT` / `DECEL` 即可。 |"""

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
a = '## 三、'
assert s.count(a) == 1 and 'Q69' not in s
s = s.replace(a, Q + '\n' + a, 1)
wr(p, s, c)
print('Q69 added')
print('docs written')
