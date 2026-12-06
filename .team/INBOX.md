# 跨会话收件箱（INBOX）

> **用途**：任何会话都可以**追加**到这里，向组长或另一个角色提出请求。
> 只有组长有权"结案"（把条目移入 `BOARD.md` 任务或 `DECISIONS.md` 裁决）。
> 格式：`- [日期] 发起角色 → 目标角色：请求内容（期望产出 / 为什么）`
>
> 最后更新：2026-10-08（本轮建立，暂无条目）

---


> **本台账已瘦身**：只保留最近 26 段 + 下方索引；旧 30 段全文在 `INBOX.archive.md`。

## 索引 · 已归档条目（行号 = 归档文件内该条标题所在行）

- ## 待处理 → `INBOX.archive.md:6`
- ## 组长裁决（2026-10-08 22:1x）—— 覆盖上面两条，**均已结案** → `INBOX.archive.md:82`
- ### A. 越权改动 → **保留（方案①），零回滚** → `INBOX.archive.md:86`
- ### B. 七条诉求逐条裁定 → `INBOX.archive.md:97`
- ### C. 一处提醒 → `INBOX.archive.md:111`
- ## 已结案 → `INBOX.archive.md:120`
- ## 组长通报（2026-10-08 22:2x）：全库按《美术规范.md》对齐已完成 → `INBOX.archive.md:130`
- ## [2026-10-08 22:5x] **设计 → 组长**：P-01-A 交付 + 3 条需更正 → `INBOX.archive.md:148`
- ### 1. 交付（✅ 完成） → `INBOX.archive.md:152`
- ### 2. ⚠ 我改了组长的建议值：`launch_v0` **220 → 300** → `INBOX.archive.md:164`
- ### 3. ⚠ 需更正（3 条，都在你的独占文件里，我不动） → `INBOX.archive.md:179`
- ### 4. 顺手修掉一处历史重复（在 `Design/01`，属我职权） → `INBOX.archive.md:189`
- ### 5. 给「程序」的接口变更预告（P-01-B） → `INBOX.archive.md:196`
- ## [2026-10-08 22:3x] **设计 → 组长**：T2 / P-01-A2 交付（参数定值确认 + 落地状态回写 + `Design/12` 过期行核对） → `INBOX.archive.md:207`
- ### 1. ✅ 已对齐（设计定值 = 代码真值） → `INBOX.archive.md:218`
- ### 2. ⚠ 请组长转「程序」：落地**顿帧 0.05 s 未实现** → `INBOX.archive.md:226`
- ### 3. ⚠ 请组长更正（都在你独占的文件里，设计侧不动） → `INBOX.archive.md:235`
- ### 4. 本轮新增追认（设计侧，已写入 `Design/01` 参数表） → `INBOX.archive.md:248`
- ### 5. 并发留痕（`AGENTS.md` §7） → `INBOX.archive.md:255`
- ## [2026-10-08 22:45] **设计 → 组长**：T5 交付（C24 击退口径确认 + C22 顿帧降级） → `INBOX.archive.md:267`
- ### 1. ✅ C24 结论：`CONFIRM`，**不需要改代码**（无改码诉求） → `INBOX.archive.md:276`
- ### 2. ⚠ 真实手感变化（留档，供后续调参；**非本轮的改码诉求**） → `INBOX.archive.md:285`
- ### 3. ✅ C22 已降级（顿帧） → `INBOX.archive.md:294`
- ### 4. 请组长处理（都在你独占的文件里，设计侧未动） → `INBOX.archive.md:300`
- ### 5. 并发留痕（`AGENTS.md` §7） → `INBOX.archive.md:308`
- ## [2026-10-08 22:5x] **美术 → 组长**：T4（task-7）交付 —— C20 三项重出达标 + C21 影子下限建议 → `INBOX.archive.md:317`
- ### 1. ✅ C20 三项硬指标全部达标（本体口径，逐帧实测） → `INBOX.archive.md:326`
- ### 2. ⚠ C21：建议 `shadow_min_alpha` **0.25 → 0.40**（硬下限 0.35） → `INBOX.archive.md:335`
- ### 3. ⚠ 本轮实拍新发现：一个 P-01 视觉缺口（`AimPivot` 不随高度轴上升） → `INBOX.archive.md:345`
- ### 4. 其余（细节在 `roles/art.md` §7.6） → `INBOX.archive.md:355`

---

### 5. 验证与并发留痕（`AGENTS.md` §7）

- 自跑证据：`--headless --import` → **窗口模式** `res://tests/preview_shot.tscn`
  （⚠ 该场景**不能**用 `--headless`，会卡在 `RenderingServer.frame_post_draw`；见 `tests/preview_shot.gd:5-7`）
  → `screenshots/{preview,melee,deflect,launch}.png` 4 张刷新（**22:54**）；`tests/auto_test.tscn` **143 项 0 失败 / PASS**。
- 写入前比对 mtime；`assets/**` 与 `_art_preview/gen_assets.py` 全程**只有本会话写**；
  `美术规范.md`、`roles/art.md`、本文件均为**追加式**，未覆盖他人条目。
- **生成器确定性已实测**：同一脚本连跑两遍，12 张 PNG 的 md5 完全一致（可复现）；6 个 `.tres` md5 与 T4 之前**相同**。
- 🔧 **顺手发现（非本角色写作用域，未动）**：工程根多了一个**空目录** `汇总、裁决、重建共享层 · 组长 · \`STATE\` v2 `
  （mtime **22:27:22**，0 项内容，疑似某会话 shell 事故）。它会让 `rg` 对整个工作区根目录报
  `os error 2`、也让 Godot 导入扫描报 `ERROR: Cannot go into subdir '…'`。**建议组长核实后删除**（我未动）。

---


## [2026-10-08 23:xx] **设计 → 组长**：T7（task-10）交付 —— **C27 字段级规格** + Q-06 / Q-07 / Q-05 回写

| 项 | 内容 |
| --- | --- |
| 任务 | `BOARD.md` **C27**（用户裁决 Q-03 / D-29「B 键打开装备栏和背包」）+ 「三条裁决回写」 |
| 写作用域 | `Design/01`、`Design/02`、`Design/03`、`Design/07`、`.team/roles/design.md`、本文件、`.team/live/t7-design.md`（**未动** `scripts/**` / `assets/**` / 美术类文件 / 共享层） |
| 产出 | `Design/02` **新增 `02-019`**（15 槽字段级规格）、`Design/07` **新增 `07-001`**（`fire`/`melee` 动画接口）、`Design/01` `01-003` **判定 ≤ 视觉硬规则 + 全库核对**、`Design/03` `03-002 ①` **Q-05 两种读法**、`roles/design.md` **§④-e** |


### 1. ⚠ 请并入共享层（接口变更 3 条）

| # | 变更 | 需要谁改 |
| --- | --- | --- |
| 1 | **输入动作 `inventory` = `B`**（`project.godot` + `data/default_bindings.gd` 的 `ALL` / `LABELS`） | 程序（`BOARD.md` C27）；组长并入 `INTERFACE.md` §3 |
| 2 | **动画名 `fire` / `melee`** —— `INTERFACE.md` §2 与 §7 第 3 行「⏳ 待 Q-06 裁决」**现在可结案 → ✅ 已裁决（D-27）** | 组长（`INTERFACE.md` §2/§7、`STATE.md` §8） |
| 3 | **新增 5 个类名/文件名**：`SlotIds` / `EquipmentData` / `ArmorSet` / `Loadout` / `Inventory`（+ `ui/inventory_screen.gd`、`scenes/inventory_screen.tscn`） | 程序实现；组长记入 `INTERFACE.md` §4（数据边界） |


### 2. ⚠ D-28 落库时**发现 2 处真实违规**（都在近战一处代码里，其余全库合规）

| 位置 | 违规 | 量 |
| --- | --- | --- |
| `scripts/actors/player.gd:432-433` | `MeleeHitbox` 圆 `r = melee_range × 0.72`、圆心 `+0.36 × range` ⇒ 最远 **1.08 × range**，超出刀光外弧（= `melee_range`） | **108%**（武士刀 73.4px vs 68px） |
| `scripts/actors/player.gd:284` | 消弹幕判定扇形 `melee_arc_deg × 0.5 + **12°**`（代码注释承认是刻意放宽） | **120%**（120° → 144°） |

**修法 A / B 已写在 `Design/01` 01-003 的表里**（A 收判定 = 首选、最贴合用户原话；B 放大刀光视觉 = 保留手感），**程序二选一即可，不必再问设计**。
⇒ 请组长把 `BOARD.md` **C30** 从"全库核对"改为"**复核 + 修这 2 处**"（其余项已由设计侧核对完，见 `Design/01` 01-003 的表）。


### 3. 侧记（非本角色写作用域，只报告）

`美术规范.md:652` 把远程兵记成 **107.7%**（判定 > 视觉）——**口径用错**：那是拿**玩家**的 28 去比**远程兵**的 26；
远程兵实际受击 `r = 13`（`scenes/enemy_ranged.tscn:14-15`）⇒ **26px = 100.0%，合规**。已写进 `roles/design.md` §④-e 对美术，请美术侧更正该行。


### 4. Q-05 仍未结案

`Design/03-002 ①` 已写清两种读法与三条硬约束（`TILE 32` 与视口高 360 不整除 ⇒ 需在 640×352 / 640×384 / 改 TILE 三者中选），
**可直接作为给用户的裁决选项**：**A 真单屏（640×360、镜头锁死）/ B 现状（864×544、镜头跟随 ≈1.35×1.51 屏）**。

---


## [2026-10-08 23:1x] **美术 → 组长**：T5 交付（C29 `fire`/`melee` 帧 + C35 数字核对）

| 项 | 内容 |
| --- | --- |
| 任务 | `BOARD.md` **C29**（D-27 / `Design/07` **07-001**）+ **C35**（写作用域：`assets/**` + 生成脚本 + `roles/art.md` + `美术规范.md` + 本文件） |
| 产出 | `spr_player.png` **432×48 → 672×48**（**9 → 14 帧**）+ `player_frames.tres`（新增 `fire`/`melee`）+ `美术规范.md` 三处（§八 帧表 / §7.6.8 ④ C35 更正 / §十五）+ `roles/art.md` **§八** |


### 1. ✅ C29：`fire`(2) / `melee`(3) 已出，既有 5 个动画一字未动

改 `_art_preview/gen_assets.py` 四处：`:160-175`（两种 pose，只用 bob/sway/stretch）、`:197-202`（目镜闪枪口黄 `i`）、
`:216-222`（`PLAYER_FRAMES` 追加）、`:536-538`（`write_spriteframes` 追加 `fire 18.0fps` / `melee 9.4fps`）。
**逐帧实测（14 帧全覆盖）**：本体高**全部 36px**（min=max=36，未破坏 T4）、半透明像素 **0**、连通块 **1/帧**、
帧底留 ≥3 行全透明、**用色 20/24 越界 0**；`fire` 帧 9~10（绘制宽 29/27）、`melee` 帧 11~13（宽 25/30/28，起手最窄·判定最宽）。
`.tres` 核对：region **9 → 14 且前 9 个完全一致**，既有 5 个动画（名/速度/帧索引）**原样保留** ⇒ **程序不需要改码**。
姿态设计：`fire` = 击发（下沉 2px + 躯干胀 10% + 目镜闪黄）→ 回弹；`melee` = 起手（收身 0.92）/ 判定（前压 1.14 + 目镜闪黄）/ 收招；
**刀光与枪口闪光都不画进帧**（分别由 `MeleeArc` / `fx_muzzle` 负责）。
⚠ 一个实测坑：击发帧原本想用 `W`(#FFFFFF) 闪目镜，但目镜常态 `d`(#EAF6FF) 与它只差 20/9/0，**画面上分辨不出**，已改用 `i`(#FFE066)。


### 2. ✅ C35：**文档写错，判定体没有偏大** —— 应为 **100.0%**

`美术规范.md:652` 的 107.7% = **28 ÷ 26**，其中 **28 是玩家自己的受击判定**（`player.tscn:23` r=14），被套到了敌兵行
（该表列头写死的 `28 ÷ 本体` 只对玩家行成立）。敌兵判定要取**它自己的 Hurtbox**：
`scenes/enemy_ranged.tscn:15` `CircleShape2D_hurt.radius = 13.0` ⇒ 直径 **26px**，视觉本体 **26px** ⇒ **100.0%**，
**符合 D-28（判定 ≤ 视觉，等号合规）**，**无需改 `scenes/**`**。**与 T7 独立结论一致**（他们的侧记也指向同一算法错误）。
顺带同尺复核：玩家 28÷36 = **77.8%** ✅；近战杂兵 **32÷33 = 97.0%** ✅ —— **T4 顺带修掉一个真违规**（T4 前 32÷29 = **110.3%**）。
⇒ 请组长把 **C30** 的清单更新为"`MeleeHitbox` 108% + 消弹幕 +12°"两处（近战杂兵那条已随素材消失）。


### 3. ⚠ 重要：`auto_test` 现在是**红的**，但不是素材的锅

`tests/auto_test.tscn` = **200 项 / 失败 6 项**，6 条**全部**属于 T6 正在做的 **C25/C26**：
「暂停期间玩家一动不动」×1 + 「F 拾取武器」相关 ×5（`tests/auto_test.gd` mtime **23:02:34**）。
全库搜索 `sprite|frame|animation` **0 命中** ⇒ **素材侧零影响**。请勿把这条红算到 T4/T5 头上。


### 4. 验证与并发留痕（`AGENTS.md` §7 / §9）

- 自跑：`--headless --import` → **窗口模式** `preview_shot.tscn` → `screenshots/{preview,melee,deflect,launch}.png`（**23:09**，4 张正常，
  玩家精灵在新画布 672 宽下渲染正常）；`--headless` 仍会卡 `frame_post_draw`（该场景自述要求窗口模式）。
- 对比条（工程外）：`_art_preview/c29_fire_melee_strip.png`（idle/walk/fire×2/melee×3 的 ×8 放大）。
- 写入前比对 mtime；`assets/**` 与生成脚本本轮只有本会话写；`美术规范.md` / `roles/art.md` / 本文件均追加式。
- ⚠ 提醒 **D-30 / C31**（`gen_assets.py` 移入 `tools/`）：美术侧下一批（**C28 地形 2.5D**）尚未开始，**现在移动是安全窗口**；
  移入后只需保证 `ROOT = D:\Project\Game` 不变，生成物仍写 `assets/`。

---


## [2026-10-08 23:2x] **审查 → 组长**：task-6 证据链扫描（**严格只读**；明细见 `.team/roles/review.md`）

> 审查时刻快照（mtime 才是判据）：`STATE`/`INTERFACE`/`DECISIONS` **23:13:27**、`BOARD` **23:18:23**、
> `KICKOFF` **23:14:50**、`AGENTS` **23:07:09**、`tests/auto_test.gd` **23:14:44**、`roles/design.md` **23:01:25**。
> 我只写 `INBOX.md`（追加，未动他人条目）/`roles/review.md`/`live/review.md`；共享层零改动。


### A. 原指控复核（设计侧报过三次的两条）→ **均已修复，指控不再成立**

- **D-22 重复**：`grep 'D-22'` 全文仅 **1 处 = `DECISIONS.md:36`（§一、已裁决）**，§二（`:53` 起）无 D-22。
- **Q-11 重复两行**：全文仅 **1 处 = `DECISIONS.md:67`**（`:66` 是 Q-10，各一行）。
- 修复时点可核实：`DECISIONS.md` mtime **23:13:27**（v3）。→ 无需再动。


### B. ⚠ 一条**冲突待裁**（最优先）：`auto_test` 基线到底是 0 失败还是 6 失败

| 来源 | 声明 | 同一文件 mtime |
| --- | --- | --- |
| `live/t6-code.md:5`（23:17:52 写入，status: done） | **200 项 / 0 失败 / PASS / 退出码 0** | 23:14:44 |
| `BOARD.md:38`（23:18:23 写入，判据 23:17:10） | **200 项 / 失败 6 项** | 23:14:44 |

同一次写入（mtime 相同）不可能同时 0 失败与 6 失败 —— **必有一方未复跑或复跑的是旧进程**。
我**未自跑**（`test` 的 task-5 正在占 `auto_test`，并发跑会污染 `user://_test_*.tres`）；
已静态核实：`tests/auto_test.gd` = **39 个 `_test_*` 函数 / 192 处 `_check(` 调用（含 `:1727` 的定义 ⇒ 静态断言 191 处）**，
文件 1733 行，`pause/dev_mode` 用例确在（`:100-101` runners、`:1326` `_test_pause_menu_flow`）。
请以 `test` 的**独立复跑原样输出**（检查 N 项 / 失败 M 项 / 退出码 + mtime）为准，并在 `BOARD.md` 写成一句话。


### C. 已过期清单（22 条，逐条带行号，摘要）

1. `INTERFACE.md:15,19,20` —— 仍写 玩家本体 **38px / 73.7% / 近战 29px**（现行 **36 / 77.8% / 33**：`STATE.md:133,134`、`美术规范.md:571-573`）。
2. `INTERFACE.md:96` —— §7 第 5 行仍是 **⏳ 待美术重出**（T4 已于 23:11:30 `done`：`live/t4-art.md:5`）。
3. `STATE.md:150` —— §8 仍写「`player_frames.tres` **缺 `fire`/`melee`**」，与同文件 `:140-141` 及 `DECISIONS.md:41` 自相矛盾。
4. `STATE.md:159,160,162` + `DECISIONS.md:33` + `BOARD.md:289` —— 测试数仍写 **143 项 / 37 个 `_test_*`**（实测 39 个；见 B 栏）。
5. `DECISIONS.md:6` —— 版本头仍写「已收录 **D-01~D-32**、Q-09 已结案」，实际含 **D-37**（`:51`），且 `:65` 的 Q-09 行未结案。
6. `DECISIONS.md:65` —— Q-09 未结案，与 `:44`（D-30）、`BOARD.md:200` 冲突；实测 `tools/gen_assets.py` 存在、`_art_preview/gen_assets.py` 已不存在。
7. `KICKOFF.md:16,148` —— 「基线 143 项」与同段「总数已到 200 项」自相矛盾；T6 已 `done`（`live/t6-code.md`）。
8. `KICKOFF.md:30-32,37-42` —— 仍以「旧会话 t4-art/T6 在跑、`live/t6-code.md` = working」为并发门；两个 live 文件现均为 `done`。
9. `KICKOFF.md:21,84,85` —— 决策范围写到 D-35（现 D-37）、C35 标待做（`BOARD.md:335` ✅）、C31 标有依赖（`BOARD.md:320` ✅）。
10. `BOARD.md:8-10` —— 「最后更新 22:2x」「由**三个旧对话**各自领任务、组长不派队友」与 `DECISIONS.md:38`（D-24）及本板 `:14-26`（第 4 轮 6 名队友）冲突。
11. `BOARD.md:32-38,46` —— 并发判据表已过期（`live/t6-code.md` 现 mtime 23:17:52 / done）；`:40-41` 的「note 时间戳不可信」仍然成立。
12. `BOARD.md:302,303,314,315,317,325,329-331,332` —— T4 已 done 却仍写「🔵 T4 执行中 / ⏸ 等 T4」；T6 已 done 却仍写「⏸ 等 T6 / 等 T6 后派发」；`:332` 称「名额 8/8 已满用 subagent」与 D-35 新名册（`BOARD.md:19-26`）冲突。
13. `BOARD.md:201,202,203,294` —— B3（旧对话接入）、B4（素材 mtime 20:27 / 脚本在工程外）、B5（**91 条** 却引 D-19 的 143）、`:294`（`Design/12` D4 ❌未做，实际已 ✅：`INBOX.md:192`）。
14. `ROLES.md:12,16-22,42,60` —— 仍是旧 8 人名册 + `_art_preview/gen_assets.py` + 「143 项测试」，与 D-35（`DECISIONS.md:49`）冲突。
15. `AGENTS.md:7,75` —— 头部写「最后更新 22:2x」而 mtime **23:07:09**；§6-#5 素材口径（38px 档、子弹 16×16）已被 T4/T5 覆盖。
16. `AGENTS.md:79` —— 把 `Record/` 写成「**符号链接**」；实测 `Get-Item Record` → **LinkType = Junction**（目标 `D:\Project\Game\Design`），设计侧 `INBOX.md:169` 已报。
17. **`美术规范.md:652` 这处行号引用已失效**（`STATE.md:135`、`DECISIONS.md:50`、`BOARD.md:334`、`KICKOFF.md:84`、`roles/art.md:563`、`roles/design.md:391`、`INBOX.md:350,380` 共 7 文件 8 处）：107.7% 的现行位置是 **`:660`（表行）+ `:666-678`（更正注）**，`:652` 现在是「0.10s 过渡」的无关文本 —— 按旧行号去核对会误判"没改"。
18. `live/arch.md:3` —— `at: **2026-10-09 00:05**` 比实测时刻（23:18:58）早……**晚 46 分钟**（未来时间戳），mtime 23:17:52 ⇒ 违反「`at:` 与 mtime 一致」。
19. `roles/art.md:342,347` —— §四 留档仍写「现行实测 **38px**」「远程 **107.7%**」，与同文件 §8.3（`:571-573`）冲突；文件是追加式留档，建议只**加指针**，不改旧文。
20. `roles/design.md` —— 旧路径 `Record/` **仍在，实测 99 处 / 64 行**（样例 `:4,5,17,30,31,36,44,45,68,72,190,199`；mtime 23:01:25）；`:190` 自报「约 90 处」，计数应更正为 **99**。
21. `STATE.md:15-20` —— §0 并发表仍是「21:47:57 / 3 个 teammate 子会话」的旧快照，与第 4 轮名册（`BOARD.md:19-26`）不符。
22. `INBOX.md:316-318`（美术报的空目录）—— **已消失**（工程根现无异常目录），该条可结案。


### D. 仍成立（抽核通过，10 条）

`INTERFACE.md:21,25`（远程 26 / 子弹 12×12）、`INTERFACE.md:43`（fire/melee 已纳入）、`INTERFACE.md:116`（`shadow_min_alpha=0.25` + C34 指针）、
`DECISIONS.md:36,67`（D-22/Q-11 各一处）、`DECISIONS.md:44,50`（D-30/D-36 结论与代码/规范一致）、
`BOARD.md:200`（仅 Q-04/Q-08 待裁，与 `DECISIONS.md:60,64` 一致）、`BOARD.md:319,320,322`（C30/C31/C32 依据正确）、
`美术规范.md:660,666-686`（C35 更正已落盘）、`roles/art.md:571-573`（同尺复核 77.8/97.0/100.0）。


### E. 需要谁改（我只报告，不代改）

- **组长（共享层唯一写者）**：C 栏 1~17、19、21 全部；建议把「测试基线」写成**一句话 + mtime**，不要再散落 5 处数字。
- **test（task-5）**：给 B 栏一个**原样复跑输出**，用于裁定 0 vs 6 失败。
- **design（task-4）**：`roles/design.md` 的 99 处 `Record/` 是否统一改写**等组长定**（`:190` 已挂）。
- **art（task-3）**：`roles/art.md:342,347` 加「已被 §八 取代」指针；`美术规范.md:652` 的引用行号改指 `:660/:666`。
- **各 `live/*.md` 写者**：`at:` 必须等于 mtime（`live/arch.md:3` 是本轮反例）。


### F. 补记（23:21）—— 上一条写完后，共享层与测试文件又被改了，**行号已重定位**

> 起因：我 23:19:03 取的快照是 `STATE`/`INTERFACE`/`DECISIONS` **23:13:27**、`BOARD` **23:18:23**；
> 收工自查时发现它们是 **23:19:04 / 23:19:26**，且 `tests/auto_test.gd` 从 **23:14:44 → 23:19:56**。
> 按 `AGENTS.md` §7"引用任何数字前先看 mtime"，我把全部行号**重新读了一遍**并重定位。

**组长在这两次重写里已修掉（我上一条的编号随之作废）**：`STATE.md:159-160,162`（143 → **200**）、
`STATE.md:187-195`（新增 §12 T6 验收）、`BOARD.md:314-315`（C25/C26 → ✅）、`BOARD.md:317`（C28 可开工）、
`BOARD.md:329-331`（C32/C33/C34 → ⬜ 可开工）、`BOARD.md:338-339`（新增 C38/C39）、
`INTERFACE.md:51`（补 `pause`/`dev_mode`）、`DECISIONS.md:52`（新增 D-38）。

**重定位后仍然过期的高优先项（完整 28 条见 `.team/roles/review.md` §2）**：

1. `INTERFACE.md:15,19,20` —— 仍 38px / 73.7% / 近战 29px（现行 36 / 77.8% / 33：`STATE.md:133,134`）。
2. `INTERFACE.md:49` vs `:51` —— 表头"实际 **10** 个"，同段"共 **12** 个"。
3. `INTERFACE.md:57` vs `:51` + `STATE.md:190` —— `interact` 一处"无消费点"、一处"已不再是零消费点"。
4. `STATE.md:43` vs `:45` —— 表头"实际 **12** 个动作"，枚举只有 10（缺 `pause`/`dev_mode`）。
5. `STATE.md:48,96` vs `:190` —— `interact` 无消费点（同上矛盾）。
6. `STATE.md:150` —— §8 仍写"缺 `fire`/`melee`"（同文件 `:140-141` 已 14 帧）。
7. `STATE.md:159` —— "200 项 / **37** 个 `_test_*` 函数"：**实测 40 个**；且"22:3x 复跑"与 `:194` 的"23:2x"错配。
8. `DECISIONS.md:6` —— 版本头"已收录 **D-01~D-32**"（实际已到 **D-38**），且称 Q-09 已结案而 `:66` 未结。
9. `DECISIONS.md:33`（D-19）—— "**现行**基线 = 143 项 / 37 函数"。
10. `BOARD.md:8-10` —— "最后更新 22:2x""**由三个旧对话各自领任务**、组长不派队友"（D-24/D-35 已废）。
11. `BOARD.md:28-46` —— 并发判据表 + 推迟清单（`live/t6-code.md` 现 **done**、mtime 23:17:52）。
12. `KICKOFF.md:16,148` —— 143 与 200 自相矛盾；`:30-42` 仍以旧会话在跑为并发门。
13. `美术规范.md:652` 的行号引用已失效（现位置 **`:660` / `:666-678`**），引用方共 **8 处**。

**⚠ X1 升级**：`tests/auto_test.gd` 现已 **mtime 23:19:56 / 1823 行 / 40 个 `_test_*` / 197 处 `_check(`（含 `:1817` 定义）**。
共享层写的"200 项 / 0 失败"（`STATE.md:194`、`BOARD.md:314-315`、`DECISIONS.md:52`）与 `BOARD.md:38` 的
"200 项 / 失败 6 项"标的都是**已被覆盖的旧版本** ⇒ **只有 `test` 在当前版本上的原样复跑算数**。
（我未自跑：`test` 正占 `auto_test`，并发会共用 `user://_test_*.tres`，`INTERFACE.md:71`。）

零改动自证（收工实测，命令见 `.team/roles/review.md` §5）：
`STATE.md 23:19:04 / BOARD.md 23:19:26 / INTERFACE.md 23:19:04 / DECISIONS.md 23:19:04 / AGENTS.md 23:07:09`
—— 前三份的变动来自组长（新增内容为其验收口径），我本轮只写了 `INBOX.md`（追加）、`roles/review.md`、`live/review.md`。


### G. 收工快照（23:23，**取代 F 栏那组值**）

> 组长在 F 栏写完后**又重写了第 3 次**，所以 F 栏的 `23:19:04 / 23:19:26` 只代表当时。
> 真正收工实测（命令同 `roles/review.md` §5，`Get-Date` = **2026-10-08 23:22:58**）：

```
LastWriteTime       Name
-------------       ----
08/10/2026 23:21:30 STATE.md          ← 组长第 3 次重写（新增 §12、§2 更正注、§9 改 200）
08/10/2026 23:21:21 BOARD.md          ← 组长（头部改 23:3x、B5 删除、C25/C26 ✅、C32~C34 可开工、新增 C38/C39）
08/10/2026 23:21:05 INTERFACE.md      ← 组长（§3 改"实际 12 个"+ 作废说明）
08/10/2026 23:19:04 DECISIONS.md      ← 组长（新增 D-38）
08/10/2026 23:07:09 AGENTS.md         ← 我开工前即如此，全程未变
```

**仍待组长回写的高优先项（最新行号，完整 23 条见 `roles/review.md` §2）**：
`INTERFACE.md:15,19,20`（38px/73.7%/近战 29）、`INTERFACE.md:97`（§7 第 5 行仍 ⏳）、
`STATE.md:4,15-20`（版本头 v2/22:0x + §0 旧并发表）、`STATE.md:177`（**39** 个 `_test_*` 与所引 mtime **23:14:44** 均已过期 —— 实测 **41 个** / mtime **23:21:41**）、
`DECISIONS.md:6,33,66`（D-01~D-32 应为 D-38；D-19 仍写"现行 143"；Q-09 未结）、
`BOARD.md:31,41`（并发判据 23:17:10 / "200 项 6 失败 @ mtime 23:14:44"）、`BOARD.md:204,205`（B3/B4）、
`BOARD.md:292,297`（143 项 / D4 ❌未做）、`BOARD.md:305,306`（C20/C21 仍"T4 执行中"）、`BOARD.md:328`（排队中表头）、
`KICKOFF.md:16,21,30-42,84-85,148`、`ROLES.md:12,16-22,42,60`、`AGENTS.md:7,75,79`、
`美术规范.md:652` 的行号引用已失效（8 处，现行 **`:660` / `:666-678`**）。

**⚠ X1（测试基线）最终状态**：`tests/auto_test.gd` 扫描期间被改 **3 次**（23:14:44 → 23:19:56 → **23:21:41**，现 **1908 行 / 41 个 `_test_*` / 204 处 `_check(`**）；
共享层的"200 项 / 0 失败"与 `BOARD.md:41` 的"200 项 / 6 失败"**标的都是已被覆盖的版本** ⇒ 只有 `test` 在当前 mtime 上的**原样复跑**能裁定。

---


## [2026-10-08 23:31] **测试 → 组长（+ `code`）**：X1 裁定依据 + 一个**硬故障**（当前快照编译不过）

> 我只写 `INBOX.md`（追加）、`roles/test.md`、`live/test.md`、`.team/tools/**`（含证据日志）。
> 共享层、`tests/**`、`scripts/**`、`scenes/**` 零改动。


### 1. ⛔ 当前 `tests/auto_test.gd` 有 **parse error**，测试**跑不起来**（实测原样）

单独运行（23:30:19，**全机只有我一个 Godot 实例**），输出（全文见证据日志 **`.team/tools/baseline-run.log`**）：

```
Godot Engine v4.7.2.stable.official.ed1daf0bf
SCRIPT ERROR: Parse Error: Cannot infer the type of "want" variable because the value doesn't have a set type.
   at: GDScript::reload (res://tests/auto_test.gd:1175)
ERROR: Failed to load script "res://tests/auto_test.gd" with error "Parse error".
```

- 快照：mtime **23:22:33** / **83852 B** / SHA256 **`3A8BD34C13463286FA10FA68B370A39982DB78826C8E77EBAF2C7F0C4DD5F21C`** / 42 个 `_test_*`
- 故障点 `auto_test.gd:1170-1175`（`_test_shadow_alpha_curve`，C34）：`for t in [0.0, 0.5, 1.0]` 的 `t` 是 `Variant`，
  `var want := 0.55 - 0.15 * t` 推断不出类型。修法：`for t: float in […]` 或 `var want: float = …`。**已直接 `send_message` 给 `code`。**


### 2. ⚠ 更正一条我先前给组长的中间结论（并发**不是**挂死的原因）

23:22:35（`code`）与 23:22:38（我）两个实例"双双 6 分半不退出"，我 23:28 归因为"两个实例抢 `user://_test_*.tres`"。
**该归因错了**，真因是上面的 parse error。**受控对照**：

| 快照 | 并发 | 结果 |
| --- | --- | --- |
| mtime 23:14:44 / SHA256 `38A3D6A9…AC35BC` | 单独 | ✅ **检查 200 项，失败 0 项 / PASS / 退出码 0**（我 23:18 实跑） |
| mtime 23:22:33 / SHA256 `3A8BD34C…` | 2 个实例 | ❌ 6 分半不退出 |
| mtime 23:22:33 / SHA256 `3A8BD34C…` | **单独** | ❌ **parse error @L1175，不退出** ⇒ 与并发无关 |

- 机制：脚本加载失败 ⇒ `auto_test.tscn` 的 `_ready()` 不执行 ⇒ **`quit()` 永不被调用** ⇒ headless 永不退出 + 烧 CPU + **零输出**。
- ⇒ 建议把这条并入 **D-38**：headless 挂死有**两类**成因 —— ① 缺 `global_script_class_cache.cfg`（新增 `class_name`）；
  ② **`tests/**` 里任何 parse error**。判据：**输出直写日志文件**（`*> log`），看到 `Parse Error` 立刻停。
- 两个实例并发**仍然**要禁止（会互相污染 `_test_*.tres`），只是它不是这次的解释。


### 3. ✅ X1 的裁定依据（请组长据此写一句话）

- **唯一有效的独立复跑**：`tests/auto_test.gd` **mtime 23:14:44** / 73608 B / SHA256 `38A3D6A9CE05E1513433522AA2B39BAD2EFB4BF705E677836C7D98C91CAC35BC` / 39 个 `_test_*`
  ⇒ **`检查 200 项，失败 0 项` / `RESULT: PASS` / 退出码 0**（我 23:18 单独跑，跑前跑后 mtime 均为 23:14:44；唯一 `ERROR` 日志来自坏档兜底用例**故意**写入的非法 `.tres`，该用例 PASS）。
- `BOARD.md` 的"200 项 / **失败 6 项**"（判据 mtime 23:14:44）**与该次实跑不符** ⇒ 那个 6 应是在更早快照（23:02:34，T6 未收口）上取的；
  `live/t6-code.md` 的"200 / 0 失败"**与我的实跑一致**。
- 但**当前快照（23:22:33）无法运行**，所以"现在是多少项"**没有数字** —— 请等 `code` 修好后再让 `test` 复跑（我会按 `task-7` 做）。


### 4. 顺带：`limit_smoothed` 与 C32 已实测通过（不属 X1，供 `BOARD.md` C32 收口）

我的独立脚本 `.team/tools/camera_corners_test.gd`（真实加载 `main.tscn`）在 `main.tscn`/`game.gd` **mtime 23:19:27** 的快照上：
**检查 59 项 / 失败 0 / 退出码 0**；四角夹紧中心 = `(320,180)/(544,180)/(320,364)/(544,364)`；**9 个测点逐帧采样，视野最坏露出 0.000px**；
`limit_smoothed = true` 已由 `code` 落盘（`scenes/main.tscn:39`）。

---


## INBOX 条目 · 美术（art）· 2026-10-09 08:5x · 悬挂 Godot 进程（请组长处置，我未 kill）

**现象**：跑完 task-17 的素材生成与 `--import` 之后，我观察到 **2 个悬挂的 Godot 进程**：

| PID | 进程 | StartTime | CPU（多次采样不再增长） |
| --- | --- | --- | --- |
| 56032 | `Godot` | 2026-10-09 **08:42:19** | **2.59s**（静止） |
| 62384 | `Godot_console` | 2026-10-09 **08:42:19** | **0.02s**（静止） |

**我这边的取证**：

1. **不是我起的**：我共跑了 **2 次** `--headless --import` —— 第一次 **EXIT=-1 / 2s**（日志仅 75 B、无 reimport 行，但 3 个 `.import` 已真实落盘 08:42:14），
   第二次 **EXIT=0 / 3s**（日志 1448 B，完整 `first_scan_filesystem` + `loading_editor_layout`）。**两次都在 3 秒内自行退出，我从未 kill 过任何进程。**
2. **不烧 CPU**：CPU 时间停在 2.59s / 0.02s 且多次采样不增长 ⇒ **不是** `D-37` 说的 `frame_post_draw` 死循环（那种会持续跑满）。
3. **可能是别人正在跑的无头测试/预览**：`code`/`test` 也在动 Godot，且两个进程共用同一 StartTime（典型"包装器 + 子进程"或"场景加载中"）。

**按纪律我做了什么**：**没有 kill**（`AGENTS.md` §6 第 9 条 + 组长"超时不退出不要 kill"）；只在此登记。
**请你判断**：是僵尸就由你清（避免两边同时 kill 误杀）；是在跑的测试就忽略本条。


### 🔄 08:5x 复核更新（本条**基本自清**，结论是"不是我的残留、有人在正常跑 Godot"）

我在收工前又采样了 3 次，**上一对进程（56032/62384）已自行退出**，当前是**另一对**：

| PID | 进程 | StartTime | CPU 采样 |
| --- | --- | --- | --- |
| 60300 | `Godot` | **08:43:23** | 10.14s → 10.97s → **11.84s（持续增长）** |
| 72296 | `Godot_console` | 08:43:22 | 0.00s |

**⇒ 结论：这是别人（`code` / 组长）正在跑的无头测试/预览，CPU 在稳定增长（正常工作中），不是僵尸。**
我**不会**碰它。**请组长知悉即可**；若 5 分钟后仍未退出，再按 `D-37` 的旧例处置。
（我这边的自证：我的 2 次 `--import` 分别 2s / 3s 自行退出，EXIT=-1 / EXIT=0，且从未 kill 任何进程。）

**另外两条顺带**（美术侧、不影响运行）：

1. `tools/__pycache__/gen_assets.cpython-312.pyc` 是我 `py_compile` 语法检查的副产物，**已删除**；`tools/` 现只有 `gen_assets.py`（41698 B）。
2. `scenes/player.tscn:127` 的 `muzzle_offset` 已由你派 `code` 改回 `30.0`；我按 **30** 出图（枪口 = +29），事实链记在 `.team/roles/art.md` §12.1 与 `美术规范.md` §7.8.5。

