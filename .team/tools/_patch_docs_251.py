import io, os
ROOT = r'D:\Project\Game'

def p(rel):
    return os.path.join(ROOT, rel)

def rd(rel):
    s = io.open(p(rel), encoding='utf-8', newline='').read()
    return s, ('\r\n' in s)

def wr(rel, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p(rel), 'w', encoding='utf-8', newline='').write(s)

def app(rel, text):
    s, crlf = rd(rel)
    s = s.replace('\r\n', '\n').rstrip('\n')
    s = s + '\n\n' + text.rstrip('\n') + '\n'
    wr(rel, s, crlf)
    print('appended', rel)

d251 = '''## D-251 · 2026-10-23 · 三选一改成竖着的三张卡（边框按白银 / 黄金 / 棱彩分色）

用户原话（2026-10-23）：「三选一的时候，我希望是竖着的三个方框，并且其边框颜色按照白银黄金棱彩进行区分，就像英雄联盟的海克斯一样」。

为什么改：原来是三条横向长按钮（`Rect2(24, 66+i*38, 592, 32)`），档位只体现在文案里的「【白银·角色强化】」；
三档的分量差（白银 60% / 黄金 30% / 棱彩 10%，`D-224`）在视觉上完全看不出来。

落地（`scripts/ui/upgrade_screen.gd`）：
| # | 改动 | 说明 |
| --- | --- | --- |
| 1 | `_card_rect(i)` | 3 张 184×200 竖卡，间距 20，整排在 640 宽里居中（x0 = 24，y = 62..262） |
| 2 | `_tier_frame_color(tier, side)` | 白银 = `Palette.STEEL_LIGHT`；黄金 = `Palette.HIT_GOLD`；棱彩 = 四边异色（上 `PORTAL_LIGHT` / 右 `ENEMY_MID` / 下 `HIT_GOLD` / 左 `PLAYER_MID`）拼出彩虹框 |
| 3 | `_tier_text_color(tier)` | 档位名与序号徽章同色（棱彩用 `PORTAL_LIGHT`） |
| 4 | 卡内排版 | 序号 + 档位名（y+6）→ 类别（y+26）→ 强化名（y+78）→ 描述（y+116，自动换行） |
| 5 | 整卡透明按钮 `Card0/1/2` | `flat = true` + 四个 `StyleBoxEmpty` 覆盖（不留默认焦点框），点卡任意位置 = 选它，同时是键盘焦点落点 |
| 6 | `_frames` + `_set_card_focus()` | 焦点进入/离开时把该卡四边提亮 45%（保留档位色相），否则看不出当前选中 |
| 7 | 按钮/提示下移 | 刷新 (24, 272, 284, 28)、兜底 (332, 272, 284, 28)、提示 y=306 —— 原来 196/300 会被卡片压住 |

为什么棱彩用四边异色：`Palette` 里没有「彩虹」单色（《美术规范》§六 只许用调色板颜色），
四边各取一个高饱和色拼出来最接近「棱彩」，也不用新造颜色。

验收：`g15_run_upgrades` 48/0、`g16_minigame_event` 48/0（`_option_button_count()` 改按按钮名 `Card` 前缀计数，
⛔ 不再按文案里的「【」认——卡片是空文案的透明按钮）；权威全量 `lead120`（`-FixedFps 60`）= 2683 / 0 / PASS / EXIT=0。

踩坑：
1. 卡片是 `Button` + 子 `Label` 叠出来的：`UiKit.label()` 已把 `mouse_filter` 设成 IGNORE，否则点文字点不到卡。
2. 覆盖按钮要显式清掉 `normal/hover/pressed/focus` 四个 StyleBox，`flat = true` 只去掉背景，焦点框还在。
3. 测试钉的是「候选按钮数」：改成空文案按钮后必须换认法（按钮名），否则 0 个候选 = 假红。

⛔ 刻意不做：不做卡面插画/图标（要美术额度，余额 326 暂停线 300）；不做卡片入场动画；不改 1/2/3/R/G 键位与刷新/兜底规则。
'''

state102 = '''## §102 · 2026-10-23 · 三选一竖卡 + 档位配色（D-251）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 三选一从三条横按钮改成 **3 张 184×200 竖卡**，整排居中（x0 = 24，y = 62..262），刷新/兜底按钮下移到 y = 272、提示 y = 306 | `scripts/ui/upgrade_screen.gd::_card_rect()` |
| 2 | 边框按档位分色：白银 `STEEL_LIGHT` / 黄金 `HIT_GOLD` / 棱彩 = 四边异色（上 `PORTAL_LIGHT`、右 `ENEMY_MID`、下 `HIT_GOLD`、左 `PLAYER_MID`）；**只用调色板已有颜色** | `_tier_frame_color()` / `_tier_text_color()` |
| 3 | 每张卡是一个 `flat` 透明 `Button`（名字 `Card0/1/2`），四个 StyleBox 全换成 `StyleBoxEmpty` ⇒ 点任意位置都选中，且作为键盘焦点落点 | `_build()` 内 `b.name = "Card%d"` |
| 4 | 焦点进入/离开把该卡四边提亮 45%（`lightened(0.45)`，保留色相） | `_frames` + `_set_card_focus()` |
| 5 | 卡内排版：序号+档位名 y+6、类别 y+26、强化名 y+78、描述 y+116（`AUTOWRAP_ARBITRARY`，宽度 = 卡宽 − 20） | `scripts/ui/upgrade_screen.gd::_build()` |
| 6 | 测试认法改了：`g16_minigame_event::_option_button_count()` 从「文案含【」改成「按钮名以 Card 开头」 | `tests/groups/g16_minigame_event.gd` |
| 7 | 测试与基线：`g15` 48/0、`g16` 48/0；权威全量 `lead120`（`-FixedFps 60`）= 2683 / 0 / PASS / EXIT=0 | `_lead120_full.log` |

⛔ 未做：卡面插画/图标（要美术额度）、入场动画；三档的抽取权重仍按 `D-224` 的 60/30/10，未改。
'''

iface43 = '''## §43 · 2026-10-23 · 三选一卡片契约（D-251）

| 项 | 契约 |
| --- | --- |
| 卡几何 | `_card_rect(i)` 唯一出处：184×200、间距 20、整排居中（`UiKit.VIEW.x` 640 ⇒ x0 = 24）。⛔ 不要在各处另算坐标 |
| 档位配色 | `_tier_frame_color(tier, side)` / `_tier_text_color(tier)` 是唯一出处；`tier >= 2` = 棱彩（四边异色）、`1` = 黄金、其余 = 白银。⛔ 不许在卡片代码里写死颜色 |
| 卡片按钮 | 名字必须是 `Card%d`：测试 `g16::_option_button_count()` 按这个前缀数候选。改成别的名字 = 测试数到 0 个候选（假红） |
| 焦点反馈 | 边框提亮由 `_set_card_focus()` 统一改 `_frames[i][side].color`；⛔ 不要用 `Button` 自带焦点样式（已全部换成 `StyleBoxEmpty`） |
| 文案分层 | 序号+档位名 / 类别 / 强化名 / 描述四行，描述 `AUTOWRAP_ARBITRARY`；⛔ 描述不要写数值以外的机制说明（那是 `D-241` 大厅文案的职责） |
| 键位 | 1/2/3 选、R 刷新、G 兜底、Esc 不关闭 —— 与 `D-196` / `D-200` 一致，本轮未改 |
| 加档位 | 新档位（如有）只改两张颜色表 + `tier_name` 文案来源；⛔ 不要改卡片数量（三选一是 `E5` 的硬规则） |
'''

app('.team/DECISIONS.md', d251)
app('.team/STATE.md', state102)
app('.team/INTERFACE.md', iface43)

# Q48：三条自定口径
s, crlf = rd('.team/NIGHT_QUESTIONS.md')
s = s.replace('\r\n', '\n')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q48' not in s
q48 = ('| Q48 | **三选一竖卡的三条自定口径**（`D-251`）：①棱彩没有单色 ⇒ 用四边异色拼彩虹框 '
       '②卡片 184×200、档位名与序号同色 ③焦点提亮 45%。觉得哪条不对说一声，改一张表即可。 |\n')
s = s.replace(anchor, q48 + anchor, 1)
wr('.team/NIGHT_QUESTIONS.md', s, crlf)
print('Q48 added'); print('docs written')
