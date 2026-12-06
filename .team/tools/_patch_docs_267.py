import io
import os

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
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    wr(p, s, c)
    print('appended %s' % rel)


D = '''
## D-267 · 2026-10-24 · 三选一界面开局 0.5s 不响应（战斗误触）

用户原话（2026-10-24）：「三选一界面刚出现的前 0.5s 禁止玩家选择，我已经因为在战斗中突破误触多次了」。

改前：升满一级时界面直接弹出并立刻 `_focus_first()` —— 正在按扳机/方向键的手一抖就把候选选了；键盘 1/2/3 更是"啪一下就没了"。界面弹在战斗中间（不是房间间隙），误触几乎必然。

改动（`scripts/ui/upgrade_screen.gd`）：

| # | 落点 | 做法 |
| --- | --- | --- |
| 1 | `const ARM_DELAY := 0.5` / `var _arm_left` | 保护期计时，`_ready()` 里置满；`_process(delta)` 递减，归零后 `set_process(false)` 并把焦点交给第一张卡 |
| 2 | `armed()` / `arm_left()` | 只读查询（测试用）：`_arm_left <= 0.0` |
| 3 | `_pick()` / `_request_refresh()` / `_request_fallback()` | 三条出口统一 guard：`if not armed(): return` —— 卡片点击、刷新、金币兜底都走这里 |
| 4 | `_unhandled_input()` | 保护期内 1/2/3/R/G **吞掉**（`accept_event()`）但不触发；防止漏到玩法层 |
| 5 | `_ready()` | 不再立刻 `_focus_first()`（否则保护期内按 Enter/空格会触发聚焦按钮） |
| 6 | `refresh_view()` | 刷新是玩家主动按的 ⇒ 不重新等 0.5s，只在已解除时把焦点放回第一张卡 |

为什么是"吞键"而不是"不处理"：`_unhandled_input` 不 `accept_event()` 时事件会继续往下传，玩法层若也绑了同键就有副作用；保护期里语义应该是"这一下没发生"。

为什么不用按钮 `disabled`：卡片是 `flat` 透明按钮（`D-251`），禁用视觉上看不出差别，但会让"点上去毫无反应"和"按钮坏了"分不清；统一在出口 guard，代码只有一处判定。

刻意不做：不给保护期加倒计时条/闪一下的提示（用户要的是"别误触"，不是"告诉你还有 0.3s"）；不延长/缩短到别的时长（0.5s 是用户点的）。

验收：`tests/groups/g15_run_upgrades.gd::_test_arm_delay()` 6 项 —— 弹出时 `armed()` 为假；保护期内按 1 不生效（界面还在、待选没被吃）；保护期内点 `Card0` 同样不生效；过 0.5s 后 `armed()` 为真；解除后按 1 正常选中（待选 −1）。`g15_run_upgrades` 48 → **54 / 0**；权威全量 `lead141`（`-FixedFps 60`）= **2770 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

踩坑：
① `_focus_first()` 放在 `_ready()` 里等于"保护期内也抢焦点"，键盘玩家按 Enter 会直接选中第一张卡 —— 必须推迟到保护解除那一刻。
② 树是 `paused` 的（界面期间玩法冻结）⇒ 计时必须跑在 `PROCESS_MODE_ALWAYS` 的层级下；`upgrade_layer` 早就是 ALWAYS（`D-196` 起），子节点默认继承，所以 `_process` 正常推进。若哪天有人把层改成暂停态，保护期就永远不会结束 —— 这是**静默死锁**，测试里 `armed()` 那两条就是钉子。
'''

ST = '''
## §116 · 2026-10-24 · 三选一开局保护（D-267）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 三选一弹出后 **0.5s** 内点击卡片、按 1/2/3/R/G 一律不生效 | `scripts/ui/upgrade_screen.gd::ARM_DELAY` |
| 2 | 保护期计时走 `_process`，归零后自动关 `set_process` 并把焦点交给第一张卡 | `scripts/ui/upgrade_screen.gd::_process()` |
| 3 | 三条出口统一 guard：`_pick()` / `_request_refresh()` / `_request_fallback()` | 同文件 |
| 4 | 保护期内按键 `accept_event()` 吞掉，不漏到玩法层 | `scripts/ui/upgrade_screen.gd::_unhandled_input()` |
| 5 | 只读查询 `armed()` / `arm_left()`（测试与调试） | 同文件 |
| 6 | 刷新界面不重新计时（刷新是玩家主动按的） | `scripts/ui/upgrade_screen.gd::refresh_view()` |
| 7 | 测试：`g15_run_upgrades` 48 → 54/0；权威全量 `lead141`（`-FixedFps 60`）= 2770 / 0 / PASS / EXIT=0 | `_lead141_full.log` |
'''

IF = '''
## §57 · 2026-10-24 · 三选一开局保护契约（D-267）

| 项 | 契约 |
| --- | --- |
| 保护时长 | 唯一出处 `UpgradeScreen.ARM_DELAY`（0.5s）；⛔ 不要在别处写第二份秒数 |
| 判定 | `armed()` = `_arm_left <= 0.0`；⛔ 不要用 `Time.get_ticks_msec()` 自算（暂停/时间缩放会歪） |
| 出口 | 选中 / 刷新 / 金币兜底三条**必须**走 `_pick()` / `_request_refresh()` / `_request_fallback()`；⛔ 不许在 `pressed` 回调里直接 `emit` |
| 键盘 | `_unhandled_input()` 在保护期内对这五个键 `accept_event()` 并 return；⛔ 不许"不处理让它往下传" |
| 焦点 | `_focus_first()` 只在保护解除时调用（`_ready()` 里不许调）；否则键盘 Enter 会绕过保护 |
| 计时载体 | 依赖 `upgrade_layer.process_mode = PROCESS_MODE_ALWAYS`（`D-196`）；⛔ 别把层改成暂停态，否则保护永不结束（静默死锁） |
| 刷新 | `refresh_view()` 不重置保护期 |
| 测试句柄 | `armed()` / `arm_left()` 只读；`g15::_test_arm_delay()` 用它们钉住"保护期真的在、且会解除" |
'''

Q = '''
| Q60 | **三选一开局保护 0.5s**（`D-267`）：现在是"完全静默"——期内点卡片/按键毫无反馈，也不会亮一下表示"还在保护期"。要不要加个极轻的提示（比如候选卡在 0.5s 内淡入、或角落一小条进度）？说一声就加；不加也没问题，属于手感偏好。 |
'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
a = '## 三、'
assert s.count(a) == 1, s.count(a)
assert 'Q60' not in s
s = s.replace(a, Q.strip('\n') + '\n\n' + a, 1)
wr(p, s, c)
print('Q60 added')
print('docs written')
