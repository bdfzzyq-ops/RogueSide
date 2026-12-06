> **本卡已瘦身（2026-10-17）**：正文只留「职责卡 / 对外需求 / 最近 240 行」。
> 33 段历史全文在 `code.archive.md`（**未删**）。
> 取旧结论：`grep -n "<关键词>" code.archive.md` → 按行号 read offset/limit，**别整文件读**。


> **本卡已瘦身**：正文=## 索引 · 已归档段落（行号 = archive.md 内该段标 + ## 职责卡（常驻） + ## 四、对外需求 + ## 三十九、task-49（I1）**第一件 #6**：`curr + ## §32 task-45（2026-10-11）· **教训：`；历史 5 段全文在 `code.archive.md`，用时先 grep 别整读。

## 索引 · 已归档段（行号 = 归档文件内该段标题所在行）

- ## 一、职责卡（代码侧架构三原则） → `code.archive.md:7`
- ## 最近交付（自动保留，旧交付见上方索引） → `code.archive.md:26`
- ## 三十六、task-41（武器朝向）：**部分可判、部分必须靠眼睛**（如实报，不猜） → `code.archive.md:29`
- ## 三十七、task-39（刀=类型）+ task-42 的 C（敌方 8 方向层） → `code.archive.md:75`
- ## 三十八、task-46（L1）**第一片**：商店纯逻辑（定价 / 货架 / ⭐ 原子交易）—— 交付；**第二片未做** → `code.archive.md:119`

---

## 索引 · 已归档段落（行号 = archive.md 内该段标题所在行）

- ## 二、真值表（11 条，逐条带「文件 + 行号/常量名」） → `archive.md:7`
- ## 三、与 `Record/12` 的差异清单（可直接交给设计回写） → `archive.md:139`
- ## 五、第 2 轮：主菜单 / 大厅 / 设置 / 结算 + 存档（截至 2026-10-08 22:0x） → `archive.md:189`
- ## 六、C19 开火镜头震动（用户直接指令，2026-10-08 22:5x） → `archive.md:258`
- ## 七、P-01-B 视觉高度轴（2.5D 方案①，2026-10-08 22:1x） → `archive.md:351`
- ## 八、P-01-B2 代码收口：`launch_v0` 220→300 + 参数逐项对平 + 真实通过率 + C19 复核 → `archive.md:476`
- ## 九、C25 局内暂停界面 + C26 F12 开发者模式（任务板 C25/C26，2026-10-08 23:1x） → `archive.md:589`
- ## 十、C32 相机贴边 + C33 武器视觉抬升 + C34 影子 alpha + C30 判定收窄 + C29 fire/melee 动画（2026-10-08 23:2x~23:4x） → `archive.md:760`
- ## 十一、task-8（B1）：设置项不刷新 + 拾取掉落 + 滚轮换武器 + 开发者敌人复活 → `archive.md:923`
- ## 十二、task-10（B3）：C28 地形 2.5D 程序接线（顶面 + 南向立面，用户二次强调） → `archive.md:1057`
- ## 十三、task-11（B4）：武器图标 / 手持武士刀 / 拾取高亮接线 → `archive.md:1143`
- ## 十四、task-18（手持枪械贴图不可见）+ D-45（`muzzle_offset` 22→30） → `archive.md:1238`
- ## 十五、task-13（`in_progress`，已完成一半） → `archive.md:1282`
- ## 十六、task-13 第二片（`code2` 接手）：B 键接线 + 三专线拾取 + 4 项属性 + 6 组测试 → `archive.md:1307`
- ## 十七、task-13 结案留痕：组长独立复跑 + 两条报请项的裁决（2026-10-09 09:2x） → `archive.md:1374`
- ## 十八、task-22（H1）：C1 弹药 / 换弹实现 —— 必接 5 项 + 键位方案变更 → `archive.md:1414`
- ## 十九、task-23（I1）：HUD 重构 —— 血量单条 / 弹药条在下方 / 武器名+预览右下圆圈 → `archive.md:1515`
- ## 二十、D-52（2026-10-09 用户裁决）：冲刺时也可以换弹 → `archive.md:1589`
- ## 二十一、task-24（J1）：掉落系统 **第一片（数据层 + 抽样）** —— ⚠ 只交了 6 项里的 1~4 项 → `archive.md:1626` `⚠坑`
- ## 二十二、task-24（J1）收尾：`D-62` 改名 + `D-63` 7:3 + **第二片（发放 / 拾取）** —— task-24 完成 → `archive.md:1692`
- ## 二十三、task-25（K1）：修三条（① 切枪刷 HUD / ③ 震动默认标准 / ④ dev 拾取也掉落） → `archive.md:1759`
- ## 二十四、task-26（L1）：装备页 5×5 外圈 16 槽 + 中心一整片角色预览 + 右半屏 5×5 背包 25 格 → `archive.md:1810`
- ## 二十五、task-28（N1）：立体感 A/B 落地（A = AO 接地暗带 / B = 影子「偏移 + 双层」） → `archive.md:1920`
- ## 二十六、追加裁决：**删除「背包」页签**（组长 2026-10-09，排在 task-26/28 之后） → `archive.md:2008`
- ## 二十七、task-32（Q1）：A1 玩家族放大 + 新 8 方向图集**接进真机** → `archive.md:2043`
- ## 二十八、task-33（R1）：7 个动作动画接进玩家（idle/run/dash/hurt/dead/fire/melee） → `archive.md:2153`
- ## 二十九、task-33 追加裁决：「**面朝方向 ≠ 跑动方向**」→ 方向来源**按状态分档** → `archive.md:2238`
- ## 三十、task-33 续：「多方向素材语义不成立」的应对（组长 2026-10-09 叫停） → `archive.md:2294`
- ## 三十一、task-34（S1）：9 把新武器手持接线 + 近战挥砍位移 + 走路抖动**实测定位** → `archive.md:2378`
- ## 三十二、task-35（T1）：丢弃（Q / 拖出）+ 抛物线 + snap/相机 A/B → `archive.md:2467`
- ## 三十三、task-36（U1）：手持物（Z 使用）+ HUD 两处新增 + 副武器切换叠化 → `archive.md:2549`
- ## 三十四、task-37（V1）：9 把新武器照 `Design/16` 填数值 → `archive.md:2609`
- ## 三十五、task-38（BUG-1/BUG-2）+ task-40：回血可感知性 · 障碍物遮挡 · 影子裁剪 → `archive.md:2662` `⚠坑`

---


###职责卡（常驻）

# 程序角色卡（code-owner）

> 写作用域：`scripts/**`、`scenes/**`、`tests/**`（本轮**只读**，未改任何代码/场景/测试）。
> 本文件由程序会话维护；共享层（`AGENTS.md`、`.team/STATE|BOARD|INTERFACE|DECISIONS`）由组长独占。
> 建档：2026-10-08（R1-3）｜依据：`D:\Project\Game` 实际代码逐行核对（未运行测试、未构建、未启动游戏）。
> 真值优先级：**代码实际内容 > 用户当前指令 > `Record/11` > `Record/12`（可能过期）> `美术规范.md`**。

---



###四、对外需求

### 向设计（`Record/`）

1. **回写 `Record/12`**：按 3.1 的 15 行清单逐条改；重点是 **§6（`:186-255`）整块作废**（zoom 0.75 / 地砖 48 / 掩体 96/144 / 38px 判定 / 独立 `CanvasLayer`），而 §2.5（`:100,:103`）**反而是对的，要保留**。
2. **`STATE.md §8-1` 的引用要重述**：`1152×720` / `960×600` 已不在 `Record/12` 文本里；现存矛盾是 §2.5 vs §6（见 3.1 末尾）。
3. **P3 弹药系统（Q-01）请尽快定规则**：程序侧目前是无限弹药，**任何一条都必须先有字段定义**（是 `WeaponData` 上的 `magazine_size/reload_time`，还是 `CharacterData` 上的 `mana/max_mana/regen`，或两者）——它决定新武器与角色特质要不要各加一层，**属于接口变更**。定案前程序不写任何弹药代码。
4. **D5 的 13 部位盔甲槽（Q-03）**：现在**完全无数据模型**。若要做，请给「部位名清单 + 每部位的属性影响 + 与 2 武器槽的关系」；程序侧建议先落 `scripts/data/`（不碰 `weapon_holder`），避免与双武器槽的 15 槽方案打架。
5. **暴击（B1）**：结算链路已通（`hitbox.gd` / `bullet.gd` / `bullet_spawner.gd`），**只差数值来源**。请给「哪些武器/装备给多少 `crit_chance`」，程序侧只改 `weapon_library.gd` 或装备数据，一行接线都不用改。
6. **`interact` 动作已在代码里**（默认 F、可在设置里改），但 `Record/` 里没有对应的拾取/交互规则条目 → 请补 01/03 类条目（拾取判定范围、UI 提示），否则这个键将一直空转。

### 向美术（`assets/`、`美术规范.md`）

1. **代码侧不做任何缩放**，视觉尺寸 1:1 就是占屏尺寸（`player.tscn:59-61`、`weapon_library.gd:17-19`）。所以素材超预算会**直接**变成手感偏差，不会由程序"顺手缩放"补偿。
2. **子弹**：代码按武器把碰撞体设为 12×8 / 10×7 / 10×8（`weapon_library.gd:67,87,107`），但贴图是 16×16 → 视觉 16px、判定 12px。素材重出到 **12×12** 后**程序不需要改任何代码**。
3. **角色帧**：当前素材在 48×48 格内画 42px（`player.tscn:61` 注释），代码侧无缩放、无偏移 → 重出到 **36px 视觉**后程序同样不用改。
4. 玩家动画帧名程序实际使用只有 **`idle / walk / dash / hurt / dead`**（`player.gd:142-153`）；规范要求的 `fire` / `melee` **当前没有被 `play()` 调用** → 若要出帧，需先与程序约定"攻击态播哪一帧"，否则出了也不会被播放（属 `⚠ 接口变更`）。

### 向组长（`.team/**`）

1. **请更正 `STATE.md §1`**：「主场景 `res://scenes/main.tscn`」应改为 **`res://scenes/main_menu.tscn`**（`project.godot:13`）；`main.tscn` 是关卡场景。
2. **请更正 `STATE.md §2` 与 `INTERFACE.md §3`**：输入动作是 **10** 个，漏了 **`interact`（F）**——它已进入可重绑定列表，属接口项，已标 `⚠ 接口变更`。
3. **请更正 `INTERFACE.md §5`**：`res://scenes/main.tscn` 不是主场景。
4. **`STATE.md §6` 的测试数**：应为 **28** 条（`tests/auto_test.gd:60-89`），且本轮**未运行**、通过率未知；「45 项全绿」不得再作为已核实事实。
5. **R2 候选任务的技术备注**：C1（弹药）与 C4（13 部位盔甲）在程序侧是**从零建数据模型**，不是接线；C6（`Record/12` 回写）可直接用本文件 3.1 表执行，无需再核代码。
6. **低优先级代码卫生（本次未改，留 R2）**：`scripts/level/game.gd:153` 的 `var pillars := _build_pillars()` 与成员变量 `pillars`（`:78`）同名遮蔽（GDScript 会有 shadow 警告），当前逻辑无害（`:154` 立刻 `self.pillars = pillars`）但建议改名。

---



###三十九、task-49（I1）**第一件 #6**：`current_stage()` 接真实关号 —— 交付；**#1/#2/#3 未做**

> **来源**：`Design/19-关卡模板规格.md` `§3.4`「做第二关前必须先拆的 7 处」。
> 组长指定：**先做性价比最高的 `#6`**；`#1/#2/#3` **必须同批**（只拆一处会得到"两套真相"）；
> `#4/#5`（地形链）与 `#7`（数量曲线）留下一轮。
> **结果**：**`检查 1017 项 / 失败 0 项 / RESULT: PASS` / 退出码 0**（接手基线 1006 ⇒ **+11**）。
> 单实例 headless 直写 `.team/tools/_code2_t49_test.log`（**全程没加管道**）。
> **快照**：`scripts/level/game.gd` **AA17705F** · `tests/auto_test.gd` **B18BBDF2**。

### 39.1 `#6` 交付（按**函数名**定位，不信行号 —— 组长提醒行号已漂两次）

| 改动 | 落点 | 说明 |
| --- | --- | --- |
| 新增 `var run_stage: int = 1` | `game.gd`（`run_gold`/`run_materials` 旁，**按名字找**） | **`current_stage()` 的唯一真相源**；注释写明"房图未落地（`Design/19 §2 C-3`）⇒ 先由流程写入变量"，正是 `§3.4 #6` 允许的做法 |
| `current_stage()` ⇒ `return maxi(run_stage, 1)` | `game.gd::current_stage()`（原 `return 1`） | **不再恒 1**；`<1` 夹到 1（阶段表从大关 1 开始）；`drop_loot()` 本就读它 ⇒ 档位/系数自动跟随 |
| `_start_run()` 里 `run_stage = 1` | `game.gd::_start_run()`（`run_gold = 0` 旁） | 新一局复位，否则第二局会"继承"上一局关号 |
| **两条组长裁决留痕**（只落注释，未排房图） | `game.gd::BOSS_ROOM_INDEX` 旁 | ① **休息层 = 房图「列 n−1」**（`D-54`）；`Design/17 §4-①` 的"建议第 3 间"**作废**，且**不要**再写死 `REST_ROOM_INDEX` 之类常量；② **本轮不做"每关一套调色板"**（与《美术规范》§六冲突）⇒ 关卡专属只落**已有的敌人皮肤调色映射**（`Design/14 §2.0.1`） |

**第 1 关行为逐字不变**：默认 `run_stage = 1` ⇒ 档位不上移、系数 ×1.00，与 `return 1` 时代等价（有断言钉住）。

### 39.2 ⭐ 断言鉴别力（`D-95`：如果功能是假的，它会红吗？）

桩实现 `return 1` 会在**三条**上当场红：① `run_stage = 3` ⇒ `current_stage() == 3`；
② 下游三连（`stage_index(3)=2`≠`0`、系数 ×1.45≠×1.00、档位期望 > 阶段 1）；
③ ⭐ **用 `current_stage()` 真抽 500 次**：大关 5 ⇒ 上移 +3 ⇒ **不可能出现下标 <3 的档**（桩实现会抽出大量 0~2 ⇒ 必红）
—— 这条比"断言一个数字"强，它证明**注入的关号真的进了抽档路径**。另有两条负向（`0`/`-5` 夹到 1）+ 新一局复位。

### 39.3 ⚠ **未做**：`#1/#2/#3`（必须同批；我这一轮上下文余量耗尽，**没开始**，未留半成品）

| # | 未做 | 读规格后确认的落点 |
| --- | --- | --- |
| #1 | `_spawn_enemies()` 里 `ENEMY_RANGED if is_ranged else ENEMY_MELEE` 的**硬编码二选一** | 改成从"关卡定义的敌人名单"取（与 #2 的新类型表同源） |
| #2 | `GoblinData.TYPES` 是唯一敌型表、类名绑死"哥布林" ⚠ **不要改类名**（`Design/14` 与测试都在引用） | **抽出通用 `EnemyTypeData`**，`GoblinData` **降级为"第 1 关的实例数据"**；⚠ **`GoblinData` 的公开 API（含 `TYPES`）必须保持可用**，否则 1006 项里的引用会红 |
| #3 | `game.gd` 的 `ENEMY_SCENES`（2 个 preload） | 与 #1 同步；⚠⚠ **`_spawn_dev_goblins()` 依赖它 ⇒ 必须同步**（否则 dev 房间少摆/错摆） |
| #3b | ⚠ **别落下 Boss**：`BOSS_ROOM_INDEX` / `_spawn_boss()` / `all_boss_variants()` | 新结构要把 Boss 纳入（Boss 也是"关卡的敌人内容"） |
| — | `#4/#5`（地形链）/ `#7`（数量曲线）/ `LevelDef` 定名 | 组长已划到下一轮；**`LevelDef` 本轮未定名 ⇒ 没有回写 `Design/19 §4/§5`**（符合组长"若定名才回写"） |

> **给接手的人**：`#1/#2/#3` **必须同批**；开工前先跑全量确认基线，并**先 grep 全库对 `GoblinData.TYPES` / 类名的引用**
>（`Design/14` + 测试都在用），再动结构。

### 39.4 ⚠ 我**没做** `#1/#2/#3`（上下文耗尽，按组长授权停边界）—— 但把**按函数名核实的现状**与落点抄在下面

> 以下每条都来自**本轮实读**（不是推测），给下一个接手的人省一遍侦察。
> 我**没有**动任何文件 ⇒ 工作区仍是 **1017/0/PASS** 的可用状态。

**现状（实读位置，按名字）**：

| 现象 | 位置 | 关键细节 |
| --- | --- | --- |
| 两个硬编码场景常量 | `game.gd::ENEMY_MELEE` / `ENEMY_RANGED`（`const`，文件头部） | 只有 2 个场景：melee / ranged |
| `ENEMY_SCENES` 数组 | `game.gd`（`Array[PackedScene]`，**index 0=melee / 1=ranged**） | 被 **`_spawn_dev_dummies()`**（`for ti in ENEMY_SCENES.size()`）与 **`_spawn_dev_goblins()`**（`ENEMY_SCENES[0] if key=="melee" else ENEMY_SCENES[1]`）依赖 |
| **硬编码二选一** | `game.gd::_spawn_enemies()` 内 `var scene := ENEMY_RANGED if is_ranged else ENEMY_MELEE`（`is_ranged` 同函数上方按 `ranged_count` 算） | ⚠ **难度口径**：`count = clampi(2 + room_index/2, 2, 8)`、`ranged_count = clampi(1 + room_index/3, 0, count-1)` ⇒ **#7 留下一轮 ⇒ 这两个式子一位都不能动**，只把"第 i 个用哪**型**"换成按名单取 |
| Boss | `game.gd::_spawn_boss()` | `ENEMY_MELEE.instantiate()` + `variant_id = &"boss_goblin_king_yellow"` ⇒ Boss 也吃 `ENEMY_MELEE` 这个常量 |
| 敌型表 | `goblin_data.gd`：`class_name GoblinData` + `const TYPES`（**5 条**：warrior/ranged/priest/mage + 1 条 `boss: true`；每条含 `skins` / `scene: "melee"\|"ranged"` / `behavior` / `note`） | 静态助手：`all_types/skins_for/variant_id/all_variants/all_boss_variants/type_of/skin_of` —— **这些名字全库在用（`Design/14` + 测试）⇒ 一个都不能改** |

**落点（建议实现顺序，全部按名字定位）**：
1. **新增 `scripts/data/enemy_type_data.gd`（`class_name EnemyTypeData`）**：把 `TYPES` 的**每条形状**抽成通用结构（`id` / `scene_key` / `skins` / `behavior` / `note` / `is_boss`）+ 那 8 个静态助手的**通用实现**（不绑"哥布林"这个名字）。
2. **`GoblinData` 降级为"第 1 关的实例数据"**：`class_name GoblinData`、`const TYPES`（**内容一字不改**）、8 个静态助手**全部改为转发**到 `EnemyTypeData` ⇒ **旧引用零改动**（这是"不破坏 1017 项"的关键）。
3. **`game.gd` 引入"敌型 → 场景"注册表**（替代 `ENEMY_MELEE/RANGED` 两个常量）：键 = 敌型 id，值 = `preload`；**`ENEMY_SCENES` 保留为"注册表的取值快照"**（dev 两个调用点继续可用，或同步改成遍历注册表 —— 二选一，但要**同时改两根调用点**）。
4. **`_spawn_enemies()` 改为按"第 1 关敌人名单"点名**：新增 `const LEVEL1_ENEMY_ROSTER: Array[StringName]`（warrior/ranged 等）⇒ 用 `ranged_count`/`count` **不变**，只把"第 i 个取哪型"从 `is_ranged` 二选一换成按名单取（名单里挑 `scene_key` 匹配 melee/ranged 的型）。
5. **Boss 纳入**：`_spawn_boss()` 改成从注册表按 Boss 的敌型 id 取场景（别再吃 `ENEMY_MELEE`）。
6. **dev 模式同步**：`_spawn_dev_goblins()` 的 `ENEMY_SCENES[0/1]` → 注册表；`_spawn_dev_dummies()` 的遍历同步。

**⚠ 防假通过（组长点名这条特别容易假通过；`D-95`）**：只断言"4 型都能生成"**不够** ——
`is_ranged` 二选一的旧实现**也可能偶然通过**。两条一起上：
- **结构断言**：`game.gd` 里**不再存在** `is_ranged` 那个二选一表达式（读源码文本断言，或断言 `_spawn_enemies()` 不再引用 `ENEMY_MELEE/ENEMY_RANGED`）；
- **互斥组合强制区分**：临时把名单设成**两型都同属一类**（例如两个都是 `scene_key = "ranged"` 的型）⇒ 断言**生成的敌人里没有任何 melee 型**。旧实现会因为 `is_ranged` 分配而**至少产出一个 melee** ⇒ **必红**。


---



###§32 task-45（2026-10-11）· **教训：`z` 有值 ≠ 画面可见**（视觉高度轴的"隐藏层"陷阱）

**现象**：带方向层的敌人（= 现在游戏里普通敌人的真实外观）**上抛/入场弧在画面上完全不可见** ——
`visual_height.z_visual` 明明到 49.5/69.0，**图里一直贴地**（只有影子在缩）。
**影响**：`D-115`④「不同攻击上抛应当不同」与「敌人从黑暗中跳进来」**在真实外观上体现不出来**。

**成因（三条叠起来才致命）**
1. `visual_height.gd` 的抬升只写给 `Visual/Body`（以及 `_lifts` 里登记过的节点）；
2. `enemy_base.gd` 在**方向层就绪时 `body.visible = false`**；
3. 方向层 `DirSprite` 是 `_update_dir_layer()` 里**运行时 `Sprite2D.new()`** 建的 ⇒ **从未登记**。

⇒ 抬升被画在**隐藏节点**上：数据对、画面无。**已有的断言全绿也没用**（它们只看 `z` 数值）。

**修法（口径，按名字定位）**
- `visual_height.gd` 增 `register_visual_node(node)` / `unregister_visual_node(node)` / `lift_count()`：
  **直接登记节点**（不走 `NodePath`），幂等，登记时立刻按当前 `z_visual` 施加一次（避免"先贴地一帧"）。
  ⚠ 语义与 `Body` 同一口径：只写 **Y**、基准 = 登记那一刻的 `position`。
- `enemy_base.gd::_update_dir_layer()`：**建好 `DirSprite` 就登记**（幂等）。两层（`Body`/`DirSprite`）都抬
  ⇒ 谁可见都对 ⇒ **不需要"切换抬升目标"**。
- 同一函数里补一条**切层纪律**：`variant_id` 为空 ⇒ 除了隐藏方向层，还要 **`body.visible = true`**
  （原来那条分支不碰它 ⇒ 从有方向表切到空 variant 时**两套视觉都不可见**）。

**断言纪律（本教训的可执行形式）**：⛔ **只断言 `z` 不算**。必须断言
**"当前可见的那一层"的 `position.y` 真的变了**（`g06::_test_dir_layer_lift_visible()`：
方向层 ON ⇒ `DirSprite` 上移 49.0px；**负向**：去掉登记 ⇒ `z` 仍 49.0 而可见层位移 **0.00px** ⇒ bug 原样复现）。
**玩家侧无此 bug**（结论）：`Visual/DirSprite` 与 `Visual/AnimSprite` 是**场景节点**且在
`player.gd::_ready()` 里 **显式 `set_lift_paths()`**（`g04::_test_player_visible_layer_lift()` 双向证明：
结构 + 行为；实测可见层 `AnimSprite` 上移 48.97px）。

**通用教训（写给下一个人）**：凡是"**运行时新建的视觉节点**"参与任何**全局视觉变换**
（抬升 / 显隐 / 调色 / 闪烁），就必须在**创建处显式登记**；而**任何只验数值的断言都可能漏掉"画在隐藏节点上"** ⇒
涉及视觉的改动，判据里要有**"可见性 + 可见层的实际位移/像素"**这一维。
（`GDScript` 附带一个坑：`Array.erase()` 收的是**值不是下标**，`Array[Dictionary].erase(int)` **静默不删** ——
`unregister_visual_node()` 第一版就栽在这上面，负向实验因此假绿。）


