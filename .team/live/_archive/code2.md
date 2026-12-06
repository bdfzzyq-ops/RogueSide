status: working
task: task-49（I1 拆关卡焊接点）—— **#6 已交付并验证（1017/0/PASS）；#1/#2/#3 未做：我按组长授权停在干净边界，但已把"按函数名核实的现状 + 落点 + 防假通过测试设计"落进 roles/code.md §39.4**
at: 2026-10-09 15:0x
role: 程序
note: **检查 1017 项 / 失败 0 项 / RESULT: PASS / 退出码 0**（基线 1006 ⇒ +11）。SHA：`scripts/level/game.gd` **AA17705F** / `tests/auto_test.gd` **B18BBDF2**；本轮**没有再改任何文件**（工作区保持可用）。
【#6 已交（组长已复核 1017/0）】`game.gd` 加 `var run_stage: int = 1`（`current_stage()` 的唯一真相源）；`current_stage()` 改 `return maxi(run_stage, 1)`；`_start_run()` 复位。第 1 关行为逐字不变；`D-95` 鉴别力论证写进注释（桩实现 `return 1` 必红的三条：注入 3 读到 3 / 下游三连 / **大关 5 抽 500 次不可能出现下标 <3**）。
【本轮实际动作 = 侦察，未动码】**按函数名**核实的现状已落 §39.4：① 硬编码常量 `ENEMY_MELEE/ENEMY_RANGED`（文件头）+ `ENEMY_SCENES`（index 0=melee/1=ranged，被 `_spawn_dev_dummies()` 与 `_spawn_dev_goblins()` 依赖）；② `_spawn_enemies()` 里 `var scene := ENEMY_RANGED if is_ranged else ENEMY_MELEE`（难度式 `count=clampi(2+room_index/2,2,8)`、`ranged_count=clampi(1+room_index/3,0,count-1)` ⇒ **#7 留下一轮,两位都不许动**）；③ `_spawn_boss()` 也吃 `ENEMY_MELEE`；④ `GoblinData`（`class_name` + `const TYPES` 5 条 + 8 个静态助手，全库在用 ⇒ **一个名字都不能改**）。
【落点 6 步 + 防假通过】见 §39.4：抽 `EnemyTypeData` → `GoblinData` 降级为"第 1 关实例数据"且 8 个助手**全部转发**（保住 1017 项）→ 引入"敌型→场景"注册表（dev 两个调用点同步）→ `_spawn_enemies()` 按**第 1 关敌人名单**点名（只换"取哪型"，不换数量式）→ Boss 纳入注册表 → dev 同步。**防假通过**：光断言"4 型都能生成"会假通过（`is_ranged` 旧实现也可能偶然通过）⇒ ①结构断言"`game.gd` 里不再有那个二选一/不再引用两个常量" + ②**互斥组合**：把名单临时设成两型都属 `scene_key = "ranged"` ⇒ 断言**没有任何 melee 型生成**（旧实现必产一个 melee ⇒ 必红）。
【⚠ 未做】`#1/#2/#3` 必须**同批**（上下文不足 ⇒ 没开始、未留半成品）；`#4/#5`、`#7` 留下一轮；`LevelDef` 本轮未定名 ⇒ **没有**回写 `Design/19 §4/§5`。
prev: 2026-10-09 13:0x task-46 第一片 = 974/0/PASS/0；task-25 = 658/0；task-24 = 647/0；task-23+D-52 = 599/0。
