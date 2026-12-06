extends Node

## ============================================================================
## 【task-38 / `Design/25 §7-⑧`】拍**开局登场幕**的实机图（给人工验收用）
## ============================================================================
##
## 【为什么必须窗口模式】`--headless` 没有渲染器 ⇒ `get_viewport().get_texture()` 拿不到画面
##（工程里踩过这个坑，见 `preview_shot.gd` 的头注释）。本工程视口 **640×360**。
##
## 【运行】
## ```
##   & 'D:\Godot\Godot_console.exe' --path 'D:\Project\Game' res://tests/intro_shot.tscn
## ```
## 【输出】`screenshots/intro_scene_typing.png`（游侠 · 打字机进行中）
##        `screenshots/intro_scene_full.png`（游侠 · 文本全显）
##        `screenshots/intro_scene_samurai.png`（武士 · 文本全显）
##
## ⚠ 这三张图是给**人**看的（"是否幼态化" / "是否正对屏幕微微向右方侧身"——
## `Design/25 §7-⑧` 明文说这两条**不可自动判定**，⛔ 不许拿自动断言充数）。

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const OUT_TYPING := "res://screenshots/intro_scene_typing.png"
const OUT_FULL := "res://screenshots/intro_scene_full.png"
const OUT_SAMURAI := "res://screenshots/intro_scene_samurai.png"

var main: GameController

func _ready() -> void:
	main = MAIN_SCENE.instantiate()
	add_child(main)
	await _wait(2)
	_ensure_intro()
	# 打字机进行中（≈0.23 s / 30 字每秒 ⇒ 只打出一部分）
	await _wait(14)
	await _capture(OUT_TYPING)
	print("  [intro] 打字中：可见 %d / 总 %d · 立绘可见矩形 %s · 聊天框 %s"
		% [main.intro.visible_chars(), main.intro.total_chars(),
			str(main.intro.portrait_rect()), str(main.intro.chatbox_rect())])
	# 第 1 次按键 ⇒ 立即全显（不关闭）——拍"全显"的样子
	main.intro.advance()
	await _wait(3)
	await _capture(OUT_FULL)
	print("  [intro] 全显：可见 %d / 总 %d · 名字行「%s」"
		% [main.intro.visible_chars(), main.intro.total_chars(), main.intro.name_label.text])
	# 换武士 ⇒ 第二张立绘（人工验收要**逐张**过一眼）
	App.selected_character_id = "samurai"
	main.intro_force_in_tests = true
	main._start_run()
	await _wait(4)
	main.intro.advance()          # 直接全显，拍静态构图
	await _wait(3)
	await _capture(OUT_SAMURAI)
	print("  [intro] 武士：名字行「%s」· 立绘路径 %s"
		% [main.intro.name_label.text, String(main.intro.portrait.texture.resource_path)])
	get_tree().quit()

## 真实运行环境（非 `App.use_test_environment()`）里幕**自动出现**；这里兜底确认一次。
func _ensure_intro() -> void:
	if main.intro != null and main.intro.is_active():
		return
	main.intro_force_in_tests = true
	main._start_run()
	await _wait(2)

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	if err != OK:
		push_error("保存截图失败：%d（%s）" % [err, path])
	else:
		print("SAVED %s  %dx%d" % [path, image.get_width(), image.get_height()])

func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
