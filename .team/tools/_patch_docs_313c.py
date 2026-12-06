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

D = '''## D-313c · 2026-10-25 · 祭祀法杖喷火视觉 + 毒降到 0.25/s/层

用户 2026-10-25：「攻击的方式对了，但是视觉效果不是我想象中的喷火的感觉」「每层毒还是 0.25/s 伤害吧现在太高了」。

**改前**：`MistCone._draw()` 是一块**静态均匀扇形**（单个多边形 + 圆弧边 + 26 个不动的小圆点），且只在每次结算（0.25s）时才 `queue_redraw()` ⇒ 看起来像"贴在地上一块半透明胶"，没有喷射感。毒走整数通道 1/s/层、满 3 层 = 3 HP/s。

**改后**（3 处）：
1. `scripts/combat/mist_cone.gd::_physics_process()` —— 改成**每帧** `queue_redraw()`（原来只在结算时重画；喷流要动就必须每帧画）。
2. `scripts/combat/mist_cone.gd::_draw()` 重写为"喷火"三层结构：
   - 底雾：14 段梯形，近浓远淡（`alpha = 0.20 × (1 − t·0.85)`），给出"从枪口往外出"的方向感；
   - 枪口亮核：短亮锥（`radius × 0.22`、半角 `half × 0.55`），亮度按 `sin(_time × 26)` 抖动（flicker）；
   - 喷流：5 条 lane × 7 个雾团，相位按 `fmod(_time × 1.6 + j × 0.37, 1)` 错开，雾团沿半径往外冲（`dist = radius × (0.12 + 0.88·u)`）、横向摆动 `sin(_time × 18 + …) × 0.06`、末端变小变淡（半径 `1.6 + 3·(1−u)`、透明度 `0.42·(1−0.8u)`）。
   - ⛔ 全部用 `_time` 驱动、确定性：**不用 rng**，否则每帧重画会闪烁（老坑）。
3. `scripts/data/weapon_library.gd::_goblin_shaman_staff()` —— 毒改小数通道：`poison_dps = 0`、`poison_frac = 0.25`（每层 0.25 HP/s ⇒ 走 `DotSource` 的分数池，累计到 1 点才扣；满 3 层 = 0.75 HP/s）。

**为什么毒要回到小数通道**：`poison_dps` 是 `int`，写 0.25 会静默截断成 0（毒在但一滴血不掉、也不报错）。0.25 只能走 `poison_frac` → `DotSource.damage_frac_per_tick` 分数池（`D-309` 同一条路）。代价：单层一秒只掉 1/4 点，头顶角标要累计到 1 点才弹字。

**验收**：`g10_wiring_loot` 720 / 0 PASS（① 断言改成 `poison_dps == 0 and is_equal_approx(poison_frac, 0.25) and poison_ticks == 3`）；权威全量 `lead196`（`-FixedFps 60`）= **3018 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**：① 视觉要动就必须每帧 `queue_redraw()`，只在结算时重画会渲成静帧；② 喷流别用 `randf()` —— 每帧重画会闪成噪点，必须用 `_time` 的正弦/取模做确定性相位；③ `MistCone._draw()` 是文件最后一个函数，按 `'\\nfunc '` 找尾部会抛 `ValueError: substring not found`，得直接切到文末。

**刻意不做**：没做带贴图的粒子（现全是 `draw_circle`/多边形，零素材）；没做伤害距离衰减；没加"被雾罩住"的敌人染色。'''

ST = '''## §131y · 2026-10-25 · 祭祀法杖喷火视觉 + 毒 0.25/s（D-313c）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 喷流"动"起来 = 每帧重画（不是只在结算时） | `scripts/combat/mist_cone.gd::_physics_process()` |
| 2 | 三层结构：底雾（近浓远淡 14 段）+ 枪口亮核（`sin(_time×26)` 抖）+ 5 lane × 7 雾团外冲 | `scripts/combat/mist_cone.gd::_draw()` |
| 3 | 全部 `_time` 驱动、确定性；⛔ 不用 rng（每帧重画会闪） | 同上 |
| 4 | 毒改小数池：`poison_dps = 0` / `poison_frac = 0.25`（每层 0.25 HP/s，满 3 层 0.75） | `scripts/data/weapon_library.gd::_goblin_shaman_staff()` |
| 5 | 断言同步：`poison_dps == 0 and poison_frac ≈ 0.25 and ticks == 3` | `tests/groups/g10_wiring_loot.gd::_test_shaman_slow_and_crowd()` |
| 6 | `g10` 720 / 0；权威全量 `lead196`（`-FixedFps 60`）= 3018 / 0 / PASS / EXIT=0 | `_lead196_full.log` |'''

IF = '''## §95 · 2026-10-25 · 喷火视觉 + 毒小数通道契约（D-313c）

| 项 | 契约 |
|---|---|
| 每帧重画 | 喷流类视觉效果必须在 `_physics_process()` 里**每帧** `queue_redraw()`；⛔ 不要只在伤害结算时重画（会渲成静帧） |
| 确定性动画 | 相位/摆动/闪烁只能用 `_time` 的正弦与 `fmod`；⛔ 禁止 `randf()`（每帧重画 ⇒ 闪烁噪点） |
| 分层 | 喷火视觉固定三层：底雾（近浓远淡）+ 枪口亮核（短亮锥 + flicker）+ 多条 lane 的雾团外冲；⛔ 不要退回"单个多边形 + 圆弧" |
| 毒通道 | 每跳 < 1 点 ⇒ 只能走 `poison_frac` + `DotSource.damage_frac_per_tick`，且 `poison_dps` 必须为 0；⛔ 不要把 0.25 写进 `int` 通道（静默截断成 0） |
| 数值出处 | 半径/张角/间隔仍只在 `WeaponData.cone_*`；MistCone 不持武器数值 |
| 测试 | `g10_wiring_loot::_test_shaman_slow_and_crowd()` 钉 `poison_dps == 0`、`poison_frac ≈ 0.25`、`poison_ticks == 3` |'''

Q = '| Q95 | **`D-313c` 三条自定口径**：① 喷流用 5 lane × 7 雾团 + 枪口亮核（不是粒子贴图，零素材）；② 毒改小数池 0.25/s/层（满 3 层 0.75 HP/s，头顶角标要累计到 1 点才弹字）；③ 毒数字仍走旧显示规则不做特殊化。觉得哪条要改说一声。 |'

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q95' not in s
s = s.replace(anchor, Q + '\n\n' + anchor, 1)
wr(p, s, c)
print('Q95 added')
