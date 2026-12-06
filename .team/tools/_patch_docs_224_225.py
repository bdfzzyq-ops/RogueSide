import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def p(rel):
    return os.path.join(ROOT, rel)


def rd(rel):
    return io.open(p(rel), encoding='utf-8', newline='\n').read()


def wr(rel, s):
    io.open(p(rel), 'w', encoding='utf-8', newline='\n').write(s)


def app(rel, text):
    s = rd(rel).rstrip('\n')
    wr(rel, s + '\n\n' + text.strip('\n') + '\n')
    print('appended', rel)


D224 = '''
## D-224 · 2026-10-21 · 局内三选一改成白银 / 黄金 / 棱彩三档（E41）

**依据**：`Design/02:458-503`（E41，用户原话「每种升级分三个档位 —— 白银 / 黄金 / 棱彩」）。
本来只是**用户 2026-10-20 七条批次里的第 2 条**（「三选一并没有按照 design 中提到的分为白银黄金棱彩三种」）。

**为什么改**：D-196 落地时把 9 种强化写成固定数值（≈ 白银档），没有档位概念，
与 E41 的三档表差一整层；用户看到的是「永远同样的数值」。

| 项 | 落地 |
| --- | --- |
| 1 | `scripts/data/run_upgrades.gd`：每个池条目改成 `{"id","name","tiers":[{amount,desc},…,null]}`，`null` = 该档不出；新增 `TIER_NAMES = ["白银","黄金","棱彩"]`、`TIER_WEIGHTS = [60,30,10]`、`static func _roll_tier()` 只在**存在的档**里归一化权重（射速没有棱彩 ⇒ 60:30 重新归一） |
| 2 | 数值（E41）：生命上限 **+2.5 / +5 / +15 %**；移速 1/2/5 %；暴击率 5/10/25 %；吸血 1/2/3；无敌时间 0.05/0.10/0.20 s；抗性 5/10/20 %；武器伤害 5/10/30 %；射速 10/20/—；换弹 10/20/35 % |
| 3 | 生命档从「+2 点固定」改成**百分比**：`scripts/actors/player.gd` 新 `add_run_max_hp_percent(pct)`，按 `base = max_health - _applied_run_hp_bonus` 算增量 ⇒ 可叠加、与顺序无关；`game.gd::_apply_run_upgrade()` 的 `&"max_hp"` 分支改名 `&"max_hp_pct"` |
| 4 | `scripts/ui/upgrade_screen.gd:74` 候选行改成 `【档位·类别】名字：描述`（`【白银·角色强化】强健心脏：最大生命 +2.5%`），测试数「【」不受影响 |
| 5 | 测试 `tests/groups/g15_run_upgrades.gd`：④ 改成造黄金档 `max_hp_pct` 5% 断言真实落值；⑤ 收尾改成与「任何强化之前」的基线比较（⛔ 不写死 500：那是脚手架）；新增 ⑥ 三档：每条候选都带 `tier`/`tier_name`、分布 ≈ 60/30/10（实测 62.0 / 30.0 / 8.0）、射速没有棱彩档、生命档是百分比不是 +2 点 ⇒ **38 项 0 失败** |
| 6 | 权威全量 `lead92`（`-FixedFps 60`）= **2489 / 0 / PASS / EXIT=0** |

**自定值（设计没写概率，Q28）**：白银 60 / 黄金 30 / 棱彩 10，每个候选格**独立**掷档。
设计只给了「有三档」和每档数值，没给权重。

**⛔ 刻意不做（Q31）**：① **暴击伤害**档（+10/20/50 %）—— 要新增 `run_crit_mult_add` 并穿透
`weapon_library.gd::CRIT_MULTIPLIER = 2.0`、每把武器的 `crit_multiplier`、近战暴击链路，
是**新的伤害乘区**，本轮不塞；② **弹匣容量 +50 %（仅棱彩）**—— `magazine_size` 在共享的
`WeaponData` 资源上，改它等于改所有同型武器（D-196 当初就为这个跳过）；
③ 装备类强化（黄金升 3 个随机部位 / 棱彩升最高 3 件）—— 需要一整套「装备强化」子系统，
`Design/02:492-503` 也只是方向。

**踩坑**：测试里 `var sum := counted[0] + counted[1] + counted[2]`（`counted` 是未定型的 `Array`）
⇒ `Parse Error: Cannot infer the type of "sum" variable`；GDScript 的 Variant 推断警告被当错误处理，
必须显式 `var counted: Array[int]` + `var sum: int = int(...) + ...`。另外**脚本 parse error 会让
headless 场景加载失败、进程不退出、日志一个字不写**（本轮它伪装成「死循环」，浪费了一轮排查）。
'''

D225 = '''
## D-225 · 2026-10-21 · 狙击枪：关自动瞄准 + 镜头以鼠标为中心（仍保玩家在屏内）

**用户原话（2026-10-20 七条批次第 3 条）**：「玩家手持狙击枪时，辅助瞄准应当不生效，
且摄像头切换为以鼠标为中心的同时保证玩家仍在屏幕范围内」——目的是**打得着远处目标**。

**为什么做成武器数据字段**：⛔ 不在代码里 `if weapon.id == "sniper"`。加新枪 / 换皮肤 /
以后加「狙击类」第二把，只改数据。

| 项 | 落地 |
| --- | --- |
| 1 | `scripts/data/weapon_data.gd` 新增两个导出字段：`disables_auto_aim: bool = false`、`mouse_centered_camera: bool = false` |
| 2 | `scripts/data/weapon_library.gd::_sniper()` 两个都置 `true`（13 把里只有它） |
| 3 | `scripts/actors/player.gd::_update_aim()`：`current_weapon().disables_auto_aim` ⇒ 直接走 `_raw_aim_direction()`，**不经过** `auto_aim.resolve()`；其余 12 把照旧 |
| 4 | `scripts/level/game.gd::_update_camera()`：`_sniper_camera_active()` 为真时镜头 = `_mouse_camera_target()`，否则仍是 `player.global_position` |
| 5 | `_mouse_camera_target()`：取鼠标世界坐标，再夹进「玩家 ± (半屏 − `SNIPER_CAM_MARGIN` = 96 px)」⇒ 玩家永远离屏幕边缘 ≥ 96 px；镜头 `limit_*` 仍由 `_configure_camera()` 管，出不了房间 |
| 6 | 新测试组 `tests/groups/g24_sniper.gd` **9 项**：① 13 把里只有狙击枪挂这两个字段；② 狙击枪方向 = 原始指向且 `auto_aim.has_target()` 为假，对照步枪会被掰 >2°；③ 狙击枪进鼠标居中模式、偏移被夹住、玩家仍在屏内，换回手枪镜头回玩家 ⇒ 0 失败 |
| 7 | 权威全量 `lead92`（`-FixedFps 60`）= **2489 / 0 / PASS / EXIT=0** |

**为什么用「鼠标位置 + 夹住」而不是「玩家与鼠标的中点」**：中点做法在鼠标贴到玩家身上时
镜头几乎不动（看远处仍然只剩半屏），而「直接用鼠标 + 夹住」在玩家靠近屏幕边缘时才会让镜头让位，
这正是想要的：**平时看鼠标，快出屏时镜头自动退让**。

**⛔ 刻意不做**：开镜（缩放/变焦）、准星放大、狙击枪的屏息/稳定条、右键切换倍镜——
用户只要求「辅助瞄准不生效 + 镜头跟鼠标」，其余是另一个功能。
'''

S77 = '''
## §77 · 2026-10-21 · 局内三档强化（D-224）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 三选一候选带**档位**：白银 / 黄金 / 棱彩（`TIER_NAMES`），每个格子独立掷档，默认权重 60/30/10（设计未给概率，Q28） | `scripts/data/run_upgrades.gd` `TIER_WEIGHTS` / `_roll_tier()` |
| 2 | 每档数值按 E41：生命上限 2.5/5/15 %、移速 1/2/5 %、暴击 5/10/25 %、武器伤害 5/10/30 %、射速 10/20/—、换弹 10/20/35 %；吸血 1/2/3、无敌 0.05/0.10/0.20 s、抗性 5/10/20 % 为自定（Q31） | `scripts/data/run_upgrades.gd` 池条目 `tiers` |
| 3 | 生命档是**百分比**，按「当前基础上限 = max_health − 已加增量」算 ⇒ 可叠加、与顺序无关 | `scripts/actors/player.gd::add_run_max_hp_percent()`；`scripts/level/game.gd::_apply_run_upgrade()` 的 `&"max_hp_pct"` |
| 4 | 候选行文案：`【档位·类别】名字：描述` | `scripts/ui/upgrade_screen.gd:74` |
| 5 | 测试 `g15_run_upgrades` 38 项 0 失败（含档位分布 / 射速无棱彩 / 生命百分比） | `tests/groups/g15_run_upgrades.gd` ⑥ |
| 6 | 权威全量 `lead92`（`-FixedFps 60`）= 2489 / 0 / PASS / EXIT=0 | `_lead92_full.log` |
'''

S78 = '''
## §78 · 2026-10-21 · 狙击枪：不吃辅助瞄准 + 鼠标居中镜头（D-225）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 武器数据新增两个字段 `disables_auto_aim` / `mouse_centered_camera`，**只有狙击枪**为真 | `scripts/data/weapon_data.gd`；`scripts/data/weapon_library.gd::_sniper()` |
| 2 | 狙击枪瞄准方向 = 鼠标原始方向，完全跳过 `AutoAim.resolve()` | `scripts/actors/player.gd::_update_aim()` |
| 3 | 狙击枪下镜头跟随鼠标，但被夹在「玩家 ± (半屏 − 96 px)」里 ⇒ 玩家离屏幕边缘 ≥ 96 px | `scripts/level/game.gd::_mouse_camera_target()` / `SNIPER_CAM_MARGIN = 96.0` |
| 4 | 换回其它武器镜头立刻回玩家（逐帧判定，无状态残留） | `scripts/level/game.gd::_update_camera()` |
| 5 | 新测试组 `g24_sniper` 9 项 0 失败（字段 / 方向 / 对照步枪 / 镜头夹取 / 回退） | `tests/groups/g24_sniper.gd` |
| 6 | 权威全量 `lead92`（`-FixedFps 60`）= 2489 / 0 / PASS / EXIT=0 | `_lead92_full.log` |
'''

IF23 = '''
## §23 · 2026-10-21 · 强化档位与狙击镜头契约（D-224 / D-225）

| 项 | 契约 |
| --- | --- |
| `WeaponData.disables_auto_aim` | 默认 `false`；为真时 `PlayerController._update_aim()` 跳过 `AutoAim.resolve()`。⛔ 不许在玩家脚本里写武器 id 判断 |
| `WeaponData.mouse_centered_camera` | 默认 `false`；为真时 `GameController._update_camera()` 用 `_mouse_camera_target()` |
| `GameController.SNIPER_CAM_MARGIN` | `96.0` px，玩家离屏幕边缘的最小距离；镜头偏移上限 = 半屏 − 该值 |
| `RunUpgrades.TIER_NAMES` / `TIER_WEIGHTS` | 档位名与权重（60/30/10）；候选条目必须有 `tier` / `tier_name` / `amount` / `desc` |
| 加新强化项 | 在池里加 `{"id","name","tiers":[白银,黄金,棱彩]}`；某档不提供写 `null`（权重自动在剩余档归一化）。⛔ 不要写死单值 |
| 生命类强化 | 一律走 `add_run_max_hp_percent(pct)`；⛔ 直接改 `health.max_health` 会破坏 `_applied_run_hp_bonus` 账本（开新局归零会少扣） |
| 测试 | 强化档位 `g15_run_upgrades`；狙击 `g24_sniper` |
'''

# 1) DECISIONS
app('.team/DECISIONS.md', D224)
app('.team/DECISIONS.md', D225)
# 2) STATE
app('.team/STATE.md', S77)
app('.team/STATE.md', S78)
# 3) INTERFACE
app('.team/INTERFACE.md', IF23)

# 4) NIGHT_QUESTIONS: Q28 改状态 + 新增 Q31（若没有）
s = rd('.team/NIGHT_QUESTIONS.md')
assert '## 三、' in s
q31 = ('| Q31 | **三档强化里我没做的两项**（`D-224`）：① 暴击伤害 +10/20/50% —— 要新开一个伤害乘区；'
       '② 弹匣 +50%（仅棱彩）—— `magazine_size` 在共享 `WeaponData` 上。外加 吸血 1/2/3、无敌 0.05/0.10/0.20 s、'
       '抗性 5/10/20 % 三个 E41 没给数值的档是我拍的。要哪个说一声。 |\n')
if 'Q31' not in s:
    s = s.replace('## 三、', q31 + '\n## 三、', 1)
    print('Q31 inserted')
# Q28 标记为已按默认落地
old28 = '| Q28 |'
i = s.index(old28)
j = s.index('\n', i)
s = s[:i] + ('| Q28 | ~~三档强化的概率~~ ✅ **2026-10-21 已按默认落地（`D-224`）**：白银 60 / 黄金 30 / 棱彩 10，'
             '每格独立掷档，数值照 E41。要改权重只动 `RunUpgrades.TIER_WEIGHTS`。 |') + s[j:]
wr('.team/NIGHT_QUESTIONS.md', s)
print('Q28 updated')
print('docs written')
