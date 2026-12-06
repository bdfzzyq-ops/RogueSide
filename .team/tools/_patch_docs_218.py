import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def p(rel):
    return os.path.join(ROOT, rel)


def rw(rel, pairs):
    path = p(rel)
    s = io.open(path, encoding='utf-8', newline='\n').read()
    for old, new in pairs:
        assert s.count(old) == 1, (rel, s.count(old), old[:60])
        s = s.replace(old, new)
    io.open(path, 'w', encoding='utf-8', newline='\n').write(s)
    print('patched', rel)


def app(rel, text):
    path = p(rel)
    s = io.open(path, encoding='utf-8', newline='\n').read()
    s = s.rstrip('\n') + '\n\n' + text
    io.open(path, 'w', encoding='utf-8', newline='\n').write(s)
    print('appended', rel)


D218 = '''## D-218 · 2026-10-20 · 第二大关沙漠主题（地板 / 墙 / 装饰）+ 环境粒子

**用户口径**（2026-10-20）：「继续完善第一大关的视觉效果，并着手第二大关」。
第 1 关是森林（`D-...`，2026-10-17 用户要求），第 2 关此前只有 `STAGE_TERRAIN` 第 2 行的
**底色**是沙漠，地板/墙/掩体全部回退成通用石质图 —— 一进第 2 关就"换色不换皮"。

**为什么自己画（不花生成额度）**
① 森林那套 `forest_floor` / `forest_hedge` / `decor_*` 本来就是 Pillow 脚本画的，
用色也**不在** `palette.gd` 的 42 色里（森林走自己的绿：`#345832` / `#2E5430` / `#44743E` …）
⇒ 主题装饰图不要求进调色板；② 沙漠素材要跟森林**同一支笔**（平涂、硬边、`#1A1420` 1px 描边、
6~13 色、底部 12% 低透明黑投影），出图管线做不到这种"逐像素对齐"的确定性；
③ 余额 326 代、暂停线 300，环境美术不值得吃额度。

**落地**
| # | 项 | 锚点 |
| --- | --- | --- |
| 1 | 生成器（确定性、可重跑） | `.team/tools/_gen_desert_decor.py`：`desert_floor` 32×32 / `desert_wall` 32×32 / `decor_obelisk` 64×96 / `decor_ruin` 96×96 / `decor_bones` 64×64 / `decor_cactus` 64×64 / `decor_pots` 48×48 / `decor_skull` 32×48，输出 `assets/sprites/decor/` |
| 2 | 主题开关 | `scripts/level/arena_floor.gd`：`is_desert() -> stage == 2`；`set_stage()` 新增 `elif is_desert(): floor_texture = DESERT_FLOOR / wall_texture = DESERT_WALL`；`is_forest()` 保持 `stage == 1` |
| 3 | 装饰选图 | 同文件 `decor_texture_for()`：沙漠 ≥96 ⇒ 废墟/方尖碑；≥64 ⇒ 骨堆/仙人掌/陶罐；其余 ⇒ 兽骨。森林分支逐字不动（g06 钉着） |
| 4 | 掩体碰撞 | `pillar_collision_rect()` 去掉"非森林直接返回逻辑矩形"的提前返回 ⇒ 沙漠也走 `decor_solid_rect()`（alpha bbox 内缩 4px、底部去 12% 影子）；非主题关（3~5）`decor_texture_for()` 返回 null ⇒ 仍返回逻辑矩形 |
| 5 | 环境粒子（**第 1 关也受益**） | `scripts/level/ambient_fx.gd`（`class_name AmbientFx`）：森林 = 落叶 + 萤火，沙漠 = 横向飞沙，其余关全停。用 `CPUParticles2D` 不给 `texture`（画纯色方块），`local_coords = false`；挂在 `World` 下、排在 `Floor` 之后 ⇒ 盖地面、被 `Entities` 压住 |
| 6 | 接线 | `scripts/level/game.gd`：`var ambient_fx: AmbientFx` + `func _apply_ambient()`；`_ready()` 里 `$World.add_child()`；4 处房间构建（普通/休息/小游戏/事件）在 `floor_node.setup()` 后各调一次 |
| 7 | 测试 | `tests/groups/g06_anim_terrain.gd` 新增 `_test_desert_theme_decor()`：`is_desert()` 真且 `is_forest()` 假、地板/墙贴图路径、6 张装饰常量、按尺寸选池且**确定性**、装饰掩体碰撞 ≠ 逻辑矩形、切回第 1 关恢复森林。α-bbox 表新增 6 条（`decor_obelisk` (12,11,40,85) / `decor_ruin` (8,44,88,52) / `decor_bones` (6,18,53,46) / `decor_cactus` (12,12,44,52) / `decor_pots` (6,22,40,26) / `decor_skull` (1,9,31,39)）；C28「石质主题」反例从第 2 关挪到第 3 关 |

**验收**
- `--import` EXIT=0；`--check-only` 两个脚本 Parse Error 0；
- `g06_anim_terrain` = **399 / 0**（357 → +42：沙漠主题用例 + 6 条 bbox）；
- 权威全量 `lead88`（`-FixedFps 60`）= **2467 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0 ⇒ ✅ GREEN。

**踩坑**
- ① `CPUParticles2D` **没有** `EMISSION_SHAPE_BOX`（那是 3D 的 `CPUParticles3D`）⇒ 2D 用 `EMISSION_SHAPE_RECTANGLE` + `emission_rect_extents: Vector2`；
- ② 用 shell heredoc 往 GDScript 里插 `$World` 会被 shell 吃掉 `$W` ⇒ 变成 `.add_child(...)`（`Parse Error: Expected statement, found "."`）；改脚本文件写、或事后再 `edit` 补回；
- ③ 第 2 关从"石质通用关"变成主题关后，凡是**拿第 2 关当"非主题"反例**的用例都会红（g06 C28 两处）⇒ 反例统一挪到第 3 关。

**⛔ 刻意不做**：第 3~5 关主题（没定主题方向）、沙漠专属 BGM（`Bgm` 只按房型切）、沙尘暴等"会挡视线"的效果（先只做空气感）。
'''

STATE = '''## §74 · 2026-10-20 · 第二大关沙漠主题 + 环境粒子（D-218）

| # | 事实 | 出处 |
| --- | --- | --- |
| 1 | 第 2 关视觉 = 沙漠：`desert_floor` / `desert_wall` / 6 张装饰（方尖碑、废墟、骨堆、仙人掌、陶罐、兽骨），全部 Pillow 确定性生成、不进 42 色板（与森林同规矩） | `assets/sprites/decor/`、`.team/tools/_gen_desert_decor.py` |
| 2 | `ArenaFloor.is_desert()` = `stage == 2`；`set_stage()` 森林 / 沙漠 / 其余三分支 | `scripts/level/arena_floor.gd` |
| 3 | 沙漠装饰按尺寸选池（≥96 / ≥64 / 其余），同矩形永远同图（哈希，不用 RNG，避免掩体每帧换脸） | 同上 `decor_texture_for()` |
| 4 | 沙漠掩体碰撞 = 装饰图实心区（alpha bbox 内缩 4px、底 12% 影子不算）⇒ 跟"看得见的形状"一致 | 同上 `pillar_collision_rect()` |
| 5 | 环境粒子 `AmbientFx`：第 1 关落叶 + 萤火、第 2 关横向飞沙、其余关停；`CPUParticles2D` 无贴图（纯色方块），挂 `World` 下排在 `Floor` 之后 ⇒ 盖地面、被角色压住 | `scripts/level/ambient_fx.gd`、`scripts/level/game.gd::_apply_ambient()` |
| 6 | 测试：`g06` 399 / 0（新增沙漠主题 11 条 + α-bbox 6 条）；权威全量 `lead88`（`-FixedFps 60`）= **2467 / 0 / PASS / EXIT=0** | `tests/groups/g06_anim_terrain.gd`、`_lead88_full.log` |
'''

IFACE = '''## §21 · 2026-10-20 · 关卡主题契约（森林 / 沙漠，D-218）

| 项 | 契约 |
| --- | --- |
| 主题判定 | `ArenaFloor.is_forest()` = `stage == 1`；`is_desert()` = `stage == 2`；两者互斥 |
| 主题切换 | 只走 `ArenaFloor.set_stage(stage)`（`GameController._build_room()` 在 `floor_node.setup()` 之前调）；⛔ 直接改 `floor_texture` / `decor_texture_for` 的分支会被 `set_stage()` 覆盖 |
| 装饰图 | 必须进 `DECOR_ALPHA_BBOX` 表（硬编码 alpha bbox，运行时不逐像素扫）；未登记的装饰图会退化成"整张图的 bbox"⇒ 碰撞与画面错位，g06 逐条比对会红 |
| 新增主题 | ①画一套 `assets/sprites/decor/` 图（≤13 色、硬边、`#1A1420` 1px 描边、底部 12% 影子）②`is_xxx()` + `set_stage()` 分支 + `decor_texture_for()` 池 ③补 `DECOR_ALPHA_BBOX` ④补 g06 用例 |
| 非主题关 | `decor_texture_for()` 返回 `null` ⇒ `pillar_collision_rect()` 原样返回逻辑矩形；木箱/石墙口径不变 |
| 环境粒子 | `AmbientFx.set_stage(stage)` + `setup(arena_size)` 由 `GameController._apply_ambient()` 统一调；⛔ 粒子不许有碰撞/判定（`D-21`/`D-22`） |
'''

Q = '''| Q27 | **第 3~5 关的主题**（`D-218` 只做了森林/沙漠）：现在第 3 关起回退成通用石质图。要什么主题（冰原 / 熔岩 / 地牢…）说一声，照 `D-218` 的流程一套图 + 两个分支就能上。 |'''

app('.team/DECISIONS.md', D218)
app('.team/STATE.md', STATE)
app('.team/INTERFACE.md', IFACE)

path = p('.team/NIGHT_QUESTIONS.md')
s = io.open(path, encoding='utf-8', newline='\n').read()
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q27' not in s
s = s.replace(anchor, Q + '\n' + anchor)
io.open(path, 'w', encoding='utf-8', newline='\n').write(s)
print('patched .team/NIGHT_QUESTIONS.md')
print('docs written')
