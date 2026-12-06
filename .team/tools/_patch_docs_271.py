import io, os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    if c:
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


D = '''## D-271 · 2026-10-24 · 立绘面板的「下一档预览」（可折叠）

**用户原话（2026-10-24，对 Q56 的回答）**：「留一个可折叠的下一档预览，并且在局外角色升级界面应当也能看到」。

**为什么需要它**：`D-263` 把面板改成只写**当前档**的数值（用户否掉了「20/10」两档并列），代价是玩家看不到「升到二档会变成什么」——只能等升级那一刻才知道。这条给出折中：默认折叠（不打扰），想看的人自己展开。

**关于「局外角色升级界面」**：工程里没有独立的升级屏，`D-265` 的局外升级就是这块面板里的一个按钮 ⇒ **同一处实现同时满足两个诉求**，不另开界面。

| # | 落点 | 做法 |
|---|---|---|
| 1 | `scripts/ui/lobby.gd` | 新 `var _show_next: bool = false`（纯 UI 态，**不存盘**，关面板即复位） |
| 2 | `scripts/ui/lobby.gd::_build_detail()` | 正文列末尾放一条 `flat` 小按钮 `Detail_下一档预览`：折叠时「▸ 下一档预览（局外等级 / 技能）」，展开时「▾ 收起下一档预览」；展开后把 `scroll_vertical` 拉到底（否则预览在视口外，看着像没反应） |
| 3 | `scripts/ui/lobby.gd::_next_tier_lines()` | 两段文案：① 局外等级 `level_up_bonus(id, lv+1)` 逐条经 `MetaProgress.describe()` ⇒ 「局外等级 Lv.1 → 2：初始生命上限 +2」；满级写「已满级（Lv.4）」② 技能：`trait_lines(2)` 减 `trait_lines(1)` 的差集 ⇒「升到二档新增：…」+「二档技能：」+ `_skill_text(data, 2)`；已是二档写「已是满档」 |
| 4 | `scripts/ui/lobby.gd::_close_detail()` | 关面板时 `_show_next = false`（下次打开回到折叠态） |
| 5 | `tests/groups/g03_room_save_menu.gd::_test_next_tier_preview()` | 4 项：折叠条存在 / 默认折叠时正文无「局外等级 Lv.」「二档技能：」/ 展开后两者都出现 / 满级后展开写「已满级」+「已是满档」 |

**纪律**
- 数字只从 `MetaProgress` / `trait_lines()` / `_skill_text()` 取，⛔ 预览里不另写一份。
- 「简略档不写数值」只约束**默认态**；预览是玩家主动展开的显式请求 ⇒ 两个档位下都允许给数字（默认仍折叠）。
- 预览不写存档：它是「看一眼」的东西，不是偏好；`skill_detail` 那种才算偏好。
- ⛔ 不新开「升级界面」：局外升级就在这块面板里（`D-265`），另开一屏会分裂两处事实。

**验收**：`g03_room_save_menu` 214 → **220 / 0**（+6）；权威全量 `lead145`（`-FixedFps 60`）= **2806 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**
1. 补丁里把 `func _toggle_skill_detail() -> void:` 那一行当成注释锚点替换掉了 ⇒ `Parse Error: There is already a variable named "s"`（函数体悬在注释后、被并进上一个函数）。教训：改函数头时**保留签名行**，只在其上方插注释。
2. 展开后 `rebuild()` 会把滚动条弹回顶部 ⇒ 预览行在视口外，用户以为没生效；必须 `scroll.set_deferred("scroll_vertical", 100000)`。
3. 测试里「改等级 + `rebuild()`」不会重置展开态（`_show_next` 是成员）⇒ 再按一下反而收起。要测「初始折叠」得先 `_close_detail()` 再 `_open_detail()`。

**刻意不做**：不做逐级预览表（只给「下一级」/「下一档」）；不做「预览常开」开关（不存盘）；不在预览里给攻击/技能动图演示。'''

ST = '''## §120 · 2026-10-24 · 立绘面板「下一档预览」（D-271）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 面板正文末尾有一条可折叠预览条：默认「▸ 下一档预览（局外等级 / 技能）」，展开变「▾ 收起下一档预览」 | `scripts/ui/lobby.gd::_build_detail()` |
| 2 | 展开态是纯 UI 成员 `_show_next`，**不存盘**；关面板即复位 | `scripts/ui/lobby.gd` `_close_detail()` |
| 3 | 局外等级段：`MetaProgress.level_up_bonus(id, lv+1)` 逐条 `MetaProgress.describe()`；满级写「已满级（Lv.4）」 | `scripts/ui/lobby.gd::_next_tier_lines()` |
| 4 | 技能段：`trait_lines(2)` 差集 `trait_lines(1)` + `_skill_text(data, 2)`；已二档写「已是满档」 | 同上 |
| 5 | 展开后自动把文本列滚到底（`set_deferred("scroll_vertical", 100000)`），否则预览在视口外 | `scripts/ui/lobby.gd::_build_detail()` |
| 6 | 测试：`g03_room_save_menu` 214 → 220/0；权威全量 `lead145`（`-FixedFps 60`）= 2806 / 0 / PASS / EXIT=0 | `_lead145_full.log` |'''

IF = '''## §61 · 2026-10-24 · 下一档预览契约（D-271）

| 项 | 契约 |
|---|---|
| 开关 | `scripts/ui/lobby.gd` 成员 `_show_next`（纯 UI 态，⛔ 不写存档）；`_close_detail()` 必须复位 |
| 按钮 | 名 `Detail_下一档预览`，`flat` 小字；折叠「▸ 下一档预览（局外等级 / 技能）」/ 展开「▾ 收起下一档预览」 |
| 文案唯一出处 | 局外等级 ← `MetaProgress.level_up_bonus()` + `MetaProgress.describe()`；技能 ← `trait_lines()` 差集 + `_skill_text(data, 2)`。⛔ 预览里不另写数字 |
| 满级/满档 | 局外满级写「已满级（Lv.%d）」；技能已二档写「已是满档」——不要留空行让玩家猜 |
| 滚动 | 展开后必须把 `DetailScroll` 拉到底（`set_deferred("scroll_vertical", 100000)`），否则看起来没反应 |
| 两档模式 | 详细档与「简略」档都挂预览条；「简略档不写数值」只约束默认折叠态，⛔ 不要因为简略档就删掉预览 |
| 不新开界面 | 局外升级就是这块面板里的按钮（`D-265`）⇒ 预览不另建屏幕，避免两处事实 |
| 测试 | `g03_room_save_menu::_test_next_tier_preview()`：折叠条存在 / 默认无预览数值 / 展开有「局外等级 Lv.N → N+1」与「二档技能：」/ 满级「已满级」+「已是满档」 |'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

q = ('| Q64 | **下一档预览的三条自定口径**（`D-271`）：①只给「下一级 / 下一档」，不做逐级表 ②开关不存盘（关面板即复位）'
     ' ③满级写「已满级」、技能满档写「已是满档」。觉得哪条不合适说一声，都是小改。 |')
p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q64' not in s
s = s.replace(anchor, q + '\n' + anchor, 1)
wr(p, s, c)
print('Q64 added')
print('docs written')
