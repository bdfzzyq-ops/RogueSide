# AI 素材清单（Steam 披露用 · 照单填，不靠回忆）

> **用途**：填 Steam 商店页 / 内容披露里的"**是否使用 AI 生成内容**"时**照这张单填**。
> **纪律**（`D-114`② 的教训）：**凡不确定的一律标 `⬜ 待核实`**，不凭记忆写"应该是"。
> **口径**：本文只回答**三个问题** —— ① 哪些是 **AI 预生成**的 ② 哪些**不是 AI** ③ **有没有运行时生成**。
> **维护者**：美术（`art`）。**版本 v1.2 / 2026-10-17**（v1.1 = PixelLab 三件 48×48 道具；**v1.2 = 休息层 BGM `rest` + 5 个新 SFX key**，逐条见 `roles/art.md §42`）。**证据来源**：`AI-raw/`（PixelLab 原始产物，754+ 个文件）+ `tools/gen_assets.py`（程序化生成器）+ `.team/roles/art.md`（各批次留档）+ `assets/fonts/LICENSE-OFL.txt`。

---

## 1. ⭐ 一句话结论（可直接抄进披露表）

| 问题 | 结论 |
| --- | --- |
| **是否使用 AI 生成内容？** | ✅ **是** —— **全部为"离线预生成"的 2D 像素素材**（角色/敌人 8 方向贴图与攻击动画帧表、武器手持贴图与武器图标），工具为 **PixelLab**（第三方商用 API）。 |
| **AI 生成是否发生在运行时（玩家游玩时）？** | ⛔ **否。零运行时生成** —— 游戏运行期间**不调用任何生成式模型**；所有 AI 素材在开发期一次性生成、经人工后处理与校验后**作为普通 PNG 提交进仓库**，运行时只做贴图加载与旋转。 |
| **是否含 AI 生成的声音 / 文本 / 代码？** | ⛔ **否** —— 音效为**免费素材库 CC0** 音源；代码、设计文档、UI 文案均为人写。 |
| **素材是否可商用 / 是否已清洗** | ✅ 生成源为商用许可 API；生成物**逐张过了后处理**（调色板吸附到 `palette.gd`、硬边二值化 alpha、锚点校正）与**自动校验**（越界色 = 0 / 半透明 = 0 / 尺寸一致），报告见 `.team/roles/art.md` 各批次节。 |

---

## 2. ✅ **是 AI 预生成的**（工具 / 管线 / 落点 / 证据）

**工具**：**PixelLab**（`api.pixellab.ai`，商用订阅；账号额度见 `D-117`/`D-125`）。**无其他生成式工具**。
**共同管线**（每批都走同一套）：生成 → **调色板吸附**（最近邻到 `palette.gd`）→ **alpha 二值化**（`∈{0,255}`，硬边）→ 尺寸/锚点校正 → 横向帧表组装 → **逐文件自动校验**。

| # | 素材（落点） | 数量 | 生成方式（PixelLab 端点） | 证据 |
| --- | --- | --- | --- | --- |
| 1 | `assets/goblin8dir/<变体>/<方向>.png`（哥布林 4 型 × 2 皮肤 + Boss，静态 8 方向） | **80** | `rotate_character` 系列（1 张南向参考图 → 8 方向） | `AI-raw/gob8_*`、`gob_*__image.png`、`boss8_*`（各 8+8 张） |
| 2 | `assets/goblin8dir/<变体>/attack\|cast/<方向>.png`（**本轮新增**：战士/射手 `attack`、法师/祭祀 `cast`） | **32** | `create-character-v3` + `characters/animations`（南向 6~7 帧）→ 逐帧 `generate-8-rotations-v3` | `_art_preview/_t22/batch/**`、`roles/art.md §23.9` |
| 3 | `assets/animframes/<动作>/<方向>.png`（玩家 7 动作 × 8 方向） | **56** | 同上（角色 `97b62628…`；`idle/run/dash/hurt/dead` 为早批，**`melee` 9 帧 / `fire` 6 帧 为本轮重出**） | `AI-raw/rot_*`（754 张）、`cat_anim_*.meta.json`、`roles/art.md §23.9` |
| 4 | `assets/sprites/weapon_*_held.png`（手持武器贴图） | ⬜ **13 把**（数量待逐张核） | 图像生成端点（`AI-raw/w_*_raw__image.png`）+ 脚本后处理（描边/长度/挂点） | `AI-raw/w_*`（25 个原始产物）、`roles/art.md` task-17 节 |
| 5 | `assets/sprites/icon_weapon_*.png`（武器图标 16×16） | **13** | **由 AI 手持贴图派生**（同一套管线重出，`D-89`②） | `AI-raw/iconw*`（9）、`iconbow*`（2）+ `roles/art.md` task-9/15 节 |
| 6 | `assets/sprites/spr_player*.png` 的**早期 AI 试片产物** | ⬜ 待核实是否仍在用 | `create-image-pixflux`（`cat_48_*` / `cat_64_*` / `cat_96_*` / `cat_144_*`，是**参数试验**） | `AI-raw/cat_*_raw.meta.json` |
| 7 | **`assets/portraits/portrait_ranger.png`（成年立绘 · 游侠）** | **1**（320×360，**20 875 B**；md5 `7674c9802eb5`） | **`create-image-pixflux`**（`image_size 320×360`、`outline selective outline`、**`shading detailed shading`**、**`detail highly detailed`**、**`text_guidance_scale 12`**、`no_background true`、**`seed 4242`**、**`color_image` = 立绘色组色块图**）+ **后处理链**：**抠底 v4/v5**（边框连通泛洪，统一 `max` 度量；环清理只删"离背景比离人物色更近"的像素；贴外框的精确底色单独清）→ alpha 二值化 → **逐字节吸附到立绘色组 35 条本身** → 补洞 → **水平居中 + NEAREST ×1.0392 抬到本体高 345、脚底 y=359** → **去碎块整平（`task-48`）**：`median3×2 → 吸附到"本图 Top-12 色" → 3×3 模式滤波×2 → 还原保护清单（脸部 bbox / 剪影环 / 细线细节）`（噪声探针 flagged **12.6% → 7.8%**）→ **背景缺陷修复（`task-49`）**：**填头部（y≤62）"轮廓内透明缺失"**（判据＝7×7 邻域不透明占比 ≥50% **∩ 不贴剪影外侧**；⛔ 肩以下与臂-躯干/腿间**合法空隙一律保留**；头部残留 **271 → 0 px**）→ ⭐ **猫耳定向重涂（`task-50`）**：**耳内深色填充 → 发色金两档**，⛔ 保留 1px 描边 / 耳内粉肤 / 黑蝴蝶结 → ⭐ **猫耳耳根重涂（`task-52`）**：按**用户给定分界线**`s(x,y) = (x−181)·23 + (y−63)·19`（`s<0` 耳根侧 ∩ 右耳窗口 `x≥160,y≤80` ∩ 非剪影环，130 px / 2 块；线下方与窗口外各 0 改动）→ ⭐ **浅色高光恢复（`task-51`）**：以"背景修复前参照 `_t44/cand_r47.png`"逐处恢复被删浅色高光 61 px / 28 处 ⇒ 眼区近白 56 → 79、头/发 237 → 298 → ⭐ **补回被背景处理抠除的眼区透明块（眼白）4 块 / 45 px，填暖白 `#F9E5DB`（`task-53`）**；**另 4 块 / 33 px**（`(128,101)-(132,104)` 鼻梁 · `(90,92)-(91,97)`/`(86,93)-(86,98)` 脸颊-发际 · `(98,63)-(99,65)` 眉上发际）**判为正常空隙保留**（眼白洞未被覆盖的根因＝`task-49` 头部范围 `y≤62/<80` 未含眼睛 `y89~104`）。⚠ **纯 AI 生成 + 本地后处理（含规则化定向重涂/恢复，可逐像素复现），无人工手绘修饰**（两版手工像素修**已判定不可交付、未采用**） | `roles/art.md` **§二十六~§三十九**；原始产物 `_art_preview/_t44/raw_r47.png`；`_t44/cand_r47.png`（参照）；`_t48/cand_ranger_K12.png`；`_t49/cand_ranger_fix3.png`；`_t50/cand_ranger_final.png`；`_t52/cand_ranger_earbase2.png`；`_t51w/cand_ranger_white.png`；`_t53/cand_warm.png` |
| 8 | **`assets/portraits/portrait_samurai.png`（成年立绘 · 武士）** | **1**（320×360，**13 161 B**；md5 `1e757eab5561`） | **2026-10-10 第四版**（`task-44`）：同一套 spec（`detailed shading` / `highly detailed` / `tgs 12` / **`seed 4242`**）；服装槽位含 **`the skirt is split at the side from the hip down, her leg fully exposed from thigh to ankle`**；后处理同上（抠底/吸附/补洞/**NEAREST ×1.0455 抬到 345**）→ **去碎块整平（`task-48`）**：同第 7 行流水线（噪声探针 flagged **15.1% → 8.9%**）→ **清封闭孔隙（`task-49`）**：**角色内部残留背景色 6 处（232/136/55/32/28/8 px，含用户点名的"两脚之间" `(152,336)-(157,343)`）置 `alpha=0`** ⇒ 交付版**内部残留 0 个 / 0 px**（已含 <40px 小孔；且**未啃掉任何原本不透明的像素**：丢失 = 0）。⚠ **纯 AI 生成 + 本地后处理，无人工修饰**（**开衩露腿 ✅ / 转身方向读数首次为正**） | `roles/art.md` **§二十九 / §三十二 / §三十三**；`_t44/raw_samurai.png`；`_t48/cand_samurai_K12.png`；`_t49/cand_samurai_fix.png`；上一版留档 `_t43/old_samurai.png`（闭合长裙） |
| 9 | **`assets/sprites/spr_merchant.png` / `spr_blacksmith.png` / `spr_reward_chest.png`（休息层三件道具 · `task-80`）** | **3**（各 48×48、单帧；1 196 / 1 708 / 1 372 B；md5 `32c9463479c7` / `58c0bde11229` / `6336abd091b1`） | **`create-image-pixen`**（新端点；`image_size 96×96`、`outline single color black outline`、`detail medium detail`、`view low top-down`、`no_background true`、`seed 80480`）+ 本地后处理（裁 bbox → **吸附到 `palette_io.read_palette()` 42 色** → 按本体高 **NEAREST** 缩放到 44/44/30 → 贴 48×48 居中、脚底 y47）。奖励箱出到**第 2 版**（v1 斜视角 ⇒ 改"straight-on flat front view + 中央金锁"重出）。⚠ **纯 AI 生成 + 本地后处理，无人工修饰**；PixelLab 配额本轮 **7 代**（700→693） | `roles/art.md` **§41**；`AI-raw/prop_*__image.png`；`screenshots/t80_props_final_1x_4x.png` |
| 10 | **`assets/sprites/spr_slot_machine.png` / `spr_altar.png`（老虎机 · 恶魔祭坛 · `D-199`，程序侧代做美术）** | **2**（各 48×48 单帧、本体高 44；1 430 / 1 212 B；md5 `41bdd4e1f2a5` / `4836a76b24f0`） | **`create-image-pixen`**（`image_size 96×96`、`outline single color black outline`、`detail medium detail`、`view low top-down`、`no_background true`、**`seed 19801`**）+ 本地后处理（裁 bbox → 吸附 `palette_io.read_palette()` 42 色 → 按本体高 NEAREST 缩到 44 → 贴 48×48 居中、底边 y47）。祭坛出到第 2 版（v1 蜡烛读成"侧伸的手臂"⇒ 改"对称 + 直筒蜡烛"重出）。⚠ **纯 AI 生成 + 本地后处理**；PixelLab 配额本轮 **3 代**（693→690） | `_art_preview/t198_gen.py`、`_art_preview/_t198/**`、`AI-raw/prop_slot_machine__image.png` / `prop_altar_altar2__image.png`、`.team/DECISIONS.md` **D-199** |
| 11 | **商人 / 铁匠待机帧 + 交互立绘（`D-201`，程序侧代做美术）** | **6**（待机 `npc_merchant_idle_0/1`、`npc_blacksmith_idle_0/1` 各 48×48；立绘 `npc_merchant` 140×172、`npc_blacksmith` 80×100；md5 `f170ba1323c0` / `96b74d466f0f` / `e234b7b4bc37` / `baf432a1698c` / `2ef0a787e5da` / `23e5a222b1b3`） | **待机帧**：`/animate-with-text-v3`（`first_frame` = 原 48×48 精灵、`action` idle breathing、`frame_count 4`、`seed 20101/20102`、`no_background`）→ 取**前 2 帧**（第 3 帧起脸/身高漂移）→ 吸附 42 色、底边对齐 y47；**立绘**：`/create-image-pixflux`（正面胸像、`seed 20131/20122`、`no_background`，宽高须能被 4 整除）→ 吸附 42 色。⚠ **纯 AI 生成 + 本地后处理**；配额 690→678（12 代，含 6 代踩坑） | `_art_preview/t201_npc.py`、`_art_preview/_t201/**`、`.team/DECISIONS.md` **D-201** |
| 12 | `assets/goblin8dir/mummy_warrior_yellow/`、`mummy_archer_yellow/`、`mummy_priest_yellow/`、`desert_reaper_yellow/` | 4 角色 × (8 方向静态 + 8 方向 6 帧攻击/施法) = 32 静态 + 192 帧 | PixelLab `create-image-pixflux` → `create-character-v3` → `generate-8-rotations-v3` → `characters/animations`（`D-207`） | `D:\Project\_art_preview\_t207\` |
| 13 | `assets/goblin8dir/warrior_yellow/`、`archer_yellow/`、`mummy_{warrior,archer,priest}_yellow/` 的动作层 | 5 变体 × (idle 4 + walk 6 + hurt 4 + dead 6 + attack/cast 6) × 8 方向 = 5 × 208 帧 + 40 静态 | PixelLab `create-character-v3`(128) → `characters/animations`（template `breathing-idle` / `walking-6-frames` / `taking-punch` / `falling-back-death`，攻击走 `mode=v3`）（`D-211`） | `D:\Project\_art_preview\_t211\` |

> ⚠ **披露事实 ①：两张立绘的"画面内容"都做过本地最近邻重采样（不是纯生成尺寸）** —— 画布 **320×360 是生成器直出**；为满足"**同尺同底线**"（本体高 345、脚底 y=359），ranger 做过 **`NEAREST ×1.0392`**、samurai 做过 **`NEAREST ×1.0455`**（**只用最近邻、无插值**，硬边保持；代价 = 行/列厚薄不均约 4%）。
>
> ⚠ **披露事实 ③（新增 · 重要）：`negative_description` 在当前 API 里标 `(Deprecated)`** ⇒ 我们写过的负向词**可能从未到达模型**（这也是"负向堵不住姿态/细节"的实测原因）；⇒ **负向不构成任何质量保证**，交付质量以**正向 prompt + 本地后处理 + 人工看图**为准。
>
> ⚠ **披露事实 ④：背景是本地抠的，不是生成器给的透明底** —— `no_background` 在 **>200×200 不生效**（实测 alpha 全 255），`background_removal_task=remove_complex_background` 也**不给透明底**（实测不透明占比 1.000）⇒ 抠底一律本地做（连通泛洪 + 环清理 + 补洞）；`alpha` 随后**二值化**为 `{0,255}`。
>
> ⚠ **披露事实 ⑤：立绘"爱心开口在小腹"（按用户优先项）最终采用，但有三项如实登记的未达成**（用户 2026-10-11 裁决选 `r47` = `5eb203b306e2`，明确接受"侧身不达成"作为取舍代价）：
> - **(a) 微侧身未达成** —— `r47` 为**近正面**（脸部质心相对身体中线 ≈ 0；躯干带左右墨量不对称 −0.102，而历史版 `56c2f1dbbb94` 为 −0.173）⇒ **`rotated 25/40 degrees` 在这套 prompt 下都无法稳定复现侧身**；
> - **(b) 爱心"位置 ✅ / 读法 ⚠"** —— 心形**确实落在小腹**，但读起来像**"金色描边 + 暗芯的心形徽记/扣饰"**，**不是"布料开口露出肚脐"**（消歧句 `not a decoration or an accessory` 无效）；
> - **(c) 画面内容经过 `NEAREST ×1.0392` 等比放大**（332 → 345）以满足**同尺同底线**（本体高 345、脚底 y=359）—— **只用最近邻、无插值**，代价 = 行/列厚薄不均约 4%。
> 另：**两次本地手工像素修（`_t44/cand_ranger_heartfix*.png`）与其余形制候选（`cand_r46*` / `cand_r47b`）均经目视判定不可交付、未采用**（详见 `roles/art.md §29.8 / §三十 / §三十一`）。**交付版 = 纯 AI 生成 + 本地后处理（抠底/吸附/补洞/居中/放大），无人工修饰。**
>
> ⚠ **披露事实 ⑥：整体重生成会改"身份"** —— 同一 seed 下，prompt 里丢掉 **瞳色/发型/耳** 等身份锚点会**换脸换发**（实测：去掉 `golden eyes` 就变蓝瞳+直长发）⇒ 本项目立绘的 prompt **一律保留身份锚点三件套（金瞳 / 双马尾 / 猫耳）**。

> ⭐ **立绘专用色组（35 条 = 合并到既有常量 20 + 真正新增 15）**：只给立绘用的独立色组，**"游戏内 ≤48 色"不适用于立绘**（用户 2026-10-10 裁决）；清单（名/hex）见 `roles/art.md §二十六.3` 与机器可读版 `_art_preview/t34_final_palette.json`；由 `code2` 填入 `palette.gd` 的 `PORTRAIT_PALETTE`（`Color.html(hex)`，**逐字节**）。**自证**：两张 PNG 用色并集 **⊆ 该清单**（逐字节相等，越界 0）。


> ⚠ **注（重要，避免填错）**：**Boss 的 8 方向静态图**（`boss_goblin_king_*`）**已存在且是 AI 产物**（第 1 行含它）；
> 而 **Boss 的攻击动画帧表**（`Design/21 §1.5` 的 6 帧 × 8 方向）**本轮明确不做**（`D-96`④ 技能待设计）⇒ **尚未生成**。

---

## 3. ⛔ **不是 AI 的**

| 类别 | 内容 | 来源 / 许可 | 证据 |
| --- | --- | --- | --- |
| **音效** | `assets/audio/sfx/*.wav`（**23 个** = 12 个基线 + 6 个新增 key（`arrow`/`wave`/`heal`/`laser`/`enemy_windup`/`melee_whiff`）+ **本轮新增 5 个 key**（`forge_ok`/`forge_fail`/`chest_open`/`shop_refresh`/`recycle`）） | **免费素材库 CC0**（**全部 CC0 1.0 / Public Domain，免署名**）：**Kenney**（Interface Sounds / Impact Sounds / Sci-Fi Sounds；`kenney.nl`）+ **OpenGameArt「Swishes Sound Pack」**（`arrow`/`melee_whiff`，作者 artisticdude）。**来源已逐条核实**（不再是"待核实"）：新增 6 个 key 逐条源文件 md5 见 `.team/roles/audio.md §1.3`（3 个包 + Swishes，全 CC0）；**本轮 5 个新 key 与既有条目同源** = Kenney **Interface Sounds**（`click_004`/`maximize_003`/`scratch_001`/`scratch_002`/`minimize_002`）+ **Impact Sounds**（`impactMetal_heavy_000`/`impactMetal_heavy_001`/`impactMetal_light_000`）→ 产物 md5/时长见 `roles/art.md §42` | `roles/art.md` **§19.3**（含三个包的下载 URL + 包内 `License.txt` 原文 + 13 个源文件 md5）· **§42**（本轮 5 个 SFX：源文件名 → 产物 md5/时长 + 加工参数） |
| **背景音乐（BGM）** | `assets/audio/bgm/<key>.ogg`（**6 个 key** 见 `Design/18 §8`）。**截至 2026-10-17 已全部落地**（均实测 44 100 Hz · 立体声 · Ogg Vorbis）：`room` **1 767 874 B · 128.69 s · 109.9 kbps · md5 `8559a97cbb8e`** ｜ `boss` **999 343 B · 67.05 s · 119.2 kbps · md5 `f206e7d050af`** ｜ `menu` **1 704 816 B · 115.80 s · 117.8 kbps · md5 `ed436af9d4c6`** ｜ `rest` **1 902 471 B · 147.37 s · 103.3 kbps · md5 `227e6478c5f5463faaafcc041682966a`** ｜ `shop` **1 251 626 B · 98.46 s · 101.7 kbps · md5 `9df702c99223`** ｜ `settle` **1 351 159 B · 96.47 s · 112.0 kbps · md5 `9e3457377350`**。⭐ **6 首合计 8 977 289 B = 8.56 MB ≤ 10 MB**（`D-148`，故其余 5 首**无需重压**）。⚠ `room` 是**源文件整文件搬运**（md5 与源一致）；`boss`/`menu`/`rest`/`shop`/`settle` 是**本地转码产物**（md5 是本地产物、与源不同） | **免费素材库 CC0**（**OpenGameArt**，逐首在页面实测 License(s) 栏）：`room` ←「Insistent: background loop」· `boss` ←「Spacecrusher」· `shop` ←「Searching」· `settle` ←「EmptyCity: Background Music」—— 这**四首作者均为 `yd`**，且同属合集「All CC0 - Uploader: yd」；`menu` ←「8 Bit The Hero」（作者 **Sygil**，页面 License(s) = **CC0**）；`rest` ←「**Meadow Thoughts**」（作者 **Écrivain**，`https://opengameart.org/content/meadow-thoughts`，页面 License(s) = **CC0 1.0**，且列入 "CC0 Music"/"Cozy music"/"Safe Music" 合集）。**全部 CC0 1.0 / Public Domain，免署名** | `.team/roles/art.md` **§40**（逐首源 URL + 许可栏原文 + 转码命令原文 + 无缝自检值 + Godot import 产物）· **§42**（`rest`：源 1902471 B 处理链「裁静音尾 149.74→149.37 s + 尾-首跨淡 2.0 s 成环 → `libvorbis -q:a 5`」+ q3/q4/q6 弃用理由 + 无缝自检 + import 结果） |
| **字体** | `assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf`（7 053 672 B） | **第三方字体，SIL Open Font License**（OFL）—— 仓库内已随附 **`assets/fonts/LICENSE-OFL.txt`** | 目录实测（含许可证文件） ⚠ 再分发时的署名要求**以该 LICENSE 文本为准** |
| **程序化生成的素材**（脚本绘制，**非 AI**） | `assets/tiles/*`（地砖/墙/掩体/立面 **7**）· `assets/fx/*`（枪口闪光/命中/落尘 **6**）· `assets/ui/*`（准星标记 **1**）· `assets/sprites/` 里的早期图集与子弹/敌人贴图（早期批次） | **自研脚本 `tools/gen_assets.py`**（Python/Pillow **按代码画点**，可复现、连跑两遍 md5 一致） | `roles/art.md` §7.1/§8.1/§11/§12；`AI-raw/` 内**无** tiles/fx/ui 的原始产物 |
| **代码 / 设计文档 / UI 文案** | `scripts/**` · `scenes/**` · `tests/**` · `Design/**` · `.team/**` | **人工撰写**（含 AI 编程助手辅助，属工具辅助、非生成式内容） ⬜ 若公司口径要求单列"AI 辅助编码"，请按公司政策填 | —— |
| **手绘素材** | ⬜ **待核实**：未发现"人工在绘图软件里手绘"的记录；当前所有素材要么来自 `gen_assets.py`、要么来自 PixelLab + 后处理 | —— | —— |

---

## 4. ⛔ **无运行时生成**（务必在披露里写清）

- 游戏运行期间**不联网**、**不调用任何生成式模型**；没有"AI 动态生成关卡/贴图/对话"的逻辑。
- 所有 AI 素材在**开发期一次性生成**并作为**普通 `.png`** 提交进仓库；运行时只有：贴图加载、`rotation`/`flip`、`hframes` 切帧。
- 证据：运行时脚本里**不存在任何生成式 API 调用**（`scripts/**` 无 Pixellab/HTTP 生成调用；素材由 `Assets/` 直接读）。

---

## 5. ⬜ 待核实清单（填 Steam 前请逐条消掉）

| # | 待核实项 | 怎么核 |
| --- | --- | --- |
| 1 | `weapon_*_held.png` 到底**几把走 AI**、几把是脚本绘制 | 逐张比对 `AI-raw/w_*` 源与 `assets/sprites/weapon_*_held.png` |
| 2 | `icon_weapon_*`（13 张）的最终来源批次（AI 直出 or 由贴图派生） | 看 `tools/gen_assets.py` 的图标函数是否读 AI 源 |
| 3 | 早期 `spr_player*.png` / `spr_enemy_*.png` 是否含 AI 试片产物 | 比对 `AI-raw/cat_*_raw` 与现用图集 |
| 4 | ~~**新增 6 个音效 key** 的具体来源与许可~~ ✅ **已核实（2026-10-17，art）**：6 个 key = `arrow`/`wave`/`heal`/`laser`/`enemy_windup`/`melee_whiff`；来源 = **OpenGameArt「Swishes Sound Pack」**（作者 artisticdude，CC0 1.0，页面 License(s) 栏）+ **Kenney** Impact Sounds（`impactBell_heavy_003/002`）/ Interface Sounds（`maximize_009`/`maximize_006`）/ Sci-Fi Sounds（`laserLarge_001`），**6/6 全 CC0 ⇒ 无署名义务**；逐条源文件 md5 + 包内 `License.txt` 原文见 `.team/roles/audio.md §1.3` | ✅ **已核（不用再核）**；与 `roles/art.md §19.3` 的 Kenney 三包口径一致 |
| 5 | 字体 OFL 的**署名/再分发**要求 | `assets/fonts/LICENSE-OFL.txt` |
| 8 | **立绘色组是否已落 `palette.gd`**（`PORTRAIT_PALETTE`，`code2` 负责） | 清单已交 `code2`；填完后 `g06::_test_portrait_palette` 会自动"PNG 用色 ⊆ 色组"断言 |
| 9 | 立绘的 `.import` 是否已生成 | 组长跑 `--import`（我不跑 Godot） |
| 6 | PixelLab 的**服务条款**是否要求"AI 生成"声明（订阅计划 Tier 1） | PixelLab ToS（`pixellab.ai`）⬜ 需组长/用户核 |
| 7 | 是否需要在披露里单列"AI 辅助编码（Copilot/Cursor 类）" | 公司/法务政策 |

---

## 6. 出处锚点（不按行号）

- 批次留档：`.team/roles/art.md` **§13**（外源资产验收器 + AI 直出判据）· **§14**（上限 24→48 for AI 重绘，`D-66`）· **§16**（PixelLab 实测修订 `D-67`）· **§19**（音效 CC0 来源与许可）· **§23.7~§23.9**（本轮 8 方向/帧表批量的实测单价、方向顺序、抽检）· **§40**（BGM 5 首转码批：源 URL/许可/命令/自检/import）· **§41**（`task-80` 休息层三件 48×48 道具：PixelLab `create-image-pixen` 参数、后处理链、风格取舍、配额 7 代）· **§42**（2026-10-17 批次：BGM `rest` + 5 个新 SFX `forge_ok`/`forge_fail`/`chest_open`/`shop_refresh`/`recycle`，含源 URL、许可原文、处理命令原文、逐文件实测值、`--import` 结果）
- 裁决：`D-66`（AI 重绘的色表空间）· `D-67`（AI 直出可行性判据）· `D-89`②（图标由贴图派生）· `D-96`④（Boss 技能/动画本轮不做）· `D-110`⑥（每关调色板）· `D-117`/`D-125`（PixelLab 额度与 4 条 API 事实）
- 生成器：`tools/gen_assets.py`（程序化，非 AI）；原始产物目录 `AI-raw/**`（只作开发期留档，**不参与游戏运行**）
