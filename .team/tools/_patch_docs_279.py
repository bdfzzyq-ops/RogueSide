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
    print('appended ' + rel)

D = '''## D-279 · 2026-10-24 · 小地图按节点类型分色 + 记号 + 最远列渐暗（附与 Design/03 的冲突清单）

用户反馈：「小地图仍然有问题，按照 `Design/03-关卡与房间.md` 修正地图逻辑，如果有与现在的冲突的记录下来」。

**真正的毛病**：`scripts/ui/hud.gd::_room_kind_color()` 只认三种状态 —— 休息（绿）/ BOSS（品红）/ **其余一律灰**。
小游戏房（老虎机）、恶魔房、精英房、普通战斗房在图上**长得完全一样**，所以「看图选路」只能靠记忆。
设计 `Design/03` E26 明确要求「节点**类型**可见（图标），内容不可见」，这一条一直没做到。

**改法（4 项）**
1. `scripts/ui/hud.gd` 新增 `static func room_kind_color(kind: int) -> Color`：战斗 = 灰、休息 = 绿、BOSS = 品红、
   小游戏 = `Palette.PLAYER_LIGHT`（亮蓝）、恶魔房 = `Palette.ENEMY_MID`（红）。`_room_kind_color(r)` 退化为
   「查房号拿 kind，再委托给它」。
2. `scripts/ui/hud.gd` 新增 `_draw_room_mark(rect, kind, alpha)`：在 12×12 格子里再叠一个**形状**记号
   （小游戏 = 金圆点、恶魔房 = 白菱形、休息 = 两条横杠当床、BOSS = 深色 X、战斗 = 不画）。
   理由：色盲/相邻色难分时形状也能认；⛔ 不写文字（12px 格子塞不下，且字体会糊）。
3. `scripts/ui/hud.gd::_draw_room_map()` 最远一列整列 `alpha *= 0.62`，做出设计要求的「渐隐边界」暗示前方还有路。
4. `tests/groups/g11_level_data.gd` 新增 2 项：5 个 kind 的颜色两两互不相同；小游戏 / 恶魔房不再是战斗那种灰。
   g11 135 → **137 / 0**。

**与 `Design/03-关卡与房间.md` 的冲突（按用户要求只记录，本轮不擅自改）**
- **C1 房间图规模**：设计 E51 是「每关三角形多列图」（第 1 关 5 列、1/3/5/7/9 房 = 25 房）；
  代码是手写 11 房 DAG、只有一处分支（`D-185`/`D-197`/`D-217` 的历史演进）。⇒ 小地图永远只能显示
  「当前 + 2 列」，形状与设计的三角形不一致。**改这个等于重做关卡生成**，不在本轮。
- **C2 节点类型数量**：设计 E27 列 8 类（战斗/精英/BOSS/小游戏/奖励/休息区/锻造房/恶魔房）；
  代码 `RoomType.Kind` 只有 5 个 —— 奖励箱与锻造房被折进休息层（`D-158`）。⇒ 图上不存在「奖励/锻造」独立节点。
- **C3 中间列随机**：设计 E82 是「中间列按权重抽（战斗 45 / 精英 15 / 奖励 15 / 小游戏 10 / 锻造 10 / 恶魔 5）」+ 保底；
  代码是固定 `room_types` 数组，无随机。
- **C4 已走过路径**：设计 E26 只规定「未来可见 2 层」，对**已走过**是否显示**没有规定**。
  现实现每帧从当前房 BFS 出未来两列，**不含历史** ⇒ `if ci < cur_col: c.a *= MAP_DIM_ALPHA` 是**死代码**。
  是否补一条「走过的轨迹」见 `Q71`（要补的话 HUD 需要 game 侧多传一份历史列表）。
- **C5 竖直分层**：设计 03-002 要求地牢多层（电梯/隧道/楼梯），并留了「小地图如何表达高度差」的开放问题
  （`Design/03:141`，未决）；代码是纯平面单层，无高度维度。
- 一致项（记录一下免得以为没对）：`D-54` 的「最后列 = BOSS、倒数第二列 = 休息」与代码 `boss_room_index = 10` /
  `REST = 9` 一致；E26「更远节点**不画**（不是画问号）」也与代码一致。

**刻意不做**：不加房间内敌人/宝箱内容预览（E26 明说「内容不可见」）；不改地图列结构（会把 g11 的
`room_map_columns()` 结构断言全部推翻，且与 E26 的「只可见 2 层」冲突）；不做竖直分层小地图（C5 未决）。

**踩坑**：`_room_kind_color()` 原来把「不在休息/BOSS 里」当默认灰，加类型时必须先加**颜色函数**再加记号，
否则色块相同、记号又小，改完看着还是「没变」。
'''

ST = '''## §127 · 2026-10-24 · 小地图类型分色 / 记号 / 渐暗（D-279）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 房图不再「只有休息和 BOSS 有颜色」：战斗灰 / 休息绿 / BOSS 品红 / 小游戏亮蓝 / 恶魔房红 | `scripts/ui/hud.gd::room_kind_color()` |
| 2 | 颜色之上再叠形状记号（小游戏金圆点 / 恶魔白菱形 / 休息床杠 / BOSS 的 X），⛔ 不写字 | `scripts/ui/hud.gd::_draw_room_mark()` |
| 3 | 最远一列整列 `alpha × 0.62` = 设计的「渐隐边界」，暗示前方还有路 | `scripts/ui/hud.gd::_draw_room_map()` |
| 4 | 已走过路径不画（E26 未规定）；`ci < cur_col` 的变暗分支因此是死代码，待 `Q71` 拍板 | 同上 |
| 5 | 与 `Design/03` 的 5 条冲突（房间图规模 C1 / 类型数量 C2 / 中间列随机 C3 / 已走过 C4 / 竖直分层 C5）已记入 `D-279`，⛔ 本轮不改关卡生成 | `.team/DECISIONS.md` D-279 |
| 6 | 测试：`g11_level_data` 135 → 137 / 0；权威全量 `lead154`（`-FixedFps 60`）= 2857 / 0 / PASS / EXIT=0 | `_lead154_full.log` |
'''

IF = '''## §68 · 2026-10-24 · 小地图绘制契约（D-279）

| 项 | 契约 |
| --- | --- |
| 类型配色 | 只能用 `GameHud.room_kind_color(kind) -> Color`；⛔ 不许在别处再写一份 `if kind == ...` 的颜色表 |
| 类型记号 | 只能用 `GameHud._draw_room_mark(rect, kind, alpha)`；新增 kind 时**颜色与记号要一起加**（只加颜色在小格子里仍难分） |
| 渐隐 | 最远一列统一 `alpha × 0.62`（`_draw_room_map()` 内）；⛔ 不要给更远的节点画「?」占位（E26：不渲染） |
| 可见范围 | 列仍由 `GameController._room_map_columns()` 决定 = 当前 + 未来 2 列；⛔ HUD 不要自行往前/往后扩列 |
| 已走过 | 当前不画历史（E26 未要求）；若以后要画，必须由 game 侧把历史列表传进 `set_room_map()`，⛔ HUD 不要自己猜 |
| 内容 | 只画类型，⛔ 不画房间内容（敌人 / 宝箱内容 / 掉落） |
| 测试 | `g11_level_data` 钉「5 个 kind 颜色互不相同」与「小游戏/恶魔房不是战斗灰」；改配色要同步这里 |
'''

Q = '''| Q71 | **小地图要不要显示「已经走过的路」**（`D-279`）：设计 E26 只规定「未来只能看 2 层」，对历史没规定。现在图上只有「当前 + 未来两列」，走过的房间不再出现（玩家会失去「我从哪儿来」的上下文）。要补的话我给最左边加一条变暗的轨迹列（会动到 `g11` 的列结构断言，得一起改）。不补也完全合规。 |
'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q71' not in s
s = s.replace(anchor, Q + '\n' + anchor, 1)
wr(p, s, c)
print('Q71 added')
print('docs written')
