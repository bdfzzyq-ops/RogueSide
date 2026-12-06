import io, os
ROOT = r'D:\Project\Game'
def p(rel): return os.path.join(ROOT, rel)
def rw(rel, pairs):
    fp = p(rel); s = io.open(fp, encoding='utf-8', newline='\n').read()
    for old, new in pairs:
        assert s.count(old) == 1, (rel, s.count(old), old[:50])
        s = s.replace(old, new)
    io.open(fp, 'w', encoding='utf-8', newline='\n').write(s); print('patched', rel)
def app(rel, text):
    fp = p(rel); s = io.open(fp, encoding='utf-8', newline='\n').read().rstrip('\n')
    io.open(fp, 'w', encoding='utf-8', newline='\n').write(s + '\n' + text + '\n'); print('appended', rel)

D220 = '''
## D-220 · 2026-10-20 · F12 开发者模式：按**敌型**各 1 个木桩 + 全部套装件摆地上

【用户原话 2026-10-20】「f12 开发者模式中，每种敌人应当生成一个而非复数个」/「每种装备都应该出现在地上，武器也是，现在只有两个随机装备」。

**为什么**：改前按"行为外壳"每壳 3 个（`PER_TYPE := 3`）⇒ 11 个变体木桩里有一半是同一只怪的皮肤；地上只有 2 件随机装备样品，测不了别的部位 / 套装组合。

**落地**

| # | 东西 | 位置 |
| --- | --- | --- |
| 1 | `_spawn_dev_goblins()` 改成按 `EnemyTypeData.all_types()`（9 型，含 2 个 Boss）各 1 个，`PER_ROW = 5` 换行 | `scripts/level/game.gd` |
| 2 | 新 `_spawn_dev_enemy_of_type(type_id, pos)`：`dummy = true` **在 `add_child()` 之前**（`_ready()` 会进 AI 分支）、Boss 补 `dir_frame_w = 96`、`apply_type_hurt_radius()`、`died` 绑 `type_id` 重生、**`add_child()` 之后 `health.reset()`** | 同上 |
| 3 | 删掉 `_spawn_dev_dummy()` / `_on_dev_dummy_died()`（保留注释说明为什么删） | 同上 |
| 4 | 新 `_spawn_dev_armor_grid()`：`ArmorSet.builtin()` × `SlotIds.ARMOR` = **6 套 × 13 部位 = 78 件**，品质统一 0，行距 36px / 列距 104px，从 `0.70` 起排 | 同上 |
| 5 | 玩家出生点 `0.84 → 0.94`（下面被装备网格占了）；武器排仍在 `0.62`，手持物/金币/材料样品挪到 `0.52` | 同上 |
| 6 | 测试：`g08` 口径从"11 变体"改成"9 敌型"并新增"地上 78 件套装件"；`g10` 的"2 件样品"改成按 `ArmorSet.builtin().size() * SlotIds.ARMOR.size()` 算 | `tests/groups/g08_enemy_types.gd` / `g10_wiring_loot.gd` |
| 7 | `g05` 的"拾取范围外"选点从"往下 200px"改成"往上 260px"（下面现在是装备网格，会误捡） | `tests/groups/g05_pause_dev_cam.gd` |

**顺手修的真 bug**：`_spawn_dev_dummy()` 这条老路径是**唯一**没调 `health.reset()` 的刷怪路径 ⇒ 木桩血量 0/6，一碰就死、血条空。`_spawn_dev_enemy_of_type()` 里补上了（`Health.current_health` 初值就是 0，不是满血）。

**验证**：`--import` EXIT=0；`g08` 71/0、`g06` 401/0、`g05` 90/0、`g10` 全绿；权威全量 `lead90`（`-FixedFps 60`）= **2470 / 0 / PASS / EXIT=0**。

⛔ 刻意不做：按变体各 1 个（用户要的是"每种敌人一个"）、6 档品质全摆（78 × 6 = 468 件，地上没法走 —— 品质是数值不是新东西，锻造/掉落能出）。
'''

STATE75 = '''
## §75 · 2026-10-20 · 开发者模式按敌型 + 全量装备网格（D-220）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | F12 开发者房间现在按**敌型**各 1 个木桩（9 型含 2 Boss），不再按变体（原 11 个含同怪双皮肤） | `scripts/level/game.gd::_spawn_dev_goblins()` |
| 2 | 木桩 `dummy = true` 必须在 `add_child()` 之前；Boss 补 `dir_frame_w = 96`；死后 1s 按 `type_id` 原位置重生 | `_spawn_dev_enemy_of_type()` |
| 3 | 老路径漏了 `health.reset()`（木桩 0/6 血）⇒ 已修 | 同上 |
| 4 | 地上摆满全部套装件：`ArmorSet.builtin()` 6 套 × 13 部位 = 78 件，品质 0 | `_spawn_dev_armor_grid()` |
| 5 | 出生点 0.94 / 武器排 0.62 / 手持物 0.52 / 装备网格 0.70~0.83（行距 36px） | `_build_dev_room()` |
| 6 | 测试：g08 71/0（9 型 + 78 件）、g06 401/0、g05 90/0、g10 全绿；权威全量 `lead90`（`-FixedFps 60`）= 2470 / 0 / PASS / EXIT=0 | `_lead90_full.log` |
'''

rw('.team/DECISIONS.md', [])
app('.team/DECISIONS.md', D220)
app('.team/STATE.md', STATE75)

Q = '''| Q28 | **三档升级（白银/黄金/棱彩）的掉落权重**（`E41` 只给了数值档位，没给概率）：我先按 白银 60% / 黄金 30% / 棱彩 10% 实现，三选一每格**独立抽档**。要改就改一个权重表。另：E58 的"棱彩装备强化"两种读法（① 随机3件升1档 ② 直接拉满已最高的3件）设计推荐 ②，我按 ② 做。 |
| Q29 | **大厅改成一个房间**的坐标/交互细节未给：五个区域（中央篝火 / 左上靶场 / 右上武器库 / 左下田地 / 右下工坊）、玩家走位、右侧人物列表宽度、立绘面板字段顺序 —— 我按 `640×360` 视口先摆一版（区域用地面色块 + 装饰物标出，人物站桩待机），跑起来再按你手感调。 |
'''
fp = p('.team/NIGHT_QUESTIONS.md'); s = io.open(fp, encoding='utf-8', newline='\n').read()
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q28' not in s
s = s.replace(anchor, Q + '\n' + anchor)
io.open(fp, 'w', encoding='utf-8', newline='\n').write(s)
print('patched .team/NIGHT_QUESTIONS.md')
print('docs written')
