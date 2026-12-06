status: done
task: task-26（拆 tests/auto_test.gd → runner + test_base + 10 个功能组；零行为变更）
at: 2026-10-10 20:3x
role: 程序
note: **拆分完成**。全量 **检查 1126 项 / 失败 0 项 / RESULT: PASS / 退出码 0** · **`SCRIPT ERROR` = 0**。**10 个组各自单独跑全部 PASS，且 10 组断言数求和 = 1126 = 全量数**（⇒ 分区完整、无重叠、无遗漏，比分 3 个组更强地证明了"能单独跑"）。
## 结构
`tests/auto_test.gd`（runner，98 行）· `tests/test_base.gd`（`class_name TestBase`，公共基础设施 777 行）· `tests/groups/g01..g10`（合计 8706 行）。原文件整份留档 `.team/tools/auto_test_before_split.gd.orig`（9272 行，供 diff）。
## 单独跑
`... res://tests/auto_test.tscn -- --group=g09_shop_boss_waves`
⚠ runner **同时扫 `get_cmdline_user_args()` 与 `get_cmdline_args()`** —— 只扫前者时 `--` 会被 PowerShell 当自己的分隔符吃掉 ⇒ **筛选静默失效、仍跑满全量**（第一次交付实测踩到，已修）。
各组断言数：g01=23 · g02=22 · g03=108 · g04=38 · g05=90 · g06=199 · g07=61 · g08=49 · g09=137 · g10=399（合计 1126）。
## 拆分口径（零行为变更）
组内顺序 = 拆分前 `_run()` 里 `await _test_*()` 的**原文顺序**（脚本从 `_run()` 提取，不靠猜）；组间顺序 = 原顺序；断言内容一字未改；共享引用（`main/player/entities/bullets`）由 runner 注入，组内 `checks/failures` 回传 runner 汇总。
## ⚠ 口径说明
拆分的**不变量是 1126**（不是 1113）：1113 是组长上次复跑的读数，之后他批准的 `melee_whiff`（+3）与动作层骨架（+10）已落盘 ⇒ 拆分前后都是 **1126**，"搬运"本身确实 0 变化。
## 待办（组长队列）
1. `task-19` 经济下调（短活）→ 2. `melee_whiff`（**已完成**）→ 3. `task-23 ③`（`speed_scale` + 动作层 + 回退 + `§1.4` 首发语义）→ 4. `task-13` 截图。
`task-23 ③` 骨架已落：`dir_sheet_for(variant, dir, action)` 动作层 + 旧路径回退 + `current_dir_action()`/`attack_action_name()`（法师/祭祀=`cast`）+ 换动作帧号归零（`_dir_sheet_key`）。**`speed_scale` 与首发语义未做**（组长给的硬数字：`melee` 9 帧 ÷ `ANIM_FPS 9.4` = 0.957s vs 剑判定窗口 0.28s ⇒ 不实现 `speed_scale` 就会"动作播完才砍到"）。
