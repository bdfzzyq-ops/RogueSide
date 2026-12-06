extends Node

## ============================================================================
## 【task-13 / code2】窗口模式截图取证：普通房 8 方向贴图哥布林 + 商店界面
## ============================================================================
##
## 【运行】**必须带渲染器的窗口模式**，⛔ 不能用 `--headless`
##（`D-37` 实测：`--headless` 会卡死在 `RenderingServer.frame_post_draw`）：
##   & 'D:\Godot\Godot_console.exe' --path 'D:\Project\Game' res://tests/preview_code2_shot.tscn
##
## 【为什么不改 `preview_shot.gd`】那是别的任务留下的取证链（22 张图）；
## 本脚本只拍 `task-13` 要的两张，互不干扰。
##
## 【输出】screenshots/goblin_normal_room_20261010.png      —— 普通房**首波**战斗
##        screenshots/goblin_normal_room_wave2_20261010.png —— **第二波刷出**（`task-6` 波次化）
##        screenshots/shop_screen_20261010.png             —— 商店界面（`task-46` 第三片欠账）
## 尺寸 = 视口 640×360（与游戏一致）。`screenshots/` 里有 `.gdignore`，Godot 不导入该目录。
##
## 【证据怎么读】每只敌人都会打印 `variant_id` + 方向层贴图 `resource_path` +
## `Visual/Body`（回退动画）是否可见 —— 图 + 数一起留档，避免"看着像 8 方向"的误判。

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")

const OUT_ROOM_FIRST := "res://screenshots/goblin_normal_room_20261010.png"
const OUT_ROOM_WAVE2 := "res://screenshots/goblin_normal_room_wave2_20261010.png"
const OUT_SHOP := "res://screenshots/shop_screen_20261010.png"
## 【task-23 验收】运行时**序列图**：证明"这几帧真的会播、不是停在第一帧"
##（用户原话「敌人和玩家现在攻击没有抬手动画」⇒ 这是那条指令的最终画面证据）
const OUT_ENEMY_WINDUP := "res://screenshots/windup_enemy_attack_6frames_20261010.png"
const OUT_PLAYER_WINDUP := "res://screenshots/windup_player_fire_20261010.png"
## 【task-28 验收】入场序列图：**从墙外黑暗 → 渐显 → 跃过墙 → 落入房**（用户那条指令的画面证据）
## 【`task-42` 后重拍】`ENTRY_LAUNCH_V0` **224 → 380**（`z_max` 28 → 96）⇒ 滞空 **498 → 844 ms**、解析峰值 **80.2 px**
##（旧值 27.9 px **< `WALL` = 64** ⇒ 旧观感是"**穿墙横着飘进来**"；新值 **> 64** ⇒ **真跳过去**）⇒ 机位必须**加高**才装得下弧顶。
const OUT_ENTRY_SEQ := "res://screenshots/entry_sequence_20261010.png"
## 【`task-42` 验收】⭐ **上抛高度对比条**：同一只敌人、同一位置，用 **4 种攻击**各打一次 ⇒
## 4 行 × 6 格（每行一种攻击），**固定裁切 + 一条水平基线** ⇒ 一眼看出"不同攻击上抛不同"。
const OUT_LAUNCH_COMPARE := "res://screenshots/launch_height_compare_20261011.png"
## 【`task-56` 验收】⭐ **大厅（选人界面）**：两张角色卡都要在画面里 ⇒ `screenshots/lobby_portraits.png`。
## 卡片的立绘由 `task-54`（`code`）接好（`lobby.gd::_add_card_portrait()`：节点名 `Portrait`、`alpha 0.55`、
## 卡内**按比例缩放居中**）⇒ 我**只读**它的两个公开助手 `card_portrait()` / `card_portrait_rect()`，⛔ 不改 `scripts/**`。
## ⚠ 本图**不进** `SHOT_PATHS`：它**本来就该有立绘色**（与登场幕三张同理 —— 指纹集只覆盖"游戏内截图"）。
const OUT_LOBBY := "res://screenshots/lobby_portraits.png"
const LOBBY_SCENE: PackedScene = preload("res://scenes/lobby.tscn")
## 【`task-38` 常驻自检】本轮产出的**全部**图 —— 收尾时逐张扫"登场幕指纹"（见 `_intro_fingerprint()`）
const SHOT_PATHS: Array[String] = [
	OUT_ROOM_FIRST, OUT_ROOM_WAVE2, OUT_SHOP,
	OUT_ENEMY_WINDUP, OUT_PLAYER_WINDUP, OUT_ENTRY_SEQ, OUT_LAUNCH_COMPARE,
]
const MELEE_SCENE: PackedScene = preload("res://scenes/enemy_melee.tscn")
## 序列图单格边长：敌人本体 48×48（`CELL_ENEMY` 收紧一点，6 格里的姿势更好认）；
## 玩家那格要装下 36px 本体 + 伸出去的枪 ⇒ 给 `CELL_PLAYER`。
const CELL_ENEMY := 64
const CELL_PLAYER := 96
## 入场序列图：落点贴在右墙附近（最近墙 = `+X` ⇒ 起点在 `x = 928 > 864`），
## **固定机位**裁一块**含墙带与房间边界**的世界矩形（不跟人裁 —— 那样看不出"从房外来"）。
const ENTRY_LANDING := Vector2(700.0, 300.0)
## 【`task-42` 后加高】旧矩形 `y 252..348`（96 高）只够装下 27.9 px 的旧弧顶；
## 新弧顶 **80.2 px** ⇒ 脚点最低到 `300 − 80 = 220`、精灵头顶再上 ~36 px ⇒ 必须覆盖到 `y ≈ 176`。
## ⇒ `y 176..352`（176 高），**墙顶**（`WALL = 64` ⇒ 世界 `y = 236`）与**弧顶**（screen 上方）同框可比。
const ENTRY_CROP := Rect2(600.0, 176.0, 264.0, 176.0)
## 连拍哪些帧（1 帧 ≈ 16.7 ms；新滞空 **844 ms ≈ 50.7 帧**）⇒ 取 `0/12/25(≈弧顶)/33/45/52(落地)`
const ENTRY_SHOT_FRAMES: Array[int] = [0, 12, 25, 33, 45, 52]

## 【`task-42` 验收】上抛对比：4 种攻击 = **真实武器 id** +（长枪用**真实 `secondary_fire` 输入**切挥劈）。
## 理论峰值 = `50 × p²`（`v_eff = 300 p`、`h = v²/(2g)`、`g = 900`）⇒ 15.1 / 28.1 / 50.0 / 69.6 px。
const LAUNCH_CASES: Array = [
	["dagger", 0.55, false, "匕首", 15.1],
	["sword", 0.75, false, "长剑", 28.1],
	["katana", 1.00, false, "刀", 50.0],
	["spear", 1.18, true, "长枪·挥劈", 69.6],
]
const LAUNCH_CELL := Vector2i(96, 128)          # 单格（宽×高）；4 行 × 6 格
const LAUNCH_SHOTS := 6
const LAUNCH_ENEMY_DX := 34.0                   # 敌人固定在玩家右侧这个距离（4 次都同一位置）
const LAUNCH_BASELINE_FROM_BOTTOM := 20         # 基线画在格底往上 20 px（= 敌人脚点）
const LAUNCH_MAX_FRAMES := 70                   # 单次攻击的连拍上限（含抬手 + 滞空 + 落地）
## 墙高（**单一来源** = `game.gd:37`）；用来判"弧顶有没有真的越过墙顶"（旧观感 bug 的判据）
const WALL_H := GameController.WALL

## 拍**第 3 房**（`room_index = 2`）：波数 3 × 每波 3 = 整房 9 只 ⇒ 首波同屏就有 3 只，
## 且编成里近战 / 远程都有（`ranged = floor(9 × 0.4) = 3`）⇒ 一张图能同时交代
## "波次化"与"8 方向贴图"两件事。第 1 房（2×2=4 只）首波只有 2 只近战、射手在第二波。
const ROOM_INDEX := 2

var main: GameController
var player: PlayerController
## 【`task-45` 通用教训 · **图片层**自检】"`z` 有值、但**可见的那一层**没动"就是那次 bug 的本质
##（`Body` 被方向层互斥隐藏，而抬升只写给 `Body`）。⇒ 凡 `z > 0` 的帧，**可见层位移必须 > 0.5 × z**。
var lift_check_ok := true
var lift_check_worst := 99.0            # 最小的 位移/z 比值（越接近 1 越好）
var lift_check_frames := 0
## 【`task-59`】大厅逐卡硬判据（两张不同 / alpha 1.0 / 立绘完整在卡内 / 与文字零相交 / 两卡在屏内）
var lobby_check_ok := true

## 当前**可见**视觉层：`DirSprite` 优先（方向层 ON 时的真实外观），否则 `Body`。
func _visible_layer(e: EnemyBase) -> Node2D:
	var dir := e.get_node_or_null("Visual/DirSprite") as Node2D
	if dir != null and dir.visible:
		return dir
	return e.get_node_or_null("Visual/Body") as Node2D

## 起跳/入场**前**记录算基准（`position.y`；`VisualHeight` 是把 `-z` 加到这一层上）
func _visual_base(e: EnemyBase) -> float:
	var n := _visible_layer(e)
	return n.position.y if n != null else 0.0

## 可见层的**向上位移** + 判据检查（`z>0.5` 才判，避免贴地噪声）
func _lift_probe(e: EnemyBase, base_y: float, tag: String) -> Dictionary:
	var n := _visible_layer(e)
	var z := e.visual_height.z_visual
	var disp := (base_y - n.position.y) if n != null else 0.0
	var ratio := disp / z if z > 0.001 else 0.0
	if z > 0.5:
		lift_check_frames += 1
		if ratio < lift_check_worst:
			lift_check_worst = ratio
		if not (disp > 0.5 * z):
			lift_check_ok = false
			print("      ❌ [可见层位移] %s：z=%.2f 但可见层(%s)只抬了 %.2f px ⇒ **z 有值、画面没动**"
				% [tag, z, n.name if n != null else "无", disp])
	return {"node": n.name if n != null else "无", "z": z, "disp": disp, "ratio": ratio}

func _ready() -> void:
	main = MAIN_SCENE.instantiate()
	add_child(main)
	await _wait(30)
	# 【task-38】开局登场幕（`Design/25`）在**真实运行环境**里会自动出现（本脚本**没**调
	#   `App.use_test_environment()` ⇒ `App.test_mode == false` ⇒ `GameController.should_show_intro()` 为真），
	#   而幕会**盖住左半屏 + 冻结玩家 + 吃掉所有输入**（含 ESC/F12/B/F）⇒ 截图会拍到幕、输入驱动的用例失效。
	# ⇒ 预览脚本**整体关掉它**（`intro_enabled = false` 让后面 3 处 `_start_run()` 不再弹幕；
	#   `close()` 关掉启动时**已经弹出**的那一次 —— 它关闭时会顺手把被推迟的 `_build_room()` 接上）。
	# ⚠ 若将来要**拍幕本身**：别用 `intro_enabled = false`，改用 `main.intro_force_in_tests = true` 再 `_start_run()`。
	main.intro_enabled = false
	if main.intro != null and main.intro.is_active():
		main.intro.close()
		await _wait(4)
	player = main.get_node("Entities/Player")
	await _shoot_normal_room()
	await _shoot_shop()
	await _shoot_enemy_windup()
	await _shoot_player_windup()
	await _shoot_entry_sequence()
	await _shoot_launch_compare()
	await _diag_dir_layer_lift()
	await _shoot_lobby_portraits()
	# 【`task-38` 常驻自检】三条一起：① 查"幕此刻不活跃"；② 逐图扫"幕指纹"；
	# ③【`task-45` 新增 · **图片层**】"`z` 有值但**可见层没动**" = 那次 bug 的本质 ⇒ 凡 z>0.5 的帧，
	#    可见层位移必须 > 0.5×z（`_lift_probe()` 逐帧判；入场 + 4 行上抛 + A/B 回归自检全在内）
	var intro_ok := main.intro == null or not main.intro.is_active()
	print("  [幕自检] 直接判据：`main.intro.is_active()` = %s（要求 false）"
		% str(main.intro != null and main.intro.is_active()))
	var fp_ok := _intro_fingerprint(SHOT_PATHS)
	print("  [可见层自检] 判了 %d 帧（z>0.5）｜ 最小 位移/z = %.3f（要求 > 0.5）｜ %s"
		% [lift_check_frames, lift_check_worst, ("✅ 通过" if lift_check_ok else "❌ 有帧 z 有值但可见层没动")])
	print("  [大厅自检] 逐卡硬判据（两卡不同 / alpha 1.0 / 立绘完整在卡内 / 与文字零相交 / 两卡在屏内）｜ %s"
		% ("✅ 通过" if lobby_check_ok else "❌ 有不过"))
	if intro_ok and fp_ok and lift_check_ok and lobby_check_ok:
		print("[自检] ✅ 全通过：%d 张图无登场幕 + 可见层位移正常 + 大厅判据全过" % SHOT_PATHS.size())
		get_tree().quit()
	else:
		printerr("[自检] ❌ 失败：intro_active_ok=%s ｜ fingerprint_ok=%s ｜ visible_layer_ok=%s ｜ lobby_ok=%s ⇒ **退出码 1**"
			% [str(intro_ok), str(fp_ok), str(lift_check_ok), str(lobby_check_ok)])
		get_tree().quit(1)

# ---------------------------------------------------------------- ① 普通房战斗
## 【两段，刻意不拍同一个房间的第二波】第 3 房的第二波会刷出 **法师**
##（`mage_yellow` + `cast` 帧表）—— 那一版曾经**挂死 7 分钟**（见 `.team/roles/code2.md` 的挂死记录）
## ⇒ 第二波改在**第 1 房**拍（第二波 = 射手 + 战士，避开法师）。
func _shoot_normal_room() -> void:
	# ── 段 1：第 3 房首波（3 只同屏：2 近战 + 1 射手；HUD 显示「第 1 / 3 波」）──
	main._start_run()
	await _wait(6)
	main.room_index = ROOM_INDEX
	main._build_room()
	await _wait(10)
	print("[code2] 普通房：room_index=%d（第 %d 房）· 波数=%d · enemies_alive=%d · wave_enemies_alive=%d"
		% [main.room_index, main.room_index + 1, main._room_waves.size(),
			main.enemies_alive, main.wave_enemies_alive])
	var wave1 := _enemies()
	_dump_enemies("第 3 房首波", wave1)
	await _stage_fight(wave1)
	await _capture(OUT_ROOM_FIRST)

	# ── 段 2：第 1 房 → 清空首波 → 第二波刷出 ──
	main.room_index = 0
	main._build_room()
	await _wait(10)
	print("[code2] 第 1 房：波数=%d · enemies_alive=%d · wave_enemies_alive=%d"
		% [main._room_waves.size(), main.enemies_alive, main.wave_enemies_alive])
	var before := _enemies().size()
	for e in _enemies():
		e.health.take_damage(999, Vector2.ZERO, false)
	var spawned := await _wait_for_next_wave(300)
	var wave2 := _enemies()
	print("[code2] 第二波：清空 %d 只 → 等到了吗=%s → 场上 %d 只（enemies_alive=%d · wave_enemies_alive=%d）"
		% [before, str(spawned), wave2.size(), main.enemies_alive, main.wave_enemies_alive])
	if spawned and not wave2.is_empty():
		_dump_enemies("第 1 房第二波", wave2)
		await _stage_fight(wave2)
		await _capture(OUT_ROOM_WAVE2)
	else:
		push_warning("[code2] 没等到第二波（超时）⇒ 本张图缺失")

# ---------------------------------------------------------------- ② 商店界面
func _shoot_shop() -> void:
	main.close_shop()
	main.resume_game()
	main._start_run()
	await _wait(10)
	for e in _enemies():
		e.health.take_damage(9999, Vector2.ZERO, false)
	await _wait(20)
	# 休息层：无战斗（`enter_shop_room()` 会把 `enemies_alive` 清 0 并生成 3 格货架）
	main.enter_shop_room()
	main.run_gold = 320
	# ⚠【拍图时序，不是产品 bug】`enter_shop_room()` 弹的 HUD 消息（"休息层：商人…"，2.0s）
	# 在 `tree.paused` 期间**不再淡出** ⇒ 开界面前必须等它自然放完，否则会**冻在商店界面上面**
	#（与 `preview_shot.gd::_shoot_inventory()` 同一条坑）。120 物理帧 = 2s。
	await _wait(130)
	main.open_shop()
	await _wait(10)
	print("[code2] 商店界面：paused=%s · 界面实例=%s · 货架=%d 格（`SHELF_SLOTS`=%d）· run_gold=%d"
		% [str(get_tree().paused), str(main.shop_screen != null), main.shop_stock.size(),
			ShopLibrary.SHELF_SLOTS, main.run_gold])
	for s in main.shop_stock:
		print("   · 货架 %s：价格=%d 已售=%s"
			% [str(s.get("id", "?")), int(s.get("price", -1)), str(bool(s.get("sold", false)))])
	await _capture(OUT_SHOP)
	main.close_shop()
	await _wait(4)

# ---------------------------------------------------------------- 工具
## 场上**还活着**的敌人（正在播死亡 tween / 已排队释放的不算）
func _enemies() -> Array[EnemyBase]:
	var out: Array[EnemyBase] = []
	for child in main.get_node("Entities").get_children():
		if not (child is EnemyBase):
			continue
		var e := child as EnemyBase
		if e.is_queued_for_deletion() or e.health == null or e.health.current_health <= 0.0:
			continue
		out.append(e)
	return out

## 把玩家挪到"最近的这一对敌人"中间偏下，并把瞄准方向对准它们的中点
##（截图环境没有真实鼠标 ⇒ 用 `aim_override` 这个既有口子，与 `preview_shot.gd` 同款）
func _stage_fight(list: Array[EnemyBase]) -> void:
	if list.is_empty():
		return
	var a := list[0]
	var b := a
	var best := INF
	for e in list:
		if e == a:
			continue
		var d := e.global_position.distance_to(a.global_position)
		if d < best:
			best = d
			b = e
	var mid := (a.global_position + b.global_position) * 0.5
	var want := mid + Vector2(-96.0, 44.0)
	want.x = clampf(want.x, 80.0, main.arena_size.x - 80.0)
	want.y = clampf(want.y, 80.0, main.arena_size.y - 80.0)
	player.global_position = want
	player.velocity = Vector2.ZERO
	player.aim_override = (mid - want).normalized()
	var camera: Camera2D = main.get_node("Camera2D")
	camera.reset_smoothing()
	# ⚠⚠【挂死根因，别再踩】拍照期间玩家**必须不死**：`_on_player_died()` 会 `App.goto_settlement()`
	# **切场景** ⇒ 本预览脚本的根节点（当前场景）被释放 ⇒ `await get_tree().physics_frame`
	# 在 **null tree** 上抛错、协程中断、`get_tree().quit()` 永远不执行 ⇒ **进程挂着窗口不退出**
	#（2026-10-10 连挂两次，日志尾部就是 `Parameter "data.tree" is null`）。
	# ⇒ 先把上限抬到 999 挨打；**拍照前再还原成 6**（图是给用户看的，HUD 不能印 999）。
	player.health.max_health = 999.0
	player.health.reset()
	main.hud.update_hud(player.health, player.current_weapon(), main.room_index + 1,
		main.enemies_alive)
	# 让敌人追过来聚拢、相机稳定（不主动开枪：手枪 6 点伤害会直接打死首波里的怪，反而拍不到）
	await _wait(120)
	player.health.max_health = 6.0
	player.health.reset()
	main.hud.update_hud(player.health, player.current_weapon(), main.room_index + 1,
		main.enemies_alive)
	await _wait(2)
	_dump_screen(list, "构图")

func _dump_enemies(tag: String, list: Array[EnemyBase]) -> void:
	print("[code2] %s：%d 只" % [tag, list.size()])
	for e in list:
		var dir_tex := "（无方向层）"
		var dir_vis := false
		if e._dir_sprite != null and e._dir_sprite.texture != null:
			dir_tex = e._dir_sprite.texture.resource_path
			dir_vis = e._dir_sprite.visible
		print("   · node=%s variant=%s scene=%s 位置=(%.0f, %.0f) 方向层可见=%s 回退Body可见=%s 贴图=%s"
			% [e.name, str(e.variant_id), e.scene_file_path, e.global_position.x,
				e.global_position.y, str(dir_vis), str(e.body.visible), dir_tex])

## 等下一波：判据是 `wave_enemies_alive > 0`（新一波生成时它会被重置为该波数量）
func _wait_for_next_wave(max_frames: int) -> bool:
	for i in max_frames:
		await get_tree().physics_frame
		if main.wave_enemies_alive > 0 and not _enemies().is_empty():
			await _wait(4)
			return true
	return false

## 打印**屏幕坐标**：图上到底能看见几只，靠这个数说话（不靠"我印象里看到了"）
func _dump_screen(list: Array[EnemyBase], tag: String) -> void:
	var xform := get_viewport().get_canvas_transform()
	var vp := get_viewport().get_visible_rect().size
	var inside := 0
	for e in list:
		var sp := xform * e.global_position
		var ok := sp.x >= 0.0 and sp.x <= vp.x and sp.y >= 0.0 and sp.y <= vp.y
		if ok:
			inside += 1
		print("   · [%s] %s 屏幕=(%.0f, %.0f) 在视口内=%s" % [tag, str(e.variant_id), sp.x, sp.y, str(ok)])
	print("   · [%s] 视口内可见 = %d / %d（视口 %.0f×%.0f，玩家屏幕=%s）"
		% [tag, inside, list.size(), vp.x, vp.y,
			str(xform * player.global_position)])

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	if err != OK:
		push_error("保存截图失败：%d（%s）" % [err, path])
	else:
		print("SAVED %s  %dx%d" % [path, image.get_width(), image.get_height()])

# ---------------------------------------------------------------- ② 运行时序列图：敌人抬手
## 【task-23 验收画面】敌人 `attack` 的 **6 帧**（`Design/21 §1.5` 的 6 帧/方向）逐帧连拍成一横条。
## 关键证据 = **`_dir_sprite.frame` 真的在变**（改前它只在换表时写 0、之后永不推进 ⇒ 永远停在第 0 帧）。
## 触发走**游戏内真实状态机入口** `EnemyBase._enter_attack()`（不是自己去写 `_dir_sprite.frame`）。
func _shoot_enemy_windup() -> void:
	main.close_shop()
	main.resume_game()
	main._start_run()
	await _wait(8)
	_free_enemies()
	await _place_at(Vector2(300.0, 300.0))
	# 连拍期间玩家会被这只怪打 ⇒ 血量抬高（否则死亡触发 `App.goto_settlement()` 切场景 ⇒ 脚本挂死）
	player.health.max_health = 999.0
	player.health.reset()

	var e := MELEE_SCENE.instantiate() as EnemyBase
	e.variant_id = &"warrior_yellow"
	main.get_node("Entities").add_child(e)
	e.global_position = player.global_position + Vector2(84.0, -6.0)
	e.require_line_of_sight = false
	await _wait(10)

	var cells: Array[Image] = []
	var seen: Array[int] = []
	var waited := 0
	var idle := 0
	# ⚠ 连拍期间**把玩家藏起来**：这张图的主题是"敌人抬手 6 帧"，玩家站在旁边会挤进每一格、
	# 让 6 个姿势更难认（纯拍图手法，不改任何玩法/可见性状态——拍完立刻还原）。
	player.visible = false
	e._enter_attack()
	while waited < 600 and cells.size() < 6:
		waited += 1
		await _wait(1)
		if not is_instance_valid(e) or e._dir_sprite == null:
			break
		var act := e.current_dir_action()
		if act != e.attack_action_name():
			idle += 1
			# 攻击窗口播完了还不够 6 帧 ⇒ 从真实状态机入口再起一次（同一部件的同一条路）
			if idle > 20 and cells.size() < 6:
				e._enter_attack()
				idle = 0
			continue
		idle = 0
		var fr := e._dir_sprite.frame
		if seen.has(fr):
			continue
		seen.append(fr)
		var img := await _grab()
		cells.append(_crop_around(e.global_position, CELL_ENEMY, img))
		print("   · [敌人抬手] 第 %d 帧 frame=%d/%d action=%s variant=%s 贴图=%s"
			% [cells.size(), fr, e._dir_sprite.hframes, str(act), str(e.variant_id),
				e._dir_sprite.texture.resource_path if e._dir_sprite.texture != null else "?"])
	print("[code2] 敌人抬手序列：实测帧序列 = %s（等了 %d 帧）" % [str(seen), waited])
	player.visible = true
	_save_strip(cells, OUT_ENEMY_WINDUP, CELL_ENEMY)
	player.health.max_health = 6.0
	player.health.reset()
	e.queue_free()
	await _wait(4)

# ---------------------------------------------------------------- ② 运行时序列图：玩家开火抬手
## 连拍玩家 `fire` 的**抬手 → 出膛**：同时打印 `is_winding_up()` 与弹匣数 ⇒ 能看出
## "**先抬手、后出弹**"（抬手期一帧都不出膛）。玩家血量同样抬高防死亡切场景。
func _shoot_player_windup() -> void:
	_free_enemies()
	await _place_at(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	player.aim_override = Vector2.RIGHT
	player.health.max_health = 999.0
	player.health.reset()
	await _wait(8)
	for b in _bullets():
		b.queue_free()
	await _wait(3)

	var cells: Array[Image] = []
	Input.action_press("fire")
	for i in 8:
		await _wait(1)
		var img := await _grab()
		cells.append(_crop_around(player.global_position, CELL_PLAYER, img))
		var tex := "?"
		if player.anim_sprite != null and player.anim_sprite.texture != null:
			tex = player.anim_sprite.texture.resource_path
		print("   · [玩家开火] 第 %d 帧 winding=%s 弹匣=%d 动画帧=%d/%d 贴图=%s"
			% [i + 1, str(player.weapons.is_winding_up()),
				player.weapons.current_ammo_of_current(),
				player.anim_sprite.frame if player.anim_sprite != null else -1,
				player.anim_sprite.hframes if player.anim_sprite != null else -1, tex])
	Input.action_release("fire")
	await _wait(2)
	_save_strip(cells, OUT_PLAYER_WINDUP, CELL_PLAYER)
	player.health.max_health = 6.0
	player.health.reset()

# ---------------------------------------------------------------- ③ 入场序列图（`task-28` / `Design/24`）
## 【用户原话】「怪物刷新时是直接凭空出现在房间里的……应当让敌人从房间之外的黑暗中逐渐显现
## 再跳进房间里边」⇒ 这张图就是那句指令的验收画面：**一只敌人从墙外 → 渐显 → 跃过墙 → 落进房**。
##
## 【机位为什么固定在落点而不是跟着敌人裁】跟着敌人裁每格都"人在正中"，**看不出"从房外来"**；
## 固定裁一块**含墙带 + 房间边界**的世界矩形，才能一眼看出"它从画面右侧的黑暗里进来"。
## 相机贴右边界（玩家 x ≥ 544 ⇒ 视野 `[224, 864]`）⇒ 房间边界 864 正好在画面最右、右侧就是黑暗。
func _shoot_entry_sequence() -> void:
	main.close_shop()
	main.resume_game()
	main._start_run()
	await _wait(6)
	_free_enemies()
	# 玩家 x = 560 ≥ 544 ⇒ 相机夹到右边界，视野 = [224, 864]
	await _place_at(Vector2(560.0, 300.0))
	player.health.max_health = 999.0
	player.health.reset()
	await _wait(6)

	var e := MELEE_SCENE.instantiate() as EnemyBase
	# 【`task-45` 已修】用**真实外观**（方向层 ON）—— 修前 `Body` 被互斥隐藏、抬升画在隐藏节点上，
	#   图里敌人"贴地飞"；`visual_height.register_visual_node()` 落地后**两层都抬** ⇒ 现在可见层会真抬。
	e.variant_id = &"warrior_yellow"
	main.get_node("Entities").add_child(e)
	e.global_position = ENTRY_LANDING
	e.require_line_of_sight = false
	await _wait(10)                      # 等方向层建立（它是懒创建）+ 相机稳定
	# ⚠ 上面这 10 帧里 AI 会让它自己走一小段 ⇒ **先把落点钉回去**，再按**真实落点**算起点偏移
	#（游戏里 `_spawn_enemy()` 就是这么算的：`entry_offset_for(实际落点, arena)`）
	e.global_position = ENTRY_LANDING
	e.velocity = Vector2.ZERO
	await _wait(1)

	var off := EnemyBase.entry_offset_for(e.global_position, main.arena_size)
	var xform := get_viewport().get_canvas_transform()
	var screen_rect := xform * ENTRY_CROP
	var vp := get_viewport().get_visible_rect().size
	screen_rect.position.x = clampf(screen_rect.position.x, 0.0,
		maxf(vp.x - screen_rect.size.x, 0.0))
	screen_rect.position.y = clampf(screen_rect.position.y, 0.0,
		maxf(vp.y - screen_rect.size.y, 0.0))
	var cell := Vector2i(int(screen_rect.size.x), int(screen_rect.size.y))

	print("[code2] 入场序列：落点=%s · 起点偏移=%s · 起点视觉位置=%s · 房间=%.0f×%.0f"
		% [str(ENTRY_LANDING), str(off), str(ENTRY_LANDING + off), main.arena_size.x, main.arena_size.y])
	var base_y := _visual_base(e)                       # 【task-45】可见层基准（起跳前）
	var vis_layer := _visible_layer(e)
	print("[code2] 入场可见层 = %s（`Body.visible=%s`）" % [
		vis_layer.name if vis_layer != null else "无",
		str((e.get_node_or_null("Visual/Body") as Node2D).visible if e.get_node_or_null("Visual/Body") != null else null)])
	e.begin_entry(off, 0.0)
	var cells: Array[Image] = []
	var frame := 0
	var apex_z := 0.0
	var apex_frame := -1
	var apex_disp := 0.0
	while frame <= 54:
		if ENTRY_SHOT_FRAMES.has(frame):
			var img := await _grab()
			cells.append(img.get_region(Rect2i(screen_rect.position, cell)))
			var vis := e.global_position + e.entry_visual_offset()
			var probe := _lift_probe(e, base_y, "入场 f%d" % frame)
			if e.visual_height.z_visual > apex_z:
				apex_disp = probe["disp"]
			print("   · [入场 f=%02d] elapsed=%s alpha=%.3f z=%.2f ｜ **可见层(%s)抬了 %.2f px**（比 %.2f）｜ 视觉在房外=%s"
				% [frame, ("—" if e.entry_elapsed() < 0.0 else "%.0fms" % (e.entry_elapsed() * 1000.0)),
					e.visual.modulate.a, e.visual_height.z_visual, probe["node"], probe["disp"],
					probe["ratio"], str(_outside_room(vis))])
		if e.visual_height.z_visual > apex_z:
			apex_z = e.visual_height.z_visual
			apex_frame = frame
		frame += 1
		await _wait(1)
	_save_strip_rect(cells, OUT_ENTRY_SEQ, cell)
	# 【`task-42` 真正的验收点】弧顶 vs 墙顶：`WALL = 64`（`game.gd:37`）—— 旧弧顶 27.9 **< 64** = "穿墙横飘"，
	# 新弧顶必须 **> 64** 才算"真的跳过去"。解析值 = `380² / 1800 = 80.2`（`enemy_base.gd` 的注释）。
	print("[code2] ⭐入场弧顶实测：z_max=%.2f（@f=%d）· **可见层位移=%.2f px** · 墙高 WALL=%.0f ⇒ 越过墙顶 %.1f px ⇒ %s"
		% [apex_z, apex_frame, apex_disp, WALL_H, apex_z - WALL_H,
			("真跳过去 ✅" if apex_z > WALL_H else "仍读成穿墙 ❌")])
	print("[code2] 入场序列拍完：%d 格（%d×%d）· 滞空时长=%.0f ms（解析 %.0f ms）· 落地后 entry_active=%s"
		% [cells.size(), cell.x, cell.y, e.entry_flight_time() * 1000.0,
			2.0 * EnemyBase.ENTRY_LAUNCH_V0 / 900.0 * 1000.0, str(e.in_entry())])
	e.queue_free()
	player.health.max_health = 6.0
	player.health.reset()
	await _wait(4)

## ============================================================================
## ④ 上抛高度对比条（`task-42` 验收 · 用户「不同攻击上抛应当不同」的直接画面证据）
## ============================================================================
## **同一只敌人（同 variant）、同一位置**，用 **4 种攻击**各打一次 ⇒ 4 行 × 6 格（每行一种攻击）。
## **固定裁切 + 一条水平基线（= 敌人脚点）** ⇒ 高度差一眼可见；行内每格取"从离地到落地"的等分帧（含**实测峰值帧**）。
## ⛔ **真实链路**：真实武器（`WeaponLibrary.create`）+ 真实输入（`fire` / 长枪挥劈用 `secondary_fire`）+
##    真实 `VisualHeight` 组件 —— **只读 `z_visual`，⛔ 不自己设 `z`**。
## ⚠ 每帧**重算** `canvas_transform`（而不是开拍前算一次）：武器有 `shake` ⇒ 若用固定屏幕矩形，
##    抖动会让"脚点"在格内上下漂 ⇒ 用逐帧变换把**世界矩形**钉死，抖动被抵消 ⇒ 4 行的高度才可比。
func _shoot_launch_compare() -> void:
	main.close_shop()
	main.resume_game()
	main._start_run()
	await _wait(6)
	_free_enemies()
	player.set_character(CharacterData.create("ranger"))
	player.aim_override = Vector2.RIGHT
	player.health.max_health = 999.0
	player.health.reset()
	await _place_at(Vector2(320.0, 300.0))
	await _wait(8)

	var vp := get_viewport().get_visible_rect().size
	var rows: Array = []
	var labels: Array[String] = []
	var any_bad := false
	for case in LAUNCH_CASES:
		var wid: String = case[0]
		var p: float = case[1]
		var sec: bool = case[2]
		var label: String = case[3]
		var theory: float = case[4]
		labels.append(label)

		# 同一只敌人、同一位置、同一初始状态（每次新建 ⇒ 四次之间互不影响）
		var e := MELEE_SCENE.instantiate() as EnemyBase
		# 【`task-45` 已修】用**真实外观**（方向层 ON）—— 修前可见层不抬、只能靠回退 `Body` 才拍得出高度
		e.variant_id = &"warrior_yellow"
		main.get_node("Entities").add_child(e)
		e.health.max_health = 999.0
		e.health.reset()
		var ground := Vector2(320.0 + LAUNCH_ENEMY_DX, 300.0)
		await _wait(8)                      # 等方向层/视觉高度组件就绪
		e.global_position = ground
		e.velocity = Vector2.ZERO
		await _wait(2)

		# 真实武器（`dagger` / `sword` / `katana` / `spear`）
		player.weapons.equip(0, WeaponLibrary.create(wid))
		player.weapons.current_slot = 0
		player.weapons.reset()
		await _wait(4)

		# 世界矩形：以敌人**脚点**为基准，4 行/4 次都用**同一个**（格底往上 20 px = 脚点）
		var world := Rect2(ground.x - LAUNCH_CELL.x * 0.5,
			ground.y - (LAUNCH_CELL.y - LAUNCH_BASELINE_FROM_BOTTOM),
			float(LAUNCH_CELL.x), float(LAUNCH_CELL.y))

		# 打：真实输入。长枪的**挥劈** = 真实 `secondary_fire`（`player.gd` 读它决定次要模式）
		if sec:
			Input.action_press("secondary_fire")
		Input.action_press("fire")
		await _wait(2)
		Input.action_release("fire")
		if sec:
			Input.action_release("secondary_fire")

		var base_y := _visual_base(e)                # 【task-45】可见层基准（起跳前）
		var vis_layer := _visible_layer(e)
		var zs: Array[float] = []
		var disps: Array[float] = []
		var imgs: Array[Image] = []
		for i in LAUNCH_MAX_FRAMES:
			await _wait(1)
			zs.append(e.visual_height.z_visual)
			disps.append(_lift_probe(e, base_y, "%s i%d" % [label, i])["disp"])
			var sr := get_viewport().get_canvas_transform() * world   # ⚠ 逐帧重算（抵消 shake）
			sr.position.x = clampf(sr.position.x, 0.0, maxf(vp.x - sr.size.x, 0.0))
			sr.position.y = clampf(sr.position.y, 0.0, maxf(vp.y - sr.size.y, 0.0))
			var img := await _grab()
			imgs.append(img.get_region(Rect2i(sr.position, Vector2i(int(sr.size.x), int(sr.size.y)))))
			if i > 8 and zs[i] <= 0.0 and zs[i - 1] <= 0.0 and zs[i - 2] <= 0.0:
				break

		# 离地窗口 + 实测峰值（**读**出来的，不是算的）
		var first := -1
		var last := -1
		var peak := 0.0
		var peak_i := -1
		for i in zs.size():
			if zs[i] > 0.0:
				if first < 0:
					first = i
				last = i
				if zs[i] > peak:
					peak = zs[i]
					peak_i = i
		var picks: Array[int] = []
		if first >= 0:
			for k in LAUNCH_SHOTS:
				picks.append(int(round(lerpf(float(first), float(last), float(k) / float(LAUNCH_SHOTS - 1)))))
			var near := 0
			var nd := 99999
			for k in picks.size():                      # 把**实测峰值帧**塞进这一行（替换最近的一格）
				if absi(picks[k] - peak_i) < nd:
					nd = absi(picks[k] - peak_i)
					near = k
			picks[near] = peak_i
			picks.sort()
		else:
			any_bad = true
			for k in LAUNCH_SHOTS:
				picks.append(mini(k * 4, imgs.size() - 1))

		var row: Array[Image] = []
		var ztxt: Array[String] = []
		var dtxt: Array[String] = []
		for k in picks:
			row.append(imgs[k])
			ztxt.append("%.1f" % zs[k])
			dtxt.append("%.1f" % disps[k])
		rows.append(row)
		var peak_disp := disps[peak_i] if peak_i >= 0 else 0.0
		print("   · [上抛 %-10s] p=%.2f 理论=%.1f px ｜ **实测峰值 z=%.1f px / 可见层(%s)位移=%.1f px**（比 %.2f）｜ 峰值帧 f=%d ｜ 滞空 %d 帧 ｜ %s"
			% [label, p, theory, peak, vis_layer.name if vis_layer != null else "无", peak_disp,
				(peak_disp / peak if peak > 0.001 else 0.0), peak_i, maxi(last - first + 1, 0),
				("命中 ✅" if first >= 0 else "**没打中 ❌**")])
		print("        每格 z=[%s] ／ 可见层位移=[%s]" % [", ".join(ztxt), ", ".join(dtxt)])
		if first < 0:
			print("      ⚠ 这一行没命中 ⇒ 上抛没发生（图会误导）；请检查站位/射程，不要读这一行的高度")
		e.queue_free()
		await _wait(4)

	# 合成 4 行 × 6 格 + 每行一条基线（`Palette.HIT_WHITE`，⛔ 用游戏调色板色、不用立绘专有色）
	var strip := Image.create_empty(LAUNCH_CELL.x * LAUNCH_SHOTS, LAUNCH_CELL.y * rows.size(),
		false, Image.FORMAT_RGBA8)
	for rr in rows.size():
		var row: Array = rows[rr]
		for i in row.size():
			var c := (row[i] as Image).duplicate() as Image
			c.convert(Image.FORMAT_RGBA8)
			strip.blit_rect(c, Rect2i(0, 0, LAUNCH_CELL.x, LAUNCH_CELL.y),
				Vector2i(i * LAUNCH_CELL.x, rr * LAUNCH_CELL.y))
		strip.fill_rect(Rect2i(0, rr * LAUNCH_CELL.y + (LAUNCH_CELL.y - LAUNCH_BASELINE_FROM_BOTTOM),
			strip.get_width(), 2), Palette.HIT_WHITE)
		if rr > 0:
			strip.fill_rect(Rect2i(0, rr * LAUNCH_CELL.y, strip.get_width(), 1), Palette.BG)
	var err := strip.save_png(OUT_LAUNCH_COMPARE)
	print("[code2] 上抛对比条：%d 行 × %d 格（%d×%d）· save err=%d ⇒ %s"
		% [rows.size(), LAUNCH_SHOTS, strip.get_width(), strip.get_height(), err, OUT_LAUNCH_COMPARE])
	print("[code2] 行序（自上而下）= %s ｜ 基线 = 敌人脚点 ｜ %s"
		% [", ".join(labels), ("⚠ 有行未命中" if any_bad else "4 行全部命中 ✅")])
	player.health.max_health = 6.0
	player.health.reset()
	await _wait(4)

## ============================================================================
## 【临时诊断】方向层敌人上抛**画不出来**？ A/B：同一场景、同一个 `visual_height.launch(300)`
## ============================================================================
## A = `variant_id` 有值（方向层 ON = 游戏里正常外观）｜ B = `variant_id = &""`（回退 `Body`）。
## 若两者 `z_visual` 相同、而**只有 B 在画面上抬起** ⇒ 证明"抬升画在了被隐藏的 `Body` 上"。
## ⛔ 只回答"画没画出来"；验收图另拍（真实攻击）。`--script` 模式**不行**（autoload `App` 不注册 ⇒ `game.gd` 编译失败）。
func _diag_dir_layer_lift() -> void:
	_free_enemies()
	await _place_at(Vector2(320.0, 300.0))
	player.set_character(CharacterData.create("ranger"))
	player.health.max_health = 999.0
	player.health.reset()
	await _wait(10)
	var a := MELEE_SCENE.instantiate() as EnemyBase
	a.variant_id = &"warrior_yellow"           # A：方向层 ON
	var b := MELEE_SCENE.instantiate() as EnemyBase
	b.variant_id = &""                         # B：方向层 OFF（Body 可见）
	main.get_node("Entities").add_child(a)
	main.get_node("Entities").add_child(b)
	await _wait(2)
	a.global_position = player.global_position + Vector2(80.0, 0.0)
	b.global_position = player.global_position + Vector2(170.0, 0.0)
	await _wait(12)
	a.global_position = player.global_position + Vector2(80.0, 0.0)
	b.global_position = player.global_position + Vector2(170.0, 0.0)
	a.velocity = Vector2.ZERO
	b.velocity = Vector2.ZERO
	a.set_physics_process(false)               # 冻结 AI（不影响 `VisualHeight` 自己的 `_process`）
	b.set_physics_process(false)
	await _wait(4)
	var body_a := a.get_node_or_null("Visual/Body") as Node2D
	var dir_a := a.get_node_or_null("Visual/DirSprite") as Sprite2D
	print("[回归自检·方向层抬升] 起跳前：A(Body).visible=%s ｜ A 有 DirSprite=%s DirSprite.visible=%s ｜ A 可见层=%s"
		% [str(body_a.visible if body_a != null else null), str(dir_a != null),
			str(dir_a.visible if dir_a != null else null),
			_visible_layer(a).name if _visible_layer(a) != null else "无"])
	var base_a := _visual_base(a)
	var base_b := _visual_base(b)
	a.visual_height.launch(300.0)              # 同一个公开 API、同一个值（受击链路调的就是它）
	b.visual_height.launch(300.0)
	var best_z := -1.0
	var best_img: Image = null
	var best_frame := -1
	var z_b := 0.0
	var disp_a := 0.0
	var disp_b := 0.0
	for i in 45:
		await _wait(1)
		var img := await _grab()
		if a.visual_height.z_visual > best_z:
			best_z = a.visual_height.z_visual
			z_b = b.visual_height.z_visual
			disp_a = base_a - (_visible_layer(a).position.y if _visible_layer(a) != null else 0.0)
			disp_b = base_b - (_visible_layer(b).position.y if _visible_layer(b) != null else 0.0)
			best_img = img
			best_frame = i
	var err := -1
	if best_img != null:
		err = best_img.save_png("res://screenshots/_diag_dir_lift.png")
	print("[回归自检·方向层抬升] 弧顶帧 f=%d：z 相同=%.2f/%.2f ｜ **可见层位移 A(方向层ON)=%.1f px ｜ B(回退Body)=%.1f px**（修好后**两者都应 ≈ z**）｜ save err=%d"
		% [best_frame, best_z, z_b, disp_a, disp_b, err])
	var ok_a := disp_a > 0.5 * best_z
	var ok_b := disp_b > 0.5 * best_z
	if not (ok_a and ok_b):
		lift_check_ok = false
	print("[回归自检·方向层抬升] %s（A 位移/z=%.2f ｜ B 位移/z=%.2f）"
		% [("✅ 两层都在抬、可见层真动" if ok_a and ok_b else "❌ 仍有层没抬"),
			(disp_a / best_z if best_z > 0.001 else 0.0), (disp_b / best_z if best_z > 0.001 else 0.0)])
	a.queue_free()
	b.queue_free()
	await _wait(4)

func _outside_room(pos: Vector2) -> bool:
	var a := main.arena_size
	return pos.x < 0.0 or pos.x > a.x or pos.y < 0.0 or pos.y > a.y

# ============================================================================
# ⑤ 大厅（选人界面）立绘图（`task-56` · 用户裁决 A 的"角色卡"那一半）
# ============================================================================
## ⭐ **两张角色卡都要在画面里**（`CARD_W 260 × 2 + GAP 20 = 540 ≤ 640` ⇒ 居中后两卡都在视口内 ⇒ 整屏截即可）。
## 独立验证口径（⛔ 不替 `task-54` 遮）：
##   ① **场景侧**：逐卡打印 `card_portrait(card).texture.resource_path`（**两张必须不同**）+ `card_portrait_rect()`（卡内绘制矩形，必须不越界）；
##   ② **图像侧**（跑完另用 Python 做）：把每张卡那块的**亮度**与两张立绘 PNG（缩放到同一矩形）各算一次相关 ⇒
##      期望"**自己 vs 自己**"明显高于"自己 vs 另一张"（若两卡都用了同一张图，这个 2×2 矩阵会立刻露馅）。
func _shoot_lobby_portraits() -> void:
	var lobby := LOBBY_SCENE.instantiate()
	# ⚠ 真实游戏里大厅是**独立场景**（背后为空）；叠在运行中的游戏上时房间会从透明处透出来。
	# ⚠⚠ 只 `main.visible = false` **不够**：HUD 是 `CanvasLayer`（**不是** `CanvasItem` 的子级）⇒
	#   父节点隐藏**传不到它**（实测第一版图里混进了血条 999/999、12/12、手炮 1/2、WASD 提示条）。
	# ⇒ **同期把所有 `CanvasLayer` 也临时隐藏**（⛔ 不碰大厅的代码/状态），拍完全部恢复。
	var game_was_visible := main.visible
	main.visible = false
	var hidden_layers: Array[CanvasLayer] = []
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var cl := n as CanvasLayer
		if cl != null and cl.visible:
			cl.visible = false
			hidden_layers.append(cl)
	# ⚠⚠ 还有**第三个坑（`task-59` 实测抓到）**：`MenuScreen` 是**纯 `Control`**，而 `Control` 画在**默认 canvas**
	#   上 ⇒ **会被游戏里那个 `Camera2D` 的变换带偏**（实测整屏 UI 位移 ~120px ⇒ 卡片顶部被裁出画面！
	#   而场景坐标系里卡矩形明明是 `(50,78,260,150)` ⇒ **场景自述与截图像素矛盾**）。
	#   真实游戏里大厅是**独立场景**（没有相机）⇒ 这里把大厅放进**临时 `CanvasLayer`**，
	#   `CanvasLayer` **不受 `Camera2D` 影响** ⇒ 截出来的就是**真屏幕坐标**（与实测矩形一一对应）。
	var shot_layer := CanvasLayer.new()
	shot_layer.name = "LobbyShotLayer"
	shot_layer.layer = 100
	add_child(shot_layer)
	shot_layer.add_child(lobby)              # `MenuScreen._ready()` 会 `set_anchors_preset(FULL_RECT)` + `_build()`
	await _wait(10)
	# 【取景】⛔ 不假设 —— **实测**大厅 Control 的矩形与视口（上次"卡顶被裁"就是没核这个）
	var vp := get_viewport().get_visible_rect()
	print("[大厅·取景] 视口=%s ｜ 大厅 Control pos=%s size=%s ｜ 取景矩形 = 整屏 %s"
		% [str(vp), str(lobby.position), str(lobby.size), str(Rect2(Vector2.ZERO, vp.size))])
	var cards: Array[Control] = []
	_collect_cards(lobby, cards)
	print("[大厅] 找到 %d 张角色卡（`CharacterData.all_ids()` = %s）"
		% [cards.size(), str(CharacterData.all_ids())])
	lobby_check_ok = _lobby_checks(lobby, cards, vp, "① 正拍") and lobby_check_ok
	var img := await _grab()
	var err := img.save_png(OUT_LOBBY)
	print("[大厅] 保存 err=%d ⇒ %s（%d×%d ＝ 取景矩形 %s）"
		% [err, OUT_LOBBY, img.get_width(), img.get_height(), str(Rect2(0, 0, img.get_width(), img.get_height()))])
	# ── ⚠ 两条**负向**（立绘撑到与文字重叠 / alpha 调回 0.55）已在 `task-59` 取证轮跑过并**撤掉**
	#    （结论：两条判据都**红** ⇒ 有鉴别力；⛔ 临时代码不留在脚本里）。
	shot_layer.queue_free()                  # 连同大厅一起释放（`lobby` 是它的子节点）
	main.visible = game_was_visible
	for cl in hidden_layers:
		cl.visible = true
	await _wait(4)

## 【`task-59`】逐卡硬判据（正拍与负向共用；任一不满足 ⇒ false ⇒ 收尾自检红 / 退出码 1）
## ① 立绘 `resource_path` **两张必须不同** ② `modulate.a` **必须 1.0** ③ 绘制矩形**完全在卡内** + 长宽比 == 320/360
## ④ 卡内**每个非立绘 Control** 与立绘绘制矩形的**相交面积必须 = 0** ⑤ 两张卡**完全在屏幕内**
func _lobby_checks(lobby: Node, cards: Array[Control], vp: Rect2, tag: String) -> bool:
	var ok := true
	var vpr := Rect2(Vector2.ZERO, vp.size)
	var paths: Array[String] = []
	for c in cards:
		var pic: TextureRect = lobby.call("card_portrait", c)
		var prect: Rect2 = lobby.call("card_portrait_rect", c)
		var card_rect := Rect2(c.global_position, c.size)
		var in_screen := vpr.encloses(card_rect)
		var path := "—"
		var alpha_ok := false
		if pic != null and pic.texture != null:
			path = pic.texture.resource_path
			paths.append(path)
			alpha_ok = is_equal_approx(pic.modulate.a, 1.0)
		var ar_ok := absf(prect.size.x / maxf(prect.size.y, 0.001) - 320.0 / 360.0) < 0.01
		var inside := Rect2(Vector2.ZERO, c.size).encloses(prect)
		var others: Array[Control] = []
		_collect_controls_except(c, pic, others)
		var bad: Array[String] = []
		var allr: Array[String] = []
		for o in others:
			var r := Rect2(o.global_position - c.global_position, o.size)
			allr.append("%s%s%s" % [o.name, "" if o is Label else "(容器)", "=" + str(r)])
			if r.intersects(prect) and r.intersection(prect).get_area() > 0.01:
				bad.append("%s=%s" % [o.name, str(r)])
		if not (in_screen and alpha_ok and ar_ok and inside and bad.is_empty()):
			ok = false
		print("   · [%s] 卡「%s」卡矩形=%s 完全在屏内=%s ｜ 立绘=%s alpha=%.2f 绘制矩形=%s 长宽比=%.5f 完全在卡内=%s"
			% [tag, c.name, str(card_rect), str(in_screen), path,
				(pic.modulate.a if pic != null else -1.0), str(prect),
				prect.size.x / maxf(prect.size.y, 0.001), str(inside)])
		print("       非立绘节点 %d 个矩形：%s" % [others.size(), " ｜ ".join(allr)])
		print("       与立绘相交>0 的 = %s" % ("无 ✅（相交面积全 0）" if bad.is_empty() else str(bad)))
	var distinct := {}
	for p in paths:
		distinct[p] = true
	var distinct_ok := paths.size() == cards.size() and distinct.size() == paths.size()
	if not distinct_ok:
		ok = false
	print("   · [%s] 两张卡贴图**互不相同** = %s（去重 %d / 卡 %d）｜ 逐卡路径=%s ⇒ 本组判据 %s"
		% [tag, str(distinct_ok), distinct.size(), paths.size(), str(paths), ("✅ 全过" if ok else "❌ 有不过")])
	return ok

## 收集卡内**除立绘外**的全部 Control（文字 / 容器 / 状态标记）——用于"零相交"判据
func _collect_controls_except(n: Node, exclude: Node, out: Array[Control]) -> void:
	for ch in n.get_children():
		if ch == exclude:
			continue
		if ch is Control:
			out.append(ch as Control)
		_collect_controls_except(ch, exclude, out)

## 递归找"含 `Portrait` 子节点的 Control"= 角色卡（⛔ 不依赖节点命名细节，也不查 `scripts/**` 的私有成员）
func _collect_cards(n: Node, out: Array[Control]) -> void:
	if n is Control and n.get_node_or_null("Portrait") != null:
		out.append(n as Control)
	for c in n.get_children():
		_collect_cards(c, out)

# ---------------------------------------------------------------- 序列图工具
## 场上子弹（`Bullets` 容器的子节点）。预览脚本 `extends Node` ⇒ 没有 `test_base.gd` 的 `_bullets()`
func _bullets() -> Array[Node2D]:
	var out: Array[Node2D] = []
	var container := main.get_node_or_null("Bullets")
	if container == null:
		return out
	for child in container.get_children():
		if child is Node2D:
			out.append(child as Node2D)
	return out

func _free_enemies() -> void:
	for child in main.get_node("Entities").get_children():
		if child is EnemyBase:
			main.get_node("Entities").remove_child(child)
			child.queue_free()
	main.enemies_alive = 0
	main.wave_enemies_alive = 0
	main._room_waves = []

func _place_at(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	player.aim_override = Vector2.RIGHT
	var camera: Camera2D = main.get_node("Camera2D")
	camera.reset_smoothing()
	await _wait(6)

func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()

## 以 `world` 的**屏幕位置**为中心裁 `size×size`（越界自动夹到画面内）
func _crop_around(world: Vector2, size: int, img: Image) -> Image:
	var sp := get_viewport().get_canvas_transform() * world
	var x := clampi(int(sp.x) - size / 2, 0, maxi(img.get_width() - size, 0))
	var y := clampi(int(sp.y) - size / 2, 0, maxi(img.get_height() - size, 0))
	return img.get_region(Rect2i(x, y, size, size))

## 把 N 张切片横向拼成一张（正方形格 `cell_size × cell_size`）
func _save_strip(cells: Array[Image], path: String, cell_size: int) -> void:
	_save_strip_rect(cells, path, Vector2i(cell_size, cell_size))

## 把 N 张切片横向拼成一张（任意格尺寸；入场序列图用 264×96 这种宽格）
func _save_strip_rect(cells: Array[Image], path: String, cell: Vector2i) -> void:
	if cells.is_empty():
		push_warning("[code2] 序列图没有帧 ⇒ 未产出：%s" % path)
		return
	var strip := Image.create_empty(cell.x * cells.size(), cell.y, false, Image.FORMAT_RGBA8)
	for i in cells.size():
		# ⚠ 视口截图的格式**不一定是 RGBA8** ⇒ 直接 `blit_rect()` 会报
		# `Condition "format != p_src->format" is true`（实测：图会是全空白的 307 字节）
		# ⇒ **先 `duplicate()` 再 `convert(RGBA8)`**，两边格式必须一致。
		var c := cells[i].duplicate() as Image
		c.convert(Image.FORMAT_RGBA8)
		strip.blit_rect(c, Rect2i(0, 0, cell.x, cell.y), Vector2i(cell.x * i, 0))
	var err := strip.save_png(path)
	if err != OK:
		push_error("序列图保存失败：%d（%s）" % [err, path])
	else:
		print("SAVED(序列图 %d 帧) %s  %dx%d" % [cells.size(), path,
			strip.get_width(), strip.get_height()])

## ============================================================================
## 【`task-38` **常驻自检**】拍完的图里**不许出现"登场幕"的指纹**（每次重拍都跑，不靠人眼）
## ============================================================================
## 判据（**代理指纹**，不是"幕存在"本身）：幕会画 320×360 立绘 ⇒
## **立绘专有色** = `Palette.PORTRAIT_PALETTE` 里**键名以 `PORTRAIT_` 开头**的那 **15** 条
##（= 不在游戏内 42 色内的那批；另外 20 条是复用游戏语义色，游戏素材本来就会用 ⇒ 不能当指纹）。
## ⇒ 命中的像素数必须为 **0**；>0 ⇒ 说明幕被拍进来了（或幕没关掉）。
## ⚠ 它是**代理** ⇒ 与"直接查 `main.intro.is_active()`"两条一起用（见 `_ready()` 末尾）。
## ⚠ 逐**字节**比（`0xRRGGBB` 整数键）⇒ 不受浮点表示影响。
func _intro_fingerprint(paths: Array) -> bool:
	var only := {}
	for k in Palette.PORTRAIT_PALETTE.keys():
		if String(k).begins_with("PORTRAIT_"):
			only[_rgb8_key(Palette.PORTRAIT_PALETTE[k])] = String(k)
	var total := 0
	for p in paths:
		var path := String(p)
		var img := Image.load_from_file(path)
		if img == null:
			printerr("  [幕自检] ⚠ 读不到图：%s" % path)
			total += 1
			continue
		img.convert(Image.FORMAT_RGBA8)
		var hits := 0
		var sample := ""
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if is_zero_approx(c.a):
					continue
				var key := _rgb8_key(c)
				if only.has(key):
					hits += 1
					if sample == "":
						sample = "（例 %s = %s）" % [
							"#%06X" % key, String(only[key])]
		total += hits
		print("  [幕自检] %-42s 立绘专有色 px=%d%s" % [path.get_file(), hits, sample])
	if total == 0:
		print("  [幕自检] ✅ %d 张图「幕指纹」= 0 px ⇒ 幕没有被拍进来" % paths.size())
	else:
		printerr("  [幕自检] ❌ 「幕指纹」= %d px ⇒ 有图拍到了登场幕（或幕没关掉）" % total)
	return total == 0

## 颜色 → `0xRRGGBB` 整数（**逐字节**；与 `g06::_test_portrait_palette()` 的口径一致）
func _rgb8_key(c: Color) -> int:
	return (int(round(c.r * 255.0)) << 16) | (int(round(c.g * 255.0)) << 8) | int(round(c.b * 255.0))

func _wait(n: int) -> void:
	for i in n:
		# 【保险】万一根节点已被移出场景树（例如玩家死亡触发了 `App.goto_settlement()` 切场景），
		# 继续 `await get_tree().physics_frame` 会一直抛 `data.tree is null` 并把协程卡死 ⇒ 直接返回。
		if not is_inside_tree():
			return
		await get_tree().physics_frame
