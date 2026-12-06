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


D = '''## D-287 · 2026-10-24 · 弓：蓄力不足一半不许发射（修「快速连点」）

用户 2026-10-24 原话：「弓能快速连点的 bug 还没有修复，改为蓄力时间不足一半的时候无法发射」。

**改前的机械原因**：`scripts/components/weapon_holder.gd::_tick_charge()` 松开分支无条件出箭 —— `ratio = charge_ratio()` 只有 5% 时 `damage_for_charge(0.05)` 也返回轻射 3 点，且冷却只有 `fire_interval - charge_time`（0.05s）⇒ **连点的 DPS 高于蓄满**（3 点/0.05s 远大于 8 点/0.70s），弓实际被玩成「点射手枪」。`D-254` 放开「后摇里也能开始蓄力」后连点更容易，这个洞更明显。

| # | 落点 | 改法 |
|---|---|---|
| 1 | `scripts/components/weapon_holder.gd` | 新常量 `MIN_CHARGE_RATIO: float = 0.5`（一半 = 轻射与满蓄的中点） |
| 2 | `scripts/components/weapon_holder.gd::_tick_charge()` 松开分支 | `ratio < MIN_CHARGE_RATIO` ⇒ 清蓄力状态、`_cooldown = 0.0`、直接 return：不出箭、不生成弹体、不计冷却、可立刻重拉 |
| 3 | `tests/groups/g01_move_aim_shoot.gd` ③ | 原断言「快速点射 ⇒ 轻射 3 点」改为「**不出箭**」（`hits.is_empty()`） |
| 4 | 同上新增 | 连点 6 次（每次 2 帧）⇒ 一箭不出（用户报的复现路径） |
| 5 | 同上 ⑤ | 半蓄力用例改到 **0.7 倍**蓄力时间（原 0.5 正好卡在阈值上，帧数取整容易飘到 0.49 变假红） |

**为什么设 `_cooldown = 0` 而不是照常给冷却**：放空是「没拉开」而不是「射了一发」，给冷却会让玩家觉得点了没反应还罚站；清零后可以立刻重新拉弓，手感上「轻点 = 没拉」，不会有惩罚性卡顿。

**刻意不做**：不给放空加音效/文字提示（`Q78`）；不改 `damage_for_charge()` 的二次插值曲线（0.5 ⇒ 4 点仍是曲线值）；不改 `D-254` 的后摇可蓄力；不改 HUD 蓄力条（`_charge_ratio` 仍显示真实进度，只是不到一半松手会取消）。

**验收**：`g01_move_aim_shoot` 70 → **71 / 0**；权威全量 `lead169`（`-FixedFps 60`）= **2909 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**：① 阈值断言不要用「正好一半」的帧数（60fps 下 `_frames_for(0.325)` 可能少一帧 ⇒ ratio 0.49 ⇒ 假红），要么断言两侧、要么把用例挪到 0.7；② 放空分支必须清 `_charge_weapon`/`_charge_elapsed`，否则下一次 `_tick_charge` 会拿旧武器继续算；③ 放空**不要**发 `charge_released` 信号（HUD 会误播「放箭」反馈）。'''

ST = '''## §131c · 2026-10-24 · 弓蓄力下限（D-287）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 蓄力 `< 50%` 松手 = 放空：不出箭、不扣弹、不计冷却（可立刻重拉） | `scripts/components/weapon_holder.gd::_tick_charge()` |
| 2 | 阈值唯一出处 `MIN_CHARGE_RATIO = 0.5`（UI/测试禁止写 0.5 字面量做门限） | 同上常量 |
| 3 | 放空必须清 `_charging`/`_charge_weapon`/`_charge_elapsed`，且**不发** `charge_released` | 同上 |
| 4 | 蓄满循环不变：松手 `_cooldown = fire_interval - charge_time`（弓 0.05s） | 同上 |
| 5 | 连点不再更快：`<0.5` 一律零伤害，`>=0.5` 结算 `damage_for_charge(ratio)` | `scripts/data/weapon_data.gd::damage_for_charge()` |
| 6 | 测试 `g01_move_aim_shoot` 70 → 71 / 0，权威全量 `lead169` = 2909 / 0 / PASS / EXIT=0 | `_lead169_full.log` |'''

IF = '''## §75 · 2026-10-24 · 弓蓄力下限契约（D-287）

| 项 | 契约 |
|---|---|
| 阈值 | 唯一出处 `WeaponHolder.MIN_CHARGE_RATIO`（0.5）；调用点/测试不得写 `0.5` 字面量 |
| 判定位置 | 只在 `_tick_charge()` 的**松手**分支判；蓄力过程不判（按住不足一半也继续蓄） |
| 放空语义 | 不出箭、不生成弹体、不扣弹、`_cooldown = 0`、清 `_charging`/`_charge_weapon`/`_charge_elapsed` |
| 信号 | 放空**不发** `charge_released`（HUD/音效会误报「放箭」）；`charge_started` 已在按下时发过 |
| 与 `D-254` 的关系 | 后摇里仍可**开始**蓄力；只是不到一半松手不放箭 |
| 结算 | `ratio >= MIN_CHARGE_RATIO` 才走 `damage_for_charge(ratio)` 与 `_fire_gun()`，冷却照旧 `fire_interval - charge_time` |
| 测试 | `g01_move_aim_shoot` ③ 快速点射 ⇒ 不出箭；连点 6 次 ⇒ 一箭不出；⑤ 用 0.7 倍蓄力验「过半可发」（别用正好 0.5 的帧数） |'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q78' not in s
q = '| Q78 | **弓放空的两条自定口径**：① 蓄力不足一半松手 ⇒ 直接取消、**不给任何提示**（既没音效也没文字，手感上就是「白点了一下」）② 放空**不计冷却**（可立刻重拉，不罚站）。觉得该给个「拉弓不足」的短音或进度条闪烁说一声，都是加几行。 |\n'
s = s.replace(anchor, q + '\n' + anchor, 1)
wr(p, s, c)
print('Q78 added')
