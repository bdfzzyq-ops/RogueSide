# -*- coding: utf-8 -*-
import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), ('\r\n' in s)

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

D = '''## D-286 · 2026-10-24 · 地面掉落武器：鼠标悬停显示信息

用户原话（2026-10-24）：「掉落在地上的武器在鼠标悬停时也应当显示信息」。

改前：地面武器只有贴图上那行名字（`WeaponPickup._draw()` 的 `display_name()`），数值要捡起来进背包/开详情才看得到；**"这把值不值得捡"是地面阶段就要做的决定**。菜单层的悬停说明（`D-256`）挂不到世界里的节点上。

| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/level/game.gd` | 新 `const GROUND_TIP_RADIUS := 20.0`（图标 24×24 给一点宽容度）；新 `ground_tip_lines_at(world_pos) -> Array[String]` 在 `entities` 里找半径内最近的 `WeaponPickup`（必须有 `weapon`），命中就返回 `WeaponLibrary.stat_lines()` 的前 8 行（地面提示只给关键几行，不是整页） |
| 2 | `scripts/level/game.gd::_process()` | 每帧在 `_sync_run_stats()` 后调 `_update_ground_tip()`：暂停中或没有玩家 ⇒ 清掉；否则拿 `get_global_mouse_position()` 查、命中就 `hud.set_ground_tip(lines, get_viewport().get_mouse_position())` |
| 3 | `scripts/ui/hud.gd` | 新 `_ground_tip` / `_ground_tip_pos` + `set_ground_tip()` / `clear_ground_tip()` / `ground_tip_lines()` / `ground_tip_visible()`；`_on_status_draw()` 首行调 `_draw_ground_tip()` |
| 4 | `scripts/ui/hud.gd::_draw_ground_tip()` | 半透明底板（`Palette.BG` α0.92）+ 1px `OUTLINE` 描边；首行 `HIT_WHITE`、其余 `TERRAIN_LIGHT`；框贴在光标右侧 14px、垂直居中，**夹在 640×360 视口内**（贴边不跑出去） |
| 5 | `tests/groups/g10_wiring_loot.gd` | 新 `_test_ground_weapon_tip()`：命中⇒有说明行且首行含武器名；离远 120px⇒空；HUD 设置后可见、清掉后不可见；两条接线钉子（`_process` 里每帧刷新 + HUD 真的画） |

口径：
- **屏幕坐标**由调用方给（`get_viewport().get_mouse_position()`），HUD 里⛔ 不做世界→屏幕换算；命中判定用 `get_global_mouse_position()`。
- 数据唯一出处仍是 `WeaponLibrary.stat_lines()`，⛔ 不在 HUD/Game 里另拼属性文字。
- 暂停/菜单打开时清空 —— 那些层自己会画提示，混在一起会挡 UI。
- 只做**地面武器**；地面装备/金币/材料暂无悬停（装备的属性行更复杂，按需再加，见 Q77）。

刻意不做：不做选中高亮/描边；不做"按住比较当前武器"（背包详情里已有 compare）；不做延迟出现（hover 立即出现，24px 目标本来就小）。

验收：`g10_wiring_loot` 667 → **674 / 0**（7 项）；权威全量 `lead168`（`-FixedFps 60`）= **2908 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

踩坑：① HUD 的绘制入口是 `_status` 的 `draw` 信号（`_on_status_draw`），提示必须画在那里，⛔ 不要在 `_draw()` 里另开一层；② `WeaponPickup.weapon` 可能为 null（只按 id 临时建的）⇒ 判定前必须判空，否则悬停直接崩；③ 提示框位置要 `clampf` 进视口，否则贴右/下边缘时整框画出屏幕。
'''

ST = '''## §131b · 2026-10-24 · 地面武器悬停说明（D-286）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 悬停判定半径 20px，命中取最近的一把 | `game.gd::GROUND_TIP_RADIUS` |
| 2 | 说明行 = `WeaponLibrary.stat_lines()` 前 8 行（单一出处，⛔ 不另拼） | `game.gd::ground_tip_lines_at()` |
| 3 | 每帧刷新；暂停或没有玩家 ⇒ 清空 | `game.gd::_update_ground_tip()`（`_process` 内） |
| 4 | 绘制在 HUD 的状态层，半透明底板 + 首行高亮，框夹在视口内 | `hud.gd::_draw_ground_tip()` |
| 5 | 公开入口 `set_ground_tip()` / `clear_ground_tip()`，断言钩子 `ground_tip_lines()` / `ground_tip_visible()` | `hud.gd` |
| 6 | 测试 `g10_wiring_loot` 667 → 674 / 0；权威全量 `lead168`（`-FixedFps 60`）= 2908 / 0 / PASS / EXIT=0 | `_lead168_full.log` |
'''

IF = '''## §74 · 2026-10-24 · 地面武器悬停说明契约（D-286）

| 项 | 契约 |
|---|---|
| 命中判定 | 只用 `GameController.ground_tip_lines_at(world_pos)`：半径 `GROUND_TIP_RADIUS`（20px）、取最近、`weapon == null` 跳过 |
| 说明内容 | 只用 `WeaponLibrary.stat_lines()`（截断到 8 行）；⛔ 不许在 HUD/Game 里手拼属性文字 |
| 坐标口径 | 命中用世界坐标（`get_global_mouse_position()`），绘制用屏幕坐标（`get_viewport().get_mouse_position()`）；⛔ HUD 内不做世界→屏幕换算 |
| 显示时机 | 每帧刷新；`get_tree().paused` 或 `player == null` ⇒ `clear_ground_tip()` |
| 绘制位置 | `HUD._draw_ground_tip()`，画在 `_status` 的 draw 回调里；框贴光标右侧 14px，必须 `clampf` 进 640×360 |
| 扩展 | 地面装备/材料要加悬停 ⇒ 复用 `set_ground_tip()` 一套，⛔ 不要再开第二套提示框 |
| 测试 | `g10_wiring_loot::_test_ground_weapon_tip()` 覆盖命中/超距/HUD 两入口/两条接线钉子 |
'''

Q = '| Q77 | **地面悬停只做了武器**：装备、金币、材料悬停暂时不弹说明。装备的属性行更复杂（品质+基础+词条+套装），要不要也做一套？说一声就加（复用 `set_ground_tip()`）。 |\n'

p, s, c = rd('.team/DECISIONS.md')
s = s.rstrip('\n') + '\n\n' + D + '\n'
wr(p, s, c); print('appended DECISIONS')

p, s, c = rd('.team/STATE.md')
s = s.rstrip('\n') + '\n\n' + ST + '\n'
wr(p, s, c); print('appended STATE')

p, s, c = rd('.team/INTERFACE.md')
s = s.rstrip('\n') + '\n\n' + IF + '\n'
wr(p, s, c); print('appended INTERFACE')

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q77' not in s
s = s.replace(anchor, Q + '\n' + anchor)
wr(p, s, c); print('Q77 added')
print('docs written')
