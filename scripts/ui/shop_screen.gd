class_name ShopScreen
extends MenuScreen

## ============================================================================
## 商店界面（task-46 / L1 **第三片**）
## ============================================================================
##
## 【怎么进出的】与装备栏**同款通路**（C25）：由 `game.gd::open_shop()` 实例化在一个
## `process_mode = ALWAYS` 的 CanvasLayer 里，`get_tree().paused = true` 冻结世界，
## **不是** `App.goto()` 切场景（切场景会把关卡销毁）。所以 `_unhandled_input` 里
## `ui_cancel` / `interact` 都 **`accept_event()`** 后 `close_requested` —— 与装备栏一字不差，
## 否则"界面开着还能开枪/走路"。
##
## 【交易只走一个入口】`game.gd::buy_shop_slot(index, container_is_held)` ——
## ⚠ **界面绝不自己扣钱**：`ShopLibrary.try_buy()` 是纯函数、`buy_shop_slot()` 负责
## "**先 `add()` 再写 `run_gold`**"（`Design/17 §3.3-5` 的原子性）。界面只负责**读结果 + 显示**。
##
## 【`Design/17 §4` 待定项**一律不拍板**】界面沿用 `code2` 的占位口径（货架构成 = 装备×2 + 消耗品×1、
## 血药价 8 由 `rarity = 0` 推导）—— 这些**不是界面的决定**，界面只显示数据。
## 【`task-90` 已定案两项】④ 定价**随关涨**（`stage` 由 `game.gd` 传、系数在 `Economy`）；
## ⑤ 刷新 = **花金币重掷未售格**（`refresh_shop_stock()`，每店上限 `Economy.SHOP_REFRESH_MAX` 次）——
##   界面只多了一个 `Refresh` 按钮（KEY_4），**交易/刷新的原子性全在 `game.gd` 侧**。
## 【休息层出现位置】按 `D-54`：**`列 n−1` = 休息房**（`Design/17 §4-①` 的"建议第 3 间"已作废）。

signal close_requested

## 注入（与装备栏同一条纪律：**`add_child()` 之前**赋值，否则 `_ready()` 时拿不到）
var host: Node = null
## 当前金币（显示用；**真相在 `game.gd.run_gold`**，这里只读不存）
var gold: int = 0
## 上一次交易的结果文案（`MenuScreen` 没有这个字段 —— 那是装备栏自己的私有状态）
var _message: String = ""
## 【task-90 / `Design/28 §3-②`】刷新按钮（`rebuild()` 会整体重建控件 ⇒ 重建后要重新抓焦点）
var _refresh_btn: Button = null

const SLOT_SIZE := Vector2(96.0, 96.0)
const SLOT_GAP := 24.0
const ROW_Y := 120.0
## 【`D-201` 用户要求】交互立绘：商人本人（PixelLab `create-image-pixflux`，140×172）。
const PORTRAIT_TEX: Texture2D = preload("res://assets/portraits/npc/npc_merchant.png")
const PORTRAIT_RECT := Rect2(6.0, 96.0, 140.0, 172.0)

func _build() -> void:
	add_title("商人")
	# 【`D-201`】左下立绘：货架从 x≈152 起，立绘到 146 为止 ⇒ 不重叠（见 `g14` 的钉子断言）
	var por := TextureRect.new()
	por.name = "NpcPortrait"
	por.texture = PORTRAIT_TEX
	por.stretch_mode = TextureRect.STRETCH_KEEP
	por.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(por, PORTRAIT_RECT)
	_sync_from_host()
	var total := float(ShopLibrary.SHELF_SLOTS - 1) * (SLOT_SIZE.x + SLOT_GAP)
	var x0 := (UiKit.VIEW.x - total - SLOT_SIZE.x) * 0.5
	for i in ShopLibrary.SHELF_SLOTS:
		_build_slot(i, Vector2(x0 + float(i) * (SLOT_SIZE.x + SLOT_GAP), ROW_Y))
	# 金币显示（右下角一行）
	var gl := UiKit.label("金币 %d" % gold, UiKit.SIZE_SMALL, Palette.HIT_GOLD)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_rect(gl, Rect2(0.0, ROW_Y + SLOT_SIZE.y + 24.0, UiKit.VIEW.x - UiKit.MARGIN, 16.0))
	if not _message.is_empty():
		var msg := UiKit.label(_message, UiKit.SIZE_SMALL, Palette.HIT_GOLD)
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_rect(msg, Rect2(0.0, ROW_Y + SLOT_SIZE.y + 48.0, UiKit.VIEW.x, 16.0))
	_build_refresh_button()

## 【task-90 / `Design/28 §3-②`】刷新按钮：文案带**价与次数**（`shop_refresh_preview()` 只读预览）。
## ⚠ `can == false` ⇒ `disabled`（买不起 / 本店已刷满 / 无可重掷），但 **KEY_4 仍然会调**
##   `_on_refresh_pressed()`：鼠标点不动、键盘按了给**具体原因**（⛔ 不让玩家猜，与 `_build_slot` 同风格）。
## ⚠ 本界面**不画整屏暗底**（与 `forge_screen` / `reward_screen` 同观感；`code2` 的观察已留档，本轮不改）。
func _build_refresh_button() -> void:
	if host == null or not host.has_method("shop_refresh_preview"):
		return
	var pv: Dictionary = host.shop_refresh_preview()
	var price := int(pv.get("price", 0))
	var cnt := int(pv.get("count", 0))
	var mx := int(pv.get("max", 0))
	var label := "刷新（%d 金 · %d/%d）" % [price, cnt, mx]
	if bool(pv.get("at_limit", false)):
		label = "刷新（本店已满 %d/%d）" % [cnt, mx]
	var btn := UiKit.button(label)
	btn.name = "Refresh"
	btn.custom_minimum_size = Vector2(240.0, 32.0)
	btn.disabled = not bool(pv.get("can", false))
	btn.pressed.connect(_on_refresh_pressed)
	_refresh_btn = btn
	add_rect(btn, Rect2((UiKit.VIEW.x - 240.0) * 0.5, ROW_Y + SLOT_SIZE.y + 72.0, 240.0, 32.0))

## 【task-90】刷新的**唯一入口**：只调 `game.gd::refresh_shop_stock()`，
## ⛔ 界面绝不自己扣钱、绝不自己重掷（与 `_buy()` 同一条纪律）。
func _on_refresh_pressed() -> void:
	if host == null or not host.has_method("refresh_shop_stock"):
		return
	var res: Dictionary = host.refresh_shop_stock()
	if bool(res.get("ok", false)):
		_message = "刷新货架（-%d 金，重掷 %d 格）" % [
			int(res.get("price", 0)), int(res.get("rerolled", 0))]
	else:
		match String(res.get("reason", "")):
			"limit":
				_message = "本店刷新次数已用完（每店 %d 次）" % Economy.SHOP_REFRESH_MAX
			"gold":
				_message = "金币不足（还差 %d）" % int(res.get("shortfall", 0))
			"sold_out":
				_message = "没有可刷新的商品了"
			"empty":
				_message = "这里没有货架"
			_:
				_message = "刷不了（%s）" % String(res.get("reason", "?"))
	_sync_from_host()
	rebuild()
	if _refresh_btn != null:
		_refresh_btn.grab_focus()

## 一格的按钮：品名 + 价格；已售/买不起**画灰**（但仍可点 ⇒ 点了给出原因，别让玩家猜）
func _build_slot(index: int, pos: Vector2) -> void:
	var s: Dictionary = _stock_at(index)
	var sold := bool(s.get("sold", false))
	var price := int(s.get("price", 0))
	var it := s.get("item", null) as EquipmentData
	var btn := UiKit.button("")
	btn.custom_minimum_size = SLOT_SIZE
	btn.add_theme_stylebox_override("normal",
		UiKit.panel(Palette.TERRAIN_DARK, 1, Palette.TERRAIN_MID if not sold else Palette.OUTLINE))
	btn.pressed.connect(func() -> void: _on_slot_pressed(index))
	add_rect(btn, Rect2(pos, SLOT_SIZE))
	var label := "（空）"
	if it != null:
		label = "%s\n%d 金" % [it.display_name, price]
		if sold:
			label += "\n**已售**"
	if btn.get_child_count() == 0:
		var t := UiKit.label(label, UiKit.SIZE_SMALL,
			Palette.HIT_WHITE if not sold else Palette.TERRAIN_LIGHT)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.add_child(t)
		t.position = Vector2(6.0, 10.0)

func _stock_at(index: int) -> Dictionary:
	if host == null or not host.has_method("buy_shop_slot"):
		return {}
	var stock: Array = host.shop_stock
	if index < 0 or index >= stock.size():
		return {}
	return stock[index]

func _sync_from_host() -> void:
	if host == null:
		return
	gold = int(host.run_gold)

## 点击 / 数字键 ⇒ **只调 `game.gd::buy_shop_slot()`**（界面自己绝不碰钱与背包）
func _on_slot_pressed(index: int) -> void:
	_buy(index, false)

func _buy(index: int, held: bool) -> void:
	if host == null or not host.has_method("buy_shop_slot"):
		return
	var it := (_stock_at(index).get("item", null)) as EquipmentData
	var held_item := it != null and it.is_held()
	var res: Dictionary = host.buy_shop_slot(index, held or held_item)
	if bool(res.get("ok", false)):
		_message = "买下「%s」（-%d 金）" % [
			(it.display_name if it != null else "物品"), int(res.get("price", 0))]
	else:
		match String(res.get("reason", "")):
			"gold":
				_message = "金币不足（还差 %d）" % int(res.get("shortfall", 0))
			"full":
				_message = "背包满了，先腾出空间"
			"sold":
				_message = "这件已经卖掉了"
			_:
				_message = "买不了（%s）" % String(res.get("reason", "?"))
	_sync_from_host()
	rebuild()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory") or event.is_action_pressed("interact"):
		accept_event()
		close_requested.emit()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k >= KEY_1 and k <= KEY_3:
			accept_event()
			_buy(int(k - KEY_1), false)
			return
		if k == KEY_4:
			# 【task-90】刷新在**键盘上永远可达**（按钮 `disabled` 只挡鼠标）⇒ 按了必给原因文案
			accept_event()
			_on_refresh_pressed()
			return
	super._unhandled_input(event)

func _on_back() -> void:
	close_requested.emit()
