# -*- coding: utf-8 -*-
"""D-232 落档：大厅角色头像 = 各自立绘 + 房间区美化。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    s = io.open(os.path.join(ROOT, rel), encoding='utf-8', newline='').read()
    return s.replace('\r\n', '\n')


def wr(rel, s):
    io.open(os.path.join(ROOT, rel), 'w', encoding='utf-8', newline='').write(s)
    print('wrote', rel)


def app(rel, text):
    s = rd(rel).rstrip('\n')
    wr(rel, s + '\n\n' + text.rstrip('\n') + '\n')


D232 = r'''## D-232 · 2026-10-21 · 大厅：角色小人改用**各自立绘**（两个角色不再撞图）+ 房间区美化

**用户原话**（2026-10-21）：「大厅界面的两个角色错误的使用了一样的贴图」「美化大厅贴图」。

### 为什么之前一样
`lobby.gd::_actor_sheet()` 拿的是「该角色当前皮肤的帧表」`%s/idle/south.png % Skins.anim_root(skin_id)`。
但**玩家帧表是全角色共用一份** `assets/animframes`（两角色的区别只在 `CharacterData` 的数值/立绘，见 `D-209`），
默认皮肤 `ranger_base`/`samurai_base` 都指向同一个目录 ⇒ 两个小人裁的是同一张图。
（这也意味着**关卡里**两个角色长得一样 —— 那是更大的问题，另记 Q34，本轮不动玩法美术。）

### 修法：立绘头像
- `scripts/ui/lobby.gd`：`_actor_sheet()` → `_actor_portrait()`，取 `Skins.portrait_path(skin_id)`（`assets/portraits/portrait_<skin>.png`，320×360）；
  `AtlasTexture.region = ACTOR_HEAD_REGION` = `Rect2(90, 8, 160, 176)`（头 + 肩），塞进 48×48 按钮。
- 为什么用立绘而不是新画小人：立绘本来就是按角色画的（游侠金发猫耳 / 武士黑发）、且**换皮肤立绘跟着换** ⇒ 零新素材、零生成额度。
- 站位：`SPOT_RANGER = (44, 108)`、`SPOT_SAMURAI = (104, 108)`；靶子挪到靶场左上 `ZONE_RANGE.position + (8, 2)`、40×40（原来 `(84, 30)` + 48×48 会和两个小人叠在一起）。

### 房间区美化（全部复用现成素材，⛔ 不新画）
| # | 项 | 做法 |
|---|---|---|
| 1 | 草地地面 | `forest_floor.png` 用 `TextureRect.STRETCH_TILE` 平铺整个 `ROOM_RECT`（与关卡地板同一张图 ⇒ 观感一致） |
| 2 | 树篱围墙 | `forest_hedge.png` 四周各铺一条 12px（`_add_tile_border()`） |
| 3 | 功能区地毯 | 五块颜色块 alpha `0.55 → 0.30`（原来太重，盖住了草地纹理） |
| 4 | 区名底板 | 每块区名下面垫 `Palette.BG` alpha 0.72 的小板 + 文字改 `STEEL_HI`（压在草皮纹理上也能读） |
| 5 | 装饰 | 篝火 / 靶子（原样）+ 武器库 `decor_statue` + 田地 `decor_tree` + 工坊 `decor_pots` |
| 6 | 新工具函数 | `_add_tile(path, rect)`（平铺）、`_add_tile_border(path, rect, thick)`（四边） |

### 测试
`tests/groups/g03_room_save_menu.gd::_test_lobby_room_layout()` 170 → **171** 项：
新增「② 两个角色用的是**各自**的立绘（底图路径不同，且是 `portrait_*.png`）」——
数两枚 `ActorArt` 的 `AtlasTexture.atlas.resource_path`，**必须不相等**。这条就是为了钉死本次这个 bug。

### 验收
- `g03_room_save_menu` = 171 / 0 / PASS
- 权威全量 `lead100`（`-FixedFps 60`）= **2517 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0、Parse Error 0 ⇒ ✅ GREEN

### ⛔ 刻意不做
- **玩法内**两个角色仍然是同一套帧表（要拆得两角色各画 7 动作 × 8 方向 = 112 张，见 `Q34`）；
- 大厅小人没有走路/打靶动画（静态头像裁图）；
- 没有新增美术素材、没花生成额度（余额仍 326，暂停线 300）。
'''

S84 = r'''## §84 · 2026-10-21 · 大厅角色头像与房间美化（D-232）

| # | 事实 | 出处 |
|---|---|---|
| 1 | 大厅小人 = 该角色**当前皮肤立绘**的头部裁切（`Rect2(90, 8, 160, 176)` → 48×48），不再是共用帧表第一格 | `scripts/ui/lobby.gd::_actor_portrait()` / `ACTOR_HEAD_REGION` |
| 2 | 撞图根因：玩家帧表全角色共用 `assets/animframes`，默认皮肤目录相同 ⇒ 同一张图；立绘按角色画、随皮肤换 | `scripts/data/skins.gd::portrait_path()` |
| 3 | 站位 `SPOT_RANGER (44,108)` / `SPOT_SAMURAI (104,108)`；靶子挪到靶场左上 40×40，避免与小人重叠 | `scripts/ui/lobby.gd` |
| 4 | 房间区：`forest_floor` 平铺 + `forest_hedge` 四边 12px + 五区块 alpha 0.30 + 区名底板 + 3 个新装饰（雕像/树/陶罐） | `_add_tile()` / `_add_tile_border()` |
| 5 | 测试：g03 170 → 171 项，新增「两个角色底图路径不同且都是 `portrait_*.png`」 | `tests/groups/g03_room_save_menu.gd` |
| 6 | 权威全量 `lead100`（`-FixedFps 60`）= 2517 / 0 / PASS / EXIT=0 | `_lead100_full.log` |
| 7 | ⛔ 玩法内两角色仍共用帧表（Q34）；大厅小人是静态裁图，无动画；未花生成额度 | — |
'''

IF29 = r'''## §29 · 2026-10-21 · 大厅角色头像契约（D-232）

| 项 | 契约 |
|---|---|
| 小人贴图来源 | `Skins.portrait_path(Skins.equipped_from(save, 角色))` ⇒ `assets/portraits/portrait_<skin>.png`（320×360） |
| 裁切区 | `Lobby.ACTOR_HEAD_REGION = Rect2(90, 8, 160, 176)`（头 + 肩）；换皮肤时立绘换 ⇒ 头像自动跟着换 |
| ⛔ 禁止 | 用 `Skins.anim_root(...)/idle/south.png` 当头像 —— 玩家帧表全角色共用一份，两个角色会撞图（本次 bug 根因） |
| ⛔ 禁止 | 为了区分角色去 tint/改帧表；区分口径 = 立绘（皮肤系统已保证按角色不同） |
| 房间区布局 | 五区块常量 `ZONE_*` 不变；角色站位 `SPOT_*` 改动后必须保证与 `decor_target` 等装饰**不重叠**（g03 不查重叠，靠人眼） |
| 素材纪律 | 大厅美化只允许复用 `assets/sprites/decor/` 现成图（`_add_tile` / `_add_tile_border` / `_add_deco`），⛔ 不新画、不花生成额度 |
| 回归钉子 | g03「两个角色用的是各自的立绘（底图路径不同）」——加角色/换皮肤来源时必须仍然成立 |
'''

app('.team/DECISIONS.md', D232)
app('.team/STATE.md', S84)
app('.team/INTERFACE.md', IF29)

q34 = r'''| Q34 | **玩法内两个角色还是同一套帧表**（`D-232` 只修了大厅）：`assets/animframes` 全角色共用 ⇒ 关卡里看不出游侠和武士。要拆得给一个角色单独画 7 动作 × 8 方向 = 56 张（两个都拆 = 112 张）；要么用现有皮肤帧表（`animframes_jk` / `animframes_lace`）当默认，要么等生成额度平价后再画。要先给哪个角色做独立帧表？ |'''

s = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q34' not in s
wr('.team/NIGHT_QUESTIONS.md', s.replace(anchor, q34 + '\n' + anchor))
print('docs written')
