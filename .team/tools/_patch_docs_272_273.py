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


def app(rel, text):
    p, s, c = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text.rstrip('\n') + '\n'
    wr(p, s, c)
    print('appended', rel)


D272 = '''## D-272 · 2026-10-24 · 抽奖界面改转盘（扇区表唯一来源）

**用户原话（2026-10-24）**：「抽奖页面改为转盘，小游戏老虎机也改成老虎机的样子，素材你自己画吧」

**改前**：`scripts/ui/gacha_screen.gd` 是一屏文字——货币/免费抽两行 + `Gacha.odds_lines()` 概率表 + 结果文字 + 拉按钮。抽完只在 `_result_label` 出一行字，没有"在转"的感觉。

**改后**（程序化绘制，零素材、零导入——PixelLab 额度暂停在 326）：
| # | 落点 | 做法 |
| --- | --- | --- |
| 1 | `scripts/data/gacha.gd::sectors()` | 新纯函数：每项 `{kind, amount, chance, label}`，顺序 = 盘面绘制顺序，`chance` 和 = 1.0（货币四档 + 免费抽 + 皮肤）。⛔ UI 不许自己写死概率/金额 |
| 2 | `scripts/ui/gacha_screen.gd::class Wheel` | 自绘 `Control`：`draw_colored_polygon` 画扇形（`steps = ceil(sweep / (PI/32))`，另用 `draw_line` 补边）、金外圈 + 轮毂、标签画在 `radius*0.62` 的中线 |
| 3 | 同文件 `class Pointer` | 顶部金三角，**独立节点**（⛔ 不塞进 `Wheel`，否则跟着盘一起转） |
| 4 | 同文件 `_process` | ease-out cubic（`1 - (1-k)^3`）1.6s 转 3 圈；结束时 `fposmod` 归一 |
| 5 | 同文件 `_on_pull()` | **先** `App.gacha_pull()` 拿结果，再反查扇区算角度——动画只演已经发生的事。⛔ 不能"先转再看落点"，那等于抽两次 |
| 6 | 同文件 `_sector_index_for(out)` | 结果 → 扇区：`kind` 匹配，货币还要 `amount` 匹配；找不到回 0 |
| 7 | `scripts/ui/gacha_screen.gd::_on_back()` | 补 `App.goto_lobby()`（基类默认空实现） |
| 8 | 同文件 `_process` 首行 | `super._process(delta)`——基类用它跑 toast 计时，覆写不调会永不消失 |

**纪律**：概率/金额只出自 `Gacha.sectors()`；颜色只取 `Palette`（《美术规范》§六）；转动中拉按钮禁用并显示「转动中…」，⛔ 不许连点。

**验收**：`tests/groups/g20_gacha.gd` 34 → **41 / 0**（扇区概率和 = 1.0、三类扇区齐、标签非空、Wheel/Pointer/PullButton 都在、指针不是 Wheel 的子节点、结果反查 50/1000/皮肤各落对扇区）；权威全量 `lead146`（`-FixedFps 60`）= **2821 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**：① 覆写 `MenuScreen._process` 必须 `super._process(delta)`，否则 toast 永不过期；② `UiKit.label/button/title` **不自动挂父节点**，重写 `_build()` 要显式 `add_child`（否则整屏空白）；③ `UiKit.font()` 无参。

**刻意不做**：扇区不画图标（只写数字/「+1」/「皮肤」，字形覆盖风险）；不做十连转盘；不做音效（`Sfx` 只有 `ui_click`）。'''

D273 = '''## D-273 · 2026-10-24 · 老虎机改制：F 开真机台界面，拉杆才掷

**用户原话（同日）**：「小游戏老虎机也改成老虎机的样子，素材你自己画吧」（与 D-272 同一条）

**改前**：F 键走 `_use_interactable()` → `play_slot_machine()` 直接掷完，只在屏幕中间糊一条 `hud.show_message("老虎机 1/3：押 10 ⇒ 赢了 +10…")`；场上的 `spr_slot_machine.png` 48×48 只是个贴图。

**改后**（规则一行没改，只换了"在哪拉杆"）：
| # | 落点 | 做法 |
| --- | --- | --- |
| 1 | 新 `scripts/ui/slot_screen.gd` | `class_name SlotScreen extends MenuScreen`：自绘机身/顶灯带三颗跑灯/三格转轮/拉杆底座 + 透明拉杆按钮（名 `LeverButton`）+ 押注/次数/金币/结果四行 |
| 2 | 同文件 `class Reel` | 三个符号用**形状**画（`7` = 两根红条、铃 = 金圆 + 橙横条、双樱桃 = 两个红圆 + 亮色梗），⛔ 不用文字字形（字体覆盖风险） |
| 3 | 同文件 `_on_pull()` | 只调 `host.play_slot_machine()`，再读结果；不自己扣钱/加钱/定输赢 |
| 4 | `scripts/level/game.gd` 新 `last_slot_result` | 每次 `play_slot_machine()` 写一份：成功 `{played, win, bet, plays, gold, index}`，被拒 `{played:false, reason}`——界面照它演 |
| 5 | `scripts/level/game.gd::open_slot_machine()` / `close_slot_machine()` | 完整照抄背包叠层模式：`paused = true` → `CanvasLayer(layer=20, PROCESS_MODE_ALWAYS)` → **属性注入必须在 `add_child()` 之前**（`_ready()` 立即 `_build()`）；关屏**先** `paused = false` 再 `queue_free()`（C25 教训） |
| 6 | `scripts/level/game.gd` 交互分派 | `Interactable.Kind.SLOT_MACHINE:` 由 `play_slot_machine()` 改成 `open_slot_machine()` |
| 7 | `scripts/ui/slot_screen.gd::_refresh()` | 押注档从 `host.SLOT_BET_PERCENT[plays]` 读、次数上限从 `host.SLOT_MAX_PLAYS` 读，⛔ 界面不写死 10/50/100 与 3 |
| 8 | 播放表现 | 0.9s 内每 0.06s 随机换一次符号（纯视觉），定格才把 `_pending` 的结果亮出来；输赢三格同符号时描金边 |

**纪律**：钱与次数的唯一真相在 `game.gd`（界面只演）；`play_slot_machine()` 的语义/数值表一行未改（`Design/03 E62`：10/50/100%、75/30/10%、3 把）。

**验收**：`tests/groups/g16_minigame_event.gd` 48 → **56 / 0**（F 开屏不掷骰、拉杆真掷且次数 +1、金币按押注档变化、关屏解暂停并置空引用、次数用完禁用拉杆；原 ③ 的三把数值断言改为直调规则层以保持"数值只验一次"）；权威全量 `lead146` = 2821 / 0 / PASS / EXIT=0。

**踩坑**：① `Reel._draw()` 里 `match` 的默认分支缩进多一个 tab ⇒ `Parse Error: Expected statement, found "_"`（`match` 分支必须与 `0:`/`1:`/`2:` 对齐）；② 测试里先 `_start_run()` 再直接 `_build_room()` 会落在房 0（战斗房）⇒ 必须从 `current_level.room_kind()` 找 MINIGAME 房号，⛔ 别写死 8；③ 界面里新加按钮要守「暂停中也得响应」——`CanvasLayer.process_mode = ALWAYS` 是唯一保证。

**刻意不做**：不做真转轮逐像素滚动（只做符号跳动 + 定格）；不做音效；不改老虎机概率与押注规则；不改 48×48 场上贴图（那是"可以互动"的提示物，不是机台本体）。'''

ST = '''## §121 · 2026-10-24 · 抽奖转盘 + 老虎机机台（D-272 / D-273）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 抽奖屏 = 自绘转盘：扇区表唯一来源 `Gacha.sectors()`（概率和 = 1.0），标签画在盘面上 | `scripts/data/gacha.gd::sectors()` |
| 2 | 先 `App.gacha_pull()` 拿结果、再反查扇区算角度（动画只演已发生的事） | `scripts/ui/gacha_screen.gd::_sector_index_for()` / `_start_spin()` |
| 3 | 指针是独立节点，⛔ 不挂在 `Wheel` 下；`_process` 必须 `super._process(delta)` | `scripts/ui/gacha_screen.gd::class Pointer` |
| 4 | 老虎机改成真机台：`F` 开屏、屏内拉杆才调 `play_slot_machine()`；钱与次数真相仍在 `game.gd` | `scripts/ui/slot_screen.gd::_on_pull()` |
| 5 | 开/关屏照抄背包叠层：注入在 `add_child()` 之前，关屏先解暂停再销毁 | `scripts/level/game.gd::open_slot_machine()` / `close_slot_machine()` |
| 6 | 测试：`g20_gacha` 41/0（新增 7）、`g16_minigame_event` 56/0（新增 8、改 3）；权威全量 `lead146`（`-FixedFps 60`）= 2821 / 0 / PASS / EXIT=0 | `_lead146_full.log` |

⛔ 刻意不做：十连转盘、转轮逐像素滚动、两屏音效；老虎机概率/押注/次数一行未改。'''

IF = '''## §62 · 2026-10-24 · 抽奖 / 老虎机界面契约（D-272 / D-273）

| 项 | 契约 |
| --- | --- |
| 抽奖扇区 | 只从 `Gacha.sectors()` 取（`{kind, amount, chance, label}`，`chance` 和 = 1.0）；⛔ UI 不许写死概率或金额 |
| 结果 → 扇区 | `gacha_screen._sector_index_for(out)`：`kind` 匹配，货币还比 `amount`；找不到回 0 |
| 动画时机 | **先** `App.gacha_pull()` 得结果，再算旋转角；⛔ 禁止"先转再看落点"（等于抽两次） |
| 指针 | `Pointer` 必须是独立节点；⛔ 不许作为 `Wheel` 子节点（会跟着转） |
| 基类覆写 | 子类覆写 `_process` 必须首行 `super._process(delta)`（否则 toast 永不消失）；`_on_back()` 基类为空实现，子类必须接管 |
| 老虎机入口 | 交互分派走 `GameController.open_slot_machine()`；⛔ 不许还原成直接 `play_slot_machine()` |
| 老虎机数值真相 | 押注档 / 成功率 / 上限只由 `game.gd` 的 `SLOT_BET_PERCENT` / `SLOT_SUCCESS` / `SLOT_MAX_PLAYS` 决定，界面读 `host.*`；⛔ 界面不扣钱不加钱 |
| 界面结果来源 | 读 `GameController.last_slot_result`（成功 `{played, win, bet, plays, gold, index}`，被拒 `{played:false, reason}`） |
| 叠层开/关 | `paused = true` → `CanvasLayer(layer=20, PROCESS_MODE_ALWAYS)` → **注入属性后**再 `add_child()`；关屏**先** `paused = false` 再 `queue_free()`（C25） |
| 绘制 | 只用 `_draw()` + `Palette` 颜色 + 形状（⛔ 不新造颜色、不依赖文字字形画图标）；字号只有 12/24 |'''

Q = '| Q65 | **抽奖转盘 / 老虎机机台的三条自定口径**（`D-272` / `D-273`）：① 扇区只写「50 / 100 / 500 / 1000 / +1 / 皮肤」，不画图标 ② 转 1.6s 三圈、老虎机 0.9s 符号跳动后定格 ③ 两屏都不加音效（`Sfx` 里没有合适的）。观感上想调哪条说一声，改的都是常量。 |'

app('.team/DECISIONS.md', D272)
app('.team/DECISIONS.md', D273)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q65' not in s
s = s.replace(anchor, Q + '\n' + anchor, 1)
wr(p, s, c)
print('Q65 added / docs written')
