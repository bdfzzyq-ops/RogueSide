class_name ItemPickup
extends Node2D

## ============================================================================
## 地面**装备 / 手持物**（C27 / task-13 · `Design/02-019 §④ + §⑩ H`）
## ============================================================================
##
## 【为什么和 `WeaponPickup` 分成两个类】
## 三条专线是**三种不同的实体 + 三种不同的去向**（`Design/02-019 §⑩ H`）：
##   武器（`WeaponPickup`）→ 按 `interact` 直装 `WeaponHolder`，**永远不进背包**；
##   手持物（本类，`HELD`）→ **靠近自动**拾取进 `Loadout.held_items`（容量 3，满则地面保留）；
##   装备（本类，`ARMOR`）→ 按 `interact` 进 `Inventory`（只收 ARMOR；满则地面保留）。
## 分成两个类而不是"一个类加个 bool"，是因为**武器那一条已经定稿并有多条断言钉住**
## （图标 / 高亮两态 / 脉冲 / 落点掉回地面，见 `weapon_pickup.gd`），重写它 = 拿既有绿测试冒险。
##
## 【判定与视觉同源】拾取半径 = 画在地上的那个圈 = `pickup_radius`（继承 `INTERFACE.md §1` 的
## "判定与视觉同源"）。手持物**没有**按键：它靠 `game.gd::_process` 里的距离轮询自动收
##（`02-003 P4`：消耗品同金币，靠近自动拾取）。
##
## 【两态高亮】与武器一致：圈内 = 底色 `PLAYER_MID` + 外环亮框；圈外 = 现状。
## ⚠ **刻意不脉冲**：《美术规范》§7.9 的 1.5Hz 脉冲是**武器拾取物**的规范项，
## 装备/手持物没有被要求闪烁 —— 同屏多一个闪的东西只会更乱（"同屏不闪两处"：`§7.9.2` 的意图）。

## 分组名。`game.gd` 靠它找地面装备/手持物，测试也读它。
const GROUP := "item_pickups"

## 装备 / 手持物的拾取半径。`Design/02-019 §④.1` 对装备的建议值是 **40px**
##（比武器的 26 更宽松：装备是"走过去顺手捡"，武器是"瞄准了再捡"）。
## `game.gd` 生成时显式传它（`ItemPickup.DEFAULT_RADIUS`），**不另设第二套常量**。
const DEFAULT_RADIUS: float = 40.0

## 底座 / 外环尺寸与文字基线：与 `WeaponPickup` 的同名字段**逐值一致**（同一套视觉语言）。
const BASE_HALF := 9.0
const RING_HALF := 10.0
const TEXT_HINT_Y := -16.0
const TEXT_NAME_Y := 24.0

const IDLE_BASE := Palette.TERRAIN_MID        # #2A3145
const IDLE_BORDER := Palette.OUTLINE          # #0B0E17
const ACTIVE_BASE := Palette.PLAYER_MID       # #59B8FF
const ACTIVE_BORDER := Palette.TERRAIN_LIGHT  # #4A5474
const ACTIVE_RING := Palette.PLAYER_HILIGHT   # #EAF6FF
const IDLE_RANGE_ALPHA := 0.22
const ACTIVE_RANGE_ALPHA := 0.45

## 地面上的那件东西（`ARMOR` 或 `HELD`；`WEAPON` 走 `WeaponPickup`）。
## ⚠ `loot_kind = GOLD/MATERIAL` 时本字段**为 null**（金币/材料不是 `EquipmentData`）——
## 所有读它的地方都要先判 `loot_kind`，别直接 `item.xxx`。
@export var item: EquipmentData = null
## 离玩家多近才能捡（**画出来的圈就是这个值**，判定与视觉同源）。
@export var pickup_radius: float = DEFAULT_RADIUS

## 【J1 / task-24 第二片】地面物的**三类**：
##   `ITEM`（装备 / 手持物，用 `item`）/ `GOLD` / `MATERIAL`。
## 金币与材料在 `Design/05-001` 总览表第 12 行里是"**靠近自动拾取**"，
## 而装备是"按键拾取"、手持物已是自动 ⇒ 这里只多两种"自动"的类型，
## **不改**武器/装备/手持物三条既有专线的语义（它们有多条断言钉住）。
enum LootKind { ITEM, GOLD, MATERIAL }

var loot_kind: int = LootKind.ITEM
## 金币 / 材料的数量（`loot_kind == ITEM` 时无意义）
var amount: int = 0
## 【`D-311`】掉落时所在大关（决定材料图标/名字）；默认 1 = 第 1 关的废弃物资
var loot_stage: int = 1

## 玩家是否在 `pickup_radius` 内（只有两态，这个变量**就是**那个状态）
var active: bool = false

func _ready() -> void:
	add_to_group(GROUP)
	active = _player_in_range()
	set_process(true)
	queue_redraw()

func setup(p_item: EquipmentData, radius: float = DEFAULT_RADIUS) -> void:
	item = p_item
	loot_kind = LootKind.ITEM
	amount = 0
	pickup_radius = radius
	queue_redraw()

## 造一个"金币"或"材料"地面物（`J1`）。`kind` 只接受 `LootKind.GOLD/MATERIAL`。
func setup_loot(kind: int, count: int, radius: float = DEFAULT_RADIUS) -> void:
	loot_kind = kind
	amount = maxi(1, count)
	item = null
	pickup_radius = radius
	queue_redraw()

# ---------------------------------------------------------------- task-35：上抛表现（抛物线）
## 【用户 2026-10-09】「丢弃时，物品不应该突然出现在地上，而是以抛物线向上丢出再落地」。
##
## 【做法与理由】**复用 `visual_height.gd`（玩家被击退用的同一套上抛器）**：
## 挂一个 `VisualHeight` 子节点 → `launch(v0)` → `_draw()` 里用 `draw_set_transform` 整体上移 `-z_visual`。
## ⚠ **绝不能挪节点自己的 `position`**：地面坐标在飞行期间必须一动不动
##（拾取判定按地面坐标走；`D-21`/`D-22`：视觉扩展只影响渲染）。
## ⚠ **本件"未实现"的机制**：抛物线**只有垂直分量**（位置与物品种类的差异只体现在顶点高度）；
## 落地反馈见 `_on_toss_landed()`。
const TOSS_V0: float = 260.0
const LAND_FX_TIME: float = 0.16

var _height: VisualHeight = null
var _land_fx: float = 0.0

## 把这一件抛出去（纯表现）。掉落物/材料/金币都用同一个入口。
func toss(v0: float = TOSS_V0) -> void:
	if _height == null:
		_height = VisualHeight.new()
		_height.name = "TossHeight"
		add_child(_height)
		_height.landed.connect(_on_toss_landed)
	_height.launch(v0)
	set_process(true)
	queue_redraw()

## 落地那一帧：底座短促提亮（不引入新素材/新音效）
func _on_toss_landed(_h: float) -> void:
	_land_fx = LAND_FX_TIME
	queue_redraw()

## 绘制用 y 偏移（负值 = 离地向上）
func draw_lift() -> float:
	return -(_height.z_visual if _height != null else 0.0)

func display_name() -> String:
	match loot_kind:
		LootKind.GOLD:
			return "金币 ×%d" % amount
		LootKind.MATERIAL:
			# 【`D-311`】材料名按大关走（第 1 关 = 废弃物资）
			return "%s ×%d" % [LootIcons.material_name(loot_stage), amount]
		_:
			return item.display_name if item != null else "?"

## 类别（`EquipmentData.Category`）；**金币/材料返回 -1**（它们不是 `EquipmentData`）
func category() -> int:
	return item.category if item != null else -1

## 这条专线要不要"按 interact"：
##   `ARMOR` = **要**（`Design/05-001` 总览表第 12 行：武器/装备按键拾取）；
##   `HELD`（血药等消耗品）/ `GOLD` / `MATERIAL` = **不要**（靠近自动拾取）。
func needs_interact() -> bool:
	if loot_kind == LootKind.GOLD or loot_kind == LootKind.MATERIAL:
		return false
	return item != null and item.is_armor()

# ---------------------------------------------------------------- 两态判定
## 与 `game.gd` 的判定**同一个数、同一个比较符**（`≤`，不是 `<`）：
## 否则会出现"圈亮着却捡不到"（与 `weapon_pickup.gd` 同一条纪律）。
func _player_in_range() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return false
	return global_position.distance_to(p.global_position) <= pickup_radius

func _process(delta: float) -> void:
	var now := _player_in_range()
	if now != active:
		active = now
		queue_redraw()
	# 【task-35】抛物线在飞 / 落地反馈未结束 ⇒ 必须继续重绘
	if _height != null and (_height.z_visual > 0.0 or _land_fx > 0.0):
		queue_redraw()
	if _land_fx > 0.0:
		_land_fx = maxf(0.0, _land_fx - delta)

# ---------------------------------------------------------------- 绘制
func _draw() -> void:
	# 【task-35】抛物线：**整体上移**（只影响绘制，不动节点坐标）
	draw_set_transform(Vector2(0.0, draw_lift()), 0.0, Vector2.ONE)
	# ① 【`D-323`】范围圈**不再画**（用户 2026-10-25：取消拾取范围的提示圈）。
	# `pickup_radius` 仍是判定半径（游戏内部用它），只是不再用一圈虚线提示玩家。

	# ② 外环：**只在 active 态画**（静态亮框，不脉冲 —— 理由见文件头）
	if active:
		draw_rect(Rect2(Vector2(-RING_HALF, -RING_HALF), Vector2(RING_HALF * 2.0, RING_HALF * 2.0)),
			ACTIVE_RING, false, 1.0)

	# ③ 底座 + 内描边
	var base := Rect2(Vector2(-BASE_HALF, -BASE_HALF), Vector2(BASE_HALF * 2.0, BASE_HALF * 2.0))
	var base_col := ACTIVE_BASE if active else IDLE_BASE
	if _land_fx > 0.0:
		base_col = Palette.PLAYER_HILIGHT          # 落地提亮一档（短促）
	draw_rect(base, base_col)
	draw_rect(base, ACTIVE_BORDER if active else IDLE_BORDER, false, 1.0)

	# ④ 物品标记：**有示意图就直接画 20×20 的图**（用户 2026-10-18「为每个装备生成示意图」）；
	#    金币 / 材料走 `LootIcons` 的专属图（`D-311`）；没有图的仍用「色块 + 首字」老口径。
	var loot_tex: Texture2D = null
	if loot_kind == LootKind.GOLD:
		loot_tex = LootIcons.gold()
	elif loot_kind == LootKind.MATERIAL:
		loot_tex = LootIcons.material(loot_stage)
	if loot_tex != null:
		draw_texture_rect(loot_tex, Rect2(Vector2(-10.0, -10.0), Vector2(20.0, 20.0)), false)
	elif item != null and item.icon != null:
		draw_texture_rect(item.icon, Rect2(Vector2(-10.0, -10.0), Vector2(20.0, 20.0)), false)
	else:
		var chip_color := Palette.TERRAIN_MID
		var chip_text := "?"
		if loot_kind == LootKind.GOLD:
			chip_color = Palette.HIT_GOLD      # 金色 = 金币（调色板既有语义色，见 `hud.gd` 的警示金）
			chip_text = "金"
		elif loot_kind == LootKind.MATERIAL:
			chip_color = Palette.PORTAL_MID    # 紫色系 = 材料（与传送门同色系，避免和品质色抢）
			chip_text = "材"
		elif item != null:
			chip_color = item.icon_placeholder
			chip_text = item.display_name.substr(0, 1)
		draw_rect(Rect2(Vector2(-6.0, -6.0), Vector2(12.0, 12.0)), chip_color)
		draw_string(UiKit.font(), Vector2(-40.0, -2.0), chip_text,
			HORIZONTAL_ALIGNMENT_CENTER, 80.0, UiKit.SIZE_SMALL, Palette.HIT_WHITE)

	# ⑤ 文字：active 时的提示在上（基线 −16），名字一直在下（基线 +24）⇒ 永不重叠
	if active:
		var hint := "可拾取" if needs_interact() else "自动拾取"
		draw_string(UiKit.font(), Vector2(-40.0, TEXT_HINT_Y), hint,
			HORIZONTAL_ALIGNMENT_CENTER, 80.0, UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	draw_string(UiKit.font(), Vector2(-40.0, TEXT_NAME_Y), display_name(),
		HORIZONTAL_ALIGNMENT_CENTER, 80.0, UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
