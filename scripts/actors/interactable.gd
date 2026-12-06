class_name Interactable
extends Area2D

## ============================================================================
## 交互物（`Design/27-休息层与锻造房规格.md` §5；`task-78`）
## ============================================================================
##
## 【它是什么】休息层房内三个**固定位**上的静态物件：商人 / 铁匠 / 奖励箱。
## **一个场景三种用途**（`scenes/interactable.tscn` + 每个实例自带 `kind` 与自己的贴图）
## —— ⛔ 规格明令不建三个近乎重复的场景。
##
## 【怎么被"用"】`game.gd::try_pickup()` 把它当成**第三族**候选（与 `WeaponPickup` / `ItemPickup`
## 同款口径）：按**各自**的 `pickup_radius` 过筛、取最近，命中后按 `kind` 分派
## `open_shop()` / `open_forge()` / `open_chest()`。
## ⇒ **F 键仍是唯一消费点**（`interact`），⛔ 不新增输入动作（`InputMap` 仍 12 个）。
##
## ⚠ 【它不是敌人】不进 `enemies_alive`、不接 `_on_enemy_died()`、不参与任何"清房"判据
##（休息层的门**进房即开**，与它无关 —— 见 `Design/27 §0.5`）。
##
## 【本轮不做】头顶提示泡 / 高亮描边 / 八方向：商人 / 铁匠有 **2 帧待机**（`D-201`，用户要求），
## 其余仍是纯静态单帧贴图（§5 / §7）。

const GROUP: StringName = &"interactable"

enum Kind {
	MERCHANT,     ## 商人：既有 `open_shop()` ⇒ `ShopScreen`（3 格货架）
	BLACKSMITH,   ## 铁匠：新增 `open_forge()` ⇒ `ForgeScreen`（13 部位 + 两个页签）
	CHEST,        ## 奖励箱：新增 `open_chest()` ⇒ `RewardScreen`（1 武器二选一 + 2 装备）
	SLOT_MACHINE, ## 【`D-197`】老虎机：`play_slot_machine()`（`Design/03` E62）
	ALTAR,        ## 【`D-197`】恶魔祭坛：`open_altar()`（献祭生命上限换一次三选一）
	PORTAL,       ## 【`D-250`】Boss 房传送门：按 F 进下一大关 / 结算（战利品没捡完就自动转场会丢奖励）
}

## 用途。⚠ 值写进 `.tscn`/测试后**不要重排顺序**（枚举值会被断言比对）
@export var kind: Kind = Kind.MERCHANT

## 交互半径。与 `WeaponPickup` / `ItemPickup` **同口径**（判定与"玩家是否够得着"是同一个数）
## ⇒ `game.gd::try_pickup()` 直接读它，不另立一套半径。
@export var pickup_radius: float = 28.0

## 本体贴图（三个实例各传一张：`spr_merchant` / `spr_blacksmith` / `spr_reward_chest`）。
## ⛔ 不给默认值 —— 漏传时**看得见地空着**（而不是静默画成某个默认素材）。
@export var display_texture: Texture2D = null

## 【`D-201` 用户要求】商人 / 铁匠的**待机动画帧**（≥2 张时按 `idle_fps` 循环贴到 `Body`）。
## 空 ⇒ 静态（`display_texture`）；奖励箱 / 老虎机 / 祭坛仍是静态单帧。
@export var idle_frames: Array[Texture2D] = []
## 待机帧播放速度（帧/秒）。2 帧呼吸循环用 2.5 足够慢、不抢眼。
@export var idle_fps: float = 2.5

## 当前待机帧序号（断言用）
var _idle_index: int = 0
var _idle_t: float = 0.0

@onready var body: Sprite2D = get_node_or_null("Body") as Sprite2D

func _ready() -> void:
	add_to_group(GROUP)
	# 【为什么在 _ready 里贴图】实例是运行时 `add_child()` 进来的（`_build_rest_room()`），
	# 贴图只能在 `_ready()` 之后才拿得到 ⇒ 在这里落到 Sprite2D 上。
	if body != null:
		if not idle_frames.is_empty():
			body.texture = idle_frames[0]
		elif display_texture != null:
			body.texture = display_texture
	set_process(idle_frames.size() > 1)

func _process(delta: float) -> void:
	if idle_frames.size() < 2 or body == null:
		return
	_idle_t += delta * maxf(idle_fps, 0.1)
	while _idle_t >= 1.0:
		_idle_t -= 1.0
		_idle_index = (_idle_index + 1) % idle_frames.size()
		body.texture = idle_frames[_idle_index]

## 断言用：待机帧数量 / 当前帧
func idle_frame_count() -> int:
	return idle_frames.size()

func idle_index() -> int:
	return _idle_index

## 中文用途名（HUD 提示 / 断言失败信息用）
static func name_of(kind_value: int) -> String:
	match kind_value:
		Kind.MERCHANT:
			return "商人"
		Kind.BLACKSMITH:
			return "铁匠"
		Kind.CHEST:
			return "奖励箱"
		Kind.SLOT_MACHINE:
			return "老虎机"
		Kind.ALTAR:
			return "恶魔祭坛"
		Kind.PORTAL:
			return "传送门"
		_:
			return "未知交互物"

func kind_name() -> String:
	return name_of(kind)

## 玩家是否在交互半径内。⚠ **与 `try_pickup()` 的判据同源**（`distance ≤ pickup_radius`），
## 这样"看得见的范围"与"按得下去的范围"永远是同一个数。
func in_range_of(p: Node2D) -> bool:
	if p == null or not is_instance_valid(p):
		return false
	return global_position.distance_to(p.global_position) <= pickup_radius
