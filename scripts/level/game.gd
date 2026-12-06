class_name GameController
extends Node2D

## ============================================================================
## 关卡主控
## ============================================================================
##
## 【职责】
##   1. 生成房间（地板 / 墙 / 门洞 / 掩体柱）
##   2. 生成敌人（按房间序号递增难度）
##   3. 清怪 → 开门 → 玩家走进门 → 下一间
##   4. 镜头跟随与震动
##   5. 玩家死亡 → 重开一局
##
## 【节点结构约定】这些名字在 scenes/main.tscn 里固定：
##   World/Floor    ArenaFloor，画地面网格
##   World/Walls    代码生成的墙与掩体
##   Entities       y_sort_enabled = true，玩家和敌人都放这里（保证俯视遮挡正确）
##   Bullets        所有子弹（加了 "bullet_container" 分组，供组件查找）
##   Camera2D       镜头
##   HUD            CanvasLayer
##
## 【这个文件不做的事】任何战斗数值、任何玩家逻辑。它只负责"搭场子"。

# ---------------------------------------------------------------- 场地尺寸
# 《美术规范》§4.1 + §十三：zoom = 1.0 ⇒ 1 世界单位 = 1 画布像素，
# 所以下面这些数字**直接就是画布像素**，不再有任何缩放系数。
#
# 房间 864×544 = **27 × 17 格 @32**。
# 高度取 544 而不是 540，是为了 544 ÷ 32 = 17 整除，边角不会切出半块砖。
# 一屏可见 640×360，即房间的 74% × 66% —— 相机小幅滚动。
const ARENA_W: float = 864.0
const ARENA_H: float = 544.0
## 地砖边长。素材 `assets/tiles/tile_*.png` 是 32×32。
## 刻意与角色尺寸**解耦**（§十三的建议）：绑死会导致"改角色尺寸就整套关卡跟着动"。
const TILE: float = 32.0
const WALL: float = 64.0        # 两格厚
const DOOR_W: float = 128.0     # 四格宽：够 36px 的角色通过
## 【task-91 / 用户实机反馈】「第二个房间……允许玩家向左回到理论上上一关的位置」
## ⇒ **只有前进方向（右侧）的门会换房**。房图是单向 DAG（`Design/19 §2`），
## 一个房间只有一个出口；另外三面门**保留视觉**（挡板 = 关着的门）但**永不换房**。
## ⚠ 用字符串而不是枚举：`_make_door()` 的 `side_name` 本来就是字符串（节点名后缀），
## 这里只是把"唯一的出口方向"提成一个常量，改方向只改这一行。
const FORWARD_DOOR_SIDE := "right"

# ---------------------------------------------------------------- 敌人出场链
## 【`Design/19 §3.4 #1/#2/#3` 同批拆完】**关卡专属内容 / 系统层**在这里分成三件：
##   ① **行为外壳**（`ENEMY_SCENE_REGISTRY`，本文件）—— 敌型 id → 场景资源；
##   ② **本关敌人名单**（`LEVEL1_ENEMY_ROSTER`，本文件）—— 第 1 关派哪几型出场；
##   ③ **敌型数据**（`scripts/data/enemy_type_data.gd` + 第 1 关实例表 `goblin_data.gd`）。
##
## ⚠ **旧写法已删**：原先这里有两个裸常量
## `const ENEMY_MELEE` / `const ENEMY_RANGED`，被
## `_spawn_enemies()` 用 `ENEMY_RANGED if is_ranged else ENEMY_MELEE` **二选一** 直接吃
##（`Design/19 §3.2` 第 1/2 行点名的"硬编码 2 种"）。
## 现在**任何地方都不再按这两个常量取名**：`_spawn_enemies()` / `_spawn_boss()` /
## `_spawn_dev_goblins()` **全部**走下面的注册表 + 名单；"外壳"这个名字
##（`"melee"` / `"ranged"`，即 `EnemyTypeData.scene_key_of*()` 的返回值）是唯一的连接键。
## ⇒ **加一个新敌型** = 注册表加一行 + 名单点它的名（`Design/19 §5` 的目标：
## "新增一关不用改系统代码"；本文件只有"内容声明"会变）。
## ⚠ 结构断言钉住这一点：`tests/auto_test.gd::_test_enemy_type_registry_and_roster()`
## 读 `res://scripts/level/game.gd` 的**源码文本**，要求"函数体里不再出现
## `ENEMY_MELEE` / `ENEMY_RANGED`"与"`_spawn_enemies()` 里没有 `is_ranged` 二选一"
##（只断言行为的话，旧的二选一实现**也可能偶然通过** ⇒ 那是假通过）。

## 行为外壳 → 场景资源。**唯一**允许出现 `preload` 敌人的地方。
## ⚠ 键 = `EnemyTypeData.scene_key_of_type()` 的返回值（**唯一连接键**）；**值 = `PackedScene`**。
##
## 【`task-47` 追加两个键】**祭祀 / 法师各有专属场景**（`enemy_shaman.tscn` / `enemy_mage.tscn`）。
## ⚠ **为什么不能继续复用 `enemy_ranged.tscn`**：那个场景的根脚本是 `enemy_ranged.gd`
## ⇒ 生成出来的是 `EnemyRanged` 节点 ⇒ **祭祀/法师的 AI 一行都不会跑**
##（第一版就栽在这：`Nonexistent function '_heal_amount_for' in base 'EnemyRanged'`）。
## `Design/14 §7/§8` 要求的就是"**专属行为脚本/场景**"。
## 【两个新场景从哪来】由 `enemy_ranged.tscn` 派生、**节点结构完全一致**，只换根脚本
##（祭祀不需要炮管、法师不需要真实子弹，但**节点保留**，免得"改一个忘另一个"）。
## ⚠ 它们仍带 `groups=["enemy_ranged"]` **外壳标记**：祭祀/法师的 `scene_key` 就是 `"ranged"`
## ⇒ "没有 `variant_id` 的兜底半径"走 ranged 那一档（21），与它们复用的**动作外壳**一致。
const ENEMY_SCENE_REGISTRY: Dictionary = {
	"melee": preload("res://scenes/enemy_melee.tscn"),
	"ranged": preload("res://scenes/enemy_ranged.tscn"),
	"shaman": preload("res://scenes/enemy_shaman.tscn"),
	"mage": preload("res://scenes/enemy_mage.tscn"),
	# 【`D-207`】第 2 关木乃伊：**按敌型 id 精确命中**（否则 `mummy_priest` 会落到 ranged 外壳，
	# 治疗 AI 不跑 —— 与 task-47 的第一版同一个坑）
	"mummy_warrior": preload("res://scenes/enemy_melee.tscn"),
	"mummy_archer": preload("res://scenes/enemy_ranged.tscn"),
	"mummy_priest": preload("res://scenes/enemy_shaman.tscn"),
	"desert_reaper": preload("res://scenes/enemy_melee.tscn"),
}

## 【第 1 关】本关派哪些敌型出场（`Design/19 §3.4 #1` 的"关卡敌人名单"；
## `Design/19 §4` 的 `LevelDef.enemy_roster` 落地后由它填，**调用方不用改**）。
##
## 【`task-6` / `Design/20 §1.0`：名单**按"编成类别"分池**，不按 `scene_key`】
## 名单里**每个型各自带 `role`**（`EnemyTypeData.role_of()`）；编成分池只读 `role`：
##   `melee` → 近战池（战士）· `ranged` → 远程池（射手/法师）· `special` → 特种池（祭祀）
## ⛔ **不许按 `scene_key` 分池**：`shaman.scene == "ranged"` ⇒ 按外壳分池会把**祭祀算进远程名额**，
## 与 `D-111`①「祭祀不与射手/法师同算」**直接冲突**（`Design/20 §1.0` 的唯一差异点）。
## ⛔ 也**不许**在本文件写敌型名字的 `if` —— 谁是近战/远程/特种**只能从数据读**。
const LEVEL1_ENEMY_ROSTER: Array[StringName] = [&"warrior", &"archer", &"mage", &"shaman"]
##
## 【为什么是"名单"而不是"权重表"】编成由 `Design/20 §1.6` 的**名额算法**决定（整关累计 6:4 /
## 3:7 + 祭祀独立配额），名单只负责"**有哪些型可被抽**"。⚠ 名单里**没有 `boss_goblin_king`**：
## Boss 走 `_spawn_boss()`（注册表按 `BOSS_TYPE_ID` 取场景），**不参与波次与编成**
##（`Design/20 §1.4`）。
## ⚠ 名单是 `StringName` ⇒ 名字打错时**不会**静默降级成"随便出一个"：
## `_spawn_enemies()` 会跳过取不到型的名字，结构断言会发现"敌人数 ≠ 公式值"。
##
## ⚠ **运行时读的是 `enemy_roster`（下面那个变量），不是这个常量本身**：
## `const` 是**声明**（`Design/19 §4` 的 `LevelDef.enemy_roster` 落地后由它填），
## 而当前是线性 `room_index`、没有"关卡对象"⇒ 用 `enemy_roster = LEVEL1_ENEMY_ROSTER`
## 做"常量 ⇒ 运行时"的**唯一**跳接点（第二关/测试换名单只动 `enemy_roster`，
## 不必也不允许改 `const`）。

## 【task-6 / `Design/20 §1.3`】波与波之间的**延迟**（秒）。
## 【为什么是 1.5 s】① 给玩家喘息/拾取节奏（金币是"靠近自动拾取"，要时间走过去）；
## ② 上一波尸体 `_play_death()` 约 **0.26 s** 后才 `queue_free()` ⇒ 1.5 s 足够画面干净；
## ③ 给下一波留出可见的预警时间。
const WAVE_GAP: float = 1.5

## 【task-6 / `Design/20 §1.1` + `D-168` 用户实机口径】本房**波数**。
## 数据化：`LevelDef.wave_counts` 声明了就用它（第 1 关 = 1/2/3/3/3/0/0
## ⇒ 前三个战斗关 **1 / 2 / 3 波**）；没声明才回落到旧式子 `clampi(2 + room / 2, 2, 3)`。
## ⚠ **只由 `room_index` + 数据决定、不摇随机**（随机的波数无法断言，`D-95` 纪律）。
func wave_count_for(room_index_value: int) -> int:
	if current_level != null:
		return current_level.wave_count_for(room_index_value)
	return clampi(2 + room_index_value / 2, 2, 3)

## 【task-6 / `Design/20 §1.2`】**每波**敌人数量。与旧 `count` **同形状、上限 8 → 3**。
## ⇒ **单波同时在场数 = 旧 `count`**（2/2/3/3）⇒ 峰值压力与改前**一模一样**。
## ⚠ 语义变了：旧 `count` = **整房总数**；这里 = **每波**数量。整房总数 = `wave_count × wave_size`。
## 【`D-283`】房图关卡：波数按**列**（第 1 列 1 波、第 2 列 2 波、第 3 列起 3 波）。
func _graph_wave_count(room_index_value: int) -> int:
	if current_level == null or not current_level.is_graph_level():
		return wave_count_for(room_index_value)
	var col := current_level.column_of_node(room_index_value)
	if col <= 0:
		return 1
	return clampi(col, 1, 3)

func wave_size_for(room_index_value: int) -> int:
	# 【`D-283`】房图关卡按列；老线性关卡保持旧公式逐位不变。
	if current_level != null and current_level.is_graph_level():
		var col := current_level.column_of_node(room_index_value)
		return clampi(1 + maxi(col, 1), 2, 3)
	return clampi(2 + room_index_value / 2, 2, 3)

## 【task-6 / `Design/20 §1.6`】第 1 关的**整关名额**（`Design/20 §2` 的样例结果）。
## 【为什么是"整关累计"而不是"每波各自"】每波只有 2~3 只：2 只按 6:4 ⇒ `2 × 0.6 = 1.2` ⇒
## 只能取整成 1:1；3 只 ⇒ 1.8 ⇒ 2:1 ⇒ **每波取整会系统性偏向远程**，与用户口径矛盾。
## ⇒ **先算整关名额，再用累加器逐槽铺**（`Design/20 §1.6` 的算法）。
const COMPOSE_RANGED_RATIO: float = 0.4   # 非特槽里"远程"占 40%（余数给近战）
const COMPOSE_MAGE_RATIO: float = 0.3     # 远程名额里"法师"占 30%（余数给射手）
## 祭祀（特种型）独立配额：**每房 ≤1、房 1~2 不出**（`D-105`④ / `Design/20 §1.7`）
const SHAMAN_FIRST_ROOM_INDEX: int = 2

## 【第 1 关】Boss 的敌型 id（`task-50`；注册表里也是同一个键）。
## ⚠ 从前 `_spawn_boss()` 直接吃 `ENEMY_MELEE` 这个裸常量（`Design/19 §3.2` 第 7 行的现状："Boss 不存在"）
##  ⇒ 现在 Boss **也是"注册表里的一个敌型"**：换 Boss 只改这一行 + 注册表。
const BOSS_TYPE_ID: StringName = &"boss_goblin_king"

## 【`D-207`】**当前关的 Boss 敌型**（运行时）。默认 = 第 1 关常量；`_start_run()` /
## `_advance_stage()` 从 `current_level.boss_type_id` 同步。换 Boss 不再改常量。
var boss_type_id: StringName = BOSS_TYPE_ID
## 【第 1 关】Boss 用哪一族皮肤（`Design/14 §2.0.1`：敌型只声明"允许的皮肤"，选哪族是**内容**）。
## `variant_id` 由下面两个常量**推导**（不再在函数体里写死字符串）⇒ 换皮肤只改这一行。
const BOSS_SKIN: StringName = &"yellow"

## 【task-75 / `Design/04-002 v2` + `04-003`】Boss 专属行为脚本（`class_name EnemyBoss extends EnemyMelee`）。
## ⚠ **不改 `EnemyTypeData.TYPES` 的 `scene`**：外壳仍是 `scenes/enemy_melee.tscn`（`scene = "melee"`，
## 受击框半径/动画帧/`AimPivot` 全套照旧），只在生成时把脚本换成它的子类
## ⇒ 注册表、`Design/19` 的场景键、`g08`/`g09` 的场景键断言 **全部零改动**。
const BOSS_SCRIPT: GDScript = preload("res://scripts/actors/enemy_boss.gd")
## 【`D-215`】沙漠死神（第二大关 Boss）的专属招式表：枯萎 / 法阵 / 追踪激光 / 二阶段 / 斩杀。
## ⚠ 与 `BOSS_SCRIPT` 并列而不是替换：哥布林王那条线一行不动（`g13` 钉着 `EnemyBoss`）。
const REAPER_SCRIPT: GDScript = preload("res://scripts/actors/enemy_desert_reaper.gd")

## 【C26】开发者模式的大房间：1600×1088 = **50 × 34 格 @32**（普通房间 27×17 格）。
## 取 32 的整数倍是为了砖缝对齐（与 `ARENA_W/H` 同一条理由）。
const DEV_ARENA_W: float = 1600.0
const DEV_ARENA_H: float = 1088.0
## 地面武器的拾取半径。**与画在地上的范围圈同源**（`weapon_pickup.gd::_draw`）。
const PICKUP_RADIUS: float = 26.0

## 【`D-259`】装备「拾取范围」百分比：地面物半径统一在这里放大（判定圈与画的圈是同一个数）。
## 玩家为空（无头测试/开局前）⇒ 逐位等于原值。
func _pickup_radius(base: float) -> float:
	if player == null:
		return base
	return base * (1.0 + clampf(player.pickup_radius_percent, 0.0, 200.0) / 100.0)

## 【`D-259`】装备「幸运」：喂给 `LootLibrary.roll_rarity_at_stage()` 的最后一位。
func _loot_luck() -> float:
	return 0.0 if player == null else maxf(0.0, player.luck_percent)
## 【A2】拾取时"被换下来的那把武器"掉在地上的位置：玩家正下方这么远。
##
## 【为什么是 28 而不是 0 或 10】这个数**刚好大于 `PICKUP_RADIUS`(26)**：
## 掉在脚边的话，连按两下 F 就会把刚丢下的又捡回来（两把武器来回换，看起来像 bug）。
## 28px 只有不到一个身位，玩家走一步就能捡回来 —— 既"看得见、捡得回"，又不会被误触。
const DROP_OFFSET: float = 28.0
## 【task-35 / C-相机】**相机位置取整**（**2026-10-09 组长裁决：转正，默认 `true`**）。
## 打开后 `_update_camera()` 每帧把相机位置 `.round()` ⇒ 画面只在整像素上移动。
## 【依据（A/B 实测，`auto_test.gd` C⑤）】轴对齐匀速跑时"屏幕空间逐帧位移 Δscreen 的唯一值个数"：
## **现状（平滑 + 不取整）= 25（每帧都不同 = 用户说的"抖"）→ 相机取整 = 2**；
## 另一档"关平滑"只到 5 且**牺牲平滑手感**，所以选本档。
## ⚠ **只作用于相机节点**：判定 / 子弹 / 敌人位置一个都不碰（`D-21`/`D-22`）。
## ⚠ **手感不对就回退**：把这个 export 设成 `false`（一行，等于回到取整前）。
## ⚠ 与 `rendering/2d/snap/snap_2d_transforms_to_pixel` 是两件事：后者管**渲染变换**，
## 这个管**相机的世界位置**（谁在起作用必须能被分开测，见 `roles/code.md §32` 的 A/B 数据）。
@export var camera_pixel_snap: bool = true
## 【A4】开发者模式里木桩怪被击杀后多久在**原出生点**复活（秒）。
##
## 【为什么要有这个功能】用户原话「敌人被杀死之后应当隔一秒之后复活，
## 不然这六个杀完就没了」—— 大房间是**试用台**（试武器手感/试技能），
## 靶子被清空之后这个用途就没了。
## 【为什么是 1.0s】短到不影响连续试武器，长到能看清"它刚死、又回来了"这件事；
## 而且它必须**明显大于死亡动画**（`_play_death` 的 tween 0.26s），否则尸体会叠着新怪。
const DEV_RESPAWN_DELAY: float = 1.0

## 【C25】暂停菜单场景。由本节点实例化在一个 `process_mode = ALWAYS` 的 `CanvasLayer` 里
## （见 `open_pause_menu` 的说明），**不是** `App.goto()` 切过去的独立场景。
const PAUSE_MENU_SCENE: PackedScene = preload("res://scenes/pause_menu.tscn")

## 【task-13 / C27】装备栏 + 背包场景（`inventory` = B 打开）。
## ⚠ **与暂停菜单同一条冻结通路**（`tree.paused` + `process_mode = ALWAYS` 的 `CanvasLayer`），
## 见 `open_inventory()` —— 本文件里**没有第二套暂停**。
const INVENTORY_SCENE: PackedScene = preload("res://scenes/inventory_screen.tscn")
## 【task-46 / L1 第三片】商店界面（与装备栏同款通路：`paused` + `accept_event()`）
const SHOP_SCENE: PackedScene = preload("res://scenes/shop_screen.tscn")
## 【task-78 / `Design/27 §2`·§3·§4·§5】休息层的另外两个界面 + 交互物场景。
## ⚠ 一律 `preload`（与 `SHOP_SCENE` 同款）：路径写错要在**加载期**就炸，而不是等玩家按 F。
const FORGE_SCENE: PackedScene = preload("res://scenes/forge_screen.tscn")
# 【用户 2026-10-17】非起始房左墙的"来路"大门（纯视觉，见 `_build_left_gate()`）
const GATE_TEX: Texture2D = preload("res://assets/sprites/decor/gate_closed.png")
const REWARD_SCENE: PackedScene = preload("res://scenes/reward_screen.tscn")
const INTERACTABLE_SCENE: PackedScene = preload("res://scenes/interactable.tscn")
## 三个交互物的贴图（`Design/27 §7`：`art` 已交付，画布 48×48、本体高 44 / 44 / 30）
const MERCHANT_TEX: Texture2D = preload("res://assets/sprites/spr_merchant.png")
const BLACKSMITH_TEX: Texture2D = preload("res://assets/sprites/spr_blacksmith.png")
const CHEST_TEX: Texture2D = preload("res://assets/sprites/spr_reward_chest.png")
## 【`D-201` 用户要求】商人 / 铁匠的**待机动画帧**（PixelLab `animate-with-text-v3`，2 帧呼吸循环）。
## ⚠ 保持 2 帧：实测第 3 帧起脸/身高开始漂移（`AI-素材清单 §2` 第 11 行）。
const MERCHANT_IDLE: Array[Texture2D] = [
	preload("res://assets/sprites/npc_merchant_idle_0.png"),
	preload("res://assets/sprites/npc_merchant_idle_1.png"),
]
const BLACKSMITH_IDLE: Array[Texture2D] = [
	preload("res://assets/sprites/npc_blacksmith_idle_0.png"),
	preload("res://assets/sprites/npc_blacksmith_idle_1.png"),
]
# 【`D-198`】老虎机 / 恶魔祭坛的真贴图（48×48 RGBA，与上面三张同口径；`D-197` 的占位方块已退役）
const SLOT_TEX: Texture2D = preload("res://assets/sprites/spr_slot_machine.png")
const ALTAR_TEX: Texture2D = preload("res://assets/sprites/spr_altar.png")

## 【`D-315`】第二个武器槽开局**为空**（用户 2026-10-25：「初始武器只给主武器不给副武器」）。
## 历史：这里曾是原型便利，默认塞 `"katana"` —— 因为 Record 02-010 定的是"第二槽开局为空"，
## 但那样试玩时按 Q 没反应、体验不到近战与消弹幕，所以先塞一把。现在按正式规则还原。
## ⛔ 不要再改回非空默认值；要试副手请在开发者模式里捡，或临时改测试 setup。
@export var prototype_second_weapon: String = ""

@onready var floor_node: ArenaFloor = $World/Floor
@onready var walls: Node2D = $World/Walls
@onready var entities: Node2D = $Entities
@onready var bullets: Node2D = $Bullets
@onready var player: PlayerController = $Entities/Player
@onready var camera: Camera2D = $Camera2D
@onready var hud: GameHud = $HUD

var rng := RandomNumberGenerator.new()
var run_seed: int = 0
var room_index: int = 0
## 【task-6 / `Design/20`】本房剩余敌人总数（**含尚未生成的后备波**）。
##
## 【语义（`Design/20 §1.4` 钉死，别反过来做）】= **整房剩余**，**不是当前波剩余**。
##   · 进房时（`_build_room()` 生成第 1 波**之前**）**预置** = `wave_count × wave_size`（第 1 房 = 4）；
##   · 每死一只 `-= 1`（既有减法**不动**）；
##   · ⇒ **"清空开门"的判据仍是唯一的 `enemies_alive == 0`**（`_on_enemy_died()`），
##     **写法与位置都不变** ⇒ HUD / 开门 / 休息层 / 开发者模式全部自动正确。
## 【为什么不做成"当前波剩余"】那样每个消费点都要改成 `enemies_alive == 0 and waves_left == 0`，
## 漏一处就会出现"第一波清完就开门"或"门永远不开"两种事故（`Design/20 §1.4` 的理由）。
var enemies_alive: int = 0
## 【task-6 / `Design/20 §1.4`】**当前波**在场敌人数。**只用于推进波次**（"这一波清空了吗"），
## 不参与开门判据、不参与 HUD。不变量：`enemies_alive >= wave_enemies_alive`。
var wave_enemies_alive: int = 0
## 本局累计击杀，结算时换局外经验（见 SaveData.record_run）
var run_kills: int = 0
## 【`D-214`】**小兵**击杀数（召唤物与 Boss 都不计）：结算发局外货币按这个数。
var run_minion_kills: int = 0

## ---------------------------------------------------------------- task-6 波次状态
## 【task-6 / `Design/20`】本房**逐槽敌型时间线**（`Array[Array]`：外层 = 波、内层 = 该波的型）。
## 进房时按 `Design/20 §1.6` 的整关累加器**一次性铺好**；`_spawn_wave()` 逐波消费。
## ⚠ 先铺好、再逐波生成（而不是"生成时才抽型"）⇒ 编成**整关可预期、可断言**。
var _room_waves: Array = []
## 已生成的波下标（`-1` = 一波都还没生成；`_spawn_wave()` 先自增再生成）。
var _wave_index: int = -1
## 【`Design/20 §1.3` 的一次性锁】"已经排了下一波" ⇒ 防止**同一次清空排两次**。
var _wave_pending: bool = false
## 【`D-204`】本房是否已经刷出过精英（一房至多 1 只；`_build_room()` 里复位）
var _elite_spawned: bool = false
## 【`D-260`】本间精英的词条下标（-1 = 没掷 / 不是精英房）。
var _elite_trait: int = -1
## 【`D-228`】本房间是否**掉过血**（完美通关的置位标记）。
## ⚠ 只置位、不清除 —— 一个房间内掉过哪怕 1 点血就永久不完美（`Design/02` E10 明确"回血不救回"）。
var _room_hp_drop: bool = false
## 波间隔倒计时（`WAVE_GAP` 递减，由 `_process` 推进）
var _wave_gap_left: float = 0.0

## ---------------------------------------------------------------- 编成（整关累计）
## ⚠【`task-6` 实测结论】**这里刻意不再放"已铺槽数/浮点累加器"这类可变游标**。
## "整关累计"的两个落点都改成**由 `room_index` 推导的纯函数**：
##   · 远/近与法/射的落点 = `_non_special_slots_before(room_index)` + 房内局部序号；
##   · 名额 = `_level_non_special_total()` × 比例。
## 原因：本工程会**反复 `_build_room()` 同一个房间**（重开 / 开发模式进出 / 大量用例的
## `_start_run()` 兜底），可变游标会一路漂 ⇒ 房 1 的 rank 从 0 漂到 4、8…，法师落点错位
##（实测总数变成 16 近 / 6 远）。纯函数天然幂等 ⇒ **重铺多少次都一样**。

## 当前房间尺寸。默认 = 普通房间；开发者模式会临时换成 `DEV_ARENA_*`。
##
## 【为什么不是直接用常量】`ARENA_W/ARENA_H` 是**普通房间**的尺寸，
## 而"大房间"是同一个关卡主控要支持的第二种场地。把尺寸提升成状态，
## 生成代码（墙 / 掩体 / 出生点 / 镜头 limit）全部读它，
## 就不需要为开发者模式复制一整套 `_build_*`。
## ⚠ 副作用：改了它之后必须调 `_configure_camera()`（镜头 limit 是拷贝出去的值）。
##
## 【task-61 / `Design/19 §3.4` 第 4/5 行】默认值改从**关卡数据**取（`current_level`）。
## `ARENA_W/ARENA_H` 保留 = "普通房间的历史字面值"，由 `g11` 的深比较断言钉住
## （数据与它不一致就红），所以第 1 关的尺寸**一位没变**。
var current_level: LevelDef = Level1.get_def()
var arena_size: Vector2 = Level1.get_def().arena_size

## 【C26】是否处于开发者模式。测试与 HUD 都读它。
var dev_mode: bool = false
## 【C25】暂停菜单所在的图层（null = 没在暂停）。`process_mode = ALWAYS`。
var pause_layer: CanvasLayer = null
## 【C25】暂停菜单实例（用具体类型 `PauseMenu` 而不是 `Node`：
## `.open_settings()` / `.settings_screen` / 两个信号才能被静态检查认出来）。
var pause_menu: PauseMenu = null
## 【task-13】装备栏所在的图层（null = 没开）。`process_mode = ALWAYS`，与 `pause_layer` 同款。
var inventory_layer: CanvasLayer = null
## 【task-13】装备栏实例（类型写 `InventoryScreen` 而不是 `Node`，理由同 `pause_menu`）。
var inventory_screen: InventoryScreen = null
## 【J1 / task-24】局内金币与材料（**目前工程里唯一持有它们的地方**；`D-56` / `05-005`）。
## ⚠ **不进存档**（`SaveData` 刻意不存局内状态）⇒ 一局开头在 `_start_run()` 里清零。
## ⚠ 金币区间**只**来自 `LootLibrary.GOLD_*`（`D-56` ⑤：数值集中、不要各写一份）。
## ⏳ 消费点（铁匠 / 商人）还没做 ⇒ 现在只增不减。
var run_gold: int = 0
var run_materials: int = 0
## 【task-49 #6 / `Design/19 §3.4`】**当前大关序号**（`current_stage()` 的唯一真相源）。
##
## 【为什么是"变量"而不是"从 `room_index` 算"】房图还没实现（`Design/19 §2 C-3`：代码是线性
## `room_index`），"哪几间属于第几关"这件事**还没有数据**。规格明确允许先由**流程写入**变量
## （"不必等房图做完"）⇒ 房图落地时由它写这个值，**不用再改 `current_stage()` 的调用点**。
##
## ⚠ 默认 **1** ⇒ 第 1 关的行为与"恒返回 1"时代**逐字一致**（阶段不上移、系数 ×1.00）。
## ⚠ 与 `BOSS_ROOM_INDEX` 一样属于"关卡专属内容"（`Design/19 §3.2`）。
var run_stage: int = 1

# ================================================================ 【`D-196`】局内等级 / 三选一
## 一局一清：`_start_run()` 里 `new` 一个；经验/等级/候选/刷新记账全在它里面（`scripts/data/run_upgrades.gd`）。
var run_upgrades: RunUpgrades = null
## 三选一界面所在的图层（null = 没开）；`process_mode = ALWAYS` + `tree.paused = true` ⇒ 玩法冻结、界面可点。
var upgrade_layer: CanvasLayer = null
var upgrade_screen: UpgradeScreen = null
## 【测试接缝】测试环境默认**不自动弹**三选一（会暂停整棵树、挡住 60+ 个既有用例的输入驱动）；
## 要验界面的用例先置 `true`（与 `intro_force_in_tests` 完全同款）。
var upgrade_force_in_tests: bool = false
## 【`D-221`】恶魔房概率的测试缝：`< 0` = 按常量掷（默认）；`0.0` = 必定没有；`1.0` = 必定有。
var demon_chance_override: float = -1.0

## 【`D-283`】测试缝：非 null 时 `_layout_for_stage()` 直接返回它的克隆（见上面的说明）。
var debug_level_override: LevelDef = null

## 【`D-283`】已经打过去的大关一共走过多少间房（`rooms_reached()` 的基数），开局清零。
var _rooms_before_stage: int = 0
## 【`D-294`】哥布林王王冠：一局只掉一次（换关不重置，`_start_run()` 才清）
var _crown_dropped: bool = false

## 【`D-286`】地面武器悬停判定半径（px）。武器图标约 24×24，给一点宽容度但不至于隔着半个房间就弹。
const GROUND_TIP_RADIUS: float = 20.0
## 【`D-283` / C4】走过的房号（按顺序，一列一间）。房图左侧把历史列画出来并变暗 ⇒ 玩家知道"我从哪来"。
var _visited_rooms: Array[int] = []

## 【第 1 关 / `Design/19 §3.4 #1`】**本关敌人名单**（运行时真相源）。
##
## 【为什么不是直接用那个 `const`】名单是**关卡专属内容**，而本工程还没有"关卡对象"
##（房图未落地，`Design/19 §2 C-3`）。`const LEVEL1_ENEMY_ROSTER` 是第 1 关的**声明**，
## 这里把它接成**变量** ⇒ 第二关 / 测试换名单只写这一个变量，`_spawn_enemies()` 一行不用改
##（与 `run_stage` 同一个思路：常量先落地，流程后接入）。
## ⚠ 默认值就是第 1 关 ⇒ 第 1 关行为与改前**逐字等价**（有断言钉住）。
var enemy_roster: Array[StringName] = LEVEL1_ENEMY_ROSTER.duplicate()

var _blockers: Array[StaticBody2D] = []
var _triggers: Array[Area2D] = []
## 【task-91】开门后**不换房、继续堵着**的三面门（左 / 上 / 下）的挡板。
var _left_gate: Sprite2D = null
## 为什么单独列一张表而不是留在 `_blockers` 里：
##   `_blockers` 的语义是"**堵着出口的**挡板"（既有断言 `_blockers.is_empty()` = 门已开），
##   而这三面开门后变成"永久关着的门"（视觉保留、此路不通）⇒ 语义不同，分开存。
## ⚠ 它们的生命周期与 `_blockers` 一样：`_clear_room()` 会把 `walls` 的子节点全部收走。
var _sealed_blocks: Array[StaticBody2D] = []
var _doors_open: bool = false
var _transitioning: bool = false
var _shake: float = 0.0
## 本房间的墙 / 掩体矩形。碰撞体由这些矩形生成，
## 外观则交给 ArenaFloor 统一平铺贴图（见 arena_floor.gd）。
var _wall_rects: Array[Rect2] = []
var _pillar_rects: Array[Rect2] = []
## 【用户 2026-10-18「新的障碍物视觉效果看起来和碰撞箱差别过大」】**掩体的碰撞矩形**。
## 与 `_pillar_rects` 分开的原因：森林主题把掩体画成装饰图（帐篷 96×96 / 木桩 32×48 …），
## 「画多大」和「占多大」不再相等 —— 渲染/y-sort/AI 用 `_pillar_rects`（逻辑矩形），
## **物理**用这里的实心区（`ArenaFloor.pillar_collision_rect()` 算出来的）。
## ⚠ 木箱/石墙主题两者逐位相同（`pillar_collision_rect()` 直接返回原矩形）。
var _pillar_solids: Array[Rect2] = []
var _barrels: Array[Node] = []

## 【`D-250`】Boss 房"战利品还没捡完 ⇒ 不自动转场"的门：
## `_boss_advance_pending` = 现在等玩家按 F（传送门已生成）；
## `_boss_portal` = 那个传送门节点（测试/断言用，重建房间时清空）。
var _boss_advance_pending: bool = false
var boss_portal: Interactable = null

## 【`Design/14 §9.3-A`】**爆桶**：房内放置数 **0~2**（每间房重掷）。
const BARREL_MAX_PER_ROOM: int = 2
## 【`D-228` / `Design/02` C15·E6·E10】完美通关 = **本房间血量从未下降过**（逐房间独立判定）。
## 奖励是**额外一笔局内经验**：数值设计没给 ⇒ 自定（战斗房 3 ≈ 3 只杂兵、Boss 房 8 ≈ 一次升级的零头），
## 记 `Q32` 待拍板。⚠ 只算战斗 / 精英 / Boss 三类房（E54 收窄）。
const PERFECT_ROOM_EXP: int = 3
const PERFECT_BOSS_EXP: int = 8
## 本房间的掩体柱矩形。暴露出来是为了让自动化测试能避开它们选点，
## 也方便以后做小地图 / 寻路时直接复用。
var pillars: Array[Rect2] = []
## 局号：死亡后的延迟重开靠它判断"这一局还在不在"
var _run_id: int = 0
## 同一帧内忽略第二次暂停切换的帧戳。
##
## 【为什么需要】`resume_game()` 会把 `tree.paused` 置回 `false`，而**同一个 ESC 事件**
## 这时还在往后面的节点传播 —— 如果本节点这一帧又收到它，就会"刚关掉又打开"。
## 暂停菜单已经 `accept_event()` 把事件标成已处理，这里再钉一道，防止将来有人动了那条路径。
var _pause_frame_lock: int = -1

## 【`D-219`】环境粒子：挂在 `World` 下、排在 `Floor` 之后 ⇒ 盖住地面、被 `Entities` 压住。
## 只在主题关（第 1 关森林 / 第 2 关沙漠）开，其余关 `set_stage()` 会把粒子全停掉。
var ambient_fx: AmbientFx = null

## 把当前关卡主题同步给环境粒子（换了主题/换了房间尺寸都要叫一次）。
func _apply_ambient() -> void:
	if ambient_fx == null:
		return
	ambient_fx.set_stage(current_stage())
	ambient_fx.setup(arena_size)

func _ready() -> void:
	bullets.add_to_group("bullet_container")
	# Bullets 节点兼作临时世界物件容器：子弹和特效都挂这里，
	# z_index 高、播完就销毁，不需要单独的节点。
	bullets.add_to_group("effect_container")
	_configure_camera()
	# 【`D-219`】环境粒子：加在 `World` 里（排在 `Floor` 之后 = 画在地面之上），
	# `Entities` 是另一个兄弟节点 ⇒ 角色仍然压在粒子之上。
	ambient_fx = AmbientFx.new()
	ambient_fx.name = "AmbientFx"
	$World.add_child(ambient_fx)

	# Record D8 场景流：大厅选了谁，就带谁进关。
	# 关卡场景本身不弹角色选择 —— 那是大厅的职责。
	player.set_character(character_from_lobby())
	_apply_character_skin()

	hud.bind_player(player)
	player.fired.connect(_on_player_fired)
	player.died.connect(_on_player_died)
	# 【`D-228`】完美通关只看"血量有没有下降过" ⇒ 订阅 `Health.damaged`（只在**真扣血**时发）。
	player.health.damaged.connect(_on_player_damaged)
	# 【K1 ① / 用户 2026-10-09】武器**换成功**就刷 HUD（右下角圆圈里的名字/预览/槽位）。
	#
	# 【为什么选"在 game.gd 订阅 `weapon_changed`"这个位置】
	#   ① 复用**既有信号**，不新增第二套机制：`WeaponHolder.weapon_changed` 本来就在
	#      `setup()` / `equip()` / `select()` / `try_swap()` 里发，`player.gd` 已经用它刷武器视觉；
	#   ② HUD 的刷新口径本来就是 `hud.update_hud(...)`（过房 / 拾取 / 死亡都走它）⇒ 这里只是**多接一个触发点**；
	#   ③ **切枪失败（另一槽为空 / 角色不可用）时 `try_swap()` 不发信号** ⇒ 天然满足"失败不刷"，
	#      不需要在调用方再判一次；
	#   ④ `Q` 与鼠标滚轮上/下走的是**同一个 action `swap_weapon`** ⇒ 三条入口一次覆盖，无需分别接线。
	player.weapons.weapon_changed.connect(_on_weapon_changed)

	run_seed = randi()
	_start_run()

func _unhandled_input(event: InputEvent) -> void:
	# 【task-38 / `Design/25 §3/§5`】**登场幕期间：事件一律被幕吃掉** ——
	#   ① 任意键 / 鼠标左键 ⇒ 幕的两段语义（先"立即全显"、再按才"关闭"）；
	#   ② 其余输入（ESC 暂停 / F12 开发者 / B 装备栏 / F 交互）**一律不生效**
	#      （玩家此刻不可操作 ⇒ 不允许绕过幕去开菜单）。
	if intro != null and intro.is_active():
		get_viewport().set_input_as_handled()
		var is_key := event is InputEventKey and (event as InputEventKey).pressed \
			and not (event as InputEventKey).echo
		var is_left_click := event is InputEventMouseButton \
			and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
		if is_key or is_left_click:
			intro.advance()
		return
	# 【C25】ESC = 暂停。**只有关卡里这个分支存在** ——
	# 暂停菜单一旦打开，本节点是 PAUSABLE、收不到输入，ESC 改由菜单自己处理"继续"。
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		toggle_pause()
		return
	# 【C26】F12 = 开发者模式进出
	if event.is_action_pressed("dev_mode"):
		get_viewport().set_input_as_handled()
		toggle_dev_mode()
		return
	# 【task-13 / C27】B = 装备栏 + 背包。
	# ⚠ 打开后本节点是 PAUSABLE、收不到输入，B（关闭）改由装备栏自己处理；
	# 暂停菜单里按 B **无反应**（D-44：那一层是 ALWAYS，由 `pause_menu.gd:143` 显式吞掉）。
	if event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		toggle_inventory()
		return
	# 【C26】F = `interact`。这是这个键**第一个真实消费点**
	#（此前只在 `project.godot` 与设置界面里存在，按下去没有任何反应）。
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		try_pickup()
		return
	# ⚠【H1 / 2026-10-09 用户裁决】**这里刻意没有 `restart` 的按键分支**。
	# 原先是 `if event.is_action_pressed("restart"): _start_run()`，而 `restart` 默认绑 R ——
	# R 现在让给 `reload`（换弹），`restart` 在 `project.godot` 里是**无事件**的动作
	# ⇒ 那个分支即使留着也永远不成立（死代码，还会误导下一个人以为"按 R 能重开"）。
	# 重开入口 = **暂停菜单第 4 项「重新开始本局」**（`pause_menu.restart_requested` → `restart_run()`）。
	# 动作本身保留在 `DefaultBindings.ALL` 里，方便将来给手柄绑。

## 【`D-210`】把存档里"当前角色装备的皮肤"应用到玩家图根。
## 皮肤只换帧表目录（发色/体型逐像素不变，`g19` 钉住）；没拥有 ⇒ `Skins.equipped_from` 自动回默认。
func _apply_starter_weapon() -> void:
	## 【`D-226` 用户 2026-10-21】大厅立绘面板里选的"初始武器"，在这里落到本局。
	## 合法性三道闸：① 有记录 ② 武器表里真有 ③ 这个角色能用（武士只能近战）。
	## 任何一道不过 ⇒ 什么都不做，保留 `CharacterData.base_weapon_id`（角色默认）。
	## ⚠ `player.character` 是 `character_from_lobby()` 返回的**新实例**（`CharacterData.create()`），
	##   所以在这里改它不会污染资源本体，也不会漏到下一局。
	if player == null or player.character == null:
		return
	# 【`D-252`】初始武器不再可选（`D-240` 删了面板上的轮换按钮）⇒ 一律用 `CharacterData.base_weapon_id`。
	# 旧存档的 `starter_weapons` 可能残留旧选择（如游侠被改成 laser）⇒ 这里清掉，⛔ 不再读它。
	var s := App.save_data()
	if not s.starter_weapons.is_empty():
		s.starter_weapons.clear()
		App.persist_save()

func _apply_character_skin() -> void:
	var char_id := StringName(player.character.id) if player.character != null else &"ranger"
	var skin_id := Skins.equipped_from(App.save_data(), char_id)
	player.set_anim_dir_root(Skins.anim_root(skin_id))


## 【`D-223`】局内 Tab 切角色已删（用户 2026-10-21：「删除局内用 tab 切换角色的早期功能」）。
## 角色改由大厅人物列表选（见 `D-224`）。⚠ 换角色必须走 `player.set_character()`（它先
## `reset_run_bonuses()` 再读新角色的基础值），⛔ 不要在这里补一套手写的换角色流程。
func _cycle_character() -> void:
	pass

## 原型便利：给第二个武器槽发一把备用武器（见 prototype_second_weapon 说明）
func _equip_prototype_weapons() -> void:
	if prototype_second_weapon.is_empty():
		return
	var w := WeaponLibrary.create(prototype_second_weapon)
	# 用角色特质过滤：武士用不了远程，就不该给他塞一把枪
	if player.character != null and player.character.can_use(w):
		player.weapons.equip(1, w)

## 【K1 ①】武器换了（切枪 / 拾取 / 装填）⇒ 立刻刷新 HUD。
## ⚠ 只在 `weapon_changed` 触发时调用；该信号**只在成功时发** ⇒ 切枪失败时圆圈保持原样（负向要求）。
## ⚠ 这里读的是 `player.current_weapon()`（**换完之后**的当前武器），不是"被换下的那把"。
func _on_weapon_changed() -> void:
	if player == null or not is_instance_valid(player):
		return
	hud.update_hud(player.health, player.current_weapon(), room_index + 1, enemies_alive)

func _process(delta: float) -> void:
	_update_camera(delta)
	# 【task-6 / `Design/20 §1.3`】波间隔倒计时：到点就生成下一波。
	# ⚠ 用 `_process` 的 `delta` 递减（不是 `create_timer`）：延迟期**门保持关闭**、
	# 且"是否已排下一波"由 `_wave_pending` 这个**一次性锁**表达 ⇒ 同一次清空不会排两次。
	# ⚠ 暂停时本节点是 PAUSABLE、`_process` 不跑 ⇒ 暂停不会消耗波间隔（符合预期）。
	if _wave_pending:
		_wave_gap_left -= delta
		if _wave_gap_left <= 0.0:
			_wave_pending = false
			_spawn_wave()
	# 【task-13 / `Design/02-019 §⑩ H` + J1】"靠近自动拾取"这一类（手持物 / 金币 / 材料）
	# （`02-003 P4`：消耗品同金币）。放在 `_process` 而不是 `_unhandled_input`：
	# 它不消费任何按键 ⇒ 装备（F）与武器（F）的按键语义不受影响。
	_tick_auto_pickups(delta)
	# 【`D-270`】金币 / 材料 / 经验 / 等级：左上经验条 + 右上资源行，每帧推给 HUD
	_sync_run_stats()
	# 【`D-314b`】技能失败原因（法力不足 / 没目标）由角色侧写、这里播一条，读后清空
	if player != null and not player.pending_skill_msg.is_empty():
		hud.show_message(player.pending_skill_msg, 1.4)
		player.pending_skill_msg = ""
	_update_ground_tip()

# ================================================================ C25 局内暂停
## ESC 的入口。**打开与关闭的实现刻意分开**（`open_pause_menu` / `resume_game`），
## 因为关闭这件事发生在"另一个节点正在处理输入"的时刻，不能靠本节点的输入分支（此时它是暂停的）。
func toggle_pause() -> void:
	var frame := Engine.get_process_frames()
	if frame == _pause_frame_lock:
		return
	_pause_frame_lock = frame
	if get_tree().paused:
		resume_game()
	else:
		open_pause_menu()

## 打开暂停菜单：**冻结玩法，但菜单本身仍可交互**。
##
## 【关键就是 process_mode】`tree.paused = true` 会让所有 PAUSABLE 节点（玩家、敌人、子弹、
## HUD、本节点自己）停止 `_process` / `_physics_process` / 输入。暂停菜单挂在
## `process_mode = ALWAYS` 的 `CanvasLayer` 下并继承该模式，于是"玩法冻结、菜单能点"。
## 漏掉这一句的典型症状：界面画出来了，但一个键都不响应（看起来像卡死）。
func open_pause_menu() -> void:
	if pause_menu != null and is_instance_valid(pause_menu):
		return

	get_tree().paused = true

	pause_layer = CanvasLayer.new()
	pause_layer.name = "PauseLayer"
	# HUD 的 CanvasLayer 是默认 layer（1），暂停菜单必须压在它上面
	pause_layer.layer = 20
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_layer)

	pause_menu = PAUSE_MENU_SCENE.instantiate()
	pause_layer.add_child(pause_menu)
	pause_menu.resume_requested.connect(resume_game)
	pause_menu.main_menu_requested.connect(quit_to_main_menu)
	# 【H1】第 4 项「重新开始本局」（用户裁决把重开从 R 键挪到这里）
	pause_menu.restart_requested.connect(restart_run)

## 【H1 / 2026-10-09 用户裁决】重新开始本局：**留在关卡内**，只复位局内状态。
##
## 【与 `quit_to_main_menu()` 的区别（两条路径不能混）】
##   回主菜单   = 离开关卡 + `_abandon_run()` + 走 `App` 场景流（`D-38`）；
##   重新开始   = **不切场景**，把房间 / 击杀 / 武器槽 / 弹匣 / 装备背包全部复位。
##
## 【顺序：先解暂停，再复位】沿用 C25 的既有纪律（`paused = true` 时动场景会留下
## "世界冻着"的一帧；切场景更是会让新场景整屏点不动）。
## 【为什么不需要额外处理相机】`_start_run()` 末尾已经调了 `_reset_shake()`
##（清 `camera.offset` + 把相机拨到玩家身上 + `reset_smoothing()`），
## 而它内部先 `_configure_camera()` 再 `_build_room()` —— 顺序与"正常开一局"完全一致，
## 所以重启后不会有残留偏移 / 旧房间的平滑状态。
func restart_run() -> void:
	_close_pause_menu()
	get_tree().paused = false
	_start_run()

## 继续游戏：先销毁暂停界面，再解除暂停（顺序反了会有一帧"菜单没了但世界还冻着"）。
func resume_game() -> void:
	_close_pause_menu()
	get_tree().paused = false
	# 回到游戏时对一次焦，免得"刚才是鼠标在暂停菜单上"的状态残留
	if player != null and is_instance_valid(player):
		player.velocity = Vector2.ZERO

## 回主菜单：走现成的 `App` 场景流，并**正确清局**。
##
## 【两条不能省的纪律】
##   ① `get_tree().paused = false` 必须**在切场景之前** —— 场景树是全局的，
##      带着 `paused = true` 切过去，主菜单会整屏点不动（最难查的那种"死界面"）。
##   ② **不写存档**：一局只有在 `_finish_run()` 结算时才落盘（Record 08-001），
##      中途退出属于放弃本局，不该记进 `total_runs`，也不该发经验。
func quit_to_main_menu() -> void:
	# 【防御】装备栏与暂停菜单不会同时开（`open_inventory()` 有守卫），但"离开这一屏"
	# 的两条路都按同一顺序清理：**先解暂停，再走 `App` 场景流**。
	_close_inventory_screen()
	_close_pause_menu()
	get_tree().paused = false
	_abandon_run()
	App.goto_main_menu()

## 放弃本局：让"死亡 → 延迟结算"的协程失效，并清掉局内计数。
## 真正的节点销毁由场景切换负责（测试环境不切场景，所以这里也要把状态抹干净）。
func _abandon_run() -> void:
	_run_id += 1
	room_index = 0
	run_kills = 0
	run_minion_kills = 0
	enemies_alive = 0
	_reset_shake()

## 销毁暂停界面。
## **只用 `queue_free()`，不做 `remove_child()`**：本函数很可能正跑在暂停菜单自己的
## 输入/按钮回调里，当帧把它从树上摘掉是危险的；`queue_free` 是帧末释放，安全。
func _close_pause_menu() -> void:
	if pause_menu != null and is_instance_valid(pause_menu):
		pause_menu.queue_free()
	pause_menu = null
	if pause_layer != null and is_instance_valid(pause_layer):
		pause_layer.queue_free()
	pause_layer = null

# ================================================================ task-13 装备栏 + 背包（B）
## B 的入口。**复用 C25 的冻结通路** —— 同一个 `tree.paused` + 同款
## `process_mode = ALWAYS` 的 `CanvasLayer`，本文件里**没有第二套暂停**：
## 世界怎么被冻住、界面为什么还能点，全部与 `open_pause_menu()` 同一个机制。
##
## 【与暂停菜单的两点不同（刻意，不是漏做）】
##   ① **不共用 `pause_layer`**：两者的存活期与"谁能开谁"是两件事（`D-44` 要求暂停里按 B
##      无反应），共用一个图层会让"B 打开了但 ESC 想继续"这类交叉路径变得无法推理；
##      共用的是**通路**（冻结机制），不是**对象**。
##   ② 装备栏**不在暂停态打开**（本节点此时收不到输入，下面还有一道显式守卫）。
func toggle_inventory() -> void:
	if inventory_screen != null and is_instance_valid(inventory_screen):
		close_inventory()
	else:
		open_inventory()

## 打开装备栏：冻结玩法（`tree.paused = true`）+ 建 `ALWAYS` 图层，并把玩家的
## `Loadout` / `Inventory` **注入**界面（界面不自己 `new` 数据 —— 它只是视图）。
func open_inventory() -> void:
	if inventory_screen != null and is_instance_valid(inventory_screen):
		return
	# 【守卫】暂停菜单开着时不能开装备栏（`D-44` 要的就是"两套全屏 UI 不叠层"）。
	# 本节点是 PAUSABLE、正常情况下收不到输入，这一句是防"将来有人用代码直接调它"。
	if get_tree().paused:
		return

	get_tree().paused = true

	inventory_layer = CanvasLayer.new()
	inventory_layer.name = "InventoryLayer"
	# 与暂停层同值：都压在 HUD（layer 1）之上；两者不会同时存在（见上面的守卫）
	inventory_layer.layer = 20
	inventory_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(inventory_layer)

	inventory_screen = INVENTORY_SCENE.instantiate() as InventoryScreen
	# ⚠ **注入必须在 `add_child()` 之前**：`MenuScreen._ready()` 会立刻 `_build()`，
	# 那时就已经在读 `loadout` / `inventory` 了（晚了第一帧就是空界面）。
	# 【`D-270`】背包界面右上角也要显示 金币 / 材料 / 局内等级经验 / 局外等级
	# （回调与玩家无关，放在 if 外面；每帧重问一次，自动拾取不会漏）
	inventory_screen.stats_provider = Callable(self, "run_stats_snapshot")
	if player != null and is_instance_valid(player):
		inventory_screen.loadout = player.loadout
		inventory_screen.inventory = player.inventory
		inventory_screen.nearby_provider = Callable(self, "nearby_drops")
		inventory_screen.nearby_pickup = Callable(self, "nearby_drop_pick")
		# 【`D-230`】祈愿槽直接挂存档里那份（`Array` 是引用类型 ⇒ 界面里改的就是存档里的）
		inventory_screen.wish_slots = App.save_data().wish_slots
	inventory_layer.add_child(inventory_screen)
	inventory_screen.close_requested.connect(close_inventory)
	# 【task-35 / T1】两条丢弃触发线：
	#   ① 背包：`Inventory.drop()` 发 `item_dropped`（信号**先发**、背包**后清**）；
	#   ② 装备片区：界面自己 `loadout.unequip()` 后发 `ground_drop_requested`（见 `inventory_screen.gd`）。
	# ⚠ **连接要防重复**：装备栏可反复开关，而 `player.inventory` 是**跨屏存活**的同一个对象
	#（不防的话每开一次界面就多接一条，丢一件会掉 N 个）。
	if player != null and is_instance_valid(player) and player.inventory != null:
		if not player.inventory.item_dropped.is_connected(_on_inventory_item_dropped):
			player.inventory.item_dropped.connect(_on_inventory_item_dropped)
	if not inventory_screen.ground_drop_requested.is_connected(_spawn_dropped_equipment):
		inventory_screen.ground_drop_requested.connect(_spawn_dropped_equipment)

## 关闭装备栏。**顺序：先解暂停 → 再销毁图层。**
##
## 【为什么是这个顺序】① 解除暂停必须发生在**任何**"离开这一屏"的路径开头 ——
## C25 踩过的坑：带着 `paused = true` 切场景（回主菜单），新场景整屏点不动。
## 把"解暂停"写在最前面，将来加"从装备栏直接切场景"的入口也不会漏；
## ② `queue_free()` 是帧末释放，所以"世界已解冻、旧界面还剩最后一帧"是无害的，
## 反过来（界面没了、世界还冻着）才是一帧没有反馈的黑箱。
func close_inventory() -> void:
	get_tree().paused = false
	_close_inventory_screen()

## 销毁装备栏图层（与 `_close_pause_menu()` 同款：**只用 `queue_free()`**，
## 因为本函数很可能正跑在界面自己的输入回调里）。
func _close_inventory_screen() -> void:
	if inventory_screen != null and is_instance_valid(inventory_screen):
		inventory_screen.queue_free()
	inventory_screen = null
	if inventory_layer != null and is_instance_valid(inventory_layer):
		inventory_layer.queue_free()
	inventory_layer = null

# ================================================================ C26 开发者模式
## F12 的入口。**再按一次退出**，两条路都走这里。
func toggle_dev_mode() -> void:
	if dev_mode:
		exit_dev_mode()
	else:
		enter_dev_mode()

## 进入开发者模式：换成大房间，地上摆**当前全部武器**（`WeaponLibrary.all_ids()`，不写死），
## 台上摆**全部敌人外壳**（注册表 `ENEMY_SCENE_REGISTRY`）的木桩怪。
##
## 【为什么用 `all_ids()` 而不是列四把】武器库是唯一事实源。写死的话，
## 以后加了第五把武器，开发者模式里照样只有四把 —— 而"试手感"正是它存在的理由。
func enter_dev_mode() -> void:
	if dev_mode:
		return
	dev_mode = true
	arena_size = Vector2(DEV_ARENA_W, DEV_ARENA_H)
	player.health.reset()
	hud.set_dev_mode(true)
	_build_dev_room()
	_configure_camera()
	_reset_shake()
	hud.show_message("开发者模式：F 拾取武器 · F12 退出", 3.0)

## 回到普通房间尺寸 + 关掉开发者模式标记。
## 【为什么要有这个函数】`arena_size` 是状态，任何"回到正常流程"的入口都应该走它，
## 免得某条路径忘了复位，留下一个"大场子里的普通房间"。
func _reset_arena() -> void:
	dev_mode = false
	# 【task-61】尺寸来自关卡数据（第 1 关 = 864×544，与 `ARENA_W/ARENA_H` 同值）
	arena_size = current_level.arena_size
	hud.set_dev_mode(false)

## 退出开发者模式：回到**同一个房间序号**的正常房间（重新生成敌人），
## 武器槽**刻意保留** —— 在大房间里试出来的手感，退出后应该能直接接着打。
func exit_dev_mode() -> void:
	if not dev_mode:
		return
	_reset_arena()

	_build_room()
	_configure_camera()
	_reset_shake()
	hud.show_message("退出开发者模式", 1.5)

## 【task-38 / BUG-2-A】把每个障碍物矩形变成 `Entities` 下的一个**可视节点**（参与 y-sort）。
##
## 【为什么挂在 `Entities` 下而不是 `World` 下】`World` 在 `Entities` **之前**，
## 同 `z_index` 下**后画的在上** ⇒ 挂在 `World` 里永远挡不住角色。
## `Entities` 开了 `y_sort_enabled` ⇒ 只有**它的直接子节点**才与角色一起排序
##（整棵子树会被当成一个排序项）⇒ 每个矩形必须是 `entities` 的**直接子节点**。
##
## 【排序键】`position.y = r.end.y`（矩形南沿）——理由见 `obstacle_visual.gd` 的文件头。
## ⚠ **判定/碰撞一位不动**：本函数只创建 `ObstacleVisual`（纯 `Node2D` + `_draw`），
## 不碰 `_wall_rects` / `_pillar_rects`，也不加任何 `CollisionShape2D`/`Area2D`（`D-21`/`D-22`）。
func _rebuild_obstacle_visuals() -> void:
	if floor_node == null or entities == null:
		return
	for c in entities.get_children():
		if c is ObstacleVisual:
			c.queue_free()
	for r in _wall_rects:
		_add_obstacle_visual(r, false)
	for r in _pillar_rects:
		_add_obstacle_visual(r, true)
	# 【task-38 / BUG-2-B】把障碍物矩形喂给玩家做**影子裁剪**（接口变更，见 `INTERFACE`）
	# 【`D-189` 2026-10-18】掩体改用**碰撞矩形**（`_pillar_solids`）而不是渲染矩形 `_pillar_rects`：
	#   影子被"物理上挡住"的地方裁掉才合理 —— 森林掩体的碰撞体已经对齐装饰图的实心区，
	#   再拿渲染矩形去裁，影子会在**装饰图外的空气里**被切掉一块。
	if player != null and is_instance_valid(player):
		var all: Array[Rect2] = []
		all.append_array(_wall_rects)
		all.append_array(_pillar_solids)
		player.set_obstacle_rects(all)

func _add_obstacle_visual(r: Rect2, pillar: bool) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var n := ObstacleVisual.new()
	n.name = "Obstacle_%s_%d_%d" % ["pillar" if pillar else "wall", int(r.position.x), int(r.position.y)]
	n.rect = r
	n.floor_ref = floor_node
	n.is_pillar = pillar
	n.z_index = 0
	n.position = Vector2(0.0, r.end.y)          # ← 排序键 = 南沿
	entities.add_child(n)

# ================================================================ task-46（L1）第二片：商店**运行时接线**
## ⚠ 铁律（`code2` 留的、`roles/code.md §38` 也写着）：**不许把 `try_buy()` 改成"先扣钱再试加物品"**。
## 正确顺序 = **`ok == true` ⇒ 先 `add()` 物品、再把 `run_gold = new_gold`**（`ShopLibrary.try_buy()` 是纯函数、
## 只在全部条件满足时返回 `new_gold` ⇒ "背包满却扣了钱"在结构上不可能发生）。
##
## 【本片范围】**休息层房间类型 + 商店接待 + 交易接线**。
## ⚠ `Design/17 §4-①`（休息层出现在第几间）**待设计定案** ⇒ 我只留**显式入口** `enter_shop_room()`，
## **不排期、不自动插入**（谁排期谁拍板，那是设计的事）。
## 商店界面实例与它的图层（与 `inventory_screen`/`inventory_layer` 同款）
var shop_screen: ShopScreen = null
var shop_layer: CanvasLayer = null
var shop_stock: Array = []
## 休息层标记（战斗房为 false）。`enemies_alive` 恒 0 ⇒ **不参与"清空开门"**
var in_shop_room: bool = false
## 【task-90 / `Design/28 §3-②`】本商店房**已刷新次数**（上限 `Economy.SHOP_REFRESH_MAX`）；
## **进商店房时清零**（⇒ "每个商店房 3 次"，而不是"整局 3 次"）。
var _shop_refresh_count: int = 0

## 【task-78 / `Design/27 §3`】铁匠界面与它的图层（与 `shop_screen` / `shop_layer` 同款）
var forge_screen: ForgeScreen = null
var forge_layer: CanvasLayer = null
## 【task-78 / `Design/27 §4`】奖励箱界面与它的图层
var reward_screen: RewardScreen = null
var reward_layer: CanvasLayer = null
## 奖励箱是否已开（**一次性**，防刷：`Design/27 §4.1`）
var chest_opened: bool = false
## 当前打开的奖励箱节点（成功发放后由它自己 `queue_free()` —— 箱子消失是"开过了"的可见证据）
var _chest_node: Interactable = null

## 进入休息层：**无战斗、无清空开门**（`Design/03-001`：休息区仅商人）。
## 【为什么不做成"自动排在第 N 间"】`Design/17 §4-①` 未定案 ⇒ 排期是**设计的决定**，程序留入口即可。
## 【task-46 / L1 第三片】开商店界面（**与 `open_inventory()` 逐条同款**：守卫 ⇒ paused ⇒
## `process_mode = ALWAYS` 的 CanvasLayer ⇒ 注入 ⇒ `close_requested`）。
## ⚠ 注入必须在 `add_child()` **之前**（`MenuScreen._ready()` 立刻 `_build()`）。
func open_shop() -> void:
	if shop_screen != null and is_instance_valid(shop_screen):
		return
	if get_tree().paused:                 # 与暂停菜单/装备栏互斥（`D-44`：两套全屏 UI 不叠层）
		return
	get_tree().paused = true
	shop_layer = CanvasLayer.new()
	shop_layer.name = "ShopLayer"
	shop_layer.layer = 20
	shop_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(shop_layer)
	shop_screen = SHOP_SCENE.instantiate() as ShopScreen
	shop_screen.host = self              # ← 界面只通过 `buy_shop_slot()` 交易
	shop_layer.add_child(shop_screen)
	shop_screen.close_requested.connect(close_shop)

func close_shop() -> void:
	get_tree().paused = false
	if shop_screen != null and is_instance_valid(shop_screen):
		shop_screen.queue_free()
	shop_screen = null
	if shop_layer != null and is_instance_valid(shop_layer):
		shop_layer.queue_free()
	shop_layer = null
## ⚠ `announce = false`：**休息层**复用这条链路（`_build_rest_room()` 里叫它），但休息层有自己的
##   **常驻** room banner（"休息层 · 商人 / 铁匠 / 奖励箱"）和专属曲 `rest` ⇒ 不再弹商店口径的 toast、
##   也不先请求一下 `shop` 曲。否则屏幕上会**两行字重影**（大 banner + 小 toast），
##   而且 BGM 会"先响一帧 shop 再切 rest"。商店房照旧 `announce = true`。
func enter_shop_room(announce: bool = true) -> void:
	in_shop_room = true
	enemies_alive = 0
	# 【task-90 / `Design/28 §3-①②`】价目随关涨（第 1 关逐位不变）⇒ 生成时带上大关号；
	# 并**清零刷新次数**（"每个商店房 3 次"）。
	shop_stock = ShopLibrary.roll_stock(rng, current_stage())
	_shop_refresh_count = 0
	# 【task-67 / `Design/18 §8.4`】独立商店房 → `shop`（`§8.1` 的 key 清单第 4 个）
	if announce:
		Bgm.play_key(&"shop")
		if hud != null:
			hud.show_message("休息层：商人（3 格货架）", 2.0)

## 离开休息层（进下一间战斗房时由房间构建流程调用）
func leave_shop_room() -> void:
	in_shop_room = false
	shop_stock = []
	# 【task-67】离开休息层回普通房曲（`shop` → `room`；同 key 不重启由 `Bgm` 内部判）
	Bgm.play_key(&"room")

## ⭐ **交易接线**（§3.3）。返回 `{ok, reason, price, shortfall, new_gold}`：
##   · `ok == false` ⇒ **`run_gold` 一个字节都不动**（钱不够 / 已售 / 容器满三条全在 `try_buy()` 里判掉）；
##   · `ok == true`  ⇒ **先 `add()`、再写 `run_gold`**（顺序不能反 —— 反了就是"钱扣了物没给"）。
## 【`D-276`】同槽 + 同套 + 同品质的两件护甲自动合成一件（品质 +1），可级联。
## 触发点：任何"装备进背包"的成功路径（拾取 / 宝箱 / 商店 / 锻造成品）。
## 用户 2026-10-24：「同类型同品阶装备会自动两个合成一个更高级的」。
## ⚠ 只动背包里的件：穿在身上的不参与（穿着的 13 格同槽只有一件，本来也不会重）。
## ⚠ 上限：`min(RARITY_CAP, 套装 max_rarity)`；锻造件另外封在 `ForgeLibrary.RARITY_MAX`（⛔ 锻造永不出神话）。
## 返回合并次数（测试用）。
func _armor_rarity_cap(it: EquipmentData) -> int:
	var cap := LootLibrary.RARITY_CAP
	if it.set_id != "":
		var def := ArmorSet.find(it.set_id)
		if def != null and def.max_rarity >= 0:
			cap = mini(cap, def.max_rarity)
	if it.forged:
		cap = mini(cap, ForgeLibrary.RARITY_MAX)
	return clampi(cap, 0, LootLibrary.RARITY_CAP)

func _auto_merge_armor() -> int:
	if player == null or player.inventory == null:
		return 0
	var merged := 0
	var guard := 0
	while guard < 512:
		guard += 1
		var items: Array = player.inventory.items
		var picked := false
		for i in items.size():
			var a: EquipmentData = items[i]
			if a == null or a.slot_span.size() > 1:
				continue
			if a.rarity >= _armor_rarity_cap(a):
				continue
			for j in range(i + 1, items.size()):
				var b: EquipmentData = items[j]
				if b == null or b.slot_span.size() > 1:
					continue
				if a.slot_id != b.slot_id or a.set_id != b.set_id or a.rarity != b.rarity:
					continue
				var up := EquipmentData.make_armor(a.slot_id, a.rarity + 1, null, a.set_id)
				if up == null:
					continue
				up.forged = a.forged and b.forged
				player.inventory.remove(a)
				player.inventory.remove(b)
				if not player.inventory.add(up):
					# 兜底：刚空出两格，理论上不会失败；失败就原样还回去
					player.inventory.add(a)
					player.inventory.add(b)
					return merged
				merged += 1
				if hud != null:
					hud.show_message("装备合成：%s + %s ⇒ %s" % [a.display_name, b.display_name,
						up.display_name], 1.8)
				picked = true
				break
			if picked:
				break
		if not picked:
			break
	return merged

## `container_is_held`：商品要进 `Loadout.held_items`（消耗品，容量 3）还是 `Inventory`（25）。
func buy_shop_slot(index: int, container_is_held: bool = false) -> Dictionary:
	var res := ShopLibrary.try_buy(shop_stock, index, run_gold,
		_shop_used_count(container_is_held), _shop_capacity(container_is_held))
	if not bool(res.get("ok", false)):
		return res
	var item := _shop_item_at(index)
	if item == null:
		# 理论上到不了（`try_buy` 已校验下标）；防御性地**不扣钱**
		return {"ok": false, "reason": "empty", "price": int(res.get("price", 0)),
			"shortfall": 0, "new_gold": run_gold}
	var added := false
	if container_is_held:
		added = player.loadout.add_held(item)
	else:
		added = player.inventory.add(item)
	if not added:
		# 【防呆】容量已核过、单线程 ⇒ 不该发生；万一发生 ⇒ **不扣钱**（宁可白给也不能吞钱）
		return {"ok": false, "reason": "full", "price": int(res.get("price", 0)),
			"shortfall": 0, "new_gold": run_gold}
	run_gold = int(res.get("new_gold", run_gold))     # ← 只有成功加了物品才动钱
	if not container_is_held:
		_auto_merge_armor()     # 【`D-276`】新装备进包后试合成
	ShopLibrary.mark_sold(shop_stock, index)          # 同一件只能买一次（§3.3-3）
	# 【task-23 / `Design/18 §2` #10】购买成功音（`buy`）。
	# ⚠ 放在**成交之后**（成功路径）：失败/钱不够/已售**都不响**（买不成却"叮"一声会骗玩家）。
	# ⚠ 与 `ui_click` 是两个 key：点格子响 `ui_click`（按钮工厂里），成交再响 `buy`。
	Sfx.play(&"buy")
	res["item"] = item
	return res

func _shop_item_at(index: int) -> EquipmentData:
	if index < 0 or index >= shop_stock.size():
		return null
	return shop_stock[index].get("item", null) as EquipmentData

func _shop_used_count(held: bool) -> int:
	if held:
		return player.loadout.used_count() if player.loadout != null else 0
	return player.inventory.used_count() if player.inventory != null else 0

func _shop_capacity(held: bool) -> int:
	if held:
		return Loadout.HELD_CAPACITY
	return player.inventory.capacity if player.inventory != null else 0

# ================================================================ 商店刷新（task-90）
## 【`task-90` / `Design/28 §3-②`】刷新的**唯一原子入口**（界面 / 测试都只调它）：
##   判上限 ⇒ 判钱 ⇒ 重掷未售格 ⇒ 扣钱 ⇒ 播音 —— 任何失败分支**`run_gold` 一个字节都不动、
##   货架也不变**（`Design/17 §3.3` 同款原子纪律：不能"钱扣了货没换"）。
##
## 返回 `{ok, reason, price, new_gold, rerolled, shortfall}`；`reason`：
##   `""`（成功）· `"limit"`（本店已刷满 `Economy.SHOP_REFRESH_MAX` 次，`Design/28 §3-②`：第 4 次拒绝）
##   · `"gold"`（钱不够，带 `shortfall`）· `"sold_out"`（**没有未售格可重掷** ⇒ 不扣钱、不空转）
##   · `"empty"`（本房没有货架，防御）
##
## ⚠ 顺序说明：规格写的是"判上限 → 判钱 → 扣钱 → 重掷"，这里把**重掷放在扣钱之前** ——
##   因为"重掷 0 格"（全卖光）**不该收钱**，而重掷本身是纯数据操作、不会失败 ⇒ 先重掷后扣钱
##   同样满足"要么都发生、要么都不发生"的原子性，且多挡掉一种"花了钱什么都没变"。
func refresh_shop_stock() -> Dictionary:
	if _shop_refresh_count >= Economy.SHOP_REFRESH_MAX:
		return {"ok": false, "reason": "limit", "price": 0, "new_gold": run_gold,
			"rerolled": 0, "shortfall": 0}
	if shop_stock.is_empty():
		return {"ok": false, "reason": "empty", "price": 0, "new_gold": run_gold,
			"rerolled": 0, "shortfall": 0}
	var n := _shop_refresh_count + 1
	var price := Economy.shop_refresh_price(current_stage(), n)
	if run_gold < price:
		return {"ok": false, "reason": "gold", "price": price, "new_gold": run_gold,
			"rerolled": 0, "shortfall": price - run_gold}
	var rerolled := ShopLibrary.reroll_unsold(shop_stock, rng, current_stage())
	if rerolled <= 0:
		# 全卖光了 ⇒ 没有可重掷的格子（⛔ 不扣钱：花了钱却什么都没变是骗玩家）
		return {"ok": false, "reason": "sold_out", "price": price, "new_gold": run_gold,
			"rerolled": 0, "shortfall": 0}
	run_gold -= price
	_shop_refresh_count = n
	# 【`Design/18 §7.5#5`】刷新成功音（`shop_refresh`）—— ⚠ **只在成功路径**响：
	#   钱不够 / 已达上限 / 无可重掷**都不响**（"刷不成却叮一声"会骗玩家）。
	#   缺文件 ⇒ `Sfx.play()` 静默降级（`§8.5`：不播、不报错、不崩）。
	Sfx.play(&"shop_refresh")
	return {"ok": true, "reason": "", "price": price, "new_gold": run_gold,
		"rerolled": rerolled, "shortfall": 0}

## 刷新的**只读预览**（给界面显示价与置灰用；⛔ 不写任何状态、不消耗随机数）。
## 返回 `{price, count, max, at_limit, can}`。
func shop_refresh_preview() -> Dictionary:
	var at_limit := _shop_refresh_count >= Economy.SHOP_REFRESH_MAX
	var n := mini(_shop_refresh_count + 1, Economy.SHOP_REFRESH_MAX)
	var price := Economy.shop_refresh_price(current_stage(), n)
	return {"price": price, "count": _shop_refresh_count, "max": Economy.SHOP_REFRESH_MAX,
		"at_limit": at_limit,
		"can": (not at_limit) and (not shop_stock.is_empty()) and run_gold >= price}

# ================================================================ 铁匠 / 奖励箱（task-78）

## 【task-78 / `Design/27 §3.1`】开锻造界面（**与 `open_shop()` 逐条同款**：守卫 ⇒ `paused` ⇒
## `PROCESS_MODE_ALWAYS` 的 `CanvasLayer` ⇒ **先注入 `host` 再 `add_child()`** ⇒ `close_requested`）。
## ⚠ 注入必须在 `add_child()` **之前**（`MenuScreen._ready()` 立刻 `_build()`，那时要能读到 host）。
func open_forge() -> void:
	if forge_screen != null and is_instance_valid(forge_screen):
		return
	if get_tree().paused:                 # 与暂停菜单/装备栏/商店互斥（`D-44`：两套全屏 UI 不叠层）
		return
	get_tree().paused = true
	forge_layer = CanvasLayer.new()
	forge_layer.name = "ForgeLayer"
	forge_layer.layer = 20
	forge_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(forge_layer)
	forge_screen = FORGE_SCENE.instantiate() as ForgeScreen
	forge_screen.host = self              # ← 界面只通过 `try_forge()` 交易
	forge_layer.add_child(forge_screen)
	forge_screen.close_requested.connect(close_forge)

func close_forge() -> void:
	get_tree().paused = false
	if forge_screen != null and is_instance_valid(forge_screen):
		forge_screen.queue_free()
	forge_screen = null
	if forge_layer != null and is_instance_valid(forge_layer):
		forge_layer.queue_free()
	forge_layer = null

## 【task-78 / `Design/18 §7.5#8`】锻造**失败**的唯一发声点（四条失败分支共用：`invalid` ×2 /
## `material` / `gold` / `full`（含"扣了又退回"那条））。
## ⚠ 它与成功的 `forge_ok`（`§7.5#7`）**必须是两个可分辨的 key** —— 所以这里**故意不给 fallback**：
##   把"失败"回落到别的音会抹掉"成功 / 失败可分辨"这条契约本身。
## ⚠ 缺文件 ⇒ `Sfx.play()` 静默降级（`§8.5`：不播、不报错、不崩）—— 素材未到不阻塞本任务。
func _play_forge_fail() -> void:
	Sfx.play(&"forge_fail")

## 【`D-246`】武器品质升级的**唯一入口**（与 `try_forge()` 同一条纪律：界面只调它、⛔ 界面绝不自己扣钱）。
## 口径（用户 2026-10-24 纠正）：初始武器 = 「普通」，休息区铁匠**一次升到「高端」**。
## `slot_index` 只认 `SlotIds.WEAPON`（2 个武器槽）；装备品质升级走 `try_forge()`（锻造重铸）。
## 返回 `{ok, reason, shortfall, display_name, quality}`，`reason` ∈ `invalid / empty / maxed / gold`。
## ⚠ 品质是**每把实例**的字段：改的就是 `WeaponHolder.weapons[slot]` 那一个实例（组件按引用持有）。
func try_upgrade_weapon(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= SlotIds.WEAPON.size():
		_play_forge_fail()
		return {"ok": false, "reason": "invalid", "shortfall": 0}
	var w := weapon_in_slot(slot_index)
	if w == null:
		_play_forge_fail()
		return {"ok": false, "reason": "empty", "shortfall": 0}
	# 【`D-258`】铁匠只升到「高端」（`FORGE_MAX_QUALITY`），史诗以上暂无渠道
	if w.quality >= WeaponLibrary.FORGE_MAX_QUALITY:
		_play_forge_fail()
		return {"ok": false, "reason": "maxed", "shortfall": 0}
	# 【`D-302`】只有初始武器与明确标了的武器能升（用户 2026-10-24）
	if not w.forge_upgradable:
		_play_forge_fail()
		return {"ok": false, "reason": "forbidden", "shortfall": 0}
	var gold_cost := weapon_upgrade_cost()
	if run_gold < gold_cost:
		_play_forge_fail()
		return {"ok": false, "reason": "gold", "shortfall": gold_cost - run_gold}
	run_gold -= gold_cost
	w.quality = WeaponLibrary.FORGE_MAX_QUALITY
	# 【`D-302`】升级链：升满即换下一形态（木剑⇒刀 / 发射器⇒手套 / 法杖⇒宝石法杖）
	if w.upgrade_to != &"":
		var nx := WeaponLibrary.create(String(w.upgrade_to))
		if nx != null:
			nx.quality = WeaponLibrary.FORGE_MAX_QUALITY
			player.weapons.equip(slot_index, nx)
			player.weapons.select(slot_index)
			w = nx
	Sfx.play(&"forge_ok")
	if hud != null and player != null:
		hud.update_hud(player.health, player.current_weapon(), room_index + 1, enemies_alive)
	return {"ok": true, "reason": "", "shortfall": 0, "display_name": w.display_name,
		"quality": w.quality}

## 【`D-293`】回收价（界面展示用；汇率只在 `Economy.sell_gold_for()` 一处）
func sell_price_of(item: EquipmentData) -> int:
	if item == null:
		return 0
	return Economy.sell_gold_for(item.rarity, current_stage())

## 【`D-293`】背包里的防具清单（回收页的**唯一数据源**：只列背包、不列已穿戴）。
## ⚠ 回收的是"多余"装备 ⇒ 已穿戴的 13 槽一件都不出现在这里（想卖先卸下）。
func bag_armors() -> Array:
	var out: Array = []
	if player == null or player.inventory == null:
		return out
	for it in player.inventory.items:
		var e := it as EquipmentData
		if e != null and e.is_armor():
			out.append(e)
	return out

## 【`D-293`】回收**唯一入口**（与 `try_forge()` / `try_upgrade_weapon()` 同一条纪律：
## 界面只调它、⛔ 界面绝不自己加钱/删物品）。
## 价格 = `Economy.sell_gold_for()`（商人售价 × 50%），`reason` ∈ `invalid / missing`。
## ⚠ 只认**背包里确实存在**的那一件：传进来但不在背包（比如已经卖掉/已穿戴）一律 `missing`，
##   否则"点两下卖同一件"会刷钱。
func try_sell_armor(item: EquipmentData) -> Dictionary:
	if item == null or not item.is_armor():
		return {"ok": false, "reason": "invalid", "gold": 0}
	if player == null or player.inventory == null:
		return {"ok": false, "reason": "missing", "gold": 0}
	if not player.inventory.remove(item):
		return {"ok": false, "reason": "missing", "gold": 0}
	var gold := Economy.sell_gold_for(item.rarity, current_stage())
	run_gold += gold
	Sfx.play(&"forge_ok")
	if hud != null:
		hud.show_message("回收「%s」⇒ +%d 金币" % [item.display_name, gold], 1.6)
	return {"ok": true, "reason": "", "gold": gold, "display_name": item.display_name,
		"rarity": item.rarity}

## 【`D-246`】升级价（界面展示用；数值只在 `Economy` 一处）
func weapon_upgrade_cost() -> int:
	return Economy.weapon_upgrade_gold(current_stage())

## 【`D-246`】取某个武器槽上的实例（空槽 / 越界 ⇒ null）。⛔ 别让界面直接摸 `weapons.weapons`。
func weapon_in_slot(slot_index: int) -> WeaponData:
	if player == null or player.weapons == null:
		return null
	if slot_index < 0 or slot_index >= player.weapons.weapons.size():
		return null
	return player.weapons.weapons[slot_index]

## ⭐ **锻造的唯一入口**（`Design/27 §3.2` 的原子性）：界面**只调它**，⛔ **界面绝不自己扣资源**。
## 顺序 = **先校验 → 先扣材料与金币 → 再生成装备 → `add()` 失败则把两笔都退回**。
## 返回 `{ok, reason, shortfall, item, display_name, rarity}`；`reason` ∈ `invalid / material / gold / full`。
## ⚠ **任一失败分支：材料 / 金币 / 背包三处逐位不变**（"扣了钱不给东西"是本任务最不能出的错）。
func try_forge(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= SlotIds.ARMOR.size():
		_play_forge_fail()
		return {"ok": false, "reason": "invalid", "shortfall": 0}
	var slot_id: StringName = SlotIds.ARMOR[slot_index]
	# ⚠ 允许集的**唯一判据**在 `ForgeLibrary`（只有 13 个装备槽；武器 / 手持物不可锻造）
	#   ⇒ 界面传来的下标一律不信，再过一遍闸门。
	if not ForgeLibrary.is_forgeable_slot(slot_id):
		_play_forge_fail()
		return {"ok": false, "reason": "invalid", "shortfall": 0}
	# ① 校验（这一整段**一分不动**）
	if run_materials < ForgeLibrary.MATERIAL_COST:
		_play_forge_fail()
		return {"ok": false, "reason": "material",
			"shortfall": ForgeLibrary.MATERIAL_COST - run_materials}
	# 【task-90 / `D-161` + `Design/28 §1.2 C5`】金币消耗 = **基准 5 × 关卡系数**（第 1 关 = 5，逐位不变）。
	#   材料那一半仍归 `ForgeLibrary.MATERIAL_COST`（`Design/05-007 §1`）；两处**基准值**由 `g10`
	#   的一条钉子断言钉在一起（`Economy.FORGE_GOLD_BASE == ForgeLibrary.GOLD_COST`）。
	var gold_cost := Economy.forge_gold(current_stage())
	if run_gold < gold_cost:
		_play_forge_fail()
		return {"ok": false, "reason": "gold", "shortfall": gold_cost - run_gold}
	if player.inventory.used_count() >= player.inventory.capacity:
		_play_forge_fail()
		return {"ok": false, "reason": "full", "shortfall": 0}
	# ② 先扣（材料 + 金币）
	run_materials -= ForgeLibrary.MATERIAL_COST
	run_gold -= gold_cost
	# ③ 再生成：品质按权重 75 / 20 / 5（保底 下标 2、封顶 下标 4 ⇒ ⛔ **永不出神话**）
	var rarity := ForgeLibrary.roll_rarity(rng)
	var item := EquipmentData.make_armor(slot_id, rarity, rng, Loadout.FORGED_SET_ID)
	item.forged = true                    # ← 4 件才能吃到 `05-007 §6` 的 −15%（`D-153`）
	# ④ 放包；万一失败 ⇒ **把两笔都退回去**（宁可白做，也不能吞资源）
	if not player.inventory.add(item):
		run_materials += ForgeLibrary.MATERIAL_COST
		run_gold += gold_cost
		_play_forge_fail()
		return {"ok": false, "reason": "full", "shortfall": 0}
	_auto_merge_armor()     # 【`D-276`】锻造件进包后试合成
	# 【task-78 / `Design/18 §7.5#7`】成功音。⚠ 与失败的 `forge_fail`（`§7.5#8`）**必须是两个
	#   可分辨的 key**；这里的 `buy` 回落**只在"`forge_ok` 文件缺失"时**生效（`§8.5` 静默降级），
	#   不是"成功/失败同音"的设计 —— 两者同时缺文件时才会都听不到。
	Sfx.play(&"forge_ok", 0.0, &"buy")
	if hud != null:
		hud.show_message("锻造：%s" % item.display_name, 2.0)
	return {"ok": true, "reason": "", "shortfall": 0, "item": item,
		"display_name": item.display_name, "rarity": rarity}

## 【`D-246` 取代"只做入口"】升级页现在做的是**武器品质**，唯一入口是
## `try_upgrade_weapon()`（下面）。这个旧名保留成薄转发，免得别的调用点断掉；
## ⛔ 不要再往里加第二份规则。
func try_upgrade(slot_index: int) -> Dictionary:
	return try_upgrade_weapon(slot_index)

## 【task-78 / `Design/27 §4.2`】开奖励箱界面（与商店/铁匠**同一条通路**）。
## 【`D-308`】开箱**不再弹任何界面**：按 F 直接结算，武器掉在地上去捡。
## 用户 2026-10-24 原话：「打开宝箱时不应该有多余界面…宝箱里的武器直接掉到地上而非直接替换掉手中的武器」
##
## ⚠ 以前这里是 `paused = true` + `RewardLayer` + `RewardScreen` 一整套；
##   现在 `try_open_chest()` 自己就完成发放，界面层彻底不进这条链。
##   `close_chest()` 保留（旧测试/旧调用点还要能调），但已经没有界面可关。
func open_chest(chest: Interactable = null) -> void:
	if chest_opened:                      # 一次性（`§4.1`）：开过了就不再开
		return
	if get_tree().paused:
		return
	_chest_node = chest
	try_open_chest()

func close_chest() -> void:
	get_tree().paused = false
	if reward_screen != null and is_instance_valid(reward_screen):
		reward_screen.queue_free()
	reward_screen = null
	if reward_layer != null and is_instance_valid(reward_layer):
		reward_layer.queue_free()
	reward_layer = null

## ⭐ **奖励箱的唯一入口**（`Design/27 §4.2`）：界面**只调它**。
## 内容 = `LootLibrary.plan_for(TREASURE)` ⇒ **1 把武器（玩家选近战 / 远程）+ 2 件装备**；
## **0 金币、0 材料**（⛔ 这里绝不调 `roll_gold()` / `add_material()` —— 箱子是免费奖励）。
## 原子性：**背包放不下 2 件装备** ⇒ 返回 `full`、**箱子不消耗、一件都不给**（先校验、后发放）。
## `choice_kind`：`&"melee"` / `&"ranged"`（与 `LootLibrary` 的 `kind` 口径一致）。
## 【`D-297`】奖励箱不再让玩家选类型：随机给一把「这个角色拿得了的」武器。
## 池子 = 本关掉落池去掉 `cannot_wield()` 的（武士 ⇒ 远程/法术一颗都抽不到）。
func _random_usable_weapon_id(exclude_owned: bool = false) -> String:
	var owned: Dictionary = {}
	if exclude_owned and player != null and is_instance_valid(player) and player.weapons != null:
		for held in player.weapons.weapons:
			if held != null:
				owned[String(held.id)] = true
	var pool: Array[String] = []
	var fresh: Array[String] = []
	for id in WeaponLibrary.drop_ids_for_stage(current_stage()):
		var w := WeaponLibrary.create(id)
		if w == null:
			continue
		if player != null and player.character != null and player.character.cannot_wield(w):
			continue
		pool.append(id)
		if not owned.has(id):
			fresh.append(id)
	if exclude_owned and not fresh.is_empty():
		return fresh[rng.randi_range(0, fresh.size() - 1)]
	if not pool.is_empty():
		return pool[rng.randi_range(0, pool.size() - 1)]
	return ""

func try_open_chest() -> Dictionary:
	if chest_opened:
		return {"ok": false, "reason": "opened", "shortfall": 0}
	# ① 生成武器（【`D-297`】不再由玩家选类型：随机 + 按角色过滤，见 `_random_usable_weapon_id()`）
	#   ⚠ `exclude_owned = true`：**用户 2026-10-18 口径 —— 奖励箱不许爆出玩家已经持有的武器**
	var wid := _random_usable_weapon_id(true)
	if wid.is_empty():
		return {"ok": false, "reason": "weapon", "shortfall": 0}
	var weapon := WeaponLibrary.create(wid)
	weapon.quality = WeaponLibrary.roll_drop_quality(rng)
	if weapon == null:
		return {"ok": false, "reason": "weapon", "shortfall": 0}
	# 【`D-269`】拿不了 ⇒ 这把武器**折算成金币**，箱子照样开、2 件装备照发。
	# ⚠ 以前这里是 `reason = "character"` 整箱拒绝：玩家点开箱子一无所获，比给错东西更糟。
	var converted := player.character != null and player.character.cannot_wield(weapon)
	var salvage_gold := Economy.weapon_salvage_gold(weapon.quality, current_stage()) if converted else 0
	# ② 生成 2 件装备（品质 ≥ `MIN_TREASURE`，走宝藏表权重 —— 与宝藏房同口径）
	var armors: Array[EquipmentData] = []
	for entry: Dictionary in LootLibrary.plan_for(LootTable.SourceKind.TREASURE, rng):
		if String(entry.get("type", "")) != "equipment":
			continue
		for _i in maxi(1, int(entry.get("count", 1))):
			var slot_id: StringName = SlotIds.ARMOR[rng.randi_range(0, SlotIds.ARMOR.size() - 1)]
			var rarity := maxi(LootLibrary.MIN_TREASURE,
				LootLibrary.roll_rarity_at_stage(LootTable.SourceKind.TREASURE, current_stage(), rng,
					_loot_luck()))
			var piece := ArmorSet.roll_piece(rng)
			var set_id: String = ""
			if not piece.is_empty():
				set_id = String(piece.get("set_id", ""))
				slot_id = piece.get("slot", slot_id)
			armors.append(EquipmentData.make_armor(slot_id, rarity, rng, set_id))
	# ③ 发放：装备先入包；**放不下的直接掉在地上**（【`D-308`】开箱没有界面了，
	#    所以不能再有"背包满了 ⇒ 整箱拒绝"这种玩家看不到原因的失败态）
	var added: Array[EquipmentData] = []
	var spilled: Array[EquipmentData] = []
	for a: EquipmentData in armors:
		if player.inventory.add(a):
			added.append(a)
		else:
			spilled.append(a)
	_auto_merge_armor()     # 【`D-276`】宝箱的装备进包后试合成
	# 【`D-308`】背包放不下的装备掉在箱子旁边（不吞、不拒绝）
	for sp: EquipmentData in spilled:
		_spawn_chest_armor(sp)
	if converted:
		# 【`D-269`】折算：金币直接进本局金币（与拾取金币同一本账）
		run_gold += salvage_gold
	else:
		# 【`D-308`】武器**掉在地上**，⛔ 不替换玩家手里的那把（用户 2026-10-24）
		_spawn_chest_weapon(weapon)
	chest_opened = true
	if _chest_node != null and is_instance_valid(_chest_node):
		_chest_node.queue_free()               # 箱子消失 = "已经开过了"的可见证据（防第二次）
	_chest_node = null
	# 【task-78 / `Design/18 §7.5`】开箱音；缺文件时静默回退到既有 `pickup`（`Design/27 §4.1`）
	Sfx.play(&"chest_open", 0.0, &"pickup")
	if not converted:
		# 【`D-266`】宝箱开出的武器也算"获取"一次（折算成金币的**不算**获取）
		App.save_data().bump_weapon_stat(String(weapon.id), "acquired")
	App.persist_save()
	if hud != null:
		if converted:
			hud.show_message("「%s」用不了 ⇒ 折算 %d 金币（+%d 件装备）"
				% [WeaponLibrary.display_full(weapon), salvage_gold, armors.size()], 2.0)
		else:
			hud.show_message("开箱：%s 掉在地上（+%d 件装备）"
				% [WeaponLibrary.display_full(weapon), armors.size()], 2.0)
	return {"ok": true, "reason": "", "shortfall": 0, "weapon": weapon,
		"weapon_id": wid, "armors": armors, "spilled": spilled,
		"display_name": WeaponLibrary.display_full(weapon),
		"converted": converted, "gold": salvage_gold}

func _build_dev_room() -> void:
	_clear_room()
	_build_dev_walls()
	# 【task-30】开发者大房间也按"当前大关"取地形色（默认第 1 关 ⇒ 与现状逐位一致）
	floor_node.set_stage(current_stage())
	floor_node.setup(arena_size, _wall_rects, _pillar_rects)
	_apply_ambient()
	_rebuild_obstacle_visuals()

	# 站在房间最下沿中间（`D-220`：下面多了 5 排装备，原来 0.84 会站在装备上）
	player.global_position = Vector2(arena_size.x * 0.5, arena_size.y * 0.94)
	player.reset_for_new_room()

	_spawn_dev_pickups()
	_spawn_dev_item_samples()
	_spawn_dev_armor_grid()       # 【`D-220`】5 套 × 13 部位 = 65 件全部摆地上
	_spawn_dev_goblins()          # 【`D-220`】9 个敌型，**每种一个**

	# **木桩不算"要清掉的敌人"**：开发者房间不是一局，不该出现"清空 → 开门"那套流程
	enemies_alive = 0
	hud.update_hud(player.health, player.current_weapon(), room_index + 1, 0)

## 【task-42 / G1-D → `D-220` 改口径】**每个敌型摆 1 个**木桩（9 型，含 2 个 Boss）。
##
## 【`D-220` 用户原话 2026-10-20】「f12 开发者模式中，每种敌人应当生成一个而非复数个」
##   ⇒ 从"按变体摆 11 个（4 型 × 2 族 + 3 木乃伊）"改成"按**敌型**摆 9 个"：
##   一个型只出现一次，玩家一眼能数清"这一局有哪些敌人"。
##   ⚠ 皮肤（`_yellow` / `_deep`）不再各摆一个 —— 皮肤是同一型的换色，不是新敌人。
##   事实源仍是 `EnemyTypeData.all_types()`（**不写死**）⇒ 加型自动多摆一个。
## ⚠ **仍是木桩口径**（`dummy = true`、不接 `_on_enemy_died`）⇒ **不参与"清空开门"**。
## ⚠ **祭祀 / 法师的行为与专属场景未实现**（见 `goblin_data.gd` 文件头）：它们暂时复用
## `enemy_ranged` 当外壳 ⇒ **摆出来的是"素材 + 方向层"，不是那个敌型的真实行为**。
## ⛔ **不动武器那一排**（`_spawn_dev_pickups()` 用 `WeaponLibrary.all_ids()`，自动 13 把）。
##
## 【`Design/19 §3.4 #2/#3`】**不再**用 `ENEMY_SCENES[0/1]` 猜下标 ——
## 变体 → 敌型 → 行为外壳 → 注册表（`enemy_scene_for_variant()`）。加一个新敌型时
## 这里**一行都不用改**（下标是会漂的，注册表键不会）。
func _spawn_dev_goblins() -> void:
	var types := EnemyTypeData.all_types()
	if types.is_empty():
		return
	const COL_GAP := 150.0
	const ROW_H := 110.0
	const PER_ROW := 5
	var total := float(PER_ROW - 1) * COL_GAP
	var x0 := arena_size.x * 0.5 - total * 0.5
	var placed := 0
	for type_id in types:
		var col := placed % PER_ROW
		var row := placed / PER_ROW
		var pos := Vector2(x0 + float(col) * COL_GAP,
			arena_size.y * 0.14 + float(row) * ROW_H)
		if _spawn_dev_enemy_of_type(type_id, pos) != null:
			placed += 1

## 【task-42 / G1-D】这一排是为了"看得见变体"⇒ 要能分辨哪个是哪个：
## 返回 `变体 id → 场上节点`（测试/截图脚本用它核对"8 个都摆上了"）。
func dev_goblin_nodes() -> Dictionary:
	var out: Dictionary = {}
	for c in entities.get_children():
		if c is EnemyBase and String(c.name).begins_with("DevGoblin_"):
			out[StringName(String(c.name).substr(10))] = c
	return out

## 大房间的外围墙：**四面整墙、不留门洞** —— 开发者模式没有"下一间"。
func _build_dev_walls() -> void:
	var w := arena_size.x
	var h := arena_size.y
	_add_wall(Rect2(0.0, 0.0, w, WALL))
	_add_wall(Rect2(0.0, h - WALL, w, WALL))
	_add_wall(Rect2(0.0, WALL, WALL, h - WALL * 2.0))
	_add_wall(Rect2(w - WALL, WALL, WALL, h - WALL * 2.0))

## 地上摆全部武器，横向一排（数量随武器库变化，间距自动居中）。
func _spawn_dev_pickups() -> void:
	# 【`D-325`】开发者模式也摆升级链产物（奥术手套 / 宝石法杖），否则试不到升满后的形态
	var ids := WeaponLibrary.dev_ids()
	if ids.is_empty():
		return
	# 【`D-249`】**排间距按场地宽度收缩**：武器从 16 把变 20 把后，固定 104px 会让整排
	# 宽 19×104=1976 > 房间 1600 ⇒ 两头的武器落到界外/墙里，玩家根本走不到（`g06` A2 撞到过）。
	# 现在按"左右各留 80px"反算间距，但不超过 104（保持原来的疏密上限）。
	const GAP_MAX := 104.0
	const SIDE_MARGIN := 80.0
	var gap: float = GAP_MAX
	if ids.size() > 1:
		gap = minf(GAP_MAX, maxf(56.0, (arena_size.x - SIDE_MARGIN * 2.0) / float(ids.size() - 1)))
	var total := float(ids.size() - 1) * gap
	var x0 := arena_size.x * 0.5 - total * 0.5
	var y := arena_size.y * 0.62
	for i in ids.size():
		var pickup := WeaponPickup.new()
		pickup.name = "WeaponPickup_" + ids[i]
		pickup.setup(WeaponLibrary.create(ids[i]), _pickup_radius(PICKUP_RADIUS))
		pickup.position = Vector2(x0 + float(i) * gap, y)
		entities.add_child(pickup)

## 【task-13】大房间地上也摆**装备与手持物**样品：让另外两条拾取专线在真机上可达
## （否则装备 / 手持物在本轮只能靠测试脚本生成，而"先做可用的"要求玩家能自己走到）。
##
## 【位置的两个约束】
##   ① `y = 0.72 × 高`：在武器排（0.62）与玩家出生点（0.84）之间，离两者都 > 100px
##      ⇒ 既不会被开局自动拾取，也不会与武器排"哪个更近"打架；
##   ② 装备与手持物**分行、各留 96px 间距**：`try_pickup()` 取"最近的一个"，
##      混着放会让玩家想捡的武器被旁边的手持物抢走。
func _spawn_dev_item_samples() -> void:
	if player == null or player.loadout == null:
		return
	# 【`D-220`】0.62（武器排）与 0.70（装备网格首排）之间只剩这一条缝 ⇒ 挪到 0.52
	var y := arena_size.y * 0.52
	var x0 := arena_size.x * 0.5
	var gap := 96.0

	# 手持物 **4 件**：第 4 件就是"满 3 拒收、地面保留"的现场演示（`D-47`）
	for i in 4:
		var held_item := EquipmentData.make_held("血药")
		var hp := ItemPickup.new()
		hp.name = "HeldPickup_%d" % i
		hp.setup(held_item, _pickup_radius(ItemPickup.DEFAULT_RADIUS))
		entities.add_child(hp)
		hp.global_position = Vector2(x0 + gap * (float(i) - 2.0), y)

	# 【`D-220`】原来这里只摆 2 件装备（头盔 0 / 胸甲 2）当样品 —— 用户要求
	# 「每种装备都应该出现在地上」⇒ 改成整套网格 `_spawn_dev_armor_grid()`（65 件）。
	# ⛔ 别再在这里加零散样品：两处都摆会让"地上有几件装备"变成不唯一的数。

	# 【J1 / task-24】金币 / 材料样品：这两类是**靠近自动拾取**的新掉落物（`D-56` / `05-005`），
	# 摆在样品排的最右侧，让它们在真机（F12）里可见、可测。
	_make_loot_pickup(ItemPickup.LootKind.GOLD, 5, Vector2(x0 + gap * 2.5, y))
	_make_loot_pickup(ItemPickup.LootKind.MATERIAL, 1, Vector2(x0 + gap * 3.5, y))

## 【`D-220`】**全部套装件摆地上**：`ArmorSet.builtin()` × `SlotIds.ARMOR` = 5 套 × 13 部位 = 65 件。
##
## 【用户原话 2026-10-20】「每种装备都应该出现在地上，武器也是，现在只有两个随机装备」
##   ⇒ 原来只摆 2 件样品（头盔 0 / 胸甲 2），现在**每套每部位**各一件，品质统一 0（普通）。
## 【为什么一个"品质"就够】品质是数值差，不是新东西：想看高品质，锻造/掉落都能出；
##   这里要的是"把 65 个部位 × 套装组合一次看全"，全摆 6 档品质会变成 390 件，地上没法走。
## 【位置】武器排在 0.62、玩家出生 0.94 ⇒ 这里 0.70 起排 5 排（行距 36px，末排 ≈0.83），
##   与两者都留足间距：`try_pickup()` 取最近的一个，挤到一起会互相抢。
func _spawn_dev_armor_grid() -> void:
	var sets := ArmorSet.builtin()
	if sets.is_empty():
		return
	const GAP := 104.0
	const ROW_STEP := 36.0
	var cols := SlotIds.ARMOR.size()
	var x0 := arena_size.x * 0.5 - float(cols - 1) * GAP * 0.5
	var y0 := arena_size.y * 0.70
	for si in sets.size():
		for k in cols:
			var item := EquipmentData.make_armor(SlotIds.ARMOR[k], 0, null, sets[si].id)
			var ap := ItemPickup.new()
			ap.name = "DevArmor_%d_%s" % [si, SlotIds.ARMOR[k]]
			ap.setup(item, _pickup_radius(ItemPickup.DEFAULT_RADIUS))
			entities.add_child(ap)
			ap.global_position = Vector2(x0 + float(k) * GAP, y0 + float(si) * ROW_STEP)

## 【`D-220`】原来这里按"行为外壳"每种摆 **3 个**木桩（`PER_TYPE := 3`）。
## 用户要求「每种敌人应当生成一个而非复数个」⇒ 整段删除，改由 `_spawn_dev_goblins()`
## 按**敌型**（9 型，含 Boss）各摆 1 个。⛔ 别把"每型 3 个"加回来。

# ================================================================ 敌型 → 场景（`Design/19 §3.4 #1/#2/#3`）
## 行为外壳名 → 场景资源。`null` = 该外壳在注册表里**还没有**场景（调用方必须显式跳过，
## 不要回退到"随便挑一个" —— 那会让缺资源变成静默的错敌人）。
func enemy_scene_for_key(scene_key: String) -> PackedScene:
	return ENEMY_SCENE_REGISTRY.get(scene_key, null) as PackedScene

## 敌型 id → 场景资源。**两级优先**（`task-47` 加入第二级）：
##   ① **按敌型 id 精确命中**（`"shaman"` / `"mage"` 各有专属脚本场景）；
##   ② 否则退回**行为外壳名**（`"melee"` / `"ranged"`，由 `scene_key_of_type()` 取）。
##
## 【为什么需要 ①】祭祀/法师与射手**共用 `scene_key = "ranged"`**（`goblin_data.gd::TYPES`），
## 但它们的**行为脚本不同** ⇒ 只按 `scene_key` 查会生成 `EnemyRanged` 节点、
## **它们自己的 AI 一行都不跑**（第一版就栽在这）。所以"按型精确命中"必须优先。
## 【为什么保留 ②】战士/射手/木桩仍共用外壳场景；第二关复用行为脚本时也只换素材/数值
##（`Design/19 §3.3`）。两条合起来 = "一个敌型一条真值，加型只加一行"。
## ⚠ **精确命中失败才退外壳**；两级都失败 ⇒ `null`（调用方显式跳过，不回退到"随便挑一个"）。
func enemy_scene_for_type(type_id: StringName) -> PackedScene:
	if ENEMY_SCENE_REGISTRY.has(String(type_id)):
		return ENEMY_SCENE_REGISTRY[String(type_id)] as PackedScene
	return enemy_scene_for_key(EnemyTypeData.scene_key_of_type(type_id))

## 变体 id（`<type>_<skin>`）→ 场景资源。
func enemy_scene_for_variant(variant: StringName) -> PackedScene:
	return enemy_scene_for_type(EnemyTypeData.type_of(variant))

## 【`Design/19 §3.4 #2`】注册表里出现过的**全部外壳**（顺序 = 注册表声明序，稳定）。
## ⚠ 语义变了（有意）：从前 `ENEMY_SCENES` 是"两个硬编码场景"，
## 现在是"当前注册表的**取值快照**" ⇒ 由 `enemy_scene_for_key()` 解析
##（`Dictionary.values()` 返回 `Array`，这里是**读**、不是写注册表）。
func enemy_scene_keys() -> Array[String]:
	var out: Array[String] = []
	for k in ENEMY_SCENE_REGISTRY.keys():
		out.append(String(k))
	return out

## 注册表里去重后的场景（同一外壳只有一个；开发者模式"每种一排"用它）。
func _unique_enemy_scenes() -> Array[PackedScene]:
	var out: Array[PackedScene] = []
	for k in enemy_scene_keys():
		var scene := enemy_scene_for_key(k)
		if scene != null and not out.has(scene):
			out.append(scene)
	return out

## 造一只「按敌型」的木桩怪（`D-220`：从"按外壳"改成"按敌型"，每种只摆一个）。
##
## 【两个刻意的选择】
##   ① `dummy = true` 必须在 `add_child()` **之前**设 —— `_ready()` 里就可能进 AI 分支；
##   ② **不接 `_on_enemy_died`**：开发者房间的击杀不该计入 `run_kills`、也不该触发开门流程。
##      （清掉那个信号的代价是：木桩死了不会有任何房间级后果 —— 这正是想要的。）
##
## 【A4 追加】接**另一个**回调 `_on_dev_enemy_died`：只做"1 秒后原地复活"，
## 依旧不碰 `run_kills` / `enemies_alive` / 开门 —— 上面两条刻意选择全部保留。
## 【`D-220`】复活要"同一**敌型** + 原出生点"，所以绑的是 `type_id` 而不是场景对象 ——
## 场景对象里没有 variant / dir_frame_w 这些口径，直接拿它复活会丢皮肤、丢 Boss 帧宽。
func _spawn_dev_enemy_of_type(type_id: StringName, pos: Vector2) -> EnemyBase:
	var scene := enemy_scene_for_type(type_id)
	if scene == null:
		return null                    # 没有外壳的型显式跳过（⛔ 不随便挑一个）
	var skins := EnemyTypeData.skins_for(type_id)
	var skin: StringName = skins[0] if not skins.is_empty() else &"yellow"
	var e := scene.instantiate() as EnemyBase
	if e == null:
		return null
	e.dummy = true
	e.variant_id = EnemyTypeData.variant_id(type_id, skin)
	# 【`D-220`】Boss 素材是 96×96 单帧（`_spawn_boss()` 里也是这一句）⇒ 这里同样要改，
	# 否则方向层按 48 算 hframes，会把一张图切成 12 帧抖。
	if EnemyTypeData.is_boss(type_id):
		e.dir_frame_w = 96
	e.apply_type_hurt_radius()        # 【D-107】判定半径跟型走（每实例 duplicate 一份 shape）
	# 显式命名：不命名会得到 `@CharacterBody2D@32` 这种自动编号，远程调试时认不出是哪型。
	e.name = "DevGoblin_%s" % type_id
	e.position = pos
	e.died.connect(_on_dev_enemy_died.bind(type_id, pos))
	entities.add_child(e)
	# 【A4 顺带修掉的既有 bug】`Health.current_health` 初始值是 **0**，全工程只有这里
	# 没调 `reset()`（对比 `_spawn_enemy()` 的两行）⇒ 木桩怪一出生就是 0/6 血，
	# **随便擦一下就被打死**，而且血条显示 0。是 A4 的"复活体该是满血"断言把它揪出来的。
	e.health.reset()
	return e

## 【A4】木桩死亡 → `DEV_RESPAWN_DELAY` 秒后在**原出生点**复活同一**敌型**（仅开发者模式）。
##
## 【为什么到点还要再判一次 `dev_mode`】延迟窗口里玩家可能按 F12 退出（房间被清空重建）
## 或者按 R 重开一局 —— 不判的话会往**正常房间**里塞进一只木桩。
## 【为什么不直接 `queue_free` 掉旧的】旧怪在 `_play_death()` 的 tween 结束后自己销毁
##（约 0.26s < `DEV_RESPAWN_DELAY`），所以复活时旧尸体一定已经没了。
func _on_dev_enemy_died(type_id: StringName, pos: Vector2) -> void:
	if not dev_mode:
		return
	var timer := get_tree().create_timer(DEV_RESPAWN_DELAY)
	timer.timeout.connect(func() -> void:
		if not dev_mode or not is_inside_tree():
			return
		_spawn_dev_enemy_of_type(type_id, pos))

# ================================================================ C26 地面拾取（F）
## 按 F 时挑**最近的一个在范围内**的地面物捡起来。返回是否真的捡到。
##
## 【判定范围】用每个拾取物自己画出来的 `pickup_radius`，不是全局常量 ——
## "画在地上的圈"和"判定用的半径"必须是同一个数（`INTERFACE.md §1` 的判定/视觉同源）。
## ⚠ 武器（26）与装备/手持物（40）半径不同，所以**各用各的**（`Design/02-019 §④.1`）。
##
## 【task-13：三条专线在这一层分流】`§⑩ H` 的三类物品各有去向：
##   武器 → `pick_up()`（直装 `WeaponHolder`，永远不进背包）；
##   装备（`ARMOR`）→ `Inventory`（只收 ARMOR，满则地面保留）；
##   手持物（`HELD`）→ **不走本函数**（靠近自动，见 `_tick_held_auto_pickup()`）——
##     但玩家对着它按 F 也算"试图拾取"，同样要给出"满 3 就拒绝"的反馈。
func try_pickup() -> bool:
	if player == null or not is_instance_valid(player):
		return false

	var best_weapon: WeaponPickup = null
	var best_weapon_dist := 0.0
	var best_item: ItemPickup = null
	var best_item_dist := 0.0

	for node in get_tree().get_nodes_in_group(WeaponPickup.GROUP):
		var pickup := node as WeaponPickup
		if pickup == null or not is_instance_valid(pickup) or pickup.weapon == null:
			continue
		var d := pickup.global_position.distance_to(player.global_position)
		if d > pickup.pickup_radius:
			continue
		if best_weapon == null or d < best_weapon_dist:
			best_weapon = pickup
			best_weapon_dist = d

	for node in get_tree().get_nodes_in_group(ItemPickup.GROUP):
		var ip := node as ItemPickup
		if ip == null or not is_instance_valid(ip) or ip.item == null:
			continue
		var d := ip.global_position.distance_to(player.global_position)
		if d > ip.pickup_radius:
			continue
		if best_item == null or d < best_item_dist:
			best_item = ip
			best_item_dist = d

	# 【task-78 / `Design/27 §1.3`·§5】**第三族：交互物**（休息层的商人 / 铁匠 / 奖励箱）。
	# ⚠ 与两族拾取物**同一套判据**（各自 `pickup_radius` + 取最近）⇒ "看得见的范围"就是"按得下去的范围"。
	var best_inter: Interactable = null
	var best_inter_dist := 0.0

	for node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var it := node as Interactable
		if it == null or not is_instance_valid(it):
			continue
		var d := it.global_position.distance_to(player.global_position)
		if d > it.pickup_radius:
			continue
		if best_inter == null or d < best_inter_dist:
			best_inter = it
			best_inter_dist = d

	# 三族都命中时取**更近的那个**（否则会出现"脚边的装备捡不到、远处的枪被捡走"）
	if best_weapon == null and best_item == null and best_inter == null:
		return false
	if best_inter != null:
		var nearest_other := -1.0
		if best_weapon != null:
			nearest_other = best_weapon_dist
		if best_item != null and (nearest_other < 0.0 or best_item_dist < nearest_other):
			nearest_other = best_item_dist
		if nearest_other < 0.0 or best_inter_dist < nearest_other:
			return _use_interactable(best_inter)
	if best_item != null and (best_weapon == null or best_item_dist < best_weapon_dist):
		return pick_up_item(best_item)
	if best_weapon != null:
		return pick_up(best_weapon)
	return false

## 【task-78 / `Design/27 §2.1`】按 `kind` 分派三个交互物（商人 / 铁匠 / 奖励箱）。
## ⚠ **F 键仍是唯一消费点**（`interact`）：这里不新增任何输入动作（`InputMap` 仍 12 个）。
func _use_interactable(it: Interactable) -> bool:
	match it.kind:
		Interactable.Kind.MERCHANT:
			open_shop()
		Interactable.Kind.BLACKSMITH:
			open_forge()
		Interactable.Kind.CHEST:
			open_chest(it)
		Interactable.Kind.SLOT_MACHINE:
			# 【`D-273`】改为打开老虎机界面（界面里拉杆才调 `play_slot_machine()`）
			open_slot_machine()
		Interactable.Kind.ALTAR:
			open_altar()
		Interactable.Kind.PORTAL:
			# 【`D-250`】Boss 房的"继续"按钮：玩家自己决定什么时候走（战利品先捡完）。
			_boss_advance_pending = false
			_advance_or_finish()
		_:
			return false
	return true

## 拾取规则（**已由设计侧追认** —— `Design/02-019 §④` 的"专线 0'"：
## 武器按 `interact` 直装武器槽、**永远不进背包**；`BOARD.md` C8/P4 的悬空项由 `D-39` 结案）：
##   ① 角色特质不允许的武器**不捡**（原地留着，提示一句）—— 武士捡枪没有意义；
##   ② 优先塞**空槽**；两个槽都满时替换**当前槽**（手上那把）;
##   ③ 拾取后立刻拿在手上（`select`），因为"捡起来"的语义就是"现在能用它"。
##   ④ **【A2】** 被替换下来的那把**掉回地面**（复用 `WeaponPickup`）；
##      例外：开发者模式的"直装"拾取不产生掉落（`INTERFACE.md` §9 的明文例外）。
func pick_up(pickup: WeaponPickup) -> bool:
	var w := pickup.weapon
	if w == null:
		return false
	if player.character != null and not player.character.can_use(w):
		hud.show_message("%s 用不了「%s」" % [player.character.display_name, w.display_name], 1.6)
		return false

	var slot := player.weapons.first_empty_slot()
	if slot < 0:
		slot = player.weapons.current_slot

	# 【A2】先取旧武器引用、**再** equip（equip 之后这个槽里已经是新的了）。
	# 【K1 ④ / 用户 2026-10-09 裁决】**开发者模式也掉落**（原来这里是 `and not dev_mode`）：
	# 用户报「开发者模式捡新武器、旧武器不掉落」⇒ 删掉 dev 例外，被换下的那把**一律掉回地面**。
	# ⚠ 原注释的理由（"大房间地上本来就有全部武器，捡一把掉一把会让地面越捡越多"）**已被用户否掉**；
	# 现在地面变多是有意的（能看到"我刚才换下来的那把"）。`INTERFACE.md §9` 的
	# "dev 直装不产生掉落"那句例外**随之作废**（已回报组长，共享层由组长改）。
	# ⚠ 不要顺手改 dev 模式其它"刻意不走一局流程"的行为（木桩不计 `run_kills` 等），那是另一回事。
	var replaced := player.weapons.weapons[slot]
	if replaced != null:
		_drop_weapon(replaced)

	player.weapons.equip(slot, w)
	player.weapons.select(slot)
	hud.update_hud(player.health, player.current_weapon(), room_index + 1, enemies_alive)
	hud.show_message("拾取「%s」→ 武器槽 %d" % [WeaponLibrary.display_full(w), slot + 1], 1.6)
	# 【`D-266`】获取次数：地上捡到就算一次（开局初始武器不算，那是发的不是捡的）。
	App.save_data().bump_weapon_stat(String(w.id), "acquired")
	App.persist_save()
	_finish_pickup(pickup)
	return true

## 【task-23 / `Design/18 §2` #6】**拾取成功**的统一收尾：响一次 `pickup` + 销毁地面物。
## 【为什么抽成一个函数】拾取成功的出口有 **5 个**（武器 / 装备 / 手持物 / 金币 / 材料）；
## 在每个出口各写一行 `Sfx.play()` 迟早会漏一个（而且"漏了不会红"）⇒ 收成一个出口。
## ⚠ 用 `set` 去重：同一个地面物**同一帧**不会被两条专线各收一次（自动拾取是每帧轮询距离）。
func _finish_pickup(p: Node2D) -> void:
	if p == null or not is_instance_valid(p):
		return
	Sfx.play(&"pickup")
	p.queue_free()

## 【A2】把一把武器放回地面，变成可再拾取的 `WeaponPickup`。
##
## 【为什么复用 `WeaponPickup`】掉在地上的东西和开发者模式里摆的武器必须是**同一种对象** ——
## 否则"地上有一把枪"会有两套判定/两套绘制。它自带分组 `weapon_pickups`，
## 所以 `try_pickup()` 不用改一行就能捡回来。
func _drop_weapon(w: WeaponData) -> void:
	if w == null or entities == null:
		return
	var dropped := WeaponPickup.new()
	dropped.name = "DroppedWeapon_" + w.id
	dropped.setup(w, _pickup_radius(PICKUP_RADIUS))
	entities.add_child(dropped)     # `_ready()` 在这里跑（入分组 + 首绘）
	# 先入树再设 global_position：`entities` 有自己的变换时，局部坐标会算错
	dropped.global_position = _drop_position()
	# 【task-35 / rev4】抛物线（纯表现：地面坐标已定，飞行期间不再变）
	dropped.toss()

## 【task-35 / T1：丢弃专线】**落点的唯一口径**（`DROP_OFFSET` 的理由见常量处：刚好大于拾取半径，
## 所以连按 F 不会原地来回换）。武器掉落与**背包/装备丢弃**共用这一个函数 —— 别造第二套。
## 【`D-308`】背包放不下的那几件装备也掉在地上（和武器同一个落点逻辑）。
func _spawn_chest_armor(item: EquipmentData) -> void:
	if item == null:
		return
	var at := player.global_position + Vector2(0.0, DROP_OFFSET)
	if _chest_node != null and is_instance_valid(_chest_node):
		at = _chest_node.global_position + Vector2(0.0, 22.0)
	var pick := ItemPickup.new()
	pick.setup(item, _pickup_radius(PICKUP_RADIUS))
	entities.add_child(pick)
	pick.global_position = at
	pick.toss()

## 【`D-308`】宝箱武器落地：**掉在箱子原地**（没箱子就用玩家脚下），
## 带 `toss()` 的小跳，让玩家看得见"这是刚掉出来的那件"。
func _spawn_chest_weapon(w: WeaponData) -> void:
	if w == null:
		return
	var at := player.global_position + Vector2(0.0, DROP_OFFSET)
	if _chest_node != null and is_instance_valid(_chest_node):
		at = _chest_node.global_position + Vector2(0.0, 10.0)
	var pick := WeaponPickup.new()
	pick.name = "ChestWeapon_" + w.id
	pick.setup(w, _pickup_radius(PICKUP_RADIUS))
	entities.add_child(pick)
	pick.global_position = at
	pick.toss()

func _drop_position() -> Vector2:
	return player.global_position + Vector2(0.0, DROP_OFFSET)

## 【task-35 / T1】背包里丢弃一件（`Inventory.drop()` 先发 `item_dropped`、再清格）
## ⇒ 关卡层负责把它变成地面物。**不复制数据**：传进来的就是那一件本体。
func _on_inventory_item_dropped(_index: int, item: EquipmentData) -> void:
	_spawn_dropped_equipment(item)

## 【task-35 / T1】把一件装备放到地上（背包丢弃 / 装备片区丢弃**共用**）。
##
## ⚠ **不使用 `inventory.add()` + `inventory.drop()` 的绕路**：背包满了 `add()` 会失败，
## 那件东西就凭空消失了。装备片区的 `loadout.unequip()` 本来就**只返回、不回背包**
##（`loadout.gd::unequip()`），所以两条路都直接进这里。
func _spawn_dropped_equipment(item: EquipmentData) -> void:
	if item == null or entities == null or player == null:
		return
	var dropped := ItemPickup.new()
	dropped.name = "DroppedItem_" + item.id
	dropped.setup(item, _pickup_radius(PICKUP_RADIUS))
	entities.add_child(dropped)
	dropped.global_position = _drop_position()
	dropped.toss()
	hud.show_message("丢弃「%s」" % item.display_name, 1.2)

# ---------------------------------------------------------------- task-13 装备 / 手持物专线
## `ItemPickup` 的统一下口（按 `category` 分流，`§⑩ H` 的 0'' 与 1~7 两条专线）。
func pick_up_item(p: ItemPickup) -> bool:
	if p == null or not is_instance_valid(p) or p.item == null:
		return false
	if p.item.is_held():
		return _pick_up_held(p)
	if p.item.is_armor():
		return _pick_up_armor(p)
	return false
# ---------------------------------------------------------------- 附近掉落（装备栏右侧一栏）
## 【用户口径】「在装备栏右侧加入附近的掉落物栏，可以直接从中捡起物品」。
## 这里只负责 **"附近有什么" + "把它捡起来"**；怎么排、怎么画、按了回车做什么，全在
## `scripts/ui/inventory_screen.gd`（界面层拿不到 `entities`，所以数据必须由这里出）。
## 半径取 240：比自动拾取半径（`ItemPickup.DEFAULT_RADIUS = 40`）大得多 —— 那一栏是
## "看得见的附近"，不是"已经踩到了"；行数 5 正好和装备栏右栏的 5 行等高。
const NEARBY_DROP_RADIUS: float = 240.0
const NEARBY_DROP_MAX: int = 5

## 附近可捡的东西：装备/消耗品（`ItemPickup`）与武器（`WeaponPickup`）**混在一张表里**，
## 按离玩家由近到远排。⛔ 不要在这里过滤"能不能捡"（背包满了也要显示 —— 玩家需要看见
## 地上有什么，捡不捡得动由 `nearby_drop_pick()` 当场回答）。
func nearby_drops() -> Array[Node]:
	var out: Array[Node] = []
	if player == null or not is_instance_valid(player):
		return out
	var origin := player.global_position
	for node in get_tree().get_nodes_in_group(ItemPickup.GROUP):
		var ip := node as ItemPickup
		if ip == null or not is_instance_valid(ip) or ip.item == null:
			continue
		if ip.global_position.distance_to(origin) <= NEARBY_DROP_RADIUS:
			out.append(ip)
	for node in get_tree().get_nodes_in_group(WeaponPickup.GROUP):
		var wp := node as WeaponPickup
		if wp == null or not is_instance_valid(wp) or wp.weapon == null:
			continue
		if wp.global_position.distance_to(origin) <= NEARBY_DROP_RADIUS:
			out.append(wp)
	out.sort_custom(func(a: Node, b: Node) -> bool:
		return a.global_position.distance_squared_to(origin) \
			< b.global_position.distance_squared_to(origin))
	if out.size() > NEARBY_DROP_MAX:
		out.resize(NEARBY_DROP_MAX)
	return out

## 从列表直接捡起。**不再判距离**：列表已经按 `NEARBY_DROP_RADIUS` 筛过，而"从列表点一下"
## 就是用户要的"直接捡"（与走到跟前按 F 的区别只是入口，不是规则）。
func nearby_drop_pick(node: Node) -> bool:
	var wp := node as WeaponPickup
	if wp != null:
		return pick_up(wp)
	var ip := node as ItemPickup
	if ip != null:
		return pick_up_item(ip)
	return false

## 专线 1~7：装备 → **背包**（`Inventory` 只收 `ARMOR`，双层拒收见 `inventory.gd`）。
## 背包满 ⇒ **地面物品保留**（不销毁、不折算金币），只提示（`§④.4`）。
func _pick_up_armor(p: ItemPickup) -> bool:
	if player == null or player.inventory == null:
		return false
	if not player.inventory.add(p.item):
		hud.show_message("背包已满（%d/%d）" % [player.inventory.used_count(), player.inventory.capacity], 1.8)
		return false
	_auto_merge_armor()     # 【`D-276`】拾取后试合成（合成提示会盖掉下面这句，属预期）
	hud.show_message("拾取装备「%s」→ 背包" % p.item.display_name, 1.6)
	_finish_pickup(p)
	return true

## 专线 0''：手持物 → `Loadout.held_items`（容量 3，`D-47`）。
## 满 3 ⇒ **拒绝/忽略**（地面保留 + 提示），**绝不溢出到背包**（本函数连 `Inventory` 都不碰）。
func _pick_up_held(p: ItemPickup) -> bool:
	if player == null or player.loadout == null:
		return false
	if not player.loadout.add_held(p.item):
		_notice_held_full()
		return false
	hud.show_message("拾取消耗品「%s」（%d/%d）" % [
		p.item.display_name, player.loadout.used_count(), player.loadout.HELD_CAPACITY], 1.6)
	_finish_pickup(p)
	return true

## 手持物满时的提示。**必须节流**：自动拾取是"每帧轮询距离"，不节流会在满槽时
## 每帧刷一条 HUD 消息（看起来像卡死）。
var _held_full_notice_ms: int = -100000

func _notice_held_full() -> void:
	var now := Time.get_ticks_msec()
	if now - _held_full_notice_ms < 1500:
		return
	_held_full_notice_ms = now
	var cap: int = 3
	if player != null and player.loadout != null:
		cap = player.loadout.HELD_CAPACITY
	hud.show_message("消耗品已满（%d/%d），地面保留" % [cap, cap], 1.8)

## **靠近自动拾取**（`Design/05-001` 总览表第 12 行：金币 / 材料 / 消耗品靠近自动）。
## 每帧找最近的一个"自动拾取类"地面物并收取。
##
## 【J1 / task-24 第二片】从"只处理 HELD"扩到三类：
##   `HELD`（血药等）→ `Loadout.held_items`（容量 3，满则**地面保留** + 节流提示）；
##   `GOLD` → `run_gold`；`MATERIAL` → `run_materials`。
## ⚠ **装备（`ARMOR`）与武器仍然必须按键**（`needs_interact() == true`）——
## 否则玩家没机会决定"要不要捡进背包"，违反 `D-61` 的第 12 行。
## 【`D-270`】把本局的资源 / 等级快照推给 HUD。
## ⚠ 真相只有一份：金币材料在 `run_gold` / `run_materials`，局内等级在 `run_upgrades`，
##   局外等级在存档 ⇒ HUD 只做显示，⛔ 不要让它自己读存档或持有 `RunUpgrades`。
## 【`D-286`】鼠标悬停地面武器 ⇒ 屏幕右下弹说明（数据来自 `WeaponLibrary.stat_lines()`，⛔ 不另拼一份）。
## 菜单/暂停时清掉（那些层自己会画提示，混在一起会挡 UI）。
func _update_ground_tip() -> void:
	if hud == null:
		return
	if get_tree().paused or player == null:
		hud.clear_ground_tip()
		return
	var world_tag := get_global_mouse_position()
	var lines := ground_tip_lines_at(world_tag)
	if lines.is_empty():
		hud.clear_ground_tip()
	else:
		hud.set_ground_tip(lines, get_viewport().get_mouse_position())

## 某个世界坐标附近（`GROUND_TIP_RADIUS` 内）的**地面武器**说明行；没有则空数组。
## 单独抽出来是为了能确定性测试（不依赖真实鼠标位置）。
func ground_tip_lines_at(world_pos: Vector2) -> Array[String]:
	var out: Array[String] = []
	if entities == null:
		return out
	# 【`D-295`】地面提示现在同时看武器、装备、金币、材料（Q77 用户 2026-10-24 拍板）
	var best: Node2D = null
	var best_w: WeaponData = null
	var best_item: ItemPickup = null
	var best_d := GROUND_TIP_RADIUS
	for node in entities.get_children():
		if node is WeaponPickup:
			var wp := node as WeaponPickup
			if wp.weapon == null or not is_instance_valid(wp):
				continue
			var dw := wp.global_position.distance_to(world_pos)
			if dw <= best_d:
				best_d = dw
				best = wp
				best_w = wp.weapon
				best_item = null
		elif node is ItemPickup:
			var ip := node as ItemPickup
			if not is_instance_valid(ip):
				continue
			var di := ip.global_position.distance_to(world_pos)
			if di <= best_d:
				best_d = di
				best = ip
				best_w = null
				best_item = ip
	if best == null:
		return out
	if best_w != null:
		out = WeaponLibrary.stat_lines(best_w)
	elif best_item != null:
		out = _ground_item_lines(best_item)
	# 说明框不吃满屏幕：最多 8 行（`stat_lines()` 有十几行，地面提示只给关键几行）
	if out.size() > 8:
		out = out.slice(0, 8)
	return out

## 【`D-295`】地面装备 / 金币 / 材料的一行说明：
## 装备复用 `EquipmentData.tooltip_lines(set_count, set_tier)`（件数/生效档来自 `Loadout`，
## 与背包悬停同源，⛔ 不在这里自己拼属性串）；金币/材料只给名称与数量。
func _ground_item_lines(ip: ItemPickup) -> Array[String]:
	var out: Array[String] = []
	if ip == null:
		return out
	# 【`D-311`】名称只从 `ItemPickup.display_name()` 取（材料名按大关变，⛔ 别在这里再写死一份）
	if ip.loot_kind == ItemPickup.LootKind.GOLD or ip.loot_kind == ItemPickup.LootKind.MATERIAL:
		out.append(ip.display_name())
		return out
	var it := ip.item
	if it == null:
		return out
	var counts: Dictionary = {}
	var tiers: Dictionary = {}
	if player != null and player.loadout != null:
		counts = player.loadout.set_counts()
		tiers = player.loadout.active_tiers()
	out = it.tooltip_lines(int(counts.get(it.set_id, 0)), int(tiers.get(it.set_id, 0)))
	if out.size() > 8:
		out = out.slice(0, 8)
	return out

func _sync_run_stats() -> void:
	if hud == null:
		return
	var lvl := 1
	var exp_now := 0
	var exp_need := 1
	if run_upgrades != null:
		lvl = maxi(1, run_upgrades.level)
		exp_now = maxi(0, run_upgrades.exp)
		exp_need = maxi(1, run_upgrades.exp_need())
	var meta := 1
	if player != null and player.character != null:
		meta = maxi(1, App.save_data().character_level(String(player.character.id)))
	hud.update_run_stats(run_gold, run_materials, lvl, exp_now, exp_need, meta)

## 【`D-270`】给背包界面用的只读快照（`stats_provider` 回调）。
## ⚠ 背包打开时可能还在自动拾取 ⇒ 界面每帧重新问一次，⛔ 别在开界面时取一次就存着。
func run_stats_snapshot() -> Dictionary:
	var lvl := 1
	var exp_now := 0
	var exp_need := 1
	if run_upgrades != null:
		lvl = maxi(1, run_upgrades.level)
		exp_now = maxi(0, run_upgrades.exp)
		exp_need = maxi(1, run_upgrades.exp_need())
	var meta := 1
	if player != null and player.character != null:
		meta = maxi(1, App.save_data().character_level(String(player.character.id)))
	return {
		"gold": run_gold,
		"materials": run_materials,
		"level": lvl,
		"exp": exp_now,
		"exp_need": exp_need,
		"meta_level": meta,
	}

## 【`D-318`】金币/材料落地即飞向玩家（用户 2026-10-25：不再需要走过去捡）。
## 手持物仍是「靠近自动」，所以下面单独走原来的最近优先逻辑。
const LOOT_FLY_SPEED: float = 520.0
const LOOT_FLY_GRAB: float = 10.0

func _tick_auto_pickups(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	# ① 金币 / 材料：无视半径，直接朝玩家飞，够近就入账
	for node in get_tree().get_nodes_in_group(ItemPickup.GROUP):
		var lp := node as ItemPickup
		if lp == null or not is_instance_valid(lp):
			continue
		if lp.loot_kind != ItemPickup.LootKind.GOLD and lp.loot_kind != ItemPickup.LootKind.MATERIAL:
			continue
		var to := player.global_position - lp.global_position
		if to.length() <= LOOT_FLY_GRAB:
			if lp.loot_kind == ItemPickup.LootKind.GOLD:
				_pick_up_gold(lp)
			else:
				_pick_up_material(lp)
			continue
		lp.global_position += to.normalized() * LOOT_FLY_SPEED * delta
	# ② 手持物：仍然是「靠近自动拾取」
	var best: ItemPickup = null
	var best_dist := 0.0
	for node in get_tree().get_nodes_in_group(ItemPickup.GROUP):
		var p := node as ItemPickup
		if p == null or not is_instance_valid(p) or p.needs_interact():
			continue
		if p.loot_kind == ItemPickup.LootKind.GOLD or p.loot_kind == ItemPickup.LootKind.MATERIAL:
			continue
		var d := p.global_position.distance_to(player.global_position)
		if d > p.pickup_radius:
			continue
		if best == null or d < best_dist:
			best = p
			best_dist = d
	if best == null:
		return
	match best.loot_kind:
		ItemPickup.LootKind.GOLD:
			_pick_up_gold(best)
		ItemPickup.LootKind.MATERIAL:
			_pick_up_material(best)
		_:
			_pick_up_held(best)

## 金币入账（`D-56`）。⏳ 消费点（铁匠 / 商人）未做 ⇒ 只增不减。
func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	run_gold += amount

## 材料入账（`05-005`）
func add_material(amount: int) -> void:
	if amount <= 0:
		return
	run_materials += amount

func _pick_up_gold(p: ItemPickup) -> bool:
	add_gold(p.amount)
	# 【`D-270`】不再在屏幕中间弹提示 ⇒ 右上角金币计数旁跳一个「+N」
	hud.show_gain_gold(p.amount)
	_finish_pickup(p)
	return true

func _pick_up_material(p: ItemPickup) -> bool:
	add_material(p.amount)
	# 【`D-270`】同上：材料计数旁跳「+N」
	hud.show_gain_material(p.amount)
	_finish_pickup(p)
	return true

# ================================================================ 一局
## 大厅带过来的角色。抽成方法是为了能被自动化测试直接调用 ——
## 否则测试只能再实例化一个关卡场景，会往场景树里塞第二个玩家、干扰其它测试。
func character_from_lobby() -> CharacterData:
	return CharacterData.create(App.selected_character_id)

## 【`D-206` / `Design/02` 02-015】把**局外角色等级**加成施到本局开局状态。
##
## 【为什么放在这里】这些加成与局内三选一（`RunUpgrades`）**共用同一批接缝**
##（`player.add_run_*` / `weapons.fire_rate_mult` / `player.run_melee_damage_mult`），
## 但生命周期不同：局外等级是"这局一开始就有"，局内升级是"这局打出来的"。
## `reset_run_bonuses()` 在每局开局先清空两者 ⇒ 这里每局**只施一次**，不会跨局叠加。
##
## ⚠ 必须在 `player.health.reset()` **之后**：`raise_max()` 要基于已重置的上限。
## ⚠ 数值一个都不许写在这里 —— 表在 `MetaProgress`（`Design/02` 要求数据驱动）。
## 【`D-221`】**本关实际房间图** = 关卡数据副本 + 恶魔房掷骰。
## ⚠ 必须 `clone()`：`Levels.for_stage()` 返回的是**缓存的原型**，直接改会把"这一局没恶魔房"
##   带到下一局、也会把 g11 的深比较弄红。
func _layout_for_stage(stage: int) -> LevelDef:
	## 【`D-283`】测试缝：多个老测试组钉着"线性 11 房"那套语义（51 槽编成、房号索引、EVENT 紧跟精英）。
	## 房图关卡上线后线性布局仍是受支持的代码路径（第 2 关迁移前也走它），所以让那些组显式指定
	## `Level1.legacy_def()`，继续咬住线性路径；房图新语义由 `g28_live_graph` 单独咬。
	## ⛔ 只在测试里写这个字段，正式流程必须为 null（否则玩家看到的关卡取决于上一组的残留）。
	if debug_level_override != null and stage <= 1:
		return debug_level_override.clone()
	var lv: LevelDef = Levels.for_stage(stage).clone()
	var chance := DEMON_ROOM_CHANCE if demon_chance_override < 0.0 else demon_chance_override
	if rng.randf() < chance:
		return lv
	_skip_event_room(lv)
	return lv

## 把"指向事件房（恶魔祭坛）"的那条边改成**跳过它**，直接连到事件房的后继。
## 事件房本身仍留在数组里（房号不动 ⇒ boss 号 / 编成 / 房图列都不变），只是没人能走到。
func _skip_event_room(lv: LevelDef) -> void:
	var ev := -1
	for i in lv.room_types.size():
		if lv.room_types[i] == RoomType.Kind.EVENT:
			ev = i
			break
	if ev < 0:
		return
	var after := lv.next_room_options(ev)
	for i in lv.room_links.size():
		var link: Variant = lv.room_links[i]
		if link is int:
			if int(link) == ev:
				lv.room_links[i] = after[0] if not after.is_empty() else -1
		elif link is Array:
			var arr: Array = link
			if not arr.has(ev):
				continue
			var out: Array = []
			for t: Variant in arr:
				if int(t) == ev:
					out.append_array(after)
				else:
					out.append(int(t))
			lv.room_links[i] = out

func _apply_meta_progress() -> void:
	if player == null or player.character == null:
		return
	var id := StringName(player.character.id)
	var lv := 1
	if App.save_data() != null:
		lv = App.save_data().character_level(String(id))
	var bonus := MetaProgress.bonus_for(id, lv)
	var hp := int(bonus.get("hp", 0))
	if hp > 0:
		player.add_run_max_hp(hp)
	var spd := float(bonus.get("move_speed_pct", 0.0))
	if spd > 0.0:
		player.add_run_speed_percent(spd)
	var crit := float(bonus.get("crit_pct", 0.0))
	if crit > 0.0:
		player.add_run_crit(crit / 100.0)
	var atk := float(bonus.get("attack_speed_pct", 0.0))
	if atk > 0.0 and player.weapons != null:
		# ⚠ 用 `*=`：与三选一/装备的攻速加成**相乘**（都是"倍率"语义，相加会得到 1.15 之外的怪值）
		player.weapons.fire_rate_mult *= 1.0 + atk / 100.0
	var melee := float(bonus.get("melee_damage_pct", 0.0))
	if melee > 0.0:
		player.run_melee_damage_mult = 1.0 + melee / 100.0

## 【`D-207`】按关卡数据取敌人名单（空表 ⇒ 回退第 1 关，保证"没声明名单的关卡"行为不变）。
func _roster_for_level(level: LevelDef) -> Array[StringName]:
	if level != null and not level.enemy_roster.is_empty():
		return level.enemy_roster.duplicate()
	return LEVEL1_ENEMY_ROSTER.duplicate()

func _start_run() -> void:
	_run_id += 1
	room_index = 0
	run_kills = 0
	run_minion_kills = 0
	rng.seed = run_seed
	# 【`D-195`】新一局 ⇒ 三件"关卡状态"一起回到第 1 关：局号 / 关卡数据 / 敌人名单。
	# ⚠ 必须在 `_reset_arena()` **之前** —— 它就是读 `current_level.arena_size` 把场地尺寸恢复的；
	#   上一局若打到第 2 关，这三行不写就会带着第 2 关的数据开新局（`run_stage` 原先是单独一行，
	#   在 `_reset_arena()` 之后 ⇒ 那时只够让经济系数回 1，救不了场地/名单）。
	run_stage = 1
	_rooms_before_stage = 0
	_crown_dropped = false
	_visited_rooms.clear()
	_visited_rooms.append(0)
	current_level = _layout_for_stage(1)
	enemy_roster = _roster_for_level(current_level)
	boss_type_id = current_level.boss_type_id
	# 【兜底】重开一局必须回到普通房间：在开发者模式里按 R，也应该开一局正常游戏，
	# 而不是把普通房间塞进 1600×1088 的大场子里。
	_reset_arena()
	_configure_camera()
	# 【`D-196`】局内升级加成**先减回去**（血量上限用"减掉本局加成"的方式回到基础值），
	# ⚠ 必须在 `health.reset()` **之前** —— 它只把当前血补满，不会把上限还原。
	player.reset_run_bonuses()
	player.health.reset()
	# 【`D-206`】局外等级加成：每局开局施一次（必须在 `health.reset()` 之后）
	_apply_meta_progress()
	# 【`D-210`】抽到的皮肤在这里生效：每局开局都按"当前装备"重设图根
	_apply_character_skin()
	# 【`D-226`】大厅里选的初始武器：必须在 `_equip_prototype_weapons()` **之前**，
	# 因为那一步才是把 `character.base_weapon_id` 塞进 0 号槽的地方。
	_apply_starter_weapon()
	_equip_prototype_weapons()
	# 【task-13】新一局 ⇒ 清空 13 装备槽 / 消耗品（手持物）/ **25 格背包**（`D-65`；`§⑩ F-6`：本轮不进存档，
	# 所以"一局的开头"是唯一的复位时机）。⚠ **换房间不复位**（装备要跨房间保留）。
	if player.loadout != null:
		player.loadout.reset()
	if player.inventory != null:
		player.inventory.reset()
	# 【task-74 / `Design/05-007 §6.3`】新一局 ⇒ **百分比减伤的小数池归零**（这是**唯一**的归零时机）。
	# ⚠ 跨房间（`_build_room()`）与换装备（`loadout_changed`）都**不**归零 —— 见 `g06` 的 `RP-⑧c` / `RP-⑧a`。
	# 调用点写在 `_start_run()` 而不是 `Hurtbox` 里：受击框的 `_ready()` / 进场**都不是**"新一局"。
	player.reset_damage_reduction_pool()
	# 【J1 / task-24】局内金币与材料清零（它们**不进存档**：`SaveData` 不存局内状态）
	run_gold = 0
	run_materials = 0
	# 【`D-196`】局内等级/三选一：新一局一个干净实例（等级、经验、已选强化全部归零）
	run_upgrades = RunUpgrades.new()
	# 【`D-197`】小游戏/事件房的局内计数也归零
	_slot_plays = 0
	_altar_used = false
	_demon_mode = false
	_demon_pending = 0
	_demon_refresh_used = false
	# 【task-78 / `Design/27 §4.1`】奖励箱是**一局一次**（"开过了就不再弹"）⇒ 新一局必须复位，
	# 否则第 2 局进休息层看到的是一个**永远开不了**的箱子（`chest_opened` 是局内状态，
	# 与 `run_gold` / `run_materials` 同族）。
	chest_opened = false
	_chest_node = null
	# 【task-90 / `Design/28 §3-②`】刷新次数同属局内状态 ⇒ 新一局归零（`enter_shop_room()` 也会清，
	# 这里是"没进过商店房就结束一局"的那条路径的兜底）。
	_shop_refresh_count = 0
	# 【task-49 #6】大关序号回到 **1**（见 `_start_run()` 顶部：与 `current_level` / 名单一起复位）
	# ⚠ 这里**不再重复赋值** —— 复位点只留一处，避免"两处各写一半"（`D-195`）
	# 【task-6 / `Design/20 §1.6`】新一局 ⇒ 编成**无需复位**：落点全部由 `room_index` 推导
	#（纯函数、幂等）；这里只清波次状态
	_wave_pending = false
	_wave_gap_left = 0.0
	# 【task-38 / `Design/25 §2.1/§5`】**开局"登场幕"**：在 `_build_room()` **之前**盖一屏
	#（⇒ 幕期间场上**没有敌人**），玩家按任意键看完后才**开第一波**。
	# ⚠ 测试环境（`App.use_test_environment()`）默认**不显示**：幕会冻结玩家 + 吃掉输入，
	#   若默认弹出会把 60+ 个既有用例（它们 `_start_run()` 后立刻驱动输入）全挡住；
	#   要验幕的用例请先 `intro_force_in_tests = true`（见 `should_show_intro()`）。
	if should_show_intro():
		_show_intro()
		return
	_finish_run_start()

## 幕关闭（或测试环境/开关跳过）之后的收尾：**这一刻才开第一波**。
func _finish_run_start() -> void:
	hud.show_message("出发", 1.2)
	_build_room()
	# 【必须在 _build_room() 之**后**】复位要把相机拨到玩家身上，
	# 而玩家是在 `_build_room()` 里被放到新房间出生点的（见 `_reset_shake` 的说明）
	_reset_shake()

# ================================================================ 开局登场幕（`Design/25`）
## 开关：⛔ **不是设置项**（`Design/25 §5` 的 ⬜：本轮每局开局都显示）。
var intro_enabled: bool = true
## 【测试接缝】置 `true` ⇒ **忽略"测试环境默认不显示"**，显式要一幕（给 `task-38` 的验收用例）。
var intro_force_in_tests: bool = false
## 登场幕节点（**只建一次**；关闭时 `visible = false`，⛔ 不 `queue_free` —— `Design/25 §5`）。
var intro: IntroScene = null

## 这一次 `_start_run()` 要不要显示登场幕。
func should_show_intro() -> bool:
	return intro_enabled and (intro_force_in_tests or not App.test_mode)

## 盖上登场幕：清场（⇒ 幕期间 `enemies_alive == 0`）+ 冻结玩家 + 藏 HUD。
##
## 【"吃掉输入"怎么实现】⛔ **不设** `get_tree().paused`（`Design/25 §5`：会与 pause 菜单 /
## `process_mode` 纠缠）。改用两条更简单的通路：
##   ① 玩家的 `_physics_process` 关掉 ⇒ **移动/开火/交互一起停**（本工程的输入是轮询式的，
##      "消费输入事件"对轮询无效 —— 冻结处理才是真的不可操作）；
##   ② `_unhandled_input` 在幕期间把事件全部 `set_input_as_handled()`（含 ESC/F12/B/F），
##      并把"任意键/鼠标左键"转给幕自己（先全显、再关闭）。
func _show_intro() -> void:
	_clear_room()
	if intro == null:
		intro = IntroScene.new()
		intro.name = "IntroScene"
		add_child(intro)
		intro.closed.connect(_on_intro_closed)
	intro.show_for(character_from_lobby())
	player.set_physics_process(false)
	hud.visible = false            # 演示屏：先藏 HUD（`Design/25` 未规定，纯观感；关闭时还原）

func _on_intro_closed() -> void:
	player.set_physics_process(true)
	hud.visible = true
	_finish_run_start()

# ================================================================ 一间房
## 【`D-223`】给房图用的精英房号表（没有精英 = 空数组）。
func _elite_room_list() -> Array:
	if current_level == null:
		return []
	# 【`D-283`】房图关卡：精英是节点类型（可能有多个）⇒ 扫全图。
	if current_level.is_graph_level():
		var out: Array = []
		for i in current_level.room_types.size():
			if int(current_level.room_types[i]) == RoomType.Kind.ELITE:
				out.append(i)
		return out
	if current_level.elite_room_index < 0:
		return []
	return [current_level.elite_room_index]

## 【task-67 / `Design/18 §8.4` + `D-163`③】本房该放哪首 BGM：**Boss 房 → `boss`**、
## **休息层（房型 `REST`）→ `rest`**、**独立商店房 → `shop`**、其余 → `room`。
## ⚠ 顺序有意义：Boss 房判定**优先**（将来若有"Boss 前的商店房"，那也仍该是战斗曲）。
## ⚠ `rest` 是 2026-10-17 `D-163`③ 新增的第 6 首（休息层 / 锻造房）；`shop` 语义**已收窄**
##   为「独立商店房」⇒ 休息层⛔不再拿 `shop` 当占位（`Design/18 §8.1`：`rest` 缺文件 ⇒ 静默）。
## ⚠ 只返回 key，**不在这里播** —— 播放点集中在 `_build_room()` / `enter_shop_room()` / `_finish_run()`，
##   一处映射、一处播放，避免"两个地方各自决定放什么"。
func _bgm_key_for_room() -> StringName:
	if in_boss_room():
		return &"boss"
	# 【`D-197`】休息层 / 小游戏 / 事件房都用"友好房间"曲（`rest`）：它们都不是战斗。
	if current_level != null and RoomType.is_safe(current_level.room_kind(room_index)):
		return &"rest"
	if in_shop_room:
		return &"shop"
	return &"room"

func _build_room() -> void:
	# 【`D-250`】每次重建房间都把"等待按 F 转场"的门状态清掉（旧传送门会随 `_clear_room()` 消失）。
	_boss_advance_pending = false
	boss_portal = null
	# 【task-78 / `D-158`】**房间类型分派**：休息层（第 4 间）走完全独立的一条路
	#（一只怪不刷、门进房即开）。⚠ 既有 `COMBAT` / `BOSS` 路径**一字不改** ——
	#  Boss 房仍由 `_spawn_enemies()` 里的 `room_index == current_level.boss_room_index` 判。
	# 【`D-197`】三种"友好房间"各走各的构建函数：休息层（三设施）/ 小游戏（老虎机）/ 事件（祭坛）。
	if current_level.room_kind(room_index) == RoomType.Kind.REST:
		_build_rest_room()
		return
	if current_level.room_kind(room_index) == RoomType.Kind.MINIGAME:
		_build_minigame_room()
		return
	if current_level.room_kind(room_index) == RoomType.Kind.EVENT:
		_build_event_room()
		return
	# 【`D-280` C2】宝箱房：独立节点类型，一间房一个宝箱、一只怪不刷（锻造已并回休息层）。
	if current_level.room_kind(room_index) == RoomType.Kind.TREASURE:
		_build_treasure_room()
		return

	# 【`D-164`】从休息层出来时**只清商店状态**，⛔ **不调 `leave_shop_room()`**：
	#   它内部会 `Bgm.play_key(&"room")`，而本函数末尾本来就要按 `_bgm_key_for_room()` 播
	#   （休息层 → BOSS 房 = `rest` → `boss`）⇒ 一帧两次切曲是错的。
	#   ⇒ **BGM 不在这里切**：唯一决定点是 `_bgm_key_for_room()`，唯一播放点是本函数末尾那一次。
	if in_shop_room:
		in_shop_room = false
		shop_stock = []

	_clear_room()

	# 【Bug 修 2026-10-17 / 用户「进入休息层瞬间进 Boss 层」】**先挪玩家、再造门**。
	# 原顺序是 `_build_walls()` 先建门触发器、之后才把玩家传送到左边 —— 而物理服务器的
	# 重叠检测在同一个物理步里就登记了"新 Area2D × 玩家旧位置"：从上一间走出来时玩家正贴右墙
	# 门洞，新房间的门又在同一个 x 上 ⇒ 新门一建成就"已重叠" ⇒ 下一帧 `body_entered`
	# 把玩家从休息层直接推进 Boss 房（一帧连跳两间）。挪完再建，重叠从几何上不存在。
	player.global_position = Vector2(arena_size.x * 0.18, arena_size.y * 0.5)
	player.reset_for_new_room()

	# 先生成碰撞体并收集矩形，最后一次性交给 ArenaFloor 绘制
	_build_walls()
	# 【用户 2026-10-18】`set_stage()` 从下面挪到这里：`_build_pillars()` 现在要用
	# `ArenaFloor.pillar_collision_rect()` 算森林装饰图的实心区，**必须先知道本关主题**。
	# ⚠ `set_stage()` 会**运行时覆盖** `fallback_color` 这个场景默认值，所以在 `setup()` 之前
	#   调用这条约束仍然成立（这里只是更早）。
	floor_node.set_stage(current_stage())
	# 局部变量刻意叫 `room_pillars`：与成员变量 `pillars` 同名会触发 GDScript 的
	# shadow 警告，读代码时也分不清"这个 pillars 是哪个"。
	var room_pillars := _build_pillars()
	self.pillars = room_pillars
	floor_node.setup(arena_size, _wall_rects, _pillar_rects)
	_apply_ambient()
	_rebuild_obstacle_visuals()

	# 玩家放在左半边，敌人刷在右半边 —— 给玩家一个"进场"的过程
	# 玩家放在左半边，敌人刷在右半边 —— 给玩家一个"进场"的过程
	# ⚠ 2026-10-17 起**挪到 `_build_walls()` 之前**（见上面那段 Bug 注释）

	# 【`D-204`】每间房复位：精英一房至多 1 只（房号判据在 `_is_elite_room()`）
	_elite_spawned = false
	_elite_trait = -1
	# 【`D-228`】每个房间重新开始记"有没有掉过血"。
	_room_hp_drop = false
	_spawn_enemies(room_pillars)
	# 【`Design/14 §9.3-A`】爆桶：**排在刷怪之后** —— 它不碰 `enemies_alive`、不参与开门判据，
	# 但要用 `room_pillars` 避开掩体，所以必须拿到同一份掩体矩形。
	_spawn_barrels(room_pillars)

	# ⚠ **`_spawn_enemies()` 自己已经预置好 `enemies_alive`**（普通房 = 整房总数；Boss 房由
	# `_spawn_boss()` 的 `+= 1` 给出）⇒ 这里**只做下限保护**，不再"按生成数量数一遍"
	#（那样会把预置值覆盖成"当前波数量"，第一波清完就开门）。
	enemies_alive = maxi(enemies_alive, 0)
	hud.update_hud(player.health, player.current_weapon(), room_index + 1, enemies_alive)
	# 【`D-168` / 用户实机反馈】非休息层：收掉常驻标签 + 先收起 Boss 血条
	#（Boss 房**不能收** —— `_spawn_enemies()` 已在上面让 `_spawn_boss()` 把血条点亮了；
	#  普通战斗房要保持隐藏 ⇒ 只有非 Boss 房才 `hide_boss_bar()`）。
	hud.hide_room_banner()
	if not in_boss_room():
		hud.hide_boss_bar()
	hud.set_room_map(_room_map_columns(), room_index, current_level.room_types, current_level.room_links, _elite_room_list())
	# 【task-67 / `Design/18 §8.4`】房间 → BGM key 的**播放点**（房切换 = 曲切换）。
	# ⚠ 放在 HUD 之后：BGM 是纯表现（`§8.4` 末条），不插在玩法状态更新中间。
	Bgm.play_key(_bgm_key_for_room())
	# 【`D-223` / 用户 2026-10-20「恶魔房刚刚出现在了精英关前」】数据顺序本来就是精英房 5 → 恶魔房 6，
	# 玩家认不出哪间是精英 ⇒ 进房播报一句 + 房图金边（`hud.set_room_map(..., _elite_room_list())`）。
	if _is_elite_room():
		# 【`D-260`】词条在**进房时**定好：不消耗 `rng`（用种子哈希 ⇒ 同一局固定、换种子才换），
		# 这样播报能报出词条名；⛔ 别改到 `_apply_elite()` 里掷（那时播报已经过去了）。
		_elite_trait = _elite_trait_index()
		hud.show_message("精英房 · 金色精英（%s）" % ELITE_TRAIT_NAMES[_elite_trait], 2.2)

## 【task-78 / `Design/27 §2` + `D-168`】休息层（房 5 · `RoomType.Kind.REST`）：
## **一间房、三个交互物**。
## 与战斗房的关键差别：**一只怪都不刷**（`enemies_alive == 0` 恒）、门**进房即开**、
## **不播 `room_clear`**（那音效的语义是"最后一波清完"，`Design/27 §0.5`）。
## 【用户实机反馈 2026-10-17】「休息层怎么还刷新掩体呢？休息层不应该刷新掩体」
## ⇒ **不调 `_build_pillars()`**：`pillars` / `_pillar_rects` 清空后再交给地板绘制
##（否则 `_clear_room()` 之后 `_pillar_rects` 会残留上一间房的掩体，视觉上"还在刷"）。
## ⚠ 商人链路**复用既有** `enter_shop_room()`（`in_shop_room = true` + `ShopLibrary.roll_stock(rng, stage)`
##   + 店 BGM + HUD 提示）—— 【`task-90`】它只多了「带 `current_stage()`」与「`_shop_refresh_count = 0`」
##   两处（`Design/28 §3-①②`），其余一字未动（`g09`/`g12` 直接调它）。
func _build_rest_room() -> void:
	_clear_room()

	# 【Bug 修 2026-10-17】**先挪玩家、再建门**（原因见 `_build_room()` 里那段注释：
	# 玩家贴上一间右墙门洞时，新房间的门一建成就被判"已重叠" ⇒ 休息层会被瞬间连跳到 Boss 房）。
	player.global_position = Vector2(arena_size.x * 0.18, arena_size.y * 0.5)
	player.reset_for_new_room()

	_build_walls()
	# 【用户反馈】休息层**不生成掩体**：空房间 + 三个交互物
	self.pillars = []
	_pillar_rects = []
	floor_node.set_stage(current_stage())
	floor_node.setup(arena_size, _wall_rects, _pillar_rects)
	_apply_ambient()
	_rebuild_obstacle_visuals()

	# ① 复用商店接待（货架 + `in_shop_room` 标记）；⚠ **`announce = false`**：
	#    休息层自己的 banner / `rest` 曲在下面统一出，⛔ 不要在这里弹"商店"口径的 toast
	#    （否则屏幕上两行字重影：大 banner + 小 toast）。
	enter_shop_room(false)
	# ② 三个固定位的交互物（商人 / 铁匠 / 奖励箱）
	_spawn_interactables()
	# ②-b ⚠【防御性清时间线】休息层不走 `_spawn_enemies()` ⇒ `_room_waves` 会**留着上一间**
	#   （读它的人 —— 比如测试的逐波对账 —— 会看到"这一房居然有波次"）。这里显式清空，
	#   让"休息层 = 无波次"在**状态上**也成立，而不是只靠"没人调 `_spawn_enemies()`"。
	_room_waves = []
	_wave_index = -1
	_wave_pending = false
	_wave_gap_left = 0.0
	wave_enemies_alive = 0

	# ③ 无战斗：`enemies_alive` 恒 0（⛔ 不预置、不刷怪 —— 这就是"不用清空开门"的原因）
	enemies_alive = 0
	hud.update_hud(player.health, player.current_weapon(), room_index + 1, enemies_alive)
	# 【用户实机反馈】休息层**常驻**一行字（2 秒 toast 看不出来 ⇒ 改成一直显示到离开房间）
	hud.hide_boss_bar()
	hud.show_room_banner("休息层 · 商人 / 铁匠 / 奖励箱")
	hud.set_room_map(_room_map_columns(), room_index, current_level.room_types, current_level.room_links, _elite_room_list())
	# ⛔ 这里**不要**再 `show_message("休息层：商人 / 铁匠 / 奖励箱")`：
	#   上面第 1825 行已经用**常驻** room banner 报了同一句话，两条叠在一起会重影
	#   （`screenshots/deliver_rest_room.png` 实测：大横幅 + 小 toast 两行字互相压着）。
	#   toast 是"一闪而过"的，用户要的正是"一直显示到离开房间" ⇒ 只留 banner。
	# ④ BGM：**唯一决定 + 唯一播放**点。`task-67`（`code2`）已在 `_bgm_key_for_room()`
	#   落地 `REST ⇒ &"rest"`（`D-163`③ / `Design/18 §8.4`）⇒ 此处实得 **`&"rest"`**。
	#   ⚠ `enter_shop_room()` 在上面先把 `in_shop_room` 置了真，但 `_bgm_key_for_room()` 的
	#     `REST` 分支**在 `in_shop_room` 之前**判（`game.gd:1629-1634`）⇒ 不会落到 `shop` 占位。
	#   ⛔ 界面侧（`forge_screen.gd` / `reward_screen.gd`）的 `bgm_key` 也必须是 `&"rest"`：
	#     `close_forge()` / `close_chest()` **不重播** BGM ⇒ 界面写 `shop` 会永久串味（`g14` 已钉）。
	Bgm.play_key(_bgm_key_for_room())
	# ⑤ 门**进房即开** ⇒ `silent = true`（跳过 `room_clear`）
	_open_doors(true)

# ---------------------------------------------------------------- 【`D-197`】小游戏 / 事件房
## 小游戏房：**一只怪不刷**、门进房即开、房中央一台老虎机（`Design/03 E62`）。
func _build_minigame_room() -> void:
	_slot_plays = 0
	_build_quiet_room("小游戏 · 老虎机（F 交互，最多 3 把）",
		Interactable.Kind.SLOT_MACHINE, Vector2(0.62, 0.50), Color(0.86, 0.62, 0.36),
		"SlotMachine", SLOT_TEX)

## 事件房：**一只怪不刷**、门进房即开、房中央一座恶魔祭坛（`Design/03 03-005`）。
## 【`D-217`】恶魔房**只允许**出现在精英房之后（`Design/03 03-005` E43）。
## ⚠ 结构不变量：数据写错（EVENT 摆到别处）时这里退化成"空事件房"（不摆祭坛）；
##   `g16`/`g11` 钉着"EVENT 房号 == `elite_room_index + 1`"，⛔ 别依赖这条兜底。
func _demon_room_allowed() -> bool:
	# 【`D-283`】房图关卡：恶魔房是节点类型，生成器已保证"只在第 3 列起且上一列有精英"。
	if current_level != null and current_level.is_graph_level():
		return current_level.room_kind(room_index) == RoomType.Kind.EVENT
	if current_level == null or current_level.elite_room_index < 0:
		return false
	if room_index != current_level.elite_room_index + 1:
		return false
	return current_level.room_kind(room_index) == RoomType.Kind.EVENT

## 【`D-280` C2】宝箱房：一间一个宝箱，不刷怪、进房即开门。
## ⚠ 宝箱交互走 `CHEST` 那条老路（`_use_interactable` → `open_chest()`），所以这里只是把
##    "一个 CHEST 交互物 + 友好房间纪律" 拼起来，⛔ 不复刻开箱逻辑。
func _build_treasure_room() -> void:
	_build_quiet_room("宝箱房（F 开箱：1 把武器 + 2 件装备）",
		Interactable.Kind.CHEST, Vector2(0.50, 0.50), Color(1.0, 0.85, 0.35), "TreasureChest", CHEST_TEX)

func _build_event_room() -> void:
	_altar_used = false
	if not _demon_room_allowed():
		# ⛔ 不能把恶魔摆到"精英之后"以外的地方：退化成空房间，宁可不给交易。
		_build_quiet_room("事件房（恶魔不在：前一间不是精英房）",
			Interactable.Kind.ALTAR, Vector2(0.62, 0.50), Color(0.74, 0.32, 0.86),
			"Altar", ALTAR_TEX, false)
		return
	_build_quiet_room("事件房 · 恶魔祭坛（F 交互：献祭 %d%% 生命上限，换回本局已选次数的强化；一局一次）"
		% int(round(DEMON_HP_SACRIFICE * 100.0)),
		Interactable.Kind.ALTAR, Vector2(0.62, 0.50), Color(0.74, 0.32, 0.86), "Altar", ALTAR_TEX)

## 友好房间的公共骨架（休息层之外的两种：小游戏 / 事件）：
## 清场 → 挪玩家 → 建墙（无掩体）→ 铺地板 → 放**一个**交互物 → 清波次状态 →
## HUD/BGM/房图 → 门进房即开。
## ⚠ 与 `_build_rest_room()` 分开写（那里有商人/铁匠/奖励箱三件套 + 商店接待），
##   但两条路必须遵守同一组纪律：不刷怪、`enemies_alive` 恒 0、`_room_waves` 清空、`silent = true` 开门。
func _build_quiet_room(banner_text: String, kind: int, ratio: Vector2, color: Color,
		node_name: String, tex: Texture2D = null, spawn_interactable: bool = true) -> void:
	_clear_room()
	# 【`D-168` 的 Bug 修】先挪玩家、再建门（否则从上一间贴门出来会被新门洞瞬间连跳）
	player.global_position = Vector2(arena_size.x * 0.18, arena_size.y * 0.5)
	player.reset_for_new_room()

	# 从休息层/商店房过来时清掉商店状态（与 `_build_room()` 同一条纪律）
	if in_shop_room:
		in_shop_room = false
		shop_stock = []

	_build_walls()
	self.pillars = []
	_pillar_rects = []
	floor_node.set_stage(current_stage())
	floor_node.setup(arena_size, _wall_rects, _pillar_rects)
	_apply_ambient()
	_rebuild_obstacle_visuals()

	if spawn_interactable:
		_spawn_quiet_interactable(kind, ratio, color, node_name, tex)

	# 无波次（防御性清空：上一间战斗房的时间线不能残留）
	_room_waves = []
	_wave_index = -1
	_wave_pending = false
	_wave_gap_left = 0.0
	wave_enemies_alive = 0
	enemies_alive = 0

	hud.update_hud(player.health, player.current_weapon(), room_index + 1, enemies_alive)
	hud.hide_boss_bar()
	hud.show_room_banner(banner_text)
	hud.set_room_map(_room_map_columns(), room_index, current_level.room_types, current_level.room_links, _elite_room_list())
	Bgm.play_key(_bgm_key_for_room())
	_open_doors(true)

## 生成一个交互物。
## 【`D-198`】贴图**已经给了**（`spr_slot_machine.png` / `spr_altar.png`，48×48）⇒ 正常情况走
##   `Interactable.display_texture`（与商人/铁匠/奖励箱同一条通路，`_ready()` 落到 `Body`）。
## ⚠ **占位方块只在 `tex == null` 时兜底**（防"图丢了就变成隐形交互物"）；颜色参数也只服务兜底。
## ⛔ 不复用商人的贴图 —— 那会让玩家以为"这里也是商人"。
func _spawn_quiet_interactable(kind: int, ratio: Vector2, color: Color,
		node_name: String, tex: Texture2D = null) -> Interactable:
	if entities == null:
		return null
	var it := INTERACTABLE_SCENE.instantiate() as Interactable
	if it == null:
		return null
	it.kind = kind
	it.name = node_name
	# ⚠ 必须在 `add_child()` **之前**赋 `display_texture`：`Interactable._ready()` 里才把它贴到 `Body`
	it.display_texture = tex
	entities.add_child(it)
	it.global_position = Vector2(arena_size.x * ratio.x, arena_size.y * ratio.y)
	if tex == null:
		var vis := Polygon2D.new()
		vis.name = "PlaceholderVisual"
		vis.polygon = PackedVector2Array([
			Vector2(-12.0, -16.0), Vector2(12.0, -16.0),
			Vector2(12.0, 16.0), Vector2(-12.0, 16.0),
		])
		vis.color = color
		it.add_child(vis)
	return it

## 老虎机：押注与掷骰（返回 `true` = 这一把真的玩了）。
## ⚠ 顺序固定：第 1 把押 10%、第 2 把 50%、第 3 把 100% —— 玩家只能决定"玩不玩"，
##   不能挑档位（`E62` 的表格就是这么设计的）。
func play_slot_machine() -> bool:
	if _slot_plays >= SLOT_MAX_PLAYS:
		hud.show_message("老虎机已经玩完了（3/3）", 1.6)
		last_slot_result = {"played": false, "reason": "老虎机已经玩完了（3/3）"}
		return false
	var idx := mini(_slot_plays, SLOT_BET_PERCENT.size() - 1)
	var pct: float = SLOT_BET_PERCENT[idx]
	var bet := int(floor(float(run_gold) * pct))
	if bet < 1:
		hud.show_message("金币不足：这一把要押 %d" % maxi(1, bet), 1.6)
		last_slot_result = {"played": false, "reason": "金币不足：这一把要押 %d" % maxi(1, bet)}
		return false
	run_gold -= bet
	# 【`D-322`】三格各抽一个符号；三格相同才算中，按符号倍率赔
	var syms: Array[int] = [
		rng.randi_range(0, SLOT_SYMBOL_COUNT - 1),
		rng.randi_range(0, SLOT_SYMBOL_COUNT - 1),
		rng.randi_range(0, SLOT_SYMBOL_COUNT - 1),
	]
	var win := syms[0] == syms[1] and syms[1] == syms[2]
	var mult: float = SLOT_MULTS[syms[0]] if win else 0.0
	var payout := int(floor(float(bet) * mult)) if win else 0
	if win:
		run_gold += payout
	_slot_plays += 1
	if win:
		hud.show_message("老虎机 %d/%d：三个%s ×%s ⇒ 押 %d 赢 %d（现在 %d 金币）" % [
			_slot_plays, SLOT_MAX_PLAYS, SLOT_SYMBOL_NAMES[syms[0]], _mult_text(mult),
			bet, payout, run_gold], 2.2)
	else:
		hud.show_message("老虎机 %d/%d：押 %d ⇒ 输了 -%d（现在 %d 金币）" % [
			_slot_plays, SLOT_MAX_PLAYS, bet, bet, run_gold], 2.2)
	# 【`D-273`】界面读这份字典去演转轮；钱与次数已经在这里改完了
	last_slot_result = {
		"played": true, "win": win, "bet": bet, "plays": _slot_plays,
		"gold": run_gold, "index": _slot_plays - 1,
		# 【`D-322`】界面照这份数组停轮：syms 是三个符号下标，mult/payout 是结算结果
		"symbols": syms, "mult": mult, "payout": payout,
	}
	return true

## 【`D-322`】倍率显示文本：0.5 ⇒ "0.5"，100 ⇒ "100"，整数不带小数点
static func _mult_text(m: float) -> String:
	return String.num(m, 1).trim_suffix(".0")

## 本次已玩几把（测试/界面读口）。
func slot_plays() -> int:
	return _slot_plays

## 【`D-273`】打开老虎机界面（按 F 时走这里，⛔ 不再直接 `play_slot_machine()`）。
## 与背包 / 暂停同一条纪律：两套全屏 UI 不叠层 ⇒ 已暂停就直接返回。
func open_slot_machine() -> void:
	if slot_screen != null and is_instance_valid(slot_screen):
		return
	if get_tree().paused:
		return
	get_tree().paused = true

	slot_layer = CanvasLayer.new()
	slot_layer.name = "SlotLayer"
	slot_layer.layer = 20
	slot_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(slot_layer)

	slot_screen = SlotScreen.new()
	slot_screen.name = "SlotScreen"
	# ⚠ 注入必须在 `add_child()` 之前：`MenuScreen._ready()` 会立刻 `_build()`
	slot_screen.host = self
	slot_layer.add_child(slot_screen)


## 【`D-273`】关闭老虎机界面。顺序同背包：**先解暂停 → 再销毁图层**。
func close_slot_machine() -> void:
	get_tree().paused = false
	if slot_screen != null and is_instance_valid(slot_screen):
		slot_screen.queue_free()
	slot_screen = null
	if slot_layer != null and is_instance_valid(slot_layer):
		slot_layer.queue_free()
	slot_layer = null

## 这次恶魔交易要扣多少点生命上限（`E59` 下限保底：至少留 `DEMON_HP_FLOOR` 点）。
## `0` = 上限已到保底 / 玩家缺失 ⇒ 不能交易。
func demon_hp_cost() -> int:
	if player == null or player.health == null:
		return 0
	var max_hp := player.health.max_health
	var raw := int(floor(float(max_hp) * DEMON_HP_SACRIFICE))
	return clampi(raw, 0, maxi(0, max_hp - DEMON_HP_FLOOR))

## 恶魔交易（`Design/03 03-005` · E43 / E59 / E70）：
## 牺牲 **66.6% 生命上限** ⇒ **本局已选次数的额外三选一**；一局一次；刷新 1 次免费；无金币兜底。
## ⚠ ⛔ 没有"回滚"逻辑 —— `E59` 明确"额外选择，不扣已获属性"，所以只发次数（`D-196` 的实现天然满足）。
func open_altar() -> bool:
	if _altar_used:
		hud.show_message("祭坛已经沉默了（一局只能用一次）", 1.6)
		return false
	if run_upgrades == null:
		run_upgrades = RunUpgrades.new()
	var n := run_upgrades.total_chosen()
	if n <= 0:
		hud.show_message("你还没做过任何强化选择（先升一次级再来交易）", 1.8)
		return false
	var cost := demon_hp_cost()
	if cost <= 0:
		hud.show_message("生命上限已到下限（至少留 %d 点），不能交易" % DEMON_HP_FLOOR, 1.8)
		return false
	if not player.sacrifice_max_hp(cost):
		hud.show_message("生命上限不足（要 %d 点）" % cost, 1.6)
		return false
	_altar_used = true
	_demon_mode = true
	_demon_pending = n
	_demon_refresh_used = false
	run_upgrades.pending_levels += n
	hud.show_message("恶魔交易：献祭 %d 点上限（-%d%%）⇒ 额外 %d 次强化选择" % [
		cost, int(round(DEMON_HP_SACRIFICE * 100.0)), n], 2.4)
	if should_show_upgrade():
		call_deferred("_open_upgrade")
	return true

## 三个交互物：`Design/27 §2.1` 的三处固定位（比例 × `arena_size`），进房即生成。
## ⚠ 它们**不是敌人**：不进 `enemies_alive`、不接 `_on_enemy_died()`、不参与任何清空判据。
## ⚠ 挂到 `entities` 下 ⇒ 参与 y-sort、并且会被 `_clear_room()` 在换房时一起收走。
func _spawn_interactables() -> void:
	if entities == null:
		return
	var spots: Array = [
		[Interactable.Kind.MERCHANT, Vector2(0.30, 0.42), MERCHANT_TEX, MERCHANT_IDLE],
		[Interactable.Kind.BLACKSMITH, Vector2(0.50, 0.38), BLACKSMITH_TEX, BLACKSMITH_IDLE],
		[Interactable.Kind.CHEST, Vector2(0.70, 0.42), CHEST_TEX, []],
	]
	for entry: Array in spots:
		var it := INTERACTABLE_SCENE.instantiate() as Interactable
		if it == null:
			continue
		it.kind = int(entry[0])
		it.display_texture = entry[2] as Texture2D
		# `Array.assign()` 才能把无类型 Array 拷进 `Array[Texture2D]`（直接赋会运行时报错）
		it.idle_frames.assign(entry[3])
		it.name = "Interactable_%s" % Interactable.name_of(it.kind)
		entities.add_child(it)
		var ratio: Vector2 = entry[1]
		it.global_position = Vector2(arena_size.x * ratio.x, arena_size.y * ratio.y)


# ---------------------------------------------------------------- 爆桶（`Design/14 §9.3-A`）
## 关卡里的**第一个「爆炸源」**：每间战斗房 **0~2** 个，被任意伤害打中即炸
##（结算复用 `Explosion.apply()`、`DamageKind` = `EXPLOSION`；表现 = `ExplosionBurst`）。
##
## 【三条硬约束（规格逐字）】
##   ① 不进 `enemies_alive`、不接 `_on_enemy_died()` ⇒ **不影响清空开门**；
##   ② 不参与 `run_kills` / 掉落 / 经济；
##   ③ 只出现在 `COMBAT` 房（休息层与 Boss 房都不放）。
##
## 【为什么单独一条 rng】共享 `rng` 多抽几次会**平移掩体与敌人刷点**（第 1 关布局已验收）
## ⇒ 用 `rng.seed` 派生一个局部流，房间间可复现、又不扰动既有序列。
func _spawn_barrels(room_pillars: Array[Rect2]) -> void:
	_barrels.clear()
	if entities == null or current_level == null:
		return
	if current_level.room_kind(room_index) != RoomType.Kind.COMBAT:
		return
	var brng := RandomNumberGenerator.new()
	brng.seed = int(rng.seed) ^ 0x5F3759DF ^ ((room_index + 1) * 7919)
	var want := brng.randi_range(0, BARREL_MAX_PER_ROOM)
	for i in want:
		var pos := Vector2.ZERO
		var ok := false
		for attempt in 24:
			pos = Vector2(brng.randf_range(WALL + 40.0, arena_size.x - WALL - 64.0),
				brng.randf_range(WALL + 40.0, arena_size.y - WALL - 40.0))
			# 避掩体（含森林装饰图的实心区，多让 28px）
			var blocked := false
			for r in room_pillars:
				if r.grow(28.0).has_point(pos):
					blocked = true
					break
			if blocked:
				continue
			# 避玩家出生点（左 18%）与右墙门洞
			if pos.distance_to(Vector2(arena_size.x * 0.18, arena_size.y * 0.5)) < 80.0:
				continue
			if pos.x > arena_size.x - WALL - 96.0:
				continue
			ok = true
			break
		if not ok:
			continue
		var barrel := ExplosiveBarrel.new()
		barrel.name = "Barrel_%d_%d" % [room_index, i]
		entities.add_child(barrel)
		barrel.global_position = pos
		_barrels.append(barrel)

## 本房现存爆桶数（测试读口；⛔ 不参与玩法）。
func barrel_count() -> int:
	var n := 0
	for b in _barrels:
		if b != null and is_instance_valid(b):
			n += 1
	return n

func barrels() -> Array[Node]:
	return _barrels


func _clear_room() -> void:
	# 先 remove_child 再 queue_free：只 queue_free 的话旧碰撞体会残留一帧
	for container in [walls, entities, bullets]:
		for child in container.get_children():
			if child == player:
				continue
			container.remove_child(child)
			child.queue_free()
	_blockers.clear()
	_triggers.clear()
	_left_gate = null
	_wall_rects.clear()
	_pillar_rects.clear()
	_pillar_solids.clear()
	_barrels.clear()
	pillars.clear()
	_doors_open = false
	_transitioning = false
	enemies_alive = 0
	# 【`D-296`】宝箱是**一间房一次**（不是一局一次）：宝箱房可能一局出现多间，
	# 一局一次的旗子会让第二间房的箱子永远打不开（用户 2026-10-24 实测）。
	chest_opened = false
	_chest_node = null
	# 【`D-228` / `D-283`】换房就重置"本房掉过血"：友好房间（休息/小游戏/事件/宝箱）走
	# `_build_quiet_room()` 提前 return，不会走到普通房那段复位 ⇒ 标记会带着上一房的 true 进新房。
	_room_hp_drop = false
	# 【task-6】清房间 ⇒ 波次状态一并复位（否则上一房的"待生成波"会在新房间里冒出来）
	wave_enemies_alive = 0
	_room_waves = []
	_wave_index = -1
	_wave_pending = false
	_wave_gap_left = 0.0

# ---------------------------------------------------------------- 墙与门
## 外围墙：碰撞体 + 收集矩形，外观由 ArenaFloor 平铺砖墙贴图
func _add_wall(rect: Rect2) -> void:
	_add_solid(rect, _wall_rects)

func _build_walls() -> void:
	# 尺寸走 `arena_size`（普通房间 864×544 / 开发者模式 1600×1088）
	var w := arena_size.x
	var h := arena_size.y
	# 【`D-283`】房图关卡：按每条边的方向把门摆到对应墙上（上墙=楼梯 / 右墙=门 / 下墙=隧道）。
	if current_level != null and current_level.is_graph_level():
		_build_graph_walls(w, h)
		return

	# 【`D-168` 单向房间图】**只有右墙有门**：上/下/左三面整面实墙
	# ⇒ 用户实机反馈的"能向左走回理论上上一关"从几何上就不可能发生。
	_add_wall(Rect2(0.0, 0.0, w, WALL))
	# 【用户 2026-10-17「进入下一关时发现并没有『玩家从哪里来』的入口，应当加入一个关闭的大门」】
	# 非起始房的左墙画一扇**关闭的大门**：它是"来路"的视觉证据，⛔ 不是门、不可通行。
	_build_left_gate(w, h)
	_add_wall(Rect2(0.0, h - WALL, w, WALL))
	_add_wall(Rect2(0.0, WALL, WALL, h - WALL * 2.0))

	# 右墙：按"本房有几个出口"等分留门洞（0 个 = Boss 房/终点房 ⇒ 整面实墙）
	var targets := _door_targets()
	var n := targets.size()
	if n <= 0:
		_add_wall(Rect2(w - WALL, WALL, WALL, h - WALL * 2.0))
		return

	var inner := h - WALL * 2.0
	var slot := inner / float(n)
	# 门洞半高：不超过 DOOR_W/2；门多时按等分自适应，但至少留 24px 可通行
	var half := minf(DOOR_W * 0.5, maxf(24.0, slot * 0.5 - 10.0))
	var cursor := WALL
	for i in n:
		var cy: float = WALL + slot * (float(i) + 0.5)
		var top := cy - half
		var bottom := cy + half
		if top > cursor:
			_add_wall(Rect2(w - WALL, cursor, WALL, top - cursor))
		var side := "right" if n == 1 else "right%d" % i
		_make_door(Rect2(w - WALL, top, WALL, half * 2.0), side, targets[i])
		cursor = bottom
	if (h - WALL) - cursor > 0.0:
		_add_wall(Rect2(w - WALL, cursor, WALL, (h - WALL) - cursor))

## 【`D-283`】房图关卡的三面墙开门：每条边一个方向（上 0 / 前 1 / 下 2），
## 同一方向最多一条边 ⇒ 每面墙最多一个门洞。左墙仍是实墙 + 来路大门（单向图不变）。
func _build_graph_walls(w: float, h: float) -> void:
	var targets := current_level.next_room_options(room_index)
	var dirs := current_level.edge_dirs_of(room_index)
	var up_target := -1
	var fwd_target := -1
	var down_target := -1
	for i in mini(targets.size(), dirs.size()):
		match int(dirs[i]):
			0: up_target = int(targets[i])
			1: fwd_target = int(targets[i])
			2: down_target = int(targets[i])
	if dirs.size() < targets.size() and fwd_target < 0:
		fwd_target = int(targets[0])
	var half := minf(DOOR_W * 0.5, minf(w, h) * 0.25)
	# 上墙
	if up_target < 0:
		_add_wall(Rect2(0.0, 0.0, w, WALL))
	else:
		var cx := w * 0.5
		_add_wall(Rect2(0.0, 0.0, cx - half, WALL))
		_add_wall(Rect2(cx + half, 0.0, w - (cx + half), WALL))
		_make_door(Rect2(cx - half, 0.0, half * 2.0, WALL), "up", up_target)
	# 下墙
	if down_target < 0:
		_add_wall(Rect2(0.0, h - WALL, w, WALL))
	else:
		var cx2 := w * 0.5
		_add_wall(Rect2(0.0, h - WALL, cx2 - half, WALL))
		_add_wall(Rect2(cx2 + half, h - WALL, w - (cx2 + half), WALL))
		_make_door(Rect2(cx2 - half, h - WALL, half * 2.0, WALL), "down", down_target)
	# 左墙（实墙 + 来路大门）
	_build_left_gate(w, h)
	_add_wall(Rect2(0.0, WALL, WALL, h - WALL * 2.0))
	# 右墙
	if fwd_target < 0:
		_add_wall(Rect2(w - WALL, WALL, WALL, h - WALL * 2.0))
		return
	var cy := h * 0.5
	var top := cy - half
	var bottom := cy + half
	if top > WALL:
		_add_wall(Rect2(w - WALL, WALL, WALL, top - WALL))
	if (h - WALL) - bottom > 0.0:
		_add_wall(Rect2(w - WALL, bottom, WALL, (h - WALL) - bottom))
	_make_door(Rect2(w - WALL, top, WALL, half * 2.0), "right", fwd_target)

## 【用户 2026-10-17】非起始房的左墙 = 一扇**关闭的大门**（"玩家从哪里来"的入口）。
## ⚠ 纯视觉：不加碰撞、不加 `Area2D`、不进 `_triggers`（`D-168` 的单向房间图不变 ——
## 左墙本来就是整面实墙，玩家撞上去的判定与从前逐位相同）。
func _build_left_gate(w: float, h: float) -> void:
	_left_gate = null
	if room_index <= 0 or GATE_TEX == null:
		return
	var sp := Sprite2D.new()
	sp.name = "LeftGate"
	sp.texture = GATE_TEX
	sp.centered = true
	sp.position = Vector2(WALL * 0.5, h * 0.5)
	sp.z_index = 2          # 压在树墙/砖墙之上（墙是 arena_floor 的绘制，z = 0）
	walls.add_child(sp)
	_left_gate = sp

## 断言用：本房左墙有没有那扇"来路大门"
func left_gate_visible() -> bool:
	return _left_gate != null and is_instance_valid(_left_gate) and _left_gate.visible

## 【`D-168`】本房右墙该有几扇门、每扇通向哪一房。
## Boss 房（终点）= 0 扇；其余读 `LevelDef.next_room_options()`（单链 = 1 扇，分支 = N 扇）。
func _door_targets() -> Array[int]:
	if current_level == null:
		return [room_index + 1]
	if room_index == current_level.boss_room_index:
		return []
	return current_level.next_room_options(room_index)

## 【`D-168` + `D-185`】把房间图摊成"列"交给 HUD 的右上预览图。
##
## 【`D-185` 2026-10-17 用户口径】"地图按**可能前往的下两个关卡**来分配" ⇒
## **不再画整关图**，改为**从当前房出发 2 列前瞻**：
##   第 0 列 = 当前房（永远只有它自己）、第 1 列 = 下一关的所有可能、第 2 列 = 再下一关的所有可能。
## ⇒ 房 1 时看到 `[1] [2,3,4] [5]`（三选一 + 它们汇合到哪），房 5 时看到 `[5] [6] [7]`。
## ⚠ 这样"前方还有几关"不会剧透整张图，但"下两步有哪几条路"是清楚的 —— 这正是用户要的信息量。
## ⚠ 越界 / 当前房无后继（Boss 房）⇒ 只返回 `[[当前房]]`，HUD 照常画一格。
func _room_map_columns() -> Array:
	var out: Array = []
	if current_level == null:
		return out
	if room_index < 0 or room_index >= current_level.room_types.size():
		return out
	# 【`D-283` / C4】先把**走过的路**按列铺在左边（每列一间，`_draw_room_map()` 会自动把左侧列变暗）
	if _visited_rooms.size() > 1:
		for i in _visited_rooms.size() - 1:
			var past := int(_visited_rooms[i])
			if past != room_index:
				out.append([past])
	out.append([room_index])
	if current_level.room_kind(room_index) == RoomType.Kind.BOSS:
		return out
	var seen := {room_index: true}
	var frontier: Array[int] = [room_index]
	# 只看两列：`depth = 0` 是下一关，`depth = 1` 是下下关
	for depth in 2:
		var nxt: Array[int] = []
		for r in frontier:
			for t in current_level.next_room_options(int(r)):
				if not seen.has(int(t)):
					seen[int(t)] = true
					nxt.append(int(t))
		if nxt.is_empty():
			break
		out.append(nxt)
		frontier = nxt
	return out

func _make_door(rect: Rect2, side_name: String, target_room: int = -1) -> void:
	# 关门时的挡板（战斗中挡住玩家）
	var blocker := StaticBody2D.new()
	blocker.name = "DoorBlocker_" + side_name
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	blocker.position = rect.position + rect.size * 0.5
	blocker.add_child(_make_rect_shape(rect.size))
	# 【task-30 / `Design/22`】掩体块色 = **关卡内容层**的 `blocker` 键（按本关走）；
	# ⚠ 顺手纠正的历史遗留：这里原来写死 `Palette.ENEMY_DARK`（**敌人暗红**被当地形块色用）——
	#   第 1 关的取值仍是它（逐位不变），但第 2 关起会随该关的地形色走。
	blocker.add_child(_make_rect_visual(rect.size, Palette.stage_color(current_stage(), &"blocker")))
	walls.add_child(blocker)
	_blockers.append(blocker)

	# 开门后的触发器（玩家走进去就进下一间）
	var trigger := Area2D.new()
	trigger.name = "DoorTrigger_" + side_name
	trigger.collision_layer = 0
	trigger.collision_mask = 2          # 只关心 PlayerBody 层
	trigger.position = rect.position + rect.size * 0.5
	# 门洞比墙厚，trigger 稍微做大一点更好触发
	var t_size := Vector2(maxf(rect.size.x, DOOR_W * 0.6), maxf(rect.size.y, DOOR_W * 0.6))
	trigger.add_child(_make_rect_shape(t_size))
	# 记住门洞形状，开门时用它画光带
	trigger.set_meta("door_size", rect.size)
	# 【`D-168`】每扇门记住"自己通向哪一房"：分支房右墙有多扇门，
	# 进门时由 `_on_door_entered(body, trigger)` 读这个 meta，不再"按序号 + 1"。
	trigger.set_meta("target_room", target_room)
	trigger.body_entered.connect(_on_door_entered.bind(trigger))
	# 门关着时不检测。⚠ **必须在 `add_child()` 之前直接赋值**：`set_deferred` 会让新 Area2D
	# 带着默认 `monitoring == true` 进场景树，那一帧里"玩家还在上一间的门洞里"就会被判重叠
	# ⇒ 换房当帧连跳两间（2026-10-17 用户实机反馈的休息层 → Boss 房瞬移，根因之一）。
	trigger.monitoring = false
	walls.add_child(trigger)
	_triggers.append(trigger)

## 造一块实心地形：**只建碰撞体**，不建外观。
## 外观由 ArenaFloor 用真实地砖贴图统一平铺绘制（见 arena_floor.gd 的说明）——
## 这样"画"和"碰"彻底分开，改贴图不用碰碰撞逻辑。
func _add_solid(rect: Rect2, into: Array[Rect2]) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	into.append(rect)

	var body := StaticBody2D.new()
	body.name = "Solid"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position + rect.size * 0.5
	body.add_child(_make_rect_shape(rect.size))
	walls.add_child(body)

# ---------------------------------------------------------------- 掩体
## 掩体柱：俯视角射击必须有掩体，否则就是两边站着对射。
## 尺寸取地砖的整数倍（2~3 格 = 64/96 px，《美术规范》§13.3），位置也对齐网格。
func _build_pillars() -> Array[Rect2]:
	var pillars: Array[Rect2] = []
	# 【task-61】根数/格数/通道全部来自关卡数据；第 1 关的取值与改造前字面值相同
	# ⇒ `randi_range` 的**调用顺序与上下界都没变** ⇒ 第 1 关的掩体布局**逐位不变**。
	var count := rng.randi_range(current_level.pillar_count_min, current_level.pillar_count_max)
	# 可用格数：减去四周各 1 格走廊
	var grid_w := int((arena_size.x - WALL) / TILE) - 2
	var grid_h := int((arena_size.y - WALL) / TILE) - 2

	for i in count:
		for attempt in 20:
			var cols := rng.randi_range(current_level.pillar_size_min, current_level.pillar_size_max)
			var rows := rng.randi_range(current_level.pillar_size_min, current_level.pillar_size_max)
			var cx := rng.randi_range(2, maxi(3, grid_w - cols))
			var cy := rng.randi_range(2, maxi(3, grid_h - rows))
			var rect := Rect2(float(cx) * TILE, float(cy) * TILE,
				float(cols) * TILE, float(rows) * TILE)
			# 掩体之间留通道（第 1 关 = 3 格），否则会连成墙把房间割碎
			if _overlaps_any(rect.grow(TILE * current_level.pillar_gap_tiles), pillars):
				continue
			pillars.append(rect)
			# 【用户 2026-10-18】碰撞体 = 装饰图的**实心区**（森林），木箱/石墙主题 = 原矩形。
			# ⚠ 渲染仍用 `rect`（`_pillar_rects`）⇒ 画的位置一个像素没动，只挪了"占多大"。
			# ⚠ 必须先 `set_stage()`（`_build_room()` 已把这一步挪到 `_build_pillars()` 之前），
			#   否则 `is_forest()` 读到的是上一关的主题。
			_add_solid(_pillar_collision_rect(rect), _pillar_solids)
			_pillar_rects.append(rect)
			break
	return pillars

## 掩体的**碰撞矩形**：森林主题 = 装饰图实心区（`ArenaFloor.pillar_collision_rect()`），
## 其余主题 = 逻辑矩形本身。`floor_node` 缺失时退回逻辑矩形 —— ⛔ 绝不返回空矩形（空碰撞 = 能穿模）。
func _pillar_collision_rect(r: Rect2) -> Rect2:
	if floor_node == null:
		return r
	return floor_node.pillar_collision_rect(r)

func _overlaps_any(rect: Rect2, others: Array[Rect2]) -> bool:
	for other in others:
		if rect.intersects(other):
			return true
	return false

# ---------------------------------------------------------------- 敌人
## 【task-50 / BOSS】**Boss 房**（`Design/04-001`：Boss 是本关最后一间）。
## ⚠ **普通房公式一个字没动**（`clampi(2 + room_index / 2, 2, 8)` 是平衡常数）：
## 这里只是"**提前返回**"——到 Boss 房就**只生成 Boss、不生成杂兵**。
## 【`D-168` 2026-10-17】房图改成 7 间真分支 ⇒ Boss 从房 4 挪到**房 6**。
## ⚠ 它必须与 `Level1.get_def().boss_room_index` **相等**（`g11` 有一条钉子断言）。
## 【`D-185` 2026-10-17】6 → **8**：一局 5 个战斗关（房 0~6）+ 休息层 7 + Boss 8（9 间）。
const BOSS_ROOM_INDEX: int = 10                # 0-based ⇒ 第 11 房（`D-197` 插了小游戏/事件房）

# ---------------------------------------------------------------- 【`D-197`】小游戏房 / 事件房
## 老虎机（`Design/03 E62` 的**规格数值**，⛔ 不要改）：
##   一局最多玩 3 次；第 1/2/3 次分别押当前金币的 10% / 50% / 100%；
##   成功率 75% / 30% / 10%；成功 = **翻倍**（净 +100% 投入）。
## ⚠ 第 2/3 次的期望为负 —— 那是设计要的"越赌越大、赢面越小"，不是数错了。
const SLOT_MAX_PLAYS: int = 3
const SLOT_BET_PERCENT: Array[float] = [0.10, 0.50, 1.00]
const SLOT_SUCCESS: Array[float] = [0.75, 0.30, 0.10]
## 【`D-322`】老虎机改成"三个同图"：香蕉 ×0.5 / 樱桃 ×2 / 草莓 ×3 / 桃子 ×5 / 三个 7 ×100。
## 用户 2026-10-25：「三个香蕉=*0.5，三个樱桃=*2，三个草莓=*3，三个桃子=*5，三个7=*100」
## 每格独立均匀抽（各 20% ⇒ 三同 4%），赔率表就是唯一数值出处（⛔ UI 不再算钱）。
const SLOT_SYMBOL_COUNT: int = 5
const SLOT_MULTS: Array[float] = [0.5, 2.0, 3.0, 5.0, 100.0]
const SLOT_SYMBOL_NAMES: Array[String] = ["香蕉", "樱桃", "草莓", "桃子", "7"]
## 【`D-200` 按规格修正 `D-197` 的临时值】恶魔交易（`Design/03 03-005` · E43 / E59 / E70）：
##   代价 = **牺牲 66.6% 生命上限**（⛔ 不是"2 点"）；
##   回报 = **本局已选次数的额外三选一**（E59：额外选择，**不扣**已获属性）；
##   刷新 = **1 次免费**（E70，⛔ 不共享平时的 3 次刷新计数）；⛔ **不能用金币兜底**（E59）。
## ⚠ "只出现在精英房后"（E43）暂无法落实 —— 工程里**还没有精英房**（`STATE §58 B-1`）⇒ 现在是固定事件房。
const DEMON_HP_SACRIFICE: float = 0.666
## 【`E59` 待定项②的推荐默认】交易不能把自己交易死 ⇒ 至少留 1 点上限（已记 `Q16`）。
const DEMON_HP_FLOOR: int = 1

## 本次进小游戏房已经玩了几把（换房/新局归零）。
var _slot_plays: int = 0
## 【`D-273`】上一把老虎机的结果（界面读它来"演"，⛔ 钱仍只在本文件里扣/发）
var last_slot_result: Dictionary = {}
## 【`D-273`】老虎机界面（`SlotScreen`）：按 F 打开，Esc/离开关闭
var slot_screen: SlotScreen = null
var slot_layer: CanvasLayer = null
## 本次进事件房是否已经用过祭坛（`E59`：**一局只能触发一次**）。
var _altar_used: bool = false
## 【`D-200`】恶魔交易会话：这笔交易送出 `_demon_pending` 次额外选择；
## 期间刷新只给 1 次免费、且不能用金币兜底（E70 / E59）。
var _demon_mode: bool = false
var _demon_pending: int = 0
var _demon_refresh_used: bool = false
## 【task-49 / 组长 2026-10-09 裁决·留痕】**休息层 = 房图「列 n−1」**（`D-54`：列 n = Boss、
## 列 n−1 = 休息房）。⚠ `Design/17 §4-①` 原先"建议第 3 间"**已作废**，不要再按它实现。
## 现在是**线性 `room_index`**（房图未落地，`Design/19 §2 C-3`）⇒ 休息房**暂时没有落点**，
## 这里只记口径：房图落地后由"列号"决定，**不要**再写死一个 `REST_ROOM_INDEX` 之类的常量。
##
## 【task-49 / 组长裁决·留痕】**本轮不做"每关一套调色板"** —— 与《美术规范》§六
##「颜色只能从 `palette.gd` 取」冲突 ⇒ 关卡专属只落**已有的敌人皮肤调色映射**（`Design/14 §2.0.1`），
## 不给每关新增调色板。
## Boss 血量倍数（**自定数值 + 理由**）：杂兵基础上限约 2~3 点 ⇒ ×12 ≈ 24~36 点，
## 约等于"3 个弹匣的手枪"或"4~5 刀"，足够撑住一场单阶段 Boss 战而不用换弹两次以上。
## ⚠ 与 `Design/14 §2` 的正式数值**待设计定案**，这里只保证"显著高于杂兵"。
## 【`D-315`】用户 2026-10-25：「Boss 血量再提高一些」⇒ 12 → 16（+33%，Boss 满血 6×16 = 96）。
const BOSS_HEALTH_MULT: int = 16
## 【`D-204` / `Design/04` 04-001 **D2**】**精英档位**：每 5 个房间 1 只（房号 0 与 Boss 房不算）。
## 数值 = 用户 2026-10-19 拍板的推荐值（`Q18`）：血量 ×2.5、伤害 ×1.3。
## ⚠ 精英是"同一只杂兵 + 倍率 + 金染色/光环"，**不是新敌型**（体型暂与杂兵相同，见 `D-204`）。
const ELITE_ROOM_EVERY: int = 5
const ELITE_HP_MULT: float = 2.5
const ELITE_DAMAGE_MULT: float = 1.3
## 【`D-260`】精英**词条**：精英房每次只带一条，让精英房不再千篇一律。
## 0 狂怒（更快更狠）/ 1 铁甲（更肉 + 减伤）/ 2 疾风（极快出手）。
const ELITE_TRAIT_NAMES: Array[String] = ["狂怒", "铁甲", "疾风"]
## 【`D-221`】用户 2026-10-20：「恶魔房是概率出现而非必定出现」。
## 每个大关进关时掷一次；没掷到就把恶魔房从房间图里**整条边跳过**（房 5 → 房 7），
## 房号/boss 号/编成一律不动 —— 因为跳的是边不是节点，`_build_room_waves()` 的槽位求和不受影响。
## ⚠ 设计只写了"只在精英房之后"，没给概率 ⇒ 0.35 是我拍的（`Q30`）。
const DEMON_ROOM_CHANCE: float = 0.35

## 【`Design/19 §3.4 #1`：敌人出场 = **关卡名单 + 敌型注册表**】
## ① 数量公式**一位没动**（`#7` 留下一轮）：`count` / `ranged_count` 与改前逐字相同；
## ② 变的只有"第 i 个出**哪一型**"：
##    · `count - ranged_count` 个近战外壳的型、`ranged_count` 个远程外壳的型；
##    · 名单（`enemy_roster`，第 1 关默认 = `LEVEL1_ENEMY_ROSTER`）按 `scene_key` 点名，
##      同类**轮转**（`i % size`）；
##    · 场景由注册表解析（`enemy_scene_for_type()`）⇒ 这里**不再出现任何**
##      `ENEMY_MELEE`/`ENEMY_RANGED` 字面量、也没有 `is_ranged` 二选一。
## ③ 名单里某一类**一个型都没有**时，那一类**一个也不出**（池子为空就跳过）——
##    这不是"少刷怪"，而是"名单说了没这类"；结构上不可能因为缺型而回退到另一类
##    （`tests::_test_enemy_type_registry_and_roster()` 用"两型同属一个外壳"的名单
##     钉住这一点：旧二选一实现**必然**产出至少一只另一类 ⇒ 旧实现必红）。
func _spawn_enemies(pillars: Array[Rect2]) -> void:
	# 【task-78 / `Design/27 §1.3`】**非战斗房一只都不许刷** —— 休息层走
	# `_build_rest_room()`（它根本不调本函数），这里是**第二道闸门**：将来若有人把
	# `_spawn_enemies()` 接回统一路径，休息层也不会冒出怪（`enemies_alive` 必须恒 0）。
	if RoomType.is_safe(current_level.room_kind(room_index)):
		enemies_alive = 0
		return
	# 【task-61】Boss 房序号来自关卡数据（第 1 关 = 4，与 `BOSS_ROOM_INDEX` 同值；
	# 常量保留作历史字面值锚，`g09` 的 `BOSS_ROOM_INDEX == 4` 与 `g11` 的深比较一起钉住）。
	if in_boss_room():
		# 【`Design/20 §1.4`】Boss 房**不参与波次**：不预置、不铺时间线，
		# 照旧只调 `_spawn_boss()`（它的 `enemies_alive += 1` **保留** ⇒ 开门链路不变）。
		_spawn_boss(pillars)
		return

	# ① 铺本房时间线（整关累加器逐槽分配）
	_room_waves = _build_room_waves(room_index)
	_wave_index = -1
	_wave_pending = false
	_wave_gap_left = 0.0
	wave_enemies_alive = 0

	# ② ⭐ **进房预置 `enemies_alive` = 整房总数**（含尚未生成的后备波）——
	#    这是 `Design/20 §1.4` 的核心：开门判据 `enemies_alive == 0` **一个字都不用改**。
	#    ⚠⚠ **绝不能**再在 `_spawn_enemy()` 里 `+= 1`（预置 + 每只加 = **双计**，
	#    这正是本任务"最可能的 bug"）⇒ `_spawn_enemy()` 现在只动 `wave_enemies_alive`。
	enemies_alive = _room_total_count()

	# ③ 生成第 1 波
	_spawn_wave()
	_update_wave_hud()

## 本房**整房总数** = 波数 × 每波数量（`Design/20 §1.2` ⇒ 第 1 关 = 4/4/9/9）。
func _room_total_count() -> int:
	var total := 0
	for wave: Array in _room_waves:
		total += wave.size()
	return total

## 【task-6 / `Design/20 §1.6`】铺本房**逐波逐槽**的敌型时间线（`Array[Array]`）。
##
## 【算法（照规格，不自己拍）】
##   1. 槽位总数 = `wave_count × wave_size`；**特种槽先占位**（祭祀 = 该房最后一波的**最后一个槽**）；
##   2. 其余槽按"房内波 1→M、波内槽 1→size"的顺序，用**累加器**逐槽铺：
##      · 远/近：`err += 0.4`，`>= 1.0` ⇒ 远程、`-= 1.0`，否则近战；
##      · 法/射：只对"已判定为远程"的槽 `err += 0.3`，`>= 1.0` ⇒ 法师、`-= 1.0`，否则射手；
##   3. **累加器跨房保留**（`_comp_*` 是实例状态）⇒ 这就是"整关累计"的落地方式。
##
## 【为什么"整关累计"必须这样落】每波只有 2~3 只，**每波各自取整会系统性偏向远程**
##（2 只 × 0.6 = 1.2 ⇒ 只能 1:1；3 只 ⇒ 1.8 ⇒ 2:1）⇒ 与用户 6:4 的口径矛盾
##（`Design/20 §1.6` 的机械理由）。
##
## ⚠⚠【实现注记：规格的"累加器"与规格的"名额公式"**在法师这一档上不自洽**】
##   ⚠【`task-78` 迁移注】下面这一段的**数字是"迁移前 26 槽"的口径留档**（房 0~3 = 4/4/9/9）；
##     迁移后（战斗房 0~2 = 4/4/9 = 17 槽）同一处变成 `floor(6 × 0.3) = 1` 对累加器的 2 ——
##     **矛盾的性质与结论完全不变**（仍以"名额公式"为准）。
##   规格 §1.6 第 5 步钉死 **`mage_total = floor(ranged_total × 0.3)`**（第 1 关 ⇒ `floor(9×0.3) = 2`），
##   但同一节给的**累加器**（`err += 0.3`，`>= 1.0` ⇒ 法师）在**前 9 个远程槽**上会触发 **3 次**
##   （落在第 3 / 6 / 9 个远程槽）⇒ 得到 **法师 3 / 射手 6**，与"2/7"矛盾。
##   ⇒ **本实现以"名额公式 + §2 的样例表"为准**（`法师 2 / 射手 7`：样例表里房3=法师1/射手2、
##     房4=法师1/射手2 ⇒ 合计正是 2/7），做法是**按排名均匀铺**：
##     `floor((r+1) × mage_total / ranged_total) > floor(r × mage_total / ranged_total)` ⇒
##     恰好铺出 `mage_total` 个法师，落点 = 第 3 / 7 个远程槽 ⇒ **与样例表逐槽一致**。
##   （远/近那一档没有这个矛盾：`floor(24 × 0.4) = 9` 与累加器在前 24 槽上的结果都是 9。）
##   ⚠ 这条**已写进交付报告**交设计/组长裁决；要改回去只需把法师那一段换回累加器。
## 【task-6 / `Design/20 §1.6`】铺本房**逐波逐槽**的敌型时间线（`Array[Array]`）。
##
## 【实现形状（**整关一次性铺好、再按房切片**）】—— 试过"按房逐段铺"的三种写法都因为
## "每房局部取整"而漂（实测：法师 3 只 / 战士 14 只、16/6、15/8/1 三次不同的错），
## 所以这里**只留一条算法**：先铺**整关**（战斗房 `[0,1,2]`、共 7 波 17 槽）的槽序列，
## 再按 `room_index` 切出本房那一段。好处：
##   · 名额只取整**一次**（不会逐房漂）· 纯函数、**幂等**（反复 `_build_room()` 同房结果不变）
##   · 祭祀槽在整关序列里就是"房 2 的最后一个槽"，切出来天然落在该房最后一波最后一槽。
##
## 【名额（`Design/20 §1.6` 第 4/5 步）】⭐【`task-78` / `D-158` 迁移后的真值】
##   非特槽 `N = 17 − 1 = 16` ⇒ 远 `floor(16 × 0.4) = 6`（余数给近战 ⇒ **近 10**）；
##   远程 6 ⇒ 法 `floor(6 × 0.3) = 1`（余数给射手 ⇒ **射 5**）；祭祀 **1** ⇒ **逐型 10 / 5 / 1 / 1 = 17**
##   （与 `Design/27 §1.4` 的"必须钉住不许漂"逐字一致）。
##   ⚠ 迁移前（4 个普通房）是 `N = 26 − 2 = 24` ⇒ 远 9 / 近 15、法 2 / 射 7、祭祀 2 = **26**。
##
## ⚠⚠【与规格的一处**已知偏差**，已列进交付报告交裁决】规格 §1.6 同时给了"名额公式"和
##   一个"法师累加器（`err += 0.3`）"，但**两者不自洽**：累加器在前 9 个远程槽上会触发 **3 次**，
##   而名额公式是 **2**。本实现**以名额公式为准**（它是用户 3:7 口径的机械表达，且 §2 的
##   汇总表 `法师 2 / 射手 7` 与它一致）⇒ 逐槽落点与 §2 的明细样例表会在**法师那一格**上不同
##  （本实现落在排名靠后的远程槽），**逐型总数完全一致**。
## 【`D-283`】房图关卡的一份自包含波次：每间房自己按列铺，不从"整关累加器"里切片。
func _build_graph_room_waves(room_index_value: int) -> Array:
	var waves: Array = []
	if current_level == null:
		return waves
	var col := current_level.column_of_node(room_index_value)
	var count := _graph_wave_count(room_index_value)
	var size := wave_size_for(room_index_value)
	var special_type := _pick_roster_by_role(EnemyTypeData.ROLE_SPECIAL, 0)
	var archer_type := _pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 0)
	var mage_type := _pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 1)
	var melee_type := _pick_roster_by_role(EnemyTypeData.ROLE_MELEE, 0)
	var total := count * size
	var special_at := -1
	if not special_type.is_empty() and col >= 2:
		special_at = total - 1
	var non_special := total - (1 if special_at >= 0 else 0)
	var ranged_total := int(floor(float(non_special) * COMPOSE_RANGED_RATIO))
	var mage_total := int(floor(float(ranged_total) * COMPOSE_MAGE_RATIO))
	var rank := 0
	var mage_rank := 0
	var idx := 0
	for k in count:
		var wave: Array[StringName] = []
		for slot in size:
			if idx == special_at:
				wave.append(special_type)
			else:
				@warning_ignore("integer_division")
				var is_ranged: bool = ((rank + 1) * ranged_total) / maxi(non_special, 1) > (rank * ranged_total) / maxi(non_special, 1)
				rank += 1
				if not is_ranged:
					wave.append(melee_type)
				else:
					@warning_ignore("integer_division")
					var mb: int = (mage_rank * mage_total) / maxi(ranged_total, 1)
					@warning_ignore("integer_division")
					var ma: int = ((mage_rank + 1) * mage_total) / maxi(ranged_total, 1)
					mage_rank += 1
					wave.append(mage_type if ma > mb else archer_type)
			idx += 1
		waves.append(wave)
	return waves

func _build_room_waves(room_index_value: int) -> Array:
	if current_level != null and current_level.is_graph_level():
		return _build_graph_room_waves(room_index_value)
	var level := _build_level_waves()
	var waves: Array = []
	var start := 0
	# 【`D-217`】⚠ 起点只能数**战斗房**：`_build_level_waves()` 的波序列里没有小游戏 / 事件 /
	# 休息房的位置，而 `wave_count_for()` 对它们返回 1（`maxi(1, 0)`）⇒ 以前按"0 到 room-1
	# 全部房号"累加，会把恶魔房那个假波算进去，第 7 间战斗房只切到 2 波（6 槽）、总槽数掉到 48。
	for ri: int in current_level.combat_room_indices():
		if ri >= room_index_value:
			break
		start += wave_count_for(ri)
	var count := wave_count_for(room_index_value)
	for k in count:
		if start + k < level.size():
			waves.append((level[start + k] as Array).duplicate())
	return waves

## 铺**整个第 1 关**的波序列（`Array[Array]`：每个元素 = 一波的型 id 列表，按房 0→3、波 1→M 排）。
## 纯函数、无副作用 ⇒ 每次调用结果逐位相同（这正是"反复 `_build_room()` 不漂"的保证）。
func _build_level_waves() -> Array:
	var special_type := _pick_roster_by_role(EnemyTypeData.ROLE_SPECIAL, 0)
	var archer_type := _pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 0)
	var mage_type := _pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 1)
	var melee_type := _pick_roster_by_role(EnemyTypeData.ROLE_MELEE, 0)

	# ① 先按"战斗房 0→2、波 1→M、槽 1→size"排出**全部槽**（先都留空）
	# ⚠【`task-78` / `D-158`】原来写死的 `for ri in 4`（4 个普通房 = 10 波 26 槽）改成
	#   **按数据里的战斗房**（`LevelDef.combat_room_indices()`：第 1 关 = `[0,1,2]` ⇒ 7 波 17 槽）。
	#   ⚠ 5 间布局里 `room_index == 3` 是休息层、`4` 是 Boss 房，**两者都不出普通波**。
	var combat_rooms: Array[int] = current_level.combat_room_indices()
	var waves: Array = []
	for ri: int in combat_rooms:
		for w in wave_count_for(ri):
			var slots: Array[StringName] = []
			for i in wave_size_for(ri):
				slots.append(&"")
			waves.append(slots)

	# ② 特种槽（祭祀）占位：**战斗房序号 ≥ `SHAMAN_FIRST_ROOM_INDEX`（= 2）的最后一个槽**
	#   ⇒ 第 1 关只有房 2 有祭祀（改前是房 2 / 房 3 各一只）
	var special_slots: Array[Vector2i] = [Vector2i(-1, -1)]
	var flat_index := 0
	var room_start: Dictionary = {}
	for ri: int in combat_rooms:
		room_start[ri] = flat_index
		flat_index += wave_count_for(ri)
	var total_non_special := _level_non_special_total()
	var ranged_total := int(floor(float(total_non_special) * COMPOSE_RANGED_RATIO))
	var mage_total := int(floor(float(ranged_total) * COMPOSE_MAGE_RATIO))
	special_slots.clear()
	for ri: int in combat_rooms:
		if special_type.is_empty() or ri < SHAMAN_FIRST_ROOM_INDEX:
			continue
		var wi: int = int(room_start[ri]) + wave_count_for(ri) - 1
		special_slots.append(Vector2i(wi, wave_size_for(ri) - 1))

	# ③ 逐槽铺"远/近"与"法/射"（**整关累计**：rank 与法师序号都跨房、不重置）
	# ⚠⚠【浮点教训 —— 2026-10-17 `g09 §20-5` 实跑红过一次，别再写回浮点累加器】
	#   原来"法/射"是**浮点累加器**：`mage_err += float(mage_total) / float(ranged_total)`，
	#   再 `if mage_err >= 1.0`。旧布局（9 远程 / 2 法师）侥幸凑出 2 只；`D-158` 迁成 3 战斗房后
	#   是 **6 远程 / 1 法师** ⇒ `1.0/6.0` 累加 6 次 = **0.9999999999999999 < 1.0** ⇒
	#   **一只法师都不出**（实得 `{warrior: 10, archer: 6, mage: 0}`；`Design/27 §1.4` 要的是 10/5/1/1）。
	#   ⇒ 两条都改成**整数 Bresenham**（零浮点误差）：远程槽序号 `mage_rank` 从 0 起，
	#   `(k × mage_total) / ranged_total` 跨过整数边界的那一槽就是法师 ⇒ **恰好 `mage_total` 只**。
	#   同理"远/近"也用整数比较（`floor(float…)` 在整边界上会抖）。
	var rank := 0
	var mage_rank := 0
	for wi in waves.size():
		var wave: Array = waves[wi]
		for si in wave.size():
			var is_special := false
			for sp: Vector2i in special_slots:
				if sp.x == wi and sp.y == si:
					is_special = true
			if is_special:
				wave[si] = special_type
				continue
			# 远/近：按**全关排名**均匀铺 ⇒ 恰好 `ranged_total` 个远程（余数给近战）
			@warning_ignore("integer_division")
			var is_ranged: bool = ((rank + 1) * ranged_total) / maxi(total_non_special, 1) > (rank * ranged_total) / maxi(total_non_special, 1)
			rank += 1
			if not is_ranged:
				wave[si] = melee_type if not melee_type.is_empty() else &""
				continue
			# 法/射：整数累加器（只对**远程槽**推进）⇒ 恰好 `mage_total` 个法师（余数给射手）
			@warning_ignore("integer_division")
			var mage_before: int = (mage_rank * mage_total) / maxi(ranged_total, 1)
			@warning_ignore("integer_division")
			var mage_after: int = ((mage_rank + 1) * mage_total) / maxi(ranged_total, 1)
			mage_rank += 1
			if mage_after > mage_before:
				wave[si] = mage_type if not mage_type.is_empty() else archer_type
			else:
				wave[si] = archer_type if not archer_type.is_empty() else mage_type
	return waves

## 第 1 关**整关非特槽总数**（= Σ 各战斗房 `wave_count × wave_size` − 祭祀槽数）。
## 它是"名额公式"的分母（`Design/20 §1.6` 第 3 步）。
## ⚠ 【`task-78` / `D-158`】分母要跟**战斗房的数量**走（改前是"遍历 4 个普通房"的硬编码）：
##   第 1 关 = 战斗房 `[0,1,2]` ⇒ `4 + 4 + 9 = 17` 槽、祭祀只占 1 个（房 2）⇒ **非特槽 16**。
##   ⛔ 那个 `-= 2` 是**旧布局**（房 2 / 房 3 各一只祭祀）的常数 —— 现在按"实际有几个房
##   满足 `ri >= SHAMAN_FIRST_ROOM_INDEX`"数出来，改布局时它自动跟。
func _level_non_special_total() -> int:
	var total := 0
	var special_count := 0
	var has_special := not _pick_roster_by_role(EnemyTypeData.ROLE_SPECIAL, 0).is_empty()
	for ri: int in current_level.combat_room_indices():
		total += wave_count_for(ri) * wave_size_for(ri)
		if has_special and ri >= SHAMAN_FIRST_ROOM_INDEX:
			special_count += 1     # 该房最后一个槽被祭祀占掉（`SHAMAN_FIRST_ROOM_INDEX` 起每房 ≤1）
	return total - special_count

## 从名单里按**编成类别**（`role`）取第 `i` 个型（超出则 `&""` ⇒ 该槽不出怪）。
## ⛔ **只读 `role`，不读 `scene_key`** —— `shaman.scene == "ranged"` 但 `role == "special"`，
## 按外壳取会把祭祀算进远程名额（`Design/20 §1.0` 的唯一差异点）。
## ⛔ 也不在本函数写敌型名字的 `if`：谁是近战/远程/特种**完全来自数据**。
func _pick_roster_by_role(role: String, i: int) -> StringName:
	var pool: Array[StringName] = []
	for type_id in enemy_roster:
		if EnemyTypeData.role_of(type_id) == role:
			pool.append(type_id)
	if pool.is_empty():
		return &""
	return pool[i % pool.size()]

## 生成**当前 `_wave_index + 1` 波**（自增后生成；越界则什么都不做）。
## 【幂等】延迟到点/外部调用都用它 ⇒ 必须能安全重复调用（`_wave_index` 越界即返回）。
func _spawn_wave() -> void:
	if _wave_pending:
		# 一次性锁：延迟期不允许再排/再生成（防同一次清空排两次，`Design/20 §1.3`）
		return
	_wave_index += 1
	if _wave_index >= _room_waves.size():
		return
	var wave: Array = _room_waves[_wave_index]
	wave_enemies_alive = 0
	# 【`D-204`】本房要不要出精英：只在**第一个真正刷出来的敌人**头上打标记（一房至多 1 只）。
	var want_elite := _is_elite_room() and not _elite_spawned
	for k in wave.size():
		var type_id: StringName = wave[k]
		if type_id == &"":
			continue
		var scene := enemy_scene_for_type(type_id)
		if scene == null:
			continue
		# 生成位置沿用既有 `_pick_spawn_position()`（只刷右半边、避开柱子）⇒ 不需要为波次新增入场动画
		# 【task-28】`k` = 本波**槽位序号** ⇒ 入场错峰（第 k 只在第 k × 200ms 起飞）
		_spawn_enemy(scene, pillars, _roster_variant(type_id, k), k, Vector2.INF, false, want_elite)
		want_elite = false
	_update_wave_hud()

## 排下一波（`Design/20 §1.3`）：**当前波清空 + 还有后备波** ⇒ 延迟 `WAVE_GAP` 后生成。
## ⚠ **一次性锁**（`_wave_pending`）：同一次清空**不许排两次**（否则会多刷一波，直接破坏编成总数）。
## ⚠ 延迟期 `_doors_open` **保持 false**（门不开）—— 这里不动任何门状态即可。
func _schedule_next_wave() -> void:
	if _wave_pending:
		return
	if _wave_index + 1 >= _room_waves.size():
		return                     # 没有后备波 ⇒ 不排（最后一波清完就走既有开门链路）
	_wave_pending = true
	_wave_gap_left = WAVE_GAP
	# 【task-23 / `Design/18 §7.1-2】波次提示音（`wave`）。
	# ⚠⚠ **只在"非最后一波"响**（`Design/18 §7.4` ⑩ 的规格分工）：走到这里必然还有后备波
	#（上面那句 `if _wave_index + 1 >= _room_waves.size(): return` 已经挡住最后一波）
	# ⇒ 最后一波清完**只响 `room_clear`**（`_open_doors()`）。两者的"一紧张一放松"是刻意反向的。
	Sfx.play(&"wave")

## HUD 波次提示（`Design/20 §1.3`：进入每一波时 `"第 N / M 波"`）。
## ⚠ **只在还有后备波时提示**：最后一波的收尾照旧用既有文案 `"房间清空！走进任意一道门"`，
## 不改（`Design/20 §1.3`）。
func _update_wave_hud() -> void:
	var total := _room_waves.size()
	if total <= 0:
		return
	var current := _wave_index + 1
	if current < total:
		hud.show_message("第 %d / %d 波" % [current, total], 1.0)

## 该型这一只怪用哪一族皮肤（`i % skins.size()`；型/皮肤都来自 `EnemyTypeData`）。
## ⚠ 皮肤**只影响视觉**（方向层贴图），不影响数值/判定/行为。
func _roster_variant(type_id: StringName, i: int) -> StringName:
	if type_id == &"":
		return &""
	var skins := EnemyTypeData.skins_for(type_id)
	if skins.is_empty():
		return &""
	return EnemyTypeData.variant_id(type_id, skins[i % skins.size()])

## 【task-50】**Boss 生成**：哥布林王（96px / 单阶段 / 冲撞）。
## ⚠ **外壳来自注册表**（`BOSS_TYPE_ID` → `enemy_scene_for_type()`），**不再**吃
## `ENEMY_MELEE` 那个裸常量（`Design/19 §3.4` 第 1/2 行的"硬编码 2 种"）；
## 换 Boss / 换关只改 `BOSS_TYPE_ID` + 注册表，**本函数一行不用动**。
## ⚠ 用的外壳仍是近战外壳（`scenes/enemy_melee.tscn`）：它的"突刺"（`lunge_speed`）就是 `charge` 的
## 基础威胁动作，`EnemyBoss` 只覆写 `_can_attack` / `_tick_attack` 来换技能表。
## ✅ **专属 Boss 脚本已于 `task-75` 落地**（`scripts/actors/enemy_boss.gd`，见 `BOSS_SCRIPT`）：
##    冲撞+撞飞眩晕 / 召唤 6 只 / 丢刀-捡刀 / 半血强度档2，规格 = `Design/04-002 v2`；
##    Boss 死即结算 = `Design/04-003`（**Boss 房不再走 `_open_doors()`**）。
## ⚠ `dir_frame_w = 96`：Boss 素材是 **96px 单帧**（与杂兵的 48 不同）—— 方向层按它算帧数。
## ⚠ 素材未到 ⇒ `_dir_sprite` 不可见、`Body` 继续画（已有的优雅回退，不会崩）。
func _spawn_boss(pillars: Array[Rect2]) -> void:
	var boss_scene := enemy_scene_for_type(boss_type_id)
	if boss_scene == null:
		# 【防御】注册表里没有这个 Boss 外壳 ⇒ **宁可不刷**也不要随便换个外壳顶替
		#（"消失的 Boss"会在测试里立刻显形；"错外壳的 Boss"会静默地打错仗）。
		return
	var e := boss_scene.instantiate() as EnemyBase
	if e == null:
		return
	# 【task-75】换脚本 = 换 Boss 行为（**全工程唯一接线点**）。
	# ⚠ 位置三条理由，缺一条就是"改了但没生效"：
	#   ① 必须在 `add_child()` **之前** —— 之后换脚本的话 `_ready()` 已经以 `EnemyMelee` 跑完了
	#      （`attack_hitbox` 的伤害/击退/眩晕入口全没接上，而且不报错）；
	#   ② 必须在 `instantiate()` 之后、且在本函数所有赋值**之前** —— `set_script()` 会按新脚本
	#      重建脚本实例，先换再赋值才不会被重建这一下覆盖掉；
	#   ③ 与 `variant_id` 是同一条不变式（`D-107`：`_ready()` 里按 `variant_id` 套 r=48 受击框
	#      ⇒ 也必须早于 `add_child()`）。
	# 【`D-215`】按关卡数据选 Boss 脚本：`desert_reaper` 用自己的招式表，其余仍是哥布林王。
	# 位置不变式同上（必须在 `add_child()` 与所有赋值之前）。
	var boss_script_res: GDScript = REAPER_SCRIPT if boss_type_id == &"desert_reaper" else BOSS_SCRIPT
	e.set_script(boss_script_res)
	# 【task-75 段2】召唤接线（**全工程唯一接线点**）：Boss 到点发 `summon_requested`，由本函数
	# 注册的 `_on_boss_summon_requested()` 走 `_spawn_enemy()` 把 6 只落到固定方位槽上
	#（硬约束①"召唤**必须**走 `_spawn_enemy()`" ⇒ 半径 / 入场弧 / `enemies_alive` 计数三项全部共用）。
	# ⚠ `as EnemyBoss` 这个向下转型可靠：脚本刚被 `set_script()` 换成 `EnemyBoss`
	#（`tests/groups/g13_boss.gd` 用 `boss is EnemyBoss` + `get_script() == BOSS_SCRIPT` 钉住）。
	var boss_script := e as EnemyBoss
	if boss_script != null:
		boss_script.summon_requested.connect(_on_boss_summon_requested.bind(boss_script))
		# 【段4 / `§2-F` 表现】进入强度档2 的那一帧震屏 —— 与召唤同一条"信号 → 宿主执行"的接线
		# 方式（染红由 Boss 自己 `set_tint`，⛔ 不走信号：那一条没有跨脚本的状态要读）。
		boss_script.enrage_started.connect(_on_boss_enraged)
	e.variant_id = EnemyTypeData.variant_id(boss_type_id, BOSS_SKIN)
	e.dir_frame_w = 96
	# 【`D-215`】节点名保留第 1 关的 `BossGoblinKing`（`g09` 两条老用例按这个名字数 Boss），
	# 其余 Boss 用通用名 —— ⚠ 名字只影响可读性，判型仍走 `is_boss_type()`（数据判定）。
	e.name = "BossGoblinKing" if boss_type_id == BOSS_TYPE_ID else "Boss"
	e.move_speed *= 0.9                       # 体型大 ⇒ 略慢（玩家有反应时间）
	e.set_meta("health_bonus", room_index / 3)
	entities.add_child(e)
	# ⚠ **血量必须在 `add_child()` 之后改**（`_ready()` 里才把上限从场景读进来）；
	# `EnemyBase` **没有** `max_health_multiplier` 这类字段 —— 我第一版就写错了（会运行时炸）
	#（与 task-34 那次 `muzzle_offset` 同一类坑：**别给不存在的字段赋值**）。
	e.health.max_health *= BOSS_HEALTH_MULT
	e.health.reset()                          # 按新上限回满
	# 【用户实机反馈 / `Design/04:60` "专用 UI（血条）"】Boss 出生即显示屏幕上方独立血条。
	# ⚠ 传的是**同一个 `Health` 实例**（HUD 只读，不复制血量）⇒ 后续掉血自动同步；
	#   `health` 是 `EnemyBase` 的成员（`reset()` 之后取才拿到最终上限）。
	if e.health != null:
		hud.show_boss_bar(e.health)
	# 【task-42 / `Design/26 §4`】**Boss 上抛降档（零新字段）**：`VisualHeight.launch_v0`
	# 本来就是 per-instance `@export` ⇒ 单独设 **200**（普通敌人 / 玩家保持 300）。
	# 效果：峰值 = `(200 p)² / 1800 = 22.2 p²` ⇒ 最重一击（`p = 1.18`）**30.9px**（普通怪同击 69.6px）
	# ⇒ "Boss 明显更沉"。⛔ **不为 Boss 再动 `z_max`**（它是全局单值 96）。
	# ⚠ 横向击退**不受此影响**（Boss 的 `knockback_velocity` 仍是 135 × p）⇒ 若用户觉得 Boss 被推太远，
	#   那是另一条（`knockback_velocity`），见规格 §4 的 ⬜。
	if e.visual_height != null:
		e.visual_height.launch_v0 = 200.0
	e.global_position = Vector2(arena_size.x * 0.5, arena_size.y * 0.28)
	# 【task-19 / `D-113`④a】**必须 `.bind(e)`**（与 `_spawn_enemy()` 同款）：
	# `_on_enemy_died(enemy)` 靠这个参数判"Boss 走 ELITE、普通怪走 NORMAL"。
	# ⚠ 不 bind 时收到 `null` ⇒ 连 `drop_loot()` 都不会调用（Boss **什么都不掉**），
	# 于是 ELITE 那条分支在真实链路里**永远走不到**（"改了但没人用"= 假通过）。
	e.died.connect(_on_enemy_died.bind(e))
	enemies_alive += 1
	# 【task-28 / `Design/24` 点 7】Boss **同一套入场参数**（`task-42` 后：峰值 80.2 / 844 ms，
	# **无错峰**：只有 1 只）。⚠ Boss 的**击退**已按 `Design/26 §4` 降到 `launch_v0 = 200`（上面），
	# 但**入场弧用的仍是全局 `ENTRY_LAUNCH_V0 = 380`** ⇒ 入场与击退是两条独立的通路。
	e.begin_entry(EnemyBase.entry_offset_for(e.global_position, arena_size), 0.0)

# ---------------------------------------------------------------- 【task-75 段2】Boss 召唤
## Boss 召唤的 **6 个固定方位槽**（`§2-C`"6 个固定方位"；`Design/24`：必须**逐只落在房内**）。
##
## 口径：以**房间中心**为圆心、`min(边长) × 0.30` 为半径做**六等分**（0°/60°/…/300°，y 轴向下
## ⇒ 东 / 东南 / 西南 / 西 / 西北 / 东北），再对掩体做一次"同方向、半径内缩/外扩"避让。
##
## ⚠ 三个理由（都是有意的，不是随手取的数）：
##   ① **确定性**：不掷随机数 ⇒ 录像/测试可复现；也**不抢** `_pick_spawn_position()` 那 30 次尝试的
##      `rng` 调用序（抢了会让普通房的落点序列整体平移 = 静默改了别人的行为）。
##   ② **严格不等式天然成立**：半径 = `0.30 × min(宽,高)` ⇒ 距最近墙 = `0.20 × min(宽,高)`
##      （第 1 关 = 0.20 × 544 = **108.8 px** > `WALL` 64）⇒ 6 个点**全部**在房内，⛔ 不需要事后夹取
##      （夹取会让"落点算对了吗"这条断言失去鉴别力）。
##   ③ **与 Boss 当前位置无关**：它在冲撞中到处跑（还带 `launch` 上抛），跟着它算方向必然把
##      某些点甩进墙里。
## ⚠ 掩体避让只在**三个半径档**里找（`r` / `1.15r` / `0.85r`），都还是 ≤ `0.345 × min` ⇒ 仍在房内；
##   三档全被掩体罩住时**保留基准点**（宁可和柱子重叠一下，⛔ 绝不外推 —— 外推会出房）。
func boss_minion_slots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var center := arena_size * 0.5
	var base_radius := minf(arena_size.x, arena_size.y) * 0.30
	var radius_steps: Array[float] = [1.0, 1.15, 0.85]
	for i in EnemyBoss.MINION_TOTAL:
		var dir := Vector2.RIGHT.rotated(TAU * float(i) / float(EnemyBoss.MINION_TOTAL))
		var p := center + dir * base_radius
		for step in radius_steps:
			var candidate := center + dir * (base_radius * step)
			if not _point_blocked_by_pillars(candidate):
				p = candidate
				break
		out.append(p)
	return out

func _point_blocked_by_pillars(p: Vector2) -> bool:
	for rect in pillars:
		if rect.grow(30.0).has_point(p):
			return true
	return false

## Boss 到点要召唤 ⇒ 走**同一条生成路径**（硬约束①）把 6 只落到固定槽上。
## 编成 = 3 `mage_yellow` + 3 `warrior_yellow`（`§2-C`），**交错**摆（相邻槽不同型 ⇒ 视觉上不糊成一片）。
## ⚠ `entry_index = i` ⇒ 入场错峰 `i × ENTRY_STAGGER`（0.2 s），与普通房同一条口径。
## 【用户口径 2026-10-17】「Boss 应该是半血之后召唤这么多小怪，半血之前只召唤三个弓箭手」
##   ⇒ **血量 > 50%**：3 只**弓箭手**；**血量 ≤ 50%**：原编成 6 只（3 法师 + 3 近战）。
##   ⚠ 判的是**当前血量比例**（不是"曾经掉到过 50%"）⇒ 回血（理论上没有）不会退回弱编成。
const BOSS_SUMMON_EARLY_COUNT: int = 3
const BOSS_SUMMON_EARLY_TYPE: StringName = &"archer"

func _on_boss_summon_requested(boss: EnemyBoss = null) -> void:
	var slots := boss_minion_slots()
	if slots.is_empty():
		return
	var half := false
	if boss != null and is_instance_valid(boss) and boss.health != null:
		half = boss.health.current_health <= boss.health.max_health * 0.5
	if not half:
		# 半血之前：只放 3 个弓箭手（固定方位槽按顺序取前 3 个）
		for i in mini(slots.size(), BOSS_SUMMON_EARLY_COUNT):
			var early_scene := enemy_scene_for_type(BOSS_SUMMON_EARLY_TYPE)
			if early_scene == null:
				continue
			var early_variant := EnemyTypeData.variant_id(BOSS_SUMMON_EARLY_TYPE, &"yellow")
			_spawn_enemy(early_scene, pillars, early_variant, i, slots[i], true)
		return
	for i in mini(slots.size(), EnemyBoss.MINION_TOTAL):
		var type_id: StringName = &"mage" if i % 2 == 0 else &"warrior"
		var scene := enemy_scene_for_type(type_id)
		if scene == null:
			continue
		var variant := EnemyTypeData.variant_id(type_id, &"yellow")
		_spawn_enemy(scene, pillars, variant, i, slots[i], true)

## 【task-75 段2 / `04-003 ④`】Boss 死亡 ⇒ 场上召唤物**整批消失**：① 结算界面背后还有法师在打
## 玩家是荒谬的；② 避免"Boss 已死但玩家在这 1.2 s 里被召唤物打死"⇒ 两条 `_finish_run()` 竞争。
## ⚠ 它们**不逐个走 `_on_enemy_died()`** ⇒ 这里必须把占用的 `enemies_alive` **同步扣回**，
##   否则 `enemies_alive > 0` 会命中"再来一波"分支（在 Boss 房里铺普通波次）。
func _disappear_boss_minions() -> void:
	var gone := 0
	for node in get_tree().get_nodes_in_group(EnemyBoss.MINION_GROUP):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			gone += 1
			node.queue_free()
	if gone > 0:
		enemies_alive = maxi(0, enemies_alive - gone)

## 【`Design/19 §3.4 #1/#3`】`variant`（`<type>_<skin>`）由**敌人名单 × 敌型皮肤表**推导，
## 不是写死的字符串 ⇒ "哪个型出场、用哪族皮肤"两件事都能在数据层回答（方向层据此取图）。
## ⚠ **皮肤只影响视觉**：数值 / 判定 / 行为一位不动（与 `_spawn_dev_goblins()` 同一条口径）。
##
## 【task-28 / `Design/24`】`entry_index` = 本波**槽位序号**（从 0 起）⇒ 入场错峰
## `entry_index × ENTRY_STAGGER`。⚠ 槽位顺序 = `Design/20 §2` 的清单顺序 ⇒ **可复现**。
## 【task-75 段2】两个**可选**参数把"召唤"并进同一条路径（硬约束①），而不是另开一条生成入口：
##   · `at_position`（默认 `Vector2.INF` = 未指定）⇒ 用**给定落点**（Boss 的 6 个固定方位槽）；
##   · `is_summon` ⇒ 加 `boss_minion` 组、逐只 `enemies_alive += 1`（⛔ 一个都不动 `wave_enemies_alive`）。
## ⚠ 返回值 = 生成的敌人（供 Boss 侧接线与测试取证）；既有调用点按语句调用，一字未改。
func _spawn_enemy(scene: PackedScene, pillars: Array[Rect2], variant: StringName = &"",
		entry_index: int = 0, at_position: Vector2 = Vector2.INF,
		is_summon: bool = false, elite: bool = false) -> EnemyBase:
	var enemy := scene.instantiate() as EnemyBase
	if enemy == null:
		return null
	if not variant.is_empty():
		enemy.variant_id = variant
		# 【D-107】受击判定半径跟型走（`_ready()` 里也会做一次；这里是因为**赋值点在本函数**，
		# 显式再落一次更清楚 —— 方法幂等，重复调用无副作用）
		enemy.apply_type_hurt_radius()

	# 【task-75 段2】给定落点优先（Boss 召唤的 6 个固定槽）；否则仍是原来的随机落点
	#（普通房口径一位不动：`rng` 的调用序、30 次尝试、兜底点都没变）。
	var pos := at_position if at_position != Vector2.INF else _pick_spawn_position(pillars)
	enemy.position = pos
	enemy.move_speed *= rng.randf_range(0.9, 1.12)
	# 难度曲线：血量随房间序号增长
	enemy.set_meta("health_bonus", room_index / 3)

	if is_summon:
		enemy.add_to_group(EnemyBoss.MINION_GROUP)

	# 【J1】把敌人本身绑进回调：掉落要落在**它死的位置**（`died.emit()` 时尸体还没销毁）
	enemy.died.connect(_on_enemy_died.bind(enemy))
	entities.add_child(enemy)     # _ready 在这里跑，health 之后才存在

	enemy.health.max_health = enemy.health.max_health + int(enemy.get_meta("health_bonus", 0))
	# 【`D-204`】精英：血量 ×2.5（先加房间加成、再乘倍率 ⇒ 精英在越后的房间同样更硬）
	if elite:
		_apply_elite(enemy)
	enemy.health.reset()

	# 【task-6 / `Design/20 §4.2`】⚠⚠ **普通怪这里刻意不 `enemies_alive += 1`**：
	# 普通房的 `enemies_alive` 已在 `_build_room()` **预置成整房总数**（含未生成的后备波）
	# ⇒ 再按只加就是**双计**（本任务最可能的 bug：房 1 会变成 2+2=4+2=6 之类）。
	# 每生成一只只推进"**当前波**在场数"（它只用于"这一波清空了吗"）。
	# ⚠ **Boss 不在此列**：`_spawn_boss()` 仍保留自己的 `enemies_alive += 1`（Boss 房不预置）。
	if is_summon:
		# 【task-75 段2 / `§2-C` ①】召唤物**逐只 `enemies_alive += 1`**（`_on_enemy_died()` 对称 −1）
		# ⇒ Boss 房初始 1 ⇒ 一次召唤后 **7**（只为 HUD）。
		# 【§2-C ②】`wave_enemies_alive` ⛔ **一个都不加也不减**：它是"**波次编制**"口径，Boss 房
		# 不铺波次 ⇒ 必须恒为 0，否则会扰动 `_on_enemy_died()` 里
		# `enemies_alive > 0 且 wave_enemies_alive == 0 ⇒ _schedule_next_wave()` 的判据
		# ⇒ **在 Boss 房里铺普通波次**。
		enemies_alive += 1
	else:
		wave_enemies_alive += 1

	# 【task-28 / `Design/24`】入场：**逻辑位置 = 落点（就是上面那个 `pos`，从第 0 帧起不动）**，
	# "从墙外的黑暗里跳进来"是纯视觉偏移 + 弧线 + 渐显（全在 `EnemyBase` 里）。
	# ⚠ 放在计数之后 ⇒ **`enemies_alive` / `wave_enemies_alive` 的时点一字未改**（点 5）。
	enemy.begin_entry(EnemyBase.entry_offset_for(pos, arena_size),
		float(maxi(entry_index, 0)) * EnemyBase.ENTRY_STAGGER)
	return enemy

## 【`D-204`】这一间是不是精英房：**房号 > 0 且是 `ELITE_ROOM_EVERY` 的倍数**，且不是 Boss 房 / 友好房。
## `Design/04` 04-001 D2 原话是"精英 每 5 个房间" ⇒ 按**房号**字面取；第 1 关 11 房里落在 **房 5**。
## ⚠ 若以后房图把"跳过房间"做进来，这条要改成"按**已走过的房间数**"（现在每次进房 `room_index` 都写死）。
func _is_elite_room() -> bool:
	# 【`D-283`】房图关卡：精英是节点类型。
	if current_level != null and current_level.is_graph_level():
		return current_level.room_kind(room_index) == RoomType.Kind.ELITE
	# 【`D-217`】优先读关卡数据里的 `elite_room_index`（房 5）；没有该字段的老关卡
	# 退回旧口径（按房号 % 5），行为逐位不变。
	if current_level != null and current_level.elite_room_index >= 0:
		return room_index == current_level.elite_room_index
	if room_index <= 0 or room_index % ELITE_ROOM_EVERY != 0:
		return false
	if current_level == null:
		return false
	if in_boss_room():
		return false
	return not RoomType.is_safe(current_level.room_kind(room_index))

## 给一只敌人上精英档：标记 + 染色/光环（基类）+ 血量/伤害倍率（这里）。
## ⚠ 伤害要**逐个出口**改：近战 `AttackHitbox`、远程 `_weapon.damage`（`_ready()` 已按
## `bullet_damage` 建好，改属性不生效 ⇒ 必须改武器本体）、法师 `beam_tick_damage`。
## ⚠ 伤害是 **int**：`round(2 × 1.3) = 3`（实际 +50%）。记录在 `D-204`，不是实现偏差而是取整事实。
func _apply_elite(enemy: EnemyBase) -> void:
	_elite_spawned = true
	enemy.set_elite()
	enemy.elite_trait = maxi(0, _elite_trait)
	_apply_elite_trait(enemy, enemy.elite_trait)
	enemy.health.max_health = int(round(float(enemy.health.max_health) * ELITE_HP_MULT))
	var dmg_scale := func(base: int) -> int:
		return maxi(base, int(round(float(base) * ELITE_DAMAGE_MULT)))
	for node in enemy.find_children("*", "Hitbox", true, false):
		var hb := node as Hitbox
		if hb != null:
			hb.damage = dmg_scale.call(hb.damage)
	var weapon: Variant = enemy.get("_weapon")
	if weapon is WeaponData:
		(weapon as WeaponData).damage = dmg_scale.call((weapon as WeaponData).damage)
	var beam: Variant = enemy.get("beam_tick_damage")
	if beam != null:
		enemy.set("beam_tick_damage", dmg_scale.call(int(beam)))

## 【`D-260`】本间精英带哪条词条：种子哈希取模 ⇒ 同一局同一关固定、换种子才换。
## ⛔ 不用 `rng`：精英房里 `rng` 的取数顺序会影响掩体/波次，动它等于改所有老种子。
func _elite_trait_index() -> int:
	# ⚠ 别用 `hash("字符串")`：字符串哈希按 h*33 递推，而 33 ≡ 0 (mod 3) ⇒ 低几位数字
	# 对 3 取模完全不变（实测 40 个连续种子全落同一条）。这里用乘-异或混合，三位各自参与。
	var h := (run_seed * 73856093) ^ (run_stage * 19349663) ^ (room_index * 83492791)
	return absi(h ^ (h >> 13)) % ELITE_TRAIT_NAMES.size()

## 施加精英词条。基础档（血量 ×2.5 / 伤害 ×1.3）已由 `_apply_elite()` 加过，这里是**第二层**。
## 每次改动都只动既有出口（移动速度 / 出手间隔 / 血量 / 减伤），⛔ 不新开伤害通道。
func _apply_elite_trait(enemy: EnemyBase, trait_index: int) -> void:
	match trait_index:
		0:
			# 狂怒：更快更狠，出手更密。
			enemy.move_speed *= 1.35
			_scale_enemy_attack_cooldown(enemy, 0.75)
		1:
			# 铁甲：更肉 + 吃减伤（走既有 `Hurtbox.damage_reduction_percent` 小数池）。
			enemy.health.max_health = int(round(float(enemy.health.max_health) * 1.4))
			enemy.health.reset()
			if enemy.hurtbox != null:
				enemy.hurtbox.damage_reduction_percent = clampf(
					enemy.hurtbox.damage_reduction_percent + 0.25, 0.0, 0.8)
		2:
			# 疾风：移速略快、出手极快。
			enemy.move_speed *= 1.15
			_scale_enemy_attack_cooldown(enemy, 0.60)

## 缩小敌人出手冷却（只对近战/远程这类有 `attack_cooldown` 的生效；法师/祭祀用自己的字段）。
func _scale_enemy_attack_cooldown(enemy: EnemyBase, mult: float) -> void:
	var cd: Variant = enemy.get("attack_cooldown")
	if cd != null:
		enemy.set("attack_cooldown", maxf(0.05, float(cd) * mult))

func _pick_spawn_position(pillars: Array[Rect2]) -> Vector2:
	var margin := WALL + 45.0
	for attempt in 30:
		var p := Vector2(
			rng.randf_range(arena_size.x * 0.42, arena_size.x - margin),
			rng.randf_range(margin, arena_size.y - margin)
		)
		var blocked := false
		for rect in pillars:
			if rect.grow(30.0).has_point(p):
				blocked = true
				break
		if not blocked:
			return p
	return Vector2(arena_size.x * 0.7, arena_size.y * 0.5)

## 一只敌人死了。
##
## 【J1 / task-24】这里也是**掉落发放的挂点**（"清房不给金币"⇒ 金币只来自每只怪）。
## `enemy` 由 `_spawn_enemy()` 用 `.bind(enemy)` 传进来（**可选参数**：老调用点/测试直接调
## `_on_enemy_died()` 也不会坏）。取它的位置是因为 `died.emit()` 发生在**尸体 tween 结束之前**
##（`enemy_base._play_death()` 约 0.26s 后才 `queue_free`）⇒ 这一瞬间位置还有效。
##
## ⚠ **本片只有"普通怪"一种来源**：工程里目前**没有精英 / 宝藏房 / Boss 的节点类型**
##（`game.gd` 仍是线性 `room_index`）⇒ `LootLibrary` 的精英 / 宝藏 / Boss 三张表**暂无调用方**，
## 属**有意的未接线**，随房间图重构接入（`D-54`）。这里先按 `NORMAL` 发。
## 【`D-204`】这只死的是不是精英（数据判定，⛔ 不按节点名）。
func _enemy_is_elite(enemy: Node2D) -> bool:
	return enemy != null and is_instance_valid(enemy) and enemy is EnemyBase and (enemy as EnemyBase).is_elite

func _on_enemy_died(enemy: Node2D = null) -> void:
	# 【`D-266`】击杀记账：记在**此刻手里那把**武器上。
	# ⚠ 口径：飞行中的子弹在换枪后命中也会算给新枪（工程没有"伤害来源武器"字段，
	#   加一条要穿透 Hitbox/Bullet 全链，代价大于收益 ⇒ 记 Q59）。
	if player != null and player.current_weapon() != null:
		App.save_data().bump_weapon_stat(String(player.current_weapon().id), "kills")
	# 【task-19 / `Design/20 §7` + `D-113`④a】**Boss 走 `ELITE` 档、普通怪仍走 `NORMAL`**。
	# ⚠ **按数据判断**（`EnemyBase.is_boss_type()` → `EnemyTypeData.is_boss(type_of(variant_id))`），
	#   **不写死节点名**（`BossGoblinKing` 这个名字是场景给的，改场景就会静默失效）。
	# ⚠ 与"Boss 房不参与波次"（`task-6`）**是两件事**：那条管生成，这条管掉落 —— 互不依赖。
	# 【task-75 段2 / `§2-C`】**召唤物零产出**（用户 2026-10-16 拍板）：整段跳过掉落挂点与材料差分
	# ⇒ 等价于"不计入 `run_kills`"（那两处的判据都是"本局第几只"这个名次：
	# `LootLibrary.material_drop_for_kill(run_kills)` 按名次发差分 ⇒ 召唤物若也 `+1`，后面普通怪的
	# 材料差分会被**提前**，一关材料从 10 变成 >10；金币同理，`roll_gold` 每次都发）。
	# ⚠ 也**不参与清空 / 开门 / 下一波**：Boss 房里 `enemies_alive` 恒 > 0（Boss 还活着）⇒ 顺着往下走
	#   会命中 `enemies_alive > 0 且 wave_enemies_alive == 0 ⇒ _schedule_next_wave()`（真实 bug）。
	# ⚠ 对称性：`enemies_alive` 由 `_spawn_enemy()` 逐只 +1 ⇒ 这里逐只 −1；`wave_enemies_alive`
	#   两边都不碰（`§2-C` ②：Boss 房里它必须恒为 0）。
	if enemy != null and is_instance_valid(enemy) and enemy.is_in_group(EnemyBoss.MINION_GROUP):
		enemies_alive = maxi(0, enemies_alive - 1)
		hud.update_hud(player.health, player.current_weapon(), room_index + 1, enemies_alive)
		return
	# 【task-75 段4 / `04-003`】本次死的是不是 Boss —— 决定末尾走**结算链**还是"清空开门链"。
	# ⚠ 判据是"死的是不是 Boss 型"（数据判定，⛔ 不写节点名），**⛔ 不是**"房间空了没有"：
	#   `04-003 ①` 明文"与召唤物无关、与 `enemies_alive` 无关"。
	var is_boss := enemy != null and is_instance_valid(enemy) \
		and (enemy is EnemyBase) and (enemy as EnemyBase).is_boss_type()
	# 【用户实机反馈】Boss 死 ⇒ 屏幕上方血条立刻收起（结算界面背后还挂着半条血很怪）。
	if is_boss:
		hud.hide_boss_bar()
	if enemy != null and is_instance_valid(enemy):
		# 【task-75 段2 / `04-003 ④`】Boss 死 ⇒ 召唤物整批消失（它们不逐个走本函数 ⇒ 不自己 −1）。
		# ⚠ 顺序：**先**让召唤物消失、再发掉落（结算界面背后还有法师在打玩家是荒谬的）；
		#   消失那一下会把 `enemies_alive` 同步扣掉（`_disappear_boss_minions()` 自己记账）。
		if is_boss:
			_disappear_boss_minions()
		drop_loot(enemy.global_position,
			LootTable.SourceKind.ELITE if (is_boss or _enemy_is_elite(enemy)) else LootTable.SourceKind.NORMAL)
		# 【`D-294`】哥布林王额外掉落「哥布林王王冠」：数据判定（当前关 Boss 类型），⛔ 不认节点名/场景名
		if is_boss and current_level != null and current_level.boss_type_id == &"boss_goblin_king":
			_spawn_boss_crown(enemy.global_position)
	enemies_alive = maxi(0, enemies_alive - 1)
	wave_enemies_alive = maxi(0, wave_enemies_alive - 1)
	run_kills += 1
	# 【`D-214`】局外货币 faucet 只认**小兵**：Boss 不计（它的回报是"关卡 +1"那 10 枚），
	# 召唤物在上面就 `return` 了 ⇒ 天然不算。⚠ 判据仍是数据判定（`is_boss`），⛔ 不写节点名。
	if not is_boss:
		run_minion_kills += 1
	# 【`D-196`】局内经验：普通怪 1 点、Boss 5 点（召唤物在上面就 `return` 了 ⇒ 零产出，与掉落同口径）。
	# ⚠ Boss 死时不让经验弹三选一：那一刻正处在 1.2 s 的死亡/续关链里，暂停整棵树会把链卡住
	#   （`_advance_stage()` / `_finish_run()` 都在 await 之后）。升级**记账**照常，界面在续关后补弹。
	_gain_run_exp(run_upgrades.exp_for_kill(is_boss) if run_upgrades != null else 0, not is_boss)
	# 【`D-196`】「饮血」强化：每次击杀回复 N 点。
	if run_upgrades != null and run_upgrades.lifesteal > 0:
		player.health.heal(run_upgrades.lifesteal)
	# 【task-19 / `Design/20 §7` + **`D-159`**】材料：**"每 17 只掉 10 个"**，用**累计差分**发
	# ⚠ 累加器 = `run_kills`（本局已击杀总数）⇒ `LootLibrary` 保持**纯函数**（状态在调用方）。
	# ⚠ 放在 `run_kills += 1` **之后**（差分要的是"第几只"这名次），且**只对普通怪**发
	#   （Boss 的材料走 `ELITE` 档的 plan，见 `LootLibrary.plan_for`）。
	if enemy != null and is_instance_valid(enemy) and not (enemy is EnemyBase and (enemy as EnemyBase).is_boss_type()):
		var drop_n := LootLibrary.material_drop_for_kill(run_kills)
		if drop_n > 0:
			_make_loot_pickup(ItemPickup.LootKind.MATERIAL, drop_n, enemy.global_position)
	hud.update_hud(player.health, player.current_weapon(), room_index + 1, enemies_alive)
	# 【task-75 段4 / `04-003 ①②③`】Boss **自身**死亡 ⇒ 本局结束（`D-150`）：
	#   ⛔ 不判下一波、⛔ 不开门、⛔ 不发"房间清空"提示；直接走**与玩家死亡同款**的 1.2 s 结算链
	#   （差别只有"谁触发"，见 `_on_boss_died()`）。
	# ⚠ 为什么在这里就 `return`（而不是往下走完再判）：继续往下会命中"最后一波清完 ⇒ `_open_doors()`"
	#   ⇒ Boss 房出现"门已开"这个**规格明确不存在的状态**（`04-003 ③`），而且 `g11 ⑥` 就是钉这条的。
	if is_boss:
		_on_boss_died()
		return
	# 【task-6 / `Design/20 §1.3`】先判"要不要下一波"，**再**判开门。
	# ⚠ 顺序不能反、判据不能改：**开门仍然只看 `enemies_alive == 0`**（整房剩余）
	# ⇒ 第 1 波清空时 `enemies_alive` 还剩 2~6 ⇒ 门不会开（有波次时门保持关闭）。
	if enemies_alive > 0:
		if wave_enemies_alive == 0:
			_schedule_next_wave()
		return
	# 必须延迟：敌人很可能是在子弹的 area_entered 回调里死的，
	# 那时物理服务器正在刷新查询，直接改 monitoring / 加节点会报
	# "Can't change this state while flushing queries"。
	call_deferred("_open_doors")
	# 【`D-228` / `Design/02` C15·E6·E10】完美通关 = **本房间血量从未下降过**（护盾/无敌帧躲掉也算），
	# ⚠ 判据是"有没有掉过血"这个**置位标记**，⛔ 不是"结束时血满不满"（否则吃药补满会被误判完美）。
	# 只有战斗/精英房会走到这里（休息/小游戏/事件房直接 `_open_doors(true)`），符合 E54 的收窄范围。
	if _grant_perfect_clear(false):
		hud.show_message("房间清空！完美通关 +%d 经验" % PERFECT_ROOM_EXP, 2.0)
	else:
		hud.show_message("房间清空！走进任意一道门", 2.0)

# ================================================================ J1 掉落发放（第一片的"下游"）
## 当前**大关序号**（`D-58` ⑤：阶段键 = 大关序号，不是 `item_level`）。
##
## 【task-49 #6 / `Design/19 §3.4` 第 6 行】本函数**不再恒返回 1** —— 它读 `run_stage`：
## 关号由**流程 / 房图**写进 `run_stage`（规格原话："先可由'房图/流程'传入，**不必等房图做完**：
## 临时用 `run_stage` 变量即可"）。⚠ **房图仍未实现**（`C-3`：代码是线性 `room_index`）⇒
## 目前**没有任何地方会把它改成 >1**，所以**第 1 关的行为与 `return 1` 时完全一致**（默认值 1）；
## 接入房图/第二关时**只写 `run_stage`**，`drop_loot()` 的档位/系数会自动跟着走（`stage_index()`）。
##
## ⚠ 下限夹取：`run_stage < 1` 一律按 1 处理（`D-58` 的阶段表从大关 1 开始，0 或负数没有定义）。
func current_stage() -> int:
	return maxi(run_stage, 1)

# ================================================================ 【`D-196`】局内等级 / 三选一
## 这一局要不要真的把三选一弹出来（测试环境默认不弹；用例可置 `upgrade_force_in_tests`）。
func should_show_upgrade() -> bool:
	return not App.test_mode or upgrade_force_in_tests

## 加局内经验；升级了就弹三选一（`allow_open = false` 用于 Boss 死亡链：只记账、界面延后）。
func _gain_run_exp(amount: int, allow_open: bool = true) -> void:
	if run_upgrades == null or amount <= 0:
		return
	# 【`D-236`】游侠被动「经验老道」：+5%（⛔ 别改 `RunUpgrades.add_exp()`，等级曲线是全局的）
	var scaled := amount
	if player != null:
		scaled = maxi(1, int(round(float(amount) * player.exp_bonus_mult())))
	var gained := run_upgrades.add_exp(scaled)
	if gained <= 0:
		return
	hud.show_message("升级！Lv %d" % run_upgrades.level, 1.2)
	if allow_open and should_show_upgrade():
		call_deferred("_open_upgrade")

## 有升级待选就开界面（续关/换房后补弹用）。
func _maybe_open_upgrade() -> void:
	if run_upgrades != null and run_upgrades.pending_levels > 0 and should_show_upgrade():
		_open_upgrade()

## 当前手持武器 ⇒ 候选池的两条输入：
##   `has_weapon` = 手上有武器（`E81`：锻体落地后这里改成 `not is_body_refining`）；
##   `has_magazine` = 这把武器吃弹匣（否则"换弹速度"是废选项，池子里剔除）。
func _upgrade_pool_flags() -> Dictionary:
	var w := player.current_weapon() if player != null else null
	return {
		"has_weapon": w != null,
		"has_magazine": w != null and w.uses_magazine(),
		# 【`D-234`】身上有防具才给"装备强化"候选
		"has_armor": player != null and player.loadout != null and player.loadout.armor_count() > 0,
	}

func _roll_upgrade_offers() -> void:
	var flags := _upgrade_pool_flags()
	run_upgrades.roll_offers(rng, bool(flags["has_weapon"]), bool(flags["has_magazine"]),
		bool(flags["has_armor"]))

## 三选一界面的刷新价：平时走 `RunUpgrades.next_refresh_cost()`；
## 恶魔交易期间**只有 1 次免费**（`E70`，⛔ 不共享平时的刷新计数；`-1` = 已用完）。
func _upgrade_refresh_cost() -> int:
	if _demon_mode:
		return -1 if _demon_refresh_used else 0
	return run_upgrades.next_refresh_cost(current_stage())

## 兜底金币：`-1` = 这次**不许兜底**（`E59`：恶魔交易不能用金币兜底）。
func _upgrade_fallback_gold() -> int:
	return -1 if _demon_mode else run_upgrades.fallback_gold()

## 打出三选一界面（冻结玩法）。**幂等**：已经开着就只刷新内容，不再建第二套。
func _open_upgrade() -> void:
	if run_upgrades == null or run_upgrades.pending_levels <= 0:
		return
	if upgrade_screen != null and is_instance_valid(upgrade_screen):
		_refresh_upgrade_ui()
		return
	if not run_upgrades.choice_open:
		_roll_upgrade_offers()
	run_upgrades.choice_open = true

	get_tree().paused = true
	upgrade_layer = CanvasLayer.new()
	upgrade_layer.name = "UpgradeLayer"
	# 暂停菜单是 20、装备栏 21 ⇒ 三选一压在最上面（它是一次性决策，不该被下面两层挡住）
	upgrade_layer.layer = 22
	upgrade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(upgrade_layer)

	upgrade_screen = UpgradeScreen.new()
	upgrade_screen.name = "UpgradeScreen"
	# ⚠【D-216】`setup()` 必须在 `add_child()` **之前**：`UpgradeScreen._ready()` 里就 `_build()`
	# 一次（读字段排版），之后再 setup 只改字段、不会重画 ⇒ 界面空着、一条候选都没有。
	# 这个空界面在恶魔交易里会**软锁**：Esc 不关、金币兜底被禁、刷新一场只给 1 次，
	# 玩家第二次交易时三条路全断（只能退游戏）。接线顺序就是契约。
	upgrade_screen.setup(run_upgrades.level, run_upgrades.offers,
		_upgrade_refresh_cost(), _upgrade_fallback_gold(), _demon_mode, _demon_pending)
	upgrade_layer.add_child(upgrade_screen)
	upgrade_screen.chosen.connect(choose_upgrade)
	upgrade_screen.refresh_requested.connect(refresh_upgrade_offers)
	upgrade_screen.fallback_requested.connect(take_upgrade_fallback)

func _refresh_upgrade_ui() -> void:
	if upgrade_screen == null or not is_instance_valid(upgrade_screen):
		return
	upgrade_screen.refresh_view(run_upgrades.level, run_upgrades.offers,
		_upgrade_refresh_cost(), _upgrade_fallback_gold(), _demon_mode, _demon_pending)

## 关闭三选一（解冻）。`resume = false` 只销毁界面、不动暂停（切场景前用）。
func _close_upgrade(resume: bool = true) -> void:
	if upgrade_screen != null and is_instance_valid(upgrade_screen):
		upgrade_screen.queue_free()
	if upgrade_layer != null and is_instance_valid(upgrade_layer):
		upgrade_layer.queue_free()
	upgrade_screen = null
	upgrade_layer = null
	if run_upgrades != null:
		run_upgrades.choice_open = false
	if resume:
		get_tree().paused = false

## 玩家选中第 `index` 项（界面 `1/2/3` 或点击）。
func choose_upgrade(index: int) -> void:
	if run_upgrades == null or upgrade_screen == null:
		return
	var choice := run_upgrades.take_offer(index)
	if choice.is_empty():
		return
	_apply_run_upgrade(choice)
	hud.show_message("强化：%s" % String(choice.get("name", "")), 1.2)
	if _demon_mode:
		_demon_pending = maxi(0, _demon_pending - 1)
		if _demon_pending <= 0:
			_demon_mode = false
	_close_upgrade()
	# 一次加了很多经验（比如 Boss 5 点 + 连升两级）⇒ 继续弹下一次
	if run_upgrades.pending_levels > 0 and should_show_upgrade():
		call_deferred("_open_upgrade")

## 刷新候选：第 1 次免费，之后按 `RunUpgrades.next_refresh_cost()` 扣金币（不足则拒绝）。
func refresh_upgrade_offers() -> bool:
	if run_upgrades == null or upgrade_screen == null:
		return false
	if _demon_mode:
		if _demon_refresh_used:
			return false
		_demon_refresh_used = true
		_roll_upgrade_offers()
		_refresh_upgrade_ui()
		return true
	var cost := run_upgrades.next_refresh_cost(current_stage())
	if cost < 0:
		return false
	if cost > 0:
		if run_gold < cost:
			hud.show_message("金币不足（刷新要 %d）" % cost, 1.2)
			return false
		run_gold -= cost
	var flags := _upgrade_pool_flags()
	run_upgrades.apply_refresh(rng, bool(flags["has_weapon"]), bool(flags["has_magazine"]),
		bool(flags["has_armor"]))
	_refresh_upgrade_ui()
	return true

## 放弃本次升级 ⇒ 拿金币（金币兜底，`E5`）。
func take_upgrade_fallback() -> void:
	if run_upgrades == null or upgrade_screen == null:
		return
	if _demon_mode:
		hud.show_message("恶魔交易不能拿金币兜底（E59）", 1.6)
		return
	var gold := run_upgrades.take_fallback()
	if gold <= 0:
		return
	add_gold(gold)
	hud.show_message("放弃升级：+%d 金币" % gold, 1.2)
	_close_upgrade()
	if run_upgrades.pending_levels > 0 and should_show_upgrade():
		call_deferred("_open_upgrade")

## 把一条强化落到玩家/武器上。数值一律来自候选字典的 `amount`（⛔ 不在调用点写第二份）。
func _apply_run_upgrade(choice: Dictionary) -> void:
	var id := StringName(choice.get("id", ""))
	var amount := float(choice.get("amount", 0.0))
	match id:
		&"max_hp_pct":
			# 【`D-224`】E41 生命档是**百分比**：折成整数点后记进 `hp_bonus`（新局按这个数扣回去）。
			var base := maxi(1, player.health.max_health - player._applied_run_hp_bonus)
			var add_hp := maxi(1, int(round(float(base) * amount / 100.0)))
			run_upgrades.hp_bonus += add_hp
			player.add_run_max_hp(add_hp)
		&"iframes":
			run_upgrades.iframes_add += amount
			player.add_run_iframes(amount)
		&"lifesteal":
			run_upgrades.lifesteal += int(amount)
		&"speed":
			run_upgrades.speed_percent += amount
			player.add_run_speed_percent(amount)
		&"crit":
			run_upgrades.crit_add += amount
			player.add_run_crit(amount)
		&"resist":
			run_upgrades.resist_percent += amount
			player.add_run_resist(amount)
		&"w_damage":
			run_upgrades.weapon_damage_percent += amount
			_apply_weapon_upgrade_bonuses()
		&"w_fire":
			run_upgrades.weapon_fire_rate_percent += amount
			_apply_weapon_upgrade_bonuses()
		&"w_reload":
			run_upgrades.weapon_reload_percent += amount
			_apply_weapon_upgrade_bonuses()
		&"eq_upgrade":
			_apply_equipment_upgrade(int(amount))
		_:
			push_warning("[D-196] 未知的升级项：%s" % id)

## 【`D-234` / `Design/02` E41】装备强化落地。
## 黄金（`amount == 1`）= **随机 3 个已装部位** 品质 +1；棱彩（`amount >= 5`）= **品质最高的 3 个**
## 直接拉满。`EquipmentData.rarity` 是独立 int，`Loadout.total_stats()` 每帧按
## `rarity_mult()` 现算倍率 ⇒ 只改这一格就生效，⛔ 不用重算 / 迁移 `base_stats`。
## 上限：套装件受 `ArmorSet.max_rarity` 约束（哥布林套装只到 2），其余顶格 `RARITY_CAP`。
func _apply_equipment_upgrade(n: int) -> void:
	if player == null or player.loadout == null or n <= 0:
		return
	var items: Array = []
	for slot_id: StringName in SlotIds.ARMOR:
		var it: EquipmentData = player.loadout.get_slot(slot_id)
		if it != null:
			items.append(it)
	if items.is_empty():
		hud.show_message("没有可强化的部位", 1.6)
		return
	if n >= 5:
		# 棱彩：品质最高的 3 件直接拉满（`E58` 解读 ②）
		items.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool:
			return a.rarity > b.rarity)
		var cnt := mini(3, items.size())
		for i in cnt:
			var it: EquipmentData = items[i]
			it.rarity = _equipment_rarity_cap(it)
	else:
		# 黄金：随机 3 件各 +1（先洗牌，防止总是强化前几个槽）
		for i in range(items.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp: EquipmentData = items[i]
			items[i] = items[j]
			items[j] = tmp
		var cnt := mini(3, items.size())
		for i in cnt:
			var it: EquipmentData = items[i]
			it.rarity = mini(_equipment_rarity_cap(it), it.rarity + 1)
	# 数值下一物理帧由 `_apply_loadout_stats()` 自带刷新，这里只报一句
	hud.show_message("装备强化：%d 个部位品质提升" % mini(3, items.size()), 1.6)

## 某件装备的品质上限：套装件看 `ArmorSet.max_rarity`，其余用 `RARITY_CAP`（5）。
func _equipment_rarity_cap(it: EquipmentData) -> int:
	var cap := LootLibrary.RARITY_CAP
	if it != null and not it.set_id.is_empty():
		var set_def := ArmorSet.find(it.set_id)
		if set_def != null and set_def.max_rarity >= 0:
			cap = mini(cap, set_def.max_rarity)
	return clampi(cap, 0, LootLibrary.RARITY_CAP)

## 武器强化 ⇒ `WeaponHolder` 的三个倍率（改倍率，⛔ 不改共享的 `WeaponData`）。
func _apply_weapon_upgrade_bonuses() -> void:
	if player == null or player.weapons == null:
		return
	player.weapons.run_damage_mult = 1.0 + run_upgrades.weapon_damage_percent / 100.0
	player.weapons.fire_rate_mult = 1.0 + run_upgrades.weapon_fire_rate_percent / 100.0
	player.weapons.reload_speed_mult = 1.0 + run_upgrades.weapon_reload_percent / 100.0

## 按"来源"掷一次掉落并**在场景里生成地面物**。返回生成的节点（测试直接用）。
##
## `plan_override`：给测试用的**内容清单覆盖**（跳过随机内容，让"满槽时血药仍掉落"可复现）；
##   传空数组 = 正常随机（`LootLibrary.plan_for()`）。
##
## 【发放映射（`Design/05-001` 总览表 + `D-61`）】
##   金币 → `ItemPickup(GOLD)`（**靠近自动**，`D-56`）；材料 → `ItemPickup(MATERIAL)`（自动，`05-005`）；
##   `held` → 血药 `ItemPickup`（自动）；`equipment` → `ItemPickup`（**按 F**，品质走阶段抽档）；
##   `weapon` → 复用 `WeaponPickup`（**按 F**，按 `kind` 抽一把；`choice` 先等价于随机一类）。
##
## ⚠ **三条既有专线一行都没改**（武器 / 装备 / 手持物）；本函数只负责"造出地面物"。
func drop_loot(pos: Vector2, source_kind: int, plan_override: Array = []) -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	var stage := current_stage()
	var plan: Array = plan_override if not plan_override.is_empty() else LootLibrary.plan_for(
		source_kind, rng, _held_weapon_kind())

	# ① 金币与材料（`D-56` 金币 / `05-005` 材料）
	# 【task-19 / `Design/20 §7.2`】**材料对 `NORMAL` 档不再在这里发** ——
	# 普通怪的材料走 `_on_enemy_died()` 的**累计差分**（`LootLibrary.material_drop_for_kill()`，
	# 规则 = 每 17 只掉 10 个，`D-159`）。⚠ 两处都发就是**双计**（17 只会变成 17 + 10 = 27，
	# 一关该恰好 10）。
	# ⚠ `ELITE` / `BOSS` / `BOSS_PERFECT` / `TREASURE` 档的 `material_count()` **保留**：
	# 它们**不是**"每只小怪"这条规则的对象，且 Boss 已改走 `ELITE`（`D-113`④a）。
	# 【task-90 / `Design/28 §2.3`】金币 = **先掷基准整数、再乘本关系数取整**（`Economy.roll_gold()`）。
	# ⚠ 调用点是**唯一**的（`§4.2`）；`stage == 1` ⇒ `COEFF[1] == 1.0` ⇒ 与改造前**逐位相同**。
	var gold := LootLibrary.roll_gold(source_kind, rng, stage)
	if gold > 0:
		var gp := _make_loot_pickup(ItemPickup.LootKind.GOLD, gold, pos + Vector2(-14.0, 6.0))
		if gp != null:
			spawned.append(gp)
	if source_kind != LootTable.SourceKind.NORMAL:
		var mats := LootLibrary.material_count(source_kind)
		if mats > 0:
			var mp := _make_loot_pickup(ItemPickup.LootKind.MATERIAL, mats, pos + Vector2(14.0, 6.0))
			if mp != null:
				spawned.append(mp)

	# ② 内容清单（品质按"来源权重 → 阶段上移"抽，`D-58` ⑤ 的顺序）
	var slot_index := 0
	for entry in plan:
		var t := String(entry.get("type", ""))
		var count := maxi(1, int(entry.get("count", 1)))
		var wkind := String(entry.get("kind", ""))
		for i in count:
			# 同一只怪的几件东西**错开一点**，别完全叠在一起（`DROP_OFFSET` 同一条理由）
			var offset := Vector2(float(slot_index % 3) * 16.0 - 16.0,
				float(slot_index / 3) * 16.0 + 16.0)
			slot_index += 1
			var at := pos + offset
			match t:
				"held":
					var potion := EquipmentData.make_held("血药")
					var hp := ItemPickup.new()
					hp.setup(potion, _pickup_radius(ItemPickup.DEFAULT_RADIUS))
					entities.add_child(hp)
					hp.global_position = at
					spawned.append(hp)
				"equipment":
					var slot: StringName = SlotIds.ARMOR[rng.randi_range(0, SlotIds.ARMOR.size() - 1)]
					var rarity := LootLibrary.roll_rarity_at_stage(source_kind, stage, rng, _loot_luck())
					# 【套装件】抽中了套装件就用它点名的部位。
					# ⚠ 用户 2026-10-18：**普通（散件）装备不再在正常流程中出现** ⇒ 这里必然抽中
					#   （`ArmorSet.PIECE_DROP_CHANCE = 1.0`）；下面的 `set_id = ""` 分支只作兜底。
					# 【`D-229`】把"已穿的套装部位"传进去 ⇒ 只差一件的那件权重 ×2（套装软保底）。
					# 【`D-230`】祈愿 / 空槽偏置（`Design/02` E35）；Boss 房不吃祈愿。
					var piece := ArmorSet.roll_piece(rng, _owned_set_slots(), _wish_slot_weights(),
					_wish_prefers_unowned())
					var set_id: String = ""
					if not piece.is_empty():
						set_id = String(piece.get("set_id", ""))
						slot = piece.get("slot", slot)
					var armor := EquipmentData.make_armor(slot, rarity, rng, set_id)
					var ap := ItemPickup.new()
					ap.setup(armor, _pickup_radius(ItemPickup.DEFAULT_RADIUS))
					entities.add_child(ap)
					ap.global_position = at
					spawned.append(ap)
				"weapon":
					var melee := wkind == "melee"
					if wkind == "ranged":
						melee = false
					elif wkind == "" or wkind == "choice":
						# `choice`（宝藏房二选一）/ 未指定 ⇒ 先随机一类
						# ⚠【有意的未接线】"二选一"的 UI（其中一个箱子在被选后消失，`D-61` ③）没做，
						# 随宝藏房节点一起接；现在等价于"随机给一把"。
						melee = rng.randf() < 0.5
					var wid := _random_weapon_id(melee)
					if wid.is_empty():
						continue
					var drop_w := WeaponLibrary.create(wid)
					drop_w.quality = WeaponLibrary.roll_drop_quality(rng)
					# 【`D-269`】角色**根本拿不了**（无法力条角色遇上法术武器等）⇒ 直接折成金币落在地上，
					# ⛔ 不生成"捡不起来的武器"（`pick_up()` 会拒绝，那把武器会永远躺在地上；
					# 依据 `Design/02-012` + `Design/28 §G7`）。
					if player != null and player.character != null and player.character.cannot_wield(drop_w):
						spawned.append(_spawn_salvage_gold(drop_w, at))
						continue
					var wp := WeaponPickup.new()
					wp.setup(drop_w, _pickup_radius(PICKUP_RADIUS))
					entities.add_child(wp)
					wp.global_position = at
					spawned.append(wp)
	return spawned

## 【`D-230`】祈愿 / 空槽偏置的部位权重表（`ArmorSet.roll_piece()` 第三参）。
## Boss 房返回空字典（E35：「对 BOSS 掉落无效」）；否则 13 槽没装满 ⇒ 空槽 ×3，装满 ⇒ 只留祈愿 4 槽。
func _wish_slot_weights() -> Dictionary:
	if current_level == null or in_boss_room():
		return {}
	if player == null or player.loadout == null:
		return {}
	var empty: Array = []
	for i in SlotIds.ARMOR.size():
		if player.loadout.get_slot(SlotIds.ARMOR[i]) == null:
			empty.append(i)
	var wish: Array = []
	for v in App.save_data().wish_slots:
		var idx := int(v)
		if idx >= 0 and idx < SlotIds.ARMOR.size():
			wish.append(idx)
	return ArmorSet.slot_weights(empty.is_empty(), empty, wish)

## 【`D-230` ②】装满 13 槽且祈愿非空 ⇒ 掉落要"保证抽到未拥有的槽"。
## 判据只用玩家身上穿的（`owned_slots`），⛔ 不引入"图鉴已获得"账本（存档里没有这份数据）。
func _wish_prefers_unowned() -> bool:
	if player == null or player.loadout == null:
		return false
	if player.loadout.armor_count() < SlotIds.ARMOR.size():
		return false
	return not App.save_data().wish_slots.is_empty()

## 【`D-229`】`set_id -> 已穿部位`（只数 13 个防具槽），喂给 `ArmorSet.roll_piece()` 做套装软保底。
func _owned_set_slots() -> Dictionary:
	var out: Dictionary = {}
	if player == null or player.loadout == null:
		return out
	for slot_id in SlotIds.ARMOR:
		var item := player.loadout.get_slot(slot_id)
		if item == null or item.set_id.is_empty():
			continue
		var arr: Array = out.get(item.set_id, [])
		arr.append(slot_id)
		out[item.set_id] = arr
	return out

## 造一个金币 / 材料的地面物（`ItemPickup` 的两种"自动拾取"类型）
func _make_loot_pickup(kind: int, amount: int, pos: Vector2) -> ItemPickup:
	var p := ItemPickup.new()
	p.name = "LootPickup_%d" % kind
	p.setup_loot(kind, amount, _pickup_radius(ItemPickup.DEFAULT_RADIUS))
	# 【`D-311`】材料图标/名字按大关走（第 1 关 = 废弃物资）
	p.loot_stage = current_stage()
	entities.add_child(p)
	p.global_position = pos
	return p

## 【`D-269`】一笔"拿不了的武器"能换多少金币（唯一算式，⛔ 别在调用点重算）。
func _weapon_salvage_gold(w: WeaponData) -> int:
	if w == null:
		return 0
	return Economy.weapon_salvage_gold(w.quality, current_stage())

## 【`D-269`】把拿不了的武器折成金币**掉在地上**（与普通金币掉落同一套拾取）。
func _spawn_salvage_gold(w: WeaponData, at: Vector2) -> ItemPickup:
	var gold := maxi(1, _weapon_salvage_gold(w))
	if hud != null:
		hud.show_message("「%s」用不了 ⇒ 折算 %d 金币" % [WeaponLibrary.display_full(w), gold], 1.6)
	return _make_loot_pickup(ItemPickup.LootKind.GOLD, gold, at)

## 玩家**当前手持**武器的类型（`WeaponData.Kind`）；没武器返回 -1。
## 精英的"1 把同类型武器"（`D-61` ②）用它 —— 所以这里读的是**手持**，不是"背包里有什么"。
func _held_weapon_kind() -> int:
	var w := player.current_weapon() if (player != null and is_instance_valid(player)) else null
	return w.kind if w != null else -1

## 按"近战 / 远程"抽一个武器 id。
## ⚠ 先按**角色可用性**过滤（`can_use()`，`02-017`）；若过滤后为空（例如武士 + 只要远程），
## **退化成不过滤**（否则 Boss 的"必出近战 + 远程各一把"会因为角色限制而少一把 ——
## 用不了的那把在拾取时会被 `pick_up()` 拒绝并留在原地，`Design/01:121` 的口径）。
##
## 【用户 2026-10-18 口径】**奖励箱不许爆出玩家已经持有的武器** ⇒ `exclude_owned = true`
## （只有奖励箱传 `true`；Boss / 精英的掉落仍是"同类型随机"，那两条按 `D-61` 的口径不动）。
## 过滤顺序：**能用的且没持有的** → （该类型全被持有）能用的 → （武士只要远程这种）全类型。
## ⚠ 最后一档刻意保留"允许重复"：如果玩家把这个类型**全**持有了，宁可重复一件，
##   也不能让奖励箱因为"你东西太多"而彻底开不了（那比重复更糟，而且箱子还带着 2 件装备）。
func _random_weapon_id(melee: bool, exclude_owned: bool = false) -> String:
	var owned: Dictionary = {}
	if exclude_owned and player != null and is_instance_valid(player) and player.weapons != null:
		for held in player.weapons.weapons:
			if held != null:
				owned[String(held.id)] = true
	var fresh: Array[String] = []     # 能用 + 没持有（奖励箱的首选池）
	var usable: Array[String] = []    # 能用（旧语义的池）
	var fallback: Array[String] = []  # 该类型的全部（角色限制兜底）
	# 【`D-249`】掉落池按关卡取（第一大关 = 四把哥布林武器）；开发模式另走 `all_ids()`，不受影响。
	for id in WeaponLibrary.drop_ids_for_stage(current_stage()):
		var w := WeaponLibrary.create(id)
		if w.is_melee() != melee:
			continue
		fallback.append(id)
		var ok := player == null or player.character == null or player.character.can_use(w)
		if not ok:
			continue
		usable.append(id)
		if not owned.has(id):
			fresh.append(id)
	var pool: Array[String] = fresh if not fresh.is_empty() else usable
	if pool.is_empty():
		pool = fallback
	if pool.is_empty():
		return ""
	return pool[rng.randi_range(0, pool.size() - 1)]

# ---------------------------------------------------------------- 开门 / 过门
## 【task-75 段4】当前是不是 Boss 房。
## ⚠ **唯一判据来源 = 关卡数据**（与 `_build_room()` / `_spawn_enemies()` 里那两条同一条式子：
##   `room_index == current_level.boss_room_index`）；`BOSS_ROOM_INDEX` 只是"数据 == 旧字面值"的
##   历史锚（`g09` / `g11` 各自钉住它 == 4）⇒ ⛔ 不要把这里改成那个常量。
func in_boss_room() -> bool:
	if current_level == null:
		return false
	# 【`D-283`】房图关卡：Boss 可能有多个节点（上/中/下）⇒ 只认房型，不认房号。
	if current_level.is_graph_level():
		return RoomType.is_boss(current_level.room_kind(room_index))
	return room_index == current_level.boss_room_index

## 【task-78】**新增参数 `silent`**：休息层的门是**进房即开**的（没有"清空"这回事），
## 而 `room_clear` 的语义是"**最后一波清完**"（`Design/18 §2` #7 / `Design/27 §0.5`）
## ⇒ 休息层必须跳过它。⚠ **默认值 `false` ⇒ 既有调用点（`call_deferred("_open_doors")`）
## 一个字符都没改、行为逐位不变**（`g09` 清房 + `g12` 复跑就是这条的证据）；其余三步
##（`_doors_open` / 释放 `_blockers` / 放行 `_triggers` + `OpenMark`）对两个分支**完全相同**。
## 【`D-228`】玩家真正掉血 ⇒ 本房间永久取消完美通关资格。
## ⚠ 只认 `Health.damaged`（扣血才发）⇒ 护盾抵消 / 无敌帧躲开 / 减伤吃掉**都不置位**，
## 与 `Design/02` E6·E10 的口径一致。
func _on_player_damaged(_amount: int, _source_position: Vector2, _is_crit: bool, _knockback_power: float) -> void:
	_room_hp_drop = true


## 【`D-228`】完美通关发经验。
## @return 是否真的发了（调用方用它决定提示文案）。
## ⚠ 设计要求"必须让玩家看得见"（`Design/02` C15）⇒ 调用方一律配 `hud.show_message`。
func _grant_perfect_clear(is_boss: bool) -> bool:
	if _room_hp_drop:
		return false
	var amount: int = PERFECT_BOSS_EXP if is_boss else PERFECT_ROOM_EXP
	_gain_run_exp(amount, not is_boss)
	return true


func _open_doors(silent: bool = false) -> void:
	if _doors_open:
		return
	# 【task-75 段4 / `04-003 ③`】Boss 房**不存在"门已开"这个状态**（`D-150`：Boss 死即结算，
	#   没有"清空开门"这一步）。⚠ 这是**防御性**守卫 —— 正常链路在 `_on_enemy_died()` 里就
	#   `return` 去走结算了；加在这里是为了让**将来任何新调用点**（新机制 / 新测试 / 新房间图）
	#   都无法让 Boss 房把门开出来（否则 `_doors_open` 会变成一个规格里不存在的状态）。
	if in_boss_room():
		return
	_doors_open = true
	# 【task-23 / `Design/18 §2` #7】房间清空 / 开门音（`room_clear`）。
	# ⚠ **它只属于"最后一波清完"**：`_open_doors()` 只在 `enemies_alive == 0` 时被调 ⇒
	#   非最后一波的清空走 `_schedule_next_wave()`（响 `wave`，且**不是**这条路）⇒ 两者天然互斥。
	# ⚠ `_doors_open` 的幂等早返回在上面 ⇒ 同一次清空不会重复响（`§5②`）。
	# 【task-78】`silent == true` ⇒ 跳过（休息层进房即开门，`Design/27 §0.5` 明令不播）。
	if not silent:
		Sfx.play(&"room_clear")

	for blocker in _blockers:
		if is_instance_valid(blocker):
			blocker.queue_free()
	_blockers.clear()

	for trigger in _triggers:
		if is_instance_valid(trigger):
			trigger.set_deferred("monitoring", true)

	# 门洞里点亮一条传送门色的光带：四边同时亮起 = "现在可以走了"。
	# 用《美术规范》第六节的传送门配色（紫色系），语义上就是出口。
	for trigger in _triggers:
		if not is_instance_valid(trigger):
			continue
		var size: Vector2 = trigger.get_meta("door_size", Vector2(WALL, WALL))
		var mark := Polygon2D.new()
		mark.name = "OpenMark"
		var h := size * 0.5
		mark.polygon = PackedVector2Array([
			Vector2(-h.x, -h.y), Vector2(h.x, -h.y),
			Vector2(h.x, h.y), Vector2(-h.x, h.y),
		])
		mark.color = Color(Palette.PORTAL_MID.r, Palette.PORTAL_MID.g, Palette.PORTAL_MID.b, 0.55)
		trigger.add_child(mark)

## 【`D-168`】进门：从 `trigger` 上读"这扇门通向哪一房"（分支房右墙有 N 扇门）。
## ⚠ `trigger` 有默认值 ⇒ 既有测试仍可用 `_on_door_entered(player)` 直接调（走单链回落）。
func _on_door_entered(body: Node2D, trigger: Node2D = null) -> void:
	if _transitioning or body != player:
		return
	# 【Bug 修 2026-10-17 / 用户「进休息层瞬间进 Boss 层」】**玩家得真的站在门洞里才算进门**。
	# 只靠物理信号不可靠：Area2D 的 `monitoring` 从 false 翻成 true 那一帧，物理服务器会把
	# "上一间房里的旧位置"和"新房间的门"判成一次重叠（实测：玩家在 x=155、门在 x=832 也报
	# `body_entered`）⇒ 换房当帧连跳两间，表现就是"进休息层瞬间掉进 Boss 房"。
	# 距离判据用 `DOOR_W * 2`（256px）：真人走进门洞时距离 ≤ ~60px；迟到信号差着 600px 以上。
	if trigger != null and player.global_position.distance_to((trigger as Node2D).global_position) > DOOR_W * 2.0:
		return
	_transitioning = true
	var target := -1
	if trigger != null and trigger.has_meta("target_room"):
		target = int(trigger.get_meta("target_room"))
	call_deferred("_next_room", target)

func _next_room(target_room: int = -1) -> void:
	# 【task-61 + `D-168`】去哪一房**由关卡数据决定**：门的 `target_room` 优先（真分支），
	# 没带目标（老调用点 / 测试）⇒ 回落 `next_room_index()`（单链）。
	# ⚠ `-1` = 没有下一间（Boss 房终点）⇒ **不换房**，也不拆 `_transitioning` 之外的状态。
	var target := target_room
	if target < 0:
		target = current_level.next_room_index(room_index)
	if target < 0:
		_transitioning = false
		return
	_visited_rooms.append(target)
	room_index = target
	player.health.heal(1)
	_build_room()
	# 【Bug 2 的修法】换房必须复位震动 + 清掉残留 offset + 让相机直接落位。
	# 放在 `_build_room()` **之后**：BOARD 建议放在之前，但那样相机被拨到的是
	# **旧房间**的玩家位置，下一帧照样会滑过去 —— 复位要针对"玩家已经在新房间"
	# 这个状态。（`_reset_shake` 里会同时设 `camera.global_position` 再 `reset_smoothing()`）
	_reset_shake()
	hud.show_message("第 %d 间" % (room_index + 1), 1.2)

# ================================================================ 镜头
## 震动 trauma 的上限（防御性，不是主要手段）。
##
## 【为什么从 6.0 降到 1.6】6.0 是旧值，配 `* 11.0` 的像素系数意味着
## 顶到上限时单轴线性能到 ±66px —— 视口只有 360 高，等于**占屏 18%**，
## 玩家原话是"攻击时屏幕震动实在太大了"。
## 1.6 只是兜底：真正的幅度控制靠武器的 `shake` 值与下面的**平方**。
const SHAKE_CAP := 1.6
## trauma 每秒衰减量。从 2.6 提到 3.2：衰减 6.0→0.01 原本要 2.3 秒，
## 那段"余震"正是换房间时"画面还在漂"的来源之一。
const SHAKE_DECAY := 3.2
## trauma → 像素的系数。配合**平方**使用（见 `_update_camera`）。
const SHAKE_PIXELS := 12.0
## 「屏幕震动」三档的幅度倍率：0 = 关 / 1 = 弱 / 2 = 标准。
## 【为什么关也用 0 倍率走同一条路径】少一个分支就少一处"某个入口忘了判"的可能。
const SHAKE_SCALE := [0.0, 0.5, 1.0]
## 低于这个 trauma 就直接归零，避免相机永远停在亚像素抖动上
const SHAKE_EPSILON := 0.01
## 【task-75 段4 / `§2-F`】**Boss 进入强度档2** 那一下的震屏强度（与玩家开火共用 `_shake` 通路）。
## ⚠ 规格只写"震屏（`_shake`，已有）"、⛔ 没给数值 ⇒ 这是一条**纯表现**参数：
##   它受设置里的三档倍率（`SHAKE_SCALE`）与 `SHAKE_CAP` 约束，⛔ 任何玩法判据都不许读它
##   （`§5-A ⑯`："动画 / 染色 / 震屏**不影响判定时序**"）。
const SHAKE_BOSS_ENRAGE := 1.0

func _configure_camera() -> void:
	# limit 是**拷贝出去的值**：arena_size 一变就必须重新调本函数，
	# 否则开发者模式的大房间会被 864×544 的旧 limit 钉住（镜头只能在小范围里动）
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(arena_size.x)
	camera.limit_bottom = int(arena_size.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	# 【C32 / `DECISIONS.md` D-32】贴着房间边时，`limit_*` 对**平滑后的目标**也生效。
	# 不开的话：`position_smoothing_enabled` 会把相机滑到限位外，再由 limit 硬夹回来，
	# 表现就是贴墙时"卡一下再弹"。视口 640×360 < 房间 864×544 ⇒ 这条必然被触发。
	camera.limit_smoothed = true
	# 【C32 / arch 评审】limit 一变就**立刻**把相机落位，不要带着旧的平滑状态滑过去 ——
	# 换房间 / 进开发者大房间都是**跳变**语义（与 `_next_room()` 里 `_reset_shake()` 一致）。
	# `reset_smoothing()` 只清平滑状态、不改 limit，代价可忽略。
	camera.reset_smoothing()

## 把镜头震动**彻底**复位。
##
## 【为什么光把 `_shake` 归零不够】`camera.offset` 还留着上一帧的随机偏移；
## 而 `position_smoothing_enabled = true` 让相机位置是"滑过去"的。
## 两者叠加的表现就是换房间时"画面歪着漂一段"—— 用户报的 Bug 2 就是这个。
##
## 【为什么这里还要设 camera.global_position】`reset_smoothing()` 清的是
## **当前 global_position** 的平滑状态。如果不清之前先把它拨到玩家身上，
## 清的就是旧位置，下一帧照样从旧位置滑到新房间。
func _reset_shake() -> void:
	_shake = 0.0
	if camera == null:
		return
	camera.offset = Vector2.ZERO
	if player != null and is_instance_valid(player):
		camera.global_position = player.global_position
	camera.reset_smoothing()

## 【`D-225` 用户 2026-10-21】狙击枪 ⇒ 镜头以**鼠标**为中心，但要保证玩家仍在屏幕内。
## 取鼠标与玩家的中点会走极端（鼠标贴到玩家身上时镜头等于没动），所以直接用鼠标位置，
## 再把镜头夹在"玩家 ± (半屏 − 边距)"里：玩家永远离屏幕边缘至少 `SNIPER_CAM_MARGIN` 像素。
const SNIPER_CAM_MARGIN: float = 96.0

func _sniper_camera_active() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var w: WeaponData = player.current_weapon()
	return w != null and w.mouse_centered_camera

func _mouse_camera_target() -> Vector2:
	var mouse := get_global_mouse_position()
	if player == null or not is_instance_valid(player):
		return mouse
	# 半屏（640×360 / 2）减边距 = 镜头相对玩家能偏出去的最大距离
	var half := Vector2(
		maxf(0.0, _view_size().x * 0.5 - SNIPER_CAM_MARGIN),
		maxf(0.0, _view_size().y * 0.5 - SNIPER_CAM_MARGIN))
	return Vector2(
		clampf(mouse.x, player.global_position.x - half.x, player.global_position.x + half.x),
		clampf(mouse.y, player.global_position.y - half.y, player.global_position.y + half.y))

func _view_size() -> Vector2:
	# 镜头不做缩放（`zoom = 1`）⇒ 视口尺寸就是世界上能看到的大小
	return get_viewport_rect().size

func _update_camera(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if _sniper_camera_active():
		camera.global_position = _mouse_camera_target()
	else:
		camera.global_position = player.global_position
	# 【task-35 / C-相机】**相机位置取整**（默认关，等 A/B 数据决定是否转正，见 `roles/code.md §32`）。
	# 目的：`position_smoothing_enabled` 会让相机停在小数坐标上 ⇒ 世界相对屏幕的位移速率逐帧不匀
	#（用户报的"走路一抖一抖"）。取整后相机只在整像素上移动。
	# ⚠ **纯渲染/取景**：不参与任何判定（`D-21`/`D-22`）；`camera.offset`（震屏）不受影响。
	if camera_pixel_snap:
		camera.global_position = camera.global_position.round()

	# 「屏幕震动」三档。0 档直接清干净——**切换档位要即时生效**，
	# 不能等残留 trauma 自己衰减完。
	var scale := _shake_scale()
	if scale <= 0.0:
		_shake = 0.0
		camera.offset = Vector2.ZERO
		return

	_shake = maxf(0.0, _shake - delta * SHAKE_DECAY)
	if _shake > SHAKE_EPSILON:
		# 【trauma 平方】小震动明显更轻、大震动仍保留分量。
		# 线性的话手枪和霰弹枪的观感差距会被"整体都很晃"淹没。
		var strength := _shake * _shake * SHAKE_PIXELS * scale
		camera.offset = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * strength
	else:
		_shake = 0.0
		camera.offset = Vector2.ZERO

## 当前设置档位对应的幅度倍率
func _shake_scale() -> float:
	if App.settings == null:
		return SHAKE_SCALE[1]
	return SHAKE_SCALE[clampi(App.settings.screen_shake_level, 0, SHAKE_SCALE.size() - 1)]

## 【Bug 1 的修法】同一时刻**只保留最强的一次**，不累加。
##
## 原来是 `minf(_shake + shake, 6.0)`。验算：冲锋枪 0.55/发 @ 0.075s
## ⇒ 输入 +7.3/s，衰减只有 2.6/s ⇒ 净增 +4.7/s ⇒ **约 1.3 秒顶到上限**，
## 之后只要不停火就一直保持最大抖动。
## 改成 `maxf` 后，连射时恒定在该武器的强度，**不会越打越抖**（可预测）。
func _on_player_fired(shake: float) -> void:
	_shake = minf(maxf(_shake, shake), SHAKE_CAP)

## 【task-75 段4 / `§2-F` 表现】Boss 进入强度档2 ⇒ 震一下。
## ⚠ 走**与玩家开火同一条** `_shake` 通路（同款 `minf(maxf(...))`）⇒ 设置里的三档倍率、
##   `SHAKE_CAP`、逐帧衰减、`_reset_shake()` 全部自动复用，⛔ 不开第二条相机抖动路径。
## ⚠ 它是**纯表现**：即使这条接线断了（Boss 侧会 `push_warning`），玩法判定一个都不受影响。
func _on_boss_enraged() -> void:
	_shake = minf(maxf(_shake, SHAKE_BOSS_ENRAGE), SHAKE_CAP)

# ================================================================ 死亡 / 结算
func _on_player_died() -> void:
	# 死亡瞬间停震：死亡动画期间画面还在抖会显得很廉价，也影响看结算
	_reset_shake()
	hud.show_message("你死了", 2.0)
	# 记下局号：等待期间玩家按了 R 重开的话，这个协程醒来时就不该再结算一次
	var id := _run_id
	await get_tree().create_timer(1.2).timeout
	if id != _run_id:
		return
	_finish_run()

## 结束本局：结算局外奖励 → 落盘 → 去结算界面。
##
## 【自动保存的唯一时机】Record 08-001 明确：「**结算时**（一局结束必然存一次）」。
## 所以这里是本工程**唯一**写游戏存档的地方（将来的解锁/购买也走 App.persist_save）。
## 绝不每帧写盘 —— 文件 IO 是同步的，会造成卡顿。
##
## 【task-75 段4 / `04-003 ⑧`】**通关 / 死亡在数据层区分、界面本轮不区分**：
## `won` 是**默认参数**（玩家死亡链的调用点一个字不改，靠默认值拿到 `false`），
## 通关时 `App.last_run["won"] == true`。⚠ `total_runs` 两种都 +1（`record_run()` 不动）。
func _finish_run(won: bool = false) -> void:
	# 结算前停震：切场景那一帧还带着 offset 会让结算界面第一帧是歪的
	_reset_shake()
	# 【`D-195`】房间数改成**跨大关累计**（打到第 2 关第 0 房 = 9，而不是 0）；
	# 大关序号一并落进 `last_run`，结算屏可以显示"这一局走到第几关"。
	# 【`D-266`】持有通关：赢了就把手里两把武器各记一次（同一把占两槽只记一次）。
	if won and player != null and player.weapons != null:
		var counted: Dictionary = {}
		for w in player.weapons.weapons:
			if w == null:
				continue
			var wid := String(w.id)
			if counted.has(wid):
				continue
			counted[wid] = true
			App.save_data().bump_weapon_stat(wid, "clears")
	var rooms_total := rooms_reached()
	# 【`D-214`】局外货币 faucet：小兵击杀 + 剩余金币//100 + 关卡数*10（公式在 `SaveData`）
	var rewards := App.save_data().record_run(rooms_total, run_kills, run_minion_kills,
		run_gold, current_stage())
	# 【`D-274`】角色局外经验：按本局进度发（房间数 / 打到的关 / 是否通关），公式在 `MetaProgress.run_exp()`。
	# ⚠ 唯一累加点是 `SaveData.add_character_exp()`；这里只把结果塞进 `last_run` 给结算屏显示。
	var char_id := String(player.character.id) if (player != null and player.character != null) else "ranger"
	# ⚠ 测试态不发角色经验：`App.test_mode` 下各组的 Boss 结算会把默认角色一路顶到满级，
	# 污染后面所有依赖局外等级的用例（D-236 二档数值 / D-206 加成）。经验曲线与升级本身
	# 由 g17 直接调 `add_character_exp()` 验，⛔ 不靠"顺路结算"去覆盖。
	var char_exp := MetaProgress.run_exp(rooms_total, current_stage(), won) if not App.test_mode else 0
	var char_levels_gained := App.save_data().add_character_exp(char_id, char_exp)
	rewards["character_id"] = char_id
	rewards["character_exp"] = char_exp
	rewards["character_levels_gained"] = char_levels_gained
	rewards["character_level"] = App.save_data().character_level(char_id)
	rewards["rooms"] = rooms_total
	rewards["kills"] = run_kills
	rewards["won"] = won
	rewards["stage"] = current_stage()
	App.last_run = rewards
	App.persist_save()
	# 【task-67 / `Design/18 §8.4`】局末 → `settle`（`§8.1` key 清单第 5 个）
	Bgm.play_key(&"settle")
	App.goto_settlement()

## 【task-75 段4 / `04-003 ①②④`】**Boss 死 ⇒ 本局结束**（`D-150`）。
## ⭐ 与 `_on_player_died()` **完全同款**：1.2 s 延迟 + `_run_id` 防重入 ⇒ `_finish_run(true)`；
##   差别只有"谁触发"（这里是 Boss 的 `died` 信号，那里是玩家的 `died`）。
## ⚠ 1.2 s 的另一个作用：Boss 的死亡演出（`_play_death()` 约 0.26 s 后 `queue_free()`）已经在
##   结算之前结束 ⇒ 结算画面背后不会还站着一只 Boss（`04-003 ⑤`）。
## ⚠ ⛔ 不在这里（也不在任何 Boss 房路径里）调 `_open_doors()`：Boss 房**不存在"门已开"这个状态**。
func _on_boss_died() -> void:
	_reset_shake()
	hud.show_message("击败哥布林王！", 2.0)
	# 记下局号：等待期间玩家按了 R 重开（`_start_run()` 会 `_run_id += 1`）⇒ 这个协程醒来时
	# 不该再结算一次（与 `_on_player_died()` 同一条防重入闸门）。
	var id := _run_id
	await get_tree().create_timer(1.2).timeout
	if id != _run_id:
		return
	# 【`D-195` 2026-10-18 用户裁决「打完 Boss 直接续到第 2 关」】
	# 只有**最后一大关**（`Levels.MAX_STAGE`）的 Boss 才结算；否则同一局续到下一关。
	# 【`D-228`】Boss 房也是完美通关的统计房间（E54 收窄后剩的第三类）。
	_grant_perfect_clear(true)
	# 【`D-250`】用户 2026-10-23：「boss奖励还没有捡起来就被传送到第二关了」。
	# Boss 必掉战利品 ⇒ 地上还有东西时**不自动转场**，改成生成传送门、等玩家按 F。
	# 地上干净（理论上只在测试/极端情况出现）⇒ 保持原先的自动转场，行为不变。
	if _has_ground_loot():
		_spawn_boss_portal()
		hud.show_message(_boss_portal_text(), 3.0)
		return
	_advance_or_finish()

## 【`D-250`】Boss 后续：还有下一大关就续关，最后一关就结算。
## ⚠ 自动转场与传送门走**同一个**出口，⛔ 不要在两处各写一份。
func _advance_or_finish() -> void:
	if current_stage() < Levels.MAX_STAGE:
		_advance_stage()
		return
	_finish_run(true)

## 【`D-250`】地上还有没有战利品（武器 / 物品两类拾取物）。
## 只看 `entities` 的子节点：Boss 掉落就挂在它下面，房间一重建就全清。
## 【`D-294`】Boss 专属掉落：哥布林王王冠（一局一次；重复调用无副作用）
func _spawn_boss_crown(at: Vector2) -> void:
	if _crown_dropped:
		return
	_crown_dropped = true
	var item := EquipmentData.make_goblin_king_crown()
	var drop := ItemPickup.new()
	drop.setup(item, _pickup_radius(ItemPickup.DEFAULT_RADIUS))
	entities.add_child(drop)
	drop.global_position = at
	hud.show_message("哥布林王掉落了「哥布林王王冠」！", 2.4)


func _has_ground_loot() -> bool:
	if entities == null:
		return false
	for c in entities.get_children():
		if c is ItemPickup or c is WeaponPickup:
			return true
	return false

## 【`D-250`】地上战利品还在 ⇒ 在 Boss 房中央生成传送门，等玩家按 F。
func _spawn_boss_portal() -> void:
	_boss_advance_pending = true
	if boss_portal != null and is_instance_valid(boss_portal):
		return
	boss_portal = _spawn_quiet_interactable(Interactable.Kind.PORTAL, Vector2(0.5, 0.42),
		Color(1.0, 0.85, 0.35), "BossPortal")
	if boss_portal != null:
		boss_portal.pickup_radius = 44.0

## 【`D-250`】传送门提示文案（最后一关 = 结束本局）。
func _boss_portal_text() -> String:
	if current_stage() < Levels.MAX_STAGE:
		return "战利品捡完后按 F 前往第 %d 关" % (run_stage + 1)
	return "战利品捡完后按 F 结束本局"

## 【`D-250`】是否正在等玩家按 F 离开 Boss 房（测试断言用）。
func boss_advance_pending() -> bool:
	return _boss_advance_pending

## 【`D-195`】打完本大关 Boss ⇒ **同一局**续到下一大关的第一个房间。
##
## 【为什么是"直接重建房间"而不是"走门"】Boss 房按 `D-168` **没有门**（右墙整面实墙）⇒
## 没有"走出去"这个动作可复用；而 `_build_room()` 已经把"清场 / 挪玩家 / 建墙 / 刷怪 /
## 更新 HUD / 切 BGM / 画房图"全做完（换房也走它）⇒ 这里只负责把**关卡级状态**换掉，再交给它。
##
## 【保留什么】同一局 ⇒ **血量 / 金币 / 材料 / 装备 / 背包 / 击杀数全部保留**
##（`room_index` 归零只是"新大关从头开始"，不是"新一局"）。
## ⛔ **不额外回血**：回血规则（`Design/02 02-018`：掉落物 / 商人）还没定，
##   不在这里自造"过关 +N 血"这类数值；普通换房的 `heal(1)` 属于既有裁决，本函数不跟。
##
## 【"同族强化"】名单仍是哥布林 4 型（`Level2` 只有波数上调，见 `level2.gd` 头注释）。
func _advance_stage() -> void:
	# 【`D-283`】先把本大关实际走了几间记下来（`rooms_reached()` 的跨大关累计靠它）
	_rooms_before_stage += current_level.room_types.size()
	run_stage += 1
	current_level = _layout_for_stage(run_stage)
	_visited_rooms.clear()
	_visited_rooms.append(0)
	enemy_roster = _roster_for_level(current_level)
	boss_type_id = current_level.boss_type_id
	arena_size = current_level.arena_size
	room_index = 0
	# 从 Boss 房出来没有门在过渡 ⇒ 清掉"正在换房"标记（否则走进新房间的门会被它拦一次）
	_transitioning = false
	# limit 是拷贝出去的值 ⇒ 换关（可能换场地尺寸）必须重新配一次
	_configure_camera()
	_build_room()
	# 与 `_next_room()` 同一条纪律：`_build_room()` 之后复位震动（相机已经跟着玩家到新房间了）
	_reset_shake()
	hud.show_message("第 %d 关" % run_stage, 2.0)
	# 【`D-196`】Boss 经验只记账不弹界面（死亡链里不能暂停）⇒ 续关、房间建好后在这里补弹。
	_maybe_open_upgrade()

## 本局**走到过的最远房间数**（跨大关累计；结算的 `rooms` / `best_room` 用它）。
## 第 1 关 = `room_index`（与 `D-195` 之前逐位一致，既有断言不受影响）；
## 打到第 2 关第 0 房 = 第 1 关的房间总数（9）+ 0。
func rooms_reached() -> int:
	## 【`D-283`】之前各大关的房间数在推进时**实测累加**，⛔ 不再回头查 `Levels.for_stage(s)`：
	## 测试用 `debug_level_override` 换过关卡数据时，寄存器里的数和正式表会不一致。
	return _rooms_before_stage + room_index

# ================================================================ 生成工具
func _make_rect_shape(size: Vector2) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	return shape

func _make_rect_visual(size: Vector2, color: Color) -> Polygon2D:
	# 运行时 new 出来的节点必须显式命名，否则会得到 @StaticBody2D@27 这种
	# 自动编号，调试时在远程场景树里根本认不出谁是谁
	var vis := Polygon2D.new()
	vis.name = "Visual"
	var h := size * 0.5
	vis.polygon = PackedVector2Array([
		Vector2(-h.x, -h.y), Vector2(h.x, -h.y),
		Vector2(h.x, h.y), Vector2(-h.x, h.y),
	])
	vis.color = color
	return vis
