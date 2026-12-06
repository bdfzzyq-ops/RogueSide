extends MenuScreen

## ============================================================================
## 设置界面（两个页签：常规 / 键位）
## ============================================================================
##
## 【Record 里明确要求的】
##   - 自动瞄准辅助**可关闭**（02-009 / E4，用户答"按推荐"）
##   - 关闭后 **+30% 武器精准度**（E39，用户原话）—— 所以这一项必须写清代价，
##     否则玩家不知道关闭它是有回报的
##   - **键位可改**（03：「拾取装备用交互键，默认 F，可在设置中修改」）
##
## 【自主决定的部分】音频三项音量、屏幕震动、伤害闪白、显示瞄准线、全屏、
## 恢复默认、两页签结构 —— Record 没有设置菜单条目（08 只在"收录范围"里提了一句）。
## 全部记录在 `自主添加记录.md`。

enum Page { GENERAL, KEYS }

var _page: int = Page.GENERAL
## 正在等待玩家按键的 action（空 = 不在改键状态）
var _rebinding_action: StringName = &""

func _build() -> void:
	_rebinding_action = &""

	add_title("设置", UiKit.MARGIN)
	_build_tabs()

	if _page == Page.GENERAL:
		_build_general()
	else:
		_build_keys()

	_build_bottom()

func _build_tabs() -> void:
	var items := [
		["常规", Page.GENERAL],
		["键位", Page.KEYS],
	]
	var x := UiKit.MARGIN
	for item in items:
		var page: int = item[1]
		var b := UiKit.button(String(item[0]), func() -> void:
			_page = page
			rebuild())
		if _page == page:
			# 当前页签用玩家色 + 更亮的底，不只靠颜色也靠字重感觉
			b.add_theme_color_override("font_color", Palette.PLAYER_MID)
		add_rect(b, Rect2(x, 40.0, 72.0, 24.0))
		x += 80.0

# ---------------------------------------------------------------- 常规页
func _build_general() -> void:
	var s := App.settings
	var i := 0
	const TOP := 76.0

	# 【A1】吸附强度的滑条**先建**：回调里要引用它来做"跟着开关一起变灰"。
	# 加入版面的顺序仍然照旧（开关 → 提示 → 滑条）。
	var strength := UiKit.slider(s.auto_aim_strength, func(v: float) -> void:
		s.auto_aim_strength = v
		_commit())
	strength.editable = s.auto_aim_enabled

	_add_toggle_row(i, "自动瞄准辅助", func() -> bool: return s.auto_aim_enabled, func() -> void:
		s.auto_aim_enabled = not s.auto_aim_enabled
		# 关掉辅助时"吸附强度"要立刻变灰：它的 `editable` 也是**只在构建时**设过一次，
		# 不跟着刷就会一直显示成可拖的样子（与用户报的开关 bug 同一个成因）。
		strength.editable = s.auto_aim_enabled
		strength.queue_redraw()      # `editable` 没有 setter，不会自动重绘
		_commit())
	i += 1

	# 把"关闭有回报"写在界面上 —— Record E39 的整个设计价值就在这里
	_add_hint_row(i, "关闭后武器精准度 +30%%（放弃吸附容错，换实打实的精准）")
	i += 1

	_add_slider_row(i, "吸附强度", strength, TOP)
	i += 1

	_add_toggle_row(i, "显示瞄准辅助线", func() -> bool: return s.show_aim_line, func() -> void:
		s.show_aim_line = not s.show_aim_line
		_commit(), TOP)
	i += 1

	# 【C19】「屏幕震动」由开关升级为三档：点一下循环 关 → 弱 → 标准 → 关。
	# 标签用 `SettingsData.SHAKE_LEVEL_LABELS`，与 `game.gd::SHAKE_SCALE` 下标一一对应。
	_add_cycle_row(i, "屏幕震动", SettingsData.SHAKE_LEVEL_LABELS,
		func() -> int: return s.screen_shake_level,
		func() -> void:
			s.screen_shake_level = (s.screen_shake_level + 1) % SettingsData.SHAKE_LEVEL_LABELS.size()
			_commit(), TOP)
	i += 1

	_add_toggle_row(i, "伤害闪白", func() -> bool: return s.show_damage_flash, func() -> void:
		s.show_damage_flash = not s.show_damage_flash
		_commit(), TOP)
	i += 1

	_add_toggle_row(i, "全屏", func() -> bool: return s.fullscreen, func() -> void:
		s.fullscreen = not s.fullscreen
		_commit(), TOP)
	i += 1

	_add_slider_row(i, "主音量", UiKit.slider(s.master_volume, func(v: float) -> void:
		s.master_volume = v
		_commit()), TOP)
	i += 1

	_add_slider_row(i, "音效", UiKit.slider(s.sfx_volume, func(v: float) -> void:
		s.sfx_volume = v
		_commit()), TOP)
	i += 1

	_add_slider_row(i, "音乐", UiKit.slider(s.bgm_volume, func(v: float) -> void:
		s.bgm_volume = v
		_commit()), TOP)
	i += 1

func _add_toggle_row(index: int, text: String, state: Callable, cb: Callable,
		top: float = 76.0) -> void:
	# 【A1 修法：为什么传 getter 而不是传 `on: bool`】用户报「按钮点了仍然是开」——
	# `on` 只在**构建时**读一次，回调改了 `SettingsData` 之后没有任何控件刷新。
	# 改成：先 `cb.call()` 改数据，再用 `state.call()` 把新值**读回来**刷控件显示。
	var b := UiKit.toggle(bool(state.call()))
	b.pressed.connect(func() -> void:
		cb.call()
		UiKit.set_toggle_state(b, bool(state.call())))
	add_setting_row(index, text, b, top)

## 循环档位行：点一下切到下一档。
## 【C19】「屏幕震动 关/弱/标准」用它。值由回调自己改，这里只负责
## "显示当前档 + 把点击转成回调" —— 档位语义留在 `SettingsData`，界面不重复定义。
## 【A1 修法】与开关行同一个病：档位文字原来在构建时定死 ⇒ 数据变了、文字不变
##（用户原话「屏幕震动档位同理一直是低」）。同样改成点击后用 getter 重读。
func _add_cycle_row(index: int, text: String, options: Array, current: Callable,
		cb: Callable, top: float = 76.0) -> void:
	var b := UiKit.button(_cycle_text(options, int(current.call())))
	b.custom_minimum_size = Vector2(64.0, 20.0)
	b.pressed.connect(func() -> void:
		cb.call()
		b.text = _cycle_text(options, int(current.call())))
	add_setting_row(index, text, b, top)

## 档位下标 → 显示文字。**构建与点击后刷新共用**，避免两处口径漂移。
func _cycle_text(options: Array, idx: int) -> String:
	if options.is_empty():
		return ""
	return String(options[clampi(idx, 0, options.size() - 1)])

func _add_slider_row(index: int, text: String, slider: Control,
		top: float = 76.0) -> void:
	add_setting_row(index, text, slider, top)

func _add_hint_row(index: int, text: String, top: float = 76.0) -> void:
	var y := row_y(index, top)
	var l := UiKit.label(text, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	add_rect(l, Rect2(content_x() + 150.0, y, 400.0, 14.0))

# ---------------------------------------------------------------- 键位页
## 【H1 / task-22】可重绑定动作从 **13 → 14**（新增 `reload`）后，**单列 14 行放不下**：
## 14 × 20px 按钮 = 280px，而可用纵向空间只有 `y = 64..328`（264px）⇒ 第 14 行会压到页脚提示。
## 改成**双列**（每列 7 行）：既不用压缩按钮高度（20px 是点击目标的下限），
## 也不用动页脚位置。列宽 270：左列 16..266、右列 286..536，右缘 ≤ 624 ✓。
func _build_keys() -> void:
	var s := App.settings
	var i := 0
	const TOP := 76.0
	const ROW_STEP := 22.0
	const ROWS_PER_COL := 7

	for action in DefaultBindings.ALL:
		var a: StringName = action
		var code := s.binding_for(a)
		var label_text := SettingsData.binding_text(code)
		if _rebinding_action == a:
			label_text = "按任意键…"

		# 先建控件再连信号：把 `b` 写进自己的回调里，GDScript 会报
		# "Identifier b not declared"（声明还没执行完）
		var b := UiKit.button(label_text)
		b.pressed.connect(func() -> void: _begin_rebind(a, b))
		b.custom_minimum_size = Vector2(120.0, 20.0)
		if _rebinding_action == a:
			b.add_theme_color_override("font_color", Palette.HIT_GOLD)

		# 左列动作名，右列按键；满 7 行进第二列
		var col := i / ROWS_PER_COL
		var row := i % ROWS_PER_COL
		var x0 := content_x() + float(col) * 270.0
		var y := TOP + float(row) * ROW_STEP
		var l := UiKit.label(DefaultBindings.label_for(a))
		add_rect(l, Rect2(x0, y, 120.0, 16.0))
		add_rect(b, Rect2(x0 + 130.0, y, 120.0, 20.0))
		i += 1

	# 【A3】把滚轮的约定写在界面上：`swap_weapon` 现在同时绑了 Q 与鼠标滚轮上/下
	#（见 `project.godot` 与 `INTERFACE.md §3`）。设置行只显示 Q —— 那是它的**键盘**绑定，
	# 滚轮是同一动作的额外绑定，不写出来玩家不会知道。
	# 【H1】再加一句说明「重开一局」为什么显示"未绑定"（用户裁决：重开挪进暂停菜单）。
	var hint := UiKit.label("Esc 取消改键。键盘与鼠标键都可以绑。武器切换默认 Q 或滚轮（上=下一把 / 下=上一把）。"
		+ "「重开一局」本版无默认键 —— 重开在 ESC 暂停菜单里（第 4 项）。",
		UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	var hint_y := TOP + float(ROWS_PER_COL) * ROW_STEP + 6.0
	add_rect(hint, Rect2(content_x(), hint_y, 560.0, 14.0))

func _begin_rebind(action: StringName, button: Button) -> void:
	_rebinding_action = action
	button.text = "按任意键…"
	button.add_theme_color_override("font_color", Palette.HIT_GOLD)

func _apply_rebind(code: int) -> void:
	App.settings.keybinds[String(_rebinding_action)] = code
	_commit()
	rebuild()

func _cancel_rebind() -> void:
	_rebinding_action = &""
	rebuild()

# ---------------------------------------------------------------- 底部
func _build_bottom() -> void:
	# 底排按钮要留在提示行（y=328）上面：328 - 28(按钮高) - 14(间隙) = 286
	add_button_row(
		["恢复默认", "返回"],
		[
			func() -> void:
				App.settings = SettingsData.create_default()
				_commit()
				rebuild(),
			func() -> void: _on_back(),
		],
		MenuScreen.bottom_line_y() - UiKit.BUTTON_H - 14.0)

## 改完立刻生效 + 落盘。设置不属于"每帧"操作，直接写盘没有性能问题。
func _commit() -> void:
	App.apply_settings()
	App.persist_settings()

# ---------------------------------------------------------------- 输入
## 改键状态下吞掉所有输入。
## **键盘和鼠标都要收**：默认的 `fire` 就是鼠标左键，只收键盘的话它没法改。
func _unhandled_input(event: InputEvent) -> void:
	if _rebinding_action != &"":
		var k := event as InputEventKey
		if k != null and k.pressed and not k.echo:
			accept_event()
			if k.physical_keycode == KEY_ESCAPE:
				_cancel_rebind()
			else:
				_apply_rebind(k.physical_keycode)
			return

		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed:
			accept_event()
			_apply_rebind(SettingsData.mouse_binding(mb.button_index))
			return
		return
	super._unhandled_input(event)

func _on_back() -> void:
	# 【C25】覆盖层模式（局内暂停 → 设置）：**不能切场景** ——
	# 切场景会销毁关卡，返回时就回不到暂停态了（见 `app.gd::settings_overlay`）。
	if App.settings_overlay:
		App.end_settings_overlay()
		App.settings_overlay_closed.emit()
		return
	App.goto(App.settings_return_path)
