class_name PauseMenu
extends MenuScreen

## ============================================================================
## 局内暂停菜单（C25 · 用户 2026-10-08 需求 ①）
## ============================================================================
##
## 【需求原文】「局内 ESC 暂停，有继续 / 设置 / 回主菜单三项；从暂停进设置、返回后要
## 回到**暂停态**（不要直接恢复游戏）；『回主菜单』要走现成的 App 场景流并正确清局。」
## 【H1 / 2026-10-09 用户追加裁决】再加**第 4 项「重新开始本局」**，并把 `restart` 的键位解绑
##（用户原话「重开不再用键位，挪进 ESC 暂停菜单里」）⇒ 本屏现在是**四项**。
##
## 【它为什么不自己切场景】
## 这一屏由 `game.gd` 实例化在**关卡场景内部**的一个 `CanvasLayer` 里（`process_mode = ALWAYS`），
## 所以：
##   1. 玩法节点被 `get_tree().paused = true` 冻住，而本界面仍然可交互；
##   2. 「设置」是**覆盖层**而不是 `App.goto_settings()` —— 后者会 `change_scene_to_file`
##      把关卡一起销毁，返回时就回不到这一局、更回不到暂停态（见 `app.gd::settings_overlay`）。
## 「回主菜单」才真的走 `App.goto_main_menu()`，并且**先解除暂停**再切场景 ——
## 否则主菜单会以一个"暂停中的场景树"启动（表现为整屏点不动）。
##
## 【ESC 的双重语义，两处都满足】
##   关卡里     ESC = 暂停（`game.gd` 处理，因为这一屏此刻还不存在）
##   暂停菜单里 ESC = 继续（本文件的 `_unhandled_input`；此刻 `game.gd` 是 PAUSABLE，收不到输入）
##   设置界面里 ESC = 取消改键（`settings_screen.gd` 原有的最高优先级分支，未改动）
## 三者互斥靠"谁在跑"，不靠抢同一个事件。

## 请求继续（`game.gd` 负责解除暂停 + 销毁本图层）
signal resume_requested
## 请求回主菜单（`game.gd` 负责清局 + 走 `App` 场景流）
signal main_menu_requested
## 【H1 / 2026-10-09 用户裁决】请求**重新开始本局**。
## 用户原话：「重开不再用键位，挪进 ESC 暂停菜单里」⇒ 本屏第 4 项就是那个入口。
## ⚠ 与 `main_menu_requested` **不是一回事**：
##   回主菜单 = 离开关卡 + `App` 场景流（`D-38`）；
##   重新开始 = **留在关卡内**，只把局内状态复位（房间 / 击杀 / 武器槽 / 弹匣）。
signal restart_requested

## 当前挂在下面的设置界面（null = 没开）。测试会读它。
var settings_screen: Node = null

func _build() -> void:
	# 【为什么要压暗整屏】这一屏是**盖在活着的游戏画面上的**（不是切换过的场景）。
	# 不压暗的话 HUD 的血格与底栏提示会直接和菜单文字叠在一起 ——
	# 截图验证时看到的就是"两行字糊成一团"。
	var dim := ColorRect.new()
	dim.color = Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.72)
	add_rect(dim, Rect2(0.0, 0.0, UiKit.VIEW.x, UiKit.VIEW.y))

	add_title("暂停", 56.0)

	const W := 200.0
	var x := (UiKit.VIEW.x - W) * 0.5
	# 【H1】第 4 项「重新开始本局」= 用户裁决定的"重开入口"（`restart` 键已解绑）。
	# ⚠ 按钮起始 y 从 132 上移到 **120**：4 项 × 36 = 120..256，正好让出下方
	# `_run_info_text()` 的 y=262（不改的话第 4 项会与摘要行重叠 6px）。
	var items := [
		["继续", func() -> void: resume_requested.emit()],
		["设置", func() -> void: open_settings()],
		["回主菜单", func() -> void: main_menu_requested.emit()],
		["重新开始本局", func() -> void: restart_requested.emit()],
	]
	for i in items.size():
		var b := UiKit.button(String(items[i][0]), items[i][1])
		add_rect(b, Rect2(x, 120.0 + float(i) * 36.0, W, UiKit.BUTTON_H))

	# 暂停是"半秒决策"的场景，把这一局的关键信息放在下面，
	# 免得玩家为了看一眼血量先按"继续"。
	var info := UiKit.label(_run_info_text(), UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(info, Rect2(0.0, 262.0, UiKit.VIEW.x, 16.0))

	# 【`D-222` 起屏幕不再有底部提示行；这里保留理由：底栏位在 y=328，而 HUD 底栏也占那一条 ——
	# 两行字会重叠。这里自己放在 y=300，与 HUD 的提示行错开 32px。
	var hint := UiKit.label("Esc 继续   方向键 选择   回车 确认（重开本局 = 第 4 项，不再占用 R 键）",
		UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(hint, Rect2(0.0, 300.0, UiKit.VIEW.x, 16.0))

## 本局摘要。**尽力而为**：拿不到关卡/玩家时给空字符串，
## 保证这一屏在测试里单独实例化（没有关卡上下文）也能构建成功。
func _run_info_text() -> String:
	var main := _game_controller()
	if main == null:
		return ""
	var room: int = main.room_index + 1
	var weapon := ""
	var player := main.get_node_or_null("Entities/Player") as PlayerController
	if player != null and player.current_weapon() != null:
		weapon = WeaponLibrary.display_full(player.current_weapon())
	var prefix := "开发者模式" if main.dev_mode else "房间 %d" % room
	if weapon.is_empty():
		return prefix
	return "%s    当前武器 %s" % [prefix, weapon]

func _game_controller() -> GameController:
	var n: Node = get_parent()
	while n != null:
		var g := n as GameController
		if g != null:
			return g
		n = n.get_parent()
	return null

# ---------------------------------------------------------------- 设置（覆盖层）
## 把设置界面实例化到**同一个** `CanvasLayer` 里（继承 ALWAYS 的 process_mode），
## 隐藏本屏并交出输入权。返回时只收 `App.settings_overlay_closed`，不切场景。
func open_settings() -> void:
	if settings_screen != null and is_instance_valid(settings_screen):
		return

	var scene := load(App.SCREEN_SETTINGS) as PackedScene
	if scene == null:
		push_error("[PauseMenu] 找不到设置场景：%s" % App.SCREEN_SETTINGS)
		return

	App.use_settings_overlay()
	settings_screen = scene.instantiate()
	get_parent().add_child(settings_screen)
	App.settings_overlay_closed.connect(_on_settings_closed)

	visible = false
	set_process_unhandled_input(false)

func _on_settings_closed() -> void:
	if App.settings_overlay_closed.is_connected(_on_settings_closed):
		App.settings_overlay_closed.disconnect(_on_settings_closed)
	if settings_screen != null and is_instance_valid(settings_screen):
		# 先摘出场景树再 free：只 queue_free 的话它会和本屏同帧并存，
		# 两个界面同时响应键盘（视觉上也闪一下）
		get_parent().remove_child(settings_screen)
		settings_screen.queue_free()
	settings_screen = null

	visible = true
	set_process_unhandled_input(true)
	set_process(true)
	_focus_first()

# ---------------------------------------------------------------- 输入
## `_on_back()`（基类在 Esc 时调用）= 继续。
func _on_back() -> void:
	resume_requested.emit()

## 覆盖基类：把 **`pause` 与 `ui_cancel` 都当成"继续"**。
##
## 【为什么要认 `pause`】ESC 只是 `pause` 的**默认**绑定；玩家可以在设置里把暂停改成别的键。
## 只认 `ui_cancel`（引擎内置、恒为 ESC）的话，改键之后暂停菜单就再也关不掉了。
## 【为什么不调 `super`】基类 `_unhandled_input` 会为 `ui_cancel` 再调一次 `_on_back()`，
## 那会连发两次 `resume_requested`（第二次打到已释放的图层上）。
func _unhandled_input(event: InputEvent) -> void:
	# 【D-44 / task-13】暂停态按 **B（`inventory`）必须无反应**：
	# 本图层是 `process_mode = ALWAYS`，**能收到 B** —— 不能依赖"暂停时收不到输入"
	#（PAUSABLE 那套只对 `game.gd` 的关卡节点成立）。这里**显式吞掉**，
	# 否则 B 会穿到关卡去开装备栏，变成两套全屏 UI 叠层。
	if event.is_action_pressed("inventory"):
		accept_event()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		accept_event()
		_on_back()
