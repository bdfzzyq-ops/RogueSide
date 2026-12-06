# 测试 owner（`test`）职责卡

> **维护者：`test`**（写作用域排他：`.team/tools/**`、`.team/roles/test.md`、`.team/live/test.md`）。
> ⛔ **只读**：`tests/**`（`code` 独占）、`scripts/**`、`scenes/**`、`project.godot`、`assets/**`、
> `Design/**`、`AGENTS.md`、`.team/{STATE,BOARD,INTERFACE,DECISIONS,OUTBOX}`。
> **最后更新：2026-10-09 07:5x**（task-5 基线/C32/素材 + task-7 五项最终快照复核）
> 本卡所有数字都是**我自己跑出来的**；每条带**命令 + 脚本路径 + 快照 mtime**。

---


> **本卡已瘦身**：正文=## 0. 三条铁律（本卡的存在理由） + ## 1. 基线复跑（实测原样） + ## 6. task-7 最终快照独立复核（C32 / C33 /  + ## 7. 对外需求；历史 4 段全文在 `test.archive.md`，用时先 grep 别整读。

## 索引 · 已归档段（行号 = 归档文件内该段标题所在行）

- ## 2. C32 四角断言（独立交付，团队级工具） → `test.archive.md:7`
- ## 3. 素材独立复核（逐帧 alpha 包围盒，本体口径 D-12'） → `test.archive.md:65`
- ## 4. `.team/tools/` 工具清单（团队级、版本化） → `test.archive.md:91`
- ## 5. 待办（我这边未完成的） → `test.archive.md:107`

---

## 0. 三条铁律（本卡的存在理由）

1. **只报自己实测的数字** —— 不接受任何一方的"口头达标"或自述（含组长自述、程序自述）。
   任务书里的"预期 6 条失败"就被实测否掉了，见 §1.2。
2. **引用任何数字前先看 mtime**（`AGENTS.md` §7 / `D-10`）。测试数与素材像素都是**活值**：
   `tests/auto_test.gd` 在 23:14:44 → 23:22:33 之间从 73608 B 涨到 83852 B。
   ⇒ 报数必须写「**数字 + 快照 mtime + 文件大小/SHA256**」三件套。
3. **同一时刻只允许一个 Godot 实例**（本卡新增，2026-10-08 23:28 实测）：
   两个 `--headless ... auto_test.tscn` 会共用 `App.use_test_environment()` 的
   `user://_test_*.tres`，**互相抢档**，双方结果都不可信。实测：23:22:35 与 23:22:38 各起一个
   （`code` 的 + 我的）。
   ⇒ 复跑前先 `Get-CimInstance Win32_Process -Filter "Name like '%Godot%'"` 确认只有一个；
   第二个实例应先结束**自己**的那个。
4. **"进程不退出"不等于"慢"，先怀疑编译错误**（2026-10-08 23:30 实测）：
   `auto_test.gd` 一旦有 **parse error**，`auto_test.tscn` 的 `_ready()` 不跑 ⇒ `quit()` 永不调用
   ⇒ headless 进程**无限运行 + 烧 CPU + 无任何输出**。判据：**输出直写文件**（`*> 日志`，不要管道过滤），
   看到 `SCRIPT ERROR: Parse Error` 就停下修，别等。
5. **写完 `.gd` 先 `--check-only`**（2026-10-09 07:5x 实测，成本 1 秒）：
   `& 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' --check-only --script res://你的.gd`
   —— 只解析、不启动游戏、不做断言。**我两次 parse error 都是靠它定位的**；先过它再真跑。
6. **涉及游戏逻辑的等待一律 `physics_frame`**：`Variant` 循环变量 + `:=` 会 parse error；
   而用 `process_frame` 等"冷却/状态机/输入 `just_pressed`"会得到**假失败**（无头渲染帧 dt 极小）。
   强制进入某状态（如 `weapons._begin_swing()`）的探针**用完必须 `reset()`**。

---


###1. 基线复跑（实测原样）

### 1.1 ✅ 有效快照（**唯一实例**，跑前跑后 mtime 不变）

| 项 | 实测值 |
| --- | --- |
| 命令 | `D:\Godot\Godot_console.exe --headless --path "D:\Project\Game" res://tests/auto_test.tscn` |
| 引擎 | Godot **4.7.2.stable.official.ed1daf0bf** |
| 快照 | `tests/auto_test.gd` mtime **2026-10-08 23:14:44** / **73608 B** / SHA256 `38A3D6A9CE05E1513433522AA2B39BAD2EFB4BF705E677836C7D98C91CAC35BC` / 39 个 `_test_*` |
| **结果** | **`检查 200 项，失败 0 项` / `RESULT: PASS` / 退出码 0** |
| 失败断言 | **0 条**（既没有 C25/C26 的，也没有任何其他类） |
| 跑的时刻 | 2026-10-08 **23:18:2x ~ 23:18:5x**（复跑前后 mtime 均为 23:14:44，见 §1.2 的核对） |
| 唯一 `ERROR` 日志 | `user://_test_save.tres:1 - Parse Error: Expected '['` —— 来自「坏档兜底」用例**故意**写入的非法 `.tres`，用例本身 `PASS`（与 `STATE.md` §9 的记载一致） |

### 1.2 ❌ 任务书预期的「6 条失败全属 T6 的 C25/C26」**不成立**

- 任务书假设「T6 的 C25/C26 未收口 ⇒ 6 条失败」。**实测该前提已消失**：
  `live/t6-code.md` 于 **23:17:52** 转 `done`（T6 自述 200 项 0 失败），
  我在 **23:18** 独立复跑得到 **200 项 / 0 失败 / PASS / 退出码 0**，与 T6 自述**一致**。
- ⇒ **没有失败断言需要归属，也就无需向 `.team/INBOX.md` 追加**（任务书要求的追加条件未触发）。
- ⚠ 但**"一致"只对 23:14:44 这个快照成立**。同一文件 23:22:33 已被改成 42 个 `_test_*` /
  207 处 `_check(`，**当前快照的数字见 §1.3**。

### 1.3 ❌ 当前快照（23:22:33）**无法运行** —— GDScript 解析错误（**这是我实跑撞到的硬故障**）

**单独运行（23:30:19，无并发实例），原样输出**（证据日志 **`.team/tools/baseline-run.log`**，可 `read`）：

```
Godot Engine v4.7.2.stable.official.ed1daf0bf
SCRIPT ERROR: Parse Error: Cannot infer the type of "want" variable because the value doesn't have a set type.
   at: GDScript::reload (res://tests/auto_test.gd:1175)
ERROR: Failed to load script "res://tests/auto_test.gd" with error "Parse error".
```

| 项 | 实测 |
| --- | --- |
| 快照 | `tests/auto_test.gd` mtime **23:22:33** / **83852 B** / SHA256 **`3A8BD34C13463286FA10FA68B370A39982DB78826C8E77EBAF2C7F0C4DD5F21C`** / **42 个 `_test_*`** / 207 处 `_check(` |
| 新增用例 | `_test_shadow_alpha_curve` @L1160（C34）、`_test_camera_follows_and_clamps_at_walls` @L1638（C32）、`_test_weapon_visuals_lift_with_height` @L1719（C33） |
| **故障点** | `auto_test.gd:1170-1175`：`for t in [0.0, 0.5, 1.0]` 里 `t` 是 `Variant` ⇒ `var want := 0.55 - 0.15 * t` 无法推断类型。修法：`for t: float in […]` 或 `var want: float = …` |
| **连带后果（关键）** | 脚本加载失败 ⇒ `auto_test.tscn` 的 `_ready()` 不执行 ⇒ **`quit()` 永不被调用 ⇒ `--headless` 进程永不退出、持续烧 CPU** |
| 结果 | **没有任何"检查 N 项"输出；退出码 = 不适用（进程需人工结束）**。我的实例（PID 46608/50568 与 66568/47880 两次）均在取证后结束 |

**⚠ 据此更正我在 23:28 给组长的中间结论**：23:22:35（`code`）与 23:22:38（我）两个实例"双双 6 分半不退出"的**真因是这个 parse error**，
**不是**"两个实例抢 `user://_test_*.tres`"。两个实例并发**确实**是需要避免的（会互相污染 `_test_*.tres`），
但它**不是**那次挂死的解释 —— 单独跑（23:30:19，全机只有我一个实例）**同样挂死且同样报这个 parse error**，
构成**受控对照**：

| 快照 | 并发情况 | 结果 |
| --- | --- | --- |
| mtime **23:14:44** / SHA256 `38A3D6A9…` | 单独 | ✅ **检查 200 项，失败 0 项 / PASS / 退出码 0** |
| mtime **23:22:33** / SHA256 `3A8BD34C…` | 两个实例 | ❌ 6 分半不退出（无输出） |
| mtime **23:22:33** / SHA256 `3A8BD34C…` | **单独** | ❌ **parse error @L1175，不退出** ⇒ 与并发无关 |

> ⇒ **X1 的裁定依据**：`BOARD.md` 的"200 项 / 失败 6 项"与 `live/t6-code.md` 的"200 项 / 0 失败"**标的都是已被覆盖的快照**；
> **当前快照（23:22:33）跑不出来**（编译不过）；**唯一有效的独立复跑 = 23:14:44 的 200 项 / 0 失败 / PASS / 退出码 0**。

### 1.4 「外部证据」栏（⚠ **不是我实测的**，仅登记我读到的文件内容，供 task-7 起跑参考）

| 来源（文件 mtime） | 内容 | 我是否复核 |
| --- | --- | --- |
| `tests/auto_test.gd` **23:31:35** / SHA256 `D628F568…` | `code` 修掉 L1175 后能编译 | ❌ 未跑（当时 `code` 正在跑，我的守卫检测到已有 Godot 实例 ⇒ 自动跳过） |
| `.team/tools/_code_test.log`（**23:32:24**，`code` 自己的日志） | `检查 256 项，失败 1 项 / RESULT: FAIL`；唯一失败 = **`C29 远程缺 fire 帧 → 回退 walk   animation=idle`**（`:235`） | ❌ **非我实测**，只是读了它的日志 |
| `tests/auto_test.gd` **23:32:36** / 92281 B / SHA256 `39C4E934…` | 又在涨（> 上面那次跑的快照）⇒ **上面那 256 项已经过期** | ❌ 未跑 |
| `.team/tools/_code_parse.log` | `Compile Error: Identifier not found: App`（`player.gd:424` 起）—— 属 **D-38** 那一类（工程未扫 / class cache 缺），**与 §1.3 的 parse error 不是同一件事** | ❌ 非我实测 |

> **纪律**：本节数字**不得**当作"测试基线"引用；只有 §1.1（我实跑）与 task-7（我实跑新快照）算数。

> **组长 X1 裁定（2026-10-08 23:3x，依据上面 §1.1~§1.3 的实测）**：`200/0` 与 `200/6` **都不是坏结果**，
> 两者标的都是**已被超越的旧快照**；**X1 已结案**。现行数字以 code 最新日志的 **256 项 / 1 失败**
> 为"程序侧参考值"，**最终以 task-7 我在新快照上的原样复跑为准**。
> 另：`_code_parse.log` 的 `Identifier not found: App` 经组长判定 = **清 `.godot/` 后未重新扫工程**
> （自动加载未注册，与 `class_name` 同源，`AGENTS.md` §6 第 8 条），**不是代码 bug** —— 已在 §1.4 标注。

---


###6. task-7 最终快照独立复核（C32 / C33 / C34 / C30 / C29）

> 全部命令、原样输出与快照指纹见下。**我跑的就是这个快照**（跑前/跑后指纹逐字节相同）。
> 日志：`.team/tools/_test_final.log`（基线）、`camera_corners.log`、`final_verify.log`（五项复核）。

### 6.1 快照指纹

**轮次 A（基线 + C32 独立脚本）—— 冻结于 2026-10-08 23:35:44，跑后（23:37:15）逐字节相同** ✔

| 文件 | mtime | SHA256 |
| --- | --- | --- |
| `tests/auto_test.gd` | 23:32:51 | `407E5163BB11EE4A5E366431DA18F74B7851A10E12AF427CE4A5F952C7173901` |
| `scripts/actors/player.gd` | 23:31:01 | `FD6B02210FFA01788A3F6C9677589407C5A11D9BB839F2F3C80BAE2E24FD30C0` |
| `scripts/components/visual_height.gd` | 23:22:22 | `8EDF65B923E7F3F2586E2A0DCC8BCCFCE7914818D7112E62F927EF341DCE244A` |
| `scenes/main.tscn` | 23:19:27 | `EABB5547E9822E6A9C1C7034AB6BCE9B339399CCCD36D5CC2E9F04F36ABC2C54` |
| `scripts/level/game.gd` | 23:32:53 | `3D96D301FFB7271D5CF1E074F39A54A23E3F5459CA6B1007787FF445C51A725A` |

**轮次 B（五项复核 `final_verify_test.gd`）—— 冻结于 2026-10-09 07:53:56，跑后（07:54:36）逐字节相同** ✔

| 文件 | mtime | SHA256 |
| --- | --- | --- |
| `tests/auto_test.gd` | 07:53:53 | `66F43F6BD5ED552D59C833178BF0215A825C3674AF28C6CFB0A9ECDAE0ECF5AC` |
| `scripts/actors/player.gd` | 23:31:01 | `FD6B0221…E24FD30C0`（未变） |
| `scripts/components/visual_height.gd` | 23:22:22 | `8EDF65B9…1DCE244A`（未变） |
| `scenes/main.tscn` | 23:19:27 | `EABB5547…36ABC2C54`（未变） |
| `scripts/level/game.gd` | 07:52:43 | `A5DFA3123E0DCFEB39B3EAD9D57AED59AEB031EC177D806070DDF3E910CB3133` |

> ⚠ **快照在轮次之间移动过两处**（不是我的原因，`code` 在写 task-8）：
> `game.gd` 23:32:53 → **07:52:43**、`auto_test.gd` 23:32:51 → **07:53:53**。
> ⇒ **§7.2 的 274 项只对轮次 A 的 `auto_test.gd`（`407E5163…`）成立**，对 07:53:53 的新版本**不成立**（未复跑）。
> §7.3 的五项复核对**轮次 B**成立。

### 6.2 基线复跑（轮次 A，单实例）

```
& 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn *> .team\tools\_test_final.log
→ 检查 274 项，失败 0 项
→ RESULT: PASS
→ EXIT=0（跑 23:36:00 → 23:36:37）
```
- **失败断言：0 条**（274 项全 PASS）
- 唯一 `ERROR` 是既有坏档夹具 `user://_test_save.tres`（`_test_save_corruption_recovery` 故意造，紧跟 PASS）
- ⚠ 该 274 只对 `auto_test.gd` mtime **23:32:51** / `407E5163…` 成立

### 6.3 五项复核（轮次 B，`final_verify_test.gd`，55 项 / 0 失败 / EXIT 0）

命令：`& 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' --script res://.team/tools/final_verify_test.gd *> .team\tools\final_verify.log`

| 项 | 我量到的数（原样取自日志） | 结论 |
| --- | --- | --- |
| **C32 普通房间** | limit=(0,0)~(864,544)；四角中心 =(320,180)/(544,180)/(320,364)/(544,364)；越界四角同样被夹紧；中部跟随 = 玩家 (432,272) | ✅ 8 测点 + 跟随全 PASS |
| **C32 开发者大房间** | arena=**1600×1088**、limit=(0,0)~(1600,1088)；四角中心 =**(320,180)/(1280,180)/(320,908)/(1280,908)**（测点2 原样：`中心=(1280.00,180.00)…视野露出 0.000px`） | ✅ `_configure_camera()` 跟着大房间走，退出后回到 864×544 |
| **C32 瞬态** | 9 测点逐帧采样，视野最坏露出 **左 0.000 / 上 0.000 / 右 0.000 / 下 0.000 px** | ✅ 过渡过程也不露出 |
| **C33** | 3 个瞄准方向（右 / 上 / 左上 45°）：`AimPivot/Gun` 与 `AimPivot/MeleeArc` 世界系 **Δ=(0.00,-20.00)**（z=20 时），`AimPivot/MeleeHitbox` **Δ=(0.00,0.00)** | ✅ 反向旋转补偿生效；判定留平面 |
| **C34** | 基准 `color.a`=**0.5500**、导出 `shadow_min_alpha`=**0.4000**、`z_max`=28；t=0/0.5/1.0 最终 alpha = **0.5500 / 0.4750 / 0.4000**（= 0.55−0.15t），全部 ≥0.35；影子 scale 1.000/0.775/0.550 | ✅ 与 C34 目标值精确一致 |
| **C30** | 武士刀 `melee_range=68.00`；判定圆 圆心x=**24.480**、半径=**43.520** ⇒ **最远 = 68.000 = 100.0% range**；`MeleeHitbox.position=(0,0)`；视觉刀光 34 点、最远 **68.00**、半角 **60.00°** = `melee_arc_deg 120°` 的 0.5× | ✅ 判定不再 > 视觉 |
| **C30 消弹幕（实测谓词边界）** | 视觉半角 60.00°：角内 **58.9° → 削掉**；角外 **61.1° → 保留**；超距 → 保留 | ✅ `+12°` 确已删除（旧行为会让"角外"那条失败） |
| **C29 ① 远程有 `fire` 帧** | 观察序列 `[idle, fire, idle]` | ✅ 播 `fire` |
| **C29 ② 删掉 `fire` 帧** | 序列 `[idle]`，**从未出现 `fire`、不崩** | ✅ 优雅回退 |
| **C29 ③ 近战有 `melee` 帧** | 序列 `[idle, melee]` | ✅ 播 `melee` |
| **C29 ④ 删掉 `melee` 帧** | 挥砍中动画 = `walk` | ✅ ATTACK 分支回退 |

### 6.4 ⚠ 我自己的两次误报（留档，避免别人重踩）

| # | 现象 | 真因（**是我的测试脚本，不是产品**） |
| --- | --- | --- |
| 1 | 第一版 `final_verify_test.gd` 报 C29 ①/③ FAIL（动画恒 `idle`） | 我用 `process_frame` 等、且 `Input.action_press` 后只等 2 帧 —— 玩家逻辑在 `_physics_process`。改 `physics_frame` 后 ③ 立刻转 PASS |
| 2 | 改完 ① 仍 FAIL（③ 已 PASS） | **C30 的 `weapons._begin_swing()` 留下武器冷却**，而我的 `_wait()` 是渲染帧（无头下 dt 极小、游戏时间几乎不前进）⇒ 冷却不衰减 ⇒ 后续开火被静默挡掉。**修法：C30 收尾 `weapons.reset()`；C29 的等待改物理帧** |
| 3 | 一轮跑到 5 分钟无输出 | **机器休眠**（时钟 23:40 → 01:42 → 07:51），非死循环。判据：进程 CPU 只有 1.5s、日志停在半途 |
> 教训写进 §0 铁律：**涉及游戏逻辑的等待一律 `physics_frame`**；`_begin_swing()` 这类"强制进入某状态"的探针**用完必须 `reset()`**。

### 6.5 交叉验证（与 `code` 的独立结论）

| 项 | 我（独立脚本） | `code`（`tests/auto_test.gd`） | 一致？ |
| --- | --- | --- | --- |
| C32 四角 | `get_screen_center_position()`，**不关碰撞**、自然平滑 600/300 帧、逐帧采样瞬态 | `get_screen_center_position()` + `get_canvas_transform()`，**关掉玩家碰撞**、`_reset_shake()` 后 8 帧 | ✅ 同结论（两套独立路径） |
| C34 | 实测 alpha 0.550/0.475/0.400 | 声称同曲线 | ✅ |
| C30 | 判定最远 100.0%、消弹幕角外 1° 不削（**实测谓词边界**） | 数值 + 55°/65° 用例 | ✅ |
| C29 | 播放序列 `[idle,fire,idle]` / `[idle,melee]` / 回退 `idle`、`walk` | 两条回退用例 | ✅ |

---

---


###7. 对外需求

| # | 对谁 | 需求 | 为什么 |
| --- | --- | --- | --- |
| T-R1 | **`lead`** | 任何"测试已通过"的引用都必须带**快照**（`auto_test.gd` mtime + 大小/SHA256 + 项数/失败数）。`STATE.md` §9 现在写「143 项」、`KICKOFF.md` §一 写「143 → 200」；**23:22:33 之后是 42 个 `_test_*`，143/200 都已过期** | 同一文件 1 小时内从 28 → 91 → 143 → 200 → 42 函数，是 `D-10` 的活样本 |
| T-R2 | **`lead` / `code`** | **同一时刻只允许一个 Godot 实例**；`code` 若在跑 `auto_test.tscn`，请在 `live/code.md` 的 note 里写明"正在跑测试"，避免别人再起一个 | 23:22:35+23:22:38 两实例并发会互相污染 `user://_test_*.tres`（⚠ 但它**不是**那次挂死的原因，见 T-R7） |
| T-R7 | **`code`** | **修 `auto_test.gd:1175` 的 parse error**（`for t in [0.0,0.5,1.0]` ⇒ `t` 为 `Variant` ⇒ `var want := 0.55 - 0.15*t` 推断失败）。修完请通知我与时 | 当前快照（SHA256 `3A8BD34C…`）**编译不过**，`quit()` 不被调用 ⇒ 任何 `--headless` 跑法都会永久挂住、烧 CPU。这也是"200 项"这一代数字**无法复核**的唯一原因 |
| T-R8 | **`lead`** | 建议把 **D-38 的"新增 class_name 需先扫工程"** 扩写成"**两类** headless 挂死"：① 缺 `global_script_class_cache.cfg`；② **`auto_test.gd` 任何 parse error**（本次实测）。判据统一为：**输出直写日志文件**，看到 `Parse Error` 即停 | 第二次踩同一个坑的成本很高：一次挂死 = 6 分半 + 工具调用被锁 |
| T-R3 | **`code`** | 跑完 `auto_test.tscn` 后请**贴出「检查 N 项，失败 M 项」原文**（不要只写"全绿"）。我需要用**原样文字**做交叉核对 | 验收标准 ①：实测原样，不接受概化表述 |
| T-R4 | **`lead`** | `live/*.md` 的 `at:` 字段**不可信**（实测：`t6-code.md` note 写 `at: 23:20`，mtime 却是 23:17:52；`lead.md` note 写 `at: 23:32`，mtime 23:21:40）。⇒ 状态判定**一律以 mtime 为准** | `AGENTS.md` §7.1：mtime 才是判据 |
| T-R5 | **`code`** | 新加的 42 个 `_test_*` 用例若含**长时间等待**（`_wait`/`_wait_process` 累计），请在用例注释里给出**预期墙钟时长**；否则无法区分"慢"与"挂" | 23:22 那次 6 分半无输出，我无法判定是挂还是慢 |
| T-R6 | **`lead`** | C32 的 `limit_smoothed=true` 已在 `main.tscn:39` 落盘（mtime 23:19:27）。建议把「四角断言」的**接受口径**固化为本卡 §2.2 的两个不等式区间，写进 `BOARD.md` C32 验收 | 现在只有"不越界"这句话，没有可判定的区间 |
| **T-R9** | **`lead` / `code`** | **快照在 task-7 执行期间移动了两处**：`game.gd` 23:32:53 → **07:52:43**、`auto_test.gd` 23:32:51 → **07:53:53**（我冻结轮次 A 之后）。⇒ **§6.2 的「274 项 / 0 失败」只对轮次 A 的 `auto_test.gd`（`407E5163…`）成立**；**新版本我没有复跑**。若要让"现行基线"可引用，请在 code 收工后让 `test` 再跑一次（单实例） | 没有快照的测试数字都是漂移源（`D-10`）；这正是 `BOARD.md` 的"274 / 0"与 `BOARD.md:38` 的"200 / 6"打架的同一类问题 |
| **T-R10** | **`code`** | 写测试时请用 **`for t: float in [...]`** 或显式 `var x: float =`。`Variant` 循环变量 + `:=` 推断是 4.7 直接报 **parse error** 的坑（`auto_test.gd:1175` 已踩一次） | parse error ⇒ `_ready()` 不跑 ⇒ `quit()` 不调用 ⇒ **进程永不退出**（我一晚上撞了两次，第二次是我自己） |
| **T-R11** | **`code`** | 加 `_test_*` 用例时，凡"要让游戏时间真的前进"（等冷却衰减、等状态机、等输入 `just_pressed`）**必须等 `physics_frame`**，不要等 `process_frame`；无头下渲染帧 dt 极小，游戏时间几乎不前进 | 我因此在 C29 ① 误报过一次 FAIL（见 §6.4）；`code` 的用例若用了 `process_frame` 也可能假绿 |
| **T-R12** | **`lead`** | 建议把 **`--check-only`** 写进纪律：写完 `.gd` 先 `Godot_console.exe --headless --path <root> --check-only --script res://路径.gd`（只解析、秒回、不启动游戏），再真跑 | 一次 parse error 的代价 = 挂死 6 分半 + 工具调用被锁；`--check-only` 能在 1 秒内拦住 |

