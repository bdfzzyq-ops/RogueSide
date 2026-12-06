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

D = '''## D-313d · 2026-10-25 · 毒雾去掉多边形轮廓，只由圆形雾团组成

用户 2026-10-25：「去掉梯形轮廓，增多圆形数量就对了」。

**改前**（`D-313c`）：三层里有两层是**多边形**——底雾是 14 段梯形拼出来的整块扇形，枪口是 9 点多边形亮锥。虽然近浓远淡做了，但边缘是直线，一眼能看出"扇形边框"，像贴纸而不是雾。

**改后**（`scripts/combat/mist_cone.gd::_draw()` 全量重写）：
- ⛔ **不再有任何多边形**（`draw_colored_polygon` 全部删除），整片雾只由 `draw_circle` 组成。
- 喷流主体：**9 条 lane × 14 团**（原 5 × 7）。每条 lane 相位错开（`fmod(_time * 1.7 + j * 0.211, 1)`），雾团沿半径往外冲；横向摆动 `sin(_time * 16 + i * 1.3 + j * 2.1) * 0.075 * (1 - u)`（越靠枪口摆得越明显，远处拉直）。
- 每团画两层：亮层 `GOBLIN_Y_HI` 半径 `1.4 + 3.6(1-u)`、透明度 `0.30(1-0.82u)`，再叠一个 `0.45×` 的暗芯 `GOBLIN_Y_MID` ⇒ 雾团有厚度，不是一片死亮。
- 枪口：**12 个小圆**（原亮锥的位置）替代多边形，半径 `2.6~4.0`，亮度按 `sin(_time * 26)` 抖 ⇒ 根部看得出是"喷出来"而不是"一块尖角"。
- 仍然全部由 `_time` 驱动、确定性，⛔ 不用 rng（每帧重画会闪）。

**验收**：`g10_wiring_loot` 720 / 0 PASS（这次纯视觉改动不涉及断言）；权威全量 `lead197`（`-FixedFps 60`）= **3018 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**：① 想"雾感"就必须放弃多边形填充——直线边缘在 2× 放大下非常显眼；② 圆数一多就不能只画一层亮色，否则整片糊成一团亮绿，必须有暗芯做层次；③ `MistCone._draw()` 是文件最后一个函数，整体重写要切到文末（`s.index('\\nfunc ')` 会抛 `ValueError`）。

**刻意不做**：没换成粒子/贴图（仍是 `draw_circle`，零素材）；没做距离伤害衰减。'''

ST = '''## §131z · 2026-10-25 · 毒雾"只有圆"（D-313d）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 毒雾视觉里**没有任何多边形**，全由 `draw_circle` 组成 | `scripts/combat/mist_cone.gd::_draw()` |
| 2 | 喷流 9 lane × 14 团（相位错开外冲 + 横向正弦摆动） | 同上 |
| 3 | 每团两层（亮层 `GOBLIN_Y_HI` + `0.45×` 暗芯 `GOBLIN_Y_MID`）做厚度 | 同上 |
| 4 | 枪口 12 个小圆代替亮锥，亮度 `sin(_time×26)` 抖 | 同上 |
| 5 | 仍每帧重画 + 确定性（⛔ rng） | `scripts/combat/mist_cone.gd::_physics_process()` |
| 6 | `g10` 720 / 0；权威全量 `lead197`（`-FixedFps 60`）= 3018 / 0 / PASS / EXIT=0 | `_lead197_full.log` |'''

IF = '''## §96 · 2026-10-25 · 毒雾绘制契约（D-313d 修订 D-313c）

| 项 | 契约 |
|---|---|
| 只用圆 | 毒雾的视觉**只允许** `draw_circle`；⛔ 禁止 `draw_colored_polygon` / `draw_arc` 描边（多边形直线边缘会露出"扇形边框"） |
| 密度 | 喷流 ≥ 9 lane × 14 团、枪口 ≥ 12 团；改少会退回"贴纸感" |
| 层次 | 每个雾团必须两层（亮 + 暗芯），⛔ 单层亮色会糊成一片 |
| 动画 | 相位/摆动/闪烁只用 `_time` 的正弦与 `fmod`；⛔ 禁止 `randf()` |
| 重画 | 每帧 `queue_redraw()`（见 `§95`） |
| 数值出处 | 半径/张角/结算间隔仍只在 `WeaponData.cone_*` |'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q96' not in s
Q = '| Q96 | **`D-313d` 两条自定口径**：① 雾只由圆形组成、不再有扇形描边/梯形底雾；② 密度定为 9 lane × 14 团 + 枪口 12 团（再想更浓/更稀就调这两个数）。觉得哪条要改说一声。 |'
s = s.replace(anchor, Q + '\n\n' + anchor, 1)
wr(p, s, c)
print('Q96 added')
