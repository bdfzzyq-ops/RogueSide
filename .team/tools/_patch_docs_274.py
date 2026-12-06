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
    wr(p, s.rstrip('\n') + '\n\n' + text + '\n', c)
    print('appended', rel)

D = '''## D-274 · 2026-10-24 · 角色局外经验（按局内通关进度发）

用户 2026-10-24：「角色也会根据局内通关进度获得局外经验」。此前 `SaveData.character_exp` 只有字段、没有产出口（`Q20` 挂着），局外等级只能靠 `D-265` 花局外货币升。

**为什么这么做**：局外等级是"多打几局自然变强"的成长线，只靠货币（来自结算 faucet）会让"打得好"与"花得起"混在一起；给角色按进度发经验，等于把「一局的成绩」直接换成成长。系数按"第 1 关全清一局升一级"校准，让每次通关都有可见进账。

**落点**

| # | 位置 | 做法 |
|---|---|---|
| 1 | `scripts/data/meta_progress.gd` | `EXP_PER_ROOM = 8` / `EXP_PER_STAGE = 20` / `EXP_WIN_BONUS = 60` / `EXP_NEED_BASE = 120`；`exp_need(level)`（满级 −1，口径同 `level_cost()`）；`run_exp(rooms, stage, won) = rooms×8 + stage×20 + 通关 60` |
| 2 | `scripts/data/save_data.gd` | `character_exp: Dictionary`；`character_exp_of(id)`（满级返回 0）/ `add_character_exp(id, amount) -> int`（返回升了几级，循环扣 `exp_need()`），迁移兜底分支同步 `character_exp` |
| 3 | `scripts/level/game.gd::_finish_run()` | `MetaProgress.run_exp(rooms_total, current_stage(), won)` → `add_character_exp()`，结果写进 `rewards["character_exp"/"character_levels_gained"/"character_level"]` 给结算屏 |
| 4 | `scripts/ui/settlement.gd` | 新一行（`Palette.PORTAL_LIGHT`）：`+N`，升级时写 `+N   Lv.A → B 升级！`；与账号经验/账号等级是两套 |
| 5 | `scripts/ui/lobby.gd::_build_detail()` | 局外升级行尾部追加 `（经验 %d/%d）`；满级不写进度 |

**纪律**：经验只在 `SaveData.add_character_exp()` 里累加（⛔ 别在 UI 或 `game.gd` 里 `character_exp[id] += ...`）；需求值只从 `MetaProgress.exp_need()` 取；`run_exp()` 是纯函数（测试直接喂参数，不用真打一局）。

**关键决策：测试态不发角色经验**。`App.test_mode` 为真时 `_finish_run()` 里 `char_exp = 0`。原因（踩坑）：全量里多个组（g11/g13 的 Boss 结算）会走真实 `_finish_run()`，默认角色被一路顶到满级 ⇒ 后面所有依赖局外等级的用例集体漂（`lead147` 实测 8 红：`195.3 = 180 × 1.06 × 1.025`、聚精会神远程档移速不再 ×0.95、近战暴击 0.20 → 0.50、会心一击倍率 1.15 而非 1.10）。经验曲线与升级本身由 g17 直接调 `add_character_exp()` 验，⛔ 不靠"顺路结算"覆盖。

**验收**：`g17_meta_progress` 19 → **34 / 0**（需求曲线 / `run_exp` 三态 / 一次升级扣经验 / 灌满到满级后不再涨 / 三条源码钉子）；`g03_room_save_menu` **221 / 0**（局外升级行带 `经验 40/120`）；权威全量 `lead148`（`-FixedFps 60`）= **2837 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**
1. 测试态结算会污染局外等级（见上，`lead147` 8 红）。任何"结算时写存档成长"的新功能，都要先问一句"测试里会不会顺路写坏共享状态"。
2. `lobby.gd::_build_detail()` 里已有 `lv_now` / `exp_now` 局部变量（`D-265`），新插入块重名 ⇒ `Parse Error: There is already a variable named "lv_now"`；改 `meta_lv` / `meta_need`。
3. GDScript 警告当错误：`var x := dict.get(...)` 从 Variant 推断 ⇒ `The variable type is being inferred from a Variant value`。写显式类型 `var x: int = int(...)`。

**刻意不做**：角色经验不做"特训/金币换经验"（用户只提通关进度）；不做经验条 UI（大厅行内数字已够，等真需要再上半环）；不改账号经验 / `D-265` 的货币升级价格。
'''

ST = '''## §122 · 2026-10-24 · 角色局外经验（D-274）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 每局结算给角色发局外经验：房间数×8 + 关卡×20 + 通关 60；第 1 关全清 152 ⇒ 一局一级 | `scripts/data/meta_progress.gd::run_exp()` |
| 2 | 升级需求 `120 × 当前等级`（120/240/360），满级返回 −1（同 `level_cost()` 口径） | `scripts/data/meta_progress.gd::exp_need()` |
| 3 | 经验唯一累加点 `SaveData.add_character_exp()`：循环扣需求、返回升了几级、满级后经验归零不再涨 | `scripts/data/save_data.gd` |
| 4 | 结算写入 `rewards["character_exp"/"character_levels_gained"/"character_level"]`，结算屏一行显示（升级带 `Lv.A → B 升级！`） | `scripts/level/game.gd::_finish_run()` / `scripts/ui/settlement.gd` |
| 5 | 大厅局外升级行尾部 `（经验 N/需求）`，满级不写 | `scripts/ui/lobby.gd::_build_detail()` |
| 6 | ⚠ 测试态（`App.test_mode`）不发角色经验：否则各组 Boss 结算把默认角色顶满级，后面的局外等级相关断言集体漂 | `scripts/level/game.gd::_finish_run()` |
| 7 | 测试：`g17_meta_progress` 34/0、`g03_room_save_menu` 221/0；权威全量 `lead148`（`-FixedFps 60`）= **2837 / 0 / PASS / EXIT=0** | `_lead148_full.log` |
'''

IF = '''## §63 · 2026-10-24 · 角色局外经验契约（D-274）

| 项 | 契约 |
|---|---|
| 公式 | 只从 `MetaProgress.run_exp(rooms, stage, won)` 取 = `rooms×8 + max(1,stage)×20 + 通关 60`；⛔ 别在 `game.gd` 里再算一遍 |
| 需求曲线 | 只从 `MetaProgress.exp_need(level)` 取（`120 × level`，满级 −1）；要调就改 `EXP_NEED_BASE`，⛔ 别在 UI 里写 120/240/360 |
| 累加 | **唯一**入口 `SaveData.add_character_exp(id, amount) -> int`（返回升了几级）；⛔ 禁止 `character_exp[id] += n` 这种写法 |
| 读 | `SaveData.character_exp_of(id)`（满级恒 0）；UI 只读它 + `exp_need()` 拼文案 |
| 测试态 | `App.test_mode` 为真时结算**不发**角色经验（`char_exp = 0`）。新增"结算写成长"的功能必须照这个规矩加闸，否则会污染后续组的局外等级 |
| 结算展示 | `rewards["character_exp"]` / `["character_levels_gained"]` / `["character_level"]`；与账号经验（`record_run()` 的 `exp`/`level`）是两套，⛔ 别合并 |
| 与货币升级 | `D-265` 的局外货币升级仍保留（可花钱提前升），经验是"打出来"的另一条路；两条路都写同一份 `character_levels` |
| 测试 | 曲线/公式/升级/满级用纯函数直验（g17）；线上接线用源码钉子 + 大厅文案断言（g03）；⛔ 不靠"打一局结算"验经验 |
'''

Q = '''| Q66 | **角色局外经验的三条自定口径**（`D-274`）：①每局经验 = 房间数×8 + 关卡×20 + 通关 60（第 1 关全清 152 ⇒ 一局一级）②升级需求 120×当前等级（120/240/360）③测试态不发经验（防污染，只影响自动化测试）。觉得哪条不对说一声，改常量即可。 |'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1, s.count(anchor)
assert 'Q66' not in s
s = s.replace(anchor, Q + '\n' + anchor, 1)
wr(p, s, c)
print('Q66 added')
print('docs written')
