class_name PlayerController
extends CharacterBody2D

## ============================================================================
## 玩家控制器
## ============================================================================
##
## 【职责边界 —— 只做三件事】
##   1. 读输入，算出移动速度
##   2. 维护状态机（MOVE / ATTACK / DASH / DEAD）
##   3. 把各个组件接起来，并把它们的状态反映到画面上
##
## 【明确不负责】
##   移动/瞄准的具体算法 → 组件
##   开火与近战时序       → WeaponHolder
##   血量与伤害           → Health / Hurtbox
##   近战判定             → Hitbox
##   瞄准辅助             → AutoAim
##   位移技能             → DashAbility
##
## 想改手感先看 @export 参数，想改交互逻辑再看对应的组件文件。
##
## 【俯视角与横版最根本的区别】
##   横版：朝向只有一个（面朝哪 = 往哪打）
##   俯视：**移动方向和瞄准方向完全独立**（双摇杆）
## 所以这里没有 facing，只有 move_input 和 aim_direction 两条互不相干的向量。

signal died
## 开火时广播，游戏主控订阅它做镜头震动
signal fired(shake: float)

# 特效素材（assets/fx/）
const FX_MUZZLE: SpriteFrames = preload("res://assets/fx/fx_muzzle_frames.tres")
const FX_DUST: SpriteFrames = preload("res://assets/fx/fx_dust_frames.tres")
const FX_HIT: SpriteFrames = preload("res://assets/fx/fx_hit_frames.tres")

## 【task-11 / `《美术规范》§7.8.2`】手持武器贴图表：**按 `WeaponData.id` 取**（**不按槽位序号**）。
## 全部沿用同一挂点口径：画布 **40 宽**、挂点 = 画布内 **(8,4)** ⇒ 场景节点统一
## `centered = false` + `offset = (−8,−4)`；刀尖/枪口都在 **+29px**（与 `muzzle_offset = 30` 差 1px，
## 见 `roles/code.md §十四`）。
##
## 【task-18】**有贴图就显示贴图** —— 不再要求"必须是近战"：
## 以前 `visible = is_melee and texture != null`，于是远程武器的贴图（枪）取到了也永远不画。
## 现在近战刀与远程枪都靠**这张表**决定显示，`is_melee` 只用于决定"要不要退回程序绘制的枪多边形"。
const HELD_TEXTURES: Dictionary = {
	"katana": preload("res://assets/sprites/weapon_katana_held.png"),
	"pistol": preload("res://assets/sprites/weapon_pistol_held.png"),
	"smg": preload("res://assets/sprites/weapon_smg_held.png"),
	"shotgun": preload("res://assets/sprites/weapon_shotgun_held.png"),
}

## 【task-34 / S1】**9 把新武器**的手持贴图候选路径（**canonical 优先、暂存兜底**）。
##
## 【为什么不用 `preload`】这 9 张现在只在**暂存目录** `res://AI-post/<id>_held.png`
## （组长出的素材，按约定最终会落到 `assets/sprites/weapon_<id>_held.png`）。
## 直接 `preload("res://AI-post/...")` 会在组长搬家的那一刻**编译期**炸掉；
## 用"候选路径 + 运行期解析"则搬家前后**都不用改代码**。
## ⚠ 挂点口径与旧 4 把一致：**画布内 (8,4)** ⇒ 场景统一 `centered = false` + `offset = (−8,−4)`。
const HELD_TEXTURE_CANDIDATES: Dictionary = {
	"sword": ["res://assets/sprites/weapon_sword_held.png", "res://AI-post/sword_held.png"],
	"dagger": ["res://assets/sprites/weapon_dagger_held.png", "res://AI-post/dagger_held.png"],
	"rapier": ["res://assets/sprites/weapon_rapier_held.png", "res://AI-post/rapier_held.png"],
	"spear": ["res://assets/sprites/weapon_spear_held.png", "res://AI-post/spear_held.png"],
	"bow": ["res://assets/sprites/weapon_bow_held.png", "res://AI-post/bow_held.png"],
	"rifle": ["res://assets/sprites/weapon_rifle_held.png", "res://AI-post/rifle_held.png"],
	"sniper": ["res://assets/sprites/weapon_sniper_held.png", "res://AI-post/sniper_held.png"],
	"laser": ["res://assets/sprites/weapon_laser_held.png", "res://AI-post/laser_held.png"],
	"staff": ["res://assets/sprites/weapon_staff_held.png", "res://AI-post/staff_held.png"],
	# 【`D-245`】奥术发射器：手枪贴图调色版（未额外消耗生成额度）
	"arcane_launcher": ["res://assets/sprites/weapon_arcane_launcher_held.png"],
	# 【`D-248`】木制法杖：法杖贴图调木色（未额外消耗生成额度）
	"wooden_staff": ["res://assets/sprites/weapon_wooden_staff_held.png"],
	# 【`D-249`】第一大关四把哥布林武器（原贴图调哥布林绿/骨色，未额外消耗生成额度）
	"goblin_short_sword": ["res://assets/sprites/weapon_goblin_short_sword_held.png"],
	"goblin_spear": ["res://assets/sprites/weapon_goblin_spear_held.png"],
	"goblin_bow": ["res://assets/sprites/weapon_goblin_bow_held.png"],
	"goblin_shaman_staff": ["res://assets/sprites/weapon_goblin_shaman_staff_held.png"],
	# 【`D-247`】训练木剑：刀的贴图调木色（未额外消耗生成额度）
	"training_wood": ["res://assets/sprites/weapon_training_wood_held.png"],
	"mummy_staff": ["res://assets/sprites/weapon_mummy_staff_held.png"],
	"mummy_limb": ["res://assets/sprites/weapon_mummy_limb_held.png"],
	"viscera_launcher": ["res://assets/sprites/weapon_viscera_launcher_held.png"],
	# 【`D-302`】升级链产物：奥术手套（金）/ 宝石法杖（紫）—— 旧贴图调色，零生成额度
	"arcane_gauntlet": ["res://assets/sprites/weapon_arcane_gauntlet_held.png"],
	"gem_staff": ["res://assets/sprites/weapon_gem_staff_held.png"],
}

## 手持贴图解析缓存（`id → Texture2D`，**没解析到也缓存 null**，免得每帧探测磁盘）
static var _held_texture_cache: Dictionary = {}

## 取某个武器 id 的手持贴图：**旧 4 把走 `HELD_TEXTURES`（preload）**，
## 其余按 `HELD_TEXTURE_CANDIDATES` 的候选路径惰性解析；都没有 ⇒ `null`（调用方退回程序绘制的枪）。
static func held_texture(id: StringName) -> Texture2D:
	if HELD_TEXTURES.has(id):
		return HELD_TEXTURES[id]
	if _held_texture_cache.has(id):
		return _held_texture_cache[id]
	var tex: Texture2D = null
	for p: String in HELD_TEXTURE_CANDIDATES.get(id, []):
		if ResourceLoader.exists(p):
			tex = load(p) as Texture2D
			break
	if tex == null and HELD_TEXTURE_CANDIDATES.has(id):
		push_warning("[Player] 武器 %s 的手持贴图没找到（候选：%s）"
			% [id, str(HELD_TEXTURE_CANDIDATES[id])])
	_held_texture_cache[id] = tex
	return tex

## 有手持贴图的全部 id（测试/预览用；= 旧 4 + 新 9）
static func held_texture_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in HELD_TEXTURES:
		out.append(k)
	for k in HELD_TEXTURE_CANDIDATES:
		if not out.has(k):
			out.append(k)
	return out

# ---------------------------------------------------------------- task-34 / S1：手持武器的"动作"
## 手持贴图的挂点偏移（= 画布内挂点 `(8,4)` 的反向）。**场景里的 `offset` 初值就是它**；
## 挥砍位移写在 `offset`（而不是 `position`）上，是因为 `visual_height` 每帧会重写
## `HeldWeapon.position`（抬升），**两者共用一个属性会互相覆盖**。
const HELD_ANCHOR := Vector2(-8.0, -4.0)

## 【`D-254`】个别武器的手心点/基准朝向不在默认值上：
##  · 弓（`bow` / `goblin_bow`）贴图是"弧朝上、弦在下方"的整张弓，默认挂点 (8,4) 落在**弓梢**上 ⇒
##    看起来像捏着弓角。握把在贴图中央 (22,9)，且基准要转 −90°，让"弦"朝向准星（箭沿 +X 射出）。
##  用户 2026-10-24 反馈：「拿弓的姿势有问题，现在拿的不是弓臂而是弓的角」。
const HELD_ANCHOR_OVERRIDES: Dictionary = {
	&"bow": Vector2(22.0, 9.0),
	&"goblin_bow": Vector2(22.0, 9.0),
}
const HELD_ROTATION_OVERRIDES: Dictionary = {
	&"bow": -PI * 0.5,
	&"goblin_bow": -PI * 0.5,
}

## 这把武器的手持挂点（`HeldWeapon.offset` 初值，= −手心点）。
static func held_anchor_for(id: StringName) -> Vector2:
	var a: Vector2 = HELD_ANCHOR_OVERRIDES.get(id, Vector2(8.0, 4.0))
	return -a

## 这把武器"静止姿态"的基准旋转（近战挥砍 / 远程后坐都在这个基准上叠加）。
static func held_rotation_for(id: StringName) -> float:
	return float(HELD_ROTATION_OVERRIDES.get(id, 0.0))
## 挥砍时刀/剑扫过的角度幅度 = `melee_arc_deg/2 × 这个系数`（0.45 ⇒ 武士刀 120° ⇒ ±27°）
const SWING_ARC_SCALE: float = 0.45
## 挥砍中段"往前拱"的像素（让手部沿一条浅弧走，而不是纯转）
const SWING_BOW: float = 5.0
## 远程开火后坐：沿 −X 后退的像素与回位时长（表现层，不影响子弹/判定）
const RECOIL_PX: float = 3.0
const RECOIL_TIME: float = 0.10
## 【用户口径 2026-10-17 m08545】狙击枪「不能移动中射击」 = **按住开火期间禁止移动**
##（举枪瞄准 → 人被钉住），⛔ 不是"移动中扣不动扳机"。
## ⇒ 不再需要速度门槛常量：判据 = "当前武器 `requires_stationary` + 开火键按住"。

enum State { MOVE, ATTACK, DASH, DEAD }

# ---------------------------------------------------------------- 移动
@export_group("移动")
## 《美术规范》§4.1：zoom = 1.0 ⇒ 1 世界单位 = 1 画布像素。
## 180 = 每秒 5 个身位（角色 36px）。改尺度时这里要跟着 ×0.75。
@export var max_speed: float = 180.0
@export var accel: float = 2100.0
@export var friction: float = 2400.0
## 近战挥砍时的移速倍率。俯视角里完全锁死移动非常难受，所以只减速不禁止。
@export var melee_move_scale: float = 0.28
## 被击中时的击退速度
@export var knockback_velocity: float = 150.0
## 受击后的无敌时间（防止被一串子弹连死）
@export var hit_invincible_time: float = 0.5

# ---------------------------------------------------------------- 视觉
@export_group("视觉")
@export var aim_line_length: float = 120.0
## 受击闪白的强度。`modulate` 是**乘法**，所以用 >1 的值把像素"烧白"。
## （现在视觉是 AnimatedSprite2D，没有 Polygon2D 的 color 属性可用。）
@export var flash_boost: float = 3.0

# ---------------------------------------------------------------- task-32 / Q1：8 方向朝向
@export_group("8 方向朝向（task-32 / Q1）")
## 用 8 方向图集（`Visual/DirSprite`）做**朝向展示**；关掉就回到 `Visual/Body` 的 14 帧动画画面。
##
## 【为什么两套并存而不是替换】`player_frames.tres` 的 14 帧（idle/walk/dash/fire/melee/hurt/dead）
## 承载**动作**，多条断言钉着它；新的 8 方向图集目前只有**静态朝向**。
## ⇒ 默认：朝向图显示、动画图隐藏；`false` 时完全回到旧行为（也是一键回滚口）。
@export var use_8dir_art: bool = true

# ---------------------------------------------------------------- task-33 / R1：动作动画
@export_group("动作动画（task-33 / R1）")
## 打开动作动画（`anim_<动作>.png` 横向帧表）。关掉就回落到"8 方向静态帧 / 旧 14 帧动画"。
@export var use_action_anim: bool = true
## 动作 → 素材路径的**覆盖表**（默认见 `ANIM_PATHS_DEFAULT`）。
## 【为什么要可覆盖】① 测试要能注入**合成帧表**、或指向尚未搬运的管线产物，不必先有正式素材；
## ② 素材改名/换目录时不用改代码。
@export var anim_paths: Dictionary = {}
## 多方向素材的根目录**覆盖**（空 = 用常量 `ANIM_DIR_ROOT`）。
## 【为什么要可覆盖】测试要能制造"方向表缺失"的场景（把根指到空目录）来验证降级路径 ——
## 8 个方向现在都齐了，否则"缺图回退"这条只能靠删素材来测。
@export var anim_dir_root: String = ""

# ---------------------------------------------------------------- task-36 / U1：使用手持物（Z）
@export_group("手持物（task-36 / U1）")
## 使用前提：**多少秒未受伤**（`Design/02` 的 E12/E42/E48，均已结案）。
## 可被角色特质缩短 ⇒ 真正读的是 `held_safe_time()`（预留接口），不要直接读这个 export。
@export var held_safe_time: float = 5.0
## 回血总量与"站住回满"所需秒数。
## ⚠ **占位数值**：设计只给了三条规则（回血 / 移动减缓 / 受伤中断），**没给数值**，
## 且 `EquipmentData` 目前**没有治疗量字段** ⇒ 这两个数等设计定案后替换。
## 【task-40】回血**总量 = 上限 × 本比例**？
## ⚠ **本轮不改口径（组长 rev2 明令）** —— 这里只写**我的建议**，等设计一次定案：
##   **建议：`回血 = 上限 × 12.5%`（即上限 8 时 1 点、上限 24 时 3 点）**，理由：
##   ① 固定 3 点在小上限（6~8）里是"半条命"，在大上限（100+）里是 0.6% ⇒ **同一个数值两种体验**，
##      量级必然漂；② 按比例后，"喝一口"永远等于"约 1/8 条血"，**玩家可预期**；
##   ③ 与"5 秒未受伤 + 攻击中不能用 + 受伤中断"三条限制配套时，1/8 条血/2 秒是合理强度。
##   ⚠ **`EquipmentData` 没有治疗量字段** ⇒ 若要"不同血药回不同量"，得先加字段（后续片）。
@export var held_heal_percent_hint: float = 0.125
## 回血总量（**固定点数**）：`≤ 0` 时按 `held_heal_percent_hint` × 上限取整（见 `held_heal_points()`）。
@export var held_heal_amount: float = 3.0
@export var held_heal_duration: float = 2.0
## 移动对回血速率的**线性**衰减：站住 = 100%，全速 = 本值（`Design/02` E48 的 30%）
@export var held_heal_move_scale: float = 0.30

# ---------------------------------------------------------------- P-01 视觉高度轴
@export_group("视觉高度轴")
## 【P-01 预留接口】**浮空时是否仍可被命中。默认 `true` = 与实现前完全一致**
## （抛起只是渲染，照旧命中 —— `Design/01-005` §⑤ 按"不影响"执行）。
## 置 `false` 时才真的免疫，留给将来"跳跃无敌帧"之类的需求。
@export var airborne_hittable: bool = true
## 落地扬尘的高度门槛（px）。太矮的落地不反馈，否则小击退会一直扬尘。
@export var min_landing_fx_height: float = 10.0

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var visual: Node2D = $Visual
## 【task-38 / BUG-2-B】影子（`Visual/Shadow`）—— 与障碍物重叠时按几何裁剪它的多边形
@onready var shadow: Polygon2D = get_node_or_null("Visual/Shadow") as Polygon2D
@onready var body: AnimatedSprite2D = $Visual/Body
## 【task-32 / Q1】8 方向朝向图（`Visual/DirSprite`，512×64 = 8 帧 × 64×64）。
## 场景里没有时返回 `null` ⇒ 一切照旧走 `body`（别的场景/旧场景不会因此崩）。
@onready var dir_sprite: Sprite2D = get_node_or_null("Visual/DirSprite") as Sprite2D
## 【task-33 / R1】动作动画帧表（贴图与帧数在运行时装，见 `_update_action_anim()`）
@onready var anim_sprite: Sprite2D = get_node_or_null("Visual/AnimSprite") as Sprite2D
@onready var aim_pivot: Node2D = $AimPivot
@onready var gun_poly: Polygon2D = $AimPivot/Gun
@onready var melee_arc: Polygon2D = $AimPivot/MeleeArc
## 【task-11 / `《美术规范》§7.8.2`】手持武器贴图。与 `gun_poly` **互斥**：近战显示它、远程显示枪。
## 挂点/朝向写死在场景里（`centered = false` + `offset = (−8,−4)` = 把画布内挂点 (8,4) 挪到节点原点）。
@onready var held_weapon: Sprite2D = $AimPivot/HeldWeapon
@onready var melee_hitbox: Hitbox = $AimPivot/MeleeHitbox
@onready var melee_shape: CollisionShape2D = $AimPivot/MeleeHitbox/CollisionShape2D
@onready var aim_line: Line2D = $AimLine
@onready var target_marker: Sprite2D = $TargetMarker
@onready var auto_aim: AutoAim = $AutoAim
@onready var weapons: WeaponHolder = $WeaponHolder
@onready var dash: DashAbility = $DashAbility
## 【task-13 / C27】装备栏（16 槽）与背包（**25 格**，`D-65`）。**挂成子节点**（见 `player.tscn` 的说明），
## 本文件只做两件事：① 把 `WeaponHolder` 注入 `Loadout`（武器槽是委托关系，不存第二份）；
## ② **每帧读合计值**并把 4 项接到实际用法上（其余 12 项留钩子，见下面的说明块）。
@onready var loadout: Loadout = $Loadout
@onready var inventory: Inventory = $Inventory
## P-01 视觉高度轴。场景里没挂的话为 null，一切照旧（高度只影响渲染）
@onready var visual_height: VisualHeight = get_node_or_null("VisualHeight") as VisualHeight

var character: CharacterData = null
## 影子被障碍物挡住时，把顶点推出矩形边缘的**额外量**（0.5px：让推出来的点在矩形外、
## 且不沿边缝抖动）
const SHADOW_CLIP_PUSH: float = 0.5
## 回血光环的颜色（**取自 `palette.gd`**：治疗绿 —— 不在调色板里的颜色不许出现在画面里）
const HEAL_RING_COLOR := Color(0.545, 0.902, 0.588)     # `#8BE696`

var state: State = State.MOVE
## 当前瞄准方向（已被自动瞄准修正过）
var aim_direction: Vector2 = Vector2.RIGHT
## 【用户口径 2026-10-17 m08545】上一帧是否因为"举枪瞄准"被锁住了移动
##（测试读口；⛔ 不参与玩法）。
var _movement_locked: bool = false

## 上一帧移动是否被"按住开火"锁住（狙击枪专用读口）。
func movement_locked() -> bool:
	return _movement_locked

# ================================================================ task-38 / BUG-2-B：影子裁剪
## 障碍物矩形（**世界坐标**，由 `game.gd::_rebuild_obstacle_visuals()` 注入）。
## 【用途】影子与它们相交时**裁剪掉相交部分**（用户：「影子会被错误地投到本应遮挡住角色的障碍物上」）。
## ⚠ **纯渲染**：这些矩形只用于**画影子**，玩家的碰撞/判定一个都不读它们（`D-21`/`D-22`）。
var _obstacle_rects: Array[Rect2] = []
## 场景里影子多边形的**原始形状**（`_ready()` 时快照一次）——裁剪只是"把落进障碍物的顶点推出来"，
## 没有任何障碍物时**逐点还原**，所以不会与 `task-28` 定稿的双层影子形状漂移。
var _shadow_base: PackedVector2Array = PackedVector2Array()

# ================================================================ task-32 / Q1：8 方向朝向表
## 图集帧下标 → 名义方向（**只用于测试与日志**，不参与运行逻辑）。
## ⚠ 这是**实测**出来的帧序，不是生成时的名义顺序（判据见 `roles/code.md`）：
##   逐帧数"可见眼睛像素"与"头部深色蝴蝶结质心"的位置 —— 有眼睛的是 0/2/5/6/7，
##   没眼睛（背向）的是 1/3/4；侧脸最窄（29px）的是 2/5，眼睛质心一个偏右(37.7)一个偏左(24.1)
##   ⇒ 2 = east、5 = west；6(37.6) = south-east、7(28.0) = south-west；0(11 个眼像素) = south。
const DIR_FRAME_NAMES: Array[StringName] = [
	&"south", &"north", &"east", &"north-east", &"north-west", &"west", &"south-east", &"south-west",
]

## 角度扇区 → 图集帧下标。扇区 = `round(角度 / 45°) mod 8`，**0° = +X = 屏幕右 = east**。
##
## 【为什么是查表而不是"帧序就是角度序"】实测的图集帧序**不是**按角度排的（见上）。
## 表按扇区从小到大写：0°(E) 45°(SE) 90°(S) 135°(SW) 180°(W) 225°(NW) 270°(N) 315°(NE)
## ⇒ 帧下标： 2      6       0       7        5       4        1        3
## ⚠ **0°（朝右）必须落在 `east` 帧（下标 2）** —— 这就是"正反 180°"最容易错的地方。
const DIR_SECTOR_TO_FRAME: Array[int] = [2, 6, 0, 7, 5, 4, 1, 3]

## 把瞄准角度（**弧度**，Godot 口径：+X 为 0、**顺时针为正**，因为 Y 轴向下）换成图集帧下标。
##
## 【为什么提成静态纯函数】朝向错了是"看起来怪但说不出哪怪"的一类 bug（正反 180°、斜向错位），
## 提成纯函数后可以**逐方向断言**（`auto_test.gd::_test_player_a1_and_8dir()`），
## 不必靠截图肉眼看。
static func facing_index(angle: float) -> int:
	var sector := int(roundf(fposmod(rad_to_deg(angle), 360.0) / 45.0)) % 8
	return DIR_SECTOR_TO_FRAME[sector]

## 帧下标对应的方向名（测试/日志用）
static func facing_name(angle: float) -> StringName:
	return DIR_FRAME_NAMES[facing_index(angle)]

# ================================================================ task-33 / R1：动作动画表
## 动作 → 素材路径。⚠ **只在缺图时回退，不在缺图时报错**：素材是"陆续到货"的，
## 写死成 `preload` 会让"图还没到"直接变成**编译期**错误（整个工程跑不起来）。
const ANIM_PATHS_DEFAULT: Dictionary = {
	&"idle": "res://assets/sprites/anim_idle.png",
	&"run": "res://assets/sprites/anim_run.png",
	&"dash": "res://assets/sprites/anim_dash.png",
	&"hurt": "res://assets/sprites/anim_hurt.png",
	&"dead": "res://assets/sprites/anim_dead.png",
	&"fire": "res://assets/sprites/anim_fire.png",
	&"melee": "res://assets/sprites/anim_melee.png",
}

## **单次播放（不循环）**的动作；不在表里的（`idle` / `run`）循环。
## 【为什么 dash 也算单次】冲刺有固定时长（`DashAbility`），单次播完停在最后一帧、
## 由状态机切走，比"边冲边循环"更像一次"突进"。
const ANIM_ONESHOT: Array[StringName] = [&"dash", &"hurt", &"dead", &"fire", &"melee"]

## 每个动作的播放帧率（fps）。**帧数不在这里** —— 帧数一律 `texture.width / 64`（素材可能改）。
##
## 【task-23 / `Design/21 §1.2`】⚠ `melee` / `fire` 这两条**已降级为"自然帧率 / 缺值回退"**，
## **不再是时序来源**：它们的播放速率按
##   `speed_scale = 动画自然时长 / 表现窗口 W`   （见 `anim_window_for()` / `anim_speed_scale()`）
## 缩放 ⇒ **美术增删帧时，帧数变、时序一个字节不动**。
## 改前的病：`melee = 9.4` 是常量 ⇒ 美术把 `melee` 从 7 帧加到 9 帧后，
## 整段动画 = **9 ÷ 9.4 = 0.957 s**，而剑的判定窗口只有 **0.28 s** ⇒ **"挥完了还在挥"**。
const ANIM_FPS: Dictionary = {
	&"idle": 6.0, &"run": 10.0, &"dash": 12.0, &"hurt": 9.0,
	&"dead": 8.0, &"fire": 18.0, &"melee": 9.4,
}

## 【`Design/21 §1.4`】远程开火动画的**表现窗口上限**：`W = min(fire_interval, 本值)`。
## 不设上限的话，狙击枪（1.10 s）会让"开火"这个动作演一秒多；窗口太短又会让动画看不见。
const FIRE_ANIM_WINDOW_CAP: float = 0.24
## 【`Design/21 §1.4`】`fire` 帧表的分段比例 = **抬手 2 / 出膛 1 / 收招 3**（6 帧素材，`§1.4` 钉死）。
## 用它算"按住连发时后续各发跳过抬手段"要从第几帧起播。
const FIRE_WINDUP_SHARE: float = 2.0 / 6.0

## 素材单帧宽度（本批约定 64×64；`hframes = width / 64`）
const ANIM_FRAME_W: int = 64

## `AnimatedSprite2D` 的动画名 → 动作动画名（只有 `walk` 对不上：素材族叫 `run`）
const ANIM_ALIAS: Dictionary = {&"walk": &"run"}

## 【朝向策略（两批素材，同一个状态机）】
##   ① **多方向素材**（`assets/animframes/<动作>/<方向>.png`）到货后：**任何朝向**都能用动画，
##      方向名直接取 `DIR_FRAME_NAMES[facing_index(...)]`（= task-32 实测的那张表）。
##   ② 多方向缺货、只有**南向单表**（`assets/sprites/anim_<动作>.png`）时：**只允许朝南用**，
##      其它 7 个朝向仍用 `DirSprite` 的静态 8 方向帧。
##      【为什么不做镜像】镜像只覆盖东/西两个侧向，对北向（背身）无效 ⇒ 会出现"朝北却在用南向动画"，
##      这种错比"静态帧"更难发现；等方向素材到齐，第 ① 层自动接管，`ANIM_FALLBACK_DIR_FRAME` 就闲置了。
const ANIM_FALLBACK_DIR_FRAME: int = 0     # = `DIR_FRAME_NAMES[0]` = south

## 多方向素材的目录约定（`<动作>/<方向>.png`）
const ANIM_DIR_ROOT := "res://assets/animframes"

## **已校验为"真多方向"**的动作 —— 只有它们才允许用"非南向的方向表"。
##
## 【为什么必须有这张表】某动作的 8 张方向表**数量齐 ≠ 朝向对**：实测过一整批 56 张
## 数量全齐、8 个方向**全都是正面朝向**（提交时同时给了 `custom_start_frame` 与 `directions`，
## 服务端忽略了方向）。那种表用在"朝东"上，玩家看到的是"以为朝东其实朝前"的帧。
## ⇒ 未列在这里的动作**只认南向**（南向单表），其余朝向一律回退**静态 8 方向帧**。
##
## 校验工具：`py tools/verify_dirs.py --root assets/animframes`（逐动作逐方向输出
## bbox 宽 / 面部像素 / 眼质心 x，雷同即 SUSPECT + 退出码 3）。
## 【2026-10-09 最终】**7 个动作全部重出并通过语义校验**（`tools/verify_dirs.py` 7/7 通过：
## 判据 = 存在"看不到脸"的方向 + 眼质心跨度；另外我独立量了**两两最小像素差 14~32**（不是 0）
## ⇒ 8 个方向确实各不相同，不是"数量齐但朝向一样"的那批）。
## ⚠ 若将来某个动作的素材被换回"8 方向同内容"，把那**一个**动作从本表移除即可
##（守门逻辑会立刻让它退回南向单表 + 静态帧，测试也会跟着切成"未校验"分支）。
const ANIM_MULTIDIR_ACTIONS: Array[StringName] = [&"idle", &"run", &"dash", &"hurt",
	&"dead", &"fire", &"melee"]

## 动作动画的**帧推进纯函数**（不碰节点 ⇒ 无素材也能断言）。
## `elapsed_frames` = 已播秒数 × fps（可以是小数）；循环取模，单次**钳在最后一帧**。
## ⚠ 这就是"`dead` 播完停在最后一帧"的实现口径：**不是停表，是钳位**。
static func anim_frame_index(elapsed_frames: float, count: int, looping: bool) -> int:
	if count <= 0:
		return 0
	var i := int(floorf(maxf(elapsed_frames, 0.0)))
	return (i % count) if looping else mini(i, count - 1)

## 某个动作是不是单次播放（不循环）
static func is_oneshot(action: StringName) -> bool:
	return ANIM_ONESHOT.has(action)
## 原始瞄准方向的手动覆写。Vector2.ZERO = 使用鼠标。
##
## 【为什么留这个口子】它不只是给测试用的：
##   1. 无头自动化测试里没有真实鼠标，靠它驱动瞄准，才能测自动瞄准与弹道
##   2. 将来接手柄右摇杆（Record D16）时，直接写这里即可
##   3. 录像回放 / AI 代打同理
## 默认值是零向量，正常游玩完全不经过它。
var aim_override: Vector2 = Vector2.ZERO

var _hitbox_live: bool = false
## 【task-34 / S1】远程开火后坐余量（秒）；`> 0` 时 `HeldWeapon` 沿 −X 后退
var _recoil_t: float = 0.0
## 【task-36 / U1】**距上次受伤的秒数** —— 「5 秒未受伤才能用手持物」缺的就是这一 bit
##（`Health` 只提供 `is_invincible` 布尔 + 无敌时长，没有"多久没挨打"的时间戳）。
var _time_since_damage: float = 999.0
## 【忍者 5 件套 / 用户 2026-10-17】**触发后的冷却**（秒）；`0` = 可再次蓄势。
## 语义：`1.5 s 未受伤`（复用 `_time_since_damage`）**且** `_ninja_cd_left <= 0` ⇒ 蓄势成立，
## 下一次**挥砍出手**时消耗（伤害 ×2）并起算 `NINJA_COOLDOWN`。
## ⚠ 消耗点在 `_apply_melee_stats()`（真正把伤害写进判定框的那一刻），**不在** `melee_damage_of()`
##（后者是纯读取，测试/界面会调它，写副作用会被"看一眼就消耗掉"）。
const NINJA_SET_ID: String = "set_ninja"
## 【`D-294`】哥布林王王冠的召唤：两次召唤之间的冷却（秒）与小怪寿命（秒）
const SUMMON_CD: float = 3.0
const SUMMON_LIFE: float = 30.0
const GOBLIN_SET_ID: String = "set_goblin"
const GOBLIN_FIVE_TIER: int = 5
const NINJA_TIER: int = 5
const NINJA_ARM_DELAY: float = 1.5
const NINJA_COOLDOWN: float = 3.0
const NINJA_DAMAGE_MULT: float = 2.0
var _ninja_cd_left: float = 0.0

## 【背刺（`E61` / `Design/16:159`）】匕首背后的位置加成倍率（`200%`）。
## `Design/05-道具` 建议区间 150%~300%、初值按既有注释的 ×2.0 落地。
const BACKSTAB_MULT: float = 2.0
var _backstab_enabled: bool = false
## 回血通道：`_healing` 是否在回、`_heal_left` 还要回多少点、`_heal_pool` 攒够 1 点就 `heal(1)`
var _healing: bool = false
var _heal_left: float = 0.0
var _heal_pool: float = 0.0
## 【task-40 / 反馈】回血光环（代码创建，见 `_ensure_heal_ring()`）与它的呼吸相位
var _heal_ring: Line2D = null
var _heal_phase: float = 0.0
## 【task-33 / R1】动作动画层状态：当前动作名 / 已播"帧时间"（秒×fps）/ 贴图缓存（`null` = 缺素材）
var _anim_action: StringName = &""
## 【R1 第二批】当前动作动画用的方向（`DIR_FRAME_NAMES` 那套）
var _anim_dir: StringName = &""
## 【追加裁决】上一次的**移动方向**（弧度；`INF` = 还没动过）。
## 松键后的惯性减速期间沿用它，避免"刚跑完就扭头"。
var _last_move_angle: float = INF
## 【追加裁决】受击 / 倒地瞬间**锁定**的身体朝向（弧度；`INF` = 未锁定）
var _locked_angle: float = INF
var _anim_t: float = 0.0
## 帧表缓存。键 = `"<动作>|<方向>"`（方向表，多方向素材）或 `"<动作>|single"`（南向单表回退）
var _anim_sheets: Dictionary = {}
## 受击动画的短暂停留计时（玩家没有受击硬直状态，但动画要闪一下）
var _hurt_anim_timer: float = 0.0
## 【C29】远程开火动画（`fire`）的播放窗口（秒）。
##
## 【为什么需要它】`State.ATTACK` 目前**只**由 `weapons.is_swinging()` 触发，而
## `is_swinging()` 只在近战挥砍时为真（`weapon_holder.gd:108-109,156-158`）
## ⇒ 远程开火时状态**仍是 MOVE**，`_update_animation()` 的 ATTACK 分支永远轮不到
## `fire`。所以这里单独给远程一个**纯动画**窗口：状态机、移速、判定一概不动
##（`State.ATTACK` 走 `_tick_attack()`，会把移速压到 `melee_move_scale = 0.28`，
## 那是为近战设计的，远程开火不该顺手改掉移动手感）。
var _fire_anim_timer: float = 0.0
## 【`D-235`】法力（法师）：当前值 / 自回延迟 / 主动技能冷却。
## ⚠ `character.has_mana == false` 的角色 `mana` 恒为 0，所有分支都不生效。
var mana: float = 0.0
var mana_regen_left: float = 0.0
## 【`D-314b`】技能"按了没反应"的原因，交给 HUD 播一条（读后置空）。
## 之前法力不够 / 附近没目标都是静默返回 ⇒ 玩家以为是贴图没生效。
var pending_skill_msg: String = ""
var _lightning_cd: float = 0.0
var _lightning: Node2D = null
## `fire` 动画的**自然时长**（= 帧数 ÷ 自然帧率；只用于日志/自检，**不是**播放窗口）
var _fire_anim_len: float = 0.0
## 【task-23 / `Design/21 §1.4`】开火动画的**起播帧偏移**（帧号单位）：
## 首发（有抬手）= 0（从抬手段第 0 帧起播）；**按住连发的后续各发 = 跳过抬手段**（从"出膛"帧起播）。
var _fire_anim_bias: float = 0.0

func _ready() -> void:
	add_to_group("player")
	_fire_anim_len = _animation_length(&"fire")
	health.damaged.connect(_on_damaged)
	health.damaged.connect(_on_damage_number)
	health.died.connect(_on_died)
	hurtbox.health = health
	weapons.fired.connect(_on_weapon_fired)
	weapons.swing_started.connect(_on_weapon_swing_started)
	# 【`D-236`】暴击落地回调：子弹/近战判定在**自己那边**掷骰，滚出来才通知回来
	weapons.crit_notify = Callable(self, "on_crit_landed")
	# 【task-23 / `Design/21 §1.4`】首发抬手 ⇒ **在按下扳机那一刻**起播开火动画
	#（改前是出膛后才起播 ⇒ `anim_fire` 整段是"事后"动画，前面没有任何窗口）。
	weapons.windup_started.connect(_on_weapon_windup)
	weapons.weapon_changed.connect(_refresh_weapon_visuals)
	# 【task-13】武器槽**委托**给 `WeaponHolder`（`Design/02-019 §⑩ D-3`）：
	# `Loadout` 收到武器类装备时不写自己的字典，只记录"真相在谁那里"。
	if loadout != null:
		loadout.weapons = weapons
		loadout.loadout_changed.connect(_on_loadout_changed)
	if visual_height != null:
		visual_height.landed.connect(_on_landed)
		# 【C33】枪与刀光是**纯视觉**：被击退上抛时它们要跟着抬起来，否则会出现
		# "人飞在半空、枪和刀光还留在地面"（T4 的 `screenshots/launch.png` 实证）。
		# 它们挂在会旋转的 `AimPivot` 下，组件会做反向旋转补偿（见 visual_height.gd）。
		# ⚠ `AimPivot/MeleeHitbox` **不在此列** —— 近战判定必须留在 2D 平面（`INTERFACE.md` §8）。
		var lifts: Array[NodePath] = [NodePath("AimPivot/Gun"), NodePath("AimPivot/MeleeArc"),
			NodePath("AimPivot/HeldWeapon"),
			# 【task-32】8 方向朝向图与 `Body` 是**同一层视觉**（互斥显示）⇒
			# 它也必须跟着高度抬起，否则被击退时会出现"人飞了、这张图还留在地面"。
			NodePath("Visual/DirSprite"),
			# 【task-33】动作动画层同理（它是"第 3 套"角色视觉，最容易漏登记）。
			NodePath("Visual/AnimSprite")]
		visual_height.set_lift_paths(lifts)
	_apply_art_mode()
	set_character(CharacterData.create("ranger"))

## 三套角色视觉的**显示优先级**（互斥显示，见 `use_8dir_art` / `use_action_anim`）：
##   ① `use_8dir_art == false` ⇒ **完全回滚**：只显示 `Body`（旧 14 帧动画），另两套隐藏；
##   ② 动作动画可用（**朝南** + 素材已到 + `use_action_anim`）⇒ 显示 `AnimSprite`；
##   ③ 否则 ⇒ 显示 `DirSprite`（静态 8 方向帧）。
## ⚠ 回滚口只有 `set_8dir_art(false)` 一个（`use_action_anim=false` 是"只回滚动画层"的第二档）。
func _apply_art_mode() -> void:
	var anim_on := _action_anim_visible()
	if body != null:
		body.visible = not use_8dir_art
	if dir_sprite != null:
		dir_sprite.visible = use_8dir_art and not anim_on
	if anim_sprite != null:
		anim_sprite.visible = anim_on

## 动作动画这一层此刻**该不该显示**（纯判断，不加载贴图以外的副作用）。
## ⚠ 朝向判断**不在这里**：能不能用动画由 `_anim_sheet_for(动作, 方向)` 决定
##（多方向素材到货 ⇒ 任意朝向都有表；只有南向单表 ⇒ 非南向取到 `null`，自然回退静态帧）。
func _action_anim_visible() -> bool:
	if not use_8dir_art or not use_action_anim or anim_sprite == null:
		return false
	return anim_sprite.texture != null

## 运行时切换两套视觉（一键回滚口；`false` = 完全回到 task-32 之前的样子）
func set_8dir_art(enabled: bool) -> void:
	use_8dir_art = enabled
	_apply_art_mode()

## 角色**身体**当前该朝哪（弧度）。
##
## 【task-33 追加裁决（用户 2026-10-09：「面朝方向不一定与跑动方向相同，如何处理？」）】
## 方向来源**按状态分档**（不是全部跟瞄准）：
##
## | 状态 | 方向来源 | 理由 |
## | --- | --- | --- |
## | `run` / `dash` | **移动输入的角度** | 腿必须跟身体走，否则就是**横滑** |
## | `idle` | 瞄准 | 站着时身体朝瞄准，射击游戏惯例 |
## | `fire` / `melee` | 瞄准 | 出拳 / 开枪必须朝目标 |
## | `hurt` / `dead` | **受击 / 倒地瞬间锁定的角度** | 动画中途不乱转 |
##
## ⚠ **武器（`AimPivot/HeldWeapon`）永远跟随瞄准**，与本函数无关 ——
## 「**往左跑、往右瞄**」（角色朝左、枪口朝右）是双摇杆射击的**必备能力**，别把它"修正"掉。
## ⚠ 移动输入本来就按 WASD 组合成 8 向（斜向归一化）⇒ `move_input.angle()` 正好对上 8 方向素材。
func _body_angle() -> float:
	var want := action_of(_desired_anim())
	if want == &"run" or want == &"dash":
		var mv := _read_move_input()
		if mv.length() > 0.01:
			_last_move_angle = mv.angle()
		# 没有移动输入时（松键后的惯性减速 / 冲刺收尾）**沿用上一次移动方向**：
		# 立刻转回瞄准会让"刚跑完那几帧"突然扭头，比"保持朝跑步方向"更怪。
		return _last_move_angle if is_finite(_last_move_angle) else aim_pivot.rotation
	if want == &"hurt" or want == &"dead":
		return _locked_angle if is_finite(_locked_angle) else aim_pivot.rotation
	return aim_pivot.rotation

## 【task-32】静态 8 方向帧（`DirSprite`）按**身体朝向**设帧。
## ⚠ 角度取 `AimPivot.rotation` 时它就是 `aim_direction.angle()`；Godot 的角度本来就是
## "Y 轴向下 ⇒ 顺时针为正"，与屏幕观感一致，**不需要再取反**。
## ⚠ 现在角度来自 `_body_angle()`（**按状态分档**，run/dash 用移动方向）—— 不再"永远跟着瞄准"。
func _update_facing() -> void:
	if dir_sprite == null:
		return
	dir_sprite.frame = facing_index(_body_angle())


## 【task-43 / P3】刀光多边形与判定形状必须来自**当前生效的那一把**：
## 挥砍开始/结束时若与上次记录不同（主↔次副本切换、或换武器），就重建一次。
## ⚠ 这就是 `D-28`（判定 ≤ 视觉）**结构性成立**的保证：两者**同一个函数、同一组字段**生成。
var _melee_visual_weapon: WeaponData = null

func _sync_melee_visual_to_swing() -> void:
	var w := weapons.swing_weapon()
	if w == null:
		w = weapons.current_weapon()
	if w == null or w == _melee_visual_weapon:
		return
	_melee_visual_weapon = w
	if w.is_melee():
		_apply_melee_weapon_visual(w)
	else:
		melee_arc.visible = false
## 【task-43 / P4】刺剑突进（`Design/05-006:520`）——**只在前摇 + 判定窗口内**生效。
## 速度 = `lunge_px / (startup + active)`；用 `move_toward` 累加（与 `melee_move_scale` 同一通道）。
## ⚠ **纯位移**：`melee_range` / `melee_arc_deg` / 伤害一个字不动（`D-28` 判定 ≤ 视觉不受影响）。
func _lunge_velocity() -> Vector2:
	var w := weapons.swing_weapon()
	if w == null or w.lunge_px <= 0.0:
		return Vector2.ZERO
	# ① 受击硬直期间**不突进**（让击退不被"往前顶"抵消）
	if _hurt_anim_timer > 0.0:
		return Vector2.ZERO
	# ② 只在窗口内（前摇 + 判定）：`swing_progress()` 的时间轴与判定窗口同源
	var window := maxf(w.attack_startup + w.attack_active, 0.001)
	if weapons.swing_progress() * maxf(w.total_attack_time(), 0.001) > window:
		return Vector2.ZERO
	# ③ 贡献量 = `lunge_px / 窗口` ⇒ 窗口内位移 ≈ `lunge_px`（由调用方并入目标速度，不直接赋值）
	return aim_direction.normalized() * (w.lunge_px / window)

## 当前这一刀会不会突进（测试/日志用）
func is_lunging() -> bool:
	var w := weapons.swing_weapon()
	if w == null or w.lunge_px <= 0.0:
		return false
	if _hurt_anim_timer > 0.0:
		return false
	var window := maxf(w.attack_startup + w.attack_active, 0.001)
	return weapons.swing_progress() * maxf(w.total_attack_time(), 0.001) <= window
## 【task-43 / P1】**武器不允许 360° 旋转**：`|瞄准角| > 90°` 时进入"镜像态"。
##
## 【为什么】直接 `aim_pivot.rotation = angle()` 时，朝左瞄准会让**整把枪上下颠倒**
##（枪的贴图/多边形本来按"握把在下"画，转 180° 后握把翻到上面）—— 用户看到的就是这个。
## 标准 2D 处理：**枪口仍指真实方向，但把贴图沿本地 X 轴镜像** ⇒ 握把始终在下。
##
## ⚠ **纯视觉**（`D-21`/`D-22`）：`aim_pivot.rotation` **仍等于真实瞄准角**（判定扇形、
## 子弹出膛点、刀光多边形**全部按它算**，一个字节都不改）；这里只动**视觉节点**——
## `Sprite2D` 用 `flip_v`，`Polygon2D` 用 `scale.y = -1`（它们等价：都是"沿本地 X 轴镜像"）。
## ⚠ 镜像**不改变 X 轴方向** ⇒ 枪口/刀尖仍指向瞄准方向（这正是要的）。
func _apply_weapon_mirror() -> void:
	var mirror := absf(rad_to_deg(aim_pivot.rotation)) > 90.0
	if held_weapon != null:
		held_weapon.flip_v = mirror
	if gun_poly != null:
		gun_poly.scale.y = -1.0 if mirror else 1.0
	if melee_arc != null:
		melee_arc.scale.y = -1.0 if mirror else 1.0

## 现在是不是镜像态（测试/日志用）
func weapon_mirrored() -> bool:
	return absf(rad_to_deg(aim_pivot.rotation)) > 90.0
## 切换角色（特质/初始武器/位移数值全部重新装配）
##
## 【task-29 / `Design/02-020` + `D-110`②】**"基础上限"的唯一写入点**：
## 上限**按角色**（武士 10 / 游侠 6）—— 取 `CharacterData.max_health`，写进 `Health`，然后**回满**。
## ⚠ `game.gd` 的开局 / 换角色路径**已经在调本函数** ⇒ **不需要新增调用点**。
## ⚠ 与装备加成的关系：装备走 `_apply_loadout_stats()` 的**增量**通道 ⇒ 这里必须
##   **①先写基数、②再把"已应用增量"的基准归零**。漏了 ② 的话：从 10 血换到 6 血时
##   已经被计入的 +2 不会重新应用（`delta = 0`）⇒ 上限会少 2（实测口径）。
func set_character(new_character: CharacterData) -> void:
	# 【`D-206` 实测坑】**换角色前**先清掉上一角色的加成：`reset_run_bonuses()` 是按
	# "当前上限 − 已记录加成"还原的；若先换角色（上限被写成新角色的基础值）再清，
	# 就会**多减一次**（实测武士 10 → 应该 14，结果 12）。原生路径 `_cycle_character()` 也会踩到。
	reset_run_bonuses()
	character = new_character
	if character != null:
		health.max_health = maxi(1, character.max_health)
		_applied_max_health_bonus = 0
	health.reset()                      # 换角色 = 满血开局（上限已就位）
	# 【`D-236`】游侠特质「受伤后无敌时间翻倍」：倍数存在 `CharacterData`，⛔ 别在这写死 2.0
	health.invincible_time = hit_invincible_time * maxf(1.0, character.invincible_multiplier)
	weapons.setup(character)
	dash.setup(health, character)
	# 【`D-235`】法力上限随（局外）等级提升；换角色/换关都重置到满蓝。
	mana = max_mana_for_level()
	mana_regen_left = 0.0
	_lightning_cd = 0.0
	_setup_active_skill()
	# 【`D-209`】皮肤 = 整个帧表根目录：换角色必须换图根并清缓存，否则会沿用上一角色的图。
	set_anim_dir_root(character.anim_dir_root)
	_refresh_weapon_visuals()

func _physics_process(delta: float) -> void:
	# 【task-13】**每帧**把装备合计读一遍（不缓存到玩家身上，`§⑨B` 的两层模型）：
	# 只有 `max_health` 需要落到 `Health` 组件上，其余三项在使用点现读。
	_apply_loadout_stats()
	_hurt_anim_timer = maxf(0.0, _hurt_anim_timer - delta)
	# 【task-75 / `Design/04-002 §2-A-补`】撞飞眩晕计时。
	# ⚠ 眩晕**不是无敌**：这里只递减计时；受击无敌帧仍完全由 `Health.invincible_time` 决定
	#   （⇒ 眩晕 0.6 s 里 0.5 s 无敌 + 0.1 s 裸露，⛔ 不叠加、⛔ 不做"眩晕即无敌"）。
	stun_left = maxf(0.0, stun_left - delta)
	# 【task-36 / U1】"距上次受伤"的计时与回血通道（受伤时会归零/中断，见 `_on_damaged()`）
	_time_since_damage += delta
	_tick_wither(delta)
	_tick_focus(delta)
	_tick_rage(delta)
	if dash != null and dash.is_striking():
		_strike_hit_scan()
	# 【忍者 5 件套】冷却递减（蓄势条件另外还看 `_time_since_damage >= NINJA_ARM_DELAY`）
	_ninja_cd_left = maxf(0.0, _ninja_cd_left - delta)
	# 【`D-294`】王冠召唤冷却
	_summon_cd_left = maxf(0.0, _summon_cd_left - delta)
	for i in _skill_cd.size():
		_skill_cd[i] = maxf(0.0, _skill_cd[i] - delta)
	_lifesteal_left = maxf(0.0, _lifesteal_left - delta)
	_recoil_vel = _recoil_vel.move_toward(Vector2.ZERO, DUMP_RECOIL_DECAY * delta)
	# 【`D-302`】蓄力冲刺：按住蓄，松开作废，蓄满自动释放
	if _stab_left > 0.0:
		_stab_left = maxf(0.0, _stab_left - delta)
		if not Input.is_action_pressed("secondary_fire"):
			_stab_left = 0.0
		elif _stab_left <= 0.0:
			_stab_release()
	# 【`D-302`】奥术手套：+25% 攻速/移速 5 秒（可刷新）
	if _gauntlet_left > 0.0:
		_gauntlet_left = maxf(0.0, _gauntlet_left - delta)
	if weapons != null:
		weapons.skill_rate_mult = 1.25 if _gauntlet_left > 0.0 else 1.0
	# 换掉带毒技能的武器 ⇒ 剩余次数作废（不然"存着次数换枪用"）
	if _poison_charges > 0:
		var cw_now := current_weapon()
		if cw_now == null or cw_now.skill_id != &"poison_edge":
			_poison_charges = 0
	_update_healing(delta)
	_fire_anim_timer = maxf(0.0, _fire_anim_timer - delta)
	_tick_mana(delta)
	_update_aim()
	_read_actions()

	# 状态推导：位移 > 挥砍 > 普通。组件说什么就是什么，本文件不重复判断。
	if dash.tick(delta):
		state = State.DASH
	elif weapons.is_swinging():
		state = State.ATTACK
	elif state != State.DEAD:
		state = State.MOVE

	match state:
		State.MOVE:
			_tick_move(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.DASH:
			_tick_dash(delta)
		State.DEAD:
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)

	move_and_slide()
	_update_visual()
	_update_animation()
	# 【task-33 / R1】动作动画层：与 `_update_animation()` 共用同一份"该播哪个"的判定
	_update_action_anim(delta)

## 动画完全由状态机驱动，不额外维护一套"动画状态"——
## 两套状态最容易写出不一致（比如状态是 MOVE 却在播 walk）。
##
## 【C29 / D-27】ATTACK 态按**武器类型**分支：远程 → `fire`、近战 → `melee`。
## ⚠ **缺帧必须优雅回退 `walk`** —— `AnimatedSprite2D.play()` 播一个不存在的动画
## 会直接报错（不是静默失败），而帧是美术**后到**的：接口先定、谁先交付都不该崩。
## 美术已于 2026-10-08 23:0x 交付（`player_frames.tres`：`fire` 2 帧 / `melee` 3 帧），
## 分支与回退都要留着 —— 换了角色的武器组合仍然可能遇到缺帧。
func _update_animation() -> void:
	if body == null:
		return
	var want := _desired_anim()
	if body.animation != want:
		body.play(want)

## 当前状态**该播哪个动画**（只算不播）。`Body`（旧 14 帧）与动作动画层共用这一份判定 ——
## 「两处各判一次」正是"状态是 MOVE 却在播 walk"这类不一致的来源。
func _desired_anim() -> StringName:
	var want: StringName
	match state:
		State.DASH:
			want = &"dash"
		State.DEAD:
			want = &"dead"
		State.ATTACK:
			if _hurt_anim_timer > 0.0:
				want = &"hurt"
			else:
				# 用 `swing_weapon()` 而不是 `current_weapon()`：挥砍中途换武器时，
				# 动画该跟着**正在挥的那把**走（状态机也是看 `is_swinging()`）。
				var swinging := weapons.swing_weapon()
				want = &"melee" if (swinging != null and swinging.is_melee()) else &"fire"
				if body == null or body.sprite_frames == null or not body.sprite_frames.has_animation(want):
					want = &"walk"
		_:
			if _hurt_anim_timer > 0.0:
				want = &"hurt"
			elif _fire_anim_timer > 0.0 and _has_anim(&"fire"):
				# C29：远程开火那一下的可见反馈（缺帧回退，见上）
				want = &"fire"
			elif velocity.length() > 40.0:
				want = &"walk"
			else:
				want = &"idle"
	return want

## 该动画真的存在于帧集里吗（`D-27` 硬要求：缺帧一律回退，不得报错）
func _has_anim(anim: StringName) -> bool:	return body != null and body.sprite_frames != null and body.sprite_frames.has_animation(anim)

## 帧集里某个动画的总时长（秒）= Σ 逐帧 duration ÷ 动画 speed。
## **实算而不是写死**：美术改帧数/帧速后，开火动画窗口自动跟着变。
func _animation_length(anim: StringName) -> float:
	if not _has_anim(anim):
		return 0.0
	var sf := body.sprite_frames
	var speed := maxf(sf.get_animation_speed(anim), 0.001)
	var total := 0.0
	for i in sf.get_frame_count(anim):
		total += sf.get_frame_duration(anim, i)
	return total / speed

# ================================================================ task-33 / R1：动作动画推进

## 动作动画层每帧推进。`_desired_anim()` 给出"该播哪个"，本函数只负责：
## 选贴图 → 按图宽算帧数 → 推进帧 → 交给 `_apply_art_mode()` 决定谁显示。
##
## 【缺图怎么办】**回退**，不是报错：方向表/单表还没到货时自动降级到静态 8 方向帧。
## 素材是陆续到的，任何"必须齐了才能跑"的写法都会把工程卡住。
func _update_action_anim(delta: float) -> void:
	if anim_sprite == null:
		return
	var want := action_of(_desired_anim())
	var dir := DIR_FRAME_NAMES[facing_index(_body_angle())]
	var sheet := _anim_sheet_for(want, dir)
	if sheet == null:
		# 【缺素材 ⇒ 干净回退】必须**把贴图清掉**：只"不更新"的话，上一帧的贴图会留在节点上，
		# `_action_anim_visible()` 仍为真 ⇒ 动作层继续显示**已经不存在的那个动作**（实测踩到）。
		_anim_action = &""
		_anim_dir = &""
		anim_sprite.texture = null
		_apply_art_mode()
		return
	if want != _anim_action or dir != _anim_dir or anim_sprite.texture != sheet:
		# 换动作 / 换方向 / 换表都要**从头播**（否则转头时会在别人的帧号上续播，看起来是"抽搐"）
		_anim_action = want
		_anim_dir = dir
		# 【task-23 / `Design/21 §1.4`】开火动画的起播偏移：首发从第 0 帧（抬眼/抬手），
		# **按住连发的后续各发跳过抬手段**（`_fire_anim_bias` = "出膛"帧号）。
		_anim_t = _fire_anim_bias if want == &"fire" else 0.0
		anim_sprite.texture = sheet
		# 帧数**按图宽算**，不写死（素材 5/7 帧都可能改）
		anim_sprite.hframes = maxi(1, int(sheet.get_width() / ANIM_FRAME_W))
		anim_sprite.frame = 0
	# 【task-23 / `Design/21 §1.2`】**播放速率按窗口缩放**（只有 `melee` / `fire` 有窗口）：
	#   生效帧率 = 自然帧率 × `speed_scale` ⇒ 整段动画恒好铺满 `W`，**帧数怎么增删都不改时序**。
	# ⚠ `anim_sprite.hframes` 是上一段按图宽推导出来的**真实帧数**（不写死）。
	var fps := _anim_fps_of(want)
	if is_oneshot(want):
		var window := anim_window_for(want)
		if window > 0.0:
			fps *= anim_speed_scale(anim_sprite.hframes, fps, window)
	_anim_t += delta * fps
	anim_sprite.frame = anim_frame_index(_anim_t, anim_sprite.hframes, not is_oneshot(want))
	_apply_art_mode()

## 【task-38 / BUG-2-B】障碍物矩形注入（**接口变更**，`game.gd` 调用）。
## 【为什么是"注入"而不是自己找】障碍物矩形属于关卡（`game.gd` 的 `_wall_rects`/`_pillar_rects`），
## 玩家不该去翻关卡的私有字段；注入也便于测试构造"影子被挡"的场景。
func set_obstacle_rects(rects: Array[Rect2]) -> void:
	_obstacle_rects = rects.duplicate()

## 【task-38 / BUG-2-B】影子裁剪：把落在障碍物矩形**内部**的顶点**推回到矩形边缘之外**。
##
## 【为什么用"逐点推出去"而不是布尔裁剪】影子是 `task-28` 定稿的小椭圆（几十个顶点、半径 ~27×9），
## 障碍物都是**轴对齐凸矩形** ⇒ 逐点投影不会产生自交，实现只有十几行；
## 通用多边形布尔裁剪（Greiner-Hormann 之类）在这种小图形上是杀鸡用牛刀且更难验证。
## ⚠ **没有障碍物时逐点还原**（`shadow.polygon = _shadow_base`）⇒ 与非遮挡时的画面**逐点相同**。
## ⚠ **只改绘制多边形**：不碰 `visual_height`（`Visual/Shadow` 不在 `lift_paths` 里 ⇒ 上抛时影子留地面）。
func _update_shadow_clip() -> void:
	if shadow == null or _shadow_base.is_empty():
		return
	if _obstacle_rects.is_empty():
		if shadow.polygon != _shadow_base:
			shadow.polygon = _shadow_base
		return
	var origin := shadow.global_position
	var aabb := Rect2(origin + _shadow_base[0], Vector2.ZERO)
	for p in _shadow_base:
		aabb = aabb.expand(origin + p)
	var touching := false
	for r in _obstacle_rects:
		if r.intersects(aabb):
			touching = true
			break
	if not touching:
		if shadow.polygon != _shadow_base:
			shadow.polygon = _shadow_base
		return
	var out := PackedVector2Array()
	for p in _shadow_base:
		var wp := origin + p
		for r in _obstacle_rects:
			if not r.has_point(wp):
				continue
			var dl := absf(wp.x - r.position.x)
			var dr := absf(r.end.x - wp.x)
			var dt := absf(wp.y - r.position.y)
			var db := absf(r.end.y - wp.y)
			var m := minf(minf(dl, dr), minf(dt, db))
			if m == dl:
				wp.x = r.position.x - SHADOW_CLIP_PUSH
			elif m == dr:
				wp.x = r.end.x + SHADOW_CLIP_PUSH
			elif m == dt:
				wp.y = r.position.y - SHADOW_CLIP_PUSH
			else:
				wp.y = r.end.y + SHADOW_CLIP_PUSH
		out.append(wp - origin)
	shadow.polygon = out

## 【task-40 / 反馈】"正在回血"的**角色身上的**可见反馈：脚下一圈会呼吸的光环。
##
## 【为什么用代码建 `Line2D` 而不是改场景】① 不动物件与素材（`assets/**` 不是我的写作用域）；
## ② 反馈是**纯渲染**（`D-21`/`D-22`），一个 `Line2D` 足够表达"在回血"；
## ③ **强度随实际速率变化** —— 用户原话是"我在移动所以看不出来" ⇒ 移动时慢一点、暗一点但一直在动，
##    这样"在回、只是慢"也看得出来（只做"有/无"两态是修不好这条的）。
func _ensure_heal_ring() -> void:
	if _heal_ring != null or visual == null:
		return
	var pts := PackedVector2Array()
	for i in 17:
		var a := TAU * float(i) / 16.0
		pts.append(Vector2(cos(a) * 13.0, sin(a) * 5.0 + 28.0))     # 与影子同高（脚下）
	_heal_ring = Line2D.new()
	_heal_ring.name = "HealRing"
	_heal_ring.points = pts
	_heal_ring.width = 1.0
	_heal_ring.default_color = HEAL_RING_COLOR
	_heal_ring.visible = false
	_heal_ring.z_index = -1
	visual.add_child(_heal_ring)

## 每帧更新回血光环（**开始回血的第 1 帧就可见** —— 这是 BUG-1 的主因之一）
func _update_heal_feedback(delta: float) -> void:
	_ensure_heal_ring()
	if _heal_ring == null:
		return
	_heal_ring.visible = _healing
	if not _healing:
		return
	_heal_phase += delta * TAU * lerpf(2.0, 6.0, clampf(heal_rate_scale(), 0.0, 1.0))
	var pulse := 0.55 + 0.45 * (0.5 + 0.5 * sin(_heal_phase))
	_heal_ring.modulate = Color(1.0, 1.0, 1.0, pulse)
	_heal_ring.scale = Vector2.ONE * lerpf(1.0, 1.12, pulse)

## 素材名 → 动作名（只有 `walk` 对不上：素材族叫 `run`）
static func action_of(anim: StringName) -> StringName:
	return ANIM_ALIAS.get(anim, anim)

# ================================================================ task-36 / U1：使用手持物（Z）
## 角色特质**预留接口**：受伤后的安全时间（默认 = `held_safe_time` export）。
## 将来某特质"缩短到 3 秒"就改这里（`Design/02` E42 的"可被角色特质缩短"）。
func held_safe_duration() -> float:
	return held_safe_time

## 现在能不能用手持物？**四个前提**（`Design/02` E12/E42/E48）：
##   ① 活着且**没满血**（满血用 = 白扔，直接拒绝）；② **5 秒未受伤**；
##   ③ **攻击中不能用**（"无僵直但不能攻击"）；④ 槽里**有东西**。
## ⚠ 条件不满足时调用方**什么都不做**（`use_held_item()` 返回 false）—— 负向断言的落点。
func can_use_held_item() -> bool:
	if state == State.DEAD or health.current_health <= 0:
		return false
	if health.current_health >= health.max_health:
		return false
	if _time_since_damage < held_safe_duration():
		return false
	# 「无僵直但不能攻击」：挥砍 / 开火窗口内不能用
	if state == State.ATTACK or weapons.is_swinging() or _fire_anim_timer > 0.0:
		return false
	return loadout.active_held() != null

## 当前回血速率倍率：站住 **1.0** → 全速 **`held_heal_move_scale`（0.30）**，按速度**线性**衰减
func heal_rate_scale() -> float:
	# 【`D-236`】被动「经验老道」升级后：用恢复品时移动不减缓恢复速度
	if character != null and character.exp_bonus > 0.0 and skill_tier_now() >= 2:
		return 1.0
	var frac := clampf(velocity.length() / maxf(max_speed, 0.001), 0.0, 1.0)
	return lerpf(1.0, held_heal_move_scale, frac)

## 一件手持物要回多少点（**当前口径 = 固定 `held_heal_amount`**；
## 若把它设成 `≤ 0` 则退化成"上限 × `held_heal_percent_hint`"的建议口径 —— 见字段注释）。
func held_heal_points() -> float:
	if held_heal_amount > 0.0:
		return held_heal_amount
	return maxf(1.0, float(health.max_health) * held_heal_percent_hint)

## 本帧的回血速率（点/秒）：`总量 / 时长 × 移动倍率`。
## 【task-40 / 反馈用】HUD 与角色反馈**按它变化强度**（"在回、只是慢"必须看得出来）。
func heal_rate_per_sec() -> float:
	return held_heal_points() / maxf(held_heal_duration, 0.001) * heal_rate_scale()

## 用掉一件手持物：**消耗一件** + 开回血通道。返回是否真的用上了。
func use_held_item() -> bool:
	if not can_use_held_item():
		return false
	loadout.consume_held(loadout.held_active_index)
	_healing = true
	_heal_left = held_heal_points()
	_heal_pool = 0.0
	return true

## 中断回血（受伤 / 死亡 / 换房都走它）
func healing_cancel() -> void:
	_healing = false
	_heal_left = 0.0
	_heal_pool = 0.0

func is_healing() -> bool:
	return _healing

## 【task-40】现在是不是"在回血但被移动拖慢"（HUD 要据此换文案）
func heal_slowed_by_move() -> bool:
	return _healing and heal_rate_scale() < 0.95

## 回血通道：**连续平滑**地加（`Health.current_health` 已是 `float` ⇒ 能显示一位小数、
## 也不再需要"攒够 1 点才 heal(1)"的整数台阶）。
## 速率 = `总量 / 时长 × 移动倍率`；回满 / 用完 / 受伤都会退出。
func _update_healing(delta: float) -> void:
	if not _healing:
		return
	if health.current_health >= health.max_health or _heal_left <= 0.0:
		healing_cancel()
		return
	var step := minf(_heal_left, heal_rate_per_sec() * delta)
	health.heal(step)
	_heal_pool += step
	_heal_left -= step
	if _heal_left <= 0.0001 or health.current_health >= health.max_health:
		healing_cancel()

## 取"某动作 + 某方向"的帧表（**惰性加载 + 缓存**）。取表顺序：
##   ① `assets/animframes/<动作>/<方向>.png`  ← 多方向素材
##      ⚠ **只有 `ANIM_MULTIDIR_ACTIONS` 里的动作（已校验真多方向）才允许用非南向的那张**；
##        未校验的动作**连南向也不从方向表取**（走 ② 的南向单表，避免"以为朝东其实朝前"）。
##   ② `assets/sprites/anim_<动作>.png`       ← 南向单表（**只有朝南**才允许用，否则会"滑行"）
##   ③ `null`                                 ← 调用方回退静态 8 方向帧
func _anim_sheet_for(action: StringName, dir: StringName) -> Texture2D:
	var key := "%s/%s" % [action, dir]
	if not _anim_sheets.has(key):
		# 未校验动作 ⇒ **不认方向表**（把 null 写进缓存，免得每帧去探测）
		if is_dir_sheet_trusted(action):
			_anim_sheets[key] = _load_tex("%s/%s/%s.png" % [_anim_dir_root(), action, dir])
		else:
			_anim_sheets[key] = null
	var tex: Texture2D = _anim_sheets[key]
	if tex != null:
		return tex
	if dir != DIR_FRAME_NAMES[ANIM_FALLBACK_DIR_FRAME]:
		return null
	var single_key := "%s|single" % action
	if not _anim_sheets.has(single_key):
		_anim_sheets[single_key] = _load_tex(_anim_path_of(action))
	return _anim_sheets[single_key]

## 该动作的**方向表**可不可信（= 已校验为真多方向）。
## 【为什么不做成"看文件在不在"】文件在 ≠ 朝向对 —— 见 `ANIM_MULTIDIR_ACTIONS` 的说明。
static func is_dir_sheet_trusted(action: StringName) -> bool:
	return ANIM_MULTIDIR_ACTIONS.has(action)

## 多方向素材的根目录（`anim_dir_root` 覆盖优先，空则用常量）
func _anim_dir_root() -> String:
	return anim_dir_root if not anim_dir_root.is_empty() else ANIM_DIR_ROOT


## 【`D-209`】换皮肤 = 换帧表根目录。`_anim_sheets` 是按 `(动作, 方向)` 缓存纹理的
## ⇒ **不清缓存就会继续用上一套衣服的图**。
func set_anim_dir_root(root: String) -> void:
	var want := root if not root.is_empty() else ANIM_DIR_ROOT
	if want == anim_dir_root:
		return
	anim_dir_root = want
	_anim_sheets.clear()

## 按路径加载贴图（**不存在就返回 null，不报错**：素材是陆续到的）
func _load_tex(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

## 某动作的**南向单表**路径（`anim_paths` 覆盖表优先，其次 `ANIM_PATHS_DEFAULT`）
func _anim_path_of(action: StringName) -> String:
	if anim_paths.has(action):
		return String(anim_paths[action])
	if ANIM_PATHS_DEFAULT.has(action):
		return String(ANIM_PATHS_DEFAULT[action])
	return ""

func _anim_fps_of(action: StringName) -> float:
	return maxf(float(ANIM_FPS.get(action, 8.0)), 0.001)

# ================================================================ task-23 / `Design/21 §1.2`：播放速率按窗口缩放
## 某动作的**表现窗口 `W`**（秒）—— 这一段动画必须**恰好铺满**这个窗口。
##
##   · `melee` = **正在挥的那把武器**的三段总时长（`WeaponData.total_attack_time()`）；
##   · `fire`  = `min(fire_interval, FIRE_ANIM_WINDOW_CAP)`（`Design/21 §1.4` 钉死）；
##   · 其余动作（idle/run/dash/hurt/dead）**没有"判定窗口"这件东西** ⇒ 返回 0（回退常量帧率）。
##
## ⚠ `melee` 用 `swing_weapon()`（不是 `current_weapon()`）：挥砍中途换武器时，
##   动画该跟着**正在挥的那把**走（与 `_desired_anim()` 同一条口径）。
func anim_window_for(action: StringName) -> float:
	match action:
		&"melee":
			var w := weapons.swing_weapon()
			if w == null:
				w = weapons.current_weapon()
			return w.total_attack_time() if w != null else 0.0
		&"fire":
			var g := weapons.current_weapon()
			if g == null:
				return 0.0
			return clampf(g.fire_interval, 0.001, FIRE_ANIM_WINDOW_CAP)
		_:
			return 0.0

## 【`Design/21 §1.2` 的**唯一公式**】`speed_scale = 动画自然时长 / W`（**纯函数**，无素材也能断言）。
##
## ⚠ 与 Godot `AnimationPlayer.speed_scale` **同向**：`> 1` = 播得更快。
##   自然时长比窗口长（美术加帧 / 判定窗口短）⇒ 必须快播 ⇒ 比值 > 1，这正是要的符号方向。
## ⚠ **它只影响表现**：判定窗口仍然只由 `attack_startup/active/recovery` 决定（`D-21`/`D-22`）。
static func anim_speed_scale(frames: int, natural_fps: float, window: float) -> float:
	if frames <= 0 or window <= 0.0:
		return 1.0
	var natural_len := float(frames) / maxf(natural_fps, 0.001)
	return maxf(natural_len / window, 0.0001)

## 【`Design/21 §1.2` 的对齐公式】抬手段占几帧：
##   `n_windup = max(1, round(N × t_w / W))`
## ⇒ **第 `n_windup + 1` 帧出现的时刻 == `attack_startup` 结束（±1 帧）** ——
##   这就是"美术的帧"与"程序的三段时序"之间唯一的对齐保证。
static func windup_frames(total_frames: int, windup_time: float, window: float) -> int:
	if total_frames <= 0:
		return 0
	if window <= 0.0 or windup_time <= 0.0:
		return 1
	return clampi(int(round(float(total_frames) * windup_time / window)), 1, total_frames)

## 某动作的帧表**当前有几帧**（**按图宽推导**，绝不写死；没素材 ⇒ 0）
func _action_frame_count(action: StringName) -> int:
	if anim_sprite != null and _anim_action == action and anim_sprite.texture != null:
		return maxi(anim_sprite.hframes, 1)
	var sheet := _anim_sheet_for(action, DIR_FRAME_NAMES[ANIM_FALLBACK_DIR_FRAME])
	if sheet == null:
		return 0
	return maxi(1, int(sheet.get_width() / ANIM_FRAME_W))

## 当前动作动画**实际播多久**（秒）= 帧数 ÷ 生效帧率。
## ✅ 有窗口的动作（`melee` / `fire`）⇒ **恒等于 `W`** —— 这条正是 `speed_scale` 落地的判据：
##    `§1.9 ③`「把 `melee` 从 9 帧改成 12 帧，攻击总时长与判定窗口逐位不变」用它就能断言。
func action_anim_seconds(action: StringName) -> float:
	var frames := _action_frame_count(action)
	if frames <= 0:
		return 0.0
	var fps := _anim_fps_of(action)
	if is_oneshot(action):
		var window := anim_window_for(action)
		if window > 0.0:
			fps *= anim_speed_scale(frames, fps, window)
	return float(frames) / maxf(fps, 0.001)

## 【测试/预览接缝】注入某动作的**南向单表**（`assets/sprites/anim_<动作>.png` 那一层）。
## ⚠ `tex == null` 的语义是**清缓存**（下次按路径重新探测），而不是"缓存一个空结果" ——
## 后者会让"临时把路径指错、再改回来"这种验证永远回不去（实测踩到）。
func set_action_sheet(action: StringName, tex: Texture2D) -> void:
	_set_sheet_cache("%s|single" % action, tex)

## 【测试/预览接缝】注入"某动作 + 某方向"的帧表（`assets/animframes/<动作>/<方向>.png` 那一层）。
## `tex == null` 同样是**清缓存**。
func set_dir_sheet(action: StringName, dir: StringName, tex: Texture2D) -> void:
	_set_sheet_cache("%s/%s" % [action, dir], tex)

func _set_sheet_cache(key: String, tex: Texture2D) -> void:
	if tex == null:
		_anim_sheets.erase(key)
	else:
		_anim_sheets[key] = tex

## 当前正在播的动作动画名（空串 = 没在播；显示与否还取决于开关与取表结果）
func current_action() -> StringName:
	return _anim_action

## 当前动作动画用的**方向名**（`DIR_FRAME_NAMES` 那套；空串 = 没在播）
func current_anim_direction() -> StringName:
	return _anim_dir

## 【测试/预览】某动作的南向帧表是否已就绪（方向表优先，其次单表）
func has_action_sheet(action: StringName) -> bool:
	return _anim_sheet_for(action, DIR_FRAME_NAMES[ANIM_FALLBACK_DIR_FRAME]) != null

## 【测试/预览】某动作 + 某方向的帧表路径（含降级后的实际来源；空串 = 没有表）
func anim_sheet_path_for(action: StringName, dir: StringName) -> String:
	var tex := _anim_sheet_for(action, dir)
	return String(tex.resource_path) if tex != null else ""

# ================================================================ 输入
## 八向移动输入。
## **必须归一化**：不归一化的话斜着走会快 √2 ≈ 41%，
## 这是俯视角游戏最经典、也最容易被忽略的 bug。
func _read_move_input() -> Vector2:
	var v := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	# 只在超过单位长度时归一化：键盘斜向被压回 1.0，手柄的模拟量保留
	if v.length_squared() > 1.0:
		v = v.normalized()
	return v

## 【task-75 / `Design/04-002 §2-A-补`】撞飞眩晕剩余时间（秒）。0 = 未眩晕。
##
## 【为什么"眩晕"不违反本文件头的俯视角硬直禁令】禁令针对的是**长时间不能动**；
## `§2-A-补` 把它压到 **0.6 s**、保留 `pause` / 菜单、且**不新增无敌帧** ⇒ 仍然"定住但能停"。
var stun_left: float = 0.0

## 撞飞眩晕的施加口（**唯一入口**：Boss 的 `charge` 判定命中后由 `enemy_boss.gd::_on_charge_hit()` 调）。
##
## 【口径钉死（`§2-A-补`）】
##   · 重复触发 = **重置** `stun_left`，⛔ 不叠加、⛔ 不无限锁；
##   · 进行中的动作：**冲刺立即取消**（`DashAbility.cancel()`）、**近战挥砍中断**（`_interrupt_melee()`）、
##     **换弹计时照常推进**（`D-52`：换弹不受受击中断 ⇒ 眩晕保持一致）；
##   · ⛔ **不碰 `Health.damage_multiplier`**：那是无敌帧/免疫通道，写 `0.0` = 完全免疫
##     ⇒ 会把这 0.6 s 内的伤害一起免掉 = 免费脱身（`health.gd` 字段注释 + `Design/05-007 §6.3` 明文禁）；
##   · ⛔ **眩晕不是伤害**：本函数**不结算任何血量**，伤害只走 `Hurtbox.apply_damage()`（硬约束②）。
func apply_stun(seconds: float) -> void:
	if seconds <= 0.0 or health == null or not health.is_alive():
		return
	stun_left = seconds                     # 重置（⛔ 不取 max、不叠加）
	dash.cancel()                           # 冲刺立即取消（既有入口；未在冲刺时 `cancel()` 内部自己判空）
	_interrupt_melee()                      # 近战挥砍中断（既有入口）
	# 表现（零新素材）：闪白走既有 `_flash` 通道 + 受击动画帧，让"我被撞懵了"有落点。
	# ⚠ 震屏通道（`_shake`）在 `game.gd`、由 `player.fired` 驱动 ⇒ 从 Boss 侧 `fired.emit()` 是
	#   语义撒谎（那会谎报"开了一枪"）⇒ 本段**不接线**，闪白已足够表达。
	_hurt_anim_timer = maxf(_hurt_anim_timer, 0.12)
	_flash(Palette.HIT_WHITE * flash_boost)

func is_stunned() -> bool:
	return stun_left > 0.0

## 换武器 / 换弹 / 位移。这些动作在任何状态都响应（除了死亡）。
##
## 【H1 / task-22 + D-52（2026-10-09 用户裁决）】换弹期的中断规则：
##   切枪 → `WeaponHolder.try_swap()` 内部先 `cancel_reload()`（**仍中断**：换枪即放弃这次换弹）；
##   冲刺 → **不中断**（用户原话「**冲刺时应当也可以换弹**」⇒ `D-52` 作废了 E21 的
##          "闪避可以打断换弹"那半句；冲刺期间由 `_tick_dash()` 继续推进换弹计时）；
##   受击 → **不中断**（E21 的另一半仍然有效）⇒ `_on_damaged()` 里**没有**任何取消换弹的代码。
## ⚠ 换弹期间仍**不能开火**（`WeaponHolder.tick()` 里直接 return）、**可移动**（速度不打折）。
func _read_actions() -> void:
	if state == State.DEAD:
		return
	# 【task-75 / `§2-A-补`】眩晕期：**移动 / 开火 / 副武器 / 冲刺 / 换弹 全部"不可主动发起"**。
	# ⛔ `pause` 与菜单**不禁用**（"定住但能停"）；⚠ 换枪 / 用手持物不在规格的失效清单里 ⇒ 保留。
	if stun_left > 0.0:
		weapons.next_swing_secondary = false
		return
	# 【task-43 / P3】把"次要键是否按住"传给武器组件（**必须在 tick 之前**；`_begin_swing()` 会据此取副本）。
	# ⚠ 纯输入读取：不按次要键时 `next_swing_secondary = false` ⇒ **参数仍是主键那一套**（对照组）。
	weapons.next_swing_secondary = Input.is_action_pressed("secondary_fire")
	# 【`D-301`】武器技能：次要开火键**按下即触发**；没有 `skill_id` 的武器（如长枪）仍走原来的挥劈模式
	if Input.is_action_just_pressed("secondary_fire"):
		try_use_weapon_skill()

	if Input.is_action_just_pressed("swap_weapon"):
		weapons.try_swap()

	# 【task-36 / U1】Z = 使用手持物（条件不满足时 `use_held_item()` 自己拒绝 ⇒ 无副作用）
	if Input.is_action_just_pressed("use_item"):
		use_held_item()

	# 【H1】R = 换弹（战术换弹：有子弹也能按，无惩罚；满匣 / 近战时按键无反应）
	if Input.is_action_just_pressed("reload"):
		weapons.try_reload()

	# 【`D-240`】空格 = **角色主动技能**（用户 2026-10-23：翻滚原本是武士技能的前身，
	# 不是人人都有）。位移不再有独立输入：武士的「会心一击」本身就是冲刺斩，
	# 由 `use_active_skill()` → `_use_strike()` 进；`DashAbility` 只是它的运动内核。
	if Input.is_action_just_pressed("dash"):
		use_active_skill()

# ================================================================ 状态：移动
func _tick_move(delta: float) -> void:
	# 【task-75 / `§2-A-补`】眩晕期不接受移动输入（位移交给击退速度自然衰减）
	var stunned := stun_left > 0.0
	var dir := Vector2.ZERO if stunned else _read_move_input()
	var speed := effective_max_speed() * (character.move_speed_multiplier if character != null else 1.0)

	# 【用户口径 2026-10-17（改写 D-178）】狙击枪「不能移动中射击」的**正确读法**：
	#   **按下开火键期间禁止移动**（举枪瞄准 → 人被钉住），⛔ 不是"移动中扣不动扳机"。
	#   ⇒ 按住开火就把移动意图清零（速度走 friction 自然收零，不做瞬移式硬停）；
	#     松开开火键立刻恢复移动，手感是"举枪要站稳"。
	var w := weapons.current_weapon()
	_movement_locked = (not stunned) and w != null and w.requires_stationary \
		and Input.is_action_pressed("fire")
	if _movement_locked:
		dir = Vector2.ZERO

	if dir == Vector2.ZERO:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	else:
		velocity = velocity.move_toward(dir * speed + _recoil_vel, accel * delta)  # 【`D-321`】后坐力并入同一目标

	# 开火交给组件：它自己看冷却、看武器是单发还是连发
	weapons.tick(
		delta,
		global_position,
		aim_direction,
		(not stunned) and Input.is_action_just_pressed("fire"),
		(not stunned) and Input.is_action_pressed("fire")
	)

# ================================================================ 状态：近战挥砍
func _tick_attack(delta: float) -> void:
	# 挥砍时减速但不锁定
	# 【task-75 / `§2-A-补`】眩晕期同样不接受移动输入（挥砍已被 `_interrupt_melee()` 中断）
	var dir := Vector2.ZERO if stun_left > 0.0 else _read_move_input()
	# 【task-43 / P4】**突进必须并入"同一条目标速度"**（第一版我让它自己再 `move_toward` 一次 ⇒
	# 被上面这条"朝 0 减速"的线路**每帧抵消**，实测一刀只前进 4px（期望 24px）⇒ 视觉上等于没有）。
	var lunge := _lunge_velocity()
	velocity = velocity.move_toward(dir * effective_max_speed() * melee_move_scale + lunge + _recoil_vel,
		accel * delta)
	# （下面这段注释说明规则，实现见 `_lunge_velocity()`）
	#
	# 【优先级：dash > 突进 > 击退 —— 三条都不"整体覆盖 velocity"】
	#   ① 冲刺时不突进（`_tick_attack` 只在 `State.ATTACK` 跑；冲刺时走 `_tick_dash()` ⇒ 天然让位）；
	#   ② **受击硬直**时不给突进（`_hurt_anim_timer > 0`）—— 让击退那一下不被"往前顶"抵消；
	#   ③ 用的是 `move_toward` **累加**（与上面 `melee_move_scale` 同一条通道），
	#      **不是 `velocity = dir * speed` 直接赋值** ⇒ `_on_damaged()` 里
	#      `velocity = away * knockback` 那一次赋值**依然生效**；
	#   ④ 窗口一结束（`active_frame()` 变 false）立刻不再贡献 ⇒ 没有"滑出去的尾巴"（连按不乱飞）。


	# 传入 false/false：挥砍期间不接受新的开火指令，只让组件推进时间线
	weapons.tick(delta, global_position, aim_direction, false, false)

	var active := weapons.active_frame()

	# 【重要】两个分支必须互斥。
	# 曾经写成两个独立 if，结果窗口关闭后下一帧第一个 if 立刻又把它打开，
	# 整个后摇期间每帧重复结算 —— 一次挥砍能打出十几次伤害。
	if active and not _hitbox_live:
		_hitbox_live = true
		_apply_melee_stats()
		melee_hitbox.activate()
	elif not active and _hitbox_live:
		_hitbox_live = false
		# 【task-23 / `Design/18 §7.2-6`】挥空音（`melee_whiff`）：在**判定窗口结束**处统计
		# "本窗口有没有命中过"。
		# 【为什么必须在这里、且必须先读后清】`deactivate()` 会清空 `_already_hit` ⇒
		# 先 `hit_count()` 再 `deactivate()`（顺序反了就永远是 0 ⇒ **每刀都响挥空音**）。
		# ⚠ **按判定窗口算，不按整段挥砍算**（`D-27` 的三段时序：前摇/判定/后摇）：
		# 这个分支只在 `active_frame()` 由真变假的那一帧跑一次 ⇒ 一次挥砍**最多响一次**，
		# 且后摇期间不会重复。
		# ⚠ **被中途打断的挥砍不响**（冲刺/换武器走 `_interrupt_melee()` → `_end_attack()`）：
		# "被打断"不是"挥空"，不该给"砍空了"的听觉反馈。
		if melee_hitbox.hit_count() == 0:
			Sfx.play(&"melee_whiff")
		melee_hitbox.deactivate()

	# 消弹幕：必须在**整个判定帧里每帧都查**，不能只在开窗那一帧查一次。
	#
	# 【曾经的 bug】这一行原先写在上面那个 `active and not _hitbox_live` 分支里，
	# 于是只有"判定帧刚打开"的那一帧会采样。而判定帧持续 0.11s（约 7 帧）却不再检查，
	# 子弹速度 285px/s，要在那一帧恰好落进 68px 圆里 —— 靠手感几乎打不中，
	# 玩起来就像"消弹幕根本没做"。
	# 自动化测试当时没抓住，是因为它把子弹生成成近静止的，然后从容挥刀。
	# 回归测试见 auto_test.gd::_test_melee_deflect_is_continuous()。
	if active and character != null and character.melee_destroys_bullets:
		_deflect_enemy_bullets()

	_update_melee_arc()

func _end_attack() -> void:
	_hitbox_live = false
	melee_hitbox.deactivate()
	melee_arc.visible = false

## 把武器数据 + 角色特质 + **装备合计**折算成判定框的实际数值
func _apply_melee_stats() -> void:
	var w := weapons.swing_weapon()
	if w == null or character == null:
		return
	melee_hitbox.damage = melee_damage_of(w)
	# 【忍者 5 件套】出手即消耗：伤害 ×2 并从这一刻起算 3 s 冷却。
	# ⚠ 判"出手"而不是"命中"：`melee_hitbox.damage` 是在挥砍开始那一刻定下的唯一伤害来源，
	#   这里不写就没有第二个写点（命中回调只做 `receive_hit`，不改数值）。
	if ninja_bonus_ready():
		melee_hitbox.damage = int(round(float(melee_hitbox.damage) * NINJA_DAMAGE_MULT))
		_consume_ninja_bonus()
	# 【task-42 / `Design/26 §2.2-A`】**逐攻击上抛力度**：
	# ⚠ 挥劈（次要模式）另有自己的值 —— `secondary_variant()` **不搬运 `knockback_power`**
	#（它只管 三段/范围/弧角/伤害）⇒ 若这里直接读 `w.knockback_power`，挥劈会沿用戳刺的 1.10，
	# "戳刺 1.10 / 挥劈 1.18" 这条规格就落不了地。数值仍集中在 `weapon_library.gd` 的表里。
	var kb := w.knockback_power
	if weapons.swing_is_secondary():
		kb = WeaponLibrary.secondary_knockback_of(w.id, kb)
	melee_hitbox.knockback_power = kb
	melee_hitbox.crit_chance = melee_crit_chance_of(w)
	# 【`D-236`】近战也接同一条暴击回调（`weapon_holder.gd` 只管远程）
	melee_hitbox.crit_notify = Callable(self, "on_crit_landed")
	# 【`D-233`】装备 `crit_damage`（+%）叠加到暴击倍率上；与武器基础倍率**相加**后再乘
	#（`Design/02`：百分比属性之间加法叠加，见 E58）。
	melee_hitbox.crit_multiplier = w.crit_multiplier + (weapons.extra_crit_mult if weapons != null else 0.0)
	# 【task-62 / `Design/01-006` 待定项④】**类型由攻击方声明**：玩家的近战判定框显式打上 `MELEE`。
	# ⚠ 判的是"挥砍/戳刺"这个**动作**，与拿的是哪把武器无关 ⇒ 不随 `w` 变（冲撞也归 `MELEE`）。
	melee_hitbox.damage_kind = DamageKind.Kind.MELEE
	# 【背刺（`E61` / `Design/16:159`）】**只有匕首**吃这个位置加成（倍率 2.0 = 200%，
	# 落点见 `weapon_library.gd:97` 的注释；`Design/05` 建议区间 150%~300%）。
	# ⚠ 判据在**命中那一刻**由敌人自己算（`enemy_base.gd::backstab_multiplier_from()`），
	#   因为敌人朝向会变，挥砍开始时的几何不能代表命中时。
	_backstab_enabled = w.id == "dagger"
	melee_hitbox.damage_multiplier_fn = _melee_multiplier_for

## 近战位置加成的回调（注入给 `Hitbox.damage_multiplier_fn`）。
## 返回 `1.0` = 不加成；`BACKSTAB_MULT` = 命中敌人背后 216° 扇形。
## 【`D-190`】再叠**对族属加成**（哥布林 5 件套 = 对哥布林 +10%）：与背刺**相乘**（一次命中两件事都要算）。
## ⚠ 与 `Bullet.damage_multiplier_fn` 是**同一个语义**（命中那一刻算倍率），玩家侧只留这两处。
func _melee_multiplier_for(area: Area2D) -> float:
	var mult := 1.0
	if _backstab_enabled and area != null:
		var enemy := area.get_parent()
		if enemy != null and enemy.has_method("backstab_multiplier_from"):
			mult *= float(enemy.backstab_multiplier_from(global_position, BACKSTAB_MULT))
	if weapons != null:
		mult *= weapons.damage_multiplier_for(area)
	# 【`D-206` / `Design/02` 02-015 武士 4 级】**近战武器伤害 +X%**：只作用于近战
	#（远程不吃这条 —— 表里写的是"近战武器伤害"）。与背刺/族属加成**相乘**。
	mult *= run_melee_damage_mult
	# 【`D-236`】聚精会神（近战档）：近战伤害 +10% / 升级后 +15%
	if focus_active() and not _focus_ranged:
		mult *= float(focus_values().get("melee_dmg", 1.0))
	# 【`D-247`】训练木剑「近战伤害增幅」：**这一次命中**就把 +1% 算进去（含本次），上限 +100%。
	# ⚠ 只在这把武器上生效；判据用武器 id（单把武器特例，⛔ 不做成通用规则）。
	var w_melee := current_weapon()
	if w_melee != null and String(w_melee.id) == "training_wood":
		_melee_amp = minf(1.0, _melee_amp + 0.01)
		mult *= 1.0 + _melee_amp
	return mult

# ================================================================ 装备加成（task-13 / C27）
## 【有意的未接线，不是遗漏】`Loadout.WIRED_STATS` 里那 **4 项**是本版真正接线的：
##   `max_health`   → `Health.max_health`（下面的 `_apply_loadout_stats()`）
##   `max_speed`    → `effective_max_speed()`（移动与挥砍两处）
##   `melee_damage_mult` → `melee_damage_of()`
##   `crit_chance`  → `melee_crit_chance_of()`
## ⚠【task-74 追加第 5 项】`damage_reduction_percent` → `Hurtbox.damage_reduction_percent`
##（`§6.3`：锻造套四件档 = 受到伤害 −15%；落值见 `_apply_damage_reduction_percent()`）。
##   ⚠ `loadout.gd::WIRED_STATS` 那份**文档清单**也要同步加这一条（本轮未动 `components/`，
##   等组长授权；代码行为已经接上，那一行只是"接线清单"的记账）。
## 其余 **12 项**（`damage_mult` / `ranged_damage_mult` / `crit_damage` / `fire_rate` /
## `reload_speed` / `max_mana` / `mana_regen` / `accuracy` / `armor_flat` / `dash_cooldown` /
## `pickup_radius` / `luck`）**照常产出、照常计入 `Loadout.total_stats()`**，只是**暂时没有消费点** ——
## 它们的消费点分散在别的组件（`weapon_holder` / `bullet` / `dash_ability` / `auto_aim`），
## 而本轮（`BOARD.md` task-13 "先做可用的"）刻意只接"能一眼看出变化"的这 4 项。
## 作用点表见 `Design/02-019 §⑨C`；接线时的口径是"读合计值"，**不要就地改武器/场景里的基础值**。
##
## ⚠ 还有一处**刻意不接**：远程暴击 `crit_chance`。它由 `Bullet` 从 `WeaponData.crit_chance` 读，
## 而 `WeaponData` 是**共享资源**（`WeaponLibrary.create` 出来的同一份定义）—— 就地加
## 会污染所有同名武器、且脱下装备还原不回去（违反 `§⑨B` 的"两层模型"）。要接得先改
## `BulletSpawner` 的入参，属于下一轮的范围。

## 装备合计的单项值（`Loadout` 是唯一来源；本文件**不缓存**）
func stat_of(stat_id: String) -> float:
	if loadout == null:
		return 0.0
	return loadout.stat(stat_id)

## 本帧的有效移动速度 = （基础值 + 装备 `max_speed` 绝对量）×（1 + 装备 `move_speed_percent` / 100）。
## `max_speed` 的加成语义是 **+N 绝对量**（`Design/02-019 §⑨C` 作用点表）；
## `move_speed_percent` 是**百分数**（吟游诗人 / 忍者 2 件套 = +5%），只乘在结果上，不改基础值。
func effective_max_speed() -> float:
	var base := (max_speed + stat_of("max_speed")) * (1.0 + stat_of("move_speed_percent") / 100.0) 		* (1.0 + run_speed_percent / 100.0)
	# 【D-215】枯萎：−50% → 0%，先快后慢
	var speed := base * (1.0 - wither_now() / 100.0)
	# 【`D-302`】奥术手套：三环触发后 5 秒移速 +25%
	if _gauntlet_left > 0.0:
		speed *= 1.25
	# 【`D-236`】聚精会神：远程档 −5% / 近战档 +5%；被动升级后暴击 3 秒 +5%
	speed *= focus_move_mult()
	if _crit_speed_left > 0.0:
		speed *= 1.0 + CRIT_SPEED_BONUS
	return speed

## 一次近战判定的伤害 = 武器伤害 × 角色特质 × 装备 `melee_damage_mult`（+X% ⇒ ×(1+X/100)）
func melee_damage_of(w: WeaponData) -> int:
	if w == null or character == null:
		return 0
	# 【`D-246`】武器品质只加伤害，且从"这把武器自己"取（⛔ 不改共享 `WeaponData.damage`）
	return int(round(float(w.damage) * WeaponLibrary.quality_mult(w.quality)
		* character.melee_damage_multiplier
		* (1.0 + stat_of("melee_damage_mult") / 100.0)))

## 近战暴击概率 = 武器自身 `crit_chance` + 装备 `crit_chance`（+X% ⇒ 概率 +X/100）
func melee_crit_chance_of(w: WeaponData) -> float:
	var base := w.crit_chance if w != null else 0.0
	# 【`D-236`】近战档：暴击率 +25%（升级后 +30%）
	var focus_crit := float(focus_values().get("crit", 0.0)) if focus_active() and not _focus_ranged else 0.0
	return base + stat_of("crit_chance") / 100.0 + run_crit_add + focus_crit

## 【`D-294`】身上是否穿着带某个物品特效的装备（扫 13 个防具槽；武器/手持物暂不参与）
func has_item_effect(effect_id: StringName) -> bool:
	if loadout == null or effect_id == &"":
		return false
	for slot_id in SlotIds.ARMOR:
		var it := loadout.get_slot(slot_id)
		if it != null and it.effect_id == effect_id:
			return true
	return false

## 【`D-294`】哥布林 5 件套是否生效（档位判定，和忍者那套同一手法）
func goblin_five_piece_active() -> bool:
	if loadout == null:
		return false
	return int(loadout.active_tiers().get(GOBLIN_SET_ID, 0)) >= GOBLIN_FIVE_TIER

## 【`D-294`】小怪上限：1 只；哥布林 5 件套 ⇒ 2 只
func ally_cap() -> int:
	return 2 if goblin_five_piece_active() else 1

## 【`D-294`】小怪属性倍率：5 件套 ⇒ 全属性 +75%
func ally_power() -> float:
	return 1.75 if goblin_five_piece_active() else 1.0

## 场上还活着的召唤物（读 `entities` 下的子节点，⛔ 不另存一份列表，避免悬空引用）
func allies() -> Array[AllyGoblin]:
	var out: Array[AllyGoblin] = []
	var parent := get_parent()
	if parent == null:
		return out
	for node in parent.get_children():
		var a := node as AllyGoblin
		if a != null and is_instance_valid(a):
			out.append(a)
	return out

## 【`D-294`】攻击时：有王冠且冷却好且没超上限 ⇒ 召唤一只随机友方哥布林
func _maybe_summon_goblin() -> bool:
	if not has_item_effect(ItemEffects.SUMMON_GOBLIN):
		return false
	if _summon_cd_left > 0.0:
		return false
	if allies().size() >= ally_cap():
		return false
	var parent := get_parent()
	if parent == null:
		return false
	var variant: StringName = AllyGoblin.VARIANTS[ally_rng.randi_range(0, AllyGoblin.VARIANTS.size() - 1)]
	var ally := AllyGoblin.new()
	ally.setup(variant, ally_power(), SUMMON_LIFE)
	parent.add_child(ally)
	var dir := aim_direction if aim_direction.length() > 0.01 else Vector2.RIGHT
	ally.global_position = global_position - dir.normalized() * 26.0
	_summon_cd_left = SUMMON_CD
	return true

## 近战挥砍起手也算「攻击」（`D-294`）
func _on_weapon_swing_started(_weapon: WeaponData) -> void:
	_maybe_summon_goblin()

## 【忍者 5 件套】是否穿满 5 件（**档位**判定，不是件数直接比 5：走 `active_tiers()` 同一套聚合）
func ninja_five_piece_active() -> bool:
	if loadout == null:
		return false
	return int(loadout.active_tiers().get(NINJA_SET_ID, 0)) >= NINJA_TIER

## 【忍者 5 件套】本帧是否**已蓄势**（1.5 s 未受伤 + 冷却已好）。纯读取，无副作用。
func ninja_bonus_ready() -> bool:
	return ninja_five_piece_active() and _ninja_cd_left <= 0.0 \
		and _time_since_damage >= NINJA_ARM_DELAY

## 【忍者 5 件套】本次挥砍**实际**伤害（含 +100% 加成）。纯读取 —— 供界面/测试看"这一下多重"。
func melee_swing_damage(w: WeaponData) -> int:
	var dmg := melee_damage_of(w)
	if ninja_bonus_ready():
		dmg = int(round(float(dmg) * NINJA_DAMAGE_MULT))
	return dmg

## 【忍者 5 件套】消耗蓄势 + 起算冷却。**唯一的写点**在 `_apply_melee_stats()`（出手那一刻）。
func _consume_ninja_bonus() -> void:
	_ninja_cd_left = NINJA_COOLDOWN

## 装备/卸下后**立刻**把合计落到组件上（不用等下一帧），其余三项本就是现读。
func _on_loadout_changed() -> void:
	_apply_loadout_stats()

## 把装备合计里**需要落到组件上**的那一项同步过去。
##
## 【为什么 max_health 是"增量"而不是"基础值 + 加成"直接赋值】
## `Health.max_health` **不是**只由玩家基础值决定的：一局里还有别的来源会改它
##（房间清空 `heal`、将来的局内升级、以及**自动化测试**把上限抬到 500 以便测别的系统）。
## 直接写 `health.max_health = 基础 + bonus` 会把这些来源统统抹掉。
## 增量写法既满足"不就地改装备/场景里的基础值"，又不会抢别人的修改。
## ⚠【task-29 / `Design/02-020`】**"基础"现在由 `set_character()` 独家写入**
##（= `CharacterData.max_health`，武士 10 / 游侠 6），它同时把 `_applied_max_health_bonus` 归零
## ⇒ 换角色后装备增量会**重新**按新基数应用（否则会少算那 +N）。
var _applied_max_health_bonus: int = 0

# ---------------------------------------------------------------- 【`D-196`】局内升级加成
## 三选一落到玩家身上的加成（**一局一清**，由 `game.gd::_start_run()` 调 `reset_run_bonuses()`）。
## ⚠ 这里**只存增量**：基础值仍是 `CharacterData` / 场景里的导出值，⛔ 不就地改它们
##（与 `_applied_max_health_bonus` 同一条纪律）。
var run_speed_percent: float = 0.0
## 近战暴击率增量（**小数**：0.05 = +5%）；远程暴击读 `WeaponData`（共享资源）⇒ 本轮只加近战。
var run_crit_add: float = 0.0

# ---- 【`D-236`】游侠主动技能「聚精会神」 ----
const FOCUS_DURATION: float = 15.0
const FOCUS_CD_BASE: float = 10.0
const FOCUS_CD_UPGRADED: float = 8.0
const FOCUS_HURT_CUT: float = 3.0
const CRIT_SPEED_BONUS: float = 0.05
const CRIT_SPEED_TIME: float = 3.0
var _focus_left: float = 0.0
var _focus_cd: float = 0.0
var _focus_ranged: bool = false
var _crit_speed_left: float = 0.0
## 【`D-206` / 武士 4 级】近战武器伤害倍率（`1.0` = 无加成）。⛔ 只作用于近战判定框。
var run_melee_damage_mult: float = 1.0
## 受到伤害减少（**百分数**，与 `Loadout` 的 `damage_reduction_percent` 同口径）。
var run_resist_percent: float = 0.0
## 受击无敌时间增量（秒）。
var run_iframes_add: float = 0.0
var _applied_run_hp_bonus: int = 0

# ---------------------------------------------------------------- 【`D-215`】外部减益（Boss 技能）
## 枯萎：**移动速度与攻击速度同时下降** `wither_percent`（百分数，50 = −50%），在 `wither_time` 秒内
## **先快后慢**衰减到 0（`percent(t) = P × (1 − t/T)²`）。
## ⚠ 只存"会被外部改写"的一份，`reset_run_bonuses()` 里清零；⛔ 不碰 `run_speed_percent`
##（那是玩家自己的三选一成长，混在一起就分不清是谁给的）。
var wither_percent: float = 0.0
var wither_time: float = 0.0
var wither_left: float = 0.0

## 当前生效的枯萎百分比（解析式，不按帧累乘 ⇒ 掉帧也不会算错）。
func wither_now() -> float:
	if wither_left <= 0.0 or wither_time <= 0.0 or wither_percent <= 0.0:
		return 0.0
	var k := clampf(1.0 - wither_left / wither_time, 0.0, 1.0)
	var fall := (1.0 - k) * (1.0 - k)   # 先快后慢：起步陡、尾巴平
	return wither_percent * fall

## 施加/刷新枯萎（同技能连续命中 ⇒ 取两者较强者，不叠加）。
func apply_wither(percent: float, duration: float) -> void:
	var now := wither_now()
	if percent >= now:
		wither_percent = percent
		wither_time = maxf(duration, 0.01)
		wither_left = wither_time
	_sync_wither_to_weapons()

func _tick_wither(delta: float) -> void:
	if wither_left <= 0.0:
		return
	wither_left = maxf(0.0, wither_left - delta)
	if wither_left <= 0.0:
		wither_percent = 0.0
		wither_time = 0.0
	_sync_wither_to_weapons()

## 攻速惩罚落在 `WeaponHolder.external_rate_mult`（独立字段：⛔ 不复用 `fire_rate_mult`，
## 那个是三选一的成长，混用会互相覆盖）。
func _sync_wither_to_weapons() -> void:
	if weapons == null:
		return
	weapons.external_rate_mult = clampf(1.0 - wither_now() / 100.0, 0.05, 1.0)

func _apply_loadout_stats() -> void:
	if loadout == null:
		return
	var stats := loadout.total_stats()
	# 【task-74 / `Design/05-007 §6.2/§6.3`】**百分比减伤的写入点**（本文件是它唯一的写者）。
	# ⚠ 必须在下面那个 `return` **之前**做：`max_health` 增量没变时函数会提前返回，
	#   写在 return 之后 ⇒ "换了套不换血上限"时百分比永远落不进去（四件套静默失效）。
	# 【`D-253`】装备「防御值」= 百分比减伤，与套装/锻造套的 `damage_reduction_percent` **相加**后进同一条链。
	_apply_damage_reduction_percent(float(stats.get("damage_reduction_percent", 0.0))
		+ float(stats.get("defense", 0.0)))
	# 【`D-190` 哥布林套装】**两条族属通道**同样必须在下面那个 `return` 之前：
	#   ① 承伤侧：2 件套「所受来自哥布林伤害 −5%」⇒ 写进受击框的族属抗性表（`/100` 折成小数）；
	#   ② 输出侧：5 件套「对哥布林伤害 +10%」⇒ 交给武器持有者，命中的是哥布林时乘上去。
	# ⚠ 输出侧**不是**改武器基础值（那是共享资源、脱装还原不回去）⇒ 走命中那一刻的回调。
	if hurtbox != null:
		var goblin_resist := float(stats.get("goblin_damage_resist_percent", 0.0))
		if goblin_resist > 0.0:
			hurtbox.family_damage_resist = {&"goblin": clampf(goblin_resist / 100.0, 0.0, 1.0)}
		else:
			hurtbox.family_damage_resist = {}
	if weapons != null:
		weapons.damage_vs_goblin_mult = 1.0 + float(stats.get("goblin_damage_mult", 0.0)) / 100.0
	# 【吟游诗人 5 件套】远程伤害 +20% ⇒ 落到武器持有者的每发弹丸上（`BulletSpawner.damage_mult`）。
	# ⚠ 同样必须在下面那个 `return` **之前**：它和 `max_health` 增量是两条独立的通道。
	if weapons != null:
		weapons.ranged_damage_mult = 1.0 + float(stats.get("ranged_damage_mult", 0.0)) / 100.0

	# ---- 【`D-235`】角色特质 / 法力强化（同样写在 max_health 提前 return 之前）----
	if weapons != null and character != null:
		# 近战攻速惩罚（法师 0.25 ⇒ -75%）；只对近战武器生效，见 `weapon_holder._cooldown_for()`
		weapons.trait_melee_rate_mult = clampf(character.melee_fire_rate_mult, 0.05, 5.0)
		var boosting := _mana_boost_active()
		# ⚠ 倍率走 `mana_boost_values()`（第二档是 ×2 / ×1.5），⛔ 别直接读 `character.mana_boost_*`
		var boost := mana_boost_values()
		weapons.mana_fire_mult = 1.0 + float(boost["fire"]) if boosting else 1.0
		weapons.mana_reload_mult = 1.0 + float(boost["reload"]) if boosting else 1.0

	# ---- 【`D-233`】装备属性第二批接线（6 项，每帧覆盖；⛔ 全部写在下面 max_health 提前 return 之前）----
	# `armor_flat` = 固定减伤点数（int，减伤链里的 `flat` 那一项）
	if hurtbox != null:
		hurtbox.damage_reduction = maxi(0, int(round(float(stats.get("armor_flat", 0.0)))))
	if weapons != null:
		# 伤害 / 射速 / 换弹：三条**装备**倍率（与局内三选一分开存，见 `weapon_holder.gd` 注释）
		weapons.gear_damage_mult = 1.0 + float(stats.get("damage_mult", 0.0)) / 100.0
		weapons.gear_rate_mult = 1.0 + float(stats.get("fire_rate", 0.0)) / 100.0
		weapons.gear_reload_mult = 1.0 + float(stats.get("reload_speed", 0.0)) / 100.0
		# 暴击倍率增量：`crit_damage` 是百分数（+50% ⇒ +0.5），近战/远程共用这一个值
		weapons.extra_crit_mult = float(stats.get("crit_damage", 0.0)) / 100.0
		# 【`D-259`】精准 / 拾取范围 / 幸运：读装备合计，⛔ 不就地改基础值。
		weapons.gear_accuracy_percent = float(stats.get("accuracy", 0.0))
		pickup_radius_percent = float(stats.get("pickup_radius", 0.0))
		luck_percent = float(stats.get("luck", 0.0))
		# 【`D-236`】聚精会神的武器倍率也每帧重写：技能结束 ⇒ 下一帧自然回 1.0
		# （⛔ 必须在下面 `max_health` 的提前 `return` 之前）
		_sync_focus_to_weapons()
	if dash != null:
		# 冲刺冷却缩短（%）：夹到 0~60%，⛔ 不能减到 0（否则可以无限冲）
		dash.gear_cooldown_mult = 1.0 - clampf(float(stats.get("dash_cooldown", 0.0)) / 100.0, 0.0, 0.6)
	# 【`D-237`】武士被动：按**伤害类型**减伤（近战 / 远程分开），与族属抗性叠在同一条结算式里。
	if hurtbox != null:
		if character != null and (character.resist_melee_pct > 0.0 or character.resist_ranged_pct > 0.0):
			hurtbox.damage_kind_resist = {
				DamageKind.Kind.MELEE: character.resist_melee_pct,
				DamageKind.Kind.PROJECTILE_INTERCEPTABLE: character.resist_ranged_pct,
				DamageKind.Kind.LASER: character.resist_ranged_pct,
			}
		else:
			hurtbox.damage_kind_resist = {}
	if weapons != null:
		weapons.rage_damage_mult = 1.0 + (character.rage_damage if (_rage_left > 0.0 and character != null) else 0.0)
		# 【`D-245`】秘术能量只挂在奥术发射器上：拿别的枪回调为空 ⇒ 零行为变化。
		# ⚠ 每帧重写：换枪后下一帧就失效，不需要额外的"换枪时清理"分支。
		var w_now := current_weapon()
		# 【`D-327`】按**数据字段**判，⛔ 不按 id：奥术手套的 id 是 `arcane_gauntlet`，
		# 旧写法 `id == "arcane_launcher"` 会让升级后的「秘术能量 + 三环」整条掉线。
		if w_now != null and w_now.arcane_combo:
			weapons.hit_multiplier_fn = Callable(self, "arcane_hit_multiplier")
		else:
			weapons.hit_multiplier_fn = Callable()
		# 【`D-301`】命中钩子：所有武器通用（毒刃这类"按命中次数生效"的技能靠它）
		weapons.hit_hook = Callable(self, "_on_weapon_hit")
		# 【`D-317`】吸血要拿"这次真正扣了多少血" → 挂在 Hurtbox 的静态结算钩子上（每帧重设，换角色/重开都自动跟上）
		Hurtbox.dealt_hook = Callable(self, "_on_damage_dealt")
		# 【`D-248`】法力代价回调（木制法杖等 `mana_cost > 0` 的武器才会真扣）。
		# ⏔ 每帧重写：没蓝的角色自动不扣，不需要意志分支。
		weapons.attack_cost_cb = Callable(self, "_spend_attack_mana")
	var bonus := int(round(float(stats.get("max_health", 0.0))))
	if bonus == _applied_max_health_bonus:
		return
	var delta := bonus - _applied_max_health_bonus
	_applied_max_health_bonus = bonus
	if delta > 0:
		health.raise_max(delta)      # `Health` 自己会把新增的部分补上（Record C11）
	else:
		health.max_health = maxi(1, health.max_health + delta)
		# 【task-45 修正】**这里原来是 `mini()`** —— 它对 float 会**静默截断**（5.7 → 5）：
		# 脱下加血装备（上限下降）时，小数血量会被吃掉。改用 `minf(float(...))`。
		health.current_health = minf(health.current_health, float(health.max_health))
	health.health_changed.emit(health.current_health, health.max_health)

## 【task-74 / `Design/05-007 §6.3`】**百分比减伤的落值**：`Loadout` 的 `stats` 里是**百分数**
##（`damage_reduction_percent: 15.0`，与 `crit_chance: 4.0` 同口径）⇒ 这里 `/100.0` 折成 `0~1`
## 的小数写进受击框。⚠ 语义 = **覆盖当前值**：`Loadout` 里没有这个键 ⇒ 写 `0.0`
##（3 件锻造件 ⇒ 归 0 ⇒ 池**冻结保留**，不是清池 —— `§6.6 ⑧`）。
## ⛔ 唯一写者：`Hurtbox.damage_reduction_percent` 在 `scripts/**` 里没有第二个写点。
func _apply_damage_reduction_percent(stat_value: float) -> void:
	if hurtbox == null:
		return
	# 【`D-196`】局内升级的减伤与装备**加在同一个池里**再折成小数（不是两条独立通道）。
	hurtbox.damage_reduction_percent = clampf((stat_value + run_resist_percent) / 100.0, 0.0, 1.0)

## 【task-74 / `Design/05-007 §6.3`】小数池的**唯一归零时机** = **每一局开始时**。
## 调用点 = `game.gd::_start_run()`（与 `run_gold` / `run_materials` 同一处；在 `loadout.reset()` 之后）。
## 【为什么不做成"挂在 `health.reset()` 上"（试过并否掉）】`health.reset()` 被 **60+ 处**调用
##（`set_character()` 换角色、各测试直接调）⇒ 那样会变成"换角色也清池"，与
## `§6.3` 的「⛔ 不跨房间清零 / ⛔ 不因装备变化清零」冲突。⇒ 必须由"开一局"那条路径显式调。
## 【为什么收成一个方法而不是让 `game.gd` 直接写字段】池的语义归玩家（将来复活/换局都从这里走），
## 也让"归零时机"在代码里**只有一个入口**、可被断言直接调用。
func reset_damage_reduction_pool() -> void:
	if hurtbox == null:
		return
	hurtbox.damage_reduction_pool = 0.0

# ---------------------------------------------------------------- 【`D-196`】局内升级的落值
## 最大生命 +N（用 `Health.raise_max` ⇒ 当前血也补上新增的那部分，`Record C11`）。
func add_run_max_hp(n: int) -> void:
	if n <= 0:
		return
	_applied_run_hp_bonus += n
	health.raise_max(n)

## 【`D-224`】按**基础**生命上限的百分比加血（`Design/02` E41 生命档：2.5 / 5 / 15%）。
## 基值 = 当前上限 − 已加的 run 增量 ⇒ 与先后顺序无关、可重复叠加。
func add_run_max_hp_percent(pct: float) -> void:
	if health == null or pct <= 0.0:
		return
	var base := maxi(1, health.max_health - _applied_run_hp_bonus)
	add_run_max_hp(maxi(1, int(round(float(base) * pct / 100.0))))

## 【`D-197` 恶魔祭坛】献祭 N 点**生命上限**（本局不可恢复；开新局由
## `reset_run_bonuses()` 一并加回去）。返回 `false` = 上限不够（保底 1 点）。
func sacrifice_max_hp(n: int) -> bool:
	if n <= 0 or health == null or health.max_health - n < 1:
		return false
	# 记成**负**增量 ⇒ `reset_run_bonuses()` 那句 `max_health - _applied_run_hp_bonus`
	# 会把献祭掉的部分也加回来（基础值仍然不动）。
	_applied_run_hp_bonus -= n
	health.max_health -= n
	health.current_health = minf(health.current_health, float(health.max_health))
	health.health_changed.emit(health.current_health, health.max_health)
	return true

## 移动速度 +N%（只乘在有效速度上，⛔ 不改 `max_speed` 导出值）。
func add_run_speed_percent(p: float) -> void:
	run_speed_percent += p

## 暴击率 +p（小数）。⚠ `D-206`：**同一条加成同步写进远程**（`weapons.extra_crit_chance`）
## —— 否则"局外/局内 +暴击"对拿枪的游侠是一次空操作（`D-196` 当初因 `WeaponData` 是共享资源而跳过远程）。
func add_run_crit(p: float) -> void:
	run_crit_add += p
	if weapons != null:
		weapons.extra_crit_chance = run_crit_add

## 受到伤害 −p%（百分数）。与装备减伤**相加**后统一 `clamp 0~1`。
func add_run_resist(p: float) -> void:
	run_resist_percent = minf(40.0, run_resist_percent + p)
	_apply_damage_reduction_percent(stat_of("damage_reduction_percent") + stat_of("defense"))

## 受击无敌时间 +sec 秒。`Health.invincible_time` 在 `_ready()` 里被写成 `hit_invincible_time`，
## 这里在**当前值**上累加（不重写 `hit_invincible_time` 导出值）。
func add_run_iframes(sec: float) -> void:
	run_iframes_add += sec
	if health != null:
		health.invincible_time = hit_invincible_time + run_iframes_add

## 开新局时把"局内升级"全部归零（血量上限用**减回去**的方式，基础值不动）。
## ⚠ 顺序：`game.gd::_start_run()` 在 `player.health.reset()` **之前**调用它。
func reset_run_bonuses() -> void:
	if health != null and _applied_run_hp_bonus != 0:
		health.max_health = maxi(1, health.max_health - _applied_run_hp_bonus)
		health.current_health = minf(health.current_health, float(health.max_health))
	_applied_run_hp_bonus = 0
	run_speed_percent = 0.0
	run_crit_add = 0.0
	run_resist_percent = 0.0
	run_iframes_add = 0.0
	if health != null:
		health.invincible_time = hit_invincible_time * (maxf(1.0, character.invincible_multiplier) if character != null else 1.0)
	# 【`D-236`】聚精会神状态 / 暴击移速 也随新局清零
	_focus_left = 0.0
	_focus_cd = 0.0
	_focus_ranged = false
	# 【`D-245`】秘术能量连击：跨局不继承
	_arcane_target = 0
	_arcane_streak = 0
	_melee_amp = 0.0
	_crit_speed_left = 0.0
	run_melee_damage_mult = 1.0
	wither_percent = 0.0
	wither_time = 0.0
	wither_left = 0.0
	if weapons != null:
		weapons.external_rate_mult = 1.0
	if weapons != null:
		weapons.run_damage_mult = 1.0
		weapons.fire_rate_mult = 1.0
		weapons.reload_speed_mult = 1.0
		weapons.extra_crit_chance = 0.0
	_apply_damage_reduction_percent(stat_of("damage_reduction_percent") + stat_of("defense"))

## 消弹幕（武士特质，Record 02-011）。
## 独立于 Hitbox 实现：Hitbox 的职责是"打 Hurtbox 结算伤害"，
## 让投射物也走 Hurtbox 会把两套语义混在一起。
##
## 【判定形状】与**看得见的刀光**完全一致：距离 ≤ `melee_range` 且在 `melee_arc_deg`
## 扇形内。形状对不上的话，玩家会觉得"明明砍到了却没削掉"。
##
## 【C30 / D-28：这里原来额外放宽 12°】曾写作 `melee_arc_deg * 0.5 + 12.0`，
## 理由是"子弹擦着刀锋过去也该被削掉，那才是爽点"。但那让**消弹幕判定角 = 视觉角的 120%**
## （武士刀：视觉 120°、判定 144°），违反用户 2026-10-08 的硬规则「判定 ≤ 视觉」
## （`DECISIONS.md` D-28、`Design/01` 01-003：78% 是目标、**100% 是上限**）。
## 现在判定角 = `melee_arc_deg`，与刀光多边形（`_apply_melee_weapon_visual()` 用同一个字段生成）严格一致。
## 想让"擦刀锋"更爽 → **改视觉（美术出更大的动作帧），不是把判定放大**。
##
## 【调用时机】由 `_tick_attack` 在**整个判定帧内每帧**调用（不是只在开窗那一帧）。
##
## 【`Design/14 §9.2` / `task-47 · DamageKind`】**判定改为"显式类型"驱动**：
## 组（`"enemy_projectile"`）只当**候选集**，**真正决定清不清**的是目标自己声明的
## `damage_kind` 是否 `can_be_intercepted`（唯一可消 = `PROJECTILE_INTERCEPTABLE`）。
## ⚠ **为什么不能只看组**（`D-76` 原文）：组是"节点近似"，谁进组谁被无差别销毁 ⇒
## "不可被武器消除"就成了**记忆负担**（指望别人记得别加进组）⇒ 一改就假。
## 现在两条**同时**成立才算"结构上不可消"：① 光束不进组；② 哪怕被人误加进组，
## 这里的类型查表**仍然砍不掉它**（`Design/14 §8.4` 明文的唯一分界线）。
func _deflect_enemy_bullets() -> void:
	var w := weapons.swing_weapon()
	if w == null:
		return
	var range_sq := w.melee_range * w.melee_range
	var cos_limit := cos(minf(deg_to_rad(w.melee_arc_deg * 0.5), PI))
	var facing := aim_direction.normalized()

	for node in get_tree().get_nodes_in_group("enemy_projectile"):
		var b := node as Node2D
		if b == null or not is_instance_valid(b):
			continue
		# ⭐**类型闸门**：只清"声明了自己可被击落"的东西。读不到 `damage_kind` 的节点
		# （不该出现在这个组里）一律**不清** —— 保守侧，宁可砍不掉也不误伤。
		if not DamageKind.can_be_intercepted(int(b.get("damage_kind"))):
			continue
		var to_bullet := b.global_position - global_position
		if to_bullet.length_squared() > range_sq:
			continue
		# 贴脸时方向没有意义，直接算命中
		if to_bullet.length_squared() > 1.0 and facing.dot(to_bullet.normalized()) < cos_limit:
			continue

		# 削弹反馈：没有特效的话，玩家根本不知道"刚才那一刀削掉了东西"
		Fx.spawn(Fx.find_container(self), FX_HIT, &"burst", b.global_position, 0.0, 0.7)
		b.queue_free()

# ================================================================ 状态：位移
## 【D-52 / 2026-10-09 用户裁决：冲刺时也可以换弹】
##
## 冲刺态下**整个 `weapons.tick()` 仍然不调**（保持"冲刺时武器冷却/挥砍时间线冻结"的既有手感，
## 那不在 D-52 的范围里），但**换弹计时必须继续推进** —— 否则"换弹中冲刺"会把换弹冻在
## 冲刺结束前（task-22 实测过：`reload_elapsed` 卡住不动）。
## ⇒ 这里单独调 `weapons.tick_reload(delta)`（只推进换弹；它换完会自动装满并复位）。
func _tick_dash(delta: float) -> void:
	velocity = dash.direction() * dash.current_speed()
	weapons.tick_reload(delta)

# ================================================================ 受击 / 死亡
## 【`Design/12:239`】玩家掉血也冒数字，**红色** ⇒ 和"我打中了（白/金）"一眼区分。
## 与 `_on_damaged` 并列订阅同一个信号；暴击色只用于"我打敌人"，玩家这边恒红。
func _on_damage_number(amount: int, _source_position: Vector2, _is_crit: bool,
		_knockback_power: float = 1.0) -> void:
	DamageNumber.spawn(Fx.find_container(self), global_position + Vector2(0, -20), amount, false,
		DamageNumber.COLOR_PLAYER)

## 俯视角不做受击硬直：twin-stick 里被定住是最难受的体验之一。
## 只给击退 + 闪白 + 无敌帧（无敌帧在 Health 里）。
func _on_damaged(_amount: int, source_position: Vector2, is_crit: bool,
		knockback_power: float = 1.0) -> void:
	if state == State.DEAD:
		return
	# 【`D-236`】聚精会神（远程档）受击 ⇒ 剩余时长 −3s（近战档没有这条口径）
	if _focus_left > 0.0 and _focus_ranged:
		_focus_left = maxf(0.0, _focus_left - FOCUS_HURT_CUT)
		if _focus_left <= 0.0:
			_end_focus()
	# 【`D-237`】武士：受**非 DOT** 伤害 ⇒ 返斩击 CD（一档 50% / 二档全部）；二档另触发 3s 增伤。
	if _is_strike_caster() and hurtbox != null and hurtbox.last_damage_kind != DamageKind.Kind.DOT:
		if dash != null:
			var refund: float = dash.strike_cooldown_left()
			dash.refund_strike_cooldown(refund if skill_tier_now() >= 2 else refund * 0.5)
		if skill_tier_now() >= 2 and character != null and character.rage_damage > 0.0:
			_rage_left = RAGE_TIME
	# 【task-23 / `Design/18 §2` #3】玩家受击音（`player_hurt`）。
	# ⚠ 玩家的受击音走**这条链路**（`Health.damaged`），不从 `Hurtbox` 出 —— `Hurtbox` 那条
	#   只负责"打敌人"的 `hit`/`hit_crit`（见 `hurtbox.gd` 的注释）⇒ 两者**不会互相借音**。
	# ⚠ 同帧多段伤害只响一次（`Sfx` 内部同帧节流）。
	Sfx.play(&"player_hurt")

	# 【追加裁决】受击动画的方向**锁定在这一瞬间**。
	# ⚠ **必须在最前面取**（本函数后面会改 `velocity`、置 `_hurt_anim_timer`）：
	#   - 先置计时器 ⇒ `_desired_anim()` 已变成 `hurt`，取到的是**上一次锁的角度**；
	#   - 先改速度（下面 `velocity = ...` 会把速度清掉/改向）⇒ `_desired_anim()` 会从 `run` 变 `idle`，
	#     于是"跑动中被打"会锁到**瞄准方向**而不是跑步方向（两条都是实测踩到的）。
	_locked_angle = _body_angle()

	# 【task-36 / U1】**受伤中断回血** + 重置"5 秒未受伤"计时（两条规则在同一处落地）
	_time_since_damage = 0.0
	healing_cancel()

	var away := global_position - source_position
	if away.length() < 1.0:
		away = Vector2.RIGHT

	# 【P-01】平面分量与高度分量**同源**：都乘同一个 `knockback_power`
	# （来自攻击方 `Hitbox` / `Bullet` ← `WeaponData`）。
	var power := maxf(knockback_power, 0.0)
	velocity = away.normalized() * knockback_velocity * power
	if visual_height != null and power > 0.0:
		visual_height.launch(visual_height.launch_v0 * power)

	# 暴击用金色闪烁区分，普通受击白色闪烁（都在规范调色板内）
	_hurt_anim_timer = 0.2
	_flash((Palette.HIT_GOLD if is_crit else Palette.HIT_WHITE) * flash_boost)

## 落地回调。`height_from` = 本次滞空达到的**最高点**。
##
## ⚠ **本版只做可见反馈；落地伤害刻意留空不实现**（`DECISIONS.md` D-22 用户裁决）。
## 将来接落地伤害就写在这个函数里，用 `height_from` 换算。
func _on_landed(height_from: float) -> void:
	if height_from < min_landing_fx_height:
		return
	Fx.spawn(Fx.find_container(self), FX_DUST, &"puff", global_position)
	# 【落地伤害 —— 刻意留空，不要填】

func _on_died() -> void:
	# 【追加裁决】倒地动画的方向同样**锁定在这一瞬间**（死亡时不该再跟着移动/瞄准转）
	_locked_angle = _body_angle()
	state = State.DEAD
	velocity = Vector2.ZERO
	_interrupt_melee()
	dash.cancel()
	# 【H1 / task-22 §A11 第 7 行】死亡 = 复位：清掉换弹状态。
	# 不清的话 HUD 会在死亡画面（世界已停、`_read_actions` 提前返回）一直挂着"换弹中"。
	weapons.cancel_reload()
	aim_line.visible = false
	target_marker.visible = false
	collision_layer = 0
	collision_mask = 0
	hurtbox.set_deferred("monitorable", false)
	if body != null:
		body.play(&"dead")
	_reset_art_modulate()
	# P-01：死亡瞬间把高度归零，否则尸体会停在半空
	if visual_height != null:
		visual_height.reset_height()
	died.emit()

func _interrupt_melee() -> void:
	weapons.abort_swing()
	_end_attack()

# ================================================================ 视觉
func _update_aim() -> void:
	# 设置里的自动瞄准开关与强度（Record 02-009 / E4：「可在设置中关闭」）
	if App.settings != null:
		auto_aim.enabled = App.settings.auto_aim_enabled
		auto_aim.strength = App.settings.auto_aim_strength
	# 自动瞄准辅助：把原始瞄准方向往附近敌人那边掰一点。
	# 【`D-225` 用户 2026-10-21】狙击枪**不吃辅助**（`disables_auto_aim`）：
	# 辅助吸附会把准星从远处目标上掰开，而狙击的卖点就是精确点杀。
	# ⚠ 判据是**武器数据字段**，⛔ 不写 `id == "sniper"`（换皮肤/新枪不用改这里）。
	var w := current_weapon()
	var no_assist: bool = w != null and w.disables_auto_aim
	aim_direction = _raw_aim_direction() if no_assist else auto_aim.resolve(global_position, _raw_aim_direction())
	aim_pivot.rotation = aim_direction.angle()

## 原始瞄准方向（未经自动瞄准修正）。
##
## 【两个守卫的顺序很重要】手动覆写是**归一化向量，长度恒为 1**；
## 而"鼠标离角色太近"的判据是**长度小于 2 像素**。
## 如果先判断"长度 < 2"，覆写向量会被当成"鼠标太近"而退回上一帧方向，
## 导致瞄准完全失效 —— 这个顺序写反过一次，表现为子弹朝莫名其妙的方向飞。
func _raw_aim_direction() -> Vector2:
	# 1. 手动覆写优先（自动化测试 / 手柄右摇杆 / 录像回放）
	if aim_override.length() > 0.01:
		return aim_override.normalized()

	# 2. 否则读鼠标
	var raw := get_global_mouse_position() - global_position
	if raw.length() < 2.0:
		# 鼠标几乎压在角色身上时保持上一帧方向，避免方向抖成随机值
		return aim_direction
	return raw.normalized()

func _update_visual() -> void:
	# 【task-32】朝向帧跟着瞄准走（纯函数 `facing_index()`，逐方向可断言）
	_update_facing()
	# 【task-43 / P1】武器镜像（`|角度| > 90°` ⇒ 视觉镜像，**不动真实瞄准角**）
	_apply_weapon_mirror()
	# 【task-43 / P3】主/次模式切换时**刀光与判定跟着换**（用"当前生效的那把"重建）
	_sync_melee_visual_to_swing()
	# 【task-34 / S1】手持武器的挥砍位移 / 开火后坐（**只改表现层**：`offset` 与 `rotation`）
	_update_held_weapon_motion()
	# 【task-38 / BUG-2-B】影子几何裁剪（与障碍物重叠的顶点推出去；无遮挡时逐点还原）
	_update_shadow_clip()
	# 【task-40】回血可见反馈（**第 1 帧就可见**，强度随实际速率变化）
	_update_heal_feedback(get_physics_process_delta_time())

	# 瞄准辅助线。设置里可关（有人觉得它挡视线）—— 关掉不影响实际瞄准。
	var show_line := App.settings == null or App.settings.show_aim_line
	aim_line.visible = state != State.DEAD and show_line
	aim_line.points = PackedVector2Array([Vector2.ZERO, aim_direction * aim_line_length])

	# 自动瞄准锁定的目标上挂一个准星，让"辅助生效了"这件事对玩家可见
	# （Record 02-009 的结论：辅助必须可见，否则玩家不知道它在帮自己还是抢准星）
	if auto_aim.has_target():
		target_marker.visible = true
		target_marker.global_position = auto_aim.target.global_position
	else:
		target_marker.visible = false

func _update_melee_arc() -> void:
	var w := weapons.swing_weapon()
	if w == null:
		melee_arc.visible = false
		return
	melee_arc.visible = true
	# 淡出：Alpha 要整体赋值，不能直接改 color.a（Godot 不允许改内建类型的子属性）
	var c := melee_arc.color
	c.a = 0.5 * (1.0 - weapons.swing_progress())
	melee_arc.color = c

## 武器换了：枪管/手持武器/刀光要跟着换
##
## 【task-11 / §7.8.2】手持武士刀与程序绘制的 `Gun` 多边形**互斥**：
## 近战显示刀（有贴图的那把）、远程显示枪。贴图**按 `id` 查表**而不是按"是不是近战"——
## 将来加第二把近战武器时，没有手里贴图的那把会正确地显示成"没有手持贴图"而不是错拿武士刀。
func _refresh_weapon_visuals() -> void:
	var w := weapons.current_weapon()
	var is_melee := w != null and w.is_melee()

	gun_poly.visible = not is_melee
	# 【task-34 / S1】按 id 解析手持贴图（旧 4 把 preload、新 9 把候选路径惰性解析）
	held_weapon.texture = held_weapon_texture_of(w)
	# 【task-18】`visible = 有贴图就显示` —— 不再要求"必须是近战"（那会让远程枪的贴图永远画不出来）。
	# 「互斥」语义因此变成：**有手持贴图 ⇒ 画贴图、不画多边形枪**；
	# 只有"近战但美术还没出图"或"远程但表里没有这把"时才退回程序绘制的 `Gun` 多边形（兜底）。
	held_weapon.visible = held_weapon.texture != null
	gun_poly.visible = not is_melee and not held_weapon.visible

	if is_melee:
		_apply_melee_weapon_visual(w)
	else:
		melee_arc.visible = false
	# 换武器 ⇒ 挥砍/后坐的**表现层偏移清零**（新武器从干净姿态开始，不继承上一把的旋转/位移）
	_recoil_t = 0.0
	var wid: StringName = w.id if w != null else &""
	held_weapon.rotation = held_rotation_for(wid)
	held_weapon.offset = held_anchor_for(wid)

## 取某把武器的手持贴图（`null` 武器 ⇒ `null`）。抽出成函数是因为 `_refresh_weapon_visuals()`
## 里那句三元表达式在加解析路径后会太长，且**测试要按 id 逐个断言"有贴图"**。
func held_weapon_texture_of(w: WeaponData) -> Texture2D:
	if w == null:
		return null
	return PlayerController.held_texture(w.id)

## 按当前近战武器重建判定形状与刀光多边形
func _apply_melee_weapon_visual(w: WeaponData) -> void:
	# 判定形状：身前一个大圆。宽松比精确好 —— 玩家预期"挥砍应该能砍到"
	#
	# 【C30 / D-28：半径从 0.72 收到 0.64】最远触及 = `圆心 + 半径`。
	# 原值 `0.36 + 0.72 = 1.08 × melee_range` ⇒ **判定比刀光长 8%**
	# （武士刀：刀光 68px、判定最远 73.4px），违反「判定 ≤ 视觉」。
	# 圆心保持 `0.36 × range`、半径收成 `0.64 × range` ⇒ 最远**恰好 = melee_range**，
	# 与刀光外弧（下面用同一个 `melee_range` 生成）重合；近端也顺带从 −0.36 收到 −0.28。
	# 规格：`Design/01` 01-003 修法 A；`DECISIONS.md` D-28 / D-36。
	var circle := melee_shape.shape as CircleShape2D
	if circle == null:
		circle = CircleShape2D.new()
		melee_shape.shape = circle
	circle.radius = w.melee_range * 0.64
	melee_shape.position = Vector2(w.melee_range * 0.36, 0.0)

	# 刀光：月牙形（外弧正着拼、内弧反着拼）
	var half := deg_to_rad(w.melee_arc_deg * 0.5)
	var steps := 16
	var pts := PackedVector2Array()
	for i in steps + 1:
		pts.append(Vector2.from_angle(lerpf(-half, half, float(i) / float(steps))) * w.melee_range)
	for i in range(steps, -1, -1):
		pts.append(Vector2.from_angle(lerpf(-half, half, float(i) / float(steps))) * (w.melee_range * 0.30))

	melee_arc.polygon = pts
	melee_arc.color = Color(w.color.r, w.color.g, w.color.b, 0.5)
	melee_arc.visible = false

## 受击闪白。视觉现在是 AnimatedSprite2D，没有 Polygon2D 的 color 属性，
## 改用 modulate —— 但 modulate 是**乘法**，所以传进来的颜色要 >1 才会"烧白"。
##
## 【task-32】两套角色视觉（`Body` / `DirSprite`）**都要闪**：只闪 `Body` 时，
## 8 方向图开启（`Body` 隐藏）就看不到任何受击反馈 —— 这是"两套视觉"最典型的漏一处。
func _flash(color: Color) -> void:
	if body == null and dir_sprite == null and anim_sprite == null:
		return
	# 设置里可关（无障碍选项：对闪烁敏感的人需要它）。关掉后靠血格变化反馈。
	if App.settings != null and not App.settings.show_damage_flash:
		return
	for node in _art_nodes():
		node.modulate = color
	var tween := create_tween()
	for node in _art_nodes():
		tween.parallel().tween_property(node, "modulate", Color.WHITE, 0.18)

## 【task-34 / S1：让"手上有东西"成立】手持武器的**动作表现**：近战挥砍扫过 + 远程开火后坐。
##
## 【为什么写在 `offset` / `rotation` 上，而不是 `position`】
## `visual_height` 的抬升（`lift_paths` 里有 `AimPivot/HeldWeapon`）**每帧重写 `position`** ——
## 两者共用 `position` 会互相覆盖（被击退时刀会"粘"在原地）。`offset` 是**绘制偏移**、`rotation`
## 是节点自身旋转，视觉高度轴都不碰 ⇒ 两套表现可以同时生效。
##
## ⚠ **纯表现层**：`MeleeArc`（刀光）与 `MeleeHitbox`（判定）的时序/形状**一个字没动**（`D-21`/`D-22`）。
## 挥砍位移由 `weapons.swing_progress()` 驱动，而它本来就是"判定窗口"的同一条时间轴 ——
## 所以刀扫到最快的时刻，正好是判定帧；但这只是**视觉与判定的时间轴一致**，判定本身不读这里的值。
func _update_held_weapon_motion() -> void:
	if held_weapon == null:
		return
	# 后坐余量衰减（远程）
	_recoil_t = maxf(0.0, _recoil_t - get_physics_process_delta_time())

	var w := weapons.swing_weapon()
	var swinging := weapons.is_swinging() and w != null and w.is_melee()
	var rot := 0.0
	var bow := Vector2.ZERO

	if swinging:
		# ① 挥砍：**判定窗口内从一侧扫到另一侧**，随后在收招段收回 0
		#（收招段本来就占 `attack_recovery / total`，所以末帧 ≈ 0 ⇒ **不需要额外的收招计时**，
		#  挥砍被打断时最多"一帧收回"，肉眼不可见）
		var total := maxf(w.total_attack_time(), 0.001)
		var active_end := clampf((w.attack_startup + w.attack_active) / total, 0.05, 1.0)
		var t := weapons.swing_progress()
		var half := deg_to_rad(w.melee_arc_deg * 0.5) * SWING_ARC_SCALE
		if t <= active_end:
			rot = lerpf(-half, half, smoothstep(0.0, active_end, t))
		else:
			rot = lerpf(half, 0.0, smoothstep(active_end, 1.0, t))
		# 手部沿浅弧前拱（中段最远）——"有位移"的可见证据
		bow = Vector2(0.0, -sin(PI * t) * SWING_BOW)
	elif _recoil_t > 0.0:
		# ② 远程后坐：沿 −X 退 `RECOIL_PX` 再回位（线性回位，够用且不引入新状态机）
		bow = Vector2(-RECOIL_PX * (_recoil_t / RECOIL_TIME), 0.0)

	var cw := weapons.current_weapon()
	var wid: StringName = cw.id if cw != null else &""
	held_weapon.rotation = held_rotation_for(wid) + rot
	held_weapon.offset = held_anchor_for(wid) + bow

## 需要一起闪白 / 一起复位的角色视觉节点（见 `_flash()` 与 `reset_for_new_room()`）。
## 【task-33】三套角色视觉（`Body` / `DirSprite` / `AnimSprite`）**一个都不能漏** ——
## 漏了哪一套，那一套在受击时就**没有任何反馈**（这正是"多套视觉"最典型的坑）。
func _art_nodes() -> Array[CanvasItem]:
	var out: Array[CanvasItem] = []
	if body != null:
		out.append(body)
	if dir_sprite != null:
		out.append(dir_sprite)
	if anim_sprite != null:
		out.append(anim_sprite)
	return out

## 把两套角色视觉的 modulate 一起复位（死亡 / 换房时用）
func _reset_art_modulate() -> void:
	for node in _art_nodes():
		node.modulate = Color.WHITE

# ================================================================ 对外
## 【task-23 / `Design/21 §1.4`】首发抬手开始（= 按下扳机那一刻）⇒ **开火动画在这里起播**。
##
## 【为什么必须在这里，而不是 `_on_weapon_fired()`】改前是"出膛那一刻才
## `_fire_anim_timer = _fire_anim_len`" ⇒ `anim_fire` 整段是**事后**动画（后坐/收招），
## **前面没有任何窗口** —— 用户看到的"攻击没有抬手"就是这条（`Design/21 §0.3③`）。
func _on_weapon_windup(_w: WeaponData) -> void:
	if is_melee_weapon():
		return
	_start_fire_anim(false)

## 起播开火动画（纯表现：状态机 / 移速 / 判定一概不动）。
## `skip_windup = true` ⇒ **跳过抬手段**（从"出膛"帧起播）：用于**按住连发的后续各发**
##（`§1.4` 明文"持续按住时后续各发**不再抬手**"⇒ 动画也不该再演一遍抬手）。
func _start_fire_anim(skip_windup: bool) -> void:
	if not _has_anim(&"fire"):
		return                      # 缺帧：不接受开火动画 ⇒ `_desired_anim()` 回退 idle/walk（`D-27`）
	_fire_anim_timer = maxf(anim_window_for(&"fire"), 0.0)
	var frames := _action_frame_count(&"fire")
	var bias := 0.0
	if skip_windup and frames > 0:
		bias = float(clampi(int(round(float(frames) * FIRE_WINDUP_SHARE)), 1, frames))
	_fire_anim_bias = bias
	if _anim_action == &"fire":
		# 已经在播 `fire` ⇒ 直接跳到目标帧（不经过"换动作"分支；否则连发的后续各发会一直停在末帧）
		_anim_t = bias

## 开火信号转发给主控（主控负责镜头震动），顺便在枪口放一发闪光
## 【`D-302`】蓄力冲刺释放：朝鼠标冲一段，对沿途敌人结算 125% 近战伤害。
func _stab_release() -> void:
	var w := current_weapon()
	if w == null:
		return
	var dir := aim_direction
	if dir.length_squared() < 0.0001:
		dir = Vector2.RIGHT
	dir = dir.normalized()
	if dash != null:
		dash.try_strike(dir, 0.4, false, 0.5)
	var dmg := int(round(float(melee_damage_of(w)) * 1.25))
	for e in get_tree().get_nodes_in_group("enemies"):
		var eb := e as EnemyBase
		if eb == null or not is_instance_valid(eb) or not eb.is_targetable():
			continue
		var rel := eb.global_position - global_position
		var along := rel.dot(dir)
		if along < -8.0 or along > 130.0 or absf(rel.cross(dir)) > 26.0:
			continue
		var hb: Hurtbox = eb.hurtbox
		if hb != null:
			hb.apply_damage(maxi(1, dmg), global_position, false, 0.6, DamageKind.Kind.MELEE, &"")

## 【`D-302`】技能状态读数（HUD / 测试用）
func stab_charge_left() -> float:
	return _stab_left

func burst_left() -> int:
	return _burst_left

func gauntlet_left() -> float:
	return _gauntlet_left

func _on_weapon_fired(shake: float, recoil: Vector2) -> void:
	# 【`D-302`】三连发：每开一枪消耗一次，用完恢复单发
	if _burst_left > 0:
		_burst_left -= 1
		if _burst_left <= 0 and weapons != null:
			weapons.burst_shots = 0
	# 【C29】远程开火 → 进"开火动画窗口"。`weapons.fired` 只在 `_fire_gun()` 里发，
	# 所以这里天然只对远程生效；再判一次是为了将来近战也接 `fired` 时不误播。
	if not is_melee_weapon():
		if weapons.last_shot_had_windup():
			# 【`§1.4`】首发那一发：动画**在按下时就已经起播**了 ⇒ 这里只把窗口补足到 W，
			# **不重新起播**（重新起播会把"抬手 → 出膛 → 收招"整段打断）。
			_fire_anim_timer = maxf(_fire_anim_timer, anim_window_for(&"fire"))
		else:
			# 按住连发的后续各发（本发**没有**抬手）⇒ 从"出膛"帧起播。
			_start_fire_anim(true)
		# 【task-34 / S1】手持贴图的**后坐**（纯表现层：子弹/判定/镜头一行没动）
		_recoil_t = RECOIL_TIME
	# 【`D-294`】王冠：远程开火也算「攻击」
	_maybe_summon_goblin()
	if recoil.length() > 0.01:
		velocity += recoil
	Fx.spawn(Fx.find_container(self), FX_MUZZLE, &"flash",
		global_position + aim_direction * weapons.muzzle_offset, aim_direction.angle())
	fired.emit(shake)

func current_weapon() -> WeaponData:
	return weapons.current_weapon()

func is_melee_weapon() -> bool:
	var w := weapons.current_weapon()
	return w != null and w.is_melee()

## 进入新房间 / 重开一局时复位
func reset_for_new_room() -> void:
	# 【task-38】影子原始形状快照（只做一次；裁剪总是从它出发 ⇒ 不会逐帧累积变形）
	if shadow != null and _shadow_base.is_empty():
		_shadow_base = shadow.polygon
	state = State.MOVE
	velocity = Vector2.ZERO
	_interrupt_melee()
	weapons.reset()
	# ⚠ **刻意不复位 `loadout` / `inventory`**：换房间不该把装备与背包清掉
	#（`Design/02-019 §④.6`：背包内的物品不受"离开房间清理掉落"影响）。
	# 一局的复位点在 `game.gd::_start_run()`（`loadout.reset()` / `inventory.reset()`）。
	dash.reset()
	collision_layer = 2
	collision_mask = 1 | 4
	hurtbox.set_deferred("monitorable", true)
	_hurt_anim_timer = 0.0
	_fire_anim_timer = 0.0
	_fire_anim_bias = 0.0
	if body != null:
		body.play(&"idle")
	_reset_art_modulate()
	aim_line.visible = true
	health.damage_multiplier = 1.0
	# P-01：换房/开局要把高度归零。不清的话新房间会以一个悬空的角色开场，
	# 而 `landed` 也永远不会发（新房间的 z 从 0 开始，没有"从空中落下"这回事）。
	if visual_height != null:
		visual_height.reset_height()

## ================================================================ 【`D-235`】法力（法师）
## 法力上限：初始 100，局外等级每升 1 级 +10（最高 4 级 ⇒ 130）。
## ⚠ 用户 2026-10-23 只说"随等级提升"，没说是局外还是局内 ⇒ 这里按**局外角色等级**
##   （`SaveData.character_levels`）算，因为它跨局持久、与"角色成长"语义一致。见 `Q37 ①`。
func max_mana_for_level() -> float:
	if character == null or not character.has_mana:
		return 0.0
	var lv := 1
	if App.save_data() != null:
		lv = App.save_data().character_level(String(character.id))
	# 【`D-259`】装备「法力上限」= 固定点数，直接加在等级算出来的上限上。
	return character.max_mana + 10.0 * float(maxi(0, lv - 1)) + maxf(0.0, stat_of("max_mana"))

## 法力条比例（HUD 读它；没有法力角色恒 0）。
func mana_ratio() -> float:
	var top := max_mana_for_level()
	return 0.0 if top <= 0.0 else clampf(mana / top, 0.0, 1.0)

## 被动档位：2 = 升级后（局外角色等级 ≥ MAX_LEVEL 时解锁）。
## ⚠ 用户没给解锁条件；`Design/02` 的"被动 2"门槛是局内 10 级 + 首个 Boss，本版没有
##   角色经验来源（`Q20`），所以先用"局外满级"当门槛 —— 见 `Q37 ②`。
## 【`D-236`】通用"技能档位"：1 = 升级前，2 = 升级后（局外等级满级）。
## 法师的法力被动 / 游侠的聚精会神与经验老道共用这一条门槛（`Q37 ②`）。
func skill_tier_now() -> int:
	if character == null:
		return 1
	var lv := 1
	if App.save_data() != null:
		lv = App.save_data().character_level(String(character.id))
	return 2 if lv >= MetaProgress.MAX_LEVEL else 1

func mana_passive_tier_now() -> int:
	if character == null or not character.has_mana:
		return 1
	return skill_tier_now()

## 档位对应的加成（`D-244` 用户口径：升后 = 射速 +10% / 换弹 +20% / 每秒扣 10）。
## ⛔ 数值只在 `CharacterData` 里存一份；这里的系数也取自它（`MANA_T2_*`）。
func mana_boost_values() -> Dictionary:
	if character == null:
		return {"fire": 0.0, "reload": 0.0, "drain": 0.0}
	var tier2 := mana_passive_tier_now() >= 2
	return {
		"fire": character.mana_boost_fire * (CharacterData.MANA_T2_FIRE_MULT if tier2 else 1.0),
		"reload": character.mana_boost_reload * (CharacterData.MANA_T2_RELOAD_MULT if tier2 else 1.0),
		"drain": character.mana_drain_per_sec * (CharacterData.MANA_T2_DRAIN_MULT if tier2 else 1.0),
	}

## 现在是否吃"法力强化"：有蓝、拿的是**非法术的远程武器**、且法力 > 0。
func _mana_boost_active() -> bool:
	if character == null or not character.has_mana or mana <= 0.0:
		return false
	var w := weapons.current_weapon()
	if w == null:
		return false
	# 只强化"非法术的远程武器"（近战 / 法术武器都不吃）
	return w.type_tag != "magic" and w.type_tag != "melee"

## "正在射击"窗口：开火前摇/后摇 + 近战挥砍 + 换弹都算，⛔ 不是"每发扣一次"，
## 这样连点/点射都压不掉法力消耗（用户 2026-10-23 明确要求）。
func in_shooting_window() -> bool:
	if weapons == null:
		return false
	# 【`D-323`】换弹**不算射击窗口**（用户 2026-10-25：法师换弹时不该继续扣蓝）。
	# `D-244` 的窗口本来只指"抬手 + 后摇"，换弹是另一回事。
	return weapons.is_swinging() or _fire_anim_timer > 0.0

func _tick_mana(delta: float) -> void:
	if character == null or not character.has_mana:
		return
	var top := max_mana_for_level()
	if top <= 0.0:
		return
	_lightning_cd = maxf(0.0, _lightning_cd - delta)
	var vals := mana_boost_values()
	if _mana_boost_active() and in_shooting_window():
		# 射击窗口内按秒扣（含前摇后摇）
		mana = maxf(0.0, mana - float(vals["drain"]) * delta)
		mana_regen_left = character.mana_regen_delay
		return
	mana_regen_left = maxf(0.0, mana_regen_left - delta)
	if mana_regen_left <= 0.0:
		mana = minf(top, mana + mana_regen_rate() * delta)

## 【`D-244`】手持**法术武器**（`type_tag == "magic"`）时的回蓝加成：升前 +15% / 升后 +25%。
## （`D-243` 的自定值 1.5 倍已被用户 2026-10-23 的正式口径取代，`Q40` 随之作废。）
func mana_regen_bonus() -> float:
	var tier2 := mana_passive_tier_now() >= 2
	return CharacterData.MANA_REGEN_BONUS_T2 if tier2 else CharacterData.MANA_REGEN_BONUS_T1

## 当前每秒法力恢复量（未生效时为 0）。测试用它比对"拿法术武器 vs 拿枪"的速率。
func mana_regen_rate() -> float:
	if character == null or not character.has_mana:
		return 0.0
	var base := character.mana_regen_per_sec
	if base <= 0.0:
		return 0.0
	var w := current_weapon()
	if w != null and String(w.type_tag) == "magic":
		base *= 1.0 + mana_regen_bonus()
	# 【`D-259`】装备「法力回复」= 固定点数/秒，最后加，不受法杖倍率放大。
	return base + maxf(0.0, stat_of("mana_regen"))

## 主动技能：法师 = 闪电。
func _is_lightning_caster() -> bool:
	return character != null and character.active_skill == "lightning"

func _setup_active_skill() -> void:
	if _lightning == null:
		_lightning = preload("res://scripts/components/lightning_skill.gd").new()
		add_child(_lightning)
	if _lightning.has_method("setup"):
		_lightning.setup(self)
	_lightning.visible = _is_lightning_caster()

## 【`D-262`】主动技能**名字**的唯一出处（大厅面板、HUD 提示都读这里）。
## ⚠ 以前大厅只写"做什么"，玩家看不到技能叫什么；名字散在各处又必然漂移 ⇒ 统一在这。
static func skill_name_for(active_skill: String) -> String:
	match active_skill:
		"lightning":
			return "闪电"
		"focus":
			return "聚精会神"
		"strike":
			return "会心一击"
		_:
			return "疾跑"

## 主动技能冷却比例（HUD / 测试用）。
## HUD 主动技能冷却环：0 = 冷却中，1 = 可用。
func active_skill_ratio() -> float:
	if character != null and character.active_skill == "focus":
		if _focus_left > 0.0:
			return 0.0
		return 1.0 if _focus_cd <= 0.0 else 1.0 - clampf(_focus_cd / focus_cd_total(), 0.0, 1.0)
	if _is_strike_caster():
		if dash != null and dash.is_striking():
			return 0.0
		return 1.0 - dash.get_cooldown_ratio() if dash != null else 1.0
	return 1.0 if _lightning_cd <= 0.0 else 1.0 - clampf(_lightning_cd / lightning_cd_total(), 0.0, 1.0)

## 【`D-238`】闪电 CD（用户 2026-10-23 口径）：升级前 8s / 升级后 6s。
const LIGHTNING_CD_BASE: float = 8.0
const LIGHTNING_CD_UPGRADED: float = 6.0
## 【`D-238`】每次施放消耗法力（用户口径 25 点）。
const LIGHTNING_MANA_COST: float = 25.0
## 【`D-316`】木乃伊法杖右键：禁锢时长（用户口径 1s）与"已损失生命"的结算比例（33.3%）
## 【`D-317`】吸血窗口时长（右键「生命汲取」开的窗口内，造成的真实伤害按比例回血）
const LIFESTEAL_SKILL_TIME: float = 5.0
## 【`D-321`】内脏发射器倾泻弹匣时把玩家往后推的速度
const DUMP_RECOIL_SPEED: float = 380.0
const DUMP_RECOIL_DECAY: float = 1400.0
const BANDAGE_ROOT_TIME: float = 1.0
const BANDAGE_MISSING_RATIO: float = 0.333

func lightning_cd_total() -> float:
	return LIGHTNING_CD_UPGRADED if skill_tier_now() >= 2 else LIGHTNING_CD_BASE

# ============================================================ 【`D-237`】武士「会心一击」
## 口径（用户 2026-10-23）：冲刺斩 = 主动技能槽（⛔ 不是位移技能）。
## 一档：CD 15s，冲刺期间受 80% 减伤（`damage_multiplier = 0.2`）；首个敌人 ×1.0、后续 ×0.5；
##       每受一次非 DOT 伤害返 50% CD。二档：CD 12.5s，冲刺期间无敌；首 ×1.5、后续 ×1.0；
##       受非 DOT 伤害返**全部** CD；击杀返剩余 CD 的 25%。
## 【`D-262`】会心一击的伤害倍率 / 击杀返还，与大厅文案共用这一份（⛔ 别在 UI 里再写死数字）
const STRIKE_FIRST_MULT_T1: float = 1.0
const STRIKE_REST_MULT_T1: float = 0.5
const STRIKE_FIRST_MULT_T2: float = 1.5
const STRIKE_REST_MULT_T2: float = 1.0
const STRIKE_KILL_REFUND: float = 0.25
const STRIKE_CD_BASE: float = 15.0
const STRIKE_CD_T2: float = 12.5
const STRIKE_HIT_RADIUS: float = 34.0
const RAGE_TIME: float = 3.0
var _strike_first_used: bool = false
## 【`D-237`】本次斩击已经吃过的敌人（⛔ 逐帧扫描不许重复结算）
var _strike_hit: Array = []
var _rage_left: float = 0.0
## 【`D-259`】装备百分比通道：精准（缩散布）/ 拾取范围 / 幸运。每帧由 `_apply_loadout_stats()` 重写。
var pickup_radius_percent: float = 0.0
var luck_percent: float = 0.0

## 【`D-245`】秘术能量：上一次命中的目标 instance_id（0 = 没有）与当前连击数。
## ⚠ 连击数**含**这一次命中：第 1 下 ×1、第 2 下 ×1、第 3 下 ×2 然后清零。
## 【`D-247`】近战伤害增幅（训练木剑特性）：每次**命中敌方** +1%，上限 +100%（= 1.0）。
## 连击式叠加，⛔ 与局内三选一 / 装备倍率分开存（归因不同）。
var _melee_amp: float = 0.0
## 【`D-294`】王冠召唤：冷却剩余 + 召唤用 RNG（测试可 seed 复现）
var _summon_cd_left: float = 0.0
var ally_rng := RandomNumberGenerator.new()
## 【`D-301`】武器技能「毒刃」：接下来 N 次命中附带毒 DOT（2/秒 × 3 秒）。
## 次数是玩家侧状态（"还剩几次命中"），DOT 本体交给 `DotSource`（`Design/01-006`）。
const POISON_CHARGES: int = 3
const POISON_DAMAGE: int = 2
const POISON_TICKS: int = 3
const POISON_INTERVAL: float = 1.0
var _poison_charges: int = 0
## 【`D-316`】上一次绷带禁锢命中的敌人数（只读出口 `bandage_bind_last()`）
var _bandage_bind_last: int = 0
## 【`D-317`】吸血窗口剩余时间与比例（0 时完全不结算）
var _lifesteal_left: float = 0.0
## 【`D-321`】倾泻弹匣的后坐力速度（叠在移动目标里，不直接改 velocity）
var _recoil_vel: Vector2 = Vector2.ZERO
var _lifesteal_ratio: float = 0.0
## 【`D-317`】吸血结算：由 `Hurtbox.dealt_hook` 回调（参数：命中盒、实扣血量、伤害类型）
var _skill_cd: Array[float] = [0.0, 0.0]   # 【`D-324`】武器技能冷却**按武器槽各算各的**
## 【`D-305`】毒雾叠层：每 0.5s 最多加一层，最多 6 层同时存在
## （一层活 3s、每 0.5s 来一层 ⇒ 3 / 0.5 = 6）
## 【`D-312`】用户 2026-10-24：叠层放慢到 1s 一层、上限 5 层（原 0.5s / 6 层）
const POISON_STACK_SLOTS: int = 3
const POISON_STACK_GAP_MS: int = 2000
var _poison_slot: int = 0
## 【`D-302`】三连发剩余枪数 / 蓄力冲刺剩余蓄力 / 奥术手套增益剩余
var _burst_left: int = 0
var _stab_left: float = 0.0
var _gauntlet_left: float = 0.0

var _arcane_target: int = 0
var _arcane_streak: int = 0


## 主动技能是否占用 dash 键（闪电：不位移；斩击：位移+伤害）。
func _uses_skill_on_dash() -> bool:
	return character != null and (character.active_skill == "lightning" or character.active_skill == "strike")

func _is_strike_caster() -> bool:
	return character != null and character.active_skill == "strike"

## 斩击 CD 总长（一档 15 / 二档 12.5）。
func strike_cd_total() -> float:
	return STRIKE_CD_T2 if skill_tier_now() >= 2 else STRIKE_CD_BASE

func strike_active() -> bool:
	return dash != null and dash.is_striking()

## 【`D-245`】**奥术发射器·秘术能量**：命中那一刻由 `Bullet.hit_multiplier_fn` 回调。
## 口径（用户 2026-10-23）：同一目标连续两次命中 ⇒ 对它的下一次伤害 ×200%。
## 连击数含本次：1 ⇒ ×1（streak 1）、2 ⇒ ×1（streak 2）、3 ⇒ ×2 并清零。
## 打空没有命中回调 ⇒ 连击保留到下一次命中，不打断。
## 【`D-247`】当前近战伤害增幅（0.0~1.0；大厅/测试读它）。
func melee_amp() -> float:
	return _melee_amp


## 【`D-248`】开火代价结算：够就扣并返回 true；不够就一分不扣并返回 false。
## 没法力系统的角色（游侠/武士）直接放行。
func _spend_attack_mana(cost: int) -> bool:
	if cost <= 0:
		return true
	if character == null or not character.has_mana:
		return true
	if mana < float(cost):
		return false
	mana = maxf(0.0, mana - float(cost))
	mana_regen_left = character.mana_regen_delay
	return true

## 【`D-301`】武器技能：目前只有哥布林系列的「毒刃」。
## 返回是否真的放出去（`false` = 没技能 / 冷却中）—— HUD 与测试都看这个返回值。
func try_use_weapon_skill() -> bool:
	if state == State.DEAD or stun_left > 0.0:
		return false
	var w := current_weapon()
	if w == null or w.skill_id == &"":
		return false
	if skill_cd_left() > 0.0:
		pending_skill_msg = "技能冷却中（%.1fs）" % skill_cd_left()
		return false
	# 【`D-316`】技能法力（与左键的 `mana_cost` 是两笔账）：不够就不放、不扣冷却
	if w.skill_mana_cost > 0:
		if mana < float(w.skill_mana_cost):
			pending_skill_msg = "法力不足（需要 %d）" % w.skill_mana_cost
			return false
		mana = maxf(0.0, mana - float(w.skill_mana_cost))
		mana_regen_left = character.mana_regen_delay if character != null else 0.8
	if w.skill_id == &"poison_edge":
		_poison_charges = POISON_CHARGES
		_arm_skill_cd(maxf(0.4, w.skill_cooldown))
		return true
	# 【`D-302`】奥术发射器 / 奥术手套：后 3 枪变三连发（每枪仍只扣 1 发）
	if w.skill_id == &"burst3":
		weapons.burst_shots = 3
		_burst_left = 3
		_arm_skill_cd(maxf(0.4, w.skill_cooldown))
		return true
	# 【`D-302`】训练木剑：蓄满朝鼠标冲刺，沿途 +25% 伤害
	if w.skill_id == &"charge_dash":
		_stab_left = maxf(0.2, w.charge_time)
		_arm_skill_cd(maxf(0.4, w.skill_cooldown))
		return true
	# 【`D-302`】木制法杖 / 宝石法杖：法球环绕
	if w.skill_id == &"orb_ring":
		weapons.fire_orb_ring(global_position, w.skill_orb_count, w.skill_homing_mult)
		_arm_skill_cd(maxf(0.4, w.skill_cooldown))
		return true
	# 【`D-316`】木乃伊法杖：把带绷带标记的敌人禁锢 1s，并按已损失生命的 33.3% 结算伤害
	if w.skill_id == &"bandage_bind":
		_bandage_bind_last = _cast_bandage_bind()
		# 【`D-325`】用户 2026-10-25：「技能索敌失败时不进入cd」
		# 索敌失败 ⇒ 不进冷却、并把技能法力退回去（空放不该既扣蓝又占冷却）
		if _bandage_bind_last <= 0:
			pending_skill_msg = "附近没有挂着绷带的敌人（不进冷却）"
			if w.skill_mana_cost > 0:
				mana = minf(max_mana_for_level(), mana + float(w.skill_mana_cost))
			return false
		_arm_skill_cd(maxf(0.4, w.skill_cooldown))
		return true
	# 【`D-317`】木乃伊断肢：右键「生命汲取」——开 5s 窗口，期间造成伤害的 30% 回血（CD 15s）
	# 【`D-321`】内脏发射器：右键倾泻整个弹匣（射程 ×2、把自己往后推），CD 6s
	if w.skill_id == &"mag_dump":
		var dumped: int = weapons.dump_magazine(global_position, aim_direction)
		if dumped <= 0:
			pending_skill_msg = "弹匣是空的"
			return false
		_recoil_vel = -aim_direction.normalized() * DUMP_RECOIL_SPEED
		_arm_skill_cd(maxf(0.4, w.skill_cooldown))
		return true

	if w.skill_id == &"blood_drain":
		_lifesteal_ratio = w.lifesteal_percent if w.lifesteal_percent > 0.0 else 0.30
		_lifesteal_left = LIFESTEAL_SKILL_TIME
		_arm_skill_cd(maxf(0.4, w.skill_cooldown))
		return true

	# 【`D-305`】祭祀法杖：在脚下开回血法阵（自身 3s、每秒 3 点、CD 20s）
	if w.skill_id == &"heal_circle":
		_cast_heal_circle()
		_arm_skill_cd(maxf(0.4, w.skill_cooldown))
		return true
	return false

## 【`D-317`】吸血结算：只在窗口内、只对敌人、只按实扣血量回血。
## ⛔ 不要在这里再调 `apply_damage()`（会递归）；`Health.heal()` 是唯一回血入口。
func _on_damage_dealt(hb: Hurtbox, dealt: int, _kind: int) -> void:
	if _lifesteal_left <= 0.0 or dealt <= 0 or health == null or hb == null:
		return
	var owner_node := hb.get_parent()
	if owner_node is not EnemyBase:
		return
	health.heal(float(dealt) * _lifesteal_ratio)

## 【`D-317`】吸血窗口剩余（测试/UI 用）
func lifesteal_left() -> float:
	return _lifesteal_left

## 【`D-316`】绷带禁锢：只作用于"当前身上有绷带标记"的敌人；返回被禁锢数量（测试用）。
func _cast_bandage_bind() -> int:
	var parent := get_parent()
	if parent == null:
		return 0
	var now := Time.get_ticks_msec()
	var n := 0
	for c in parent.get_children():
		var e := c as EnemyBase
		if e == null or not is_instance_valid(e):
			continue
		if not e.is_targetable():
			continue
		var until := int(e.get_meta(&"bandage_until", 0))
		if until <= 0 or until < now:
			continue
		e.apply_root(BANDAGE_ROOT_TIME)
		e.remove_meta(&"bandage_until")
		var hb: Hurtbox = e.hurtbox
		if hb != null and e.health != null:
			var missing := maxf(0.0, float(e.health.max_health) - float(e.health.current_health))
			var dmg := int(round(missing * BANDAGE_MISSING_RATIO))
			if dmg > 0:
				hb.apply_damage(dmg, global_position, false, 0.0, DamageKind.Kind.EXPLOSION)
		n += 1
	return n

## 上一次绷带禁锢命中的敌人数（测试用；⛔ 不要拿它当状态机）。
func bandage_bind_last() -> int:
	return _bandage_bind_last

## 【`D-305`】回血法阵：挂在房间 `entities` 下（换房自动清），自己不掉血
func _cast_heal_circle() -> void:
	var host := get_parent()
	if host == null:
		return
	var c := HealCircle.new()
	c.global_position = global_position
	host.add_child(c)

## 剩余"附带毒"的命中次数（HUD / 测试用）。
func poison_charges() -> int:
	return _poison_charges

## 【`D-324`】当前武器槽的技能剩余冷却（秒）。两把武器**各算各的**（用户 2026-10-25）。
func skill_cd_left() -> float:
	if weapons == null:
		return 0.0
	return skill_cd_left_at(weapons.current_slot)

## 指定武器槽的技能剩余冷却（越界当 0）。
func skill_cd_left_at(slot: int) -> float:
	if slot < 0 or slot >= _skill_cd.size():
		return 0.0
	return _skill_cd[slot]

## 只给**当前槽**上冷却（⛔ 不要写成全局计时，否则另一把武器陪跑）。
func _arm_skill_cd(seconds: float) -> void:
	if weapons == null:
		return
	var slot: int = weapons.current_slot
	if slot < 0 or slot >= _skill_cd.size():
		return
	_skill_cd[slot] = maxf(0.0, seconds)

## 测试/调试用：直接设当前槽的剩余冷却。
func debug_set_skill_cd(seconds: float) -> void:
	_arm_skill_cd(seconds)

## 【`D-304`】当前武器的技能总冷却（秒）。没有技能 ⇒ 0（HUD 据此决定画不画弧）。
## ⚠ 只读；换枪后自动跟着变，不要缓存。
func weapon_skill_cd_total() -> float:
	var w := current_weapon() if weapons != null else null
	if w == null or w.skill_id == &"":
		return 0.0
	return maxf(0.2, w.skill_cooldown)

## 【`D-301`】命中钩子：由 `WeaponHolder.damage_multiplier_for()` 每次命中回调一次。
## ⚠ 近战与远程都走这里（近战也在 `_melee_multiplier_for()` 里调 `weapons.damage_multiplier_for()`）。
func _on_weapon_hit(area: Area2D) -> void:
	if area == null or area is not Hurtbox:
		return
	var victim := area.get_parent()
	if victim == null or not is_instance_valid(victim):
		return
	# 【`D-305`】毒雾：每 0.5s 最多叠一层（靠错开 source_key 让 DotSource 并存）
	var w := current_weapon()
	if w != null and (w.poison_dps > 0 or w.poison_frac > 0.0) and w.poison_ticks > 0:
		var now := Time.get_ticks_msec()
		var last := int(victim.get_meta("poison_last_ms", 0))
		if now - last >= POISON_STACK_GAP_MS:
			victim.set_meta("poison_last_ms", now)
			var key := StringName("poison_stack_%d" % _poison_slot)
			_poison_slot = (_poison_slot + 1) % POISON_STACK_SLOTS
			DotSource.apply_to(victim, area as Hurtbox, w.poison_dps, w.poison_ticks,
				1.0, key, global_position, 0.0, w.poison_frac)
	# 【`D-316`/`D-317`】命中减速：**数据驱动、且在毒素分支之外**。
	# 原来写在毒雾分支里 ⇒ 不带毒的武器永远减速不到（木乃伊法杖的 30%/5s 就是这么丢的）
	if w != null and w.slow_on_hit > 0.0 and victim.has_method("apply_slow"):
		victim.apply_slow(w.slow_on_hit, maxf(0.1, w.slow_on_hit_time))
	# 【`D-316`】命中标记（木乃伊法杖的绷带；其它武器 `mark_id` 为空 ⇒ 不写任何 meta）
	if w != null and w.mark_id != &"":
		victim.set_meta(w.mark_id, Time.get_ticks_msec() + int(maxf(0.1, w.mark_time) * 1000.0))
	# 【`D-317`】命中腐蚀（木乃伊断肢）：削掉目标一部分防御
	if w != null and w.corrode_percent > 0.0 and area is Hurtbox:
		(area as Hurtbox).apply_corrosion(w.corrode_percent, maxf(0.1, w.corrode_time))
	# 【`D-317`】命中即开吸血窗口（右键技能另有一次主动开启）
	if w != null and w.lifesteal_percent > 0.0:
		_lifesteal_ratio = w.lifesteal_percent
		_lifesteal_left = maxf(_lifesteal_left, maxf(0.1, w.lifesteal_time))
	# 【`D-301`】毒刃：接下来 N 次命中附带毒
	if _poison_charges > 0:
		DotSource.apply_to(victim, area as Hurtbox, POISON_DAMAGE, POISON_TICKS,
			POISON_INTERVAL, &"weapon_poison", global_position)
		_poison_charges -= 1

func arcane_hit_multiplier(hb: Hurtbox) -> float:
	if hb == null:
		return 1.0
	var host := hb.get_parent()
	var tid := 0
	if host != null and is_instance_valid(host):
		tid = int(host.get_instance_id())
	if tid == 0:
		return 1.0
	if tid != _arcane_target:
		_arcane_target = tid
		_arcane_streak = 1
		_arcane_show(host, 1)
		return 1.0
	_arcane_streak += 1
	if _arcane_streak >= 3:
		_arcane_target = 0
		_arcane_streak = 0
		_arcane_show(host, 3)
		return 2.0
	_arcane_show(host, 2)
	return 1.0

## 【`D-289`】秘术能量的可见反馈（用户 2026-10-24 要求）：
##   第 1 击 ⇒ 敌人脚底一圈紫环；第 2 击 ⇒ 外面再套一圈更大的；第 3 击 ⇒ 环消失 + 紫色电光。
## ⚠ 纯表现：不改伤害、不进任何判定；连击真值仍在 `_arcane_streak`，这里只负责画。
## ⚠ 环挂在敌人身上（第 0 个子节点 ⇒ 先画、压在自己身下），敌人被打死时一起消失。
func _arcane_show(host: Node2D, step: int) -> void:
	if host == null or not is_instance_valid(host):
		return
	var ring := host.get_node_or_null("ArcaneRing") as ArcaneRing
	# 【`D-302`】奥术手套 ⇒ 金色三环
	var gold := false
	if weapons != null:
		var gw := weapons.current_weapon()
		# 【`D-327`】金色三环同样按字段判（`vfx_gold` 只有手套为 true），⛔ 不再写 id 字面量
		gold = gw != null and gw.vfx_gold
	if step == 1:
		if ring == null:
			ring = ArcaneRing.new()
			host.add_child(ring)
			host.move_child(ring, 0)   # ⛔ 不要用 z_index=-1（会沉到地板下面看不见，D-204 踩过）
		ring.use_gold = gold
		ring.set_rings(1)
	elif step == 2:
		if ring == null:
			ring = ArcaneRing.new()
			host.add_child(ring)
			host.move_child(ring, 0)
		ring.use_gold = gold
		ring.set_rings(2)
	else:
		if ring != null:
			ring.queue_free()
		# 【`D-302`】奥术手套：三环触发 ⇒ 攻速/移速 +25% 5 秒（可刷新，不叠层）
		if weapons != null:
			var cw := weapons.current_weapon()
			if cw != null and cw.vfx_gold:
				_gauntlet_left = 5.0
		var spark := ArcaneSpark.new()
		spark.position = ArcaneRing.FEET_OFFSET
		host.add_child(spark)

func strike_cd_left() -> float:
	return 0.0 if dash == null else dash.strike_cooldown_left()

## 斩击进行中：每帧扫一次近身敌人（同一次冲刺里同一个敌人只吃一次）。
func _strike_hit_scan() -> void:
	if not strike_active() or state == State.DEAD:
		return
	var w := current_weapon()
	var base := melee_damage_of(w)
	var tier2 := skill_tier_now() >= 2
	for node in get_parent().get_children():
		var enemy := node as EnemyBase
		if (enemy == null or not is_instance_valid(enemy) or enemy.health == null
			or enemy.health.current_health <= 0.0 or not enemy.is_targetable()):
			continue
		if _strike_hit.has(enemy):
			continue
		if enemy.global_position.distance_to(global_position) > STRIKE_HIT_RADIUS + enemy.separation_radius * 0.5:
			continue
		var mult := STRIKE_REST_MULT_T2 if tier2 else STRIKE_REST_MULT_T1
		if not _strike_first_used:
			mult = STRIKE_FIRST_MULT_T2 if tier2 else STRIKE_FIRST_MULT_T1
			_strike_first_used = true
		var amount := int(round(float(base) * mult * weapons.damage_multiplier_for(null)))
		var hb: Hurtbox = enemy.hurtbox
		if hb == null:
			continue
		hb.apply_damage(maxi(1, amount), global_position, false, 0.8, DamageKind.Kind.MELEE, &"")
		_strike_hit.append(enemy)
		if tier2 and enemy.health != null and enemy.health.current_health <= 0.0 and dash != null:
			# 击杀 ⇒ 返**剩余** CD 的 25%
			dash.refund_strike_cooldown(dash.strike_cooldown_left() * STRIKE_KILL_REFUND)

## 受伤后增伤计时（武士二档：3s 内造成伤害 +75%）。
func _tick_rage(delta: float) -> void:
	if _rage_left > 0.0:
		_rage_left = maxf(0.0, _rage_left - delta)

func rage_left() -> float:
	return _rage_left

## 放会心一击：方向朝鼠标，距离由 `dash_distance` 决定（⛔ 不是固定 180）。
func _use_strike() -> bool:
	if dash == null or character == null:
		return false
	if dash.is_dashing():
		return false
	var tier2 := skill_tier_now() >= 2
	_strike_first_used = false
	_strike_hit.clear()
	var ok := dash.try_strike(aim_direction, strike_cd_total(), tier2, 0.2)
	if ok:
		_interrupt_melee()
		Sfx.play(&"dash")
	return ok

## 放主动技能。按 `CharacterData.active_skill` 分派（一个角色只有一个主动技位，Record 02-017）。
func use_active_skill() -> bool:
	# 【`D-240`】眩晕期不接受技能输入（与移动 / 副武器同一口径；g13 钉着这条）
	if is_stunned() or state == State.DEAD:
		return false
	if character != null and character.active_skill == "focus":
		return _use_focus()
	if _is_strike_caster():
		return _use_strike()
	if not _is_lightning_caster():
		return false
	if _lightning_cd > 0.0:
		pending_skill_msg = "闪电冷却中（%.1fs）" % _lightning_cd
		return false
	if mana < LIGHTNING_MANA_COST:
		pending_skill_msg = "法力不足（需要 %d）" % int(LIGHTNING_MANA_COST)
		# 【`D-238`】法力不足 ⇒ 不施放、不扣冷却（与"没目标"同口径）
		return false
	if _lightning == null or not _lightning.has_method("cast_at_nearest"):
		return false
	if not bool(_lightning.cast_at_nearest()):
		# 没目标 ⇒ 不施放、不扣冷却（⛔ 别把"空放"当成功）
		pending_skill_msg = "附近没有目标（射程 %d）" % int(round(LightningSkill.RANGE))
		return false
	var killed_any: bool = bool(_lightning.get("last_killed"))
	mana = maxf(0.0, mana - LIGHTNING_MANA_COST)  # 【`D-238`】25 点施法成本
	mana_regen_left = character.mana_regen_delay if character != null else 0.8
	_lightning_cd = lightning_cd_total()
	if killed_any and mana_passive_tier_now() >= 2:
		# 升级后：击杀额外返还主动技能 CD（用户口径）
		_lightning_cd = 0.0
	Sfx.play(&"laser")
	return true

## 击杀回蓝（用户口径：闪电造成击杀 ⇒ 回 50% 法力上限）。由 `lightning_skill.gd` 回调。
func restore_mana_fraction(frac: float) -> void:
	if character == null or not character.has_mana:
		return
	mana = minf(max_mana_for_level(), mana + max_mana_for_level() * clampf(frac, 0.0, 1.0))

# ============================================================ 【`D-236`】游侠「聚精会神」
## 口径（用户 2026-10-23）：持续 15s；远程档与近战档二选一，按**施放时手里那把武器**决定；
## 远程档受击 −3s、CD 从**结束**才开始算；近战档没有这两条。
func focus_cd_total() -> float:
	return FOCUS_CD_UPGRADED if skill_tier_now() >= 2 else FOCUS_CD_BASE

func focus_active() -> bool:
	return _focus_left > 0.0

func focus_left() -> float:
	return _focus_left

func focus_cd_left() -> float:
	return _focus_cd

func focus_ranged_mode() -> bool:
	return _focus_ranged

## 每帧写成武器乘数；技能结束后下一帧自然写回 1.0（⛔ 不要在别处改这些字段）。
func _sync_focus_to_weapons() -> void:
	if weapons == null:
		return
	var v := focus_values() if _focus_left > 0.0 else {}
	weapons.focus_fire_mult = float(v.get("fire", 1.0)) if _focus_ranged and not v.is_empty() else 1.0
	weapons.focus_reload_mult = float(v.get("reload", 1.0)) if _focus_ranged and not v.is_empty() else 1.0
	weapons.focus_melee_rate_mult = float(v.get("melee_rate", 1.0)) if (not _focus_ranged) and not v.is_empty() else 1.0

## 聚精会神移速倍率（远程 −5% / 近战 +5%）。
func focus_move_mult() -> float:
	if _focus_left <= 0.0:
		return 1.0
	return float(focus_values().get("move", 1.0))

## 档位数值。⛔ 数值只在这里出一份，UI/测试都读它。
func focus_values() -> Dictionary:
	return focus_values_for(_focus_ranged, skill_tier_now() >= 2)

## 同上，但**不依赖实例**（大厅面板要在没有玩家节点时也读得到数字）。
static func focus_values_for(ranged: bool, tier2: bool) -> Dictionary:
	var t2 := tier2
	if ranged:
		# 【`D-238`】二档取消远程移速惩罚（用户 2026-10-23 口径：升级后不带 −5% 移速）
		return {"accuracy": 0.20, "move": 1.0 if tier2 else 0.95, "fire": 1.10, "reload": 1.10}
	return {
		"crit": 0.30 if t2 else 0.25,
		"move": 1.05,
		"melee_rate": 1.0 if t2 else 1.05,
		"melee_dmg": 1.15 if t2 else 1.10,
	}

func _use_focus() -> bool:
	if _focus_left > 0.0 or _focus_cd > 0.0:
		return false
	var w := current_weapon()
	# 远/近战档的判据：施放瞬间手里武器是不是近战（空手按近战算）
	_focus_ranged = not (w == null or w.type_tag == "melee")
	_focus_left = FOCUS_DURATION
	# 远程档「精准 +20%」：本工程没有散布系统（`Q35`）⇒ 落到自动瞄准强度上
	if _focus_ranged and auto_aim != null:
		auto_aim.strength = clampf(auto_aim.strength + 0.20, 0.0, 1.0)
		_focus_aim_strength_backup = auto_aim.strength - 0.20
	_sync_focus_to_weapons()
	Sfx.play(&"ui_click")
	return true

var _focus_aim_strength_backup: float = -1.0

func _end_focus() -> void:
	_focus_left = 0.0
	_focus_ranged = false
	# 远程档技能结束 ⇒ 现在才开始转 CD
	_focus_cd = focus_cd_total()
	if _focus_aim_strength_backup >= 0.0 and auto_aim != null:
		auto_aim.strength = _focus_aim_strength_backup
	_focus_aim_strength_backup = -1.0
	_sync_focus_to_weapons()

func _tick_focus(delta: float) -> void:
	if _crit_speed_left > 0.0:
		_crit_speed_left = maxf(0.0, _crit_speed_left - delta)
	if _focus_left > 0.0:
		_focus_left = maxf(0.0, _focus_left - delta)
		if _focus_left <= 0.0:
			_end_focus()
	elif _focus_cd > 0.0:
		_focus_cd = maxf(0.0, _focus_cd - delta)

## 【`D-236`】游侠被动「经验老道」：局内经验获取倍率。
func exp_bonus_mult() -> float:
	return 1.0 + (character.exp_bonus if character != null else 0.0)

## 【`D-236`】被动升级后：暴击后移速 +5%（3 秒，可刷新）。
## 由 `Hitbox` / `Bullet` 的 `crit_notify` 回调进来（见 `weapons.crit_notify`）。
func on_crit_landed() -> void:
	if character == null or character.exp_bonus <= 0.0 or skill_tier_now() < 2:
		return
	_crit_speed_left = CRIT_SPEED_TIME
