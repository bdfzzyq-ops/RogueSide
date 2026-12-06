# 跨角色接口契约（INTERFACE）

> **维护者：组长（独占写）**。这里是"三方必须同时认可"的数字与名字。
> 要改其中一项 → 在自己的 `.team/roles/<角色>.md` 标 `⚠ 接口变更`，组长确认后更新本文件，另一方再跟进。
> 版本：**v2**（2026-10-08 22:0x，按 R1-3 代码核实 + R1-2 素材实测修订）
> 标记：✅ 与代码一致 ｜ 🔧 部分达成 ｜ ⏳ 目标值（尚未达成）

---

## 1. 尺寸链（画布 ≠ 视觉 ≠ 判定，三个数都不同）

| 项目 | 值 | 状态 |
| --- | --- | --- |
| 角色**画布 / 帧格子** | **48 × 48** | ✅ 代码 1:1 无缩放（`scenes/player.tscn:59-66`） |
| 角色**视觉高度（本体，不含阴影）** | **目标 36 px**（占屏 10.0%） | ✅ **已达标**（T4/C20，素材 23:12:54）：**本体 36px，14 帧全 36** ⇒ 判定/视觉 **77.8%**。原写"❌ 现状 38px / 需重出"**已过期**（2026-10-08 23:4x 组长更正） |
| 脚下阴影 | 必须存在、压在脚下，**不计入高度预算** | ✅ |
| 角色**受击判定** | **28 px 直径**（Hurtbox 半径 14.0，圆心在原点） | ✅ 代码已合规（`scenes/player.tscn:21-22`） |
| 角色**本体碰撞** | 22 px 直径（半径 11.0） | ✅ |
| **判定/视觉比** | **意图 78%** | ✅ **现状 77.8%**（28 ÷ 36）；差 0.2 个百分点 |
| 杂兵（近战） | 24~36（建议 33） | ✅ 本体 **33px**（T4 重出后实测；原 29px 已过期） |
| 杂兵（远程） | 24~36（建议 27） | ✅ 本体 **26px**（帧内已无影子） |
| 地砖 `TILE` | **32 × 32** | ✅（`game.gd:36`） |
| 墙 `WALL` / 门 `DOOR_W` | **64 / 128** | ✅（`game.gd:37-38`） |
| 掩体 | **64 / 96**（必须地砖整数倍） | ✅（`game.gd:268-273`） |
| 子弹**画布** | **12 × 12**（硬下限 8） | ✅ **已达标**（T4/C20，2026-10-08 23:0x；**组长独立复核**）：画布 **12×12**，玩家弹绘制 **12×10**（高 10 ≥ 8）、敌弹绘制 **11×11**（宽 11 ≤ 12） |
| 子弹**碰撞体** | 按武器 12×8 / 10×7 / 10×8 | ✅（`weapon_library.gd:67,87,107`） |
| 特效 | 命中 24×24、枪口 16×16、尘土帧格 **24×16** | ✅（⚠ 文档把尘土写 16×16） |
| 安全边距 / 血条厚度 | 16 px / 12 px | ✅ |
| 描边色 | `#0B0E17`（非纯黑） | ✅（`data/palette.gd`，实测 0 色越界） |

**硬规则**

- `zoom` **恒为 1.0**（`scenes/main.tscn:32`）。要改可视范围 → **改房间尺寸，不要改 zoom**（C2 裁决）。
- 1 世界单位 = 1 画布像素 = 1 源像素；**代码不做任何缩放**，素材超预算会直接变成手感偏差。
- 信息载体不随镜头缩放：实现方式是**视觉按 `1/zoom` 反向补偿**，**不要**用独立 `CanvasLayer`（C4 已否决）。
- **判定 ≤ 视觉（硬规则，2026-10-08 用户裁决 / D-28）**：受击框/碰撞体**可以略小于视觉，但绝不允许大于视觉**。全库每对「视觉尺寸 vs 判定尺寸」都要满足此式（子弹视觉 12×12 vs 碰撞 12×8 ✔）。
- **尺寸口径 = 角色「本体高度」（不含脚下阴影）**（D-12'，2026-10-08 22:1x 修正）。阴影必须存在、压在脚下，但**不计入高度预算**。禁止再用"全图集 union"报数（42px 属 union）。

## 2. 状态机与动画帧名

| 角色 | 状态机 | 代码实际 `play()` 的动画 | 缺口 |
| --- | --- | --- | --- |
| 玩家 | `MOVE / ATTACK / DASH / DEAD` | `idle / walk / dash / hurt / dead` + **[已纳入] `fire` / `melee`** | ✅ **D-27 已裁决纳入**：程序在 ATTACK 态按武器类型分支（远程→`fire`、近战→`melee`），**缺帧用 `has_animation()` 回退 `walk`**（`player.gd:151-168` 为改动点）；✅ **美术已交付**（T4/C29，23:0x）：`spr_player.png` 432×48 → **672×48（14 帧）**，`fire` 2 帧 / `melee` 3 帧已在 `player_frames.tres`（前 9 个 region 零变动）；⇒ **程序只需加 ATTACK 分支 + `has_animation()` 回退** |
| 敌人 | `IDLE / PATROL / CHASE / ALERT / ATTACK / HURT / DEAD` | `idle / walk / attack / hurt / dead`（`enemy_base.gd:333-343`） | 无 `alert` 动画（状态机有、动画无） |

> ✅ **Q-06 已结案（D-27，用户 2026-10-08 23:xx）：纳入正式接口。** 规格见 `Design/07-表现与音效.md` **07-001**；程序先分支（缺帧回退 `walk`），美术随后出帧。
> 不纳入 = 规范 §八 相应条目标废。**在裁决前美术不要出这两组帧**（出了也不会被播放）。

## 3. 输入动作名（**已注册 16 个：15 个有绑定 + `restart` 刻意无绑定**）

`move_up` / `move_down` / `move_left` / `move_right` / `fire` / **`reload`(R)** / `dash` / `swap_weapon` / `restart`（**刻意无键位**） / `switch_character` / **`interact`(F)** / **`pause`(ESC)** / **`dev_mode`(F12)** / **`inventory`(B)** / **`drop`(Q)** / **`use_item`(Z)** —— **共 16 个已注册**（组长 **2026-10-09 16:5x 实测** `project.godot`：`^[a-z_]+=\{` 命中 **16 段**，其中含 `InputEvent` 的 **15 段**，`restart` 的 `events: []`）。
⚠ **计数口径**：**16 = 15（有绑定）+ 1（`restart` 无绑定）**；**原型项 2 个也在计数里**（`switch_character`、`restart`）——别漏数、也别把"无绑定"当成"未注册"。
⚠ **可重绑定清单 `DefaultBindings.ALL` = 13 条**（不含 `switch_character`；⚠ **`drop`/`use_item` 是否纳入 `ALL` 待程序确认**）。
⚠ **⚠ 接口变更（2026-10-09，`C1` 规格 + 用户裁决 `D-50`，**已由 `task-22` 落地**）**：新增 **`reload` = `R`**（换弹）；**`restart` 已从 `R` 摘掉**（`project.godot` 实测 `events: []` = **刻意无键位**，`ALL`/`LABELS` 仍保留条目以便设置界面重绑手柄/将来改键）⇒ **按 `R` 只换弹，不再重开**；**「重新开始本局」= ESC 暂停菜单第 4 项**（现为继续/设置/回主菜单/重新开始本局），由 `game.gd` 接住并清局重开；⚠ **`回主菜单` ≠ `重新开始`**（前者走 `App` 流、后者留在关卡内重置局内状态）。`interact` 已有真实消费点（F12 开发者模式武器拾取，`scripts/components/weapon_pickup.gd`）⇒ `BOARD.md` **C8** 的前提已变；`inventory`(B) 已落地 16 槽装备栏（`D-39`/`D-47`）。三项同步：`project.godot`、`data/default_bindings.gd`、设置界面（遍历 `ALL` 自动出现）。

### 3.1 ⚠ **本轮新增的两个动作（2026-10-09）**

| 动作 | 键 | 来源 | 消费点 | 状态 |
| --- | --- | --- | --- | --- |
| **`drop`** | **Q** | 用户 2026-10-09「背包……q 键丢弃武器」 | 背包/装备片区 **按 Q 丢弃**（`inventory_screen.gd`）⇒ `game.gd` 生成地面物（**带抛物线抛出**） | ✅ **已落地**（`task-35`，`project.godot` SHA16 `34A4EC40`） |
| **`use_item`** | **Z** | 用户 2026-10-09「手持物品……按 z 键使用」 | **手持物使用**（`loadout.current_held()` + `Design/02` 的 E12/E42/E48 规则） | ✅ **已落地**（`task-36`） |
| **`secondary_fire`** | **鼠标右键** | 用户 2026-10-09 裁决（选项 A）+ `Design/05-006:566` / `E49①`「**开火键分为主要/次要**」 | **次要开火**：长柄枪 = **挥劈**（主键 = 戳刺） | ⏳ **`task-43` P3 在做** |

⚠ **`Design/02:119` 曾标注**「**"使用"的输入键位尚未定义**」⇒ **本条 `use_item`(Z) 即该缺口的落地**，该待定项**已结案**。

### 3.2 ⚠ **同一按键的两套上下文语义（`secondary_fire`，有意的，不是 bug）**

| 上下文 | 鼠标右键的行为 |
| --- | --- |
| **关卡内**（未暂停） | **次要开火**（长柄枪挥劈） |
| **装备栏界面内** | **丢弃该格**（`task-35`，`InventoryScreen`） |

**为什么两者不冲突**：装备栏打开时 **`get_tree().paused = true`**，且 `InventoryScreen._unhandled_input` **先 `accept_event()`** ⇒ 关卡那一侧收不到该事件。
⚠ **已要求程序加负向断言**：「界面内右键**不会**触发次要开火」—— 若将来有人改了 `accept_event()` 顺序，这条能立刻抓到。

**✅ 已落地（`task-43` P3，组长实测）**：`project.godot` 的 `secondary_fire` = `InputEventMouseButton.button_index = 2`（右键）；
`DefaultBindings.ALL` **15 → 16 条**（含 `secondary_fire`）；**输入动作总数 = 16**。

### 3.3 ⚠ **武器数据新增两个字段（`task-43` P3/P4，接口变更）**

| 字段 | 位置 | 语义 |
| --- | --- | --- |
| **`WeaponData.secondary_*`** + `secondary_variant()` | `scripts/data/weapon_data.gd` | **次要开火那套参数**（戳刺/挥劈两组）。实现方式 = `secondary_variant()` **造一份临时副本**塞给挥砍流程 ⇒ 时间线/判定/刀光**自动跟着走**（不必到处加 `bool` 标志，也就不会"某处忘了看标志"）。<br>⚠ **当前只有 `spear` 有次要模式**；**远程枪只留接口、无行为**（`Design/16 §2` 查不到第二弹药口径） |
| **`WeaponData.lunge_px`** | 同上，默认 **`0.0`** | 「刺剑攻击时朝攻击方向移动」的位移量。速度 = `lunge_px / (startup + active)`；**纯位移**（范围/弧角/伤害一字不动 ⇒ `D-28` 不受影响）。<br>⚠ **当前只有 `rapier = 24.0`**，其余近战为 0 |

**`D-28`（判定 ≤ 视觉）在本层是"结构性成立"**：刀光多边形与判定圆**由同一组字段生成**（`_sync_melee_visual_to_swing()`），
⇒ 挥劈时判定圆半径 = **当前生效**的 `melee_range`×0.64、圆心 ×0.36、扇形角 = `melee_arc_deg`，**不会出现"改了一边忘另一边"**。

- 出处 `project.godot:33-90`；可重绑定清单 `data/default_bindings.gd:22-25`。
- `switch_character` 是**原型专用**，正式版须移除或改为选人界面。
- **新增（2026-10-08 用户裁决）**：`pause` = **ESC**、`dev_mode` = **F12**（**两者已于 23:2x 落地，T6**：`project.godot:90,95`）、`inventory` = **B**（装备栏 + 背包，见 D-29，**待 C27 实现**）。⚠ ESC 三重语义互斥：关卡=暂停 / 暂停菜单=继续 / 设置=取消改键。
- ⚠ **接口变更**：新增以上 3 个动作需同步 `project.godot`、`data/default_bindings.gd`、设置界面列表 —— 由程序落地（`BOARD.md` C25/C26/C27）。
- `interact` 已注册，且**已有真实消费点**（F12 开发者模式的武器拾取，`scripts/components/weapon_pickup.gd`）——
  2026-10-08 23:3x 组长更正：原写"无任何消费点 / ⏳ 待接线"**已作废**；`BOARD.md` **C8** 只剩"拾取规则待设计定案"。
- 新增/重命名动作 → 三方同步：`project.godot`、`default_bindings.gd`、设置界面、设计文档。

## 4. 代码侧架构边界（设计提需求时必须落在这里）

1. **攻击参数全部由 `WeaponData` 驱动**（`data/weapon_data.gd`），不写死在玩家脚本 → 加武器只改 `weapon_library.gd`。
2. **敌我隔离靠物理层 1~7**（`project.godot:92-100`），不写 `if`。
3. **角色能力分三层**（特质 / 主动 / 被动），`data/character_data.gd:28-48`；被动仅留字段未实现。

## 5. 场景流与目录

- **场景流**：`main_menu`（主场景，`project.godot:13`）→ `lobby` → `main`（**关卡**场景）→ `settlement` → 回 `lobby`；
  总线 = `scripts/app.gd`（autoload `App`，路径常量 `app.gd:25-29`）。
- **存档路径（接口项）**：`user://save.tres`（玩家进度）与 `user://settings.tres`（设置，**两者分开**）；
  测试环境把它改到 `user://_test_*.tres`（`app.gd::use_test_environment()`）。
- **autoload `App`**：`App.settings` / `App.save_data()` / `App.goto_*()` 是唯一入口 —— **不要再建第二个全局单例**。
- ⚠ `res://scenes/main.tscn` **不是**主场景，它是关卡场景。
- 代码目录 `scripts/{data,combat,components,actors,level,ui}/`；场景 `scenes/*.tscn`；资源 `assets/{fonts,sprites,tiles,fx,ui}/`。
- GDScript `snake_case.gd`；节点类型后缀 `_base` / `_data` / `_library`。

## 6. 接口变更流程

```
发现要改接口
  → 在自己的 .team/roles/<角色>.md 标 ⚠ 接口变更（旧值 / 新值 / 影响谁 / 为什么）
  → 组长更新本文件 + BOARD.md 生成对方的跟进任务
  → 对方改完 → 组长核对 → 关闭
```

**不要**直接改别人的文件来"顺手对齐" —— 这是最容易制造新漂移的动作。

## 7. 当前挂起的接口变更（⚠）

| # | 变更 | 提出方 | 状态 |
| --- | --- | --- | --- |
| 1 | 输入动作数 9 → **10**（补 `interact`） | R1-1 / R1-3 | ✅ 已并入本文件 v2 |
| 2 | 主场景 `main.tscn` → **`main_menu.tscn`** | R1-1 / R1-3 | ✅ 已并入本文件 v2 |
| 3 | 动画名 `idle/walk/...` → 追加 **`fire` / `melee`** | R1-2 预告 | ✅ **已落地**：D-27 裁决纳入；美术 23:0x 已出帧（`fire` 18fps / `melee` 9.4fps，共 14 帧）；程序分支待做（`BOARD.md` C29） |
| 4 | 子弹规格：画布 **16×16 → 12×12**，绘制高 6 → ≥8 | R1-2 | ✅ **已落地**（T4/C20，23:0x）：12×12 / 绘制 12×10 与 11×11；**程序无需改码** |
| 5 | 角色视觉 **40px → 36px** | R1-2 | ✅ **已落地**（T4/C20，素材 mtime 23:12:54）：本体 **36px**、判定/视觉 **77.8%**；**程序无需改码**（原写"⏳ 待美术重出"已过期） |
| 6 | 输入动作数 **12**（+`pause`=ESC、`dev_mode`=F12） | T6 / D-31 | ✅ **已落地**（`project.godot:90,95`，T6/C25·C26 23:17 交付） |
| 7 | 新增 `class_name` **`PauseMenu`** / **`WeaponPickup`** | T6 | ✅ 已落地 → ⚠ **踩坑**：新增 `class_name` 后必须让 Godot 扫一次工程（`.godot/global_script_class_cache.cfg`），否则 `--headless` 报 `Could not find type`（D-38） |
| 8 | `inventory`(**B**) 已注册 | 设计 T7 / D-29 | ✅ **已落地**（`project.godot` 实测已有 `inventory`；原写"仍未注册"已过期） |
| 9 | 新增 **`class_name ObstacleVisual`**（障碍物可视节点，参与 `Entities` 的 y-sort） | 程序 `task-38`（BUG-2-A） | ✅ **已落地**（`obstacle_visual.gd`，`task-40` 批次）；⚠ 该节点**不得带任何 `CollisionShape2D`/`Area2D`**（否则会真动判定）；排序键 = **矩形南沿 `r.end.y`** |
| 10 | 新增 **`PlayerController.set_obstacle_rects(rects)`**（把障碍物矩形喂给玩家，用于**影子逐顶点裁剪**） | 程序 `task-38`（BUG-2-B） | ✅ **已落地**；调用方 = `game.gd` 在 `floor_node.setup(...)` 之后同步喂入 |
| 11 | ⚠ **`Health.current_health` 由 `int` 改为 `float`**；`heal(amount: float)`；`health_changed` 信号参数加宽为 float | 程序 `task-40`（用户要求"血量显示小数一位"） | ✅ **已落地**；**HUD 显示格式 = `%.1f/%d`**（例 `3.5/6`）；⚠ **凡把 `current_health` 当 int 用/序列化的地方都要过一遍** —— `hud.gd` 与 3 条断言已迁移，**存档/序列化链未验证**（见 §7 第 12 行） |
| 12 | ⏳ **待验证**：`current_health` 改 float 后，**存档 / 序列化 / `SettingsData` 那条链**是否受影响 | 程序自报（`task-40`） | ⏳ **未测、未动**（不在该轮范围）⇒ **需要一条跟进任务**（存档里若把血量写 int 会截断小数） |

---

## 8. 视觉高度轴 `z_visual`（P-01 接口项）

> 2.5D 的核心接口：**逻辑平面 + 视觉高度**。跨角色，谁都不能绕过它。

| 项 | 约定 |
| --- | --- |
| 归属 | 「2.5D 方案①：纯俯视 + 高度渲染」（`Design/01-005` / E32，已定，不重开） |
| 变量 | 实体维护 `z_visual: float`（0 = 地面，正 = 离地像素），**只用于渲染** |
| 渲染式 | `Visual/Body.position.y = -z_visual`；`Visual/Shadow` **留在地面**，`scale` 与 `modulate.a` 随高度递减 |
| **禁止** | ❌ 改 Actor 或 `Visual` 的 `position.y`（会同时污染 `y_sort` 排序与逻辑位置）❌ 本体运行时缩放（违反规范 §4.1/§二，见 `DECISIONS.md` D-21）❌ 改 `default_gravity`（会串扰击退与 AI） |
| 玩法影响 | **无**：碰撞、命中判定、子弹、AI、寻路全部保持 2D 平面（`01-005` §⑤⑥ 按"不影响"执行） |
| 高度来源 | 击退的**高度分量**，由 `hitbox.knockback_power`（← `WeaponData`）缩放，与平面分量同一数据流 |
| 落地 | `z_visual` 归零那一帧发一次 `landed`（顿帧 / 音效 / 地面特效 / 未来的落地伤害） |
| 影子 | **必须有**（`01-005` §6：没有影子玩家无法判断高度）。影子必须是**独立节点/素材**，不能画在角色帧里 |
| 与地牢分层的关系 | **两套系统，不许合并**。`Design/03-002` 的电梯/隧道/楼梯是**逻辑分层**，与本条无关 |
| 可切换性 | 将来改方案②（倾斜相机）时，只应改**地面渲染 + 相机**，实体与碰撞不动 |
| **参数定值**（`Design/01-005`，代码已对齐，T1 逐项核实 22:3x） | `visual_gravity = 900` / `launch_v0 = 300` / `z_max = 28` / `shadow_min_scale = 0.55` / `shadow_min_alpha = 0.25`（⚠ 美术 T4 实测建议抬到 **0.40**，硬下限 0.35 —— 见 `BOARD.md` **C34**，代码仍为 0.25）/ 高度来源 = `hitbox.knockback_power` / 落地尘门槛 `min_landing_fx_height = 10px` |
| 落地反馈 | 本版**只做 `fx_dust` 尘特效**；顿帧 0.05s **未实现且本版不做**（`DECISIONS.md` D-25） |

---

## 9. 装备与背包（C27 接口项，2026-10-08 用户裁决 Q-03 / D-29）

> 规格全文在 `Design/02-角色与成长.md` **02-019**（`02-014` 顶部有指针）。这里是跨角色**接口面**。

| 项 | 约定 |
| --- | --- |
| 输入动作 | **`inventory` = B**（打开「装备栏 + 背包」）；与 `pause`(ESC)、`dev_mode`(F12) 同批新增 |
| 槽位 | ⚠ **16 槽（2026-10-08 用户裁决 D-39 改版：15 → 16）** = **13 部位 + 2 武器 + 1 手持物**。13 部位：`slot_helmet` / `slot_glasses` / `slot_mask` / `slot_chest` / `slot_hips` / `slot_left_hand`·`slot_right_hand` / `slot_left_arm`·`slot_right_arm` / `slot_left_leg`·`slot_right_leg` / `slot_left_foot`·`slot_right_foot`；武器：`slot_weapon_main` / `slot_weapon_off`；手持物：`slot_held`（**正式 id 以 `Design/02-019 §⑩` 为准**，见 `task-12`）。⚠ **命名规则统一 `slot_<左右>_<部位>`**（此前混写的 `slot_hand_l` / `slot_arm_l` … **作废**）；⚠ **武器槽真相仍在 `WeaponHolder.weapons[0..1]`**，`Loadout` 只做委托 |
| 类名（程序按此实现） | `SlotIds`（**`ALL` = 16 项，顺序 `WEAPON`2 → `ARMOR`13 → `HELD`1**；新增 `const HELD`）、`EquipmentData`（`slot_span` / `set_id` / `forged` / `rarity` / `base_stats` / `affixes` + **`category`**）、`ArmorSet`、`Loadout`、`Inventory`，界面脚本 `inventory_screen.gd`。⚠ **拾取分流契约（D-39，`Design/02-019 §⑩ F`）**：`EquipmentData.category` 取值含 **`HELD`**；**`Inventory.accepts()` / `add()` 只收 `category == ARMOR`**（武器与手持物**双层拒收**）；武器→直装武器槽、手持物→靠近自动进 `slot_held`、装备→走背包流程 |
| 背包 | **24 格（8×3）**；⚠ **只装「装备」（D-39）—— 武器与手持物都不进背包**（`accepts()` 拒收）；金币不进包；满包时地面保留、按 **F** 与**选中格**交换（**仅对装备成立**）；**唯一例外**：F12 开发者模式下的拾取**直装** |
| 界面 | B 打开即**冻结玩法**（复用 C25 暂停通路）；3 页签（装备 / 背包 / 祈愿 — **页签数不变**）；装备区 ⚠ **16 格 = 4 列 × 4 行**：列起点 `x = 16 / 42 / 68 / 94`、行起点 `y = 76 / 102 / 128 / 154`（格子左上角，`24×24`、步进 `26`）；三色分组（武器暖边 / 装备中性边 / 手持物 `PLAYER_MID` 边 + 槽内 **3 小格**）；**连带位移（以 `Design/02-019 §⑩ E 末` 为准，2026-10-09 组长裁决）**：详情/对比面板 `x = 126..330`、**套装进度 / 背包区 `x = 338..624`（286 宽）**，**背包 8 列格原点 = `(342, 100)`**（`8×24 + 7×2 = 206` 宽 ⇒ `342+206 = 548 ≤ 624`，`y` 自 100 起避开 76~96 的计数行）；⚠ **§⑨E 的 `352..624` / `352 + i×26` 已作废**（旧 15 格时代的坐标）；**明确不做拖放**（选中式 + 候选列表 + 对比提示）。⚠ **暂停态必须显式吞掉 `inventory`**（D-44：暂停层 `process_mode = ALWAYS` 能收到 B） |
| **HUD 布局**（`D-51`，2026-10-09 用户裁决） | ① **左上角：单条血条 + 文字「当前/上限」**（原 `12×12 + 3px gap` 的**变长分格行废弃**）；② **其正下方：弹药条**，同一套"条 + 文字「当前弹药/弹匣容量」"（近战 `uses_ammo=false` **整条不显示**）；③ **右下角：武器圆圈**（圆内 = **武器名 + 武器预览**，预览按 `WeaponData.id` 取 `icon_weapon_*.png`）。⚠ **本节（`§1`）的数字一个都不变**：安全边距 **16px**、**血条厚度 12px**、判定尺寸等 —— 本次只改**布局与呈现**，不改尺寸链。⚠ 原 `AMMO_X = MARGIN + WEAPON_ICON + 96 = 132` 的**右上弹药列废弃**；⚠ 原左上角武器名/图标绘制**删除**（避免同信息出现两次）。⇒ 实现 `task-23`；本条**顺带消除** task-22 报的两条撞车（血格 `max_hp ≥ 8` 压弹药、武器名含 `1/2` 后缀压弹药列） |
| 装备对比提示（`D-46`） | **装备对比提示**：选中背包装备时右侧逐项列 `属性名 当前值 → 候选值（±差）`；**提升色 = `Palette.PLAYER_MID`（`#59B8FF` 天蓝）、下降色 = `Palette.ENEMY_MID`（`#E6596B` 红）**；无对比对象时只显示候选值。⚠ **不用 `HIT_GOLD`**（那是 `HIT_*` 命中特效系列，非 UI 语义色）——与 `hud.gd:31 HP_FULL := ENEMY_MID`、`:34 DASH_READY := PLAYER_MID` 的既有"蓝好红坏"惯例一致 |
| **UI 语义三色规则**（`D-46` 附带确立，全库统一） | **`PLAYER_MID`（`#59B8FF` 蓝）= 好 / 可用**；**`ENEMY_MID`（`#E6596B` 红）= 损失 / 下降**；**`HIT_GOLD`（`#FFB03A` 金）= 警示 / 提示**（背包满警示、提示飘字、高级货币计数等）。⚠ 三者**不要混用**："下降"用红、不抢 `HIT_GOLD` 的"警示"语义；`ENEMY_MID` 红在 HUD 已专属"生命/损失"（`hud.gd:31`） |
| **装备页 5×5 布局**（`D-64`，2026-10-09 用户示例） | **16 个槽位 + 中心 3×3 人物预览**（总 25 格，**16 槽契约不变**）。**精确坐标（行,列）**：`(1,1) 主武器` `(1,2) 眼镜` `(1,3) 头盔` `(1,4) 面罩` `(1,5) 副武器`｜`(2,1) 左臂` `(2,5) 右臂`｜`(3,1) 左手` `(3,5) 右手`｜`(4,1) 胸甲` `(4,5) 胯部`｜`(5,1) 左脚` `(5,2) 左腿` `(5,3) 消耗品` `(5,4) 右腿` `(5,5) 右脚`。**中心 3×3（行 2~4 × 列 2~4）= 一整片**角色预览区**（**不是 9 个格子/槽位**：不画 9 格边框、**不生成可交互节点**、不进 `SlotIds`、不占 `selected`）⇒ 16 槽沿 5×5 外圈排布（上 5 / 下 5 / 左右各 3）**。⚠ **`SlotIds.ALL` 顺序与 id 不变**（布局另立 `(slot_id → 行列)` 映射表）；⚠ **`slot_held` 的 UI 文案 = 「消耗品」**（id 仍为 `slot_held`，容量仍 3）；⚠ **背包与装备同屏同时可见**（不再是两个页签，穿装备不切页；祈愿页签保留） |
| **立体感 A/B 的接口**（`task-27`/`task-28`，2026-10-09 用户「AB先做」） | ⚠ **接口变更 ①**：**`ShadowOuter` = 运行时克隆生成**（`visual_height.gd::_ensure_outer_shadow()` + `move_child` 插到 `Shadow` 之前 ⇒ 先画=下层），**不写进 `.tscn`** —— 理由：三实体影子顶点各不同（`player 17/5.8` / `melee 15/5.1` / `ranged 14/4.5`），**写场景会导致"新增实体必漏"**（`D-68` 认可此偏差）。⚠ **接口变更 ②（影子偏移）**：影子**允许改 `offset`（整数 px，两层 = `(4, 7)`，光西北→影东南）**，**但 `position`（排序锚 `(0,19)`）与"不随 `z_visual` 上升"一个字未放宽**（`美术规范 §7.6.2` 已改写留痕）。**AO 接地暗带**（`§7.7.9`）：地形**南侧 1px**、色 **`Palette.OUTLINE` @ alpha 0.40**（⚠ **不是 `TERRAIN_DARK`** —— 它与地板基色 `#1A1F2E` 逐位相同，叠上去 **ΔRGB = 0 完全不可见**，见 `§7.7.9.2` 踩坑记录）；**已验收 726/0**｜⚠ **`D-21`：AO 与影子偏移都只影响渲染**，碰撞/命中/AI 一个字不动 |
| 手持物（`slot_held`，`D-47` 用户裁决） | **`slot_held` 是装备区的第 16 槽（不是背包格），该槽位容量 = 3**（保留 `Design/02` E12/E42 的"手持物上限 3"）；槽内 **3 个小格各承载 1 个手持物**，玩家可在槽位面板内**切换"当前使用哪一个"**（`used_count()` 计数）；⚠ **容量满 3 后再拾取必须被拒绝/忽略，不得溢出到背包**（背包只收 `ARMOR`，见 `D-39`）。**待确认细节**：以上"各承载 1 个 + 可切换"是程序已实现口径，若用户另有想法再改 |
| 存档 | **本轮不进存档**；将来字段 `equipment_stash` / `equipped_loadout` / `next_item_uid` / `inventory_capacity_upgrades`，存 `def_id + rarity + affixes`（**不存 Resource 引用**），v1→v2 逐级迁移 |
| 与 C25/C26 的关系 | B 的冻结复用 C25 的暂停通路；F12 开发者模式是"拾取直装"的唯一例外 |

---

## 10. ⚠ 接口变更：敌人**动作动画**的素材路径（`D-115`② / `D-116`②b / `Design/21`，2026-10-10）

> **背景**：用户指令「**敌人和玩家现在攻击没有抬手动画，需要加上**」⇒ 敌人需要 `attack` / `cast` 的**多帧横向帧表**。
> **现状（改前）**：`assets/goblin8dir/<变体>/<方向>.png` —— **每方向只有 1 帧（静态）**，**路径里没有"动作"层**；
> 而 `enemy_base.gd::dir_sheet_for()` 正是按 `<变体>/<方向>.png` 读图 ⇒ **新动作帧无处可放**。

| 项 | 契约（**钉死**） |
| --- | --- |
| **新路径** | `assets/goblin8dir/<变体>/<动作>/<方向>.png`（例：`assets/goblin8dir/warrior_yellow/attack/north.png`） |
| **帧表形状** | **单动作单方向 = 一张横向帧表**；**单帧宽 = 48**（Boss 为 `dir_frame_w = 96`）；帧数**由图宽 ÷ `dir_frame_w` 推导**（⛔ 代码不许写死帧数） |
| **动作名** | `attack`（战士 / 射手）、`cast`（法师 / 祭祀）；将来 `walk`/`idle`/`hurt`/`dead` 同构扩展 |
| **⚠ 回退（零破坏）** | **缺该动作目录时回退到既有的 `<变体>/<方向>.png`** ⇒ 素材可**分型、分动作、分批到货**，程序不必等齐 |
| **谁受影响** | **美术**（新目录结构 + 单帧 48）· **程序**（`dir_sheet_for()` 加动作层 + 回退；并把播放帧率改成 `speed_scale = 动画自然时长 / 表现窗口 W` ⇒ `ANIM_FPS` 降为自然帧率/回退值） |
| **不受影响** | 玩家 `assets/animframes`（另一套路径，帧数由 `图宽 / 64` 推导）· `enemy_base` 的**判定/碰撞/AI**（动作层**只改渲染**） |
| **帧数基准** | 敌人 **6 帧/方向**（战士 2/1/3 · 射手 4/1/1 · 法师 5/1/0 · 祭祀 4/1/1 ⇒ **4 型 × 8 方向 × 6 = 192 帧**）；⚠ **只出一族，第二族程序调色**（`Design/14 §2.0.1`）⇒ ⛔ **不做 416 那档** |
| **箭矢（同批）** | `assets/sprites/spr_arrow_enemy.png`：**画布 16×16**、**箭尖 +X**、**单帧**（旋转由 `bullet.gd` 跟随）。⚠ **判定沿用 `RectangleShape2D` 12×8 不变**（用户只要"看起来是箭"）；⚠ **只影响 `archer`** |
| **出处** | `Design/21-攻击前摇与表现规格.md` · `.team/DECISIONS.md` `D-115`② / `D-116`②b、③、⑧ |

---

## 11. ⚠ 接口变更：房型 / 交互物 / 局内升级（`D-196` + `D-197`，2026-10-19）

> **背景**：用户指令「做玩家局内等级系统和局内升级时的 3 选 1」「做小游戏和事件房」。
> 三处**跨角色**契约变了，设计 / 美术 / 程序都受影响。

| 项 | 契约（**钉死**） | 影响谁 |
| --- | --- | --- |
| **房型枚举** | `RoomType.Kind` 末尾**追加** `MINIGAME = 3` / `EVENT = 4`（⛔ **不许重排**：既有值 0/1/2 已被 `LevelDef` 深比较与 `g11` 钉住，重排 = 全部失效） | 程序 · 设计（房图语义） |
| **第 1/2 关房图** | **11 房**：`0 / 1 / (2·3·4) / 5 / 6` = 战斗（波数 1/2/3/3/3），**7 = 小游戏**，**8 = 事件**，**9 = 休息**，**10 = Boss**；`boss_room_index = 10`、`BOSS_ROOM_INDEX = 10` | 程序 · 设计 |
| **友好房口径** | `RoomType.is_safe(kind)` = REST / MINIGAME / EVENT ⇒ **不刷怪、不铺波次、进房即开门、BGM = `rest`** | 程序 · 音频（沿用 `rest` key，未新增） |
| **交互物枚举** | `Interactable.Kind` 末尾追加 `SLOT_MACHINE = 4` / `ALTAR = 5`（⛔ 不重排）；F（`interact`）仍是唯一消费点 | 程序 · 美术 |
| **老虎机数值** | `SLOT_MAX_PLAYS = 3`；押注 `10% / 50% / 100%`；成功率 `75% / 30% / 10%`；成功 = 押注翻倍（净 +100%），失败净 −100% | 设计（`Design/03 E62` 原文） |
| **恶魔交易** | 【`D-200` 按规格修正】`DEMON_HP_SACRIFICE = 0.666`（牺牲 66.6% 生命上限，`DEMON_HP_FLOOR = 1` 保底）⇒ **本局已选次数的额外三选一**（`RunUpgrades.total_chosen()`；已获属性不扣）；刷新 **1 次免费**、⛔ 金币兜底；**一局一次**；开新局上限还原 | 设计（`Design/03 03-005` E43/E59/E70；保底点数 / 80% vs 66.6% 见 `Q16`） |
| **局内升级数值** | 经验 `8 + 4×(等级−1)`；普通怪 1 / Boss 5；刷新 3 次（第 1 次免费，后两次 8/12 起 + 2×(大关−1)）；兜底金币 `10 + 5×(等级−1)`；九条强化见 `run_upgrades.gd` 顶部 | 设计（`Q15` 待拍板） |
| **✅ 美术已交付（`D-198`）** | 老虎机 / 恶魔祭坛各有 48×48 真贴图（`spr_slot_machine.png` / `spr_altar.png`），走 `Interactable.display_texture`；`PlaceholderVisual` 只在 `tex == null` 时兜底。换图 / 加动画帧仍只需替换贴图，代码无需改 | **美术** |
| **⛔ 不受影响** | 玩家/敌人判定、输入动作（仍 12 个）、存档格式、`Design/22` 的调色板键 | — |

## 12. 交互物待机动画 + NPC 立绘（`D-201`，2026-10-19）

| 契约 | 内容 | 影响谁 |
| --- | --- | --- |
| `Interactable.idle_frames: Array[Texture2D]` | ≥2 帧 ⇒ `_process` 按 `idle_fps` 循环贴 `Body.texture`；空 ⇒ 静态（`display_texture`） | 程序（新增交互物若要多帧，直接填这个数组） |
| `Interactable.idle_fps: float = 2.5` | 待机帧速度（帧/秒） | 程序 / 美术（帧数变了可调速度） |
| NPC 立绘路径 | `assets/portraits/npc/npc_merchant.png`（140×172）、`npc_blacksmith.png`（80×100） | **美术**（重出时保持同名同尺寸，界面矩形写死在两个 `PORTRAIT_RECT`） |
| ⚠ 目录纪律 | **`assets/portraits/` 根目录只放玩家立绘**（`g06` 按 35 色 `PORTRAIT_PALETTE` 校验）；NPC 胸像一律放 `npc/` 子目录（游戏 42 色） | 美术 / 测试 |
| 待机帧规格 | 48×48、单帧文件、底边 y47、只用游戏 42 色；**建议 ≤2 帧**（≥3 帧实测漂移） | 美术 |

## §13 接口变更：精英档位（`D-204`）

| 项 | 契约 |
| --- | --- |
| `EnemyBase.is_elite: bool` | 只读语义：`set_elite()` 置 true 后不再复位（换房间会换新实例） |
| `EnemyBase.base_tint: Color` | **常态色**。`set_tint(Color.WHITE)` 的语义已改为"回常态色"⇒ 非精英（`WHITE`）逐字不变 |
| `EnemyBase.ELITE_TINT: Color` | `Color(1.35, 1.12, 0.55)`；美术要改金色只动这一个常量 |
| `game.gd` 常量 | `ELITE_ROOM_EVERY = 5` / `ELITE_HP_MULT = 2.5` / `ELITE_DAMAGE_MULT = 1.3` |
| 房号判据 | `_is_elite_room()`：`room_index % 5 == 0` 且非 Boss / `RoomType.is_safe()` 房 |
| 掉落 | 精英死 ⇒ `LootTable.SourceKind.ELITE`（与 Boss 同档），`D-53/D-56/D-57` 的数值**一个字没改** |
| 美术缺口 | 精英体型图（48~64）未出；本轮用染色 + 光环 `EliteRing` 区分，换图只改 `Body` 贴图 |

## §14 · 局外成长接口（`D-206`，append-only 契约）

| 项 | 契约 | 锚点 |
| --- | --- | --- |
| `MetaProgress` | `TABLE`（角色 → 等级 → 增量）+ `bonus_for(id, level)` **累计**、`MAX_LEVEL = 4`、夹取 0..4；`describe()` / `tooltip_for()` 是唯一文案来源（⛔ 别在 UI 里再抄一份） | `scripts/data/meta_progress.gd` |
| 局外加成渠道 | 每局开局 `_apply_meta_progress()` 一次：`player.add_run_max_hp / add_run_speed_percent / add_run_crit`、`weapons.fire_rate_mult *=`、`player.run_melee_damage_mult =` | `scripts/level/game.gd::_start_run()` |
| 远程暴击 | `WeaponHolder.extra_crit_chance`（小数）→ `BulletSpawner.spawn/spawn_fan(..., crit_add)` → `Bullet.crit_chance += crit_add`。⛔ 不许写 `WeaponData.crit_chance`（全工程共享资源） | `weapon_holder.gd` / `bullet_spawner.gd` |
| 近战伤害 | `player.run_melee_damage_mult`（仅 `_melee_multiplier_for()` 乘） | `player.gd` |
| 换角色 | `set_character()` **第一行**必须 `reset_run_bonuses()`（否则上限被多减一次） | `player.gd` |

## §15 · 接口变更：关卡敌人名单 / Boss 敌型（`D-207`）

| 契约 | 值 | 影响的角色 |
| --- | --- | --- |
| `LevelDef.enemy_roster: Array[StringName]` | 本关可被编成抽到的敌型；**空表 = 回退第 1 关名单**；⛔ 不放 Boss | 程序 / 设计 |
| `LevelDef.boss_type_id: StringName` | 本关 Boss 敌型 id（默认 `&"boss_goblin_king"`）；换 Boss 只改这一行 | 程序 / 设计 / 美术 |
| `GameController.boss_type_id` | **运行时变量**（原 `BOSS_TYPE_ID` 常量降级为默认值）；`_start_run()` / `_advance_stage()` 同步 | 程序 |
| 敌型 id → 场景 | 注册表支持**按敌型 id 精确命中**：`mummy_priest` → `enemy_shaman.tscn`（治疗 AI）；其余木乃伊复用 melee/ranged | 程序 |
| 素材目录 | `assets/goblin8dir/<type>_<skin>/<dir>.png`（静态）+ `/<action>/<dir>.png`（动作条，48×N 或 96×N） | 美术 |
| Boss 画布 | `desert_reaper_yellow` = **96×96**（`dir_frame_w = 96`），攻击条 576×96 | 美术 / 程序 |
| 配色 | `Palette.STAGE_TERRAIN[1]` = 沙漠（`SKIN_*` 复用）；美术给精确色值后只改这一行 | 美术 |

## §16 · 2026-10-19 · 角色皮肤接口（`D-209`）

| 契约 | 内容 | ⚠ 影响 |
| --- | --- | --- |
| `CharacterData.anim_dir_root: String` | 该角色用的玩家帧表根目录；默认 `"res://assets/animframes"` | 新增字段，读取方只有 `PlayerController.set_character()` |
| `PlayerController.set_anim_dir_root(root)` | 切根 + **清 `_anim_sheets`**；`root` 空 ⇒ 回基准目录 | 任何"换角色 / 换皮肤"路径都必须经它，⛔ 不要直接写 `anim_dir_root`（会串图） |
| 素材目录 | `assets/animframes_jk|animframes_lace/<动作>/<方向>.png`，7 动作 × 8 方向；帧尺寸与原版逐字节一致 | 美术 / 后续皮肤按此目录结构加 |
| 立绘 | `assets/portraits/portrait_<id>.png` 仍是唯一路径（大厅 + 登场幕同源）；D-209 是**原地换装** | 立绘必须 ⊆ `PORTRAIT_PALETTE`（g06 逐字节校验） |
| 皮肤 ≠ 换装 UI | 每角色固定一套；没有选择界面、没有存档字段 | 将来要做"皮肤选择"需另开接口 |

## §17 · 抽奖 / 皮肤契约（`D-210`）

| 项 | 契约 | ⛔ 禁止 |
| --- | --- | --- |
| `Skins.LIST` | 键 = 皮肤 id（`<角色>_<外观>`）；`*_base` = 默认外观，**不进抽奖池** | 不要把默认外观塞进 `pool()` |
| `Skins.anim_root(id)` | 帧表根目录；默认 `res://assets/animframes`，JK `..._jk`，蕾丝 `..._lace` | 不要直接写 `CharacterData.anim_dir_root` 当"当前皮肤" |
| `Skins.portrait_path(id)` | `assets/portraits/portrait_<皮肤>.png`；缺文件要能静默降级 | 不要在 UI 里拼路径 |
| `Skins.equipped_from(save, 角色)` | 存档没拥有 / 角色不符 ⇒ 回默认外观 | 不要返回空串 |
| `Gacha.COST` | 500 局外货币；免费次数优先 | UI 不得写死价格/概率 |
| `Gacha.roll(rng, owned)` | 纯函数；皮肤档在 `owned` 之外平分；全拥有 ⇒ `kind=currency, refund=true, amount=500` | 不要在 roll 里写存档 |
| `App.gacha_apply(result)` | 发奖 + 存档 + 返回带 `text` 的结果；**测试直接调它** | 不要在 UI 里直接改 `save` |
| 皮肤生效 | `game.gd::_apply_character_skin()` 在 `_ready` / `_cycle_character()` / `_start_run()` 三处调用 | 不要只改 `CharacterData` 默认值 |

## §18 · 2026-10-20 · 敌人动作层契约（`D-211`）

| 项 | 约定 |
| --- | --- |
| 目录 | `assets/goblin8dir/<型>_<皮肤>/<动作>/<方向>.png`；`<动作>` ∈ `idle` / `walk` / `hurt` / `dead` / `attack` / `cast` |
| 静态 | `<型>_<皮肤>/<方向>.png`，现在等于 idle 第 0 帧（同造型） |
| 条宽 | 每帧 48px 横排：idle/hurt = 192、walk/dead/attack/cast = 288；Boss 单帧 96 |
| 查找顺序 | 先动作目录，再退回静态（缺动作层 ⇒ 不报错、退回单帧） |
| 命名禁区 | 祭祀只能用 `cast`（`EnemyShaman.attack_action_name()`），⛔ 不要塞 `attack` |
| 重出纪律 | 同变体必须**整套替换**（静态+全部动作）——新造型与旧素材差别明显，只换一部分会在动作切换时换脸 |

## §19 · 2026-10-20 · 沙漠死神契约（D-215，Slice 1）

| 项 | 契约 |
| --- | --- |
| 脚本 | `scripts/actors/enemy_desert_reaper.gd`，`class_name DesertReaper extends EnemyMelee`；`game.gd::_spawn_boss()` 按 `boss_type_id == &"desert_reaper"` 选 `REAPER_SCRIPT` |
| ⛔ 位置约束 | `e.set_script(...)` 必须在 `instantiate()` 之后、`add_child()` 与所有字段赋值之前（`set_script()` 会重建实例） |
| 受伤加成 | `Hurtbox.damage_taken_percent`（0.30 = +30%）；唯一写者 = 法术区域节点，读者只有 `Hurtbox.apply_damage()`；⛔ 不许在别处再乘一次 |
| 减伤链 | `DamageKind.apply_reduction(kind, amount, flat, percent, pool, extra_percent, bonus_percent)`——`bonus_percent` 是**尾参**，默认 0.0 时逐位等价旧行为；⛔ 不许用负 `percent` 代替 |
| 枯萎 | `PlayerController.apply_wither(percent, duration)` / `wither_now()`；移速在 `effective_max_speed()` 末尾生效，攻速走 `WeaponHolder.external_rate_mult`（与三选一的 `fire_rate_mult` 相乘，分别记账） |
| 激光追踪 | `LaserBeam.track_target: Node2D`（null = 释放瞬间锁死，法师就是这样）/ `track_speed: float`（rad/s） |
| 法术区域 | `scripts/combat/reaper_circle.gd`，`class_name ReaperCircle`；`radius/duration/damage_bonus/dot_ratio/dot_interval/from_family`；⛔ `dot_interval` 必须 ≥ 玩家 `hit_invincible_time`（0.5 s） |
| 测试 | `tests/groups/g22_reaper.gd`（20 项）：加成通道 / 枯萎曲线 / 法阵内外 / 追踪转向 / 二阶段 / 斩杀 |
| 待接口（Slice 2 预留） | 雷球、棺材、法老王都不是 `EnemyBase`：棺材用 `Node2D + Hurtbox(layer 64) + Health`，破背面靠 `Hitbox` 命中位置判定；别塞进 `enemies_alive` 计数 |

## §20 · 2026-10-20 · 房间布局与波次起点契约（D-217）

| 项 | 契约（⛔ 违反会静默错位） |
| --- | --- |
| 布局 | 第 1 / 第 2 关同构：房 5 = 精英、**房 6 = 恶魔（`RoomType.EVENT`）**、房 7 = 战斗、房 8 = 小游戏、房 9 = 休息、房 10 = Boss |
| 数据 | `room_types = [0,0,0,0,0,0,4,0,3,1,2]`、`wave_counts = [1,2,3,3,3,3,3,0,0,0,0]`、`boss_room_index = 10` |
| 战斗房集合 | 用 `LevelDef.combat_room_indices()` = `[0,1,2,3,4,5,7]`；⛔ 不要写 `range(0, 7)` / `for ri in 7`（房 6 不是战斗房） |
| 波次起点 | `_build_room_waves(room)` 只累加 `combat_room_indices()` 里 `ri < room` 的 `wave_count_for(ri)`；⛔ 不要累加全部房号 |
| `wave_count_for()` | 恒 `maxi(1, wave_counts[i])` ⇒ 对非战斗房返回 1（兜底值），**不能**用它判断「这房有没有波」 |
| 槽位口径 | 每房 `[2,4,9,9,9,9,9]` = 51 槽 / 18 波；逐型 28/13/5/5 |

## §21 · 2026-10-20 · 关卡主题契约（森林 / 沙漠，D-218）

| 项 | 契约 |
| --- | --- |
| 主题判定 | `ArenaFloor.is_forest()` = `stage == 1`；`is_desert()` = `stage == 2`；两者互斥 |
| 主题切换 | 只走 `ArenaFloor.set_stage(stage)`（`GameController._build_room()` 在 `floor_node.setup()` 之前调）；⛔ 直接改 `floor_texture` / `decor_texture_for` 的分支会被 `set_stage()` 覆盖 |
| 装饰图 | 必须进 `DECOR_ALPHA_BBOX` 表（硬编码 alpha bbox，运行时不逐像素扫）；未登记的装饰图会退化成"整张图的 bbox"⇒ 碰撞与画面错位，g06 逐条比对会红 |
| 新增主题 | ①画一套 `assets/sprites/decor/` 图（≤13 色、硬边、`#1A1420` 1px 描边、底部 12% 影子）②`is_xxx()` + `set_stage()` 分支 + `decor_texture_for()` 池 ③补 `DECOR_ALPHA_BBOX` ④补 g06 用例 |
| 非主题关 | `decor_texture_for()` 返回 `null` ⇒ `pillar_collision_rect()` 原样返回逻辑矩形；木箱/石墙口径不变 |
| 环境粒子 | `AmbientFx.set_stage(stage)` + `setup(arena_size)` 由 `GameController._apply_ambient()` 统一调；⛔ 粒子不许有碰撞/判定（`D-21`/`D-22`） |

## §22 · 2026-10-20 · 关卡实例与恶魔房概率契约（D-221）

| 项 | 契约 |
| --- | --- |
| 关卡数据来源 | 每局/每次续关必须是 `GameController._layout_for_stage(stage)` 给的**实例**；`Levels.for_stage(stage)` 返回的是缓存原型，只读 |
| ⛔ 禁止 | 直接 `current_level = Levels.for_stage(stage)`（会跳过恶魔房掷点，且后续改边会污染原型） |
| ⛔ 禁止 | 修改 `Levels.for_stage()` / `Level1.get_def()` / `Level2.get_def()` 返回对象的 `room_links`（要用先 `clone()`） |
| 概率 | `DEMON_ROOM_CHANCE`（默认 0.35）；`demon_chance_override < 0` 才真掷，测试要显式钉 0/1 |
| 跳过规则 | 掷不到 ⇒ 所有指向 EVENT 房间号的边改指 `next_room_options(EVENT)`；EVENT 是终点则置 `-1`。房号、`boss_room_index`、`wave_counts`、`combat_room_indices()` 不变 |
| 房图 | 不可达的 EVENT 房不会被画（`_room_map_columns()` 从当前房 BFS）⇒ 无需 UI 特判 |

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

## §24 · 2026-10-21 · 大厅 / 初始武器契约（D-226）

| 项 | 契约 |
| --- | --- |
| 大厅版式 | 房间区 `Rect2(8,36,456,300)` + 右栏 `x≥472`（两区**水平不相交**，重叠 0 是硬保证；改动必须保持这条） |
| 角色入口 | 房间里 48×48 透明按钮（`flat = true` + `ActorArt` 子节点）+ 右栏行；两者都调 `_open_detail(id)` |
| 皮肤轮换 | `_cycle_skin(id)` 只在 `Skins.for_character(id)` ∩ `save.owned_skins` 里转（base 恒可用）⇒ ⛔ 大厅不得发放未拥有皮肤 |
| 初始武器 | `SaveData.starter_weapons: Dictionary`（角色 id → 武器 id）；`starter_weapon_for(id)` 空串 = 用 `CharacterData.base_weapon_id`；`set_starter_weapon()` 只写选择 |
| 开局应用 | `GameController._apply_starter_weapon()` 必须排在 `_equip_prototype_weapons()` **之前**（后者把 `base_weapon_id` 塞 0 号槽），且必须写在 `character_from_lobby()` 返回的**新实例**上（⛔ 不改 `CharacterData` 资源本体） |
| 局外升级 | 面板只展示 `MetaProgress.tooltip_for()`；加点 UI 未做 ⇒ ⛔ 不要在大厅里就地改 `character_levels` |
| 测试 | `tests/groups/g03_room_save_menu.gd::_test_lobby_room_layout()` 钉五个区、2 个角色、2 行、面板五类文案、初始武器合法性 |

## §25 · 2026-10-21 · 完美通关契约（D-228）

| 项 | 契约 |
| --- | --- |
| 判定口径 | **本房间 `Health` 是否真的扣过血**。⚠ 置位标记 `_room_hp_drop` 只置 true、本房内不清除 |
| ⛔ 禁止 | 用「房间结束时的血量」或 `current_health == max_health` 判完美（嗑药补满会误判） |
| 信号 | 只认 `player.health.damaged` —— 它在 `Health.take_damage()` 真扣血时才发；新增"吸收类"防御（护盾）应让它保持这个语义 |
| 生命周期 | 每个房间构建（`_build_room()`）清零一次；⛔ 不要在房间中途清零 |
| 发奖 | `_grant_perfect_clear(is_boss) -> bool`；⛔ 不要在死亡 1.2s 协程里 `allow_open = true` |
| 数值 | `PERFECT_ROOM_EXP = 3` / `PERFECT_BOSS_EXP = 8`（自定值，`Q32` 待拍板） |
| 可见性 | 发奖必须配 `hud.show_message(...)`（`Design/02` C15） |

## §26 · 2026-10-21 · 套装软保底契约（D-229）

| 项 | 契约 |
| --- | --- |
| `ArmorSet.pity_weight(set_id, slot, owned_slots)` | 纯函数，返回 `1.0` / `2.0`；`owned_slots` 形如 `{ "set_bard": Array[StringName] }` |
| `ArmorSet.roll_piece(rng, owned_slots := {})` | 第二参数可选；不传 = 不保底（商店、开发房展示台就是这种） |
| ⛔ 抽套装件的唯一入口 | 地上掉落/宝箱一律走 `roll_piece()`；⛔ 不许自己"先 `randi` 抽套再 `randi` 抽部位" —— 那会把保底摊薄 |
| 保底口径 | 只判"该套 `piece_slots()` 里没穿的只剩 1 个且正是当前候选件" ⇒ ×2；差 2 件及以上不触发 |
| 谁提供 `owned_slots` | `GameController._owned_set_slots()`（从 `player.loadout` 现读，不加缓存 —— 换装要立刻生效） |
| 范围 | 地面掉落 + 宝箱（同一 `_spawn_loot` 路径）；商店 `roll_stock()` 不参与；⛔ 别把保底塞进商店除非设计改口径 |
| 调参 | 权重写在 `pity_weight()` 里（现在只有 `2.0` 一个魔法数）；要加"差 2 件 ×1.5"之类必须先有设计依据 |

## §27 · 2026-10-21 · 祈愿契约（D-230）

| 项 | 契约 |
| --- | --- |
| 存档 | `SaveData.wish_slots: Array[int]`，存 `SlotIds.ARMOR` 的**下标**（0..12），最多 4 个；⛔ 不存槽 id 字符串（换槽顺序会错位） |
| 纯函数 | `ArmorSet.slot_weights(all_equipped: bool, empty_indices: Array, wish_indices: Array) -> Dictionary`（槽 id → 倍率）；`all_equipped ⇒ 祈愿 1.0 / 其余 0.0`，否则 `空槽 3.0 / 已装 1.0` |
| 抽取 | `ArmorSet.roll_piece(rng, owned_slots := {}, slot_weights := {})`：权重 `pity × slot_weights.get(slot, 1.0)`；空表 ⇒ 与老口径逐位一致 |
| ⛔ 禁止 | 不要在 `roll_piece()` 里读存档（纯函数，测试要能直接喂参数）；不要在 Boss 房传权重表（E35：对 Boss 掉落无效） |
| 界面 | 祈愿页只改 `wish_slots`（引用存档那份）＋ `App.persist_save()`；解锁判据 = `loadout.armor_count() >= SlotIds.ARMOR.size()` |
| 数值待定 | 空槽偏置倍率（现 ×3）与"祈愿是否保证未拥有槽"等 4 条口径见 `Q33` |

## §28 · 2026-10-21 · 祈愿「未拥有」契约（D-231）

| 项 | 契约 |
| --- | --- |
| `ArmorSet.roll_piece(rng, owned_slots = {}, slot_weights = {}, prefer_unowned = false)` | 第 3 参：部位权重表（0 = 这一件永不掉）；第 4 参：装满后优先**没拥有过**的 (套, 部位) |
| `owned_slots` 形状 | `{set_id(String): Array[slot_id(StringName)]}` —— 由 `game.gd::_owned_set_slots()` 从 13 个防具槽现算 |
| ⛔ 只在 `roll_piece()` 里过滤 | 不要在 `slot_weights()` 里做「未拥有」判断：它是**套无关**的（只有部位），套与部位的组合只有候选级才看得到 |
| ⛔ 过滤后不许返回空 | 剔完没候选 ⇒ 退回原祈愿池（`prefer_unowned` 只改优先级，不改变「该掉还得掉」） |
| 触发条件 | `loadout.armor_count() >= SlotIds.ARMOR.size()` 且 `SaveData.wish_slots` 非空；Boss 房仍整表为空（`E35`） |
| ③ 只影响部位 | 品质 / 套装抽取逻辑与 `D-230` 逐位一致，⛔ 别顺手给祈愿加品质权重 |
| ④ 叠加 | 候选权重 = `pity_weight × 槽权重`，最大 ×6；用户已确认有意，⛔ 别加去重上限 |

## §29 · 2026-10-21 · 大厅角色头像契约（D-232）

| 项 | 契约 |
|---|---|
| 小人贴图来源 | `Skins.portrait_path(Skins.equipped_from(save, 角色))` ⇒ `assets/portraits/portrait_<skin>.png`（320×360） |
| 裁切区 | `Lobby.ACTOR_HEAD_REGION = Rect2(90, 8, 160, 176)`（头 + 肩）；换皮肤时立绘换 ⇒ 头像自动跟着换 |
| ⛔ 禁止 | 用 `Skins.anim_root(...)/idle/south.png` 当头像 —— 玩家帧表全角色共用一份，两个角色会撞图（本次 bug 根因） |
| ⛔ 禁止 | 为了区分角色去 tint/改帧表；区分口径 = 立绘（皮肤系统已保证按角色不同） |
| 房间区布局 | 五区块常量 `ZONE_*` 不变；角色站位 `SPOT_*` 改动后必须保证与 `decor_target` 等装饰**不重叠**（g03 不查重叠，靠人眼） |
| 素材纪律 | 大厅美化只允许复用 `assets/sprites/decor/` 现成图（`_add_tile` / `_add_tile_border` / `_add_deco`），⛔ 不新画、不花生成额度 |
| 回归钉子 | g03「两个角色用的是各自的立绘（底图路径不同）」——加角色/换皮肤来源时必须仍然成立 |

## §30 · 2026-10-21 · 装备属性消费端契约（D-233）

| 项 | 契约 |
| --- | --- |
| `WeaponHolder.gear_damage_mult` | 装备 `damage_mult` 的倍率（`1 + %/100`）；⛔ 与 `run_damage_mult`（局内三选一）混存会丢归因，两者相乘 |
| `WeaponHolder.gear_rate_mult` | 装备 `fire_rate`；消费点是 `_cooldown_for()` 与蓄力释放冷却（三处都乘上） |
| `WeaponHolder.gear_reload_mult` | 装备 `reload_speed`；消费点 `effective_reload_time()`（`reload_progress()` / `_start_reload()` / `_advance_reload()` 都读它） |
| `WeaponHolder.extra_crit_mult` | 装备 `crit_damage` 的**加法**增量（`0.30` = +30%）；近战直接加到 `Hitbox.crit_multiplier`，远程经 `BulletSpawner.spawn(..., crit_mult_add)` |
| `Hurtbox.damage_reduction` | 固定点数减伤，唯一写者仍是 `player.gd::_apply_loadout_stats()`；与 `damage_reduction_percent` 同一结算式（`DamageKind.apply_reduction()`） |
| `DashAbility.gear_cooldown_mult` | 闪避冷却倍率，写者 `player.gd`；⛔ 必须 `clampf(…, 0.4, 1.0)`，0 等于无限闪避 |
| 每帧覆盖 | 以上字段**全部由 `_apply_loadout_stats()` 每帧重写**，⛔ 不要在别处累加；重置（`reset_run_bonuses()`）后下一帧会自愈 |
| 测试纪律 | 只验某一条通道时，被测件要清 `base_stats`（`item.base_stats = {}`）——否则 `armor_flat` / `damage_mult` 会串台（D-233 踩坑 ②） |

## §31 · 2026-10-23 · 装备强化契约（D-234）

| 项 | 契约 |
| --- | --- |
| `RunUpgrades.CAT_EQUIP` | `&"equip"`，`CAT_NAMES` 里叫「装备强化」；⛔ 不要并入 `CAT_WEAPON` |
| `EQUIP_POOL` | 一条 `eq_upgrade`；`tiers = [null, {amount: 1.0}, {amount: 5.0}]`。⛔ 不要给白银档：E41 明确装备类无白银 |
| `roll_offers(rng, has_weapon, weapon_has_magazine := true, has_armor := true)` | `has_armor == false` ⇒ 装备池不进候选。⛔ 不要用「折算金币」之类兜底（设计没这条） |
| `GameController._apply_equipment_upgrade(n)` | `n >= 5` ⇒ 棱彩（品质最高的 3 件拉到上限）；否则黄金（洗牌取 3 件 `rarity + 1`）。数量一律来自候选的 `amount`，⛔ 不在调用点写第二份 |
| 品质上限 | `_equipment_rarity_cap(it)` = `min(LootLibrary.RARITY_CAP, ArmorSet.max_rarity)`（套装件受套限制）。⛔ 不要直接写 `rarity = 5` |
| 生效时机 | 只改 `EquipmentData.rarity`；`Loadout.total_stats()` 每帧现算倍率 ⇒ 下一物理帧自动生效，⛔ 不需要手动重算属性 |
| 词条 | 升品质**不补词条**（词条数是 `make_armor()` 时定死的）；要改见 Q36 ② |

## §32 · 2026-10-23 · 法师契约（D-235）

| 项 | 契约 |
|---|---|
| `CharacterData.active_skill` | `"dash"`（默认）或 `"lightning"`；⛔ 不要在建角色时写别的值（`PlayerController._setup_active_skill()` 只认这两个） |
| `CharacterData.melee_fire_rate_mult` | 近战攻速倍率（法师 0.25 = −75%），只经 `WeaponHolder.trait_melee_rate_mult` 生效 |
| `CharacterData.mana_boost_fire/reload/drain` | **第一档**数值；第二档由 `mana_boost_values()` 派生（×2 / ×1.5 / ×0.5）⇒ ⛔ 不要在 UI 或调用点再写一份 |
| `WeaponHolder.mana_fire_mult / mana_reload_mult` | 只对 `type_tag != "magic"` 的武器并入；⛔ 不要并进 `fire_rate_mult`（那是局内三选一的通道，归因会混） |
| `PlayerController.in_shooting_window()` | 挥击 / `_fire_anim_timer` / `reload_progress() > 0` 三者任一；法力扣费只认它 ⇒ ⛔ 改成"每次开火扣"会破坏用户明确要求 |
| `LightningSkill.cast_at_nearest() -> bool` | 返回**是否命中**（无目标 ⇒ false，不扣冷却）；击杀信息在 `last_killed`。⛔ 别把击杀当返回值 |
| `PlayerController.use_active_skill()` | 主动技能统一入口（`dash` 输入槽）；返回 true = 真的放出去了 |

## §33 · 2026-10-23 · 游侠契约（D-236）

| 项 | 契约 |
|---|---|
| `CharacterData.invincible_multiplier` | `float`，1.0 = 不变；玩家写 `health.invincible_time` 时乘上它，⛔ 不要在 `player.gd` 里硬编码 2.0 |
| `CharacterData.exp_bonus` | `float`，0.05 = +5%；只在 `_gain_run_exp()` 入口乘，⛔ 不要改 `RunUpgrades.add_exp()`（等级曲线全局） |
| `PlayerController.skill_tier_now()` | 1 / 2；判据 = 局外等级 ≥ `MetaProgress.MAX_LEVEL`。法师法力被动已改为委托它，新角色按同一口径 |
| `focus_values_for(ranged: bool, tier2: bool) -> Dictionary` | **静态**，档位数值唯一出处；远程键 `accuracy/move/fire/reload`，近战键 `crit/move/melee_rate/melee_dmg`。⛔ UI/测试不得写第二份数字 |
| `focus_active()` / `focus_left()` / `focus_cd_left()` / `focus_ranged_mode()` | 只读访问器；HUD 技能环读 `active_skill_ratio()` |
| `WeaponHolder.focus_fire_mult` / `focus_reload_mult` / `focus_melee_rate_mult` | 由 `player._apply_loadout_stats()` **每帧**重写；⛔ 不要在别处改（技能结束靠下一帧自然归 1.0） |
| `crit_notify: Callable`（`Hitbox` / `Bullet` / `WeaponHolder`） | 只在 `is_crit` 真时 `call()`；空 `Callable()` = 不调用 = 零成本。玩家在 `weapons` 与 `melee_hitbox` 两处都要挂 |
| 精准 | 本工程无散布系统（`Q35`）⇒ 折成 `auto_aim.strength`；⛔ 不要为此新造 spread 字段 |

## §34 · 2026-10-23 · 武士契约（D-237 / D-238）

| 项 | 契约 |
|---|---|
| `CharacterData.resist_melee_pct` / `resist_ranged_pct` | 0.10 / 0.05 = 一档；二档由 `skill_tier_now() >= 2` 翻成 0.15 / 0.10（**写在 `_apply_loadout_stats()`**，⛔ 不要在测试或 UI 里改） |
| `CharacterData.rage_damage` | 0.75 = 受伤后 3s 增伤幅度；由 `WeaponHolder.rage_damage_mult` 表达，⛔ 不并进 `run_damage_mult` |
| `Hurtbox.damage_kind_resist` | `DamageKind.Kind -> 比例`；唯一写者 `PlayerController._apply_loadout_stats()`（每帧覆盖，换角色自动清空）；与 `family_damage_resist` 一起并入同一条 `apply_reduction()` |
| `DashAbility.try_strike(direction, cd_seconds, invuln, reduction)` | 斩击模式入口；斩击期间倍率恒定（invuln ⇒ 0.0，否则 `reduction`），⛔ 不要复用到普通 `try_start()` 的时间轴（`g02` 钉着老口径） |
| `DashAbility.refund_strike_cooldown(amount)` | 斩击中累积到 `_strike_refund`，`_finish()` 一次性结算；斩击外直接扣 `_cooldown` |
| `DashAbility.strike_cooldown_left()` | 斩击中返回 0（CD 尚未开始），结束后返回真实剩余 |
| `PlayerController.strike_active()` / `strike_cd_left()` / `strike_cd_total()` | 只读访问器（HUD / 测试用） |
| `DashAbility.cooldown_ratio()` | `hud.gd:319` 调这个名字 ⇒ 必须保留（别名到 `get_cooldown_ratio()`） |
| 主动技能与冲刺 | 冲刺键 = 主动技能键（`Design/02-017`：一个主动槽）；`active_skill in ["lightning", "strike"]` 时冲刺键转发给 `use_active_skill()` |

## §35 · 2026-10-23 · 主动技能 CD / 法力契约（D-238）

| 项 | 契约 |
|---|---|
| `PlayerController.LIGHTNING_CD_BASE` / `LIGHTNING_CD_UPGRADED` | 8.0 / 6.0；⛔ 不要再写单个 `LIGHTNING_CD`（已拆档，UI 用 `lightning_cd_total()` 或 `_BASE`） |
| `PlayerController.LIGHTNING_MANA_COST` | 25.0；法力不足 ⇒ `use_active_skill()` 返回 false、不进 CD、不结算 |
| 技能 CD 起点 | 统一口径：从技能**结束**开始计时。武士斩击用 `_strike_refund` + `_finish()` 结算；法师闪电瞬发，等价于从施放算 |
| 断言纪律 | CD 断言要用窗口（如 `> 7.5 and <= 8.0`），⛔ 不用 `is_equal_approx(8.0)`（施放到断言之间已过几帧） |

## §36 · 2026-10-23 · 法师被动契约（D-244）

| 项 | 契约 |
|---|---|
| `CharacterData.mana_boost_fire / mana_boost_reload / mana_drain_per_sec` | 只存**升前一档**（0.05 / 0.10 / 20.0） |
| `CharacterData.MANA_T2_FIRE_MULT / MANA_T2_RELOAD_MULT / MANA_T2_DRAIN_MULT` | 升后系数（2.0 / 2.0 / 0.5），⛔ 不要在播放处再乘一遍 |
| `CharacterData.MANA_REGEN_BONUS_T1 / _T2` | 持法术武器时的回蓝加成（0.15 / 0.25） |
| `PlayerController.mana_boost_values()` | 唯一出口 `{fire, reload, drain}`；⛔ UI/测试不要自己按档乘 |
| `PlayerController.mana_regen_bonus()` | 当前档位回蓝加成；`mana_regen_rate()` 里 `base * (1 + bonus)` |
| ⛔ | 已删除 `STAFF_MANA_REGEN_MULT`（`D-243` 自定 1.5 倍）—— 旧的引用一律视为过期 |

## §37 · 2026-10-23 · 武器特效倍率契约（D-245 秘术能量）

| 项 | 契约 |
|---|---|
| `WeaponLibrary` 注册 | 新增武器要**两处**都改：`all_ids()` 与 `create()` 的 `match`；数值占位时按既有惯例在 `all_ids()` 注释里标「待设计定」 |
| `Bullet.hit_multiplier_fn: Callable` | 命中那一刻取值的**额外倍率**；在装备倍率之后乘；空 `Callable` = 零行为变化。⛔ 不要并进 `damage_multiplier_fn`（归因不同） |
| 注入方 | `WeaponHolder.hit_multiplier_fn`，由 `PlayerController._apply_loadout_stats()` **每帧**重写；⛔ 不要在换枪处另写清理分支（每帧重写已经保证下一帧失效） |
| 连击口径 | 含本次命中：第 n 次连续命中同一目标 ⇒ n=1,2 为 ×1，n≥3 该下 ×2 并清零；目标实例 id 变则从 1 重数；打空（无命中回调）不打断 |
| 现状 | 只有 `arcane_launcher` 注入；其他武器没有这条（⛔ 不要做成通用规则） |

## §38 · 2026-10-23 · 武器品质契约（D-246）

| 项 | 契约 |
| --- | --- |
| `WeaponData.quality` | `int`，0..3 = 粗糙/普通/精良/高端；⛔ 不要和 `EquipmentData.rarity`（6 档）混用，两者互不相干 |
| `WeaponLibrary.QUALITY_NAMES` / `QUALITY_DAMAGE_MULT` / `QUALITY_CAP` | 唯一的档位与倍率来源；UI/测试都读它，⛔ 不写第二份 |
| `WeaponLibrary.quality_name(q)` / `quality_mult(q)` | 越界自动夹取（9 ⇒ 高端、-1 ⇒ 粗糙） |
| 伤害入口 | 近战：`PlayerController.melee_damage_of()` 内乘 `quality_mult(w.quality)`；远程：`WeaponHolder._fire_gun()` 把 `quality_mult` 折进 `ranged_damage_mult`（`spawn_fan` / `spawn` 两处）。⛔ 禁止改 `WeaponData.damage` 本体（共享资源，会污染同名武器） |
| `GameController.try_upgrade_weapon(slot_index)` | 品质升级**唯一入口**；`slot_index` 只认 `SlotIds.WEAPON`（2 槽）；返回 `{ok, reason, shortfall, display_name, quality}`；reason ∈ `invalid / empty / maxed / gold`；失败分支一分钱不扣 |
| `GameController.weapon_upgrade_cost()` / `weapon_in_slot(i)` | 给界面用的只读口；⛔ 界面不要直接摸 `player.weapons.weapons[]` |
| `Economy.WEAPON_UPGRADE_GOLD_BASE` | 25；`weapon_upgrade_gold(stage) = scale(25, stage)`。改价只改这里 |
| 旧 `GameController.try_upgrade()` | 薄转发到 `try_upgrade_weapon()`，只为不打断老调用点；⛔ 不要往后加规则 |
| 纪律 | 界面只 `pressed` → `host.try_upgrade_weapon()`；按钮 `disabled` 在建界面那一刻算 ⇒ 测试改状态后要 `rebuild()` 或先摆状态再开界面 |

## §39 · 2026-10-23 · 近战伤害增幅契约（D-247）

| 项 | 契约 |
|---|---|
| `WeaponLibrary` 新武器 | 必须**同时**加 `all_ids()` 与 `create()` 的 `match` 分支（少一处 = 武器存在但拿不到） |
| `PlayerController.melee_amp()` | 当前增幅（0.0 ~ 1.0），只读；⛔ 不要在 UI 里重算 |
| 层数来源 | 只在 `_melee_multiplier_for()` 里加：`_melee_amp = minf(1.0, _melee_amp + 0.01)`，**先加再乘** ⇒ 本次命中即生效 |
| 倍率合成 | `mult *= 1.0 + _melee_amp`，与 `run_melee_damage_mult` / 怒 / 聚精会神 / 装备**相乘**（各自独立字段，⛔ 不合并） |
| 生效范围 | 仅 `current_weapon().id == "training_wood"`；⛔ 不做成通用规则；换武器后已叠层数**保留**到本局结束 |
| 不计层 | 会心一击斩击（`_strike_hit_scan` 直接 `hurtbox.receive_hit`，不经 hitbox 回调） |
| 清零 | `reset_run_bonuses()`（开新局 / 重开本局） |
| 测试纪律 | 断言前必须清掉其它倍率通道（`_rage_left`、`_focus_left/_focus_cd`、`run_melee_damage_mult`、`weapons.run/gear/rage_damage_mult`、`damage_vs_goblin_mult`），否则量到的是乘积 |

## §40 · 2026-10-23 · 法力代价与追踪弹契约（D-248）

| 项 | 契约 |
|---|---|
| `WeaponData.mana_cost` | 每次**开火**扣的法力；0 = 不耗蓝。⛔ 不要当成“每颗子弹”（三发也只扣一次） |
| `WeaponHolder.attack_cost_cb` | `(cost: int) -> bool`，**判满 + 扣费一次完成**；空 Callable = 不检查（敌方/未注入场景放行）；每帧由 `PlayerController._apply_loadout_stats()` 重写 |
| 扣费时机 | `_fire_gun()` 开头（**真生成弹体**那一步）；⛔ 不要提到起手（起手可被取消/打断 ⇒ 会扣了蓝却没开火） |
| `PlayerController._spend_attack_mana(cost)` | 无蓝条角色或 `cost <= 0` → 直接 `true`；不够 → `false` 且不扣；够 → 扣并重置 `mana_regen_left`；⛔ 不要在别处再扣一次 |
| `WeaponData.homing_turn` / `homing_range` | 转向弧度/秒 与作用半径；0 = 不追踪。只玩家子弹使用（由 `BulletSpawner` 从武器写入） |
| `Bullet._steer_homing(delta)` | 取 group `"enemies"` 最近目标，跳过 `is_targetable() == false`；每帧转向封顶 `homing_turn * delta`，转完同步 `rotation`；⛔ 不要碰撞与寿命逻辑 |
| 新武器注册三件套 | `WeaponLibrary.all_ids()` + `create()` 分支 + `PlayerController.HELD_TEXTURE_CANDIDATES`（少一件就是“永远拿不到”或“手里空着”） |

## §41 · 2026-10-23 · 掉落池与掉落品质契约（D-249）

| 项 | 契约 |
|---|---|
| `WeaponLibrary.STAGE1_DROP_IDS` | 第 1 关的四个武器 id，顺序即展示顺序 |
| `WeaponLibrary.drop_ids_for_stage(stage)` | `stage <= 1` ⇒ `STAGE1_DROP_IDS` 的副本；其它关 ⇒ `all_ids()`（未设计，⛔ 不要在这里写 `if stage == 2`） |
| `WeaponLibrary.DROP_QUALITY_MIN/MAX` | 1 / 2；⛔ 不要在图鉴/UI 里再抄一份区间 |
| `WeaponLibrary.roll_drop_quality(rng)` | 掉落品质的**唯一**入口；`rng == null` 时返回 `DROP_QUALITY_MIN` |
| 掉落地（`_spawn_loot()` 武器分支、`open_chest()`） | 生成武器后必须写 `quality = roll_drop_quality(rng)`；商店与 F12 房间**不掷档**（Q46） |
| 池子消费点 | `GameController._random_weapon_id()` 读 `drop_ids_for_stage(current_stage())`；⛔ F12 开发者房间继续读 `all_ids()`（要摆全量） |
| 新增一把掉落武器 | 三件套：`all_ids()` + `create()` 分支 + `HELD_TEXTURE_CANDIDATES`；图标路径由 `icon_weapon_<id>.png` 拼出 ⇒ 文件名必须与 id 一致 |

## §42 · 2026-10-23 · Boss 转场契约（D-250）

| 项 | 契约 |
|---|---|
| `Interactable.Kind.PORTAL` | 枚举值 **5**（追加在 `ALTAR` 之后）；⛔ 不得重排已有 0..4（`.tscn`/测试钉值） |
| `GameController._has_ground_loot()` | 只扫本房间 `entities` 下的 `ItemPickup` / `WeaponPickup`；⛔ 不要用全局组（会数到别的容器的残留） |
| `GameController._advance_or_finish()` | **唯一**出口；⛔ 不要在 `_on_boss_died()` 或 PORTAL 分支里各写一份 stage/settle 判断 |
| `GameController.boss_advance_pending()` / `boss_portal` | 只读测试钩子：等 F 期间为 true / 传送门节点 |
| `_use_interactable(PORTAL)` | 与玩家按 F 同一条入口；清 `_boss_advance_pending` 后转场 |
| 测试纪律 | ⛔ 不要用 `try_pickup()` 触发传送门（会先去捡最近战利品）⇒ 直接 `_use_interactable(boss_portal)` |
| `_build_room()` | 每次建房开头复位 `_boss_advance_pending = false` / `boss_portal = null`（传送门随 `entities` 清场一起消失） |

## §43 · 2026-10-23 · 三选一卡片契约（D-251）

| 项 | 契约 |
| --- | --- |
| 卡几何 | `_card_rect(i)` 唯一出处：184×200、间距 20、整排居中（`UiKit.VIEW.x` 640 ⇒ x0 = 24）。⛔ 不要在各处另算坐标 |
| 档位配色 | `_tier_frame_color(tier, side)` / `_tier_text_color(tier)` 是唯一出处；`tier >= 2` = 棱彩（四边异色）、`1` = 黄金、其余 = 白银。⛔ 不许在卡片代码里写死颜色 |
| 卡片按钮 | 名字必须是 `Card%d`：测试 `g16::_option_button_count()` 按这个前缀数候选。改成别的名字 = 测试数到 0 个候选（假红） |
| 焦点反馈 | 边框提亮由 `_set_card_focus()` 统一改 `_frames[i][side].color`；⛔ 不要用 `Button` 自带焦点样式（已全部换成 `StyleBoxEmpty`） |
| 文案分层 | 序号+档位名 / 类别 / 强化名 / 描述四行，描述 `AUTOWRAP_ARBITRARY`；⛔ 描述不要写数值以外的机制说明（那是 `D-241` 大厅文案的职责） |
| 键位 | 1/2/3 选、R 刷新、G 兜底、Esc 不关闭 —— 与 `D-196` / `D-200` 一致，本轮未改 |
| 加档位 | 新档位（如有）只改两张颜色表 + `tier_name` 文案来源；⛔ 不要改卡片数量（三选一是 `E5` 的硬规则） |

## §44 · 2026-10-23 · 初始武器契约（D-252）

| 项 | 契约 |
| --- | --- |
| 唯一真相源 | `CharacterData.base_weapon_id`。改某角色的开局武器 = 只改它的工厂函数（`_ranger()` / `_samurai()` / `_mage()`） |
| 读取面 | 大厅面板：`lobby._starter_weapon_name()`；开局：`game.gd::_equip_prototype_weapons()` 读 `base_weapon_id` |
| ⛔ 禁止 | 再让 `SaveData.starter_weapons` 参与决策（字段只为旧档可读保留）；面板显示**不得**自行查武器表拼名字 |
| 加新角色 | 只要在工厂里写 `c.base_weapon_id = "<id>"`，面板与本局自动一致；武器必须在 `WeaponLibrary.all_ids()` 里，否则面板会退回显示 id |
| 迁移 | `_apply_starter_weapon()` 在每个新局入口把残留的 `starter_weapons` 清空并落盘（一次性） |

## §45 · 2026-10-24 · 装备基础属性 / 弓持握契约（D-253 / D-254）

| 项 | 契约 |
|---|---|
| `EquipmentData.STAT_POOLS` | 每个部位的第 1 项**必须**是 `defense`（基础属性）；第 2~3 项只作词条候选。⛔ 不要把别的属性放回第 1 项（面板上玩家就看不到基础属性了） |
| `defense` 语义 | 1 点 = 1% 减伤，与 `damage_reduction_percent` **相加**后进同一条链。⛔ 不要另开乘法通道（会绕过 `DamageKind.apply_reduction()` 的小数池） |
| 显示 | 只能经 `EquipmentData.stat_text(id, value)` / `stat_summary()`；测试夹具要某条具体属性时**自己钉** `item.base_stats = {...}` |
| `PlayerController.held_anchor_for(id)` / `held_rotation_for(id)` | 手持武器的挂点/基准朝向**唯一出处**；新增需要特殊握法的武器只加表项，⛔ 不要在各调用点写 `if id == "bow"` |
| 默认挂点 | `HELD_ANCHOR = (-8,-4)`、默认朝向 0 —— 刀/枪/矛/法杖都按它对齐，⛔ 不要改 |
| 蓄力进入闸门 | `_tick_charge()` 里只判 `can_fire_ammo()`（**不**判 `_cooldown`）：冷却里按扳机必须能开始蓄力；释放时的 `_cooldown = fire_interval - charge_time` 是节奏唯一出处 |
| `WeaponHolder.cooldown_left()` | 只读，射速闸门剩余秒数（测试/HUD 用） |

## §46 · 2026-10-24 · 武器品质显示契约（D-255）

| 项 | 契约 |
|---|------|
| `WeaponLibrary.display_full(w: WeaponData) -> String` | 带品质的唯一显示名：`quality > 0` ⇒ `"名字（品质名）"`；`quality == 0` ⇒ 纯名字；`w == null` ⇒ `""`。⛔ 不要在 UI 里自己拼 `（%s）` |
| 哪些地方必须用它 | 地面武器标签、拾取提示、宝箱提示与结果、背包面板武器标题、暂停菜单当前武器 |
| 哪些地方⛔不要用 | HUD 右下圆圈（位置小、会溢出，且测试钉着纯名字）；商店货架（商店只卖装备与血药，没有武器） |
| 新增掉落展示位 | 直接调用 `display_full()`，⛔ 不要读 `w.quality` 自己拼字符串（品质名表只有 `QUALITY_NAMES` 一处） |

## §47 · 2026-10-24 · 背包悬停 / 属性行契约（D-256）

| 项 | 契约 |
| --- | --- |
| 武器属性行 | 唯一出处 `WeaponLibrary.stat_lines(w) -> Array[String]`；首行必须是 `display_full(w)`（带品质）；⛔ UI 里不要自己拼伤害/弹匣数字 |
| 装备提示行 | 唯一出处 `EquipmentData.tooltip_lines() -> Array[String]`；属性名走 `stat_text()`，⛔ 不要硬写英文 id |
| 武器槽读取 | ⛔ 不要用 `Loadout.get_slot(slot_id)` 读武器（恒 null，武器委托给 `WeaponHolder`）；用 `SlotIds.WEAPON.find(slot_id)` 去 `loadout.weapons.weapons[idx]` |
| 悬停接线 | 装备格 `mouse_entered.connect(_hover_slot.bind(slot_id))`、背包格 `connect(_hover_bag.bind(i))`、两者 `mouse_exited.connect(_hide_tip)`；⛔ 不要改成 `gui_input` 里判坐标（按钮已经把事件吃掉） |
| 提示框属性 | 必须 `MOUSE_FILTER_IGNORE`（否则 `mouse_exited` 自我触发 ⇒ 闪烁）；必须在 `_build()` **最后**建（盖住格子与拖拽层） |
| 跟随 | 位置只能由 `_follow_tip()` 算（鼠标 +14/12，夹在 2..VIEW−size−2）；⛔ 不要在 `_show_tip()` 之外写位置 |
| 只读性 | 悬停不得改变 `selected` / `selected_pane` / 背包 / 装备状态（拾取与装备只走点击与 F） |
| 新增可悬停区域 | 一律复用 `_show_tip(lines)` / `_hide_tip()`，⛔ 不要新建第二个 Panel |

## §48 · 2026-10-24 · 武器品质契约（D-257 修订 D-246）

| 项 | 契约 |
|---|---|
| 档位 | **只有三档**：0 = 普通 / 1 = 精良 / 2 = 高端。⛔ 没有「粗糙」，不要把四档老口径当真值 |
| 唯一出处 | `WeaponLibrary.QUALITY_NAMES` / `QUALITY_DAMAGE_MULT` / `QUALITY_CAP` —— UI、掉落、升级、测试全部读这里，⛔ 不要在别处写死中文档名或倍率 |
| 倍率 | `[1.00, 1.20, 1.50]`，只乘伤害（近战 `melee_damage_of()`、远程开火点）；⛔ 不改 `WeaponData.damage` 本体 |
| 长度一致 | 三个常量必须同长/同界：`QUALITY_NAMES.size() == QUALITY_DAMAGE_MULT.size()` 且 `QUALITY_CAP == QUALITY_NAMES.size() - 1`（不一致 ⇒ `quality_mult()` 静默 clamp，伤害不生效且不报错） |
| 掉落区间 | `DROP_QUALITY_MIN = 0` / `DROP_QUALITY_MAX = 1`，唯一掷档入口 `WeaponLibrary.roll_drop_quality(rng)`；⛔ 商店与 F12 房间不掷（仍 0 = 普通） |
| 显示 | `WeaponLibrary.display_full(w)`：`quality == 0` 返回原名字，否则 `"名字（档名）"`（`D-255`，⛔ 不要在 UI 里另拼） |
| 升级 | `GameController.try_upgrade_weapon(slot)` 是唯一入口，一次置 `QUALITY_CAP`；失败不改金币、不改品质 |
| 测试纪律 | 档名是中文硬编码在断言里 ⇒ 改档位必须全局搜「普通 / 精良 / 高端」逐条核对（`g07` / `g10` / `g14` 各有用例） |

## §49 · 2026-10-24 · 武器品质档位契约（D-258）

| 项 | 契约 |
|---|---|
| 档位表 | 唯一出处 `WeaponLibrary.QUALITY_NAMES` / `QUALITY_DAMAGE_MULT`，⛔ 别在 UI 里另写档名或倍率 |
| 长度一致 | `QUALITY_NAMES.size() == QUALITY_DAMAGE_MULT.size() == QUALITY_CAP + 1`；不一致时 `quality_mult()` 会静默夹到数组末尾（"升了档但伤害没变"且不报错） |
| 两个上限 | `QUALITY_CAP` = 表上限（神话）；`FORGE_MAX_QUALITY` = 铁匠能升到的档（高端）。⛔ 禁止合并 |
| 新增来源 | 以后给史诗以上设计掉落/Boss/宝箱时，只改 `drop_ids_for_stage()` 的掷档区间与相应权重；铁匠上限不动 |
| 显示 | 名字后缀走 `display_full()`，quality 0 不加后缀（`D-255`） |

## §50 · 2026-10-24 · 剩余属性契约（D-259）

| 项 | 契约 |
|---|---|
| `LootLibrary.roll_rarity_at_stage(kind, stage, rng, luck := 0.0)` | 尾参 `luck` 单位 = 百分点；**只在 > 0 时多掷一次** ⇒ 调用方传 0.0 必须保持旧序列（⛔ 不要无条件 `randf()`） |
| `GameController._loot_luck()` | 唯一取幸运的地方（读 `player.luck_percent`）；新掉落点必须传它，⛔ 不要在别处再算一份 |
| `WeaponHolder.gear_accuracy_percent` | 单位百分点，每帧由 `PlayerController._apply_loadout_stats()` 写；⛔ 并入 `fire_rate_mult` 之类的其它通道 |
| `WeaponHolder._effective_spread()` | 精度口径 = 设置倍率 **+** 装备精准（加法），结果只除一次散布 |
| `GameController._pickup_radius(base)` | 所有地面物半径必须过它（含 `WeaponPickup` / `ItemPickup` / 掉落装备）；⛔ 直接写 `PICKUP_RADIUS` 会让拾取范围词条失效且判定圈与画圈分离 |
| `PlayerController.pickup_radius_percent` / `luck_percent` | 只读快照，每帧重写；⛔ 别在业务代码里改 |
| `PlayerController.max_mana_for_level()` / `mana_regen_rate()` | 装备加成以**固定点数**加在最后；⛔ 别把法力回复并进法杖倍率（那是对"基础回蓝"的乘算） |
| 测试纪律 | 统计类断言（幸运/档位）只能比均值或分布；逐抽对比会因随机流错位假红 |

## §51 · 2026-10-24 · 精英词条契约（D-260）

| 项 | 契约 |
| --- | --- |
| `EnemyBase.elite_trait: int` | 0 狂怒 / 1 铁甲 / 2 疾风 / −1 非精英。**只存下标**，⛔ 不要在敌人脚本里再写一份倍率（两处必然漂移） |
| `GameController.ELITE_TRAIT_NAMES` | 词条名的唯一出处（播报、测试都读它），加词条只改这里 + `_apply_elite_trait()` 的 `match` |
| `_elite_trait_index()` | 必须**纯函数**：同 `run_seed / run_stage / room_index` ⇒ 同结果，且⛔ 不调 `rng`（会改变掩体/波次取数顺序） |
| 选法 | ⛔ 不要用 `hash(字符串) % n`：GDScript 字符串哈希是 `h*33+c`，33 与 3/11 等因子会让高位数字失去作用（实测 40 个种子全同一条） |
| `_apply_elite_trait(enemy, t)` | 第二层加成，只动既有出口（`move_speed` / `attack_cooldown` / `health.max_health` / `hurtbox.damage_reduction_percent`）；⛔ 不新开伤害通道、不改 `base_tint` |
| 血量 | 改完 `health.max_health` 必须 `health.reset()`，否则当前血量与上限脱节 |
| 出手间隔 | 只走 `_scale_enemy_attack_cooldown()`（`get("attack_cooldown")` 为空则跳过），⛔ 不要在词条里逐敌型分支 |
| 房间播报 | 播报发生在 `_build_room()`，词条必须在同一处先选出并缓存 `_elite_trait`（`_apply_elite()` 在刷怪时才跑，那时播报已经过去） |

## §52 · 2026-10-24 · 大厅详情正文滚动 + 文案分隔符契约（D-261）

| 项 | 契约 |
|---|---|
| 正文容器 | 必须是 `ScrollContainer`（名 `DetailScroll`）包一条名为 `DetailText` 的 `VBoxContainer`；⛔ 不要把 VBox 直接挂在大厅节点上（长文案会被裁掉） |
| 滚动方向 | 纵向 `SCROLL_MODE_AUTO`、横向 `SCROLL_MODE_DISABLED`；⛔ 不要开横向滚动（中文会自动换行，横向滚只会出现抖动） |
| 宽度 | `DetailText.custom_minimum_size.x = nw - 12`（减掉滚动条宽度）⇒ 才能正确换行 |
| 展示文案分隔符 | 一律用「、」，⛔ 不用 ` / `；**只改字符串字面量**，⛔ 不要对整文件做 ` / ` → 「、」替换（会打到 `float(a) / float(b)` 这类真除法，直接 parse error） |
| 测试查找 | 嵌套后用 `find_child("DetailText", true, false)`；⛔ `get_node_or_null` 只认直接子节点 |
| 「可滚动」判据 | 断言 `get_v_scroll_bar().max_value > size.y`；⛔ 只断言容器存在 = 假绿 |
| 键盘 | 面板按钮焦点不变，翻页只走滚轮；⛔ 不要抢上下键 |

## §53 · 2026-10-24 · 面板文案「当前档」契约（D-263）

| 项 | 契约 |
|---|---|
| 数据类 | `CharacterData.trait_lines(tier := 1)`：档位由**调用方**传入（数据类读不到存档，⛔ 不要在里面读 `App.save_data()`） |
| 档位口径 | 唯一表达式 `App.save_data().character_level(id) >= MetaProgress.MAX_LEVEL` ⇒ 2 / 否则 1；`lobby._tier_of(id)` 是 UI 侧唯一入口 |
| 文案 | ⛔ 禁止出现「升前/升后」「A、B」两档并列；只写当前档的数值。要看升级收益，写在**升级/解锁那一下的提示**里，不写在常驻面板 |
| 数值来源 | 一档/二档数值只能从 `PlayerController`（`LIGHTNING_CD_*`、`FOCUS_CD_*`、`focus_values_for`、`STRIKE_*`）与 `CharacterData`（`MANA_*`、`mana_boost_*`）取，⛔ UI 里不写第二份字面量 |
| 测试 | 一档/二档各断言一条「耗 20 点每秒」/「耗 10 点每秒」；⛔ 不要用宽泛的「、+」模式匹配判断"有没有并列"，要直接查 `"升后"` 之类特征串 |
| 滚动断言 | 验滚动能力时**临时插长文本**再量 `get_v_scroll_bar().max_value > size.y`；⛔ 不要依赖某段文案恰好超屏（文案变短会假红） |

## §54 · 2026-10-24 · 皮肤选择屏契约（D-264）

| 项 | 契约 |
|---|---|
| 入口 | 大厅「皮肤」按钮 ⇒ `App.goto_skins()`；⛔ 不要再挂 `_cycle_skin()`（盲轮换已废弃） |
| 角色上下文 | 读 `App.selected_character_id`；进屏前由 `lobby._open_skins(id)` 写入 |
| 列表 | `Skins.for_character(char_id)` 全量，含默认外观；⛔ 不要自己过滤掉未拥有的（玩家需要看到可抽物） |
| 头像 | `Skins.portrait_path(sid)` + `AtlasTexture(region = HEAD_REGION)`；⛔ 不拼 `portrait_<id>.png` |
| 换皮肤唯一出口 | `save.equipped_skins[StringName(char)] = sid` + `App.persist_save()`；⛔ 本屏不许 `owned_skins.append`、不许扣 `premium_currency` |
| 可点条件 | `owned_skins.has(sid) or sid == Skins.base_of(char)`；其余禁用并写「抽奖获取」 |
| 返回 | `_on_back()` ⇒ `App.goto_lobby()` |
| 场景 | `res://scenes/skin_screen.tscn` 必须存在（`App.goto` 走场景路径，缺场景是黑屏不报错） |
| 测试句柄 | 卡片按钮名 `Skin_<skin_id>`（g03 用它点）、头像节点名 `SkinArt_<skin_id>` |

## §55 · 2026-10-24 · 局外等级升级契约（D-265）

| 项 | 契约 |
|---|---|
| 价格 | `MetaProgress.level_cost(level) -> int` 是唯一出处（`100 × level`，满级 −1）；⛔ UI / 测试不许自己乘 |
| 扣钱 | 唯一入口 `App.try_upgrade_character_level(char_id) -> {ok, reason, shortfall, level, cost}`；`reason ∈ "" / "maxed" / "currency"`；⛔ 别在 UI 里 `premium_currency -=` |
| 生效时机 | 立刻写 `character_levels` + `persist_save()`，但只在 `_start_run()` 的 `_apply_meta_progress()` 里体现；⛔ 大厅不改玩家属性 |
| 角色表 | 每个可选角色必须在 `MetaProgress.TABLE` 有 1..4 行，否则升级白花钱；新增角色时同步补 |
| UI | 按钮文字随等级/价格变，测试按名字前缀 `Detail_升级` 找（⛔ 别钉完整文字） |

## §56 · 2026-10-24 · 武器统计 / 收藏室详情契约（D-266）

| 项 | 契约 |
|---|---|
| 存档字段 | `SaveData.weapon_stats: Dictionary`，形状 `{武器 id(String): {"acquired": int, "clears": int, "kills": int}}`；⛔ 不要新增第二份统计字典 |
| 读写入口 | 读 `SaveData.weapon_stat(id)`（总返回三项 int）；写 `SaveData.bump_weapon_stat(id, key, n=1)`（只会加、未知 key 打 warning）。⛔ UI 不要直接改 `weapon_stats` 里的字典 |
| 获取计数点 | `game.gd::pick_up()`、`game.gd::try_open_chest()`（⛔ 开局自带武器不算；⛔ 商店购买也不算——商店不卖武器） |
| 通关计数点 | `_finish_run(won = true)`，把当前持有武器（`player.weapons.weapons[]` 非空槽）各 +1，同 id 去重 |
| 击杀计数点 | `_on_enemy_died()` 开头按 `player.current_weapon()` 记 —— 这是**近似口径**（切枪后到点的子弹算新枪），要精确必须给 `Hitbox`/`Bullet` 加来源武器 id 字段 |
| 落盘时机 | `acquired` 立即 `App.persist_save()`；`kills`/`clears` 跟本局结算一起落盘（逐次存盘会卡） |
| 收藏室网格 | 只许「图标 + 名字」；⛔ 不要在格子里画数值（20 把会溢出屏幕）；点击入口按钮名必须是 `WeaponCell_<id>` |
| 详情页 | 属性行唯一来源 `WeaponLibrary.stat_lines(w)`；三项统计读 `weapon_stat()`；卡片节点名 `WeaponDetail`、关闭按钮 `WeaponDetailClose`（测试句柄） |
| 返回键 | `_on_back()` 必须先关详情再回大厅（`detail_open()` 为真时只关详情） |
| 只读原则 | 收藏室不扣钱、不改存档、不影响下一局（本屏只"看账本"） |

## §57 · 2026-10-24 · 三选一开局保护契约（D-267）

| 项 | 契约 |
| --- | --- |
| 保护时长 | 唯一出处 `UpgradeScreen.ARM_DELAY`（0.5s）；⛔ 不要在别处写第二份秒数 |
| 判定 | `armed()` = `_arm_left <= 0.0`；⛔ 不要用 `Time.get_ticks_msec()` 自算（暂停/时间缩放会歪） |
| 出口 | 选中 / 刷新 / 金币兜底三条**必须**走 `_pick()` / `_request_refresh()` / `_request_fallback()`；⛔ 不许在 `pressed` 回调里直接 `emit` |
| 键盘 | `_unhandled_input()` 在保护期内对这五个键 `accept_event()` 并 return；⛔ 不许"不处理让它往下传" |
| 焦点 | `_focus_first()` 只在保护解除时调用（`_ready()` 里不许调）；否则键盘 Enter 会绕过保护 |
| 计时载体 | 依赖 `upgrade_layer.process_mode = PROCESS_MODE_ALWAYS`（`D-196`）；⛔ 别把层改成暂停态，否则保护永不结束（静默死锁） |
| 刷新 | `refresh_view()` 不重置保护期 |
| 测试句柄 | `armed()` / `arm_left()` 只读；`g15::_test_arm_delay()` 用它们钉住"保护期真的在、且会解除" |

## §58 · 2026-10-24 · 背包武器槽图标契约（D-268）

| 项 | 契约 |
|---|---|
| 取件 | 武器槽只能经 `InventoryScreen._weapon_in_slot(slot_id)` 取；⛔ 不许 `loadout.get_slot()` 取武器（永远 null，会静默画成空框） |
| 图标 | 只用 `WeaponPickup.icon_for(String(weapon.id))`；⛔ 不许自己拼 `icon_weapon_<id>.png` 路径（皮肤/改名时只改一处） |
| 节点 | 名字固定 `SlotWeaponIcon`（测试句柄），必须是 `TextureRect` + `MOUSE_FILTER_IGNORE`；⛔ 不许吃掉格子的点击 |
| 缩放 | `EXPAND_IGNORE_SIZE` + `STRETCH_KEEP_ASPECT_CENTERED`，1:1 不插值；⛔ 不许按格子大小拉伸像素图 |
| 空槽 | 没有武器就**不创建**图标节点（不是隐藏）；空槽仍按槽位类别画边框（武器槽金色） |
| 装备/消耗品 | 仍走 `UiKit.item_face(item)`；⛔ 不要把两套图标逻辑合并成"有 icon 用 icon"（`EquipmentData.icon` 与武器图标表语义不同） |

## §59 · 2026-10-24 · 不可用武器折算契约（D-269）

| 项 | 契约 |
|---|---|
| 判据 | `CharacterData.cannot_wield(weapon) -> bool` 是唯一判据：`null` ⇒ true；`is_magic and not can_use_magic()` ⇒ true；否则 `not can_use(weapon)`。⛔ 任何地方都不许再写 `is_magic and not has_mana` |
| 金额 | 只从 `Economy.weapon_salvage_gold(quality, stage)` 取（`10 + 6 × 品质` × 关卡系数）；关卡内取用走 `GameController._weapon_salvage_gold(w)`。⛔ 别在调用点算第二份 |
| 落地形态 | 折算结果一律是**金币拾取物**（`ItemPickup.LootKind.GOLD`），走 `_spawn_salvage_gold()`，与普通金币共用拾取半径 |
| 地面掉落 | 拿不了 ⇒ 折算 + `continue`，⛔ 不要生成 `WeaponPickup`（否则会留下永远捡不起来的武器） |
| 奖励箱 | 拿不了 ⇒ `converted = true`：金币进本局 `run_gold`、武器槽不动、装备照发；返回值新增 `"converted"` / `"gold"`，⛔ 不要退回 `reason = "character"` 整箱拒绝 |
| 统计 | 折算掉的武器**不** `bump_weapon_stat(..., "acquired")`（没进包的东西不算获取） |
| 保持不动 | `pick_up()` 的拒绝行为不变（玩家主动去捡用不了的武器仍提示 + 留在原地），那属于玩家选择 |
| 测试 | `g10_wiring_loot::_test_weapon_salvage()`；丢武器做地面断言时 ⛔ 不要用 `kind = "ranged"`（第 1 关池含祭祀法杖，会被折算） |

## §60 · 2026-10-24 · HUD 资源 / 经验契约（D-270）

| 项 | 契约 |
|---|---|
| `GameHud.exp_bar_rect()` | 经验条矩形唯一出处；必须与 `hp_bar_rect()` 同 `x`、同宽、且在它**上方**（`end.y <= hp_bar_rect().position.y`）。⛔ 别在别处算坐标 |
| `GameHud.gold_text_pos()` / `materials_text_pos()` / `gold_gain_pos()` / `materials_gain_pos()` | 右上角四个锚点唯一出处；金币计数右缘 = `VIEW.x - MARGIN`；材料在金币左；`+N` 在对应计数左侧、同 `y` |
| `GameHud.update_run_stats(gold, materials, run_level, run_exp, run_exp_need, meta_level)` | 唯一写入口。HUD **只读**：⛔ 不要在 HUD 里持有 `RunUpgrades` / `SaveData` / `run_gold` 副本 |
| `GameController._sync_run_stats()` | 每帧在 `_process()` 调一次（`_tick_auto_pickups()` 之后）；新资源字段要显示时**在这里加**，⛔ 别让 UI 自己去翻 `run_*` |
| `GameController.run_stats_snapshot() -> Dictionary` | 键固定 `gold / materials / level / exp / exp_need / meta_level`；背包等界面通过 `stats_provider` **每帧重问**（背包开着时自动拾取仍在跑） |
| `GameHud.show_gain_gold(n)` / `show_gain_material(n)` | 「获得资源」唯一反馈入口（用户 2026-10-24：不要屏幕中间提示）。⛔ 同一个 `+N` 不做队列堆叠：连续获得只刷新当前一条。非资源获得（铁匠/老虎机/祭坛）仍用 `show_message()` |
| 经验条填充 | 只走 `bar_fill(rect, ratio)`：条宽恒定、只改填充。⛔ 不要用改 rect 宽度表达进度（会让条变长） |
| 测试纪律 | 几何只断言 `GameHud` 的静态函数与**相对**关系；⛔ 别钉绝对 `y`（本轮整列下移就没动断言）|

## §61 · 2026-10-24 · 下一档预览契约（D-271）

| 项 | 契约 |
|---|---|
| 开关 | `scripts/ui/lobby.gd` 成员 `_show_next`（纯 UI 态，⛔ 不写存档）；`_close_detail()` 必须复位 |
| 按钮 | 名 `Detail_下一档预览`，`flat` 小字；折叠「▸ 下一档预览（局外等级 / 技能）」/ 展开「▾ 收起下一档预览」 |
| 文案唯一出处 | 局外等级 ← `MetaProgress.level_up_bonus()` + `MetaProgress.describe()`；技能 ← `trait_lines()` 差集 + `_skill_text(data, 2)`。⛔ 预览里不另写数字 |
| 满级/满档 | 局外满级写「已满级（Lv.%d）」；技能已二档写「已是满档」——不要留空行让玩家猜 |
| 滚动 | 展开后必须把 `DetailScroll` 拉到底（`set_deferred("scroll_vertical", 100000)`），否则看起来没反应 |
| 两档模式 | 详细档与「简略」档都挂预览条；「简略档不写数值」只约束默认折叠态，⛔ 不要因为简略档就删掉预览 |
| 不新开界面 | 局外升级就是这块面板里的按钮（`D-265`）⇒ 预览不另建屏幕，避免两处事实 |
| 测试 | `g03_room_save_menu::_test_next_tier_preview()`：折叠条存在 / 默认无预览数值 / 展开有「局外等级 Lv.N → N+1」与「二档技能：」/ 满级「已满级」+「已是满档」 |

## §62 · 2026-10-24 · 抽奖 / 老虎机界面契约（D-272 / D-273）

| 项 | 契约 |
| --- | --- |
| 抽奖扇区 | 只从 `Gacha.sectors()` 取（`{kind, amount, chance, label}`，`chance` 和 = 1.0）；⛔ UI 不许写死概率或金额 |
| 结果 → 扇区 | `gacha_screen._sector_index_for(out)`：`kind` 匹配，货币还比 `amount`；找不到回 0 |
| 动画时机 | **先** `App.gacha_pull()` 得结果，再算旋转角；⛔ 禁止"先转再看落点"（等于抽两次） |
| 指针 | `Pointer` 必须是独立节点；⛔ 不许作为 `Wheel` 子节点（会跟着转） |
| 基类覆写 | 子类覆写 `_process` 必须首行 `super._process(delta)`（否则 toast 永不消失）；`_on_back()` 基类为空实现，子类必须接管 |
| 老虎机入口 | 交互分派走 `GameController.open_slot_machine()`；⛔ 不许还原成直接 `play_slot_machine()` |
| 老虎机数值真相 | 押注档 / 成功率 / 上限只由 `game.gd` 的 `SLOT_BET_PERCENT` / `SLOT_SUCCESS` / `SLOT_MAX_PLAYS` 决定，界面读 `host.*`；⛔ 界面不扣钱不加钱 |
| 界面结果来源 | 读 `GameController.last_slot_result`（成功 `{played, win, bet, plays, gold, index}`，被拒 `{played:false, reason}`） |
| 叠层开/关 | `paused = true` → `CanvasLayer(layer=20, PROCESS_MODE_ALWAYS)` → **注入属性后**再 `add_child()`；关屏**先** `paused = false` 再 `queue_free()`（C25） |
| 绘制 | 只用 `_draw()` + `Palette` 颜色 + 形状（⛔ 不新造颜色、不依赖文字字形画图标）；字号只有 12/24 |

## §63 · 2026-10-24 · 角色局外经验契约（D-274）

| 项 | 契约 |
|---|---|
| 公式 | 只从 `MetaProgress.run_exp(rooms, stage, won)` 取 = `rooms×8 + max(1,stage)×20 + 通关 60`；⛔ 别在 `game.gd` 里再算一遍 |
| 需求曲线 | 只从 `MetaProgress.exp_need(level)` 取（`120 × level`，满级 −1）；要调就改 `EXP_NEED_BASE`，⛔ 别在 UI 里写 120/240/360 |
| 累加 | **唯一**入口 `SaveData.add_character_exp(id, amount) -> int`（返回升了几级）；⛔ 禁止 `character_exp[id] += n` 这种写法 |
| 读 | `SaveData.character_exp_of(id)`（满级恒 0）；UI 只读它 + `exp_need()` 拼文案 |
| 测试态 | `App.test_mode` 为真时结算**不发**角色经验（`char_exp = 0`）。新增"结算写成长"的功能必须照这个规矩加闸，否则会污染后续组的局外等级 |
| 结算展示 | `rewards["character_exp"]` / `["character_levels_gained"]` / `["character_level"]`；与账号经验（`record_run()` 的 `exp`/`level`）是两套，⛔ 别合并 |
| 与货币升级 | `D-265` 的局外货币升级仍保留（可花钱提前升），经验是"打出来"的另一条路；两条路都写同一份 `character_levels` |
| 测试 | 曲线/公式/升级/满级用纯函数直验（g17）；线上接线用源码钉子 + 大厅文案断言（g03）；⛔ 不靠"打一局结算"验经验 |

## §64 · 2026-10-24 · 奖励箱类型契约（D-275）

| 项 | 契约 |
|---|---|
| 入口 | 奖励箱只走 `GameController.try_open_chest(choice_kind: StringName)`：`&"melee"` / `&"ranged"`，界面不许自己发武器 |
| 类型判定 | `var melee := choice_kind != &"ranged"` 是唯一口径；⛔ 不许在别处再写一份 `choice_kind == "melee"` 之类的判断 |
| 抽武器 | `_random_weapon_id(melee, exclude_owned = true)`；过滤行 `if w.is_melee() != melee: continue` —— 改这里等于改所有掉落源，⚠ 想单独调某个来源请走参数，别改判据 |
| 池空 | 返回 `""` ⇒ `try_open_chest` 返回 `reason = "weapon"`；⛔ 不许跨类型兜底（宁可不发也不发错类型） |
| 界面 | `reward_screen.gd`：`Choice0` = 近战、`Choice1` = 远程；`_choose(index)` 只调 host，不碰存档/背包 |
| 测试 | `tests/groups/g23_chest_choice.gd` 钉类型（抽 id + 真按按钮）；⛔ 别用"金币变没变"当判据 —— `D-269` 折算金币也会改金币，必须看武器槽 id |
| 已知近似 | 两槽都满时，被顶掉的武器会掉在脚边（`K1 ④`），玩家可能把它当成"箱子里开出来的"；这不是类型 bug |

## §65 · 2026-10-24 · 装备合成与装配率契约（D-276）

| 项 | 契约 |
|---|---|
| 装配率 | 唯一出处 `LootLibrary.NORMAL_LOOT_CHANCE`（现 0.08）；⛔ 别在掉落调用点乘第二次 |
| 装备:武器 | `NORMAL_LOOT_EQUIPMENT_SHARE = 0.7` 保持不变（`D-63`）；要调先问 |
| 软保底 | 只走 `ArmorSet.pity_weight(set_id, slot, owned_slots)`：差 1 件 3.0、差 2 件 2.0、其余 1.0；⛔ 不要在掉落点自己写权重表 |
| 合成判定 | `slot_id` 相同 + `set_id` 相同 + `rarity` 相同 + 双方 `slot_span.size() <= 1`；⛔ 不要跨槽/跨套/跨品质合 |
| 合成上限 | 只走 `GameController._armor_rarity_cap(item)`：`min(LootLibrary.RARITY_CAP, 套装 max_rarity)`，`forged` 再 `min(ForgeLibrary.RARITY_MAX)`；⛔ 不要在别处硬写 5 或 2 |
| 触发点 | 商店 / 锻造 / 宝箱 / 地面捡起四条入包路径各调一次 `_auto_merge_armor()`；⛔ 不要在 `ItemPickup` 或掉落生成时调 |
| 合成产物 | `EquipmentData.make_armor(slot_id, rarity + 1, null, set_id)`，`forged = a.forged and b.forged`；不花钱、不掉落、不换槽、不自动装备 |
| 幂等 | `_auto_merge_armor()` 可重复调用：没有可合的就合不动（返回 0）；级联用 `while` + 上限保护 |
| 测试 | 合成用例必须覆盖「同槽同套同品质 ⇒ 合」「不同品质/不同套 ⇒ 不合」「上限卡住 ⇒ 不合」「四件级联 ⇒ 一件 r+2」 |

## §66 · 2026-10-24 · 老虎机转轮动画契约（D-277）

| 项 | 契约 |
|---|---|
| 裁切 | 滚动内容必须画在 `Reel` 的**子节点**上（`Strip`），`Reel.clip_contents = true`；⛔ 不要把滚动带画在 `Reel._draw()` 里（`clip_contents` 不裁自身绘制，会溢出格子） |
| 状态 | `Strip.scroll` 是唯一位置真相（像素）；`Reel.request_stop(sym)` 求"同余且至少再走 2 格"的落点，`Reel.tick(delta)` 是唯一推进口 |
| 停轮时机 | 三格错开（`STOP_AT`），⛔ 不要改成同时停（一起跳变像假动画） |
| 结算 | 规则层在拉杆当帧落账；`_finish_spin()` 只负责亮边/出字/解锁拉杆，⛔ 不要在动画结束时再改 `slot_plays` 或 `run_gold` |
| 随机 | UI ⛔ 不得自带随机：符号由 `last_slot_result["index"]` 推出（赢=三同，输=两同一异） |
| 交互 | `Reel` / `Strip` 必须 `MOUSE_FILTER_IGNORE`，按钮名 `LeverButton` / `CloseButton` 是测试句柄，改名要同步 `g16` |

## §67 · 2026-10-24 · 光束飞行速度契约（D-278）

| 项 | 契约 |
|---|---|
| 字段 | `LaserBeam.travel_speed: float = 0.0`。`0` = 瞬间全长（逐位等价改动前）；`> 0` = 头部飞行 px/s |
| 唯一写者 | 开火方（`EnemyMage._fire_beam()` 写 `_beam.travel_speed = beam_travel_speed`）。⛔ 别在 `LaserBeam` 里按来源类型猜速度 |
| 判定 | 只看 `live_length()` 那一段：`along ∈ [0, live_length()]`。⛔ 不许用 `beam_length()`（全长）判断——那是撞墙截断，不是"已经飞到" |
| 视觉 | 线的长度同样用 `live_length()`。⛔ 别"先画全长、再靠 alpha 遮"——玩家看到的就是判定的范围（`D-28`：判定 ≤ 视觉） |
| 首跳 | `travel_speed > 0` 时 `_next_tick` 必须推到 `range / travel_speed`，否则 t=0 打空一跳 |
| 只读出口 | `live_length()` / `travel_left()`；测试 ⛔ 别碰 `_head` |
| 玩家侧 | 不适用：玩家激光枪是普通弹丸（`WeaponData.bullet_speed`），⛔ 别把光束机制套到枪上 |
| 死神 | 保持 `travel_speed = 0`（Boss 靠转向施压）。要改成飞行就写一行，并把 `g22` 的"默认瞬间"断言改成读 `travel_left()` |

## §68 · 2026-10-24 · 小地图绘制契约（D-279）

| 项 | 契约 |
| --- | --- |
| 类型配色 | 只能用 `GameHud.room_kind_color(kind) -> Color`；⛔ 不许在别处再写一份 `if kind == ...` 的颜色表 |
| 类型记号 | 只能用 `GameHud._draw_room_mark(rect, kind, alpha)`；新增 kind 时**颜色与记号要一起加**（只加颜色在小格子里仍难分） |
| 渐隐 | 最远一列统一 `alpha × 0.62`（`_draw_room_map()` 内）；⛔ 不要给更远的节点画「?」占位（E26：不渲染） |
| 可见范围 | 列仍由 `GameController._room_map_columns()` 决定 = 当前 + 未来 2 列；⛔ HUD 不要自行往前/往后扩列 |
| 已走过 | 当前不画历史（E26 未要求）；若以后要画，必须由 game 侧把历史列表传进 `set_room_map()`，⛔ HUD 不要自己猜 |
| 内容 | 只画类型，⛔ 不画房间内容（敌人 / 宝箱内容 / 掉落） |
| 测试 | `g11_level_data` 钉「5 个 kind 颜色互不相同」与「小游戏/恶魔房不是战斗灰」；改配色要同步这里 |

## §69 · 2026-10-24 · 房图生成契约（D-280）

| 契约 | 规定 |
|---|---|
| 类型枚举 | `RoomType.Kind` **只许追加**（现有 0~6 已被 `LevelDef` 深比较与 g11/g16 钉住）；新类型必须同时进 `name_of()` / `is_combat()` / `is_safe()` |
| 生成入口 | 只有 `RoomGraph.generate(columns, rng)`；⛔ 不许在 `game.gd` / 关卡数据里各自拼图 |
| 列数 | `RoomGraph.columns_for_stage(stage)`（`4 + 大关序号`，夹 5..9）——唯一出处 |
| 边规则 | 只允许 列 k → 列 k+1，行 g−1 / g+1；⛔ 不许横向、⛔ 不许回头 |
| 剪枝 | 必须**双向**（起点正向 + 末列反向）；⛔ 只做正向会留"到不了 Boss"的死路 |
| 类型 | 末列 BOSS / 倒二列 REST / 首列 COMBAT / 中间列按权重 + 每列保底 ≥1 宝箱；恶魔房仅第 3 列起且上一列有精英 |
| 坐标 | `LevelDef.room_column` / `room_row` 由生成器写入；⛔ 不许用 `room_index / 5` 反推列号（剪枝后非线性） |
| 随机 | 只吃传入的 `rng`；⛔ 不读存档、不读全局、不写 `App` |
| 兼容 | 坐标为空 ⇒ `is_graph_level() == false` ⇒ 玩法走老线性路径（这一步就是靠它保持全绿） |
| 测试 | `g27_room_graph` 钉形状/单向/双叉/可达/类型；改生成器必须同步改断言，⛔ 别放宽到"看起来差不多" |

## §70 · 2026-10-24 · 门方向契约（D-281）

| 规则 | 说明 |
|---|---|
| 方向编号唯一出处 | `RoomGraph.EDGE_UP = 0` / `EDGE_FORWARD = 1` / `EDGE_DOWN = 2`；行偏移只读 `EDGE_ROW_DELTA`（−1 / 0 / +1），⛔ 别在 UI 或 `game.gd` 里再写一份 ±1 |
| 每间出口数 | 恰好 2 个，从三种方向里随机去掉一种；⛔ 不许生成 1 或 3 个（用户口径「只生成两种」） |
| 出口顺序 | 必须按 上→前→下 升序（`links[i]` 与 `edge_kinds[i]` 同序）。⛔ 别按随机顺序排——门位/地图左右会每局乱跳 |
| 并行数组 | `edge_kinds` 与 `links` 是并行结构：剪枝、重编号、`links_array()` 任何一处改边，必须同步改方向 |
| 不可达去向 | 图上不显示（`_room_map_columns()` 只沿 `links` 走）；⛔ 别补「问号格」 |
| 墙位映射（待接图） | 上墙 = 楼梯（行−1）、右墙 = 门（同行）、下墙 = 隧道（行+1）；`_build_walls()` 目前只开右墙 |
| 测试 | `g27_room_graph`：方向互不相同 / 升序 / 方向与行号一致；列内房间数按数据问，⛔ 不写死 5 或 4 |

## §71 · 2026-10-24 · 房图关卡契约（D-283）

| 项 | 契约 |
|---|---|
| 关卡两种形态 | `LevelDef.is_graph_level()` 为真 = 房图关卡（第 1 关）；为空 = 老线性关卡（第 2 关、`level1_legacy`）。⛔ 任何按 `room_index + 1` 推下一间/推列号的代码都算过期 |
| 下一间 | 只走 `next_room_options()` / 门的 `target_room`；⛔ 不许 `room_index + 1` |
| 列/行 | 只从 `LevelDef.column_of_node()` / `row_of_node()` / `nodes_in_column()` 取；⛔ 不许用 `room_index / N` 反推 |
| 门的朝向 | 只从 `LevelDef.edge_dirs_of()` 取，方向常量只从 `RoomGraph.EDGE_UP / EDGE_FORWARD / EDGE_DOWN` 取（0/1/2） |
| Boss 判定 | 用 `in_boss_room()`（房图按 kind，老关卡按 `boss_room_index`）；⛔ 不要新写 `room_index == current_level.boss_room_index` |
| 精英 | 房图关卡：`RoomType.Kind.ELITE` 节点，可能有多个 ⇒ 用 `_elite_room_list()`；老关卡仍用 `elite_room_index` |
| 宝箱房 | `RoomType.Kind.TREASURE` ⇒ 走 `_build_treasure_room()`：不刷怪、`enemies_alive = 0`、进房即开门 |
| 友好房间复位 | 任何"进房就该清掉"的按房状态（如 `_room_hp_drop`）必须写在 `_clear_room()` 里 —— ⛔ 只写在普通房那段（友好房间会提前 return 跳过） |
| 测试缝 | `debug_level_override` 只许测试设；`tests/auto_test.gd` 每组开头置 null。⛔ 正式流程禁止读它 |
| 测试分工 | 生成器契约 → `g27_room_graph`；活关卡契约 → `g28_live_graph`；老线性布局契约 → `g11_level_data` + 各组的 `debug_level_override = Level1.legacy_def()`。⛔ 别在测试里调 `_next_room()`（会真建房并在测试上下文静默崩，且 harness 仍报 PASS） |

## §72 · 2026-10-24 · 房图列数契约（D-284）

| 项 | 契约 |
|---|---|
| 列数唯一出处 | `RoomGraph.columns_for_stage(stage)`（= 内容关数 + 2，夹 1..`MAX_COLUMNS`）；⛔ 任何地方不许再写 `4 + stage` / `5` / `7` 这类字面量 |
| 内容关数 | `RoomGraph.content_rooms_per_run()` = `column_count - 2`（休息与 BOSS 不算"关"） |
| 中心行 | `room_graph.center_row`（= `column_count`）；⛔ 不许再用常量 `CENTER_ROW` 判几何/档位 |
| BOSS 档位 | 单个节点用 `boss_tier_at(node)`；只有"给一个裸行号"时才用静态 `boss_tier_of(row, center)` |
| 每列非空 | 生成器内部重掷保证；调用方可以断言 `nodes_in_column(k)` 非空，⛔ 不要自己补房间 |
| 波次 | 仍按列号（列 1..5 = 1/2/3/3/3 波）；休息列不刷怪、BOSS 列只出 Boss |
| 老线性关卡 | 不受影响：`RoomType`/`LevelDef` 的字段没变，`Level1.legacy_def()` 仍是 11 房线性 |
| 测试 | g27 管生成器（含列数与每列非空）、g28 管活关卡（7 列 + BOSS 在末列）|

## §73 · 2026-10-24 · 背包左右侧槽位契约（D-285）

| 项 | 契约 |
|---|---|
| 1 | 左右侧只许用 `InventoryScreen.side_of_slot(slot_id)` 判（−1 / 0 / +1），⛔ 不许按 `SlotIds.ARMOR` 下标推断 |
| 2 | 侧向视觉提示只有两种：`SideMark`（左下/右下 3px 三角）与右侧件 `flip_h`；⛔ 不要为此改边框颜色（边框已承载武器/消耗品语义） |
| 3 | `SideMark` 必须 `MOUSE_FILTER_IGNORE`，且空槽也要挂（只在有装备时提示 = 没解决抱怨） |
| 4 | 中间槽（头盔/眼镜/面具/胸甲/胯/消耗品/武器）不挂角标 |
| 5 | 给装备图标做镜像前必须 `as TextureRect` —— `UiKit.item_face()` 可能返回 `Label` |
| 6 | ⛔ 不要为左右件改图标资源/加新素材；同一件装备左右两侧本来就是同一张图 |
| 7 | 环位布局（`SLOT_CELL`）与格子尺寸（24×24 / `GRID_STEP` 26）不动 —— `D-64` 与 g07 几何断言钉着 |
| 8 | 测试：`g07_items_inventory::_test_slot_side_marks()` 覆盖三种 `side_of_slot()` 返回值、角标存在性与方向、中间槽无角标、右侧件 `flip_h` |

## §74 · 2026-10-24 · 地面武器悬停说明契约（D-286）

| 项 | 契约 |
|---|---|
| 命中判定 | 只用 `GameController.ground_tip_lines_at(world_pos)`：半径 `GROUND_TIP_RADIUS`（20px）、取最近、`weapon == null` 跳过 |
| 说明内容 | 只用 `WeaponLibrary.stat_lines()`（截断到 8 行）；⛔ 不许在 HUD/Game 里手拼属性文字 |
| 坐标口径 | 命中用世界坐标（`get_global_mouse_position()`），绘制用屏幕坐标（`get_viewport().get_mouse_position()`）；⛔ HUD 内不做世界→屏幕换算 |
| 显示时机 | 每帧刷新；`get_tree().paused` 或 `player == null` ⇒ `clear_ground_tip()` |
| 绘制位置 | `HUD._draw_ground_tip()`，画在 `_status` 的 draw 回调里；框贴光标右侧 14px，必须 `clampf` 进 640×360 |
| 扩展 | 地面装备/材料要加悬停 ⇒ 复用 `set_ground_tip()` 一套，⛔ 不要再开第二套提示框 |
| 测试 | `g10_wiring_loot::_test_ground_weapon_tip()` 覆盖命中/超距/HUD 两入口/两条接线钉子 |

## §75 · 2026-10-24 · 弓蓄力下限契约（D-287）

| 项 | 契约 |
|---|---|
| 阈值 | 唯一出处 `WeaponHolder.MIN_CHARGE_RATIO`（0.5）；调用点/测试不得写 `0.5` 字面量 |
| 判定位置 | 只在 `_tick_charge()` 的**松手**分支判；蓄力过程不判（按住不足一半也继续蓄） |
| 放空语义 | 不出箭、不生成弹体、不扣弹、`_cooldown = 0`、清 `_charging`/`_charge_weapon`/`_charge_elapsed` |
| 信号 | 放空**不发** `charge_released`（HUD/音效会误报「放箭」）；`charge_started` 已在按下时发过 |
| 与 `D-254` 的关系 | 后摇里仍可**开始**蓄力；只是不到一半松手不放箭 |
| 结算 | `ratio >= MIN_CHARGE_RATIO` 才走 `damage_for_charge(ratio)` 与 `_fire_gun()`，冷却照旧 `fire_interval - charge_time` |
| 测试 | `g01_move_aim_shoot` ③ 快速点射 ⇒ 不出箭；连点 6 次 ⇒ 一箭不出；⑤ 用 0.7 倍蓄力验「过半可发」（别用正好 0.5 的帧数） |

## §76 · 2026-10-24 · 收藏室排版契约（D-288）

| 项 | 契约 |
|---|---|
| 字号分层 | 页面标题 24 号（`SIZE_BODY`）；**页内区块标题一律 12 号（`SIZE_SMALL`）** —— 640×360 上 24 号一行占 32px，两个 24 号标题 + 首行内容必然撞 |
| 垂直次序 | `收藏室`(4..36) → `武器图鉴`(38..54) → 武器格(60 起) → `套装图鉴`(192) → 套装行(212 起) |
| 常量 | 格子起点只认 `WEAPON_ORIGIN` / `SET_ORIGIN`；⛔ 在绘制处再算坐标 |
| 重叠加断言 | 任何新增页内标题都要在 `g03_room_save_menu` 加"上一个元素底 ≤ 本元素顶"的断言（读 `position.y + size.y`） |
| 扩容上限 | 武器 4×5 + 套装 5 行已压到 y≈354；再加内容必须分页，⛔ 不许继续往下挪 |

## §77 · 2026-10-24 · 伤害数字配色契约（D-290）

| 项 | 契约 |
|---|---|
| 颜色来源 | 只认 `Palette`：普通 `COLOR_NORMAL`（白）、暴击 `COLOR_CRIT = Palette.HIT_ORANGE`、玩家受伤 `COLOR_PLAYER`（红）。⛔ 不许写字面量 `Color(...)` |
| 字号 | 普通 `FONT_SIZE`(12) / 暴击 `FONT_SIZE_CRIT`(20)；⛔ 不要拉到 24（640×360 下相邻数字会顶在一起） |
| 语义 | 暴击色 = "我打得好"；受伤红 = "我挨打了"。⛔ 不要把两者合并成一种颜色 |
| 弱点 | `bullet.gd` 的 `shown_crit` 已把弱点并入暴击表现 ⇒ 狙击爆头也是橙字，改颜色时两条路径自动一致 |
| 测试纪律 | 纯表现常量也必须被断言钉住（`g01_move_aim_shoot` 钉 `COLOR_CRIT` 与字号差 ≥6）；⛔ 只靠肉眼 |

## §78 · 2026-10-24 · 套装文案 / 悬停契约（D-291）

| 项 | 契约 |
|---|---|
| 档位文案 | 只能来自 `ArmorSet.STAT_TEXT` / `EFFECT_TEXT` / `tier_text()`；⛔ 别在 UI 里再写一份 `match` 表 |
| 下一档 | 只能来自 `ArmorSet.next_tier(count)`；⛔ 不要自己遍历 `tiers` |
| 装备悬停 | 套装行必须写出「名字 + 件数 + 生效档 + 下一档还差几件」；⛔ 禁止只输出 `set_id` |
| 上下文来源 | 件数/档位只能由界面层从 `Loadout.set_counts()` / `active_tiers()` 取，⛔ 不要把 `Loadout` 塞进 `EquipmentData` |
| 悬停入口 | 装备槽与背包格两条 hover 都必须走 `_set_aware_tooltip()`；新加悬停点也走它 |
| 面板 | 背包下方套装面板与本悬停共用同一 `tier_text()`/`next_tier()`；⛔ 不许面板与悬停各写一套 |
| 测试 | `g07_items_inventory::_test_hover_tooltip_data()` 钉住「名字 + 件数 + ✓ 档 + 再 N 件」，改文案先改断言 |

## §79 · 2026-10-24 · 装备品质配色契约（D-292）

| 项 | 契约 |
|---|---|
| 1 | 品质底色只能从 `EquipmentData.RARITY_COLORS` 取，⛔ 别在界面里另写 `match rarity:` 配色 |
| 2 | 六档必须是六个**互不相邻**的色相（灰/绿/蓝/紫/橙/红）；换色可以，但必须满足「两两 RGB 距离 ≥ 0.35」 |
| 3 | 低饱和色必须读成「灰」：`max-min < 0.25` 归灰；⛔ 不要用偏蓝的钢色冒充灰（玩家会看成蓝） |
| 4 | 相邻两档才是要盯的一对：0/1、1/2、2/3、3/4、4/5 都得分得开；跨一两档的相近可以接受 |
| 5 | 颜色必须来自 `Palette`（《美术规范》§六），⛔ 不新造色号 |
| 6 | 六档命名 / 倍率 / 词条数是数据契约（`D-62`），改配色⛔ 不许顺手动它们 |
| 7 | 武器品质是三档（普通/精良/高端，`D-257`），与装备六档是两套体系，⛔ 不要合并 |
| 8 | 测试锚：`tests/groups/g07_items_inventory.gd::_test_rarity_colors()`（数量 / 两两距离 / 色相覆盖），⛔ 别改成"字符串比较颜色"那种等价于没测的写法 |

## §80 · 2026-10-24 · 铁匠回收契约（D-293）

| 项 | 契约 |
|---|---|
| 回收价 | 只能来自 `Economy.sell_gold_for(rarity, stage)`（= 商人售价 × `SELL_RATE` 0.5，向下取整、`maxi(1, …)`）。⛔ 界面 / 测试不许自己乘 0.5 |
| 价格基准 | 用 `price_for(rarity, false, stage)`（**非武器**档），⛔ 不许叠 `WEAPON_PRICE_MULT` |
| 唯一交易入口 | `GameController.try_sell_armor(item) -> {ok, reason, gold, display_name}`；`reason ∈ "" / "invalid" / "missing"`。⛔ 界面不许直接 `inventory.remove()` 或 `run_gold +=` |
| 重复卖出 | 必须校验 `player.inventory.items.has(item)`；不在背包 ⇒ `missing` 且**不加钱**（双击卖同一件是最容易漏的金币漏洞） |
| 可回收范围 | 只看 `player.inventory` 里的**防具**（`is_armor()`）。已穿戴的 13 个槽位、武器、手持物都不在清单里 |
| 清单 / 展示 | 清单只来自 `GameController.bag_armors()`；价格只来自 `GameController.sell_price_of(item)`（内部转发 Economy） |
| 界面 | 第三个页签 `TAB_SELL`；按钮名 `Sell%d`（测试句柄）；左右键三页循环；回收页**禁止**数字热键（不可撤销操作只允许点击） |
| 反馈 | 成功播 `Sfx.play(&"forge_ok")` + HUD 提示；失败只写 `_message`，不播成功音 |
| 测试 | `g14_rest_forge_chest::_test_sell_armor()`：六档价格、重复卖出 `missing`、已穿戴不可卖、按钮数 = 清单数、点按钮走真实链路 |

## §81 · 2026-10-24 · 装备特效 / 召唤契约（D-294）

| 项 | 契约 |
|---|---|
| 1 | 装备级特效只认 `EquipmentData.effect_id`，文案只认 `ItemEffects.text()` / `ItemEffects.has()`；⛔ 别在 UI 里再判 `effect_id == "summon_goblin"` 写第二份说明 |
| 2 | 特效检测只走 `PlayerController.has_item_effect(id)`（只扫 13 个防具槽；武器/手持物不参与），⛔ 别在调用点自己遍历 `loadout` |
| 3 | 小怪数值只在 `AllyGoblin.stats(mult)`：伤害 `round(3×m)`、移速 `90×m`、攻击间隔 `1.1/m`；⛔ 不在别处写 3/90/1.1 这些数字 |
| 4 | 召唤上限/倍率只走 `PlayerController.ally_cap()` / `ally_power()`（实时读 `loadout.active_tiers()`）；在场小怪保留召唤时的倍率快照，⛔ 不要每帧回写 `AllyGoblin.power` |
| 5 | 小怪必须挂在 `entities` 下并保持层掩码全 0：随 `_clear_room()` 自动清场、不进 `enemies_alive`、不被敌人索敌；⛔ 不要给小怪加 Hurtbox |
| 6 | Boss 专属掉落只走 `GameController._spawn_boss_crown()`，判断条件是 `is_boss` + `current_level.boss_type_id`（数据判定），⛔ 不认场景名/节点名；`_crown_dropped` 保证一局一次，只在新局重置 |
| 7 | 测试锚 `g29_goblin_crown`：凑哥布林 5 件套时⛔ 不能含头盔（王冠占头盔位） |

## §82 · 2026-10-24 · 地面提示范围契约（D-295）

| 项 | 契约 |
|---|---|
| 1 | 地面提示只经 `GameController.ground_tip_lines_at(world_pos)` 取内容；半径唯一出处 `GROUND_TIP_RADIUS`（20px），⛔ 别在别处再算距离 |
| 2 | 一次只提示**一个**目标（武器与地面物混排时按最近距离取胜），⛔ 不要并排两个框 |
| 3 | 装备行必须走 `EquipmentData.tooltip_lines(set_count, set_tier)` 且件数/档位取自 `player.loadout`（与背包悬停同一条链），⛔ 不另拼属性串 |
| 4 | 金币/材料只输出名称与数量（`金币 ×N` / `材料 ×N`），⛔ 不加属性行 |
| 5 | `ItemPickup.item` 在 `LootKind.GOLD/MATERIAL` 时为 null：先按 `loot_kind` 分支，再读 `item` |
| 6 | 最多 8 行（与武器提示一致）；地面提示是"值不值得捡"的快速判断，详情在背包里看 |
| 7 | 测试锚 `g10_wiring_loot::_test_ground_weapon_tip()`；改实现里被钉住的字符串时，钉子要同步改 |

## §83 · 2026-10-24 · 房间级一次性状态契约（D-296）

| 项 | 契约 |
|---|---|
| 1 | 「一局一次」的旗子只有在**该房间一局只出现一次**时才成立；宝箱房（`TREASURE`）一局可走多间 ⇒ 必须是"一房一次" |
| 2 | 房间级一次性状态的复位点在 `GameController._clear_room()`，⛔ 不要只写在新开局 `_start_run()` 里（友好房间走 `_build_quiet_room()` 提前 return，不会经过普通房复位段） |
| 3 | 当前房间级一次性状态清单：`chest_opened` / `_chest_node` / `_room_hp_drop` / 波次状态（`_room_waves` / `_wave_index` / `_wave_pending` / `_wave_gap_left` / `wave_enemies_alive`）；新增同类状态必须加到这里 |
| 4 | 同一间房内的重复交互仍要被拒（开过即拒），⛔ 不要为了让第二间房能开而放宽"每房一次" |
| 5 | 测试锚 `g16_minigame_event::_test_chest_per_room()`；新增"一局可多次出现"的房间类型时，必须补一条"换房能复位"的断言 |

## §84 · 2026-10-24 · 宝箱武器池契约（D-297）

| 项 | 契约 |
|---|---|
| 唯一抽签入口 | `GameController._random_usable_weapon_id(exclude_owned)`（⛔ UI 不要自己组池子） |
| 过滤顺序 | 先 `character.cannot_wield(w)`，再剔已有（顺序反了会把"拿不了"当"重复"） |
| 箱内签名 | `try_open_chest()` **无参**；⛔ 不要把 `choice_kind` 加回来 |
| 界面 | 单按钮 `OpenButton`；⛔ 不要再出现 `Choice%d`（g14/g23 的句柄与源码钉子都盯着） |
| 提示语 | 必须说明"按角色特质随机给"，不要让玩家以为还能挑 |
| 兜底 | `cannot_wield` 为真时仍折算金币（`D-269`），⛔ 不要退化成"拒绝开箱" |
| 测试 | `g23_chest_choice`：武士连开 N 次必须零远程；改动 UI 句柄须同步 `g14::_press_choice()` |

## §85 · 2026-10-24 · 祈愿页布局契约（D-298）

| # | 契约 |
|---|---|
| 1 | 祈愿格坐标**只能**由 `InventoryScreen.SLOT_CELL` + `GRID_ORIGIN` + `GRID_STEP` 推出；⛔ 不许另写一套行列公式（与装备页逐格对齐是本次需求的核心） |
| 2 | 每格按钮名必须是 `Wish%d`（`i` = `SlotIds.ARMOR` 下标）；⛔ 改名前先改 `g07::_test_wish_ring()` |
| 3 | 已选/未选/未解锁三态的视觉规则：金边+金点 / 普通描边 / α0.40+禁用；⛔ 不要只靠颜色区分（灰阶下也要能看出选中） |
| 4 | 祈愿页**只**写 `wish_slots` + `App.persist_save()`；⛔ 不碰背包、不碰金币/材料（`D-230` 的只读纪律） |
| 5 | 上限 4 的判定只能读 `wish_slots.size()`；超出时给 `_message` 提示，⛔ 不要静默忽略点击 |
| 6 | 面板容器用 `Panel.new()` + `add_theme_stylebox_override("panel", UiKit.panel(...))`；`UiKit.panel()` 返回的是 `StyleBoxFlat`，⛔ 不能直接塞给 `add_rect()` |
| 7 | 测试锚：`g07_items_inventory::_test_wish_ring()`（13 个按钮 + 坐标与装备页一致 + 点 4 个正好存 4 个） |

## §86 · 2026-10-24 · 背包空格子槽位名契约（D-299）

| 项 | 契约 |
|---|---|
| 触发 | 仅当该格**既无武器也无装备**（消耗品槽还要 `held_count == 0`）才写名字 |
| 文字来源 | 只能 `SlotIds.label_for(slot_id)`；⛔ 不许在 UI 里写「头盔/左手」字面量 |
| 节点 | 名字必须叫 `SlotName` 且 `MOUSE_FILTER_IGNORE`（否则吃掉点击，`D-268` 同形坑） |
| 样式 | `UiKit.SIZE_SMALL` + `Palette.TERRAIN_LIGHT`，居中，`size=(24,12)`、`y=6`；⛔ 不加描边（恰好占满格宽，描边会与邻格连成线） |
| 有内容时 | ⛔ 不要叠字 —— 24×24 容不下图标 + 两字，图标即信息 |
| 与角标关系 | `D-285` 的 `SideMark` 继续画（分左右），两者叠加不冲突；⛔ 别为放文字删角标 |
| 测试 | `g07_items_inventory::_test_empty_slot_names()` 钉「13 格都有 / 文字等于 label_for / 装装备后消失」 |

## §87 · 2026-10-24 · 套装面板排版契约（D-303）

| 项 | 契约 |
|---|---|
| 行数 | **一档一行**；⛔ 禁止把「名字+件数+效果」拼成一行（296px 单行必被裁） |
| 头行 | `名字：N 件`，有生效档时追加 ` · 已生效 M 件套` |
| 已生效档 | 每档一行 `✓ M 件套：<效果>`，颜色 `Palette.PLAYER_HILIGHT` |
| 未生效档 | **只显示下一档**一行，带 `（再 X 件）`，颜色 `Palette.TERRAIN_LIGHT` |
| 文案来源 | 效果文字只能来自 `ArmorSet.tier_text()`；⛔ 不要在 UI 里再写一份 |
| 溢出 | `PANEL_ROWS` 是硬上限，放不下就整块丢弃后续套装，⛔ 不截半个档位 |
| 双通道 | `✓` 前缀与颜色**一起**用，不能只靠色差 |
| 测试 | `tests/groups/g10_wiring_loot.gd` ⑨ 两条：头行字段 / 每档独立成行 |

## §88 · 2026-10-24 · 武器技能 / 升级链契约（D-302）

| 项 | 契约 |
|---|---|
| 技能派发 | 只认 `WeaponData.skill_id`，在 `PlayerController.try_use_weapon_skill()` 里 `match`；⛔ 不要在 `_on_weapon_fired` 里按武器 id 写分支 |
| 冷却 | 技能冷却只写 `_skill_cd_left`；攻速类增益走 `WeaponHolder.skill_rate_mult`（乘进 `_cooldown_for`），⛔ 不要去改 `fire_rate_mult`（那是三选一通道） |
| 三连发 | `WeaponHolder.burst_shots > 0` ⇒ 一次扳机打 N 发，弹匣仍只扣 1；`_burst_left` 归零时必须把 `burst_shots` 清 0 |
| 蓄力冲刺 | 蓄力时长取 `w.charge_time`（无该字段的武器兜底 0.2s）；中途松手即取消，不进冷却 |
| 法球环 | 只能走 `WeaponHolder.fire_orb_ring()`（它持有 `bullet_scene` 与弹体容器）；⛔ 不要在 player 里自己拼 BulletSpawner 参数 |
| 追踪延迟 | `Bullet.homing_delay` 只能由 `BulletSpawner` 从武器透传；判定在 `_steer_homing()` 开头，⛔ 不要在各武器里各写一份 |
| 升级链 | `WeaponData.upgrade_to` 单向；换形态只在 `GameController.try_upgrade_weapon()` 里做，UI 不参与；新形态 `quality = FORGE_MAX_QUALITY` |
| 铁匠限制 | 只有 `forge_upgradable == true` 能升，其余返回 `{"reason": "forbidden"}`；⛔ 不要在 UI 里判断（界面不碰规则） |
| DoT 角标 | 只由 `DotSource` 建/刷 `DotBadge`（`victim` 必须是 `Node2D`）；数值取 `damage_per_tick`，⛔ 不要另算总伤害 |
| 测试 | 追踪类断言必须先等过 `homing_delay`，且测试内把弹速压慢，避免"还没开始追就撞墙"的假红 |

## §89 · 2026-10-24 · 武器技能冷却显示契约（D-304）

| 项 | 契约 |
|---|---|
| 分母 | 只能取 `PlayerController.weapon_skill_cd_total()`（⛔ HUD 不许读 `WeaponData.skill_cooldown` 自己算） |
| 分子 | 只能取 `PlayerController.skill_cd_left()` |
| 无技能武器 | `weapon_skill_cd_total() == 0.0` ⇒ 比例 0 ⇒ 不画弧（⛔ 不要画满圈占位） |
| 半径 | `WEAPON_RING_R + 4.0`（圆环外；⛔ 不许盖在图标上） |
| 颜色/宽度 | `Palette.HIT_GOLD`、3.0（⛔ 不许另取颜色） |
| 起点/方向 | 12 点方向（`-PI * 0.5`）顺时针 `TAU * ratio` |
| 语义 | 弧长 = **剩余冷却**（刚用完最长、归零消失）；⛔ 不是充能进度 |
| 底弧 | 先画 alpha 0.55 的 `TERRAIN_DARK` 整圈，再画金弧 |
| 测试 | `tests/groups/g10_wiring_loot.gd::_test_weapon_skill_cd()` |

## §90 · 2026-10-24 · 祭祀法杖 / 法杖弹速 / 房图密度契约（D-305..D-307）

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
| 地图记号 | 12px 格子内只许画形状（点/线/小方块），⛔ 不写文字；小游戏房 = 红色 777 三段横杠 |

## §91 · 2026-10-24 · 弹道贴图 / 开火音 / 小数毒契约（D-309）

| 项 | 契约 |
|---|---|
| 弹道贴图 | 只能由 `WeaponData.bullet_texture` 声明，`BulletSpawner` 统一 `apply_projectile_texture(weapon.bullet_texture)` 透传；⛔ 禁止在 `BulletSpawner`/`Bullet` 里按武器 id 分支 |
| 例外名单 | 「玩家武器不许声明弹道贴图」这条结构钉子只允许 `goblin_shaman_staff` 一个例外；新增例外必须写进 `g09_shop_boss_waves` 的 `dedicated` 数组，⛔ 不许删断言 |
| 开火音 | 只能走 `WeaponData.fire_sfx`（默认 `&"fire"`），由 `weapon_holder.gd` 统一 `Sfx.play(...)`；⛔ 不许在武器逻辑里硬编码音效 key，也不许把音量写进 wav |
| 新音效文件 | 必须落在 `assets/audio/sfx/<key>.wav` 并跑一次 `--import`；缺文件时 `Sfx` 静默降级（不加 try/兜底音） |
| 小数毒伤 | 小于 1 点/跳的毒只能用 `WeaponData.poison_frac` + `DotSource` 的 `damage_frac_per_tick`；⛔ 不许把 0.5 硬凑成 1，也不许改 `poison_dps`（int）表达小数 |
| 毒叠层 | 每 0.5s 最多一层、最多 6 层并存（`D-305`）；满层 = `6 × poison_frac` HP/s |
| 弹速 | 「由慢到快」只由 `WeaponData.bullet_accel` 表达；砍半改的是 `bullet_speed`（起手速度），⛔ 两者不要混为一个字段 |
| 测试 | `g10_wiring_loot::_test_shaman_spray_and_accel()` 钉参数；`g09_shop_boss_waves` §21B⑤ 钉"只有祭祀法杖有专属弹道" |

## §92 · 2026-10-24 · 毒伤通道选择契约（D-310 修订 D-309）

| 项 | 契约 |
|---|---|
| ≥1 点/跳的毒 | 只用 `WeaponData.poison_dps`（整数），`poison_frac` 必须为 0；这样头顶角标每跳都有数字 |
| <1 点/跳的毒 | 只用 `WeaponData.poison_frac`（小数池），`poison_dps` 必须为 0；⛔ 不要把小数硬凑成 1 |
| 判据 | `player.gd::_on_weapon_hit()` 的 `poison_dps > 0 or poison_frac > 0.0` 两通道都认；改数值不用改判据 |
| 叠层 | 每 0.5s 最多一层、最多 6 层（`D-305`）；满层 DPS = `6 × 单层每跳` |
| 显示 | 整数通道 ⇒ 每跳都弹数字；小数通道 ⇒ 累到 1 点才弹一次（⛔ 不要为了"看着明显"改小数值通道） |
| 测试 | `g10_wiring_loot::_test_shaman_spray_and_accel()` 钉「dps==1 且 frac==0」，换数值时同步改这一条 |

## §93 · 2026-10-24 · 减速 / 跳字错开契约（D-312）

| 项 | 契约 |
|---|---|
| 减速唯一入口 | `EnemyBase.apply_slow(percent, duration)`；⛔ 调用方不许直接写 `slow_left` / `slow_percent` |
| 减速取强 | 百分比取更大者、剩余时间取更长者（不叠乘） |
| 移速乘数 | 只能通过 `EnemyBase.speed_scale()`；⛔ 禁止 `move_speed *= (1-p)`（D-21/D-22 禁止运行时改基础属性） |
| 出手间隔 | 近战/远程都必须 `attack_cooldown / maxf(0.1, speed_scale())`；新增敌人类型也要照此写 |
| 上限 | `percent` 夹在 0..0.9，`duration` 必须 > 0 |
| 跳字错开 | 只在 `DamageNumber.spawn()` 内按「附近 16px 内已有跳字数」算落点与 `drift.x`；⛔ 不用全局计数器（会让新目标的首个数字也被推偏） |
| 喷枪参数 | 扇面/射程/击退只改 `_goblin_shaman_staff()` 里的字段，⛔ 不在 `weapon_holder` 里按 id 分支 |
| 测试 | `g10_wiring_loot::_test_shaman_slow_and_crowd()` 钉住扇面 ≥26°、弹命 ≥0.45、击退 0、1000ms/5 层、命中后 `speed_scale()≈0.75`、同点连打至少 2 个不同横坐标 |

## §94 · 2026-10-25 · 锥形喷雾契约（D-313）

| 契约 | 内容 |
|---|---|
| 唯一开关 | `WeaponData.cone_spray == true` ⇒ 该武器**不生成弹体**；⛔ 不许在 `_fire_gun()` 里加 `if id == "goblin_shaman_staff"` 分支 |
| 数值出处 | 半径/张角/结算间隔只来自 `WeaponData.cone_radius` / `cone_half_deg` / `cone_tick`；⛔ `MistCone` 不内置武器数值 |
| 开火分流位置 | `WeaponHolder.tick()` 必须在**近战、蓄力、`_shot_at` 三条线之前**处理 `cone_spray`，否则会被提前 return 吃掉 |
| 结算通道 | 只走 `Hurtbox.apply_damage(..., DamageKind.Kind.DOT, ...)`；⛔ 不许 `receive_hit()`（会带击退/命中音/暴击跳字） |
| 附毒/减速 | 只能经 `MistCone.hit_hook → PlayerController._on_weapon_hit()`；⛔ 不许在雾里再写一份叠毒 |
| 圈选方式 | 组 `"enemies"` + `is_targetable()` + 距离 + **点积判扇形**；⛔ 不许 `intersect_shape`（只在物理帧合法） |
| 音效 | 长按期间按 `MIST_SFX_GAP = 0.18s` 续播 `fire_sfx`；⛔ 不许改共享 `AudioStreamWAV.loop_mode`（全局副作用） |
| 新类注册 | 新增 `class_name`（如 `MistCone`）后必须先 `--import`，否则 `Could not find type`（`D-38`） |
| 测试锚 | `tests/groups/g10_wiring_loot.gd::_test_shaman_slow_and_crowd()`：锥形参数 / 叠毒 2s·3 层 / 锥内掉血·锥外不掉血 |

## §95 · 2026-10-25 · 喷火视觉 + 毒小数通道契约（D-313c）

| 项 | 契约 |
|---|---|
| 每帧重画 | 喷流类视觉效果必须在 `_physics_process()` 里**每帧** `queue_redraw()`；⛔ 不要只在伤害结算时重画（会渲成静帧） |
| 确定性动画 | 相位/摆动/闪烁只能用 `_time` 的正弦与 `fmod`；⛔ 禁止 `randf()`（每帧重画 ⇒ 闪烁噪点） |
| 分层 | 喷火视觉固定三层：底雾（近浓远淡）+ 枪口亮核（短亮锥 + flicker）+ 多条 lane 的雾团外冲；⛔ 不要退回"单个多边形 + 圆弧" |
| 毒通道 | 每跳 < 1 点 ⇒ 只能走 `poison_frac` + `DotSource.damage_frac_per_tick`，且 `poison_dps` 必须为 0；⛔ 不要把 0.25 写进 `int` 通道（静默截断成 0） |
| 数值出处 | 半径/张角/间隔仍只在 `WeaponData.cone_*`；MistCone 不持武器数值 |
| 测试 | `g10_wiring_loot::_test_shaman_slow_and_crowd()` 钉 `poison_dps == 0`、`poison_frac ≈ 0.25`、`poison_ticks == 3` |

## §96 · 2026-10-25 · 毒雾绘制契约（D-313d 修订 D-313c）

| 项 | 契约 |
|---|---|
| 只用圆 | 毒雾的视觉**只允许** `draw_circle`；⛔ 禁止 `draw_colored_polygon` / `draw_arc` 描边（多边形直线边缘会露出"扇形边框"） |
| 密度 | 喷流 ≥ 9 lane × 14 团、枪口 ≥ 12 团；改少会退回"贴纸感" |
| 层次 | 每个雾团必须两层（亮 + 暗芯），⛔ 单层亮色会糊成一片 |
| 动画 | 相位/摆动/闪烁只用 `_time` 的正弦与 `fmod`；⛔ 禁止 `randf()` |
| 重画 | 每帧 `queue_redraw()`（见 `§95`） |
| 数值出处 | 半径/张角/结算间隔仍只在 `WeaponData.cone_*` |

## §97 · 2026-10-25 · 雷击特效贴图契约（D-314）

| 项 | 约定 |
|---|---|
| 贴图入口 | 只允许 `LightningSkill.BOLT_TEX` / `LightningSkill.IMPACT_TEX` 两个常量；⛔ 不要在 `_draw()` 里 `load()` |
| 尺寸 | 主干 32×64（`BOLT_TEX_H = 64` 与贴图高度必须一致）；落点 32×32 |
| 朝向 | 必须 `draw_set_transform(_a, delta.angle() - PI * 0.5, Vector2(1, length / BOLT_TEX_H))`；⛔ 不要用固定角度或不旋转 |
| 层次 | 主干贴图在下、1px 白芯折线在上（贴图直、折线折）；⛔ 不要删掉折线 |
| 落点 | `draw_texture_rect(IMPACT_TEX, ..., Color(1,1,1,0.9*k))`，尺寸 `14 + 8t` 由小放大，随 `k` 淡出 |
| 纪律 | 特效时长仍只由 `FLASH_TIME` 决定；⛔ 不要为了"更炫"加 rng 逐帧抖动（每帧重画会闪，见 `D-313d`） |
| 判定 | ⛔ 不许因为换特效改动伤害/范围/命中（`DAMAGE 8` / `RANGE 420`） |
| 测试 | `tests/groups/g24_mage.gd::_test_lightning_fx()` 钉贴图路径+尺寸+`draw_texture*` 调用+旋转拉伸公式+切法师可见 |

## §98 · 2026-10-25 · 技能射程 / 失败提示契约（D-314b）

| 项 | 契约 |
|---|---|
| 射程唯一出处 | `LightningSkill.RANGE`（现 220）；⛔ 别在 `player.gd` 或 UI 里另抄一个数 |
| 提示文案取数 | 提示里的射程也必须读 `LightningSkill.RANGE`，⛔ 不许写字面量 |
| 失败必须有话说 | `use_active_skill()` 的每条失败分支都要写 `pending_skill_msg`（法力 / 没目标 / 冷却），⛔ 不许静默 `return false` |
| 消费方 | 只有 `GameController._process` 负责把它转成 HUD 消息并清空；⛔ 不要在每个分支各播一次 |
| 冷却不播 | 冷却中的提示只用于"按了没反应"的即时反馈，不替代 HUD 冷却条 |
| 闪光时长 | `FLASH_TIME` 0.30s；⛔ 不要为了"更炫"无限拉长（会盖住战场） |
| 测试 | `g24_mage::_test_lightning_fx()` 钉 `RANGE` 区间；现场可见性由 g24 ③ 法师实放断言覆盖 |

## §99 · 2026-10-25 · 全局坐标绘制的特效节点契约（D-314b）

| 项 | 契约 |
|---|---|
| 何时需要 `top_level` | 特效节点若存**全局坐标**并用 `_draw()` 画（雷击、可能的光束/连线类），必须 `top_level = true` + `position = Vector2.ZERO` |
| 何时不需要 | 特效坐标是**相对节点**的（如 `MistCone` 以自身为顶点、`ArcaneRing` 挂在敌人脚底），保持普通子节点即可（还要跟着父节点动） |
| 判据 | 一句话：`_a`/`_b` 从 `global_position` 取 ⇒ 必须 top_level；从 `position` 取 ⇒ 保持子节点 |
| 测试 | 这类特效的测试至少要钉一条 `top_level = true`（源码钉或运行时属性），只钉"贴图非空 / visible"会漏掉画到屏幕外的情况 |
| 排查顺序 | 特效"看不见"先查三类：① 节点 visible / 是否被父节点隐藏；② 坐标系（本条的坑）；③ 资源是否 import |

## §100 · 2026-10-25 · 出包契约（D-314c）

| 项 | 契约 |
|---|---|
| 何时出包 | 只有用户明确说「打包 / 出包 / 要个包」才执行；⛔ **改完代码/素材不自动跟包**（`D-331`，用户 2026-10-25：「不用每次都打包」）｜一次包只覆盖出包那一刻，后续改动不回溯（旧规矩：m09094） |
| 顺序 | `--import` → `--export-release "Windows Demo"` → `--headless --quit-after 180` 冒烟 → zip |
| ⛔ 顺序陷阱 | 必须先 import：新贴图/新 wav 若没进 `.godot` 导入缓存，导出会**静默漏掉** |
| 冒烟判据 | EXIT=0 且 `SCRIPT ERROR` / `Parse Error` 计数为 0；`resources still in use at exit` 是已知良性噪音 |
| 进包验证 | 对 exe 做字符串抽查（新资源文件名），命中数 > 0 才算真的进去了 |
| 产物 | `build/RogueSide-demo.exe`（单文件，`embed_pck=true`）+ `build/RogueSide-demo-win64.zip`（含 README.txt） |
| README | 每次出包同步更新：操作表、这一版有什么、已知限制（⛔ 不要留旧版本日期） |

### §100.1 · 2026-10-25 20:40 · 重打记录（D-329）

| 项 | 值 |
|---|---|
| exe | 123,685,040 B（≈118.0 MB；sha256 前 16 位 `687b144192f7ab56`） |
| zip | 51,674,931 B（`RogueSide-demo.exe` + `README.txt`，共 2 项） |
| 冒烟 | EXIT=0；SCRIPT ERROR 0 / Parse Error 0 |
| 进包抽查 | 今天新增 6 个素材名各命中 4 次（内脏发射器手持/图标、绷带、木乃伊材料、木乃伊法杖图标/手持） |
| 本次包含 | `D-323` / `D-324` / `D-325` / `D-326` / `D-327` / `D-328` |

## §101 · 2026-10-25 · 开局武器槽 / Boss 血量契约（D-315）

| 项 | 契约 |
|---|---|
| 开局武器 | 槽 0 必须来自 `CharacterData.base_weapon_id`（`D-252`）；**槽 1 必须为空**。⛔ 不要为了让新玩家"按 Q 有反应"再给原型副手 |
| 开发期要副手 | 走 F12 开发者房捡，或在测试里显式 `player.weapons.equip(1, WeaponLibrary.create("<id>"))`；⛔ 不要改 `prototype_second_weapon` 默认值 |
| Boss 血量 | 唯一倍率出处 `GameController.BOSS_HEALTH_MULT`（现值 16，满血 96）；⛔ UI/测试不要复制字面量 |
| 规格守门 | `tests/groups/g11_level_data.gd::BOSS_HEALTH_MULT_SPEC` 必须**硬编码**当前规格值并与实现常量做等值断言 —— 这是"规格 vs 实现"的双向钉子，⛔ 不许改成读实现常量 |
| 测试准备 | 依赖"第二槽有武器"的用例必须**自己装**（`equip(1, ...)`），⛔ 不许依赖 `_equip_prototype_weapons()` 的默认值 |
| 空槽语义 | 槽 1 为空时 `current_ammo[1] == 0`、`ammo_at(1) == 0`；与"弹匣为 0 的近战武器"数值相同，断言要说明是哪种 |
| 换房重置 | `weapons.reset()` 会 `_refill_all()` 但**不清空武器槽** —— 换房不会把副手变回空 |

## §102 · 2026-10-25 · 锻造页布局 / 预览契约（D-319）

| # | 契约 |
|---|---|
| 1 | 锻造页格子坐标**只能**由 `InventoryScreen.slot_cell()` + `GRID_ORIGIN` + `GRID_STEP` + `CELL` 推出，⛔ 不许在 `forge_screen.gd` 里另算一套 |
| 2 | 可锻造清单只能来自 `ForgeLibrary.entries()`；`kind` 是"以后加武器/手持物"的扩展位，⛔ 不许在界面里硬编码 `SlotIds.ARMOR` |
| 3 | 预览文案与消耗只能来自 `ForgeLibrary.plan_for()`；⛔ 界面不许自己乘 `Economy.forge_gold()` |
| 4 | 点格子 = **选中**（`_on_slot_selected`），真下单只经 `ForgeButton` → `_on_slot_pressed()` → `game.gd::try_forge()`；⛔ 界面不许动材料/金币 |
| 5 | 未选部位时 `ForgeButton` 必须 `disabled`；数字键 1..9 只能选不能下单 |
| 6 | 节点名契约：`Slot%d` / `Tab%d` / `ForgeDetail` / `ForgeDetailTitle` / `ForgeDetailLine%d` / `ForgeButton`（测试句柄，改名要同步 `g14`） |
| 7 | 同一条大用例内**不要提前 `close_forge()`**，后面还要读 `_tab`；"未选禁用"类断言必须自己清 `_forge_sel` |
| 8 | 测试锚 `tests/groups/g14_rest_forge_chest.gd::_test_forge_ring_ui()`，`_press_forge_slot()` 语义固定为"选中并下单"且**不得加 `await`**（否则所有调用点变协程） |

## §103 · 2026-10-25 · 穿透 / 倾泻 / 老虎机符号契约（D-321 / D-322）

| 项 | 契约 |
|---|---|
| 穿透额度 | 只能来自 `WeaponData.pierce_count`，由 `BulletSpawner` 写进 `Bullet.pierce_left`；⛔ 不要在武器代码里改 `Bullet` 字段 |
| 穿透去重 | 同一 `Hurtbox` 只结算一次（`_pierced`），命中后 **不要** 动 `monitoring` |
| 射程倍率 | 只在 `dump_lifetime_mult` / `lifetime_mult` 通道，⛔ 改共享 `WeaponData.bullet_lifetime` |
| 倾泻入口 | 唯一 `WeaponHolder.dump_magazine(origin, aim_dir)`，内部只能调 `_fire_gun()`；⛔ 手搓 `BulletSpawner` 参数 |
| 后坐力 | 只能加进移动目标向量（与 lunge 同通道）；⛔ 直接写 `velocity`（会被下一帧覆盖） |
| 老虎机数值 | 符号数/倍率/名称只在 `GameController.SLOT_SYMBOL_COUNT` / `SLOT_MULTS` / `SLOT_SYMBOL_NAMES`；⛔ UI 里再写一份倍率 |
| 老虎机结算 | 只在 `play_slot_machine()`；界面读 `last_slot_result["symbols"|"mult"|"payout"]`，⛔ 自己抽随机/算钱 |
| 符号美术 | 只有 `SlotScreen.draw_symbol(ci, c, sym, k)` 一份；新符号必须同时接上 `Legend` 与 `Strip` |
| 测试 | 新的金币守恒断言用"实付 − 押注"，⛔ 不要写死 ±bet（中奖会 +payout） |

## §104 · 2026-10-25 · 换弹 / 射击窗口 / 拾取提示契约（D-323）

| # | 契约 |
| --- | --- |
| 1 | 自动换弹只能写在 `WeaponHolder.tick()` 的 `_advance_reload()` 之后、`if is_reloading: return` 之前；⛔ 不要在 `_fire_gun()` 或玩家侧再加一处 |
| 2 | 触发条件只认 `uses_magazine() and current_ammo_of_current() < maxi(1, ammo_per_shot)`；⛔ 不要改成「按住扳机才换」或「每次开火后换」 |
| 3 | `in_shooting_window()` 只表示「抬手 + 后摇」；⛔ 不许再把 `reload_progress()` 算进去（那会让法师被动跨换弹扣蓝） |
| 4 | 拾取半径 `pickup_radius` 是**判定**半径，必须保留；画不画圈属于表现层，⛔ 不要为了删圈去改半径数值 |
| 5 | 新增的「拾取提示」不许用整圈虚线圈（用户明确不要）；要提示就用悬停说明（`D-286`/`D-295`）或高亮 |
| 6 | 测试锚 `tests/groups/g10_wiring_loot.gd`（空仓自动换弹 / 换弹后满匣 / 手动 R 仍可用）与 `g24_mage`（射击窗口扣蓝） |

## §105 · 2026-10-25 · 武器技能冷却按槽位契约（D-324）

| # | 契约 |
| --- | --- |
| 1 | 武器技能冷却按**槽位**存在 `PlayerController._skill_cd`（长度 = 武器槽数），⛔ 不许再引入全局单值冷却 |
| 2 | 上冷却只走 `_arm_skill_cd(seconds)`（只写当前槽），读取走 `skill_cd_left()` / `skill_cd_left_at(slot)` |
| 3 | 槽位编号只认 `WeaponHolder.current_slot`；玩家类没有 `current_slot` 字段 |
| 4 | HUD 无需改动：它读 `skill_cd_left()`，天然是当前武器那条 |
| 5 | 测试⛔ 不许直接 `set("_skill_cd_left", ...)` 摸私有字段，用 `debug_set_skill_cd()` |
| 6 | 测试锚 `tests/groups/g10_wiring_loot.gd::_test_weapon_skill_cd()` ⑥：主武器上冷却时副武器必须仍为 0 |

## §106 · 2026-10-25 · 技能失败 / 开发模式武器池契约（D-325）

| 项 | 契约 |
| --- | --- |
| 需要目标的技能 | 失败路径必须 `return false` **且不调** `_arm_skill_cd()`；当前唯一实现是 `bandage_bind`，新增同类技能照抄 |
| 法力 | 技能法力在通用闸门前置扣除；失败必须退回（`minf(max_mana_for_level(), mana + cost)`），⛔ 不许"空放扣蓝又占 CD" |
| 升级链产物 | 只在 `WeaponLibrary.upgrade_only_ids()`；⛔ 不许塞进 `all_ids()`（掉落/图鉴/统计共用它） |
| 开发模式武器池 | 只有一个出口 `WeaponLibrary.dev_ids()`；测试与 UI 都读它，⛔ 不许写 `all_ids().size() + 2` 这类算式 |
| 法球环初速 | 只改 `fire_orb_ring()` 里的 `b.speed`（除 `ORB_RING_SPEED_DIV`），⛔ 不许改 `WeaponData.bullet_speed`（那是普通射击） |
| 炮制断言 | 「初速」类断言必须容忍出生后若干帧的加速度，用"远低于常规"而不是精确等值 |
| 测试锚 | `tests/groups/g10_wiring_loot.gd::_test_skill_whiff_and_dev_ids()` |

## §107 · 2026-10-25 · 法球环「悬停 → 飞出」契约（D-326）

| 项 | 契约 |
| --- | --- |
| 悬停入口 | 只能通过 `Bullet.hold_left` / `hold_center` / `hold_offset` 三个字段；⛔ 不许在 `fire_orb_ring()` 里用 `set_physics_process(false)` 之类的外部开关（会连带停掉别的逻辑） |
| 悬停短路位置 | 必须在 `Bullet._physics_process()` **最前面**（早于 `_steer_homing()` / `bullet_accel` / `_age += delta`）；悬停期间不加速、不追踪、不计寿命 |
| 数值出处 | `WeaponHolder.ORB_RING_RADIUS`（34.0）与 `ORB_RING_HOLD`（0.35）是唯一出处，⛔ 不写进 `WeaponData`（只有法球环用），⛔ UI/测试不复制字面量做算术 |
| 出生位置 | 一律 `origin + dir * ORB_RING_RADIUS`；⛔ 不要改回 `18.0`（圈会贴到人身上） |
| 起飞行为 | 悬停结束后不做额外处理：继续走 `D-325` 的 `speed / ORB_RING_SPEED_DIV` 与武器 `bullet_accel`，追踪参数由 `fire_orb_ring()` 设置 |
| 测试 | `g10_wiring_loot::_test_orb_ring_hold()` 覆盖"放出 ≥9 颗 / 0.1s 内位移 < 4px / 0.7s 后位移 > 8px"；⛔ 不要用 `is_equal_approx` 钉坐标 |
| 测试前置 | 法杖是法师武器、技能耗 30 法力 ⇒ 测试必须先 `set_character(CharacterData.create("mage"))` 再 `_start_run()`，否则技能因资格/法力不足直接 false |

## §108 · 2026-10-25 · 奥术连击 / 连发队列契约（D-327）

| 项 | 契约 |
| --- | --- |
| 奥术连击判据 | 唯一判据是 `WeaponData.arcane_combo`；⛔ 不许再写 `id == "arcane_launcher"` / `id == "arcane_gauntlet"`（升级换 id 会整条掉线） |
| 金色特效 | 判 `WeaponData.vfx_gold`（当前只有奥术手套为 true），⛔ 不按 id 判 |
| 秘密能量钩子 | 仍由 `player._apply_loadout_stats()` 每帧重写成 `hit_multiplier_fn = arcane_hit_multiplier`；空 Callable = 无特效 |
| 连发语义 | `burst_shots > 1` 时一次扳机 = 1 发弹、1 次 `fired`、N 颗**逐颗**弹体（间隔 `BURST_INTERVAL = 0.055s`）；⛔ 不许改回 `spawn_fan` 同时喷 |
| 逐颗同源 | 每颗都走 `BulletSpawner.spawn`，参数快照自扳机那一刻（伤害/暴击/钩子/寿命同源）；⛔ 不许手搓第二套伤害 |
| 队列生命周期 | 换枪 / 换局 / 新开局清队列；`setup()` 还必须清 `burst_shots`（否则技能状态跨局/跨测试泄漏） |
| 测试锚 | `tests/groups/g10_wiring_loot.gd::_test_arcane_launcher()` ④⑤（字段/钩子/金色双环/第 3 击 buff/扣弹/逐颗/队列清空） |

## §109 · 2026-10-25 · 法球环「松手朝最近敌人」契约（D-328）

| 项 | 契约 |
| --- | --- |
| 时机 | 只在 `hold_left` 递减到 0 的**那一帧** snap 一次；⛔ 不许每帧 snap |
| 方向来源 | 最近的可索敌敌人（`group("enemies")`、`is_targetable()` 为真、最近）；`direction` 与 `rotation` 同时更新 |
| 无敌人 | 保持当前方向；⛔ 不许报错、不许把 direction 置零 |
| 与 homing 的关系 | snap 不受 `homing_delay`、不限 `homing_range`；之后的转向仍归 `_steer_homing()` 管 |
| 测试锚 | `g10_wiring_loot::_test_orb_ring_hold()` ③：松手后至少一颗法球与靶子点积 > 0.9；⛔ 不要用等值断言钉方向 |

## §110 · 2026-10-25 · 所有武器弹体专属贴图契约（D-330）

| 项 | 契约 |
| --- | --- |
| 唯一出处 | `WeaponLibrary.BULLET_TEXTURES`（id → res 路径），`create()` 统一下发；⛔ 工厂里不许再写 `bullet_texture = load(...)` |
| 覆盖面 | 所有 `kind == RANGED` 且 `not cone_spray` 的玩家武器（含升级形态 `arcane_gauntlet` / `gem_staff`，共 **15 把**）都必须有贴图，且路径**两两不同** |
| 例外 | 祭祀法杖 `cone_spray`（不生成弹体，字段沿用 mist 图）；木乃伊法杖沿用 `spr_bandage.png`（本来就是专属） |
| 敌人弹体 | 仍由 `EnemyRanged.bullet_texture` 场景参数注入（`spr_arrow_enemy.png`），⛔ 不进玩家武器表 |
| 美术规格 | 子弹 12×12、箭 16×8；朝向 **+X**；1px 描边 `#0B0E17` + 两档明暗 + 高光；颜色只从 `Palette` 取 |
| 可复现 | `.team/tools/gen_bullets.py`（Pillow）输出 14 张 PNG + `_bullets_preview.png`；改色/改形改这一个脚本重跑 |
| 测试锚 | `g09_shop_boss_waves::§21B ⑤`（全覆盖 / 两两不同 / 木制·宝石·内脏点名）、`g10_wiring_loot::_test_orb_ring_hold()`（法球用木制专属图） |

## §111 · 2026-10-25 · 每把武器独有攻击音效契约（D-332）

| 项 | 契约 |
| --- | --- |
| 唯一出处 | `WeaponLibrary.ATTACK_SFX`（25 条，id → key）；⛔ 不许在武器工厂里再写 `fire_sfx` / `melee_sfx` 字面量 |
| 分流 | `create()` 按 `w.is_melee()` 写 `WeaponData.melee_sfx`（近战）/ `fire_sfx`（远程），其余武器类型按远程处理 |
| 播放点 | 远程：`WeaponHolder._fire_gun()`（一次扳机一次）；近战：`WeaponHolder._begin_swing()`；锥形喷雾：`_tick_mist()` 按 `MIST_SFX_GAP` 续播 |
| 一次扳机一次 | 三连发/霰弹的**多颗弹体不各响一次**；⛔ 不许在 `_spawn_burst_bullet()` 或 `spawn_fan` 里加音效 |
| 文件规格 | `assets/audio/sfx/<key>.wav`，44100 Hz / 单声道 / PCM 16-bit / ≤ 0.6 s / 峰值 ≤ −3 dBFS / 无静音头 / 不循环 |
| 缺文件 | 静默降级（`Sfx` 契约不变）；⛔ 不许为"听不到"加代码兜底音 |
| 敌人音效 | `arrow` / `laser` / `enemy_windup` 等仍由敌人脚本直接播；⛔ 不塞进 `ATTACK_SFX` |
| 测试锚 | `g09_shop_boss_waves::_test_sfx_and_arrow()`：25 把文件齐全 + key 两两不同；手枪 = `fire`、武士刀 = `melee_katana` |
