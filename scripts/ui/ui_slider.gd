class_name UiSlider
extends Control

## ============================================================================
## 像素风滑条
## ============================================================================
##
## 【为什么不用引擎原生的 `HSlider`】两个原因，都不是审美偏好：
##
##   1. **原生 Slider 的轨道在本工程里不渲染。** 它靠 `slider` / `grabber_area`
##      两个主题 StyleBox 画轨道，实测只出 grabber 图标、轨道与填充都不出现。
##      主题项名（`has_theme_stylebox("slider")` 为 true）与控件尺寸（120×16）
##      都验证过是正常的，再往下猜引擎内部不值得。
##   2. **原生的 grabber 是圆形图标，带抗锯齿** —— 直接违反《美术规范》第二节
##      "抗锯齿禁止，所有边缘必须是硬边"。像素风要的是方块抓点。
##
## 所以轨道、填充、抓点全部自己画成硬边矩形。顺带还得到了"焦点可见"这个
## 原生控件在像素主题下不显示的反馈（键盘玩家需要知道焦点在哪）。

signal value_changed(value: float)

const TRACK_H := 6.0
const GRABBER_W := 4.0
const GRABBER_H := 14.0

var min_value: float = 0.0
var max_value: float = 1.0
var step: float = 0.05
var value: float = 1.0
var editable: bool = true

var _dragging: bool = false

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(120.0, 16.0)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

## 设置值。`notify = false` 用于初始化，避免刚建出来就回调。
func set_value(v: float, notify: bool = true) -> void:
	var nv := clampf(snappedf(v, step), min_value, max_value)
	if is_equal_approx(nv, value):
		return
	value = nv
	queue_redraw()
	if notify:
		value_changed.emit(value)

func ratio() -> float:
	if is_equal_approx(max_value, min_value):
		return 0.0
	return clampf((value - min_value) / (max_value - min_value), 0.0, 1.0)

# ---------------------------------------------------------------- 交互
func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		_dragging = mb.pressed
		if mb.pressed:
			grab_focus()
			_set_from_x(mb.position.x)
		accept_event()
		return

	var mm := event as InputEventMouseMotion
	if mm != null and _dragging:
		_set_from_x(mm.position.x)
		accept_event()
		return

	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo:
		if k.keycode == KEY_LEFT or k.keycode == KEY_A:
			set_value(value - step)
			accept_event()
		elif k.keycode == KEY_RIGHT or k.keycode == KEY_D:
			set_value(value + step)
			accept_event()

func _set_from_x(x: float) -> void:
	if not editable:
		return
	var t := clampf(x / maxf(size.x, 1.0), 0.0, 1.0)
	set_value(min_value + t * (max_value - min_value))

# ---------------------------------------------------------------- 绘制
func _draw() -> void:
	var w := size.x
	var h := size.y
	var track_y := roundf((h - TRACK_H) * 0.5)

	# 轨道：TERRAIN_MID 底 + TERRAIN_LIGHT 1px 边
	draw_rect(Rect2(0.0, track_y, w, TRACK_H), Palette.TERRAIN_MID, true)
	draw_rect(Rect2(0.0, track_y, w, TRACK_H), Palette.TERRAIN_LIGHT, false, 1.0)

	# 已填充部分
	var fill := roundf(w * ratio())
	if fill > 0.0:
		var fg := Palette.PLAYER_MID if editable else Palette.TERRAIN_LIGHT
		draw_rect(Rect2(0.0, track_y, fill, TRACK_H), fg, true)

	# 抓点：硬边方块。**故意不用圆形图标** —— 圆边带抗锯齿。
	var gx := roundf(clampf(fill - GRABBER_W * 0.5, 0.0, maxf(0.0, w - GRABBER_W)))
	var gy := roundf((h - GRABBER_H) * 0.5)
	var gc := Palette.PLAYER_HILIGHT if editable else Palette.TERRAIN_LIGHT
	draw_rect(Rect2(gx, gy, GRABBER_W, GRABBER_H), gc, true)
	draw_rect(Rect2(gx, gy, GRABBER_W, GRABBER_H), Palette.OUTLINE, false, 1.0)

	# 焦点框：键盘玩家必须看得见焦点在哪一档
	if has_focus():
		draw_rect(Rect2(0.0, 0.0, w, h), Palette.PLAYER_MID, false, 1.0)
