# 工程事实快照（STATE）

> **维护者：组长（独占写）**。跨会话**唯一可信**的事实源。任何角色陈述"现状"前先读这里。
> 版本：**v3**（2026-10-08 23:4x）｜v2 依据：**R1-1 设计侧 / R1-2 美术侧 / R1-3 程序侧** 三份核对报告
> （`.team/roles/{design,art,code}.md`，全部逐行/逐像素实测并给出处）。
> **v3 增量**（T6 交付后组长逐项复核）：§2 动作 **12 个**（+`pause`/`dev_mode`）、§6 `interact` **已接线**、
> §7 追加 **C28 素材块**、§8 `player_frames.tres` **14 帧**、§9 测试 **200 项 / 39 函数**、§12 T6 验收。
> 标记：✅ 已核实 ｜ 🔧 部分达成 ｜ ⏳ 待裁决/待办 ｜ ⚠ 存在矛盾
>
> **读本文件的纪律**：§0 的并发表是 **21:4x 的历史快照**（保留留痕）；**引用任何数字前先看该数字所属文件的 mtime**，
> 现行并发事实见 **§12 与 `BOARD.md` 第 4 轮**。
>
> v1 → v2 的修正：v1 对 `Design/12` 的两条指控（房间 `1152×720` vs `960×600`、"没有主菜单/存档"在 `Design/12`）
> **归属写错了**，已按 §11 更正。原因见 §0。

> **⭐ v4 快照（2026-10-10，第 5 轮）见下方 §V4** —— 本节（v3）以下的**逐节内容多为 2026-10-08 的快照**，
> 引用前请先看 §V4 是否已更正（尤其：玩家视觉/判定已随 A1 放大、`GoblinData` 已降级为第 1 关实例表、音频已从 0 → 12）。

---


> **本台账已瘦身**：只保留最近 26 段 + 下方索引；旧 87 段全文在 `STATE.archive.md`。

## 索引 · 已归档条目（行号 = 归档文件内该条标题所在行）

- ## ⭐ §V6 快照（2026-10-13，第 6 轮 · 组长实测；**本区优先于 §V4**） → `STATE.archive.md:6`
- ## ⭐ §V4 快照（2026-10-10，第 5 轮 · 组长实测） → `STATE.archive.md:27`
- ## 0. ⚠ 本工作区正在被多个会话并发写入（读任何数字前先读这一节） → `STATE.archive.md:57`
- ## 1. 引擎与显示（来源：R1-3 逐行核对 `project.godot`） → `STATE.archive.md:80`
- ## 2. 输入映射 —— **实际 12 个动作**（2026-10-08 23:2x 组长更正：标题早已改为 12，正文与消费点结论当时未同步） → `STATE.archive.md:95`
- ## 3. 物理层 1~7（敌我隔离靠层，不写 `if`） → `STATE.archive.md:108`
- ## 4. 房间与关卡常量（来源：R1-3，`scripts/level/game.gd`） → `STATE.archive.md:115`
- ## 5. 玩家与战斗数值（R1-3） → `STATE.archive.md:129`
- ## 6. 系统落地状态 → `STATE.archive.md:144`
- ## 7. 素材（⚠ **本节表格已过期** —— 见本节末「2026-10-08 23:1x 更新块」；原口径来自 R1-2/T3 逐帧实测） → `STATE.archive.md:165`
- ### ✅ 2026-10-08 23:1x 更新块（T4/T5 重出 + 组长独立复核） → `STATE.archive.md:195`
- ### ✅ 2026-10-08 23:3x 追加：C28 地形 2.5D 的**素材侧**已交付（art / task-3；程序渲染未做） → `STATE.archive.md:217`
- ## 8. 动画帧名（接口项） → `STATE.archive.md:235`
- ## 9. 测试 → `STATE.archive.md:246`
- ## 10. 与其他文件的权威关系 → `STATE.archive.md:260`
- ## 11. 已更正的共享层错误（v1 遗留） → `STATE.archive.md:270`
- ## 12. 2026-10-08 23:2x 更新（T6 交付 C25/C26 —— 组长独立复跑验收） → `STATE.archive.md:284`
- ## 13. 2026-10-09 08:0x 更新（**组织精简** + `Design` 锚点重写收口） → `STATE.archive.md:298`
- ### 13.1 组织精简（用户直接指令）—— **测试 / 审查 / 架构 三项职责由组长承担** → `STATE.archive.md:302`
- ### 13.2 `Design` 锚点重写收口（**task-16 / Q5 授权 / D-43**） → `STATE.archive.md:315`
- ## 14. 2026-10-16 事件：新增 `class_name` 未 `--import` ⇒ **全树解析失败**（组长 20:39 解封，已落档 `D-151`/`D-152`） → `STATE.archive.md:327`
- ## ⭐ §15 快照（2026-10-16 21:2x，第 6 轮 · 组长实测；**本区优先于 §V6**） → `STATE.archive.md:340`
- ### 15.1 全量基线（组长独立复核日志，非队友转述） → `STATE.archive.md:344`
- ### 15.2 音频（`D-148` §8 契约，全部 CC0 免署名 / 44.1 kHz / 立体声 / Vorbis） → `STATE.archive.md:350`
- ### 15.3 代码侧（本轮新增/改造，均有测试组） → `STATE.archive.md:362`
- ### 15.4 立绘（定版，2026-10-16） → `STATE.archive.md:369`
- ### 15.5 🔴 `D-93`③「第一关做完」六项 —— 逐项现状（组长取证） → `STATE.archive.md:374`
- ### 15.6 纪律指针（本轮新增） → `STATE.archive.md:388`
- ## ⭐ §16 快照（2026-10-16 22:5x，第 7 轮 · 组长实测；**本区优先于 §15**） → `STATE.archive.md:395`
- ### 16.1 用户裁决 `D-158`：第 1 关 **5 间**（`Design/27` 的 8 间作废） → `STATE.archive.md:399`
- ### 16.2 三战斗房经济（组长独立算，代码锚点） → `STATE.archive.md:413`
- ### 16.3 任务板快照（第 7 轮） → `STATE.archive.md:422`
- ### 16.4 Boss 段 1（`code2` 交付，组长已核） → `STATE.archive.md:434`
- ### 16.5 运行槽纪律 → `STATE.archive.md:440`
- ### 16.6 纪律指针（本区新增） → `STATE.archive.md:446`
- ### 16.7 休息层的代码现状（组长 grep 取证，供 `task-78` 实现） → `STATE.archive.md:452`
- ## ⭐ §17 快照（2026-10-16 23:1x，第 8 轮 · 组长实测；**本区优先于 §16**） → `STATE.archive.md:465`
- ### 17.1 组长裁决 `D-159`：材料产出率 `5/13 → 10/17`（⚠ **待用户追认**） → `STATE.archive.md:469`
- ### 17.2 任务板（第 8 轮） → `STATE.archive.md:478`
- ### 17.3 `code2` 段 2（召唤）复核结论 → `STATE.archive.md:489`
- ### 17.4 `art` `task-80` 交付（休息层三件道具） → `STATE.archive.md:494`
- ### 17.5 运行槽 → `STATE.archive.md:505`
- ### 17.6 纪律指针（本区新增） → `STATE.archive.md:510`
- ## ⭐ §18 快照（2026-10-17 01:0x，第 9 轮 · 组长实测；**本区优先于 §17**） → `STATE.archive.md:517`
- ### 18.1 `D-159` **已获用户追认**（2026-10-17，原话「追认」） → `STATE.archive.md:521`
- ### 18.2 材料率改动的**逐行迁移清单**（组长 grep 全库；⭐ 复核 `code3` 回执用） → `STATE.archive.md:528`
- ### 18.3 `design` 侧待回写（`task-81`） → `STATE.archive.md:537`
- ### 18.4 任务板（第 9 轮） → `STATE.archive.md:544`
- ### 18.5 用户可见面（2026-10-17 新增） → `STATE.archive.md:555`
- ### 18.6 纪律指针（本区新增） → `STATE.archive.md:564`
- ## ⭐ §19 快照（2026-10-17 01:4x，第 10 轮 · 组长实测；**本区优先于 §18**） → `STATE.archive.md:572`
- ### 19.1 用户 2026-10-17 的四条新裁决（均已落 `DECISIONS.md`） → `STATE.archive.md:578`
- ### 19.2 ⭐ 冻结跑法脚本（本轮新增，唯一指定跑法） → `STATE.archive.md:589`
- ### 19.3 `task-75` 段 3（丢刀→捡刀）**已验收**（组长独立复核，非转述） → `STATE.archive.md:596`
- ### 19.4 任务板（第 10 轮） → `STATE.archive.md:603`
- ### 19.5 ⚠ 两次"队友空转"（本轮实测） → `STATE.archive.md:614`
- ### 19.6 用户可见面 → `STATE.archive.md:621`
- ### 19.7 纪律指针（本区新增） → `STATE.archive.md:627`
- ## 20. 第 14 轮（2026-10-17 01:1x）：`task-81` 收货 + 一次并发事故的处置 → `STATE.archive.md:636`
- ### 20.1 `task-81` design 数字回写 —— ✅ **收货通过** → `STATE.archive.md:640`
- ### 20.2 ⚠ 并发事故：`code3` 的全量跑被 `code2` 的写入打断 ⇒ **无限空转**（已处置） → `STATE.archive.md:653`
- ### 20.3 任务板（本轮变动） → `STATE.archive.md:662`
- ## 21. 第 15 轮（2026-10-17 02:0x）：**冻结全量 8 红定位 = 一次"负向变异没还原" + 一个不隔离的用例** → `STATE.archive.md:675`
- ### 21.1 ⭐ 4 条 `[段4]` 红的根因：`code2` 的负向变异 B **没还原**（13 红 → 8 红） → `STATE.archive.md:679`
- ### 21.2 剩下 8 条红 = 一个**不隔离**的用例（已建 `task-84` 派回 `code2`） → `STATE.archive.md:687`
- ### 21.3 ⭐ `freeze-run.ps1` 两处加固（组长改，本轮实测踩到） → `STATE.archive.md:699`
- ### 21.4 ⭐ 纪律（新增；建议并入 `DECISIONS.md`） → `STATE.archive.md:705`
- ## 22. 第 16~17 轮（2026-10-17 01:4x）：材料率结项 + `Design/28` 金币经济规格 + 休息层开工口径 → `STATE.archive.md:711`
- ### 22.1 ✅ 材料率 `D-159` **结项**（`code3` 交付，组长复核） → `STATE.archive.md:715`
- ### 22.2 `D-164` · 房间切换时 **BGM 只由 `_bgm_key_for_room()` 单点决定** → `STATE.archive.md:722`
- ### 22.3 `task-78`（休息层 / 锻造房 / 奖励箱）开工口径 —— 组长已批 → `STATE.archive.md:728`
- ### 22.4 `design` 交付 `Design/28` 金币经济规格（`task-82` 规格侧）—— ✅ 收货 → `STATE.archive.md:737`
- ### 22.5 验收与工具（本轮）  → `STATE.archive.md:746`
- ### 22.6 任务板 / 槽序（第 17 轮快照） → `STATE.archive.md:753`
- ## 23. 第 18 轮（2026-10-17 02:0x）：**冻结全量转绿（1653/0 连三次）** + 三线并行重启 → `STATE.archive.md:764`
- ### 23.1 ⭐ 冻结转绿 ⇒ `task-84` 验收通过 → `STATE.archive.md:768`
- ### 23.2 三线并行派工（本轮已发） → `STATE.archive.md:775`
- ### 23.3 家底盘点（本轮核实，用于 `Design/19 §1` 的 #4/#5/#7 判据） → `STATE.archive.md:782`
- ### 23.4 看板与用户可见面 → `STATE.archive.md:790`
- ## 24. 第 19~20 轮（2026-10-17 02:0x~02:2x）：任务 78 数据层复核 + 音频落地 + `g12` 一条真红 → `STATE.archive.md:800`
- ### 24.1 `task-78` 数据层**只读复核通过**（组长逐文件核，未跑 Godot） → `STATE.archive.md:804`
- ### 24.2 音频 6 条收货（`task-85` 已 complete）+ **import 归属更正** → `STATE.archive.md:814`
- ### 24.3 ⭐ `g12_bgm` 单组 **94 / 1 FAIL** —— 一条**真红**（不是假红） → `STATE.archive.md:823`
- ### 24.4 新任务与板务 → `STATE.archive.md:833`
- ### 24.5 用户可见面 → `STATE.archive.md:840`
- ## §25 快照（2026-10-17 02:2x，第 21 轮）—— `review` 独立审计 `task-86` + 代码级缺口派单 + 冻结脚本第四处加固 → `STATE.archive.md:848`
- ### 25.1 审计结论：采纳 7 条 · 驳回 1 条 · 裁定 1 条 → `STATE.archive.md:852`

---

### 25.2 审计挖出的代码级缺口（全部在 `task-78` 写作用域内 ⇒ 已派 `code3`）
1. ⛔ `tests/groups/g14_rest_forge_chest.gd` **不存在**，而 `g09:609` 已把休息层断言指名给它 ⇒ **悬空指针**。
2. ⛔ `forge_fail` 在整个 `scripts/` **0 命中**；`game.gd try_forge()` 四条失败分支（`:867 material` / `:870 gold` / `:872 full` / `:859,:864 invalid`）**一律裸 `return`** ⇒ 该音效交付了却**永远不会响**（`§7.5#8` 未实现）。⚠ `shop_refresh` 归 `task-82`（商店刷新通路还没实现）⇒ 现在不接。
3. ⛔ `room_types` 在 `tests/` **0 引用**、没进 `g11_level_data.gd` 深比较字段表（`_legacy_level1_fields()` `g11:35-44`）与变异表（`mutants` `g11:98-107`）⇒ **把 `REST` 改回 `COMBAT` 整库不会红**。
4. ⚠ `g10_wiring_loot.gd:2132-2133` 陈旧注释（26 只 / 金币 `[26,78]` / 均值 52 / `floor(26×5/13)`）与**同一段** `:2138` print、`:2143` 注释的 17 自相矛盾。
5. ⭐ `Design/18 §7.5` 的 5 个新 key（`forge_ok`/`forge_fail`/`chest_open`/`shop_refresh`/`recycle`）在 `tests/` **0 引用**（对照：§7.1/§7.2 那 6 个都有）⇒ 验收⑪⑫实质未验。


### 25.3 冻结脚本第四处加固（补 A⑤）
`.team/tools/freeze-run.ps1`：跑完把 `EXIT=<code>  用时 <s>  组=<g|full>` **追加进日志本体**；`冻结结论` 多一行 `EXIT`；`_freeze-summary.txt` 每行尾部加 `| EXIT=<code>`。老日志（无该行）显示 `EXIT : ?` 并打印「⛔ 不许宣称退出码 0」。标定：`[Parser]::ParseFile` 0 语法错误；用 `_t84f2_full.log` 跑 `-ParseOnly` 实测打印 `EXIT : ?` + 警告（脚本退出码 0）；自测产生的那条临时汇总行已从 `_freeze-summary.txt` 删掉（25 → 24 行）。
⇒ **下一轮 `task-78` 落地后重跑全量，让"绿"自带 `EXIT=0`。**


### 25.4 验收清单同步（`.team/tools/first-stage-acceptance.md`）
§0 重写（第 21 轮版：新增"审计发现的未结缺口"与"审计确认已成立"两行；A1 那行补两点更正）· A1 加硬（**必须日志本体含 `EXIT=0`**）· B2 改成"数据层已落 + `g09` 已迁干净 / 还缺 `g10` 注释与 `g11` 深比较"并附成对迁移现状 · B3 补段 1~4 已落（`_code2_s4_g13_run2.log` 177/0、负向 177/4）与"没有断言直接写 `room_types[4] == BOSS`"的提醒 · B4 改成"代码通路已接好 / **验收上仍为零**" · B5 改成 23 wav + 6 ogg 已齐 + 码率裁定 + 接线缺 2 处 · B6 补 **`assets/portraits/`** 路径口径与文件体量/MD5。


### 25.5 用户可见面
- `待决断问题清单.md` §1 仍 **0 条 ✅**（`🟡-12`~`🟡-16` 五条建议不阻塞；Steam 押后到第一大关交付后）。
- 看板 `progress.html` 本轮**未重建**（继续等 `task-78` 落地 + 冻结复跑那一轮一起刷）。


### 25.6 板务
- `task-86`（`review` 独立审计）✅ **completed**（结论已按上表处理）；`task-87`（`art` 补 `AI-素材清单.md` / `roles/art.md`）✅ **completed**（音效 18⇒23、BGM 5⇒6、来源逐条 CC0、`rest` 全行；`art` 还自查抓到"指向 §41 应为 §42"并改对 4 处）。
- `review` 续派**对抗性验收**（等 `g14` 落地 + 我跑完冻结全量）：① 为 `g14` 每条断言给出"改坏产品 ⇒ 这条必须红"的**变异方案**（只出方案，⛔ 不写实现、⛔ 不跑 Godot）② 核我新证据链里 `EXIT=0` 是**日志自带**且与 `检查/失败`、`SCRIPT ERROR`、`Parse Error` 行自洽 ③ 核 `g10:2132-2133` 与 `g11` 深比较是否真补上。
- `code3` 仍在写 `task-78`（`g14` 未落盘）。


### 25.7 缺口闭环复核（2026-10-17 02:06，第 21 轮末 —— 组长自己 grep，不听报告）
- ✅ **缺口② 已闭**：`scripts/level/game.gd:858-859 func _play_forge_fail() -> void: Sfx.play(&"forge_fail")`；四条失败分支**逐条**调用（`:867` / `:873` / `:877` / `:881` / `:884` / `:897`）；`:902 Sfx.play(&"forge_ok", 0.0, &"buy")` 的回落注释写明「`buy` 回落**只在 `forge_ok` 文件缺失时**生效，⛔ 不是成功/失败同音」。`shop_refresh` 全库仍 **0 命中**（正确 ⇒ 归 `task-82`）。
- ✅ **缺口③ 已闭**：`tests/groups/g11_level_data.gd`（mtime **02:05:44**）`:48 “room_types”: [0, 0, 0, 1, 2]` 进 `_legacy_level1_fields()` + `:107 var types_mutant: Array[int] = [0, 0, 0, 0, 2]` + `:118 "room_types": types_mutant` 进 `mutants` —— **用了带类型 `Array[int]`**，正是 `g11:98-100` 自己写明的坑（无类型 `Array` 会被 `Object.set()` 静默丢掉 ⇒ 假漏检）。
- ✅ **缺口④ 已闭**：`tests/groups/g10_wiring_loot.gd`（mtime **02:05:52**）`:2132-2135` 注释迁到 17（`[17,51]` / 材料 10 / 均值 **34**）；`:2205-2207` 断言名 = 「**26 杀样本**的每杀率（⛔ **不是“一关”** —— 一关 17 杀 ⇒ ≈34）」+「均值 ≈ 52」而采样体是 `:2193-2194 for k in 26` ⇒ 标签与采样、与 `:2134`/`:2185` 三者自洽。
- ⬜ **仍未闭 2 条**：① `tests/groups/g14_rest_forge_chest.gd` `Test-Path` = **False**（`g09:609` 悬空指针；`tests/auto_test.gd` 未注册）⑤ `Design/18 §7.5` 的 5 个新 key 在 `tests/` **0 引用**。已派 `code3`，要求：三设施都生成 / **REST 不刷怪不铺波次** / 锻造四条失败分支各播音 + 成功是**另一个** key / 箱子断言落在 **`queue_free()` 或交互物状态**（⛔ 不许只断言“背包 +1”—— 第二次开也可能 +1 ⇒ 假绿，`review` 提的点）/ 注册进 `GROUP_SCRIPTS`。
- 📤 **已回 `review`**：其 ④-3 的两条（`g11` 变异、`g10` 标签）是在它回报**之后**才被 `code3` 补掉的（附确切 `文件:行号` 与 mtime，并提醒它“下次先记 mtime 再下结论”，与它在 A⑥ 的自我更正是同一类教训）；其 ④-1（`g14` 变异方案）/④-2（核新 `EXIT=`）判为**被阻塞**（同意）⇒ 保持 `status: blocked`，`g14` 落地 + 冻结重跑后由组长唤醒。
- 📋 **验收清单同步**（`.team/tools/first-stage-acceptance.md`）：§0 的“审计发现的缺口”行改成「已闭 3（附行号/mtime）· 未闭 2」；B2 行改成「数据层已落 + **成对迁移三条全闭**」；B2 下方注块逐条打勾并新增“判同一棵树要核被测文件 mtime”的教训；B4 行改成「唯一未闭项 = `g14`」，接线侧已闭。
- 📥 **`review` 二次复核回执（02:10，它自己 grep，不采信转述）**：✅ 确认 ②③④ 三条落地（并接受 `g10` 那条是它读到 02:05:52 之前的旧版本 ⇒ 改判**已闭环**）；它给的 mtime 二次读数 = `g11_level_data.gd` 02:05:44.276 / `g10_wiring_loot.gd` 02:05:52.241 / `game.gd` 02:05:38.612 / `g14_rest_forge_chest.gd` **ABSENT**。⭐ **它提名、组长已采纳并写进验收清单 B5 的一条“防降级”口径**：`scripts/level/game.gd:855` 明写 `forge_fail` **故意不给 fallback**（文件缺失时静默）⇒ 将来若有人“好心”补一个 `buy` 回落，就会把「`forge_ok`/`forge_fail` **必须可分辨**」这条验收**悄悄降级**（已落盘留痕）。⚠ 它**唯一保留不签**的：`g11:107` 那条带类型 mutant「**真的会红**」仍需**一次 Godot 运行**证明（`Object.set()` 静默失败目前只是 `g11:98-100` 的**代码注释断言**）⇒ 并进 ④-2 一起核。它的 ④-3 改判 **completed**；④-1（`g14` 变异方案）/④-2（核新 `EXIT=` 证据链 + 顺带核 `g11` mutant 真红）**保持 blocked**，等 `g14` 落地 + `auto_test.gd` 注册 + 带 `EXIT=` 的全量跑完由组长唤醒。

---


## §26 快照（2026-10-17 02:1x，第 22 轮）—— 把 goal 里**不在 `D-93③` 里的两条口径**补齐证据


### 26.1 为什么要做这条
goal objective 里除了 `D-93③` 六项，还写着「**关卡模板 #4/#5/#7**」与「**其余 DamageKind 消费点**」；验收清单 A/B 两段都**没覆盖**这两条 ⇒ 收口时容易漏。本轮组长**逐条实测**后新增验收清单 **§B★**（F1~F4 四行，附文件/行号/实测数字）。


### 26.2 实测结论（全部 ✅，无欠账）
- **F1 模板 #4「皮肤 2 族」**：`scripts/data/goblin_data.gd` 的 `TYPES` 5 条（warrior / archer / shaman / mage / boss_goblin_king）**每条**都写 `"skins": [&"yellow", &"deep"]`（`:43`/`:45`/`:51` …）；`:29` 方向层 `variant_id = "<type>_<skin>"` 与素材目录名一致；`:20`/`:37` 注明"不硬编码颜色、加皮肤只改这一行"。
- **F2 模板 #5「素材目录」**：`assets/goblin8dir/` = **10 个皮肤目录 × 8 方向 = 80 张 48×48**（样本 `warrior_yellow/east.png` 48×48 / 1405 B）+ **4 个动作子目录**（`warrior_yellow/attack`、`archer_yellow/attack`、`mage_yellow/cast`、`shaman_yellow/cast`）× 8 = 32 ⇒ **PNG 合计 112、文件名只有那 8 个方向名**。⚠ 动作帧只有 `yellow` 族 ⇒ 与 `D-93③`「逐动作动画不阻塞第一大关」一致，**不算欠账**；`Design/19` 的「8 目录 × 16 = 128 文件」是 2026-10-09 旧口径（该文件 `:190` 勘误已改）。
- **F3 模板 #7「复用场景」**：`scenes/enemy_melee.tscn → scripts/actors/enemy_melee.gd` · `enemy_ranged.tscn → enemy_ranged.gd` · `enemy_shaman.tscn → enemy_shaman.gd` · `enemy_mage.tscn → enemy_mage.gd` ⇒ `Design/19` 里「祭祀/法师专属场景未做」**已作废**。
- **F4 DamageKind**：唯一消费点 `scripts/combat/hurtbox.gd:115 func apply_damage`（`health.gd:65 func take_damage` 签名未动）；`can_be_intercepted` 14 / `damage_reduction_eligible` 14 / `apply_reduction` 9 处。**生产者逐类实点**：`MELEE` 10 处（8 文件）· `PROJECTILE_INTERCEPTABLE` 3（`bullet.gd`）· `LASER` 7（`enemy_mage.gd`/`laser_beam.gd`/`enemy_type_data.gd`/`goblin_data.gd`）· `EXPLOSION` 4（`explosion.gd`）· `DOT` 4（`dot_source.gd`）· **`TRAP` 2 处 = 只有 `damage_kind.gd` 自己**。⚠ **"`TRAP` 有判定、没有源"是设计侧既定判断**（`Design/14:649` + `:658`「第一大关**不需要**现在就有陷阱/爆炸/毒这三类源」+ `:632` 归内容层规格、本轮不做）⇒ **不是欠账**；判据有测试兜住：`g06_anim_terrain.gd` 的 DK-TRAP ②a/②b/②c 三条负向 + `g09:1576-1591` 枚举顺序与两条闸门。


### 26.3 顺带核到的两件事
- **验收清单 §C（锻造线）**「还缺」一行**过期** ⇒ 已改：材料率 **10/17 已落**（`loot_library.gd:106/107`，一关 17 杀 ⇒ 10 材料 ⇒ 5 件）+ 锻造房 UI/交互**已落**（`forge_screen.gd` / `forge_library.gd` / `game.gd:828 open_forge()` / `:857 try_forge()` / `:858 _play_forge_fail()`）⇒ 只剩 `g14`。
- **验收清单 §D（截图）** 归属补全：`task-83`（清单）+ **`task-88`（执行，`code2`）**，脚本 = `tests/preview_first_stage_shot.gd`。
- ⭐ **`code2` 的截图自测实况**（`_t88_diag2.log`）：6 张已落盘、自检 **45/45 全过**（立绘矩形 `(0,0,320×360)`、大厅两卡立绘去重 2、`enraged` CD `0.84/7.00/5.60`、Boss/刀都在视口内）⇒ 它**没踩** `main.visible=false` 藏不住 `CanvasLayer` 的坑。⚠ **一个待答数字**：结算图自检写「击杀 = **23**」，而口径 = 一关 **17** 杀 + Boss = **18** ⇒ 已发消息要 `code2` 交代是「驱动脚本额外击杀」还是「`run_kills` 把召唤物算进去了」（后者是真缺陷，`game.gd:2053` 召唤物早退 vs `:2072 run_kills += 1` 的顺序）。
- ⬜ `tests/groups/g14_rest_forge_chest.gd` 在 02:11 仍 **不存在**；运行槽在 02:08:54 为空（`code2` 的截图自测已跑完）。


## §27 快照（2026-10-17 02:2x，第 23 轮）—— 两个**新发现的真缺陷**（截图副产物 + 组长复核）+ 休息层接线复核 + 截图 md5 复核


### 27.1 ⭐ 缺陷 A：**敌人染色 / 白闪写在隐藏节点上**（已建 `task-89`，owner `code2`）
- `scripts/actors/enemy_base.gd:99 @onready var body: AnimatedSprite2D = $Visual/Body`；`:986 func set_tint(c: Color) -> void` 与 `:990 func _flash(color: Color) -> void` **只写 `body.modulate`**。
- 但 `_update_dir_layer()`（`:824`）在拿到方向表时走 `:882 _dir_sprite.visible = true` + `:883-884 body.visible = false` ⇒ **方向层盖住 Body**。而 `assets/goblin8dir/<type>_<skin>/<direction>.png` 现在 **5 型 × 2 皮肤全都有** ⇒ 实战里几乎每只敌人的染色反馈都看不见：
  - Boss 二阶段 `scripts/actors/enemy_boss.gd:472 set_tint(ENRAGE_TINT)`（`:102 Color(1.0, 0.28, 0.28)`）⇒ **不红**（`deliver_boss_enraged.png` 断言的是 `body.modulate`，过，但画面不红 ⇒ 交付图不成立）；
  - 受击白闪 `:910 _flash((Palette.HIT_GOLD if is_crit else Palette.HIT_WHITE) * flash_boost)` ⇒ **不闪**；预警/强调染色同理。
- 同源坑 = **`task-45`**（`_dir_sprite` 是运行时新建、原来没登记进 `visual_height` ⇒ 抬升画在隐藏的 Body 上）；当时**只修了抬升，没修染色**。玩家侧无此问题（`scripts/actors/player.gd:1689` 明写“需要一起闪白/复位的角色视觉节点”）。
- ⇒ **`task-89`**（kind=implementation）：染色集合 = `body` + `_dir_sprite`（判空/判可见）；`_flash` 的 tween 必须把**每个**被染节点还原 `Color.WHITE`；⛔ 不改既有 `body.modulate` 断言；≥2 正向 + ≥1 负向（改回只染 `body` ⇒ 新断言必红，同轮逐字还原 + `Compare-Object` 差异 0）；重拍 `deliver_boss_enraged.png` 时断言落在**可见节点**上；**必须在冻结全量转绿之前落地**；verify = `-Group g13_boss` / `-Group g06_anim_terrain` / `-Group g08_enemy_types`。


### 27.2 ⭐ 缺陷 B：**锻造屏/奖励屏的 BGM 会静默永久串味**（已发 `code3`，属 `task-78`）
- `scripts/ui/menu_screen.gd:28 var bgm_key: StringName = &"menu"`、`:34` 在 `_ready()` 里 `Bgm.play_key(bgm_key)`；`forge_screen.gd:57` 与 `reward_screen.gd:43` 都是 `bgm_key = &"shop"`；而 `scripts/level/game.gd:844 func close_forge()` 与 `:933 func close_chest()` **都不重播 BGM**。
- ⇒ 休息层的正确音乐是新 key `&"rest"`（`game.gd:1630-1631` 已落，`D-163③`），但**只要开一次锻造屏，音乐就切成 `shop` 并且之后一直是 `shop`**（关屏不还原）= 静默的持久串味。
- ⇒ 要求：两行改 `&"rest"`；`g14` 加断言（开/关屏后 `Bgm` 当前 key 仍是 `&"rest"`）；`game.gd:1717-1721` 的过期注释（写“沿用占位 `&"shop"`”）一并改成与代码一致。


### 27.3 休息层接线复核（只读，结论 = 合规）
- `game.gd:1686 func _build_rest_room()`：`_clear_room()` → 墙/柱/地板 → 玩家 `reset_for_new_room()` → `enter_shop_room()`（复用商店接待）→ `_spawn_interactables()` → **显式清空 `_room_waves` / `_wave_index` / `_wave_pending` / `_wave_gap_left` / `wave_enemies_alive`**（`:1706-1710`，防“休息层残留上一房波次状态”）→ `enemies_alive = 0` → `hud.show_message("休息层：商人 / 铁匠 / 奖励箱", 2.0)` → `Bgm.play_key(_bgm_key_for_room())`（`:1721`）→ `_open_doors(true)`（`:1723`，`silent = true` 跳过 `room_clear` 音）。
- `:1728 func _spawn_interactables()`：三处固定位 = 商人 `(0.30, 0.42)` / 铁匠 `(0.50, 0.38)` / 奖励箱 `(0.70, 0.42)`（比例 × `arena_size`），挂 `entities` 下 ⇒ 参与 y-sort、换房时被 `_clear_room()` 一起收走；⛔ 不进 `enemies_alive`。
- `game.gd:944` 注释明写奖励箱「**0 金币、0 材料**（⛔ 这里绝不调 `roll_gold()` / `add_material()` —— 箱子是免费奖励）」；`:991-993` 开箱后 `_chest_node.queue_free()`（“已经开过了”的可见证据 + 防第二次）。
- `:1636 func _build_room()`：REST ⇒ `_build_rest_room()` 早退（`:1640-1642`）；`COMBAT`/`BOSS` 路径一字未动；`D-164` 的“从休息层出来只清商店状态、⛔ 不调 `leave_shop_room()`”（`:1644-1647`）已按裁决落地。
- `:1627 func _bgm_key_for_room()`：顺序 = Boss 房（`room_index == current_level.boss_room_index`）→ REST → `in_shop_room` → 默认 `room`；确认 `task-67` 已把 `&"rest"` 接上。


### 27.4 截图 md5 复核（组长独立，`screenshots/deliver_*.png`）
- 6 张全 **640×360**；实测 md5(10) = `deliver_lobby` `6acb702cf1` · `deliver_intro_ranger` `0d1272025d` · `deliver_intro_samurai` `542cab47af` · `deliver_boss_skills` `20cc80607a` · `deliver_boss_enraged` `f70ca4d34e` · `deliver_settlement` `3387e8606f`。
- 与 `code2` 自报的 `.team/tools/_t88_shots.txt` 比：**只有 `deliver_lobby` 一位不差**，其余 5 张不同 ⇒ 它写完表之后又重拍过。结论：不追责；**最终 8 张统一重拍时以实测值为准**并回写该表（交付图必须与被交付的树一致）。

**Open objectives（§27 末）**：第一大关 goal —— `task-78` 最后一块（`g14` 建组注册 + 两处 BGM 行）· `task-89` 染色修复（须在冻结前落地）· 冻结全量重跑（带 `EXIT=` 证据）· `task-88` 8 张交付图（冻结转绿后统一重拍）· `task-82` 金币经济实现 · `review` 的 ④-1/④-2。
---


## §28 第 24 轮快照（2026-10-17 02:2x）


### 28.1 `task-89`（染色/白闪画在隐藏节点）验收通过
- 组长独立复核：`_code2_t89_g13_boss.log` **检查 188 / 失败 0 / RESULT: PASS**；`_code2_t89neg_g13_boss.log` **188 / 失败 3 / FAIL**，三条红 = task-89 判据本身（`set_tint()` 染可见方向层 / `_flash()` 当帧两层 / 真实狂暴链路可见层当场变红）⇒ **负向有效**。
- 代码：`scripts/actors/enemy_base.gd:998-1024 _art_nodes()`（body + `_dir_sprite`，`is_instance_valid` 判空）+ `set_tint()` / `_flash()` 改走多节点。
- 已发消息要求 `code2` claim→complete，并把两条日志 + SHA16 填进 `commandsRun`/`acceptanceResults`。


### 28.2 组长那次全量跑**作废**（新裁决 `D-165`）
- `.team/tools/_lead24_full.log`（02:15:03 起，192172 B，192.6s）报 `检查 1795 / 失败 15 / RESULT: FAIL / SCRIPT ERROR 1`，但它与 `code3` **02:15:38–57** 的落盘**重叠** ⇒ **作废**；15 条红**不逐条派工**。
- **机制**：GDScript 在场景加载时编译缓存 ⇒ **运行中改的文件对本次运行不可见**（那次 g14 的 BGM 断言实测 `shop`，而 02:15:38 已改成 `rest`）⇒ 落档 `D-165`。


### 28.3 组长读码确认的**测试侧**缺陷（已派 `code3`）
- `tests/groups/g14_rest_forge_chest.gd:103`「`room_types` 与 `room_links` **同长**」⇒ **语义错**：`scripts/data/level_def.gd:49` 写明 `room_links[i]` = 从第 i 房的门进去**到达的房号**；第 1 关 5 间线性 ⇒ `[1,2,3,4]` **4 条**（Boss 房无出边，`:66-67` 有 `from_room < room_links.size()` 保护）⇒ 应为 `room_links.size() == room_types.size() - 1` **且** 逐条 `room_links[i] == i + 1` **且** 每个目标 `< room_types.size()`。
- `tests/groups/g14_rest_forge_chest.gd:381-383`「`forge_fail` **仍 2 次**」⇒ **跨 `reset_counts()` 的陈旧计数**（`scripts/audio/sfx.gd:79-80` 是 `_counts.clear()` 整表清零，而 `:363` 刚 reset）⇒ 应为 `forge_ok == 1 and forge_fail == 0`。
- `tests/groups/g14_rest_forge_chest.gd:261`（升级页）⇒ 界面侧已核齐：`scripts/ui/forge_screen.gd:144` label「升级服务待定」+ `:147-148` 13 格 `_build_slot_button(i, true)`（`disabled = true`），切页走 `:102-107 _set_tab()` → `rebuild()`；已让 `code3` 复跑判定是"取节点写法"还是界面缺陷。


### 28.4 下一步（顺序不可换）
1. `code3` 修两条测试侧缺陷 + 判定升级页 + 单跑 `-Group g14_rest_forge_chest` / `g09_shop_boss_waves` / `g10_wiring_loot` 并报 `检查 N 项，失败 M 项` + `RESULT` + 日志名；
2. `code2` 收 `task-89`（板面）并回「我已空闲」；
3. **冻结锁**：全员停写 ⇒ 组长跑**一次权威全量**（`A1` 唯一基线，带 `EXIT=` 行）；
4. 绿后 `code2` 重拍 8 张（含 `deliver_rest_room` / `deliver_forge_ui`；`task-89` 改变狂暴观感 ⇒ `deliver_boss_enraged` 必须重拍）。


### 28.5 用户可见面
- **需要用户拍板：0 条**（清单 §1 空；`🟡-12`~`🟡-16` 不阻塞第一大关）。`progress.html` 留到冻结转绿那一轮刷新。

---


## §29 第 24 轮后半（2026-10-17 02:2x–02:3x）


### 29.1 `code2` 交 `task-89` 并宣布空闲（板面 rev 3 = completed）
- `commandsRun`（全部**单组**跑、跑前查过槽）：`_code2_t89_g13_boss.log` **188/0 PASS / EXIT=0** · `_code2_t89neg_g13_boss.log` **188/3 FAIL / EXIT=1**（三条红**全是新判据**，而 `tests/groups/g13_boss.gd:1032/1041/1058` 三条**老断言仍全绿** ⇒ 证明没有放宽老断言）· `_code2_t89r_g13_boss.log`（逐字还原后）**188/0 PASS** · `_code2_t89_g06_anim_terrain…log` **292/0** · `_code2_t89_g08_enemy_types…log` **52/0**；五组共同项 = `SCRIPT ERROR 0 / Parse Error 0 / busy 0 / conn 0 / 备份漂移 ✅ 无`。
- 交付态 SHA16：`scripts/actors/enemy_base.gd` **16B5B4191DA314A6** · `tests/groups/g13_boss.gd` **6F6A5548EAA6DB9E** · `tests/preview_first_stage_shot.gd` **96F8982064D64C9F** · `tests/groups/g06_anim_terrain.gd` **6DB267E85452A6D2** · `tests/groups/g08_enemy_types.gd` **54A32A5622BE174**。
- 新判据 = `tests/groups/g13_boss.gd::_test_tint_reaches_visible_dir_layer()` 6 条（含走真实 `_check_enrage()` 链路当场采样可见层 = `(1.0,0.28,0.28,1.0)`）；`tests/preview_first_stage_shot.gd` 新增 `_visible_art_modulate()`（方向层可见就用方向层）⇒ 交付图断言也落在**可见**节点上。
- ⚠ **mtime 陷阱（它自己披露）**：`enemy_base.gd` mtime `02:13:50` 是还原时 `Copy-Item` 带过来的**备份时间**，不是写码时间；内容证据 = `Compare-Object` **0 行** + SHA16 双端相等。最后一次写代码 = **02:14:40**，此后只写 `.team/**`。
- 板面限制：`team_task_update` **没有** `output`/`commandsRun`/`acceptanceResults` 字段 ⇒ 证据落在回复正文 + `.team/tools/_t89_restore_evidence.txt` / `_t88_shots.txt` / `live/code2.md`。


### 29.2 `code3` 02:23 两组复跑结果（组长读日志）
- `_c3_g10_g10_wiring_loot.log` = **445 / 0 / PASS** ⇒ 我代修的 `tests/groups/g10_wiring_loot.gd:2205` 未转义引号生效，`g10` 解析错彻底消除 ✅
- `_c3_g14_g14_rest_forge_chest.log` = **108 / 1 / FAIL**：① `room_links` 语义、⑧ 开/关锻造屏 BGM 两条**都已转绿**（`g14:103-119` 改成 `room_links.size() == room_types.size() - 1` + 逐条 `links[i] == i + 1` + 单列一条 ⑦ 钉 `[1,2,3,4]`；`g14:178` 起 `Bgm.requested_key() == &"rest"`，全文件无 `or &"shop"`）。
- 唯一红 = `_c3_g14_g14_rest_forge_chest.log:46`：`⑩ 「升级」页存在 + 13 格全置灰 + 文案「升级服务待定」  Tab1=false · 格子数=13 · 全置灰=true · 文案=true`
  - ⭐ **反常点（= 定位线索）**：同一帧 `find_children("Tab*","Button",true,false).size()` = **2**（L248 那条绿）而 `find_child("Tab1",true,false) as Button` = **null**（L265）；且 `格子数=13 / 全置灰 / 文案` 三项都真 ⇒ 界面**已经在「升级」页**（继承上一用例的状态）。
  - 组长的判：**测试侧**（用例没建立自己的前置 + 名字查找不成立），⛔ 不放宽产品侧两条（13 格全置灰 / 文案）。已要求：① 进用例先显式回「锻造」页 ② 页签改用与计数同一条通道（`find_children("Tab*","Button",true,false)[1]` 或加只读访问器）③ 失败信息里打印**实际节点名**（防 Godot 对同名延迟释放节点改名成 `@Tab1@…`）。


### 29.3 待 `code3` 复跑定案的两条 g09 疑似真缺陷（我那次废日志里的红行）
- `tests/groups/g09_shop_boss_waves.gd:654` 逐型对账期望 **10/5/1/1（共 17）**，废日志实得 `{ &"mage": 6, &"shaman": 1 }` ⇒ **法师 6 只**（正解 `floor(6×0.3) = 1`）⇒ 疑似"整关 `ranged_total` 被**逐房**铺了一遍"，查 `_build_level_waves()` 里 `mage_total` 是整关算一次还是每房各算一次。
- `tests/groups/g09_shop_boss_waves.gd:628` 首波期望 `[2,2,3]`，废日志实得 `alive=[4,4,9]`（总数对 ✅）但 `首波=[0,1,1]` ⇒ 像"查首波时 `_room_waves` 还没建好/索引错位"，不是编成错。
- 其余（`:1038` 不变量 `alive >= wave`、`:1040` 比例口径、`:1069` `ENTRY_STAGGER` 实测"0 只在飞"、`:1095/:1096` `wave`/`room_clear` 触发计数 0）一并复跑看。


### 29.4 下一步（顺序不可换）
1. `code3` 修 ⑩ + 单跑 `-Group g14_rest_forge_chest` / `-Group g09_shop_boss_waves` 并报数 ⇒ 两绿（或红行有明确定论）；
2. **冻结锁**（`D-165`：跑前确认**写者**停手，不只是槽空）⇒ 组长跑**一次权威全量**（`A1` 唯一基线，带 `EXIT=` 行）；
3. 转绿后通知 `code2` 重拍 **8 张**并把**实测 md5 回写** `_t88_shots.txt`（`task-89` 改变狂暴观感 ⇒ `deliver_boss_enraged` 必重拍；`deliver_rest_room`/`deliver_forge_ui` 等 `task-78` 宣布完成）；
4. 看板重建 + 交付简报（**用户裁决 0 条**）。

---

## §30 里程碑：`task-78` 验收 + **权威全量转绿 1802/0**（2026-10-17 02:35）

### 30.1 权威全量（`A1` 唯一基线）
- `freeze-run.ps1 -Tag lead25` ⇒ `.team/tools/_lead25_full.log`（192 712 B，**181.0s**）：**检查 1802 / 失败 0 / `RESULT: PASS` / `SCRIPT ERROR 0` / `Parse Error 0` / `EXIT=0`**；`ERROR` 11（busy 0 / conn 0 / 泄漏 8 / 存档 3 / 格式化 0）；备份漂移 ✅ 无；判定 ✅ GREEN。起跑前 = 90 秒无写入 + 槽空（`D-165`）。
- 基线演进：1446 → 1653（`task-84`）→ **1802**（`g14` + `task-89`）。

### 30.2 `task-78`（休息层 / 锻造房 / 奖励箱）验收通过
- `code3` 六组 **1059 项 / 失败 0**（g09 163 · g10 445 · g11 59 · g12 94 · g13 188 · g14 110），全 `EXIT=0`，与权威全量一致。
- ⭐ 本轮最值钱：**浮点累加器吞法师**（`game.gd::_build_level_waves()`：`mage_err += 1.0/6.0` × 6 = `0.9999999999999999 < 1.0` ⇒ 3 战斗房口径**一只法师都不出**，实得 `{warrior:10, archer:6, mage:0}`，要 `10/5/1/1`；旧 4 房口径侥幸凑对）⇒ 改**整数 Bresenham**。另有 `g09:455 _build_room_waves(3)`（房 3 已是休息层 ⇒ 空数组越界 ⇒ 6 条级联假红）、`30%`→`30%%`、`g11` 端到端逐房假设（按 `room_kind()` 分流）、`g14` 升级页"已释放实例比较"假红（测试侧，产品两点未放宽）、`g14` `room_links` 判据与 `forge_fail` 陈旧计数。
- 两条点名负向都有鉴别力（NEG-A 掉落 ⇒ **109/1**；NEG-B 清房给钱 ⇒ **110/1**），并各修掉一次**假绿**（掉落被自动拾取吞掉 / `_open_doors` 幂等早返回使断言空转 ⇒ 补 `_doors_open = false` 前置 + "门确实开了"前置断言，g14 109→110）；还原证据 `Compare-Object DIFF_COUNT=0`、`LIVE_SHA16 = BACKUP_SHA16 = 7A6F4F55E763D8C8`、`NEG` 残留 0。

### 30.3 用户两条指令（睡前）
- **双击启动游戏** ✅：`C:\Users\bdfzz\Desktop\RogueSide 开始游戏.bat` + `.lnk`（目标 `D:\Godot\Godot.exe --path D:\Project\Game`，主场景 `res://scenes/main_menu.tscn`）；验证 `--headless --quit-after 90` ⇒ `EXIT=0` / `SCRIPT ERROR 0` / `Parse Error 0`。
- **睡前授权**（`D-166`）：「优先参考设计中的文件；设计中未提到的记录下来、按推荐的来，明早复核」⇒ 按 `Design/28 §6`（= `Design/10 F1~F5`）推荐默认执行；系数 `= loot_library.gd:56 STAGE_MULT`（⛔ 不建第二条曲线）；第 1 关 ×1.0 ⇒ 零行为变化。用户另要求「尽量节省 token」。

### 30.4 下一步
1. `code2` 在绿树上重拍 **8 张**（`task-88`，含新增 `deliver_rest_room` / `deliver_forge_ui`）+ 回写实测 md5 ⇒ 报「shots done」；
2. 放 `code3` 开 **`task-90`**（金币经济统一 + `shop_refresh` 接线 + `shop_screen.gd` 刷新入口，已批扩 scope）；
3. 最终一次权威全量 + 看板重建 + 交付简报。

---

## §31 `task-91` 独立复核（`review`）结论 + 冻结脚本加固（2026-10-17 02:5x）

### 31.1 复核结论：数字全对，但**"基线 = 当前树"被推翻**
- ✅ 它自己按正则重算 `_lead25_full.log`：`1802 / 0` · `RESULT: PASS` · `FAIL` 行 **0** · `SCRIPT ERROR` **0** · `Parse Error` 仅 1 条（`_test_save.tres` 故意写坏档）· `ERROR` 11 = 泄漏 8 / 存档 3（busy 0 / conn 0）· ⭐ **`EXIT=0 用时 181.0s 组=full` 确实在日志本体**（`A⑤` 缺口闭环）。
- ⛔ **基线只对 02:34:57 那棵树成立**：`用时 181.0s` 反推开跑 ≈ 02:34:57，此后 `economy.gd`(02:43:33 新文件) · `loot_library.gd`(02:43:40) · `shop_library.gd`(02:44:02) · `game.gd`(02:44:51) · `shop_screen.gd`(02:45:20) 接连落地 ⇒ **宣布交付前必须重跑一次带 `EXIT=` 的全量**。
- ⛔ 新经济层 `tests/` **零引用**（`Economy` 只出现在函数名 `_test_task19_economy_chain`）；且 `economy.gd:20-21` **自称**有钉子断言 `Economy.COEFF == LootLibrary.STAGE_MULT`，**实测不存在** ⇒ 注释与事实相反（`code3` 落地补断言时一并改）。
- ✅ 负向链 4 条硬成立：`task-89` 六件齐全（`188/3 FAIL EXIT=1` → 3 条红逐字命中 → 备份 SHA16 `16B5B4191DA314A6` → `Compare-Object` 0 行 → 复跑 `188/0`）· `g12`（`94/1` 红在 `:60 淡出走完后确实不出声` → 修后 `94/0`）· `g10` 材料率（`445/4` 红全在材料率断言 + 还原 `DIFF=0`）· `g11` mutant **自证**（`_c3_g11b` 里 `:13/:14` 两条 PASS：每个变异真落到副本 + 9 字段全部被抓）。
- ⚠ 只有"结果级"证据的两条：`g14` NEG-A/B 无 `Compare-Object`/SHA16（`_c3_neg_backup/game.gd` 是唯一基底，且已被 02:44 的重构覆盖）· `g10` 负向（01:11）早于现 `g10`（02:14）一次修订。
- ✅ 可宣称：02:34:57 那棵树的 `1802/0 + EXIT=0`、`task-89` 链、`g12` 修复、`g11` mutant 9/9、`g14` 110/0 与 4 条前置断言。

### 31.2 冻结脚本**第四轮加固**（组长，按审计点 4 做）
- ⭐ **新增「变异标记扫描」并纳入 GREEN 判定**（主信号）：扫 `scripts/** + tests/**` 的 **强标记** `if false` / `NEG_BACKUP` / `XXX_MUTATION` ⇒ 命中即 **NOT GREEN**（实测事故正是 `game.gd` 的 `if false and is_boss:` 没还原 ⇒ 4 条假红）；弱标记 `mutant|变异` 只统计（实测 20 处 = 测试正常命名与注释，⛔ 不拦）。
- ⭐ **漂移/变异结论写进日志本体**（原来只 `Write-Output` 到控制台 ⇒ 日志里 0 命中，"漂移 ✅ 无"无法单凭日志复核）。
- ⭐ **快照覆盖扩到目录式与 `__` 路径式**（`_c3_neg_backup/game.gd`、`_review_backup/scripts__level__game.gd`）；并把"快照不一致"降级为**参考**（20 个快照里 5 一致 / 9 跳过 / 6 不一致 —— 多数是历史修订，**不代表漂移**，以强标记行为准）。
- `-ParseOnly` 不再把未预检显示成 ✅（改印「—（`-ParseOnly` 未预检，⛔ 不要当成 ✅）」）。标定：`Parser::ParseFile` = 0 语法错误；`-ParseOnly -LogPath _lead25_full.log` ⇒ 打印 `1802 / 0` + `EXIT=0` + 两行「—」+ 判定「✅ GREEN（数字可引用；⚠ 未做变异/漂移预检）」。

### 31.3 下一步（顺序不可换）
1. `code3` 完成 `task-90`（含 **`Economy` 断言 + `COEFF == STAGE_MULT` 钉子**、`shop_refresh` 接线、`shop_screen` 刷新按钮）⇒ 报「完成 · 树空闲」；
2. 组长跑**最终权威全量**（新脚本 ⇒ 日志自带 `EXIT=` + 变异/漂移结论）⇒ 全绿才可宣布交付；
3. 唤醒 `review` 做**最终对抗性复核**（新基线 + `Economy` 断言 + `g14` NEG 还原证据）；
4. 看板重建 + 交付简报（含 8 张图与两点披露）。

---

## §32 `task-90` 验收 + **最终权威全量 1841/0**（2026-10-17 03:0x）

### 32.1 `task-90` 收货（`code3`，板面 completed rev 3）
- 落盘 6 文件：**新建 `scripts/data/economy.gd`**（112 行，`COEFF = [1.00,1.20,1.45,1.75,2.10]` + `coeff/scale/gold_base_range/gold_range/roll_gold/price_for/forge_gold/shop_refresh_price/recycle_gold_for`，金币字面值**唯一落点**）· `loot_library.gd`（`GOLD_NORMAL/GOLD_ELITE` 改 `Economy.*_BASE` 别名、`roll_gold()` 委托；`STAGE_MULT` 一字未动）· `shop_library.gd`（价目改别名 + `price_for(..., stage)` + `roll_stock(rng, stage)` + 新增 `reroll_unsold()`）· `game.gd`（`try_forge()` 走 `Economy.forge_gold(current_stage())`、`_shop_refresh_count` 双复位、新增 `refresh_shop_stock()`/`shop_refresh_preview()`、`drop_loot()` 传 stage、三处过期注释改正）· `shop_screen.gd`（`Refresh` 按钮 + KEY_4，⛔ 界面不扣钱/不加暗底）· 测试 `g10`（+25 条：A 钉子 / B 第 1 关逐位不变 / C 基准钉子 / D 掷点=先掷基准再乘系数 / E 夹取与刷新价 / F `reroll_unsold()` 语义）+ `g09`（+14 条刷新：价格阶梯 8-16-24 / 第 4 次拒绝且不扣钱 / 钱不够不扣钱且货架不变 / 换店计数清零 / 已售格不复活）。
- 组长首轮独立验收：`tests/` 对 `Economy` 引用 **0 ⇒ 44~47 处**；A 钉子实写在 `tests/groups/g10_wiring_loot.gd:2504-2506`（逐位比较 + 长度）；`game.gd` 的 `refresh_shop_stock|shop_refresh_preview|shop_refresh` **18 处命中**；`shop_screen.gd` 的 `Refresh|_on_refresh_pressed|KEY_4` **22 处命中**；`economy.gd` 112 行 / 7 368 B；**强标记扫描 0 命中**。
- 五条负向（每条：先红 → 逐字还原 → 双端 SHA16 + `Compare-Object DIFF_COUNT=0`）：NEG-1 `coeff()→1.0` ⇒ g10 470/3（还原 SHA16 `85E3AA2FACACA3BA`）· NEG-2b 删刷新上限守卫 ⇒ g09 177/2（`899551A735BA4365`）· NEG-3 删已售格守卫 ⇒ g10 470/3（`CAE77BC94B8FDC9F`）· NEG-4a/4b `COEFF[2]` 单改/双改 ⇒ g10 470/1（1.45 有**两道**守卫）· NEG-5 奖励箱 `run_gold += 10` ⇒ g14 110/1。
- 三组单跑：`g10` **470/0** · `g09` **177/0** · `g14` **110/0**（均 `EXIT=0` / `SCRIPT ERROR 0` / `Parse Error 0`）；`recycle` 只登记汇率（UI 归后续）、`shop_refresh` 只在成功路径播音。

### 32.2 ⭐ 最终权威全量（组长亲跑，冻结锁 `D-165` 下）
`pwsh -NoProfile -File .team/tools/freeze-run.ps1 -Tag lead26` ⇒ `.team/tools/_lead26_full.log`（198 223 B，182.0s）：
- **检查 1841 / 失败 0 / `RESULT: PASS` / `SCRIPT ERROR: 0` / `Parse Error: 0` / `EXIT=0`（在日志本体）/ 判定 ✅ GREEN**
- `ERROR` 11 = 退出泄漏 8 / 存档 3 / busy 0 / conn 0；**变异标记 ✅ 0 命中强标记**（弱标记 20 处不拦）；`备份漂移 ⚠ 13 个历史快照不一致`（参考级，⛔ 不代表漂移，以变异标记为准）。
- 基线演进：**1446 → 1653（`task-84`）→ 1802（`task-78`+`task-89`）→ 1841（`task-90`）**。

### 32.3 交付面（六项 `D-93③` 全绿）
B1 四型真实 AI ✅ · B2 跨房并集 4 型 ✅ · B3 Boss 第 5 房 ✅ · B4 商店 + 休息层 ✅ · B5 音频 23 音效 + 6 BGM（含 `rest`，8.98 MB ≤ 10 MB）✅ · B6 成年立绘 ✅；外加**锻造（材料 2 + 金币 5 / 品质 75-20-5）** ✅、**其余 DamageKind 消费点**（F4：唯一消费点 `hurtbox.gd:115`，`TRAP` 有判定无源 = 设计侧既定）✅、**关卡模板 #4/#5/#7**（F1~F3）✅、**8 张交付图** ✅。

### 32.4 待办（非阻塞）
唤醒 `review` 做**最终对抗性复核**（新基线 + `Economy` 断言非空转 + 五条负向证据链 + 三条新证据行）⇒ 看板重建 ⇒ 交付简报（含两点披露：结算图演示数值、三界面不画暗底）+ 用户明早复核 `D-166` 的推荐默认值（`🟡-12`~`🟡-16`）。

---

## §33 交付前最后一道闸：`review` 最终复核 = **可以宣布交付**（2026-10-17 03:1x）

### 33.1 复核结论（只读；它自己按正则重算）
- ✅ **基线数字全对**：`_lead26_full.log`（198 223 B / 2 218 行）`检查 1841 / 失败 0` · `RESULT: PASS` · `^\s*FAIL` 0 · `SCRIPT ERROR` 0 · Parse Error 仅 1 条（故意坏档）· `ERROR` 11（泄漏 8 / 存档 3）· **`EXIT=0 用时 182.0s 组=full` 在日志本体第 2216 行**；台账新格式首次真实产生 `2026-10-17 02:58:18 | lead26 | 1841/0 | … | EXIT=0`。
- ✅ **基线 = 当前树**（上轮 `lead25` 的毛病已消除）：反推开跑 ≈ **02:55:16**，此后 `scripts|tests|scenes|project.godot` 写入 **0 个文件**；`code3` 全部文件 ≤ 02:47:09；`tests/preview_first_stage_shot.gd` 确认**不在 `GROUP_SCRIPTS`**（`tests/auto_test.gd:25-40` 只有 g01..g14）。
- ✅ **`Economy` 断言存在且非空转**：A 钉子在 `tests/groups/g10_wiring_loot.gd:2505-2507`（`Economy.COEFF == LootLibrary.STAGE_MULT`，`Array` 的 `==` 逐元素 + 长度）；`scripts/data/economy.gd:27` 与 `scripts/data/loot_library.gd:56` 是**两份互相独立的字面量**（谁也不别名谁）+ `g10:2508-2511` 二次钉字面值；实证 = NEG-4a 单改 `COEFF[2]` ⇒ A 钉子当场红。
- ✅ **五条负向全链闭合**（实际 **7 份**负向日志，NEG-2 与 NEG-2b 红行逐字相同）：NEG-1 470/3 · NEG-2/2b 各 177/2 · NEG-3 470/3 · NEG-4a/4b 各 470/1 · NEG-5 110/1；三条 green 收尾全 `EXIT=0`。
- ✅ **三条新证据行**：`EXIT=` 在日志本体；强标记扫描它独立复核也是 0；`备份漂移 ⚠ 13` 的"历史快照"判断**站得住**（13 个快照每个都早于其现文件，另有 12 个逐字一致）。

### 33.2 ⛔ 它指出的三处口径（已按此对外）
1. **"日志里写着 `判定 ✅ GREEN`" 是错的** —— 该行原来只在控制台 ⇒ **已修脚本**：`Show-Summary` 把判定写成 `$script:verdictLine` 并 `Add-Content` 进日志本体（两处判定分支都改；`-ParseOnly` 分支改印「—（未预检）」）。对外引用统一用 `RESULT: PASS + EXIT=0 + 失败 0`。
2. **`Economy` 引用数不是 47，实测 51 行 / 63 次出现**（`Economy.` 60 次）⇒ 对外改口。
3. **`备份漂移` 行的数字被 `Compare-Object -SyncWindow 20` 虚高**（`_c3_neg_backup/game.gd` 报 3751，默认窗口仅 83，其中 0 行含 NEG 痕迹）⇒ 已改脚本注释：**当签名读、别当规模**；并纠正兜底口径 —— **值级变异不留强标记，真正的兜底 = 钉子断言 + 现文件 == 预变异快照的 SHA16**。

### 33.3 ⭐ 组长补的自含工件（`review` 指出 code3 只留 `.log`、无 SHA16/DIFF 工件）
`.team/tools/_lead26_restore_evidence.txt`（组长独立生成，默认窗口 + SHA256 前 16 位）：**7/7 快照差异 0 行且双端 SHA16 相等** —— `_c3_t90_neg1_backup → economy.gd 85E3AA2FACACA3BA` · `neg2/neg2b/neg5 → game.gd 899551A735BA4365`（三份同哈希 ⇒ 期间从未留在变异态）· `neg3 → shop_library.gd CAE77BC94B8FDC9F` · `neg4a → economy.gd 85E3AA2FACACA3BA` · `neg4b → loot_library.gd A3A9609E97A56DED` ⇒ 与 `code3` 自报的 SHA16 **逐个吻合**。

### 33.4 它的明确回答
**可以对用户宣称交付**（六项声明全部到位）；⛔ 不可宣称：日志里的 GREEN 行 / `Economy` 47 处 / "漂移预检能兜住所有未还原变异" / "负向工件已落盘"（现由 33.3 补齐）/ "零错误"（退出期 11 条 ERROR = 已知噪声）/ "负向共 5 条"（实际 7 份）。


## §34 用户实机反馈四条 + 追加三条 ⇒ D-168 七房真分支 + **权威全量 1872/0**（2026-10-17 13:2x）

**用户的 7 条反馈**（原话见 .team/STATE.md 上文 m04819 / m04884~m04886）：①休息层找不到 ②第二房间不该能向左回退、
下一关入口应在最右墙开三个入口 ③Boss 顶部独立血条没看到 ④Boss 召唤/冲撞没看到 ⑤休息层怎么还刷掩体
⑥前三个战斗关波数改 1/2/3 ⑦背包里应能拖拽到对应槽位装备/替换 ⑧为什么改成纯线性的了（要能提前看后两关）。

**落地（全部组长直接改，未派团队）**
- **D-168 真分支房图**：7 间 [C,C,C,C,C,R,B]；
oom_links = [1, [2,3,4], 5, 5, 5, 6, -1]
  （房 1 右墙 **3 扇门** ⇒ 真三选一；2/3/4 各自 → 休息 5 → Boss 6 终点无门）。
  level_def.gd 新增 
oom_links 元素可为 Array[int]、
ext_room_* 系列、wave_counts。
- **只右墙有门**：game.gd::_build_walls() 重写，上/下/左三面整面实墙；右墙按分支数等分留门洞；
  _make_door() 写 	arget_room meta + 绑定触发器 ⇒ 玩家点哪扇门就进哪间房；Boss 房 0 扇门（整面实墙）。
- **波数数据化**：wave_counts = [1,2,3,3,3,0,0] ⇒ 前三个战斗关 **1/2/3 波**（房 3/4 = 3 波，休息/Boss = 0）。
- **休息层**：⛔ 不刷掩体（pillars/_pillar_rects 清空）；**常驻标签**「休息层 · 商人 / 铁匠 / 奖励箱」；
  不再只有 2 秒 toast。
- **Boss 独立血条**：hud.show_boss_bar(Health) 在 _spawn_boss() 接线、Boss 死 _on_enemy_died() 收起；
  ⚠ 踩坑：_build_room() 末尾无条件 hide_boss_bar() 会被执行在 spawn 之后 ⇒ 改成**非 Boss 房才收**。
- **房间预览图**：hud.set_room_map(columns, current, kinds) —— 右上角按列画 7 间（战斗=灰/休息=绿/Boss=紫，
  当前房白框、已过的列变暗），进房即刷新（game.gd::_room_map_columns() 从房 0 BFS 摊列）。
- **背包拖拽装备**：Loadout.equip_to(item, slot_id) -> Dictionary（认落点那一格，返回 {ok, replaced}）；
  InventoryScreen.equip_slot_at(pos) / quip_dragged_at(pos, index)；接收器 _drop_data 改带落点
  ⇒ 拖到装备格 = 穿上/替换（旧装备回背包那一格），拖到空白处仍是「拖出 = 丢到地上」，
  拖到装不进的格 → 提示「装不进」且不丢。
- **Boss 技能没看到**：nemy_boss.gd::_can_attack() 早已覆盖为 _available_skill(distance) != &""
  （D-167 的距离门本来就在），用户反馈时的观感来自"要贴到 34px 才放招"的旧基类逻辑。

**测试迁移（全部转绿）**：g09 177/0 · g11 73/0 · g12 94/0 · g13 **193/0**（+5 条血条断言）·
g14 **113/0**（+3 条休息层无掩体/常驻标签/房图）· g03 157/0 · g10 **479/0**（+9 条拖拽装备）· 其余不变。

**权威全量**：pwsh -NoProfile -File .team/tools/freeze-run.ps1 -Tag lead27 ⇒
.team/tools/_lead27_full.log，**检查 1872 / 失败 0 / RESULT: PASS / SCRIPT ERROR 0 / Parse Error 0 / EXIT=0 /
判定 ✅ GREEN**，188.7s。基线演进 1446 → 1653 → 1802 → 1841 → **1872**。

## §35 用户反馈「进休息层瞬间进 Boss 层」根因 + 修法 + **权威全量 1879/0**（2026-10-17 15:2x）

**现象**（m05448 用户原话）：「我进入休息层后瞬间就进入boss层了，这大概率是个bug」。

**根因（两个叠加，都在 `scripts/level/game.gd`）**
1. **`_make_door()` 用 `trigger.set_deferred("monitoring", false)`** ⇒ 新门触发器进场景树时
   仍带默认 `monitoring == true`。玩家是从上一间"贴着右墙门洞走进来"的，两间的门在**同一个 x**
   （右墙 832）⇒ 新房间的门一建成就被判"已重叠"，`body_entered` 在换房当帧又响一次 ⇒
   **一帧连跳两间**（休息层 → Boss 房）。
2. **`_build_room()` / `_build_rest_room()` 的顺序是"先建墙建门、后挪玩家"** ⇒ 建门那一刻玩家
   还在上一间的位置，加剧了第 1 条。

**修法**
- `_make_door()`：`trigger.monitoring = false` **在 `add_child()` 之前直接赋值**（不再 `set_deferred`）。
- `_build_room()` / `_build_rest_room()`：**先清房 → 立刻挪玩家到新房间出生点 → 再建墙建门**。
- `_on_door_entered()`：加**距离判据** `player.global_position.distance_to(trigger.global_position) > DOOR_W * 2.0`
  ⇒ 丢弃迟到信号（真人进门距离 ≤ ~60px；迟到信号差 600px+）。测试里调门要先 `player.global_position = door.global_position`。

**回归测试（新增 g14 两条 + 迁移 2 处调用）**
- `g14::_test_rest_entry_does_not_skip_to_boss`：房 2 走右墙门 → 休息层，站 3 秒断言不掉进 Boss 房。
- `g14::_test_rest_entry_physical_walk`：**真实物理**按住 `move_right` 推身体进门，逐帧记录
  `room_index` 序列 ⇒ 断言序列 = `[2, 5]` 且 5 与 6 不同时出现（这条**能复现原 bug**：修前序列是 `[2, 5, 6]`）。
- `g11` 端到端 ④ 与 `g14` 第一条：调 `_on_door_entered` 前先把玩家摆到门位置（贴合真实物理）。

**权威全量**：`freeze-run.ps1 -Tag lead28` ⇒ `.team/tools/_lead28_full.log`，
**检查 1879 / 失败 0 / RESULT: PASS / SCRIPT ERROR 0 / Parse Error 0 / EXIT=0 / 判定 ✅ GREEN**，196.7s。
基线演进 1446 → 1653 → 1802 → 1841 → 1872 → **1879**。

## §34 · D-170 Boss 霸体（2026-10-17 15:1x，用户实机反馈）

**问题**（用户原话）：「boss不应当被我的攻击打断行动，不然我可以通过连续攻击使得boss完全无法行动」。

**根因**：`enemy_base.gd::_on_damaged()` **无条件**进 `State.HURT`（`_timer = hurt_time` = 0.22 s）
并设平面击退速度 ⇒ 每挨一下丢一次行动。杂兵这是手感；Boss 前摇 0.45~0.70 s，高射速下可被**永久定住**。

**修法**
- `scripts/actors/enemy_base.gd`：新增 `@export var super_armor: bool = false`；`_on_damaged()` 里
  算完 `_alert_position` 后，若 `super_armor` ⇒ `_flash(...)` + `_apply_knockback_height(power)` 然后 **return**
  （⛔ 不设 `velocity`、⛔ 不转 `HURT`、⛔ 不改 `_timer`）。
- `scripts/actors/enemy_boss.gd::_ready()`：`super_armor = true`（**杂兵保持 false**）。
- 视觉上抛**保留**（`launch_v0 = 200`、峰值 ≈ 31px，`Design/04:126` 的"更沉"不变；高度轴纯渲染、不构成打断）。
- 作废条文：`Design/04-敌人与Boss.md` §2-A「可打断 ✅ 前摇期」及其测试行 ⑤ ⇒ 该文件已就地加注指向 `D-170`。

**新钉子**：`g13_boss.gd::_test_boss_super_armor_no_interrupt()` 5 条 —— `super_armor == true` ·
前摇期受击 `state` 仍 `ATTACK` · 不吃平面击退 · 血照掉 · 连打 3 次仍 `ATTACK` 且召唤照样生成 6 只。

**权威全量**：`freeze-run.ps1 -Tag lead28` ⇒ `.team/tools/_lead28_full.log`，
**检查 1887 / 失败 0 / RESULT: PASS / SCRIPT ERROR 0 / Parse Error 0 / EXIT=0 / 判定 ✅ GREEN**，199.1s。
基线演进 1446 → 1653 → 1802 → 1841 → 1872 → 1879 → **1887**。

## §35 · 掷刀贴图 = Boss 手上那把大刀（2026-10-17 15:4x，用户实机反馈）

**用户原话**：「我说的掷刀是他手上那把大刀」——上一轮我把 S3 	hrow_pickup 说成"丢刀-捡刀"，
用户指出：飞出去的必须**是他手里那把大刀**。

**改前**：`scripts/actors/boss_blade.gd::TEXTURE = weapon_dagger_held.png`（**24×8 小匕首**）——
Boss 是 96px 哥布林王、贴图里手上是一柄大刀（`assets/goblin8dir/boss_goblin_king_*/south.png`，
刀身约 40px），飞出去的却是匕首 ⇒ 读不出"他把刀扔了"。

**改后**：`TEXTURE = weapon_sword_held.png`（40×8）+ `const VISUAL_SCALE := Vector2(2, 2)`
⇒ 视觉 **80×16**（整数倍缩放，不糊像素）。**判定框一点没动**（`HITBOX_SIZE` 仍 12×8 ⇒ D-28 判定 ≤ 视觉）。
⚠ **已知瑕疵**：哥布林王的刀是**烘进贴图**的 ⇒ 掷出后手上的刀画不掉（空手期仍有刀形）。
要修得给 Boss 出"空手"帧（`assets/**` 属美术写作用域），本轮不做。

**新钉子**：`g13_boss.gd` 两条 —— 贴图路径/尺寸（`weapon_sword_held.png` 40×8）+
视觉 80×16 且判定仍 12×8；`BLADE_TEXTURE_PATH_SPEC` / `BLADE_TEXTURE_SIZE_SPEC` 已同步。

**权威全量**：`freeze-run.ps1 -Tag lead29` ⇒ `.team/tools/_lead29_full.log`，
**检查 1889 / 失败 0 / RESULT: PASS / SCRIPT ERROR 0 / Parse Error 0 / EXIT=0 / ✅ GREEN**，199.0s。
基线演进 … → 1879 → 1887 → **1889**。

## §36 · 吟游诗人套 / 忍者套（2026-10-17 · D-172）

**用户需求**：先出这两套 —— 各 5 件，2 件套移速 +5%，吟游诗人 5 件套远程 +20%，
忍者 5 件套「1.5 s 未受伤 ⇒ 下次近战 +100%，CD 3 s」。

**数据**：`scripts/data/armor_set.gd` 新增 `set_bard` / `set_ninja`（**只有 2 / 5 两档**，
`piece_names` 点名 5 个部位）；`EquipmentData.make_armor(..., set_id)` 用专名
（同名多件补部位后缀：吟游诗人的皮靴（左脚）/（右脚））；`ArmorSet.piece_slots()` / `find()` /
`roll_piece(rng)`（`PIECE_DROP_CHANCE = 0.35`）。

**接线**：`move_speed_percent` → `player.effective_max_speed()`（真百分比）；
`ranged_damage_mult` → `player._apply_loadout_stats()` → `WeaponHolder.ranged_damage_mult`
→ `BulletSpawner.spawn/spawn_fan(damage_mult)`；忍者 5 件套状态机在 `player.gd`
（常量 `NINJA_SET_ID/NINJA_TIER/NINJA_ARM_DELAY/NINJA_COOLDOWN/NINJA_DAMAGE_MULT` + `_ninja_cd_left`），
消耗点唯一在 `_apply_melee_stats()`。

**掉落**：`scripts/level/game.gd`（地上掉落 + 宝藏箱）与 `scripts/data/shop_library.gd`（商品格）三处。

**权威全量**：`freeze-run.ps1 -Tag lead30` ⇒ `.team/tools/_lead30_full.log`，
**检查 1925 / 失败 0 / RESULT: PASS / SCRIPT ERROR 0 / Parse Error 0 / EXIT=0 / ✅ GREEN**，199.3s。
基线演进 … → 1889 → **1925**（`g10` 479 → 515，新增 36 条）。

## §37 · Boss 空手期贴图（2026-10-17 · D-173）

刀掷出/落地（`BLADE_FLYING` / `BLADE_GROUND`）⇒ 贴图切到 `empty/` 图层，捡回（`HELD`）⇒ 切回。
派生素材 8 张：`assets/goblin8dir/boss_goblin_king_yellow/empty/{south,south-east,east,north-east,north,north-west,west,south-west}.png`
（生成脚本 `.team/tools/_gen_empty_hand.py`，判据 = 最大钢色连通块 + 暗描边 2 圈外扩）。

**权威全量**：`freeze-run.ps1 -Tag lead31` ⇒ **检查 1930 / 失败 0 / RESULT: PASS / SCRIPT ERROR 0 / Parse Error 0 / EXIT=0 / ✅ GREEN**，200.5s。
基线演进 … → 1889 → 1925 → **1930**。

## §38 · 背包拖拽 = 显式状态机（2026-10-17 · D-174）

`scripts/ui/inventory_screen.gd`：按下记账 / 长按 0.28s 或移动 4px 拿起 / 松手按落点结算
（装备格穿上 · 背包格换位 · 空白处丢地上）/ ESC 取消 / 没拿起就松手 = 点击。
`Inventory.move_at()` 新增。⛔ 引擎 DnD 与 `_install_bag_drag()` 已停用。

**权威全量**：`freeze-run.ps1 -Tag lead32` ⇒ **检查 1938 / 失败 0 / RESULT: PASS / SCRIPT ERROR 0 / EXIT=0 / ✅ GREEN**。
基线演进 … → 1925 → 1930 → **1938**（`g10` 515 → 523）。
---

## §39 · 2026-10-17 用户六条反馈交付（`D-175`）

用户 15:0x~16:0x 陆续提了六条，一次交付：拖拽幽灵跟手（原来钉在原地）· 拿起时高亮可装槽位 + 同类装备 ·
套装面板画到背包下方并写出档位给什么 · 房图预览画连线（通向休息层三条路）· 左墙关闭大门表示"从哪来" ·
第 1 关改森林主题（9 张程序化素材，掩体换成篝火/帐篷/树/木桩/箭靶/哥布林王像）。

代码落点：`scripts/ui/inventory_screen.gd`（跟手/高亮/套装面板）· `scripts/ui/hud.gd`（连线）·
`scripts/level/game.gd`（大门）· `scripts/level/arena_floor.gd` + `assets/sprites/decor/*`（森林）。

**权威全量**：`freeze-run.ps1 -Tag lead33` ⇒ **检查 1974 / 失败 0 / PASS / SCRIPT ERROR 0 / Parse Error 0 / EXIT=0 / GREEN**。
基线演进 … → 1930 → 1938 → **1974**（`g06` 292→302 · `g10` 523→530 · `g11` 73→85）。

## §40 · 2026-10-17 本轮四条用户反馈 + 两项设计缺口（`D-176`~`D-180`）

**基线**：权威全量 `-Tag lead35` ⇒ **检查 1995 / 失败 0 / RESULT: PASS / SCRIPT ERROR 0 / Parse Error 0 / EXIT=0 / ✅ GREEN**（上一轮 1974）。

**① 浮动伤害数字**（`Design/12:239`、`Design/01:54`）：`scripts/combat/damage_number.gd`
（12px / 暴击 17px，白·金·红三色）。挂在 `Health.damaged` 上：`enemy_base.gd::_on_damage_number` /
`player.gd::_on_damage_number`（红）。`g01` +2 用例（打中出数、数字=伤害、玩家挨打也出数）。

**② 狙击「不能移动中射击」+「前摇大」**（`Design/16:161`）：`WeaponData.requires_stationary`、
`WeaponLibrary.SNIPER_WINDUP = 0.34`；`player.gd::_tick_move()` 用实际速度
（`STATIONARY_SPEED_EPS = 8.0`）挡扳机，读口 `stationary_blocked()`。`g01` +1 用例（移动被挡 / 站定能打）。
⚠ `§1.9⑫` 的"远程全部 0.10"改成"7 把 0.10 + 狙击 0.34"（`g06` 已同步）。

**③ 毒阵（DOT 的「源」，用户口径 m07334）**：`poison_patch.gd`（半径 46 / 累计 1.5 s / 8 s 自散 /
一次性）+ `dot_source.gd` 的**小数池**（0.5/秒 × 2 跳 ⇒ **总伤害 1 点**）+ 祭司
`_only_self_left()` / `_tick_poison()`（CD 4.0 s、有效距离 240 px、与治疗互斥）。
`g08` +2 用例（含"总伤害必须正好 1 点"，防取整成 2）。

**④ Boss 召唤按血量分档（用户 m07480）**：`game.gd::_on_boss_summon_requested(boss)` ——
**> 50% 血只放 3 个 `archer`**，`≤ 50%` 才是原 6 只（3 法 + 3 近）。`g13` +3 用例。

**⑤ 立绘「透明/糊成一团」修（用户 m07481）**：两条根因 ——
(a) 全透明像素残留生成底色 ⇒ `.team/tools/_fix_portrait_alpha.py` 做 alpha bleed
（游侠 70518 px / 武士 88439 px，只改 RGB、alpha 保持 0）；
(b) 立绘深色衣服与卡片底色**同为** `#1A1F2E` ⇒ `lobby.gd` 在立绘下垫 `PortraitBack`（`TERRAIN_LIGHT`，同矩形）。
`g03` 的 z 序判据同步（立绘 index 1、底板在下面）。截图已重拍：`screenshots/deliver_lobby.png` 等 8 张。

**测试组现状（本轮跑过的）**：`g01` 41 / `g08` 62 / `g13` 210 / 全量 1995，全 0 失败。
**坑（本轮新增）**：`tests/groups/g08_enemy_types.gd` 里 `player.health.reset()/loadout.reset()` 是**多处出现**的锚点，
用文本替换插代码会插到**别的函数**里（本轮真的插歪过一次，症状是 `Function "_poison_dots_on_player()" is a coroutine`）
⇒ 往测试文件里插函数时**必须**用"行号/函数边界"定位，插完 `--check-only`。


## §41 · 2026-10-17 立绘破洞 + 弱点系统（`D-182` / `D-183`）

**① 游侠立绘「透明」= 轮廓内破洞**（用户 m08625 划范围：「开局时那个大立绘而不是大厅的」）
- 真因：PNG **轮廓内部**有 `alpha=0` 的洞（游侠 24 洞 / 2470 px、武士 7 洞 / 491 px）。大厅卡片底色与衣服同色 ⇒ 看不见；
  开局幕背后是第一关草地 ⇒ 露绿。
- 修：`.team/tools/_fix_portrait_holes4.py`（每洞取四周颜色众数平涂，`KEEP_AREA = 700` 保留举臂缝隙 800 px）。
  前三种"最近邻/扩散/抖动"全部失败并留档（见 `D-182`）。跑完必须 `--import` 重烘焙 `.ctex`。
- 守护：`g06::_test_portrait_no_interior_holes()`（洞总面积 / 单洞 ≤ 900 px，⛔ 不断言 0）。
- 截图重拍：`screenshots/deliver_intro_ranger.png`、`deliver_lobby.png` 等 8 张（`tests/preview_first_stage_shot.tscn`）。

**② 弱点系统**（`Design/16:162`，缺口清单第 ① 项，本轮补齐）
- 武器声明 `WeaponData.weakspot_multiplier`（狙击 3.0 = +200%；`Design/16:27` ×6 上限算式）；敌人 `EnemyBase.weakspot_hit(pos) -> bool`。
  ⚠ 分工不能混：两边都返回倍率会变成 ×9。
- 几何按 `Hurtbox` 半径比例（头 1.00r/0.60r、胸 0.35r/0.55r），因为子弹在「受击圆 + 子弹圆」相切处才判定。
- 表现按暴击（金闪 + 大号字）；测试 9 条含 **×2 × ×3 = 156** 的叠乘钉子（抓重复乘）。

**③ 本轮数字**：`-Tag lead37` 2003/0 → 修弱点的 g01 → `-Tag lead38` **2013 / 0 / PASS / EXIT=0 / GREEN**。
新增测试：`g06` +2（立绘破洞 2 条）、`g01` +10（弱点 9 条 + 前提 1 条）。

**④ 踩坑**
- `Hurtbox` **没有** `radius` 属性（半径在子节点 `CollisionShape2D.shape`）⇒ 直接读报 `Invalid access to property 'radius'`。
- 测试里用 `current_health` 差值记伤害会撞 `previously freed`：狙击 ×3 一发打死木桩 ⇒ 改用 `damaged` 信号 + `raise_max()`。
- `.gd` 改完先 `--check-only` 再跑组；同一时刻只跑一个 Godot 实例。

---

## §42 · 2026-10-17 · 弓蓄力落地（缺口清单 ①②③④ 全部清零）

**① 缺口清单进度（`Design/**` 对照，用户 2026-10-17 要求逐条补）**

| # | 缺口 | 状态 |
| --- | --- | --- |
| ① | 弱点系统（`Design/16:162`） | ✅ `D-183` |
| ② | 浮动伤害数字（`Design/12:239`） | ✅ `D-177` |
| ③ | 弓蓄力（`Design/16:160`） | ✅ **`D-184`（本轮）** |
| ④ | 狙击"不能移动中射击"（`Design/16:161`） | ✅ `D-178` → **口径反转 `D-181`**（按住开火钉住，不是挡扳机） |
| ⑤ | 玩家激光连续光束（`Design/16:163`） | ⬜ 未做 |
| ⑥ | 法杖法力（`Design/16:164`，`character_data.gd:49 has_mana=false`） | ⬜ 未做 |
| ⑦ | 陷阱/爆炸/DOT 的关卡"源"（`Design/14:649`、`Design/20`） | 🟡 毒阵 = DOT 第一批源（`D-179`）；陷阱/爆炸仍缺 |
| ⑧ | 每关调色板（`Design/22`） | ⬜ 未做（现只有森林/石头两套 `ArenaFloor`） |
| ⑨ | 角色被动（`Design/02:12`） | ⬜ 未做 |
| ⑩ | 房间类型只有 3 种（`RoomType.Kind`：COMBAT/REST/BOSS） | ⬜ 未做 |
| ⑪ | 叙事正式文案（`Design/25:177` 占位 + TODO） | ⬜ 未做（等设计给文案） |

**② 本轮（弓蓄力）**
- `WeaponData.charge_time` / `charge_max_damage` / `is_charged()` / `damage_for_charge(ratio)`；弓 = 0.65 s、3 → 8 线性。
- `WeaponHolder._tick_charge()`：按住蓄力、松开出箭、封顶不过蓄、**移动中可蓄**、**换枪取消**（挂在 `_abort_windup()`）。
- `BulletSpawner.spawn/spawn_fan(..., base_damage_override)`：单发基础伤覆盖，**仍乘装备 `damage_mult`**。
- HUD：无弹匣的蓄力武器也画弹药条，填充 = 蓄力进度（蓝）。
- 测试 `g01` +15 条（`_test_bow_charge()`）。

**③ 本轮数字**：`-Tag lead38` 2013/0 → `-Tag lead39` **2028 / 0 / PASS / EXIT=0 / SERVICE ERR 0 / GREEN**（+15）。

**④ 踩坑**
- **蓄力必须排在"首发抬手"分支之前并 `return`**：否则按下会被当成普通枪起 0.05 s 抬手、自己就射了（实测那样"蓄满 8"永远到不了）。
- `WeaponHolder` 的"换枪/换弹/复位"都用 `_abort_windup()` 收口 ⇒ **取消蓄力也挂那里**，避免每个入口各补一行（漏一处就是"换枪后还在蓄"）。
- PowerShell 里给 `run_all()` 插一行时必须带 **Tab 缩进**（`"await _test_x()`"` 不带 Tab 会被写到 class body ⇒ `Parse Error: Unexpected "await" in class body`）。
- 测试标签里的"蓄力未实现"这类**状态文案**也要跟着改（`g07` 的 `[V1]` 打印行），否则下轮读日志会误判进度。

## §43 · 2026-10-17 · 第 1 关改 **9 房 / 5 战斗关** + 房图 2 列前瞻（`D-185`）+ 弓蓄力曲线改二次（`D-184` 修订）

**本轮交付**

| # | 内容 | 落点 | 关键数字 |
| --- | --- | --- | --- |
| 1 | 第 1 关 7 房 → **9 房**（战斗 0~6 / 休息 7 / Boss 8） | `scripts/level/level1.gd` | 波数 `[1,2,3,3,3,3,3,0,0]`、`boss_room_index = 8` |
| 2 | 一局 **5 个战斗关** | 同上 | 1+2+3+3+3 = **12 波** |
| 3 | 房 1 三选一分支（2/3/4 汇合到房 5），之后单线 5→6→7→8 | 同上 | 真分支 + 单向 DAG |
| 4 | 房图改 **从当前房起 2 列前瞻**（当前 / 下一 / 下下） | `scripts/level/game.gd::_room_map_columns()` | 用户 m09164 口径 |
| 5 | 弓蓄力伤害曲线：线性 → **二次 `t²`** | `scripts/data/weapon_data.gd::damage_for_charge()` | **3 / 3 / 4 / 6 / 8**（半蓄力 4，线性会是 6） |
| 6 | 测试数据驱动化（`g11` / `g09` / `g12` / `g14`） | `tests/groups/` | 休息层房号改成扫房型表 |

**权威全量**：`-Tag lead41` ⇒ **检查 2042 / 失败 0 / RESULT: PASS / SCRIPT ERROR 0 / Parse Error 0 / EXIT=0 / ✅ GREEN**
（`lead39` = 2028 ⇒ +14 条：房型/波数/出边/房图/曲线的新断言）。

**缺口清单进度**（`Design/**` 未实现项）：①弱点 ✅ ②浮动伤害数字 ✅ ③弓蓄力 ✅ ④狙击不能移动射击 ✅
剩：⑤玩家激光连续光束、⑥法杖法力、⑦陷阱/爆炸源、⑧每关调色板、⑨角色被动、⑩更多房间类型、⑪剧情正式文案。

**补记（同日，`-Tag lead43` 复验）**：截图脚本也是代码 —— 本轮三个"图对不上真机"的瑕疵全部修掉：
① 休息层房号写死 ⇒ 改成扫房型表（扫不到直接不出图）；② Boss 召唤 6 只的图要先把血压到 ≤50%（`D-180`），
连带 enraged 图要复位强度档再跨阈值；③ **休息层两行字重影**（`show_room_banner` + `enter_shop_room()` 的 toast）
⇒ `enter_shop_room(announce := true)`，休息层传 `false`。详见 `D-185` 附录。

## §44 · 2026-10-18 · 奖励箱不再给已持有的武器（`D-186`，用户 m09759）

| # | 内容 | 落点 | 关键数字 |
| --- | --- | --- | --- |
| 1 | `_random_weapon_id()` 新增 `exclude_owned` 参数（三档池：能用且没持有 → 能用 → 全类型） | `scripts/level/game.gd` | 抽 120 次零命中 |
| 2 | 奖励箱武器那一步传 `true`（Boss / 精英掉落不动） | `scripts/level/game.gd::try_open_chest()` | — |
| 3 | 新测试 ⑯：抽签层 + 反向对照 + 端到端 + 入槽 | `tests/groups/g14_rest_forge_chest.gd` | `g14` 120 → **125** |

**权威全量**：`-Tag lead44` ⇒ **检查 2047 / 失败 0 / RESULT: PASS / EXIT=0 / ✅ GREEN**（`lead43` 2042 → 2047）。

**设计上的取舍**：某类型全被持有时**允许重复**（宁可重复也不整箱拒绝 —— 箱子还带 2 件装备）。

## §45 · 2026-10-18 · 右下角副武器预览：色块 → **真图标 + 徽章式叠放**（`D-187`，用户 m09832）

| # | 内容 | 落点 | 结果 |
| --- | --- | --- | --- |
| 1 | 副槽从 `other.color` 实心方块改成 `WeaponPickup.icon_for(id)` 14×14 图标 | `scripts/ui/hud.gd::_draw_sub_weapon()` | 不再出现白方块（武士刀 `color = Color.WHITE` 是元凶） |
| 2 | 画序改成 主圆 → 副徽章（原先被主圆盖掉大半，换了图标也看不见） | `scripts/ui/hud.gd::_draw()` | 徽章式叠放，几何零改动 |
| 3 | 副徽章加暗底圆 + 圆环；空槽 = 暗底 + 中灰描边（显式空状态） | 同上 | `g07` 四条几何断言照旧 |

**权威全量**：`-Tag lead45` ⇒ **检查 2047 / 失败 0 / RESULT: PASS / EXIT=0 / ✅ GREEN**。

**教训**：同一件东西在两处显示时，取图函数必须是同一个（`WeaponPickup.icon_for`）；
"主预览真图标 + 副槽色块"这种不一致，用户一眼就会当成 bug。

## §46 · 2026-10-18 · 森林掩体不画 AO 细线（`D-188`，用户 m09926）

| # | 内容 | 落点 | 结果 |
| --- | --- | --- | --- |
| 1 | AO 是按**矩形**在南沿外 8px 画的 1px 直线；森林掩体改画装饰图后该线脱在装饰旁边 | `scripts/level/arena_floor.gd::_draw()` | 帐篷/树/篝火下不再有细线 |
| 2 | 新增 `pillar_decor_active()`（森林 + 能拿到装饰图 ⇒ 真），掩体 AO 仅在为假时画 | 同上 | 边界墙 AO 保留 |
| 3 | `ao_rect()` / `AO_WIDTH` / `ao_color()` 一字未改（只改"画不画"） | 同上 | 石墙主题仍照旧画 |
| 4 | 新测试 7 条：森林为真 / 石墙为假 / 切回为真 / 几何不变 | `tests/groups/g06_anim_terrain.gd` | `g06` 308 → **315** |

**权威全量**：`-Tag lead46` ⇒ **检查 2054 / 失败 0 / RESULT: PASS / EXIT=0 / ✅ GREEN**（`lead45` 2047 → 2054）。

## §47 · 2026-10-18 · 森林掩体碰撞箱 = 装饰图实心区（`D-189`，用户 m10042）

| # | 内容 | 落点 | 结果 |
| --- | --- | --- | --- |
| 1 | 碰撞矩形从"逻辑矩形 64/96"改成**装饰图 alpha 实心区**（内缩 4px、底部 12% 投影不挡） | `scripts/level/game.gd::pillar_collision_rect()` / `decor_solid_rect()` / `decor_alpha_bbox()` | 帐篷斜顶、木桩、靶子与视觉对齐 |
| 2 | 物理体只读 `_pillar_solids[i]`（`_build_forest_decor` 里一次性算好） | `game.gd::_add_solid()` | 物理与视觉同一份数据 |
| 3 | 逻辑矩形 `_pillar_rects` **零改动** ⇒ 刷怪/掉落/AO 剔除/房间布局不受影响 | — | 不牵动 `D-169` / `G-9` |
| 4 | 新用例 42 条（实心区在画布内 / 命中不透明像素 / 只缩小不放大 / 物理体与 solids 一致） | `tests/groups/g06_anim_terrain.gd::_test_pillar_collision_matches_decor()` | g06 **357 / 0** |

**权威全量**：`-Tag lead47` ⇒ **检查 2096 / 失败 0 / RESULT: PASS / EXIT=0 / ✅ GREEN**（`lead46` 2054）。

## §48 · 2026-10-18 · 哥布林套装（10 件，只最低两档品质）+ 族属伤害管线（`D-190`）

| # | 内容 | 落点 | 数字 |
| --- | --- | --- | --- |
| 1 | 新套装 `set_goblin`：头 / 胸 / 左右臂 / 左右护手 / 左右腿 / 左右鞋 = **10 件** | `scripts/data/armor_set.gd::builtin()` | 第 6 套套装 |
| 2 | 这套**只出最低两档品质**（普通 / 精良） | `armor_set.gd` 新增 `max_rarity`（本套 = 2）+ `equipment_data.make_armor()` 夹取 | 掉落/商店/铁匠/测试四条路统一受限 |
| 3 | 2 件套：**受哥布林伤害 -5%**；5 件套：**对哥布林伤害 +10%**（并保留 -5%） | `tiers = {2:..., 5:...}`（5 件档重述 2 件档） | 受击 20 → 19；狙击 26 → 29 |
| 4 | 敌人族属 `goblin`；承伤走 `hurtbox.family_damage_resist`，输出走 `bullet.damage_multiplier_fn` | `enemy_base` / `hurtbox` / `hitbox` / `bullet` / `bullet_spawner` / `weapon_holder` / `player` | 第 1 关全部敌人含 Boss |
| 5 | 敌人攻击方全部声明 `&"goblin"`（近战 / 远程 / 法师光束 / Boss 刀 / DOT / 毒阵）；陷阱与爆炸刻意不声明 | 见 `D-190` §2 | 保守口径：漏接只会少减伤 |

**权威全量**：`-Tag lead49` ⇒ **检查 2125 / 失败 0 / RESULT: PASS / EXIT=0 / ✅ GREEN**。

**教训**：哥布林套的用例必须排在死亡结算用例**之后**（否则「被记进存档」读成 `0 -> 2`）；
小数倍率在低伤害武器上看不出来（手枪 2 → 2），端到端断言要挑狙击枪。

## §49 · 2026-10-18 · 普通（散件）装备下线：正常流程 + 商人商店只出**套装件**（`D-191`）

| # | 内容 | 落点 | 结果 |
| --- | --- | --- | --- |
| 1 | `PIECE_DROP_CHANCE` 0.35 → **1.0**（一处钳死，掉落/宝藏/奖励箱/商店同时生效） | `scripts/data/armor_set.gd` | 装备件 = 套装件 |
| 2 | 注释与兜底说明同步（散件只剩开发者房间 + 测试脚本会造） | `armor_set.gd` / `shop_library.gd` / `game.gd` | 产品路径无散件 |
| 3 | 测试改写：断 `PIECE_DROP_CHANCE == 1.0`、400 次全命中、商店装备格全带 `set_id` | `tests/groups/g10_wiring_loot.gd` ⑤/⑤b | g10 561 项 |

**掉落分布**：套层面均匀三选一（吟游诗人 / 忍者 / 哥布林），单件概率 1/15、1/15、1/30。
**权威全量**：`-Tag lead50` ⇒ **检查 2127 / 失败 0 / RESULT: PASS / EXIT=0 / ✅ GREEN**。

## §50 · 2026-10-18 · 装备栏右侧「附近掉落」栏（`D-192`，用户 m11009）

| # | 内容 | 落点 | 结果 |
| --- | --- | --- | --- |
| 1 | 数据：玩家 240px 内、按距离排、最多 5 条（装备/消耗品 + 武器混排） | `scripts/level/game.gd::nearby_drops()` | 界面层拿不到 `entities`，数据必须由 game 出 |
| 2 | 动作：点一行 ⇒ 直接捡（武器走 `pick_up()`、其余走 `pick_up_item()`） | `game.gd::nearby_drop_pick()` | 不另起拾取规则、不重判距离 |
| 3 | 显示：装备栏右侧一栏（x=172，宽 176，行高 26，与背包 5 行同高），图标走统一取图口 | `scripts/ui/inventory_screen.gd::_build_nearby_drops()` | 空栏只一行灰字，不画 5 个空按钮 |
| 4 | 测试：`g07::_test_nearby_drops_panel()` 7 条（含 240px 负向） | `tests/groups/g07_items_inventory.gd` | `g07` 82/0 |

**权威全量**：`-Tag lead52` ⇒ **检查 2145 / 失败 0 / RESULT: PASS / EXIT=0 / ✅ GREEN**。

## §51 · 2026-10-18 · 爆桶 = 关卡第一个「爆炸源」（`D-193`）

| # | 内容 | 落点 | 结果 |
| --- | --- | --- | --- |
| 1 | 爆桶本体：1 点血 + 受击框层 96（敌方\|玩家）⇒ 谁都打得中，打中即炸 | `scripts/level/explosive_barrel.gd` | 受击框先摘掉再结算，不自我连锁 |
| 2 | 爆炸结算复用 `Explosion.apply()`（类型 = `EXPLOSION`）；表现 `ExplosionBurst` 0.28s | `scripts/level/explosive_barrel.gd` / `scripts/level/explosion_burst.gd` | 结算与表现分离 |
| 3 | 每间 **COMBAT** 房放 0~2 个，避掩体/出生点/门洞；独立 rng 流不扰动既有序列 | `scripts/level/game.gd::_spawn_barrels()` | 休息层、Boss 房 0 个 |
| 4 | 不进 `enemies_alive`、不接 `_on_enemy_died()` ⇒ 不影响清空开门 | 同上 | 有断言 |

**权威全量**：`-Tag lead53` ⇒ **检查 2159 / 失败 0 / RESULT: PASS / EXIT=0 / ✅ GREEN**（lead52 2145 → 2159）。
**待拍板**：半径 56 / 伤害 10 / 击退 1.2（`D-193`）。

## §52 · 2026-10-18 · 大厅「收藏室」做成真界面（`D-194`）+ g03 补 16 条 + **权威全量 2175/0**

| # | 内容 | 落点 | 结果 |
| --- | --- | --- | --- |
| 1 | 收藏室屏：`class_name CollectionScreen extends MenuScreen` + 场景；路由 `App.SCREEN_COLLECTION = "res://scenes/collection_screen.tscn"`（`app.gd:29`）/ `App.goto_collection()`（`app.gd:108`）/ 大厅按钮（`lobby.gd:267`） | `scripts/ui/collection_screen.gd` / `scenes/collection_screen.tscn` | 点进去不再是「还没做」 |
| 2 | 只读图鉴：武器 **13** 把（`WeaponLibrary.all_ids()`，图标 `WeaponPickup.icon_for`）+ 套装 **5 主题 × 9 部位**（`EquipmentData.armor_icon_for`） | 同上 | 取图函数与 HUD 主圆 / 背包格**同源**（`D-187` 教训） |
| 3 | 测试 `_test_collection_screen()` + 「四屏可构建」清单加 `SCREEN_COLLECTION` | `tests/groups/g03_room_save_menu.gd` | `g03` 157 → **173**（+16） |
| 4 | ⛔ 不做（记 `NIGHT_QUESTIONS` **Q12**）：已获得的收集进度（`SaveData` 无账本）、收藏室皮肤、抽奖奖池 | — | 属新系统，需拍板 |

**权威全量**：`-Tag lead54` ⇒ `.team/tools/_lead54_full.log`（227 111 B，**220.3s**）：**检查 2175 / 失败 0 / `RESULT: PASS` / `SCRIPT ERROR 0` / `Parse Error 0` / `EXIT=0`（日志本体）/ 判定 ✅ GREEN**；台账 `2026-10-18 23:24:12 | lead54 | 2175/0 | … | EXIT=0`。基线演进：2159（`lead53`）→ **2175**。

**本轮真红与踩坑（2026-10-18 22:05→22:08）**
- 单组 `g03` = **173 / 1 FAIL**，红行 `.team/tools/_g03d.log:214`「收尾：开关回默认（`intro_enabled` = true、`intro_force_in_tests` = false）且幕已关闭」。
- **根因**：收藏室用例里把 `App.test_mode = false` 之后**没还原**（整个套件本身就跑在 `test_mode = true` 下）⇒ 后续 `_start_run()` 弹出登场幕 ⇒ 收尾断言红。修法 = `var prev_test_mode := App.test_mode` 存 / 还原（`g03:1022-1028`，22:07 落盘）。
- ✅ **没有删断言换绿**：单组断言数 173 → 173 不变。修后 `_g03e.log` = **173 / 0 / RESULT: PASS**（22:08）。
- ⚠ **更正一条会话开头的转述**：当时记作「尾王存档读回默认 / `ERROR: Failed loading resource: user://_test_save.tres.`」；实测该 ERROR 行在**绿的** `_lead53_full.log` 与 `_g03e.log` 里同样存在（存档缺失用例的**预期噪声**），**不是**失败原因；22:05 的真红只有上面那一条。

## §53 · 2026-10-18 · 大厅 / 第一大关「剩余可做项」审计 —— **未决项全是需要拍板的**（组长逐项 grep + 读码）

> 用户 2026-10-18 23:3x 指定做「大厅剩余项」。审计结论：**大厅与第一大关在"不需要拍板"的口径下已无欠账**，
> 剩下的每一项都卡在设计输入 / 用户裁决（已全部记进 `NIGHT_QUESTIONS` Q7~Q14）。⛔ 不硬做，避免又造一版假界面。

| 区域 | 逐项现状（出处） | 结论 |
| --- | --- | --- |
| 大厅账号栏 | 账号等级 + 经验条 + `exp/need` + 高级货币（`lobby.gd:54-72`） | ✅ 齐 |
| 大厅角色卡 | 立绘（`card_portrait_rect` 与 `task-57` 判据）、名字 / 角色 Lv. / 描述 / 特质（`trait_lines()` 数据推导）/ 未解锁·已选择标记（`lobby.gd:84-170`） | ✅ 齐 |
| 大厅动作 | 进入关卡 / 收藏室（`D-194` 真界面）/ 抽奖（**占位 toast**）/ 设置 / 返回主菜单（`lobby.gd:259-272`） | ⬜ 只有「抽奖」占位 ⇒ **Q13** |
| 皮肤入口 | `Design/02 02-009` 的「大厅皮肤 / 收藏室皮肤」：**代码里没有任何入口** | ⬜ 需要美术+用户 ⇒ **Q13** |
| 角色解锁 | `SaveData.is_character_unlocked()` 数据驱动可用，但默认两角色都解锁、无"未解锁内容"可展示；价格/条件未定 | ⬜ **Q13** |
| 角色局外等级 | 只有 `character_levels` 字段与显示；**没有任何投放经验的地方**，02-015 的升级曲线也缺数值 | ⬜ 设计输入（`Design/02 02-008/02-015`） |
| 结算屏 | 到达房间 / 击杀 / 经验 / **高级货币 +N** / 账号等级（升几级）（`settlement.gd:26-63`） | ✅ 齐（`premium_currency` 有显示，无"赚了看不到"的坑） |
| 主菜单 | 三按钮 + 存档摘要（账号等级 / 最高房间 / 总局数）（`main_menu.gd:35-56`） | ✅ 齐 |
| 第一大关波次 | `level1.gd:77 wave_counts = [1,2,3,3,3,3,3,0,0]`；一局路径 `0→1→(2\|3\|4)→5→6→7(休息)→8(Boss)` ⇒ **5 个战斗关 1/2/3/3/3 = 12 波**，与注释、与 `D-185` 一致 | ✅ 自洽 |
| 第一大关房图 | `game.gd:2105 _room_map_columns()`：第 0 列当前房、第 1/2 列各"所有可能后继"（`seen` 去重）⇒ 房 1 实得 `[[1],[2,3,4],[5]]`；Boss 房只画一格 | ✅ 与 `D-185` 用户口径一致 |
| 宝箱 / 掉落 | 奖励箱 0 金币 0 材料（`game.gd:944`）、不重复给已持有武器（`D-186`）、地上掉落只出套装件（`D-191`）+ `nearby_drops()` 拾取栏（`D-192`） | ✅ 齐 |
| 缺口清单余项 | `grep` 复核 `Design/19` 的 ①弱点 ②浮动伤害 ③弓蓄力 ④狙击站桩 已做；剩 ⑤激光连续光束 ⑥法杖法力 ⑦陷阱源 ⑧每关调色板 ⑨角色被动 ⑩更多房间类型 ⑪正式文案 | ⬜ **全部卡设计/裁决**（Q7~Q11；⑦的"爆桶"已按 `D-193` 做掉最小切口） |

**⇒ 下一个不需要拍板的大块 = 第二大关骨架**，但它被一个**流程问题**挡住（`Design/03` 写「一局 5 大关」，而当前实现是打完第 1 关 Boss 就结算）⇒ 已记 **Q14**：
- (a) 打完第 1 关 Boss **直接续到第 2 关**（同一局，符合「一局 5 大关」；要改结算时机 / 存档 / HUD / 经济 stage 递增）
- (b) 先结算回大厅，**下一局从第 2 关开始**（改动小，但"一局 5 大关"就不成立）
- (c) 暂不做入口，**只落 `level2.gd` 数据 + 测试**（会有"没人用的数据"，⛔ 默认不这么干）

**⇒ 本区不改代码**：`-Tag lead54` 的 2175/0 GREEN 仍是当前基线（本轮只写 `.team/**`）。

## §54 · 2026-10-19 · 第二大关骨架（`D-195`）：**打完 Boss 直接续到第 2 关**（同一局）+ 权威全量 **2194/0**

**用户 2026-10-18 对 `Q14` 的答复（原话）**：「打完 Boss 直接续到第 2 关」⇒ 选 (a)。

| # | 内容 | 落点 | 关键数字 |
| --- | --- | --- | --- |
| 1 | **关卡注册表**：`大关序号 → LevelDef`，`game.gd` 只调 `for_stage()`，⛔ 不写 `if stage == 2` | 新建 `scripts/data/levels.gd`（`class_name Levels`） | `MAX_STAGE = 2`、`for_stage()` 越界夹取、`has_stage()` |
| 2 | **第 2 关数据**：与第 1 关**同构**的 9 房 / 房 1 三选一 / 休息层 7 / Boss 8 | 新建 `scripts/data/level2.gd`（`class_name Level2`） | 波数 **2/3/3/3/4 = 15 波**（第 1 关 12 波）、`arena_size` 仍 864×544、掩体规则不变 |
| 3 | **续关流程**：Boss 死 ⇒ 1.2 s 后若 `current_stage() < Levels.MAX_STAGE` ⇒ `_advance_stage()`，否则才 `_finish_run(true)` | `game.gd::_on_boss_died()` / 新增 `_advance_stage()` | `run_stage += 1` · `current_level` 换 · `room_index = 0` · 重配相机 · `_build_room()` · toast「第 N 关」 |
| 4 | **新一局复位**：局号 / 关卡数据 / 敌人名单**三件在 `_reset_arena()` 之前**一起回第 1 关 | `game.gd::_start_run()` 顶部 | 原 `run_stage = 1` 那一行独立在 `_reset_arena()` **之后** ⇒ 上一局打到第 2 关会让新局带着第 2 关的场地/名单 |
| 5 | **结算跨关累计**：`rooms` = `rooms_reached()`（第 1 关 9 房 + 第 2 关 8 房 = 17）、`last_run["stage"]` | `game.gd::_finish_run()` / `rooms_reached()` | 结算屏新增一行「**到达大关 N / 2**」（`settlement.gd`） |
| 6 | **测试**：`g11` 新增 `_test_stage_advance()`（数据 + 真打死两只 Boss 的行为链）；旧"Boss 死 ⇒ 结算"用例钉 `run_stage = Levels.MAX_STAGE` | `tests/groups/g11_level_data.gd` / `g13_boss.gd` | `g11` 118 项里含 19 条新断言；`g13` 210/0 |

**权威全量**：`-Tag lead56` ⇒ `.team/tools/_lead56_full.log`（228 822 B，**223.4s**）：**检查 2194 / 失败 0 / `RESULT: PASS` / `SCRIPT ERROR 0` / `Parse Error 0` / `EXIT=0` / 判定 ✅ GREEN**；强标记 0。
基线演进：**2175（`lead54`）→ 2194（`lead56`）**。⚠ `-Tag lead55` 那次 = **2194 / 1 FAIL**（`g12` 假红，见下），已修后重跑。

**⚠ 本轮唯一一次假红（跨组状态泄漏，教训值得记）**
- `lead55` 的红行：`g12_bgm` 的「§8.5⑦ BGM 是纯表现：切歌不动玩家位置」，5 帧里位置漂 **0.018px**；**单跑 `g12` = 94/0 全绿** ⇒ 只有全量才红。
- 根因：`g11` 新增用例结束时玩家还站在**第 2 关 Boss 房**、带着上一帧的滑动速度 ⇒ 下一个组（`g12`）采样时读到这点漂移。
- 修法：**新用例收尾必须 `_start_run()`**（与 `g13` 的收尾同款）——把玩法复位成"第 1 关第 0 房、玩家静止"，⛔ 不是去放宽 `g12` 的断言。
- 另：`g13::_build_boss_room()` 现在开头 `_run_id += 1` + 钉第 1 关 —— 既让每条用例从确定状态出发，也作废上一条用例挂着的 1.2 s 链（否则那次"续关"会在本用例中途重建房间）。

**⛔ 本轮刻意不做（别脑补数值）**
- **敌人血量/伤害的关卡倍率**：`Design/19` 只写"同族强化"四个字，没给倍率 ⇒ 第 2 关的"强化"本轮 = **波数上调**（2/3/3/3/4），名单仍是哥布林 4 型 + 哥布林王。
- **石墙色值**：`Palette.STAGE_TERRAIN` 第 2 行已有、但 `Design/22 §6` 明写色值未定 ⇒ 该行与第 1 关逐位相同（美术给值后只改 `palette.gd` 一行）。
- 第 3 关：连推荐口径都没有 ⇒ `MAX_STAGE = 2`（打完第 2 关才结算）。

## §55 · 2026-10-19 · 局内等级 + 升级三选一（D-196）

| # | 事实 |
| --- | --- |
| 1 | 新文件 `scripts/data/run_upgrades.gd`（`class_name RunUpgrades`）：经验/等级/三大类候选池/刷新费用/金币兜底/累计加成。纯规则，不碰节点 |
| 2 | 新文件 `scripts/ui/upgrade_screen.gd`（`class_name UpgradeScreen extends MenuScreen`）：三条候选 + 刷新 + 兜底；`1/2/3` 直选、`R` 刷新、`G` 兜底；Esc 不关闭 |
| 3 | `game.gd` 接线：`run_upgrades` / `upgrade_layer`（layer 22, `PROCESS_MODE_ALWAYS`）/ `_gain_run_exp()` / `_open_upgrade()` / `choose_upgrade()` / `refresh_upgrade_offers()` / `take_upgrade_fallback()` / `_apply_run_upgrade()`；测试接缝 `upgrade_force_in_tests`（默认不弹，与登场幕同款） |
| 4 | 落值：玩家 `run_speed_percent` / `run_crit_add` / `run_resist_percent` / `run_iframes_add` + `reset_run_bonuses()`（**在 `health.reset()` 之前**调用）；武器 `run_damage_mult` / `fire_rate_mult` / `reload_speed_mult`（只在命中/冷却/换弹三处乘，⛔ 不改共享 `WeaponData`） |
| 5 | 空手（锻体）保证：`has_weapon = player.current_weapon() != null` ⇒ 池子固定「1 角色 + 2 数值」；`E57` 的锻体态本身**未做** |
| 6 | 默认数值（待 Q15）：经验 `8 + 4×(等级−1)`、普通怪 1 / Boss 5、刷新 3 次（8/12 起）、兜底 `10 + 5×(等级−1)`、九条强化数值见 `run_upgrades.gd` 顶部 |
| 7 | 测试：`g15_run_upgrades` 34 项；权威全量 **lead58 = 2271 / 0 / PASS / EXIT=0**（`lead56` 2194 → 2271） |

**⚠ Boss 链的坑（已处理）**：Boss 死 ⇒ 1.2 s 协程跑续关/结算；那里**不能暂停整棵树**，
所以 Boss 经验只记账，界面在 `_advance_stage()` 末尾由 `_maybe_open_upgrade()` 补弹。

**⚠ 复位顺序的坑（已处理）**：`player.reset_run_bonuses()` 必须早于 `player.health.reset()`；
血量上限用"减掉本局加成"回基础值（`Health.reset()` 只补当前血）。

## §56 · 2026-10-19 · 小游戏房（老虎机）+ 事件房（恶魔祭坛）（D-197）

| # | 事实 |
| --- | --- |
| 1 | 房型：`RoomType.Kind.MINIGAME` / `EVENT` + `is_safe()`（休息/小游戏/事件 = 友好房，进房即开门、不刷怪） |
| 2 | 第 1/2 关房图 **9 → 11 房**：`0,1,(2|3|4),5,6,7(小游戏),8(事件),9(休息),10(Boss)`；`boss_room_index = 10`、`BOSS_ROOM_INDEX = 10`；波数 `[1,2,3,3,3,3,3,0,0,0,0]`（第 2 关 `[2,3,3,3,3,3,4,0,…]`）；一局仍 **5 个战斗关 = 12 波** |
| 3 | 老虎机（`Design/03 E62` 规格数值）：最多 3 把；押 10% / 50% / 100%；成功 75% / 30% / 10%；成功翻倍；金币不足 / 第 4 把拒绝且不扣钱；`SLOT_*` 常量在 `game.gd` |
| 4 | 恶魔祭坛（`03-005`）：牺牲 2 点生命上限（`ALTAR_HP_COST`，保底 1）⇒ 一次三选一；每间祭坛一次；`player.sacrifice_max_hp()` 记成负增量 ⇒ 开新局自动加回 |
| 5 | 视觉：两件交互物**没有美术图** ⇒ 纯色方块占位（`PlaceholderVisual`），复用的只是交互骨架；BGM = `rest` |
| 6 | 交互：F（`interact`）仍是唯一消费点；`_use_interactable()` 新增两分支，⛔ 没有新增输入动作 |
| 7 | 结算：`rooms` 跨大关累计 ⇒ 第 2 关 Boss = **21**（原 17）；第 1 关各房号后移 2（休息 9 / Boss 10） |
| 8 | 测试：`g16_minigame_event` 29 项；受影响组 `g11` 132/0、`g14` 125/0、`g09` 191/0、`g13` 210/0、`g15` 34/0；权威全量 **lead58 = 2271 / 0 / PASS / EXIT=0**（219.0s，强标记 0） |

**⚠ 连带修正**：难度加成 meta `health_bonus = room_index / 3` ⇒ Boss 房从 2 变 3；
该 meta **不参与 Boss 实际血量**（Boss 由 `BOSS_HEALTH_MULT` ×12 决定），普通怪才把 bonus 加上限。

**⛔ 刻意不做**：老虎机/祭坛的正式美术；"每大关一台老虎机"的生成器（现在房图里固定 1 间 —— 等同每关一次）；
恶魔祭坛的递减代价 / 全局次数上限（`Q16`）。

## §57 · 2026-10-19 · 老虎机 / 恶魔祭坛正式美术（D-198）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 两张 48×48 贴图已交付：`spr_slot_machine.png` / `spr_altar.png`；生成器 `.team/tools/_gen_slot_altar.py`（Pillow，确定性可重跑） | `assets/sprites/` |
| 2 | 接线只动一处：`_spawn_quiet_interactable(..., tex)` 在 `add_child()` 前赋 `display_texture`；`tex == null` 才回退 `PlaceholderVisual` | `scripts/level/game.gd` 的 `SLOT_TEX` / `ALTAR_TEX` / `_build_quiet_room` |
| 3 | 美术守门：`verify_assets.py` ⇒ 半透明 0 / 越界色 0 / 描边 ✅ / 透明通道 ✅；48×48 与商人/铁匠/奖励箱同档 | `.team/tools/art_assets_audit.md` |
| 4 | 测试：`g16` 29 → **30** 项（占位断言改成真贴图断言） | `tests/groups/g16_minigame_event.gd` |
| 5 | 权威全量：**lead60 = 2272 / 0 / RESULT: PASS / EXIT=0**（220.6s，强标记 0）；上一基线 lead58 = 2271 | `.team/tools/_lead60_full.log` |
| 6 | `美术规范.md` / `美术素材*.md` 未改（美术会话权威文件）；滚筒动画帧 / 献祭特效未做 | `D-198` 的「刻意不做」 |

**⚠ 基线更正**：`lead59` 是同树中途跑（随后只换了老虎机一个自造像素色 `#181B26 → TERRAIN_DARK`），
数字与 `lead60` 相同（2272/0）；引用一律用 **lead60**。

## §58 · 2026-10-19 · 第一大关「悬而未决」清单（回看用；⛔ 不改代码）

> 口径：**只列"还没定 / 还没做"的**；已落地的事实见 §34~§57。分三类：`等拍板`（有临时值）/ `等规格`（没规格不敢做）/ `等回写`（实现已偏、规范没改）。

### A. 等拍板的数值（都已有临时值，改一处即可）

| # | 项 | 现状（临时值） | 出处 |
| --- | --- | --- | --- |
| 1 | 爆桶 半径 / 伤害 / 击退 | 56px / 10 / 1.2 | `D-193` · `Q1` |
| 2 | 弓蓄力满蓄伤害曲线 | 二次：0→3 / 0.5→4 / 1→8 | `Q2` |
| 3 | 弱点系统只给狙击（×3，与暴击叠乘上限 ×6） | 只有狙击有 | `Q3` |
| 4 | 毒阵总伤害 1 点（2 跳 × 0.5） | 1 点 | `Q4` |
| 5 | 祭祀毒阵冷却 / 同场个数 | 4s / 1 个 | `Q5` |
| 6 | 局内升级九条数值 + 经验/刷新/兜底曲线 | 见 `D-196` 顶部常量 | `Q15` |
| 7 | 恶魔祭坛代价（2 上限）与次数（每间 1 次） | 2 点 / 每间 1 次 | `Q16` |

### B. 等设计规格（没规格 / 没内容，程序侧不敢自造）

| # | 项 | 现状 | 缺什么 | 出处 |
| --- | --- | --- | --- | --- |
| 1 | **精英档位** | 工程里**没有"精英"这一档敌人**（法师/祭祀代码里只留了过滤位：`enemy_shaman.gd:338` 明写"本轮永远 false"） | 精英是什么（血/伤/行为/外形）、放哪个节点；掉落表 `D-53` / `D-56` / `D-57` 已经定好了，等的是"敌人本体" | `Design/04-001` D2「每 5 房一只」 |
| 2 | **每大关 3 个 Boss（系列）** | 只有**哥布林王 1 只**，且**技能待设计**（现在只有冲撞） | 另 2 只 Boss 的规格 + 哥布林王的多阶段/召唤/弹幕/弱点 | `Design/03` E63（`:449`）、`Design/14 §4` |
| 3 | **节点类型配比与保底** | 房图是**固定 11 节点**（战斗 7 条 + 小游戏 1 + 事件 1 + 休息 1 + Boss 1），**没有"按权重抽中间列"**；奖励箱/铁匠被 `D-158` 合并进休息层 ⇒ **没有独立奖励节点/锻造节点** | 要不要把"权重抽列 + ≥1 奖励 + ≥1 锻造"做成真的随机房图；还是把 `D-158` 的合并**回写规范**结案 | `Design/03` E82（`:209`）、`D-158` |
| 4 | 单间目标时长 | 未定 | 数值（Design/03 无） | `Design/19` #15 |
| 5 | 关底氛围（`#17`） | 纯色清屏 + 地面贴图 | 背景/氛围方案 | `Design/19` #17 |
| 6 | 剧情文案（登场幕等） | 仍是"（占位）…… TODO（文案）" | 正式文案 | `Q7`、`Design/25` |
| 7 | 角色被动 | 两角色只有属性差 | 每人被动效果 | `Q8`、`Design/02:12` |
| 8 | 法杖法力 / 玩家激光连续光束 | 法杖用弹药式；激光是"快速单发" | 蓝条归属 + 光束长度/宽度/逐跳数值 | `Q10`、`Q11`、`Design/16:163` |
| 9 | 祭祀 / 法师的多帧动画 | 单帧 + 缺帧回退（`cast` 回退 `attack`） | `idle/walk/attack/cast` × 8 方向多帧 | `Design/14 §3` |

### C. 等回写（实现已偏离规范，规范未改）

| # | 项 | 规范说 | 实现 |
| --- | --- | --- | --- |
| 1 | 房间数 | `Design/19` #9「第 1 关 5 间，第 5 间 Boss」 | 11 个节点；**一局途经 9 个**（0,1,(2·3·4),5,6,小游戏,事件,休息,Boss）；`D-185`（5 个战斗关）+ `D-197`（+小游戏/事件）已覆盖旧口径 |
| 2 | 休息层位置 | `Design/19` #10「待设计定案」（`Design/17` 建议第 3 间） | 一局第 8 个节点（房号 9，Boss 前） |
| 3 | 首 Boss 位置 | `Design/04-001` D1「第 5 个房间」 | 一局**第 9 个节点**；"第 5"现在指**第 5 个战斗关之后** |
| 4 | 第 2 关主题色 / 敌人数值倍率 | `Design/22 §6` 色值未定；`Design/19` 只写"同族强化" | 石墙色 = 与第 1 关逐位相同；强化 = 只上调波数 |

### D. 同族但会影响第一大关的（非关内内容）

- 全局只有 **2 大关**（`Levels.MAX_STAGE = 2`），`Design/03:355` 的「一局 5 大关」还差 3 关主题/敌人/Boss。
- 锻体态（`D-196` 留白）、远程暴击、装备强化池 —— 局内升级的"第三类/第四类"缺口。

**结论**：第一大关**玩法闭环已完整**（战斗→分支→休息→小游戏/事件→Boss→续关）；
剩下的全是 **①②③ 三类输入**，没有"程序能自己拍板"的活。

**⚠ 2026-10-19 19:47 修订（`D-199`）**：上表第 1 行的两张贴图**已改为 PixelLab 生成**
（`create-image-pixen`，`seed 19801`，96×96 → 后处理 48×48 / 本体高 44；脚本 `D:\Project\_art_preview\t198_gen.py`）。
手绘版作废；`assets/sprites/spr_slot_machine.png` md5 `41bdd4e1f2a5`、`spr_altar.png` md5 `4836a76b24f0`，
两张用色 23 / 16、越界 0、描边 ✅。代码与测试**零改动**（只换 PNG 字节）；
权威全量 **lead61 = 2272 / 0 / PASS / EXIT=0**。

## §59 · 2026-10-19 · 恶魔交易修正（D-200）：66.6% 上限 ⇒ 已选次数的额外三选一

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 代价 = **牺牲 66.6% 生命上限**（`DEMON_HP_SACRIFICE 0.666`），**不是 2 点**（`D-197` 的临时值是漏读规格） | `game.gd` 常量区 / `Design/03 03-005`（`:1030` / `:1041`） |
| 2 | 回报 = **本局已选次数的额外三选一**（E59「额外选择」，已获属性不扣）⇒ `pending_levels += total_chosen()` | `open_altar()` / `RunUpgrades.total_chosen()` |
| 3 | 刷新 **1 次免费**、独立计数；⛔ 金币兜底被拒；一局一次 | `_demon_mode` / `_demon_refresh_used` / `take_upgrade_fallback()` |
| 4 | 下限保底：**至少留 1 点上限**（`E59` 待定②的推荐默认） | `DEMON_HP_FLOOR` / `demon_hp_cost()` |
| 5 | 测试：`g16` 30 → **38** 项；`g15` 34/0；权威全量 **lead62 = 2280 / 0 / PASS / EXIT=0**（221.4s，强标记 0） | `.team/tools/_lead62_full.log` |
| 6 | ⚠ 未落实：E43「只出现在**精英房后**」—— 工程没有精英房（`§58 B-1`）⇒ 暂固定在事件房节点（`Q17`） | `Q17` |

**数值口径待确认**：用户记得是 **80%**，`Design/03` / `Design/13` 写的是 **66.6%**（2/3）。
现按**设计文件**落地；若要 80%，只改 `DEMON_HP_SACRIFICE` 一个常量（并同步 `g16` 的期望式）。

## §60 · 2026-10-19 · 商人 / 铁匠待机动画 + 交互立绘（D-201）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 商人 / 铁匠各有 **2 帧待机**（`npc_<npc>_idle_0/1.png`，48×48、底边 y47）；箱子/老虎机/祭坛仍静态 | `game.gd` 的 `MERCHANT_IDLE` / `BLACKSMITH_IDLE` |
| 2 | 播放逻辑在 **`Interactable` 通用层**：`idle_frames` / `idle_fps`（2.5）；空数组 ⇒ 静态 | `scripts/actors/interactable.gd` |
| 3 | 交互立绘：商店 `NpcPortrait` 140×172 @ (6,96)；锻造 `NpcPortrait` 80×100 @ (8,6) | `shop_screen.gd` / `forge_screen.gd` 的 `PORTRAIT_TEX` |
| 4 | NPC 立绘放 **`assets/portraits/npc/`** 子目录：`g06` 对根目录 PNG 套 **35 色立绘色组**，NPC 走游戏 42 色 | `tests/groups/g06_anim_terrain.gd` 立绘色组断言 |
| 5 | 测试：`g14` 125 → **129**；`g06` 357/0；权威全量 **lead64 = 2284 / 0 / PASS / EXIT=0**（221.5s，强标记 0） | `.team/tools/_lead64_full.log` |
| 6 | 配额 690 → 678（12 代，含 6 代踩坑重试） | `D-201` |

**⚠ 规格口径**：`Design/27 §7`（`:252`）原写「⛔ 不做待机动画」—— 那是 `task-80` 道具批口径；
用户本轮明确要求 ⇒ 以用户指令为准（`D-201` 已记录，不改规格文件）。

**✅ 2026-10-19 用户拍板（`D-202`）**：代价 **66.6%** 按设计文件执行（80% 口径作废）；
实现与测试**无需改动**（`DEMON_HP_SACRIFICE = 0.666`），基线仍 `lead64 = 2284 / 0`。`Q16` 只剩保底点数一项。

## §61 · 2026-10-19 · 重读 Design 后的下一步路线图（D-203，见 `.team/BOARD.md` 第 6 轮）

| # | 结论 | 依据 |
| --- | --- | --- |
| 1 | **设计侧已无"完全空白"的大系统**：A/B/C/D/P 组全关，`Design/10` 只剩 `F1~F5`（金币经济，已按 `D-166` 推荐默认执行） | `Design/10` 头部、`待决断问题清单.md` |
| 2 | 剩余欠账集中在**内容与数值**，不是架构：精英档位、敌人动画帧、局外成长数值、第二大关内容、3 Boss/大关、抽奖/皮肤/解锁 | `Design/04` 04-001、`Design/14 §3`、`Design/02` 02-015/02-016、`Design/19`、`Design/03` E63、`Design/02` 02-009 |
| 3 | **不阻塞、可立刻做**的四块：B-1 精英档位 / B-2 攻击·施法动画帧 / B-3 局外成长骨架（代码侧）/ B-4 Steam 离线前置 | 同上 |
| 4 | **卡在你一句话**的五条：`Q18` 精英倍率 / `Q19` 动画方向范围 / `Q20` 局外等级数值 / `Q21` 第二大关（石墙色 + 同族强化倍率 + 第二 Boss）/ `Q13` 抽奖·皮肤·解锁 | `BOARD.md` 第 6 轮 §二 |
| 5 | 现有基线：**lead64 = 2284 / 0 / PASS / EXIT=0**；第 1 大关 11 房（5 战斗 + 小游戏 + 事件 + 休息 + Boss）、第 2 关同构（`MAX_STAGE = 2`） | `_lead64_full.log`、`§56`/`§57` |

**推荐顺序**：B-1 → B-2（第一批动画）→ B-3（骨架）→ 等你回数值后插队 → 收尾 B-4。

## §62 · 2026-10-19 · 精英档位（D-204，B-1）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 精英房 = `room_index % 5 == 0` 且非 Boss/安全房 ⇒ 第 1 关落在**房 5**；每房恰好 1 只 | `game.gd::_is_elite_room()` / `_spawn_wave()` |
| 2 | 数值：HP `round((基础+房间加成) × 2.5)`；伤害每个出口 `int(round(×1.3))`（2 → 3） | `game.gd::_apply_elite()`，常量 `ELITE_HP_MULT` / `ELITE_DAMAGE_MULT` |
| 3 | 掉落走 `ELITE` 档（2 装备 + 1 武器 + 1 血药 + 金币 25~40） | `_on_enemy_died()` 的 `_enemy_is_elite()` |
| 4 | 视觉 = 金染色（`base_tint`，收招复位不洗掉）+ 脚下 `EliteRing`；**体型不缩放**（`D-21/D-22`） | `enemy_base.gd::set_elite()` |
| 5 | 测试 `g08` 64 → 70；权威全量 **lead65 = 2292 / 0 / PASS / EXIT=0**（220.8s） | `.team/tools/_lead65_full.log` |
| 6 | ⛔ 未做：精英专属体型图（48~64）、血条样式、技能、每关精英类型表 | `D-204` 末尾 |

## §63 · 2026-10-19 · 局外成长（角色 1~4 级固定加成，`D-206`）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 游侠 1 血+2 / 2 攻速+5% / 3 移速+2.5% / 4 暴击+5%；武士 1 血+4 / 2 攻速+10% / 3 移速+5% / 4 近战伤害+5%（用户给定） | `scripts/data/meta_progress.gd::TABLE` |
| 2 | 每局开局施一次，累计 1..等级；缺省等级 = 1；等级来源 `SaveData.character_levels` | `game.gd::_apply_meta_progress()` |
| 3 | 近战伤害倍率只作用于近战；**远程暴击**经 `WeaponHolder.extra_crit_chance → BulletSpawner(crit_add)` 打通（不改 `WeaponData`） | `player.gd` / `weapon_holder.gd` / `bullet_spawner.gd` |
| 4 | 换角色先清加成再写新上限（否则多减一次：14 变 12 —— 实测坑） | `player.gd::set_character()` |
| 5 | 测试：`g17_meta_progress` 19 项 | `tests/groups/g17_meta_progress.gd` |
| 6 | 权威全量 **lead66 = 2311 / 0 / PASS / EXIT=0**（220.7s，强标记 0）；上一基线 lead64 = 2284 | `.team/tools/_lead66_full.log` |

**⛔ 未做**：角色经验生产端（升级靠什么涨未定，`Q20`）；5 级被动；技能/加点界面（用户给的是固定值）。

## §64 · 2026-10-19 · 第二大关主题落地：沙漠 / 木乃伊 / 沙漠死神（D-207）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 第 2 关敌人名单 = `mummy_warrior` / `mummy_archer` / `mummy_priest`；Boss = `desert_reaper` | `level2.gd`、`enemy_type_data.gd::TYPES` |
| 2 | `LevelDef` 新增 `enemy_roster` / `boss_type_id`；第 1 关显式写回哥布林 4 型 + 哥布林王（行为零变化） | `level_def.gd`、`level1.gd` |
| 3 | `game.gd::boss_type_id` 从常量变运行时变量，`_start_run()` / `_advance_stage()` 从关卡数据同步 | `game.gd` |
| 4 | `Palette.STAGE_TERRAIN[1]` = 沙漠暖色（`SKIN_DARK/MID/LIGHT`，`blocker` = `SKIN_DARK`）；第 1 关逐位不变 | `palette.gd` |
| 5 | 素材：3 型木乃伊 48×48（8 方向静态 + 8 方向 6 帧攻击/施法）+ 沙漠死神 96×96；目录 `<type>_yellow` | `assets/goblin8dir/` |
| 6 | 测试：`g18_stage2_theme` 21 项；全量基线 `lead68 = 2332 / 0 / PASS / EXIT=0`（221.1s） | `tests/groups/g18_stage2_theme.gd` |

**⚠ 事实更正**：哥布林 `attack/cast` 的 8 方向 6 帧动画**早已交付**（task-23，288×48），
不是缺口；缺的是 idle/walk/hurt/dead 与 `deep` 皮肤动作层（见 `D-207` 末段）。

**✅ 2026-10-19 用户裁定（`D-208`）**：Q13 的「角色解锁价格」**延期到新增角色时再给** ⇒ 本条不算欠账；
大厅待拍板只剩**皮肤图**与**抽奖奖池概率**两项。

## §65 · 2026-10-19 · 角色皮肤（`D-209`）：游侠 = 校园 JK / 武士 = 蕾丝忍者

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 皮肤 = **整棵帧表目录**：`assets/animframes_jk`（JK）/ `assets/animframes_lace`（蕾丝忍者），各 56 张（7 动作 × 8 方向），尺寸与原版一致（320×64 等） | `assets/animframes_*` |
| 2 | `CharacterData` 新增 `anim_dir_root`；游侠 → JK、武士 → 蕾丝忍者；默认值仍指原版目录 | `scripts/data/character_data.gd` |
| 3 | `player.set_anim_dir_root()` 换根并**清纹理缓存**；`set_character()` 末尾调用（换角色 / 换装不再串图） | `scripts/actors/player.gd` |
| 4 | 发色 / 肤色 / 剪影**零改动**：`g19` 对 7×8 张逐像素比对 alpha 与发色像素（两套皮肤各 3 条） | `tests/groups/g19_character_skins.gd` |
| 5 | 立绘同步换装（只调色）；原图存档 `.team/tools/_d209_portrait_base_{ranger,samurai}.png` | `assets/portraits/` |
| 6 | `g06` 动作动画组开头钉回基准图根（并在每处 `set_character()` 后补钉），避免皮肤影响"取表契约"断言 | `tests/groups/g06_anim_terrain.gd` |
| 7 | 测试：`g19` 18 项 0 失败；`g06` 357/0；权威全量 **`lead69` = 2350 / 0 / PASS / EXIT=0**（224.9s） | — |

**⚠ 口径**：这是**配色级皮肤**——没有真蕾丝织纹 / 百褶细节（64px 下不可读），也不是可切换的换装系统（每角色固定一套）。
要"真细节"得走 PixelLab 的 `create-character-state` 重出整套帧（§Q22）。

## §67 · 2026-10-20 · 敌人动作层（D-211）：哥布林 + 木乃伊 8 方向动画

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 五型变体各有 **8 方向静态 + 5 动作层**（idle 4 / walk 6 / hurt 4 / dead 6 / attack 或 cast 6 帧）：`warrior_yellow`、`archer_yellow`、`mummy_warrior_yellow`、`mummy_archer_yellow`、`mummy_priest_yellow` | `assets/goblin8dir/<变体>/<dir>.png` + `/<action>/<dir>.png` |
| 2 | 静态图 = idle 第 0 帧（同造型）；动作条宽 = 帧数×48（192 或 288），引擎按 `hframes = 宽/48` 自动识别 | `scripts/actors/enemy_base.gd` `_update_dir_layer()` |
| 3 | 命名：近战/弓手用 `attack`，祭祀用 `cast`（`EnemyShaman` 覆写 `attack_action_name()`） | `Design/21 §1.5` |
| 4 | 生成管线 `D:\Project\_art_preview\t211_goblin.py`（create/anim/fetch/post/install_all/balance），8 方向一次下单 | — |
| 5 | 测试：`g08` 70/0（含「8 变体各自用自己那份素材」，已放宽到接受 `/<action>/` 子目录）；`g18` 21/0 | `tests/groups/g08_enemy_types.gd:438` |
| 6 | 权威全量：**`lead76` = 2380 / 0 / PASS / EXIT=0**（`-FixedFps 60`，见 `D-212`）；`lead73/74/75` 的 2 条红 = 机器 100% CPU 掉帧（`g06 C①` / `g09 D24 入场时长`），同树 `--fixed-fps 60` 下绿 | `_lead76_full.log` |
| 7 | 余额 483 → **326**；暂停线仍是「<300 不生成」 | PixelLab `/balance` |

## §66 · 2026-10-19 · 抽奖（`D-210`）：500 一次，皮肤 10% 平分

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 概率：50=40% / 100=30% / 500=7.5% / 1000=2.5% / +1=10% / 皮肤=10%（合计 100%） | `scripts/data/gacha.gd` 顶部 |
| 2 | 单抽 500 `premium_currency`；有 `gacha_free_pulls` 时**优先免费、不扣钱**，可叠加 | `gacha.gd::COST`、`app.gd::gacha_pull()` |
| 3 | 皮肤池 = `ranger_jk` / `samurai_lace`（默认外观 `*_base` 不进池）；未拥有里**平分** 10% | `scripts/data/skins.gd` |
| 4 | 抽到皮肤 ⇒ 进 `owned_skins` + **自动装备**（`equipped_skins[角色] = 皮肤`）；全拥有 ⇒ 折现 500 | `app.gd::gacha_apply()` |
| 5 | 皮肤生效链：`CharacterData.anim_dir_root` 回默认 → `game.gd::_apply_character_skin()`（开局 / 换角色）施加已装备皮肤；图根切换清纹理缓存 | `character_data.gd`、`game.gd`、`player.gd::set_anim_dir_root()` |
| 6 | 界面：`scenes/gacha_screen.tscn` + `scripts/ui/gacha_screen.gd`；大厅「抽奖」已接；奖池文案由 `Gacha.odds_lines()` 生成 | `lobby.gd`、`app.gd::goto_gacha()` |
| 7 | 立绘：默认 `portrait_<id>.png` 已复原；皮肤版 `portrait_ranger_jk.png` / `portrait_samurai_lace.png`；大厅与登场幕同源 | `Skins.portrait_path()` |
| 8 | 测试：`g20_gacha` 26 项（含 20000 次分布容差）+ `g19` 19 项；权威全量 **`lead71` = 2380 / 0 / PASS / EXIT=0**（226.2s） | `tests/groups/g20_gacha.gd` |

## §68 · 2026-10-20 · `deep` 皮肤调色派生（D-213）+ 动作层断言 g21（D-211 收尾）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | `*_deep` 不再是"独立老素材"：由 `<基型>_yellow/**` 逐像素调色派生，同相对路径/同尺寸/同剪影、**逐字节不同** | `.team/tools/t212_deep_skins.py`；135 张（warrior 48 / archer 39 / mage 16 / shaman 16 / boss 16） |
| 2 | 只映射皮肤绿 + 琥珀眼（`#A3C840→#78A330`、`#78A330→#29582D`、`#29582D→#17351E`、`#FFE066→#FFD84D`），红布带/皮甲/铁器/描边**一律不动**，**零新色** | `scripts/data/palette.gd:186-189` |
| 3 | 新测试组 `g21_enemy_action_layers` 12 项：4 整套变体 × 5 动作 × 8 方向 = 160 张 + 帧数=宽/48 + deep 派生 + 缺层回退静态 | `tests/groups/g21_enemy_action_layers.gd`，注册在 `tests/auto_test.gd` g20 之后 |
| 4 | 弓手缺口**显式记账**：`archer_yellow` 缺 `dead/`（8 方向）+ `walk/south-east`；断言"实缺 == 已知清单"，多缺就红 | 同文件 `ARCHER_KNOWN_GAPS`；`BOARD` T7-1 |
| 5 | 缺动作层 ⇒ `dir_sheet_for()` **回退旧层静态**（`Design/21 §1.8`），⛔ 不是返回 null、⛔ 不是崩 | `scripts/actors/enemy_base.gd:763-781`（先动作层、后旧层） |
| 6 | 测试：`g21` 12/0、`g09` 192/0；权威全量 **`lead78`（`-FixedFps 60`）= 2393 / 0 / PASS / EXIT=0** | `_lead78_full.log` |

**⛔ 仍未做**：`mage_yellow`/`shaman_yellow` 动作层（余额 326，暂停线 300）；`desert_reaper` 动作层（96 画布）；
木乃伊第二套皮肤（`Design/14 §2.0.2` 目前只要求哥布林两族）。

## §69 · 2026-10-20 · 抽奖货币 faucet（D-214）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 结算发放 `premium = 小兵击杀 + 剩余金币 // 100 + 关卡数 * 10` | `scripts/data/save_data.gd:95` |
| 2 | `record_run(...)` 新增 `minion_kills / gold_left / stage`；`minion_kills < 0` ⇒ 老口径（全部击杀） | 同上 |
| 3 | 新计数 `run_minion_kills`：非召唤、非 Boss；`_start_run()` / `_abandon_run()` 双复位 | `scripts/level/game.gd:265` |
| 4 | Boss 不给 +1（"小兵"字面）；召唤物不进计数（`_on_enemy_died` 提前 `return`） | `scripts/level/game.gd` `_on_enemy_died()` |
| 5 | 测试 `g20_gacha` ⑤ 8 项（含 99/100 边界与老签名兼容） | `tests/groups/g20_gacha.gd` |
| 6 | 权威全量 `lead79`（`-FixedFps 60`）= **2401 / 0 / PASS / EXIT=0** | `_lead79_full.log` |

## §70 · 2026-10-20 · 沙漠死神 Slice 1（D-215）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 第二大关 Boss 换成专属脚本 `DesertReaper`（`extends EnemyMelee`），不再复用哥布林王 | `scripts/actors/enemy_desert_reaper.gd` |
| 2 | 一阶段：枯萎（移速/攻速 −50%，3 s 内 (1−t/T)² 衰减到 0）/ 法阵（阵内 +30% 受伤 + 5% 最大生命/秒）/ 追踪激光（限速 3 rad/s）；优先级 法阵 > 枯萎 > 激光 > 近战 | 同文件常量区 |
| 3 | 50% 血 ⇒ 1.0 s 变身进二阶段（雷光形态），法阵/枯萎下线、激光 CD 减半、`base_tint = PHASE2_TINT` | `_enter_phase_two()` |
| 4 | 15% 血 ⇒ 0.9 s 前摇斩杀，一次性：玩家血量百分比 > 50% 时掉 50% 最大生命，Boss 回 25% | `_check_execute()` / `_finish_execute()` |
| 5 | 加伤走 `DamageKind.apply_reduction(..., bonus_percent)` 尾参（最后一步 ×(1+bonus) 再 round）；唯一写者是 `ReaperCircle`，读者只有 `Hurtbox.apply_damage()` | `scripts/combat/damage_kind.gd`、`scripts/combat/hurtbox.gd` |
| 6 | `LaserBeam` 新增 `track_target`/`track_speed`；法师不填 ⇒ 仍旧锁死方向，行为不变 | `scripts/combat/laser_beam.gd` |
| 7 | 测试 `g22_reaper` 20 项 0 失败；权威全量 **`lead82`（`-FixedFps 60`）= 2421 / 0 / PASS / EXIT=0** | `tests/groups/g22_reaper.gd` |
| 8 | ⛔ Slice 2 未做：雷球（撞墙反弹 + 裂环）、棺材/法老王（背面可破、6 口召唤、法老王死掉 75% 当前血） | — |

## §71 · 2026-10-20 · 恶魔交易三选一空界面软锁修复（D-216）

| # | 事实 | 出处 |
| --- | --- | --- |
| 1 | 三选一界面此前是**空白**的：`_open_upgrade()` 先 `add_child()` 后 `setup()`，`_ready()` 里的 `_build()` 读到空 `offers` | `scripts/level/game.gd:3300-3312` |
| 2 | 恶魔交易里空界面 = **软锁**：金币兜底被禁（`_upgrade_fallback_gold()` → -1）、刷新一场只 1 次（E70）、Esc 被屏蔽 | `scripts/level/game.gd`、`scripts/ui/upgrade_screen.gd` |
| 3 | 修复 = `setup()` 挪到 `add_child()` **之前**（接线契约，不是风格） | `scripts/level/game.gd:3304-3308` |
| 4 | 逻辑层一直是对的：`choose_upgrade()` 读 `run_upgrades.offers`，所以旧测试 41 项里只有"界面非 null"这条 | `scripts/level/game.gd::choose_upgrade()` |
| 5 | 新断言数**真控件**：`_option_button_count()` 数含「【」的按钮；首开 3 个 + 第 3 次重开 3 个 | `tests/groups/g16_minigame_event.gd` ④ |
| 6 | 负向实验：改回 buggy 顺序 ⇒ `按钮数=0` 红 2 条；恢复 ⇒ g16 41/0 | `.team/tools/_d216_negative_check.py` |
| 7 | 权威全量 `lead83`（`-FixedFps 60`）= **2424 / 0 / PASS / EXIT=0** | `_lead83_full.log` |

## §72 · 2026-10-20 · 恶魔房紧跟精英房 + 波次起点修复（D-217）

| # | 事实 | 落点 |
| --- | --- | --- |
| 1 | 布局：房 5 = 精英，房 6 = **恶魔（事件）**，房 7 = 战斗，房 8 = 小游戏，房 9 = 休息，房 10 = Boss（第 1 / 第 2 关同构） | `scripts/data/level1.gd` / `level2.gd` |
| 2 | `room_types = [0,0,0,0,0,0,4,0,3,1,2]`、`wave_counts = [1,2,3,3,3,3,3,0,0,0,0]` | 同上 |
| 3 | 战斗房集合 **不连续** = `[0,1,2,3,4,5,7]`（`combat_room_indices()`） | `scripts/data/level_def.gd` |
| 4 | `_build_room_waves()` 起点只累加战斗房（旧写法把恶魔房白算 1 波 ⇒ 房 7 只 6 槽） | `scripts/level/game.gd` |
| 5 | 每房槽位 `[2,4,9,9,9,9,9]` = 51 槽 / 18 波；逐型 28/13/5/5 | `g14` / `g09` 断言 |
| 6 | 测试：`g11` 132/0、`g14` 129/0、`g09` 192/0、`g16` 42/0；权威全量 **`lead84b`（`-FixedFps 60`）= 2425 / 0 / PASS / EXIT=0** | `_lead84b_full.log` |

## §73 · 2026-10-20 · 工作区整理（过期文件归档到 `D:\Project\_archive\2026-10-20`）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | `.team/tools/` 从 **1538 文件 / 53 MB** 降到 **21 文件**：日志 1051、一次性脚本 332、备份快照 17+5、未引用预览图 94 全部搬到归档 | `D:\Project\_archive\2026-10-20\MOVE_LOG.json`（1558 条，含原/新路径与字节数） |
| 2 | 归档根有 `INDEX.md`（分类表 / 怎么查旧日志 / 保留了什么有用信息 / 怎么批量还原），上一级 `D:\Project\_archive\README.md` 是总入口 | 同上 |
| 3 | ⛔ **故意没搬**：`AI-post/`（`player.gd` / `weapon_library.gd` 有 `res://AI-post/*_held.png` 回退路径）、`AI-raw/`、`screenshots/`（测试写图路径）、根 `tools/` 的 `palette_io.py` `verify_assets.py` `verify_dirs.py` `postprocess_pixelart.py` | `scripts/actors/player.gd:54-68` |
| 4 | `.team/tools/` 保留：8 个 `*.ps1`（含 `freeze-run.ps1` / `dashboard.ps1` / `preflight-guard.ps1`）、探针 `*.gd`、`_pixellab_openapi.json`、`art_assets_audit.md`、`_tent_before_after2.png`（文档点名）、`_lead84b_full.log`（基线证据）、`_preflight.log`、`_freeze-summary.txt`（基线台账，继续追加） | `.team/tools/` |
| 5 | 副作用（好）：`freeze-run.ps1` 的「备份漂移」行现在扫不到任何 `*backup*` ⇒ 该行归零，不再有 22 条历史噪声 | 冻结结论块 |
| 6 | 整理后复跑权威全量 **`lead85`（`-FixedFps 60`）= 2425 / 0 / PASS / EXIT=0**：搬家没碰坏任何代码 / 素材 / 测试 | `_lead85_full.log` |
| 7 | 旧 `.team/*.archive.md`（BOARD/STATE/DECISIONS/INBOX）已进归档：**历史留痕，不再当事实源**；事实只认本文件与 `DECISIONS.md` / `INTERFACE.md` | `.team/STATE.md` 本节 |
| 8 | 第二轮整理（同日）：`screenshots/` 454 → **27** 张（426 张 / 5.5 MB 搬进 `_archive/2026-10-20/screenshots/`，台账 `MOVE_LOG_2.json`）；判据 = 文档点名的 21 张 + mtime ≥ 10-16，⛔ 不是挑好看 | — |
| 9 | `AI-raw/` **留原地**但加 `.gdignore` + 删 1419 个 `.import`：它是 `AI-素材清单.md` 逐条引用的证据（`rot_*` 754 张、`w_*` 25 张…），⛔ 不能搬；以前躺在 `res://` 被 Godot 导入纯属浪费 | `AI-raw/INDEX.md`（前缀→是什么→消费到哪） |
| 10 | 整理后复跑 `lead86`（`-FixedFps 60`）= 2425/0/PASS/EXIT=0；再搬 `.archify/`（19 文件 2.5 MB，10-08~10-10 的 archify 图产物）+ `research/night-wish/`（12 文件 1.3 MB，他游戏参考截图，全库无引用）后复跑 `lead87` = 2425/0/PASS/EXIT=0 ⇒ 两轮搬家零破坏 | `_lead86_full.log` / `_lead87_full.log` |

## §74 · 2026-10-20 · 第二大关沙漠主题 + 环境粒子（D-218）

| # | 事实 | 出处 |
| --- | --- | --- |
| 1 | 第 2 关视觉 = 沙漠：`desert_floor` / `desert_wall` / 6 张装饰（方尖碑、废墟、骨堆、仙人掌、陶罐、兽骨），全部 Pillow 确定性生成、不进 42 色板（与森林同规矩） | `assets/sprites/decor/`、`.team/tools/_gen_desert_decor.py` |
| 2 | `ArenaFloor.is_desert()` = `stage == 2`；`set_stage()` 森林 / 沙漠 / 其余三分支 | `scripts/level/arena_floor.gd` |
| 3 | 沙漠装饰按尺寸选池（≥96 / ≥64 / 其余），同矩形永远同图（哈希，不用 RNG，避免掩体每帧换脸） | 同上 `decor_texture_for()` |
| 4 | 沙漠掩体碰撞 = 装饰图实心区（alpha bbox 内缩 4px、底 12% 影子不算）⇒ 跟"看得见的形状"一致 | 同上 `pillar_collision_rect()` |
| 5 | 环境粒子 `AmbientFx`：第 1 关落叶 + 萤火、第 2 关横向飞沙、其余关停；`CPUParticles2D` 无贴图（纯色方块），挂 `World` 下排在 `Floor` 之后 ⇒ 盖地面、被角色压住 | `scripts/level/ambient_fx.gd`、`scripts/level/game.gd::_apply_ambient()` |
| 6 | 测试：`g06` 399 / 0（新增沙漠主题 11 条 + α-bbox 6 条）；权威全量 `lead88`（`-FixedFps 60`）= **2467 / 0 / PASS / EXIT=0** | `tests/groups/g06_anim_terrain.gd`、`_lead88_full.log` |

## §75 · 2026-10-20 · 开发者模式按敌型 + 全量装备网格（D-220）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | F12 开发者房间现在按**敌型**各 1 个木桩（9 型含 2 Boss），不再按变体（原 11 个含同怪双皮肤） | `scripts/level/game.gd::_spawn_dev_goblins()` |
| 2 | 木桩 `dummy = true` 必须在 `add_child()` 之前；Boss 补 `dir_frame_w = 96`；死后 1s 按 `type_id` 原位置重生 | `_spawn_dev_enemy_of_type()` |
| 3 | 老路径漏了 `health.reset()`（木桩 0/6 血）⇒ 已修 | 同上 |
| 4 | 地上摆满全部套装件：`ArmorSet.builtin()` 6 套 × 13 部位 = 78 件，品质 0 | `_spawn_dev_armor_grid()` |
| 5 | 出生点 0.94 / 武器排 0.62 / 手持物 0.52 / 装备网格 0.70~0.83（行距 36px） | `_build_dev_room()` |
| 6 | 测试：g08 71/0（9 型 + 78 件）、g06 401/0、g05 90/0、g10 全绿；权威全量 `lead90`（`-FixedFps 60`）= 2470 / 0 / PASS / EXIT=0 | `_lead90_full.log` |

## §76 · 2026-10-20 · 恶魔房概率出现（D-221）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 恶魔房（EVENT）不再必定出现：`DEMON_ROOM_CHANCE = 0.35`，每局起跑时掷一次 | `scripts/level/game.gd:2665` |
| 2 | 实现是**跳边不跳点**：掷不到就把 `5 —— 6` 改成 `5 —— 7`，房号 / Boss 号 / 波数 / 编成槽位一律不动 | `_skip_event_room()` |
| 3 | 每局的关卡数据是 `Levels.for_stage(stage).clone()`（⛔ 不能直接改原型，否则漏到下一局） | `_layout_for_stage()` |
| 4 | 测试缝 `demon_chance_override`：`<0` 正常掷 / `0.0` 永不 / `1.0` 必定；全量测试固定在 `1.0` | `tests/auto_test.gd` |
| 5 | 测试：`g16` 48/0（含 6 项概率用例）、`g11` 132/0（身份断言改内容断言）；权威全量 **`lead91`（`-FixedFps 60`）= 2476 / 0 / PASS / EXIT=0** | `_lead91_full.log` |
| 6 | 概率 0.35 是自定值（设计只写"精英房之后"没给概率）⇒ `Q30` 待用户拍板 | `.team/NIGHT_QUESTIONS.md` |

## §77 · 2026-10-21 · 局内三档强化（D-224）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 三选一候选带**档位**：白银 / 黄金 / 棱彩（`TIER_NAMES`），每个格子独立掷档，默认权重 60/30/10（设计未给概率，Q28） | `scripts/data/run_upgrades.gd` `TIER_WEIGHTS` / `_roll_tier()` |
| 2 | 每档数值按 E41：生命上限 2.5/5/15 %、移速 1/2/5 %、暴击 5/10/25 %、武器伤害 5/10/30 %、射速 10/20/—、换弹 10/20/35 %；吸血 1/2/3、无敌 0.05/0.10/0.20 s、抗性 5/10/20 % 为自定（Q31） | `scripts/data/run_upgrades.gd` 池条目 `tiers` |
| 3 | 生命档是**百分比**，按「当前基础上限 = max_health − 已加增量」算 ⇒ 可叠加、与顺序无关 | `scripts/actors/player.gd::add_run_max_hp_percent()`；`scripts/level/game.gd::_apply_run_upgrade()` 的 `&"max_hp_pct"` |
| 4 | 候选行文案：`【档位·类别】名字：描述` | `scripts/ui/upgrade_screen.gd:74` |
| 5 | 测试 `g15_run_upgrades` 38 项 0 失败（含档位分布 / 射速无棱彩 / 生命百分比） | `tests/groups/g15_run_upgrades.gd` ⑥ |
| 6 | 权威全量 `lead92`（`-FixedFps 60`）= 2489 / 0 / PASS / EXIT=0 | `_lead92_full.log` |

## §78 · 2026-10-21 · 狙击枪：不吃辅助瞄准 + 鼠标居中镜头（D-225）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 武器数据新增两个字段 `disables_auto_aim` / `mouse_centered_camera`，**只有狙击枪**为真 | `scripts/data/weapon_data.gd`；`scripts/data/weapon_library.gd::_sniper()` |
| 2 | 狙击枪瞄准方向 = 鼠标原始方向，完全跳过 `AutoAim.resolve()` | `scripts/actors/player.gd::_update_aim()` |
| 3 | 狙击枪下镜头跟随鼠标，但被夹在「玩家 ± (半屏 − 96 px)」里 ⇒ 玩家离屏幕边缘 ≥ 96 px | `scripts/level/game.gd::_mouse_camera_target()` / `SNIPER_CAM_MARGIN = 96.0` |
| 4 | 换回其它武器镜头立刻回玩家（逐帧判定，无状态残留） | `scripts/level/game.gd::_update_camera()` |
| 5 | 新测试组 `g24_sniper` 9 项 0 失败（字段 / 方向 / 对照步枪 / 镜头夹取 / 回退） | `tests/groups/g24_sniper.gd` |
| 6 | 权威全量 `lead92`（`-FixedFps 60`）= 2489 / 0 / PASS / EXIT=0 | `_lead92_full.log` |

## §79 · 2026-10-21 · 大厅 = 一个大房间 + 立绘面板 + 初始武器（D-226）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 大厅不再是角色卡阵列：房间区 `Rect2(8,36,456,300)` 五个功能区（篝火营地 / 靶场 / 武器库 / 田地 / 工坊），右栏 `x = 472..632` | `scripts/ui/lobby.gd` |
| 2 | 房间里两个可点角色 = 48×48 透明按钮 + 当前皮肤帧表第一格裁图（游侠 (56,104) / 武士 (116,104)）；点房间的人或右栏行都开同一个面板 | `_add_actor_button()` |
| 3 | 立绘面板盖在房间区（右栏仍可见）：立绘 140×172 + 局外升级 / 皮肤 / 初始武器 / 特性 / 技能 五类文案 + 皮肤·初始武器·选择并出发·关闭 四键 | `_build_detail()` |
| 4 | 皮肤只轮换**已拥有**的（含 base）；初始武器只轮换 `can_use()` 通过的（武士只有近战）；两者都 `persist_save()` | `_cycle_skin()` / `_cycle_starter()` |
| 5 | 初始武器存 `SaveData.starter_weapons`（角色 id → 武器 id），开局 `_apply_starter_weapon()` 在 `_equip_prototype_weapons()` 之前把所选写进 `player.character.base_weapon_id` | `scripts/data/save_data.gd`、`scripts/level/game.gd` |
| 6 | 测试：`g03` 的旧卡版式用例换成 `_test_lobby_room_layout()`，157 → 170 项 0 失败；`g11` 132/0；权威全量 `lead93`（`-FixedFps 60`）= 2483 / 0 / PASS / EXIT=0 | `_lead93_full.log` |

## §80 · 2026-10-21 · 完美通关（局内经验，D-228）

| # | 事实 | 出处 |
| --- | --- | --- |
| 1 | 完美通关 = **本房间血量从未下降过**；掉过 1 点就永久取消（置位标记，回血不救回） | `scripts/level/game.gd` `_room_hp_drop` / E10 |
| 2 | 判据来源是 `Health.damaged` 信号（只在真扣血时发）⇒ 护盾/无敌帧/减伤吃掉都**不算**掉血 | `scripts/level/game.gd::_on_player_damaged()` |
| 3 | 每进一个房间清零（逐房独立，E6）；休息/小游戏/事件房不参与（E54） | `_build_room()` |
| 4 | 奖励：战斗房 +3 局内经验 / Boss 房 +8，且**必须弹提示**（C15） | `PERFECT_ROOM_EXP` / `PERFECT_BOSS_EXP` |
| 5 | Boss 档在 `_on_boss_died()` 里发，`allow_open = false`（⛔ 死亡协程里不弹三选一） | `_grant_perfect_clear(true)` |
| 6 | `BOSS_PERFECT` 掉落表仍未接线（依赖 Boss 掉落口径） | `DESIGN_AUDIT` §3 B-1 #3 |
| 7 | 测试：`g15_run_upgrades` 43 项；权威全量 `lead95`（`-FixedFps 60`）= 2495 / 0 / PASS / EXIT=0 | `_lead95_full.log` |

## §81 · 2026-10-21 · 套装软保底（D-229）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 只差一件时那一件的掉落权重 = 2.0，其余 1.0；差两件/集齐不触发 | `scripts/data/armor_set.gd::pity_weight()` |
| 2 | `roll_piece(rng, owned_slots := {})` 改为展开 (套, 部位) 候选后按权重抽，⛔ 不再两段抽 | `scripts/data/armor_set.gd` |
| 3 | 玩家"已穿部位"由 `GameController._owned_set_slots()` 从 `loadout` 现读 | `scripts/level/game.gd` |
| 4 | 生效范围 = 地上掉落 + 宝箱；商店/开发房展示台不传，行为不变 | `_spawn_loot()` / `shop_library.gd` |
| 5 | 测试 `g10` 564 → 570 项；权威全量 `lead96`（`-FixedFps 60`）= 2504 / 0 / PASS / EXIT=0 | `_lead96_full.log` |
| 6 | 05-002 的另一半（铁匠升级装备品质）仍未做，等铁匠 7 条数值 | `DESIGN_AUDIT_2026-10-20.md` §3 B-1 |

## §82 · 2026-10-21 · 祈愿影响掉落（D-230）

| # | 事实 | 锚 |
| --- | --- | --- |
| 1 | 祈愿是**存档里的持续偏好**：`SaveData.wish_slots: Array[int]`（0..12，指向 `SlotIds.ARMOR`） | `scripts/data/save_data.gd` |
| 2 | 13 槽没装满 ⇒ 掉落**加权偏向空槽**（空槽 ×3、已装 ×1）；装满了 ⇒ 下一件**必定**落祈愿 4 槽 | `ArmorSet.slot_weights()` |
| 3 | 权重乘法：`pity(D-229) × slot_weights`，为 0 直接跳过 ⇒ 与 D-229 软保底可叠加 | `scripts/data/armor_set.gd::roll_piece()` |
| 4 | **Boss 房不吃祈愿**（E35 原文「对BOSS掉落无效」）：`_wish_slot_weights()` 在 Boss 房返回 `{}` | `scripts/level/game.gd::_wish_slot_weights()` |
| 5 | 祈愿界面改完立即 `App.persist_save()`；界面拿的是存档那份 `Array` 引用 | `scripts/ui/inventory_screen.gd::_build_wish()` |
| 6 | 测试 `g10_wiring_loot` 579 / 0（新增 `_test_wish_bias()` 8 项）；权威全量 `lead97`（`-FixedFps 60`）= 2513 / 0 / PASS / EXIT=0 | `_lead97_full.log` |

## §83 · 2026-10-21 · 祈愿②未拥有保证（D-231）

| # | 事实 | 锚 |
| --- | --- | --- |
| 1 | 装满 13 槽 + 祈愿非空 ⇒ 掉落**优先未拥有**的 (套, 部位) | `ArmorSet.roll_piece(..., prefer_unowned)` 在 `scripts/data/armor_set.gd:244-258` |
| 2 | 判定来源 `GameController._wish_prefers_unowned()`（未装满 / 无玩家 / 祈愿空 ⇒ false） | `scripts/level/game.gd` |
| 3 | 剔完无候选 ⇒ 退回只按祈愿槽抽，⛔ 不掉空 | 同上 `:253-258` |
| 4 | ③ 只影响部位、④ 与 `D-229` 叠加有意 = 保持现状（用户 2026-10-21 拍板） | `D-231` / `Q33` |
| 5 | 测试 `g10` 582/0；权威全量 `lead98`（`-FixedFps 60`）= 2516 / 0 / PASS / EXIT=0 | `_lead98_full.log` |

## §84 · 2026-10-21 · 大厅角色头像与房间美化（D-232）

| # | 事实 | 出处 |
|---|---|---|
| 1 | 大厅小人 = 该角色**当前皮肤立绘**的头部裁切（`Rect2(90, 8, 160, 176)` → 48×48），不再是共用帧表第一格 | `scripts/ui/lobby.gd::_actor_portrait()` / `ACTOR_HEAD_REGION` |
| 2 | 撞图根因：玩家帧表全角色共用 `assets/animframes`，默认皮肤目录相同 ⇒ 同一张图；立绘按角色画、随皮肤换 | `scripts/data/skins.gd::portrait_path()` |
| 3 | 站位 `SPOT_RANGER (44,108)` / `SPOT_SAMURAI (104,108)`；靶子挪到靶场左上 40×40，避免与小人重叠 | `scripts/ui/lobby.gd` |
| 4 | 房间区：`forest_floor` 平铺 + `forest_hedge` 四边 12px + 五区块 alpha 0.30 + 区名底板 + 3 个新装饰（雕像/树/陶罐） | `_add_tile()` / `_add_tile_border()` |
| 5 | 测试：g03 170 → 171 项，新增「两个角色底图路径不同且都是 `portrait_*.png`」 | `tests/groups/g03_room_save_menu.gd` |
| 6 | 权威全量 `lead100`（`-FixedFps 60`）= 2517 / 0 / PASS / EXIT=0 | `_lead100_full.log` |
| 7 | ⛔ 玩法内两角色仍共用帧表（Q34）；大厅小人是静态裁图，无动画；未花生成额度 | — |

## §85 · 2026-10-21 · 装备属性第二批接线（D-233）

| # | 事实 | 锚 |
| --- | --- | --- |
| 1 | 16 属性已接线 11 项：原 4 项（`max_health` / `max_speed` / `melee_damage_mult` / `crit_chance`）+ `damage_reduction_percent`（task-74）+ 本批 6 项（`armor_flat` / `damage_mult` / `fire_rate` / `reload_speed` / `crit_damage` / `dash_cooldown`） | `Loadout.WIRED_STATS`、`player.gd::_apply_loadout_stats()` |
| 2 | 装备通道与局内升级通道**分字段**：`gear_damage_mult` / `gear_rate_mult` / `gear_reload_mult` / `extra_crit_mult`（装备） × `fire_rate_mult` / `reload_speed_mult` / `run_damage_mult`（局内三选一）；两者相乘 | `weapon_holder.gd` |
| 3 | 固定减伤 = `armor_flat` 取整（`maxi(0, int(round(...)))`），写入 `Hurtbox.damage_reduction`；与百分比通道（`damage_reduction_percent` + 小数池）**各自独立、同一条结算式** | `player.gd`、`hurtbox.gd`、`damage_kind.gd` |
| 4 | 暴击倍率 = 武器基础 ×…（实为加法）：近战 `w.crit_multiplier + extra_crit_mult`，远程 `weapon.crit_multiplier + crit_mult_add`；百分比属性按 `Design/02` E58 是**加法** | `player.gd`、`bullet_spawner.gd` |
| 5 | 闪避冷却减免夹到 ≤60%（`gear_cooldown_mult` 下限 0.4），⛔ 不允许 0 | `dash_ability.gd` |
| 6 | 未接线 5 项及理由记 `Q35`：`accuracy`（要统一精度乘数）、`luck`（要改品质权重 API）、`pickup_radius`（生成时定半径）、`max_mana` / `mana_regen`（无系统） | `.team/NIGHT_QUESTIONS.md` |
| 7 | 测试：`g10_wiring_loot::_test_gear_stats_batch2()` 9 项；`g06` 401/0、`g10` 593/0；权威全量 `lead102`（`-FixedFps 60`）= 2528 / 0 / PASS / EXIT=0 | `_lead102_full.log` |

## §86 · 2026-10-23 · 局内升级第三类「装备强化」（D-234）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 三选一现在有**四类池**：角色 / 数值 / 武器 / **装备**（`CAT_EQUIP`）。装备类**无白银档**，`tiers[0] = null` | `scripts/data/run_upgrades.gd`（`EQUIP_POOL` / `CAT_NAMES`） |
| 2 | 黄金 = 随机 3 个已装部位品质 +1；棱彩 = 品质最高的 3 件拉满 | `scripts/level/game.gd::_apply_equipment_upgrade()` |
| 3 | 品质上限：套装件 `min(5, ArmorSet.max_rarity)`（哥布林套只到 2 ⇒ 强化空间小），非套装顶格 5 | `scripts/level/game.gd::_equipment_rarity_cap()`、`LootLibrary.RARITY_CAP` |
| 4 | 没有防具时这条候选**不进池**（`has_armor`），否则选了没有效果 | `_upgrade_pool_flags()` / `roll_offers(..., has_armor)` |
| 5 | 只改 `EquipmentData.rarity` 一格即可生效：`total_stats()` 每帧现算 `rarity_mult()` | `scripts/components/loadout.gd:322` |
| 6 | 测试 ⑦ 5 项（黄金 3 件 / 棱彩拉满 / 无甲不入池 / 从不白银 / 复位）；全量 `lead103` = 2533 / 0 / PASS / EXIT=0 | `tests/groups/g15_run_upgrades.gd`、`_lead103_full.log` |

## §87 · 2026-10-23 · 新角色「法师」（D-235）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 法师：血量 4、法力 100（+10/局外等级）、初始武器法杖、主动技能 = 闪电；`all_ids()` 现在 3 个角色 | `scripts/data/character_data.gd::_mage()` |
| 2 | 三个乘数各管一段：`trait_melee_rate_mult`（只近战 −75%）、`mana_fire_mult` / `mana_reload_mult`（只非 magic 武器）、`gear_*`（装备）与 `run_*`（局内三选一）互不覆盖 | `scripts/components/weapon_holder.gd:83-86,542-549` |
| 3 | 法力消耗按**射击窗口**计时（挥击 / 开火动画 / 换弹任一），不是按次 ⇒ 单点省不了蓝 | `scripts/actors/player.gd::in_shooting_window()` |
| 4 | 闪电：`LightningSkill`（8 伤 / 射程 420 / 折线视觉），`use_active_skill()` 返回值 = 是否命中，击杀存 `last_killed`；第二档击杀清 CD | `scripts/components/lightning_skill.gd`、`player.gd::use_active_skill()` |
| 5 | HUD 法力条接线：`_mana_ratio = player.mana_ratio()` | `scripts/ui/hud.gd:378-382` |
| 6 | 测试 `g24_mage` 27/0；`g03` 171/0；权威全量 `lead105`（`-FixedFps 60`）= 2560 / 0 / PASS / EXIT=0 | `_lead105_full.log` |
| 7 | 三职业仍共用 `assets/animframes`，法师立绘暂借游侠（零配额） | `Q34` / `Q37` |

## §88 · 2026-10-23 · 游侠三件套（D-236）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 游侠：血量 6 / 特质「受伤后无敌 ×2」/ 主动「聚精会神」/ 被动「经验老道 +5%」 | `scripts/data/character_data.gd::_ranger()` |
| 2 | 无敌倍率必须在 `set_character()` 与 `reset_run_bonuses()` **两处**都乘，否则开新局丢特质 | `scripts/actors/player.gd` |
| 3 | 技能档位统一口径 = 局外满级（`skill_tier_now()`），法师法力被动与游侠三件套共用 | `scripts/actors/player.gd::skill_tier_now()` |
| 4 | 聚精会神按**施放时手持武器**分档：枪械 ⇒ 精准/射速/换弹/移速 −5%；近战（含空手、法杖）⇒ 暴击/移速/近战伤害（一档还带攻速 −5%） | `focus_values_for()` |
| 5 | 远程档：受击 −3s、CD 从结束算；近战档：没有这两条 | `_on_damaged()` / `_end_focus()` |
| 6 | 被动二档：恢复品移动不减速（`heal_rate_scale() == 1.0`）+ 暴击后移速 +5%（3 秒，`crit_notify` 回调） | `on_crit_landed()` |
| 7 | 局内经验加成在 `_gain_run_exp()` 入口乘，⛔ 不动全局等级曲线 | `scripts/level/game.gd` |
| 8 | 测试：`g25_ranger` 33/0、`g24_mage` 27/0；权威全量 `lead106`（`-FixedFps 60`）= 2593 / 0 / PASS / EXIT=0 | `_lead106_full.log` |

## §89 · 2026-10-23 · 武士重做（D-237）

| # | 事实 | 锚 |
|---|---|---|
| 1 | 武士：血 10、移速 ×1.20、近战 ×1.6、`active_skill = "strike"`、禁远程/法术 | `scripts/data/character_data.gd::_samurai()` |
| 2 | 主动「会心一击」= 冲刺斩：一档 CD 15s / 减伤 80% / 伤害 100%·50%；二档 CD 12.5s / 无敌 / 150%·100% | `scripts/components/dash_ability.gd`、`player.gd::_use_strike()` |
| 3 | 同一敌人每刀只结算一次（`_strike_hit` 去重）；半径 `STRIKE_HIT_RADIUS = 34` | `scripts/actors/player.gd::_strike_hit_scan()` |
| 4 | 受**非 DOT** 伤害返 CD：一档 50% 剩余 / 二档全部；二档击杀另返剩余 25%；二档受伤触发 3s +75% 增伤 | `player.gd::_on_damaged()`、`weapon_holder.gd::rage_damage_mult` |
| 5 | 被动「久经磨练」按伤害类型减伤：一档 近战 −10% / 远程 −5%，二档 −15% / −10% | `hurtbox.damage_kind_resist`（唯一写者 `_apply_loadout_stats()`） |
| 6 | 测试 `g26_samurai` 24 项 0 失败；权威全量 **`lead107`（`-FixedFps 60`）= 2621 / 0 / PASS / EXIT=0** | `_lead107_full.log` |

## §90 · 2026-10-23 · 平衡三条（D-238）

| # | 事实 | 锚 |
|---|---|---|
| 1 | 法师闪电：CD 8s（二档 6s，`lightning_cd_total()`）、每次 25 法力，法力不足不施放也不进 CD | `player.gd::use_active_skill()` |
| 2 | 游侠二档持远程武器不再 −5% 移速（`focus_values_for(true, true).move == 1.0`） | `player.gd::focus_values_for()` |
| 3 | 武士斩击 CD 从技能**结束**才开始计时，受击返还先累积（`_strike_refund`）再在 `_finish()` 结算 | `dash_ability.gd` |
| 4 | 法师闪电是瞬发 ⇒ 「从结束算」与「从施放算」等价，无额外计时器 | 同上 |
| 5 | 测试：`g24_mage` 30/0、`g25_ranger` 34/0、`g26_samurai` 24/0；权威全量 `lead107`（`-FixedFps 60`）= 2621 / 0 | `_lead107_full.log` |

## §91 · 2026-10-23 · 可导出 Windows demo（D-239）

| 项 | 事实 | 锚 |
| --- | --- | --- |
| 1 | 工程此前无 `export_presets.cfg`，也无导出模板 ⇒ 无法导出 | `export_presets.cfg`（新） |
| 2 | preset `Windows Demo`：Windows Desktop / x86_64 / `embed_pck=true` / 排除 `AI-raw, AI-post, screenshots, .team, Design, tests, tools` | `export_presets.cfg` |
| 3 | 模板按需取：只从官方 tpz 抽 `windows_release_x86_64.exe` + `windows_debug_x86_64.exe` 到 `%APPDATA%/Godot/export_templates/4.7.2.stable/` | `.team/tools/_fetch_templates.py` |
| 4 | 产物：`build/RogueSide-demo.exe` 123.5 MB 单文件，双击即玩 | `build/RogueSide-demo.exe` |
| 5 | 冒烟：`--headless --quit-after 120` 退出码 0，SCRIPT ERROR / Parse Error 均为 0 | `.team/tools/_demo_smoke.log` |
| 6 | 未做：安装包（Inno/NSIS）、Steam 上架（SDK/appid/SteamPipe/100 美元/AI 披露） | — |

## §92 · 2026-10-23 · 大厅「大致」档文案（D-241）

| # | 事实 | 锚 |
| --- | --- | --- |
| 1 | 立绘面板两档：`SaveData.skill_detail` = `false`（默认，大致）／`true`（详细） | `scripts/data/save_data.gd` |
| 2 | 大致档走 `_short_text_lines(data)`；游侠文案由用户 2026-10-23 定稿（特质/主动/被动三行，被动二档追加两条） | `scripts/ui/lobby.gd` |
| 3 | 大致档不写数值；数值只在详细档，由 `_skill_text()` 读实现常量 | `scripts/ui/lobby.gd` |
| 4 | 其余角色（法师/武士）大致档暂用「特性：+trait_lines + 技能：简略句」，等用户给文案 | `scripts/ui/lobby.gd` |
| 5 | 游侠被动二档判定 = `App.save_data().character_level("ranger") >= MetaProgress.MAX_LEVEL` | `scripts/ui/lobby.gd` |
| 6 | 测试：`g03` 172/0（含三条游侠大致档断言）；权威全量 `lead109`（`-FixedFps 60`）= 2622 / 0 / PASS / EXIT=0 | `_lead109_full.log` |
| 7 | 已知小瑕疵：详细档「特性：特质：…」双前缀（既有），本轮未动 | `scripts/ui/lobby.gd` |

## §93 · 2026-10-23 · 大厅「大致」档：武士文案（D-242）

| # | 事实 | 锚 |
| --- | --- | --- |
| 1 | 武士大致档 = 用户 2026-10-23 定稿 4 句（特性 / 主动一档·二档 / 被动一档·二档） | `scripts/ui/lobby.gd::_short_text_lines()` |
| 2 | 二档判定仍是 `App.save_data().character_level("samurai") >= MetaProgress.MAX_LEVEL` | `scripts/ui/lobby.gd` |
| 3 | 大致档不写数值（伤害/移速/减伤比例只在详细档） | `scripts/ui/lobby.gd` |
| 4 | 测试 `g03` 175/0：新增武士三条（被动还断言一档**不含**「反击伤害增高」） | `tests/groups/g03_room_save_menu.gd` |
| 5 | 权威全量 `lead110`（`-FixedFps 60`）= 2625 / 0 / PASS / EXIT=0 | `_lead110_full.log` |
| 6 | 法师大致档文案仍缺（用户未给）⇒ 暂用详细条目 + 简略技能句 | `scripts/ui/lobby.gd` |

## §94 · 2026-10-23 · 大厅「大致」档：法师文案（D-243）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 法师大致档 = 特性「拥有法术条，但是不善于使用近战武器」／主动一档「降下雷击，并能从击杀中汲取法力」二档「…并加快技能回转」／被动「使用法力强化武器，利用法杖加快法力恢复速度」 | `scripts/ui/lobby.gd::_short_text_lines()` |
| 2 | 二档判定仍是 `App.save_data().character_level("mage") >= MetaProgress.MAX_LEVEL` | 同上 |
| 3 | 大致档不含数值；伤害/消耗/CD 只在详细档，且从实现常量读 | `_skill_text()` / `_skill_text_short()` |
| 4 | 法杖回蓝：`PlayerController.STAFF_MANA_REGEN_MULT = 1.5`，`mana_regen_rate()` 在 `type_tag == "magic"` 时乘它；`_tick_mana()` 只读这个函数 | `scripts/actors/player.gd` |
| 5 | 测试：`g03` 179 / 0（含一档**不含**「加快技能回转」的反向断言）、`g24_mage` 31 / 0（法杖 vs 枪速率 ×1.5） | `tests/groups/g03_room_save_menu.gd` / `g24_mage.gd` |
| 6 | 权威全量 `lead111`（`-FixedFps 60`）= 2630 / 0 / PASS / EXIT=0 | `_lead111_full.log` |
| 7 | 倍率 1.5 为自定值 ⇒ `Q40`；详细档「特性：特质：」双前缀仍未修 | — |

## §95 · 2026-10-23 · 法师被动数值改版（D-244）

| # | 事实 | 锚 |
|---|---|---|
| 1 | 法术武器（`type_tag == "magic"`）回蓝加成：升前 **+15%**、升后 **+25%**（`CharacterData.MANA_REGEN_BONUS_T1/T2`） | `scripts/data/character_data.gd` |
| 2 | 非法术远程：升前 射速 +5% / 换弹 +10% / 耗 **20** 点每秒；升后 射速 +10% / 换弹 +20% / 耗 **10** 点每秒 | `mana_boost_values()` |
| 3 | 升后由系数推：`MANA_T2_FIRE_MULT 2.0` / `MANA_T2_RELOAD_MULT 2.0` / `MANA_T2_DRAIN_MULT 0.5` | `scripts/data/character_data.gd` |
| 4 | 耗蓝仍按"射击窗口"逐帧扣（前摇/后摇/换弹都算），⛔ 单点省不了蓝 | `player.gd::in_shooting_window()` |
| 5 | 详细档被动行两档都写；大厅「大致」档不写数值 | `trait_lines()` / `lobby._short_text_lines()` |
| 6 | 测试 `g24_mage` 35/0；权威全量 `lead112`（`-FixedFps 60`）= **2634 / 0 / PASS / EXIT=0** | `_lead112_full.log` |

## §96 · 2026-10-23 · 游侠初始武器奥术发射器（D-245）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 武器表第 14 把 `arcane_launcher`「奥术发射器」，`type_tag = "gun"`，弹匣 **13**、换弹 0.90s | `scripts/data/weapon_library.gd::_arcane_launcher()` |
| 2 | 游侠开局带它（原 `pistol`） | `scripts/data/character_data.gd` 游侠工厂 `base_weapon_id` |
| 3 | 秘术能量：同一目标连击**含本次**计数（1×1、2×1、3×2 后清零），目标变则重算；打空不打断 | `scripts/actors/player.gd::arcane_hit_multiplier()` |
| 4 | 命中倍率走独立回调 `hit_multiplier_fn`，在装备倍率**之后**乘；空 Callable = 零行为变化 | `scripts/combat/bullet.gd` / `bullet_spawner.gd` / `weapon_holder.gd` |
| 5 | 回调每帧重写：拿别的枪 ⇒ 空 ⇒ 换枪自动失效 | `scripts/actors/player.gd::_apply_loadout_stats()` |
| 6 | 素材：手枪贴图调色（40×14 手持 / 16×16 图标），余额 326 未动 | `assets/sprites/weapon_arcane_launcher_held.png`、`icon_weapon_arcane_launcher.png` |
| 7 | 测试 `g10_wiring_loot` 599/0（含新增 5 项）；权威全量 **`lead113`（`-FixedFps 60`）= 2640 / 0 / PASS / EXIT=0** | `_lead113_full.log` |

## §97 · 2026-10-23 · 武器品质 + 铁匠「升级」页（D-246）

| # | 事实 | 锚 |
| --- | --- | --- |
| 1 | 武器品质 4 档：粗糙 0 ×1.00 / 普通 1 ×1.10 / 精良 2 ×1.25 / 高端 3 ×1.50；`QUALITY_CAP = 3` | `scripts/data/weapon_library.gd` |
| 2 | 新造的武器一律「粗糙」（`create()` 里 `w.quality = 0`）；掉落/商店暂不掷品质（`Q42`） | `scripts/data/weapon_library.gd` |
| 3 | 品质只乘伤害：近战 `melee_damage_of()`、远程 `_fire_gun()` 两处 spawn；⛔ 不改共享 `WeaponData.damage` | `scripts/actors/player.gd`、`scripts/components/weapon_holder.gd` |
| 4 | 升级唯一入口 `try_upgrade_weapon(slot_index)`，reason ∈ `invalid / empty / maxed / gold`；旧 `try_upgrade()` 是薄转发 | `scripts/level/game.gd` |
| 5 | 一次到位：粗糙 ⇒ 高端；价格 `WEAPON_UPGRADE_GOLD_BASE = 25 × 关卡系数` | `scripts/data/economy.gd` |
| 6 | 铁匠「升级」页 = 2 个武器槽按钮 + 消耗行（原「13 格置灰 + 升级服务待定」已废） | `scripts/ui/forge_screen.gd::_build_upgrade_tab()` |
| 7 | 测试：`g14_rest_forge_chest` 143 / 0（⑩ 页签改写 + `_test_weapon_quality_upgrade()`）；权威全量 `lead114`（`-FixedFps 60`）= 2654 / 0 / PASS / EXIT=0 | `_lead114_full.log` |

⚠ 装备品质是另一套（`EquipmentData.rarity` 6 档），两条线不混：武器升品质在铁匠「升级」页，装备提品质走锻造重铸。

## §98 · 2026-10-23 · 武士初始武器「训练木剑」+ 近战伤害增幅（D-247）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 第 **15** 把武器 `training_wood`（训练木剑，刀类、伤害 4、无弹匣） | `scripts/data/weapon_library.gd` |
| 2 | 武士开局武器 = 训练木剑（不再是刀） | `scripts/data/character_data.gd` |
| 3 | 增幅：每命中一次 +1%，封顶 +100%（倍率 2.0），**含本次** | `scripts/actors/player.gd::_melee_multiplier_for()` |
| 4 | 只认 `training_wood`；换武器不再叠（已叠层数保留）；跨局清零 | 同上 + `reset_run_bonuses()` |
| 5 | 会心一击（斩击）不计层（不走 hitbox 通道） | `scripts/actors/player.gd::_strike_hit_scan()` |
| 6 | 贴图：刀的调木色版（40×8 手持 / 16×16 图标），零生成额度 | `assets/sprites/weapon_training_wood_held.png` |
| 7 | 测试：`g26_samurai` 33/0（含 8 项新用例）；权威全量 `lead116`（`-FixedFps 60`）= 2663 / 0 / PASS / EXIT=0 | `_lead116_full.log` |

## §99 · 2026-10-23 · 法师初始武器「木制法杖」（D-248）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 法师开局武器 = 木制法杖：法术类、三发、每次开火耗 5 法力、弱追踪、不换弹 | `scripts/data/weapon_library.gd::_wooden_staff()`、`scripts/data/character_data.gd` |
| 2 | 新字段：`WeaponData.mana_cost` / `homing_turn` / `homing_range` | `scripts/data/weapon_data.gd` |
| 3 | 扣费点 = `weapon_holder.gd::_fire_gun()` 开头（**真生成弹体**处），不是起手；回调 `attack_cost_cb: (cost) -> bool` 每帧由 `player._apply_loadout_stats()` 写 | `scripts/components/weapon_holder.gd`、`scripts/actors/player.gd` |
| 4 | `_spend_attack_mana()`：无蓝条角色放行（零影响）；不够返 false 且不扣；够则扣并重置回蓝延迟 | `scripts/actors/player.gd` |
| 5 | 追踪：`Bullet._steer_homing()` 取 group `"enemies"` 最近可选中目标，每帧转向封顶 `homing_turn * delta`；只玩家子弹会追（敌方武器不写这两个字段） | `scripts/combat/bullet.gd`、`scripts/combat/bullet_spawner.gd` |
| 6 | 武器总数 15 → **16**；远程 9 → 10 把走 `RANGED_WINDUP 0.10` | `tests/groups/g06_anim_terrain.gd`、`g07`、`g08` |
| 7 | 测试：`g24_mage` 43/0（新增数据层/扣费两态/三发/蓝不够不开火/弱追踪）；权威全量 `lead117`（`-FixedFps 60`）= 2671 / 0 / PASS / EXIT=0 | `_lead117_full.log` |

## §100 · 2026-10-23 · 第一大关掉落池（D-249）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 第 1 关地面掉落 / 奖励箱只出四把哥布林武器：`goblin_short_sword` / `goblin_spear` / `goblin_bow` / `goblin_shaman_staff` | `scripts/data/weapon_library.gd` 的 `STAGE1_DROP_IDS` |
| 2 | 掉落品质 = 普通(1)~精良(2)，唯一掷档入口 `WeaponLibrary.roll_drop_quality(rng)`；`_random_weapon_id()` 用 `drop_ids_for_stage(current_stage())` | `DROP_QUALITY_MIN/MAX`、`scripts/level/game.gd::_random_weapon_id()` |
| 3 | 武器总数 16 → 20；远程 10 → 12（弓 + 祭祀法杖都走 `RANGED_WINDUP 0.10`）；近战 5 → 7 | `tests/groups/g06_anim_terrain.gd` §1.9⑫ |
| 4 | 祭祀法杖 `mana_cost = 0`（不耗蓝）：`D-248` 的耗蓝只属于木制法杖 | `weapon_library.gd::_goblin_shaman_staff()` |
| 5 | F12 开发者房间仍摆全量 20 把；排间距改为按房间宽反算（上限 104、下限 56），否则整排 1976 > 1600 会越界 | `scripts/level/game.gd::_spawn_dev_pickups()` |
| 6 | 商店 / 开发者房间的武器仍是 0 档（粗糙）—— 只有掉落与奖励箱掷档 | Q46 |
| 7 | 测试：`g06` 401/0、`g10` 607/0、`g07` 82/0、`g08` 71/0；权威全量 `lead118`（`-FixedFps 60`）= 2679 / 0 / PASS / EXIT=0 | `_lead118_full.log` |

## §101 · 2026-10-23 · Boss 战利品 + 传送门转场（D-250）

| # | 事实 | 锚 |
|---|---|---|
| 1 | Boss 房间清完后 1.2 s：**地上还有战利品 ⇒ 不转场**，改为生成传送门（`_boss_advance_pending = true`） | `scripts/level/game.gd::_on_boss_died()` |
| 2 | 传送门是 `Interactable.Kind.PORTAL`（枚举值 5，追加）；按 F 走 `_use_interactable()` ⇒ `_advance_or_finish()` | `scripts/actors/interactable.gd`、`scripts/level/game.gd::_use_interactable()` |
| 3 | 单一出口 `_advance_or_finish()`：非最后大关 `_advance_stage()`、最后大关 `_finish_run(true)`；自动路径与传送门共用 | `scripts/level/game.gd` |
| 4 | 地上战利品判定扫 `entities` 子节点的 `ItemPickup` / `WeaponPickup`（房间内） | `scripts/level/game.gd::_has_ground_loot()` |
| 5 | 传送门位置 `arena_size * (0.5, 0.42)`、`pickup_radius = 44`、金色占位方块（零美术额度） | `_spawn_boss_portal()` / `_spawn_quiet_interactable()` |
| 6 | 测试：`g11` ⑥b/②/③、`g13` 结算用例改为「pending + 传送门 ⇒ 按 F」；helper `_boss_advance_via_portal()` | `tests/groups/g11_level_data.gd`、`tests/groups/g13_boss.gd` |
| 7 | `g11` 135/0、`g13` 211/0；权威全量 `lead119`（`-FixedFps 60`）= 2683 / 0 / PASS / EXIT=0 | `_lead119_full.log` |

## §102 · 2026-10-23 · 三选一竖卡 + 档位配色（D-251）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 三选一从三条横按钮改成 **3 张 184×200 竖卡**，整排居中（x0 = 24，y = 62..262），刷新/兜底按钮下移到 y = 272、提示 y = 306 | `scripts/ui/upgrade_screen.gd::_card_rect()` |
| 2 | 边框按档位分色：白银 `STEEL_LIGHT` / 黄金 `HIT_GOLD` / 棱彩 = 四边异色（上 `PORTAL_LIGHT`、右 `ENEMY_MID`、下 `HIT_GOLD`、左 `PLAYER_MID`）；**只用调色板已有颜色** | `_tier_frame_color()` / `_tier_text_color()` |
| 3 | 每张卡是一个 `flat` 透明 `Button`（名字 `Card0/1/2`），四个 StyleBox 全换成 `StyleBoxEmpty` ⇒ 点任意位置都选中，且作为键盘焦点落点 | `_build()` 内 `b.name = "Card%d"` |
| 4 | 焦点进入/离开把该卡四边提亮 45%（`lightened(0.45)`，保留色相） | `_frames` + `_set_card_focus()` |
| 5 | 卡内排版：序号+档位名 y+6、类别 y+26、强化名 y+78、描述 y+116（`AUTOWRAP_ARBITRARY`，宽度 = 卡宽 − 20） | `scripts/ui/upgrade_screen.gd::_build()` |
| 6 | 测试认法改了：`g16_minigame_event::_option_button_count()` 从「文案含【」改成「按钮名以 Card 开头」 | `tests/groups/g16_minigame_event.gd` |
| 7 | 测试与基线：`g15` 48/0、`g16` 48/0；权威全量 `lead120`（`-FixedFps 60`）= 2683 / 0 / PASS / EXIT=0 | `_lead120_full.log` |

⛔ 未做：卡面插画/图标（要美术额度）、入场动画；三档的抽取权重仍按 `D-224` 的 60/30/10，未改。

## §103 · 2026-10-23 · 初始武器唯一真相源（D-252）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 初始武器 = `CharacterData.base_weapon_id`（游侠 `arcane_launcher` / 武士 `training_wood` / 法师 `wooden_staff`） | `scripts/data/character_data.gd:82,222,252,283` |
| 2 | 大厅面板那一行直接读角色数据，不再读存档 | `scripts/ui/lobby.gd::_starter_weapon_name()` |
| 3 | 开局不再用存档覆盖 `base_weapon_id`；残留值一次性清空 | `scripts/level/game.gd::_apply_starter_weapon()` |
| 4 | `SaveData.starter_weapons` / `starter_weapon_for()` / `set_starter_weapon()` 退化为旧档可读，**不再参与决策** | `scripts/data/save_data.gd:51,89-93` |
| 5 | 测试与基线：`g03` 179/0；权威全量 `lead121`（`-FixedFps 60`）= 2683 / 0 / PASS / EXIT=0 | `_lead121_full.log` |

⚠ 教训：删选择入口必须同步删读取路径，否则旧存档残留会继续生效（`D-240` 删了按钮，`D-226` 的读取还在）。

## §104 · 2026-10-24 · 装备基础属性「防御」+ 弓的手感修（D-253 / D-254）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 13 个部位的第 1 项基础属性统一是 `defense`（百分比减伤）；整套普通品质 ≈ 13.5% | `scripts/data/equipment_data.gd::STAT_POOLS` |
| 2 | 防御与套装/锻造套的 `damage_reduction_percent` **相加**后进同一条减伤链（`DamageKind.apply_reduction()` 小数池） | `scripts/actors/player.gd::_apply_damage_reduction_percent()` |
| 3 | 面板/详情行显示中文「防御 +N%」，不再是裸 id | `EquipmentData.stat_text()` / `stat_summary()`；`scripts/ui/inventory_screen.gd::STAT_TEXT` |
| 4 | 弓的挂点是握把 `(22,9)`（`held_anchor_for`）、基准朝向 −90°（`held_rotation_for`）；刀/枪/矛仍用默认 `(-8,-4)` / 0° | `scripts/actors/player.gd::HELD_ANCHOR_OVERRIDES` / `HELD_ROTATION_OVERRIDES` |
| 5 | 弓可以在射击后摇里开始蓄力（进入闸门只留 `can_fire_ammo()`）；节奏与改前逐位一致 | `scripts/components/weapon_holder.gd::_tick_charge()` |
| 6 | 测试 `g01` 70/0、`g06` 404/0、`g08` 71/0、`g10` 624/0；权威全量 `lead124`（`-FixedFps 60`）= 2705 / 0 / PASS / EXIT=0 | `_lead124_full.log` |

## §105 · 2026-10-24 · 武器品质在 UI 上可见（D-255）

| # | 事实 | 锚点 |
|---|------|------|
| 1 | 带品质的显示名唯一出处 = `WeaponLibrary.display_full(w)`；`quality == 0`（粗糙）不加后缀 | `scripts/data/weapon_library.gd` |
| 2 | 地面武器标签走它（`display_name()`） | `scripts/components/weapon_pickup.gd` |
| 3 | 拾取提示 / 宝箱提示 / 宝箱结果 `display_name` 三处走它 | `scripts/level/game.gd` |
| 4 | 背包与暂停菜单里的武器名走它 | `scripts/ui/inventory_screen.gd` / `scripts/ui/pause_menu.gd` |
| 5 | HUD 圆圈**不用**（位置小会溢出，且 `g10` 钉着纯名字） | `scripts/ui/hud.gd` |
| 6 | 测试 `g10_wiring_loot` 631 / 0；权威全量 `lead125`（`-FixedFps 60`）= 2712 / 0 / PASS / EXIT=0 | `_lead125_full.log` |

## §106 · 2026-10-24 · 背包内可见武器属性 + 悬停提示（D-256）

| # | 事实 | 锚 |
| 1 | 武器槽详情不再是一句占位：空槽写「（空武器槽）地上按 F 拾取」，有武器则整段列出属性（受 `PANEL_ROWS` 截断，不压 y=306） | `scripts/ui/inventory_screen.gd::_build_detail()` |
| 2 | 武器属性行唯一出处 `WeaponLibrary.stat_lines(w)`：名字（带品质）/ 类别 / 伤害节奏 / 弹匣 / 蓄力 / 特性 / 品质 | `scripts/data/weapon_library.gd::stat_lines()` |
| 3 | 装备提示行唯一出处 `EquipmentData.tooltip_lines()`：名字 / 品质·类别 / 基础属性 / 词条 / 锻造或套装 | `scripts/data/equipment_data.gd::tooltip_lines()` |
| 4 | 武器槽按 `SlotIds.WEAPON.find()` 下标读 `loadout.weapons.weapons[]`（武器委托给 `WeaponHolder`，`Loadout.get_slot()` 对武器槽恒 null） | `scripts/ui/inventory_screen.gd::_weapon_lines_in_slot()` |
| 5 | 悬停层 `HoverTip`：装备格与背包格 `mouse_entered/exited` 接进 `_hover_slot` / `_hover_bag` / `_hide_tip`；每帧 `_follow_tip()` 跟鼠标并夹在 640×360 内；`MOUSE_FILTER_IGNORE` 防闪烁 | `scripts/ui/inventory_screen.gd::_build_tooltip()` / `_show_tip()` |
| 6 | 测试 `g07_items_inventory` 82 → 93 / 0；权威全量 `lead126`（`-FixedFps 60`）= 2723 / 0 / PASS / EXIT=0 | `_lead126_full.log` |

## §107 · 2026-10-24 · 武器品质三档（D-257，去掉「粗糙」）

| # | 事实 |
|---|---|
| 1 | 品质只剩三档：`普通(0)` / `精良(1)` / `高端(2)`，`QUALITY_CAP = 2` —— `scripts/data/weapon_library.gd::QUALITY_NAMES` |
| 2 | 伤害倍率 `[1.00, 1.20, 1.50]`（`QUALITY_DAMAGE_MULT`），与 `D-246` 的「品质只加伤害」口径一致 |
| 3 | 初始武器 / 商店 / F12 房间都是 `quality = 0` = **普通**；`D-255` 的显示规则不变（0 不加后缀） |
| 4 | 掉落区间 `DROP_QUALITY_MIN = 0` / `DROP_QUALITY_MAX = 1`（普通~精良），`D-249` 四把哥布林武器不变 |
| 5 | 铁匠升级仍是「一次到高端」：`scripts/level/game.gd::try_upgrade_weapon()` 直接置 `QUALITY_CAP`，价格 `Economy.WEAPON_UPGRADE_GOLD_BASE = 25` × 关卡系数 |
| 6 | 测试：`g14_rest_forge_chest` 143/0、`g10_wiring_loot` 631/0、`g07_items_inventory` 93/0；权威全量 `lead128`（`-FixedFps 60`）= 2723 / 0 / PASS / EXIT=0（`_lead128_full.log`） |

## §108 · 2026-10-24 · 武器品质六档 + 铁匠上限（D-258）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 武器品质 6 档：普通 0 ×1.00 / 精良 1 ×1.20 / 高端 2 ×1.50 / 史诗 3 ×1.75 / 传说 4 ×2.10 / 神话 5 ×2.50 | `scripts/data/weapon_library.gd::QUALITY_NAMES` / `QUALITY_DAMAGE_MULT` |
| 2 | 后三档倍率沿用装备品质尾段（两套品质从第 4 档起口径一致） | 同上 |
| 3 | `QUALITY_CAP = 5`（表上限 = 神话）；`FORGE_MAX_QUALITY = 2`（铁匠上限 = 高端） | `scripts/data/weapon_library.gd` |
| 4 | 铁匠仍是一步 普通 ⇒ 高端，满档判断/写入都读 `FORGE_MAX_QUALITY` | `scripts/level/game.gd::try_upgrade_weapon()` |
| 5 | 史诗以上暂无产出渠道（掉落仍只掷 0~1，铁匠只到高端）⇒ `Q53` | `Q53` |
| 6 | 测试 `g14_rest_forge_chest` 143/0；权威全量 `lead129`（`-FixedFps 60`）= 2723 / 0 / PASS / EXIT=0 | `_lead129_full.log` |

## §109 · 2026-10-24 · 剩余属性接线（D-259）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 装备 16 项属性**全部**有消费端（原 4 + 减伤% + `D-233` 6 项 + 本轮 5 项） | `scripts/actors/player.gd`、`scripts/components/weapon_holder.gd`、`scripts/level/game.gd` |
| 2 | 幸运 = 每点 1% 再上移一档；`luck = 0` 时不多掷 ⇒ 老种子行为逐位不变 | `scripts/data/loot_library.gd::roll_rarity_at_stage()` |
| 3 | 精准与设置倍率**相加**后只除一次散布 | `scripts/components/weapon_holder.gd::_effective_spread()` |
| 4 | 拾取范围放大地面物半径（判定圈与画圈同源） | `scripts/level/game.gd::_pickup_radius()` |
| 5 | 法力上限 / 回复 = 固定点数，最后加（回复不被法杖倍率放大） | `scripts/actors/player.gd::max_mana_for_level()` / `mana_regen_rate()` |
| 6 | 测试 `g10_wiring_loot` 636/0；权威全量 `lead130`（`-FixedFps 60`）= 2728 / 0 / PASS / EXIT=0 | `_lead130_full.log` |

## §110 · 2026-10-24 · 精英房词条（D-260）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 精英 = 基础档（HP ×2.5 / 伤害 ×1.3 / 金染 + 光环）+ **词条层**（狂怒 / 铁甲 / 疾风） | `scripts/level/game.gd::_apply_elite()` |
| 2 | 词条只记录下标（0/1/2，-1 非精英），倍率统一在 `game.gd` 施加 | `scripts/actors/enemy_base.gd` `elite_trait` |
| 3 | 词条由种子哈希选出，**不消耗 rng**（否则老种子地图全变） | `game.gd::_elite_trait_index()` |
| 4 | 铁甲的减伤走 `hurtbox.damage_reduction_percent`（与套装/防御同一条减伤链） | `scripts/level/game.gd::_apply_elite_trait()` |
| 5 | 出手间隔只对带 `attack_cooldown` 的敌人生效（法师/祭祀用自己字段，自动跳过） | `game.gd::_scale_enemy_attack_cooldown()` |
| 6 | 进房播报带词条名「精英房 · 金色精英（铁甲）」 | `game.gd::_build_room()` |
| 7 | 测试：g08 71 → 73/0；权威全量 `lead134`（`-FixedFps 60`）= 2729 / 0 / PASS / EXIT=0 | `_lead134_full.log` |

## §111 · 2026-10-24 · 立绘面板详细档滚动 + 「、」分隔（D-261）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 详情正文 = `ScrollContainer`（`DetailScroll`）内的 VBox（`DetailText`），可视区 `Rect2(nx, 84, nw, 176)`，纵向 AUTO、横向 DISABLED | `scripts/ui/lobby.gd::_build_detail()` |
| 2 | 滚轮由 ScrollContainer 自带处理，没有新增按键；面板四个按钮的键盘焦点不受影响 | 同上 |
| 3 | 展示文案里的 ` / ` 统一改「、」；**真除法不动**（`float(exp) / float(need)`） | `scripts/ui/lobby.gd::_skill_text()`、`scripts/data/character_data.gd::trait_lines()` |
| 4 | 测试查找正文改用 `find_child("DetailText", true, false)`（嵌套后 `get_node_or_null` 找不到）；新增断言：容器存在 + 详细档内容高度 > 可视区 + 正文无 ` / ` | `tests/groups/g03_room_save_menu.gd` |
| 5 | 测试：`g03_room_save_menu` 179 → 182 / 0 | `_d261_g03c.log` |
| 6 | 权威全量 `lead135`（`-FixedFps 60`）= 2732 / 0 / PASS / EXIT=0 | `_lead135_full.log` |

## §112 · 2026-10-24 · 详细档按档显示数值（D-263）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 特性文案按档二选一，⛔ 不再出现「升后 +X%」「20、10」这类两档并列 | `scripts/data/character_data.gd::trait_lines(tier := 1)` |
| 2 | 档位口径 = `character_level(id) >= MetaProgress.MAX_LEVEL` ⇒ 2，否则 1（与 `skill_tier_now()` 同） | `scripts/ui/lobby.gd::_tier_of()` |
| 3 | 技能文案：闪电 CD / 聚精会神两套数值 / 会心一击倍率与 CD 全部按档取常量，已无字面数字 | `scripts/ui/lobby.gd::_skill_text(data, tier := 1)` |
| 4 | 怒气被动（武士二档「受伤后 3s +75%」）只在该档出现 | `scripts/data/character_data.gd::trait_lines()` |
| 5 | 滚动断言改为临时塞长文本验「容器能滚」，不再依赖文案长度 | `tests/groups/g03_room_save_menu.gd` |
| 6 | 测试：`g03_room_save_menu` 189 / 0；权威全量 `lead137`（`-FixedFps 60`）= 2739 / 0 / PASS / EXIT=0 | `_lead137_full.log` |

## §113 · 2026-10-24 · 皮肤选择屏（D-264）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 「皮肤」按钮从"原地轮换"改成进独立屏：`lobby._open_skins(id)` 先设 `selected_character_id` 再 `App.goto_skins()` | `scripts/ui/lobby.gd::_open_skins()` / `scripts/app.gd::goto_skins()` |
| 2 | 新屏按角色列全部皮肤（含默认外观），一格一卡：头像=立绘裁头部 | `scripts/ui/skin_screen.gd::_build_card()`、`HEAD_REGION` |
| 3 | 状态三态：使用中（金框）/ 已拥有（蓝框）/ 抽奖获取（灰、按钮禁用） | 同上 |
| 4 | 换皮肤唯一出口：`save.equipped_skins[char] = sid` + `App.persist_save()`；⛔ 不发皮肤、不扣货币 | `scripts/ui/skin_screen.gd::_on_skin_pressed()` |
| 5 | 头像路径统一 `Skins.portrait_path()`（与 `D-232` 大厅同函数），⛔ 不自己拼文件名 | `scripts/data/skins.gd::portrait_path()` |
| 6 | 测试：`g03_room_save_menu` 197 / 0（含接线钉子）；权威全量 `lead138`（`-FixedFps 60`）= 2747 / 0 / PASS / EXIT=0 | `_lead138_full.log` |

## §114 · 2026-10-24 · 局外货币升局外等级（D-265）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 升级价 = 100 × 当前等级（100 / 200 / 300），满级 −1 | `scripts/data/meta_progress.gd::level_cost()` |
| 2 | 唯一扣钱入口；`reason = maxed / currency`，失败不扣钱 | `scripts/app.gd::try_upgrade_character_level()` |
| 3 | 大厅详情面板第二行按钮，满级/钱不够置灰 | `scripts/ui/lobby.gd::_build_detail()` |
| 4 | `mage` 局外表补齐（`D-235` 后加的角色原本无加成） | `scripts/data/meta_progress.gd::TABLE` |
| 5 | 升级立刻写存档，但只在下一次开局生效 | `scripts/level/game.gd::_apply_meta_progress()` |
| 6 | 测试 g03 203/0；权威全量 `lead139`（`-FixedFps 60`）= 2753 / 0 / PASS / EXIT=0 | `_lead139_full.log` |

## §115 · 2026-10-24 · 收藏室武器详情 + 三项统计（D-266）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 武器网格 4 列 × 5 行、格子 148×26、只画图标 + 名字（数值全在详情页） | `scripts/ui/collection_screen.gd::COLUMNS_WEAPON` / `_add_weapon_cell()` |
| 2 | 每格一个透明按钮 `WeaponCell_<id>`（`flat`、可聚焦）⇒ 点开详情 | 同上 `_add_weapon_cell()` |
| 3 | 详情卡片 `WeaponDetail` `Rect2(48,36,544,284)`：标题 + `WeaponLibrary.stat_lines()` + 三项统计 + 关闭按钮 | `scripts/ui/collection_screen.gd::_open_weapon_detail()` |
| 4 | 武器统计存 `SaveData.weapon_stats`（只增），`weapon_stat()` 保证三项齐全、`bump_weapon_stat()` 只会加 | `scripts/data/save_data.gd` |
| 5 | 获取次数 = 拾取 + 宝箱（⛔ 不含开局自带）；持有通关 = 通关时手上的武器各 +1（去重）；击杀 = 击杀瞬间的手持武器 | `scripts/level/game.gd::pick_up()` / `try_open_chest()` / `_finish_run()` / `_on_enemy_died()` |
| 6 | 套装图鉴下移到 (18,196)、行高 28、图标 16，与武器区不再重叠 | `scripts/ui/collection_screen.gd::SET_ORIGIN` |
| 7 | 测试 `g03` 203 → 214/0；权威全量 `lead140`（`-FixedFps 60`）= 2764 / 0 / PASS / EXIT=0 | `_lead140_full.log` |

## §116 · 2026-10-24 · 三选一开局保护（D-267）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 三选一弹出后 **0.5s** 内点击卡片、按 1/2/3/R/G 一律不生效 | `scripts/ui/upgrade_screen.gd::ARM_DELAY` |
| 2 | 保护期计时走 `_process`，归零后自动关 `set_process` 并把焦点交给第一张卡 | `scripts/ui/upgrade_screen.gd::_process()` |
| 3 | 三条出口统一 guard：`_pick()` / `_request_refresh()` / `_request_fallback()` | 同文件 |
| 4 | 保护期内按键 `accept_event()` 吞掉，不漏到玩法层 | `scripts/ui/upgrade_screen.gd::_unhandled_input()` |
| 5 | 只读查询 `armed()` / `arm_left()`（测试与调试） | 同文件 |
| 6 | 刷新界面不重新计时（刷新是玩家主动按的） | `scripts/ui/upgrade_screen.gd::refresh_view()` |
| 7 | 测试：`g15_run_upgrades` 48 → 54/0；权威全量 `lead141`（`-FixedFps 60`）= 2770 / 0 / PASS / EXIT=0 | `_lead141_full.log` |

## §117 · 2026-10-24 · 背包武器槽预览图（D-268）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 武器槽的件不在 `Loadout` 里（委托 `WeaponHolder`）⇒ 取件必须用 `_weapon_in_slot()` | `scripts/ui/inventory_screen.gd::_weapon_in_slot()` |
| 2 | 格子分支顺序：武器 → 装备 → 消耗品；武器画 `SlotWeaponIcon`（`TextureRect`） | `scripts/ui/inventory_screen.gd::_make_slot_cell()` |
| 3 | 武器图标唯一取图口 = `WeaponPickup.icon_for()`（`assets/sprites/icon_weapon_<id>.png`），与 HUD 主圆/附近掉落一致 | `scripts/components/weapon_pickup.gd::icon_for()` |
| 4 | 空武器槽不画图标节点（空框是显式状态，不留幽灵图） | 同上 |
| 5 | 测试：`g07_items_inventory` 93 → 97/0 | `tests/groups/g07_items_inventory.gd::_test_weapon_slot_icon()` |
| 6 | 权威全量 `lead142`（`-FixedFps 60`）= 2774 / 0 / PASS / EXIT=0 | `_lead142_full.log` |

## §118 · 2026-10-24 · 拿不了的武器折算金币（D-269）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 真判据是 `cannot_wield()`（`can_use()` 对 `allowed_weapon_types` 为空的角色恒真，会漏掉法术武器） | `scripts/data/character_data.gd::cannot_wield()` |
| 2 | 折算金额 = `scale(10 + 6 × 品质, stage)`；越界品质夹取到 0..`QUALITY_CAP` | `scripts/data/economy.gd::weapon_salvage_gold()` |
| 3 | 地面掉落遇到拿不了的武器 ⇒ 掉**金币**、不生成武器拾取物（不留"永远捡不起来"的东西） | `scripts/level/game.gd::_spawn_loot()` / `_spawn_salvage_gold()` |
| 4 | 奖励箱遇到拿不了的武器 ⇒ 折算金币，箱子照开、2 件装备照发；返回值多 `converted` / `gold` | `scripts/level/game.gd::try_open_chest()` |
| 5 | 折算掉的武器不计入「获取次数」（`D-266` 的 `weapon_stats.acquired`） | `scripts/level/game.gd::try_open_chest()` |
| 6 | 测试 `g10_wiring_loot` 645/0；权威全量 `lead143`（`-FixedFps 60`）= 2783 / 0 / PASS / EXIT=0 | `_lead143_full.log` |

## §119 · 2026-10-24 · HUD 经验条 / 局内外等级 / 金币材料（D-270）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 左列自上而下：经验行 + 6px 经验条 → 血条 → 弹药 → 法力；血条/弹药/法力整体下移（`HP_BAR_Y = 54`、`AMMO_BAR_Y = 84`、`MANA_BAR_Y = 100`） | `scripts/ui/hud.gd::EXP_TEXT_Y` / `EXP_BAR_Y` / `EXP_BAR_H` |
| 2 | 右上角第一行「金币 N    材料 N」（右对齐贴安全边距），房间号下移到 `ROOM_TEXT_Y = 32`，小地图 `MAP_Y = 84` 不变 ⇒ 不重叠 | `scripts/ui/hud.gd::RES_TEXT_Y` / `ROOM_TEXT_Y` / `GOLD_TEXT_X` / `MAT_TEXT_X` |
| 3 | 数据由 `game.gd` 每帧推：`_sync_run_stats()` 读 `run_upgrades.level/exp/exp_need()` + `App.save_data().character_level()` → `hud.update_run_stats(...)`；HUD 不持有 RunUpgrades/SaveData | `scripts/level/game.gd::_sync_run_stats()`、`scripts/ui/hud.gd::update_run_stats()` |
| 4 | 拾取金币/材料不再走屏幕中间，改计数左侧 `+N` 小字：0.8s 上浮 8px 淡出，金币/材料各自计时（互不打断），节点复用 | `scripts/ui/hud.gd::show_gain_gold()` / `show_gain_material()` / `_tick_gain()` |
| 5 | 背包界面右上角同样两行（金币材料 / 局内经验 + 局外等级），经 `stats_provider` **每帧重问** | `scripts/level/game.gd::run_stats_snapshot()`、`scripts/ui/inventory_screen.gd::_refresh_run_stats()` |
| 6 | 测试：`g10_wiring_loot` 660/0、`g07_items_inventory` 99/0；权威全量 `lead144`（`-FixedFps 60`）= 2800 / 0 / PASS / EXIT=0 | `_lead144_full.log` |

## §120 · 2026-10-24 · 立绘面板「下一档预览」（D-271）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 面板正文末尾有一条可折叠预览条：默认「▸ 下一档预览（局外等级 / 技能）」，展开变「▾ 收起下一档预览」 | `scripts/ui/lobby.gd::_build_detail()` |
| 2 | 展开态是纯 UI 成员 `_show_next`，**不存盘**；关面板即复位 | `scripts/ui/lobby.gd` `_close_detail()` |
| 3 | 局外等级段：`MetaProgress.level_up_bonus(id, lv+1)` 逐条 `MetaProgress.describe()`；满级写「已满级（Lv.4）」 | `scripts/ui/lobby.gd::_next_tier_lines()` |
| 4 | 技能段：`trait_lines(2)` 差集 `trait_lines(1)` + `_skill_text(data, 2)`；已二档写「已是满档」 | 同上 |
| 5 | 展开后自动把文本列滚到底（`set_deferred("scroll_vertical", 100000)`），否则预览在视口外 | `scripts/ui/lobby.gd::_build_detail()` |
| 6 | 测试：`g03_room_save_menu` 214 → 220/0；权威全量 `lead145`（`-FixedFps 60`）= 2806 / 0 / PASS / EXIT=0 | `_lead145_full.log` |

## §121 · 2026-10-24 · 抽奖转盘 + 老虎机机台（D-272 / D-273）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 抽奖屏 = 自绘转盘：扇区表唯一来源 `Gacha.sectors()`（概率和 = 1.0），标签画在盘面上 | `scripts/data/gacha.gd::sectors()` |
| 2 | 先 `App.gacha_pull()` 拿结果、再反查扇区算角度（动画只演已发生的事） | `scripts/ui/gacha_screen.gd::_sector_index_for()` / `_start_spin()` |
| 3 | 指针是独立节点，⛔ 不挂在 `Wheel` 下；`_process` 必须 `super._process(delta)` | `scripts/ui/gacha_screen.gd::class Pointer` |
| 4 | 老虎机改成真机台：`F` 开屏、屏内拉杆才调 `play_slot_machine()`；钱与次数真相仍在 `game.gd` | `scripts/ui/slot_screen.gd::_on_pull()` |
| 5 | 开/关屏照抄背包叠层：注入在 `add_child()` 之前，关屏先解暂停再销毁 | `scripts/level/game.gd::open_slot_machine()` / `close_slot_machine()` |
| 6 | 测试：`g20_gacha` 41/0（新增 7）、`g16_minigame_event` 56/0（新增 8、改 3）；权威全量 `lead146`（`-FixedFps 60`）= 2821 / 0 / PASS / EXIT=0 | `_lead146_full.log` |

⛔ 刻意不做：十连转盘、转轮逐像素滚动、两屏音效；老虎机概率/押注/次数一行未改。

## §122 · 2026-10-24 · 角色局外经验（D-274）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 每局结算给角色发局外经验：房间数×8 + 关卡×20 + 通关 60；第 1 关全清 152 ⇒ 一局一级 | `scripts/data/meta_progress.gd::run_exp()` |
| 2 | 升级需求 `120 × 当前等级`（120/240/360），满级返回 −1（同 `level_cost()` 口径） | `scripts/data/meta_progress.gd::exp_need()` |
| 3 | 经验唯一累加点 `SaveData.add_character_exp()`：循环扣需求、返回升了几级、满级后经验归零不再涨 | `scripts/data/save_data.gd` |
| 4 | 结算写入 `rewards["character_exp"/"character_levels_gained"/"character_level"]`，结算屏一行显示（升级带 `Lv.A → B 升级！`） | `scripts/level/game.gd::_finish_run()` / `scripts/ui/settlement.gd` |
| 5 | 大厅局外升级行尾部 `（经验 N/需求）`，满级不写 | `scripts/ui/lobby.gd::_build_detail()` |
| 6 | ⚠ 测试态（`App.test_mode`）不发角色经验：否则各组 Boss 结算把默认角色顶满级，后面的局外等级相关断言集体漂 | `scripts/level/game.gd::_finish_run()` |
| 7 | 测试：`g17_meta_progress` 34/0、`g03_room_save_menu` 221/0；权威全量 `lead148`（`-FixedFps 60`）= **2837 / 0 / PASS / EXIT=0** | `_lead148_full.log` |

## §123 · 2026-10-24 · 奖励箱类型过滤 + g23_chest_choice（D-275）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 奖励箱只发玩家选的那一类武器：`choice_kind` ⇒ `melee := choice_kind != &"ranged"` ⇒ `_random_weapon_id(melee, true)` | `scripts/level/game.gd::try_open_chest()` |
| 2 | 抽武器按类型硬过滤，类型不对直接 `continue`；池空返回空串（界面报 `reason = "weapon"`），⛔ 不许跨类型兜底 | `scripts/level/game.gd::_random_weapon_id()` |
| 3 | 界面侧 `Choice0` = 近战、`Choice1` = 远程，`_choose()` 只调 `host.try_open_chest(choice)` | `scripts/ui/reward_screen.gd::_choose()` |
| 4 | 新回归组：40 次抽 id 类型 + 8 次真按 `Choice1`/`Choice0` 开箱 + 3 条源码钉子 = 7 项 | `tests/groups/g23_chest_choice.gd` |
| 5 | 原临时探针 `g23_probe.gd` 已删除，`tests/auto_test.gd` 同一位置改登记 `g23_chest_choice.gd` | `tests/auto_test.gd` |
| 6 | 测试：`g23_chest_choice` 7 / 0；权威全量 `lead149`（`-FixedFps 60`）= 2844 / 0 / PASS / EXIT=0 | `_lead149_full.log` |

## §124 · 2026-10-24 · 装备合成 + 装配率 8% + 套装软保底分档（D-276）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 普通怪装配率 2% → **8%**（装备:武器仍 7:3，`D-63` 不动） | `scripts/data/loot_library.gd::NORMAL_LOOT_CHANCE` |
| 2 | 套装软保底分档：差 1 件 ×3、差 2 件 ×2、差 ≥3 件 ×1 | `scripts/data/armor_set.gd::pity_weight()` |
| 3 | 同槽 + 同套 + 同品质的两件自动合成一件 `rarity + 1`，级联合成 | `scripts/level/game.gd::_auto_merge_armor()` |
| 4 | 合成上限 = `min(RARITY_CAP, 套装 max_rarity)`，锻造品另受 `ForgeLibrary.RARITY_MAX`（4） | `scripts/level/game.gd::_armor_rarity_cap()` |
| 5 | 四个入包点（商店 / 锻造 / 宝箱 / 地面捡起）成功后各调一次；合成不花钱、不换槽、不自动装备 | `scripts/level/game.gd` 四处 `_auto_merge_armor()` |
| 6 | 测试：g10 645 → 667/0（合成 6 项、软保底分档、装配率期望）；权威全量 `lead150`（`-FixedFps 60`）= 2851 / 0 / PASS / EXIT=0 | `_lead150_full.log` |

## §125 · 2026-10-24 · 老虎机转轮平滑滚动（D-277）

| # | 事实 | 出处 |
|---|---|---|
| 1 | 转轮=连续滚动，不再每 0.06s 直接换图 | `scripts/ui/slot_screen.gd::class Strip` |
| 2 | 裁切开在外层 `Reel`（`clip_contents = true`），内容画在内层 `Strip`（子节点才会被裁） | `scripts/ui/slot_screen.gd::class Reel::setup()` |
| 3 | 三格错开停：0.55 / 0.72 / 0.89 秒 | `scripts/ui/slot_screen.gd::STOP_AT` |
| 4 | 减速 `lerpf(scroll, target, delta*9)`，差 < 0.6px 吸附到整格 | `scripts/ui/slot_screen.gd::Reel::tick()` |
| 5 | 输赢与金钱仍只由 `game.gd` 决定；UI 只演结果 | `scripts/ui/slot_screen.gd::_on_pull()` / `host.last_slot_result` |
| 6 | 测试：`g16_minigame_event` 56 / 0；权威全量 `lead151` = 2851 / 0 / PASS / EXIT=0 | `_lead151_full.log` |

## §126 · 2026-10-24 · 法师激光飞行速度（D-278）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 光束默认 `travel_speed = 0` ⇒ 瞬间全长（旧行为 / 死神 / 测试默认） | `scripts/combat/laser_beam.gd::travel_speed` |
| 2 | 给了速度后头部逐帧长出去，**判定与视觉都只到头部**（不是先画全长再判） | `scripts/combat/laser_beam.gd::_process()` |
| 3 | 首跳（tick）对齐到"头部飞到目标"，否则 t=0 在白送一跳、DPS 静默砍半 | `scripts/combat/laser_beam.gd::_ready()` |
| 4 | 只读出口 `live_length()` / `travel_left()`（测试与 UI 用，⛔ 别读私有 `_head`） | `scripts/combat/laser_beam.gd` |
| 5 | 法师 `beam_travel_speed = 900`（300px / 0.333s），接线在 `_fire_beam()` | `scripts/actors/enemy_mage.gd` |
| 6 | 死神追踪光束仍瞬间全长（`travel_speed` 不写 = 0） | `scripts/actors/enemy_desert_reaper.gd` |
| 7 | 测试 `g22_reaper` 24/0、`g09_shop_boss_waves` 199/0；权威全量 `lead153` = 2855 / 0 / PASS / EXIT=0 | `_lead153_full.log` |

## §127 · 2026-10-24 · 小地图类型分色 / 记号 / 渐暗（D-279）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 房图不再「只有休息和 BOSS 有颜色」：战斗灰 / 休息绿 / BOSS 品红 / 小游戏亮蓝 / 恶魔房红 | `scripts/ui/hud.gd::room_kind_color()` |
| 2 | 颜色之上再叠形状记号（小游戏金圆点 / 恶魔白菱形 / 休息床杠 / BOSS 的 X），⛔ 不写字 | `scripts/ui/hud.gd::_draw_room_mark()` |
| 3 | 最远一列整列 `alpha × 0.62` = 设计的「渐隐边界」，暗示前方还有路 | `scripts/ui/hud.gd::_draw_room_map()` |
| 4 | 已走过路径不画（E26 未规定）；`ci < cur_col` 的变暗分支因此是死代码，待 `Q71` 拍板 | 同上 |
| 5 | 与 `Design/03` 的 5 条冲突（房间图规模 C1 / 类型数量 C2 / 中间列随机 C3 / 已走过 C4 / 竖直分层 C5）已记入 `D-279`，⛔ 本轮不改关卡生成 | `.team/DECISIONS.md` D-279 |
| 6 | 测试：`g11_level_data` 135 → 137 / 0；权威全量 `lead154`（`-FixedFps 60`）= 2857 / 0 / PASS / EXIT=0 | `_lead154_full.log` |

## §128 · 2026-10-24 · 房图生成器（D-280，第一步）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | `RoomType.Kind` 追加 `ELITE = 5` / `TREASURE = 6`；`is_combat()` 含精英、`is_safe()` 含宝箱房 | `scripts/data/room_type.gd` |
| 2 | 生成器：填三角 25 格位 → 每间两条边（行 g−1/g+1）→ 正反双向剪枝 → 重编号 → 分类型 | `scripts/data/room_graph.gd::generate()` |
| 3 | 剪枝后第 1 关 **15 间**（列 1/2/3/4/5 = 1/2/3/4/5），一局走 `column_count` 间 | `RoomGraph.size()` / `rooms_per_run()` |
| 4 | 类型：末列全 BOSS、倒二列全 REST、首列 COMBAT；中间列权重 战斗45/精英15/宝箱15/小游戏10/恶魔5（每列保底 ≥1 宝箱；恶魔仅第 3 列起且上一列有精英） | `scripts/data/room_graph.gd::_assign_kinds()` / `_roll_kind()` |
| 5 | `LevelDef` 新增列/行坐标与 `is_graph_level()`；空数组 ⇒ 老线性关卡逐位不变 | `scripts/data/level_def.gd::column_of_node()` |
| 6 | 玩法层**尚未**接图（`game.gd` 未动）；本步只新增生成器 + 23 项测试 | `tests/groups/g27_room_graph.gd` |
| 7 | 测试：`g27_room_graph` 23/0；权威全量 `lead155`（`-FixedFps 60`）= 2880 / 0 / PASS / EXIT=0 | `_lead155_full.log` |

## §128b · 2026-10-24 · 门的方向语义（D-281）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 方向编号 上(楼梯)=0 / 前(门)=1 / 下(隧道)=2，行偏移 −1/0/+1 | `scripts/data/room_graph.gd::EDGE_*` |
| 2 | 每间从三种方向里随机去掉一种，剩两种按 上→前→下 升序 | `scripts/data/room_graph.gd::_build_links()` |
| 3 | 方向表与边一一对应，剪枝时同步重编号 | `scripts/data/room_graph.gd::edge_kinds` / `_prune()` |
| 4 | 允许「向前」后不再是奇偶图 ⇒ 可达房间数随种子 10~21（`D-280` 的「剪完 15 间」作废） | 60 种子实测 |
| 5 | 玩法层仍只开右墙（上/下墙门待接图） | `scripts/level/game.gd::_build_walls()` |
| 6 | 测试 `g27_room_graph` 25/0；权威全量 `lead156`（`-FixedFps 60`）= 2882/0/PASS/EXIT=0 | `_lead156_full.log` |

## §129 · 2026-10-24 · 第 1 关 = 侧三角房图（D-283）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 第 1 关是 `RoomGraph` 生成图（5 列，一局走 5 间）；老 11 房线性关卡保留为 `level1_legacy`，只给测试/回退 | `scripts/data/level1.gd::get_def()` / `::legacy_def()` |
| 2 | 房图数据挂在 `LevelDef.room_column / room_row / room_edge_dirs`；`is_graph_level()` 区分两种关卡 | `scripts/data/level_def.gd` |
| 3 | 三面墙开门：上墙=楼梯、右墙=门、下墙=隧道 | `scripts/level/game.gd::_build_graph_walls()`、`RoomGraph.EDGE_*` |
| 4 | 波次按列生成（列 1~2 = 1/2 波，列 ≥3 = 3 波），不再"整关表 + 起始偏移" | `scripts/level/game.gd::_build_graph_room_waves()` |
| 5 | Boss 按 `RoomType.Kind.BOSS` 判定；精英是节点类型（可以有多个） | `scripts/level/game.gd::in_boss_room()` / `_elite_room_list()` |
| 6 | 宝箱房是独立节点类型（C2），一只怪不刷、进房即开门 | `scripts/level/game.gd::_build_treasure_room()` |
| 7 | 小地图显示走过的房间（C4）：走过的每间作为单格列前置，靠 HUD 既有变暗分支 | `scripts/level/game.gd::_visited_rooms` / `_room_map_columns()` |
| 8 | 测试缝 `debug_level_override`：非 null 时 `_layout_for_stage()` 返回它的克隆，测试组开头清空 | `scripts/level/game.gd::debug_level_override`、`tests/auto_test.gd` |
| 9 | 验收：g27 25/0、g28 14/0、g11 137/0；权威 `lead165`（`-FixedFps 60`）= 2893 / 0 / PASS / EXIT=0 | `_lead165_full.log` |

## §130 · 2026-10-24 · 第 1 关 7 列 = 5 关 + 休息 + BOSS（D-284）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 列数 = 内容关数 + 2：第 1 关 7 列（5 关 + 休息 + BOSS），第 5 关 11 列 | `scripts/data/room_graph.gd::columns_for_stage()` |
| 2 | 列数上限 11（原写死 9） | `scripts/data/room_graph.gd::MAX_COLUMNS` |
| 3 | 中心行按列数动态 = `column_count`（原固定 5） | `room_graph.gd::center_row` / `_build_cells()` / `_row_band()` |
| 4 | 剪枝会整列清空 ⇒ 生成时最多重掷 64 次直到每列都有房间 | `room_graph.gd::_all_columns_filled()` / `generate()` |
| 5 | 一局 7 间：内容 5 关（列 1~5）+ 休息（列 6）+ BOSS（列 7）；`content_rooms_per_run()` = 列数−2 | `room_graph.gd::content_rooms_per_run()` |
| 6 | Boss 三档按本图中心行判定（静态 `boss_tier_of(row, center)` / 实例 `boss_tier_at(node)`） | `room_graph.gd` |
| 7 | 第 1 关实测：49 格位填满、剪枝后 30 间可走、一局 7 间（seed 20261024） | `.team/tools/_d284_dump.log` |
| 8 | 测试：g27 27/0、g28 14/0；权威全量 `lead166`（`-FixedFps 60`）= 2895 / 0 / PASS / EXIT=0 | `_lead166_full.log` |

## §131 · 2026-10-24 · 背包左右侧槽位可分辨（D-285）

| 项 | 事实 | 锚点 |
|---|---|---|
| 1 | 左右侧判定唯一出处：`slot_left_*` ⇒ −1、`slot_right_*` ⇒ +1、其余 0 | `scripts/ui/inventory_screen.gd::side_of_slot()` |
| 2 | 角标 = 24×24 透明 `SideMark`，左下/右下 3px 三角，`MOUSE_FILTER_IGNORE` | `scripts/ui/inventory_screen.gd::class SideMark` |
| 3 | 右侧件图标水平镜像（武器 `TextureRect` 与装备 `UiKit.item_face()` 两条路） | `scripts/ui/inventory_screen.gd::_make_slot_cell()` |
| 4 | 空槽也画角标（抱怨来自空格分不出左右），中间槽不画 | 同上 |
| 5 | `UiKit.item_face()` 无 icon 时返回 `Label`（没有 `flip_h`）⇒ 必须先 `as TextureRect` | `scripts/ui/ui_kit.gd::item_face()` |
| 6 | 测试 `g07_items_inventory` 99 → 105 / 0；权威全量 `lead167`（`-FixedFps 60`）= 2901 / 0 / PASS / EXIT=0 | `_lead167_full.log` |

## §131b · 2026-10-24 · 地面武器悬停说明（D-286）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 悬停判定半径 20px，命中取最近的一把 | `game.gd::GROUND_TIP_RADIUS` |
| 2 | 说明行 = `WeaponLibrary.stat_lines()` 前 8 行（单一出处，⛔ 不另拼） | `game.gd::ground_tip_lines_at()` |
| 3 | 每帧刷新；暂停或没有玩家 ⇒ 清空 | `game.gd::_update_ground_tip()`（`_process` 内） |
| 4 | 绘制在 HUD 的状态层，半透明底板 + 首行高亮，框夹在视口内 | `hud.gd::_draw_ground_tip()` |
| 5 | 公开入口 `set_ground_tip()` / `clear_ground_tip()`，断言钩子 `ground_tip_lines()` / `ground_tip_visible()` | `hud.gd` |
| 6 | 测试 `g10_wiring_loot` 667 → 674 / 0；权威全量 `lead168`（`-FixedFps 60`）= 2908 / 0 / PASS / EXIT=0 | `_lead168_full.log` |

## §131c · 2026-10-24 · 弓蓄力下限（D-287）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 蓄力 `< 50%` 松手 = 放空：不出箭、不扣弹、不计冷却（可立刻重拉） | `scripts/components/weapon_holder.gd::_tick_charge()` |
| 2 | 阈值唯一出处 `MIN_CHARGE_RATIO = 0.5`（UI/测试禁止写 0.5 字面量做门限） | 同上常量 |
| 3 | 放空必须清 `_charging`/`_charge_weapon`/`_charge_elapsed`，且**不发** `charge_released` | 同上 |
| 4 | 蓄满循环不变：松手 `_cooldown = fire_interval - charge_time`（弓 0.05s） | 同上 |
| 5 | 连点不再更快：`<0.5` 一律零伤害，`>=0.5` 结算 `damage_for_charge(ratio)` | `scripts/data/weapon_data.gd::damage_for_charge()` |
| 6 | 测试 `g01_move_aim_shoot` 70 → 71 / 0，权威全量 `lead169` = 2909 / 0 / PASS / EXIT=0 | `_lead169_full.log` |

## §131d · 2026-10-24 · 收藏室页内排版分层（D-288）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 页面标题「收藏室」24 号 @ y=4（占到 36）；页内区块标题一律 12 号 | `scripts/ui/collection_screen.gd::_build()` |
| 2 | 「武器图鉴 · N」12 号 @ y=38，`WEAPON_ORIGIN.y = 60` | `scripts/ui/collection_screen.gd::_build_weapons()` |
| 3 | 「套装图鉴」12 号 @ `SET_ORIGIN.y = 192`，行起点 `+20`，5 行落到 y≈352 | `scripts/ui/collection_screen.gd::_build_sets()` |
| 4 | 重叠判定读 Label 的 `position.y + size.y`（字体度量），⛔ 不用常量估高度 | `tests/groups/g03_room_save_menu.gd` |
| 5 | 测试：g03 221 → 225 / 0；权威全量 `lead170`（`-FixedFps 60`）= 2913 / 0 / PASS / EXIT=0 | `_lead170_full.log` |

## §131e · 2026-10-24 · 暴击数字橙色 + 加大（D-290）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 暴击数字颜色 = `Palette.HIT_ORANGE`（#FF6B2C），不再用自造金色 | `scripts/combat/damage_number.gd::COLOR_CRIT` |
| 2 | 暴击字号 17 → 20（普通 12），外部 2× 下 40px vs 24px | `scripts/combat/damage_number.gd::FONT_SIZE_CRIT` |
| 3 | 玩家受伤仍是红色 `COLOR_PLAYER`；弱点命中沿用暴击表现 | `damage_number.gd::COLOR_PLAYER`、`scripts/combat/bullet.gd`（`shown_crit`） |
| 4 | 描边 2px、上飘 46px/s、0.62s 生命 + 尾段淡出均未改 | `damage_number.gd::LIFE / RISE_SPEED / OUTLINE` |
| 5 | 测试 | `g01_move_aim_shoot` 71 → 73 / 0；权威全量 `lead172`（`-FixedFps 60`）= 2918 / 0 / PASS / EXIT=0（`_lead172_full.log`） |

## §131f · 2026-10-24 · 套装效果在背包与悬停可见（D-291）

| 项 | 事实 | 锚点 |
|---|---|---|
| 1 | 档位文案单一出处：属性中文 + `effect_id` 人话 | `scripts/data/armor_set.gd::STAT_TEXT` / `::EFFECT_TEXT` / `::tier_text()` |
| 2 | 下一档件数 | `scripts/data/armor_set.gd::next_tier(count)` |
| 3 | 装备悬停写出「套装：名字（N 件）」+「✓ 生效档」+「下一档（再 N 件）」 | `scripts/data/equipment_data.gd::tooltip_lines(set_count, set_tier)` |
| 4 | 上下文由界面层补：`set_counts()` / `active_tiers()` | `scripts/ui/inventory_screen.gd::_set_aware_tooltip()` |
| 5 | 套装面板与悬停同源（本地两张表已删，改为转发） | `scripts/ui/inventory_screen.gd::_set_tier_text()` / `::_next_tier()` |
| 6 | 测试：g07 105 → 108 / 0；权威全量 `lead173`（`-FixedFps 60`）= 2921 / 0 / PASS / EXIT=0 | `_lead173_full.log` |

## §131g · 2026-10-24 · 装备品质底色六色（D-292）

| 项 | 事实 |
|---|---|
| 1 | 六档底色 = 灰/绿/蓝/紫/橙/红，全部取自 `Palette`：`STEEL_LIGHT` / `GOBLIN_Y_MID` / `PLAYER_MID` / `PORTAL_MID` / `HIT_GOLD` / `ENEMY_MID` —— 锚点 `scripts/data/equipment_data.gd::RARITY_COLORS` |
| 2 | 唯一出处 `EquipmentData.rarity_color()`；格子底、无图标兜底色块、拖拽预览、详情预览四处都读它，改颜色只改这张表 |
| 3 | 六档命名与倍率未动：`普通/精良/高端/史诗/传说/神话` × `1.00/1.20/1.45/1.75/2.10/2.50`（`D-62`） |
| 4 | 判据（测试钉住）：六档两两 RGB 距离 ≥ 0.35；色相覆盖灰/绿/蓝/紫/橙/红六类 —— 锚点 `tests/groups/g07_items_inventory.gd::_test_rarity_colors()` |
| 5 | 第一版两处失败：`STEEL_MID` 太蓝且离紫太近（0.32）、`HIT_ORANGE` 与神话红只差 0.28 ⇒ 换 `STEEL_LIGHT` / `HIT_GOLD` |
| 6 | 测试 `g07_items_inventory` 108 → 111 / 0；权威全量 `lead174`（`-FixedFps 60`）= 2924 / 0 / PASS / EXIT=0 —— `_lead174_full.log` |

## §131h · 2026-10-24 · 铁匠「回收」页签（D-293）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 回收价 = 商人同品质售价 × 50%，向下取整、最少 1 金 | `scripts/data/economy.gd::SELL_RATE` / `::sell_gold_for()` |
| 2 | 唯一扣物 / 加钱入口；`reason ∈ "" / invalid / missing`，失败逐位不变 | `scripts/level/game.gd::try_sell_armor()` |
| 3 | 回收清单 = 背包里的防具（已穿戴的 13 槽不在内）；界面价格走 host 助手 | `scripts/level/game.gd::bag_armors()` / `::sell_price_of()` |
| 4 | 铁匠三个页签（锻造 / 升级 / 回收），左右键三页循环；回收页**不接数字热键** | `scripts/ui/forge_screen.gd::TAB_TEXTS` / `::_build_sell_tab()` |
| 5 | 成功播 `forge_ok`、HUD 提示「回收「X」⇒ +N 金币」 | `scripts/level/game.gd::try_sell_armor()` |
| 6 | 测试 `g14_rest_forge_chest` 143 → 154 / 0；权威全量 `lead175`（`-FixedFps 60`）= 2935 / 0 / PASS / EXIT=0 | `_lead175_full.log` |

## §131i · 2026-10-24 · 哥布林王王冠 / 友方小怪（D-294）

| 项 | 事实 | 锚点 |
|---|---|---|
| 1 | 王冠 = 头盔 / 神话（rarity 5）/ `set_id = ""` / `effect_id = summon_goblin` | `EquipmentData.make_goblin_king_crown()` |
| 2 | 装备级特效字段与套装档位特效是两套；悬停会多一行「特效：…」 | `EquipmentData.effect_id` / `tooltip_lines()` / `ItemEffects.text()` |
| 3 | 小怪四变体，`collision_layer = 0` 且 `collision_mask = 0`（打不到、不被计入 `enemies_alive`），寿命 30s | `AllyGoblin` |
| 4 | 召唤门控：有特效 → 冷却 3s → 未到上限；近战挥砍也触发 | `PlayerController._maybe_summon_goblin()` / `weapons.fired` / `weapons.swing_started` |
| 5 | 五件套：上限 2 只、全属性 ×1.75（伤害 3→5、移速 ×1.75、间隔 ÷1.75） | `PlayerController.ally_cap()` / `ally_power()` / `AllyGoblin.stats()` |
| 6 | 哥布林王额外掉一顶，一局一次；走 `ItemPickup`，与 D-250 传送门流程共存 | `GameController._spawn_boss_crown()` / `_crown_dropped` |
| 7 | 测试 `g29_goblin_crown` 27/0；权威全量 `lead176`（`-FixedFps 60`）= 2962 / 0 / PASS / EXIT=0 | `_lead176_full.log` |

## §131j · 2026-10-24 · 地面提示覆盖装备 / 金币 / 材料（D-295）

| 项 | 事实 | 锚点 |
|---|---|---|
| 1 | 地面提示同时认武器与 `ItemPickup`，按最近距离取胜（半径 20px） | `GameController.ground_tip_lines_at()` |
| 2 | 金币 ⇒「金币 ×N」、材料 ⇒「材料 ×N」 | `GameController._ground_item_lines()` |
| 3 | 地面装备走 `tooltip_lines(set_count, set_tier)`，件数/档位来自 `Loadout`（与背包悬停同源） | `EquipmentData.tooltip_lines()` / `_ground_item_lines()` |
| 4 | 仍然最多 8 行；`ItemPickup.item` 在金币/材料时为 null，必须先按 `loot_kind` 分支 | `scripts/components/item_pickup.gd` |
| 5 | 测试 `g10_wiring_loot` 674 → 683 / 0；权威全量 `lead177`（`-FixedFps 60`）= 2968 / 0 / PASS / EXIT=0 | `_lead177_full.log` |

## §131k · 2026-10-24 · 宝箱复位点下移到换房（D-296）

| 项 | 事实 | 锚点 |
|---|---|---|
| 1 | `chest_opened` / `_chest_node` 在 `_clear_room()` 里复位 ⇒ 每间房都能开一次 | `scripts/level/game.gd::_clear_room()` |
| 2 | `_start_run()` 的那条复位保留（"没进过房就结束一局"的兜底） | `scripts/level/game.gd::_start_run()` |
| 3 | 同一间房内开过再交互仍被拒（每房一次，防刷） | `try_open_chest()` / `open_chest()` |
| 4 | 休息层奖励箱行为不变（一局只进一次休息层） | `_build_rest_room()` / `_spawn_interactables()` |
| 5 | 测试 `g16_minigame_event` 55 → 57 / 0；权威全量 `lead178`（`-FixedFps 60`）= 2970 / 0 / PASS / EXIT=0 | `_lead178_full.log` |

## §131l · 2026-10-24 · 宝箱按角色特质随机发武器（D-297）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 宝箱武器池 = 本关掉落池 → 剔 `cannot_wield()` → 剔已有 | `scripts/level/game.gd::_random_usable_weapon_id()` |
| 2 | `try_open_chest()` 无参（不再有 `choice_kind`） | `scripts/level/game.gd::try_open_chest()` |
| 3 | 界面单按钮 `OpenButton`，无 `Choice0/Choice1` | `scripts/ui/reward_screen.gd::_build()` |
| 4 | 武士池里没有远程/法术；法师法杖可用（`has_mana`） | `CharacterData.cannot_wield()` |
| 5 | 兜底：折算金币分支仍在（池子空/角色中途变化） | `scripts/level/game.gd::try_open_chest()` |
| 6 | 测试 g23 10/0、g14 154/0、g16 55/0；全量 `lead179` 2973/0 | `_lead179_full.log` |

## §131m · 2026-10-24 · 祈愿页环绕布局（D-298）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 祈愿页与装备页共用同一张 5×5 外圈几何，坐标从 `SLOT_CELL` 推 | `scripts/ui/inventory_screen.gd::_build_wish()` / `::_make_wish_cell()` |
| 2 | 每格一个透明按钮 `Wish%d`（兼测试句柄），点一次切换该槽 | `::_make_wish_cell()` |
| 3 | 已选 = 2px 金边 + 右上金点；左右侧额外画外缘亮条 | `_make_wish_cell()` |
| 4 | 未解锁（13 部位未满）⇒ 格 α0.40 + 按钮禁用 + 提示当前进度 | `_build_wish()` |
| 5 | 选第 5 个 ⇒ `_message` 提示"最多 4 个"，不静默 | `_build_wish()` |
| 6 | 面板底色必须 `Panel.new()` + `add_theme_stylebox_override("panel", UiKit.panel(...))`（`add_rect()` 只吃 `Control`） | `UiKit.panel()` |
| 7 | 测试 `g07_items_inventory` 108 → 114 / 0；权威全量 `lead180` = 2976 / 0 / PASS / EXIT=0 | `_lead180_full.log` |

## §131n · 2026-10-24 · 背包空格子写槽位名（D-299）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 空槽（无武器/无装备）在格子中央写两字部位名，`Palette.TERRAIN_LIGHT`、居中、`y=6` | `scripts/ui/inventory_screen.gd::_make_slot_cell()` |
| 2 | 文字唯一出处 `SlotIds.label_for()`，⛔ 不硬编码部位名 | `scripts/data/slot_ids.gd::label_for()` |
| 3 | 节点名 `SlotName`（测试句柄）；有装备/武器/消耗品时该节点不存在 | 同上 |
| 4 | 消耗品槽：`held_count > 0` 时视为非空（底下还有 3 个容量小格 `D-47`） | 同上 |
| 5 | 与 `D-285` 角标互补：角标分左右、文字标部位 | `SideMark`（`D-285`） |
| 6 | 测试 `g07_items_inventory` 114 → 117 / 0；权威全量 `lead181`（`-FixedFps 60`）= 2979 / 0 / PASS / EXIT=0 | `_lead181_full.log` |

## §131o · 2026-10-24 · 套装面板一档一行（D-303）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 套装面板不再用单行拼接（会被 296px 裁掉），改为头行 + 每档一行 | `scripts/ui/inventory_screen.gd::_build_set_progress()` |
| 2 | 头行 = `名字：N 件 · 已生效 M 件套` | 同上 |
| 3 | 已生效档 `✓ M 件套：<效果>`（`PLAYER_HILIGHT`）；下一档 `N 件套：<效果>（再 X 件）`（`TERRAIN_LIGHT`） | `ArmorSet.tier_text()` / `next_tier()`（`D-291` 单一出处） |
| 4 | `PANEL_ROWS` 仍是上限；行不够时整块丢弃后面的套装，⛔ 不写半截 | `_build_set_progress()` |
| 5 | 测试 `g10_wiring_loot` 683 → 684 / 0；权威全量 `lead183` = 2980 / 0 / PASS / EXIT=0 | `_lead183_full.log` |

## §131p · 2026-10-24 · 武器技能 / 升级链 / 铁匠限制 / DoT 角标（D-302）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 三把初始武器各带一个 10 秒冷却的次要开火技能：`burst3`（奥术发射器）/ `charge_dash`（训练木剑）/ `orb_ring`（木制法杖） | `scripts/data/weapon_library.gd`、`PlayerController.try_use_weapon_skill()` |
| 2 | 升级链：`arcane_launcher → arcane_gauntlet`、`training_wood → katana`、`wooden_staff → gem_staff`；铁匠升满当场换形态 | `scripts/level/game.gd::try_upgrade_weapon()` |
| 3 | 铁匠只接受 `forge_upgradable` 的武器，其余 `reason = "forbidden"` | 同上 |
| 4 | `katana` 仍是 `all_ids` 成员（数量 20 未变），但暴击倍率 3.0（+50% 暴击伤害） | `scripts/data/weapon_library.gd::_katana()` |
| 5 | 木制法杖 `homing_delay = 0.5`：起飞半秒后才开始追踪 | `scripts/combat/bullet.gd::_steer_homing()` |
| 6 | 持续伤害在受害者头顶显示小绿点 + 每跳数值 | `scripts/combat/dot_badge.gd`、`dot_source.gd` |
| 7 | 奥术手套的三环为金色（`use_gold`），触发即给 5 秒攻速/移速 +25% | `scripts/combat/arcane_ring.gd`、`PlayerController._gauntlet_left` |
| 8 | 测试：g14 155/0、g24 44/0；权威全量 `lead185` = 2982/0/PASS/EXIT=0 | `_lead185_full.log` |

## §131q · 2026-10-24 · 武器技能冷却在武器环外圈（D-304）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 武器技能总冷却只从角色侧取，HUD 不自算 | `scripts/actors/player.gd::weapon_skill_cd_total()` |
| 2 | 每帧比例 = 剩左 / 总量，夹 0..1；无技能 ⇒ 0 | `scripts/ui/hud.gd::_skill_cd_ratio` |
| 3 | 弧画在 `WEAPON_RING_R + 4.0` 外圈，金色、宽 3，从 12 点顺时针 | `scripts/ui/hud.gd::_draw_weapon_skill_cd()` |
| 4 | 先铺 alpha 0.55 底弧再画金弧（不留缺口） | 同上 |
| 5 | 手持贴图集合 20 → 22：多出奥术手套 / 宝石法杖（升级链产物，不进 `all_ids`） | `scripts/actors/player.gd::HELD_TEXTURE_CANDIDATES` |
| 6 | 测试：`g10` 683→689 / 0、`g06` 404 / 0、权威全量 `lead187` = 2987 / 0 / PASS / EXIT=0 | `_lead187_full.log` |

## §131r · 2026-10-24 · 祭祀法杖毒雾喷枪 + 回血法阵（D-305）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 祭祀法杖 = 全自动短射程喷枪（0.06s/发、弹命 0.20s、散布 16°、单发 1 伤） | `scripts/data/weapon_library.gd::_goblin_shaman_staff()` |
| 2 | 毒是武器数据：`poison_dps = 3` / `poison_ticks = 3` | `scripts/data/weapon_data.gd` |
| 3 | 叠层 = 轮转 key `poison_stack_%d`（6 层上限）+ 受害者 meta `poison_last_ms` 闸门（500ms） | `scripts/actors/player.gd::_on_weapon_hit()` |
| 4 | 右键回血法阵：半径 48 / 3s / 圈内 3 HP/s / CD 20s | `scripts/actors/player.gd::_cast_heal_circle()`、`scripts/combat/heal_circle.gd` |
| 5 | 法阵挂在 `entities` 下（换房自动清），回血只走 `Health.heal()` | `scripts/combat/heal_circle.gd::_process()` |
| 6 | 测试：`g10_wiring_loot` +6；权威全量 `lead189` = 2999 / 0 / PASS / EXIT=0 | `_lead189_full.log` |

## §131s · 2026-10-24 · 法杖弹速由慢到快（D-306）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | `WeaponData.bullet_accel`（px/s²），木制/宝石法杖 520 | `scripts/data/weapon_data.gd`、`scripts/data/weapon_library.gd` |
| 2 | 子弹每帧 `speed += bullet_accel * delta`，位移用加速后的 speed | `scripts/combat/bullet.gd::_physics_process()` |
| 3 | 由 `BulletSpawner` 从武器拷贝，敌人子弹不设 ⇒ 0 | `scripts/combat/bullet_spawner.gd` |

## §131t · 2026-10-24 · 非战斗房密度 / 小地图宝箱与小游戏记号（D-307）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 权重：战斗 60 / 精英 15 / 宝箱 12 / 小游戏 8 / 恶魔 5 | `scripts/data/room_graph.gd::WEIGHT_*` |
| 2 | 整关非战斗房（宝箱/小游戏/恶魔）最多 **2** 间，超出退回战斗 | `scripts/data/room_graph.gd::_cap_non_combat()` |
| 3 | 宝箱保底改为**整关 ≥1**（原按中间列各保底 1 个） | `scripts/data/room_graph.gd::_assign_kinds()` |
| 4 | 小地图颜色：宝箱金 `(0.95,0.82,0.35)`、精英偏暖灰；小游戏亮蓝不变 | `scripts/ui/hud.gd::room_kind_color()` |
| 5 | 小地图记号：小游戏 = 红色 777 三段横杠、宝箱 = 箱子轮廓 + 金色锁扣 | `scripts/ui/hud.gd::_draw_room_mark()` |
| 6 | 测试：`g27_room_graph` 28 / 0、`g28_live_graph` 14 / 0、`lead189` 2999 / 0 | `_lead189_full.log` |

## §131u · 2026-10-24 · 祭祀法杖专属弹道/喷雾音/毒 0.5s + 法杖弹速砍半（D-309）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 祭祀法杖有专属弹道贴图（16×16 绿色圆球堆）与专属开火音 `spray` | `assets/sprites/spr_shaman_mist.png`、`assets/audio/sfx/spray.wav`；`WeaponData.bullet_texture` / `fire_sfx` |
| 2 | 开火音不再是硬编码 `&"fire"`：读 `WeaponData.fire_sfx`，空值退回 `fire` | `scripts/components/weapon_holder.gd` |
| 3 | 毒伤支持 0.5/s：`poison_frac` 走 `DotSource.damage_frac_per_tick` 分数池；整数通道 `poison_dps` 保持 0 | `scripts/data/weapon_data.gd`、`scripts/actors/player.gd::_on_weapon_hit()` |
| 4 | 祭祀法杖射程加长：`bullet_lifetime` 0.20 → 0.34 | `scripts/data/weapon_library.gd::_goblin_shaman_staff()` |
| 5 | 木制/宝石法杖起手弹速 360 → 180（加速度 520 不变） | `scripts/data/weapon_library.gd` |
| 6 | 测试：`g10_wiring_loot` 703 / 0、`g09_shop_boss_waves` 199 / 0、权威全量 `lead191`（`-FixedFps 60`）= 3001 / 0 / PASS / EXIT=0 | `_lead191_full.log` |

## §131v · 2026-10-24 · 祭祀法杖毒伤 1/s（D-310）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 祭祀法杖毒走整数通道：`poison_dps = 1`、`poison_frac = 0.0`、`poison_ticks = 3` | `scripts/data/weapon_library.gd::_goblin_shaman_staff()` |
| 2 | 叠层仍为每 0.5s 一层、最多 6 层 ⇒ 单层 3 点总伤、满层 6 HP/s | `scripts/actors/player.gd::_on_weapon_hit()` |
| 3 | 每跳正好 1 点 ⇒ `D-302` 的头顶角标每跳都显示数字（0.5/s 时会 0/1 交替，看着像没生效） | `scripts/combat/dot_badge.gd` |
| 4 | `poison_frac` 字段保留但祭祀法杖不用（留给以后真正低于 1 点/跳的毒） | `scripts/data/weapon_data.gd` |
| 5 | 测试：`g10_wiring_loot` 703 / 0；权威全量 `lead192`（`-FixedFps 60`）= 3001 / 0 / PASS / EXIT=0 | `_lead192_full.log` |

## §131w · 2026-10-24 · 祭祀法杖扇面/射程/减速 + 叠层 1s×5（D-312）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 扇面 26°、弹命 0.46s、击退 0 | `scripts/data/weapon_library.gd::_goblin_shaman_staff()` |
| 2 | 叠层 1s 一层、上限 5（满层 5 HP/s） | `scripts/actors/player.gd` `POISON_STACK_GAP_MS` / `POISON_STACK_SLOTS` |
| 3 | 命中不击退、施加 25% 减速 1s | `scripts/actors/player.gd::_on_weapon_hit()` |
| 4 | 减速状态在敌人基类：`slow_left` / `slow_percent` / `apply_slow()` / `speed_scale()`，每帧衰减 | `scripts/actors/enemy_base.gd` |
| 5 | 移速与出手间隔都乘 `speed_scale()` | `enemy_base.gd` 巡逻/追击 `_move()`、`enemy_melee.gd` / `enemy_ranged.gd` 的 `_cooldown = attack_cooldown / maxf(0.1, speed_scale())` |
| 6 | 跳字按附近已有数量左右交替错开 | `scripts/combat/damage_number.gd::spawn()` |
| 7 | 测试 `_test_shaman_slow_and_crowd()` 7 项；g10 717/0、g08 73/0、全量 `lead193` 3015/0/PASS/EXIT=0 | `_lead193_full.log` |

## §131x · 2026-10-25 · 祭祀法杖锥形毒雾（D-313）

| 项 | 事实 | 锚点 |
|---|---|---|
| 1 | 祭祀法杖不发弹丸，改为面前扇形持续结算（半径 150 / 张角 ±26° / 0.25s 一跳） | `scripts/data/weapon_library.gd::_goblin_shaman_staff()` |
| 2 | 扇形几何与结算在独立节点里，`boxes_in_cone()` 纯几何可直接单测 | `scripts/combat/mist_cone.gd` |
| 3 | 开火路径在近战/蓄力/`_shot_at` **之前**分流；起停、跟随、续播音效在 `_tick_mist()` | `scripts/components/weapon_holder.gd::tick()` / `::_tick_mist()` |
| 4 | 毒雾伤害走 DOT 通道（不击退/不暴击/不触发命中链） | `MistCone._tick_damage()` |
| 5 | 附毒与减速仍只在玩家侧一处实现 | `scripts/actors/player.gd::_on_weapon_hit()` |
| 6 | 叠毒节奏 **2s 一层、最多 3 层** | `PlayerController.POISON_STACK_GAP_MS` / `POISON_STACK_SLOTS` |
| 7 | 测试：g10 717→720/0；权威全量 `lead194`（`-FixedFps 60`）= 3018/0/PASS/EXIT=0 | `_lead194_full.log` |

## §131y · 2026-10-25 · 祭祀法杖喷火视觉 + 毒 0.25/s（D-313c）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 喷流"动"起来 = 每帧重画（不是只在结算时） | `scripts/combat/mist_cone.gd::_physics_process()` |
| 2 | 三层结构：底雾（近浓远淡 14 段）+ 枪口亮核（`sin(_time×26)` 抖）+ 5 lane × 7 雾团外冲 | `scripts/combat/mist_cone.gd::_draw()` |
| 3 | 全部 `_time` 驱动、确定性；⛔ 不用 rng（每帧重画会闪） | 同上 |
| 4 | 毒改小数池：`poison_dps = 0` / `poison_frac = 0.25`（每层 0.25 HP/s，满 3 层 0.75） | `scripts/data/weapon_library.gd::_goblin_shaman_staff()` |
| 5 | 断言同步：`poison_dps == 0 and poison_frac ≈ 0.25 and ticks == 3` | `tests/groups/g10_wiring_loot.gd::_test_shaman_slow_and_crowd()` |
| 6 | `g10` 720 / 0；权威全量 `lead196`（`-FixedFps 60`）= 3018 / 0 / PASS / EXIT=0 | `_lead196_full.log` |

## §131z · 2026-10-25 · 毒雾"只有圆"（D-313d）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 毒雾视觉里**没有任何多边形**，全由 `draw_circle` 组成 | `scripts/combat/mist_cone.gd::_draw()` |
| 2 | 喷流 9 lane × 14 团（相位错开外冲 + 横向正弦摆动） | 同上 |
| 3 | 每团两层（亮层 `GOBLIN_Y_HI` + `0.45×` 暗芯 `GOBLIN_Y_MID`）做厚度 | 同上 |
| 4 | 枪口 12 个小圆代替亮锥，亮度 `sin(_time×26)` 抖 | 同上 |
| 5 | 仍每帧重画 + 确定性（⛔ rng） | `scripts/combat/mist_cone.gd::_physics_process()` |
| 6 | `g10` 720 / 0；权威全量 `lead197`（`-FixedFps 60`）= 3018 / 0 / PASS / EXIT=0 | `_lead197_full.log` |

## §131aa · 2026-10-25 · 法师雷击特效贴图（D-314）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 雷击主干是贴图 `fx_lightning_bolt.png` 32×64（白芯 + 浅蓝 + 蓝辉光 + 3 条分叉） | `assets/sprites/fx_lightning_bolt.png` |
| 2 | 落点爆点是贴图 `fx_lightning_impact.png` 32×32（椭圆环 + 白核 + 8 尖刺） | `assets/sprites/fx_lightning_impact.png` |
| 3 | 绘制：按 a→b 旋转 + 纵向 `length / 64` 拉伸 + 落点 `14+8t` 放大淡出 | `scripts/components/lightning_skill.gd::_draw()` |
| 4 | 判定不变：仍是 `cast_at_nearest()` 一发 `apply_damage(8, ..., EXPLOSION)`，`FLASH_TIME 0.22` | `scripts/components/lightning_skill.gd::cast_at_nearest()` |
| 5 | 白芯折线保留（贴图是直的可它有分叉，两者叠加才像电弧） | `_bolts` + `draw_polyline` |
| 6 | 测试 `g24_mage` 44 → 49 / 0；权威全量 `lead199`（`-FixedFps 60`）= 3023 / 0 / PASS / EXIT=0 | `_lead199_full.log` |

## §131ab · 2026-10-25 · 雷击射程 220 + 技能失败提示（D-314b）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 雷击最大半径 220（原 420 = 半屏） | `scripts/components/lightning_skill.gd::RANGE` |
| 2 | 射程区间由测试钉住（120~240），⛔ 不要钉死 220 | `tests/groups/g24_mage.gd::_test_lightning_fx()` |
| 3 | 技能失败三因各有一句提示（法力不足 / 附近没目标 / 冷却中） | `scripts/actors/player.gd::pending_skill_msg`、`use_active_skill()` |
| 4 | 提示由 `_process` 转成 1.4s HUD 消息，读后清空 | `scripts/level/game.gd::_process` |
| 5 | 雷击闪现已 0.30s（原 0.22s） | `scripts/components/lightning_skill.gd::FLASH_TIME` |
| 6 | 测试 g24 50/0；权威全量 `lead201`（`-FixedFps 60`）= 3024 / 0 / PASS / EXIT=0 | `_lead201_full.log` |

## §131ac · 2026-10-25 · 雷击坐标系修复（D-314b）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | `_a`/`_b` 是全局坐标，节点是玩家的子节点 ⇒ 必须 `top_level = true` | `scripts/components/lightning_skill.gd::setup()` |
| 2 | `position = Vector2.ZERO` 同时设，确保全局坐标不被自身偏移 | 同上 |
| 3 | 去掉 `top_level` 的后果：整条雷叠加一次玩家坐标，画到屏幕外（表现为"没有特效"） | — |
| 4 | 测试钉源码含 `top_level = true` | `tests/groups/g24_mage.gd::_test_lightning_fx()` |
| 5 | 测试 g24 51/0；权威全量 `lead202`（`-FixedFps 60`）= 3025 / 0 / PASS / EXIT=0 | `_lead202_full.log` |

## §131ad · 2026-10-25 · Windows 试玩包（D-314c）

| # | 事实 | 锚点/数字 |
|---|---|---|
| 1 | 出包命令：`--import` → `--export-release "Windows Demo" "D:\Project\Gameuild\RogueSide-demo.exe"` | `export_presets.cfg`（preset `Windows Demo`，`embed_pck=true`） |
| 2 | 产物 1：单文件 exe | 117.9 MB |
| 3 | 产物 2：zip（exe + README.txt） | 49.3 MB |
| 4 | 冒烟：`--headless --quit-after 180` | EXIT=0，SCRIPT ERROR 0 / Parse Error 0 |
| 5 | 新资源真进包（exe 内字符串抽查各 4 命中） | `fx_lightning_bolt.png` / `spr_shaman_mist.png` / `loot_mat_scrap.png` / `spray.wav` |
| 6 | 模板位置（已存在，无需重下） | `%APPDATA%\Godot\export_templates.7.2.stable\windows_release_x86_64.exe` |

踩坑：**新增贴图/音频后必须先 `--import` 再导出**——`.godot` 里没有 import 记录的资源不会被打进 pck，表现为"新内容在 exe 里不存在但编辑器里好好的"。

## §131ae · 2026-10-25 · ✅ 待办已开工结案（原 ⏸ 两条见下）

用户 2026-10-25 口述两条，明确说「明天再说，先记着等我叫你开始」⇒ **未开工，⛔ 不要自动动手**。

| # | 需求（原话要点） | 现状 / 落点 | 备注 |
|---|---|---|---|
| 1 | ✅ **初始武器只给主武器，不给副武器** | 已完成（`D-315`）：`prototype_second_weapon` 默认 `""`，槽 1 开局为空 | 测试已改：g02 断言"副手为空 + 自己装才能切"；g10 自己 `equip(1, smg)`。见 §131af |
| 2 | ✅ **Boss 血量再提高一些** | 已完成（`D-315`）：`BOSS_HEALTH_MULT` 12 → **16**（满血 96，+33%） | 用户只说"再高一点"，按 +33% 取；再调改一个常量。见 §131af |

开工前先读本节，改完把本节两条删掉/标 ✅，并按惯例落 `D-xxx`。

## §131af · 2026-10-25 · 第二武器槽开局为空 + Boss 血量 96（D-315）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 开局只给主武器：槽 0 = `CharacterData.base_weapon_id`（`D-252` 必然有），**槽 1 为空** | `scripts/level/game.gd:259`（`prototype_second_weapon = ""`）、`::_equip_prototype_weapons()` |
| 2 | Boss 满血 6 × 16 = **96** | `scripts/level/game.gd:3242` `BOSS_HEALTH_MULT = 16`；应用点 `game.gd:3643` |
| 3 | 规格守门常量同步为 16（⛔ 不许读实现常量，否则失去守门作用） | `tests/groups/g11_level_data.gd:21` `BOSS_HEALTH_MULT_SPEC` |
| 4 | 切枪测试改成"副手为空 ⇒ swap 失败；自己装上 ⇒ swap 成功" | `tests/groups/g02_character_dash.gd::_test_prototype_loadout()` |
| 5 | "两槽都免费装满"用例自己 `equip(1, smg)`，不依赖原型便利 | `tests/groups/g10_wiring_loot.gd` |
| 6 | 验收：g02 23/0、g10 720/0、g11 137/0、g13 211/0；权威全量 `lead204`（`-FixedFps 60`）= 3026 / 0 / PASS / EXIT=0 | `.team/tools/_lead204_full.log` |

## §131ag · 2026-10-25 · 锻造页环形布局 + 右侧详情（D-319）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 可锻造条目清单（当前 13 个防具槽，每条带 `kind` 供扩展） | `scripts/data/forge_library.gd::entries()` |
| 2 | 单部位预览（名字/属性行/消耗），界面唯一预览来源 | `scripts/data/forge_library.gd::plan_for()` |
| 3 | 13 格坐标只从背包几何推（误差 ≤1px） | `scripts/ui/forge_screen.gd::_build_slot_button()` |
| 4 | 右侧详情 `ForgeDetail` / 标题 `ForgeDetailTitle` / 行 `ForgeDetailLine%d` / `ForgeButton` | `scripts/ui/forge_screen.gd::_build_forge_detail()` |
| 5 | 点格 = 选中；下单只经 `ForgeButton`；数字键 = 选中 | `scripts/ui/forge_screen.gd::_on_slot_selected()` / `::_on_forge_pressed()` |
| 6 | 测试 9 项（含坐标对齐、未选禁用、预览文案） | `tests/groups/g14_rest_forge_chest.gd::_test_forge_ring_ui()` |
| 7 | g14 164/0；权威全量 `lead209` 3046/0/PASS/EXIT=0 | `.team/tools/_lead209_full.log` |

## §131ah · 2026-10-25 · 内脏发射器 + 老虎机五符号（D-321 / D-322）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 内脏发射器：6 颗 × 6 伤 / 弹匣 7 / 一次扳机扣 1 发 / 穿透 1 / 倾泻射程 ×2 / CD 6s | `scripts/data/weapon_library.gd::_viscera_launcher()` |
| 2 | 穿透：`pierce_left` 递减 + `_pierced` 去重，额度用完才 `_spend()` | `scripts/combat/bullet.gd::_on_area_entered()` |
| 3 | 倾泻：`while current_ammo > 0` 反复 `_fire_gun(..., lifetime_mult)`，每发同源结算 | `scripts/components/weapon_holder.gd::dump_magazine()` |
| 4 | 后坐力并入移动目标（与 lunge 同通道），`DUMP_RECOIL_SPEED 380` / 衰减 1400 | `scripts/actors/player.gd::_physics_process()` |
| 5 | 老虎机：五符号均匀、三同才中、`payout = floor(bet × mult)`；`symbols/mult/payout` 进 `last_slot_result` | `scripts/level/game.gd::play_slot_machine()` |
| 6 | 符号美术静态共享（转轮 k=1 / 图例 k=0.42），右侧 `Legend` 五行赔率 | `scripts/ui/slot_screen.gd::draw_symbol()` / `::Legend` |
| 7 | 计数：`all_ids` 22→23、手持贴图 24→25；g10 738/0、g16 57/0；权威全量 `lead212` 3057/0/PASS/EXIT=0 | `_lead212_full.log` |

## §131ai · 2026-10-25 · 自动换弹 / 射击窗口 / 拾取圈（D-323）

| 项 | 事实与锚点 |
| --- | --- |
| 1 | 弹匣打空 ⇒ 自动 `_start_reload()`：`scripts/components/weapon_holder.gd::tick()` |
| 2 | 判定条件 `current_ammo_of_current() < maxi(1, aw.ammo_per_shot)` 且 `uses_magazine()` ⇒ 近战/激光不受影响 |
| 3 | `in_shooting_window()` 不再含 `reload_progress()`：`scripts/actors/player.gd::in_shooting_window()` |
| 4 | 拾取圈已删：`scripts/components/item_pickup.gd::_draw()`、`scripts/components/weapon_pickup.gd::_draw()`（`pickup_radius` 仍作判定半径） |
| 5 | 验收：`g10_wiring_loot` 738 / 0、`g24_mage` 51 / 0、权威全量 `lead213`（`-FixedFps 60`）= 3061 / 0 / PASS / EXIT=0（`_lead213_full.log`） |

## §131aj · 2026-10-25 · 武器技能冷却按槽位（D-324）

| 项 | 事实与锚点 |
| --- | --- |
| 1 | 冷却数组 `var _skill_cd: Array[float] = [0.0, 0.0]`：`scripts/actors/player.gd` |
| 2 | 写入只经 `_arm_skill_cd()`（8 个技能分支共用）；读取经 `skill_cd_left()` / `skill_cd_left_at(slot)` |
| 3 | 槽位取自 `weapons.current_slot`；`weapons == null` / 越界一律当 0 |
| 4 | 测试入口 `debug_set_skill_cd()`；`g10_wiring_loot` 738 → 742 / 0 |
| 5 | 权威全量 `lead213`（`-FixedFps 60`）= 3061 / 0 / PASS / EXIT=0（`_lead213_full.log`） |

## §131ak · 2026-10-25 · 索敌失败不进 CD / 开发模式升级产物 / 法球环初速（D-325）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | `bandage_bind` 索敌失败 ⇒ 不施放、不进冷却、退回技能法力 | `scripts/actors/player.gd::try_use_weapon_skill()` |
| 2 | 升级链产物清单 + 开发模式武器全集 | `scripts/data/weapon_library.gd::upgrade_only_ids()` / `::dev_ids()` |
| 3 | 开发者模式摆 25 把（23 + 2） | `scripts/level/game.gd::_spawn_dev_pickups()` |
| 4 | 法球环初始弹速 = 常规 / 8（`ORB_RING_SPEED_DIV = 8.0`），加速度不变 | `scripts/components/weapon_holder.gd::fire_orb_ring()` |
| 5 | 数量断言改用 `dev_ids()`（三处） | `tests/groups/g05_pause_dev_cam.gd` / `g06_anim_terrain.gd` / `g08_enemy_types.gd` |
| 6 | 测试 742 → 749 / 0；`lead216` = 3068 / 0 / PASS / EXIT=0 | `.team/tools/_lead216_full.log` |

## §131al · 2026-10-25 · 法球环「成圈 → 停 → 飞出」（D-326）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 法球出生即进入悬停：`hold_left = 0.35`、`hold_center = origin`、`hold_offset = dir * 34` | `scripts/components/weapon_holder.gd::fire_orb_ring()` |
| 2 | 悬停期间位置钉在环上、不移动、不追踪、**不计寿命** | `scripts/combat/bullet.gd::_physics_process()` |
| 3 | 圈半径 34px、悬停 0.35s 是常量（`ORB_RING_RADIUS` / `ORB_RING_HOLD`） | `scripts/components/weapon_holder.gd` |
| 4 | 起飞后仍走 `D-325` 的 1/8 初速 + 武器 `bullet_accel` | 同上 |
| 5 | 测试覆盖"放出 / 停住 / 飞出"三段 | `tests/groups/g10_wiring_loot.gd::_test_orb_ring_hold()` |
| 6 | `g10_wiring_loot` 752 / 0；权威全量 `lead217` 3071 / 0 / PASS / EXIT=0 | `_lead217_full.log` |

## §131am · 2026-10-25 · 奥术手套钩子 + 三连发逐颗（D-327）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | `WeaponData.arcane_combo: bool`（默 false）：奥术发射器 / 手套 = true，玩家据此挂秘术能量钩子 | `scripts/data/weapon_data.gd`、`scripts/data/weapon_library.gd::_arcane_launcher()` |
| 2 | 钩子判据改成 `w_now.arcane_combo`（旧写法按 `id == "arcane_launcher"`，升级后整条掉线） | `scripts/actors/player.gd::_apply_loadout_stats()` |
| 3 | 金色三环 / 手套 buff 改判 `vfx_gold`，代码里不再出现 `"arcane_gauntlet"` 字面量 | `scripts/actors/player.gd::_arcane_show()` |
| 4 | 连发队列：第 1 颗当场、其余 `BURST_INTERVAL = 0.055s` 逐颗；每颗同一条 `BulletSpawner.spawn` | `scripts/components/weapon_holder.gd::_begin_burst()` / `::_advance_burst()` |
| 5 | 一次扳机仍只扣 1 发弹、只发一次 `fired`；换枪 / 换局 / 新开局清队列与 `burst_shots` | 同上（`equip/select/try_swap/reset/setup`） |
| 6 | 测试：手套钩子 / 金色双环 / 第 3 击 buff / 连发扣弹 / 逐颗 / 队列清空，共 +7 条 | `tests/groups/g10_wiring_loot.gd::_test_arcane_launcher()` |

## §131an · 2026-10-25 · 法球环松手朝最近敌人（D-328）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 悬停 `hold_left` 归零那一帧调用 `_snap_to_nearest_enemy()`（只做一次） | `scripts/combat/bullet.gd::_physics_process()` |
| 2 | snap 取 `group("enemies")` 里跳过不可索敌后**最近**的一个；无敌人保持原方向 | `scripts/combat/bullet.gd::_snap_to_nearest_enemy()` |
| 3 | snap 不受 `homing_delay` 限制、不限 `homing_range`；之后照常 `_steer_homing()` + `bullet_accel` | 同上 |
| 4 | 测试：清场 → 一个唯一靶子 → 松手后法球方向点积 > 0.9；保留「停住 / 飞出」 | `tests/groups/g10_wiring_loot.gd::_test_orb_ring_hold()` |
| 5 | `g10_wiring_loot` 752 → 760 / 0；权威全量 `lead219`（`-FixedFps 60`）= 3079 / 0 / PASS / EXIT=0 | `_lead219_full.log` |

## §131ao · 2026-10-25 · Windows 试玩包重打（D-329）

| # | 事实 | 锚点 / 数字 |
| --- | --- | --- |
| 1 | 流程：`--import` → `--export-release "Windows Demo"` → `--headless --quit-after 180` 冒烟 → README → zip | `INTERFACE §100` |
| 2 | exe：123,685,040 B（≈118.0 MB），sha256 前 16 位 `687b144192f7ab56` | `build/RogueSide-demo.exe` |
| 3 | zip：51,674,931 B（exe + README，2 项） | `build/RogueSide-demo-win64.zip` |
| 4 | 冒烟 EXIT=0、SCRIPT ERROR 0、Parse Error 0 | `_d328_smoke.log` |
| 5 | 进包抽查：新增 6 个素材 + 2 个旧素材，每个命中 4 次 | `_d328_export.log` / 见 D-329 |
| 6 | README 更新：日期、武器 23 把（+2 升级形态）、自动换弹、逐颗连发、法球环新行为 | `build/README.txt` |
| 7 | 踩坑修复：`freeze-run.ps1` 强制 UTF-8，避免 bash→pwsh 下日志乱码导致假 NOT GREEN | `.team/tools/freeze-run.ps1` 顶部 |

## §131ap · 2026-10-25 · 所有武器弹体专属贴图（D-330）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 新增 14 张弹体贴图（子弹 12×12、箭 16×8），生成脚本入库可复现 | `.team/tools/gen_bullets.py`、`assets/sprites/spr_bullet_*.png` |
| 2 | 玩家武器贴图的**唯一出处** = `BULLET_TEXTURES`（16 条：14 新 + 木乃伊绷带 + 祭祀 mist） | `scripts/data/weapon_library.gd` |
| 3 | `create()` 统一下发 `w.bullet_texture`；工厂里两处旧 `load()` 已删 | 同上 |
| 4 | 15 把远程武器（`dev_ids()`，含奥术手套 / 宝石法杖）贴图两两不同；近战仍为空 | 同上 |
| 5 | 木制 / 宝石法杖各一张法球图；内脏发射器血肉弹 | `spr_bullet_wooden_staff.png` / `spr_bullet_gem_staff.png` / `spr_bullet_viscera_launcher.png` |
| 6 | 测试：g09 199→201/0、g10 760→761/0；权威全量 `lead220`（`-FixedFps 60`）= 3082 / 0 / PASS / EXIT=0 | `_lead220_full.log` |
| 7 | 出包：exe 123,694,632 B（sha256 前 16 位 `63463899b486cb3a`）、zip 51,677,808 B；冒烟 EXIT=0 / SCRIPT ERROR 0 / Parse Error 0 | `_d330_smoke.log` |

## §131aq · 2026-10-25 · 每把武器独有攻击音效（D-332）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 25 把武器 25 个攻击音效 key：`pistol`→`fire`、祭祀→`spray`，其余 23 把各一个 `fire_*` / `melee_*` | `scripts/data/weapon_library.gd::ATTACK_SFX` |
| 2 | 唯一出处：`create()` 按 `w.is_melee()` 分流写 `melee_sfx` / `fire_sfx`；工厂里不再有音效字面量 | `scripts/data/weapon_library.gd::create()` |
| 3 | 新字段 `WeaponData.melee_sfx`（默认 `melee`）；近战起手音改读它 | `scripts/data/weapon_data.gd`、`scripts/components/weapon_holder.gd::_begin_swing()` |
| 4 | 23 个新 wav：44100 / 单声道 / 16-bit、0.10~0.36s、峰值 −3.6 dBFS、无静音头 | `assets/audio/sfx/fire_*.wav`、`melee_*.wav` |
| 5 | 生成脚本可复现（Pillow 同款思路：程序合成入库） | `.team/tools/gen_attack_sfx.py` |
| 6 | 测试：g09 201 → 204 / 0（+3：手枪 key / 25 把文件齐全 / 25 个 key 两两不同） | `tests/groups/g09_shop_boss_waves.gd::_test_sfx_and_arrow()` |
| 7 | 权威全量 `lead221`（`-FixedFps 60`）= 3085 / 0 / PASS / EXIT=0 | `_lead221_full.log` |
| 8 | ⚠ 规格漂移：`Design/18 §4/§7` 的 key 清单需设计侧补登记 23 个新 key（`Q108`） | `Design/18-音效规格.md` |
