# Steam 前置清单（`D-110`③ 立项）

> **来源**：用户 2026-10-10 裁决（`D-110`③）—— 「**现在就立项**」。
> **用途**：把"上 Steam"变成**分阶段、可勾选、可核实**的清单；**并把"需要联网核实"的项单独标出**。
> **维护者**：设计（`task-25`）。**版本 v1（2026-10-10）**。
> **纪律（`D-114`② 的教训）**：**不许凭记忆写版本号/兼容性/像素尺寸** ⇒ 凡我没**在本次会话里拿到正文证据**的，一律标 **⬜ 待核实** 并给**可核实出处 URL**。
> **本规格的边界**：⛔ 不装插件、不改 `project.godot`、不写代码（全部属程序/组长侧）；本节只定**清单、优先级、判定标准**。

---

## 0. 白名单放宽（`D-23` 的范围界定，**不外推**）

- ✅ **结论**：**允许引入 GodotSteam**。
- **`D-23` 记的是什么**：**"跨会话消息插件"（`dsh-agent-message`）与 DSH 宿主不兼容** —— 它缺 `installSettingsSection` / `settingsScope`，**激活失败会让 web boot 中止** ⇒ `D-23` 的教训是"**与宿主不兼容的 DSH 插件不要装**"。
- ⇒ ⚠ **它的适用范围是 "DSH 宿主插件"，不是"游戏侧依赖"**：**GodotSteam 是 Godot 的 GDExtension（跑在游戏进程里）**，与 DSH 宿主**没有任何关系** ⇒ **`D-23` 不外推**。
  - **判据（写清，免得下次又拿 `D-23` 挡）**：**"这个东西会不会在我们自己的 dev 环境（DSH）里被加载/激活？"** —— 会 ⇒ 受 `D-23` 约束；不会（游戏内依赖、离线工具链）⇒ 不受。
- ⚠ **仍然要求的纪律**（不是 `D-23`，是通用工程纪律）：**版本锁定 + 来源可追溯 + 先冒烟再集成**（见 §1）。

---

## 1. ✅ 版本与兼容性核对（**2026-10-10 已由 `code2` 取到正文出处 ⇒ 结论落地**）

### 1.1 本工程侧的事实（**已核实**）

| 项 | 值 | 出处 |
|---|---|---|
| 引擎 | **Godot 4.7**（`code2` 取到的镜像版本口径 = **4.7.2**） | `project.godot` 的 `config/features`（工程惯例：一切按实测 `project.godot` 为准） |
| 渲染/物理 | Forward+? / 2D | 与本清单无关（GodotSteam 只碰 Steamworks API） |
| 插件形态 | **GDExtension**（Godot 4 的正统形态：`addons/` + `.gdextension`） | 见 §1.3 的核对法 |

### 1.2 ✅ 结论（原为"⬜ 需要联网核实"，**现已取到正文原句**）

| # | 问题 | ✅ **结论** | **正文出处（原句）** |
|---|---|---|---|
| V-1 / V-2 | 版本号 + 支持哪些 Godot 版本 | ✅ **推荐 `GodotSteam GDExtension v4.23.1`**；官方声明 **支持 Godot 4.4 及更新** ⇒ **本机 4.7.2 ≥ 4.4 ⇒ 可装** | ① 资产库 API JSON：**"meant for Godot Engine 4.4 and newer"**（<https://godotengine.org/asset-library/api/asset/2445>）② Codeberg release：**"Works on any Godot version 4.4 and up."**（<https://codeberg.org/godotsteam/godotsteam/releases/tag/v4.23.1>） |
| V-3 | Steamworks SDK 版本 + 分发方式 | ✅ **Steamworks SDK `1.65`**；分发 = **GDExtension 预编译二进制**（直接放 `addons/`） | 同上 release 正文 |
| — | ⭐ **权威源改写** | ⚠ **GitHub 不是权威页** ⇒ **权威 = `Codeberg`**；`godotsteam.com` 的 blog/changelog **仍未取到正文 ⇒ 只作"线索"**（⛔ 不许升级为结论） | `code2` 核实：GitHub 的 release body **自认是 Codeberg 的 "overflow files"**，且该 org **多仓库已 `archived`** |

### 1.3 ✅ **本机核对法（不靠"装完才知道"）**——`code2` 已在 tag 源码树上验证

1. ✅ **不用下载就能读**（`code2` 已做）：打开 **v4.23.1 的 tag 源码树**，读 `addons/godotsteam/godotsteam.gdextension`：
   - **`compatibility_minimum = "4.4"`** ⇒ **判据：`major.minor ≤ 4.7`** ⇒ ✅ **通过**；
   - `entry_symbol = "godotsteam_init"`（初始化入口名，供 smoke 用）；
2. ⛔ **不许直接进主流程**：**先证明"工程能起、测试能跑（全量断言零回归）"**，再谈成就接线。
3. ⚠ **`--import` 有已知挂死形态**（`D-10`：解析错误 ⇒ 场景加载失败 ⇒ `quit()` 不跑 ⇒ 进程无限运行、零输出）⇒ 跑之前**先 `--check-only`**（`AGENTS.md §6-10`），且**同一时刻只跑一个 Godot 实例**。

### 1.4 ✅ **零回归核对顺序（照 `code2` 的顺序；组长修正第 ① 步）**

| # | 步骤 | 说明 |
|---|---|---|
| ① | **跑 1 次全量测试记基线**（记 `检查 N 项 / 失败 0 / PASS`）+ **记录 `addons/` 本来不存在** + **生成 hash 清单** | ⛔ **不用 `git status`** —— **本工作区没有 git**；⚠ **也不许用 mtime 当"没变"的证据**（`AGENTS.md §7-6`：mtime 新 ≠ 内容变了）⇒ **要比内容（md5/sha256）** |
| ② | 解包到 `addons/`（**只放 `addons/`**，别动 `project.godot`） | |
| ③ | `--check-only` ⇒ `--import` ⇒ 最小 smoke（`class_name Steam` 可解析 / `godotsteam_init` 入口） | |
| ④ | **再跑一次全量** ⇒ **与 ① 的基线逐项一致**（这才是"零回归"的判据） | |

---

### 1.5 AppID 与本地文件

- 🟡 **开发期**：用 **`480`（Spacewar 测试 AppID）** + 在**可执行文件同级**放 **`steam_appid.txt`**（内容 = `480`）。
- ⚠⭐ **顺序陷阱（组长指出）**：**本工程 `.gitignore` 里目前没有 `steam_appid.txt` / `appid` 相关条目** ⇒ **必须先补 `.gitignore`，再创建该文件**（否则真 AppID 有被提交的风险）。⚠ `.gitignore` **不在我的写作用域** ⇒ 本条只是**要求**，落点由程序/组长执行。
- ⬜ **正式 AppID**：**待用户提供**（拿到前不要改任何默认 AppID 配置）。

---

## 2. 分阶段可勾选清单（**优先级 = 上架必需品 > 体验增强**）

| 阶段 | 项 | 为什么这个优先级 | 判定（可勾选） | 备注 |
|---|---|---|---|---|
| **P0** | **兼容性冒烟**（§1.3 四步） | ⭐ 不通过后面全是空谈 | `--import` 通过 + `class_name Steam` 可解析 + **全量测试零回归** | ⚠ 与 `D-23`/`D-38` 的教训联动 |
| **P0** | **`steam_appid.txt` / AppID 区分**（普通） | 没 AppID 无法测 | 本机用测试 AppID（**480 Spacewar** 之类），**不进 git** | ⬜ 具体 AppID 由用户提供 |
| **P1** | **成就（Achievements）** | 最"看得见"的 Steam 特性，且**与游戏进度天然对齐**（一局/通关/Boss） | 至少 **1 个**成就可解锁并在 Steam 客户端可见 | ⚠ 成就定义属于**内容**，要另立条目（本清单只管"链路通"） |
| **P1** | **云存档（Cloud）** | 已有本地存档系统（`SaveData` / `user://save.tres`）⇒ **接云是低风险高收益** | 换机器能读到同一份存档 | ⚠ 云端冲突策略要写清（默认"较新者胜"？）⬜ |
| **P2** | **Steam 输入（Input）** | 手柄支持（`Design/08-002` 已含手柄需求） | 手柄按键可被 Steam Input 识别并生效 | ⚠ 与现有 `project.godot` 的 12 个输入动作**并存**，不要取代 |
| **P2** | **富状态（Rich Presence）** | 展示"在第 N 关"之类 | Steam 好友列表能看到状态 | 低成本 |
| **P3** | **创意工坊 / 多人（Steam 网络）** | 远期（`Design/08-002` 联机已在设计，但未实现） | —— | ⛔ **本轮不做** |

- ⚠ **先做 P0 的判据**：P0 的两项**都没通过之前，不许碰 P1 的代码**（否则会把"插件不兼容"和"成就逻辑 bug"混在一起查）。

---

## 3. AI 内容披露（**Steam 要求**，⬜ 逐字以官方页为准）

| 项 | 内容 |
|---|---|
| **为什么我们有这条** | 本工程的**素材（美术/音效）大量使用 AI 生成**（`D-66` 的 PixelLab 管线、`D-67` 的后处理链、音效走 CC0 素材库 ⇒ **音效不是 AI**，**美术是**）⇒ 上架时**必须按 Steam 的披露流程勾选** |
| **官方出处** | **Content Survey（Steamworks 文献库）**：<https://partner.steamgames.com/doc/gettingstarted/contentsurvey> —— ⚠ 我本次 fetch 只拿到**导航**（正文被截断）⇒ **具体勾选项与措辞请人工打开确认** |
| **第三方解读（⚠ 非权威，只作背景）** | <https://www.strayspark.studio/blog/steam-ai-disclosure-rules-2026-indie-developer-guide> · <https://respawn.outlookindia.com/gaming/gaming-news/valve-clarifies-steam-ai-policy-focus-shifts-to-content-consumed>（提到"效率工具被豁免"的口径调整） |
| **本工程要准备的事实** | ① **哪些素材是 AI 生成**（美术贴图/图标/立绘 ⇒ 是；音效 ⇒ 否，是 CC0 素材库）；② **哪些是"预生成"的**（我们的贴图/立绘都是**预生成**，不是运行时生成）；③ 是否接**运行时生成**（当前**没有**） |
| 🟡 **建议的登记做法** | 在本仓库维护一张 **`AI-素材清单`**（哪个文件、用什么模型/工具、什么时候生成、是否被后处理链改过）⇒ 披露时**照着填**而不是临时回忆（`D-67` 的后处理链记录已经在 `roles/art.md` 里，**把它升格成上架材料**） |
| ⬜ **待核实** | ① 官方勾选项的**准确措辞**；② **"效率工具豁免"**是否适用于我们的用法（PixelLab 出**最终素材**，恐怕**不属豁免**）；③ 是否需要在**商店页正文**里也写一段 |

---

## 4. 商店页素材（⬜ **尺寸一律以官方页为准，本规格不抄像素值**）

- **官方出处**：**Store Asset Overview（Steamworks 文献库）** <https://partner.steamgames.com/doc/store/assets> ——⚠ 打开后按里面的"必需/可选"表逐项准备。
- **要准备的类别（只列类别，不写尺寸）**：商店页头图（Header）· 主宣传图（Main capsule）· 小宣传图（Small capsule）· 竖版主图（Library capsule / Hero）· **截图**（≥ 官方要求张数）· 宣传片（可选）· **库页面背景/Logo**。
- 🟡 **本工程的特殊约束**：**低分辨率像素风** ⇒ 商店图**必须走"整数倍最近邻放大"**（`D-67` 的硬边纪律），**不许用双线性放大**（会出半透明边、毁掉像素观感）⇒ **建议所有商店图都从游戏内**真截图/渲染**出发**，而不是让 AI 直接画一张 1920 宽的图。
- ⚠ **不要在商店图上承诺未实现的功能**（Boss 技能/联机/成就数量）—— 与 `D-96`④（技能待设计）、`Design/08-002`（联机远期）一致。

---

## 5. credits（许可汇总）

| 来源 | 许可 | 要做什么 |
|---|---|---|
| **音效（Kenney 等）** | **CC0**（免署名；`Design/18` 已定"CC0 优先"） | ✅ 建议**仍然在 credits 里写一行**（礼貌 + 万一有 CC-BY 混入） |
| **音效（若用到 CC-BY）** | CC-BY ⇒ **必须署名** | ⚠ 逐个核对，写进 credits（`roles/audio.md` 已要求登记来源与许可） |
| **GodotSteam** | ✅ **MIT**（`code2` 读了 `license.md` **正文**，原 ⬜ **已关闭**） | ⚠ **MIT 类仍要求署名** ⇒ **credits 里必须列一行**（"GodotSteam — MIT"）；许可文本来源 = 同一 tag 的 `license.md` |
| **Godot 引擎本身** | ⬜ **待核实**（Godot 的许可与署名要求在官方 FAQ） | 按 Godot 官方要求处理（引擎许可页/关于弹窗） |
| 🟡 **落点** | —— | 建议：**主菜单一个"许可 / Credits"页**（低成本、可断言：页面上列出的每个来源都能在 `roles/*.md` 找到出处） |

---

## 6. 待核实与决策点（**汇总，别在聊天里丢**）

| # | 事项 | 谁定 | 状态 |
|---|---|---|---|
| 1 | **GodotSteam 版本 ↔ Godot 4.7 的兼容性**（V-1/V-2/V-3） | 程序（§1.3 三步）+ 组长 | ✅ **已核实**：**v4.23.1 / SDK 1.65 / 支持 4.4+ ⇒ 可装**（§1.2；权威 = Codeberg） |
| 2 | **Steam AppID**（测试用/正式用） | 用户 | 🟡 **开发期用 `480` + `steam_appid.txt`**（§1.5）；**正式 AppID 待用户给** |
| 3 | **AI 披露的准确勾选与范围** | 用户 + 组长 | ⬜ 待核实（§3） |
| 4 | **商店页素材的尺寸清单** | 美术 + 组长 | ⬜ 待核实（§4 官方页） |
| 5 | **P1 的成就清单**（哪几个成就） | 设计 + 用户 | ⬜ 待立项（本清单只管链路） |
| 6 | **云存档冲突策略** | 设计 | ⬜ 待定（建议"较新者胜"） |
| 7 | GodotSteam 的 **credits 许可文本** | 组长 | ✅ **已核实 = MIT**（§1.2 / §5）⇒ credits 列一行 |

---

## 7. ✅ 本轮裁决（组长 2026-10-10）：**不安装，改为"准备就绪、一键可装"**

| 项 | 内容 |
|---|---|
| **裁决** | **本轮不安装 GodotSteam**，等用户给 **AppID** 后再执行 §1.4 的四步（那时才真正"一键可装"） |
| **理由 ①（能验到的层级有限）** | **P0 只能验到 L1**（"工程能起 + 全量测试零回归 + `class_name Steam` 可解析"）；**L2（真的连上 Steam）需要 Steam 客户端**，本轮验不了 ⇒ 装了也拿不到完整结论 |
| **理由 ②（有已知挂死形态）** | **`--import` 有已知挂死形态 `D-10`**（解析/加载失败 ⇒ `quit()` 不跑 ⇒ 进程无限运行、零输出）⇒ 在没有"验证收益"的情况下引入这个风险**不划算** |
| **⇒ 现在的状态** | ✅ **"准备就绪"**：版本已核实（v4.23.1 / SDK 1.65 / 支持 4.4+）· 核对法已前置（§1.3 读 `.gdextension` 的 `compatibility_minimum = "4.4"`）· 零回归顺序已定（§1.4 四步，含 **hash 清单**、⛔ 不用 mtime）· 许可已明（MIT）· AppID 方案已定（480 + `.gitignore` 先补） |
| ⛔ **本轮不做** | 不下载、不安装、不改 `project.godot`、不建 `steam_appid.txt`（**顺序**：先补 `.gitignore`） |

---

## 8. 出处锚点

- 裁决：**`D-110`③**（用户"现在就立项"）· **`D-23`**（**范围界定**：只针对"与 DSH 宿主不兼容的插件"，**不外推到游戏侧依赖**）· `D-38`（新增 `class_name` / 改 `addons` 后要让 Godot 扫一次工程）· **`D-10`**（`--import` 的已知挂死形态 ⇒ §7 不安装的理由 ②）· `D-66`/`D-67`（硬边与后处理 ⇒ 商店图必须整数倍放大）· `D-96`④（Boss 技能待设计 ⇒ 商店图不许承诺）· `Design/08-002`（联机远期）。
- 外部（**2026-10-10 已取到正文**，出处见 §1.2）：**权威 = Codeberg**（`codeberg.org/godotsteam/godotsteam/releases/tag/v4.23.1`）· 资产库 API JSON（`godotengine.org/asset-library/api/asset/2445`）· `license.md`（MIT）· Steamworks 文档（`contentsurvey` / `store/assets`）· ⚠ **GitHub 非权威**（release body 自认是 Codeberg 的 "overflow files"、org 多仓库 `archived`）· ⚠ `godotsteam.com` blog/changelog **仍未取到正文 ⇒ 只作线索**。
- 工程事实（实读）：`project.godot`（引擎 4.7 / 12 个输入动作）· `scripts/data/save_data.gd` + `save_io.gd`（本地存档：`user://save.tres`）· `Design/18 §1`（音效 = **CC0 优先**，来源与许可登记在 `roles/audio.md`）· `Design/22`（每关调色板 —— **与 Steam 无关**，列出只为说明"设计侧这批活是并行的"）。

**本规格的边界（没做的事）**：⛔ **未下载 / 未安装任何插件**（§7 裁决）· ⛔ 未改 `project.godot` · ⛔ 未创建 `steam_appid.txt`（先补 `.gitignore` 的要求见 §1.5）· ⛔ 未定义成就内容 · ⛔ 未给任何**像素尺寸**（§4 一律以官方页为准）· ⛔ **不改 `roles/*.md` 与 `AI-素材清单`（那是 `art` / 组长的）**。
