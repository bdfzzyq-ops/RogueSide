from __future__ import annotations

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
    s = s.rstrip('\n') + '\n\n' + text + '\n'
    wr(p, s, c)
    print('appended', rel)


D = '''## D-305 · 2026-10-24 · 哥布林祭祀法杖：全自动毒雾喷枪 + 右键回血法阵

用户 2026-10-24：「哥布林祭祀法杖持续发射绿色毒雾像喷火枪一样，对命中的敌人施加 3/s、持续 3s 的毒 dot 伤害，该伤害可叠加，每 0.5s 叠加一次，右键可以召唤回血法阵，在法阵中每秒可以恢复 3 点血量，法阵存在时间为 3s，该技能 cd 为 20s」。

改前：祭祀法杖是 0.95 秒一发的普通单体弹，右键是 `poison_edge`（毒刃，8 秒 CD）。

| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/data/weapon_data.gd` | 新增 `poison_dps: int` / `poison_ticks: int`（毒是**武器数据**，不是在 player 里按武器 id 分支） |
| 2 | `scripts/data/weapon_library.gd::_goblin_shaman_staff()` | 改成喷枪：`automatic = true`、`fire_interval = 0.06`、`damage = 1`、`bullet_speed = 320`、`bullet_lifetime = 0.20`（= 极短射程）、`spread_deg = 16`、`color = GOBLIN_Y_MID`（绿）、`poison_dps = 3`、`poison_ticks = 3`；击退 0.35、震屏 0.30；`skill_id = &"heal_circle"`、`skill_cooldown = 20` |
| 3 | `scripts/actors/player.gd::_on_weapon_hit()` | 命中时若当前武器 `poison_dps > 0`，按「每 0.5s 最多加一层」给受害者上 `DotSource`；key 用轮转的 `poison_stack_%d`（0..5）绕开「同 key 只刷新不叠加」 |
| 4 | `scripts/actors/player.gd::_cast_heal_circle()` | 在脚下生成 `HealCircle`，挂 `get_parent()`（`entities`）下 ⇒ 换房随房间一起清 |
| 5 | `scripts/combat/heal_circle.gd`（新） | 半径 48、存在 3s、圈内每秒回 3 点（走 `Health.heal()`），地面椭圆表现（`draw_set_transform` 压扁 Y×0.6） |

口径：毒层数上限 = 3s ÷ 0.5s = **6 层**（每层 3 dps × 3 跳 × 1.0s 间隔）；闸门存在受害者 meta `poison_last_ms`；回血只走 `Health.heal()`，⛔ 不直接改 `current_health`。

验收：`g10_wiring_loot` +6 项（喷枪参数 / 毒数据 / 技能 id 与 20s CD / 0.5s 内只加一层、放开闸门后 2 层 / 法阵生成与冷却 / 圈内回血）；权威全量 `lead189`（`-FixedFps 60`）= 2999 / 0 / PASS / EXIT=0。

踩坑：① `DotSource.apply_to` 同 `source_key` 是**刷新**不是叠加（`Design/14 §9.1`），要叠层只能换 key；② `HealCircle` 挂在 `entities` 不是 `main`，测试里找它要遍历 `main.entities.get_children()`；③ 冷却断言不能 `is_equal_approx(x, 20.0)`（异步会走掉几帧），用 `>= 19.5`。'''

D2 = '''## D-306 · 2026-10-24 · 木制 / 宝石法杖的弹速「由慢到快」

用户 2026-10-24：「木制/宝石法杖的弹速修改为由慢到快」。

| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/data/weapon_data.gd` | 新增 `bullet_accel: float = 0.0`（px/s²） |
| 2 | `scripts/data/weapon_library.gd` | 木制法杖与宝石法杖各设 `bullet_accel = 520.0`（起手仍是 360，越飞越快） |
| 3 | `scripts/combat/bullet.gd` | `_physics_process` 里 `if bullet_accel > 0.0: speed += bullet_accel * delta`，位移用加速后的 `speed`；默认 0 ⇒ 旧行为逐位等价 |
| 4 | `scripts/combat/bullet_spawner.gd` | 从武器拷 `b.bullet_accel = weapon.bullet_accel` |

口径：加速度只影响飞行，不改 `fire_interval` / 伤害；宝石法杖继承木制法杖的加速度（同一套 520）。⛔ 不要用「先慢速飞 0.2s 再跳到全速」那种阶跃，玩家会觉得卡帧。'''

D3 = '''## D-307 · 2026-10-24 · 非战斗房没那么密 + 宝箱房在小地图上看得见 + 小游戏房红色 777

用户 2026-10-24 三句话：①「宝箱房和小游戏房出现的概率是否过高了？我第一大关感觉能遇到三次非战斗房间」②「宝箱房没有在小地图上提前显示出来」③「老虎机房间在小游戏上应当用红色的 777 来代表」。

| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/data/room_graph.gd` 权重 | 战斗 45→**60**、精英 15、宝箱 15→**12**、小游戏 10→**8**、恶魔 5（总 100） |
| 2 | `scripts/data/room_graph.gd::_cap_non_combat()` | **整关非战斗房（宝箱/小游戏/恶魔）最多 2 间**，超出随机退回战斗房 |
| 3 | `scripts/data/room_graph.gd::_assign_kinds()` | 宝箱保底从「每个中间列 ≥1」改成「**整关 ≥1**」（这是"一局撞三次"的机械原因：7 列时 4 个中间列各保底 1 个） |
| 4 | `scripts/ui/hud.gd::room_kind_color()` | 新增 TREASURE = 金色 `(0.95,0.82,0.35)`、ELITE = 偏暖灰；改前两者都落到「默认灰 = 普通战斗房」，所以宝箱房在地图上根本看不出来 |
| 5 | `scripts/ui/hud.gd::_draw_room_mark()` | 小游戏房记号从「金圆点」改成**红色 777**（12px 格子画不下字，用三段"7"形横杠）；宝箱房加箱子记号（深色箱体描边 + 金色锁扣小块） |

口径：小地图仍只显示「当前 + 未来两列」（`Design/03` E26），所以宝箱房只能提前两格可见；要更远就得改可见层数（会剧透路线）。非战斗房上限 2 是**整关**的，不是每列。⛔ 不要为了让宝箱必现而恢复按列保底。

验收：`g27_room_graph` 27 → **28 / 0**（"整关 ≥1 宝箱房"与"非战斗房 ≤2"两条；旧的"每个中间列 ≥1"作废）；`g28_live_graph` 14 / 0；权威全量 `lead189`（`-FixedFps 60`）= **2999 / 0 / PASS / EXIT=0**。

踩坑：改保底策略时 g27 里那条按列的旧断言必须先改，否则 `col2=false` 会红；断言字符串要整行匹配（带尾巴的 `_check(...)` 分段替换容易 `substring not found`）。'''

ST = '''## §131r · 2026-10-24 · 祭祀法杖毒雾喷枪 + 回血法阵（D-305）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 祭祀法杖 = 全自动短射程喷枪（0.06s/发、弹命 0.20s、散布 16°、单发 1 伤） | `scripts/data/weapon_library.gd::_goblin_shaman_staff()` |
| 2 | 毒是武器数据：`poison_dps = 3` / `poison_ticks = 3` | `scripts/data/weapon_data.gd` |
| 3 | 叠层 = 轮转 key `poison_stack_%d`（6 层上限）+ 受害者 meta `poison_last_ms` 闸门（500ms） | `scripts/actors/player.gd::_on_weapon_hit()` |
| 4 | 右键回血法阵：半径 48 / 3s / 圈内 3 HP/s / CD 20s | `scripts/actors/player.gd::_cast_heal_circle()`、`scripts/combat/heal_circle.gd` |
| 5 | 法阵挂在 `entities` 下（换房自动清），回血只走 `Health.heal()` | `scripts/combat/heal_circle.gd::_process()` |
| 6 | 测试：`g10_wiring_loot` +6；权威全量 `lead189` = 2999 / 0 / PASS / EXIT=0 | `_lead189_full.log` |

## §131s · 2026-10-24 · 法杖弹速由慢到快（D-306）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | `WeaponData.bullet_accel`（px/s²），木制/宝石法杖 520 | `scripts/data/weapon_data.gd`、`scripts/data/weapon_library.gd` |
| 2 | 子弹每帧 `speed += bullet_accel * delta`，位移用加速后的 speed | `scripts/combat/bullet.gd::_physics_process()` |
| 3 | 由 `BulletSpawner` 从武器拷贝，敌人子弹不设 ⇒ 0 | `scripts/combat/bullet_spawner.gd` |

## §131t · 2026-10-24 · 非战斗房密度 / 小地图宝箱与小游戏记号（D-307）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 权重：战斗 60 / 精英 15 / 宝箱 12 / 小游戏 8 / 恶魔 5 | `scripts/data/room_graph.gd::WEIGHT_*` |
| 2 | 整关非战斗房（宝箱/小游戏/恶魔）最多 **2** 间，超出退回战斗 | `scripts/data/room_graph.gd::_cap_non_combat()` |
| 3 | 宝箱保底改为**整关 ≥1**（原按中间列各保底 1 个） | `scripts/data/room_graph.gd::_assign_kinds()` |
| 4 | 小地图颜色：宝箱金 `(0.95,0.82,0.35)`、精英偏暖灰；小游戏亮蓝不变 | `scripts/ui/hud.gd::room_kind_color()` |
| 5 | 小地图记号：小游戏 = 红色 777 三段横杠、宝箱 = 箱子轮廓 + 金色锁扣 | `scripts/ui/hud.gd::_draw_room_mark()` |
| 6 | 测试：`g27_room_graph` 28 / 0、`g28_live_graph` 14 / 0、`lead189` 2999 / 0 | `_lead189_full.log` |'''

IF = '''## §90 · 2026-10-24 · 祭祀法杖 / 法杖弹速 / 房图密度契约（D-305..D-307）

| 项 | 契约 |
|---|---|
| 毒数据 | 只能来自 `WeaponData.poison_dps` / `poison_ticks`；⛔ 不许在 `player.gd` 里按武器 id 写死数字 |
| 叠层 | `DotSource.apply_to` 同 `source_key` = **刷新不叠加**（`Design/14 §9.1`）；要叠层必须换 key（现有实现轮转 `poison_stack_%d`，6 层封顶） |
| 叠层频率 | 闸门存受害者 meta `poison_last_ms`，间隔常量 `POISON_STACK_GAP_MS = 500`；⛔ 不要用全局计时器（会串到别的敌人身上） |
| 回血 | 只能 `Health.heal()`；法阵挂 `entities`（换房自动清），⛔ 不挂 player、不挂 main |
| 法阵参数 | 半径 48 / 3s / 3 HP/s / CD 20s，数字只在本文件与武器数据两处 |
| 弹速加速 | 只走 `WeaponData.bullet_accel` + `Bullet.bullet_accel`；默认 0 必须逐位等价旧行为 |
| 房图权重 | 只能改 `WEIGHT_*` 常量与 `MAX_NON_COMBAT`；⛔ 不要在 `_assign_kinds` 里再写"按列保底" |
| 地图颜色 | 所有房型必须有显式颜色分支；⛔ 不要再让新类型落到默认灰（宝箱房就是这么消失的） |
| 地图记号 | 12px 格子内只许画形状（点/线/小方块），⛔ 不写文字；小游戏房 = 红色 777 三段横杠 |'''

app('.team/DECISIONS.md', D)
app('.team/DECISIONS.md', D2)
app('.team/DECISIONS.md', D3)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

# Q 区：在 "## 三、" 前插入
p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q91' not in s
q = ('| Q91 | **D-305..D-307 的几条自定口径**：① 毒最多 6 层（3s ÷ 0.5s），每层 3 dps、每次单击重刷 3s 计时；'
     '② 非战斗房整关上限 2 间（宝箱/小游戏/恶魔合计），超出随机退回战斗房；③ 小游戏房用红色 777 三段横杠而不是金圆点。'
     '觉得哪条要改说一声，都是常量或一个 draw 分支。 |\n')
s = s.replace(anchor, q + '\n' + anchor, 1)
wr(p, s, c)
print('Q91 added')
print('docs written')
