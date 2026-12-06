extends Node

## 给工程拍游戏截图。
##
## 【运行】必须用带渲染器的窗口模式，不能用 --headless：
##   Godot_console.exe --path "工程目录" res://tests/preview_shot.tscn
##
## 【输出】screenshots/preview.png（远程射击）+ melee.png（武士近战）
##        + deflect.png（武士削弹幕）
## 尺寸 = 视口尺寸 640×360。那个目录里有 .gdignore，Godot 不会把它当资源导入。
##
## 【为什么不用系统截屏】Windows 的 DPI 缩放会让截屏区域错位，
## 截出来的图会偏。用 Godot 自己截视口就没有这个问题。

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const BULLET_SCENE: PackedScene = preload("res://scenes/bullet.tscn")
const OUT_RANGED := "res://screenshots/preview.png"
const OUT_MELEE := "res://screenshots/melee.png"
const OUT_DEFLECT := "res://screenshots/deflect.png"
const OUT_LAUNCH := "res://screenshots/launch.png"
## C25 / C26 新界面：暂停菜单 + 开发者房间（武器排 / 木桩排）
const OUT_PAUSE := "res://screenshots/pause_menu.png"
const OUT_DEV_WEAPONS := "res://screenshots/dev_room_weapons.png"
const OUT_DEV_ENEMIES := "res://screenshots/dev_room_enemies.png"
## C32 相机「跟随 + 贴边夹紧」（D-32）：玩家贴房间左上角时，镜头被 limit 夹回房间内
const OUT_WALL := "res://screenshots/camera_wall.png"
## C33：**玩家本人**被抛起时，枪 / 刀光必须跟着抬（T4 的 `launch.png` 里它们留在地面）
const OUT_PLAYER_LAUNCH := "res://screenshots/player_launch.png"
## task-11：三大视觉验收 —— 拿手枪 / 拿武士刀 / 靠近地面武器时的高亮
const OUT_HELD_PISTOL := "res://screenshots/weapon_pistol_held.png"
const OUT_HELD_KATANA := "res://screenshots/weapon_katana_held_inhand.png"
const OUT_PICKUP_HIGHLIGHT := "res://screenshots/pickup_highlight.png"
## task-13 / C27 + task-26 / D-64/D-65 + 2026-10-09 组长裁决：`B` 打开的「装备 / 背包」。
## ⚠ **「背包」页签已删除**（用户口径「背包和装备应该放在一栏方便穿戴」）⇒ 只有 **2 个页签**
##（装备 / 祈愿）；装备与背包**同屏**：左 5×5 外圈 16 槽 + 中心一整片角色预览 / 右 5×5 = 25 格。
## 所以两张图的差异只剩**选中片**（装备侧 vs 背包侧，见下面的详情面板与标题提亮）。
const OUT_INVENTORY_EQUIP := "res://screenshots/inventory_equip.png"
const OUT_INVENTORY_BAG := "res://screenshots/inventory_bag.png"
## H1 / task-22：HUD 的弹药文字 + 换弹进度条（满匣 `12/12` / 换弹中 `--/12` + 条）
const OUT_HUD_AMMO := "res://screenshots/hud_ammo.png"
const OUT_HUD_AMMO_RELOAD := "res://screenshots/hud_ammo_reload.png"
## M1 / task-28（D-68）：立体感 A/B 的**同场景开/关对照**
##（影子「偏移 + 双层」+ AO 接地暗带；关 = M1 之前的样子）
const OUT_STEREO_OFF := "res://screenshots/stereo_ao_shadow_off.png"
const OUT_STEREO_ON := "res://screenshots/stereo_ao_shadow_on.png"
## task-32 / Q1：8 方向朝向的**逐方向**窗口截图（文件名带帧下标，便于人工核对校准表）。
## ⚠ 同一场景、同一机位，**只改 `aim_override`** ⇒ 8 张拼起来就是一张方向对照表。
const OUT_8DIR_PREFIX := "res://screenshots/player_8dir_"
## task-33 / R1：7 个动作动画的**真机取证**（每类至少 1 帧；文件名 `anim_<动作>_ingame.png`）
const OUT_ANIM_PREFIX := "res://screenshots/anim_"

var main: GameController
var player: PlayerController

func _ready() -> void:
	main = MAIN_SCENE.instantiate()
	add_child(main)
	await _wait(30)

	player = main.get_node("Entities/Player")

	# 【task-38 / `Design/25`】开局"登场幕"会盖住整个左半屏 + 吃掉输入 ⇒ 本脚本的 14 张图
	# 必须**整体关掉它**：`intro_enabled = false` 保证后面几次 `_start_run()` 也不再弹，
	# 并且要关掉 `main` 启动时**已经弹出**的那一次（关闭时它会顺手把被推迟的 `_build_room()` 接上）。
	# ⚠ 幕自己的实机图由 `tests/intro_shot.tscn` 单独拍（那条是人工验收用的）。
	main.intro_enabled = false
	if main.intro != null and main.intro.is_active():
		main.intro.close()
		await _wait(4)

	await _shoot_ranged()
	await _deflect_bullets()
	await _shoot_melee()
	await _shoot_launch()
	await _shoot_player_launch()
	await _shoot_weapon_icons()
	await _shoot_wall_clamp()
	await _shoot_stereo()
	await _shoot_8dir()
	await _shoot_action_anims()
	await _shoot_pause_menu()
	await _shoot_inventory()
	await _shoot_hud_ammo()
	await _shoot_dev_room()

	get_tree().quit()

# ---------------------------------------------------------------- C33 玩家上抛
## 拍"**玩家本人**被击退上抛"的瞬间 —— 枪（`AimPivot/Gun`）必须和本体一起抬起来。
##
## 【为什么另拍一张】T4 的 `launch.png` 抛的是**敌人**，只暴露了敌人的炮管；
## 而 C33 的改动同时覆盖玩家的枪与刀光。这张图里本体、枪、影子三者同框：
## 本体上移、枪跟着上移、影子**留在地面**并缩小变淡。
func _shoot_player_launch() -> void:
	var vh := player.visual_height
	if vh == null:
		return
	player.set_character(CharacterData.create("ranger"))
	await _wait(3)
	player.aim_override = Vector2.RIGHT
	player.global_position = Vector2(main.ARENA_W, main.ARENA_H) * 0.5   # 房间中部：不受 limit 影响构图
	player.velocity = Vector2.ZERO
	main._reset_shake()
	await _wait(8)

	var gun: Polygon2D = player.get_node("AimPivot/Gun")
	var body_y0 := player.body.position.y
	var gun_y0 := gun.position.y
	vh.launch(vh.launch_v0)      # 与真实击退同一条路径（普通击退 = launch_v0 × power）
	await _wait(6)               # 约 6 帧后接近 z_max（28px）
	await _capture(OUT_PLAYER_LAUNCH)
	print("  [player-launch] z=%.1f  本体 y %.1f→%.1f  枪 y %.1f→%.1f（都该 ≈ −z）"
		% [vh.z_visual, body_y0, player.body.position.y, gun_y0, gun.position.y])
	vh.reset_height()
	await _wait(4)

# ---------------------------------------------------------------- task-11 武器表现
## 拍 task-11 的三张视觉验收：① 拿手枪 ② 拿武士刀 ③ 靠近地面武器的高亮 + "可拾取"。
##
## 【为什么第①张和第②张要各拍一次】手持武器与 `gun_poly` 是**互斥**的两条显示路径
## （近战显示刀 Sprite、远程显示枪多边形），一张图只能证明其中一条。
func _shoot_weapon_icons() -> void:
	# ① 拿手枪：枪多边形可见、手持刀 Sprite 隐藏
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.aim_override = Vector2.RIGHT
	player.global_position = Vector2(main.ARENA_W, main.ARENA_H) * 0.5
	player.velocity = Vector2.ZERO
	main._reset_shake()
	await _wait(8)
	await _capture(OUT_HELD_PISTOL)
	print("  [weapon] 手枪在手：gun_poly=%s  held=%s" % [
		str(player.gun_poly.visible), str(player.held_weapon.visible)])

	# ② 拿武士刀：刀 Sprite 可见（40×8、挂点 (8,4) ⇒ centered=false + offset=(−8,−4)）
	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	await _wait(6)
	await _capture(OUT_HELD_KATANA)
	print("  [weapon] 武士刀在手：gun_poly=%s  held=%s  刀尖在本地 +X %.0fpx" % [
		str(player.gun_poly.visible), str(player.held_weapon.visible),
		player.weapons.current_weapon().melee_range])

	# ③ 靠近地面武器 ⇒ active（底座变亮 + 外环脉冲 + "可拾取"）
	# 开发者房间地上有全部 4 把武器，站到其中一把旁边（< pickup_radius 26）最省事。
	main.enter_dev_mode()
	await _wait(6)
	var target: WeaponPickup = null
	for child in main.get_node("Entities").get_children():
		var p := child as WeaponPickup
		if p != null and p.weapon != null and p.weapon.id == "shotgun":
			target = p
			break
	if target != null:
		player.global_position = target.global_position + Vector2(0.0, 14.0)   # 14 < 26 ⇒ active
		player.velocity = Vector2.ZERO
		player.aim_override = Vector2.UP
		main._reset_shake()
		await _wait(10)
		await _capture(OUT_PICKUP_HIGHLIGHT)
		print("  [pickup] 高亮：dist=%.1f radius=%.1f active=%s" % [
			target.global_position.distance_to(player.global_position),
			target.pickup_radius, str(target.active)])
	main.exit_dev_mode()
	player.aim_override = Vector2.ZERO
	await _wait(6)

# ---------------------------------------------------------------- C32 相机贴边夹紧
## 拍"玩家贴在房间左上角"的一张图：镜头被 `limit_*` 夹回房间内。
##
## 【为什么这张图有意义】视口只有 **640×360**（`project.godot:25-26`），房间却是
## **864×544** —— 水平差 224px、垂直差 184px。若夹紧没生效，画面左/上方会露出
## 房间外的空白；夹紧生效时，画面左上角正好压在房间左上角上（视野 = x 0~640、y 0~360）。
## 数值断言在 `auto_test.gd::_test_camera_follows_and_clamps_at_walls()`（15 项），
## 这张图只做人工复核。
func _shoot_wall_clamp() -> void:
	var camera: Camera2D = main.get_node("Camera2D")
	var vp := camera.get_viewport_rect().size / camera.zoom

	player.set_character(CharacterData.create("ranger"))
	await _wait(3)
	player.aim_override = Vector2.RIGHT

	# (0,0) 落在墙体里：物理会把角色推出来，推出来就测不到极限位了 ⇒ 临时关碰撞，
	# 拍的是**镜头**不是碰撞（与 auto_test 的同一处理）。
	var layer := player.collision_layer
	var mask := player.collision_mask
	player.collision_layer = 0
	player.collision_mask = 0
	player.global_position = Vector2(0.0, 0.0)
	player.velocity = Vector2.ZERO
	main._reset_shake()          # 清 offset + reset_smoothing()：相机直接落位
	await _wait(12)
	await _capture(OUT_WALL)

	var c := camera.get_screen_center_position()
	var top_left := c - vp * 0.5
	print("  [wall] 玩家=(0,0) 屏幕中心=%s 视野=%s..%s（房间 %d×%d）"
		% [str(c), str(top_left), str(top_left + vp), int(main.ARENA_W), int(main.ARENA_H)])

	player.collision_layer = layer
	player.collision_mask = mask
	player.aim_override = Vector2.ZERO
	main._reset_shake()
	await _wait(6)

# ---------------------------------------------------------------- M1 立体感 A/B（开/关对照）
## 拍 **同一场景、同一机位** 的两张：影子「偏移 + 双层」与 AO 接地暗带 **关 / 开**。
##
## 【为什么必须是同机位的一对】"立体感变好了"这种判断，靠一张新图说不清楚
##（人会以为"本来就这样"）；而**同机位开/关**能一眼指出差别：
##   关：影子在脚下**居中**、只有一层；掩体南沿**没有**接地暗线
##   开：影子往**东南**偏 `(4,7)`、外圈多一层柔光；掩体南沿多一条 `1px` 的暗线
## 玩家被抬到 `z_max`（28px）拍 —— 影子缩到最小、偏移最明显，两层也分得最开。
func _shoot_stereo() -> void:
	main._start_run()
	await _wait(10)
	var arena: ArenaFloor = main.floor_node
	var vh: VisualHeight = player.visual_height
	if arena == null or vh == null or arena._pillar_rects.is_empty():
		print("  [stereo] 跳过：拿不到 ArenaFloor / VisualHeight / 掩体")
		return

	# 清场：敌人与子弹每帧都在动 ⇒ 两张图会冒出一堆无关差异，把 A/B 的差别淹掉
	for child in main.get_node("Entities").get_children():
		if child is EnemyBase:
			child.queue_free()
	for child in main.get_node("Bullets").get_children():
		child.queue_free()
	await _wait(6)

	var crate: Rect2 = arena._pillar_rects[0]
	player.set_character(CharacterData.create("ranger"))
	# 站在掩体**南侧偏左**：掩体的南沿（立面 + AO）在右上、玩家的影子在左下，两者同框不互相遮
	player.global_position = Vector2(crate.get_center().x - 44.0, crate.end.y + 22.0)
	player.velocity = Vector2.ZERO
	player.aim_override = Vector2.RIGHT
	# 关碰撞：把玩家**钉**在同一格（贴着掩体时物理会把他推走 ⇒ 两张图机位不一致就白拍了）
	var layer := player.collision_layer
	var mask := player.collision_mask
	player.collision_layer = 0
	player.collision_mask = 0
	var camera: Camera2D = main.get_node("Camera2D")
	camera.reset_smoothing()
	main._reset_shake()
	await _wait(14)

	vh.reset_height()
	vh.z_visual = vh.z_max          # 最高点：影子最小、偏移最清楚
	vh._apply_visual()
	var outer := player.get_node_or_null("Visual/ShadowOuter") as Polygon2D

	# ① 关（= M1 之前的样子）
	arena.ao_enabled = false
	var off_backup := vh.shadow_offset
	vh.shadow_offset = Vector2.ZERO
	if outer != null:
		outer.visible = false
	vh._apply_visual()
	# ⚠ `ArenaFloor` 是**一次性绘制**（`_draw()` 只在 `queue_redraw()` 后重跑）：
	# 只改 `ao_enabled` 而不重画，画面上还是上一次那张 ⇒ 开/关对照会拍成两张一样的图。
	arena.queue_redraw()
	await _wait(4)
	await _capture(OUT_STEREO_OFF)

	# ② 开（当前实现）
	arena.ao_enabled = true
	vh.shadow_offset = off_backup
	if outer != null:
		outer.visible = true
	vh._apply_visual()
	arena.queue_redraw()
	await _wait(4)
	await _capture(OUT_STEREO_ON)
	print("  [stereo] 开/关对照：offset=%s 外层=%s AO=%s 掩体=%s"
		% [str(vh.shadow_offset), str(outer != null), str(arena.ao_enabled), str(crate)])

	vh.reset_height()
	player.aim_override = Vector2.ZERO
	player.collision_layer = layer
	player.collision_mask = mask
	arena.ao_enabled = true
	await _wait(6)

# ---------------------------------------------------------------- task-32 / Q1：8 方向朝向
## 拍 **8 张同机位**的窗口截图，每张只改 `aim_override`（清掉敌人，避免干扰）。
##
## 【为什么必须逐方向拍】朝向映射是"错了也很难用肉眼在单张图上判定"的一类问题
##（正反 180°、斜向左右互换）；而**8 张排在一起**时，"朝右是不是侧脸朝右"一眼就能看出来。
## 文件名带**帧下标**（`player_8dir_2_east.png`）= 实测的 `facing_index()` 结果，
## 所以即使不看图，光看文件名也能核对校准表。
func _shoot_8dir() -> void:
	main._start_run()
	await _wait(10)
	for child in main.get_node("Entities").get_children():
		if child is EnemyBase:
			child.queue_free()
	await _wait(6)
	player.set_character(CharacterData.create("ranger"))
	player.global_position = Vector2(main.ARENA_W, main.ARENA_H) * 0.5
	player.velocity = Vector2.ZERO
	var camera: Camera2D = main.get_node("Camera2D")
	camera.reset_smoothing()
	main._reset_shake()
	await _wait(10)

	var dirs: Dictionary = {
		"east": Vector2.RIGHT, "south-east": Vector2(1.0, 1.0), "south": Vector2.DOWN,
		"south-west": Vector2(-1.0, 1.0), "west": Vector2.LEFT, "north-west": Vector2(-1.0, -1.0),
		"north": Vector2.UP, "north-east": Vector2(1.0, -1.0),
	}
	for key in dirs:
		player.aim_override = (dirs[key] as Vector2).normalized()
		await _wait(6)
		var idx: int = PlayerController.facing_index(player.aim_pivot.rotation)
		await _capture("%s%d_%s.png" % [OUT_8DIR_PREFIX, idx, key])
		print("  [8dir] 期望 %-11s ⇒ 取到帧 %d（%s）" % [key, idx,
			PlayerController.DIR_FRAME_NAMES[idx]])
	player.aim_override = Vector2.ZERO
	await _wait(4)

# ---------------------------------------------------------------- task-33 / R1：动作动画
## 拍 **7 类动作各一张**（`anim_<动作>_ingame.png`），全部**朝南**（本批动画是南向基准）。
##
## 【为什么要"每类一张"】动作动画最容易出的错是"接上了但**根本播不出来**"
##（状态窗口太短 / 朝向判断卡住 / 帧表算错）—— 一张在正确状态下拍的图就能一眼判定；
## 日志里同时打印"拍这张时 `current_action()` 是什么"，把图与状态对上号。
func _shoot_action_anims() -> void:
	main._start_run()
	await _wait(10)
	for child in main.get_node("Entities").get_children():
		if child is EnemyBase:
			child.queue_free()
	await _wait(6)
	player.global_position = Vector2(main.ARENA_W, main.ARENA_H) * 0.5
	player.velocity = Vector2.ZERO
	player.aim_override = Vector2.DOWN          # 朝南 ⇒ 动作层生效
	var camera: Camera2D = main.get_node("Camera2D")
	camera.reset_smoothing()
	main._reset_shake()
	await _wait(10)

	# ① idle（静止）
	player.set_character(CharacterData.create("ranger"))
	await _wait(10)
	await _shot_action(&"idle")
	# ② run（按住移动）
	# ⚠ 【追加裁决】`run`/`dash` 的方向取**移动方向**（不是瞄准）⇒ 这 7 张**统一走"朝南"**：
	#    南向是**两个素材世界都存在**的那一档（`assets/sprites/anim_<动作>.png` 单表，
	#    以及 `assets/animframes/<动作>/south.png`），所以这套取证**换素材也不用改**。
	#    ⚠ 非南向（例：`animframes/run/east.png`）**只有在真·多方向素材到货后**才该拿来做"方向层"证据 ——
	#    否则会拍到"以为朝东其实朝前"的帧（组长已实测过这一批素材的语义问题）。
	Input.action_press("move_down")
	await _wait(8)
	await _shot_action(&"run")
	Input.action_release("move_down")
	await _wait(25)
	# ③ dash（同样按下跑 ⇒ 方向 = 移动方向 = 南）
	Input.action_press("move_down")
	Input.action_press("dash")
	await _wait(2)
	Input.action_release("dash")
	await _shot_action(&"dash")
	Input.action_release("move_down")
	await _wait(40)
	# ④ hurt（打自己一下，用最小的 1 点伤害）
	# ⚠ 冲刺带**无敌帧**：刚冲完就 `take_damage()` 会被无敌吃掉、受击动画根本不触发
	#（第一版就拍成了 idle）。取证时显式清掉无敌，并等冲刺彻底结束。
	player.health.reset()
	player.health.is_invincible = false
	await _wait(3)
	player.health.take_damage(1, Vector2.ZERO, false, 0.0)
	await _shot_action(&"hurt")
	await _wait(25)
	# ⑤ fire（手枪）
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(6)
	Input.action_press("fire")
	await _wait(2)
	await _shot_action(&"fire")
	Input.action_release("fire")
	await _wait(25)
	# ⑥ melee（武士刀）
	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	await _wait(6)
	Input.action_press("fire")
	await _wait(3)
	await _shot_action(&"melee")
	Input.action_release("fire")
	await _wait(35)
	# ⑦ dead（白盒置 DEAD，拍完立刻复位 —— **不真杀**，免得触发"死亡→重开"把后面的图带脏）
	player.health.reset()
	player.state = PlayerController.State.DEAD
	await _wait(8)
	await _shot_action(&"dead")
	player.state = PlayerController.State.MOVE
	await _wait(6)

	# ⑧ **方向层证据**：跑东 + 瞄北（跑动方向 ≠ 瞄准方向）⇒ 同时证明
	#   ① 动作层按**移动方向**取表、② 方向表**真的按方向命中**。
	# ⚠ 只在 `run` 被校验为"真多方向"时才有意义（`ANIM_MULTIDIR_ACTIONS`）；
	#    未校验动作的 8 张方向表内容相同，拍出来会误导（组长实测过那一批）。
	if PlayerController.is_dir_sheet_trusted(&"run"):
		player.aim_override = Vector2.UP
		Input.action_press("move_right")
		await _wait(12)
		var anim_dir := player.current_anim_direction()
		await _shot_action(&"run_east", &"run")
		print("  [8dir-anim] 跑东+瞄北 ⇒ 动作=%s 方向=%s 表=%s（瞄准帧=%d）"
			% [player.current_action(), anim_dir,
				player.anim_sheet_path_for(&"run", anim_dir),
				PlayerController.facing_index(player.aim_pivot.rotation)])
		Input.action_release("move_right")
		await _wait(25)
		# ⑩ **朝北跑**（本轮素材改色证据：后脑勺不该再有粉色）+ 非南向的 fire / melee
		player.aim_override = Vector2.DOWN
		Input.action_press("move_up")
		await _wait(12)
		var north_dir := player.current_anim_direction()
		await _shot_action(&"run_north", &"run")
		print("  [dir] 跑北+瞄南 ⇒ 动作=%s 方向=%s 表=%s"
			% [player.current_action(), north_dir,
				player.anim_sheet_path_for(&"run", north_dir)])
		Input.action_release("move_up")
		await _wait(25)
		# 非南向开火（`fire` 取**瞄准** ⇒ 瞄东就是东向帧）
		player.weapons.equip(0, WeaponLibrary.create("pistol"))
		player.weapons.current_slot = 0
		player.weapons.reset()
		player.aim_override = Vector2.RIGHT
		await _wait(10)
		Input.action_press("fire")
		await _wait(2)
		await _shot_action(&"fire_east", &"fire")
		print("  [dir] 开火朝东 ⇒ 动作=%s 方向=%s 表=%s"
			% [player.current_action(), player.current_anim_direction(),
				player.anim_sheet_path_for(&"fire", player.current_anim_direction())])
		Input.action_release("fire")
		await _wait(25)
		# 非南向挥砍（`melee` 取**瞄准** ⇒ 瞄东就是东向帧）
		player.weapons.equip(0, WeaponLibrary.create("katana"))
		player.weapons.current_slot = 0
		player.weapons.reset()
		player.aim_override = Vector2.RIGHT
		await _wait(10)
		Input.action_press("fire")
		await _wait(3)
		await _shot_action(&"melee_east", &"melee")
		print("  [dir] 挥砍朝东 ⇒ 动作=%s 方向=%s 表=%s 挥砍角=%.1f°"
			% [player.current_action(), player.current_anim_direction(),
				player.anim_sheet_path_for(&"melee", player.current_anim_direction()),
				rad_to_deg(player.held_weapon.rotation)])
		Input.action_release("fire")
		await _wait(30)

	player.aim_override = Vector2.ZERO
	await _wait(6)
	# ⑨ 【task-34 / S1】手持武器证据：新武器"手上有东西" + 挥砍两帧对照
	await _shoot_held_weapons()
	# ⑩ 【task-35 / C】像素吸附（`snap_2d_transforms_to_pixel`）**渲染级前后对照**
	await _snap_phase_probe()
	# ⑪ 【task-41】武器朝向取证：逐把装备、`AimPivot` 朝 +X，各拍一张
	await _shoot_weapon_facing()

## 【task-41 / 武器朝向取证】逐把武器装上、让 `AimPivot` 朝 **+X**（屏幕右），各拍一张。
## ⚠ 用 `aim_override = Vector2.RIGHT`（= "鼠标放在角色正右方"）⇒ 武器沿屏幕水平方向摆放，
## 判"粗端 / 尖端朝哪"最不容易看错。
func _shoot_weapon_facing() -> void:
	player.set_character(CharacterData.create("ranger"))
	player.aim_override = Vector2.RIGHT
	await _wait(6)
	for id: String in ["pistol", "smg", "shotgun", "bow", "rifle", "sniper", "laser", "staff",
			"katana", "sword", "dagger", "rapier", "spear"]:
		var w := WeaponLibrary.create(id)
		if w == null:
			continue
		player.weapons.equip(0, w)
		player.weapons.current_slot = 0
		player.weapons.reset()
		await _wait(8)
		await _capture("%sfacing_%s.png" % [OUT_ANIM_PREFIX, id])
		print("  [facing] %-7s 贴图=%s 尺寸=%s rotation=%.1f°"
			% [id, String(player.held_weapon.texture.resource_path).get_file() if
				player.held_weapon.texture != null else "null",
				"%dx%d" % [player.held_weapon.texture.get_width(),
					player.held_weapon.texture.get_height()] if player.held_weapon.texture != null
					else "—", rad_to_deg(player.aim_pivot.rotation)])
	player.aim_override = Vector2.ZERO
	await _wait(6)

## 【task-35 / C 取证】`snap_2d_transforms_to_pixel` 的**渲染级** A/B：斜向匀速跑动时连拍 6 帧，
## 分别在**吸附关 / 吸附开**两种状态下各拍一组（同名 `snap_off_XX.png` / `snap_on_XX.png`）。
##
## ⚠ **为什么必须在窗口模式拍，而不是在 headless 测试里量**：这个设置是**渲染期**生效的，
## GDScript 里算出来的 `global_position − camera.get_screen_center_position()` 看不到它
##（实测：开了以后 headless 里那个"相位种类数"**一点没变**，60/60 与 40/40）⇒
## 只能看**真实像素**：吸附开时角色应该是"整体平移整数像素"，关时会在小数相位上被重采样。
func _snap_phase_probe() -> void:
	player.set_character(CharacterData.create("ranger"))
	player.aim_override = Vector2.RIGHT
	await _wait(10)
	# 斜向：180/√2 ≈ 127.3 px/s ⇒ 2.121px/帧（**小数**，最容易暴露子像素问题）
	Input.action_press("move_right")
	Input.action_press("move_up")
	await _wait(20)                       # 先加速到匀速
	for on in [false, true]:
		get_viewport().snap_2d_transforms_to_pixel = on
		await _wait(4)
		for i in 6:
			await _capture("res://screenshots/snap_%s_%02d.png" % ["on" if on else "off", i])
		print("  [snap] 吸附=%s：拍完 6 帧（模型 x=%.3f y=%.3f）"
			% [str(on), player.global_position.x, player.global_position.y])
	Input.action_release("move_right")
	Input.action_release("move_up")
	get_viewport().snap_2d_transforms_to_pixel = true
	await _wait(20)
	# ⚠ **静止 A/B**（验 `D-02` 像素完美没被破坏）：同一位置、吸附关/开各拍一张。
	# 若吸附引入了抗锯齿/插值，这两张会出现**新的混合色**；若只是整体平移 ≤1px，颜色集合应当一致。
	get_viewport().snap_2d_transforms_to_pixel = false
	await _wait(20)                        # 完全停下（摩擦 2400 ⇒ 5 帧内停），相机也收敛
	await _capture("res://screenshots/snap_static_off.png")
	get_viewport().snap_2d_transforms_to_pixel = true
	await _wait(10)
	await _capture("res://screenshots/snap_static_on.png")
	print("  [snap] 静止 A/B 已拍（模型 x=%.3f y=%.3f）"
		% [player.global_position.x, player.global_position.y])

## 【task-34 / S1 取证】① 三把新武器拿在手上（不同长度/类型）；② 挥砍**同一刀的两帧对照**
##（静止干净姿态 vs 挥砍中段被扫出去的姿态）—— 数值一起打进日志，图和数对得上号。
func _shoot_held_weapons() -> void:
	player.set_character(CharacterData.create("ranger"))
	player.aim_override = Vector2.RIGHT
	await _wait(6)
	for id: String in ["sword", "bow", "sniper"]:
		player.weapons.equip(0, WeaponLibrary.create(id))
		player.weapons.current_slot = 0
		player.weapons.reset()
		await _wait(6)
		await _capture("%stask34_held_%s.png" % [OUT_ANIM_PREFIX, id])
		print("  [task34] 手持 %-6s 贴图=%s 尺寸=%s 可见=%s"
			% [id, String(player.held_weapon.texture.resource_path).get_file() if
				player.held_weapon.texture != null else "null",
				"%dx%d" % [player.held_weapon.texture.get_width(),
					player.held_weapon.texture.get_height()] if player.held_weapon.texture != null
					else "—",
				str(player.held_weapon.visible)])
	# 挥砍两帧：换武士刀，先拍"静止干净姿态"，再拍"挥砍中段"
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(10)
	await _capture("%stask34_swing_rest.png" % OUT_ANIM_PREFIX)
	print("  [task34] 挥砍前：rotation=%.1f° offset=%s"
		% [rad_to_deg(player.held_weapon.rotation), str(player.held_weapon.offset)])
	Input.action_press("fire")
	await _wait(4)
	await _capture("%stask34_swing_mid.png" % OUT_ANIM_PREFIX)
	print("  [task34] 挥砍中：rotation=%.1f° offset=%s 进度=%.2f"
		% [rad_to_deg(player.held_weapon.rotation), str(player.held_weapon.offset),
			player.weapons.swing_progress()])
	Input.action_release("fire")
	await _wait(30)

## 拍一张动作图并把"当时的状态 / 动作 / 帧"打进日志（图与数对不上号就白拍了）
##
## `expect_action` 只在"文件名 ≠ 动作名"时给（例：`run_east` 的期望动作是 `run`）。
##
## ⚠ **触发动作与"动作层更新"不在同一帧**：`_anim_action` 是**物理帧**里算的。
## 第一版拍完 `take_damage()` 立刻截 → 截到的是上一帧的状态（`hurt` 被拍成 `idle`）。
## ⇒ 统一先过 2 个物理帧再拍（各动作的窗口都 ≥6 帧，够）。
func _shot_action(action: StringName, expect_action: StringName = &"") -> void:
	await _wait(2)
	var want: StringName = expect_action if not expect_action.is_empty() else action
	var before: StringName = player.current_action()
	var path := "%s%s_ingame.png" % [OUT_ANIM_PREFIX, action]
	await _capture(path)
	print("  [anim] %-8s 期望动作=%-6s 实拍时动作=%-6s 帧=%d/%d 朝向帧=%d"
		% [action, want, before, player.anim_sprite.frame, player.anim_sprite.hframes - 1,
			PlayerController.facing_index(player.aim_pivot.rotation)])

# ---------------------------------------------------------------- C25 暂停菜单
## 拍局内暂停菜单。**这张图是"暂停中"拍的** —— 玩法冻着、菜单仍然亮着可交互，
## 正是 C25 要验收的那件事（菜单图层 `process_mode = ALWAYS`）。
func _shoot_pause_menu() -> void:
	main.resume_game()
	await _wait(3)
	main.open_pause_menu()
	await _wait(4)
	await _capture(OUT_PAUSE)
	print("  [pause] tree.paused=%s  菜单项=%s" % [str(get_tree().paused), str(main.pause_menu != null)])
	main.resume_game()
	await _wait(3)

# ---------------------------------------------------------------- task-13 装备栏 + 背包
## 拍 `B` 打开的「装备栏 + 背包」（装备页 / 背包页各一张 —— `D-64`/`D-65` 之后两页**同屏**，
## 差别只在"哪一片是选中片/页签高亮"，**两张都是整屏 640×360**）：
## 左半屏 = 5×5 **外圈 16 槽** + 中心一整片角色预览；右半屏 = 5×5 **25 格背包**。
##
## 【为什么 UI 一定要有截图】16 格坐标、三色分组、消耗品槽内 3 小格、中心预览、
## 对比面板的"蓝好红坏" —— 这些都能被断言钉住"数值对不对"，
## 但**只有图能说明"看不看得懂"**（例：中心是"一整片"还是被画成了 9 个小格）。
## 拍法与 `_shoot_pause_menu()` 一致：走 `main.open_inventory()`（复用 C25 冻结通路），
## 不是切场景；所以画面里应该同时看到压暗的关卡与亮着的界面。
func _shoot_inventory() -> void:
	# 先往两个容器里放点东西（空界面看不出分组与占位块）
	player.loadout.reset()
	player.inventory.reset()
	player.loadout.equip(EquipmentData.make_armor(&"slot_helmet", 2))
	player.loadout.equip(EquipmentData.make_armor(&"slot_chest", 3))
	player.loadout.equip(EquipmentData.make_armor(&"slot_hips", 1))
	player.loadout.equip(EquipmentData.make_armor(&"slot_left_hand", 4))
	player.loadout.add_held(EquipmentData.make_held("血药"))
	player.loadout.add_held(EquipmentData.make_held("血药"))
	player.inventory.add(EquipmentData.make_armor(&"slot_glasses", 1))
	player.inventory.add(EquipmentData.make_armor(&"slot_mask", 2))
	player.inventory.add(EquipmentData.make_armor(&"slot_left_foot", 0))

	# ⚠【拍图时序，不是产品 bug】HUD 的临时消息在 `tree.paused` 期间**不再淡出**
	#（`hud.gd:115` 的 `_process` 是 PAUSABLE）⇒ 若上一条消息（`exit_dev_mode()` 的
	# "退出开发者模式"，1.5s）还没到期就开界面，它会**冻在屏幕上**并透过 0.82 的压暗层
	# 留在图里，看起来像"装备栏里多了一行字"。
	# 处理：开界面前先等它自然淡完（120 物理帧 = 2s），**不去改 HUD 的暂停行为**。
	await _wait(120)

	main.open_inventory()
	await _wait(6)
	await _capture(OUT_INVENTORY_EQUIP)
	# 打印"两片同屏"的关键数字：16 槽 + 中心预览 + 25 格背包（图与数一起留档）
	print("  [inventory] tree.paused=%s 槽=%d 消耗品(手持物)=%d/%d 背包=%d/%d 中心预览=%s"
		% [str(get_tree().paused), SlotIds.ALL.size(), player.loadout.used_count(),
			player.loadout.HELD_CAPACITY, player.inventory.used_count(), player.inventory.capacity,
			str(main.inventory_screen.get_node_or_null("CenterPreview") != null)])

	# 第二张：**背包侧选中态**（「背包」页签已按组长 2026-10-09 裁决删除 ⇒ 不再切页签，
	# 改成把选中片切到背包侧再 `rebuild()` —— 与"点一下背包格"是同一条路径）
	main.inventory_screen.selected_pane = InventoryScreen.PANE_BAG
	main.inventory_screen.selected = 0
	main.inventory_screen.rebuild()
	await _wait(6)
	await _capture(OUT_INVENTORY_BAG)

	main.close_inventory()
	await _wait(4)

# ---------------------------------------------------------------- I1 血量 / 弹药 / 武器圆（HUD）
## 拍 HUD 的三块新布局：单条血条 +「当前/上限」、血条正下方的弹药条、右下角武器圆。
## 「满匣」与「换弹中」各一张（换弹中弹药条会切成进度填充 + 文字 `--/12`）。
##
## 【为什么这两张值得拍】`auto_test` 能证明"坐标不重叠"，但证明不了**观感**：
## 条与字的对齐、圆的观感、字有没有出圆 —— 只有图能看出来。
## ⚠ 拍前先等 HUD 的临时消息淡完（`tree.paused` 期间它不淡出，`hud.gd` 的 `_process` 是 PAUSABLE）。
func _shoot_hud_ammo() -> void:
	await _wait(60)
	player.set_character(CharacterData.create("ranger"))
	# 【task-29 / `Design/02-020`】上限**按角色**（游侠 6 / 武士 10）⇒ **不再写死 6**：
	# 取**当前角色**的 `CharacterData.max_health`（`set_character()` 已经写过一遍，这里只是把
	# 本脚本前面用例抬高的血量收回"真实开局"）。
	# ⚠ task-23 之后血条是**固定宽度的一条**，血量再大也不会把布局撑开 —— 这里只为让图与开局一致。
	player.health.max_health = player.character.max_health
	player.health.reset()
	await _wait(3)
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	main.hud.update_hud(player.health, player.current_weapon(), main.room_index + 1, main.enemies_alive)
	await _wait(6)
	await _capture(OUT_HUD_AMMO)
	print("  [hud] 满匣：血量=%s 弹药=%s 血条=%s 弹药条=%s 武器圆=%s 圆心=%s R=%.0f"
		% [main.hud._hp_label.text, main.hud._ammo_label.text,
			str(GameHud.hp_bar_rect()), str(GameHud.ammo_bar_rect()),
			str(GameHud.weapon_ring_rect()), str(GameHud.weapon_ring_center()), GameHud.WEAPON_RING_R])

	player.weapons.current_ammo[0] = 4
	player.weapons.try_reload()
	await _wait(20)                       # 换弹走到一半 ⇒ 弹药条上是进度
	await _capture(OUT_HUD_AMMO_RELOAD)
	print("  [hud] 换弹中：弹药文字=%s 进度=%.2f（进度画在弹药条 %s 上）"
		% [main.hud._ammo_label.text, main.hud._reload_ratio, str(GameHud.ammo_bar_rect())])
	await _wait(60)                       # 等换弹结束，别把"换弹中"带进下一张

# ---------------------------------------------------------------- C26 开发者模式
## 拍开发者房间：一张看"地上摆满全部武器"，一张看"全部敌人类型的木桩"。
## 房间 1600×1088 远大于视口 640×360，所以必须分两张、各自把玩家挪过去。
func _shoot_dev_room() -> void:
	main.enter_dev_mode()
	await _wait(5)
	var camera: Camera2D = main.get_node("Camera2D")

	# 武器排（y = 62% 房间高）：站在那一排下方一点，让整排都进画面
	player.global_position = Vector2(main.arena_size.x * 0.5, main.arena_size.y * 0.62 + 84.0)
	player.aim_override = Vector2.UP
	camera.reset_smoothing()
	await _wait(12)
	await _capture(OUT_DEV_WEAPONS)
	print("  [dev] 房间 %s / 地面武器 %d 把 / 木桩 %d 只"
		% [str(main.arena_size), _count_pickups(), _count_enemies()])

	# 木桩排（18% / 32% 房间高）：站在两排**中间**，两排同时进画面
	player.global_position = Vector2(main.arena_size.x * 0.5, main.arena_size.y * 0.25)
	player.aim_override = Vector2.UP
	camera.reset_smoothing()
	await _wait(12)
	await _capture(OUT_DEV_ENEMIES)
	# 打印每个木桩的**屏幕 y**，用来确认两排都真的进了 640×360 的画框
	#（靠肉眼看缩略图会误判）
	var cam_y := camera.global_position.y
	for child in main.get_node("Entities").get_children():
		var e := child as EnemyBase
		if e != null:
			print("  [dev] %s 世界 y=%.0f → 屏幕 y=%.0f  dummy=%s"
				% [e.name, e.global_position.y, e.global_position.y - cam_y + 180.0, str(e.dummy)])

	player.aim_override = Vector2.ZERO
	main.exit_dev_mode()
	await _wait(5)

# ---------------------------------------------------------------- 视觉高度轴
## 拍"被击退上抛"的瞬间 —— P-01 视觉高度轴的可视证据。
## 重点是画面上能同时看到三件事：本体抬高了、影子**留在地面**、影子缩小变淡。
func _shoot_launch() -> void:
	player.set_character(CharacterData.create("samurai"))
	await _wait(3)
	player.weapons.current_slot = 0
	_refresh_hud()
	# 关掉自动瞄准：它的锁定准星会画在敌人的**地面位置**，正好挡住要看的那块影子
	App.settings.auto_aim_enabled = false
	App.settings.show_aim_line = false
	await _move_near_enemy(-70.0, 0.0)

	# 直接把敌人抛起来，比真打一刀更容易控制截图时机
	var entities: Node2D = main.get_node("Entities")
	for child in entities.get_children():
		if child is EnemyBase:
			var e := child as EnemyBase
			if e.visual_height != null:
				# 1.5 倍初速 ⇒ 约 7 帧就顶到 z_max(28px)，然后停在最高点
				e.visual_height.launch(e.visual_height.launch_v0 * 1.5)
			break

	# 拍**上升中段**而不是最高点：最高点影子已经淡到 0.25，在这么暗的地面上很难看清。
	# 6 帧时高度约 15px、影子还保留大部分不透明度，三件事（本体抬高 / 影子留地面 /
	# 影子缩小变淡）在一张图里都能看出来。
	await _wait(6)
	await _capture(OUT_LAUNCH)
	var e0 := _first_enemy()
	if e0 != null and e0.visual_height != null:
		var sh: Polygon2D = e0.get_node_or_null("Visual/Shadow")
		print("  [launch] z=%.1f  影子 scale=%.2f  modulate.a=%.2f" % [
			e0.visual_height.z_visual, sh.scale.x if sh != null else -1.0,
			sh.modulate.a if sh != null else -1.0])

	# 恢复，免得影响下一次运行
	App.settings.auto_aim_enabled = true
	App.settings.show_aim_line = true

# ---------------------------------------------------------------- 远程
func _shoot_ranged() -> void:
	player.set_character(CharacterData.create("ranger"))
	main._equip_prototype_weapons()
	await _move_near_enemy(-90.0, 30.0)
	player.weapons.current_slot = 0     # 手枪

	Input.action_press("fire")
	await _wait(2)
	Input.action_release("fire")
	# 枪口闪光只有 3 帧（speed 22），要趁它还在的时候截
	await _wait(2)
	await _capture(OUT_RANGED)

# ---------------------------------------------------------------- 削弹幕
## 拍"武士挥刀削掉飞来的子弹"。
## 站位刻意离敌人 120px（超出 68px 的近战范围），这样画面里只有子弹被削，
## 不会混进"砍到敌人"的命中爆点。
func _deflect_bullets() -> void:
	player.set_character(CharacterData.create("samurai"))
	await _wait(3)
	player.weapons.current_slot = 0     # 武士刀
	_refresh_hud()
	await _move_near_enemy(-120.0, 0.0)

	# 造 3 颗朝玩家飞来的敌方子弹（扇形，模拟真实弹幕）
	var enemy_weapon := WeaponData.new()
	enemy_weapon.damage = 2
	enemy_weapon.bullet_speed = 110.0
	enemy_weapon.bullet_lifetime = 2.0

	var dir: Vector2 = player.aim_direction
	var bullets: Node2D = main.get_node("Bullets")
	for angle in [-0.45, 0.0, 0.45]:
		BulletSpawner.spawn(bullets, BULLET_SCENE, enemy_weapon,
			player.global_position + dir.rotated(angle) * 64.0,
			-dir.rotated(angle), true)

	await _wait(2)
	Input.action_press("fire")
	await _wait(1)
	Input.action_release("fire")
	# 判定帧开窗后 2~3 帧内削掉，趁爆点特效还在
	await _wait(3)
	await _capture(OUT_DEFLECT)

# ---------------------------------------------------------------- 近战
func _shoot_melee() -> void:
	player.set_character(CharacterData.create("samurai"))
	await _wait(3)
	player.weapons.current_slot = 0     # 武士刀
	_refresh_hud()
	# 角色视觉 36px（画布 48）+ 敌人 33px，贴太近会重叠，所以留 70px
	await _move_near_enemy(-70.0, 0.0)

	Input.action_press("fire")
	await _wait(6)                       # 前摇 0.05s + 进入判定帧，刀光与命中爆点同时可见
	Input.action_release("fire")
	await _capture(OUT_MELEE)

# ---------------------------------------------------------------- 工具
## 场上的地面武器数（开发者模式用来核对"摆的 = 武器库全部"）
func _count_pickups() -> int:
	var n := 0
	for child in main.get_node("Entities").get_children():
		if child is WeaponPickup:
			n += 1
	return n

## 场上的敌人数（开发者模式里应全部是木桩）
func _count_enemies() -> int:
	var n := 0
	for child in main.get_node("Entities").get_children():
		if child is EnemyBase:
			n += 1
	return n

func _first_enemy() -> EnemyBase:
	var entities: Node2D = main.get_node("Entities")
	for child in entities.get_children():
		if child is EnemyBase:
			return child as EnemyBase
	return null

## HUD 只在主控收到事件时刷新；截图脚本是直接改角色的，所以要手动刷一下，
## 否则武器名/角色名会停在上一张图的旧值上（截出来很误导）。
func _refresh_hud() -> void:
	main.hud.update_hud(player.health, player.current_weapon(),
		main.room_index + 1, main.enemies_alive)

## 把玩家挪到最近的敌人旁边，并把瞄准方向对准它
func _move_near_enemy(offset_x: float, offset_y: float) -> void:
	var entities: Node2D = main.get_node("Entities")
	var camera: Camera2D = main.get_node("Camera2D")

	var nearest: EnemyBase = null
	var nearest_dist := INF
	for child in entities.get_children():
		if child is EnemyBase:
			var e := child as EnemyBase
			var d := e.global_position.distance_to(player.global_position)
			if d < nearest_dist:
				nearest_dist = d
				nearest = e
	if nearest == null:
		return

	player.global_position = nearest.global_position + Vector2(offset_x, offset_y)
	player.velocity = Vector2.ZERO
	# 用瞄准覆写口子把枪口/刀口对准敌人（截图环境没有真实鼠标）
	player.aim_override = (nearest.global_position - player.global_position).normalized()
	camera.reset_smoothing()
	await _wait(12)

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
