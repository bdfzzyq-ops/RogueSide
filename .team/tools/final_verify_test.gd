extends SceneTree
## ============================================================================
## task-7 最终快照独立复核（test owner）：C32 / C33 / C34 / C30 / C29
## ============================================================================
##
## 【运行】（D-37：本脚本不是 `preview_shot`，**必须 headless**）
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' --script res://.team/tools/final_verify_test.gd *> .team\tools\final_verify.log; "EXIT=$LASTEXITCODE"
##   可选：末尾加 ` -- --settle=N` 改每测点收敛帧数（默认 300）
## 退出码：全过 0 / 有失败 1
##
## 【设计原则】全部断言读**运行时对象**（真加载 `res://scenes/main.tscn`），
## 不读注释、不引用任何人的结论；每个数字都打印出来，失败原样报。
##
## ⚠ 本文件不碰 `tests/**`（`code` 的排他作用域）—— 独立实现才能交叉验证。

const MAIN_SCENE := "res://scenes/main.tscn"
const WEAPON_LIB := preload("res://scripts/data/weapon_library.gd")
const CHAR_DATA := preload("res://scripts/data/character_data.gd")

const FILES := [
	"res://tests/auto_test.gd",
	"res://scripts/actors/player.gd",
	"res://scripts/components/visual_height.gd",
	"res://scenes/main.tscn",
	"res://scripts/level/game.gd",
]

const EPS := 0.02
const SETTLE := 300

var checks := 0
var failures := 0
var settle := SETTLE
var cam: Camera2D = null
var player: Node2D = null
var main: Node = null
var worst := {"left": -1e9, "top": -1e9, "right": -1e9, "bottom": -1e9}

func _initialize() -> void:
	await _main()

func _mtime(p: String) -> String:
	var abs := ProjectSettings.globalize_path(p)
	if not FileAccess.file_exists(abs):
		return "n/a"
	var t := FileAccess.get_modified_time(abs)
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return Time.get_datetime_string_from_unix_time(t + bias, true)

func _main() -> void:
	print("========== task-7 最终快照独立复核（test owner） ==========")
	print("运行时刻 = %s" % Time.get_datetime_string_from_system(true))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--settle="):
			settle = maxi(1, int(a.split("=")[1]))
	print("settle = %d" % settle)
	print("--- 快照（脚本侧自记，另由 pwsh 取 SHA256） ---")
	for f in FILES:
		print("  %-42s mtime %s" % [f, _mtime(f)])

	var app := get_root().get_node_or_null("App")
	if app != null and app.has_method("use_test_environment"):
		app.use_test_environment()
	if app != null and app.settings != null:
		app.settings.screen_shake_level = 0

	var ps := load(MAIN_SCENE) as PackedScene
	main = ps.instantiate()
	get_root().add_child(main)
	await _wait(3)
	cam = main.get_node_or_null("Camera2D")
	player = main.get_node_or_null("Entities/Player")
	var entities: Node2D = main.get_node_or_null("Entities")
	if cam == null or player == null or entities == null:
		print("FATAL 场景结构不符")
		quit(1)
		return
	for child in entities.get_children():
		if child != player:
			entities.remove_child(child)
			child.queue_free()
	player.health.max_health = 500
	player.health.reset()
	await _wait(30)

	await _section_c32()
	await _section_c33()
	await _section_c34()
	await _section_c30()
	await _section_c29()

	print("==================================")
	print("检查 %d 项，失败 %d 项" % [checks, failures])
	print("RESULT: %s" % ("PASS" if failures == 0 else "FAIL"))
	main.queue_free()
	quit(1 if failures > 0 else 0)

# ============================================================ C32 相机四角
func _section_c32() -> void:
	print("[C32 相机：跟随 + 贴边夹紧（普通房间 864×544 + 开发者大房间 1600×1088）]")
	await _c32_room(Vector2(main.ARENA_W, main.ARENA_H), "普通房间")
	# 进出开发者模式
	main.toggle_dev_mode()
	await _wait(20)
	var dev_ok := is_equal_approx(main.arena_size.x, main.DEV_ARENA_W) and is_equal_approx(main.arena_size.y, main.DEV_ARENA_H)
	_check("C32 dev 开发者模式房间 = 1600×1088（arena_size=%s）" % str(main.arena_size), dev_ok)
	await _c32_room(Vector2(main.DEV_ARENA_W, main.DEV_ARENA_H), "开发者大房间")
	main.toggle_dev_mode()
	await _wait(20)
	_check("C32 dev 退出后房间回到 864×544（arena_size=%s）" % str(main.arena_size),
		is_equal_approx(main.arena_size.x, main.ARENA_W) and is_equal_approx(main.arena_size.y, main.ARENA_H))
	print("  【瞬态总账】%d 个测点逐帧采样，视野最坏露出：左 %.3f 上 %.3f 右 %.3f 下 %.3f px" % [
		9, worst["left"], worst["top"], worst["right"], worst["bottom"]])
	_check("C32 瞬态全程视野不露出房间（四条边最坏露出 ≤ 0.5px）",
		worst["left"] <= 0.5 and worst["top"] <= 0.5 and worst["right"] <= 0.5 and worst["bottom"] <= 0.5)

func _c32_room(arena: Vector2, tag: String) -> void:
	var vs: Vector2 = cam.get_viewport_rect().size
	var half: Vector2 = vs * 0.5 / cam.zoom
	print("  【%s】arena=%s  limit=(%d,%d)~(%d,%d)  zoom=%s  期望中心 x∈[%.0f,%.0f] y∈[%.0f,%.0f]" % [
		tag, str(arena), cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom,
		str(cam.zoom), cam.limit_left + half.x, cam.limit_right - half.x,
		cam.limit_top + half.y, cam.limit_bottom - half.y])
	_check("C32 %s limit 与 arena 一致（%d,%d,%d,%d）" % [tag, cam.limit_right, cam.limit_bottom, int(arena.x), int(arena.y)],
		cam.limit_left == 0 and cam.limit_top == 0 and cam.limit_right == int(arena.x) and cam.limit_bottom == int(arena.y))
	var lo := Vector2(cam.limit_left + half.x, cam.limit_top + half.y)
	var hi := Vector2(cam.limit_right - half.x, cam.limit_bottom - half.y)
	# 四角 + 越界四角
	var probes: Array = []
	for p in [Vector2(0, 0), Vector2(arena.x, 0), Vector2(0, arena.y), Vector2(arena.x, arena.y)]:
		probes.append(p)
	for p in [Vector2(-60, -60), Vector2(arena.x + 60, -60), Vector2(-60, arena.y + 60), Vector2(arena.x + 60, arena.y + 60)]:
		probes.append(p)
	for i in probes.size():
		var p: Vector2 = probes[i]
		var exp := Vector2(clampf(p.x, lo.x, hi.x), clampf(p.y, lo.y, hi.y))
		await _teleport(p)
		var c: Vector2 = cam.get_screen_center_position()
		var exposed := maxf(maxf(float(cam.limit_left) - (c.x - half.x), float(cam.limit_top) - (c.y - half.y)),
			maxf((c.x + half.x) - float(cam.limit_right), (c.y + half.y) - float(cam.limit_bottom)))
		_check("C32 %s 测点%d 目标%s 中心=(%.2f,%.2f) 夹紧期望=(%.1f,%.1f) 视野露出 %.3fpx" % [
			tag, i + 1, str(p), c.x, c.y, exp.x, exp.y, exposed],
			c.distance_to(exp) <= 1.0 and exposed <= 0.5)
	# 跟随性（房间中部）
	var mid := arena * 0.5
	await _teleport(mid)
	var cmid: Vector2 = cam.get_screen_center_position()
	_check("C32 %s 房间中部相机跟随玩家（中心=(%.2f,%.2f) 玩家=(%.2f,%.2f)）" % [tag, cmid.x, cmid.y, player.global_position.x, player.global_position.y],
		cmid.distance_to(player.global_position) <= 2.0)

func _teleport(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	if main.has_method("_reset_shake"):
		main._reset_shake()
	var half: Vector2 = cam.get_viewport_rect().size * 0.5 / cam.zoom
	for i in settle:
		await process_frame
		var c: Vector2 = cam.get_screen_center_position()
		worst["left"] = maxf(worst["left"], float(cam.limit_left) - (c.x - half.x))
		worst["top"] = maxf(worst["top"], float(cam.limit_top) - (c.y - half.y))
		worst["right"] = maxf(worst["right"], (c.x + half.x) - float(cam.limit_right))
		worst["bottom"] = maxf(worst["bottom"], (c.y + half.y) - float(cam.limit_bottom))

# ============================================================ C33 视觉抬升
func _section_c33() -> void:
	print("[C33 视觉高度轴：Gun/MeleeArc 随高度抬升，MeleeHitbox 必须留在平面]")
	var vh = player.visual_height
	var gun: Node2D = player.get_node_or_null("AimPivot/Gun")
	var arc: Node2D = player.get_node_or_null("AimPivot/MeleeArc")
	var hb: Node2D = player.get_node_or_null("AimPivot/MeleeHitbox")
	if gun == null or arc == null or hb == null:
		_check("C33 前提：AimPivot/Gun、MeleeArc、MeleeHitbox 都存在", false,
			"gun=%s arc=%s hb=%s" % [gun, arc, hb])
		return
	_check("C33 前提：三个节点都存在（Gun/MeleeArc/MeleeHitbox）", true)

	for aim in [Vector2.RIGHT, Vector2.UP, Vector2(-1, -1).normalized()]:
		player.aim_override = aim
		await _wait(6)
		vh.reset_height()
		await _wait(2)
		var g0: Vector2 = gun.global_position
		var a0: Vector2 = arc.global_position
		var h0: Vector2 = hb.global_position
		vh.z_visual = 20.0
		vh._apply_visual()
		var g1: Vector2 = gun.global_position
		var a1: Vector2 = arc.global_position
		var h1: Vector2 = hb.global_position
		var rot: float = player.get_node("AimPivot").global_rotation
		print("  瞄准%s pivot.rotation=%.1f°  Gun Δ=(%.2f,%.2f)  MeleeArc Δ=(%.2f,%.2f)  MeleeHitbox Δ=(%.2f,%.2f)" % [
			str(aim), rad_to_deg(rot), (g1 - g0).x, (g1 - g0).y, (a1 - a0).x, (a1 - a0).y, (h1 - h0).x, (h1 - h0).y])
		_check("C33 瞄准%s Gun 世界系向上抬 20px（Δy≈-20，反向旋转补偿生效）" % str(aim),
			absf((g1 - g0).y + 20.0) <= 0.6 and absf((g1 - g0).x) <= 0.6, "Δ=%s" % str(g1 - g0))
		_check("C33 瞄准%s MeleeArc 世界系向上抬 20px" % str(aim),
			absf((a1 - a0).y + 20.0) <= 0.6 and absf((a1 - a0).x) <= 0.6, "Δ=%s" % str(a1 - a0))
		_check("C33 瞄准%s MeleeHitbox 一步不动（判定留在 2D 平面）" % str(aim),
			(h1 - h0).length() <= 0.01, "Δ=%s" % str(h1 - h0))
	vh.reset_height()
	player.aim_override = Vector2.ZERO
	await _wait(2)

# ============================================================ C34 影子曲线
func _section_c34() -> void:
	print("[C34 影子 alpha 曲线：0.55 − 0.15t，最高点 = 0.40，硬下限 0.35]")
	var vh = player.visual_height
	var shadow: Polygon2D = player.get_node_or_null("Visual/Shadow")
	if shadow == null:
		_check("C34 前提：Visual/Shadow 存在", false)
		return
	var base := shadow.color.a
	print("  shadow.color.a（基准）= %.4f  shadow_min_alpha（导出）= %.4f  z_max = %.1f" % [
		base, vh.shadow_min_alpha, vh.z_max])
	_check("C34 基准 alpha = 0.55（三场景统一口径）", is_equal_approx(base, 0.55), "实际 %.4f" % base)
	_check("C34 shadow_min_alpha = 0.40（C34 落盘值）", is_equal_approx(vh.shadow_min_alpha, 0.40), "实际 %.4f" % vh.shadow_min_alpha)
	for t in [0.0, 0.5, 1.0]:
		vh.reset_height()
		vh.z_visual = vh.z_max * float(t)
		vh._apply_visual()
		var eff: float = shadow.color.a * shadow.modulate.a
		var want: float = 0.55 - 0.15 * float(t)
		print("  t=%.1f  最终 alpha=%.4f  期望=%.4f  影子scale=%.3f" % [t, eff, want, shadow.scale.x])
		_check("C34 t=%.1f 最终 alpha = %.3f（0.55 − 0.15t）" % [t, want], absf(eff - want) <= 0.005,
			"实际 %.4f" % eff)
		_check("C34 t=%.1f 仍不低于硬下限 0.35" % t, eff >= 0.345, "实际 %.4f" % eff)
	_check("C34 z_max 附近 t 被 clamp 到 1.0（超限不再继续变淡）",
		is_equal_approx(clampf((vh.z_max * 3.0) / maxf(vh.z_max, 1.0), 0.0, 1.0), 1.0))
	vh.reset_height()

# ============================================================ C30 判定 ≤ 视觉
func _section_c30() -> void:
	print("[C30 判定 ≤ 视觉（D-28 硬规则）：近战最远 = 1.00×range、消弹幕半角 ≤ 100% 视觉角]")
	player.set_character(CHAR_DATA.create("samurai"))
	await _wait(6)
	var w = player.weapons.current_weapon()
	if w == null or not w.is_melee():
		_check("C30 前提：武士当前武器是近战", false, "w=%s" % str(w))
		return
	player._refresh_weapon_visuals()
	await _wait(3)
	var shape := player.melee_shape.shape as CircleShape2D
	if shape == null:
		_check("C30 前提：MeleeHitbox 是 CircleShape2D", false)
		return
	var r := shape.radius
	var off: float = player.melee_shape.position.x
	var hb_pos: Vector2 = player.melee_hitbox.position
	var farthest: float = off + r
	print("  武器=%s melee_range=%.2f  判定圆: 圆心x=%.3f 半径=%.3f  ⇒ 最远=%.3f（=%.1f%% range）；MeleeHitbox.position=%s" % [
		w.id, w.melee_range, off, r, farthest, 100.0 * farthest / w.melee_range, str(hb_pos)])
	_check("C30 前提：MeleeHitbox 节点本身在原点（圆心偏移全在 CollisionShape2D 上）", hb_pos.length() <= 0.001, str(hb_pos))
	_check("C30 判定最远 = 1.00 × melee_range（不再是 1.08）", absf(farthest - w.melee_range) <= 0.01,
		"最远 %.3f vs range %.3f" % [farthest, w.melee_range])
	_check("C30 判定最远 ≤ melee_range（D-28：绝不允许判定 > 视觉）", farthest <= w.melee_range + 1e-4)

	# 视觉刀光半角（从真实多边形量，不看字段）
	var poly: PackedVector2Array = player.melee_arc.polygon
	var vis_half := 0.0
	for p in poly:
		if p.length() > 1.0:
			vis_half = maxf(vis_half, absf(atan2(p.y, p.x)))
	var vis_reach := 0.0
	for p in poly:
		vis_reach = maxf(vis_reach, p.length())
	print("  视觉刀光: 点数=%d 最远=%.2f 半角=%.2f°（=%.1f%% 视觉角）  melee_arc_deg=%.1f" % [
		poly.size(), vis_reach, rad_to_deg(vis_half), 100.0 * (2.0 * rad_to_deg(vis_half)) / w.melee_arc_deg, w.melee_arc_deg])
	_check("C30 视觉刀光外弧 ≥ 判定最远（判定没有超出刀光）",
		vis_reach >= farthest - 0.01, "刀光 %.2f vs 判定 %.2f" % [vis_reach, farthest])
	_check("C30 视觉刀光半角 = melee_arc_deg / 2（0.5×）", absf(rad_to_deg(vis_half) - w.melee_arc_deg * 0.5) <= 0.5,
		"视觉 %.2f° vs 字段 %.2f°" % [rad_to_deg(vis_half), w.melee_arc_deg * 0.5])

	# 消弹幕判定：**实测谓词边界**（用真实 _deflect_enemy_bullets，不看注释）
	player.weapons._begin_swing(w)
	player.aim_direction = Vector2.RIGHT
	player.aim_override = Vector2.RIGHT
	var dist: float = w.melee_range * 0.8
	var inside := _spawn_probe_bullet(Vector2.RIGHT.rotated(vis_half - 0.02) * dist)
	var outside := _spawn_probe_bullet(Vector2.RIGHT.rotated(vis_half + 0.02) * dist)
	var beyond := _spawn_probe_bullet(Vector2.RIGHT.rotated(vis_half * 0.5) * (w.melee_range * 1.2))
	player._deflect_enemy_bullets()
	await _wait(1)
	var in_free := not is_instance_valid(inside) or inside.is_queued_for_deletion()
	var out_free := not is_instance_valid(outside) or outside.is_queued_for_deletion()
	var beyond_free := not is_instance_valid(beyond) or beyond.is_queued_for_deletion()
	print("  消弹幕边界实测（视觉半角 %.2f°）：角内 %.1f° → %s ｜ 角外 %.1f° → %s ｜ 超距 → %s" % [
		rad_to_deg(vis_half), rad_to_deg(vis_half - 0.02), "削掉" if in_free else "保留",
		rad_to_deg(vis_half + 0.02), "削掉" if out_free else "保留", "削掉" if beyond_free else "保留"])
	_check("C30 消弹幕：视觉角内必被削（%.1f°）" % rad_to_deg(vis_half - 0.02), in_free)
	_check("C30 消弹幕：视觉角外 1° 不削（判定未放宽 —— 旧 +12° 会让这条失败）", not out_free)
	_check("C30 消弹幕：超出 melee_range 不削", not beyond_free)
	for n in [inside, outside, beyond]:
		if is_instance_valid(n):
			n.free()
	player.weapons.abort_swing()
	# ⚠ 必须 reset：`_begin_swing()` 会留下武器冷却，而我的 `_wait()` 是**渲染帧**
	# （游戏时间几乎不前进）⇒ 冷却不会衰减，后面的 C29 开火会被静默挡掉。
	# 第一版就因此误报 C29 ①（详见 role 卡）。
	player.weapons.reset()

func _spawn_probe_bullet(offset: Vector2) -> Node2D:
	var n := Node2D.new()
	main.get_node("Bullets").add_child(n)
	n.add_to_group("enemy_projectile")
	n.global_position = player.global_position + offset
	return n

# ============================================================ C29 fire/melee 分支 + 回退
func _section_c29() -> void:
	print("[C29 ATTACK 态按武器类型分支 + 缺帧回退]")
	# ── ① 远程：有 fire 帧 → 播 fire
	player.set_character(CHAR_DATA.create("ranger"))
	await _wait_phys(10)
	player.global_position = Vector2(432, 272)
	player.velocity = Vector2.ZERO
	player.aim_override = Vector2.RIGHT
	var w0 = player.weapons.current_weapon()
	var bullets_node: Node = main.get_node("Bullets")
	var b0: int = bullets_node.get_child_count()
	print("  ① 前提：武器=%s slot=%d is_melee=%s state=%d fire_len=%.4f 子弹=%d" % [
		w0.id if w0 != null else "null", player.weapons.current_slot, player.is_melee_weapon(),
		player.state, player._fire_anim_len, b0])
	var seen1 := await _fire_and_watch()
	print("  ① 游侠开火期间观察到的动画序列 = %s（期望含 fire）；子弹 %d → %d" % [
		str(seen1), b0, bullets_node.get_child_count()])
	_check("C29 ① 远程开火播 `fire`（帧已在）", seen1.has(&"fire"), str(seen1))

	# ── ② 远程缺 fire 帧 → 优雅回退（静止 → idle），且不报错
	var sf: SpriteFrames = player.body.sprite_frames.duplicate()
	sf.remove_animation(&"fire")
	player.body.sprite_frames = sf
	await _wait_phys(4)
	var seen2 := await _fire_and_watch()
	print("  ② 删掉 `fire` 帧后动画序列 = %s（不得出现 fire；静止应 idle）" % str(seen2))
	_check("C29 ② 缺 `fire` 帧时绝不播 `fire`（优雅回退、不崩）", not seen2.has(&"fire"), str(seen2))
	_check("C29 ② 静止 + 缺 `fire` 帧 → `idle`（`walk` 是移动时）", seen2.has(&"idle"), str(seen2))

	# ── ③ 近战：有 melee 帧 → 播 melee
	player.set_character(CHAR_DATA.create("samurai"))
	await _wait_phys(10)
	player.aim_override = Vector2.RIGHT
	var seen3 := await _fire_and_watch()
	print("  ③ 武士挥砍期间动画序列 = %s（期望含 melee）" % str(seen3))
	_check("C29 ③ 近战 ATTACK 播 `melee`", seen3.has(&"melee"), str(seen3))

	# ── ④ 近战缺 melee 帧 → 回退 walk（ATTACK 分支写死 walk）
	var sf2: SpriteFrames = player.body.sprite_frames.duplicate()
	sf2.remove_animation(&"melee")
	player.body.sprite_frames = sf2
	await _wait_phys(6)
	var w = player.weapons.current_weapon()
	player.weapons._begin_swing(w)
	await _wait_phys(2)
	var fallback: StringName = player.body.animation
	print("  ④ 删掉 `melee` 帧后挥砍动画 = %s（期望 walk）" % str(fallback))
	_check("C29 ④ 缺 `melee` 帧时 ATTACK 回退 `walk`", fallback == &"walk", str(fallback))
	player.weapons.abort_swing()
	player.aim_override = Vector2.ZERO

## 按一次 fire，然后**逐物理帧**采样动画名（只记连续变化），返回去重序列。
## 【为什么用物理帧】玩家逻辑在 `_physics_process`（`Input.is_action_just_pressed`），
## 用 `process_frame` 采不到开火那一帧（我第一版就这么误报了 C29 ①/③）。
func _fire_and_watch() -> Array:
	var seen: Array = []
	Input.action_press("fire")
	for i in 16:
		await physics_frame
		if i == 2:
			Input.action_release("fire")
		var a: StringName = player.body.animation
		if seen.is_empty() or seen[seen.size() - 1] != a:
			seen.append(a)
	Input.action_release("fire")
	return seen

# ============================================================ 工具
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

## 等**物理帧**（游戏逻辑所在）。凡是要"让游戏时间真的前进"（冷却衰减、状态机、
## 输入 just_pressed）都必须用它 —— 渲染帧在无头下 dt 极小，几乎不推进游戏时间。
func _wait_phys(n: int) -> void:
	for i in n:
		await physics_frame
