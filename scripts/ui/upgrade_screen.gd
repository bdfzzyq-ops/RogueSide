class_name UpgradeScreen
extends MenuScreen

## ============================================================================
## 局内升级三选一（`Design/02 02-005` · E5 / E40；`D-196`）
## ============================================================================
##
## 【它是什么】盖在关卡上的**全屏选择层**（`game.gd` 把它挂进 `process_mode = ALWAYS`
## 的 CanvasLayer，配合 `get_tree().paused = true` ⇒ 玩法冻结、界面可点）。
##
## 【为什么 extends MenuScreen】只是为了复用排版/焦点导航（`add_rect` / `add_title` /
## `_focus_first`）。⚠ **不复制基类的 `_ready()`**：它会给 `menu` 曲起播
## （`Bgm.play_key(bgm_key)`）—— 局内升级绝不能换掉正在播的房间/Boss 曲。
##
## 【输入】① 数字键 1/2/3 = 直接选；② 鼠标/方向键 + 回车 = 走按钮；
## ③ R = 刷新（有费用时会先扣金币，由 `game.gd` 判定）；④ G = 放弃升级拿金币。
## ⚠ Esc **不关闭**：升级必须做一次选择（金币兜底也是一次选择）——
##   否则玩家可以把三选一"拖"到战斗结束后再选，等于免费暂停。

signal chosen(index: int)
signal refresh_requested
signal fallback_requested

var level: int = 1
var offers: Array[Dictionary] = []
## `0` = 免费；`-1` = 三次刷新已用完；`>0` = 要花这么多金币。
var refresh_cost: int = 0
var fallback_gold: int = 10
## 【`D-200`】恶魔交易会话：标题/副标题换文案；`fallback_gold < 0` = 不许兜底（`E59`）。
var demon: bool = false
## 这次交易还剩几次额外选择（只用于文案）。
var demon_remaining: int = 0

## 【`D-251`】三张卡的四条边框（每张 4 条），焦点提亮时直接改颜色。
var _frames: Array = []

## 由 `game.gd` 在 `add_child()` **之前**调用（`_ready()` 会读这些字段）。
func setup(level_now: int, offers_now: Array[Dictionary], refresh_cost_now: int,
		fallback_gold_now: int, demon_now: bool = false, demon_remaining_now: int = 0) -> void:
	level = level_now
	offers = offers_now.duplicate(true)
	refresh_cost = refresh_cost_now
	fallback_gold = fallback_gold_now
	demon = demon_now
	demon_remaining = demon_remaining_now

## 【`D-267`】刚弹出的 0.5s 内**一律不响应**（用户 2026-10-24：「三选一界面刚出现的前 0.5s
## 禁止玩家选择，我已经因为在战斗中突破误触多次了」）。这段时间里点击卡片、按 1/2/3/R/G
## 全部吞掉、不抢焦点（连 Enter 都不会触发），0.5s 后才把焦点放上去。
const ARM_DELAY: float = 0.5
var _arm_left: float = ARM_DELAY

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_arm_left = ARM_DELAY
	set_process(true)

## 开局保护是否已解除（测试 / 调试用）。
func armed() -> bool:
	return _arm_left <= 0.0

## 开局保护还剩多少秒（0 = 已解除）。
func arm_left() -> float:
	return _arm_left

func _process(delta: float) -> void:
	if _arm_left <= 0.0:
		set_process(false)
		return
	_arm_left = maxf(0.0, _arm_left - delta)
	if _arm_left <= 0.0:
		set_process(false)
		_focus_first()

## 刷新后原地重画（换一批候选 / 价格变了），焦点回到第一项。
func refresh_view(level_now: int, offers_now: Array[Dictionary], refresh_cost_now: int,
		fallback_gold_now: int, demon_now: bool = false, demon_remaining_now: int = 0) -> void:
	setup(level_now, offers_now, refresh_cost_now, fallback_gold_now, demon_now, demon_remaining_now)
	rebuild()
	# 刷新是玩家自己按的 ⇒ 不需要重新等 0.5s，只在已解除时把焦点放回来
	if armed():
		_focus_first()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.82)
	add_rect(dim, Rect2(0.0, 0.0, UiKit.VIEW.x, UiKit.VIEW.y))

	if demon:
		add_title("恶魔交易 · 额外 %d 次" % demon_remaining, 18.0)
	else:
		add_title("升级！Lv %d" % level, 18.0)
	var sub_text := "恶魔的选择：与平时同池（刷新仅 1 次免费 · 不能用金币兜底）" if demon \
		else "选一项强化（本次升级）"
	var sub := UiKit.label(sub_text, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(sub, Rect2(0.0, 44.0, UiKit.VIEW.x, 16.0))

	# 【`D-251`】三选一改成**竖着的三张卡**（用户 2026-10-23：「竖着的三个方框，
	# 边框颜色按照白银黄金棱彩区分，就像英雄联盟的海克斯一样」）。
	# 棱彩没有单色可用 ⇒ 四边拼彩虹；白银/黄金各一色。
	_frames.clear()
	for i in offers.size():
		var o: Dictionary = offers[i]
		var tier := int(o.get("tier", 0))
		var r := _card_rect(i)
		var bg := ColorRect.new()
		bg.color = Color(Palette.TERRAIN_DARK.r, Palette.TERRAIN_DARK.g, Palette.TERRAIN_DARK.b, 0.94)
		add_rect(bg, r)
		var frames: Array[ColorRect] = []
		const T := 2.0
		frames.append(_add_frame(Rect2(r.position.x, r.position.y, r.size.x, T), _tier_frame_color(tier, 0)))
		frames.append(_add_frame(Rect2(r.end.x - T, r.position.y, T, r.size.y), _tier_frame_color(tier, 1)))
		frames.append(_add_frame(Rect2(r.position.x, r.end.y - T, r.size.x, T), _tier_frame_color(tier, 2)))
		frames.append(_add_frame(Rect2(r.position.x, r.position.y, T, r.size.y), _tier_frame_color(tier, 3)))
		_frames.append(frames)

		var key := UiKit.label("%d" % (i + 1), UiKit.SIZE_SMALL, _tier_text_color(tier))
		add_rect(key, Rect2(r.position.x + 8.0, r.position.y + 6.0, 16.0, 16.0))
		var tier_label := UiKit.label(String(o.get("tier_name", "白银")), UiKit.SIZE_SMALL, _tier_text_color(tier))
		tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_rect(tier_label, Rect2(r.position.x, r.position.y + 6.0, r.size.x, 16.0))
		var cat_label := UiKit.label(String(o.get("cat_name", "强化")), UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
		cat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_rect(cat_label, Rect2(r.position.x, r.position.y + 26.0, r.size.x, 16.0))
		var name_label := UiKit.label(String(o.get("name", "")), UiKit.SIZE_SMALL, Palette.HIT_WHITE)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		add_rect(name_label, Rect2(r.position.x + 10.0, r.position.y + 78.0, r.size.x - 20.0, 34.0))
		var desc_label := UiKit.label(String(o.get("desc", "")), UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
		desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		add_rect(desc_label, Rect2(r.position.x + 10.0, r.position.y + 116.0, r.size.x - 20.0, 74.0))

		# 整卡透明按钮：点哪都算选它，也给键盘焦点一个落点
		var idx := i
		var b := Button.new()
		b.name = "Card%d" % i
		b.text = ""
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.pressed.connect(func() -> void: _pick(idx))
		b.focus_entered.connect(_set_card_focus.bind(i, true))
		b.focus_exited.connect(_set_card_focus.bind(i, false))
		add_rect(b, r)

	# 刷新 / 兜底
	var refresh_text := ""
	if refresh_cost < 0:
		refresh_text = "刷新已用完（1/1）" if demon else "刷新已用完（3/3）"
	elif refresh_cost == 0:
		refresh_text = "刷新（免费）"
	else:
		refresh_text = "刷新（-%d 金币）" % refresh_cost
	var rb := UiKit.button(refresh_text, func() -> void: _request_refresh())
	rb.disabled = refresh_cost < 0
	add_rect(rb, Rect2(24.0, 272.0, 284.0, 28.0))

	var fb_text := "恶魔不收金币（不能兜底）" if fallback_gold < 0 \
		else "放弃升级 · 拿 %d 金币" % fallback_gold
	var fb := UiKit.button(fb_text, func() -> void: _request_fallback())
	fb.disabled = fallback_gold < 0
	add_rect(fb, Rect2(332.0, 272.0, 284.0, 28.0))

	var hint_text := "1/2/3 或点击选择    R 刷新（1 次免费）" if demon \
		else "1/2/3 或点击选择    R 刷新    G 拿金币"
	var hint := UiKit.label(hint_text, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(hint, Rect2(0.0, 306.0, UiKit.VIEW.x, 16.0))

## 【`D-251`】三张卡的位置：竖长条、等分居中（`VIEW.x` 640 里 3×184 + 2×20 = 592）。
func _card_rect(i: int) -> Rect2:
	var w := 184.0
	var gap := 20.0
	var x0 := (UiKit.VIEW.x - (w * 3.0 + gap * 2.0)) * 0.5
	return Rect2(x0 + float(i) * (w + gap), 62.0, w, 200.0)

## 边框颜色：白银 = 钢色 / 黄金 = 金色 / 棱彩 = 四边异色拼彩虹（side：0 上 1 右 2 下 3 左）。
func _tier_frame_color(tier: int, side: int) -> Color:
	if tier >= 2:
		var rainbow: Array[Color] = [Palette.PORTAL_LIGHT, Palette.ENEMY_MID, Palette.HIT_GOLD, Palette.PLAYER_MID]
		return rainbow[clampi(side, 0, 3)]
	if tier == 1:
		return Palette.HIT_GOLD
	return Palette.STEEL_LIGHT

func _tier_text_color(tier: int) -> Color:
	if tier >= 2:
		return Palette.PORTAL_LIGHT
	if tier == 1:
		return Palette.HIT_GOLD
	return Palette.STEEL_LIGHT

func _add_frame(rect: Rect2, color: Color) -> ColorRect:
	var f := ColorRect.new()
	f.color = color
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(f, rect)
	return f

## 焦点在卡片上时把边框提亮（保留档位色相），否则看不出当前选中。
func _set_card_focus(i: int, on: bool) -> void:
	if i < 0 or i >= _frames.size() or i >= offers.size():
		return
	var tier := int(offers[i].get("tier", 0))
	for side in 4:
		var f: ColorRect = _frames[i][side]
		f.color = _tier_frame_color(tier, side).lightened(0.45) if on else _tier_frame_color(tier, side)

## 【`D-267`】三条出口统一从这里走：开局保护期内直接 return（点了/按了像没发生）。
func _pick(index: int) -> void:
	if not armed():
		return
	chosen.emit(index)

func _request_refresh() -> void:
	if not armed():
		return
	refresh_requested.emit()

func _request_fallback() -> void:
	if not armed():
		return
	fallback_requested.emit()

## 覆盖基类：升级界面 **Esc 不返回**（必须选一次，否则等于免费暂停）。
func _on_back() -> void:
	pass

func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		super._unhandled_input(event)
		return
	# 【`D-267`】开局保护期：这几个键吞掉（accept_event 防止漏到玩法层），但不触发任何东西
	if not armed():
		match key.keycode:
			KEY_1, KEY_KP_1, KEY_2, KEY_KP_2, KEY_3, KEY_KP_3, KEY_R, KEY_G:
				accept_event()
		return
	match key.keycode:
		KEY_1, KEY_KP_1:
			accept_event()
			if offers.size() >= 1:
				chosen.emit(0)
		KEY_2, KEY_KP_2:
			accept_event()
			if offers.size() >= 2:
				chosen.emit(1)
		KEY_3, KEY_KP_3:
			accept_event()
			if offers.size() >= 3:
				chosen.emit(2)
		KEY_R:
			accept_event()
			refresh_requested.emit()
		KEY_G:
			accept_event()
			fallback_requested.emit()
		_:
			super._unhandled_input(event)
