> **本卡已瘦身（2026-10-17）**：正文只留「职责卡 / 对外需求 / 最近 240 行」。
> 17 段历史全文在 `code2.archive.md`（**未删**）。
> 取旧结论：`grep -n "<关键词>" code2.archive.md` → 按行号 read offset/limit，**别整文件读**。


> **本卡已瘦身**：正文=## 索引 · 已归档段落（行号 = archive.md 内该段标 + ## 职责卡（常驻） + ## 二十三、`task-59` 大厅重拍：**"卡片顶部被裁"的真 + ## 二十四、`task-61` 关卡数据化 + 第一大关端到端验收；历史 6 段全文在 `code2.archive.md`，用时先 grep 别整读。

## 索引 · 已归档段（行号 = 归档文件内该段标题所在行）

- ## 一、`task-19` 经济再平衡落地（2026-10-10 19:4x 收尾） → `code2.archive.md:7`
- ## 最近交付（自动保留，旧交付见上方索引） → `code2.archive.md:91`
- ## 十九、`task-42` 两张图重拍 + 一张新验收图 —— ⚠ **顺带抓到一条产品问题（方向层不抬升）** → `code2.archive.md:94`
- ## 二十、`task-45` 修复后：用**真实外观**（方向层 ON）重拍 + 新增"可见层位移"常驻自检 → `code2.archive.md:186`
- ## 二十一、立绘定版（`r47`）后**重拍登场幕三图** —— 含"立绘跟着角色换"与"可见矩形"的决定性验证 → `code2.archive.md:248`
- ## 二十二、`task-56` 交付：登场幕两角色重拍 + 新拍大厅（两层验证 + **我自己的两个 bug**） → `code2.archive.md:311`

---

## 索引 · 已归档段落（行号 = archive.md 内该段标题所在行）

- ## 二、`task-13` 截图取证（普通房 8 方向贴图 + 商店）—— ✅ 交付 → `archive.md:7`
- ## 三、`task-19` 尾：迁移 `g10` 那 6 条开火路径断言（2026-10-10 20:0x） → `archive.md:57`
- ## 四、运行时**序列图**（`task-23` 的最终验收画面）—— ✅ 交付 → `archive.md:87`
- ## 五、`task-28` 敌人入场（按 `Design/24`）—— ✅ 交付 → `archive.md:111`
- ## 六、入场**序列图**（`task-28` 的画面验收）—— ✅ 交付 → `archive.md:180`
- ## 七、`task-30` 每关一套调色板（按 `Design/22`）—— ✅ 交付 → `archive.md:217`
- ## 八、`task-31` 修既有 flake（`g06` 的 `C⑥ 实体小数坐标一位不动`）—— ✅ 交付 → `archive.md:272`
- ## 九、`task-28` 收尾：入场时长断言**容差 ±1 帧 → ±2 帧**（`D-114`④ / `D-108`④a） → `archive.md:307`
- ## 十、`task-35` 立绘专用色组（**容器 + 边界 + 断言骨架**，值等 `art` 清单）—— ⏳ 待填 → `archive.md:330`
- ## 十一、📌 只记录（**未改任何东西**）：`SKIN_FACE_HI` 的「常量 / 注释 / 素材」三份事实不一致 → `archive.md:422`
- ## 十二、`tools/face_tint.py` 参数校验（**只碰这一个文件**）—— ✅ 交付 → `archive.md:478`
- ## 十三、🛑 **待裁决：注释 vs 字面值 —— 组长"改注释"的裁决前提被证据推翻**（我**没动任何东西**） → `archive.md:524`
- ## 十四、✅ 裁决 (B) 落地 + **根因修复（`read_palette()` 统一）** —— 交付 → `archive.md:587`
- ## 十五、✅ 按**资产类别**取允许集（`D-129`② 的机械落实）—— 交付 → `archive.md:659`
- ## 十六、`code3` 的 `task-38` 登场幕对**我的预览脚本**的影响 —— ✅ 已按补丁修好并**实跑验证** → `archive.md:703`
- ## 十七、`task-41` Steam P0 兼容性核实（**只读研究，未装任何东西**） → `archive.md:765`
- ## 十八、`D-133` 后续（"就绪、一键可装"，⛔ **本轮不执行**）+ ⚠ 基线全量**红了**（不是我弄的） → `archive.md:870` `⚠坑`

---


###职责卡（常驻）

# code2 · 程序队友 2 的交付记录

> 状态由 `.team/live/code2.md` 登记；本文件是**交付证据留档**（结论带时间戳与命令）。

---



###二十三、`task-59` 大厅重拍：**"卡片顶部被裁"的真根因 = 相机位移**（交付）

- **症状**：截图里两张卡顶部被裁出画面，而**场景坐标系**里卡矩形明明是 `(50,78,260,150)`（`lobby.gd` 的 `CARD_W/H/GAP/Y`）⇒ **场景自述与截图像素互相矛盾**。
- **根因**：`MenuScreen` 是**纯 `Control`**、画在**默认 canvas** 上 ⇒ 会被关卡里那个 **`Camera2D` 的变换带偏**（实测整屏 UI 位移 ~120 px）。真实游戏里大厅是**独立场景、没有相机**，所以只有"在关卡场景里给大厅截图"才会踩到。
- **修法**：拍照期间把大厅塞进**临时 `CanvasLayer`（`shot_layer`，`layer = 100`）** —— `CanvasLayer` **不受 `Camera2D` 影响**；拍完 `shot_layer.queue_free()`（连同大厅）。
- **验收实测**：`[大厅·取景] 视口 (0,0,640,360) ｜ 大厅 Control pos=(0,0) size=(640,360) ｜ 取景矩形 = 整屏`；卡1 `(50,78,260,150)` / 卡2 `(330,78,260,150)` **都在屏内**；立绘 `alpha=1.00`、绘制矩形 `(8,13.125,110,123.75)`、长宽比 `0.88889 == 320/360`、**完全在卡内**；**卡1 7 个 / 卡2 9 个非立绘节点全部 `x≥126` ⇒ 与立绘相交面积 0**；两卡贴图 `portrait_ranger.png` / `portrait_samurai.png` **互不相同**。
- **两条负向（跑完即撤，⛔ 没留在脚本里）**：`pic.size = Vector2(260,150)`（立绘撑到与文字重叠）⇒ 判据红 ✅；`pic.modulate = Color(1,1,1,0.55)`（`task-54` 旧值）⇒ 判据红 ✅。
- **三条常驻自检**（失败 ⇒ `quit(1)`，可当 CI）：① 幕指纹（7 张图立绘专有色 = 0 px）② 可见层位移（`z>0.5` 的帧位移必须 `> 0.5×z`）③ **大厅逐卡硬判据**（两卡不同 / `alpha==1.0` / 立绘在卡内且长宽比正确 / 与文字零相交 / 两卡在屏内）。
- 最终图 `screenshots/lobby_portraits.png` = **20995 B / md5 `41b0ad9e7296`**；`RUN_EXIT=0` / `SCRIPT ERROR=0` / `parse=0`。

---



###二十四、`task-61` 关卡数据化 + 第一大关端到端验收（**A/B/C 三段全交**）

### A. `task-19` 尾巴（材料双计）—— ✅ **核实：无需改动**
- `scripts/level/game.gd::drop_loot()` 的材料发放**已带守卫** `if source_kind != LootTable.SourceKind.NORMAL:`（注释写明"两处都发就是双计（26 只会变成 26 + 10 = 36，一关该恰好 10）"）；
  普通怪材料走 `_on_enemy_died()` 的**累计差分** `LootLibrary.material_drop_for_kill(run_kills)`（**只对非 Boss**）；`LootKind.MATERIAL` 全库发放点仅 3 处（上述两处 + dev 样品排）。
- 组长要的断言**已在位**：`tests/groups/g10_wiring_loot.gd` 的「材料**既不是"每只 1 个"（26）也不是双计（36）**」+「`drop_loot(NORMAL)` 后 `run_materials` 仍 0」+ 差分钉子 4/8/17/26 ⇒ 1/3/6/10。
- 实测 `--group=g10_wiring_loot` ⇒ **418 / 0 / PASS / EXIT=0**；真实链路 26 只全清 ⇒ **材料 10**（36 ✗ / 26 ✗）。
- ⇒ **A 没有可改的东西**（再删一次已不存在的行只会空转）。

### B. `#4/#5` 数据化 —— ✅ 交付
- 新增 `scripts/data/level_def.gd`（`class_name LevelDef extends RefCounted`，`clone()` 逐字段副本供测试变异）与 `scripts/data/level1.gd`（`LEVEL1` = **改造前的 9 个字面值**）；`game.gd` 改 5 处接线（`current_level` / `arena_size` / `_build_pillars()` 三处上下界 / Boss 房判定 / `_next_room()`），**RNG 调用顺序一字未改 ⇒ 掩体布局逐位不变**。
- ⭐ **审计结论（与派活描述不同）**：`_rebuild_obstacle_visuals()` **根本没有贴图路径** —— 它只按 `_wall_rects`/`_pillar_rects` 建 `ObstacleVisual` 节点；绘制走 `obstacle_visual.gd::_draw() -> floor_ref.draw_obstacle_layers(self, rect, is_pillar)`（只认"掩体/围墙"布尔）。真正写死贴图的是 **`arena_floor.gd` 的 5 个 `preload`**，而 `Design/19 §3.4` 第 12 行自述"每关一套地形 ⬜ **命名规则待定**"⇒ **按"别塞多余字段"的口径，一个贴图字段都没加**（⛔ 不留假通过入口）。
- 新增 `tests/groups/g11_level_data.gd`（`g11` 单组 **18 / 0 / PASS**）：深比较「`LEVEL1` 每字段 == 改造前字面值」+「深比较不是空断言：8 个字段逐个改坏全部被抓到」+ 掩体根数/格数/通道间距来自数据 + 房间连接逐房 == 旧 `room_index += 1` + `_next_room()` 真走数据 + Boss 房判定来自数据。
- **负向**：`level1.gd` 的 `arena_size` 864→865 ⇒ **4 项红**（`FAIL ⭐LEVEL1 每个字段 == 改造前的代码字面值   arena_size: 期望 (864.0, 544.0) ｜ 实得 (865.0, 544.0)` 等），已还原。
- ⚠ **踩坑（写进测试头注释）**：`Object.set()` 往**带类型的 `Array[int]`** 写普通 `[1,2,3,5]` 会**静默失败** ⇒ 我的变异检查曾**假绿**；现在先造 `var links_mutant: Array[int] = [...]` 再塞，并加前提断言「每个变异都真的落到副本上」。

### C. ⭐ 第一大关端到端验收用例 —— ✅ 交付
- `g11::_test_first_level_end_to_end()`（33 条端到端断言，**唯一脚手架 = `_on_enemy_died(null)` 逐只递减**）：① 真 `lobby` 场景 + `lobby._select("samurai")` ② `intro_enabled/intro_force_in_tests` ⇒ 幕起（玩家冻结、HUD 隐藏、立绘 = `portrait_samurai.png`）⇒ **换 id ⇒ 立绘跟着变**（且 `intro` 只建一次）③ `intro.close()` ⇒ 恢复 + 房 0 有怪 ④ 房 0~3 逐房清怪 ⇒ 开门（`_blockers` 清空）⇒ `_on_door_entered(player)` 进下一房 ⑤ Boss 房（恰好 1 只、`enemies_alive == 1`）⑥ `boss.health.take_damage(999999)` ⇒ 真实 `died` 接线 ⇒ 开门 ⑦ `_finish_run()` ⇒ `App.last_goto == App.SCREEN_SETTLEMENT` + 存档 `total_runs` +1 + `last_run.rooms/kills` 正确。
- ⭐ **Boss 血量 ×12 精确断言**：基线 = **另实例化同一外壳**读 `fresh.health.max_health`（`enemy_melee.tscn` = **6.0**）⇒ 判 `is_equal_approx(boss.health.max_health, 6.0 × 12) = **72.0**`（⛔ 不是既有的 `g09:218 >= 12`，那条把倍率改成 6 也照样绿）。
- ⭐⭐ **负向实验抓出我自己的空断言（本任务最值得记的一条）**：第一版判据里读的是 `main.BOSS_HEALTH_MULT`（**用实现证明实现**）⇒ 把常量改成 6 时**照样绿**。修法：测试文件内 `const BOSS_HEALTH_MULT_SPEC := 12`（**规格字面值，⛔ 不读 `game.gd` 的常量**）+ 另加「常量 == 12」一条。
- **负向 4 红（两处同时改坏，一次跑完）**：立绘写死 ⇒ `FAIL 端到端 ②d 立绘 = 武士   res://assets/portraits/portrait_ranger.png` + `FAIL ②e 换 id ⇒ 立绘跟着变   portrait_ranger.png → portrait_ranger.png`；`BOSS_HEALTH_MULT` 12→6 ⇒ `FAIL ⭐Boss 血量 … 实得 36.0 ｜ 原始上限 6.0 × 12 = 72.0` + `FAIL ⭐倍率常量 == 12   实得 6`。**已逐字还原**（`game.gd` SHA8 回到 B 块那版正是证据）。
- ⚠⚠ **如实回报的产品缺口（⛔ 没擅自实现）**：**"清完 Boss ⇒ 结算"在代码里不存在**。`_finish_run()` **唯一调用方**是**玩家死亡**那条（`await create_timer(1.2)` 后调用）；`_open_doors()` **没有"关卡结束"分支**；Boss 房再出门走 `next_room_index(4)` 的兜底 ⇒ **房 5**。⇒ 用例**不假装**由 Boss 触发结算，而是断言到"Boss 死 ⇒ 开门"，再直接调真实 `_finish_run()` 验落档 + 跳转；请组长裁「Boss 死即结算」是否属本任务范围。
- **全量**：`FULL_EXIT=0` · `SCRIPT ERROR = 0` · **检查 1367 项 / 失败 0 / RESULT: PASS**（日志里 `ERROR: Failed loading resource: user://_test_save.tres.` = 测试首跑的既有良性噪音 —— ⚠ 按 `FAIL` 抓行时它会一起被匹配到）。
- 未做/边界：`#7` 数量曲线**已由 `task-6` 落地**（整房 4/4/9/9、逐型 15/7/2/2）；`#12` 每地形贴图**命名规则待定**（属 `art`）；房图（`C-3`）仍是线性 `room_index`。


