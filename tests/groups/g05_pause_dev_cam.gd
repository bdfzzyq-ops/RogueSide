extends TestBase

## 【task-26】测试组 g05_pause_dev_cam —— 暂停 / 开发者模式 / 相机 / 判定≤视觉
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g05_pause_dev_cam
## ```
## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。

const GROUP_ID := &"g05_pause_dev_cam"

## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）
func run_all() -> void:
	# 【`D-283`】本组咬老线性 11 房（房 0 单链单门 / 换房行为）：显式指到 `Level1.legacy_def()`。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_melee_launch_end_to_end()
	await _test_weapon_visuals_lift_with_height()
	await _test_attack_animations_fire_melee()
	await _test_pause_menu_flow()
	await _test_dev_mode_and_pickup()

func _test_melee_launch_end_to_end() -> void:
	print("[P-01：挥一刀 ⇒ 敌人被完整链路抛起]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	await _wait(3)
	player.aim_override = Vector2.RIGHT

	var katana := WeaponLibrary.create("katana")
	var enemy := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2(35.0, 0.0))
	enemy.require_line_of_sight = false
	enemy.set_physics_process(false)
	# ⚠ 必须加血：刀 6 × 1.6 = 9.6 会一击打死 6 血的近战怪（【task-39】伤害 4→6 后更要注意）
	# 那样 `_on_died()` 会把高度 reset 归零，测到的就是"死亡复位"而不是"被抛起"
	enemy.health.max_health = 200
	enemy.health.reset()
	enemy.health.is_invincible = false
	enemy.health.damage_multiplier = 1.0
	enemy.visual_height.reset_height()
	await _wait(3)

	Input.action_press("fire")
	# ⚠【task-23 / `Design/21 §1.3`】近战抬手已按"可读档"抬到 **0.10 s**（≈6~7 帧），
	# 旧注释里的"前摇 0.05s + 进入判定帧 ⇒ 等 4 帧"已过期 ⇒ **轮询等这一刀真的砍到**
	#（不写死帧数 ⇒ 不受抬手改值 / headless 物理步进漂移影响；上抛值也就更贴近真实初速）。
	var waited_hit := 0
	while enemy.health.current_health >= enemy.health.max_health and waited_hit < 30:
		waited_hit += 1
		await _wait(1)
	Input.action_release("fire")
	await _wait(1)

	_check("前提成立：刀确实砍到了（掉了血；等了 %d 帧进判定帧）" % waited_hit,
		enemy.health.current_health < enemy.health.max_health,
		"hp=%d/%d" % [enemy.health.current_health, enemy.health.max_health])
	_check("敌人被抛离地面（Hitbox→Hurtbox→Health→actor 整条链通了）",
		enemy.visual_height.is_airborne(),
		"z=%.2f z_vel=%.2f" % [enemy.visual_height.z_visual, enemy.visual_height.z_vel])
	# z_vel 每帧都在按 `visual_gravity` 衰减，而挥砍要经过前摇（`task-23` 起 = **0.10 s ≈ 6~7 帧**）、
	# 落地判定后才读到值 —— 所以实测必然比初速小几帧的量。
	# 断言写成"不超过初速、且衰减量在一个合理窗口内"，比掐死等值更稳。
	var vh := enemy.visual_height
	# ⚠【task-42 / `Design/26 §2.2`】**`p` 不写死在断言名里**：刀的值由 1.5 改成 **1.00**
	#（逐攻击上抛表），而 `expected` 本来就是**从武器现读**的 ⇒ 文案跟着数值变，数值本身不写死。
	var expected := vh.launch_v0 * katana.knockback_power
	var decay_window := vh.visual_gravity * 0.15      # 最多放宽 0.15 秒的衰减
	_check("上抛初速 = `launch_v0 × 刀的当前 knockback_power`（**从武器现读**，不写死；"
		+ "`Design/26 §2.2` 现为 %.2f ⇒ 期望 %.1f）（允许几帧衰减）" % [katana.knockback_power, expected],
		vh.z_vel <= expected + 0.5 and vh.z_vel > expected - decay_window,
		"实测 %.1f / 期望 %.1f（衰减窗口 ±%.1f）" % [vh.z_vel, expected, decay_window])

	enemy.queue_free()
	await _wait(4)
	player.aim_override = Vector2.ZERO

# ================================================================ C25 局内暂停
## 「ESC 暂停 / 恢复」+「暂停 → 设置 → 返回仍是暂停态」+「回主菜单清局」。
##
## 【为什么全程用**真实按键事件**】`Input.action_press()` 只改"轮询式"的输入状态，
## **不会**触发 `_unhandled_input` —— 而暂停 / 开发者模式 / 交互恰好都是事件式的。
## 用它测出来的"通过"是假的。所以这里用 `Input.parse_input_event()` 走完整输入管线。

func _test_weapon_visuals_lift_with_height() -> void:
	print("[C33 武器视觉随高度抬升，判定留平面]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	# ── 玩家：枪（+ 刀光登记，见 lift_paths）──
	player.set_character(CharacterData.create("ranger"))
	await _wait(3)
	var gun: Polygon2D = player.get_node("AimPivot/Gun")
	var hitbox: Hitbox = player.melee_hitbox
	var arcs: Polygon2D = player.melee_arc
	# 【task-11 更正】这里原来写死 `size() == 2`，task-11 给玩家新增了 `AimPivot/HeldWeapon`
	#（手持刀也要随高度抬升）⇒ 该数字必然过期。改成**判成员**而不是判总数：
	# 将来再加纯视觉节点（枪口焰之类）不会再撞一次，而且比"数量对"更能说明问题。
	_check("前提：玩家登记了枪与刀光两个纯视觉抬升目标（枪 / 刀光 / 手持刀）",
		player.visual_height.lift_paths.has(NodePath("AimPivot/Gun"))
		and player.visual_height.lift_paths.has(NodePath("AimPivot/MeleeArc"))
		and player.visual_height.lift_paths.size() >= 3,
		"lift_paths=%s" % str(player.visual_height.lift_paths))

	# 四个瞄准方向都要抬成"世界向上"：反向旋转补偿做错的话只有朝右那一档是对的
	for aim in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
		player.aim_override = aim
		await _wait(2)
		player.visual_height.reset_height()
		await _wait_process(1)
		var gun0 := gun.global_position
		var arc0 := arcs.global_position
		var hit0 := hitbox.global_position
		var body0 := player.body.position.y

		player.visual_height.z_visual = 20.0
		player.visual_height._apply_visual()

		var lift := gun0 - gun.global_position
		_check("C33 瞄准 %s：枪抬起 20px 且方向恒为世界向上" % str(aim),
			absf(lift.x) <= 0.01 and absf(lift.y - 20.0) <= 0.01, "lift=%s" % str(lift))
		var arc_lift := arc0 - arcs.global_position
		_check("C33 瞄准 %s：刀光同样抬起 20px" % str(aim),
			absf(arc_lift.x) <= 0.01 and absf(arc_lift.y - 20.0) <= 0.01, "lift=%s" % str(arc_lift))
		_check("C33 瞄准 %s：本体也抬了 20px（原有行为没被改坏）" % str(aim),
			absf(body0 - player.body.position.y - 20.0) <= 0.01,
			"body.y %.2f -> %.2f" % [body0, player.body.position.y])
		_check("C33 瞄准 %s：⚠ 近战判定 MeleeHitbox 一步没动（判定留平面）" % str(aim),
			hitbox.global_position.is_equal_approx(hit0),
			"hitbox %s -> %s" % [str(hit0), str(hitbox.global_position)])

	player.aim_override = Vector2.ZERO
	player.visual_height.reset_height()
	await _wait(3)

	# ── 敌人：远程的 Barrel / 近战的 Claw；⚠ 近战的 AttackHitbox 必须留平面 ──
	var ranged := _spawn_enemy(RANGED_SCENE, Vector2(500.0, 300.0))
	var melee := _spawn_enemy(MELEE_SCENE, Vector2(560.0, 300.0))
	await _wait(3)
	for pair in [[ranged, "Barrel"], [melee, "Claw"]]:
		var e: EnemyBase = pair[0]
		var node_name: String = pair[1]
		var node := e.get_node("AimPivot/" + node_name) as Node2D
		e.visual_height.reset_height()
		var before := node.global_position
		e.visual_height.z_visual = 20.0
		e.visual_height._apply_visual()
		var lift := before - node.global_position
		_check("C33 %s 的 %s 随高度抬升（世界向上 20px）" % [e.name, node_name],
			absf(lift.x) <= 0.01 and absf(lift.y - 20.0) <= 0.01, "lift=%s" % str(lift))
		e.visual_height.reset_height()

	var attack: Hitbox = melee.get_node("AimPivot/AttackHitbox")
	var attack0 := attack.global_position
	melee.visual_height.z_visual = 20.0
	melee.visual_height._apply_visual()
	_check("C33 ⚠ 近战怪的 AttackHitbox 留在平面（攻击判定不随高度走）",
		attack.global_position.is_equal_approx(attack0),
		"%s -> %s" % [str(attack0), str(attack.global_position)])
	melee.visual_height.reset_height()

	ranged.queue_free()
	melee.queue_free()
	await _wait(4)

# ================================================================ C29 fire / melee 动画
## C29 / `DECISIONS.md` D-27 / `Design/07` 07-001：ATTACK 态按武器类型播 `fire`（远程）
## 或 `melee`（近战）；**缺帧必须优雅回退 `walk`**（`AnimatedSprite2D.play()` 播不存在的
## 动画会报错并停帧 —— 接口先定、帧后到，中间态不许坏）。
##
## 【一个必须在代码里处理的现实】`State.ATTACK` 只由 `weapons.is_swinging()` 触发，
## 而它只在近战挥砍时为真 ⇒ 远程开火时状态是 MOVE，光写 ATTACK 分支则 `fire` 永不播放。
## 所以远程另有一个**纯动画窗口**（`player.gd::_fire_anim_timer`，不改状态机/移速/判定）。

func _test_attack_animations_fire_melee() -> void:
	print("[C29 fire / melee 动画分支 + 缺帧回退]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT

	var real_frames: SpriteFrames = player.body.sprite_frames
	_check("前提：player_frames.tres 已有 fire（美术 23:0x 交付）",
		real_frames.has_animation(&"fire"))
	_check("前提：player_frames.tres 已有 melee", real_frames.has_animation(&"melee"))

	# ── 近战：ATTACK 态 → melee ──
	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	await _wait(3)
	Input.action_press("fire")
	await _wait(6)                       # 前摇 0.05s ≈ 3 帧，此时已在判定帧里
	_check("C29 近战挥砍 → 播 melee（state = ATTACK）",
		player.body.animation == &"melee" and player.state == PlayerController.State.ATTACK,
		"animation=%s state=%d" % [str(player.body.animation), player.state])
	Input.action_release("fire")
	await _wait(45)                      # 等这一刀收完

	# ── 远程：开火 → fire，但**状态机仍是 MOVE**（移速手感不变）──
	player.set_character(CharacterData.create("ranger"))
	await _wait(3)
	Input.action_press("fire")
	await _wait(3)
	_check("C29 远程开火 → 播 fire", player.body.animation == &"fire",
		"animation=%s" % str(player.body.animation))
	_check("C29 开火动画没有把状态机改成 ATTACK（否则移速会被压到 28%）",
		player.state == PlayerController.State.MOVE, "state=%d" % player.state)
	Input.action_release("fire")
	await _wait(25)
	_check("C29 开火动画窗口结束后回到 idle / walk",
		player.body.animation == &"idle" or player.body.animation == &"walk",
		"animation=%s" % str(player.body.animation))

	# ── 缺帧回退：复制帧集后删掉 fire / melee，必须回退 walk 且不报错 ──
	var bare: SpriteFrames = real_frames.duplicate() as SpriteFrames
	bare.remove_animation(&"fire")
	bare.remove_animation(&"melee")
	player.body.sprite_frames = bare

	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	await _wait(3)
	Input.action_press("fire")
	await _wait(6)
	_check("C29 近战缺 `melee` 帧 → 回退 walk（不报错、不停帧）",
		player.body.animation == &"walk", "animation=%s" % str(player.body.animation))
	Input.action_release("fire")
	await _wait(45)

	player.set_character(CharacterData.create("ranger"))
	# 用**自动武器**（冲锋枪）持续开火：这样"正在开火"这件事在整个采样窗口里都成立，
	# 不然手枪只打响一帧，0.111s 后窗口就过期了 —— 那时读到 idle/walk 与回退无关。
	player.weapons.equip(0, WeaponLibrary.create("smg"))
	player.weapons.current_slot = 0
	await _wait(3)
	Input.action_press("fire")
	await _wait(3)
	# `fire` 缺帧 ⇒ 不接受开火动画，回到改动前的 MOVE 行为：站着不动 = idle
	_check("C29 远程缺 `fire` 帧 → 站着不动回退 idle（不报错、不停帧）",
		player.body.animation == &"idle", "animation=%s" % str(player.body.animation))
	# 边走边打：缺帧时是 walk（= 改动前的行为，D-27 要求"回退现状"而不是空白/停帧）
	Input.action_press("move_right")
	await _wait(20)
	_check("C29 远程缺 `fire` 帧且持续开火 + 移动 → walk",
		player.body.animation == &"walk",
		"animation=%s velocity=%.0f" % [str(player.body.animation), player.velocity.length()])
	Input.action_release("move_right")
	Input.action_release("fire")
	await _wait(45)

	player.body.sprite_frames = real_frames
	_check("用例没有污染真实帧集（原 fire / melee 仍在）",
		real_frames.has_animation(&"fire") and real_frames.has_animation(&"melee"))
	player.set_character(CharacterData.create("ranger"))
	player.aim_override = Vector2.ZERO
	await _wait(4)

# ================================================================ task-8 A2/A3/A4
## A2：捡起新武器时，被换下来的那把**掉回地面**；有空槽时不掉；开发者模式直装是例外。
##
## 【三种情形都要测】"掉落"这件事有三个分支：满槽（掉）、有空槽（不掉）、
## dev_mode 直装（不掉，`INTERFACE.md §9` 的明文例外）。只测满槽会漏掉两个。

func _test_pause_menu_flow() -> void:
	print("[C25：ESC 暂停 / 继续 / 设置覆盖层 / 回主菜单]")
	main._start_run()
	await _wait(4)
	App.last_goto = ""
	if get_tree().paused:
		main.resume_game()
	await _wait(2)

	# ── 输入动作注册（用户要求：与现有 10 个动作同一套机制）──
	_check("pause / dev_mode 都注册进了 project.godot",
		InputMap.has_action(&"pause") and InputMap.has_action(&"dev_mode"))
	_check("pause 默认绑定 = ESC", _first_keycode(&"pause") == KEY_ESCAPE,
		"实际=%d" % _first_keycode(&"pause"))
	_check("dev_mode 默认绑定 = F12", _first_keycode(&"dev_mode") == KEY_F12,
		"实际=%d" % _first_keycode(&"dev_mode"))
	_check("两个新动作都进了可重绑定清单（DefaultBindings.ALL）",
		DefaultBindings.has(&"pause") and DefaultBindings.has(&"dev_mode"))
	_check("设置界面里有中文名", DefaultBindings.label_for(&"pause") == "暂停"
		and DefaultBindings.label_for(&"dev_mode") == "开发者模式",
		"%s / %s" % [DefaultBindings.label_for(&"pause"), DefaultBindings.label_for(&"dev_mode")])

	_check("前提：起点没有暂停", not get_tree().paused)

	# ── ESC（真实事件）→ 暂停 ──
	await _press_key(KEY_ESCAPE)
	await _wait(3)
	_check("ESC → 暂停（tree.paused = true）", get_tree().paused)
	_check("暂停菜单建出来了", main.pause_menu != null and is_instance_valid(main.pause_menu))
	_check("暂停图层的 process_mode = ALWAYS（玩法冻结但菜单可交互）",
		main.pause_layer != null and main.pause_layer.process_mode == Node.PROCESS_MODE_ALWAYS,
		"process_mode=%d" % (main.pause_layer.process_mode if main.pause_layer != null else -1))

	var texts := _button_texts(main.pause_menu)
	_check("菜单正好四项：继续 / 设置 / 回主菜单 / 重新开始本局（H1 加的）",
		texts == ["继续", "设置", "回主菜单", "重新开始本局"], str(texts))
	_check("暂停菜单有可聚焦控件（纯键盘也能操作）", _has_focusable(main.pause_menu))

	# ── 玩法确实冻结 ──
	#
	# ⚠【这条用例踩过的坑，写下来免得复发】第一版把**测试节点**设成
	# `PROCESS_MODE_ALWAYS`（本意是"别被自己的暂停用例挡住"）。而 `process_mode`
	# 是**沿父链继承**的：关卡是测试节点的子节点 ⇒ 整个关卡跟着变成 ALWAYS ⇒
	# 暂停期间玩家照样跑，这条用例直接挂。
	# 现在测试节点保持默认（PAUSABLE），`main` 子树才能真正被 `tree.paused` 冻住 ——
	# 这跟真实游戏里 `main.tscn` 挂在 root 下（同样是 PAUSABLE）的环境一致。
	var x0 := player.global_position.x
	Input.action_press("move_right")
	await _wait(20)
	Input.action_release("move_right")
	_check("暂停期间玩家一动不动（玩法节点被冻住）",
		is_equal_approx(player.global_position.x, x0),
		"x %.2f -> %.2f" % [x0, player.global_position.x])

	# ── 暂停菜单仍可交互：点「设置」按钮 ──
	_check("点得到「设置」按钮", _press_button(main.pause_menu, "设置"))
	await _wait(3)
	var settings := main.pause_menu.settings_screen as MenuScreen
	_check("设置界面以**覆盖层**方式建出（不是切场景）",
		settings != null and is_instance_valid(settings))
	_check("没有发生场景切换（App.last_goto 仍为空）", App.last_goto.is_empty(),
		"last_goto=%s" % App.last_goto)
	_check("打开设置后仍然是暂停态", get_tree().paused)
	_check("设置打开时暂停菜单让出输入权（免得两个界面抢 ESC）",
		not main.pause_menu.visible and not main.pause_menu.is_processing_unhandled_input())

	# ── 设置返回 → **回到暂停态**，不是直接恢复游戏 ──
	settings._on_back()
	await _wait(3)
	_check("设置返回后设置界面被销毁", main.pause_menu.settings_screen == null)
	_check("设置返回后仍是暂停态（用户明确要求：不要直接恢复游戏）", get_tree().paused)
	_check("暂停菜单重新可见并拿回输入权",
		main.pause_menu.visible and main.pause_menu.is_processing_unhandled_input())
	_check("设置覆盖层没有偷走场景流（last_goto 仍为空）", App.last_goto.is_empty(),
		"last_goto=%s" % App.last_goto)

	# ── 暂停中再按 ESC → 继续 ──
	await _press_key(KEY_ESCAPE)
	await _wait(3)
	_check("暂停中再按 ESC → 继续（解除暂停）", not get_tree().paused)
	_check("暂停图层已销毁", main.pause_menu == null and main.pause_layer == null)

	# ── 「回主菜单」：走 App 场景流 + 正确清局 ──
	App.last_goto = ""
	main.room_index = 2
	main.run_kills = 5
	var runs_before := App.save.total_runs
	await _press_key(KEY_ESCAPE)
	await _wait(3)
	_check("前提：又暂停了", get_tree().paused)
	_check("点得到「回主菜单」按钮", _press_button(main.pause_menu, "回主菜单"))
	await _wait(3)
	_check("回主菜单走的是 App 场景流", App.last_goto == App.SCREEN_MAIN_MENU,
		"last_goto=%s" % App.last_goto)
	_check("回主菜单**先解除暂停**再切场景（否则主菜单整屏点不动）", not get_tree().paused)
	_check("回主菜单正确清局（局内计数归零）",
		main.room_index == 0 and main.run_kills == 0,
		"room=%d kills=%d" % [main.room_index, main.run_kills])
	_check("中途退出**不写存档**（只有一局结算才落盘）",
		App.save.total_runs == runs_before,
		"%d -> %d" % [runs_before, App.save.total_runs])

# ================================================================ C26 开发者模式
## 「F12 进出开发者模式」+「地上摆全部武器」+「木桩怪不动不攻击」+「F 拾取武器」。

func _test_dev_mode_and_pickup() -> void:
	print("[C26：F12 开发者模式 / 全武器 / 木桩怪 / F 拾取]")
	# 【必须先钉住角色】上一个用例（`_test_melee_launch_end_to_end`）把角色换成了武士，
	# 而武士**用不了枪**（角色特质），后面"捡霰弹枪"会因此静默失败 —— 测试之间的
	# 状态泄漏就是这么来的：不是代码坏了，是起点不对。
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	App.last_goto = ""
	_check("前提：不在开发者模式", not main.dev_mode)

	# ── F12（真实事件）→ 进入 ──
	await _press_key(KEY_F12)
	await _wait(3)
	_check("F12 → 进入开发者模式", main.dev_mode)

	var normal := Vector2(main.ARENA_W, main.ARENA_H)
	_check("开发者模式是**大房间**（比普通房间大）",
		main.arena_size.x > normal.x and main.arena_size.y > normal.y,
		"%s vs %s" % [str(main.arena_size), str(normal)])
	_check("房间尺寸仍是 32 的整数倍（砖缝对齐）",
		is_zero_approx(fmod(main.arena_size.x, 32.0)) and is_zero_approx(fmod(main.arena_size.y, 32.0)),
		str(main.arena_size))
	_check("镜头 limit 跟着换到大房间（否则镜头被旧 limit 钉住）",
		main.camera.limit_right == int(main.DEV_ARENA_W)
		and main.camera.limit_bottom == int(main.DEV_ARENA_H),
		"limit=%d,%d" % [main.camera.limit_right, main.camera.limit_bottom])

	# ── 地上摆的是**当前全部**武器（不写死）──
	# 【`D-325`】开发模式摆的是 `dev_ids()`（可掉落 + 升级链产物），不是 `all_ids()`
	var all_ids := WeaponLibrary.dev_ids()
	var pickups := _collected_pickups()
	_check("地上武器数 = 武器库全部（%d 把）" % all_ids.size(),
		pickups.size() == all_ids.size(), "实摆 %d 把" % pickups.size())
	var missing: Array[String] = []
	for id in all_ids:
		var found := false
		for p in pickups:
			if p.weapon != null and p.weapon.id == id:
				found = true
				break
		if not found:
			missing.append(id)
	_check("武器库里每一把都在地上（无遗漏）", missing.is_empty(), "缺 %s" % str(missing))

	# ── 全部敌人类型都在场，且都是木桩 ──
	var dummies := _dummy_enemies()
	var n_melee := 0
	var n_ranged := 0
	for e in dummies:
		if e is EnemyMelee:
			n_melee += 1
		elif e is EnemyRanged:
			n_ranged += 1
	_check("全部敌人类型都摆上了（有近战也有远程）", n_melee > 0 and n_ranged > 0,
		"近战 %d / 远程 %d（共 %d 只）" % [n_melee, n_ranged, dummies.size()])
	_check("场上的敌人**全部**是木桩（dummy = true）", not dummies.is_empty(),
		"一只都没有")
	_check("木桩不计入'要清掉的敌人'（开发者房间不是一局）", main.enemies_alive == 0,
		"enemies_alive=%d" % main.enemies_alive)

	# ── 木桩：不动、不攻击（同时确认它的物理处理是**开着**的）──
	var dummy: EnemyBase = null
	for e in dummies:
		if e is EnemyMelee:
			dummy = e
			break
	_check("前提：找到了近战木桩", dummy != null)
	if dummy != null:
		dummy.require_line_of_sight = false      # 不给"看不见玩家"当借口
		dummy.set_physics_process(true)          # 真要验的是"AI 在跑但不动手"，不是"处理被关了"
		dummy.health.is_invincible = false
		player.health.reset()
		player.health.is_invincible = false
		player.global_position = dummy.global_position + Vector2(26.0, 0.0)   # 贴脸（近战 attack_range 34）
		var pos0 := dummy.global_position
		var hp0 := player.health.current_health
		await _wait(80)
		_check("木桩怪**不移动**", dummy.global_position.is_equal_approx(pos0),
			"%.1f,%.1f -> %.1f,%.1f" % [pos0.x, pos0.y,
				dummy.global_position.x, dummy.global_position.y])
		_check("木桩怪**不攻击**（贴脸 1.3 秒，玩家没掉血）",
			player.health.current_health == hp0,
			"HP %d -> %d" % [hp0, player.health.current_health])
		_check("木桩怪照旧可被伤害（哑巴化没有把它变成无敌）",
			dummy.health.take_damage(1, player.global_position, false),
			"take_damage 返回 false")
		await _wait(3)

	# ── 对照组：同一种怪、不设 dummy，就会打人（**AI 没被改死**）──
	var live := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2(90.0, 0.0))
	live.require_line_of_sight = false
	live.health.is_invincible = false
	await _wait(4)
	player.health.reset()
	player.health.is_invincible = false
	player.global_position = live.global_position + Vector2(26.0, 0.0)
	var hp1 := player.health.current_health
	await _wait(110)
	_check("对照组：dummy = false 的同一只怪会打人（AI 完好，只是被开关短路）",
		player.health.current_health < hp1,
		"HP %d -> %d" % [hp1, player.health.current_health])
	live.queue_free()
	await _wait(4)

	# ── F 拾取（`interact` 的第一个真实消费点）──
	var target: WeaponPickup = null
	for p in pickups:
		if p.weapon != null and p.weapon.id == "shotgun":
			target = p
			break
	_check("前提：地上有一把霰弹枪", target != null)
	if target != null:
		# ⚠ 范围外的选点必须**垂直于那一排武器**，且别撞上别的拾取物。
		# 第一版用的是"沿排方向偏 120px"，而武器间距只有 104px ⇒ 站位其实紧挨着
		# **下一个**武器（16px），于是 `try_pickup()` 捡的是邻居 —— 用例挂了，
		# 但挂的原因是用例自己选点不对，不是"半径失效"。
		# 【`D-220`】往下 200px 原本是空地，现在那里是装备网格（0.70 起 5 排）⇒ 改成往上 260px：
		# 武器排在 0.62、装备网格在 0.70~0.83 ⇒ 只有上方还是空的。
		player.global_position = target.global_position + Vector2(0.0, -260.0)
		await _wait(3)
		_check("站在拾取范围外按 F 捡不到（半径真的在生效）", not main.try_pickup())

		player.health.reset()
		player.global_position = target.global_position + Vector2(0.0, 10.0)
		await _wait(3)
		await _press_key(KEY_F)
		await _wait(3)
		_check("F → 地上的武器被捡起来", _equipped_ids().has("shotgun"),
			"槽位=%s" % str(_equipped_ids()))
		_check("捡起来就立刻拿在手上",
			player.current_weapon() != null and player.current_weapon().id == "shotgun",
			"当前=%s" % (player.current_weapon().id if player.current_weapon() != null else "空"))
		_check("地上的那一个消失了", not is_instance_valid(target))
		_check("拾取不会把游戏卡在暂停里", not get_tree().paused)

	# ── 再按 F12 → 退出 ──
	await _press_key(KEY_F12)
	await _wait(4)
	_check("再按 F12 → 退出开发者模式", not main.dev_mode)
	_check("退出后回到普通房间尺寸", main.arena_size.is_equal_approx(normal),
		str(main.arena_size))
	_check("退出后镜头 limit 回到普通房间",
		main.camera.limit_right == int(main.ARENA_W)
		and main.camera.limit_bottom == int(main.ARENA_H),
		"limit=%d,%d" % [main.camera.limit_right, main.camera.limit_bottom])
	_check("退出后地面武器被清掉", _collected_pickups().is_empty(),
		"还剩 %d 把" % _collected_pickups().size())
	_check("退出后木桩不在场了", _dummy_enemies().is_empty())
	_check("退出后是一局的正常房间（有敌人要打）", main.enemies_alive > 0,
		"enemies_alive=%d" % main.enemies_alive)
	_check("退出后武器槽保留（大房间试出来的手感接着用）", _equipped_ids().has("shotgun"),
		"槽位=%s" % str(_equipped_ids()))

	# 收尾：恢复开局装配与正常一局，免得影响后面的用例
	player.aim_override = Vector2.ZERO
	player.airborne_hittable = true
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)

# ================================================================ C32 相机贴边夹紧
## 用户裁决（`DECISIONS.md` **D-32** / 原 Q-05）：镜头**跟随玩家**，但玩家靠近房间墙边时
## **把镜头往房间内挪**（`Camera2D.limit_*` 夹紧），**不做"真单屏"**。
## 本用例证明两件事**同时**成立：
##   ① 房间中部：屏幕中心 = 玩家位置 ⇒ 是"跟随"，不是"钉死在房间中心"；
##   ② 房间四角：屏幕中心 = 夹紧值 ⇒ 是"贴边"，视野不露出房间外。
##
## 【为什么必须有断言】`project.godot:25-26` 视口只有 640×360，房间却是 864×544
## （`main.tscn` 的 `Floor.size`）—— 两者只差 224×184px，肉眼看贴墙截图很容易把
## "夹住了"和"没夹住"看反。而 Q-05 当初打算改"真单屏"，靠的正是这个事实。
##
## 【断言用的 API】`get_screen_center_position()`（4.7.2 已实测存在，见
## `.team/tools/probe_camera2d.gd`）；再用 `get_viewport().get_canvas_transform()`
## 做**独立第二证据** —— 后者是这一帧真正画出来的世界范围，不依赖任何相机 API 口径。
##
## 【为什么还要测开发者大房间】`limit_*` 是 `_configure_camera()` 按 `arena_size`
## **拷贝出去的值**：只测 864×544 的话，`enter_dev_mode()` 换到 1600×1088 后
## "limit 没跟着换 / 换错了"这条路径无人守（T6 的 C26 用例只断言了 `limit_right` 的数值）。
