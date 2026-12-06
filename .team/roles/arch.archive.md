# arch · 历史段全文归档（自动切分，原文未改动）

> 旧交付 / 旧判定原文在此，不随会话加载。
> 取用：`grep -n "<关键词>" arch.archive.md` → 按行号 read offset/limit。

## 三、C33 真值表：视觉附属节点是否随高度抬升（已实现 → 我复核为**正确**）

### 3.1 结构真值

| 事实 | 出处 |
| --- | --- |
| 高度轴只写 `Visual/Body.position.y` | `visual_height.gd:224-227`（`:227 _body.position.y = _body_base_y - z_visual`） |
| 组件按**硬编码路径**找 Body/Shadow | `visual_height.gd:109-110`（`"Visual/Body"` / `"Visual/Shadow"`） |
| `AimPivot` 与 `Visual` 是**兄弟**（同为 Actor 子节点） | `player.tscn:52`(Visual)、`:76`(AimPivot)、`:73`(VisualHeight 挂 Actor) |
| `Gun` / `MeleeArc` / `MeleeHitbox` 同在 `AimPivot` 下 | `player.tscn:79` / `:83` / `:88`；`MeleeHitbox/CollisionShape2D` `:95`（`position=(26,0)`） |
| 远程兵只有 `Barrel` 在 `AimPivot` 下 | `enemy_ranged.tscn:58` / `:60` |
| 近战兵 `Claw`（视觉）+ **`AttackHitbox`（判定）**同在 `AimPivot` 下 | `enemy_melee.tscn:62` / `:64` / `:68` / `:76` |
| `AimPivot` 每帧按瞄准角旋转（**在 `_physics_process`**） | `player.gd:128-130` → `:375 aim_pivot.rotation = aim_direction.angle()`；`enemy_base.gd:335` |
| 参数 | `z_max=28`（`visual_height.gd:53`）、`visual_gravity=900`（`:44`）、`launch_v0=300`（`:51`） |

### 3.2 为什么"改 `AimPivot.position.y`"是错的（两层）

1. **判定进高度轴（硬违规）**：`MeleeHitbox`（`player.tscn:88`）与 `AttackHitbox`（`enemy_melee.tscn:68`）是 `AimPivot` 子节点 ⇒ 抬 pivot 会把判定一起抬进高度轴，违反 `INTERFACE.md` §8「碰撞/判定/AI 全程 2D 平面」与 `D-21`/`D-22`。
   量级：近战判定最远点 = `0.36r + 0.72r = 1.08r`（`player.gd:438-439`，`r = melee_range = 68`，`weapon_library.gd:131`）⇒ 抬高后实际距离 `√(73.44²+28²) = **78.6px = 115.6% r**`，把 `D-28`/`C30` 已知的 108% 违规**放大到 115.6%**。
2. **方向错（几何原因）**：子节点的 `position` 是**父坐标系**偏移。直接 `position.y -= z` 只在枪口朝右时是向上：朝上（θ=-90°）→变成**向左**，朝左（θ=180°）→变成**向下**。必须做反向旋转补偿（或直接用世界系）。

### 3.3 已实现版本复核（T6，23:21~23:22）

| 位置 | 实现 | 复核 |
| --- | --- | --- |
| `visual_height.gd:69-79` | `@export var lift_paths: Array[NodePath]`，默认空 | 白名单式 ⇒ 未登记实体**零行为变化** ✅ |
| `visual_height.gd:153` `_resolve_lifts()` | 记 `{node, base, parent}` | 用 `base` 施加相对偏移，不覆盖场景初始偏移（与 `_body_base_y` 同口径）✅ |
| `visual_height.gd:250-262` | `offset = Vector2(0,-z).rotated(-parent.global_rotation)` → `node.position = base + offset` | **数学正确**：世界偏移 `Rot(θ)·p=(0,-z)` ⇒ `p=Rot(-θ)·(0,-z)` ✅ |
| `player.gd:112-117` | 只登记 `AimPivot/Gun`、`AimPivot/MeleeArc`；`:115` 显式注明 `MeleeHitbox` 不登记 | 与 §3.2 一致 ✅ |
| `enemy_base.gd:126-135` + `enemy_ranged.gd:48-54` + `enemy_melee.gd:34-35` | 远程 `AimPivot/Barrel`、近战 `AimPivot/Claw`；`AttackHitbox` 不登记 | ✅ |
| `visual_height.gd:187 reset_height()` / 落地分支 | 都会回到 `_apply_visual()` ⇒ 偏移还原 `base` | 无漂移 ✅ |

### 3.4 C33 残留偏差（**必须登记，不是 bug**）

| # | 偏差 | 数值 | 建议 |
| --- | --- | --- | --- |
| a | `MeleeArc`（视觉）抬起、`MeleeHitbox`（判定）留平面 ⇒ 浮空时刀光与判定圆错位 | 现状最远判定点 `73.44` vs 抬升后刀光原点 `√(73.44²+28²)=78.6 > 68`（**超出刀光 10.6px**）；`C30` 修法 A（收判定到 100%r）后 `√(68²+28²)=73.5`（**仍超 5.5px**） | **不要改判定**（§8 铁律）。把"允许偏差 ≤ `z_max`"写进 `INTERFACE.md` §8，否则下一位评审会按 §8 字面误判为违规 |
| b | 抬升方向滞后 ≤1 物理 tick（rotation 在 `_physics_process`，偏移在 `_process`：`visual_height.gd:197`） | ≤16.7ms，**无累积**（每帧绝对赋值） | 注释即可 |
| c | 枪口闪光（`player.gd:472`）与**子弹出生点**（`weapon_holder.gd:193`、`enemy_ranged.gd:136`）留平面 | 抛起瞬间 ≤28px 观感错位 | 出生点**必须**留平面（§8 明列"子弹"）；闪光本轮不建议改 |
| d | 抬升量是**亚像素位移** | 与 `Body`（`:227`）**同源**，非 C33 引入 | 取整需设计/美术一起裁决，本轮不动 |
| e | `AimLine`（`player.tscn:99`）、`TargetMarker`（`:104`）、`Telegraph`（`enemy_ranged.tscn:64`）留平面 | —— | **正确**：它们表达的是**判定平面**，不该跟随身体 |

---


## 四、C32 真值表：相机「跟随 + 贴边夹紧」（已实现 → 我复核为**正确**）

### 4.1 现状

| 项 | 值 | 出处 |
| --- | --- | --- |
| 视口/窗口 | **640×360** / 1280×720，`stretch=viewport`+`scale_mode=integer` | `project.godot:25-30` |
| `zoom` | `Vector2(1,1)`（D-02） | `main.tscn:32` |
| `limit_*` | `0/0/864/544`（初始；运行时由 `_configure_camera()` 重设） | `main.tscn:33-36`；`game.gd:724-727` |
| `position_smoothing_enabled/speed` | `true` / `7.0` | `main.tscn:37-38`；`game.gd:728-729` |
| **`limit_smoothed`** | **`true`（23:19:27 刚落盘，两处都写）** | `main.tscn:39`；`game.gd:733` |
| 跟随 | 每帧 `camera.global_position = player.global_position` | `game.gd:753-756` |
| 复位 | `_reset_shake()`：`offset=0`→`global_position=player`→`reset_smoothing()` | `game.gd:744-751` |
| 调用点 | `_start_run()`（`:445`配→`:452`复）、`_next_room()`（`:699`）、`enter_dev_mode()`（`:289`/`:290`）、`exit_dev_mode()`（`:309`/`:310`）、暂停路径（`:255`）、`_on_player_died`/`_finish_run` | `game.gd` |
| 震动 | `offset = rand(-1..1) * _shake² * 12.0 * SCALE`；`CAP=1.6`、`DECAY=3.2` | `game.gd:709/712/714/766-771` |

### 4.2 两种配置的具体后果（依据 Godot 源码，非推测）

`Camera2D::get_camera_transform()` 有**两段夹紧**（[`scene/2d/camera_2d.cpp`](https://raw.githubusercontent.com/godotengine/godot/master/scene/2d/camera_2d.cpp)）：
① `limit_smoothed==true` → 先夹**目标** `camera_pos`；② 平滑 `smoothed = lerp(smoothed, camera_pos, c)`；③ **仅当 `!position_smoothing_enabled || !limit_smoothed`** 才对最终 `screen_rect` **硬夹紧**；④ `offset` 在③**之后**叠加。
默认值见 [`scene/2d/camera_2d.h`](https://raw.githubusercontent.com/godotengine/godot/master/scene/2d/camera_2d.h)：`limit_smoothing_enabled=false`、`limit_enabled=true`、`position_smoothing_enabled=false`、`ignore_rotation=true`。

| 配置 | 贴边表现 | 越界风险 |
| --- | --- | --- |
| `false`（23:17 前现状）+smoothing | **贴边死区**：目标未夹紧 ⇒ 内部平滑值跑到限位**外**，回头时相机被"钉住"直到内部值回到框内；恢复延迟 ≈ `(s₀−hi)/v`，本房最坏 **x 245/180≈1.4s、y 105/180≈0.6s**（玩家可达 `x∈[75,789]`、`y∈[75,469]`，`v=180px/s`） | 无（③兜底） |
| `true`（现在）+smoothing | 死区消失（平滑作用在已夹紧的目标上） | **③ 被跳过**：`smoothed` 一旦落框外就**真画出房间外**（首帧 `first=true`、改 `limit`、或写 `camera.global_position` 后未 `reset_smoothing()`） |

⇒ 正确性依赖隐式约定：**`smoothed` 必须始终在框内**（初始在框内 + 框是凸集 + 每次改 limit/瞬移后紧跟 `_reset_shake()`）。已核 6 处调用点**全部满足**（都是"`_build_room()` 放好玩家 → `_configure_camera()` → `_reset_shake()`"）。
⚠ **脆弱点**：`_configure_camera()`（`game.gd:721-733`）本身**不**调 `reset_smoothing()`，正确性靠调用者配对 ⇒ 建议末尾补一句（幂等、零风险）。

### 4.3 四角断言：允许区间公式（逐项核对已落盘版本）

`tests/auto_test.gd:1638-1710 _test_camera_follows_and_clamps_at_walls()`（`:79` 已注册，`:1624` 为 C32 段）：

```
vp        = camera.get_viewport_rect().size / camera.zoom   # 640×360（zoom=1）
half      = vp * 0.5                                        # (320,180)
centre_lo = Vector2(limit_left, limit_top)    + half        # (320,180)
centre_hi = Vector2(limit_right, limit_bottom) - half       # (544,364)
allow(c)  : centre_lo <= c <= centre_hi
want      = player_pos.clamp(centre_lo, centre_hi)          # 屏幕中心期望值
断言对象  = camera.get_screen_center_position()             # ← 唯一有意义的 API
第二证据  = get_viewport().get_canvas_transform() → 可见世界矩形 ⊆ 房间矩形
```

- 普通房（864×544）：`x∈[320,544]`、`y∈[180,364]`；开发者房（1600×1088，`game.gd:53-54`）：`x∈[320,1280]`、`y∈[180,908]`。
- **前提必须断言**房间 > 视口（`:1650` 已有）。若某轴房间 < 视口，Godot 改为**居中**（源码 `Split the limit difference`），`clamp(lo,hi)` 会反过来。
- **两个不能用作断言的 API**：`camera.global_position`/`camera.position`（= 玩家原始位置，贴边时**必然在框外**）、`camera.get_camera_position()`（= `camera_pos`，`limit_smoothed=false` 时**未夹紧**）。测试用 `get_screen_center_position()` ✅（`:1687`）。
- **必须先清 `offset`**：`offset` 在夹紧**之后**叠加（④）⇒ 开火震动期间视野**合法地**越界 `≤|offset|`（霰弹 `0.8²×12=7.68px`；防御上限 `1.6²×12=30.72px`）。测试在 `:1665` 与四角循环内（`:1683`）各调一次 `main._reset_shake()` ✅ ⇒ 断言精确（容差 1.5px）。
- 覆盖面缺一块：`:1490`/`:1606` 只断言了 limit **值**，**没有**断言大房间（1600×1088）下不越界 ⇒ 建议补一组四角。
- 顺手确认一次 `camera.is_limit_enabled()` 应为 `true`（4.7 类默认值，场景未写）。

---


## 五、C28 架构边界：地形 2.5D

### 5.1 真值

| 项 | 值 | 出处 |
| --- | --- | --- |
| 地形外观**唯一**入口（墙/掩体） | `ArenaFloor._draw()` → `draw_texture_rect(tex, rect, tile=true)` | `arena_floor.gd:41-52`、`:54-61` |
| 当前引用 = **旧平面贴图** | `tile_floor/wall/crate.png` | `arena_floor.gd:24-26`（该文件 mtime **21:07:47，未改**） |
| 碰撞与画分开 | 碰撞体只在 `game.gd` 造、**不带外观** | `game.gd:552-566 _add_solid()` |
| **美术侧已交付** | `美术规范.md` **§七.7**（:742 起）：顶面 `#4A5474`/侧面 `#2A3145`（+190.4%）、**侧面高 8px = CELL/4 贴矩形南边外侧**、4 张新贴图 | `美术规范.md:778-791`、`:801-809`、`:825-828`；`assets/tiles/{tile_wall_top 64×32, tile_wall_face 32×8, tile_crate_top 64×64, tile_crate_face 32×8}.png`（23:19:30） |
| **程序侧未接线** | `arena_floor.gd:24-26` 仍 preload 旧贴图；§7.7.4 明写"旧 `tile_wall/crate.png` 字节冻结，程序必须显式改指向才生效" | 上两行 |
| 绘制顺序 | `World/Floor`→`World/Walls`→`Entities`(y_sort)→`Bullets`(z_index=10) | `main.tscn:12,14,19,21-22,27-28` |
| 墙段尺寸 | `368×64`（上下）、`64×144`（左右） | `game.gd:506-515`（`cx=432`,`half_door=64`,`WALL=64`） |
| 掩体尺寸 | `2~3 × 2~3` 格 ⇒ 64/96 | `game.gd:571-592`（`:580-585`） |

### 5.2 允许 / 禁止

**允许**：只改 `arena_floor.gd`（换贴图指向 + 顶面/侧面两段绘制）。**最小改动面 = 1 个文件**——`_wall_rects`/`_pillar_rects` 已经由 `floor_node.setup(...)` 灌入（`game.gd:316`/`:464`），侧面条带可由矩形南边 `r.position.y + r.size.y` 推导 ⇒ **不必改 `game.gd`、不必改场景、不必改任何碰撞体**。

**禁止（防返工）**：
1. ❌ 改 `zoom`（`main.tscn:32` 恒 `1,1`，D-02）；8px 侧面必须是**贴图像素**，不许 `scale`/`region` 缩放（D-21/《美术规范》§4.1）。
2. ❌ 独立 `CanvasLayer`（D-05；"不随镜头缩放"用 `1/zoom` 反向补偿实现，独立 CanvasLayer 已实测否决）。`ArenaFloor` 留在**世界画布**。
3. ❌ 动 `y_sort_enabled`（`main.tscn:22`）、把 `Walls` 移入 `Entities`、给地形加 `z_index`（`Bullets` 已占 `z_index=10`，`main.tscn:28`）。
4. ❌ 改碰撞矩形尺寸（8px 侧面**不进碰撞盒**，§7.7.5）；❌ 改判定（D-28）。
5. ❌ 改旧贴图 `tile_wall.png`/`tile_crate.png` 字节（§7.7.4 冻结）。

**两个门槛（与美术确认，别自己拍）**：
- 顶面贴图 **64×32**，而墙段长 `368`（`368 mod 64 = 48`）、侧面 `144`（`mod 32 = 16`）、掩体 `96`（`mod 64 = 32`）**都不整除** ⇒ 平铺必然在墙段末端/96 掩体上**裁半块**。§7.7 验收第 6 条只要求"边缘不得画轮廓线"，视觉上大概率可接受（贴图自带 32px 砖缝），但**必须截图确认**，否则会出现"掩体中间多一条竖缝"。
- **地形渲染点有 3 处**，C28 只覆盖 ①：① `ArenaFloor._draw()`；② **门挡板** `game.gd:531 _make_rect_visual(...,ENEMY_DARK)`（单色平面矩形）；③ **开门光带** `game.gd:675-683 OpenMark`。②③ 在 `World/Walls`，做成 2.5D 后会与新顶面/侧面风格不一致 ⇒ 建议本轮只做①，②③ 登记为后续。
- **"墙能不能挡住实体"不是 C28 的范围**：`World` 在 `Entities` 之前 ⇒ 地形**永远画在实体之下**（实体永远最上层）。要遮挡需改排序结构（独立立项）。C28 只加立体感，**不承诺遮挡**。

---


## 六、「改 X → 连带影响 Y」清单（交给 code/T6）

| 改这个 | 会连带影响 | 依据 |
| --- | --- | --- |
| `AimPivot.position.y`（错误做法） | `MeleeHitbox`（`player.tscn:88`）、`AttackHitbox`（`enemy_melee.tscn:68`）随之上移 ⇒ 判定进高度轴；近战实际射程 `1.08r → 115.6%r` | `INTERFACE §8`、`D-21/22`、`D-28`/`C30` |
| 在 `AimPivot` 子节点写 `position.y` 而不做反向旋转 | 抬升方向随瞄准角旋转（朝上→向左抬） | `player.gd:375`、`enemy_base.gd:335` |
| `lift_paths` 里加任何 `Area2D`/`CollisionShape2D` | 判定进高度轴（同上） | `visual_height.gd:76-77`（已写警告） |
| 抬 `MeleeArc` 但不抬 `MeleeHitbox` | 浮空时刀光/判定错位 ≤ `z_max=28px`（`78.6 > 68`） | `player.gd:436-446`、`visual_height.gd:53` |
| `_configure_camera()` 改 limit 而之后不 `reset_smoothing()` | `limit_smoothed=true` 下**没有**最终硬夹紧 ⇒ 直接画出房间外 | `game.gd:721-733` vs `:744-751` |
| 把 `arena_size` 改到小于视口（<640 或 <360） | 夹紧退化为"居中"，四角断言的 `clamp(lo,hi)` 失效 | Godot `camera_2d.cpp`（`Split the limit difference`） |
| 开火震动（`offset`） | 视野在夹紧**之后**越界 `≤|offset|`（霰弹 7.68px / 上限 30.72px）⇒ **四角断言必须在 `offset==0` 时跑** | `game.gd:766-771`、`camera_2d.cpp` ④ |
| `C30` 收判定（108%→100%） | 近战射程数字变（`player.gd:438-439` 两个常量）；C33 错位量由 10.6px 降到 5.5px | `D-36`、`C30` |
| C28 换顶面贴图 | 门挡板外观（`game.gd:531`）与新地形风格不一致（一致性问题，非功能） | `game.gd:523-533` |
| 给地形加 `z_index` | 与 `Bullets` 的 `z_index=10` 抢层 | `main.tscn:27-28` |
| 任何"为了抬升"改 `Visual`/Actor 的 `position.y` | 同时污染 `y_sort` 排序与逻辑位置 | `main.tscn:22`、`visual_height.gd:19-22` |

---

