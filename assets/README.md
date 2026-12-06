# assets/ —— 美术素材与代码的接口契约

> **给美术看**：这里的尺寸、命名、帧顺序是**程序已经按它实现**的，改动前请先看第五节的"改动须知"。
> **给程序看**：素材的加载点见第四节，不要在代码里写死第二份尺寸。
> **最后更新**：2026-10-08（素材已全部接入代码，91 项自动化测试全绿）

---

## 一、目录结构

```
assets/
├─ sprites/        角色、敌人、子弹
│   ├─ spr_player.png
│   ├─ spr_enemy_melee.png
│   ├─ spr_enemy_ranged.png
│   ├─ spr_bullet_player.png
│   ├─ spr_bullet_enemy.png
│   └─ *_frames.tres     ← SpriteFrames 资源（帧切分 + 动画定义）
├─ tiles/          地砖（可平铺）
│   ├─ tile_floor.png
│   ├─ tile_wall.png
│   └─ tile_crate.png
├─ fx/             一次性特效
│   ├─ fx_muzzle.png    枪口闪光
│   ├─ fx_hit.png       命中爆点
│   ├─ fx_dust.png      位移扬尘
│   └─ *_frames.tres
├─ ui/
│   └─ ui_target_marker.png   自动瞄准锁定准星
├─ fonts/          点阵像素字体（Fusion Pixel 12px，OFL-1.1）
└─ audio/          （预留，暂无内容）

sprites/bosses/、sprites/characters/、sprites/enemies/、sprites/props/、
tilesets/、effects/ 目前是空的预留目录。
```

---

## 二、命名约定

```
{类别前缀}_{名称}[_{状态}].png
```

| 前缀 | 用途 | 例 |
| --- | --- | --- |
| `spr_` | 角色/敌人/子弹等有动画的精灵 | `spr_player.png` |
| `tile_` | 可平铺的地砖 | `tile_wall.png` |
| `fx_` | 一次性特效 | `fx_hit.png` |
| `ui_` | 界面元素 | `ui_target_marker.png` |

- 全小写 + 下划线
- 动画精灵一律**水平条状序列图**：每帧等宽等高，从左到右排列
- 帧切分与动画名写在同目录的 `*_frames.tres` 里（Godot 的 `SpriteFrames` 资源）

---

## 三、尺寸规范（代码已按此实现）

> **两个概念不要混（《美术规范》§三）**：
> **画布/帧尺寸** = 单帧 PNG 的格子大小（留白给描边、动作位移）；
> **实际绘制高度** = 角色在格子里画多高，**它才是决定占屏比例的那个数**。
>
> ⚠ **帧内不得画影子**（《美术规范》**§七.6**）—— 影子由场景 `Visual/Shadow` 节点独占。
> 帧里再画一层，高度轴一上就会跟着 `Body` 一起飞，2.5D 直接废掉。
> **P-01-C（2026-10-08）已执行**：`spr_player` / `spr_enemy_melee` / `spr_enemy_ranged` 三张图集的帧内影子**全部移除**（`.tres` 的 region 未变，仍是 48×48 格子，程序侧无需改动）。

| 素材 | 画布（单帧） | 实际绘制 | 帧数 | 说明 |
| --- | --- | --- | --- | --- |
| `spr_player.png` | **48 × 48** | 应 **36px**（现 **38**，已去阴影） | 9 | 432×48 图集 |
| `spr_enemy_melee.png` | **48 × 48** | 现 **29**（区间 24~36 ✅，建议 33） | 10 | 480×48 |
| `spr_enemy_ranged.png` | **48 × 48** | 现 **26**（目标 27±1 ✅） | 10 | 480×48 |
| `spr_bullet_player.png` | **12 × 12**（现 16） | — | 1 | 规范预算 8~12px |
| `spr_bullet_enemy.png` | **12 × 12**（现 16） | — | 1 | |
| `fx_muzzle.png` | **16 × 16** | — | 3 | 48×16 |
| `fx_hit.png` | **24 × 24** | — | 4 | 96×24，命中特效下限 12px |
| `fx_dust.png` | **24 × 16**（画布 96×16） | — | 4 | |
| `tile_*.png` | **32 × 32** | — | 1 | 必须无缝可平铺 |
| `ui_target_marker.png` | **24 × 24** | — | 1 | |

> ⚠ **「现 xx」的项是待美术重出的**，详见第六节。
> 程序侧**不做任何缩放** —— 缩放像素画会破坏像素完美，而像素完美正是
> `zoom = 1.0` 换来的东西（《美术规范》§4.1）。

### 动画名（与 `.tres` 里必须一致）

| 图集 | 动画 |
| --- | --- |
| `spr_player` | `idle`(2) `walk`(4) `dash`(1) `hurt`(1) `dead`(1) |
| `spr_enemy_melee` | `idle`(2) `walk`(4) `attack`(2) `hurt`(1) `dead`(1) |
| `spr_enemy_ranged` | `idle`(2) `walk`(4) `attack`(2) `hurt`(1) `dead`(1) |
| `fx_muzzle` | `flash`(3) |
| `fx_hit` | `burst`(4) |
| `fx_dust` | `puff`(4) |

> ⚠ **动画名是代码里的硬约定**，代码按这些名字播动画。
> 改名或减帧**不会报错，但会静默不播放**。改动画结构必须同步改 `.tres`。

### 两条硬规则（《美术规范》）

1. **禁止抗锯齿**，所有边缘硬边 —— 缩放倍数是整数（`scale_mode="integer"`），最近邻采样。
2. **配色走 `scripts/data/palette.gd` 里的 24 色**，不要引入调色板外的颜色。

---

## 四、每个素材接在代码的哪里

| 素材 | 消费位置 |
| --- | --- |
| `spr_player.png` + `player_frames.tres` | `scenes/player.tscn` → `Visual/Sprite`（`AnimatedSprite2D`） |
| `spr_enemy_melee.png` | `scenes/enemy_melee.tscn` → `Visual/Sprite` |
| `spr_enemy_ranged.png` | `scenes/enemy_ranged.tscn` → `Visual/Sprite` |
| `spr_bullet_*.png` | `scenes/bullet.tscn` → `Visual`；按敌我在 `bullet.gd::mark_as_enemy()` 切换 |
| `tile_floor.png` | `scripts/level/arena_floor.gd` → `floor_texture`（用 `draw_texture_rect(..., tile=true)` 平铺） |
| `tile_wall.png` / `tile_crate.png` | 同上 → `wall_texture` / `crate_texture` |
| `ui_target_marker.png` | `scenes/player.tscn` → `TargetMarker` |
| `fx_muzzle.png` | `scripts/actors/player.gd`、`enemy_ranged.gd`（开火时） |
| `fx_hit.png` | `scripts/combat/hurtbox.gd`（**所有伤害都从这里过**，所以只在这一个地方触发） |
| `fx_dust.png` | `scripts/actors/player.gd`（位移时） |
| `fusion-pixel-...ttf` | `scripts/ui/hud.gd` → `FONT_PATH` |

**角色朝向不由整体旋转表达**（旋转像素画会出锯齿），而是靠 `AimPivot` 下的枪管/刀光指向 ——
见《美术规范》第七节第 1 条。

---

## 五、改动须知（改素材前必读）

### 换一张同规格的图
只替换 PNG 即可，代码不用动，**但保持文件名和帧数不变**。

### 改帧数 / 改动画名 / 改单帧尺寸

| 改动 | 还要改哪里 |
| --- | --- |
| 单帧尺寸变化 | 对应 `.tscn` 里的 `CollisionShape2D` / `Hurtbox` 半径（判定要跟着视觉走） |
| 加新动画名 | 使用它的脚本（`player.gd::_update_animation()` 或 `enemy_base.gd::_update_visual()`） |
| 地砖尺寸不是 32 | `scripts/level/game.gd` 的 `TILE` + `arena_floor.gd` 的 `cell`（房间 864×544 = 27×17 格，是它的整数倍） |

### 角色尺寸变了
角色是**全局尺寸锚点**，动它要成批重标定。
`../制作指南.md` 第 10.0 节有一份 13 项的「重标定清单」，照着走就不会漏。

---

## 六、⚠ 待美术重出的素材（**当前唯一的素材侧欠账**）

`zoom` 已按《美术规范》§4.1 改回 **1.0**，现在 `1 世界单位 = 1 画布像素`，
**素材画了多少像素，屏幕上就是多少像素**。按 §三 的预算核对，以下素材超出：

| # | 素材 | 现在 | 应改为 | 屏幕影响 |
| --- | --- | --- | --- | --- |
| 1 | `spr_player.png` | **38px**（P-01-C 去阴影后实测，9 帧一致） | **36px**（画布仍 48×48） | ⚠ 仍超 2px，待 C2 重出 |
| 2 | `spr_enemy_melee.png` | **29px**（去阴影后实测） | 24~36px（建议 33） | ✅ 在区间内；旧记的「40」实为 attack 帧**宽度** |
| 3 | `spr_enemy_ranged.png` | **26px**（去阴影后实测） | 24~36px（建议 27） | ✅ 命中目标值 |
| 4 | `spr_bullet_*.png` | 16×16 | **12×12** | 规范预算 8~12px |
| 5 | `spr_player.png` | 只有 5 个动画 | 补 `fire` / `melee`（规范 §八） | 现在开火/挥砍没有角色动作 |

**程序侧对应做了什么**：**什么都没做，也不该做。**
一律按 `scale = 1.0` 原尺寸放置 —— 缩放像素画就会破坏像素完美，
而像素完美正是这次把 `zoom` 从 0.75 改回 1.0 换来的东西。

**过渡期的手感影响**：判定已经按规范收到 28px，视觉**本体** ≈36~37px
（判定/视觉 ≈ 76.7%，规范的设计意图是 78%）——
表现为"子弹擦着身子过去却没打中"，偏宽容。
**素材改到 36px 之后这个落差自动消失，程序不用再改任何东西。**

> 地砖这一项已经由美术重出为 **32×32**，程序和素材都已对齐 ✅

详见 [`../规范冲突记录.md`](../规范冲突记录.md) 第三节。
