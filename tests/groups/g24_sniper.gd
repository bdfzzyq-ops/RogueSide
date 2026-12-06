extends TestBase

## ============================================================================
## 【`D-225` 用户 2026-10-21】狙击枪的两条专属规则
## ============================================================================
##
## 用户原话（2026-10-20 批次第 3 条）：
##   「玩家手持狙击枪时，辅助瞄准应当不生效，且摄像头切换为以鼠标为中心的同时
##     保证玩家仍在屏幕范围内」
##
## 两件事都做成**武器数据字段**（`WeaponData.disables_auto_aim` /
## `mouse_centered_camera`），⛔ 不在代码里写 `id == "sniper"`：
## 换皮肤、加新枪只改数据。
##
## 单独跑：
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' \
##     res://tests/auto_test.tscn -- --group=g24_sniper

const GROUP_ID := &"g24_sniper"

func run_all() -> void:
	await _test_data_flags()
	await _test_aim_assist_off()
	await _test_camera_follows_mouse()
	main._start_run()
	await _wait(3)

## ① 数据层：13 把里只有狙击枪挂这两个字段
func _test_data_flags() -> void:
	print("[D-225 ① 武器数据字段]")
	var flagged: Array[String] = []
	var mouse_cam: Array[String] = []
	for id: String in WeaponLibrary.all_ids():
		var w := WeaponLibrary.create(String(id))
		if w == null:
			continue
		if w.disables_auto_aim:
			flagged.append(String(id))
		if w.mouse_centered_camera:
			mouse_cam.append(String(id))
	_check("① 只有狙击枪关自动瞄准（实得 %s）" % str(flagged), flagged == ["sniper"])
	_check("① 只有狙击枪用鼠标居中镜头（实得 %s）" % str(mouse_cam), mouse_cam == ["sniper"])

## ② 手持狙击枪 ⇒ 瞄准方向 = 鼠标原始方向（辅助不生效）
func _test_aim_assist_off() -> void:
	print("[D-225 ② 狙击枪不吃自动瞄准]")
	main._start_run()
	await _wait(2)
	player.weapons.equip(0, WeaponLibrary.create("sniper"))
	player.weapons.select(0)
	await _wait(2)

	player.aim_override = Vector2.ZERO
	# 鼠标方向靠 aim_override 之外的真实鼠标不好造 ⇒ 直接用 override 走"原始方向"那条路
	# （`_raw_aim_direction()` 里 override 优先），再放一只敌人在正前方偏 20° 处，
	# 看辅助会不会把方向掰过去。
	player.aim_override = Vector2.RIGHT
	var e := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"),
		player.global_position + Vector2(120.0, 44.0), &"warrior_yellow")
	await _wait(3)
	player.aim_override = Vector2.RIGHT
	await _wait(2)
	var sniper_dir := player.aim_direction
	_check("② 狙击枪：方向就是原始指向（没被辅助掰弯）",
		absf(sniper_dir.angle()) < 0.02, "angle=%.3f" % sniper_dir.angle())
	_check("② 狙击枪：辅助组件也没锁敌", not player.auto_aim.has_target())

	# 对照：换成步枪（吃辅助）⇒ 同样的敌人会把方向掰过去
	player.weapons.equip(0, WeaponLibrary.create("rifle"))
	player.weapons.select(0)
	await _wait(2)
	player.aim_override = Vector2.RIGHT
	await _wait(2)
	var rifle_dir := player.aim_direction
	_check("② 对照：步枪吃辅助，方向被掰向敌人（>2°）",
		absf(rifle_dir.angle()) > deg_to_rad(2.0), "angle=%.3f" % rifle_dir.angle())

	if is_instance_valid(e):
		e.queue_free()
	await _wait(2)

## ③ 镜头：狙击枪 ⇒ 以鼠标为中心且玩家仍在屏内；换回手枪 ⇒ 镜头回到玩家
func _test_camera_follows_mouse() -> void:
	print("[D-225 ③ 狙击枪镜头跟鼠标、玩家不出屏]")
	main._start_run()
	await _wait(2)
	player.weapons.equip(0, WeaponLibrary.create("sniper"))
	player.weapons.select(0)
	await _wait(2)
	_check("③ 狙击枪 ⇒ 镜头进鼠标居中模式", main._sniper_camera_active())

	# 把玩家挪到房间中间偏左，鼠标点房间右侧 ⇒ 镜头应偏过去、但玩家仍在屏内
	player.global_position = Vector2(main.arena_size.x * 0.35, main.arena_size.y * 0.5)
	main._update_camera(0.016)
	var target := main._mouse_camera_target()
	var half := Vector2(main._view_size().x * 0.5, main._view_size().y * 0.5)
	var dx := absf(player.global_position.x - target.x)
	var dy := absf(player.global_position.y - target.y)
	_check("③ 镜头相对玩家的偏移被夹在 (半屏 − 边距) 内",
		dx <= half.x - main.SNIPER_CAM_MARGIN + 1.0 and dy <= half.y - main.SNIPER_CAM_MARGIN + 1.0,
		"dx=%.1f dy=%.1f" % [dx, dy])
	_check("③ 玩家仍在屏幕范围内（margin ≥ %.0f）" % main.SNIPER_CAM_MARGIN,
		dx <= half.x and dy <= half.y, "dx=%.1f dy=%.1f" % [dx, dy])

	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.select(0)
	await _wait(2)
	_check("③ 换回手枪 ⇒ 镜头不再跟鼠标", not main._sniper_camera_active())
