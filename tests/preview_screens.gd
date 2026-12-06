extends Node

## ============================================================================
## 菜单界面截图
## ============================================================================
##
## 【运行】必须带渲染器，不能用 --headless：
##   Godot_console.exe --path "工程目录" res://tests/preview_screens.tscn
##
## 【和 preview_shot.gd 的分工】那个拍关卡，这个拍四屏菜单。
## 分开是为了两边都能单独跑 —— 改菜单时不用等关卡那套初始化。
##
## 【输出】screenshots/ui_*.png（640×360，与游戏视口一致）

const SCREENS := [
	["main_menu", "res://scenes/main_menu.tscn"],
	["lobby", "res://scenes/lobby.tscn"],
	["settings", "res://scenes/settings_screen.tscn"],
	["settlement", "res://scenes/settlement.tscn"],
]

const OUT_DIR := "res://screenshots/"

func _ready() -> void:
	# 造一份有内容的存档，否则大厅和结算全是 0，看不出排版
	App.use_test_environment()
	App.save = SaveData.create_default()
	App.save.account_level = 7
	App.save.account_exp = 180
	App.save.premium_currency = 320
	App.save.character_levels = {"ranger": 3, "samurai": 5}
	App.save.total_runs = 12
	App.save.best_room = 6
	App.settings.auto_aim_enabled = true

	App.last_run = {
		"rooms": 5, "kills": 23, "exp": 96, "currency": 48,
		"levels_gained": 1, "account_level": 7,
	}

	for entry in SCREENS:
		await _shoot(String(entry[0]), String(entry[1]))

	await _shoot_settings_keys()

	get_tree().quit()

## 设置界面的「键位」页要单独拍 —— 它是重绑定功能的界面，不能只验证「常规」页。
func _shoot_settings_keys() -> void:
	var scene := load("res://scenes/settings_screen.tscn") as PackedScene
	var inst := scene.instantiate()
	add_child(inst)
	await _wait(2)
	inst.set("_page", 1)        # Page.KEYS
	inst.call("rebuild")
	await _wait(4)
	await _capture("settings_keys", inst)
	remove_child(inst)
	inst.queue_free()
	await _wait(2)

func _shoot(name: String, path: String) -> void:
	var scene := load(path) as PackedScene
	if scene == null:
		push_error("[preview_screens] 加载失败：%s" % path)
		return

	var inst := scene.instantiate()
	add_child(inst)
	await _wait(4)
	await _capture(name, inst)
	remove_child(inst)
	inst.queue_free()
	await _wait(2)

func _capture(name: String, _inst: Node) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var out := "%sui_%s.png" % [OUT_DIR, name]
	var err := image.save_png(out)
	if err != OK:
		push_error("保存失败：%d（%s）" % [err, out])
	else:
		print("SAVED %s  %dx%d" % [out, image.get_width(), image.get_height()])

func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
