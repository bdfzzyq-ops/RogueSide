# 新会话接手指南（KICKOFF）—— 2026-10-08 23:1x

> **背景**：用户裁决「用新会话重新建队」（见 `DECISIONS.md` **D-35**）。原因：旧会话的 8 个成员
> **不可重命名、不可删除**（名册 append-only、`name` 是不可变身份字段，见 **D-34**），
> 而用户要的是「名字本身就是职位」（架构/代码/美术/设计/测试/审查）。
> **新会话的团队名册从 0 开始**，所以在这里可以建一批名字正确的成员。
>
> 你（新会话的组长）**第一件事**：按 §二 建队；**第二件事**：按 §三 派活。
> 一切事实以 `.team/` + `AGENTS.md` 为准，本文件只回答「从哪里开始」。

---

## 一、现状（截至 2026-10-08 23:1x，均已落盘）

- 工程：**Godot 4.7** 俯瞰 2D 动作 Roguelike（`D:\Project\Game`）。
- **测试基线：143 项断言 / 0 失败**（`tests/auto_test.tscn`，必须用 `--headless`）。⚠ 旧会话的 T6 为暂停/拾取新增了用例，**总数已到 200 项**（交接时若仍有失败，先查 `roles/code.md` 与 `BOARD.md` C25/C26 是否真做完）；
  `tests/preview_shot.tscn` 那类**需要窗口模式**，`--headless` 会卡在 `frame_post_draw`）。
- **P-01（2.5D 视觉高度轴）已闭环**：`visual_gravity 900` / `launch_v0 300` / `z_max 28` /
  影子 `min_scale 0.55` / `min_alpha 0.25` 六项参数对平；素材三项已达标并**由组长独立复核**：
  玩家本体 **36px**、玩家弹 **12×12（绘制 12×10）**、敌弹 **12×12（绘制 11×11）**。
- **已结案决策 D-01 ~ D-35**；待用户裁决仅剩 **Q-04**（`.team` 流程是否约束三个旧对话）、
  **Q-08**（授权重写 `Design/02`/`08` 顶部锚点）。
- 用户 23:xx 的裁决/需求（**D-27~D-32**）：`fire`/`melee` 动画**纳入接口**（缺帧回退 `walk`）；
  **判定 ≤ 视觉（硬规则，绝不允许判定 > 视觉）**；13 部位装备**现在做** + **B 键**装备栏背包；
  `gen_assets.py` 移入工程；**镜头 = 跟随 + 贴边夹紧（不做真单屏）**。
- 用户新需求（**D-31**）：① 局内 **ESC 暂停界面**（继续/设置/回主菜单）② **F12 开发者模式**
  （大房间 + 地上全部武器 **F 拾取** + 全部敌人类型**静止不攻击**）③ **地形 2.5D 化**
  （墙与掩体现在完全没有立体感 —— P-01 只做了角色/敌人的高度轴）。

> ⚠ **旧会话里有活正在跑，产物会落盘 —— 你开工前先核对，别重复劳动：**
> - `t4-art`（美术）：**C29** `fire`/`melee` 帧 + **C35** 规范数字自清
> - `T6`（程序 subagent）：**C25** ESC 暂停 + **C26** F12 开发者模式
>
> 核对方式：看 `.team/roles/art.md`、`.team/roles/code.md`、`.team/live/*.md`、`.team/BOARD.md`
> 与文件 mtime。**没落盘的一律视为没做**；确实没做就重派。

> ⛔ **写作用域接管规则（防并发覆盖，`AGENTS.md` §7）**：只要 `.team/live/*.md` 还是 `working`，
> 就说明**旧会话正在写对应的写作用域**，你**先别派同作用域的活**：
> - `live/t6-code.md` = `working` ⇒ **别动** `scripts/**`、`scenes/**`、`tests/**`、`project.godot`
>   （即 **C32/C33/C34/C30/C25/C26 都得等**）
> - `live/t4-art.md` = `working` ⇒ **别动** `assets/**`、`美术规范.md`、`美术素材*.md`
>   （即 **C29/C28/C35 都得等**）
>
> 安全的起手式：① 先建队并让全员**只读**共享层做一次现状确认；② 给 `review` 派「扫过期结论 + 维护 `INBOX.md`」
> （只写 `.team/INBOX.md`，不冲突）；③ 等旧会话的 `live` 变成 `done` 再按 §三 派实现类任务。

---

## 二、建队清单（`ROLES.md` §四；逐个 `spawn_teammate`，`context: fresh`）

| 名字 | 职位 | 建议的 spawn 描述 |
| --- | --- | --- |
| `arch` | 架构 | 架构 owner：代码架构原则与模块边界、真值表维护、跨模块改动评审 |
| `code` | 代码 | 代码 owner：实现 `scripts/**`、`scenes/**`、`tests/**`、`project.godot` 的全部改动 |
| `art` | 美术 | 美术 owner：素材本体与生成脚本、美术类文档（`美术规范.md`、`assets/**`） |
| `design` | 设计 | 设计 owner：玩法规则、数值定值、`Design/**` 文档与留痕 |
| `test` | 测试 | 测试 owner：回归验证、像素级实测、交付验收（不接受"口头达标"） |
| `review` | 审查 | 审查 owner：证据链审查、过期结论扫描、跨文件一致性、维护 `INBOX.md` |

**每个成员的 prompt 必须包含**（照 `AGENTS.md` §2/§3/§9）：
1. 工作目录 `D:\Project\Game`；
2. **先读**：`AGENTS.md`（**§7 并发/快照纪律**、**§9 状态纪律与派活优先级**）、`.team/STATE.md`、
   `.team/BOARD.md`、`.team/INTERFACE.md`、`.team/DECISIONS.md`、`.team/roles/<你的角色>.md`；
3. 本次**任务号 + 写作用域（排他）+ 验收标准**；
4. **收工必须**：更新 `.team/roles/<角色>.md`（含「对外需求」）、写 `.team/live/<你的名字>.md`
   （`working` → `done`，note 写清交付内容与关键数字）、刷新看板
   `pwsh -NoProfile -File .team\tools\dashboard.ps1`；
5. 回报 ≤300 字，结论**带文件 + 行号**。

---

## 三、待办队列（权威在 `.team/BOARD.md` 的「排队中」区；下面是建议顺序）

| 序 | 任务 | 派给 | 依赖 / 备注 |
| --- | --- | --- | --- |
| 1 | **C32 相机「跟随 + 贴边夹紧」收口**：`limit_smoothed = true`（现在未设、默认 false，与 `position_smoothing_enabled = true` 并用会"卡一下再弹"）+ **四角断言测试**（`camera.get_screen_center_position()` 不越界）+ 贴墙截图 | `code`（`test` 复核） | 用户需求 + **D-32** |
| 2 | **C33 修 `AimPivot` 不随高度上升**：上抛时枪/刀光/`Barrel` 留在地面（T4 用 `screenshots/launch.png` 实证）；⚠ **`MeleeHitbox` 必须留在平面**（判定不进高度轴） | `code` | T4 §⑤ |
| 3 | **C34 影子最高点 alpha `0.25 → 0.40`**（美术实测建议，硬下限 0.35；曲线变 `0.55 − 0.15t`） | `code`（`art` 确认曲线口径） | C21 / T4 §④ |
| 4 | **C30 修 2 处「判定 > 视觉」违规**：`MeleeHitbox` 最远 **1.08×range（108%）**、消弹幕角 **+12°（120%）**；设计已给修法 A（收判定，首选）/ B（放大刀光） | `code` | **D-28 硬规则** + `Design/01-003` |
| 5 | **C25 + C26**（ESC 暂停 / F12 开发者模式）—— 若旧会话的 T6 未落盘则重派 | `code` | 见 §一 |
| 6 | **C29 `fire`/`melee` 帧**：程序先加 ATTACK 态分支（**缺帧回退 `walk`**），美术出帧（`fire` 2 帧 / `melee` 3 帧、帧内不得画影子） | `code` + `art` | **D-27**；与 C25/C26 分开批次，避免同写 `scripts/**` |
| 7 | **C28 地形 2.5D 化**：美术先给「顶面亮 / 侧面暗 / 高度表现」规范与素材，程序做渲染 | `art` + `code` | 用户需求 ③；与 C29 分批 |
| 8 | **C27 装备栏 + 背包（B 键）**：设计规格**已出**在 `Design/02-019`（15 槽 / 背包 24 格 / 3 页签 / 不做拖放）；程序按 `.team/INTERFACE.md` **§9** 实现 | `code`（`design` 复核） | **D-29**；大任务，建议单独立项排期 |
| 9 | **C35 数字自清**：`美术规范.md:652` 写 107.7%，设计 T7 实测应为 100% | `art` | 见 §一 |
| 10 | **C31 `gen_assets.py` 移入工程** → `tools/gen_assets.py`（D-30） | 组长 / `art` | **依赖 C29/C35 用完该脚本** |

**建议的首批编排**：`code` 连做 C32 → C33 → C34 → C30（都是小改 + 要跑测试）；
`test` 在每项之后独立复核（尤其 C32 的四角断言）；
`art` 先收 C29/C35 的尾巴，再做 C28；`design` 待命复核 C27 规格；`review` 逐轮扫证据链。

---

## 四、纪律速查（照做就行，别重新发明）

1. **写作用域排他**：`scripts|scenes|tests|project.godot` → `code`/`arch`；
   `assets/**`、`美术规范.md`、`美术素材*.md`、`tools/gen_assets.py` → `art`；
   `Design/**` → `design`；`.team/**` 与 `AGENTS.md` → **组长独占**。
   ⚠ `Design/` 与 `Record/` 是同一目录（`Record` 是符号链接），统一写 `Design/`。
2. **派活优先级（D-33）**：① `send_message` 唤醒既有成员（不占名额、可寻址、自带上下文）
   → ② 名额未满才 `spawn_teammate` → ③ 仅"必须并行"时用 `subagent`（⚠ 它**不能被 `send_message` 寻址**，
   状态只能组长代填或靠它自己读 `AGENTS.md` §9）。
3. **快照纪律（§7）**：引用任何数字前先看 mtime；写入前重读目标文件；一次只让一个成员写同一批文件；
   结论必须带时间戳。
4. **状态纪律（§9）**：成员开工/收工都写 `.team/live/<名字>.md`；组长同步 `live/lead.md` 与
   `BOARD.md` 任务行；看板刷新会同时写 `team-dashboard.html`（根目录，便于点击）与 `.team/dashboard.html`。
5. **验收**：任何"达标"结论都要**组长独立复核** —— 像素用逐帧 alpha 包围盒自量（参考 `.tmpY/verify-assets.ps1`），
   测试自己复跑一次并报真实通过率。
6. **禁止**：① 装第三方插件（本机 DSH **0.2.0-rc.2**，生态里团队类插件普遍只核验到 0.1.x，
   实测不兼容会让 **web boot 中止**，见 **D-23**）；② 试图删除/重命名成员（**D-34**，宿主不支持）；
   ③ 改 `AGENTS.md` 与 `.team/STATE|BOARD|INTERFACE|DECISIONS|OUTBOX`（组长独占）。

---

## 五、给用户的粘贴块（开新会话后直接发这段）

```
你是 RogueSide 项目（D:\Project\Game）的**组长会话**（Lead），接管一个已经在跑的 Agent 团队。
你没有历史上下文，**一切以文件为准，不要凭记忆**。

【一、先读】按顺序读：
AGENTS.md（§1 角色权威 / §7 并发与快照纪律 / §9 状态纪律与派活优先级）
.team/KICKOFF.md（本文件：现状 / 建队清单 / 待办队列 / 纪律速查）
.team/STATE.md、.team/BOARD.md、.team/INTERFACE.md、.team/DECISIONS.md（**D-01~D-37**）、
.team/ROLES.md、.team/live/*.md

【二、建队】按 KICKOFF §二 spawn 六个具名成员（context: fresh），**名字就是职位**：
arch（架构）/ code（代码）/ art（美术）/ design（设计）/ test（测试）/ review（审查）。
每个成员的 prompt 必含：工作目录、必读文件清单、本次任务号 + **排他写作用域** + 验收标准、
**收工三件套**（更新 .team/roles/<角色>.md、写 .team/live/<名字>.md、跑
`pwsh -NoProfile -File .team\tools\dashboard.ps1` 刷新看板）。

【三、开工前先做并发检查 ⛔】旧会话可能仍在写盘：读 .team/live/t6-code.md 与 .team/live/t4-art.md。
只要它们是 working，就说明对应写作用域被占用（t6-code ⇒ scripts/**、scenes/**、tests/**、project.godot；
t4-art ⇒ assets/**、美术规范.md），**先别派同作用域的活**；先派 review 做只读扫描（只写 .team/INBOX.md）。

【四、派活】队列权威在 .team/BOARD.md 的「排队中」区（KICKOFF §三 有建议顺序）：
C32 相机「跟随+贴边夹紧」收口（limit_smoothed=true + 四角断言 + 贴墙截图，D-32）
→ C33 修 AimPivot 不随高度上升（MeleeHitbox 必须留平面）
→ C34 影子最高点 alpha 0.25→0.40（曲线 0.55−0.15t）
→ C30 修 2 处「判定>视觉」违规（MeleeHitbox 108%、消弹幕角 120%，D-28 硬规则）
→ C25/C26（若旧会话未落盘则重派）→ C29 fire/melee 帧（程序先分支、缺帧回退 walk）
→ C28 地形 2.5D 化 → C27 装备栏+背包（B 键，规格在 Design/02-019 与 INTERFACE §9）。
每个任务写清 写作用域 / 验收标准 / 依赖；**一次只让一个成员写同一批文件**。

【五、纪律】派活优先级：send_message 唤醒既有成员 > 名额未满才 spawn_teammate > 仅必须并行才用
subagent。引用任何数字前先看文件 mtime；写入前重读；结论带时间戳。你是共享层唯一写者
（AGENTS.md 与 .team/STATE|BOARD|INTERFACE|DECISIONS|OUTBOX）。验收必须**自己复跑**：
`D:\Godot\Godot_console.exe --headless --path "D:\Project\Game" res://tests/auto_test.tscn`（**基线 143 项 0 失败**；T6 交付后总数应为 **200 项**）；
preview_shot 那类需**窗口模式**）。禁止：装第三方插件（本机 0.2.0-rc.2 与 0.1.x 插件不兼容，会让 boot 中止，D-23）；
试图删除或重命名成员（D-34，宿主不支持）。

【六、回报】先给我一份 ≤200 字的**派活计划**（谁做什么 / 写作用域 / 验收标准 / 哪些因并发被推迟），
我确认后你再开工。
```
