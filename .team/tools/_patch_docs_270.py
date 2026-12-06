import io
import os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    s = s.replace('\r\n', '\n')
    return p, s, c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def app(rel, text):
    p, s, c = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text + '\n'
    wr(p, s, c)
    print('appended ' + rel)


D = '''## D-270 · 2026-10-24 · HUD：血条上方经验条 + 局内/局外等级；右上角金币材料；拾取改「+N」浮动小字

**用户原话（2026-10-24）**：「在血条上方增加经验条和局外局内等级，右上角增加金币，材料数，背包中也加入这四项，获得金币和材料时，不再在屏幕中间展示，改为在金币，材料数旁边用+数量小字跳动提示」

**改前**
- HUD 只有 血条 / 弹药条 / 法力条（法师）+ 右下武器环 + 房间号 + 小地图。**没有**经验条、局内等级、局外等级、金币、材料。
- 金币 / 材料只在拾取瞬间用 `hud.show_message("+%d 金币（共 %d）")` 往屏幕中间糊一句 1.2 秒的话 —— 战斗中根本来不及看，而且数字一闪就没。

**改后（落点表）**
| # | 落点 | 做法 |
|---|---|---|
| 1 | `scripts/ui/hud.gd::EXP_TEXT_Y / EXP_BAR_Y / EXP_BAR_H` | 左列最上方插入经验行 + 经验条；经验条 6px（血条 12px）一眼区分。为了让位，血条/弹药/法力整体下移：`HP_TEXT_Y = 40`、`HP_BAR_Y = 54`、`AMMO_TEXT_Y = 70`、`AMMO_BAR_Y = 84`、`MANA_BAR_Y = 100`。⚠ 测试断言的是 `hp_bar_rect()` 等**函数**与相对关系（弹药在血条下），不是绝对 y ⇒ 整体下移不破坏既有断言 |
| 2 | `scripts/ui/hud.gd::update_run_stats()` | 每帧由 `game.gd::_sync_run_stats()` 推：`金币 %d` / `材料 %d` / `Lv.%d（局外 %d）  %d/%d`；经验比例 `clampf(exp / max(1, need))` 进 `_exp_ratio` |
| 3 | `scripts/ui/hud.gd::_draw_exp_bar()` | 在 `_draw_health_bar()` **之前**画：`BAR_BG` 底 + `Palette.PLAYER_MID` 填充 + `OUTLINE_COLOR` 1px 描边（与其它条同一套画法） |
| 4 | `scripts/ui/hud.gd::RES_TEXT_Y / ROOM_TEXT_Y / GOLD_TEXT_X / MAT_TEXT_X` | 右上角第一行放「金币 N    材料 N」（右对齐，右缘贴安全边距）；房间号整体下移到 `ROOM_TEXT_Y = 32`，小地图 `MAP_Y = 84` 不动 ⇒ 三者不重叠 |
| 5 | `scripts/ui/hud.gd::show_gain_gold() / show_gain_material()` | 计数**左侧**同高位置出现 `+N` 小字，0.8s 内上浮 8px 并淡出（`_tick_gain()`，节点复用，不每帧 new/queue_free）；金币/材料各自一个计时器，互不打断 |
| 6 | `scripts/level/game.gd::_process()` | 新增 `_sync_run_stats()`（在 `_tick_auto_pickups()` 之后）：读 `run_upgrades.level/exp/exp_need()` 与 `App.save_data().character_level()`，调 `hud.update_run_stats(...)` |
| 7 | `scripts/level/game.gd` 拾取处 | 删掉屏幕中间的 `show_message("+%d 金币…")` / `("+%d 材料…")`，改 `hud.show_gain_gold(p.amount)` / `hud.show_gain_material(p.amount)` |
| 8 | `scripts/level/game.gd::run_stats_snapshot()` | 返回 `{gold, materials, level, exp, exp_need, meta_level}`；背包界面经 `stats_provider` 回调**每帧重问**（背包开着时自动拾取还在加钱，开界面取一次就存住会显示旧数） |
| 9 | `scripts/ui/inventory_screen.gd` | 标题带右侧两行：`金币 N    材料 N`（`Palette.HIT_GOLD`）/ `局内 Lv.N  x/y    局外 Lv.N`（`Palette.PLAYER_MID`），x 从 384 起 ⇒ 不压居中的「装备 / 背包」、也不压下方页签（x 16..176、y 40..64） |

**纪律**
- HUD **只读**：不持有 `RunUpgrades` / `SaveData`，数值一律由 `game.gd` 每帧推（同「HUD 只读 `Health`」的既有规矩）。
- 经验条填充只走 `bar_fill()`（宽度恒为条宽、只改填充）——⛔ 不要用「改 rect 宽度」表达进度。
- `+N` 小字只服务「获得金币 / 材料」；铁匠、老虎机、恶魔祭坛等既有提示仍走 `show_message()`（它们不是资源获得，位置也需要更大空间）。

**验收**：`g10_wiring_loot` 645 → 660 / 0（新增 15 项：经验条在血条上方且更细同宽 / 金币计数右缘贴边 / 材料在金币左边 / `+N` 位置在计数左侧同高 / 标签三个数值都对 / 经验比例 10-26 / `+N` 文本与计时 / 拾取改走浮动小字 / 每帧推送 / 背包拿到回调）；`g07_items_inventory` 97 → 99 / 0（背包右上角金币材料、局内外等级）。权威全量 `lead144`（`-FixedFps 60`）= **2800 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**
1. `freeze-run` 与 `--check-only` 都受「同一时刻只允许一个 Godot 实例」限制：跑前先 `Get-Process Godot,Godot_console | Stop-Process -Force`，否则 `ABORT: 已有 Godot 进程在跑`。
2. 用 bash heredoc 跑长 Python 补丁会截断（`here-document delimited by end-of-file`）⇒ 报 `unterminated triple-quoted string`，且「是否已写盘」不确定。**改成把补丁脚本用 write 工具写成文件再执行**（本轮即如此），并在执行后 `grep` 关键符号确认。
3. 往 `if player != null:` 块里插代码时对齐要跟着改：本轮 `stats_provider` 一行插进块内、后面几行仍是两缩进 ⇒ `Parse Error: Expected statement, found "Indent"`。修法：把与玩家无关的注入提到 `if` 外面。

**刻意不做**：不画经验条上的刻度/等级刻度（6px 高的条画不下）；不在 HUD 显示已解锁成就/图鉴进度（未设计）；材料不做分类（当前只有一种）；不把 `+N` 做成多条排队堆叠（同资源连续获得只刷新一条，避免刷屏）。'''


ST = '''## §119 · 2026-10-24 · HUD 经验条 / 局内外等级 / 金币材料（D-270）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 左列自上而下：经验行 + 6px 经验条 → 血条 → 弹药 → 法力；血条/弹药/法力整体下移（`HP_BAR_Y = 54`、`AMMO_BAR_Y = 84`、`MANA_BAR_Y = 100`） | `scripts/ui/hud.gd::EXP_TEXT_Y` / `EXP_BAR_Y` / `EXP_BAR_H` |
| 2 | 右上角第一行「金币 N    材料 N」（右对齐贴安全边距），房间号下移到 `ROOM_TEXT_Y = 32`，小地图 `MAP_Y = 84` 不变 ⇒ 不重叠 | `scripts/ui/hud.gd::RES_TEXT_Y` / `ROOM_TEXT_Y` / `GOLD_TEXT_X` / `MAT_TEXT_X` |
| 3 | 数据由 `game.gd` 每帧推：`_sync_run_stats()` 读 `run_upgrades.level/exp/exp_need()` + `App.save_data().character_level()` → `hud.update_run_stats(...)`；HUD 不持有 RunUpgrades/SaveData | `scripts/level/game.gd::_sync_run_stats()`、`scripts/ui/hud.gd::update_run_stats()` |
| 4 | 拾取金币/材料不再走屏幕中间，改计数左侧 `+N` 小字：0.8s 上浮 8px 淡出，金币/材料各自计时（互不打断），节点复用 | `scripts/ui/hud.gd::show_gain_gold()` / `show_gain_material()` / `_tick_gain()` |
| 5 | 背包界面右上角同样两行（金币材料 / 局内经验 + 局外等级），经 `stats_provider` **每帧重问** | `scripts/level/game.gd::run_stats_snapshot()`、`scripts/ui/inventory_screen.gd::_refresh_run_stats()` |
| 6 | 测试：`g10_wiring_loot` 660/0、`g07_items_inventory` 99/0；权威全量 `lead144`（`-FixedFps 60`）= 2800 / 0 / PASS / EXIT=0 | `_lead144_full.log` |'''


IF = '''## §60 · 2026-10-24 · HUD 资源 / 经验契约（D-270）

| 项 | 契约 |
|---|---|
| `GameHud.exp_bar_rect()` | 经验条矩形唯一出处；必须与 `hp_bar_rect()` 同 `x`、同宽、且在它**上方**（`end.y <= hp_bar_rect().position.y`）。⛔ 别在别处算坐标 |
| `GameHud.gold_text_pos()` / `materials_text_pos()` / `gold_gain_pos()` / `materials_gain_pos()` | 右上角四个锚点唯一出处；金币计数右缘 = `VIEW.x - MARGIN`；材料在金币左；`+N` 在对应计数左侧、同 `y` |
| `GameHud.update_run_stats(gold, materials, run_level, run_exp, run_exp_need, meta_level)` | 唯一写入口。HUD **只读**：⛔ 不要在 HUD 里持有 `RunUpgrades` / `SaveData` / `run_gold` 副本 |
| `GameController._sync_run_stats()` | 每帧在 `_process()` 调一次（`_tick_auto_pickups()` 之后）；新资源字段要显示时**在这里加**，⛔ 别让 UI 自己去翻 `run_*` |
| `GameController.run_stats_snapshot() -> Dictionary` | 键固定 `gold / materials / level / exp / exp_need / meta_level`；背包等界面通过 `stats_provider` **每帧重问**（背包开着时自动拾取仍在跑） |
| `GameHud.show_gain_gold(n)` / `show_gain_material(n)` | 「获得资源」唯一反馈入口（用户 2026-10-24：不要屏幕中间提示）。⛔ 同一个 `+N` 不做队列堆叠：连续获得只刷新当前一条。非资源获得（铁匠/老虎机/祭坛）仍用 `show_message()` |
| 经验条填充 | 只走 `bar_fill(rect, ratio)`：条宽恒定、只改填充。⛔ 不要用改 rect 宽度表达进度（会让条变长） |
| 测试纪律 | 几何只断言 `GameHud` 的静态函数与**相对**关系；⛔ 别钉绝对 `y`（本轮整列下移就没动断言）|'''


Q = '''| Q63 | **HUD 经验条 / 资源行的几条自定口径**（`D-270`）：① 经验条 6px 细条、放在血条正上方（整列因此下移约 24px）② 右上角「金币 N    材料 N」一行、房间号下移一行 ③ `+N` 上浮 0.8s / 8px、同资源连续获得只刷新一条（不排队堆叠）。观感上哪条不对说一声，改的都是常量。 |'''


def main():
    app('.team/DECISIONS.md', D)
    app('.team/STATE.md', ST)
    app('.team/INTERFACE.md', IF)
    p, s, c = rd('.team/NIGHT_QUESTIONS.md')
    anchor = '## 三、'
    assert s.count(anchor) == 1 and 'Q63' not in s
    s = s.replace(anchor, Q + '\n' + anchor, 1)
    wr(p, s, c)
    print('Q63 added')
    print('docs written')


main()
