# code · 历史段全文归档（自动切分，原文未改动）

> 旧交付 / 旧判定原文在此，不随会话加载。
> 取用：`grep -n "<关键词>" code.archive.md` → 按行号 read offset/limit。

## 一、职责卡（代码侧架构三原则）


程序会话**独占**代码与场景与测试的写权；需求必须落到这三条边界里，否则会被写死、无法扩展。

1. **攻击参数全部由 `WeaponData` 驱动**，不写死在玩家脚本。
   出处：`scripts/data/weapon_data.gd`（全字段 `@export`，行 23–59）；`scripts/level/game.gd:120-126` 加武器只调 `WeaponLibrary.create()`。
   → 后果：加一把武器只改 `scripts/data/weapon_library.gd` 的 `all_ids()`（行 28–29）+ `create()` 分支 + 一个构造函数。
2. **敌我隔离靠物理层 1–7，不写 `if` 判断**。
   出处：`project.godot:92-100`（layer_names 1–7）；`scenes/player.tscn:28-29`（layer=2, mask=5）；`game.gd:227`（门 trigger 只 mask 第 2 层）。
3. **角色能力分三层（特质 / 主动 / 被动），不混成一个列表**。
   出处：`scripts/data/character_data.gd:28-48`（特质组）与 `38-45`（主动技能：位移）；被动仅留字段未实现（`character_data.gd:9-13` 注释）。

**程序侧纪律**：`Record/` 只允许设计写、`assets/` 只允许美术写；跨角色需求写本文件第四节，不直接改别人的权威文件。

---



## 最近交付（自动保留，旧交付见上方索引）


## 三十六、task-41（武器朝向）：**部分可判、部分必须靠眼睛**（如实报，不猜）

> **实机取证**：`screenshots/anim_facing_<id>.png` ×13（`AimPivot` 朝 +X 逐把拍，日志
> `.team/tools/_code3_facing.log`）+ 拼图 `screenshots/facing_all_zoom.png`。
> 脚本：`.team/tools/_code3_facing_probe.py`（字节比对）· `_code3_facing_probe2.py`（尖端量测）。

### 36.1 客观可判：当前渲染的到底是哪一版（**逐字节比对**）

| 组 | 结论 |
| --- | --- |
| **5 把近战**（katana/sword/dagger/rapier/spear） | 当前 `assets/sprites/weapon_<id>_held.png` **逐字节 = `_B_<id>.png`** ⇒ **确实是"翻转版"** ✓（与组长说法一致） |
| **6 把枪 + bow/staff** | ⚠ `AI-post/_A_*/_B_*` **只做了这 5 把近战**，枪**没有参照图** ⇒ 无法用参照确认 |
| 附带发现 | 枪的贴图已从 `AI-post/` 进驻 `assets/sprites/weapon_<id>_held.png`，我的"候选路径"如期自动切到 canonical（**没改一行代码**） |

### 36.2 量测（判据：尖端 = "收成一个点"的那一端；比"平均厚度"可靠）

| id | 左端末列 / 带内最大 | 右端末列 / 带内最大 | 判定 |
| --- | --- | --- | --- |
| `pistol` | 10 / 10 | **3 / 3** | 尖端在右 ⇒ **A（不翻转）** ✓ |
| `smg` | 4 / 5 | **1 / 1** | 尖端在右 ⇒ **A** ✓ |
| `rifle` | 3 / 6 | **2 / 3** | 尖端在右 ⇒ **A** ✓ |
| `sniper` | 3 / 5 | **1 / 1** | 尖端在右 ⇒ **A** ✓ |
| `laser` | 3 / 5 | **2 / 2** | 尖端在右 ⇒ **A** ✓ |
| **`staff`** | **2 / 2** | 3 / 3 | ⚠ **尖端在左 ⇒ 当前是反的（要翻）** |
| **`spear`** | **1 / 3** | 3 / 3 | ⚠ **尖端在左 ⇒ 当前是反的（要翻）** |
| `shotgun` | 3 / 4 | 3 / 3 | ❌ 两端同厚 ⇒ **指标失效** |
| `bow` | 3 / 3 | 3 / 3 | ❌ 指标失效 |
| `katana`/`sword`/`dagger`/`rapier` | 1/1 ; 2/2 ; 1/1 ; 2/2 | 1/2 ; 2/2 ; 1/1 ; 2/2 | ❌ 细刃 + 中间护手 ⇒ **指标失效** |

### 36.3 我不能作证的部分（**如实说，不硬给结论**）

- `facing_all_zoom.png` 里 13 把**看起来**都是"长的一头朝右、握把/护手在左手边"⇒ 与"尖端朝 +X"一致；
  **但那个放大倍率下我不能可靠区分 katana 的"刀身 vs 刀柄"** ⇒ **这只是视觉读数、不是证据**
  （我第一次裁剪还裁空了，第二次才裁到武器）。
- ⇒ **`shotgun`/`bow`/`katana`/`sword`/`dagger`/`rapier` 这 6 把：量测失效 + 我的视觉不能作证**
  ⇒ **需要组长或美术定**，或给我更好的取证条件。

### 36.4 建议

1. **`staff` 与 `spear` 先翻**（量测明确指反）；**其余 5 把枪保持 A**（量测支持组长的判断）。
2. 其余 6 把**别按我的读数改** —— 建议改用"**贴图本体 A/B 并排 8× 放大**"再判一次
   （实机里武器挨着手、有动效与背景干扰，肉眼判朝向本来就不稳）。
---



## 三十七、task-39（刀=类型）+ task-42 的 C（敌方 8 方向层）

> **结果**：**检查 905 项 / 失败 0 项 / RESULT: PASS / 退出码 0**（900 ⇒ +5）。
> 日志 `.team/tools/_code3_t39b.log`（task-39）· `.team/tools/_code3_t42.log`（task-42-C）。
> **快照 SHA256 前 16 位**：`weapon_library.gd` **C6B65CD2** · `enemy_base.gd` **AB1D1D39** ·
> `auto_test.gd` **4FCCC400**。

### 37.1 task-39：`katana` 类型化（**只改数据、`player.gd` 一行没动**）

- 改动：弧角 **120°→45°**、范围 **68→72**、显示名「武士刀」→**「刀」**、伤害 **4→6**。
- ⚠ **为什么不需要改 `player.gd`**：刀光多边形、判定扇形、挥砍幅度**全部由
  `melee_arc_deg` / `melee_range` 生成**（`_apply_melee_weapon_visual()` 与 `_melee_hits()` 共用同一对字段）
  ⇒ **`D-28`（判定 ≤ 视觉）由结构保证**，不存在"改一边忘另一边"。
- **迁移 5 条**：① MeleeHitbox 恒等式从硬编码 68 改成 `w.melee_range`；
  ② 单次挥砍伤害 4→**6**；③ `melee_damage_mult +6%` 断言从"严格变大"改成"**不下降**"
  （刀伤害 6 后 +6% = 0.36 **不跨整点**，这是 int 取整的数值事实，注释已写明）；
  ④⑤ HUD 武器名「武士刀」→「刀」×2。
- **顺带修掉 2 条"用例脆弱"**：BUG-1 与 task-40 的回血用例里 `_start_run()` 会刷怪
  ⇒ 敌人打玩家会把 `_time_since_damage` 归零 / 打死玩家让速率恒 1.0 ⇒ 两处补 `_clear_enemies()`。

### 37.2 task-42-C：敌方 8 方向层（`enemy_base.gd`）

- **`direction_name_for(angle)` 直接复用玩家的 `PlayerController.facing_name()`** ——
  **不复制第二套方向名**（复制必漂）。实测 **151 个角度（含扇区边界、非 45 倍数）与玩家逐角度一致** ✓
- **取表函数是"以后能接多帧"的形状**：`dir_sheet_for(variant, dir)` + `hframes = 图宽 / dir_frame_w`
  ⇒ 将来 `idle/walk/attack`（祭祀/法师另有 `cast`）改多帧帧表**本文件不用改**（照 `player.gd::_anim_sheet_for()`）。
- **优雅回退**：`variant_id` 为空 ⇒ 不启用；素材缺失 ⇒ `dir_sheet_for()` 返回 null、方向层不可见、
  **`Body` 继续画**（角色不会空白）。启用时两套视觉互斥（与玩家同一条纪律）。
- **负向**：方向层只改 `_dir_sprite` 的贴图/帧；`aim_pivot.rotation` 仍只由 `_face()` 驱动，
  碰撞半径一位不动 ✓

### 37.3 task-42 待做（**B / D**，素材未到也可做 B）

- **B**：敌人数据层 **4 型 × 2 族**（战士 34/20、射手 30/17、祭祀 32/18、法师 32/18、画布 48×48），
  **皮肤与敌型解耦**（敌型只声明 `allowed_skins`，不硬编码颜色）。⚠ 祭祀治疗 / 法师光束**行为未接**，
  注释要写明"规格在 `Design/14 §4`"。
- **D**：`game.gd` 的 `ENEMY_SCENES` + 新增 `_spawn_dev_goblins()`（4 型 × 2 族全摆、分行留间距、
  不参与"清空开门"）；⛔ 不动武器那一排（`_spawn_dev_pickups()` 已用 `all_ids()`，自动 13 把 ✓）。
- **素材**：`assets/goblin8dir/<type>_<skin>/<direction>.png` **尚未出现** ⇒ C 的链路已就绪，素材一到即生效。

---



## 三十八、task-46（L1）**第一片**：商店纯逻辑（定价 / 货架 / ⭐ 原子交易）—— 交付；**第二片未做**

> **接手说明**：`code3` 上下文接近上限后停在干净处，组长把 `task-46` 转派给我（`code2`）。
> 我这轮先交**自包含、零回归**的一片：把 `Design/17` 里**最重要**的那条（§3.3-5 交易原子性）
> 与它的三个前置（定价 / 货架 / 差价）做成**纯函数 + 纯抽样断言**。
> **结果**：**`检查 974 项 / 失败 0 项 / RESULT: PASS` / 退出码 0**（接手基线 953 ⇒ **+21**）。
> 单实例 headless 直写 `.team/tools/_code2_t46_test.log`。
> **快照**：`scripts/data/shop_library.gd` **8377B71F**（新）· `tests/auto_test.gd` **7CBBE508**；
> **没有改任何既有 `.gd`** ⇒ 953 项基线零回归（本片纯新增）。

### 38.1 交付内容（`scripts/data/shop_library.gd`，新）

| 项 | API / 常量 | 规格 |
| --- | --- | --- |
| 定价 | `PRICE_BY_RARITY = [8,16,32,64,128,256]`、`WEAPON_PRICE_MULT = 1.5`、`price_for(rarity, is_weapon)` | §3.2 逐档 + 武器 ×1.5（12/24/48/96/192/384） |
| 货架 | `SHELF_SLOTS = 3`、`STOCK_SOURCE = SourceKind.SHOP`、`roll_stock(rng)` | §3.1：**3 格**；品质**只**走既有 `shop` 表（`W_SHOP`/`MIN_SHOP` **未新建未改**）；**进房生成一次**由调用方保证 |
| ⭐ 交易 | `try_buy(stock, index, gold, used, capacity) -> {ok, reason, new_gold, shortfall, price}`、`mark_sold(stock, index)` | §3.3：钱不够⇒`"gold"`+**差价**；容器满⇒`"full"`；已售⇒`"sold"`；成交⇒`new_gold = gold − price` **正好价格** |

**为什么纯函数**：§3.3-5 要求"扣钱与给物要么都成、要么都不成"。`try_buy()` **不写任何外部状态**，
只在**全部条件**满足时返回 `new_gold` ⇒ **结构上不可能**出现"钱扣了物没给"。
**调用契约**（写在文件注释里）：`used`/`capacity` 指**物品要进去的那个容器** ——
装备用 `Inventory`（25/容量），血药用 `Loadout.held_items`（`HELD_CAPACITY = 3`）；
成交后**先 `add()` 再写 `run_gold = new_gold`**（容量已核过、单线程 ⇒ `add()` 必成）。

### 38.2 `Design/17 §5` 验收对账（纯层能覆盖的都覆盖了）

| §5 | 状态 | 证据 |
| --- | --- | --- |
| ① 恰好 3 格、品质取自 `SHOP` | ✅ | `roll_stock().size() == 3`；`STOCK_SOURCE == SourceKind.SHOP`；800 次抽样 0 档 ≈40%、≥4 个不同档 |
| ② 钱够 ⇒ 买成、**扣正好价格** | ✅ | `new_gold == 1000 − price`（含 128 元高档件那格） |
| ③ 负向：钱不够 ⇒ 不成交 | ✅ | `reason == "gold"`、`new_gold` 不变、`shortfall == price − gold` |
| ④ ⭐ 负向：背包满 ⇒ **钱不得被扣** | ✅ | `reason == "full"`、`new_gold == 传入口 gold`（1000） |
| ⑤ 负向：同一件不能买两次 | ✅ | `mark_sold()` 后 `reason == "sold"`、金币不变 |
| ⑥ 负向：商店不得新增金币来源 | ✅ | 500 次随机 `try_buy()` 恒 `new_gold ≤ gold`；`ShopLibrary` 无 `add_gold` 类入口 |
| ⑦ 负向：`SHOP` 不得被普通房误用 | ✅ | `plan_for(SourceKind.SHOP)` 为空（商店表没有"掉落内容"）；普通房调用点一字未改 |
| ⑧ 既有 944 项零回归 | ✅（实际基线 953） | 974/0/PASS —— 本片**没碰**任何既有文件 |
| **消耗品按槽位容量判满**（`D-47` 的延伸） | ✅ | 血药 `used=3, capacity=3` ⇒ 拒绝不扣钱；`used=0, capacity=25` ⇒ 成交（**背包容量不参与**） |

### 38.3 ⚠ 我**没有**自行拍板、需设计/组长给一句话的地方

1. **§4-② 货架构成**（3 格分别卖什么）：为让本片可测，`STOCK_PLAN` 先按 **装备 ×2 + 消耗品 ×1** 占位，
   并在常量处标 `⏳ §4-②`。**改这一行 = 改整个商店构成**。
2. **血药进店**：按组长 2026-10-09 口径（对应 §4-③ 的"倾向进"）已含 1 格。
3. **血药定价**：§3.2 的表**只按品质**、没单列血药；`make_held()` 的 `rarity = 0` ⇒ 按表落到 **8**。
   这是**从规格机械推导**的结果（不是新数值），但规格没写死，**已回报**。
4. **§4-④ 定价是否按关数递增**：本片**只按品质**（= §3.2 原表），未加关数系数。

### 38.4 ⚠ 第二片未做（我这一轮上下文余量耗尽，按纪律不塞半成品）

| # | 未做 | 落点（供下一轮直接开工） |
| --- | --- | --- |
| 1 | **休息层房间类型**：与战斗房并列、**无战斗 / 无清空开门**、走到出口即下一间 | `game.gd::_build_room()` 增加房间类型分支；⚠ §4-①「第几间」待设计定案 ⇒ 先只做**类型**，出现时机留钩子 |
| 2 | **商店界面**：3 格货架 + 价格 + 差价提示 + 已售置灰 + 购买交互（640 视口要排版） | 新 `scripts/ui/shop_screen.gd` + `scenes/shop_screen.tscn`；**复用 C25 的暂停通路**（与 `inventory_screen` 同款，别写第二套） |
| 3 | **交易接线**：`run_gold` 真正扣减 + 物品进 `Inventory`/`slot_held` | `game.gd`（**先 `add()` 再写 `run_gold`**，契约见 `shop_library.gd` 注释） |
| 4 | **§5 的运行时断言**：②④⑤ 的"真买了/真没扣钱"要在场景里跑一遍（纯层已证逻辑，运行时证接线） | `tests/auto_test.gd` 追加一个用例 + `screenshots/shop.png`（窗口模式） |
| 5 | §4 六项待定 | **等设计定案**，不要自己拍板 |

> **给接手的人（重要）**：`shop_library.gd` 的 `try_buy()` **不要**改成"先扣钱再试加物品"的写法 ——
> 那正好会重新引入 §3.3-5 要防的 bug；`new_gold` 是**唯一**允许写回 `run_gold` 的来源。

---


