class_name MenuScreen
extends Control

## ============================================================================
## 菜单界面基类
## ============================================================================
##
## 【职责】四屏菜单（主菜单 / 大厅 / 设置 / 结算）共用的排版骨架与导航约定。
## 子类只实现 `_build()`，说"这一屏有什么"。
##
## 【导航约定 —— 自主决定，Record 没有规定】
##   - **Esc = 返回上一层**（每屏的"上一层"由子类实现 `_on_back()` 决定）
##   - **键盘能走完全部流程**：焦点默认落在第一个可聚焦控件上，方向键 + 回车即可
##   - 鼠标也能用，但不是唯一途径
##   这条是照 Record 08-002（"应当考虑手柄"）的精神做的：
##   如果 UI 只能鼠标点，手柄和键盘玩家就被挡在门外了。
##
## 【为什么 UI 用代码搭而不是画 .tscn】
## 与已有的 `hud.gd` 保持一致。更重要的是：《美术规范》§九 那几条硬要求
## （点阵字体 / 字号只有 12·24 / 坐标取整 / 只用调色板）**全部集中在 UiKit 里**，
## 用代码搭就不会有人在 .tscn 里手填一个 18px 的字号。

## 【task-67 / `Design/18 §8.4`】本屏的 BGM key（子类可在**成员默认值**里覆盖）。
## 默认 `menu`（主菜单 / 大厅 / 设置用的都是"菜单曲"）；`settlement.gd` 覆盖成 `settle`。
var bgm_key: StringName = &"menu"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# 【task-67 / `Design/18 §8.4`】菜单屏 → `menu`，结算屏覆盖成 `settle`（`bgm_key`）。
	# ⚠ `Bgm.play_key()` **同 key 不重启** ⇒ 主菜单 → 大厅 → 设置 来回走不会重头放。
	Bgm.play_key(bgm_key)
	_build()
	_focus_first()

## 子类实现：往 self 上挂控件
func _build() -> void:
	pass

## 子类实现：Esc 时去哪
func _on_back() -> void:
	pass

## 整屏重建。选择状态变了之类的情况下用它 ——
## 比手动改十几个控件的样式可靠（不会漏掉某处没刷新）。
func rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	# toast 的引用也跟着没了，必须清掉否则会指向已释放的节点
	_toast_label = null
	_toast_timer = 0.0
	_build()

## 只重建并由调用方决定焦点给谁（避免重建后焦点跳回第一个控件）
func rebuild_focusing(target: Control) -> void:
	rebuild()
	if target != null and is_instance_valid(target):
		target.grab_focus()

# ---------------------------------------------------------------- 临时提示
## 底部一条临时提示。【自主决定】Record 没规定"未实现的功能怎么反馈"，
## 但按钮点了没反应是最糟的体验 —— 宁可明确说"还没做"。
var _toast_label: Label = null
var _toast_timer: float = 0.0

func toast(text: String, duration: float = 2.2) -> void:
	if _toast_label == null or not is_instance_valid(_toast_label):
		_toast_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.HIT_GOLD)
		_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_rect(_toast_label, Rect2(0.0, UiKit.VIEW.y - 58.0, UiKit.VIEW.x, 16.0))
	_toast_label.text = text
	_toast_timer = duration

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label != null and is_instance_valid(_toast_label):
			_toast_label.text = ""

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		_on_back()

# ---------------------------------------------------------------- 排版助手
func add_at(c: Control, x: float, y: float) -> Control:
	add_child(c)
	UiKit.place(c, x, y)
	return c

func add_rect(c: Control, rect: Rect2) -> Control:
	add_child(c)
	UiKit.place_rect(c, rect)
	return c

func add_title(text: String, y: float = 24.0) -> Label:
	var l := UiKit.title(text)
	return add_rect(l, Rect2(0.0, y, UiKit.VIEW.x, 30.0)) as Label

## 左侧的安全边距起点
func content_x() -> float:
	return UiKit.MARGIN

## 一行的 y（从标题下方开始数）
func row_y(index: int, top: float = 64.0) -> float:
	return top + float(index) * UiKit.ROW_H

# ---------------------------------------------------------------- 焦点
## 焦点默认给第一个可聚焦的控件，纯键盘也能用
func _focus_first() -> void:
	var first := _find_first_focusable(self)
	if first != null:
		first.grab_focus()

func _find_first_focusable(node: Node) -> Control:
	for child in node.get_children():
		if child is Control and (child as Control).focus_mode == Control.FOCUS_ALL \
				and (child as Control).visible:
			return child as Control
		var found := _find_first_focusable(child)
		if found != null:
			return found
	return null

# ---------------------------------------------------------------- 底部锚点
## 【`D-222`】屏幕**不再显示**按键提示行（用户 2026-10-21：按键看 Esc 菜单就行），
## 但有些屏拿这一行的 y 当布局锚点（主菜单底部统计、设置页按钮），所以公式留着。
## 安全边距 16px 反推：360 - 16 - 16 = 328。
static func bottom_line_y() -> float:
	return UiKit.VIEW.y - UiKit.MARGIN - 16.0

# ---------------------------------------------------------------- 公共构件
## 一行"标签 + 右侧控件"的设置项。返回右侧控件的 x。
## 所有设置项都用这个排，行高一致、右侧对齐。
func add_setting_row(index: int, text: String, control: Control,
		top: float = 64.0, label_width: float = 150.0) -> void:
	var y := row_y(index, top)
	var l := UiKit.label(text)
	add_rect(l, Rect2(content_x(), y, label_width, 16.0))
	add_rect(control, Rect2(content_x() + label_width, y, control.custom_minimum_size.x, 16.0))

## 设置项的补充说明（12px 小字，缩进）
func add_setting_hint(index: int, text: String, top: float = 64.0,
		label_width: float = 150.0) -> void:
	var y := row_y(index, top)
	var l := UiKit.label(text, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	add_rect(l, Rect2(content_x() + label_width, y + 2.0, 320.0, 14.0))

## 底部横排按钮，返回按钮列表（给 focus 用）
func add_button_row(texts: Array, on_press: Array, y: float) -> Array:
	var out: Array = []
	var total := 0.0
	var w := 132.0
	var gap := 8.0
	total = float(texts.size()) * w + float(maxi(0, texts.size() - 1)) * gap
	var x := (UiKit.VIEW.x - total) * 0.5
	for i in texts.size():
		var cb: Callable = on_press[i] if i < on_press.size() else Callable()
		var b := UiKit.button(String(texts[i]), cb)
		add_rect(b, Rect2(x, y, w, UiKit.BUTTON_H))
		x += w + gap
		out.append(b)
	return out
