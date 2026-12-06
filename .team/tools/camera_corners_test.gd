extends SceneTree
## ============================================================================
## C32 独立复测：相机「跟随玩家 + 贴边夹紧」四角断言
## ============================================================================
##
## 【这是什么】`test`（测试 owner）自己写、自己跑的**独立**断言脚本，刻意**不放在
## `tests/**`**（那是代码 owner 的排他写作用域），因此不受被测代码改动影响。
## 它加载**真实的** `res://scenes/main.tscn`（真跑 `game.gd::_configure_camera()` 与
## `_update_camera()`），把玩家瞬移到房间四角 / 房间外，然后读
## `Camera2D.get_screen_center_position()`，断言**相机视野在整段瞬态里四条边都不越过房间边界**。
##
## 【运行命令】（D-37：本脚本不是 `preview_shot` 场景，**必须 headless**）
##   D:\Godot\Godot_console.exe --headless --path "D:\Project\Game" --script res://.team/tools/camera_corners_test.gd
## 可选参数（放在 `--` 之后）：
##   -- --settle=N    每个测点等待的渲染帧数（默认 600；60 帧时平滑尚未收敛，见下）
## 退出码：全过 0 / 有失败 1（可直接挂 CI）。
##
## 【期望区间（推导）】
##   房间（limit）= (0,0)~(864,544)（`scenes/main.tscn` limit_* + `game.gd:721-729`）
##   视口 = 640×360（`project.godot:25-28`），zoom = 1.0（D-02）
##   ⇒ 相机中心必须落在 [half, arena − half]：
##       x ∈ [320, 544]   y ∈ [180, 364]        （边界取等号合法）
##   等价说法：视野 left ≥ 0、top ≥ 0、right ≤ 864、bottom ≤ 544。
##
## 【为什么用真实场景而不是自己 new 一个 Camera2D】
##   自己 new 只能证明 Godot 的 Camera2D 会夹紧，**证明不了本工程的 limit 配置对**。
##   本脚本的 limit 全部读自运行时节点 ⇒ `_configure_camera()` 写错会立刻暴露。
##
## 【实测的收敛时间（本脚本量出来的，`limit_smoothed = true` 下）】
##   瞬移 570px 后，60 帧时相机中心距理论夹紧值仍差 **7~14px**；600 帧时 **0.00px**。
##   ⇒ 默认 settle 取 600。⚠ 这不是缺陷，是 `limit_smoothed` 的缓动；全程不越界。
##
## ⚠ 并发事实：`scenes/main.tscn` / `scripts/level/game.gd` 在本脚本编写期间正被
##   `code` 修改（`limit_smoothed = true`）—— 脚本每次跑都打印 mtime，
##   **数字只对那次快照成立**（`AGENTS.md` §7）。

const MAIN_SCENE := "res://scenes/main.tscn"

## 房间尺寸（limit 的右/下边界）
const ARENA_W := 864.0
const ARENA_H := 544.0

## 规格原话的四角（`BOARD.md` C32：把玩家移到房间四角）
const CORNERS := [
	Vector2(0.0, 0.0),
	Vector2(ARENA_W, 0.0),
	Vector2(0.0, ARENA_H),
	Vector2(ARENA_W, ARENA_H),
]
## 越过四角（房间外）—— 更强的"夹紧"证据：相机**绝不跟着跑出房间**
const OUTSIDE_PROBES := [
	Vector2(-50.0, -50.0),
	Vector2(ARENA_W + 50.0, -50.0),
	Vector2(-50.0, ARENA_H + 50.0),
	Vector2(ARENA_W + 50.0, ARENA_H + 50.0),
]
## 不贴边时的靶点，用来证明"相机确实在跟随玩家"（不是被 limit 钉死）
const CENTER_PROBE := Vector2(432.0, 272.0)

const SETTLE_FRAMES := 600
const EPS := 0.5
const FOLLOW_TOL := 2.0

var checks := 0
var failures := 0
var settle_frames := SETTLE_FRAMES
var cam: Camera2D = null
var half := Vector2.ZERO
## 瞬态里量到的最坏"露出房间"量（正数 = 露出）
var worst := {"left": -1e9, "top": -1e9, "right": -1e9, "bottom": -1e9}

func _initialize() -> void:
	# 无头环境下在 `_initialize()` 里 await 信号是安全的：主循环会继续推进
	await _main()

func _mtime(p: String) -> String:
	var abs := ProjectSettings.globalize_path(p)
	if not FileAccess.file_exists(abs):
		return "n/a"
	var t := FileAccess.get_modified_time(abs)
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return "%s (unix %d)" % [Time.get_datetime_string_from_unix_time(t + bias, true), t]

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--settle="):
			settle_frames = maxi(1, int(a.split("=")[1]))

func _main() -> void:
	print("========== C32 四角断言（独立脚本，test owner） ==========")
	print("main.tscn mtime = %s" % _mtime("res://scenes/main.tscn"))
	print("game.gd   mtime = %s" % _mtime("res://scripts/level/game.gd"))
	print("运行时刻       = %s" % Time.get_datetime_string_from_system(true))
	_parse_args()
	print("settle_frames = %d（`-- --settle=N` 可覆盖）" % settle_frames)

	var app := get_root().get_node_or_null("App")
	if app != null and app.has_method("use_test_environment"):
		app.use_test_environment()
		print("App.use_test_environment() 已调用（不污染真实存档/设置）")

	var ps := load(MAIN_SCENE) as PackedScene
	if ps == null:
		print("FATAL 无法加载 %s" % MAIN_SCENE)
		quit(1)
		return
	var main: Node = ps.instantiate()
	get_root().add_child(main)
	await _wait(3)

	cam = main.get_node_or_null("Camera2D")
	var player: Node2D = main.get_node_or_null("Entities/Player")
	var entities: Node2D = main.get_node_or_null("Entities")
	if cam == null or player == null or entities == null:
		print("FATAL 场景结构不符（cam=%s player=%s entities=%s）" % [cam, player, entities])
		quit(1)
		return

	# 清场：只留玩家。否则敌人会把玩家打死/击退，污染"相机目标 = 玩家"这一前提。
	for child in entities.get_children():
		if child != player:
			entities.remove_child(child)
			child.queue_free()

	# 血量拉高 + 关掉镜头震动档（offset ≡ 0），把断言聚焦在 **limit 夹紧** 本身
	player.health.max_health = 500
	player.health.reset()
	var settings = app.settings if app != null else null
	if settings != null:
		settings.screen_shake_level = 0

	await _wait(30)

	# ---------------------------------------------------------------- 配置事实
	var vs: Vector2 = cam.get_viewport_rect().size
	var zoom: Vector2 = cam.zoom
	half = vs * 0.5 / zoom
	print("视口=%s  zoom=%s  limit=(%d,%d)~(%d,%d)" % [
		str(vs), str(zoom), cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom])
	print("position_smoothing_enabled=%s  speed=%.1f  limit_smoothed=%s  offset=%s" % [
		str(cam.position_smoothing_enabled), cam.position_smoothing_speed,
		str(cam.limit_smoothed), str(cam.offset)])
	print("⇒ 相机中心必须落在 x∈[%.1f, %.1f]、y∈[%.1f, %.1f]（limit 两侧各留半个视口）" % [
		cam.limit_left + half.x, cam.limit_right - half.x,
		cam.limit_top + half.y, cam.limit_bottom - half.y])
	print("   参考（非断言）：C32 建议 limit_smoothed = true；当前 = %s" % str(cam.limit_smoothed))

	_check("① limit = (0,0)~(864,544)", cam.limit_left == 0 and cam.limit_top == 0
		and cam.limit_right == int(ARENA_W) and cam.limit_bottom == int(ARENA_H),
		"实际 %d,%d,%d,%d" % [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom])
	_check("② zoom 恒为 Vector2(1,1)（D-02）", zoom == Vector2.ONE, "实际 %s" % str(zoom))
	_check("③ 视口 = 640×360（project.godot:25-28）", vs == Vector2(640, 360), "实际 %s" % str(vs))
	_check("④ Camera2D 是当前相机", get_root().get_viewport().get_camera_2d() == cam,
		"实际 %s" % str(get_root().get_viewport().get_camera_2d()))
	_check("⑤ 断言前提：机位平滑已开启（否则测不到真实贴边行为）",
		cam.position_smoothing_enabled == true, "实际 %s" % str(cam.position_smoothing_enabled))

	var lo := Vector2(cam.limit_left + half.x, cam.limit_top + half.y)
	var hi := Vector2(cam.limit_right - half.x, cam.limit_bottom - half.y)

	# ---------------------------------------------------------------- 四角（规格原话）
	print("[四角 (0,0)/(864,0)/(0,544)/(864,544) · 末态与瞬态都不得露出房间]")
	for i in CORNERS.size():
		var p: Vector2 = CORNERS[i]
		var exp := Vector2(clampf(p.x, lo.x, hi.x), clampf(p.y, lo.y, hi.y))
		await _teleport(player, p)
		var c: Vector2 = cam.get_screen_center_position()
		var actual: Vector2 = player.global_position
		print("  角%d 目标=(%.1f,%.1f) 玩家实际=(%.1f,%.1f) 相机中心=(%.2f,%.2f) 相机节点=(%.2f,%.2f) 夹紧期望=(%.1f,%.1f)" % [
			i + 1, p.x, p.y, actual.x, actual.y, c.x, c.y,
			cam.global_position.x, cam.global_position.y, exp.x, exp.y])
		_edge_checks("角%d" % (i + 1), c, cam)
		_check("角%d 相机中心 = 夹紧期望值（容差 %.1fpx）" % [i + 1, FOLLOW_TOL],
			c.distance_to(exp) <= FOLLOW_TOL, "实际 %s 期望 %s 差 %.2fpx" % [str(c), str(exp), c.distance_to(exp)])

	# ---------------------------------------------------------------- 房间外（更强）
	print("[越出四角 · 相机绝不跟出房间]")
	for i in OUTSIDE_PROBES.size():
		var p: Vector2 = OUTSIDE_PROBES[i]
		var exp := Vector2(clampf(p.x, lo.x, hi.x), clampf(p.y, lo.y, hi.y))
		await _teleport(player, p)
		var c: Vector2 = cam.get_screen_center_position()
		print("  外%d 目标=(%.1f,%.1f) 相机中心=(%.2f,%.2f) 相机节点=(%.2f,%.2f) 夹紧期望=(%.1f,%.1f)" % [
			i + 1, p.x, p.y, c.x, c.y, cam.global_position.x, cam.global_position.y, exp.x, exp.y])
		_edge_checks("外%d" % (i + 1), c, cam)
		_check("外%d 相机中心 = 夹紧期望值（容差 %.1fpx）" % [i + 1, FOLLOW_TOL],
			c.distance_to(exp) <= FOLLOW_TOL, "实际 %s 期望 %s 差 %.2fpx" % [str(c), str(exp), c.distance_to(exp)])

	# ---------------------------------------------------------------- 跟随性
	print("[不贴边 · 相机必须跟随玩家（不是被 limit 钉死）]")
	await _teleport(player, CENTER_PROBE)
	var c_mid: Vector2 = cam.get_screen_center_position()
	var actual_mid: Vector2 = player.global_position
	print("  玩家(%.1f,%.1f) 相机中心=(%.2f,%.2f) 相机节点=(%.2f,%.2f)" % [
		actual_mid.x, actual_mid.y, c_mid.x, c_mid.y, cam.global_position.x, cam.global_position.y])
	_check("⑩ 房间中部相机中心 = 玩家位置（容差 %.1fpx）" % FOLLOW_TOL,
		c_mid.distance_to(actual_mid) <= FOLLOW_TOL, "差 %.2fpx" % c_mid.distance_to(actual_mid))
	_check("⑪ 中部不属于被夹紧情形（中心严格在区间内部）",
		c_mid.x > lo.x + FOLLOW_TOL and c_mid.x < hi.x - FOLLOW_TOL
		and c_mid.y > lo.y + FOLLOW_TOL and c_mid.y < hi.y - FOLLOW_TOL,
		"中心=%s 区间=[%s, %s]" % [str(c_mid), str(lo), str(hi)])

	# ---------------------------------------------------------------- 瞬态总账
	print("[瞬态总账 · 全部 %d 个测点、每帧采样，视野最坏露出的像素数]" % (CORNERS.size() + OUTSIDE_PROBES.size() + 1))
	print("  最坏 左露出=%.3f  上露出=%.3f  右露出=%.3f  下露出=%.3f" % [
		worst["left"], worst["top"], worst["right"], worst["bottom"]])
	_check("⑫ 瞬态里视野左边界从未越过 limit_left", worst["left"] <= EPS, "最坏 %.3fpx" % worst["left"])
	_check("⑬ 瞬态里视野上边界从未越过 limit_top", worst["top"] <= EPS, "最坏 %.3fpx" % worst["top"])
	_check("⑭ 瞬态里视野右边界从未越过 limit_right", worst["right"] <= EPS, "最坏 %.3fpx" % worst["right"])
	_check("⑮ 瞬态里视野下边界从未越过 limit_bottom", worst["bottom"] <= EPS, "最坏 %.3fpx" % worst["bottom"])

	# ---------------------------------------------------------------- 汇总
	print("==================================")
	print("检查 %d 项，失败 %d 项" % [checks, failures])
	print("RESULT: %s" % ("PASS" if failures == 0 else "FAIL"))
	main.queue_free()
	quit(1 if failures > 0 else 0)


## 瞬移玩家，然后**逐帧采样**相机视野是否越界（只记最坏值），最后返回。
func _teleport(player: Node2D, pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	for i in settle_frames:
		await process_frame
		var c: Vector2 = cam.get_screen_center_position()
		worst["left"] = maxf(worst["left"], float(cam.limit_left) - (c.x - half.x))
		worst["top"] = maxf(worst["top"], float(cam.limit_top) - (c.y - half.y))
		worst["right"] = maxf(worst["right"], (c.x + half.x) - float(cam.limit_right))
		worst["bottom"] = maxf(worst["bottom"], (c.y + half.y) - float(cam.limit_bottom))


func _edge_checks(tag: String, c: Vector2, c2: Camera2D) -> void:
	var l := c.x - half.x
	var r := c.x + half.x
	var t := c.y - half.y
	var b := c.y + half.y
	_check("%s 视野左边 %.2f ≥ limit_left %d" % [tag, l, c2.limit_left], l >= float(c2.limit_left) - EPS)
	_check("%s 视野右边 %.2f ≤ limit_right %d" % [tag, r, c2.limit_right], r <= float(c2.limit_right) + EPS)
	_check("%s 视野上边 %.2f ≥ limit_top %d" % [tag, t, c2.limit_top], t >= float(c2.limit_top) - EPS)
	_check("%s 视野下边 %.2f ≤ limit_bottom %d" % [tag, b, c2.limit_bottom], b <= float(c2.limit_bottom) + EPS)
	_check("%s 相机中心落在期望区间内" % tag,
		c.x >= c2.limit_left + half.x - EPS and c.x <= c2.limit_right - half.x + EPS
		and c.y >= c2.limit_top + half.y - EPS and c.y <= c2.limit_bottom - half.y + EPS,
		"中心=%s" % str(c))


func _check(label: String, ok: bool, extra: String = "") -> void:
	checks += 1
	if ok:
		print("  PASS  %s" % label)
	else:
		failures += 1
		print("  FAIL  %s   %s" % [label, extra])


func _wait(n: int) -> void:
	for i in n:
		await process_frame
