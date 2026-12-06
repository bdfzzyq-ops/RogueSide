class_name InventoryScreen
extends MenuScreen

## ============================================================================
## 装备栏 + 背包（`inventory` = B）（`Design/02-角色与成长.md` 02-019 ⑤ + §⑩ E）
## ============================================================================
##
## 【三条硬口径】
##   ① **复用 C25 暂停的同一套冻结通路**（`game.gd` 用 `tree.paused = true` +
##      `process_mode = ALWAYS` 的 `CanvasLayer`），**不要写第二套暂停**；
##   ② **2 个页签**（装备 / 祈愿）—— ⚠ **「背包」页签已按组长 2026-10-09 裁决删除**：
##      装备与背包本来就在同一屏的左右两栏，再给背包一个页签只会重复同一份视图、
##      并诱导玩家"切页"，与用户原话「**背包和装备应该放在一栏方便穿戴**」相反
##      （原 `§⑨F-5` 的"3 页签、不加第 4 个"随之收窄为"2 页签"）；
##   ③ **不做拖放** —— 选中式：方向键/悬停选中，回车确认（§⑤ 操作表）。
##
## 【task-26 / `D-64` + `D-65`：装备页改 5×5 外圈，背包与装备左右并列同屏】
##   左半屏 = **5×5 外圈 16 槽**（上边 5 / 下边 5 / 左右各 3）+ **中心一整片角色预览**；
##   右半屏 = **5×5 = 25 格背包**；**同一屏、不切页**（穿装备不用切页）。
##   ⚠ **中心 3×3 不是 9 个槽位**（用户 2026-10-09 原话：「中间的九格不需要真的变成槽位，
##     而是那个位置用来放角色预览」）⇒ **不画 9 个格子、不生成任何可交互节点、
##     不进 `SlotIds`、不占 `selected`**；只放**一张角色预览**（复用现有
##     `assets/sprites/spr_player.png` 的 `idle` 第 1 帧（48×48）+ 角色名，**不新增美术资产**）。
##   ⚠ **`SlotIds.ALL` 的顺序与 id 一个都没动**（有断言与语义依赖）⇒ 布局另立一张
##     `(slot_id → 列,行)` 的 `const` 映射表 `SLOT_CELL`（`D-64` 的明确要求）。
##
## 【几何（640×360 视口，逐块给数，**没有一块重叠**）】
##   标题 y=8；页签 y=40（高 24 ⇒ 到 64）
##   两片网格**都从 y=70 起**：5 行 × 26 − 2 = 128 高 ⇒ 70..198
##     左：装备格原点 `(20,70)`，5 列 ⇒ x 20..148；**中心预览 `center_rect()` = (46,96,76,76)**
##     右：背包格原点 `(360,70)`，5 列 ⇒ x 360..490；背包标题在 `(360,44)`
##   网格下方：详情面板 `(16,206)` 宽 296、套装面板 `(328,206)` 宽 296，
##     各最多 `PANEL_ROWS` = 5 行 ⇒ 到 206+80 = 286
##   提示行 y=306..322；底部操作提示 y=328（`MenuScreen.bottom_line_y()`）
##   ⇒ **网格底 198 < 面板顶 206 < 提示行 306 < 底提示 328**，逐块可断言。
##
## 【为什么面板从右半边搬到网格下方】`D-64`/`D-65` 的 640 视口预算：
##   左 5×5(5×26=130) + 右 5×5(130) = 260px，横向再塞详情(204)与套装(286) **必然重叠**
##   （旧 4×4 布局里详情在 `x = 126..330`，5 列网格会直接压上去）⇒ 两个面板**整体下移、
##   在网格下方左右并列**。这是"重排/缩面板"里改动最小、且不牺牲格子尺寸的一种。
##
## 【本版裁掉的（"先做可用的"，已在 `roles/code.md` 写清）】
##   「背包 → 装备」的**候选列表弹窗**没有做成弹窗：选中背包件按回车时，
##   优先塞 `slot_span` 里**第一个空槽**，没有空槽就替换 `main_slot()`
##   （被换下的那件回背包）。`slot_span` 通常只有 1 项，弹窗只对 Boss 件有意义 ——
##   钩子留在 `candidate_slots()`，将来直接接弹窗即可，不用改数据结构。

signal close_requested
## 【task-35 / T1】**请求把一件装备丢到地上**（装备片区按 Q / 拖出）。
## ⚠ 为什么不走 `inventory.drop()`：装备片区的 `loadout.unequip()` **只返回、不回背包**
##（`loadout.gd::unequip()`：`slots.erase()` + 返回那件），所以在这里**直接**把本体交给关卡层。
## 背包片区走的是另一条：`inventory.drop()` → `item_dropped` → `game.gd`。
signal ground_drop_requested(item: EquipmentData)

enum Tab { EQUIP, WISH }

## 选中落在**哪一片**：`PANE_EQUIP` 时 `selected` = `SlotIds.ALL` 的下标，
## `PANE_BAG` 时 `selected` = `Inventory` 的格子下标。
## 【为什么必须有它】`D-64` 之后装备与背包**同屏**、两边都能点；只看 `tab` 已经分不清
## `selected` 是哪一种下标 —— 点背包格却按槽位解释，回车就会装错东西。
const PANE_EQUIP: int = 0
const PANE_BAG: int = 1

# ---------------------------------------------------------------- 装备页 5×5 几何
## 格子**左上角**原点与步进（`UiKit.place_rect` 直接用）。行列都是 **1-based**（照 `D-64` 的表）。
const GRID_ORIGIN := Vector2(20.0, 70.0)
const GRID_STEP := 26.0
const GRID_COLS := 5
const GRID_ROWS := 5
const CELL := Vector2(24.0, 24.0)

## `slot_id → Vector2i(列, 行)`，**逐项照 `D-64` 的坐标表抄**（1-based）。
## ⚠ 这是**布局表，不是 id 表**：`SlotIds.ALL` 的顺序与内容**一个字都没改** ——
## 顺序（= 遍历/断言顺序）与屏幕位置**解耦**，正是 `D-64` 要求"另立一张映射表"的意义。
const SLOT_CELL: Dictionary = {
	&"slot_weapon_main": Vector2i(1, 1),
	&"slot_glasses": Vector2i(2, 1),
	&"slot_helmet": Vector2i(3, 1),
	&"slot_mask": Vector2i(4, 1),
	&"slot_weapon_off": Vector2i(5, 1),
	&"slot_left_arm": Vector2i(1, 2),
	&"slot_right_arm": Vector2i(5, 2),
	&"slot_left_hand": Vector2i(1, 3),
	&"slot_right_hand": Vector2i(5, 3),
	&"slot_chest": Vector2i(1, 4),
	&"slot_hips": Vector2i(5, 4),
	&"slot_left_foot": Vector2i(1, 5),
	&"slot_left_leg": Vector2i(2, 5),
	&"slot_held": Vector2i(3, 5),
	&"slot_right_leg": Vector2i(4, 5),
	&"slot_right_foot": Vector2i(5, 5),
}

## 背包区（`D-65`：5×5 = 25 格，与 `Inventory.DEFAULT_CAPACITY` 必须一致）
const BAG_COLS := 5
const BAG_ROWS := 5
const BAG_ORIGIN := Vector2(360.0, 70.0)

## 网格下方两个面板（详情 / 套装）：横向并列、各最多 5 行（超出截断，绝不压到提示行）
const DETAIL_ORIGIN := Vector2(16.0, 206.0)
const DETAIL_WIDTH := 296.0
## 【用户 2026-10-17「获得套装效果时，应该显示在背包下方」】套装面板跟着背包走：
## 背包是 `BAG_ORIGIN=(360,70)` 5×5/步进 26 ⇒ 底边 y=200，所以面板落在 `(360, 206)`。
const SET_ORIGIN := Vector2(360.0, 206.0)
const SET_WIDTH := 264.0
## 【用户 m11009】装备栏右侧「附近掉落」栏：x = 装备格右边缘（148）+ 8，右界卡在背包左（360）之前；
## 行高 26 = 与装备/背包格同一步进 ⇒ 5 行正好和背包 5 行等高、同一水平线。
const NEARBY_ORIGIN := Vector2(172.0, 70.0)
const NEARBY_WIDTH := 176.0
const NEARBY_STEP := 26.0
const NEARBY_ROWS := 5
const PANEL_ROWS := 5

## 拖拽高亮配色（`modulate` 相乘）：**能装入的槽位 = 青绿**、**同名同部位的另一件 = 金**。
## 两者都不是新素材，只是把既有色板乘法提亮 ⇒ 不破坏像素风、也不新增资产。
const HL_OK := Color(0.55, 1.0, 0.70)
const HL_SAME := Color(1.0, 0.90, 0.45)

## 中心预览用的贴图（**复用现有素材**，不新增资产）：`spr_player.png` 的 48×48 第 1 帧
const PREVIEW_SHEET: Texture2D = preload("res://assets/sprites/spr_player.png")

## 【对比提示配色（用户 2026-10-09 裁决）】提升 = `PLAYER_MID`（天蓝）、下降 = `ENEMY_MID`（红）。
## ⚠ **不是** `HIT_GOLD`：`HIT_*` 是**命中特效**系列，不是 UI 语义色；项目的"蓝好红坏"惯例见
## `hud.gd:31`（`HP_FULL := Palette.ENEMY_MID`）与 `hud.gd:34`（`DASH_READY := Palette.PLAYER_MID`）⇒ 零新色。
const COMPARE_UP := Palette.PLAYER_MID     # #59B8FF 属性变好
const COMPARE_DOWN := Palette.ENEMY_MID   # #E6596B 属性变差

## 注入：由 `game.gd` 把玩家的 `Loadout` / `Inventory` 塞进来（界面不自己 new）
var loadout: Loadout = null
var inventory: Inventory = null

var tab: int = Tab.EQUIP
## 当前页签下的选中下标（切页签**不重置**，§⑨F-2）
var selected: int = 0
## `selected` 指的是哪一片（见上面 `PANE_*` 的说明）
var selected_pane: int = PANE_EQUIP
## 祈愿页选中的 4 个部位槽（下标指向 `SlotIds.ARMOR`）
var wish_slots: Array[int] = []
var _message: String = ""
## 底部提示行的 Label（`_build()` 里记下；拖拽期间**不重建界面**也能改字）
var _msg_label: Label = null
## 【`D-270`】右上角两行：金币/材料 与 局内等级经验/局外等级
var _res_label: Label = null
var _lv_label: Label = null
## 【task-35 / T1】拖拽期间的全屏"丢弃接收器"（见 `_make_drop_catcher()`）
var _drop_catcher: Control = null

## 【拖拽装备】`slot_id -> Rect2`（`_build_equip_grid()` 每次重建都重填）
var _equip_rects: Dictionary = {}
## 【拖拽高亮】`slot_id -> 槽位控件` / 背包格控件数组（都在重建时重填；`rebuild()` 会清空子节点）
var _slot_cells: Dictionary = {}
var _bag_cells: Array[Control] = []
## 套装面板的当前文本行（测试探针用；空 = 没画）
var _set_panel_lines: Array[String] = []
## 【用户 m11009】附近掉落栏的两个注入点（`game.gd::open_inventory()` 在 `add_child` 之前注入）：
## `nearby_provider` 返回 `Array[Node]`（装备/消耗品 = `ItemPickup`，武器 = `WeaponPickup`）；
## `nearby_pickup` 收一个 Node、返回 bool（捡起成功与否）。
var nearby_provider: Callable = Callable()
## 【`D-270`】本局资源快照回调（`GameController.run_stats_snapshot()`），每帧问一次。
## ⚠ 背包打开时自动拾取仍在跑 ⇒ ⛔ 不要开界面时取一次就存住（会显示旧数）。
var stats_provider: Callable = Callable()
var nearby_pickup: Callable = Callable()
var _nearby_rows: Array[Control] = []

# ---------------------------------------------------------------- 拖拽装备（`D-174`）
## 【为什么要自己写拖拽状态、不用引擎的 `_get_drag_data`】
## 引擎 DnD 只在"按下后鼠标**移动**"时才启动（`BaseButton` 的拖拽阈值），
## 且必须让拖拽源是个能返回 `Variant` 的虚函数（只能靠运行时注入脚本）——
## 用户实机反馈「长按拿不起来 / 拖拽没生效」正是这条链的两端：长按不动 ⇒ 永远不启动；
## 注入脚本 + 全屏接收器在真实输入下没人验证过（测试是直接调内部函数的）。
## ⇒ 改成**显式状态机**：按下即记、移动或长按即"拿起"、松手按落点结算。可被无头测试逐事件驱动。
const LONG_PRESS_SEC := 0.28 ## 按住多久 = 拿起（长按也能拿，用户口径）
const DRAG_SLOP_PX := 4.0    ## 按下后移动多少像素 = 拿起

var _press_index: int = -1    ## 正被按住的背包格（-1 = 没在按）
var _press_time: float = 0.0
var _press_pos: Vector2 = Vector2.ZERO
var _drag_from: int = -1      ## 正被"拿在手上"的背包格下标（-1 = 空手）
var _drag_item: EquipmentData = null
var _drag_preview: Control = null

## 测试探针（只读）：此刻手上拿着哪一格 / 拿的是什么
func grabbed_index() -> int:
	return _drag_from

func grabbed_item() -> EquipmentData:
	return _drag_item

func is_grabbing() -> bool:
	return _drag_from >= 0

## 【task-35】背包丢弃是否可用：**只有装备页签**才有背包格（祈愿页没有）⇒ 祈愿页按 Q 不做任何事
func _is_bag_locked() -> bool:
	return tab != Tab.EQUIP

# ---------------------------------------------------------------- 几何（测试直接断言这些）

## 某个槽的 `(列, 行)`（1-based）；未知 id 返回 `(0,0)`
static func slot_cell(slot_id: StringName) -> Vector2i:
	return SLOT_CELL.get(slot_id, Vector2i.ZERO)

static func slot_col(slot_id: StringName) -> int:
	return slot_cell(slot_id).x

static func slot_row(slot_id: StringName) -> int:
	return slot_cell(slot_id).y

## 装备页第 `index` 格的矩形（`index` = `SlotIds.ALL` 的下标）。
## **测试直接断言它**：16 格坐标逐格 = `D-64` 表、两两不重叠、不越界。
static func cell_rect(index: int) -> Rect2:
	var i := clampi(index, 0, SlotIds.ALL.size() - 1)
	var rc := slot_cell(SlotIds.ALL[i])
	return Rect2(GRID_ORIGIN + Vector2(float(rc.x - 1), float(rc.y - 1)) * GRID_STEP, CELL)

## **中心 3×3 = 一整片角色预览区**（行 2~4 × 列 2~4 那片"挖空"的区域）。
## 由几何推导（不写死）：起点 = 原点 + 1 个步进；边长 = 3×步进 − 格间缝 2px。
static func center_rect() -> Rect2:
	var gap := GRID_STEP - CELL.x
	return Rect2(GRID_ORIGIN + Vector2(GRID_STEP, GRID_STEP),
		Vector2(3.0 * GRID_STEP - gap, 3.0 * GRID_STEP - gap))

## 背包区左上角（右半屏）
static func bag_origin() -> Vector2:
	return BAG_ORIGIN

static func bag_cell_rect(index: int) -> Rect2:
	var col := index % BAG_COLS
	var row := index / BAG_COLS
	return Rect2(BAG_ORIGIN + Vector2(float(col), float(row)) * GRID_STEP, CELL)

## 当前"选中的是哪一片"：**按点击隐式切换**（点背包格 ⇒ 背包片，点装备槽 ⇒ 装备片）。
## ⚠ 【2026-10-09 组长裁决 / 用户口径「背包和装备应该放在一栏方便穿戴」】**「背包」页签已删除** ——
## 装备与背包本来就在同一屏的左右两栏，再给背包一个"页签"只会重复同一份视图、并诱导玩家去"切页"，
## 与用户的诉求相反。所以这里不再有"页签 = 片"的映射，只认 `selected_pane`。
func active_pane() -> int:
	return selected_pane

# ---------------------------------------------------------------- 构建

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.82)
	# 压暗层是**纯装饰**：它盖满整屏，若保持默认的 STOP 会吃掉落在空白处的点击
	#（中心预览区正好整片是空白 ⇒ 必须穿透，负向断言"点中心不选中"才成立）。
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(dim, Rect2(0.0, 0.0, UiKit.VIEW.x, UiKit.VIEW.y))

	add_title("装备 / 背包", 8.0)
	# 【`D-270`】右上角资源 / 等级：标题带右侧（标题居中约占 x 260..380 ⇒ 从 384 起安全），
	# 两行纵向 y=8 / y=22，都在 y 8..38 的标题带内，不压下面的页签（y=40 起、x 16..176）。
	_res_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.HIT_GOLD)
	_res_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_rect(_res_label, Rect2(384.0, 8.0, 240.0, 14.0))
	_lv_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.PLAYER_MID)
	_lv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_rect(_lv_label, Rect2(384.0, 22.0, 240.0, 14.0))

	_build_tabs()

	match tab:
		Tab.WISH:
			_build_wish()
		_:
			_build_equip_and_bag()

	if not _message.is_empty():
		var msg := UiKit.label(_message, UiKit.SIZE_SMALL, Palette.HIT_GOLD)
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_rect(msg, Rect2(0.0, 306.0, UiKit.VIEW.x, 16.0))
		_msg_label = msg
	else:
		_msg_label = null

	# 【`D-256`】悬停提示层：**最后建** ⇒ 盖在所有格子之上；自己 `MOUSE_FILTER_IGNORE`，
	# ⛔ 不吃鼠标事件（否则鼠标一进提示框就会触发 exit、提示疯狂闪）。
	_build_tooltip()

## **两个页签**：装备（= 装备 + 背包同屏的那一屏）与祈愿。
## ⚠ 「背包」页签已按组长裁决**删除**（用户口径「背包和装备应该放在一栏方便穿戴」）——
## 详见 `active_pane()` 的说明；`Tab.BAG` 这个枚举值也一并删掉，避免留一个点不到的"死页签"。
func _build_tabs() -> void:
	var items := [["装备", Tab.EQUIP], ["祈愿", Tab.WISH]]
	var x := UiKit.MARGIN
	for item in items:
		var t: int = item[1]
		var b := UiKit.button(String(item[0]), func() -> void:
			tab = t
			selected = 0
			selected_pane = PANE_EQUIP
			rebuild())
		if tab == t:
			b.add_theme_color_override("font_color", Palette.PLAYER_MID)
		add_rect(b, Rect2(x, 40.0, 72.0, 24.0))
		x += 80.0

# ------------------------------------------------ 装备区 + 中心预览 + 背包（同屏，`D-64`/`D-65`）

## **装备与背包同屏**：左右并列、都能操作（`D-64` 的"穿装备不用切页" + 用户
## 2026-10-09「背包和装备应该放在一栏方便穿戴」）。这一屏就是「装备」页签的全部内容。
func _build_equip_and_bag() -> void:
	_build_equip_grid()
	_build_character_preview()
	_build_bag_grid()
	_build_nearby_drops()
	_build_detail(DETAIL_ORIGIN.x, DETAIL_ORIGIN.y)
	_build_set_progress(SET_ORIGIN.x, SET_ORIGIN.y)
	# 【task-35 / T1】丢弃接收器**最后加**（= 层级最上），平时 `mouse_filter = IGNORE` 不挡任何操作，
	# 只在拖拽期间开启（`_begin_drag()`）。`rebuild()` 会清空子节点 ⇒ 每次重建都重造一个。
	_drop_catcher = _make_drop_catcher()
	add_child(_drop_catcher)

func _build_equip_grid() -> void:
	# 16 格：遍历顺序仍是 `SlotIds.ALL`（= 武器 2 → 装备 13 → 消耗品 1），
	# **屏幕位置**由 `SLOT_CELL` 决定 —— 顺序与坐标解耦，id 表不会被布局绑死。
	# 【拖拽装备】顺手记下每格的矩形 ⇒ 落点判定用（`equip_slot_at()`）。
	_equip_rects.clear()
	_slot_cells.clear()
	for i in SlotIds.ALL.size():
		var slot_id: StringName = SlotIds.ALL[i]
		var cell := _make_slot_cell(slot_id, i)
		var rect := cell_rect(i)
		_equip_rects[slot_id] = rect
		_slot_cells[slot_id] = cell
		add_rect(cell, rect)

## 中心 3×3 = **一整片角色预览区**。
## **刻意不生成任何可交互节点**：外框 `Panel` 与里面的贴图/文字全部
## `mouse_filter = IGNORE` ⇒ 点中心不会选中/装备任何槽（`selected` 一动不动），
## `SlotIds` 里也没有它（它是"5×5 挖掉中间 3×3"的那块空缺，不是 9 个格子）。
func _build_character_preview() -> void:
	var rect := center_rect()

	var panel := Panel.new()
	panel.name = "CenterPreview"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",
		UiKit.panel(Palette.TERRAIN_DARK, 1, Palette.TERRAIN_MID))
	add_rect(panel, rect)

	# 贴图：`spr_player.png` 的**第 1 帧**（region `0,0,48,48`，与 `player_frames.tres` 的
	# `idle` 同源）。**1:1 不缩放** —— 像素风非整数缩放会糊（`D-21` 的精神：不做运行时非整数缩放）。
	var art := TextureRect.new()
	art.name = "CenterPreviewArt"
	art.texture = _preview_texture()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.stretch_mode = TextureRect.STRETCH_KEEP
	add_rect(art, Rect2(rect.position + Vector2(14.0, 6.0), Vector2(48.0, 48.0)))

	# 角色名（拿不到玩家时退回「角色预览」—— 界面不会空着，也仍是"可见的预览元素"）
	var caption := UiKit.label(_preview_caption(), UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	caption.name = "CenterPreviewName"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(caption, Rect2(rect.position + Vector2(0.0, 56.0), Vector2(rect.size.x, 16.0)))

func _preview_texture() -> Texture2D:
	var at := AtlasTexture.new()
	at.atlas = PREVIEW_SHEET
	at.region = Rect2(0.0, 0.0, 48.0, 48.0)
	return at

## 预览下方的角色名。玩家在分组 `player` 里（`player.gd:138`），
## 界面不持有玩家引用（只被注入 `loadout`/`inventory`）⇒ 用分组取，**不改跨角色接口**。
func _preview_caption() -> String:
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p != null and p.character != null and not p.character.display_name.is_empty():
		return p.character.display_name
	return "角色预览"

## 单个槽位格。`category` 决定边框色（§⑩ E 的三色分组）；空槽是**显式状态**（画空框，不隐藏）
## 【`D-285`】左右侧槽位的朝向角标：左下/右下角一个小三角，尖端指向那一侧。
## 为什么不用文字：格子只有 24×24、字体只有 12/24 两档，写「左/右」会把图标压掉一半。
## 为什么不用换边框颜色：边框已经承担"武器=蓝 / 消耗品=紫"，再混一层颜色玩家分不清谁是谁。
## ⚠ 必须 `MOUSE_FILTER_IGNORE`：图标盖住的话 24×24 格子的点击会被它吃掉。
class SideMark extends Control:
	var dir: int = 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(24.0, 24.0)

	func _draw() -> void:
		if dir == 0:
			return
		var k := 3.0
		var cx := 4.5 if dir < 0 else size.x - 4.5
		var cy := size.y - 4.5
		var pts := PackedVector2Array()
		if dir < 0:
			pts.append(Vector2(cx + k, cy - k))
			pts.append(Vector2(cx + k, cy + k))
			pts.append(Vector2(cx - k, cy))
		else:
			pts.append(Vector2(cx - k, cy - k))
			pts.append(Vector2(cx - k, cy + k))
			pts.append(Vector2(cx + k, cy))
		draw_colored_polygon(pts, Palette.PLAYER_HILIGHT)


## 【`D-285`】`slot_left_*` ⇒ -1、`slot_right_*` ⇒ 1、其余 ⇒ 0。
## ⚠ 只认 `slot_` 前缀里的 left/right，⛔ 别按 `SlotIds.ARMOR` 的下标猜（顺序会变）。
static func side_of_slot(slot_id: StringName) -> int:
	var t := String(slot_id)
	if t.begins_with("slot_left_"):
		return -1
	if t.begins_with("slot_right_"):
		return 1
	return 0


func _make_slot_cell(slot_id: StringName, index: int) -> Control:
	var item := loadout.get_slot(slot_id) if loadout != null else null
	# 【`D-268`】武器槽的真相在 `WeaponHolder`（`Loadout.get_slot()` 对武器槽永远 null）
	# ⇒ 必须单独取，否则武器槽画成空框、玩家看不到手里的枪长什么样。
	var weapon := _weapon_in_slot(slot_id)
	var held_count := loadout.held_items.size() if (loadout != null and slot_id == SlotIds.HELD) else -1

	var b := UiKit.button("")
	b.custom_minimum_size = CELL
	b.pressed.connect(func() -> void:
		selected = index
		selected_pane = PANE_EQUIP
		_on_confirm())
	b.focus_mode = Control.FOCUS_ALL
	# 【`D-256`】悬停显示该槽的详细属性（不点也能看）
	b.mouse_entered.connect(_hover_slot.bind(slot_id))
	b.mouse_exited.connect(_hide_tip)
	var side := side_of_slot(slot_id)
	var border := Palette.OUTLINE
	if SlotIds.is_weapon(slot_id):
		border = Palette.BULLET_MAIN
	elif slot_id == SlotIds.HELD:
		border = Palette.PLAYER_MID
	b.add_theme_stylebox_override("normal", UiKit.panel(Palette.TERRAIN_DARK, 1, border))
	b.add_theme_stylebox_override("hover", UiKit.panel(Palette.TERRAIN_MID, 1, border))
	b.add_theme_stylebox_override("focus", UiKit.panel(Palette.TERRAIN_MID, 1, Palette.PLAYER_HILIGHT))
	if weapon != null:
		# 【`D-268`】武器：用和 HUD 主圆同一个取图口（`WeaponPickup.icon_for()`），1:1 不缩放到糊。
		var tr := TextureRect.new()
		tr.name = "SlotWeaponIcon"
		tr.texture = WeaponPickup.icon_for(String(weapon.id))
		tr.custom_minimum_size = CELL
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# 【`D-285`】右侧件镜像：同一张图左右看起来就不一样，配合角标双保险
		tr.flip_h = side > 0
		b.add_child(tr)
		tr.position = Vector2(2.0, 2.0)
		tr.size = CELL - Vector2(4.0, 4.0)
	elif item != null:
		# 【示意图】有 `item.icon` 就画 20×20 的图，没有才退回品质色块 + 品名首字（`UiKit.item_face`）
		var face := UiKit.item_face(item)
		# 【`D-285`】右侧件镜像（`item_face` 在没 `icon` 时返回 Label，`Label` 没有 `flip_h` ⇒ 先判类型）
		var face_tex := face as TextureRect
		if face_tex != null:
			face_tex.flip_h = side > 0
		b.add_child(face)
		face.position = Vector2(2.0, 2.0)
		b.add_theme_stylebox_override("normal", UiKit.panel(item.rarity_color(), 1, border))
	elif slot_id == SlotIds.HELD and held_count >= 0:
		# 消耗品（手持物）槽内画 3 个小格（容量 3，§⑩ C/E）。
		# 【task-13 / D-47】**当前使用的那一格**用 `PLAYER_HILIGHT` 提亮（其余用 `PLAYER_MID`），
		# 玩家在界面上就能看出"现在用的是哪一件" —— 切换入口见 `_on_confirm()`。
		var active_held := loadout.held_active_index if loadout != null else -1
		for k in loadout.HELD_CAPACITY:
			var pip := ColorRect.new()
			if k < held_count:
				pip.color = Palette.PLAYER_HILIGHT if k == active_held else Palette.PLAYER_MID
			else:
				pip.color = Palette.TERRAIN_MID
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(pip)
			pip.position = Vector2(4.0 + float(k) * 6.0, 18.0)
			pip.size = Vector2(4.0, 3.0)
	# 【`D-299`】**空格子写槽位名**：玩家原话「背包中空格子底写上槽位名称」。
	# 24×24 的格子里放不下图标+文字，所以只在**空槽**写（有东西时图标才是信息）；
	# 文字用两字（`SlotIds.label_for()`），刚好占满 24px 宽，所以居中、不加描边免得糊。
	var slot_empty := weapon == null and item == null
	if slot_id == SlotIds.HELD and held_count > 0:
		slot_empty = false
	if slot_empty:
		var nm := UiKit.label(SlotIds.label_for(slot_id), UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
		nm.name = "SlotName"
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nm)
		nm.position = Vector2(0.0, 6.0)
		nm.size = Vector2(CELL.x, 12.0)
	if side != 0:
		# 【`D-285`】角标对空槽也画 —— 玩家抱怨的正是"5×5 一片空格分不出左右手/左右脚"
		var mark := SideMark.new()
		mark.name = "SideMark"
		mark.dir = side
		b.add_child(mark)
		mark.position = Vector2.ZERO
		mark.size = CELL
	return b

# ================================================================ 悬停提示（【`D-256`】）
var _tip: Panel = null

## 武器槽 → `WeaponHolder.weapons[]` 的属性行（空槽返回空表）。
## ⚠ 武器由 `WeaponHolder` 持有，`Loadout.get_slot()` 对武器槽恒为 null ⇒ 必须走这条读法。
## 【`D-268`】武器槽里的武器（不是 `Loadout` 的活；`Loadout` 把武器槽委托给了 `WeaponHolder`）。
## 空槽 / 非武器槽 / 没有玩家时返回 null。
func _weapon_in_slot(slot_id: StringName) -> WeaponData:
	if loadout == null or loadout.weapons == null:
		return null
	var wi := SlotIds.WEAPON.find(slot_id)
	if wi < 0 or wi >= loadout.weapons.weapons.size():
		return null
	return loadout.weapons.weapons[wi]

func _weapon_lines_in_slot(slot_id: StringName) -> Array[String]:
	if loadout == null or loadout.weapons == null:
		return []
	var wi := SlotIds.WEAPON.find(slot_id)
	if wi < 0 or wi >= loadout.weapons.weapons.size():
		return []
	return WeaponLibrary.stat_lines(loadout.weapons.weapons[wi])

## 【`D-291`】悬停时把「这套我现在几件 / 几档生效」一起带进 tooltip。
## 件数与档位只有 `Loadout` 知道，`EquipmentData` 读不到，所以在这里补上下文。
func _set_aware_tooltip(item: EquipmentData) -> Array[String]:
	if item == null:
		return []
	if loadout == null:
		return item.tooltip_lines()
	var sid := String(item.set_id)
	if sid.is_empty():
		return item.tooltip_lines()
	var counts := loadout.set_counts()
	var tiers := loadout.active_tiers()
	return item.tooltip_lines(int(counts.get(sid, 0)), int(tiers.get(sid, 0)))

func _hover_slot(slot_id: StringName) -> void:
	var lines: Array[String] = []
	lines.append("【%s】" % SlotIds.label_for(slot_id))
	if SlotIds.is_weapon(slot_id):
		var wl := _weapon_lines_in_slot(slot_id)
		if wl.is_empty():
			lines.append("（空武器槽）地上按 F 拾取")
		else:
			lines += wl
	elif slot_id == SlotIds.HELD:
		var used := loadout.used_count() if loadout != null else 0
		lines.append("消耗品 %d / %d" % [used, Loadout.HELD_CAPACITY])
		var cur := loadout.active_held() if loadout != null else null
		lines.append("当前使用：%s" % (cur.display_name if cur != null else "—"))
	else:
		var item := loadout.get_slot(slot_id) if loadout != null else null
		if item == null:
			lines.append("（空槽）")
		else:
			lines += _set_aware_tooltip(item)
	_show_tip(lines)

func _hover_bag(index: int) -> void:
	var item := inventory.get_at(index) if inventory != null else null
	if item == null:
		_hide_tip()
		return
	_show_tip(_set_aware_tooltip(item))

func _build_tooltip() -> void:
	_tip = Panel.new()
	_tip.name = "HoverTip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.visible = false
	_tip.add_theme_stylebox_override("panel",
		UiKit.panel(Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.96), 1, Palette.TERRAIN_LIGHT))
	add_child(_tip)

func _show_tip(lines: Array[String]) -> void:
	if _tip == null or lines.is_empty():
		return
	for c in _tip.get_children():
		c.queue_free()
	var widest := 0.0
	for line in lines:
		widest = maxf(widest, UiKit.font().get_string_size(
			line, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SIZE_SMALL).x)
	_tip.size = Vector2(widest + 14.0, float(lines.size()) * 14.0 + 8.0)
	for i in lines.size():
		var l := UiKit.label(lines[i], UiKit.SIZE_SMALL,
			Palette.PLAYER_HILIGHT if i == 0 else Palette.TERRAIN_LIGHT)
		_tip.add_child(l)
		l.position = Vector2(7.0, 4.0 + float(i) * 14.0)
	_tip.visible = true
	_follow_tip()

func _hide_tip() -> void:
	if _tip != null:
		_tip.visible = false

func _follow_tip() -> void:
	if _tip == null or not _tip.visible:
		return
	var m := get_local_mouse_position() + Vector2(14.0, 12.0)
	m.x = clampf(m.x, 2.0, UiKit.VIEW.x - _tip.size.x - 2.0)
	m.y = clampf(m.y, 2.0, UiKit.VIEW.y - _tip.size.y - 2.0)
	_tip.position = m

## 右半屏：**5×5 = 25 格**背包（`D-65`）。与装备区**同一屏**（`D-64` 的"不切页"）。
func _build_bag_grid() -> void:
	var used := inventory.used_count() if inventory != null else 0
	var cap := inventory.capacity if inventory != null else Inventory.DEFAULT_CAPACITY
	var head := UiKit.label("背包 %d / %d" % [used, cap], UiKit.SIZE_SMALL,
		Palette.PLAYER_MID if active_pane() == PANE_BAG else Palette.PLAYER_HILIGHT)
	add_rect(head, Rect2(BAG_ORIGIN.x, 44.0, 264.0, 16.0))

	# 格子数 = `capacity`（= 25，`D-65`）。**遍历 `capacity` 而不是 `items.size()`**：
	# `_ensure_size()` 保证两者相等，但真相源是 `capacity`（见 `inventory.gd` 的口径）。
	_bag_cells.clear()
	for i in cap:
		var item := inventory.get_at(i) if inventory != null else null
		var b := UiKit.button("")
		b.custom_minimum_size = CELL
		_bag_cells.append(b)
		if item != null:
			var face := UiKit.item_face(item)
			b.add_child(face)
			face.position = Vector2(2.0, 2.0)
			b.add_theme_stylebox_override("normal",
				UiKit.panel(item.rarity_color(), 1, Palette.OUTLINE))
		# 【`D-174`】点击 / 右键丢弃 / 拖拽**全部走显式状态机**（见 `_on_bag_cell_gui_input()`）。
		# ⛔ 不再用引擎 DnD：它只在"按下后移动"才启动（长按永远拿不起来），
		#    而且拖拽源要靠运行时注入脚本 ⇒ 真实输入下没人验证过。
		b.gui_input.connect(_on_bag_cell_gui_input.bind(i))
		# 【`D-256`】悬停看背包里这件的详细属性
		b.mouse_entered.connect(_hover_bag.bind(i))
		b.mouse_exited.connect(_hide_tip)
		add_rect(b, bag_cell_rect(i))

# ---------------------------------------------------------------- 附近掉落栏（用户 m11009）

## 每次重建都重新问一次：界面开着的时候地面可能又多了 / 又被自动拾取走了。
func _nearby_list() -> Array[Node]:
	var out: Array[Node] = []
	if not nearby_provider.is_valid():
		return out
	var raw: Variant = nearby_provider.call()
	if raw == null or not (raw is Array):
		return out
	for n in (raw as Array):
		var node := n as Node
		if node != null and is_instance_valid(node):
			out.append(node)
	return out

## 测试探针：这一栏有几行（= 实际画出来的行数，**含空行**）
func nearby_row_count() -> int:
	return _nearby_rows.size()

## 测试探针：当前列表里每一项的显示名（按"由近到远"的顺序）
func nearby_captions() -> Array[String]:
	var out: Array[String] = []
	for n in _nearby_list():
		out.append(_nearby_caption(n))
	return out

func _nearby_caption(node: Node) -> String:
	var wp := node as WeaponPickup
	if wp != null:
		return "武器 · %s" % (WeaponLibrary.display_full(wp.weapon) if wp.weapon != null else "?")
	var ip := node as ItemPickup
	if ip != null and ip.item != null:
		return ip.item.display_name
	return "?"

## 一行左侧的图：武器用 `WeaponPickup.icon_for()`（和 HUD 主圆同一个取图口），
## 装备/消耗品用 `UiKit.item_face()`（和背包格同一个取图口）。
func _nearby_face(node: Node) -> Control:
	var wp := node as WeaponPickup
	if wp != null and wp.weapon != null:
		var tr := TextureRect.new()
		tr.texture = WeaponPickup.icon_for(String(wp.weapon.id))
		tr.custom_minimum_size = Vector2(18.0, 18.0)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	var ip := node as ItemPickup
	if ip != null and ip.item != null:
		var face := UiKit.item_face(ip.item)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return face
	var chip := ColorRect.new()
	chip.color = Palette.TERRAIN_MID
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return chip

func _build_nearby_drops() -> void:
	_nearby_rows.clear()
	var list := _nearby_list()
	var head := UiKit.label("附近掉落  %d" % list.size(), UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	add_rect(head, Rect2(NEARBY_ORIGIN.x, 44.0, NEARBY_WIDTH, 16.0))
	# 【空栏不画格子】**一个空行都不画空按钮** —— 5 个深色空按钮连成一片，
	# 看起来像"界面没做好 / 掉了 5 件不存在的装备"。没东西就只给一行灰字。
	if list.is_empty():
		var hint := UiKit.label("（附近没有掉落物）", UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
		add_rect(hint, Rect2(NEARBY_ORIGIN.x + 4.0, NEARBY_ORIGIN.y + 2.0, NEARBY_WIDTH, 16.0))
		return
	for i in mini(list.size(), NEARBY_ROWS):
		var node := list[i]
		var b := UiKit.button("")
		var row := Rect2(NEARBY_ORIGIN + Vector2(0.0, float(i) * NEARBY_STEP),
			Vector2(NEARBY_WIDTH, 22.0))
		var face := _nearby_face(node)
		face.position = Vector2(2.0, 2.0)
		b.add_child(face)
		var lbl := UiKit.label(_nearby_caption(node), UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
		lbl.position = Vector2(25.0, 3.0)
		b.add_child(lbl)
		b.pressed.connect(_on_nearby_pressed.bind(i))
		_nearby_rows.append(b)
		add_rect(b, row)

## 点一行 ⇒ **直接捡起**（用户口径「可以直接从中捡起物品」）。
## ⚠ 捡之前重新取一次列表：界面开着的时候地面对象可能已经被自动拾取拿走了，
## 行号 → 对象不能靠旧快照（旧快照会点到"已经不存在的那件"）。
func _on_nearby_pressed(index: int) -> void:
	var list := _nearby_list()
	if index < 0 or index >= list.size():
		rebuild()
		return
	var node := list[index]
	var cap := _nearby_caption(node)
	var ok := false
	if nearby_pickup.is_valid():
		ok = bool(nearby_pickup.call(node))
	_message = ("捡起「%s」" % cap) if ok else ("捡不了「%s」（背包/槽位已满或角色用不了）" % cap)
	rebuild()

# ---------------------------------------------------------------- task-35 / T1：拖拽丢弃

## 背包格的拖拽源。**只有格子里有东西**时才允许拖（空格拖了没意义，也让"拖出=丢弃"不会误触发）。
## 返回的数据是 `{"kind": "bag", "index": i, "name": 名字}`：`DropCatcher` 只认 `kind == "bag"`。
func _get_bag_drag_data(index: int) -> Variant:
	var item := inventory.get_at(index) if inventory != null else null
	if item == null:
		return null
	# 拖拽预览：一个 24×24 的色块（复用品质色，不新造素材）
	var preview := ColorRect.new()
	preview.color = item.rarity_color()
	preview.size = CELL
	preview.add_child(UiKit.item_face(item))
	_begin_drag()
	return {"kind": "bag", "index": index, "name": item.display_name, "_preview": preview}

## 装上拖拽接线（`Control._get_drag_data` 是虚函数 ⇒ 用 lambda 赋值不行，得用小包装类）
## ⚠ **已停用**（`D-174` 起改显式状态机，见 `_on_bag_cell_gui_input()`）；保留此函数只为
## 说明历史做法，⛔ 不要重新接回 `_build_bag_grid()`。
func _install_bag_drag(btn: Control, index: int) -> void:
	# 【为什么注入脚本而不是内建类】`Control._get_drag_data` 是**虚函数**，lambda 赋不上去；
	# 而 `UiKit.button()` 造出来的按钮还需要保留它的主题样式 ⇒ 直接在实例上挂一小段脚本最省。
	var g := GDScript.new()
	g.source_code = "extends Button\nvar host: Node = null\nvar drag_index: int = -1\nfunc _get_drag_data(_at: Vector2) -> Variant:\n\tif host == null:\n\t\treturn null\n\treturn host._get_bag_drag_data(drag_index)\n"
	g.reload()
	btn.set_script(g)
	btn.set("host", self)
	btn.set("drag_index", index)
	btn.gui_input.connect(_on_bag_cell_gui_input.bind(index))

func _on_bag_cell_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# 右键也算"丢"（与 Q 同义，鼠标党的捷径）：`MOUSE_BUTTON_RIGHT` 按下即丢该格
		if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			_drop_bag_index(index)
			accept_event()
			return
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			# 【`D-174`】按下就记账（**不 accept** 以外的任何事）：长按 / 移动都能"拿起"，
			# 松手时若从没拿起过 ⇒ 视为点击。空格也接（点击空格只选中、不拿起）。
			_press_index = index
			_press_time = 0.0
			_press_pos = get_global_mouse_position()
			accept_event()

# ---------------------------------------------------------------- `D-174` 显式拖拽（拿起 / 放下）

## 每帧推进长按计时 + 让"手上那件"跟着鼠标。
## 【`D-270`】每帧刷新右上角资源 / 等级（自动拾取可能在背包开着时继续加钱）
func _refresh_run_stats() -> void:
	if _res_label == null or _lv_label == null:
		return
	if not stats_provider.is_valid():
		return
	var st: Dictionary = stats_provider.call()
	_res_label.text = "金币 %d    材料 %d" % [int(st.get("gold", 0)), int(st.get("materials", 0))]
	_lv_label.text = "局内 Lv.%d  %d/%d    局外 Lv.%d" % [
		int(st.get("level", 1)), int(st.get("exp", 0)),
		int(st.get("exp_need", 1)), int(st.get("meta_level", 1))]

func _process(delta: float) -> void:
	if not visible:
		return
	if _press_index >= 0 and _drag_from < 0:
		_press_time += delta
		if _press_time >= LONG_PRESS_SEC:
			_start_grab(_press_index)
	if _drag_from >= 0 and _drag_preview != null:
		if not is_instance_valid(_drag_preview):
			_drag_preview = null      # `rebuild()` 把子节点清了 ⇒ 预览跟着没了
		else:
			_sync_drag_preview(get_viewport().get_mouse_position())
	# 【`D-256`】提示框跟着鼠标（每帧一次；只在可见时动）
	_follow_tip()
	# 【`D-270`】资源 / 等级每帧重问一次（背包开着时自动拾取还在加钱）
	_refresh_run_stats()

## 拿起后的移动 / 松手。`_input()` 比 GUI 先收到事件 ⇒ 这里能抢在按钮之前结算，
## 而**按下**事件不 accept ⇒ 按钮照常进"按下"态（视觉反馈不变）。
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _drag_from >= 0:
		if event is InputEventMouseMotion:
			# 幽灵立即跟手（不等下一帧 `_process`）—— 用户实机观感"跟手"靠这一条
			_sync_drag_preview((event as InputEventMouseMotion).position)
			accept_event()
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_finish_grab(get_local_mouse_position())
				accept_event()
				return
		if event is InputEventKey and (event as InputEventKey).pressed \
				and (event as InputEventKey).keycode == KEY_ESCAPE:
			_cancel_grab()
			accept_event()
		return
	# 没拿起：移动超过阈值 ⇒ 拿起；松手 ⇒ 点击
	if _press_index >= 0 and event is InputEventMouseMotion:
		if get_global_mouse_position().distance_to(_press_pos) > DRAG_SLOP_PX:
			_start_grab(_press_index)
			accept_event()
		return
	if _press_index >= 0 and event is InputEventMouseButton:
		var mb2 := event as InputEventMouseButton
		if not mb2.pressed and mb2.button_index == MOUSE_BUTTON_LEFT:
			var idx := _press_index
			_press_index = -1
			_press_time = 0.0
			_click_bag_cell(idx)
			accept_event()

## 把背包第 `index` 格"拿在手上"（长按到点 / 移动超过阈值时调用）。
func _start_grab(index: int) -> void:
	if _drag_from >= 0 or inventory == null or _is_bag_locked():
		return
	var item := inventory.get_at(index)
	if item == null:
		return          # 空格没什么可拿的（也让"拖出 = 丢弃"不会误触发）
	_drag_from = index
	_drag_item = item
	_press_index = -1
	_press_time = 0.0
	# 拖拽预览：24×24 的色块（复用品质色，不新造素材）
	var preview := ColorRect.new()
	preview.color = item.rarity_color()
	preview.size = CELL
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := UiKit.item_face(item)
	face.position = Vector2(2.0, 2.0)
	preview.add_child(face)
	add_child(preview)
	_drag_preview = preview
	_drag_preview.position = get_local_mouse_position() - CELL * 0.5
	_set_message("拿起「%s」：松手到装备格 = 穿上 · 到背包格 = 换位 · 到空白处 = 丢地上"
		% item.display_name)
	_sync_drag_preview(get_viewport().get_mouse_position())
	_apply_grab_highlight()

## 【用户 2026-10-17「拿起东西时东西应当跟随鼠标移动，现在仍然在原地」】
## 幽灵跟随鼠标：`_input()` 的移动事件与 `_process()` 各调一次（双保险 ——
## 暂停态 / 事件被别处吃掉时都能跟手）。坐标走 `to_local()`：视口坐标 → 本控件本地坐标，
## 这样即使将来界面被放进带偏移/缩放的容器也不会错位。
func _sync_drag_preview(vp_pos: Vector2) -> void:
	if _drag_preview == null or not is_instance_valid(_drag_preview):
		return
	# `Control` 没有 Node2D 的 `to_local()` ⇒ 用 canvas 的全局变换求逆（有偏移/缩放也正确）
	var local := get_global_transform().affine_inverse() * vp_pos
	_drag_preview.position = local - CELL * 0.5

## 测试探针：幽灵此刻的本地坐标（没拿起时返回 `Vector2.ZERO`）
func drag_preview_position() -> Vector2:
	if _drag_preview == null or not is_instance_valid(_drag_preview):
		return Vector2.ZERO
	return _drag_preview.position

## 【用户 2026-10-17「拿起装备时应当高亮能装入的槽位和同类装备」】
## 拿起期间：① 能装进这件装备的槽位格 = 青绿；② 背包里**同名同部位**的另一件 = 金色。
func _apply_grab_highlight() -> void:
	_clear_grab_highlight()
	var item := _drag_item
	if item == null:
		return
	for slot_id in _slot_cells:
		var cell := _slot_cells[slot_id] as Control
		if cell != null and is_instance_valid(cell) and slot_accepts(item, slot_id):
			cell.modulate = HL_OK
	if inventory == null:
		return
	for i in _bag_cells.size():
		if i == _drag_from:
			continue
		var other := inventory.get_at(i)
		if other == null:
			continue
		var same := other.category == item.category and other.slot_id == item.slot_id
		if same or (other.category == item.category and other.display_name == item.display_name):
			var cell2 := _bag_cells[i] as Control
			if cell2 != null and is_instance_valid(cell2):
				cell2.modulate = HL_SAME


func _clear_grab_highlight() -> void:
	for slot_id in _slot_cells:
		var cell := _slot_cells[slot_id] as Control
		if cell != null and is_instance_valid(cell):
			cell.modulate = Color.WHITE
	for cell2 in _bag_cells:
		if cell2 != null and is_instance_valid(cell2):
			cell2.modulate = Color.WHITE

## 某槽位此刻的高亮色（测试探针；白 = 未高亮）
func slot_cell_modulate(slot_id: StringName) -> Color:
	var cell := _slot_cells.get(slot_id) as Control
	if cell == null or not is_instance_valid(cell):
		return Color.WHITE
	return cell.modulate

## 背包第 `index` 格此刻的高亮色（测试探针）
func bag_cell_modulate(index: int) -> Color:
	if index < 0 or index >= _bag_cells.size():
		return Color.WHITE
	var cell := _bag_cells[index] as Control
	if cell == null or not is_instance_valid(cell):
		return Color.WHITE
	return cell.modulate

## 这件装备能不能装进这个槽位（**只判定**，不改状态）：
## 武器 → 武器槽；手持物 → 手持槽；护甲 → 非武器/非手持，且 `slot_span` 含该格（或就是它的 `slot_id`）。
static func slot_accepts(item: EquipmentData, slot_id: StringName) -> bool:
	if item == null:
		return false
	match item.category:
		EquipmentData.Category.WEAPON:
			return SlotIds.is_weapon(slot_id)
		EquipmentData.Category.HELD:
			return slot_id == SlotIds.HELD
		_:
			if SlotIds.is_weapon(slot_id) or slot_id == SlotIds.HELD:
				return false
			return item.slot_span.has(slot_id) or item.slot_id == slot_id

## 套装面板的当前文本行（测试探针；空数组 = 没画）
func set_panel_lines() -> Array[String]:
	return _set_panel_lines.duplicate()

## 松手结算：装备格（穿上/替换）> 背包格（换位）> 空白处（丢到地上）。
func _finish_grab(pos: Vector2) -> void:
	if _drag_from < 0:
		return
	var from := _drag_from
	_drag_from = -1
	_drag_item = null
	_clear_drag_preview()
	_clear_grab_highlight()
	if equip_dragged_at(pos, from):
		return
	var to := _bag_index_at(pos)
	if to >= 0 and to != from:
		var moved: bool = inventory != null and inventory.move_at(from, to)
		if moved:
			_set_message("背包换位：%d ⇄ %d" % [from + 1, to + 1])
			rebuild()
			return
	_drop_bag_index(from)

func _cancel_grab() -> void:
	_drag_from = -1
	_drag_item = null
	_clear_drag_preview()
	_clear_grab_highlight()
	_set_message("放下「（取消）」")

func _clear_drag_preview() -> void:
	if _drag_preview != null and is_instance_valid(_drag_preview):
		_drag_preview.queue_free()
	_drag_preview = null

## 落点 → 背包格下标（不在任何背包格上返回 -1）。
func _bag_index_at(pos: Vector2) -> int:
	if inventory == null:
		return -1
	for i in inventory.capacity:
		if bag_cell_rect(i).has_point(pos):
			return i
	return -1

## 没拿起就松手 = 点击（沿用旧 `pressed` 的语义：选中 + 当页确认）。
func _click_bag_cell(index: int) -> void:
	selected = index
	selected_pane = PANE_BAG
	_on_confirm()

## 改底部提示行（不重建整个界面 ⇒ 拖拽预览不会被清掉）。
func _set_message(text: String) -> void:
	_message = text
	if _msg_label != null and is_instance_valid(_msg_label):
		_msg_label.text = text
	else:
		rebuild()

## 开始拖拽：把全屏"丢弃接收器"提到最上层并开启（`Control.NOTIFICATION_DRAG_END` 时关掉）。
func _begin_drag() -> void:
	if _drop_catcher == null:
		return
	_drop_catcher.visible = true
	_drop_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	move_child(_drop_catcher, get_child_count() - 1)

func _end_drag() -> void:
	if _drop_catcher == null:
		return
	_drop_catcher.visible = false
	_drop_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _notification(what: int) -> void:
	# 拖拽在任何情况下结束（丢下 / 取消 / 松手在空白处）都要把接收器收回去
	if what == NOTIFICATION_DRAG_END:
		_end_drag()

## 【task-35 / T1】全屏"丢弃接收器"：**只在拖拽期间**可见并接收鼠标 ⇒
## 松手落在**任何**地方（装备格上、面板上、空白处）都等于"拖出背包 = 丢弃"。
## ⚠ 为什么需要它：Godot 的 `_drop_data` 只发给**鼠标下那个控件**，
## 而界面上大部分控件（按钮/面板）不接受拖放 ⇒ 没有它就只有"部分区域能丢"，行为不一致。
func _make_drop_catcher() -> Control:
	var c := Control.new()
	c.name = "DropCatcher"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.visible = false
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.gui_input.connect(func(_e: InputEvent) -> void: pass)
	c.draw.connect(func() -> void: _draw_drop_catcher(c))
	c.set_script(_drop_catcher_script())
	return c

## 接收器的行为脚本（用 `GDScript` 动态建类，避免为一个 10 行的控件多开一个文件）
func _drop_catcher_script() -> GDScript:
	var g := GDScript.new()
	g.source_code = """
extends Control

var host: Node = null

func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
	return host != null and data is Dictionary and data.get("kind", "") == "bag"

func _drop_data(pos: Vector2, data: Variant) -> void:
	if host != null:
		host._on_catcher_drop_at(pos, data)
"""
	g.reload()
	return g

## 【拖拽装备】落点 → 装备槽（不在任何装备格上返回 `&""`）。
## 接收器与槽位都是**同一个界面节点的子节点** ⇒ 坐标系一致，可直接比较（见 `_make_drop_catcher()`）。
func equip_slot_at(pos: Vector2) -> StringName:
	for slot_id: StringName in _equip_rects.keys():
		if (_equip_rects[slot_id] as Rect2).has_point(pos):
			return slot_id
	return &""

## 【拖拽装备】把背包第 `index` 件拖到落点上"穿上"。返回是否吃掉了这次拖拽
## （`false` ⇒ 调用方回落到"拖出 = 丢到地上"的老语义）。
##
## 走 `Loadout.equip_to()`（认**落点那一格**，不是 `main_slot()` 自动挑格）：
## 槽里有旧装备 ⇒ 旧装备回到背包刚被拖出来那一格（**格子数不增不减**）。
func equip_dragged_at(pos: Vector2, index: int) -> bool:
	if inventory == null or loadout == null or _is_bag_locked():
		return false
	var slot_id := equip_slot_at(pos)
	if slot_id == &"":
		return false
	var item := inventory.get_at(index)
	if item == null:
		return false
	var res: Dictionary = loadout.equip_to(item, slot_id)
	if not bool(res.get("ok", false)):
		# 槽不对（武器槽/消耗品槽/部位不匹配）⇒ 说一句原因，不当成"丢弃"
		_message = "「%s」装不进「%s」" % [item.display_name, SlotIds.label_for(slot_id)]
		rebuild()
		return true
	inventory.remove(item)
	var old: EquipmentData = res.get("replaced", null)
	if old != null:
		inventory.add(old)
	_message = "拖拽装备「%s」→ %s" % [item.display_name, SlotIds.label_for(slot_id)]
	rebuild()
	return true

func _on_catcher_drop(data: Variant) -> void:
	_end_drag()
	_drop_bag_index(int(data.get("index", -1)))

## 带落点的版本：**先试"拖到装备格 = 穿上"**，不成立才回落到"拖出 = 丢到地上"。
func _on_catcher_drop_at(pos: Vector2, data: Variant) -> void:
	_end_drag()
	if data is Dictionary and data.get("kind", "") == "bag":
		if equip_dragged_at(pos, int(data.get("index", -1))):
			return
	_drop_bag_index(int(data.get("index", -1)))

## 接收器自己的背景提示（拖拽中画一层淡淡的"丢到地上"提示）
func _draw_drop_catcher(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size),
		Color(Palette.OUTLINE.r, Palette.OUTLINE.g, Palette.OUTLINE.b, 0.35))
	var font := UiKit.font()
	c.draw_string(font, Vector2(UiKit.VIEW.x * 0.5 - 130.0, 300.0),
		"松手 ⇒ 丢到地上（拖到装备格 = 直接穿上/替换）",
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, UiKit.SIZE_SMALL, Palette.HIT_GOLD)

# ---------------------------------------------------------------- task-35 / T1：Q 键丢弃（两片区）

## 背包第 `index` 格 → 丢到地上（走 `Inventory.drop()` 的信号专线）
func _drop_bag_index(index: int) -> void:
	if inventory == null or _is_bag_locked():
		return
	var item := inventory.get_at(index)
	if item == null:
		_message = "这一格是空的"
		rebuild()
		return
	var name := item.display_name
	inventory.drop(index)          # 先发 `item_dropped`（关卡层生成地面物）再清格
	_message = "丢弃「%s」→ 地上" % name
	rebuild()

## 装备片区第 `selected` 个槽 → 卸下并丢到地上
func _drop_equip_selected() -> void:
	if loadout == null:
		return
	var slot_id: StringName = SlotIds.ALL[clampi(selected, 0, SlotIds.ALL.size() - 1)]
	var item := loadout.get_slot(slot_id)
	if item == null:
		_message = "%s 上没有东西" % SlotIds.label_for(slot_id)
		rebuild()
		return
	# ⚠ `unequip()` **只返回、不回背包** ⇒ 拿到的就是本体，直接交给关卡层（不需要再 drop 一次）
	var taken := loadout.unequip(slot_id)
	ground_drop_requested.emit(taken)
	_message = "卸下「%s」→ 地上" % taken.display_name
	rebuild()

## 按 Q（`drop` 动作）丢**当前片区**选中格。⚠ **两个片区的 `selected` 语义不同**：
## 背包 = `Inventory` 下标、装备 = `SlotIds.ALL` 下标（`inventory_screen.gd` 文件头的老坑）。
func _drop_selected() -> void:
	if active_pane() == PANE_BAG:
		_drop_bag_index(selected)
	else:
		_drop_equip_selected()

# ---------------------------------------------------------------- 详情 / 套装（网格下方，各 ≤5 行）

func _build_detail(x: float, y: float) -> void:
	var lines: Array[String] = []
	var pane := active_pane()
	if tab == Tab.WISH:
		lines.append("祈愿：从 13 个装备槽里选 4 栏")
		lines.append("已选 %d / 4" % wish_slots.size())
		var gate := loadout.armor_count() if loadout != null else 0
		lines.append("解锁条件：13 个部位装满（现在 %d / 13）" % gate)
	elif pane == PANE_BAG:
		var item := inventory.get_at(selected) if inventory != null else null
		if item == null:
			lines.append("（空格）")
		else:
			lines.append(item.display_name)
			lines.append("可放入：" + _candidate_text(item))
			lines.append(item.stat_summary())
			lines.append("回车 = 装备（满槽时替换主槽）")
		var cur := loadout.stat("max_speed") if loadout != null else 0.0
		lines.append("当前合计：移速 +%.1f" % cur)
	else:
		var slot_id: StringName = SlotIds.ALL[clampi(selected, 0, SlotIds.ALL.size() - 1)]
		lines.append("【%s】%s" % [SlotIds.label_for(slot_id), String(slot_id)])
		if slot_id == SlotIds.HELD:
			# 【task-13 / D-47】消耗品（手持物）**不做属性对比**（它不是装备，§⑩ C 表）：
			# 只显示"几件 / 容量 3"与"当前使用哪一件"。
			var used := loadout.used_count() if loadout != null else 0
			lines.append("消耗品 %d / %d（槽内 3 小格，各 1 件）" % [used, Loadout.HELD_CAPACITY])
			if used == 0:
				lines.append("空槽：地面上的消耗品靠近自动拾取")
			else:
				var cur := loadout.active_held() if loadout != null else null
				lines.append("当前使用：%s（回车切换下一个）" % (cur.display_name if cur != null else "—"))
		else:
			var item := loadout.get_slot(slot_id) if loadout != null else null
			if SlotIds.is_weapon(slot_id):
				# 【`D-256`】用户 2026-10-24：「背包中应当也能看到手持武器的属性」——
				# 武器槽的真相在 `WeaponHolder.weapons[]`（`Loadout` 不复制），所以⛔ 不能读 `get_slot()`。
				var wl := _weapon_lines_in_slot(slot_id)
				if wl.is_empty():
					lines.append("（空武器槽）地上按 F 拾取")
				else:
					lines += wl
			elif item == null:
				lines.append("（空槽）回车 = 从背包装填同槽装备")
			else:
				lines.append(item.display_name)
				lines.append(item.stat_summary())
				lines.append("回车 = 卸下回背包")

	# 面板最多 `PANEL_ROWS` 行：超出就截断（**绝不压到 y=306 的提示行**）
	var shown := mini(lines.size(), PANEL_ROWS)
	for i in shown:
		var l := UiKit.label(lines[i], UiKit.SIZE_SMALL,
			Palette.TERRAIN_LIGHT if i > 0 else Palette.PLAYER_HILIGHT)
		add_rect(l, Rect2(x, y + float(i) * 16.0, DETAIL_WIDTH, 16.0))

## 【用户 2026-10-17「获得套装效果时，应该显示在背包下方」】
## 套装面板 = **背包正下方**（`SET_ORIGIN` 已跟 `BAG_ORIGIN` 对齐），并且**写出档位到底给什么**：
## 只写「档位 N 生效」等于没说 —— 玩家看不出 +5% 移速 / 远程 +20% / 忍者那一刀在哪。
func _build_set_progress(x: float, y: float) -> void:
	_set_panel_lines.clear()
	var counts := loadout.set_counts() if loadout != null else {}
	var active := loadout.active_tiers() if loadout != null else {}
	var head_text := "套装（背包下方 · 生效档位给出什么）"
	var l := UiKit.label(head_text, UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	add_rect(l, Rect2(x, y, SET_WIDTH, 16.0))
	_set_panel_lines.append(head_text)
	var i := 1
	if counts.is_empty():
		var none := UiKit.label("（没有带套装的装备）", UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
		add_rect(none, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
		_set_panel_lines.append("（没有带套装的装备）")
		return
	# 【`D-303`】用户 2026-10-24：「我只能知道装备几件套生效了，但完全不知道其具体效果」
	# 机械原因：整行拼成一句塞进 296px 的单行 Label —— 名字+件数+效果**被横向裁掉**，效果永远看不见。
	# 所以改成「一件套一行」：头行写名字+件数+已生效档，之后**每档单独一行**写它给了什么，再一行写下一档。
	for set_id in counts:
		var tier := int(active.get(set_id, 0))
		var s := loadout.sets.get(set_id) as ArmorSet
		var sname := s.display_name if s != null else String(set_id)
		var head := "%s：%d 件" % [sname, int(counts[set_id])]
		if tier > 0:
			head += " · 已生效 %d 件套" % tier
		if i >= PANEL_ROWS:
			var more := UiKit.label("…（更多套装已省略）", UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
			add_rect(more, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
			_set_panel_lines.append("…（更多套装已省略）")
			return
		var head_row := UiKit.label(head, UiKit.SIZE_SMALL,
			Palette.PLAYER_MID if tier > 0 else Palette.TERRAIN_LIGHT)
		add_rect(head_row, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
		_set_panel_lines.append(head); i += 1
		# 每个**已生效**档位各一行（⛔ 不要拼回一行：拼了就又被裁掉）
		if s != null:
			for t in s.tiers.keys():
				var tn := int(t)
				if tn > tier: continue
				if i >= PANEL_ROWS:
					return
				var eff := _set_tier_text(s, tn)
				var row_t := UiKit.label("  ✓ %d 件套：%s" % [tn, eff], UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
				add_rect(row_t, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
				_set_panel_lines.append("✓ %d 件套：%s" % [tn, eff]); i += 1
			var next_tier := _next_tier(s, int(counts[set_id]))
			if next_tier > 0 and i < PANEL_ROWS:
				var eff_n := _set_tier_text(s, next_tier)
				var row_n := UiKit.label("  %d 件套：%s（再 %d 件）" % [next_tier, eff_n, next_tier - int(counts[set_id])], UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
				add_rect(row_n, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
				_set_panel_lines.append("%d 件套：%s（再 %d 件）" % [next_tier, eff_n, next_tier - int(counts[set_id])]); i += 1

## 【`D-291`】档位文案已上移到 `ArmorSet`（单一出处）；这里只做转发，⛔ 不再保留第二份表。
func _set_tier_text(s: ArmorSet, tier: int) -> String:
	return "" if s == null else s.tier_text(tier)

func _next_tier(s: ArmorSet, count: int) -> int:
	return 0 if s == null else s.next_tier(count)

# ---------------------------------------------------------------- 祈愿页（原样保留）

## 【`D-298`】祈愿页 = **和装备页同一张 5×5 外圈**（用户：模仿背包做成环绕的）。
## 同一套 `SLOT_CELL` 坐标，只是把"槽里放了什么"换成"这个部位要不要祈愿"。
## 点整格切换；选中的格子金色边框 + 右上角小方块标记；左右侧仍带外缘亮条。
func _build_wish() -> void:
	var gate := loadout.armor_count() if loadout != null else 0
	var unlocked := gate >= SlotIds.ARMOR.size()
	add_rect(UiKit.label("祈愿 · 已选 %d / 4" % wish_slots.size(), UiKit.SIZE_SMALL,
		Palette.PLAYER_HILIGHT if unlocked else Palette.HIT_GOLD), Rect2(16.0, 70.0, 300.0, 16.0))
	add_rect(UiKit.label("下一件掉落优先落在选中的部位（Boss 掉落不受影响）",
		UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT), Rect2(16.0, 88.0, 330.0, 16.0))
	if not unlocked:
		add_rect(UiKit.label("13 个部位装满后解锁（当前 %d / %d）" % [gate, SlotIds.ARMOR.size()],
			UiKit.SIZE_SMALL, Palette.HIT_GOLD), Rect2(16.0, 106.0, 330.0, 16.0))
	var cr := center_rect()
	var cr_panel := Panel.new()
	cr_panel.add_theme_stylebox_override("panel", UiKit.panel(Palette.TERRAIN_LIGHT, 1, Palette.OUTLINE))
	add_rect(cr_panel, cr)
	var hint := UiKit.label("祈愿 %d/4" % wish_slots.size(), UiKit.SIZE_SMALL,
		Palette.HIT_WHITE if unlocked else Palette.TERRAIN_MID)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(hint, Rect2(cr.position.x, cr.position.y + cr.size.y * 0.5 - 8.0, cr.size.x, 16.0))
	for i in SlotIds.ARMOR.size():
		_make_wish_cell(i, SlotIds.ARMOR[i], unlocked)

## 单个祈愿格：坐标与装备页**逐格对齐**（`SLOT_CELL` 唯一出处，⛔ 不另算一套）。
func _make_wish_cell(index: int, slot_id: StringName, unlocked: bool) -> void:
	var rect := Rect2(GRID_ORIGIN + Vector2(float(slot_col(slot_id) - 1), float(slot_row(slot_id) - 1)) * GRID_STEP, CELL)
	var on := wish_slots.has(index)
	var bg := Palette.TERRAIN_MID
	if not unlocked:
		bg = Color(bg.r, bg.g, bg.b, 0.40)
	var cell_panel := Panel.new()
	cell_panel.add_theme_stylebox_override("panel", UiKit.panel(bg, 2 if on else 1, Palette.HIT_GOLD if on else Palette.OUTLINE))
	add_rect(cell_panel, rect)
	var name_label := UiKit.label(SlotIds.label_for(slot_id), UiKit.SIZE_SMALL,
		Palette.HIT_WHITE if unlocked else Palette.TERRAIN_LIGHT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(name_label, Rect2(rect.position.x, rect.position.y + 3.0, rect.size.x, 16.0))
	# 左右侧提示：外缘 2px 亮条（与装备页的三角同义，但格内已被两字占满，不再塞三角）
	var side := side_of_slot(slot_id)
	if side != 0 and unlocked:
		var bar := ColorRect.new()
		bar.color = Palette.PLAYER_HILIGHT
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bx := rect.position.x if side < 0 else rect.position.x + rect.size.x - 2.0
		add_rect(bar, Rect2(bx, rect.position.y + 2.0, 2.0, rect.size.y - 4.0))
	if on and unlocked:
		var dot := ColorRect.new()
		dot.color = Palette.HIT_GOLD
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_rect(dot, Rect2(rect.position.x + rect.size.x - 6.0, rect.position.y + 1.0, 5.0, 5.0))
	var btn := UiKit.button("", func() -> void:
		if wish_slots.has(index):
			wish_slots.erase(index)
		elif wish_slots.size() < 4:
			wish_slots.append(index)
		else:
			_message = "最多选 4 个部位（先取消一个）"
		# 【`D-230`】祈愿是**持续生效的偏好** ⇒ 改完就落盘（下一局还要生效）
		App.persist_save()
		rebuild())
	btn.name = "Wish%d" % index
	btn.flat = true
	btn.disabled = not unlocked
	btn.focus_mode = Control.FOCUS_ALL if unlocked else Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	add_rect(btn, rect)

# ---------------------------------------------------------------- 交互（选中式，无拖放）

## 回车 / 点击的**统一入口**（§⑤ 操作表：装备片=卸下/装填，背包片=装备，祈愿=切换）。
## 【task-26】装备与背包**同屏** ⇒ 按 `active_pane()` 分流，而不是按 `tab`
##（点背包格却按槽位解释会装错东西）。
func _on_confirm() -> void:
	if active_pane() == PANE_BAG:
		_confirm_bag()
	else:
		_confirm_equip()

func _confirm_equip() -> void:
	var slot_id: StringName = SlotIds.ALL[clampi(selected, 0, SlotIds.ALL.size() - 1)]
	if SlotIds.is_weapon(slot_id):
		_message = "武器槽由武器系统管理（地上按 F 拾取）"
		rebuild()
		return
	if slot_id == SlotIds.HELD:
		# 【task-13 / D-47】消耗品（手持物）槽：回车 = 在槽内 3 小格之间**轮换"当前使用哪一个"**。
		# 它既不能"卸下回背包"（背包只收 ARMOR），也没有可对比的属性 ⇒ 只做这一件事。
		if loadout == null or loadout.used_count() == 0:
			_message = "消耗品槽是空的（地面上的消耗品靠近自动拾取）"
		else:
			var next := (loadout.held_active_index + 1) % loadout.used_count()
			loadout.set_active_held(next)
			_message = "当前消耗品：%s（%d/%d）" % [
				loadout.active_held().display_name, loadout.used_count(), loadout.HELD_CAPACITY]
		rebuild()
		return
	var item := loadout.unequip(slot_id)
	if item == null:
		# 空槽：从背包里找一件能放进这个槽的装备
		var bag_index := _find_bag_item_for(slot_id)
		if bag_index < 0:
			_message = "空槽：背包里没有能放进「%s」的装备" % SlotIds.label_for(slot_id)
		else:
			var bag_item := inventory.get_at(bag_index)
			inventory.remove(bag_item)
			loadout.equip(bag_item)
			_message = "装上「%s」" % bag_item.display_name
	else:
		if not inventory.add(item):
			# 背包满：**先提示不可卸**（§⑤ 操作表），并把装备放回去
			loadout.equip(item)
			_message = "背包已满，先腾出一格再卸"
		else:
			_message = "卸下「%s」" % item.display_name
	rebuild()

func _confirm_bag() -> void:
	var item := inventory.get_at(selected)
	if item == null:
		return
	if not inventory.accepts(item):
		_message = "背包只装装备"      # 理论上到不了（add 层已拒收）
		rebuild()
		return
	var target := _first_free_slot(item)
	if target.is_empty():
		target = loadout.main_slot(item)
	var old := loadout.get_slot(target)
	inventory.remove(item)
	loadout.equip(item)
	if old != null:
		inventory.add(old)          # 被替换下来的那件回背包（**只对装备**）
	_message = "装备「%s」→ %s" % [item.display_name, SlotIds.label_for(target)]
	rebuild()

## `item.slot_span` 里第一个空槽；都满则返回空
func _first_free_slot(item: EquipmentData) -> StringName:
	for slot_id in item.slot_span:
		if loadout.get_slot(slot_id) == null:
			return slot_id
	return &""

## 背包里第一件能放进 `slot_id` 的装备（**候选列表的雏形**；`slot_span` 多槽时将来接弹窗）
func _find_bag_item_for(slot_id: StringName) -> int:
	if inventory == null:
		return -1
	for i in inventory.capacity:
		var it := inventory.get_at(i)
		if it != null and it.slot_span.has(slot_id):
			return i
	return -1

func _candidate_text(item: EquipmentData) -> String:
	var names: Array[String] = []
	for slot_id in item.slot_span:
		names.append(SlotIds.label_for(slot_id))
	return " / ".join(names)

# ---------------------------------------------------------------- 输入

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		accept_event()
		close_requested.emit()
		return
	# 【task-35 / T1】Q = 丢弃**当前片区**选中格（接口变更：新增输入动作 `drop`，见 `INTERFACE §3`）
	if event.is_action_pressed("drop"):
		accept_event()
		_drop_selected()
		return
	super._unhandled_input(event)

func _on_back() -> void:
	close_requested.emit()
