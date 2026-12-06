# -*- coding: utf-8 -*-
"""D-228 完美通关（局内经验）落档。"""
import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def p(rel):
    return os.path.join(ROOT, rel)
def rd(rel):
    return io.open(p(rel), encoding='utf-8', newline='\n').read()
def wr(rel, s):
    io.open(p(rel), 'w', encoding='utf-8', newline='\n').write(s)
def app(rel, text):
    s = rd(rel).rstrip('\n')
    wr(rel, s + '\n\n' + text + '\n')

app('.team/DECISIONS.md', '''## D-228 · 2026-10-21 · 完美通关 = 本房间**血量从未下降**（局内经验 +3 / Boss +8）

**依据**：`Design/02-角色与成长.md` C15（用户原话「击杀，完美通关一个房间/BOSS即不受伤额外给一笔，**且应当让玩家能看到**」）、E6（逐房间独立判定）、E10（用户原话「回血不能算作完美，但是闪避和护盾可以，应当说是**血量没有下降过**才是条件」）、E54（只有战斗/精英/Boss 房参与完美判定）、E46（与血量绑定的角色靠击杀经验补偿，不改完美口径）。

**为什么现在做**：`DESIGN_AUDIT_2026-10-20.md` §3 B-1 第 3 条「完美通关判定 + `BOSS_PERFECT` 表零调用」。局内经验这一半不需要任何未决数值（奖励量自定并记 `Q32`），先落；掉落表那一半依赖 Boss 掉落口径 (a)/(b)/(c)（`Design/20 §7.5-②`）仍待用户拍板，⛔ 未动。

| # | 落地点 | 说明 |
| --- | --- | --- |
| 1 | `scripts/level/game.gd` `var _room_hp_drop: bool = false` | **置位标记**：只置 true、从不清除到本房结束 |
| 2 | `scripts/level/game.gd::_on_player_damaged()` | 订阅 `player.health.damaged`（**只在真扣血时发**）⇒ 护盾抵消/无敌帧/减伤吃掉都不置位 |
| 3 | `scripts/level/game.gd::_build_room()` | 每进一个房间 `_room_hp_drop = false`（E6 逐房独立） |
| 4 | `scripts/level/game.gd::_grant_perfect_clear(is_boss)` | 掉过血 ⇒ 返回 false 不发；否则 `_gain_run_exp(+3 / +8, allow_open = not is_boss)` |
| 5 | 房间清空处 | `hud.show_message("房间清空！完美通关 +3 经验")` 替代原提示（C15「必须看得见」） |
| 6 | `scripts/level/game.gd::_on_boss_died()` | 结算 / 续关前先 `_grant_perfect_clear(true)`；Boss 档 `allow_open = false`（⛔ 不能在 1.2s 死亡协程里弹三选一） |
| 7 | `tests/groups/g15_run_upgrades.gd` ⑦ | 5 项：未掉血发奖 / 掉血置位 / 掉血后补满也不算 / Boss 档更大 / 进新房清零 |

**自定值**（设计只给机制不给数，记 `Q32`）：`PERFECT_ROOM_EXP = 3`（≈3 只杂兵）、`PERFECT_BOSS_EXP = 8`。杂兵 1 / Boss 5 的既有口径不变。

**踩坑**：
1. **⚠ 判据必须是"掉过血"的置位标记，⛔ 不是"结束时血满不满"** —— 后者把「挨打后吃药补满」误判成完美（E10 明确回血不救回）。同理不能查 `current_health == max_health`。
2. 发奖会**跨级**：`exp 3 + 8 = 11` ⇒ 升到 2 级、`exp` 只剩 3。断言必须比「累计经验 = 已升级所需之和 + 当前剩余」，⛔ 不能比 `exp` 差值（第一版正是这样红的）。

**⛔ 刻意不做**：`LootTable.SourceKind.BOSS_PERFECT` 掉落接线（等 Boss 掉落口径）；守护/护盾类技能（工程里没有「护盾吸收」实体，减伤与无敌帧已天然算完美）；完美通关的额外音效/飘字（只做了 HUD 提示）。

**验收**：`g15_run_upgrades` 38 → **43 项 0 失败**；权威全量 **`lead95`（`-FixedFps 60`）= 2495 / 0 / PASS / EXIT=0**。''')

app('.team/STATE.md', '''## §80 · 2026-10-21 · 完美通关（局内经验，D-228）

| # | 事实 | 出处 |
| --- | --- | --- |
| 1 | 完美通关 = **本房间血量从未下降过**；掉过 1 点就永久取消（置位标记，回血不救回） | `scripts/level/game.gd` `_room_hp_drop` / E10 |
| 2 | 判据来源是 `Health.damaged` 信号（只在真扣血时发）⇒ 护盾/无敌帧/减伤吃掉都**不算**掉血 | `scripts/level/game.gd::_on_player_damaged()` |
| 3 | 每进一个房间清零（逐房独立，E6）；休息/小游戏/事件房不参与（E54） | `_build_room()` |
| 4 | 奖励：战斗房 +3 局内经验 / Boss 房 +8，且**必须弹提示**（C15） | `PERFECT_ROOM_EXP` / `PERFECT_BOSS_EXP` |
| 5 | Boss 档在 `_on_boss_died()` 里发，`allow_open = false`（⛔ 死亡协程里不弹三选一） | `_grant_perfect_clear(true)` |
| 6 | `BOSS_PERFECT` 掉落表仍未接线（依赖 Boss 掉落口径） | `DESIGN_AUDIT` §3 B-1 #3 |
| 7 | 测试：`g15_run_upgrades` 43 项；权威全量 `lead95`（`-FixedFps 60`）= 2495 / 0 / PASS / EXIT=0 | `_lead95_full.log` |''')

app('.team/INTERFACE.md', '''## §25 · 2026-10-21 · 完美通关契约（D-228）

| 项 | 契约 |
| --- | --- |
| 判定口径 | **本房间 `Health` 是否真的扣过血**。⚠ 置位标记 `_room_hp_drop` 只置 true、本房内不清除 |
| ⛔ 禁止 | 用「房间结束时的血量」或 `current_health == max_health` 判完美（嗑药补满会误判） |
| 信号 | 只认 `player.health.damaged` —— 它在 `Health.take_damage()` 真扣血时才发；新增"吸收类"防御（护盾）应让它保持这个语义 |
| 生命周期 | 每个房间构建（`_build_room()`）清零一次；⛔ 不要在房间中途清零 |
| 发奖 | `_grant_perfect_clear(is_boss) -> bool`；⛔ 不要在死亡 1.2s 协程里 `allow_open = true` |
| 数值 | `PERFECT_ROOM_EXP = 3` / `PERFECT_BOSS_EXP = 8`（自定值，`Q32` 待拍板） |
| 可见性 | 发奖必须配 `hud.show_message(...)`（`Design/02` C15） |''')

# Q32
P = p('.team/NIGHT_QUESTIONS.md')
s = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q32' not in s
q = '| Q32 | **完美通关的经验量**（`D-228`）：设计只写「额外给一笔」，没给数 ⇒ 现定战斗房 **+3**、Boss 房 **+8**（对照：杂兵 1 / Boss 5）。要改就是 `PERFECT_ROOM_EXP` / `PERFECT_BOSS_EXP` 两个常量。 |'
s = s.replace(anchor, q + '\n' + anchor)
wr('.team/NIGHT_QUESTIONS.md', s)
print('D-228 docs written')
