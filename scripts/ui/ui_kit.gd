class_name UiKit
extends RefCounted

## ============================================================================
## 菜单 UI 构件库
## ============================================================================
##
## 【为什么要有这个文件】
## 主菜单 / 大厅 / 设置 / 结算都长得像一套东西。如果每个界面各自 new Label、各自
## 设字号颜色，那"字体必须是点阵、字号只能是 12/24、按钮边框 1px、坐标取整"
## 这些《美术规范》的硬要求就会散落在四个文件里，改一处漏三处。
## 所以：**所有界面的控件都从这里造**。
##
## 【规范依据】《美术规范》§九：
##   - 必须用点阵像素字体（`Fusion Pixel 12px`）
##   - **字号只有 12 / 24 两档**，标题也是 24
##   - 屏幕安全边距 16px
##   - **文字位置必须取整**，否则点阵字被重采样糊掉
##   - 配色只能取第六节的 24 色

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf"

const SIZE_SMALL := 12
const SIZE_BODY := 24

const VIEW := Vector2(640.0, 360.0)
const MARGIN := 16.0
## 一行的高度（12px 字 + 行距）。所有纵向排版都按它的整数倍走。
const ROW_H := 20.0
const BUTTON_H := 28.0

static var _font: Font = null

static func font() -> Font:
	if _font == null:
		_font = load(FONT_PATH) as Font
		if _font == null:
			push_error("[UiKit] 找不到像素字体：%s" % FONT_PATH)
			_font = ThemeDB.fallback_font
	return _font

# ---------------------------------------------------------------- 定位
## 取整定位。Control 画在非整数坐标上，点阵字会被重采样糊掉。
static func place(c: Control, x: float, y: float) -> void:
	c.position = Vector2(roundf(x), roundf(y))

static func place_rect(c: Control, rect: Rect2) -> void:
	c.position = Vector2(roundf(rect.position.x), roundf(rect.position.y))
	c.size = Vector2(roundf(rect.size.x), roundf(rect.size.y))

# ---------------------------------------------------------------- 文本
static func label(text: String, size: int = SIZE_SMALL,
		color: Color = Palette.PLAYER_HILIGHT) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	# 描边用规范指定的 #0B0E17，不用纯黑
	l.add_theme_color_override("font_shadow_color", Palette.OUTLINE)
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

## 装备/物品的“脸”：有示意图就用 20×20 的贴图，没有就退回**品质色块 + 品名首字**（老口径，`§⑥`）。
##
## 【为什么放在 UiKit】`D-187` 的教训 —— 同一件东西在四处显示（装备格 / 背包格 / 拖拽预览 / 地上拾取）
## 时必须共用同一个取图函数，否则总有一处画得不一样，用户会当成 bug 报上来。
static func item_face(item: EquipmentData) -> Control:
	if item != null and item.icon != null:
		var tr := TextureRect.new()
		tr.texture = item.icon
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = Vector2(20.0, 20.0)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	var l := label(item.display_name.substr(0, 1) if item != null else "?", SIZE_SMALL,
		Palette.HIT_WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(6.0, 4.0)
	return l


## 居中标题。**字号是 24 不是 48** —— 规范 §九 只有 12/24 两档。
static func title(text: String) -> Label:
	var l := label(text, SIZE_BODY, Palette.PLAYER_HILIGHT)
	l.size = Vector2(VIEW.x, 30.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

# ---------------------------------------------------------------- 样式
## 像素风面板：**不要圆角**，1px 硬边描边。
static func panel(bg: Color, border_width: int = 1,
		border: Color = Palette.OUTLINE) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb

static func apply_panel(p: Control, bg: Color, border_width: int = 1,
		border: Color = Palette.OUTLINE) -> void:
	var style := panel(bg, border_width, border)
	if p is Panel:
		(p as Panel).add_theme_stylebox_override("panel", style)
	elif p is PanelContainer:
		(p as PanelContainer).add_theme_stylebox_override("panel", style)

# ---------------------------------------------------------------- 按钮
static func button(text: String, on_press: Callable = Callable(),
		size: int = SIZE_SMALL) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", size)
	style_button(b)
	# 【task-23 / `Design/18 §2` #10】UI 点击音（`ui_click`）。
	# ⚠ 接在**按钮工厂**这一处 ⇒ 所有走 `UiKit.button()` 的按钮**自动**都有音（菜单 / 暂停 / 设置 / 商店），
	#   不用在十几个 `pressed.connect` 旁边各写一行（那种写法迟早漏一个，而且漏了不会红）。
	# ⚠ **自定义回调优先**：把 UI 音接在**回调之前**，保证"点了就响"（哪怕回调抛错也已经响过）。
	b.pressed.connect(func() -> void: Sfx.play(&"ui_click"))
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b

static func style_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", panel(Palette.TERRAIN_DARK))
	b.add_theme_stylebox_override("hover", panel(Palette.TERRAIN_MID))
	b.add_theme_stylebox_override("pressed", panel(Palette.PLAYER_DARK))
	b.add_theme_stylebox_override("focus", panel(Palette.TERRAIN_MID))
	b.add_theme_stylebox_override("disabled", panel(Palette.BG))
	b.add_theme_color_override("font_color", Palette.PLAYER_HILIGHT)
	b.add_theme_color_override("font_hover_color", Palette.HIT_WHITE)
	b.add_theme_color_override("font_focus_color", Palette.HIT_WHITE)
	b.add_theme_color_override("font_pressed_color", Palette.HIT_WHITE)
	b.add_theme_color_override("font_disabled_color", Palette.TERRAIN_MID)

## 开 / 关 切换按钮（设置界面用）
static func toggle(on: bool, on_press: Callable = Callable()) -> Button:
	var b := button("", on_press)
	b.custom_minimum_size = Vector2(48.0, 20.0)
	b.add_theme_color_override("font_hover_color", Palette.HIT_WHITE)
	set_toggle_state(b, on)
	return b

## 把一个**已存在**的开关按钮刷成某个状态。
##
## 【为什么必须单独有这个函数】用户 2026-10-08 报：「按钮被点击之后仍然是开，
## 没有变成关，屏幕震动档位同理一直是低」—— 根因是构造时的 `on` 只读一次，
## 回调改了 `SettingsData` 之后**没有任何控件刷新**。
## 视觉规则（文字 + 颜色）集中在这一个函数里，**构建与点击后刷新走同一条路径**，
## 才不会出现"两处配色不一致"或"只刷了一处"。
static func set_toggle_state(b: Button, on: bool) -> void:
	if b == null:
		return
	# 开 = 玩家色，关 = 地形色。不只靠文字，也靠颜色（色盲友好）
	b.text = "开" if on else "关"
	b.add_theme_color_override("font_color", Palette.PLAYER_MID if on else Palette.TERRAIN_LIGHT)

# ---------------------------------------------------------------- 滑条
## 像素风滑条。见 `ui_slider.gd` 的说明 —— **不用引擎原生 `HSlider`**：
## 它的轨道在本工程里不渲染，而且 grabber 是带抗锯齿的圆形图标。
static func slider(value: float, on_change: Callable,
		min_value: float = 0.0, max_value: float = 1.0,
		step: float = 0.05) -> UiSlider:
	var s := UiSlider.new()
	# ⚠ 必须在返回前设好：调用方要读 custom_minimum_size.x 来排宽度，
	# 而这时候节点还没进场景树、`_ready()` 还没跑。
	s.custom_minimum_size = Vector2(120.0, 16.0)
	s.min_value = min_value
	s.max_value = max_value
	s.step = step
	s.set_value(value, false)
	if on_change.is_valid():
		s.value_changed.connect(func(v: float) -> void: on_change.call(v))
	return s

# ---------------------------------------------------------------- 条
static func progress_bar(value: float, fg: Color = Palette.PLAYER_MID) -> ProgressBar:
	var p := ProgressBar.new()
	p.min_value = 0.0
	p.max_value = 1.0
	p.step = 0.001
	p.value = clampf(value, 0.0, 1.0)
	p.show_percentage = false
	p.add_theme_stylebox_override("background", panel(Palette.TERRAIN_DARK, 1, Palette.TERRAIN_MID))
	var fill := StyleBoxFlat.new()
	fill.bg_color = fg
	fill.set_corner_radius_all(0)
	p.add_theme_stylebox_override("fill", fill)
	return p
