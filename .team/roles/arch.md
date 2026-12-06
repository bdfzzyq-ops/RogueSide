# 架构 owner（arch）· 职责卡

> 本文件由 **arch** 自建自维护（`DECISIONS.md` D-16）。对外交接面 = 「对外需求」段。**不复制别人的结论**，只写指针。
> 本轮：**task-1「A1 arch：C33/C28 接口影响评审 + 真值表（只读代码）」**
> **行号基准：2026-10-08 23:22:57（逐条复核）**；每个文件附 mtime。⚠ `visual_height.gd` / `auto_test.gd` / `player.gd` 在 23:16~23:22 被 T6 连续写入 ⇒ **引用前先看 mtime，以函数名为准**。

---


> **本卡已瘦身**：正文=## 一、职责与权威边界 + ## 二、并发证据（`AGENTS.md` §7 / D-10） + ## 七、对外需求（→ 组长汇总；我只报告，不代改） + ## 八、变更日志；历史 4 段全文在 `arch.archive.md`，用时先 grep 别整读。

## 索引 · 已归档段（行号 = 归档文件内该段标题所在行）

- ## 三、C33 真值表：视觉附属节点是否随高度抬升（已实现 → 我复核为**正确**） → `arch.archive.md:7`
- ## 四、C32 真值表：相机「跟随 + 贴边夹紧」（已实现 → 我复核为**正确**） → `arch.archive.md:52`
- ## 五、C28 架构边界：地形 2.5D → `arch.archive.md:107`
- ## 六、「改 X → 连带影响 Y」清单（交给 code/T6） → `arch.archive.md:141`

---

## 一、职责与权威边界

| 项 | 内容 |
| --- | --- |
| 职责 | ① 代码架构原则与模块边界评审；② 真值表维护；③ 跨模块改动的**影响面清单**（"改 X 连带影响 Y"）；④ 只读复核并**报告**别人的错误，不代改 |
| 写作用域（排他） | `.team/roles/arch.md`、`.team/live/arch.md` |
| **只读** | `scripts/**`、`scenes/**`、`tests/**`、`project.godot`（**T6 占用中**）、`assets/**`、`Design/**`、`美术规范.md`、`AGENTS.md`、`.team/{STATE,BOARD,INTERFACE,DECISIONS,OUTBOX}`、别人的 role 卡与 `live/*.md` |
| 归属提醒 | 代码与场景**只有「代码 Code」能改**；我只出结论与行号，落盘由 code/T6 执行 |

---


###二、并发证据（`AGENTS.md` §7 / D-10）

**实测：本轮 23:16→23:22，`scripts/**`、`scenes/**` 被 T6 连续写入 6 个文件；我的读是"移动靶"。**

| 文件 | mtime | 变化 | 后果 |
| --- | --- | --- | --- |
| `scenes/main.tscn`（1383B） | **23:19:27** | 新增 **:39 `limit_smoothed = true`** | 23:17 的版本还没有 |
| `scripts/level/game.gd`（838 行） | **23:19:27** | 新增 **:730-733** `limit_smoothed = true`；`:740→:744` 起 `_reset_shake()` | C32 ① 已落盘 |
| `tests/auto_test.gd`（1940 行） | **23:22:33** | 新增 **:1624-1710 C32 四角断言** | C32 ③ 已落盘 |
| `scripts/actors/player.gd`（501 行） | **23:21:18** | 新增 **:112-117 C33 `lifts`**；`_physics_process` 122→**128** | C33 已落盘 |
| `scripts/components/visual_height.gd`（270 行） | **23:22:22** | 新增 **:69-79 `lift_paths`**、**:250-262 `_apply_lift_visual()`** | C33 已落盘 |
| `scripts/actors/{enemy_base,enemy_ranged,enemy_melee}.gd` | 23:21:20 | 新增 `register_visual_lifts()`（`:132`） | C33 敌兵侧已落盘 |

⇒ **任务描述与 `BOARD.md` C32/C33 的"现状/待改"段在 23:19~23:22 已过期**：我评审的是**已实现版本**。

**零改码自证**：我家本轮唯一写操作 = 本文件 + `.team/live/arch.md`；上表所有 mtime 变化**归属 T6**，我未对 `scripts/**`/`scenes/**`/`tests/**`/`project.godot` 调用任何写 API。

---


###七、对外需求（→ 组长汇总；我只报告，不代改）

| # | 对象 | 需求 | 证据 |
| --- | --- | --- | --- |
| A1 | **组长** | `BOARD.md` C32「① `limit_smoothed` 未设」与 `DECISIONS.md` **D-32:46**「待补 ①」**已过期**（23:19:27 已落盘）；C33 的"待做"同样已被 T6 于 23:21 实现 | §二 / §4.1 / §3.3 |
| A2 | **组长** | `INTERFACE.md` §8 补**允许偏差**一行：「浮空时 `MeleeArc`（视觉）与 `MeleeHitbox`（判定）错位 ≤ `z_max`，判定仍在平面」——否则 §8 字面"玩法零改动"会被误读为 C33 违规 | §3.4(a) |
| A3 | **组长** | C32 ③④（四角断言 + 截图）已交付两处：`tests/auto_test.gd:1638-1710`（T6）与 `.team/tools/camera_corners_test.gd`（test 侧，23:21:46）⇒ **避免重复劳动**；C32 收成"仅剩：大房间四角断言 + 贴墙截图" | §4.3 |
| A4 | **组长** | C33 已实现，仅剩：`MeleeArc` 错位登记（A2）+ 抛起时枪口闪光观感确认 | §3 |
| A5 | **code / T6** | `_configure_camera()`（`game.gd:721-733`）末尾补 `camera.reset_smoothing()`（幂等）：`limit_smoothed=true` 后正确性依赖"调用者配对" | §4.2 |
| A6 | **code / T6** | 四角断言补一组**开发者大房间**（1600×1088 ⇒ `centre∈[320,1280]×[180,908]`）；顺手断言 `camera.is_limit_enabled()` | §4.3 |
| A7 | **art** | C28 顶面贴图与物件尺寸**不整除**（墙段 `368/144`、掩体 `96`）⇒ 确认"裁半块砖"可接受，或改出 32 基顶面 | §5.2 |
| A8 | **code / T6** | C28 程序侧**未接线**（`arena_floor.gd:24-26` 仍指向旧贴图，mtime 21:07:47）；最小改动面 = 只改 `arena_floor.gd` 一个文件；②③ 渲染点（门挡板/开门光带）是否一并做，请组长定 | §5.1/§5.2 |

---


###八、变更日志

| 日期 | 变更 |
| --- | --- |
| 2026-10-08 23:2x | 建卡（task-1）。产出 C33/C32/C28 真值表、Godot 相机夹紧机制复核（含两段夹紧源码依据）、四角断言允许区间公式、"改 X→影响 Y"清单（11 条）。**零改码**。 |

