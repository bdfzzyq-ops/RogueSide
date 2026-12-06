# -*- coding: utf-8 -*-
"""D-278 文档落档：法师激光加飞行速度（可躲）"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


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
    wr(p, s.rstrip('\n') + '\n\n' + text + '\n', c)
    print('appended', rel)


D = """## D-278 · 2026-10-24 · 法师激光加飞行速度（出招后可躲）

**用户口径**：法师的激光弹道要加飞行速度 —— 现在只要出手就无法躲避。

**改前**：`scripts/combat/laser_beam.gd` 的 `LaserBeam` 一放出来就是**全长**（`beam_length()`
从 `origin` 射线到墙，最长 `range = 300`）。整段都在判，玩家只能靠提前走位躲蓄力，
一旦看到光束出来就已经晚了 —— 这是"出手即命中"，不是弹道。

**改后（5 处）**
| # | 落点 | 做法 |
|---|---|---|
| 1 | `scripts/combat/laser_beam.gd` | 新增 `var travel_speed: float = 0.0`：`0` = 瞬间全长（旧行为、死神追踪光束、测试默认都走这条），`> 0` = 头部从 `origin` 长出去 |
| 2 | `scripts/combat/laser_beam.gd::_process()` | 每帧 `_head = minf(beam_length(), _head + travel_speed * delta)`；判定与视觉都用 `live_length()` |
| 3 | `scripts/combat/laser_beam.gd::live_length() / travel_left()` | 只读出口：`live_length()` = 当前头部长度（撞墙截断），`travel_left()` = 还要飞几秒（瞬间光束恒 0） |
| 4 | `scripts/combat/laser_beam.gd::_ready()` | 首跳对齐：飞行光束的第一跳推到"头部飞到目标那里"之后（`_next_tick = range / travel_speed`），否则 t=0 那次判定打在半米长的光束上，等于白送一跳、DPS 静默砍半 |
| 5 | `scripts/actors/enemy_mage.gd` | 新 `@export var beam_travel_speed: float = 900.0`，`_fire_beam()` 里 `_beam.travel_speed = beam_travel_speed` |

**数值**：900 px/s —— 300px 射程飞 0.333s。玩家 180 px/s，0.333s 能横移 60px，
足够躲开判定半宽 5px 的光束；但站着不动照样吃满两跳（4 点）。蓄力 0.5s 的预警不变。

**验收**：`g22_reaper` 20 → **24 / 0**（新增 ④b 三项：默认 0 ⇒ 瞬间全长；`travel_speed = 200`
⇒ 出招 3 帧后头部仍短于全长且还在飞；飞满后长度到齐且 `travel_left() == 0`；外加一条源码钉子
`_beam.travel_speed = beam_travel_speed`）；`g09_shop_boss_waves` 199 / 0 无回归；
权威全量 `lead153`（`-FixedFps 60`）= **2855 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**
1. 光束位置别贴着玩家放：玩家常贴墙，位于 `player.global_position - 200` 的射线 44px 就撞墙，
   `beam_length()` 被截断 ⇒ "飞满射程"断言假红（实测整轮跑里只剩 113px）。测试要从房间中心放，
   且**断言别写死全长**（房间/掩体在整轮跑里会变），改成"`late >= full - 1` 且 `late > early * 2`"。
2. 首跳对齐不做 ⇒ 飞行光束 t=0 先在长度 0 上判一次，少一跳伤害，且没人会立刻发现。

**刻意不做**：死神（`enemy_desert_reaper`）的追踪激光**仍然瞬间全长**（`travel_speed` 保持 0）——
它是 Boss 技能、靠转向逼玩家走位，加飞行速度会变成两个机制叠加；哪天要改就是给它也写
`travel_speed` 一行。玩家自己的激光枪是普通弹丸（`bullet_speed`），不涉及。不做光束头部的
光效/音效渐变。
"""

ST = """## §126 · 2026-10-24 · 法师激光飞行速度（D-278）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 光束默认 `travel_speed = 0` ⇒ 瞬间全长（旧行为 / 死神 / 测试默认） | `scripts/combat/laser_beam.gd::travel_speed` |
| 2 | 给了速度后头部逐帧长出去，**判定与视觉都只到头部**（不是先画全长再判） | `scripts/combat/laser_beam.gd::_process()` |
| 3 | 首跳（tick）对齐到"头部飞到目标"，否则 t=0 在白送一跳、DPS 静默砍半 | `scripts/combat/laser_beam.gd::_ready()` |
| 4 | 只读出口 `live_length()` / `travel_left()`（测试与 UI 用，⛔ 别读私有 `_head`） | `scripts/combat/laser_beam.gd` |
| 5 | 法师 `beam_travel_speed = 900`（300px / 0.333s），接线在 `_fire_beam()` | `scripts/actors/enemy_mage.gd` |
| 6 | 死神追踪光束仍瞬间全长（`travel_speed` 不写 = 0） | `scripts/actors/enemy_desert_reaper.gd` |
| 7 | 测试 `g22_reaper` 24/0、`g09_shop_boss_waves` 199/0；权威全量 `lead153` = 2855 / 0 / PASS / EXIT=0 | `_lead153_full.log` |
"""

IF = """## §67 · 2026-10-24 · 光束飞行速度契约（D-278）

| 项 | 契约 |
|---|---|
| 字段 | `LaserBeam.travel_speed: float = 0.0`。`0` = 瞬间全长（逐位等价改动前）；`> 0` = 头部飞行 px/s |
| 唯一写者 | 开火方（`EnemyMage._fire_beam()` 写 `_beam.travel_speed = beam_travel_speed`）。⛔ 别在 `LaserBeam` 里按来源类型猜速度 |
| 判定 | 只看 `live_length()` 那一段：`along ∈ [0, live_length()]`。⛔ 不许用 `beam_length()`（全长）判断——那是撞墙截断，不是"已经飞到" |
| 视觉 | 线的长度同样用 `live_length()`。⛔ 别"先画全长、再靠 alpha 遮"——玩家看到的就是判定的范围（`D-28`：判定 ≤ 视觉） |
| 首跳 | `travel_speed > 0` 时 `_next_tick` 必须推到 `range / travel_speed`，否则 t=0 打空一跳 |
| 只读出口 | `live_length()` / `travel_left()`；测试 ⛔ 别碰 `_head` |
| 玩家侧 | 不适用：玩家激光枪是普通弹丸（`WeaponData.bullet_speed`），⛔ 别把光束机制套到枪上 |
| 死神 | 保持 `travel_speed = 0`（Boss 靠转向施压）。要改成飞行就写一行，并把 `g22` 的"默认瞬间"断言改成读 `travel_left()` |
"""

Q = "| Q70 | **法师激光的飞行速度**（`D-278`）：300px 射程飞 0.333s（900 px/s），站着不动仍吃满两跳、横移 60px 就能躲。死神追踪光束仍瞬间全长（它是 Boss 机制，不叠加）。觉得太快/太慢说一声，改 `EnemyMage.beam_travel_speed` 一个常量。 |"

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q70' not in s
s = s.replace(anchor, Q + '\n' + anchor, 1)
wr(p, s, c)
print('Q70 added')
print('docs written')
