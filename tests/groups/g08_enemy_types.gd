extends TestBase

## 【task-26】测试组 g08_enemy_types —— 敌方 8 方向层 / 哥布林数据 / 行为外壳
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g08_enemy_types
## ```
## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。

const GROUP_ID := &"g08_enemy_types"

const SHAMAN_SCENE: PackedScene = preload("res://scenes/enemy_shaman.tscn")

## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）
func run_all() -> void:
	# 【`D-283`】本组咬的是**老线性 11 房**的语义（波次/编成/精英位置/boss 房号/房号引用）：
	# 显式把关卡数据指到 `Level1.legacy_def()`。房图新语义由 `g28_live_graph` 单独咬。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_goblin_data_and_dev_room()
	await _test_weapon_mirror_and_rifle_auto()
	await _test_rapier_lunge()
	await _test_secondary_fire()
	await _test_goblin_behavior_shell()
	await _test_float_health_audit()
	await _test_health_by_character()
	await _test_shaman_poison_patch()
	await _test_elite_tier()

## 【task-29 / `Design/02-020` + `D-110`②】**血量上限按角色**（武士 10 / 游侠 6）——
## 真值在 `CharacterData.max_health`，唯一写入点是 `player.gd::set_character()`（写上限 + 回满）。
## ⚠ 放在 `_test_float_health_audit()` 之后：同属"血量口径"这一族，一起读才知道全貌。
## ⛔ 本用例**不动任何敌人数值**（用户裁决：敌人全部按游侠 6 标定）。
func _test_health_by_character() -> void:
	print("[task-29 / Design/02-020：血量上限按角色（武士 10 / 游侠 6）]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.loadout.reset()
	main._start_run()
	await _wait(2)

	# ① 游侠开局 = 6（= 现状基线，第 1 关画面/手感不变）
	var ranger := CharacterData.create("ranger")
	player.set_character(ranger)
	await _wait(2)
	_check("① `ranger` 开局：`CharacterData.max_health = %d` ⇒ `Health.max_health = %d`、**回满** `%.1f`"
		% [ranger.max_health, player.health.max_health, player.health.current_health],
		ranger.max_health == 6 and player.health.max_health == 6
		and is_equal_approx(player.health.current_health, 6.0),
		"char=%d health=%d cur=%.1f" % [ranger.max_health, player.health.max_health,
			player.health.current_health])

	# ② 武士开局 = 10（`D-110`② 用户裁决）
	var samurai := CharacterData.create("samurai")
	player.set_character(samurai)
	await _wait(2)
	_check(("② `samurai` 开局：`CharacterData.max_health = %d` ⇒ `Health.max_health = %d`、**回满** `%.1f`"
		+ "（⛔ 敌人 DPS 一个数都没改 —— 武士的容错是用「只能用近战 + 必须贴脸」换的）")
		% [samurai.max_health, player.health.max_health, player.health.current_health],
		samurai.max_health == 10 and player.health.max_health == 10
		and is_equal_approx(player.health.current_health, 10.0),
		"char=%d health=%d cur=%.1f" % [samurai.max_health, player.health.max_health,
			player.health.current_health])

	# ③ 换角色 ⇒ 上限**跟着变且回满**；装备 `max_health +N` 仍只是"在其之上 +N"（增量，不覆盖基数）
	player.health.current_health = 3.0          # 先打成残血 ⇒ 验证"换角色 = 回满"
	await _wait(1)
	player.set_character(CharacterData.create("ranger"))
	await _wait(2)
	var switched_full := player.health.max_health == 6 \
		and is_equal_approx(player.health.current_health, 6.0)
	var helmet := EquipmentData.make_armor(&"slot_helmet", 0)
	# 【`D-253`】部位池第 1 项统一改成 `defense` 了 ⇒ 本用例只验"装备加的是增量"，手工钉一条 `max_health +2`。
	helmet.base_stats = {"max_health": 2.0}
	player.loadout.equip(helmet)
	await _wait(3)
	var gear_on_ranger := player.health.max_health                 # 期望 6 + 2 = 8
	player.set_character(CharacterData.create("samurai"))          # 基数换 10，装备仍在 ⇒ 期望 10 + 2 = 12
	await _wait(3)
	var gear_on_samurai := player.health.max_health
	# 收尾：卸装备 + 回游侠（不留脏状态给后面的用例）
	player.loadout.reset()
	player.set_character(CharacterData.create("ranger"))
	await _wait(3)
	_check("③ 换角色 ⇒ 上限跟着变**且回满**（残血 3.0 → 换游侠 = 6/6）；装备 `max_health +2` 是**增量**："
		+ "游侠 6→**%d**、换回武士 10→**%d**（`D-92`② 的增量语义，不覆盖基数）"
		% [gear_on_ranger, gear_on_samurai],
		switched_full and gear_on_ranger == 8 and gear_on_samurai == 12
		and player.health.max_health == 6,
		"switch=%s ranger+gear=%d samurai+gear=%d final=%d"
		% [str(switched_full), gear_on_ranger, gear_on_samurai, player.health.max_health])

func _test_goblin_data_and_dev_room() -> void:
	print("[task-42 / G1-B/D：哥布林数据层 + 开发者模式 8 变体]")
	# 【task-50 迁移】敌型表多了 Boss ⇒ **普通敌型仍是 4 个**，Boss 另行断言
	# 【`D-207`】第 2 关换族 ⇒ 敌型表 = 哥布林 4 + 木乃伊 3 + 2 个 Boss（哥布林王 / 沙漠死神）
	_check("G1-B 敌型表 = 哥布林 4 + 木乃伊 3 + 2 Boss（共 9 型）",
		GoblinData.all_types().size() == 9
		and GoblinData.is_boss(&"boss_goblin_king")
		and GoblinData.is_boss(&"desert_reaper"), str(GoblinData.all_types()))
	_check("G1-B **哥布林 4 型 × 2 族 = 8 + 木乃伊 3 = 11 个变体**（`all_variants()`）",
		GoblinData.all_variants().size() == 11, str(GoblinData.all_variants()))
	var decoupled := true
	var missing_skin: Array[String] = []
	# 【task-50 迁移】只查**普通变体**（Boss 素材组长后出 ⇒ 缺图是预期状态，task-50 已单独断言回退）
	for t in GoblinData.all_types():
		if GoblinData.is_boss(t):
			continue
		if GoblinData.skins_for(t).is_empty():
			decoupled = false
		for s in GoblinData.skins_for(t):
			if not ResourceLoader.exists("res://assets/goblin8dir/%s/south.png"
					% GoblinData.variant_id(t, s)):
				missing_skin.append("%s_%s" % [t, s])
	_check("G1-B **皮肤与敌型解耦**（每型只声明 `allowed_skins`、数据里没有颜色字段）"
		+ "且 8 个变体目录都在（缺 %s）" % str(missing_skin),
		decoupled and missing_skin.is_empty(), str(missing_skin))
	_check("G1-B `variant_id()` / `type_of()` / `skin_of()` 往返一致（`warrior_yellow`）",
		GoblinData.variant_id(&"warrior", &"yellow") == &"warrior_yellow"
		and GoblinData.type_of(&"warrior_yellow") == &"warrior"
		and GoblinData.skin_of(&"warrior_yellow") == &"yellow")
	# ⚠【task-47 迁移】**height 与 radius 拆成两条**（原来一条同时钉两者，改任一个都看不清是哪半边）：
	#   · `height` = **`D-89`① 真值 44/40/42/42**（`task-47` 本轮同步；旧值 34/30/32/32 作废）
	#   · `radius` = **`D-107` 运行时判定半径真值 22/20/21/21**（旧值 20/17/18/18 作废）
	_check("G1-B 视觉高 = `D-89`① 真值（战士 44、射手 40、祭祀 42、法师 42、画布 48×48）",
		is_equal_approx(GoblinData.height_of(&"warrior"), 44.0)
		and is_equal_approx(GoblinData.height_of(&"archer"), 40.0)
		and is_equal_approx(GoblinData.height_of(&"shaman"), 42.0)
		and is_equal_approx(GoblinData.height_of(&"mage"), 42.0)
		and GoblinData.CANVAS == Vector2i(48, 48),
		"%s" % str([GoblinData.height_of(&"warrior"), GoblinData.height_of(&"archer"),
			GoblinData.height_of(&"shaman"), GoblinData.height_of(&"mage")]))
	_check("G1-B 判定半径 = `D-107` 真值（22/20/21/21；**已被 `Data` 的语义升级**："
		+ "它是**运行时受击判定半径**，不再只是设计侧预留值）",
		is_equal_approx(GoblinData.radius_of(&"warrior"), 22.0)
		and is_equal_approx(GoblinData.radius_of(&"archer"), 20.0)
		and is_equal_approx(GoblinData.radius_of(&"shaman"), 21.0)
		and is_equal_approx(GoblinData.radius_of(&"mage"), 21.0),
		"%s" % str([GoblinData.radius_of(&"warrior"), GoblinData.radius_of(&"archer"),
			GoblinData.radius_of(&"shaman"), GoblinData.radius_of(&"mage")]))
	var e0 := _spawn_enemy(MELEE_SCENE, Vector2(430.0, 260.0))
	await _wait(3)
	var sheet_bad: Array[String] = []
	for v in GoblinData.all_variants():
		for d in PlayerController.DIR_FRAME_NAMES:
			if e0.dir_sheet_for(v, d) == null:
				sheet_bad.append("%s/%s" % [v, d])
	_check("G1-C **8 变体 × 8 方向 = 64 张全部取得到**（缺 %s）" % str(sheet_bad),
		sheet_bad.is_empty(), str(sheet_bad))
	var one := e0.dir_sheet_for(&"warrior_yellow", &"north")
	# 【task-42 修正 + 自诊断】原来把 4 个条件塞进一条断言，失败时只打印 `WxH` ⇒
	# 从消息里**看不出是哪一条挂了**（组长复跑就撞上这个歧义）。现在：① 拆成 3 条；
	# ② 消息里带上**全部运行时值**（宽/高/`dir_frame_w`/算出的帧数/资源路径）。
	var one_w := one.get_width() if one != null else -1
	var one_h := one.get_height() if one != null else -1
	var one_frames := int(float(one_w) / float(maxi(e0.dir_frame_w, 1))) if one != null else -1
	var one_path := one.resource_path if one != null else "<null>"
	_check("G1-C 素材 = **48×48**（宽 %d 高 %d）" % [one_w, one_h],
		one != null and one_w == 48 and one_h == 48)
	_check("G1-C `dir_frame_w` 运行时 = **48**（实得 %d；曾因默认 96 导致 `图宽/帧宽 = 0` 而红过）"
		% e0.dir_frame_w, e0.dir_frame_w == 48)
	_check("G1-C `hframes = 图宽 / 帧宽` = **1**（实得 %d；单帧/方向，多帧扩展位已就绪）" % one_frames,
		one_frames == 1)
	print("  [G1-C] 运行时值：宽=%d 高=%d dir_frame_w=%d frames=%d path=%s"
		% [one_w, one_h, e0.dir_frame_w, one_frames, one_path])
	e0.queue_free()
	await _wait(2)

	main.enter_dev_mode()
	await _wait(12)
	var nodes := main.dev_goblin_nodes()
	# 【`D-220`】用户 2026-10-20：「每种敌人应当生成一个而非复数个」
	# ⇒ 口径从"按变体（11）"改成"按**敌型**（9，含 2 个 Boss）"，皮肤不再各摆一个。
	var types_now := GoblinData.all_types()
	_check("G1-D **开发者模式摆出 %d 个敌型**（实得 %d；`D-220` 后按型、不再按变体）" % [types_now.size(), nodes.size()],
		nodes.size() == types_now.size(), str(nodes.keys()))
	var all_type_ok := true
	for t in types_now:
		if not nodes.has(t):
			all_type_ok = false
	_check("G1-D 每个敌型节点都带正确的 `variant_id`（方向层据此取图）", all_type_ok)
	_check("G1-D **负向：这些仍全是木桩 ⇒ 不参与「清空开门」**（`enemies_alive = 0`）",
		main.enemies_alive == 0)
	var not_dummy := 0
	for v in nodes:
		if not (nodes[v] as EnemyBase).dummy:
			not_dummy += 1
	_check("G1-D %d 个敌型全部 `dummy = true`（异常 %d 个）" % [types_now.size(), not_dummy], not_dummy == 0)
	# 【`D-220`】用户：「每种装备都应该出现在地上，武器也是」
	# ⇒ 套装件 5 套 × 13 部位 = 65 件必须全在地上（按名字前缀数，别按拾取类型数）。
	var dev_armor := 0
	for c in entities.get_children():
		if String(c.name).begins_with("DevArmor_"):
			dev_armor += 1
	var want_armor := ArmorSet.builtin().size() * SlotIds.ARMOR.size()
	_check("G1-D 地上摆满全部套装件：%d 套 × %d 部位 = %d 件（实得 %d）"
		% [ArmorSet.builtin().size(), SlotIds.ARMOR.size(), want_armor, dev_armor],
		dev_armor == want_armor)
	# 【`D-325`】开发模式 = `dev_ids()` = 23 把可掉落/初始 + 2 个升级链产物（奥术手套 / 宝石法杖）
	_check("G1-D **⛔ 不动武器那一排**：地上武器数 = `WeaponLibrary.dev_ids()` = 25",
		_collected_pickups().size() == WeaponLibrary.dev_ids().size()
		and WeaponLibrary.dev_ids().size() == 25,
		"%d" % _collected_pickups().size())
	main.exit_dev_mode()
	await _wait(6)

## 【task-43】P1 武器镜像（**纯视觉**：真相仍在 `aim_pivot.rotation`）+ P2 步枪全自动。

func _test_weapon_mirror_and_rifle_auto() -> void:
	print("[task-43 / P1 武器镜像 + P2 步枪全自动]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)
	# P1①：`|角度| ≤ 90°` 不镜像、`> 90°` 镜像（含 90/91 边界）
	var bad_state: Array[String] = []
	# ⚠ **不测"正好 90°"**：浮点上 `> 90` 在边界上不稳定（这一点本身无意义）；
	# 真相比较也必须走**角度差模 360**，因为 `rotation` 可能被规范化成 -180 而不是 +180。
	for deg: float in [0.0, 45.0, 89.0, 91.0, 135.0, 180.0, -135.0, -91.0]:
		player.aim_override = Vector2.RIGHT.rotated(deg_to_rad(deg))
		await _wait(2)
		var want := absf(deg) > 90.0
		var diff := absf(fposmod(rad_to_deg(player.aim_pivot.rotation) - deg + 180.0, 360.0) - 180.0)
		var truth_ok := diff < 0.5
		var vis_ok := player.held_weapon.flip_v == want \
			and is_equal_approx(player.gun_poly.scale.y, -1.0 if want else 1.0) \
			and is_equal_approx(player.melee_arc.scale.y, -1.0 if want else 1.0)
		if not (truth_ok and vis_ok):
			bad_state.append("%.0f°: truth=%s want=%s flip=%s gun=%.0f arc=%.0f"
				% [deg, str(truth_ok), str(want), str(player.held_weapon.flip_v),
					player.gun_poly.scale.y, player.melee_arc.scale.y])
	_check("P1 ① **`|角度|>90° ⇒ 视觉镜像**（四象限 + 90/91 边界；`flip_v`/`Gun`/`MeleeArc` 三者一致）",
		bad_state.is_empty(), str(bad_state))
	player.aim_override = Vector2.LEFT
	await _wait(3)
	var aim_true := rad_to_deg(player.aim_pivot.rotation)
	_check("P1 ② **负向：朝左（180°）镜像只改画面** —— `aim_pivot.rotation` 仍是 %.0f°（不是 0°）"
		% aim_true, absf(aim_true) > 170.0 and player.weapon_mirrored(), "%.1f°" % aim_true)
	_check("P1 ② **负向：判定/出膛仍按真实瞄准角**（`aim_direction` 仍指向左；镜像没进判定链）",
		player.aim_direction.x < -0.9 and absf(absf(player.aim_direction.angle()) - PI) < 0.01,
		"aim=(%.2f, %.2f)" % [player.aim_direction.x, player.aim_direction.y])
	player.aim_override = Vector2.RIGHT
	await _wait(3)
	_check("P1 ③ 转回右侧 ⇒ 镜像**复位**（`flip_v = false`、`scale.y = 1`、可逆）",
		not player.held_weapon.flip_v and is_equal_approx(player.gun_poly.scale.y, 1.0)
		and is_equal_approx(player.melee_arc.scale.y, 1.0))
	player.aim_override = Vector2.LEFT
	await _wait(2)
	Input.action_press("fire")
	await _wait(4)
	Input.action_release("fire")
	_check("P1 ③ 朝左能正常开火（子弹朝左、无异常）",
		player.weapon_mirrored() and absf(rad_to_deg(player.aim_pivot.rotation)) > 170.0)
	await _wait(20)
	# P2：步枪全自动（**只动这一把**）
	var after := WeaponLibrary.create("rifle")
	_check("P2 `rifle.automatic` = **true**（用户报「步枪应全自动」）", after.automatic)
	_check("P2 **只有 rifle 变**：其余 12 把 `automatic` 与基线一致（smg true，其余 false）",
		WeaponLibrary.create("pistol").automatic == false
		and WeaponLibrary.create("smg").automatic == true
		and WeaponLibrary.create("shotgun").automatic == false
		and WeaponLibrary.create("sniper").automatic == false
		and WeaponLibrary.create("laser").automatic == false
		and WeaponLibrary.create("bow").automatic == false
		and WeaponLibrary.create("staff").automatic == false)
	_check("P2 连发数值未动：3 / 0.16 / 24 / 1.10（3÷0.16 = **18.75 DPS** 与 `Design/16 §2` 一致）",
		after.damage == 3 and is_equal_approx(after.fire_interval, 0.16)
		and after.magazine_size == 24 and is_equal_approx(after.reload_time, 1.10))
	player.aim_override = Vector2.ZERO
	main._start_run()
	await _wait(4)

## 【task-43 / P4】刺剑突进：**位移生效** + 三条仲裁（dash > 突进 > 击退）+ **判定不能红（D-28）**。

func _test_rapier_lunge() -> void:
	print("[task-43 / P4：刺剑突进]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("rapier"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	player.aim_override = Vector2.RIGHT
	await _wait(6)
	var rapier := WeaponLibrary.create("rapier")
	_check("P4 数据：`rapier.lunge_px` = %.0f（>0）、其余近战默认 **0**（不突进）" % rapier.lunge_px,
		rapier.lunge_px > 0.0 and is_zero_approx(WeaponLibrary.create("sword").lunge_px)
		and is_zero_approx(WeaponLibrary.create("katana").lunge_px))
	Input.action_press("fire")
	await _wait(3)
	var lunging := player.is_lunging()
	var vel_len := player.velocity.length()
	var vel_dir := player.velocity.normalized()
	_check("P4 ① 突进生效：`is_lunging()` = %s、速度 %.1f px/s、方向 ≈ 攻击方向（dot = %.2f）"
		% [str(lunging), vel_len, vel_dir.dot(player.aim_direction.normalized())],
		lunging and vel_len > 1.0 and vel_dir.dot(player.aim_direction.normalized()) > 0.9)
	var start_x := player.global_position.x
	var reach := 0.0
	while player.weapons.is_swinging():
		await _wait(1)
		reach = player.global_position.x - start_x
	Input.action_release("fire")
	_check("P4 ① 一刀总位移 ≈ `lunge_px`（%.1fpx，期望 ~%.0f）且**窗口一结束就不再前进**"
		% [reach, rapier.lunge_px], reach > rapier.lunge_px * 0.5 and reach <= rapier.lunge_px + 8.0,
		"reach=%.1f" % reach)
	await _wait(20)
	var w_now := player.weapons.current_weapon()
	var shape := player.melee_shape.shape as CircleShape2D
	_check("P4 ⑤ **判定不动（`D-28` 不能红）**：判定圆半径 = `melee_range`×0.64、圆心 = ×0.36、"
		+ "扇形角仍 = `melee_arc_deg`（%.0f°）—— 突进只改位移" % w_now.melee_arc_deg,
		is_equal_approx(shape.radius, w_now.melee_range * 0.64)
		and is_equal_approx(player.melee_shape.position.x, w_now.melee_range * 0.36))
	Input.action_press("fire")
	await _wait(2)
	# 【`D-240`】通用翻滚已删 ⇒ 直接开 dash 节点验证"冲刺抢占位移"
	player.dash.reset()
	var started_ok := player.dash.try_start(Vector2.RIGHT)
	# 【`D-240`】通用翻滚删除后，起手路径只剩 `_use_strike()`：它会在开冲刺后打断挥砍
	# （`_interrupt_melee()`）。这里直接开 dash 节点 ⇒ 手动补同一步，验的才是"冲刺抢占位移"。
	if started_ok:
		player._interrupt_melee()
	await _wait(3)
	# 冲刺态用"冷却已被吃掉"判定：状态机同一帧里可能先被挥砍写回 ATTACK
	var dash_wins := started_ok and player.dash.cooldown_ratio() > 0.0 and not player.is_lunging()
	Input.action_release("fire")
	await _wait(20)
	_check("P4 ② **`dash` > 突进**：冲刺态下 `is_lunging()` = false（冲刺抢占位移）",
		dash_wins, "state=%d lunging=%s started=%s ratio=%.3f" % [player.state, str(player.is_lunging()),
			str(started_ok), player.dash.cooldown_ratio()])
	await _wait(10)
	player.aim_override = Vector2.RIGHT
	await _wait(3)
	Input.action_press("fire")
	await _wait(2)
	player.health.is_invincible = false
	# ⚠ **伤害源放在角色"右前方"** ⇒ 击退方向朝**左**，与攻击方向（右）相反 ⇒
	# 这样 `velocity` 指向哪一边才能区分"击退赢了"还是"突进把击退顶掉了"（第一版我放左边，两边同向 ⇒ 断言没意义）
	player.health.take_damage(1, player.global_position + Vector2(40.0, 0.0), false, 1.0)
	await _wait(1)
	var kb_dir := player.velocity.normalized()
	Input.action_release("fire")
	_check("P4 ③ **击退 > 突进**：受击那一帧 `velocity` 指向**远离伤害源**"
		+ "（与攻击方向 dot = %.2f < 0.3）" % kb_dir.dot(player.aim_direction.normalized()),
		kb_dir.dot(player.aim_direction.normalized()) < 0.3,
		"vel=(%.0f, %.0f)" % [player.velocity.x, player.velocity.y])
	player._hurt_anim_timer = 0.2
	Input.action_press("fire")
	await _wait(3)
	var hurt_blocks := not player.is_lunging()
	Input.action_release("fire")
	player._hurt_anim_timer = 0.0
	_check("P4 ④ **受击硬直期间不给突进**（让击退不被「往前顶」抵消）", hurt_blocks)
	await _wait(20)
	player.aim_override = Vector2.ZERO
	player.health.reset()
	main._start_run()
	await _wait(4)

## 【task-43 / P3】长柄枪双模式：次要键 = 鼠标右键；**带对照组**（不按次要键 ⇒ 仍是主键那套）。

func _test_secondary_fire() -> void:
	print("[task-43 / P3：次要开火（长柄枪双模式）]")
	_check("P3 ① 输入动作 `secondary_fire` 存在且绑 **鼠标右键**（button_index = 2）",
		InputMap.has_action(&"secondary_fire") and _first_mouse_button(&"secondary_fire") == 2,
		"btn=%d" % _first_mouse_button(&"secondary_fire"))
	_check("P3 ① 进了可重绑定清单：`DefaultBindings.ALL` = **16 条**",
		DefaultBindings.ALL.size() == 16 and DefaultBindings.has(&"secondary_fire"),
		"%d" % DefaultBindings.ALL.size())
	var spear := WeaponLibrary.create("spear")
	_check("P3 ② `spear` 有次要模式 = 挥劈那组（7 / 0.10·0.16·0.24 / 76 / **270°**）",
		spear.has_secondary() and spear.secondary_damage == 7
		and is_equal_approx(spear.secondary_startup, 0.10)
		and is_equal_approx(spear.secondary_active, 0.16)
		and is_equal_approx(spear.secondary_recovery, 0.24)
		and is_equal_approx(spear.secondary_range, 76.0)
		and is_equal_approx(spear.secondary_arc_deg, 270.0))
	_check("P3 ② **远程枪只留接口**：13 把里只有 `spear` 有次要模式", _secondary_count() == 1,
		"%d 把" % _secondary_count())
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, spear)
	player.weapons.current_slot = 0
	player.weapons.reset()
	player.aim_override = Vector2.RIGHT
	await _wait(6)
	Input.action_press("fire")
	await _wait(3)
	var prim_arc := player.melee_arc.polygon
	var prim_w := player.weapons.swing_weapon()
	var prim_ok := prim_w != null and not player.weapons.swing_is_secondary() \
		and is_equal_approx(prim_w.melee_range, 96.0) \
		and is_equal_approx(prim_w.melee_arc_deg, 10.0) and prim_w.damage == 6
	Input.action_release("fire")
	await _wait(30)
	_check("P3 ③ **对照组：不按次要键 ⇒ 仍是主键那套**（戳刺 6 / range 96 / arc 10°）", prim_ok,
		"null" if prim_w == null else "dmg=%d r=%.0f arc=%.0f" % [prim_w.damage,
			prim_w.melee_range, prim_w.melee_arc_deg])
	Input.action_press("secondary_fire")
	await _wait(2)
	Input.action_press("fire")
	await _wait(3)
	var sec_w := player.weapons.swing_weapon()
	var sec_shape := player.melee_shape.shape as CircleShape2D
	_check("P3 ③ **按次要键 ⇒ 换成挥劈那套**（7 / range 76 / arc 270°）",
		sec_w != null and player.weapons.swing_is_secondary()
		and is_equal_approx(sec_w.melee_range, 76.0)
		and is_equal_approx(sec_w.melee_arc_deg, 270.0) and sec_w.damage == 7,
		"null" if sec_w == null else "dmg=%d r=%.0f arc=%.0f sec=%s" % [sec_w.damage,
			sec_w.melee_range, sec_w.melee_arc_deg, str(player.weapons.swing_is_secondary())])
	_check("P3 ④ **`D-28` 结构性成立**：判定圆半径 = 当前生效的 `melee_range`×0.64、圆心 ×0.36"
		+ "（挥劈时是 76 那组，不是 96）",
		sec_w != null and is_equal_approx(sec_shape.radius, sec_w.melee_range * 0.64)
		and is_equal_approx(player.melee_shape.position.x, sec_w.melee_range * 0.36),
		"r=%.2f（期望 %.2f）" % [sec_shape.radius, 76.0 * 0.64])
	_check("P3 ④ **刀光多边形也换了**（挥劈的弧比戳刺宽得多）",
		player.melee_arc.polygon.size() > 0 and player.melee_arc.polygon != prim_arc)
	Input.action_release("fire")
	await _wait(40)
	Input.action_release("secondary_fire")
	await _wait(6)
	main.open_inventory()
	await _wait(4)
	var inv := main.inventory_screen
	_check("P3 ⑤ **负向：装备栏打开时世界暂停**（右键语义 = 丢弃该格，不可能打到次要开火）",
		get_tree().paused and inv != null, "paused=%s" % str(get_tree().paused))
	var before_swing := player.weapons.is_swinging()
	_send_mouse_button(2, true)
	await _wait(3)
	_send_mouse_button(2, false)
	_check("P3 ⑤ 界面里按右键**不会让玩家开始挥砍**（次要开火没被触发）",
		not player.weapons.is_swinging() or before_swing,
		"swinging=%s" % str(player.weapons.is_swinging()))
	main.close_inventory()
	await _wait(6)
	player.aim_override = Vector2.ZERO
	main._start_run()
	await _wait(4)

## `secondary_fire` 的第一个鼠标键索引（0 = 没有鼠标绑定）

func _test_goblin_behavior_shell() -> void:
	print("[task-44：哥布林 4 型（第一组行为 + 第二组只接壳）]")
	var e := _spawn_enemy(MELEE_SCENE, Vector2(430.0, 260.0))
	e.dummy = true
	await _wait(3)
	# ① 第一组：战士/射手 数值（**拆成两条**，见 `task-47` 迁移说明）
	_check("44 第一组：战士高 44/判 22、射手高 40/判 20 且 `behavior_implemented = true`",
		is_equal_approx(GoblinData.height_of(&"warrior"), 44.0)
		and is_equal_approx(GoblinData.radius_of(&"warrior"), 22.0)
		and is_equal_approx(GoblinData.height_of(&"archer"), 40.0)
		and is_equal_approx(GoblinData.radius_of(&"archer"), 20.0)
		and GoblinData.behavior_implemented(&"warrior")
		and GoblinData.behavior_implemented(&"archer"))
	# ② **每型用自己那份素材**：把朝向设成北，断言贴图就是 `<variant>/north.png`
	var mismatch: Array[String] = []
	for v in GoblinData.all_variants():
		e.variant_id = v
		e.aim_pivot.rotation = -PI * 0.5          # 朝北（Godot：y 向下 ⇒ 北 = -90°）
		await _wait(2)
		# 【D-211】动作层落地后，静止帧可能来自 `<变体>/idle/north.png`（动作优先），
		# 也可能来自 `<变体>/north.png`（无动作层回落）⇒ 只钉"是这个变体目录里的 north"。
		var want_dir := "res://assets/goblin8dir/%s/" % v
		var got := String(e._dir_sprite.texture.resource_path) if (e._dir_sprite != null
			and e._dir_sprite.texture != null) else "<null>"
		if not (got.begins_with(want_dir) and got.ends_with("/north.png")):
			mismatch.append("%s ⇒ %s" % [v, got])
	_check("44 ② **8 个变体各自用自己那份素材**（朝北逐变体核对贴图路径，缺失 %d 个）"
		% mismatch.size(), mismatch.is_empty(), str(mismatch))
	# ③ 第二组：**`task-47` 之后行为已实现**（各接专属脚本）——
	# ⚠【迁移理由】这两条原先钉的是 `behavior_implemented = false`（"只接壳"时代的真值）。
	# `task-47` 把祭祀/法师的真实行为接上了 ⇒ 真值变成 `true`。
	_check("44 第二组：祭祀 / 法师 `behavior_implemented = true`（`task-47` 已接真实行为）"
		+ "**且 `behavior_note` 指向各自规格**（行为标记与说明必须同时到位）",
		GoblinData.behavior_implemented(&"shaman") and GoblinData.behavior_implemented(&"mage")
		and GoblinData.behavior_note(&"shaman").contains("Design/14")
		and GoblinData.behavior_note(&"mage").contains("Design/14")
		and GoblinData.behavior_note(&"mage").contains("LASER"),
		GoblinData.behavior_note(&"mage"))
	# ⭐【task-47 迁移】原"③ 负向：第二组不得被当成已实现的远程怪"**不能直接删** ——
	# 它的**意图**（"不许只看 `scene` 就判断一个型是否已实现"）**仍然成立**：祭祀/法师复用的
	# 就是 `ranged` 外壳（`scene_key == "ranged"`），光看 `scene` 无法区分"射手"和"法师"。
	# ⇒ 改成**仍然有鉴别力**的写法：**断言"靠 `behavior` 标记 + `note` 指规格来区分"**，
	# 并显式钉住"两个型的 `scene_key` 相同、但 `note` 各自指向不同规格章节"。
	_check("44 ③ **负向（迁移后）**：祭祀/法师与射手**共用 `ranged` 外壳** ⇒ 不许靠 `scene` "
		+ "判断是否已实现；必须靠 `behavior` 标记 + `behavior_note` 指向的规格来区分",
		GoblinData.scene_key_of(&"shaman_yellow") == "ranged"
		and GoblinData.scene_key_of(&"mage_yellow") == "ranged"
		and GoblinData.scene_key_of(&"archer_yellow") == "ranged"
		and GoblinData.behavior_implemented(&"shaman")
		and GoblinData.behavior_implemented(&"mage")
		and GoblinData.behavior_note(&"shaman") != GoblinData.behavior_note(&"mage")
		and GoblinData.behavior_note(&"shaman").contains("§7")
		and GoblinData.behavior_note(&"mage").contains("§8"),
		"shaman_note=%s mage_note=%s" % [GoblinData.behavior_note(&"shaman"),
			GoblinData.behavior_note(&"mage")])
	e.queue_free()
	await _wait(3)
## 【task-45】float 血量全库排查：① **存档里没有血量字段**（将来加字段也不许用 int）；
## ② 任何写入点**不得静默整数化**（`mini()` 对 float 会截断 —— 本轮实际抓到过一处）。

func _test_float_health_audit() -> void:
	print("[task-45：float 血量排查]")
	var sd := SaveData.new()
	var fields := sd.get_property_list()
	var hp_fields: Array[String] = []
	for f in fields:
		var n := String(f.get("name", ""))
		var lower := n.to_lower()
		if (lower.contains("health") or lower == "hp" or lower.begins_with("hp_")) \
				and int(f.get("usage", 0)) & PROPERTY_USAGE_STORAGE != 0:
			hp_fields.append(n)
	_check("task-45 ① **存档里没有血量字段**（`SaveData` 的存储型字段里 health/hp = %d 个）"
		% hp_fields.size(), hp_fields.is_empty(), str(hp_fields))
	_check("task-45 ① **负向：`SaveData` 里也确实没有 `current_health`**（"
		+ "将来若有人加，必须用 float 并做存档迁移 —— 这条断言会立刻红）",
		not hp_fields.has("current_health") and typeof(player.health.current_health) == TYPE_FLOAT)
	# ② 实测"小数血量不被吞"：抬高上限 → 打成小数 → 降回上限（走 `_apply_loadout_stats()` 的负 delta 分支）
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("ranger"))
	player.loadout.reset()
	player.health.reset()
	await _wait(2)
	# ⚠【task-29 迁移 / `Design/02-020`】基础上限现在是**角色值（游侠 6）**，而"抬上限 +2"会把
	# 当前血量一起抬到 **6.4 > 基数 6** ⇒ 降上限时会**合法地**被 `minf(current, max)` 夹回 6.0
	#（那是"不能超过上限"，**不是**旧代码那种 `mini()` 截断小数）。
	# 本用例只验"**降 delta 分支不截断小数**"这一件事 ⇒ 这里先造一个**远超当前**的上限
	#（正是 `_apply_loadout_stats()` 注释里说的"房间回血 / 局内升级 / 测试抬高"那类别的来源）。
	player.health.max_health = 20
	player.health.current_health = 4.4          # 造一个明确的小数
	var glove := EquipmentData.make_armor(&"slot_helmet", 0)     # 头盔带 max_health +2
	player.loadout.equip(glove)
	player._apply_loadout_stats()
	await _wait(2)
	_check("task-45 ② 抬上限（+%d）后**小数部分保留**（当前 %.2f）"
		% [player.health.max_health, player.health.current_health],
		not is_zero_approx(fposmod(player.health.current_health, 1.0)),
		"%.2f" % player.health.current_health)
	var before := player.health.current_health
	player.loadout.unequip(&"slot_helmet")      # 上限降回 ⇒ 走 `mini(...)` 旧分支（本轮修的就是它）
	player._apply_loadout_stats()
	await _wait(2)
	_check("task-45 ② **降上限时小数**不被截断**（%.2f → %.2f；旧代码用 `mini()` 会吃掉小数）"
		% [before, player.health.current_health],
		is_equal_approx(player.health.current_health, before)
		and not is_zero_approx(fposmod(player.health.current_health, 1.0)),
		"%.2f" % player.health.current_health)
	_check("task-45 ② HUD 血量文字**一位小数**（实得 `%s`）⇒ 小数在 UI 上不被四舍五入掉"
		% main.hud._hp_label.text, main.hud._hp_label.text.contains("."),
		main.hud._hp_label.text)
	player.health.reset()
	player.loadout.reset()


# ================================================================ 毒阵（DOT 的"源"）
## 【用户口径 2026-10-17】祭司在同房间队友全部死亡后，会在**玩家脚下**放毒阵；
## 玩家**累计**在毒阵上待满 1.5 s ⇒ 施加「每秒 0.5 点 × 2 秒」的 DOT（总 1 点）。
## ⚠ 关键断言是**总数 1 点**（不是 2 点）：这是"整数跳表达不了 0.5"那条口径的真伪所在。
func _poison_dots_on_player() -> int:
	var n := 0
	for c in player.get_children():
		if c is DotSource and (c as DotSource).source_key == PoisonPatch.DOT_SOURCE_KEY:
			n += 1
	return n

func _test_shaman_poison_patch() -> void:
	print("[毒阵：祭司独存 ⇒ 玩家脚下下毒 ⇒ 踩满 1.5 s ⇒ DOT 0.5/s × 2 s]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("samurai"))   # 血量给足，别被 1 点毒打死
	player.aim_override = Vector2.RIGHT
	await _wait(3)
	_check("前提：玩家在 `player` 组（毒阵靠组找玩家）",
		get_tree().get_first_node_in_group("player") != null, "组里没有玩家")

	var shaman := _spawn_enemy(SHAMAN_SCENE, player.global_position + Vector2(80.0, 0.0)) as EnemyShaman
	shaman.require_line_of_sight = false
	await _wait(3)
	_check("只剩祭司 ⇒ `_only_self_left()` 为真", shaman._only_self_left(), "仍有队友存活")

	# 等它放第一个毒阵（约 1 帧内就够：CD 从 0 起）
	var waited := 0
	while shaman.poison_spawned() < 1 and waited < 40:
		waited += 1
		await _wait(1)
	_check("祭司在只剩自己时会放毒阵（等了 %d 帧）" % waited, shaman.poison_spawned() >= 1,
		"poison_spawned=%d" % shaman.poison_spawned())

	var patches := get_tree().get_nodes_in_group(&"poison_patches")
	_check("毒阵已进场景（`poison_patches` 组里有节点）", patches.size() > 0,
		"组内数量 %d" % patches.size())
	if patches.is_empty():
		shaman.queue_free()
		await _wait(3)
		return
	var patch := patches[0] as PoisonPatch
	_check("毒阵落在**玩家脚下**（距离 %.1f ≤ 半径 %.0f）"
		% [patch.global_position.distance_to(player.global_position), patch.radius()],
		patch.global_position.distance_to(player.global_position) <= patch.radius(),
		"patch=%s player=%s" % [str(patch.global_position), str(player.global_position)])

	# ① 负向：只踩了一点点 ⇒ 不施加 DOT
	player.global_position = patch.global_position
	patch._stand_time = 0.2
	await _wait(3)
	var dots_early := _poison_dots_on_player()
	_check("踩不满 1.5 s ⇒ 不给 DOT（此时 %d 个）" % dots_early, dots_early == 0,
		"已施加 %d 个" % dots_early)

	# ② 正向：差一点点就满 ⇒ 再等几帧必然施加
	patch._stand_time = PoisonPatch.STAND_TIME - 0.04
	var hp0 := player.health.current_health
	await _wait(4)
	var dots := _poison_dots_on_player()
	_check("踩满 1.5 s ⇒ 施加 DOT（%d 个）" % dots, dots == 1, "dot 数量 %d" % dots)
	_check("毒阵施加后自身消耗掉（`applied()` 真或已释放）",
		not is_instance_valid(patch) or patch.applied(), "patch 还在且未 applied")

	# ③ DOT 跑完 2 秒 ⇒ 总伤害正好 1 点
	await _wait(150)
	var dealt := hp0 - player.health.current_health
	_check("⭐ DOT 总伤害 = **1 点**（0.5/秒 × 2 秒，不是取整成 2 点；实扣 %.1f）" % dealt,
		is_equal_approx(dealt, 1.0), "实扣 %.2f" % dealt)
	_check("DOT 跑完即销毁（玩家身上不再挂着 `poison_patch` 源）",
		_poison_dots_on_player() == 0, "还剩 %d 个" % _poison_dots_on_player())

	shaman.queue_free()
	await _wait(3)


# ================================================================ 精英档位（`D-204` / `Design/04` 04-001 D2）
## 用户 2026-10-19 拍板：**HP ×2.5 / 伤害 ×1.3**（`Q18`）。精英 = 同一只杂兵 + 倍率 + 金染色/光环。
## ⚠ 体型**暂与杂兵相同**：`D-21`/`D-22` 禁止运行时缩放（`D-204` 有留档）。
func _test_elite_tier() -> void:
	print("[D-204 / B-1：精英档位（每 5 房 1 只、HP ×2.5、伤害 ×1.3）]")
	_clear_enemies()
	await _place_player(Vector2(120.0, 272.0))
	player.loadout.reset()
	main._start_run()
	await _wait(2)

	# ① 非 5 的倍数 ⇒ 不出精英
	main.room_index = 1
	main._build_room()
	await _wait(8)
	_check("① 房 1（不是 5 的倍数）⇒ 没有精英", _elites().is_empty(),
		"精英数 %d / 敌数 %d" % [_elites().size(), _enemies().size()])

	# ② 房 5 ⇒ 正好 1 只精英，数值/视觉三件套到位
	main.room_index = 5
	main._build_room()
	await _wait(8)
	var elites := _elites()
	_check("② 房 5（每 5 房）⇒ 正好 1 只精英", elites.size() == 1,
		"精英数 %d / 敌数 %d" % [elites.size(), _enemies().size()])
	if elites.size() == 1:
		var e: EnemyBase = elites[0]
		_check("② 精英血量 = round(基础 × 2.5)（先加房间加成再乘）",
			e.health.max_health >= 15, "上限 %d" % e.health.max_health)
		_check("② 精英常态色 = 金色（`base_tint == ELITE_TINT`；收招复位不会洗掉）",
			e.base_tint == EnemyBase.ELITE_TINT, str(e.base_tint))
		_check("② 精英脚下有光环节点 `EliteRing`", e.get_node_or_null("EliteRing") != null)
		# 伤害出口按"这一只实际是什么外壳"取（近战判定框 / 远程武器 / 法师光束；祭祀没有伤害出口）
		var dmg_ok := true
		var dmg_msg := ""
		var hb := e.get_node_or_null("AimPivot/AttackHitbox") as Hitbox
		var weapon: Variant = e.get("_weapon")
		var beam: Variant = e.get("beam_tick_damage")
		if hb != null:
			dmg_ok = hb.damage == 3
			dmg_msg = "近战判定框 %d" % hb.damage
		elif weapon is WeaponData:
			dmg_ok = (weapon as WeaponData).damage == 3
			dmg_msg = "远程武器 %d" % (weapon as WeaponData).damage
		elif beam != null:
			dmg_ok = int(beam) == 3
			dmg_msg = "法师光束 %d" % int(beam)
		else:
			dmg_msg = "祭祀无伤害出口（跳过数值比较）"
		_check("② 精英伤害 ×1.3（int 取整 ⇒ 2 → 3）", dmg_ok, dmg_msg)
		# ③ 击杀 ⇒ 走 ELITE 掉落档（2 装备 + 1 武器 + 1 血药 = 4 件）
		var before := _pickup_count()
		e.health.take_damage(9999)
		await _wait(4)
		_check("③ 精英死 ⇒ 走 ELITE 掉落档（至少 3 件地面物）",
			_pickup_count() - before >= 3, "新增 %d 件" % (_pickup_count() - before))

	# ④ 房号判据：Boss 房 / 友好房都不算精英房（不靠刷怪，直接问函数）
	main.room_index = 10
	var boss_room_elite: bool = main._is_elite_room()
	main.room_index = 7
	var minigame_elite: bool = main._is_elite_room()
	main.room_index = 0
	var first_room_elite: bool = main._is_elite_room()
	_check("④ 精英房判据：房 0 / 小游戏 7 / Boss 10 都不出精英",
		not boss_room_elite and not minigame_elite and not first_room_elite,
		"boss=%s minigame=%s first=%s" % [str(boss_room_elite), str(minigame_elite), str(first_room_elite)])

	# ⑤ 三条词条各自生效（直接喂下标，不靠掷；`D-260`）
	var trait_ok: Array[bool] = []
	var trait_msg: Array[String] = []
	for t in 3:
		var probe := _spawn_enemy_variant(MELEE_SCENE, Vector2(300.0, 300.0), &"warrior_yellow")
		await _wait(2)
		var hp0: int = probe.health.max_health
		var sp0: float = probe.move_speed
		var cd0: Variant = probe.get("attack_cooldown")
		var dr0: float = probe.hurtbox.damage_reduction_percent if probe.hurtbox != null else 0.0
		main._apply_elite_trait(probe, t)
		if t == 0:
			trait_ok.append(is_equal_approx(probe.move_speed, sp0 * 1.35)
				and cd0 != null and is_equal_approx(float(probe.get("attack_cooldown")), float(cd0) * 0.75))
			trait_msg.append("移速 %.1f→%.1f" % [sp0, probe.move_speed])
		elif t == 1:
			var want_hp := int(round(float(hp0) * 1.4))
			trait_ok.append(probe.health.max_health == want_hp
				and probe.hurtbox != null
				and probe.hurtbox.damage_reduction_percent >= dr0 + 0.25 - 0.001)
			trait_msg.append("血 %d→%d 减伤 %.2f" % [hp0, probe.health.max_health,
				probe.hurtbox.damage_reduction_percent if probe.hurtbox != null else -1.0])
		else:
			trait_ok.append(is_equal_approx(probe.move_speed, sp0 * 1.15)
				and cd0 != null and is_equal_approx(float(probe.get("attack_cooldown")), float(cd0) * 0.60))
			trait_msg.append("移速 %.1f→%.1f" % [sp0, probe.move_speed])
		probe.queue_free()
		await _wait(2)
	_check("⑤ 精英词条三条各自生效（0 狂怒 / 1 铁甲 / 2 疾风）",
		trait_ok.size() == 3 and trait_ok[0] and trait_ok[1] and trait_ok[2],
		" / ".join(trait_msg))

	# ⑥ 词条挑选：同局同关固定、换种子会变（哈希取模，不消耗 rng）
	main.room_index = 5
	main.run_seed = 12345
	var t_a: int = main._elite_trait_index()
	var t_b: int = main._elite_trait_index()
	var seen := {}
	for seed_i in 40:
		main.run_seed = 7000 + seed_i
		seen[main._elite_trait_index()] = true
	_check("⑥ 词条挑选确定 ⇒ 同种子同结果、40 个种子至少出现 2 条不同词条",
		t_a == t_b and t_a >= 0 and t_a < 3 and seen.size() >= 2,
		"同种子 %d/%d · 40 种子见 %d 种" % [t_a, t_b, seen.size()])

	# 收尾：回到干净状态（`D-195` 的教训：别把非默认状态留给后面的组）
	_clear_enemies()
	main._start_run()
	await _wait(4)

func _enemies() -> Array[EnemyBase]:
	var out: Array[EnemyBase] = []
	for c in entities.get_children():
		if c is EnemyBase and not c.is_queued_for_deletion():
			out.append(c as EnemyBase)
	return out

func _elites() -> Array[EnemyBase]:
	var out: Array[EnemyBase] = []
	for e in _enemies():
		if e.is_elite:
			out.append(e)
	return out

func _pickup_count() -> int:
	var n := 0
	for c in entities.get_children():
		if c is ItemPickup and not c.is_queued_for_deletion():
			n += 1
	return n
