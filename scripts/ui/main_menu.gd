extends MenuScreen

## ============================================================================
## 主菜单 —— 场景流的入口
## ============================================================================
##
## 【Record D8】「提高主菜单和大厅优先级，先完善**主菜单到大厅到关卡**的流程」。
## 所以这一屏的职责很单纯：**把玩家送进大厅**，以及提供设置入口。
## 它刻意不做角色选择、不做存档展示 —— 那些属于大厅（02-009 / 02-008）。

## 【自主决定】游戏标题。《美术规范》的文件头写的是 "RogueSide 美术规范"，
## 所以先沿用这个名字。要改就改这一行。
const GAME_TITLE := "ROGUESIDE"
## 【自主决定】副标题，用来说明这是什么游戏。
const GAME_SUBTITLE := "俯视角 Roguelike 射击"

func _build() -> void:
	# 主菜单是根，Esc 不做事 —— 所以**不能**在提示里写"Esc 返回"，那是骗玩家

	add_title(GAME_TITLE, 76.0)

	var sub := UiKit.label(GAME_SUBTITLE, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	sub.size = Vector2(UiKit.VIEW.x, 16.0)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(sub, Rect2(0.0, 108.0, UiKit.VIEW.x, 16.0))

	_build_buttons()
	_build_footer_stats()

func _build_buttons() -> void:
	const W := 168.0
	var x := (UiKit.VIEW.x - W) * 0.5
	var items := [
		["开始游戏", func() -> void: App.goto_lobby()],
		["设置", func() -> void: App.goto_settings(App.SCREEN_MAIN_MENU)],
		["退出游戏", func() -> void: get_tree().quit()],
	]
	for i in items.size():
		var b := UiKit.button(String(items[i][0]), items[i][1])
		add_rect(b, Rect2(x, 152.0 + float(i) * 34.0, W, UiKit.BUTTON_H))

## 底部一行存档摘要。【自主决定】Record 没要求主菜单显示存档，
## 但"单存档 + 自动保存"（08-001）下，让玩家一进来就看到进度是低成本的好体验。
func _build_footer_stats() -> void:
	var s := App.save_data()
	var text := "账号等级 %d    最高纪录 房间 %d    总局数 %d" % [
		s.account_level, s.best_room, s.total_runs,
	]
	var l := UiKit.label(text, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	l.size = Vector2(UiKit.VIEW.x, 16.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 放在提示行**上面**一行（提示行 y=328，行高 20 才不挤）
	add_rect(l, Rect2(0.0, bottom_line_y() - 20.0, UiKit.VIEW.x, 16.0))

func _on_back() -> void:
	# 主菜单是根，Esc 不做事（不退出游戏，避免误触）
	pass
