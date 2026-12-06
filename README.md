# RogueSide — 2D 俯视角 Roguelike 原型

**元气骑士式**俯视角射击 Roguelike，Godot 4.7。
鼠标瞄准 + 自动瞄准辅助、双武器槽、近战消弹幕、两种敌人、清怪开门推进。

> 📖 **制作方法与模块说明看 [制作指南.md](制作指南.md)**
> 📝 **你的设计文档在 [Design/](Design/README.md)**（本工程不动它）

---

## 快速开始

### 方式 A：命令行直接玩（最快）

```powershell
D:\Godot\Godot.exe --path "D:\Project\Game"
```

> 用 `Godot.exe` 而不是 `Godot_console.exe` —— 后者会额外弹一个黑色控制台窗口。
> 需要看命令行输出（跑测试）时才用 console 版。

### 方式 B：用编辑器打开（调参时用）

```powershell
D:\Godot\Godot.exe --path "D:\Project\Game" -e
```

编辑器里选中 `Entities/Player`，检查器里的参数**运行时改动立刻生效**。
组件（AutoAim / WeaponHolder / DashAbility）的参数也在检查器里，改完即时可试。

---

## 操作

| 按键 | 动作 |
| --- | --- |
| `W` `A` `S` `D` / 方向键 | 八向移动（移动方向与瞄准方向**互相独立**） |
| **鼠标** | 瞄准。附近有敌人时会被**自动瞄准辅助**吸附过去 |
| **左键** | 射击 / 近战挥砍 |
| `空格` / `Shift` | 位移（闪现/翻滚，带无敌帧） |
| `Q` / 滚轮 | 切换武器槽 |
| `Tab` | **轮换角色**（原型专用，见下） |
| `R` | 重开一局 |

### 玩法

清空房间里的敌人 → 四扇门打开 → 走进任意一道门进入下一间。
房间号越大敌人越多、越硬。死亡后自动重开。

### 两个角色（按 Tab 切换）

| 角色 | 特质 |
| --- | --- |
| **游侠** | 无限制，全武器通用，开局手枪 |
| **武士** | **只能使用近战**；近战**可消弹幕**、伤害更高、移速略高 |

武士是 Record 02-011 / 02-017 的示范案例：**限制 + 补偿成对出现**，才有辨识度。

> **原型便利说明**：Record 02-010 确认的正式规则是"第二武器槽开局为空"，但那会导致
> 试玩时按 `Q` 毫无反应、体验不到近战。所以 `GameController` 上留了两个开关：
> `prototype_second_weapon`（默认 `"katana"`）和 `allow_character_cycle`（默认 `true`）。
> 正式版把它们改成 `""` 和 `false` 即可，其余代码不用动。

---

## 模块划分

**按职责分目录，每个文件只干一件事。** 想改什么先看这张表：

```
scripts/
├─ data/          纯数据，不含逻辑
│   ├─ weapon_data.gd        武器定义（伤害/射速/散布/近战范围/前摇后摇…）
│   ├─ weapon_library.gd     武器库：改数值只来这里
│   └─ character_data.gd     角色定义（特质/位移数值/初始武器）+ 角色库
│
├─ combat/        战斗基础件，玩家和敌人共用
│   ├─ health.gd             血量 + 无敌帧 + 伤害倍率（减伤）
│   ├─ hurtbox.gd            受击框（挨打的靶子）
│   ├─ hitbox.gd             近战判定框（判定帧内才结算）
│   ├─ bullet.gd             子弹
│   └─ bullet_spawner.gd     子弹生成的唯一入口
│
├─ components/    可装配到角色身上的组件，参数在检查器里可调
│   ├─ auto_aim.gd           自动瞄准辅助
│   ├─ weapon_holder.gd      武器槽 + 开火 + 近战时序
│   └─ dash_ability.gd       位移技能 + 无敌窗口
│
├─ actors/        具体角色
│   ├─ player.gd             玩家：只负责移动 + 状态机 + 接线
│   ├─ enemy_base.gd         敌人基类：状态机 + 感知 + 移动
│   ├─ enemy_melee.gd        近战冲锋兵（只覆写 2 个函数）
│   └─ enemy_ranged.gd       远程射手（只覆写 3 个函数）
│
├─ level/
│   ├─ game.gd               关卡主控：房间生成 / 开门 / 推进 / 镜头
│   └─ arena_floor.gd        地面网格（没它俯视角会"感觉不到自己在动"）
│
└─ ui/
    ├─ hud.gd                血量 / 武器 / 进度 / 准星
    └─ offscreen_indicator.gd 屏外敌人指示器（小视口的必备品）

scenes/       main / player / enemy_melee / enemy_ranged / bullet
assets/fonts/ 点阵像素字体（Fusion Pixel 12px，OFL-1.1）+ 许可证
tests/        auto_test（91 项验收） / preview_shot（截图）
screenshots/  截图存放（有 .gdignore，不会被导入）
Design/       你的设计文档
```

### 三个关键的分层决定

1. **攻击参数全部由 `WeaponData` 驱动**，不写死在玩家脚本里。
   否则每加一把武器都要改 `player.gd`，加到第五把就没人敢动了。
2. **敌我隔离靠物理层，不写 `if` 判断**。
   玩家子弹的 mask 只含 EnemyHurtbox，敌方子弹只含 PlayerHurtbox —— 天然打不到自己人。
3. **角色能力分三层**：特质（先天固有）/ 主动技能 / 被动（分阶段解锁）。
   混成一个列表会让"武士只能用近战"这种**限制**被当成可解锁对象，设计上自相矛盾（Record 02-017）。

---

## 美术规范对接状态

《美术规范》已在工程内：**[美术规范.md](美术规范.md)**。
冲突的处理原则和逐条裁决见 **[规范冲突记录.md](规范冲突记录.md)** ——
一句话：**用户的目标 > 规范；规范给的"手段"可以修正**。

| 规范要求 | 状态 |
| --- | --- |
| 基座 640×360、`aspect=keep` | ✅ |
| `scale_mode = "integer"`（禁止分数倍缩放） | ✅ |
| `default_texture_filter = 0`（最近邻） | ✅ |
| `stretch/mode = "viewport"` | ✅ |
| **§4.1 镜头 `zoom` 必须是整数（推荐 1.0）** | ✅ **`zoom = (1, 1)`** ⇒ 1 世界单位 = 1 画布像素，无任何重采样 |
| 中文字体用点阵像素字体 | ✅ Fusion Pixel 12px，导入设置已关抗锯齿 |
| 字号只有 12 / 24 两档 | ✅ HUD 用 12 / 24 |
| 屏幕安全边距 16px | ✅ |
| 血格 12×12、间距 3、1px 描边；冷却条 88×6 | ✅ |
| 文字位置取整（`roundf`） | ✅ |
| 描边 `#0B0E17`（禁止纯黑）、调色板 24 色 | ✅ 收敛到 `scripts/data/palette.gd` 单点取色 |
| §三 物件尺寸表 | ✅ 画布 48×48 / 角色 **36px 预算** / 判定 **28px**（r=14）/ 物理体 **22px**（r=11）/ 杂兵 33、27 / 近战范围 68 / 掩体 64、96 |
| §3.1 判定圆心在**节点原点**、形状是圆 | ✅ |
| **§4.2 可视范围 640×360 世界单位** | ✅ 房间 864×544（27×17 格 @32），相机小幅滚动 |
| 地砖 32×32 | ✅ 素材已重出 32×32，`TILE = 32` |
| 脚下阴影 | ✅ 角色与敌人都有 |
| 掩体顶面更亮 | ✅ 由 `tile_crate.png` / `tile_wall.png` 贴图提供 |
| §五 信息载体豁免 | ✅ 只对视觉做 `1/zoom` 反向补偿（`zoom = 1.0` 时本条不触发）|
| §八 玩家 `fire` / `melee` 动画 | ⚠ 素材尚无，见下 |
| §三 素材实际绘制尺寸 | ⚠ **待美术重出**，见下 |

**素材已全部接入代码**：角色/敌人/子弹/地砖/特效/准星。接口契约见
[assets/README.md](assets/README.md) —— 尺寸、命名、动画名、每个素材接在哪个节点，
以及"改素材时要同步改哪里"。

> ⚠ **待美术重出（程序侧不做任何缩放）**：`zoom = 1.0` 之后素材画多少像素就是多少屏幕像素。
> 按 §三 预算核对，按**本体口径**核对：`spr_player` 本体 ≈36~37px（含阴影 40、union 42；应 36）、近战本体 35px（应 ≤36）、
> 子弹 16px（应 12）。程序一律按 `scale = 1.0` 原尺寸放置 —— 缩放会破坏像素完美。
> 过渡期判定（28）与视觉本体（≈36~37）之比 ≈76.7%，接近规范意图 78%。清单见
> [规范冲突记录.md](规范冲突记录.md) 第三节。

> ⚠ **24px 正文在 360 高的视口里占 6.7%，HUD 看起来偏大** —— 这是照规范执行的。
> 觉得占地方就把 `scripts/ui/hud.gd` 的 `SIZE_BODY` 改成 `12`。

## 跑自动测试

```powershell
D:\Godot\Godot_console.exe --headless --path "D:\Project\Game" res://tests\auto_test.tscn
```

退出码 `0` = 全部通过，`1` = 有失败。当前 **91 项**，覆盖：
八向移动与对角线速度、自动瞄准的吸附与锥角/半径边界、射速限制、
子弹命中与撞墙、敌我隔离、近战单次结算（回归）、武士消弹幕、
角色特质限制换武器、位移无敌窗口与减伤、敌人追击/警戒/远程走位、
清怪开门、死亡重开。

> 游戏 bug 大量集中在**时序**上，而时序错误读代码看不出来。
> 之前横版时期"一次挥砍结算十几次伤害"就是这套测试抓出来的。

## 拍截图

```powershell
D:\Godot\Godot_console.exe --path "D:\Project\Game" res://tests/preview_shot.tscn
```

输出 `screenshots/preview.png`。用 Godot 自己截视口，不受 Windows DPI 缩放影响。

---

## 调参入口

| 想改什么 | 去哪里 |
| --- | --- |
| 移动手感 | `Entities/Player` 的 `max_speed` / `accel` / `friction` |
| 自动瞄准 | `Player/AutoAim` 的 `radius` / `max_angle_deg` / `strength` |
| 位移 | `CharacterData` 的 `dash_*`（角色级，不在组件上） |
| 武器数值 | `scripts/data/weapon_library.gd` |
| 敌人难度 | `scenes/enemy_melee.tscn` / `enemy_ranged.tscn` 上的 `@export` |
| 房间大小 / 敌人数量曲线 | `scripts/level/game.gd` 顶部常量与 `_spawn_enemies()` |
| 角色特质 | `scripts/data/character_data.gd` 的 `_ranger()` / `_samurai()` |
