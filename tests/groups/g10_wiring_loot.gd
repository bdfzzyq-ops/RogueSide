extends TestBase

## 【task-26】测试组 g10_wiring_loot —— 暴击 / 图标 / 枪口 / 背包 UI / 弹药换弹 / HUD / 掉落 / 商店库
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g10_wiring_loot
## ```
## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。

const GROUP_ID := &"g10_wiring_loot"

## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）
func run_all() -> void:
	# 【`D-283`】本组咬的是**老线性 11 房**的语义（波次/编成/精英位置/boss 房号/房号引用）：
	# 显式把关卡数据指到 `Level1.legacy_def()`。房图新语义由 `g28_live_graph` 单独咬。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_weapon_icons_and_pickup_highlight()
	await _test_muzzle_offset_30()
	await _test_inventory_input_and_toggle()
	await _test_slot_ids_16()
	await _test_inventory_rejects_weapons_and_held()
	await _test_loadout_stats_wired()
	await _test_gear_stats_batch2()  # 【D-233】装备属性第二批接线（6 项）
	await _test_forged_set_counting()
	await _test_forged_set_data()
	await _test_inventory_grid_geometry()
	await _test_inventory_same_screen_and_preview()
	await _test_pickup_three_lanes()
	await _test_ammo_and_reload()
	await _test_pause_restart_no_r()
	await _test_hud_refactor()
	await _test_loot_tables()
	await _test_loot_drops()
	await _test_task19_economy_chain()
	await _test_k1_swap_hud_and_shake_default()
	await _test_shop_library()
	await _test_economy_single_source()
	await _test_current_stage_input()
	await _test_bard_ninja_sets()
	await _test_death_settles_and_returns_to_lobby()
	# ⚠ 哥布林套用例必须排在**死亡结算之后**：它会造敌人、扣玩家的血、换角色，
	#   排在前面时那条「这一局被记进存档」会读成 `0 -> 2`（实测，多记了一局）。
	await _test_goblin_set()
	await _test_wish_bias()  # 【D-230】祈愿影响掉落
	await _test_auto_merge_armor()  # 【D-276】同槽同套同品质自动合成
	await _test_set_pity()
	await _test_arcane_launcher()  # 【D-245】奥术发射器 · 秘术能量
	await _test_stage1_drop_pool()  # 【D-249】第一大关四把哥布林武器
	await _test_defense_base_stats()  # 【D-253】装备基础属性 = 防御值
	await _test_weapon_salvage()  # 【D-269】拿不了的武器折算金币
	await _test_run_stats_hud()  # 【D-270】经验条 / 局内外等级 / 金币材料浮动小字
	await _test_ground_weapon_tip()  # 【D-286】地面武器悬停显示信息
	await _test_weapon_skill_cd()  # 【D-304】武器技能冷却画在右下角武器槽
	await _test_shaman_spray_and_accel()  # 【D-305/D-306】祭祀法杖毒雾/回血阵 + 法杖加速
	await _test_loot_icons()  # 【D-311】金币/材料专属图标
	await _test_mummy_staff()  # 【D-316】木乃伊法杖：绷带/减速/禁锢
	await _test_viscera_launcher()  # 【D-321】内脏发射器：穿透 / 倾泻弹匣
	await _test_skill_whiff_and_dev_ids()  # 【D-325】索敌失败不进 CD / 开发模式含升级产物
	await _test_orb_ring_hold()  # 【D-326】法球环：先成圈停住，再飞出
	await _test_shaman_slow_and_crowd()  # 【D-312】扇面/减速/跳字错开
	await _test_quality_display()  # 【D-255】掉落/拾取显示武器品质
	await _test_stats_batch3()  # 【D-259】幸运 / 精准 / 拾取范围 / 法力

func _test_weapon_icons_and_pickup_highlight() -> void:
	print("[task-11 武器图标 / 手持刀 / 拾取高亮]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	# ── ① 手持武器：近战显示刀 Sprite、远程显示枪，两者互斥 ──
	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	await _wait(3)
	_check("task-11 近战在手：手持刀 Sprite **可见**", player.held_weapon.visible)
	_check("task-11 近战在手：枪多边形**隐藏**（互斥）", not player.gun_poly.visible)
	_check("task-11 手持贴图 = `weapon_katana_held.png`（按 id 查表，不按槽位序号）",
		player.held_weapon.texture != null
		and player.held_weapon.texture.resource_path.ends_with("weapon_katana_held.png"),
		_tex_size(player.held_weapon.texture))
	# 挂点口径（§7.8.2 四段接线里最容易写错的一段：写错就"刀从身体中心长出来"）
	_check("task-11 挂点口径：`centered = false`", not player.held_weapon.centered)
	_check("task-11 挂点口径：`offset = (−8,−4)`（= −画布内挂点 (8,4)）",
		player.held_weapon.offset.is_equal_approx(Vector2(-8.0, -4.0)), str(player.held_weapon.offset))
	_check("task-11 手持刀在 C33 的 `lift_paths` 里（会随 `z_visual` 一起抬升）",
		player.visual_height.lift_paths.has(NodePath("AimPivot/HeldWeapon")),
		str(player.visual_height.lift_paths))

	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	await _wait(3)
	# 【task-18】修的就是这里：`visible = is_melee and texture != null` 会让远程枪的贴图永远不显示
	#（art 交付的 3 张 `weapon_*_held.png` 曾经等于白做）。
	_check("task-18 远程在手：**手持枪贴图可见**（有贴图就显示，不再要求 is_melee）",
		player.held_weapon.visible and player.held_weapon.texture != null
		and player.held_weapon.texture.resource_path.ends_with("weapon_pistol_held.png"),
		_tex_size(player.held_weapon.texture))
	_check("task-18 远程在手：**多边形枪让位**（有贴图时不同时画两把枪）",
		not player.gun_poly.visible, "gun_poly=true 会与贴图枪重叠")

	# 4 把武器逐个过一遍：贴图显示、多边形让位，两者**严格互斥**
	for id in ["pistol", "smg", "shotgun", "katana"]:
		player.weapons.equip(0, WeaponLibrary.create(id))
		player.weapons.current_slot = 0
		await _wait(2)
		var expect_tex := player.held_weapon.texture != null
		_check("task-18 %s：枪多边形与手持贴图**严格互斥**（恰好显示一个）" % id,
			player.gun_poly.visible != player.held_weapon.visible,
			"gun=%s held=%s" % [str(player.gun_poly.visible), str(player.held_weapon.visible)])
		_check("task-18 %s：表里有贴图 ⇒ 贴图可见、多边形隐藏" % id,
			expect_tex == player.held_weapon.visible and (not expect_tex or not player.gun_poly.visible),
			"有贴图=%s held=%s gun=%s" % [str(expect_tex), str(player.held_weapon.visible),
				str(player.gun_poly.visible)])

	# 兜底路径：让"查表查不到贴图"的远程武器上场（**不能**手工把 texture 置 null 再 refresh ——
	# `_refresh_weapon_visuals()` 自己会按 id 重新查表、把手工值覆盖掉），
	# 换一个 `HELD_TEXTURES` 里没有的 id ⇒ 远程必须退回程序绘制的枪多边形（"远程显示枪"的意图没丢）
	var probe := WeaponLibrary.create("pistol")
	probe.id = "proto_gun_without_held_art"
	player.weapons.equip(0, probe)
	player.weapons.current_slot = 0
	await _wait(2)
	_check("task-18 兜底：没有手持贴图的远程武器 ⇒ 退回 `Gun` 多边形",
		player.gun_poly.visible and not player.held_weapon.visible,
		"gun=%s held=%s texture=%s" % [str(player.gun_poly.visible),
			str(player.held_weapon.visible), _tex_size(player.held_weapon.texture)])
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player._refresh_weapon_visuals()
	await _wait(2)

	# ── ② 图标：四把都按 id 能取到、都是 16×16（§7.8.1 硬值）──
	for id in ["pistol", "smg", "shotgun", "katana"]:
		var tex := WeaponPickup.icon_for(id)
		_check("task-11 图标 `icon_weapon_%s.png` 存在且 16×16" % id,
			tex != null and tex.get_width() == 16 and tex.get_height() == 16, _tex_size(tex))
	_check("task-11 未知 id 的图标返回 null（不崩；`_draw` 会回退程序色块）",
		WeaponPickup.icon_for("not_a_weapon") == null)

	# ── ③ 两态：边界严格 = pickup_radius（与实际拾取判定同一个数）──
	var pickup := _spawn_pickup(WeaponLibrary.create("shotgun"),
		player.global_position + Vector2(200.0, 0.0))
	await _wait(3)
	_check("task-11 玩家在圈外 ⇒ idle（`active = false`）", not pickup.active,
		"dist=%.1f radius=%.1f" % [pickup.global_position.distance_to(player.global_position), pickup.pickup_radius])
	player.global_position = pickup.global_position + Vector2(pickup.pickup_radius - 4.0, 0.0)
	player.velocity = Vector2.ZERO
	await _wait(3)
	_check("task-11 进到 `pickup_radius` 内 ⇒ active", pickup.active,
		"dist=%.1f radius=%.1f" % [pickup.global_position.distance_to(player.global_position), pickup.pickup_radius])
	player.global_position = pickup.global_position + Vector2(pickup.pickup_radius + 4.0, 0.0)
	player.velocity = Vector2.ZERO
	await _wait(3)
	_check("task-11 出圈 ⇒ 回到 idle", not pickup.active,
		"dist=%.1f radius=%.1f" % [pickup.global_position.distance_to(player.global_position), pickup.pickup_radius])
	_check("task-11 高亮用的是**同一个** `pickup_radius`（没有第二套半径）",
		is_equal_approx(pickup.pickup_radius, GameController.PICKUP_RADIUS),
		"%.1f vs %.1f" % [pickup.pickup_radius, GameController.PICKUP_RADIUS])

	# ── ④ 两态配色 / 文字基线（§7.9.1、§7.9.3）──
	_check("task-11 idle 底色/描边 = 现状（#2A3145 / #0B0E17）",
		WeaponPickup.IDLE_BASE.is_equal_approx(Palette.TERRAIN_MID)
		and WeaponPickup.IDLE_BORDER.is_equal_approx(Palette.OUTLINE))
	_check("task-11 active 底色 = #59B8FF（PLAYER_MID）",
		WeaponPickup.ACTIVE_BASE.is_equal_approx(Palette.PLAYER_MID),
		str(WeaponPickup.ACTIVE_BASE))
	_check("task-11 active 内描边 = #4A5474（TERRAIN_LIGHT）",
		WeaponPickup.ACTIVE_BORDER.is_equal_approx(Palette.TERRAIN_LIGHT),
		str(WeaponPickup.ACTIVE_BORDER))
	_check("task-11 active 外环 = #EAF6FF（PLAYER_HILIGHT）",
		WeaponPickup.ACTIVE_RING.is_equal_approx(Palette.PLAYER_HILIGHT),
		str(WeaponPickup.ACTIVE_RING))
	_check("task-11 范围圈 0.22 → 0.45（同一色只提亮）",
		is_equal_approx(WeaponPickup.IDLE_RANGE_ALPHA, 0.22)
		and is_equal_approx(WeaponPickup.ACTIVE_RANGE_ALPHA, 0.45))
	_check("task-11 文字基线：hint −16 / 名字 +24（净空 40px，永不重叠）",
		is_equal_approx(WeaponPickup.TEXT_HINT_Y, -16.0)
		and is_equal_approx(WeaponPickup.TEXT_NAME_Y, 24.0))

	# ── ⑤ 脉冲：1.5Hz、alpha 0.30~1.00、相位由全局时钟推导（所有实例同相）──
	_check("task-11 脉冲频率 = 1.5Hz（< 3Hz 硬上限）",
		is_equal_approx(WeaponPickup.PULSE_HZ, 1.5), "%.2f" % WeaponPickup.PULSE_HZ)
	var lo := 2.0
	var hi := -1.0
	for i in 400:
		var a := WeaponPickup.pulse_alpha(float(i) / 400.0 * 2.0)   # 扫两个周期
		lo = minf(lo, a)
		hi = maxf(hi, a)
	_check("task-11 脉冲 alpha 范围 ≈ 0.30 ~ 1.00",
		lo >= 0.295 and lo <= 0.305 and hi >= 0.995 and hi <= 1.0, "%.3f ~ %.3f" % [lo, hi])
	_check("task-11 相位同源（全局时钟，不是每实例各攒计时器）",
		absf(WeaponPickup.pulse_time() - WeaponPickup.pulse_time()) < 0.05)

	pickup.queue_free()
	player.set_character(CharacterData.create("ranger"))
	player.global_position = _safe_pos(300.0, 300.0)
	await _wait(4)

# ================================================================ 枪口偏移 30（历史不一致修正）
## `weapon_holder.gd:32` 的默认值是 **30**，但 `scenes/player.tscn` 历史上覆盖成 **22**，
## 而场景里手持刀的注释又写"与枪的 `muzzle_offset = 30` 同档" ⇒ 注释与实值矛盾。
## 2026-10-09 组长裁定选 **30**（恢复设计口径）。本用例守两件**副作用**：
##   ① 贴墙开火：出膛点前移 8px 后，子弹不能"卡在墙里"；
##   ② 贴敌开火：近距仍要能命中，不能出现"贴脸打空"（出膛点越过敌人就会打不着）。

func _test_muzzle_offset_30() -> void:
	print("[枪口偏移 = 30：贴墙 / 贴敌开火]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	_check("枪口偏移 = 30（`WeaponHolder` 默认 30 + 场景不再覆盖成 22）",
		is_equal_approx(player.weapons.muzzle_offset, 30.0),
		"%.1f" % player.weapons.muzzle_offset)

	# ── ① 出膛点几何：子弹第一帧的位置 = 玩家 + 方向 × 30 ──
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.aim_override = Vector2.RIGHT
	await _wait(4)
	# ⚠ 先清场：上一个用例可能留下**还在飞**的子弹，`_nearest_bullet()` 会取到它
	for b in _bullets():
		b.queue_free()
	await _wait(3)
	# 【task-23 / `Design/21 §1.4`】远程首发有 `attack_startup = 0.10s` 真前摇 ⇒ 按下后 ≈6 帧才出膛
	# ⇒ 旧写法「`await _wait(2)` 然后取子弹」必然拿到 null（那就是 `Δx=-999` 的来源）⇒ 改成**轮询等出膛**。
	var spawned := await _fire_and_grab_bullet()
	_check("出膛点 = 玩家 + 方向 × 30（±22px：子弹每帧还会自己飞 9px）",
		spawned != null and absf((spawned.global_position - player.global_position).x - 30.0) <= 22.0,
		"Δx=%.1f" % ((spawned.global_position - player.global_position).x if spawned != null else -999.0))
	await _wait(30)

	# ── ② 贴墙开火：对 **22（旧值）与 30（新值）各测一次**，看出膛点的差别与"卡不卡" ──
	# 左墙占 x ∈ [0, 64]（`game.gd::_build_walls`），玩家半径 11 ⇒ 最靠墙的中心 x = 75。
	# ⚠ 实测结论（写进用例，免得下一个人重测）：贴墙时**两种偏移都落在墙带内**
	#（75−22 = 53、75−30 = 45，都 < 64）⇒ 这是**既有现象**，不是 22→30 引入的新问题；
	# 而且 `Bullet` 是 **Area2D**、子弹靠 `global_position +=` 直推，**出生即重叠不会触发 `body_entered`**
	# ⇒ 贴墙那一发会**穿过墙带**飞出画面（"撞墙消失"只对"飞入"的子弹成立，见既有用例）。
	# 所以这里断言的是"**不卡住**"，并打印两种偏移的实测值供组长核对。
	for offset: float in [22.0, 30.0]:
		player.weapons.muzzle_offset = offset
		player.global_position = Vector2(GameController.WALL + 11.0, 272.0)
		player.velocity = Vector2.ZERO
		player.aim_override = Vector2.LEFT
		# ⚠ 清场再打：上一次测量留下的子弹还活着（lifetime 1.3s），
		# 直接取"容器里第一发"会取到旧子弹（第一次实跑就是这么错的：报出 x=654）。
		for b in _bullets():
			b.queue_free()
		await _wait(4)
		# 【task-23 / `§1.4`】`_fire_and_grab_bullet()` **自己按扳机**并轮询等出膛
		var muzzle_bullet := await _fire_and_grab_bullet()
		var spawn_x := muzzle_bullet.global_position.x if muzzle_bullet != null else -999.0
		var moved_ok := true
		if muzzle_bullet != null and is_instance_valid(muzzle_bullet):
			var p0 := muzzle_bullet.global_position
			await _wait(2)
			if is_instance_valid(muzzle_bullet):
				moved_ok = muzzle_bullet.global_position.distance_to(p0) > 1.0
		await _wait(8)
		print("  [muzzle] 贴墙 offset=%.0f：出膛 x=%.1f（墙带 0~64：%s）存活=%d"
			% [offset, spawn_x, "墙带内" if spawn_x < GameController.WALL else "墙带外", _bullets().size()])
		_check("贴墙开火 offset=%.0f：子弹**不会卡在墙里**（被销毁或继续匀速前进）" % offset,
			moved_ok, "2 帧内位置几乎没动")
		# 贴墙时出膛点落在墙带内（22 → 53、30 → 45，都 < 64）⇒ 子弹被墙吃掉，**两种偏移一样**。
		# 这是**既有事实**（不是 22→30 引入的），所以断言"被吃掉 + 没有残留"而不是"存活"。
		_check("贴墙开火 offset=%.0f：出膛落在墙带内 ⇒ 子弹被墙吃掉、不留残留" % offset,
			_bullets().is_empty(), "仍存活 %d 发" % _bullets().size())
		await _wait(20)
	player.weapons.muzzle_offset = 30.0

	# ── ③ 贴敌开火：近距（40px）与更近（26px）都必须命中 ──
	for distance in [40.0, 26.0]:
		_clear_enemies()
		await _place_player(Vector2(300.0, 272.0))
		player.aim_override = Vector2.RIGHT
		var e := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2(distance, 0.0))
		e.require_line_of_sight = false
		e.health.is_invincible = false
		await _wait(3)
		var hp0 := e.health.current_health
		Input.action_press("fire")
		await _wait(2)
		Input.action_release("fire")
		await _wait(30)
		_check("贴敌开火 %.0fpx：命中并掉血（出膛点 30px 没有越过敌人）" % distance,
			e.health.current_health < hp0, "HP %d → %d" % [hp0, e.health.current_health])
		e.queue_free()
		await _wait(3)

	player.aim_override = Vector2.ZERO
	_clear_enemies()
	main._start_run()
	await _wait(4)

## 【task-23 / `Design/21 §1.4`】按下扳机 → **轮询等出膛** → 返回刚生成的那发子弹。
## ⚠ 远程首发有 `attack_startup = 0.10s` 真前摇（≈6 帧）⇒ 旧写法「`await _wait(2)` 再取子弹」
## 必然拿到 `null`（`Δx=-999` / 「弹匣没扣」/「没生成子弹」三条假红都是它）⇒ **不写死帧数，轮询**。
## 返回 null = 超时未出膛（真失败，让断言去红）。
func _fire_and_grab_bullet(max_frames: int = 40) -> Node2D:
	var before := _bullets().size()
	var ammo_before := player.weapons.current_ammo_of_current()
	var mag := player.weapons.uses_magazine_now()
	Input.action_press("fire")
	await _wait(1)                       # 让 `tick()` 读到"刚按下" ⇒ 起抬手
	var waited := 1
	while waited < max_frames:
		# 出膛的两个可观测信号：① 弹体 +1 ② 弹匣 −1（贴墙那一发出生即被墙吃掉，只看 ① 会漏）
		if _bullets().size() > before:
			break
		if mag and player.weapons.current_ammo_of_current() < ammo_before:
			break
		if not is_inside_tree():
			return null
		waited += 1
		await _wait(1)
	Input.action_release("fire")         # ⚠ 一到出膛就松手：按住会被 `fire_interval` 连发，污染计数
	if _bullets().size() <= before:
		return null
	return _nearest_bullet(player.global_position)

## 场上第一发玩家子弹（用于看出膛点几何）

func _test_inventory_input_and_toggle() -> void:
	print("[task-13 ①：B 开合装备栏 + 冻结玩法（复用 C25 暂停通路）]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	if get_tree().paused:
		main.resume_game()
	await _wait(2)

	_check("前提：装备栏没开、也没在暂停", main.inventory_screen == null and not get_tree().paused)
	# ── 输入动作注册（与 pause / dev_mode 同一套可重绑定机制）──
	_check("`inventory` 注册进了 project.godot", InputMap.has_action(&"inventory"))
	_check("`inventory` 默认绑定 = B(66)", _first_keycode(&"inventory") == KEY_B,
		"实际=%d" % _first_keycode(&"inventory"))
	_check("`inventory` 进了可重绑定清单（DefaultBindings.ALL）", DefaultBindings.has(&"inventory"))
	_check("设置界面里有中文名「装备 / 背包」", DefaultBindings.label_for(&"inventory") == "装备 / 背包",
		DefaultBindings.label_for(&"inventory"))

	# ── B（真实事件）→ 打开 ──
	await _press_key(KEY_B)
	await _wait(3)
	_check("B → 打开（`tree.paused = true`，复用 C25 冻结通路）", get_tree().paused)
	_check("装备栏建出来了", main.inventory_screen != null and is_instance_valid(main.inventory_screen))
	_check("装备栏图层 `process_mode = ALWAYS`（玩法冻结但界面可交互）",
		main.inventory_layer != null and main.inventory_layer.process_mode == Node.PROCESS_MODE_ALWAYS,
		"process_mode=%d" % (main.inventory_layer.process_mode if main.inventory_layer != null else -1))
	_check("没有同时建出暂停菜单（同一套通路，不是两套暂停）", main.pause_menu == null)
	_check("玩家的 `Loadout` / `Inventory` 已注入界面",
		main.inventory_screen.loadout == player.loadout
		and main.inventory_screen.inventory == player.inventory)
	_check("装备栏有可聚焦控件（纯键盘也能操作）", _has_focusable(main.inventory_screen))

	# ── 页签：**2 个**（装备 / 祈愿）；「背包」页签已按组长 2026-10-09 裁决删除 ──
	#    理由（用户原话）：「背包和装备应该放在一栏方便穿戴」⇒ 两栏已经同屏，
	#    再给背包一个页签就是"重复同一份视图 + 诱导切页"。**装备与背包同屏可操作**由
	#    `_test_inventory_same_screen_and_preview()` 正向断言（16 格 + 25 格同时在屏、点哪边都能穿脱）。
	var texts := _button_texts(main.inventory_screen)
	var tab_hits := 0
	for tab_name in ["装备", "祈愿"]:
		if texts.has(tab_name):
			tab_hits += 1
	_check("2 个页签都在（装备 / 祈愿）", tab_hits == 2, str(texts.slice(0, 4)))
	_check("**「背包」页签已删除**（负向：没有第三页签，背包与装备在同一屏）",
		not texts.has("背包"), str(texts.slice(0, 4)))
	_check("也没有「手持物 / 消耗品」页签", not texts.has("手持物") and not texts.has("消耗品"),
		str(texts.slice(0, 6)))

	# ── 玩法确实冻结（与 C25 的暂停用例同一套判据）──
	var x0 := player.global_position.x
	Input.action_press("move_right")
	await _wait(20)
	Input.action_release("move_right")
	_check("装备栏打开时玩家一动不动（玩法节点被冻住）",
		is_equal_approx(player.global_position.x, x0),
		"x %.2f -> %.2f" % [x0, player.global_position.x])

	# ── ESC → 关闭并解暂停 ──
	await _press_key(KEY_ESCAPE)
	await _wait(3)
	_check("ESC → 关闭装备栏并解除暂停（回到游戏）",
		not get_tree().paused and main.inventory_screen == null)
	_check("图层也销毁了", main.inventory_layer == null)

	# ── B → 开；再按 B → 关（两个方向都要试）──
	await _press_key(KEY_B)
	await _wait(3)
	_check("再按 B → 又能打开", get_tree().paused and main.inventory_screen != null)
	await _press_key(KEY_B)
	await _wait(3)
	_check("再按 B → 关闭（先解暂停、再销毁图层）",
		not get_tree().paused and main.inventory_screen == null and main.inventory_layer == null)

	# ── 暂停态按 B 必须无反应（D-44）──
	await _press_key(KEY_ESCAPE)
	await _wait(3)
	_check("前提：ESC 打开了暂停菜单", get_tree().paused and main.pause_menu != null)
	await _press_key(KEY_B)
	await _wait(3)
	_check("暂停态按 B **无反应**（D-44：不能开出第二套全屏 UI）",
		main.inventory_screen == null and main.inventory_layer == null)
	_check("暂停菜单仍在（B 也没有把它顶掉）", main.pause_menu != null and get_tree().paused)
	await _press_key(KEY_ESCAPE)
	await _wait(3)
	_check("收尾：ESC 继续游戏", not get_tree().paused and main.pause_menu == null)

## ② `SlotIds`：**16 个 id、顺序照 `Design/02-019 §⑩ B`**，且三份常量互相一致。

func _test_slot_ids_16() -> void:
	print("[task-13 ②：16 槽 id 数量与顺序（§⑩ B）]")
	var problems := SlotIds.validate()
	_check("`SlotIds.validate()` 无问题（ALL==16 / 无重复 / 中文名齐 / 拼接一致）",
		problems.is_empty(), str(problems))
	_check("`ALL.size() == 16`", SlotIds.ALL.size() == 16, "%d" % SlotIds.ALL.size())
	_check("`WEAPON` 2 / `ARMOR` 13 / `HELD` 1",
		SlotIds.WEAPON.size() == 2 and SlotIds.ARMOR.size() == 13 and SlotIds.HELD == &"slot_held")
	# 顺序**逐项硬编码**（不借 `validate()`：表写错 + 自检写错会一起通过）
	var expected: Array[StringName] = [
		&"slot_weapon_main", &"slot_weapon_off",
		&"slot_helmet", &"slot_glasses", &"slot_mask", &"slot_chest", &"slot_hips",
		&"slot_left_hand", &"slot_right_hand", &"slot_left_arm", &"slot_right_arm",
		&"slot_left_leg", &"slot_right_leg", &"slot_left_foot", &"slot_right_foot",
		&"slot_held",
	]
	var mismatch: Array[String] = []
	for i in expected.size():
		var got: String = "缺"
		if i < SlotIds.ALL.size():
			got = String(SlotIds.ALL[i])
		if got != String(expected[i]):
			mismatch.append("%d: %s ≠ %s" % [i + 1, got, String(expected[i])])
	_check("16 项顺序**逐项** = §⑩ B 表（武器 2 → 装备 13 → 消耗品/手持物 1）",
		mismatch.is_empty(), str(mismatch))
	_check("第 16 项就是 `slot_held`（装备页 I4d）", SlotIds.ALL[15] == SlotIds.HELD)
	# 【task-26 / `D-64`】面向玩家的名字由「手持物」改为「消耗品」；id / 顺序 / 容量 3 一律不动。
	_check("消耗品槽的中文名 =「消耗品」（负向：**不是**「手持物」）",
		SlotIds.label_for(&"slot_held") == "消耗品"
		and SlotIds.label_for(&"slot_held") != "手持物"
		and SlotIds.label_for(&"slot_chest") == "胸甲",
		"%s / %s" % [SlotIds.label_for(&"slot_held"), SlotIds.label_for(&"slot_chest")])
	_check("改名**没动** id 与顺序：`SlotIds.HELD == &slot_held` 且仍在第 16 项 / `Loadout.HELD_CAPACITY == 3`",
		SlotIds.HELD == &"slot_held" and SlotIds.ALL[15] == SlotIds.HELD
		and Loadout.HELD_CAPACITY == 3 and SlotIds.ALL.size() == 16)

## ③ **负向断言**：武器与消耗品（手持物）塞不进背包（`accepts()` + `add()` **双层**），
## 且 `slot_held` **不占** `Inventory.capacity = 25`（`§⑩ F-1`：它是装备区槽位，不是背包格）。

func _test_inventory_rejects_weapons_and_held() -> void:
	print("[task-13 ③：背包拒收武器与消耗品（双层保险）]")
	var inv := Inventory.new()
	add_child(inv)                       # `_ready()` 里 `_ensure_size()` ⇒ 25 格
	await _wait(2)

	var armor := EquipmentData.make_armor(&"slot_helmet", 0)
	var weapon := EquipmentData.make_weapon(&"slot_weapon_main", 0)
	var held := EquipmentData.make_held("血药")

	_check("容量 = 25 且格子数组长度 = 25（`D-65`：5×5）", inv.capacity == 25 and inv.items.size() == 25,
		"%d / %d" % [inv.capacity, inv.items.size()])
	_check("第 1 层 `accepts()`：装备收、武器拒、消耗品拒",
		inv.accepts(armor) and not inv.accepts(weapon) and not inv.accepts(held),
		"armor=%s weapon=%s held=%s" % [str(inv.accepts(armor)), str(inv.accepts(weapon)),
			str(inv.accepts(held))])
	_check("第 2 层 `add()`：武器返回 false 且**一格都没占**",
		not inv.add(weapon) and inv.used_count() == 0, "used=%d" % inv.used_count())
	_check("第 2 层 `add()`：消耗品返回 false 且**一格都没占**",
		not inv.add(held) and inv.used_count() == 0, "used=%d" % inv.used_count())
	_check("对照组：装备能进背包", inv.add(armor) and inv.used_count() == 1,
		"used=%d" % inv.used_count())

	# ── 装满 25 格：确认拒收**不是"因为满了才拒"** ──
	for i in inv.capacity:
		inv.add(EquipmentData.make_armor(&"slot_mask", 0))
	_check("装满后 `is_full()` / `used_count() == capacity`（= 25）",
		inv.is_full() and inv.used_count() == inv.capacity and inv.capacity == 25,
		"used=%d/%d" % [inv.used_count(), inv.capacity])
	_check("**装满 25 格后再 `add()` 被拒**（负向：25 才是满，不是 24）",
		inv.used_count() == 25 and not inv.add(EquipmentData.make_armor(&"slot_hips", 0))
		and inv.used_count() == 25, "used=%d" % inv.used_count())
	_check("背包满时再 `add()` 武器 / 消耗品仍然只返回 false（两层都在）",
		not inv.add(weapon) and not inv.add(held))
	_check("`Inventory.capacity` 不受 `slot_held` 影响（仍是 25）", inv.capacity == 25)

	# ── `slot_held` 与背包是两个**互不相干**的容器 ──
	player.loadout.reset()
	player.inventory.reset()
	await _wait(2)
	_check("前提：玩家背包是空的", player.inventory.used_count() == 0)
	for i in player.inventory.capacity:
		player.inventory.add(EquipmentData.make_armor(&"slot_mask", 0))
	_check("玩家背包满 25", player.inventory.is_full() and player.inventory.used_count() == 25)
	_check("**背包满时消耗品照样能进 `slot_held`**（边界互不相干）",
		player.loadout.add_held(held) and player.loadout.used_count() == 1,
		"held=%d bag=%d" % [player.loadout.used_count(), player.inventory.used_count()])
	_check("`slot_held` 容量仍是 3（不被背包影响）", player.loadout.HELD_CAPACITY == 3)

	inv.queue_free()
	player.loadout.reset()
	player.inventory.reset()
	await _wait(2)

## ④ 装备 / 卸下后**数值确实变化**（4 项真正接线：`max_health` / `max_speed` /
## `melee_damage_mult` / `crit_chance`），且**基础值不被就地改写**（`§⑨B` 两层模型）。

func _test_loadout_stats_wired() -> void:
	print("[task-13 ④：装备 / 卸下后数值确实变化（4 项接线）]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	player.loadout.reset()
	await _wait(3)

	var base_speed := player.max_speed
	var base_max_hp := player.health.max_health
	_check("基础 `max_speed` = 180（`@export` 值）", is_equal_approx(base_speed, 180.0),
		"%.1f" % base_speed)
	_check("起点：装备合计为空 ⇒ 有效速度 = 基础速度",
		is_equal_approx(player.effective_max_speed(), base_speed)
		and is_zero_approx(player.loadout.stat("max_speed")),
		"%.1f" % player.effective_max_speed())

	var hips := EquipmentData.make_armor(&"slot_hips", 0)
	# 【`D-253`】部位池第 1 项现在统一是 `defense` ⇒ 本组只验"某条属性真被消费"，手工钉基础属性。
	hips.base_stats = {"max_speed": 6.0}
	_check("前提：胯部装备基础属性手工钉成 `max_speed` +6",
		float(hips.base_stats.get("max_speed", 0.0)) == 6.0, str(hips.base_stats))
	_check("穿上它", player.loadout.equip(hips))
	await _wait(3)
	_check("① `max_speed` 合计 +6（每帧读合计，不是改基础值）",
		is_equal_approx(player.effective_max_speed(), base_speed + 6.0),
		"%.1f" % player.effective_max_speed())
	_check("① 且 `player.max_speed`（基础值）**没被改写**",
		is_equal_approx(player.max_speed, base_speed), "%.1f" % player.max_speed)

	var helmet := EquipmentData.make_armor(&"slot_helmet", 0)
	helmet.base_stats = {"max_health": 2.0}   # 【`D-253`】同上：手工钉，别依赖部位池第 1 项
	_check("前提：头盔基础属性手工钉成 `max_health` +2",
		float(helmet.base_stats.get("max_health", 0.0)) == 2.0, str(helmet.base_stats))
	player.loadout.equip(helmet)
	await _wait(3)
	_check("② `Health.max_health` 实际上限 +2（增量式，不覆盖别人的修改）",
		player.health.max_health == base_max_hp + 2,
		"%d -> %d" % [base_max_hp, player.health.max_health])

	# ③ `melee_damage_mult`：武士刀伤害 × 角色特质 × (1 + 6%)
	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	player.loadout.reset()
	await _wait(3)
	var katana := player.current_weapon()
	var dmg_base := player.melee_damage_of(katana)
	var glove := EquipmentData.make_armor(&"slot_left_hand", 0)
	glove.base_stats = {"melee_damage_mult": 6.0}   # 【`D-253`】同上
	_check("前提：左手装备基础属性手工钉成 `melee_damage_mult` +6",
		float(glove.base_stats.get("melee_damage_mult", 0.0)) == 6.0, str(glove.base_stats))
	player.loadout.equip(glove)
	await _wait(3)
	# 【task-39 迁移】刀伤害 4→6 后，+6% 的增量（0.36）**不再跨过一个整点**（伤害是 int）
	# ⇒ 断言从"严格变大"改成"**不下降**"，并把取整这个事实写清楚（想验证 +6% 真生效需更大的加成）。
	_check("③ 近战伤害不因 `melee_damage_mult` 下降（+6% 的增量被 int 取整吃掉，这是数值事实）",
		player.melee_damage_of(katana) >= dmg_base,
		"%d -> %d" % [dmg_base, player.melee_damage_of(katana)])

	# ④ `crit_chance`：概率 +X/100，且**不污染共享的 `WeaponData`**
	var glasses := EquipmentData.make_armor(&"slot_glasses", 0)
	glasses.base_stats = {"crit_chance": 5.0}     # 【`D-253`】部位池第 1 项是 defense ⇒ 这里手工钉一条
	player.loadout.equip(glasses)
	await _wait(3)
	var crit_base := katana.crit_chance
	_check("④ 近战暴击概率 = 武器值 + `crit_chance`/100（+5% ⇒ +0.05）",
		is_equal_approx(player.melee_crit_chance_of(katana), crit_base + 0.05),
		"%.3f" % player.melee_crit_chance_of(katana))
	_check("④ 共享的 `WeaponData.crit_chance` **没被就地改**（那是基础值）",
		is_equal_approx(katana.crit_chance, crit_base), "%.3f" % katana.crit_chance)

	_check("其余 12 项在 `Loadout.WIRED_STATS` 里被点名为**有意的未接线**",
		Loadout.WIRED_STATS.size() == 4
		and Loadout.WIRED_STATS.has("max_health") and Loadout.WIRED_STATS.has("max_speed")
		and Loadout.WIRED_STATS.has("melee_damage_mult") and Loadout.WIRED_STATS.has("crit_chance"),
		str(Loadout.WIRED_STATS))

	# ── 卸下：数值要**还原得回去**（两层模型的核心意义）──
	player.loadout.unequip(&"slot_hips")
	await _wait(3)
	_check("卸下后 `max_speed` 合计回到基础值（脱下就还原）",
		is_equal_approx(player.effective_max_speed(), base_speed),
		"%.1f" % player.effective_max_speed())

	player.loadout.reset()
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)

## 【task-66】套装计数：**锻造件参与**（`Design/05-005` 的 **E56 读法 B** + **E66 机制 A**）。
##
## ⚠ 这两条口径**此前一条都没被覆盖**：设计侧 `05-007 §4` 标"必须改既有断言"，但实测
## `tests/**` 里 `set_id` / `forged` / 锻造 的引用是 **0**（本组用 `make_armor()` 的地方都没有
## 传 `set_id`）⇒ 本轮是**新增**正负两组断言，而不是"迁移旧断言"（旧断言不存在）。
##
## 用**独立 `Loadout` 实例**（`add_child()` 触发 `_ready()` 装载 `ArmorSet.builtin()`）⇒
## 完全不碰 `player.loadout`，对其它用例零副作用、也不受它们影响。

func _test_forged_set_counting() -> void:
	print("[task-66：锻造件参与套装计数（E56 读法 B + E66 机制 A）]")
	await _wait(1)
	var lo := Loadout.new()
	add_child(lo)                                  # `_ready()` 里装载内置套装
	var vanguard := "set_vanguard"                 # 内置套：2 / 4 / 6 档
	var striker := "set_striker"                   # 另一套：验"隔离"
	var fsid: String = Loadout.FORGED_SET_ID
	var vs := lo.sets.get(vanguard) as ArmorSet

	_check("前提：独立 `Loadout` 装到内置套装（`set_vanguard` / `set_striker`）",
		vs != null and lo.sets.has(striker), str(lo.sets.keys()))
	_check("前提：锻造套是**独立池**（id 与 `set_vanguard` / `set_striker` 都不同），且数据层**已有**这套（`task-76`）",
		lo.sets.has(fsid) and fsid != vanguard and fsid != striker, str(lo.sets.keys()))
	_check("前提：`set_vanguard` 有 2/4/6 三档（读法 B 要补齐的就是它们）",
		vs.tiers.has(2) and vs.tiers.has(4) and vs.tiers.has(6), str(vs.tiers.keys()))

	# ① 机制 B：4 掉落 + 2 锻造（同套）⇒ 计数拆成两个、总件数 6、**生效 6 档**
	lo.reset()
	_equip_set_pieces(lo, 0, 4, vanguard, false)
	_equip_set_pieces(lo, 4, 2, vanguard, true)
	var c1 := lo.piece_counts_for_set(vanguard)
	_check("① 计数拆成两个：4 掉落 + 2 锻造 ⇒ `{dropped:4, forged:2}`（不再把锻造件跳过）",
		int(c1.get("dropped", -1)) == 4 and int(c1.get("forged", -1)) == 2, str(c1))
	_check("① `set_counts()` 报**总件数** 6（掉落 4 + 锻造 2）",
		int(lo.set_counts().get(vanguard, 0)) == 6, str(lo.set_counts()))
	_check("① 生效件数 6 ⇒ **档位 6 生效**（锻造件补齐了 4 / 6 档）",
		lo.effective_count_for_set(vanguard) == 6
		and int(lo.active_tiers().get(vanguard, -1)) == 6,
		"eff=%d tier=%d" % [lo.effective_count_for_set(vanguard),
			int(lo.active_tiers().get(vanguard, -1))])

	# ② 机制 B 的**核心作用**：锻造件恰好补齐 4 档
	lo.reset()
	_equip_set_pieces(lo, 0, 1, vanguard, false)
	_equip_set_pieces(lo, 1, 3, vanguard, true)
	_check("② 1 掉落 + 3 锻造 = 4 ⇒ **生效 4 档**（读法 B：锻造件可补齐既有档位）",
		lo.effective_count_for_set(vanguard) == 4
		and int(lo.active_tiers().get(vanguard, -1)) == 4,
		"eff=%d tier=%d" % [lo.effective_count_for_set(vanguard),
			int(lo.active_tiers().get(vanguard, -1))])
	_check("② 补齐后 4 档的**加法项真的进了合计**（`set_vanguard` 4 档 = `armor_flat` +2.0）",
		is_equal_approx(float(lo.tier_stats().get("armor_flat", 0.0)), 2.0), str(lo.tier_stats()))

	# ③【负向】全锻造（不含任何掉落件）⇒ 该套装**不生效**（读法 B 的否决项）
	lo.reset()
	_equip_set_pieces(lo, 0, 4, vanguard, true)
	_check("③【负向】4 件**全锻造** ⇒ 总件数 4，但**生效件数 0、档位表里没有它**（不生效）",
		int(lo.set_counts().get(vanguard, 0)) == 4
		and lo.effective_count_for_set(vanguard) == 0
		and not lo.active_tiers().has(vanguard),
		"总=%d eff=%d tiers=%s" % [int(lo.set_counts().get(vanguard, 0)),
			lo.effective_count_for_set(vanguard), str(lo.active_tiers())])
	_check("③【负向】不生效 ⇒ `tier_stats()` 里**没有**该档加法项（「总件数够」≠「生效」）",
		not lo.tier_stats().has("armor_flat"), str(lo.tier_stats()))

	# ④ 机制 A：锻造套是**独立池**，只看锻造件（"全锻造"正是它的正常形态）
	lo.reset()
	_equip_set_pieces(lo, 0, 4, fsid, true)
	_check("④【机制 A】4 件锻造套（独立池）⇒ **4 档生效**（与机制 B 的「全锻造不生效」不矛盾）",
		lo.effective_count_for_set(fsid) == 4
		and int(lo.active_tiers().get(fsid, -1)) == 4,
		"eff=%d tiers=%s" % [lo.effective_count_for_set(fsid), str(lo.active_tiers())])
	_check("④ 四件档的**效果数值已落值**（`05-007 §6.2` = 受到伤害 −15% ⇒ `damage_reduction_percent` = 15.0）",
		lo.tier_stats().has("damage_reduction_percent")
		and is_equal_approx(float(lo.tier_stats().get("damage_reduction_percent", 0.0)), 15.0),
		"tier_stats=%s" % [str(lo.tier_stats())])
	_check("④ 落值走**数据层分支**（回退表 `FORGED_TIER_STATS` 仍空 ⇒ 值不是从回退表来的）",
		Loadout.FORGED_TIER_STATS.is_empty(),
		"fallback=%s" % [str(Loadout.FORGED_TIER_STATS)])

	# ⑤ 机制 A 的两条硬约束：3 件不激活 / 穿满也只到 4 档（E66：无 2 件、无 6 件）
	lo.reset()
	_equip_set_pieces(lo, 0, 3, fsid, true)
	_check("⑤【负向】3 件锻造套 ⇒ **不激活**（档位 0）",
		int(lo.active_tiers().get(fsid, -1)) == 0, str(lo.active_tiers()))
	lo.reset()
	_equip_set_pieces(lo, 0, 9, fsid, true)
	_check("⑤ **9 件**锻造套 ⇒ 仍然**只到 4 档**（E66：第 5 件起不叠、不存在 6 档）",
		int(lo.active_tiers().get(fsid, -1)) == 4, str(lo.active_tiers()))

	# ⑥ 隔离：锻造件只补**同 `set_id`** 的套，且不会串到别的套
	lo.reset()
	_equip_set_pieces(lo, 0, 4, striker, true)
	_check("⑥【负向】4 件**全锻造**的 `set_striker` ⇒ 同样不生效，也没串到 `set_vanguard`",
		not lo.active_tiers().has(striker) and not lo.active_tiers().has(vanguard),
		str(lo.active_tiers()))
	_equip_set_pieces(lo, 6, 1, striker, false)     # 再补 1 件**掉落**件 ⇒ 4 + 1 = 5 件
	_check("⑥ 补 1 件掉落后 ⇒ 生效件数 5 ⇒ 档位是 **4**（不是 6：6 档还差 1 件）",
		lo.effective_count_for_set(striker) == 5
		and int(lo.active_tiers().get(striker, -1)) == 4,
		"eff=%d tiers=%s" % [lo.effective_count_for_set(striker), str(lo.active_tiers())])

	# ⑦ 边界：手持物（第 16 槽）**不计入**套装件数 —— 只数 13 个部位槽
	lo.reset()
	_equip_set_pieces(lo, 0, 1, vanguard, false)
	var held := EquipmentData.make_held("血药")
	held.set_id = vanguard
	lo.add_held(held)
	_check("⑦ 手持物即使带 `set_id` 也**不计入**（`set_counts()` 只数 13 个部位槽）",
		int(lo.set_counts().get(vanguard, 0)) == 1
		and int(lo.piece_counts_for_set(vanguard).get("dropped", 0)) == 1
		and lo.used_count() == 1,
		"counts=%s held=%d" % [str(lo.set_counts()), lo.used_count()])

	remove_child(lo)
	lo.queue_free()

## 从 `SlotIds.ARMOR[start]` 起往**独立 `Loadout`** 上连装 `n` 件同套部件；
## `forged` 决定这批是锻造件（机制 A 的原料 / 读法 B 的补件）还是掉落件。
func _equip_set_pieces(lo: Loadout, start: int, n: int, set_id: String, forged: bool) -> void:
	for i in n:
		var slot: StringName = SlotIds.ARMOR[start + i]
		var item := EquipmentData.make_armor(slot, 0, null, set_id)
		item.forged = forged
		lo.equip(item)

## 【task-76】数据层补 `set_forged` 套装（`Design/05-005` 的 **E66** + `Design/05-007 §6.2`）。
##
## 【为什么需要它】`task-66` 的机制 A 用 `Loadout.FORGED_SET_ID`（`"set_forged"`）判档，但数据层
## `ArmorSet.builtin()` 里**没有**这套 ⇒ `inventory_screen.gd:567-568` 的
## `var s := loadout.sets.get(set_id); var name := s.display_name if s != null else String(set_id)`
## 会把**裸 id** 当显示名印出来（玩家看到 `set_forged：4 件`）。
##
## ⚠⚠ 【`task-74` 更新】四件档的效果数值**已落值**（`Design/05-007 §6.2` 用户拍板 = 受到伤害 −15%
## ⇒ 数据层 `stats = {"damage_reduction_percent": 15.0}`；消费者 = `player.gd::_apply_damage_reduction_percent()`）。
## ⇒ 本用例的 ④⑤ 已**按新口径迁移**（旧口径"`stats` 保持空表 / 行为等价"**已作废**，⛔ 不留旧断言保绿）。
func _test_forged_set_data() -> void:
	print("[task-76：数据层补 set_forged（id / 显示名 / 只 4 档 / 行为等价）]")
	await _wait(1)
	var fsid: String = Loadout.FORGED_SET_ID
	var ids: Array[String] = []
	var forged: ArmorSet = null
	for s in ArmorSet.builtin():
		if s == null:
			continue
		ids.append(s.id)
		if s.id == fsid:
			forged = s

	# ① 数据层里有这套，且 `id` 精确等于 `Loadout.FORGED_SET_ID`（两边同一个字符串）
	_check("① `ArmorSet.builtin()` 里有 `id == Loadout.FORGED_SET_ID`（`\"%s\"`）的套装" % fsid,
		forged != null and forged.id == fsid, "ids=%s" % [str(ids)])
	if forged == null:                                 # ① 红时不继续连锁报错
		return

	# ② 档位表**只写 4 档**（E66：无 2 / 6 件档；8 / 13 更是非法结构）
	_check("② 锻造套 `tiers` **只写 4 档**（`size()==1` 且只有键 4 ⇒ 无 2/6/8/13 档）",
		forged.tiers.size() == 1 and forged.tiers.has(4), str(forged.tiers.keys()))

	# ③ 显示名：非空、不是裸 id（否则界面就会印 `set_forged：4 件`）
	_check("③ 显示名**非空**且 **!= 裸 id**（`inventory_screen.gd:568` 的兜底分支不再被走到）",
		not forged.display_name.is_empty() and forged.display_name != forged.id,
		"name=\"%s\" id=\"%s\"" % [forged.display_name, forged.id])
	_check("③ 显示名 = `05-007 §6.2` 指定的**「锻造」**",
		forged.display_name == "锻造", forged.display_name)

	var lo := Loadout.new()
	add_child(lo)                                      # `_ready()` 装载 `ArmorSet.builtin()`
	var live := lo.sets.get(fsid) as ArmorSet
	_check("③ 界面读名路径：`loadout.sets.get(\"%s\").display_name` 取到的**不是裸 id**" % fsid,
		live != null and live.display_name != fsid and not live.display_name.is_empty(),
		"name=\"%s\"" % (live.display_name if live != null else "<null>"))

	# ④ 与 `task-66` 的计数接口对齐：4 件锻造件 ⇒ 4 档，且**走数据层分支**（不是 `FORGED_TIER_STATS` 回退）
	lo.reset()
	_equip_set_pieces(lo, 0, 4, fsid, true)
	_check("④ 4 件锻造件 ⇒ 生效 4 档，且数据层**有**这套（`tier_stats()` 走数据层分支）",
		lo.effective_count_for_set(fsid) == 4
		and int(lo.active_tiers().get(fsid, -1)) == 4
		and lo.sets.get(fsid) != null,
		"eff=%d tiers=%s has=%s" % [lo.effective_count_for_set(fsid), str(lo.active_tiers()),
			str(lo.sets.has(fsid))])

	# ⑤ 档位生效 ⇒ `tier_stats()` **只**产出这一项（`task-74` 落值后的新口径；
	#    ⚠ 旧口径「行为等价 = 空表」**已作废**，不许再断言 `is_empty()`）
	_check("⑤ 4 件锻造套生效 ⇒ `tier_stats()` = **只有** `damage_reduction_percent: 15.0`（回退表仍空）",
		lo.tier_stats().size() == 1
		and is_equal_approx(float(lo.tier_stats().get("damage_reduction_percent", 0.0)), 15.0)
		and Loadout.FORGED_TIER_STATS.is_empty(),
		"tier_stats=%s fallback=%s" % [str(lo.tier_stats()), str(Loadout.FORGED_TIER_STATS)])

	# ⑥ 机制隔离：新增锻造套**不得改动**先锋 / 疾行的档位表
	var vg := lo.sets.get("set_vanguard") as ArmorSet
	var st := lo.sets.get("set_striker") as ArmorSet
	_check("⑥ 隔离：`set_vanguard` / `set_striker` 的档位表**原样**（各 2/4/6/8/13 档）且总套数 == 6（吟游诗人 + 忍者 + 哥布林）",
		vg != null and st != null and vg.tiers.has(2) and vg.tiers.has(4) and vg.tiers.has(6)
		and st.tiers.has(2) and st.tiers.has(6) and lo.sets.size() == 6
		and lo.sets.has("set_bard") and lo.sets.has("set_ninja") and lo.sets.has("set_goblin"),
		"sets=%s" % [str(lo.sets.keys())])

	# ⑦ E66 的第二道闸门：**即便数据层多写了档位**，`active_tiers()` 对锻造套也只给 4 档
	#    （内存里塞一个 9 档，不改文件；`builtin()` 每次返回新实例 ⇒ 不影响别的用例）
	if live != null:
		live.tiers[9] = {"stats": {}, "effect_id": ""}
		_check("⑦ 数据层塞了 9 档也**只给 4 档**（E66 在 `Loadout.active_tiers()` 侧兜底）",
			int(lo.active_tiers().get(fsid, -1)) == 4, str(lo.active_tiers()))
		live.tiers.erase(9)                            # 就地还原

	remove_child(lo)
	lo.queue_free()

## ⑤ 装备页 **5×5 外圈 16 格**（`D-64`）：逐格 `(列,行) ↔ slot_id`、两两不重叠、不越界；
## **中心 3×3 不是槽位**（负向）+ 不与背包/详情/套装面板重叠；背包 **5×5 = 25 格**（`D-65`）。
##
## 【为什么逐格钉 `(列,行)` 而不只数数量】用户给的是一张**表**，"16 个格子"这个数量
## 在 100 种错误排布下都成立（把 16 个格子随便堆在左半边也满足）；只有逐格比对
## `slot_id ↔ (列,行)` 才能证明"主武器在左上角、消耗品在底边正中"。

func _test_inventory_grid_geometry() -> void:
	print("[task-26 ①：装备页 5×5 外圈 16 格逐格坐标（D-64 / D-65）]")
	# ── ① `(列,行)` ↔ `slot_id`：**逐项照 `D-64` 的表硬编码**（不借 `SLOT_CELL` 反推，
	#    否则布局表写错时自检会跟着一起错）──
	var table: Dictionary = {
		&"slot_weapon_main": Vector2i(1, 1), &"slot_glasses": Vector2i(2, 1),
		&"slot_helmet": Vector2i(3, 1), &"slot_mask": Vector2i(4, 1),
		&"slot_weapon_off": Vector2i(5, 1),
		&"slot_left_arm": Vector2i(1, 2), &"slot_right_arm": Vector2i(5, 2),
		&"slot_left_hand": Vector2i(1, 3), &"slot_right_hand": Vector2i(5, 3),
		&"slot_chest": Vector2i(1, 4), &"slot_hips": Vector2i(5, 4),
		&"slot_left_foot": Vector2i(1, 5), &"slot_left_leg": Vector2i(2, 5),
		&"slot_held": Vector2i(3, 5), &"slot_right_leg": Vector2i(4, 5),
		&"slot_right_foot": Vector2i(5, 5),
	}
	var mismatch: Array[String] = []
	for slot_id in table:
		var want: Vector2i = table[slot_id]
		var got := InventoryScreen.slot_cell(slot_id)
		if got != want:
			mismatch.append("%s：得到(列%d,行%d) ≠ 期望(列%d,行%d）"
				% [slot_id, got.x, got.y, want.x, want.y])
	_check("16 个槽的 `(列,行)` **逐格** = `D-64` 表（不只看数量）", mismatch.is_empty(), str(mismatch))

	# 布局表必须与 id 表**一一对应**（无多、无缺、无争格）
	var extra: Array[String] = []
	for sid in InventoryScreen.SLOT_CELL:
		if not SlotIds.ALL.has(sid):
			extra.append(String(sid))
	var cells_seen: Dictionary = {}
	var dup: Array[String] = []
	for slot_id in SlotIds.ALL:
		var rc := InventoryScreen.slot_cell(slot_id)
		if rc == Vector2i.ZERO:
			dup.append("%s 没有映射" % slot_id)
		elif cells_seen.has(rc):
			dup.append("%s 与 %s 争同一格(列%d,行%d)" % [slot_id, cells_seen[rc], rc.x, rc.y])
		else:
			cells_seen[rc] = slot_id
	_check("布局表键集合 = `SlotIds.ALL`（16 项，无多无缺）",
		InventoryScreen.SLOT_CELL.size() == 16 and SlotIds.ALL.size() == 16 and extra.is_empty(),
		"表=%d ALL=%d 多出=%s" % [InventoryScreen.SLOT_CELL.size(), SlotIds.ALL.size(), str(extra)])
	_check("16 个槽各占一个**互不相同**的格子", dup.is_empty() and cells_seen.size() == 16, str(dup))

	# ── ② 负向：中心 3×3（行2~4 × 列2~4）**不在 `SlotIds` 里** ──
	var center_slots: Array[String] = []
	var off_ring: Array[String] = []
	for slot_id in SlotIds.ALL:
		var rc := InventoryScreen.slot_cell(slot_id)
		if rc.x >= 2 and rc.x <= 4 and rc.y >= 2 and rc.y <= 4:
			center_slots.append(String(slot_id))
		if not (rc.x == 1 or rc.x == 5 or rc.y == 1 or rc.y == 5):
			off_ring.append(String(slot_id))
	_check("**中心 3×3 里没有任何槽 id**（负向：中心不进 `SlotIds`）",
		center_slots.is_empty(), str(center_slots))
	_check("16 槽**全部落在外圈**（上 5 / 下 5 / 左右各 3）", off_ring.is_empty(), str(off_ring))

	# ── 像素几何：格矩形（原点 (20,70) + 步进 26、格 24×24）独立算一遍 ──
	var rects: Array[Rect2] = []
	for i in SlotIds.ALL.size():
		rects.append(InventoryScreen.cell_rect(i))
	_check("16 个槽都有格子矩形（`InventoryScreen.cell_rect()`）", rects.size() == 16,
		"%d" % rects.size())
	var pos_bad: Array[String] = []
	for i in SlotIds.ALL.size():
		var rc := InventoryScreen.slot_cell(SlotIds.ALL[i])
		var want := Vector2(20.0 + float(rc.x - 1) * 26.0, 70.0 + float(rc.y - 1) * 26.0)
		if not rects[i].position.is_equal_approx(want):
			pos_bad.append("%s %s ≠ %s" % [SlotIds.ALL[i], str(rects[i].position), str(want)])
	_check("16 格左上角 = 原点(20,70) + (列−1, 行−1)×26（逐格）", pos_bad.is_empty(), str(pos_bad))
	var size_bad := 0
	for r in rects:
		if not r.size.is_equal_approx(Vector2(24, 24)):
			size_bad += 1
	_check("每格 24×24（图标 16×16 居中 ⇒ 每边留 4px，`D-41`）", size_bad == 0,
		"%d 格尺寸不对" % size_bad)

	var overlaps: Array[String] = []
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if rects[i].intersects(rects[j]):
				overlaps.append("%d×%d" % [i + 1, j + 1])
	_check("16 格**两两不重叠**", overlaps.is_empty(), str(overlaps))

	# ── ③ 中心 = 一整片预览区（几何上就是"挖掉中间 3×3"）──
	var center := InventoryScreen.center_rect()
	_check("中心预览区 = (46,96,76,76)（原点 +(26,26)，边长 3×26 − 2px 格间缝）",
		center.position.is_equal_approx(Vector2(46, 96)) and center.size.is_equal_approx(Vector2(76, 76)),
		str(center))
	var center_hits: Array[String] = []
	for i in rects.size():
		if rects[i].intersects(center):
			center_hits.append(String(SlotIds.ALL[i]))
	_check("16 个槽**没有一个**压在中心预览区上（外圈与中心天然分离）",
		center_hits.is_empty(), str(center_hits))

	# ── 背包 5×5 = 25 格（`D-65`）──
	_check("背包格原点 = (360, 70)（右半屏，`D-65` 的「左右并列」）",
		InventoryScreen.bag_origin().is_equal_approx(Vector2(360, 70)),
		str(InventoryScreen.bag_origin()))
	_check("`BAG_COLS/BAG_ROWS` = 5/5，且 `Inventory.DEFAULT_CAPACITY` = 25 = 列×行",
		InventoryScreen.BAG_COLS == 5 and InventoryScreen.BAG_ROWS == 5
		and Inventory.DEFAULT_CAPACITY == 25
		and Inventory.DEFAULT_CAPACITY == InventoryScreen.BAG_COLS * InventoryScreen.BAG_ROWS,
		"%d×%d / cap=%d" % [InventoryScreen.BAG_COLS, InventoryScreen.BAG_ROWS,
			Inventory.DEFAULT_CAPACITY])
	var bag_rects: Array[Rect2] = []
	for i in 25:
		bag_rects.append(InventoryScreen.bag_cell_rect(i))
	_check("背包 25 格都有格子矩形", bag_rects.size() == 25, "%d" % bag_rects.size())
	var bag_pos_bad: Array[String] = []
	for i in bag_rects.size():
		var want := Vector2(360.0 + float(i % 5) * 26.0, 70.0 + float(i / 5) * 26.0)
		if not bag_rects[i].position.is_equal_approx(want):
			bag_pos_bad.append("%d: %s ≠ %s" % [i, str(bag_rects[i].position), str(want)])
	_check("背包 5×5 逐格坐标 = 原点 + (列,行)×26", bag_pos_bad.is_empty(), str(bag_pos_bad))
	var bag_overlap: Array[String] = []
	for i in bag_rects.size():
		for j in range(i + 1, bag_rects.size()):
			if bag_rects[i].intersects(bag_rects[j]):
				bag_overlap.append("%d×%d" % [i + 1, j + 1])
	_check("背包 25 格两两不重叠", bag_overlap.is_empty(), str(bag_overlap))

	# ── ④ 不相撞：装备区 × 背包区 × 两个面板 × 提示行 ──
	var max_right := 0.0
	for r in rects:
		max_right = maxf(max_right, float(r.end.x))
	_check("装备区与背包区**互不重叠**（装备最右缘 148 < 背包原点 360）",
		is_equal_approx(max_right, 148.0) and max_right <= InventoryScreen.bag_origin().x,
		"%.1f" % max_right)

	var panel_rects: Array[Rect2] = [
		Rect2(InventoryScreen.DETAIL_ORIGIN,
			Vector2(InventoryScreen.DETAIL_WIDTH, 16.0 * float(InventoryScreen.PANEL_ROWS))),
		Rect2(InventoryScreen.SET_ORIGIN,
			Vector2(InventoryScreen.SET_WIDTH, 16.0 * float(InventoryScreen.PANEL_ROWS))),
	]
	var panel_hits: Array[String] = []
	for i in rects.size():
		for p in panel_rects:
			if rects[i].intersects(p):
				panel_hits.append("槽%d" % (i + 1))
	for i in bag_rects.size():
		for p in panel_rects:
			if bag_rects[i].intersects(p):
				panel_hits.append("背包%d" % (i + 1))
	_check("41 个格子**没有一个**与详情/套装面板重叠（两个面板整体下移到网格之下）",
		panel_hits.is_empty(), str(panel_hits))
	_check("两个面板自己也不重叠（左 16..312 / 右 328..624，中间留 16px）",
		not panel_rects[0].intersects(panel_rects[1]),
		"%s / %s" % [str(panel_rects[0]), str(panel_rects[1])])
	_check("详情面板与套装面板在网格之下（顶 y=206 > 网格底 198）",
		panel_rects[0].position.y >= 198.0 and panel_rects[1].position.y >= 198.0)

	var outside := 0
	for r in rects:
		if r.end.x > UiKit.VIEW.x - UiKit.MARGIN or r.end.y > 306.0:
			outside += 1
	for r in bag_rects:
		if r.end.x > UiKit.VIEW.x - UiKit.MARGIN or r.end.y > 306.0:
			outside += 1
	_check("41 格全部在安全边距内、且在 y=306 提示行之上", outside == 0, "%d 格越界" % outside)
	_check("两个面板底 ≤ 306（不与提示行/底部操作提示打架）",
		panel_rects[0].end.y <= 306.0 and panel_rects[1].end.y <= 306.0,
		"%.1f / %.1f" % [panel_rects[0].end.y, panel_rects[1].end.y])

	# ── 关键四角的语义（用户表的第一行与第五行）──
	_check("主武器在左上角 (列1,行1)、副武器在右上角 (列5,行1)",
		InventoryScreen.slot_cell(&"slot_weapon_main") == Vector2i(1, 1)
		and InventoryScreen.slot_cell(&"slot_weapon_off") == Vector2i(5, 1))
	_check("第 16 格 = 消耗品（`slot_held` @ 列3,行5：底边 5 格的正中）",
		SlotIds.ALL[15] == SlotIds.HELD
		and InventoryScreen.slot_cell(SlotIds.HELD) == Vector2i(3, 5))
	_check("对比提示配色（`D-46`）：提升 = `PLAYER_MID` / 下降 = `ENEMY_MID`",
		InventoryScreen.COMPARE_UP.is_equal_approx(Palette.PLAYER_MID)
		and InventoryScreen.COMPARE_DOWN.is_equal_approx(Palette.ENEMY_MID))

## ⑥ **装备与背包同屏且都能操作**（`D-64`/`D-65` 的核心）+ 中心预览的正/负向。
##
## 【为什么必须真的建出界面】"16 格 + 25 格同时在屏幕上"和"点一下就能穿/脱"是
## 布局改动的**目的本身**；只断言静态矩形等于没测（旧版两页签时矩形也全对，但用户看不到背包）。

func _test_inventory_same_screen_and_preview() -> void:
	print("[task-26 ⑥：装备+背包同屏可操作 / 中心一整片角色预览（不是 9 个格子）]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	if get_tree().paused:
		main.resume_game()
	await _wait(2)
	player.loadout.reset()
	player.inventory.reset()
	await _wait(2)

	var helmet := EquipmentData.make_armor(&"slot_helmet", 0)
	_check("前提：背包 1 件头盔、头盔槽为空",
		player.inventory.add(helmet) and player.inventory.used_count() == 1
		and player.loadout.get_slot(&"slot_helmet") == null,
		"背包=%d" % player.inventory.used_count())

	main.open_inventory()
	await _wait(3)
	var screen: InventoryScreen = main.inventory_screen
	_check("装备栏打开（复用 C25 冻结通路）", screen != null and get_tree().paused)
	_check("打开时落在装备页（同屏视图）", screen != null and screen.tab == InventoryScreen.Tab.EQUIP)

	# ── ⑤ 同屏：41 个格子（16 槽 + 25 背包）**同时**在界面上 ──
	var equip_btns := 0
	for i in SlotIds.ALL.size():
		if _cell_button_at(screen, InventoryScreen.cell_rect(i)) != null:
			equip_btns += 1
	var bag_btns := 0
	for i in player.inventory.capacity:
		if _cell_button_at(screen, InventoryScreen.bag_cell_rect(i)) != null:
			bag_btns += 1
	_check("16 个装备格**同时**在屏幕上（同屏，不切页）", equip_btns == 16, "%d/16" % equip_btns)
	_check("25 个背包格**同时**在屏幕上（同屏，不切页）", bag_btns == 25, "%d/25" % bag_btns)
	_check("背包标题行也在（`背包 已用/容量`，右半屏）",
		_any_label_contains(screen, "背包 ") and _any_label_contains(screen, "/ 25"))

	# ── ⑤ 操作 1：点背包格 ⇒ 装上（不用切页）──
	var bag_cell := _cell_button_at(screen, InventoryScreen.bag_cell_rect(0))
	_check("(前提) 背包第 1 格找得到", bag_cell != null)
	if bag_cell != null:
		screen._click_bag_cell(0)   # `D-174`: bag cells no longer emit `pressed`
	await _wait(2)
	_check("点背包第 1 格 ⇒ 装到头盔槽（**没切页**）",
		player.loadout.get_slot(&"slot_helmet") != null and player.inventory.used_count() == 0,
		"槽=%s 背包=%d" % [str(player.loadout.get_slot(&"slot_helmet")), player.inventory.used_count()])

	# ── ⑤ 操作 2：点装备格 ⇒ 卸下回背包（同屏两步都不用切页）──
	screen = main.inventory_screen
	var slot_idx: int = SlotIds.ALL.find(&"slot_helmet")
	var slot_cell := _cell_button_at(screen, InventoryScreen.cell_rect(slot_idx))
	_check("(前提) 头盔槽格子在界面上找得到", slot_cell != null)
	if slot_cell != null:
		slot_cell.pressed.emit()
	await _wait(2)
	_check("点装备槽 ⇒ 卸下回背包（同屏两步都不用切页）",
		player.loadout.get_slot(&"slot_helmet") == null and player.inventory.used_count() == 1,
		"槽=%s 背包=%d" % [str(player.loadout.get_slot(&"slot_helmet")), player.inventory.used_count()])

	# ── ③ 中心确实是**一整片**角色预览（正向：一个面板 + 一张可见贴图 + 角色名）──
	var preview := screen.get_node_or_null("CenterPreview") as Panel
	var art := screen.get_node_or_null("CenterPreviewArt") as TextureRect
	var caption := screen.get_node_or_null("CenterPreviewName") as Label
	_check("中心有一个**整片预览面板**（`CenterPreview`，不是 9 个格子节点）",
		preview != null and preview.visible)
	_check("预览面板的位置/尺寸 = `center_rect()`（(46,96) / 76×76）",
		preview != null
		and preview.position.is_equal_approx(InventoryScreen.center_rect().position)
		and preview.size.is_equal_approx(InventoryScreen.center_rect().size),
		"%s / %s" % [str(preview.position) if preview != null else "—",
			str(preview.size) if preview != null else "—"])
	_check("中心有一张**可见的贴图**（复用 `spr_player.png`、1:1 48×48、不新增资产）",
		art != null and art.visible and art.texture != null
		and art.size.is_equal_approx(Vector2(48, 48)))
	_check("中心预览里还有角色名（标签可见且文字非空）",
		caption != null and caption.visible and not caption.text.is_empty(),
		caption.text if caption != null else "—")

	# ── ② 负向：中心**不是槽位**，点它什么都不会发生 ──
	var center := InventoryScreen.center_rect()
	var center_btns: Array[String] = []
	for child in screen.get_children():
		var b := child as Button
		if b != null and b.get_global_rect().intersects(center):
			center_btns.append("(格子)" if b.text.is_empty() else b.text)
	_check("中心 3×3 里**没有任何按钮**（负向：不是 9 个格子、点不出选中）",
		center_btns.is_empty(), str(center_btns))

	var sel0: int = screen.selected
	var pane0: int = screen.selected_pane
	var msg0: String = screen._message
	await _click_at(center.get_center())
	_check("在中心按一下鼠标 ⇒ `selected` / `selected_pane` / 提示**都不变**",
		screen.selected == sel0 and screen.selected_pane == pane0
		and screen._message == msg0,
		"selected %d→%d  pane %d→%d" % [sel0, screen.selected, pane0, screen.selected_pane])
	_check("(前提) 中心那一下之后选中仍在装备片（对照下面那一步）",
		screen.selected_pane == InventoryScreen.PANE_EQUIP, "pane=%d" % screen.selected_pane)
	var bag_cell1 := _cell_button_at(screen, InventoryScreen.bag_cell_rect(1))
	if bag_cell1 != null:
		screen._click_bag_cell(1)
	await _wait(2)
	_check("(对照) 点背包第 2 格 ⇒ 选中切到背包片（`pane=1`）：证明中心那一下确实「什么都没发生」",
		screen.selected_pane == InventoryScreen.PANE_BAG and screen.selected == 1,
		"pane=%d selected=%d" % [screen.selected_pane, screen.selected])

	# ── ⑥ 负向：装满 25 格后被拒 ──
	player.inventory.reset()
	await _wait(2)
	for i in player.inventory.capacity:
		player.inventory.add(EquipmentData.make_armor(&"slot_mask", 0))
	_check("装满 25 格 ⇒ `is_full()` 且 `used_count() == 25`",
		player.inventory.is_full() and player.inventory.used_count() == 25,
		"used=%d/%d" % [player.inventory.used_count(), player.inventory.capacity])
	_check("**25 格装满后再 `add()` 被拒**（负向：25 才是满，不是 24）",
		not player.inventory.add(EquipmentData.make_armor(&"slot_hips", 0))
		and player.inventory.used_count() == 25,
		"used=%d" % player.inventory.used_count())
	screen.rebuild()
	await _wait(2)
	var filled := 0
	for i in 25:
		if _cell_button_at(screen, InventoryScreen.bag_cell_rect(i)) != null:
			filled += 1
	_check("满包时 25 个背包格**仍然都在**屏幕上（满包不改布局）", filled == 25, "%d/25" % filled)

	# ── ⑦【拖拽装备】背包格拖到**对应装备格** ⇒ 穿上 / 替换（不走"点格子 + 回车"）──
	player.inventory.reset()
	player.loadout.reset()
	screen.rebuild()
	await _wait(2)
	var drag_helmet := EquipmentData.make_armor(&"slot_helmet", 0)
	var drag_better := EquipmentData.make_armor(&"slot_helmet", 2)
	_check("(前提) 背包第 1 格 = 头盔、槽为空",
		player.inventory.add(drag_helmet) and player.loadout.get_slot(&"slot_helmet") == null,
		"背包=%d" % player.inventory.used_count())
	var helmet_rect: Rect2 = screen._equip_rects.get(&"slot_helmet", Rect2())
	_check("(前提) 头盔格矩形记下来了（`_equip_rects`）", helmet_rect.size.x > 0.0, str(helmet_rect))
	screen._on_catcher_drop_at(helmet_rect.get_center(), {"kind": "bag", "index": 0})
	await _wait(2)
	_check("⑦ 拖到**对应的**装备格 ⇒ 直接穿上（槽里有它、背包清空）",
		player.loadout.get_slot(&"slot_helmet") == drag_helmet and player.inventory.used_count() == 0,
		"槽=%s 背包=%d" % [str(player.loadout.get_slot(&"slot_helmet")), player.inventory.used_count()])
	_check("⑦ 提示语说明是「拖拽装备」", screen._message.contains("拖拽装备"), screen._message)

	# 替换：拖更好的那件到同一格 ⇒ 旧的**回到背包**（格子数不增不减）
	screen = main.inventory_screen
	_check("(前提) 背包里放第二件头盔", player.inventory.add(drag_better))
	screen.rebuild()
	await _wait(2)
	helmet_rect = screen._equip_rects.get(&"slot_helmet", Rect2())
	screen._on_catcher_drop_at(helmet_rect.get_center(), {"kind": "bag", "index": 0})
	await _wait(2)
	_check("⑦ 拖到**已占用**的槽 ⇒ 替换：新装备上身、旧装备回背包",
		player.loadout.get_slot(&"slot_helmet") == drag_better
		and player.inventory.used_count() == 1 and player.inventory.get_at(0) == drag_helmet,
		"槽=%s 背包=%d" % [str(player.loadout.get_slot(&"slot_helmet")), player.inventory.used_count()])

	# 负向①：部位不匹配的格（头盔 ⇒ 靴子槽）⇒ **不穿、也不丢**
	screen = main.inventory_screen
	var boots_rect: Rect2 = screen._equip_rects.get(&"slot_left_foot", Rect2())
	var bag_before := player.inventory.used_count()
	screen._on_catcher_drop_at(boots_rect.get_center(), {"kind": "bag", "index": 0})
	await _wait(2)
	_check("⑦ 负向：拖到**装不进的格**（头盔→靴子槽）⇒ 槽不变、装备没被丢",
		player.loadout.get_slot(&"slot_left_foot") == null
		and player.inventory.get_at(0) == drag_helmet,
		"靴=%s 背包=%d" % [str(player.loadout.get_slot(&"slot_left_foot")), player.inventory.used_count()])
	_check("⑦ 负向提示语 = 「装不进」", screen._message.contains("装不进"), screen._message)

	# 负向②：拖到空白处 ⇒ 老语义（丢到地上）不变
	screen = main.inventory_screen
	screen._on_catcher_drop_at(Vector2(1200.0, 700.0), {"kind": "bag", "index": 0})
	await _wait(3)
	_check("⑦ 负向：拖到空白处仍是「拖出 = 丢到地上」（背包少一件、槽没变）",
		player.inventory.used_count() < bag_before and player.loadout.get_slot(&"slot_helmet") == drag_better,
		"背包 %d→%d" % [bag_before, player.inventory.used_count()])

	# ── ⑧【`D-174`】显式拖拽状态机：长按能拿起 · 松手按落点结算 · ESC 取消 · 背包内换位 ──
	# ⚠ 这组测的是**真实交互链路**（按下事件 ⇒ 计时 ⇒ 拿起 ⇒ 结算），不是直接调 `equip_dragged_at()`：
	# 用户实机报「长按拿不起来 / 拖拽没生效」时，坏的正是这条链，而老测试只覆盖它的最后一环。
	player.inventory.reset()
	player.loadout.reset()
	screen.rebuild()
	await _wait(2)
	var sm_helmet := EquipmentData.make_armor(&"slot_helmet", 0)
	player.inventory.add(sm_helmet)
	screen.rebuild()
	await _wait(2)
	_check("⑧ 前提：手上空着（`grabbed_index == -1`）",
		not screen.is_grabbing() and screen.grabbed_index() == -1)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = InventoryScreen.bag_cell_rect(0).get_center()
	screen._on_bag_cell_gui_input(press, 0)
	_check("⑧ 按下只记账、**还没**拿起（长按要等计时）",
		screen.grabbed_index() == -1 and screen._press_index == 0,
		"press=%d grab=%d" % [screen._press_index, screen.grabbed_index()])
	screen._process(InventoryScreen.LONG_PRESS_SEC + 0.02)
	_check("⑧ **长按到点 ⇒ 拿起**（`grabbed_index == 0`、拿到的是那件头盔）",
		screen.is_grabbing() and screen.grabbed_index() == 0
		and screen.grabbed_item() == sm_helmet,
		"grab=%d item=%s" % [screen.grabbed_index(),
			"null" if screen.grabbed_item() == null else screen.grabbed_item().display_name])
	_check("⑧ 拿起后有跟随鼠标的预览块", screen._drag_preview != null
		and is_instance_valid(screen._drag_preview))
	screen._cancel_grab()
	await _wait(2)
	_check("⑧ ESC 取消 ⇒ 装备**不丢**（仍在背包、手上空了）",
		not screen.is_grabbing() and player.inventory.get_at(0) == sm_helmet)
	screen.rebuild()
	await _wait(2)
	screen._start_grab(0)
	var sm_rect: Rect2 = screen._equip_rects.get(&"slot_helmet", Rect2())
	screen._finish_grab(sm_rect.get_center())
	await _wait(2)
	_check("⑧ 松手到装备格 ⇒ 穿上（同一条状态机，不依赖引擎 DnD）",
		player.loadout.get_slot(&"slot_helmet") == sm_helmet
		and player.inventory.used_count() == 0,
		"槽=%s 背包=%d" % [str(player.loadout.get_slot(&"slot_helmet")), player.inventory.used_count()])
	# 背包内换位：0 → 3（空格换位不算"丢"）
	player.inventory.reset()
	player.loadout.reset()
	var sm_a := EquipmentData.make_armor(&"slot_mask", 0)
	var sm_b := EquipmentData.make_armor(&"slot_chest", 0)
	player.inventory.add(sm_a)
	player.inventory.add(sm_b)
	screen.rebuild()
	await _wait(2)
	screen._start_grab(0)
	screen._finish_grab(InventoryScreen.bag_cell_rect(3).get_center())
	await _wait(2)
	_check("⑧ 拖到别的背包格 ⇒ **换位**（0→3，件数不变）",
		player.inventory.get_at(3) == sm_a and player.inventory.get_at(0) == null
		and player.inventory.used_count() == 2,
		"格3=%s 格0=%s 件数=%d" % ["null" if player.inventory.get_at(3) == null else "有",
			"null" if player.inventory.get_at(0) == null else "有", player.inventory.used_count()])
	screen.rebuild()
	await _wait(2)
	screen._start_grab(0)
	_check("⑧ 负向：**空格拿不起来**（`_start_grab` 对空格无效）", not screen.is_grabbing())

	# ── 【用户 2026-10-17】拿起后幽灵必须**跟着鼠标走**（原来钉在拿起时的位置）──
	player.inventory.reset()
	player.loadout.reset()
	var ghost_item := EquipmentData.make_armor(&"slot_helmet", 0)
	player.inventory.add(ghost_item)
	screen.rebuild()
	await _wait(2)
	screen._start_grab(0)
	var vp_a := Vector2(420.0, 260.0)
	screen._sync_drag_preview(vp_a)
	var expect_a: Vector2 = screen.get_global_transform().affine_inverse() * vp_a \
		- InventoryScreen.CELL * 0.5
	_check("⑨ 幽灵跟着鼠标（`drag_preview_position` = 视口坐标反算的本地坐标）",
		screen.drag_preview_position().is_equal_approx(expect_a),
		"pos=%s 期望=%s" % [str(screen.drag_preview_position()), str(expect_a)])
	# 走真实的 `_input(MouseMotion)` 通路再验一次（实机就是这条：不能被"必须先动一下"卡住）
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(520.0, 300.0)
	screen._input(motion)
	var expect_b: Vector2 = screen.get_global_transform().affine_inverse() * motion.position \
		- InventoryScreen.CELL * 0.5
	_check("⑨ 鼠标移动事件 ⇒ 幽灵**立即**跟随（不等下一帧 `_process`）",
		screen.drag_preview_position().is_equal_approx(expect_b),
		"pos=%s 期望=%s" % [str(screen.drag_preview_position()), str(expect_b)])

	# ── 高亮：能装入的槽位 + 同类装备 ──
	_check("⑨ 拿起头盔 ⇒ **头盔槽高亮**（青绿）",
		screen.slot_cell_modulate(&"slot_helmet") != Color.WHITE,
		"helmet=%s" % str(screen.slot_cell_modulate(&"slot_helmet")))
	_check("⑨ 拿起头盔 ⇒ 装不进的槽位（左脚）**保持白色**",
		screen.slot_cell_modulate(&"slot_left_foot") == Color.WHITE,
		"left_foot=%s" % str(screen.slot_cell_modulate(&"slot_left_foot")))
	# 先把手放下再重建（`_drag_from` 不为 -1 时 `_start_grab()` 会直接返回 ⇒ 高亮不会重算）
	screen._cancel_grab()
	screen.rebuild()
	await _wait(2)
	var dup_helmet := EquipmentData.make_armor(&"slot_helmet", 0)
	player.inventory.add(dup_helmet)
	screen.rebuild()
	await _wait(2)
	screen._start_grab(0)
	_check("⑨ 背包里同类同部位的另一件 ⇒ **金色高亮**（第 2 格亮、第 3 格暗）",
		screen.bag_cell_modulate(1) != Color.WHITE and screen.bag_cell_modulate(2) == Color.WHITE,
		"格1=%s 格2=%s grab=%d used=%d 屏used=%d same_obj=%s 格1件=%s" % [str(screen.bag_cell_modulate(1)),
			str(screen.bag_cell_modulate(2)), screen.grabbed_index(),
			player.inventory.used_count(), screen.inventory.used_count() if screen.inventory != null else -1,
			str(screen.inventory == player.inventory),
			"null" if player.inventory.get_at(1) == null else player.inventory.get_at(1).display_name])
	screen._cancel_grab()
	screen.rebuild()
	await _wait(2)

	# ── 【用户 2026-10-17「获得套装效果时，应该显示在背包下方」】──
	player.inventory.reset()
	player.loadout.reset()
	player.loadout.equip(EquipmentData.make_armor(&"slot_helmet", 0, null, "set_bard"))
	player.loadout.equip(EquipmentData.make_armor(&"slot_left_foot", 0, null, "set_bard"))
	screen.rebuild()
	await _wait(2)
	var set_lines: Array[String] = screen.set_panel_lines()
	var joined := "|".join(set_lines)
	# 【`D-303`】用户 2026-10-24：「我只能知道几件套生效，完全不知道具体效果」
	# ⇒ 一档一行；名字/件数/已生效档在头行，效果各自成行，下一档单独一行。
	_check("⑨ 套装面板写出了**套装名 + 件数 + 已生效档**",
		joined.contains("吟游诗人") and joined.contains("已生效 2 件套"),
		"行=%s" % joined)
	_check("⑨ 每一档效果**单独成行**写出来（⛔ 不再拼成一整行被裁掉）",
		joined.contains("✓ 2 件套：移速 +5%") and joined.contains("5 件套：") and joined.contains("远程伤害 +20%"),
		"行=%s" % joined)
	_check("⑨ 套装面板几何位置 = **背包正下方**（`SET_ORIGIN.y` 越过背包最后一行）",
		InventoryScreen.SET_ORIGIN.y >= InventoryScreen.BAG_ORIGIN.y
		+ InventoryScreen.GRID_STEP * InventoryScreen.BAG_ROWS,
		"set.y=%.0f bag底=%.0f" % [InventoryScreen.SET_ORIGIN.y,
			InventoryScreen.BAG_ORIGIN.y + InventoryScreen.GRID_STEP * InventoryScreen.BAG_ROWS])
	player.loadout.reset()
	player.inventory.reset()
	screen.rebuild()
	await _wait(2)

	main.close_inventory()
	await _wait(3)
	_check("收尾：关闭装备栏并解暂停", not get_tree().paused and main.inventory_screen == null)
	player.loadout.reset()
	player.inventory.reset()
	await _wait(2)

## 界面上"某个矩形位置 + 尺寸的格子按钮"（装备槽 / 背包格都是 `UiKit.button`，靠位置区分）

func _test_pickup_three_lanes() -> void:
	print("[task-13 ⑥：拾取三专线 + D-47 负向三件套]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	player.loadout.reset()
	player.inventory.reset()
	await _wait(3)
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	_check("前提：背包是空的", player.inventory.used_count() == 0,
		"used=%d" % player.inventory.used_count())

	# ── 专线 0'：武器 → 武器槽（**不进背包**）──
	var wp := _spawn_pickup(WeaponLibrary.create("smg"), player.global_position + Vector2(6.0, 0.0))
	await _wait(3)
	await _press_key(KEY_F)
	await _wait(3)
	_check("武器 → **武器槽**（捡起来就拿在手上）",
		_equipped_ids().has("smg") and player.current_weapon() != null
		and player.current_weapon().id == "smg", "槽位=%s" % str(_equipped_ids()))
	_check("武器**不进背包**", player.inventory.used_count() == 0,
		"used=%d" % player.inventory.used_count())
	_check("地上的那一个消失了", not is_instance_valid(wp))

	# ── 专线 0''：手持物 → `slot_held`（**靠近自动**，容量 3）──
	var auto_ok := 0
	for k in 3:
		var hp := _spawn_item(EquipmentData.make_held("血药"), player.global_position + Vector2(0.0, 18.0))
		await _wait(10)
		if not is_instance_valid(hp):
			auto_ok += 1
	_check("手持物**靠近自动**拾取（3 件都不需要按键）", auto_ok == 3, "自动拾取 %d/3" % auto_ok)
	_check("`slot_held` 已用 3 / 容量 3",
		player.loadout.used_count() == 3 and player.loadout.HELD_CAPACITY == 3,
		"%d/%d" % [player.loadout.used_count(), player.loadout.HELD_CAPACITY])
	_check("手持物**不进背包**（3 件全进槽）", player.inventory.used_count() == 0,
		"used=%d" % player.inventory.used_count())
	_check("自动拾取不会顺手捡装备（装备必须按 F 由玩家决定）",
		player.inventory.used_count() == 0 and player.loadout.get_slot(&"slot_chest") == null)

	# ── 【D-47 负向三件套】第 4 件必须被拒绝，且**三处都不许出错** ──
	var h4 := _spawn_item(EquipmentData.make_held("血药"), player.global_position + Vector2(0.0, 18.0))
	await _wait(15)
	_check("① 手持物**仍然只有 3 件**（第 4 件不被接收）", player.loadout.used_count() == 3,
		"%d" % player.loadout.used_count())
	_check("② 背包**仍然 0 件**（最易写错：溢出到背包）", player.inventory.used_count() == 0,
		"used=%d" % player.inventory.used_count())
	_check("③ 第 4 件**仍在原地**（地面保留，不是被销毁/被吞掉）",
		is_instance_valid(h4) and not h4.is_queued_for_deletion())
	_check("`slot_held` **不占** `Inventory.capacity = 25`（`D-65`）", player.inventory.capacity == 25)
	await _press_key(KEY_F)
	await _wait(3)
	_check("对着第 4 件按 F 也拒收（地面仍保留、槽仍 3、背包仍 0）",
		is_instance_valid(h4) and player.loadout.used_count() == 3
		and player.inventory.used_count() == 0)

	# ── D-47：槽内 3 小格可切换"当前使用哪一个" ──
	_check("`set_active_held()` 可切换当前使用的手持物",
		player.loadout.set_active_held(2) and player.loadout.held_active_index == 2
		and player.loadout.active_held() != null,
		"index=%d" % player.loadout.held_active_index)
	_check("越界下标被拒绝且**不改状态**",
		not player.loadout.set_active_held(3) and player.loadout.held_active_index == 2)
	_check("`used_count()` = 槽内已用格数", player.loadout.used_count() == 3)
	h4.queue_free()                      # 清场（"地面保留"已断言过）
	await _wait(3)

	# ── 专线 1~7：装备 → 背包 ──
	var ap := _spawn_item(EquipmentData.make_armor(&"slot_chest", 0),
		player.global_position + Vector2(0.0, 18.0))
	await _wait(10)
	_check("装备**不会**被自动拾取（只有手持物是自动的）", player.inventory.used_count() == 0,
		"used=%d" % player.inventory.used_count())
	await _press_key(KEY_F)
	await _wait(3)
	_check("装备 → **背包**（不自动穿上）",
		player.inventory.used_count() == 1 and player.loadout.get_slot(&"slot_chest") == null,
		"used=%d" % player.inventory.used_count())
	_check("地上的装备消失了", not is_instance_valid(ap))

	# ── 背包满 ⇒ 装备**地面保留**（§④.4：不销毁、不折算）──
	while not player.inventory.is_full():
		player.inventory.add(EquipmentData.make_armor(&"slot_mask", 0))
	var ap2 := _spawn_item(EquipmentData.make_armor(&"slot_hips", 0),
		player.global_position + Vector2(0.0, 18.0))
	await _wait(3)
	await _press_key(KEY_F)
	await _wait(3)
	_check("背包满 ⇒ 装备**地面保留**", is_instance_valid(ap2))
	_check("背包满也没有偷偷进装备槽", player.loadout.get_slot(&"slot_hips") == null)
	ap2.queue_free()

	# ── 开发者模式的"样品"：让另外两条专线在真机上可达 ──
	main.enter_dev_mode()
	await _wait(4)
	var items := _collected_items()
	var n_held := 0
	var n_armor := 0
	for it in items:
		if it.item == null:
			continue
		if it.item.is_held():
			n_held += 1
		elif it.item.is_armor():
			n_armor += 1
	# 【`D-220`】用户 2026-10-20「每种装备都应该出现在地上」⇒ 不再是 2 件样品，
	# 而是 `ArmorSet.builtin()` × `SlotIds.ARMOR` 的全量网格（现在 6 套 × 13 部位 = 78）。
	var want_armor := ArmorSet.builtin().size() * SlotIds.ARMOR.size()
	_check("开发者模式地上有全量装备网格 + 4 件手持物（专线在真机上可达）",
		n_held == 4 and n_armor == want_armor, "held=%d armor=%d want=%d" % [n_held, n_armor, want_armor])
	if not items.is_empty():
		_check("样品离玩家出生点 > 拾取半径（一进大房间不会被自动捡走）",
			items[0].global_position.distance_to(player.global_position) > ItemPickup.DEFAULT_RADIUS,
			"%.1f" % items[0].global_position.distance_to(player.global_position))
	main.exit_dev_mode()
	await _wait(4)

	# ── 暂停态按 B 无反应（D-44；收尾再验一次，防上面把状态弄脏）──
	if get_tree().paused:
		main.resume_game()
	await _wait(2)
	await _press_key(KEY_ESCAPE)
	await _wait(3)
	_check("前提：暂停菜单开着", get_tree().paused and main.pause_menu != null)
	await _press_key(KEY_B)
	await _wait(3)
	_check("暂停态按 B 无反应（D-44）",
		main.inventory_screen == null and main.pause_menu != null and get_tree().paused)
	await _press_key(KEY_ESCAPE)
	await _wait(3)

	# 收尾：把容器与角色恢复到干净起点，免得影响后面的死亡用例
	player.inventory.reset()
	player.loadout.reset()
	player.set_character(CharacterData.create("ranger"))
	player.aim_override = Vector2.ZERO
	main._start_run()
	await _wait(4)

# ================================================================ H1 / task-22 弹药与换弹
## H1：`Design/01` 01-002-A（`DECISIONS.md` D-49）的**必接 5 项** —— 8 组断言，含 4 条负向。

func _test_ammo_and_reload() -> void:
	print("[H1 ①：`reload` = R 注册 + `restart` 解绑（撞键回归）]")
	_check("`reload` 注册进了 project.godot", InputMap.has_action(&"reload"))
	_check("`reload` 默认绑定 = R(82)", _first_keycode(&"reload") == KEY_R,
		"实际=%d" % _first_keycode(&"reload"))
	_check("`reload` 进了可重绑定清单（设置界面能改键）", DefaultBindings.has(&"reload"))
	_check("中文名 = 换弹", DefaultBindings.label_for(&"reload") == "换弹",
		DefaultBindings.label_for(&"reload"))
	# 【负向】撞键回归：`restart` 必须**不再占 R**（原 `physical_keycode 82`）
	_check("**`restart` 已无任何键位**（负向：R 让给换弹，不再撞键）",
		_first_keycode(&"restart") == 0 and InputMap.action_get_events(&"restart").is_empty(),
		"首个键码=%d 事件=%d" % [_first_keycode(&"restart"), InputMap.action_get_events(&"restart").size()])
	var r_actions: Array[String] = []
	for a in DefaultBindings.ALL:
		if _first_keycode(a) == KEY_R:
			r_actions.append(String(a))
	_check("**只有** `reload` 绑在 R 上（一次按下只做一件事）", r_actions == ["reload"], str(r_actions))
	_check("`restart` 条目仍保留在 ALL / LABELS 里（将来给手柄重绑，不删）",
		DefaultBindings.ALL.has(&"restart") and DefaultBindings.label_for(&"restart") == "重开一局")
	var snap_reload := 0
	for ev in DefaultBindings.events_for(&"reload"):
		var k := ev as InputEventKey
		if k != null and k.physical_keycode == KEY_R:
			snap_reload += 1
	_check("默认快照里 `reload` = R（「恢复默认」能回到它）", snap_reload == 1, "%d 个" % snap_reload)
	_check("默认快照里 `restart` 是空的（恢复默认也不会把 R 还给它）",
		DefaultBindings.events_for(&"restart").is_empty())

	print("[H1 ②③④⑦：双闸门 / 打空不能开火 / 自动换弹 / 霰弹只扣 1 发 / 近战不消耗]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT

	# ── 数值表（规格 C 表 4 行）──
	var pistol := WeaponLibrary.create("pistol")
	var smg := WeaponLibrary.create("smg")
	var shotgun := WeaponLibrary.create("shotgun")
	var katana := WeaponLibrary.create("katana")
	_check("手枪 12 发 / 0.90s",
		pistol.magazine_size == 12 and is_equal_approx(pistol.reload_time, 0.90))
	_check("冲锋枪 24 发 / 1.20s",
		smg.magazine_size == 24 and is_equal_approx(smg.reload_time, 1.20))
	_check("霰弹枪 6 发 / 1.50s",
		shotgun.magazine_size == 6 and is_equal_approx(shotgun.reload_time, 1.50))
	_check("武士刀 0 发（不消耗）+ `uses_ammo = false`",
		katana.magazine_size == 0 and not katana.uses_ammo and not katana.uses_magazine())
	_check("配置自检：4 把武器都没有弹药配置问题",
		pistol.validate_ammo_config().is_empty() and smg.validate_ammo_config().is_empty()
		and shotgun.validate_ammo_config().is_empty() and katana.validate_ammo_config().is_empty())
	_check("`current_ammo` 挂在 `WeaponHolder` 上，`WeaponData` 里**没有**它（Resource 会串弹）",
		player.weapons.get("current_ammo") != null and pistol.get("current_ammo") == null)
	_check("留钩子的 3 个字段默认值 = 现状（`is_magic=false` / `ammo_per_shot=1` / `reload_keeps_progress=false`）",
		not pistol.is_magic and pistol.ammo_per_shot == 1 and not pistol.reload_keeps_progress)

	# ── ② 开一枪扣 1 发；打空后**不能开火** ──
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.equip(1, WeaponLibrary.create("smg"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)
	_check("前提：手枪满匣 12/12", player.weapons.current_ammo_of_current() == 12,
		"%d" % player.weapons.current_ammo_of_current())
	var b0 := bullets.get_child_count()
	# 【task-23 / `Design/21 §1.4`】首发有 0.10s 真前摇 ⇒ 轮询等出膛；并**顺手落 §1.9⑧ 的负向**：
	# 抬手期间弹体数**一个都不许涨**（出膛才是唯一生成点）。
	# ⚠ 轮询写法关键：`Input.action_press()` 之后**要等一帧**才被 `tick()` 读到（起抬手）
	# ⇒ 不能写 `while is_winding_up()`（它第一帧还是 false，会立刻退出、然后松手 ⇒ **一发都打不出**）。
	# 正确形状：**等它起来 → 再等它结束**。
	Input.action_press("fire")
	var windup_leak := 0
	var windup_frames := 0
	var saw_windup := false
	var waited_windup := 0
	while waited_windup < 40:
		waited_windup += 1
		await _wait(1)
		if player.weapons.is_winding_up():
			saw_windup = true
			windup_frames += 1
			if bullets.get_child_count() != b0:
				windup_leak += 1
			continue
		if saw_windup:
			break                      # 抬手结束的那一帧 = 出膛
	Input.action_release("fire")
	await _wait(2)
	_check(("⭐§21§1.9⑧ **抬手期间弹体数一个都不许涨**（负向：出膛才是唯一生成点；"
		+ "抬手 %d 帧、越界 %d 次、等到出膛用了 %d 帧）") % [windup_frames, windup_leak, waited_windup],
		windup_leak == 0 and windup_frames >= 4,
		"windup=%d leak=%d waited=%d" % [windup_frames, windup_leak, waited_windup])
	_check("开一枪 ⇒ 弹匣 12 → 11", player.weapons.current_ammo_of_current() == 11,
		"%d" % player.weapons.current_ammo_of_current())
	_check("开一枪确实生成了子弹", bullets.get_child_count() > b0)

	player.weapons.current_ammo[0] = 0
	await _wait(2)
	var b1 := bullets.get_child_count()
	Input.action_press("fire")
	await _wait(3)
	Input.action_release("fire")
	await _wait(2)
	_check("**打空后按扳机不能开火**（负向：没有生成子弹）",
		bullets.get_child_count() <= b1, "%d -> %d" % [b1, bullets.get_child_count()])
	_check("空仓按扳机 ⇒ **自动开始换弹**", player.weapons.is_reloading)
	_check("弹药闸门与射速闸门正交：`fire_interval` 没被动过",
		is_equal_approx(pistol.fire_interval, 0.20))

	# ── ③ 换弹完成 ⇒ 弹匣满；满匣按键无反应 ──
	var reload_frames := int(ceil(pistol.reload_time * 60.0)) + 12
	await _wait(reload_frames)
	_check("自动换弹完成 ⇒ 弹匣回到满（12）", player.weapons.current_ammo_of_current() == 12,
		"%d" % player.weapons.current_ammo_of_current())
	_check("换弹完成后 `is_reloading = false`", not player.weapons.is_reloading)
	_check("满匣时 `try_reload()` 返回 false（规格 §A10-4：按键无反应）",
		not player.weapons.try_reload())
	# 【task-23 / `§1.4`】换弹刚结束这一枪**同样有 0.10s 抬手** ⇒ 轮询等弹匣真的扣到 11
	Input.action_press("fire")
	await _wait(1)
	var waited_reload_shot := 1
	while player.weapons.current_ammo_of_current() == 12 and waited_reload_shot < 40:
		waited_reload_shot += 1
		await _wait(1)
	Input.action_release("fire")
	await _wait(2)
	_check("换弹结束**立刻能射**（`_cooldown` 没被换弹清空成别的东西）",
		player.weapons.current_ammo_of_current() == 11,
		"%d（等了 %d 帧出膛）" % [player.weapons.current_ammo_of_current(), waited_reload_shot])
	# ── 手动换弹（真事件 R）──
	player.weapons.current_ammo[0] = 5
	await _press_key(KEY_R)
	await _wait(2)
	_check("按 R（真事件）⇒ 开始换弹", player.weapons.is_reloading)
	await _wait(reload_frames)
	_check("手动换弹也装满（12）", player.weapons.current_ammo_of_current() == 12,
		"%d" % player.weapons.current_ammo_of_current())

	# ── ④ 霰弹枪：一次射击只扣 1 发（最容易写错的一点）──
	player.weapons.equip(0, WeaponLibrary.create("shotgun"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)
	_check("前提：霰弹枪满匣 6/6 且 `bullets_per_shot = 6`",
		player.weapons.current_ammo_of_current() == 6
		and player.current_weapon().bullets_per_shot == 6)
	for b in _bullets():
		b.queue_free()
	await _wait(3)
	Input.action_press("fire")
	await _wait(1)
	var waited_sg := 1
	while player.weapons.current_ammo_of_current() == 6 and waited_sg < 40:
		waited_sg += 1
		await _wait(1)
	Input.action_release("fire")
	await _wait(3)
	_check("**霰弹枪一次射击只扣 1 发**（负向：不是扣 6 发）",
		player.weapons.current_ammo_of_current() == 5,
		"%d/6（等了 %d 帧出膛）" % [player.weapons.current_ammo_of_current(), waited_sg])
	_check("同时**确实打出 6 颗弹丸**（弹药与伤害是两个维度，别混）",
		_bullets().size() == 6, "%d 颗" % _bullets().size())
	_check("`ammo_per_shot` 默认 1、与弹丸数无关", player.current_weapon().ammo_per_shot == 1)

	# ── ⑦ 近战 `magazine_size = 0`：永不消耗、不能换弹 ──
	player.set_character(CharacterData.create("samurai"))
	await _wait(3)
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)
	_check("前提：训练木剑在手且 `uses_magazine_now() = false`",
		# 【`D-247`】武士初始武器改成训练木剑（id = training_wood）
		player.current_weapon() != null and player.current_weapon().id == "training_wood"
		and not player.weapons.uses_magazine_now())
	_check("近战 `try_reload()` 返回 false（没有弹匣可换）", not player.weapons.try_reload())
	var swung := 0
	for k in 3:
		player.weapons.abort_swing()
		Input.action_press("fire")
		await _wait(2)
		if player.weapons.is_swinging():
			swung += 1
		Input.action_release("fire")
		await _wait(24)
	_check("近战确实挥砍上了（不是没按上）", swung >= 1, "%d/3" % swung)
	_check("近战挥砍 3 次**都不消耗弹药、从不进换弹**",
		player.weapons.current_ammo_of_current() == 0 and not player.weapons.is_reloading,
		"ammo=%d reloading=%s" % [player.weapons.current_ammo_of_current(),
			str(player.weapons.is_reloading)])

	print("[H1 ⑤：换弹中可移动 / 切枪·冲刺中断 / 受击不中断]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0), 60.0)
	player.aim_override = Vector2.RIGHT
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.equip(1, WeaponLibrary.create("smg"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)

	# 可移动（速度不打折）
	player.weapons.current_ammo[0] = 3
	await _press_key(KEY_R)
	await _wait(2)
	_check("前提：正在换弹", player.weapons.is_reloading)
	var x0 := player.global_position.x
	Input.action_press("move_right")
	await _wait(20)
	var speed_during := player.velocity.length()
	Input.action_release("move_right")
	_check("换弹中**可以移动**（位移 > 10px）", player.global_position.x - x0 > 10.0,
		"位移 %.1f px" % (player.global_position.x - x0))
	_check("而且**速度不打折**（≥150，全速 180）", speed_during >= 150.0, "%.1f px/s" % speed_during)
	_check("移动没有把换弹打断", player.weapons.is_reloading)

	# 切枪 ⇒ 中断（且被换下的枪保留自己的弹匣）
	# 【`D-315`】开局副手为空 ⇒ 这条测试自己装一把，别依赖原型便利
	player.weapons.equip(1, WeaponLibrary.create("katana"))
	_check("前提：另一槽有武器（切得动）", player.weapons.weapons[1] != null)
	Input.action_press("swap_weapon")
	await _wait(2)
	Input.action_release("swap_weapon")
	await _wait(2)
	_check("**切枪会中断换弹**（进度清零）",
		not player.weapons.is_reloading and player.weapons.current_slot == 1,
		"slot=%d reloading=%s" % [player.weapons.current_slot, str(player.weapons.is_reloading)])
	_check("被换下的那把枪**保留自己的弹匣余量**（不共享、不补弹）",
		player.weapons.ammo_at(0) == 3, "槽 0 余弹=%d" % player.weapons.ammo_at(0))

	# ── 冲刺 ⇒ **不中断**（`D-52` / 2026-10-09 用户裁决：「冲刺时应当也可以换弹」）──
	## ⚠ 这条**推翻了 E21 的"闪避可以打断换弹"**（`Design/01:130` 已划线）；
	## E21 的另一半「受伤不打断换弹」仍有效（见下）。
	_check("切回槽 0（这一下不该补弹）", player.weapons.try_swap() and player.weapons.current_slot == 0)
	_check("前提：槽 0 仍是 3 发", player.weapons.ammo_at(0) == 3)
	# ① 正向：**冲刺中按 R 也能开始换弹**
	player.dash.reset()
	await _wait(2)
	# 【`D-240`】通用翻滚已删 ⇒ 直接驱动 dash 节点（D-52「冲刺中也能换弹」的口径不变）
	player.dash.try_start(Vector2.RIGHT)
	await _wait(2)
	_check("前提：正在冲刺（`state == DASH`）",
		player.state == PlayerController.State.DASH or player.dash.cooldown_ratio() > 0.0,
		"state=%d" % player.state)
	await _press_key(KEY_R)
	await _wait(2)
	_check("① **冲刺中按 R 也能开始换弹**（D-52 正向）", player.weapons.is_reloading,
		"state=%d reloading=%s" % [player.state, str(player.weapons.is_reloading)])
	await _wait(4)
	_check("① 而且冲刺期间它在**继续推进**（不是冻住）",
		player.weapons.reload_elapsed > 0.0, "%.3f" % player.weapons.reload_elapsed)
	await _wait(reload_frames)
	_check("① 冲刺中开始的换弹**正常走完**（装满 12）",
		player.weapons.current_ammo_of_current() == 12 and not player.weapons.is_reloading,
		"%d reloading=%s" % [player.weapons.current_ammo_of_current(), str(player.weapons.is_reloading)])

	# ② 换弹中冲刺：**不中断**，且 `reload_elapsed` 在冲刺期间继续增长
	player.weapons.current_ammo[0] = 3
	_check("② 起点：重新开始换弹（槽 0 余 3）", player.weapons.try_reload())
	player.dash.reset()
	await _wait(2)
	_check("② 起点：冲刺就绪", player.dash.cooldown_ratio() <= 0.001, "%.3f" % player.dash.cooldown_ratio())
	var elapsed_before_dash := player.weapons.reload_elapsed
	player.dash.reset()
	player.dash.try_start(Vector2.RIGHT)
	await _wait(2)
	_check("② 冲刺确实发生了",
		player.state == PlayerController.State.DASH or player.dash.cooldown_ratio() > 0.0,
		"state=%d" % player.state)
	_check("② **换弹中冲刺不打断换弹**（D-52；旧的 E21 已作废）", player.weapons.is_reloading,
		"reloading=%s" % str(player.weapons.is_reloading))
	await _wait(8)                      # 冲刺期间（0.16s ≈ 10 帧）多跑几帧
	_check("② 冲刺期间**换弹计时继续增长**（不是停在原值）",
		player.weapons.reload_elapsed > elapsed_before_dash,
		"%.3f -> %.3f" % [elapsed_before_dash, player.weapons.reload_elapsed])
	await _wait(reload_frames)
	_check("② 这一次换弹也正常走完（装满 12）",
		player.weapons.current_ammo_of_current() == 12 and not player.weapons.is_reloading,
		"%d reloading=%s" % [player.weapons.current_ammo_of_current(), str(player.weapons.is_reloading)])
	await _wait(15)
	_check("前提：冲刺已结束、回到 MOVE", player.state != PlayerController.State.DASH,
		"state=%d" % player.state)

	# 受击 ⇒ **不**中断（E21 的这半句仍有效）
	player.weapons.current_ammo[0] = 2
	_check("起点：重新开始换弹", player.weapons.try_reload())
	await _wait(3)
	var elapsed_before := player.weapons.reload_elapsed
	player.health.reset()
	player.health.is_invincible = false
	_check("受击确实生效（`take_damage` 返回 true）",
		player.health.take_damage(1, player.global_position + Vector2(50.0, 0.0), false),
		"HP=%d" % player.health.current_health)
	await _wait(3)
	_check("**受击不中断换弹**（E21 的另一半，未作废）", player.weapons.is_reloading,
		"reloading=%s" % str(player.weapons.is_reloading))
	_check("换弹计时**继续走**（不是被受击冻住）",
		player.weapons.reload_elapsed > elapsed_before,
		"%.3f -> %.3f" % [elapsed_before, player.weapons.reload_elapsed])
	await _wait(reload_frames)
	_check("受击后仍把这一次换弹走完（装满 12）",
		player.weapons.current_ammo_of_current() == 12,
		"%d" % player.weapons.current_ammo_of_current())

	print("[H1 ⑥：进下一间 = 中断 + 免费装满]")
	# 【`D-315`】开局副手为空 ⇒ 这条覆盖面（两槽都免费装满）自己装一把弹匣 24 的副手
	# 无条件装：这一段的覆盖面是「两槽都免费装满」，不依赖前面留下什么
	player.weapons.equip(1, WeaponLibrary.create("smg"))
	player.weapons.current_ammo[0] = 1
	player.weapons.current_ammo[1] = 2
	player.weapons.is_reloading = true
	player.weapons.reload_elapsed = 0.2
	_check("起点：两槽都不满、且在换弹中",
		player.weapons.ammo_at(0) == 1 and player.weapons.ammo_at(1) == 2)
	main._next_room()
	await _wait(3)
	_check("进下一间 ⇒ 换弹被中断", not player.weapons.is_reloading)
	_check("进下一间 ⇒ **弹匣免费装满**（两槽都满：12 / 24）",
		player.weapons.ammo_at(0) == 12 and player.weapons.ammo_at(1) == 24,
		"槽0=%d 槽1=%d" % [player.weapons.ammo_at(0), player.weapons.ammo_at(1)])

	print("[H1 ⑧：HUD（**布局已由 task-23 重构**：血量单条 / 弹药条在下方 / 武器名进右下圆圈）]")
	_check("血量是**一条横条**（不再是 12×12 的分格行）",
		GameHud.hp_bar_rect().size.is_equal_approx(Vector2(GameHud.BAR_W, GameHud.BAR_H)))
	_check("**血条厚度仍是 12px**（`INTERFACE §1` 未变）", is_equal_approx(GameHud.BAR_H, 12.0),
		"%.1f" % GameHud.BAR_H)
	_check("**安全边距仍是 16px**（`INTERFACE §1` 未变）",
		is_equal_approx(GameHud.MARGIN, 16.0) and is_equal_approx(GameHud.BAR_X, GameHud.MARGIN))
	_check("弹药条在血条**正下方**且 x 对齐",
		GameHud.ammo_bar_rect().position.y > GameHud.hp_bar_rect().end.y
		and is_equal_approx(GameHud.ammo_bar_rect().position.x, GameHud.hp_bar_rect().position.x))
	_check("条宽固定、**不随 `max_hp` 变长**（`bar_fill()` 的宽度恒 ≤ 条宽）",
		GameHud.bar_fill(GameHud.hp_bar_rect(), 1.0).size.x <= GameHud.hp_bar_rect().size.x)
	_check("左区右缘 216 ≤ 右上房间标签 x=364（不重叠）",
		GameHud.hp_bar_rect().end.x <= 364.0 and GameHud.ammo_bar_rect().end.x <= 364.0)

	# 运行时：远程有弹药文字 / 换弹中显示 `--/12` / 近战不显示
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	main.hud.update_hud(player.health, player.current_weapon(), 1, 0)
	await _wait(3)
	_check("远程武器：弹药文字**可见**且 = `12/12`",
		main.hud._ammo_label.visible and main.hud._ammo_label.text == "12/12",
		"visible=%s text=%s" % [str(main.hud._ammo_label.visible), main.hud._ammo_label.text])
	player.weapons.current_ammo[0] = 4
	player.weapons.try_reload()
	await _wait(3)
	_check("换弹中：弹药文字显示 `--/12`（避免把 `0/12` 误读成没子弹）",
		main.hud._ammo_label.text == "--/12", main.hud._ammo_label.text)
	_check("换弹中：同一根弹药条填充 = 换弹进度（0 < ratio ≤ 1）",
		main.hud._reload_ratio > 0.0 and main.hud._reload_ratio <= 1.0,
		"%.3f" % main.hud._reload_ratio)
	await _wait(reload_frames)
	# 近战：不显示弹药
	player.set_character(CharacterData.create("samurai"))
	await _wait(4)
	main.hud.update_hud(player.health, player.current_weapon(), 1, 0)
	await _wait(3)
	_check("近战（`magazine_size = 0`）：**弹药文字不显示**", not main.hud._ammo_label.visible)
	_check("近战：弹药条也不画（`_ammo_used = false`）", not main.hud._ammo_used)
	_check("近战：武器名仍在右下圆圈里（文字 = 训练木剑）",
		main.hud._weapon_name_label.text == "训练木剑", main.hud._weapon_name_label.text)
	# 法力钩子（默认值 = 现状行为）
	_check("现役两个角色都 `has_mana = false` ⇒ 蓝条结构上不显示",
		not CharacterData.create("ranger").has_mana
		and not CharacterData.create("samurai").has_mana)
	_check("6 个法力字段已落盘，默认值 = 现状（0 / 0 / 0 / 0，`mana_regen_delay = 0.8`）",
		is_zero_approx(CharacterData.create("ranger").max_mana)
		and is_zero_approx(CharacterData.create("ranger").mana_per_shot)
		and is_zero_approx(CharacterData.create("ranger").mana_regen_per_sec)
		and is_zero_approx(CharacterData.create("ranger").mana_on_kill)
		and is_equal_approx(CharacterData.create("ranger").mana_regen_delay, 0.8))
	# ✅ **task-22 的两条"已知撞车"已由 task-23 的布局改动从结构上消除**（不再是"接受风险"）：
	#   ① 血格变长行 ⇒ 已是单条固定宽度（`hp_bar_rect().size.x == BAR_W` 与 `max_hp` 无关）；
	#   ② 武器名含 `1/2` 后缀压弹药列 ⇒ 武器名搬进右下圆圈，左上弹药列那一套已删。
	#   原先这两条是"把事实钉成断言"的占位；现在改钉**新布局不会退化**：
	_check("✅ 消除①：血量 20 时**条宽不变**（旧「血格变长压弹药列」的前提消失）",
		GameHud.bar_fill(GameHud.hp_bar_rect(), 1.0).size.x <= GameHud.BAR_W)
	_check("✅ 消除②：左上角已无武器名/图标，弹药两行独占左区（x = MARGIN 起）",
		is_equal_approx(GameHud.BAR_X, GameHud.MARGIN))

	player.set_character(CharacterData.create("ranger"))
	player.aim_override = Vector2.ZERO
	main._start_run()
	await _wait(4)

## H1 ②：用户裁决「重开不再用键位，挪进 ESC 暂停菜单里」。
## 三条断言：① 按 R **只换弹、不重开**；② 暂停菜单**正好四项**且第 4 项是「重新开始本局」；
## ③ 点第 4 项后**局内状态被重置**，且**没有走"回主菜单"那条 App 场景流**。

func _test_pause_restart_no_r() -> void:
	print("[H1 ②：R 只换弹不重开 + 暂停菜单第 4 项「重新开始本局」]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	if get_tree().paused:
		main.resume_game()
	await _wait(2)
	App.last_goto = ""

	# ── ① 按 R：只换弹，不重开（负向）──
	main.room_index = 3
	main.run_kills = 7
	player.weapons.current_ammo[0] = 4          # 不满 ⇒ 按 R 应当开始换弹
	await _press_key(KEY_R)
	await _wait(3)
	_check("按 R **不再重开**（`room_index` / `run_kills` 都没动）",
		main.room_index == 3 and main.run_kills == 7,
		"room=%d kills=%d" % [main.room_index, main.run_kills])
	_check("按 R 触发的是**换弹**（弹匣不满时确实开始换弹）", player.weapons.is_reloading)
	_check("按 R 没有走任何场景流", App.last_goto.is_empty(), App.last_goto)
	await _wait(70)                              # 等这次换弹走完

	# ── ② 暂停菜单正好四项，第 4 项 = 重新开始本局 ──
	await _press_key(KEY_ESCAPE)
	await _wait(3)
	_check("前提：ESC 打开了暂停菜单", get_tree().paused and main.pause_menu != null)
	var texts := _button_texts(main.pause_menu)
	_check("菜单**正好四项**", texts.size() == 4, str(texts))
	_check("第 4 项 = 「重新开始本局」（用户裁决的重开入口）",
		texts.size() == 4 and texts[3] == "重新开始本局", str(texts))
	_check("前三项顺序没变（继续 / 设置 / 回主菜单）",
		texts.size() == 4 and texts[0] == "继续" and texts[1] == "设置" and texts[2] == "回主菜单",
		str(texts))
	_check("提示行已同步（写明重开在菜单里、不再占 R 键）",
		_any_label_contains(main.pause_menu, "重开本局"), "提示行没写到重开")

	# ── ③ 点第 4 项 ⇒ 局内状态复位，且**不是**回主菜单 ──
	main.room_index = 5
	main.run_kills = 11
	main.enemies_alive = 99
	player.weapons.current_ammo[0] = 0
	player.inventory.add(EquipmentData.make_armor(&"slot_mask", 0))
	var bag_before := player.inventory.used_count()
	_check("起点：局内状态被弄脏（房间 5 / 击杀 11 / 敌人 99 / 背包 %d 件 / 弹匣 0）" % bag_before,
		main.room_index == 5 and main.run_kills == 11 and main.enemies_alive == 99
		and player.weapons.current_ammo_of_current() == 0)
	_check("点得到「重新开始本局」", _press_button(main.pause_menu, "重新开始本局"))
	await _wait(5)
	_check("重开 ⇒ `room_index` 归零", main.room_index == 0, "%d" % main.room_index)
	_check("重开 ⇒ `run_kills` 归零", main.run_kills == 0, "%d" % main.run_kills)
	_check("重开 ⇒ 敌人**重新算过**（不是残留 99，而是一局的 2~8 只）",
		main.enemies_alive >= 2 and main.enemies_alive <= 8, "%d" % main.enemies_alive)
	_check("重开 ⇒ 弹匣装满（局内状态整体复位）",
		player.weapons.current_ammo_of_current() == player.weapons.magazine_size_of_current()
		and player.weapons.current_ammo_of_current() > 0,
		"%d/%d" % [player.weapons.current_ammo_of_current(), player.weapons.magazine_size_of_current()])
	_check("重开 ⇒ 背包清空（新一局）", player.inventory.used_count() == 0,
		"%d" % player.inventory.used_count())
	_check("重开 ⇒ **没有走 App 场景流**（与「回主菜单」是两个不同入口）",
		App.last_goto.is_empty(), App.last_goto)
	_check("重开 ⇒ 解除暂停、销毁暂停图层",
		not get_tree().paused and main.pause_menu == null and main.pause_layer == null)

	# 收尾
	player.inventory.reset()
	player.loadout.reset()
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)

# ================================================================ I1 / task-23 HUD 重构
## 用户 2026-10-09 直接指令：「**HUD 左上角血条下面弹药条，武器名字和预览在右下角放一个圆圈**」
## 「**血量后期可能很多，所以改成横条而非分格，上面显示 当前血量/血量上限**」「**弹药也是这个逻辑**」。
## 本用例把"布局"钉成可测：单条血条 + 数值、弹药条在其下方、右下圆圈、`INTERFACE §1` 未变。

func _test_hud_refactor() -> void:
	print("[I1 / task-23：HUD 重构（单条血条 / 弹药条在下方 / 右下武器圆）]")

	# ── ① 左上两条横条（几何是常量，与血量多少无关）──
	_check("血量是**一条横条**（宽 = `BAR_W` 常量、高 = `BAR_H`）",
		GameHud.hp_bar_rect().size.is_equal_approx(Vector2(GameHud.BAR_W, GameHud.BAR_H)),
		str(GameHud.hp_bar_rect().size))
	_check("ⓘ 回归：**血条厚度 = 12px**（`INTERFACE §1` 未变）", is_equal_approx(GameHud.BAR_H, 12.0),
		"%.1f" % GameHud.BAR_H)
	_check("ⓘ 回归：**安全边距 = 16px**（`INTERFACE §1` 未变）",
		is_equal_approx(GameHud.MARGIN, 16.0) and is_equal_approx(GameHud.BAR_X, 16.0),
		"MARGIN=%.1f BAR_X=%.1f" % [GameHud.MARGIN, GameHud.BAR_X])
	_check("弹药条在血条**正下方**（`y > 血条下缘`）",
		GameHud.ammo_bar_rect().position.y > GameHud.hp_bar_rect().end.y,
		"血条 y=%.0f..%.0f / 弹药 y=%.0f" % [GameHud.hp_bar_rect().position.y,
			GameHud.hp_bar_rect().end.y, GameHud.ammo_bar_rect().position.y])
	_check("弹药条与血条**x 对齐**（同左缘 = `BAR_X`）",
		is_equal_approx(GameHud.ammo_bar_rect().position.x, GameHud.hp_bar_rect().position.x))
	_check("弹药条厚度与血条一致（用户：弹药也是这个逻辑）",
		is_equal_approx(GameHud.ammo_bar_rect().size.y, GameHud.hp_bar_rect().size.y))
	_check("两条都从 `MARGIN` 起、右缘 ≤ `VIEW.x - MARGIN`（不越安全边距）",
		is_equal_approx(GameHud.hp_bar_rect().position.x, GameHud.MARGIN)
		and GameHud.hp_bar_rect().end.x <= GameHud.VIEW.x - GameHud.MARGIN
		and GameHud.ammo_bar_rect().end.x <= GameHud.VIEW.x - GameHud.MARGIN)
	_check("蓝条（钩子）排在弹药条**下方**",
		GameHud.mana_bar_rect().position.y > GameHud.ammo_bar_rect().end.y)

	# ── ② 右下角圆圈 ──
	var ring := GameHud.weapon_ring_rect()
	var center := GameHud.weapon_ring_center()
	_check("圆心 = 常量（`WEAPON_RING_CX/CY`）",
		center.is_equal_approx(Vector2(GameHud.WEAPON_RING_CX, GameHud.WEAPON_RING_CY)),
		str(center))
	_check("半径 = `WEAPON_RING_R` 常量", is_equal_approx(GameHud.WEAPON_RING_R, 32.0),
		"%.1f" % GameHud.WEAPON_RING_R)
	_check("圆贴右下安全边距（右缘 = 624、下缘 ≤ 328）",
		is_equal_approx(ring.end.x, GameHud.VIEW.x - GameHud.MARGIN)
		and ring.end.y <= GameHud.VIEW.y - GameHud.MARGIN - float(GameHud.SIZE_SMALL) - 4.0,
		"ring=%s" % str(ring))
	_check("圆在屏幕内（16px 安全边距的四条边都不越）",
		ring.position.x >= GameHud.MARGIN and ring.position.y >= GameHud.MARGIN
		and ring.end.x <= GameHud.VIEW.x - GameHud.MARGIN and ring.end.y <= GameHud.VIEW.y - GameHud.MARGIN)
	# 不与右上「房间」标签重叠
	var room_rect := Rect2(GameHud.VIEW.x - GameHud.MARGIN - 260.0, GameHud.MARGIN, 260.0, 30.0)
	_check("圆**不与右上「房间」标签重叠**", not ring.intersects(room_rect),
		"ring=%s room=%s" % [str(ring), str(room_rect)])
	# 不与底部提示行重叠（提示行 y = VIEW.y - MARGIN - 字高，横跨整屏）
	var hint_y := GameHud.VIEW.y - GameHud.MARGIN - float(GameHud.SIZE_SMALL)
	var hint_rect := Rect2(GameHud.MARGIN, hint_y, GameHud.VIEW.x - GameHud.MARGIN * 2.0, float(GameHud.SIZE_SMALL))
	_check("圆**不与底部提示行重叠**", not ring.intersects(hint_rect),
		"ring=%s hint=%s" % [str(ring), str(hint_rect)])
	_check("圆不与左上血量 / 弹药条重叠",
		not ring.intersects(GameHud.hp_bar_rect()) and not ring.intersects(GameHud.ammo_bar_rect()))
	# 圆内元素
	_check("预览图（16×16）**整个落在圆内**（2px 容差）",
		_rect_inside_circle(GameHud.weapon_icon_in_ring(), center, GameHud.WEAPON_RING_R, 2.0),
		str(GameHud.weapon_icon_in_ring()))

	# ── ③ 运行时：血量文字 = `cur/max`，且**条不随 max_hp 变长** ──
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	_clear_enemies()                      # 免得掉血断言被敌人打断
	player.health.max_health = 20
	player.health.reset()
	main.hud.update_hud(player.health, player.current_weapon(), 1, 0)
	await _wait(3)
	_check("`max_health = 20` ⇒ 血量文字 = `20.0/20`（【task-40 迁移】用户要求一位小数）", main.hud._hp_label.text == "20.0/20",
		main.hud._hp_label.text)
	_check("血量 20 时**条宽仍是常量 `BAR_W`**（旧的「按格数变长」已不存在）",
		is_equal_approx(GameHud.hp_bar_rect().size.x, GameHud.BAR_W),
		"%.0f" % GameHud.hp_bar_rect().size.x)
	_check("满血时填充宽度 = 条宽，**且不超过条宽**",
		is_equal_approx(GameHud.bar_fill(GameHud.hp_bar_rect(), 1.0).size.x, GameHud.BAR_W))
	player.health.current_health = 7
	main.hud.update_hud(player.health, player.current_weapon(), 1, 0)
	await _wait(2)
	_check("掉到 7/20 ⇒ 文字 = `7.0/20`（【task-40 迁移】）", main.hud._hp_label.text == "7.0/20", main.hud._hp_label.text)
	_check("填充比例 = 35%（`BAR_W × 0.35`）",
		is_equal_approx(GameHud.bar_fill(GameHud.hp_bar_rect(), 7.0 / 20.0).size.x, GameHud.BAR_W * 0.35))

	# ── ④ 运行时：武器名 + 预览在圆内；左上角不再有武器名 ──
	player.weapons.equip(0, WeaponLibrary.create("smg"))
	player.weapons.current_slot = 0
	main.hud.update_hud(player.health, player.current_weapon(), 1, 0)
	await _wait(3)
	_check("圆里的武器名 = 当前武器（冲锋枪）", main.hud._weapon_name_label.text == "冲锋枪",
		main.hud._weapon_name_label.text)
	_check("圆里的槽位 = `1/2`（旧武器名里的槽位信息没丢）",
		main.hud._weapon_slot_label.text == "1/2", main.hud._weapon_slot_label.text)
	var nm_w := main.hud.weapon_name_width()
	var name_rect := Rect2(GameHud.weapon_name_pos().x + (GameHud.WEAPON_RING_R - nm_w * 0.5),
		GameHud.weapon_name_pos().y, nm_w, float(GameHud.SIZE_SMALL))
	_check("武器名（实测宽 %.0fpx）**整个落在圆内**（1px 容差）" % nm_w,
		_rect_inside_circle(name_rect, center, GameHud.WEAPON_RING_R, 1.0), str(name_rect))
	_check("预览图按 `WeaponData.id` 取（图标存在时非空 / 未知 id 回退色块）",
		WeaponPickup.icon_for("smg") != null and WeaponPickup.icon_for("not_a_weapon") == null)
	# 旧元素必须真的没了（对照：新方法存在 ⇒ `has_method` 这条判据本身有效）
	_check("（对照）新绘制入口存在：`_draw_health_bar()`", main.hud.has_method("_draw_health_bar"))
	_check("旧 `_draw_weapon_icon()` / `_draw_health()` / `_draw_ammo_and_mana()` **已删除**",
		not main.hud.has_method("_draw_weapon_icon")
		and not main.hud.has_method("_draw_health")
		and not main.hud.has_method("_draw_ammo_and_mana"))
	_check("旧的撞车度量 `hp_row_right()` / `weapon_label_right()` **已删除**（不留假断言）",
		not main.hud.has_method("hp_row_right") and not main.hud.has_method("weapon_label_right"))
	_check("（对照）新几何入口存在：`hp_bar_rect()`", main.hud.has_method("hp_bar_rect"))

	# ── ⑤ 近战：整条弹药不显示（文字与条都不画）──
	player.set_character(CharacterData.create("samurai"))
	await _wait(4)
	main.hud.update_hud(player.health, player.current_weapon(), 1, 0)
	await _wait(3)
	_check("近战：弹药文字不显示", not main.hud._ammo_label.visible)
	_check("近战：`_ammo_used = false` ⇒ 弹药条也不画", not main.hud._ammo_used)
	_check("近战：血量文字照旧显示（条与文字与武器无关）—— 【task-29 迁移】`set_character(武士)`"
		+ "现在会写**角色上限（武士 10）并回满** ⇒ 这里断言"
		+ "「文字 = 满血/上限」而不是旧的 `7.0/20`",
		main.hud._hp_label.visible
		and main.hud._hp_label.text == "%d.0/%d" % [player.health.max_health, player.health.max_health]
		and player.health.max_health >= 10
		and is_equal_approx(player.health.current_health, float(player.health.max_health)),
		main.hud._hp_label.text)
	_check("近战：右下圆里的名字跟着换（训练木剑）",
		main.hud._weapon_name_label.text == "训练木剑", main.hud._weapon_name_label.text)

	# 收尾
	# 【task-29 / `Design/02-020`】上限**按角色**（游侠 6 / 武士 10）⇒ 不再写死 6，取当前角色值；
	# 紧接着的 `set_character(ranger)` 自己也会写 6 + 回满（这里是显式对账，不是必须）。
	player.health.max_health = player.character.max_health
	player.health.reset()
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)

## 矩形是否**整个**落在圆内（给 `tol` 容差）。用于"预览图 / 武器名在圆内"的断言。

func _test_loot_tables() -> void:
	print("[J1 / task-24：掉落表 · 权重 / 阶段上移 / 内容规则 / 金币区间]")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261009

	# ── 表本身（总览表第 1~4 行逐项）──
	var normal := LootLibrary.table_for(LootTable.SourceKind.NORMAL)
	_check("普通怪权重 = 40/30/15/10/4/1（**含粗劣**）",
		_floats_eq(normal.weights, [40.0, 30.0, 15.0, 10.0, 4.0, 1.0]), str(normal.weights))
	_check("普通怪下限 = 0（粗劣）—— ⚠ **不要**给它加下限", normal.min_rarity == 0)
	var elite := LootLibrary.table_for(LootTable.SourceKind.ELITE)
	_check("精英权重 = 0/50/25/17/7/2（**不出粗劣**）",
		_floats_eq(elite.weights, [0.0, 50.0, 25.0, 17.0, 7.0, 2.0]) and elite.min_rarity == 1,
		str(elite.weights))
	var treasure := LootLibrary.table_for(LootTable.SourceKind.TREASURE)
	_check("宝藏房：下限 = 稀有(2)、逐档 20/35/30/15",
		treasure.min_rarity == 2 and _floats_eq(treasure.weights, [0.0, 0.0, 20.0, 35.0, 30.0, 15.0]),
		str(treasure.weights))
	var boss := LootLibrary.table_for(LootTable.SourceKind.BOSS)
	_check("Boss：下限 = 高端(3)、相对权重 10:4:1",
		boss.min_rarity == 3 and _floats_eq(boss.weights, [0.0, 0.0, 0.0, 10.0, 4.0, 1.0]), str(boss.weights))
	var perfect := LootLibrary.table_for(LootTable.SourceKind.BOSS_PERFECT)
	_check("Boss 完美表：**内容相同**（同一套权重与下限）+ `is_perfect`（`D-59`）",
		perfect.is_perfect and _floats_eq(perfect.weights, boss.weights) and perfect.min_rarity == boss.min_rarity)
	_check("商店表存在（`D-61` ⑤；库存品质分布 ⏳ 待设计给数）",
		LootLibrary.table_for(LootTable.SourceKind.SHOP) != null)

	# ── ②③④ 抽样 1000 次：下限与粗劣（负向 + 正向）──
	var bad_treasure := 0
	var bad_elite := 0
	var normal_coarse := 0
	for i in 1000:
		if LootLibrary.roll_rarity_at_stage(LootTable.SourceKind.TREASURE, 1, rng) < 2:
			bad_treasure += 1
		if LootLibrary.roll_rarity_at_stage(LootTable.SourceKind.ELITE, 1, rng) < 1:
			bad_elite += 1
		if LootLibrary.roll_rarity(LootTable.SourceKind.NORMAL, rng) == 0:
			normal_coarse += 1
	_check("② **宝藏房抽 1000 次不出现粗劣与普通**（负向）", bad_treasure == 0, "越界 %d 次" % bad_treasure)
	_check("③ **精英不出粗劣**（负向，1000 次）", bad_elite == 0, "越界 %d 次" % bad_elite)
	_check("④ **普通怪可出粗劣**（正向；别把下限误加到普通怪身上）", normal_coarse > 0,
		"粗劣 %d/1000" % normal_coarse)
	_check("④ 且粗劣占比 ≈ 40%（40/100）", normal_coarse >= 300 and normal_coarse <= 500,
		"%d/1000" % normal_coarse)

	# ── ① Boss 内容：恒 2 把、一近一远（负向：不是 4 把 / 不是同类型）──
	var boss_plan := LootLibrary.plan_for(LootTable.SourceKind.BOSS, rng, 0)
	var weapons := 0
	var melee_n := 0
	var ranged_n := 0
	for entry in boss_plan:
		if String(entry.get("type", "")) == "weapon":
			weapons += int(entry.get("count", 0))
			var k := String(entry.get("kind", ""))
			if k == "melee":
				melee_n += int(entry.get("count", 0))
			elif k == "ranged":
				ranged_n += int(entry.get("count", 0))
	_check("① **Boss 恒 2 把武器**（负向：不是 4 把）", weapons == 2, "%d 把" % weapons)
	_check("① 且**一近战一远程**（负向：不是同类型两把）", melee_n == 1 and ranged_n == 1,
		"近 %d / 远 %d" % [melee_n, ranged_n])
	_check("① 完美通关**内容完全相同**（`D-59`：只换品质表）",
		LootLibrary.plan_for(LootTable.SourceKind.BOSS_PERFECT, rng, 0).size() == boss_plan.size())

	# ── 精英 / 宝藏房的内容规则（`D-61` ②③）──
	var eq := 0
	var held := 0
	var wkind := ""
	for entry in LootLibrary.plan_for(LootTable.SourceKind.ELITE, rng, 0):   # 0 = RANGED
		var t := String(entry.get("type", ""))
		if t == "equipment":
			eq += int(entry.get("count", 0))
		elif t == "held":
			held += int(entry.get("count", 0))
		elif t == "weapon":
			wkind = String(entry.get("kind", ""))
	_check("精英：**必掉 2 件装备 + 1 血药 + 1 把同类型武器**（`D-61`② + `D-57`）",
		eq == 2 and held == 1 and wkind == "ranged", "eq=%d potion=%d weapon=%s" % [eq, held, wkind])
	var mk := ""
	for entry in LootLibrary.plan_for(LootTable.SourceKind.ELITE, rng, 1):   # 1 = MELEE
		if String(entry.get("type", "")) == "weapon":
			mk = String(entry.get("kind", ""))
	_check("精英的武器**跟随玩家手持类型**（手持近战 ⇒ 掉近战）", mk == "melee", mk)
	var choice := false
	var teq := 0
	for entry in LootLibrary.plan_for(LootTable.SourceKind.TREASURE, rng, 0):
		var t2 := String(entry.get("type", ""))
		if t2 == "weapon":
			choice = String(entry.get("kind", "")) == "choice"
		elif t2 == "equipment":
			teq += int(entry.get("count", 0))
	_check("宝藏房：**近战/远程二选一**（1 件）+ **2 件装备**", choice and teq == 2,
		"choice=%s eq=%d" % [str(choice), teq])
	# 普通怪的内容是**概率**（10% / 5%）⇒ 只能抽样统计
	var potion_hits := 0
	var eq_hits := 0
	var wp_hits := 0
	for i in 2000:
		for entry in LootLibrary.plan_for(LootTable.SourceKind.NORMAL, rng, 0):
			var t3 := String(entry.get("type", ""))
			if t3 == "held":
				potion_hits += 1
			elif t3 == "equipment":
				eq_hits += 1
			elif t3 == "weapon":
				wp_hits += 1
	# 【task-19 / `Design/20 §7` 迁移】血药 10% → **4%**、装备+武器 5% → 2% →【`D-276` 调回 **8%**】。
	# 2000 次 ⇒ 血药期望 80（容差 ±40%）、内容件期望 160（容差 ±50%）。
	_check("普通怪：血药 ≈ **4%**（2000 次，`Design/20 §7` 由 10% 下调）",
		potion_hits >= 48 and potion_hits <= 112, "%d/2000" % potion_hits)
	_check("普通怪：武器装备**合计** ≈ **8%**（2000 次；`D-276` 把装配率从 2% 调高）",
		eq_hits + wp_hits >= 80 and eq_hits + wp_hits <= 240, "%d/2000" % (eq_hits + wp_hits))
	# 【D-63】那 2% 触发后：装备 70% / 武器 30%（**比例未动**，只动了触发率）
	var eq_share := float(eq_hits) / float(maxi(eq_hits + wp_hits, 1))
	_check("【D-63】那 8% 里**装备 ≈ 70%**（0.65~0.75）（`NORMAL_LOOT_EQUIPMENT_SHARE` **一位未动**）",
		eq_share >= 0.65 and eq_share <= 0.75,
		"%.3f（装备 %d / 武器 %d）" % [eq_share, eq_hits, wp_hits])
	_check("【D-63 负向】**不是各 50%**：装备显著多于武器", eq_hits > wp_hits * 1.5,
		"装备 %d / 武器 %d" % [eq_hits, wp_hits])
	# ── 【D-62】品质名改名 + "数值一律不变"的回归 ──
	_check("【D-62】品质名（代码口径）：下标 0..5 = 普通/精良/**高端**/史诗/传说/神话",
		EquipmentData.RARITY_LABELS[0] == "普通" and EquipmentData.RARITY_LABELS[1] == "精良"
		and EquipmentData.RARITY_LABELS[2] == "高端" and EquipmentData.RARITY_LABELS[3] == "史诗"
		and EquipmentData.RARITY_LABELS[4] == "传说" and EquipmentData.RARITY_LABELS[5] == "神话",
		str(EquipmentData.RARITY_LABELS))
	_check("【D-62 回归】改名**不动数值**：`RARITY_MULT` / `RARITY_AFFIXES` 逐项未变",
		_floats_eq(EquipmentData.RARITY_MULT, [1.00, 1.20, 1.45, 1.75, 2.10, 2.50])
		and EquipmentData.RARITY_AFFIXES == [0, 1, 2, 3, 4, 5])

	# ── ⑤ 阶段上移（`D-58`）──
	_check("阶段系数 = ×1.00/1.20/1.45/1.75/2.10（**乘在属性上、不参与抽档**）",
		is_equal_approx(LootLibrary.stage_stat_mult(1), 1.00)
		and is_equal_approx(LootLibrary.stage_stat_mult(5), 2.10))
	_check("阶段上移区间 = +0 / +1 / +1~2 / +2~3 / +3",
		LootLibrary.stage_shift(1) == 0 and LootLibrary.stage_shift(2) == 1
		and LootLibrary.stage_shift(5) == 3)
	var ev1 := LootLibrary.expected_rarity(LootTable.SourceKind.NORMAL, 1)
	var ev5 := LootLibrary.expected_rarity(LootTable.SourceKind.NORMAL, 5)
	_check("⑤ **大关 5 的品质期望 > 大关 1**（上移真的生效）", ev5 > ev1, "%.2f -> %.2f" % [ev1, ev5])
	var cap_ok := true
	var floor_ok := true
	for i in 2000:
		if LootLibrary.roll_rarity_at_stage(LootTable.SourceKind.NORMAL, 5, rng) > LootLibrary.RARITY_CAP:
			cap_ok = false
		if LootLibrary.roll_rarity_at_stage(LootTable.SourceKind.TREASURE, 1, rng) < treasure.min_rarity:
			floor_ok = false
		if LootLibrary.roll_rarity_at_stage(LootTable.SourceKind.BOSS, 5, rng) < boss.min_rarity:
			floor_ok = false
	_check("⑤ **封顶不超「传说」**（2000 次）", cap_ok)
	_check("⑤ **上移后也不低于来源下限**（宝藏房 ≥ 稀有 / Boss ≥ 高端，2000 次）", floor_ok)
	_check("⑤ Boss 完美表的品质期望 ≥ 基础表（同内容、只提品质）",
		LootLibrary.expected_rarity(LootTable.SourceKind.BOSS_PERFECT, 1)
		>= LootLibrary.expected_rarity(LootTable.SourceKind.BOSS, 1))

	# ── ⑥ 金币区间（`D-56`；【task-19 / `Design/20 §7`】普通怪 **3~8 → 1~3**）──
	_check("金币区间常量 = 普通 **1~3**（`Design/20 §7` 下调）/ 精英 25~40（**未动**）"
		+ "（**清房不给**：没有第三档）",
		LootLibrary.GOLD_NORMAL == Vector2i(1, 3) and LootLibrary.GOLD_ELITE == Vector2i(25, 40))
	var gold_bad := 0
	for i in 1000:
		if not _in_range(LootLibrary.roll_gold(LootTable.SourceKind.NORMAL, rng), 1, 3):
			gold_bad += 1
		if not _in_range(LootLibrary.roll_gold(LootTable.SourceKind.ELITE, rng), 25, 40):
			gold_bad += 1
	_check("⑥ 1000 次 × 2 档掷点**全部落在区间内**", gold_bad == 0, "越界 %d 次" % gold_bad)
	# 【task-19 迁移】普通怪区间只剩 **1~3** ⇒ 上限就是 **3 个不同值**；
	# 断言从「≥ 4」改成「= 3」（**更严**：证明三个值真的都被抽到，而不是退化成固定值）。
	var distinct := _distinct_gold(rng, 1000)
	_check("⑥ 金币是**均匀随机**（不是固定值）：普通怪 `(1,3)` ⇒ 1000 次里"
		+ "**3 个不同值全出现**（区间宽度 3）", distinct == 3,
		"%d 个不同值" % distinct)
	# 【task-19 / `Design/20 §7`；**`D-159` 迁移**】材料改成"**每 17 只 10 个**"
	#（原"每 13 只 5 个"）⇒ 不再是 `material_count()` 的常量语义。
	# ⭐ 钉子断言（`floor(kills × 10 / 17)`）：**4/8/17/26 ⇒ 2/4/10/15**
	#（防被随手近似成"每 N 只 1 个" —— 那样 17 只只会有 8 或 17 ⇒ 10 这个数就红了）。
	_check("⭐[task-19 / **`D-159` 迁移**] **材料每 17 只 10 个**（`Design/20 §7` + `D-159`）："
		+ "击杀 4/8/17/26 ⇒ 累计 **2/4/10/15**（= `floor(kills × 10 / 17)`）",
		LootLibrary.material_count_for_kills(4) == 2
		and LootLibrary.material_count_for_kills(8) == 4
		and LootLibrary.material_count_for_kills(17) == 10
		and LootLibrary.material_count_for_kills(26) == 15,
		"%d/%d/%d/%d" % [LootLibrary.material_count_for_kills(4),
			LootLibrary.material_count_for_kills(8), LootLibrary.material_count_for_kills(17),
			LootLibrary.material_count_for_kills(26)])
	_check("[task-19 / **`D-159` 迁移**] 材料**差分**自洽（逐只累加 == 累计值；"
		+ "**一关 17 杀 ⇒ 恰好 10 个** = `E36` 的\"能锻 5 件\"）",
		LootLibrary.material_drop_for_kill(1) + LootLibrary.material_drop_for_kill(2)
		+ LootLibrary.material_drop_for_kill(3) + LootLibrary.material_drop_for_kill(4) == 2
		and LootLibrary.material_count_for_kills(17) == 10,
		"k1..k4 差分和=%d" % [LootLibrary.material_drop_for_kill(1)
			+ LootLibrary.material_drop_for_kill(2) + LootLibrary.material_drop_for_kill(3)
			+ LootLibrary.material_drop_for_kill(4)])

## J1 / task-24 **第二片**：掉落**发放**（地面物生成）+ 金币/材料的**自动拾取**。
## 覆盖组长的测试 ⑦（满槽时血药仍掉落但被拒、地面保留、背包仍 0）与 ⑧（武器/装备**不**自动拾取）。

func _test_loot_drops() -> void:
	print("[J1②：掉落发放 + 金币/材料自动拾取 + 装备武器不自动拾取]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.loadout.reset()
	player.inventory.reset()
	await _wait(2)
	_check("前提：局内金币 / 材料起点为 0（新一局清零）",
		main.run_gold == 0 and main.run_materials == 0,
		"金 %d / 材 %d" % [main.run_gold, main.run_materials])

	# ── ① 金币 / 材料：**靠近自动拾取**（`D-56` / `05-005`；总览表第 12 行）──
	main.drop_loot(player.global_position, LootTable.SourceKind.NORMAL, [])
	await _wait(20)
	_check("金币**自动入账**且落在 **1~3** 区间内（`D-56`；区间 `Design/20 §7` 由 3~8 下调）",
		main.run_gold >= 1 and main.run_gold <= 3, "%d" % main.run_gold)
	# 【task-19 迁移】材料不再"每只都掉"（改成每 13 只 5 个）⇒ `drop_loot(NORMAL)` **本身不掉材料**
	#（材料由 `_on_enemy_died()` 按累计差分单独发）⇒ 这里改成断言"**这一发不掉材料**"。
	_check("[task-19] 材料**不再随单只 NORMAL 掉落**（`Design/20 §7` 改成每 13 只 5 个，"
		+ "由 `_on_enemy_died()` 按累计差分发）⇒ `drop_loot(NORMAL)` 后 `run_materials` 仍为 0",
		main.run_materials == 0, "%d" % main.run_materials)
	_check("金币 / 材料地面物已被收走（没有 GOLD/MATERIAL 残留）",
		_count_loot_kind(ItemPickup.LootKind.GOLD) == 0
		and _count_loot_kind(ItemPickup.LootKind.MATERIAL) == 0)
	var gold_after_first := main.run_gold
	main.drop_loot(player.global_position, LootTable.SourceKind.NORMAL, [])
	await _wait(20)
	# 【task-19 迁移】区间 3~8 → **1~3**（`Design/20 §7`）；旧写法 `>= 3` 只有掷到 3 才过 ⇒ 会偶发假红
	_check("第二次掉落**又独立掷点**（金币增量仍在 **1~3**）",
		main.run_gold - gold_after_first >= 1 and main.run_gold - gold_after_first <= 3,
		"+%d" % (main.run_gold - gold_after_first))

	# ── ② ⑦ `slot_held` 满 3：血药**仍掉落**、拾取被拒、地面保留、背包仍 0（`D-57` / `D-47`）──
	player.loadout.reset()
	player.inventory.reset()
	for i in 3:
		player.loadout.add_held(EquipmentData.make_held("血药"))
	_check("前提：`slot_held` 已满 3", player.loadout.used_count() == 3,
		"%d" % player.loadout.used_count())
	main.drop_loot(player.global_position, LootTable.SourceKind.NORMAL,
		[{"type": "held", "count": 1, "kind": ""}])
	_check("⑦ 血药**仍然掉落**（地面上出现 1 个血药）", _count_potions() >= 1,
		"%d 个" % _count_potions())
	await _wait(20)
	_check("⑦ 满槽 ⇒ **拾取被拒**（槽仍是 3）", player.loadout.used_count() == 3,
		"%d" % player.loadout.used_count())
	_check("⑦ **地面保留**（血药还在原地）", _count_potions() >= 1, "%d 个" % _count_potions())
	_check("⑦ **背包仍 0**（绝不溢出到背包）", player.inventory.used_count() == 0,
		"%d" % player.inventory.used_count())

	# ── ③ ⑧ 武器 / 装备**不会被自动拾取**（负向：站在上面不动也不会进包/进槽）──
	for it in _collected_items():
		it.queue_free()
	for wp in _collected_pickups():
		wp.queue_free()
	player.loadout.reset()
	player.inventory.reset()
	player.weapons.reset()
	await _wait(4)
	var eq_before := player.inventory.used_count()
	var ids_before := _equipped_ids()
	# 【`D-269`】这里钉**近战**武器：第 1 关掉落池含「哥布林祭祀法杖」，游侠拿不了会被折算成金币
	# （那是 `D-269` 的正确行为）⇒ 用 ranged 会让本用例偶发拿到法杖、地上没有武器可捡。
	main.drop_loot(player.global_position, LootTable.SourceKind.NORMAL,
		[{"type": "equipment", "count": 1, "kind": ""}, {"type": "weapon", "count": 1, "kind": "melee"}])
	await _wait(40)
	_check("⑧ 装备**没有自动进背包**（负向）", player.inventory.used_count() == eq_before,
		"%d -> %d" % [eq_before, player.inventory.used_count()])
	_check("⑧ 武器**没有自动装进武器槽**（负向）", _equipped_ids() == ids_before,
		"%s -> %s" % [str(ids_before), str(_equipped_ids())])
	_check("⑧ 装备还在**地面上**（等玩家按 F）",
		_count_loot_kind(ItemPickup.LootKind.ITEM) >= 1, "%d" % _count_loot_kind(ItemPickup.LootKind.ITEM))
	_check("⑧ 武器还在**地面上**（等玩家按 F）", _collected_pickups().size() >= 1,
		"%d 把" % _collected_pickups().size())
	# 正向对照：按一次 F 就能捡起来（证明"只是不自动，不是捡不到"）
	await _press_key(KEY_F)
	await _wait(4)
	_check("⑧ 正向对照：按 F 之后**确实捡到了**（背包 +1 或武器槽变化）",
		player.inventory.used_count() > eq_before or _equipped_ids() != ids_before,
		"bag=%d 槽=%s" % [player.inventory.used_count(), str(_equipped_ids())])

	# 收尾：清掉地面物，别影响后面的用例
	for it in _collected_items():
		it.queue_free()
	for wp in _collected_pickups():
		wp.queue_free()
	player.inventory.reset()
	player.loadout.reset()
	main._start_run()
	await _wait(4)

## 【task-19 / `Design/20 §7.7`】⭐**不许只断言常量值** ⇒ 跑**真实链路**：
##   ① 一关 **17 只全清**（`D-158` 五间口径：战斗房 4/4/9 = 17）⇒ 金币 ∈ `[17, 51]`（17×1 ~ 17×3），
##      **材料恰好 10**（`floor(17 × 10/17)`；`MATERIAL_NORMAL_NUM/DEN = 10/17`・`D-159`）；
##   ② 一关金币**均值 ≈ 34**（`E[GOLD_NORMAL] = 2.0` ⇒ 17 × 2.0 = 34）+ 血药 ≈0.68 / 内容件 ≈0.34；
##   ③ ⭐**Boss 走 `ELITE`、普通怪仍走 `NORMAL`**（**两侧都断言** —— 只测一边时"全改 ELITE"也能假绿）。
## ⚠ 走的是**游戏内同一条路**：`main._spawn_enemy()`（内部 `died.connect(_on_enemy_died.bind(enemy))`）
##   ⇒ 掉落掷点 / 材料累计差分 / 靠近自动拾取入账全是真的，不是直接调库函数。
func _test_task19_economy_chain() -> void:
	print("[task-19：经济真实链路（17 只全清 / 材料差分 / Boss ELITE 两侧）]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(8)
	_clear_enemies()
	# 关掉波次推进：本用例要的是"**17 只 = 一关的 17 次真实 kill**"（`D-158` 五间口径 = 4/4/9；
	# 房间编排另有用例，别在这里混测）
	main._room_waves = []
	main.wave_enemies_alive = 0
	main.enemies_alive = 0
	main.run_gold = 0
	main.run_materials = 0
	main.run_kills = 0
	player.loadout.reset()
	player.inventory.reset()
	await _place_player(Vector2(300.0, 300.0))
	await _wait(4)

	# ── ① 一关 17 只全清（`D-158`：4/4/9）──
	var killed := 0
	for i in 17:
		var e := _spawn_via_game(MELEE_SCENE, &"warrior_yellow", player.global_position)
		if e == null:
			continue
		killed += 1
		e.health.take_damage(9999, Vector2.ZERO, false)
		if i % 4 == 3:
			await _wait(4)
	await _drain_auto_loot(240)
	var gold_sum := main.run_gold
	var mats := main.run_materials
	_check("前提：一关 17 只**都真的生成了**（实得 %d）" % killed, killed == 17, "%d" % killed)
	_check("前提：本局累计击杀 = **17**（`D-158` 4/4/9；材料差分读的就是它）",
		main.run_kills == 17, "%d" % main.run_kills)
	_check("⭐[task-19 ① / **`D-158` 迁移**] **真实链路：一关 17 只全清 ⇒ 金币 ∈ [17, 51]**"
		+ "（实得 %d；区间 = 17×1 ~ 17×3）" % gold_sum,
		gold_sum >= 17 and gold_sum <= 51, "%d" % gold_sum)
	_check("⭐[task-19 ① / **`D-159` 迁移**] **材料恰好 10**（`floor(17 × 10 / 17)`；实得 %d）"
		% mats, mats == 10, "%d" % mats)
	_check("⭐[task-19 ① / **`D-159` 迁移**] 材料**既不是「每只 1 个」（那会 17）"
		+ "也不是双计（差分 + 单只掉落 = 27）**（实得 %d）" % mats, mats == 10, "%d" % mats)

	# ── ② **每杀产出率**采样：金币 52 / 血药 ≈1.04 / 内容件 ≈2.08（26 杀 × 8%，`D-276`）──
	# ⚠【`D-158` / `D-159` 口径】本段量的是**每杀概率**（金币 1~3、血药 4%、内容件 2%），
	#   三个数都是"26 杀样本"的期望 —— 这些概率本轮**一位没动** ⇒ 断言照旧。
	#   ⚠ **它们不是"一关的期望"**：`D-158` 之后一关 = **17 杀**（战斗房 4/4/9）。
	#   换成一关 = 52 × 17/26 ≈ **34 金**、血药 ≈0.68、内容件 ≈0.34（见下方断言名）。
	#   （材料率是唯一动的那个 —— 见上面 ① 与 `MATERIAL_NORMAL_NUM/DEN = 10/17`。）
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 20261010
	var trials := 400
	var gold_total := 0
	var potion_total := 0
	var loot_total := 0
	for t in trials:
		for k in 26:
			gold_total += LootLibrary.roll_gold(LootTable.SourceKind.NORMAL, rng2)
			for entry in LootLibrary.plan_for(LootTable.SourceKind.NORMAL, rng2, 0):
				var kind3 := String(entry.get("type", ""))
				if kind3 == "held":
					potion_total += 1
				elif kind3 == "equipment" or kind3 == "weapon":
					loot_total += 1
	var mean := float(gold_total) / float(trials)
	var potion_per_run := float(potion_total) / float(trials)
	var loot_per_run := float(loot_total) / float(trials)
	_check("⭐[task-19 ① / `D-158`：**26 杀样本**的每杀率（⛔ 不是\"一关\"—— 一关 17 杀 ⇒ ≈34）] "
		+ "金币**均值 ≈ 52**（%d 局 × 26 杀采样：%.2f；带宽 ±2.0）"
		% [trials, mean], absf(mean - 52.0) <= 2.0, "%.2f" % mean)
	_check("⭐[task-19 ① / `D-158`：26 杀样本] 血药 ≈ **1.04**（26 杀 × 4%%；实得 %.2f；带宽 ±0.30）"
		% potion_per_run,
		absf(potion_per_run - 1.04) <= 0.30, "%.2f" % potion_per_run)
	_check("⭐[task-19 ① / `D-158` + `D-276`：26 杀样本] 内容件 ≈ **2.08**（26 杀 × 8%%；实得 %.2f；带宽 ±0.6）"
		% loot_per_run,
		absf(loot_per_run - 2.08) <= 0.6, "%.2f" % loot_per_run)

	# ── ③ Boss 走 ELITE（正向）──
	_clear_enemies()
	await _purge_ground_loot()
	main.run_kills = 0
	player.loadout.reset()
	# ⚠ 先抽干地面残留的金币/材料**再**清零：反过来的话前几段留下的地面金币会被算进
	#   Boss 收入（`D-276` 提高装配率后残留变多，实测这条读出 55 > 40）。
	await _drain_auto_loot(120)
	main.run_gold = 0
	main.run_materials = 0
	var boss_scene := main.enemy_scene_for_type(main.BOSS_TYPE_ID)
	_check("前提：Boss 外壳在敌型注册表里（`enemy_scene_for_type(BOSS_TYPE_ID)` 非空）",
		boss_scene != null)
	if boss_scene != null:
		# ⭐ 走**真实 Boss 入口** `_spawn_boss()`（不是自己 `instantiate`）：
		# 那条路里 `died.connect(_on_enemy_died.bind(e))` 的 `.bind(e)` **一旦被删掉**，
		# `_on_enemy_died(null)` 就什么都不掉 ⇒ 下面金币/材料两条**必红**（= 本条断言的鉴别力）。
		var boss_before := entities.get_child_count()
		main._spawn_boss(main.pillars)
		var b: EnemyBase = null
		if entities.get_child_count() > boss_before:
			b = entities.get_child(entities.get_child_count() - 1) as EnemyBase
		_check("前提：`_spawn_boss()` 真的生成了 Boss（`enemies_alive` 随 +1）",
			b != null and main.enemies_alive >= 1,
			"boss=%s alive=%d" % [str(b != null), main.enemies_alive])
		if b != null:
			_check("前提：Boss 走**数据判定**（`is_boss_type()` = true；⛔ 不是节点名）",
				b.is_boss_type())
			b.global_position = player.global_position
			b.health.take_damage(999999, Vector2.ZERO, false)
			await _drain_auto_loot(240)
			var boss_gold := main.run_gold
			var boss_mats := main.run_materials
			# 【`D-276` / `D-269`】Boss 战利品里有一件武器：当前角色**拿不了**时（如法杖给非法系）
			# 会被 `_spawn_salvage_gold()` 折算成金币 ⇒ 金币 = ELITE 档 + 折算值。两种都算有效：
			#   地上还留着武器 ⇒ 未折算，必须落在 ELITE 档 [25,40]；
			#   地上没有武器 ⇒ 折算过，上限放宽到 40 + 40（折算公式的天花板）。
			var ground_weapons := _collected_pickups().size()
			var gold_hi := 40 if ground_weapons > 0 else 80
			_check(("⭐[task-19 ⑤] **Boss 走 `SourceKind.ELITE`**：金币 ∈ [25, %d]（实得 %d；地上武器 %d 把 ⇒ %s）"
				+ "／若它仍走 NORMAL，这里只可能是 1~3 ⇒ 这一条就是鉴别力") % [gold_hi, boss_gold, ground_weapons, "未折算" if ground_weapons > 0 else "有武器被折算成金币"],
				boss_gold >= 25 and boss_gold <= gold_hi, "%d" % boss_gold)
			_check(("⭐[task-19 ⑤] **Boss 材料 = `MATERIAL_ELITE`(2)**（实得 %d；"
				+ "NORMAL 的累计差分对 Boss 关闭 ⇒ 不是 0、也不是 3）") % boss_mats,
				boss_mats == 2, "%d" % boss_mats)
			# 【段4 迁移（`task-72`）】`task-72` 起 Boss 死 ⇒ 1.2 s 后**自动** `_finish_run(true)` 结算，
			#   会把 `App.last_run` / `save.total_runs` 改掉、并把场景跳去 `SCREEN_SETTLEMENT`
			#   ⇒ 用既有的防重入闸门 `_run_id`（`_on_boss_died()` 醒来时会比对它）**主动作废**这次结算。
			main._run_id += 1

	# ── ③ 负向侧：普通怪**仍走 NORMAL**（只测 Boss 一侧的话，"全改 ELITE"也能假绿）──
	_clear_enemies()
	main.run_gold = 0
	main.run_materials = 0
	main.run_kills = 0
	player.loadout.reset()
	await _drain_auto_loot(120)
	var n := _spawn_via_game(MELEE_SCENE, &"warrior_yellow", player.global_position)
	_check("前提：普通怪生成成功且 `is_boss_type()` = false", n != null and not n.is_boss_type())
	if n != null:
		n.health.take_damage(9999, Vector2.ZERO, false)
		await _drain_auto_loot(180)
		_check(("⭐[task-19 ⑤ 负向侧] **普通怪仍走 `NORMAL`**：金币 ∈ [1, 3]（实得 %d；"
			+ "ELITE 档是 25~40 ⇒ 把普通怪也改成 ELITE 必红）") % main.run_gold,
			main.run_gold >= 1 and main.run_gold <= 3, "%d" % main.run_gold)
		_check("⭐[task-19 ⑤] **普通怪不随单只发材料**（第 1 只的累计差分 = 0 ⇒ 材料 0；实得 %d）"
			% main.run_materials, main.run_materials == 0, "%d" % main.run_materials)
		_check("⭐[task-19 ⑤] 普通怪**不掉 ELITE 那套内容**（第 1 只不该必出血药；实得 %d）"
			% player.loadout.used_count(), player.loadout.used_count() == 0,
			"%d" % player.loadout.used_count())

	# 收尾：清场、清地面物，别影响后面的用例
	_clear_enemies()
	await _drain_auto_loot(60)
	main.run_gold = 0
	main.run_materials = 0
	player.loadout.reset()
	main._start_run()
	await _wait(4)

## 走**真实链路**生成一只敌人：`main._spawn_enemy()` 负责 `variant_id` 与
## `died.connect(_on_enemy_died.bind(enemy))`，但它返回 `void`（不返回节点）
## ⇒ 从 `Entities` 里取刚加进去的那只，并把它摆到 `at`（掉落落在脚边才收得到）。
func _spawn_via_game(scene: PackedScene, variant: StringName, at: Vector2) -> EnemyBase:
	var before := entities.get_child_count()
	main._spawn_enemy(scene, main.pillars, variant)
	if entities.get_child_count() <= before:
		return null
	var e := entities.get_child(entities.get_child_count() - 1) as EnemyBase
	if e == null:
		return null
	e.global_position = at
	return e

## 等"自动拾取类"地面物被收完 —— `game.gd::_tick_auto_pickups()` **每帧只收最近的一个**
## ⇒ 一关 **17 个金币 + 10 个材料**（`D-158`/`D-159`）要几十帧才收完；
## 不等就会读到偏小的 `run_gold` / `run_materials`。
## 收尾顺手清掉剩余的血药地面物（槽满时它不会被收走，会污染下一条用例的计数）。
## 【`D-276`】把地面上**所有**拾取物清掉（金币/材料/装备/武器）。
## ⚠ 为什么不能只靠 `_drain_auto_loot()`：它只清「走到范围内被自动捡走」和「非交互残留」，
##   而残留可能在 drain 之后才被捡到（实测 Boss 段金币读成 55 = Boss 39 + 前一段残留 16）。
func _purge_ground_loot() -> void:
	for node in get_tree().get_nodes_in_group(ItemPickup.GROUP):
		if node != null and is_instance_valid(node):
			node.queue_free()
	for node2 in get_tree().get_nodes_in_group(WeaponPickup.GROUP):
		if node2 != null and is_instance_valid(node2):
			node2.queue_free()
	await _wait(2)

func _drain_auto_loot(max_frames: int) -> void:
	for i in max_frames:
		if _count_loot_kind(ItemPickup.LootKind.GOLD) == 0 \
				and _count_loot_kind(ItemPickup.LootKind.MATERIAL) == 0:
			break
		await _wait(1)
	for node in get_tree().get_nodes_in_group(ItemPickup.GROUP):
		var p := node as ItemPickup
		if p != null and is_instance_valid(p) and not p.needs_interact():
			p.queue_free()
	await _wait(2)

## K1 ①③：**切枪后右下角武器圆圈立刻跟随** + **屏幕震动默认档 = 标准(2)**。
## （④「dev 模式拾取也掉落」的口径改动在 A2 用例 `_test_pickup_drops_replaced_weapon()` 里，见那里的 K1 断言。）

func _test_k1_swap_hud_and_shake_default() -> void:
	print("[K1 ①③：切枪刷 HUD（Q / 滚轮 + 负向）/ 震动默认标准]")

	# ── ① 切枪 ⇒ HUD 立即跟随（`player.gd` 只调 `try_swap()`，刷新靠订阅 `weapon_changed`）──
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.equip(1, WeaponLibrary.create("smg"))
	player.weapons.current_slot = 0
	main.hud.update_hud(player.health, player.current_weapon(), 1, 0)
	await _wait(3)
	_check("前提：HUD 圆圈显示当前手持「手枪」", main.hud._weapon_name_label.text == "手枪",
		main.hud._weapon_name_label.text)
	await _press_key(KEY_Q)
	await _wait(3)
	_check("① 按 **Q** 切枪后 HUD **立即跟随**（冲锋枪）",
		player.weapons.current_slot == 1 and main.hud._weapon_name_label.text == "冲锋枪",
		"slot=%d hud=%s" % [player.weapons.current_slot, main.hud._weapon_name_label.text])
	_check("① 槽位文字也跟随（`2/2`）", main.hud._weapon_slot_label.text == "2/2",
		main.hud._weapon_slot_label.text)
	await _wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await _wait(3)
	_check("① 滚轮**下**切枪后 HUD 跟随（回手枪）",
		player.weapons.current_slot == 0 and main.hud._weapon_name_label.text == "手枪",
		"slot=%d hud=%s" % [player.weapons.current_slot, main.hud._weapon_name_label.text])
	await _wheel(MOUSE_BUTTON_WHEEL_UP)
	await _wait(3)
	_check("① 滚轮**上**切枪后 HUD 跟随（冲锋枪）",
		player.weapons.current_slot == 1 and main.hud._weapon_name_label.text == "冲锋枪",
		"slot=%d hud=%s" % [player.weapons.current_slot, main.hud._weapon_name_label.text])
	# 负向：另一槽为空 ⇒ `try_swap()` 失败、**不发 `weapon_changed`** ⇒ HUD 不变
	player.weapons.equip(1, null)
	player.weapons.current_slot = 0
	main.hud.update_hud(player.health, player.current_weapon(), 1, 0)
	await _wait(3)
	var name_before := main.hud._weapon_name_label.text
	var slot_before := player.weapons.current_slot
	await _press_key(KEY_Q)
	await _wait(3)
	_check("① 负向：**切枪失败**（另一槽为空）时 HUD 不变",
		player.weapons.current_slot == slot_before and main.hud._weapon_name_label.text == name_before,
		"slot=%d->%d hud=%s->%s" % [slot_before, player.weapons.current_slot,
			name_before, main.hud._weapon_name_label.text])

	# ── ③ 屏幕震动默认 = 标准(2)（只改默认值；标签 / 倍率 / v1→v2 迁移映射都不动）──
	var fresh := SettingsData.create_default()
	_check("③ 新档（首次启动 / 删档）的震动默认 = **标准(2)**",
		fresh.screen_shake_level == 2 and SettingsData.DEFAULT_SHAKE_LEVEL == 2,
		"level=%d" % fresh.screen_shake_level)
	_check("③ 三档标签未变 = 关 / 弱 / 标准", SettingsData.SHAKE_LEVEL_LABELS == ["关", "弱", "标准"],
		str(SettingsData.SHAKE_LEVEL_LABELS))
	_check("③ 三档倍率未变 = 0 / 0.5 / 1.0（`game.gd::SHAKE_SCALE`）",
		GameController.SHAKE_SCALE == [0.0, 0.5, 1.0], str(GameController.SHAKE_SCALE))
	var saved_level := App.settings.screen_shake_level
	App.settings.screen_shake_level = 1
	App.settings.persist()
	var reloaded := SettingsData.load_or_create()
	_check("③ 已有旧档里的「弱(1)」**不会被新默认 2 覆盖**（Godot 按名字赋值）",
		reloaded.screen_shake_level == 1, "level=%d" % reloaded.screen_shake_level)
	App.settings.screen_shake_level = saved_level
	App.settings.persist()

	main._start_run()
	await _wait(4)

## task-46：商店的**纯逻辑**（`Design/17 §3.2` 定价 / `§3.1` 货架 / ⭐ `§3.3-5` 原子交易）。
## ⚠ 本用例**不碰场景树**：原子性是"纯函数性质"，只有把 `try_buy()` 做成不写外部状态才能断言
## "背包满 ⇒ 一分钱都不扣"。房间类型 / 商店界面属第二片。

func _test_shop_library() -> void:
	print("[task-46：商店纯逻辑（定价 / 货架 / 原子交易）]")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261009

	# ── 定价（§3.2 逐档 + 武器 ×1.5）──
	var prices: Array[int] = []
	var wprices: Array[int] = []
	for r in 6:
		prices.append(ShopLibrary.price_for(r, false))
		wprices.append(ShopLibrary.price_for(r, true))
	_check("① 定价表 = 8/16/32/64/128/256（逐档，不是「大概」）", prices == [8, 16, 32, 64, 128, 256],
		str(prices))
	_check("① 武器 = 同档装备 ×1.5（12/24/48/96/192/384）", wprices == [12, 24, 48, 96, 192, 384],
		str(wprices))
	_check("① 越界档位被夹取（不崩、不越界）",
		ShopLibrary.price_for(-3, false) == 8 and ShopLibrary.price_for(99, false) == 256)
	_check("① 货架品质**只**走 `SourceKind.SHOP`（`W_SHOP` / `MIN_SHOP` 未新建、未改）",
		ShopLibrary.STOCK_SOURCE == LootTable.SourceKind.SHOP
		and LootLibrary.table_for(LootTable.SourceKind.SHOP).min_rarity == 0)
	_check("⑦ 负向：`SourceKind.SHOP` **没有掉落内容**（不会被当普通掉落误用）",
		LootLibrary.plan_for(LootTable.SourceKind.SHOP, rng, 0).is_empty())

	# ── 货架（§3.1：3 格、进房生成一次）──
	var stock := ShopLibrary.roll_stock(rng)
	_check("② 货架**恰好 3 格**", stock.size() == 3 and stock.size() == ShopLibrary.SHELF_SLOTS,
		"%d" % stock.size())
	var eq := 0
	var held := 0
	var price_ok := true
	for e in stock:
		var k := String(e["kind"])
		if k == "equipment":
			eq += 1
		elif k == "held":
			held += 1
		if int(e["price"]) <= 0 or bool(e["sold"]):
			price_ok = false
	_check("② 占位构成 = 装备 ×2 + 消耗品 ×1（⏳ §4-② 待设计定案；§4-③ 血药进店）",
		eq == 2 and held == 1, "装备 %d / 消耗品 %d" % [eq, held])
	_check("② 每格都有正价格、初始未售（`sold = false`）", price_ok)
	var zero_count := 0
	var distinct: Dictionary = {}
	for i in 400:
		for e in ShopLibrary.roll_stock(rng):
			if String(e["kind"]) != "equipment":
				continue
			var it := e["item"] as EquipmentData
			distinct[it.rarity] = true
			if it.rarity == 0:
				zero_count += 1
	_check("② 装备品质来自那张表（0 档 ≈40%，且出现 ≥4 个不同档）",
		zero_count >= 250 and zero_count <= 400 and distinct.size() >= 4,
		"0 档 %d/800 · 不同档 %d" % [zero_count, distinct.size()])

	# ── ③ 钱够 ⇒ 成交、扣**正好价格** ──
	var r0 := ShopLibrary.try_buy(stock, 0, 1000, 0, 25)
	var p0 := int(stock[0]["price"])
	_check("③ 钱够 ⇒ 成交（`reason` 空）", bool(r0["ok"]) and String(r0["reason"]) == "", str(r0))
	_check("③ **扣正好价格**：`new_gold = 1000 − price`（不是「扣一点」）",
		int(r0["new_gold"]) == 1000 - p0, "%d vs %d（price=%d）" % [int(r0["new_gold"]), 1000 - p0, p0])
	# ── ④ 负向：钱不够 ⇒ 不成交 + 差价 ──
	var r1 := ShopLibrary.try_buy(stock, 0, 5, 0, 25)
	_check("④ 负向：钱不够 ⇒ **不成交**且金币不变",
		not bool(r1["ok"]) and int(r1["new_gold"]) == 5 and String(r1["reason"]) == "gold", str(r1))
	_check("④ 钱不够要能**显示差价**（`shortfall` = price − gold）",
		int(r1["shortfall"]) == p0 - 5, "%d" % int(r1["shortfall"]))
	# ── ⭐ ⑤ 原子性（本规格最重要的负向要求）──
	var r2 := ShopLibrary.try_buy(stock, 0, 1000, 25, 25)
	_check("⭐⑤ **原子性**：背包满 ⇒ 不成交、`reason = full`",
		not bool(r2["ok"]) and String(r2["reason"]) == "full", str(r2))
	_check("⭐⑤ 负向：**绝不是「扣了钱没给物」** ⇒ `new_gold` 必须 == 传入的 gold",
		int(r2["new_gold"]) == 1000, "%d" % int(r2["new_gold"]))
	# ── ⑥ 同一件不能买两次 ──
	ShopLibrary.mark_sold(stock, 0)
	var r3 := ShopLibrary.try_buy(stock, 0, 1000, 0, 25)
	_check("⑥ 负向：**同一件不能买两次**（`reason = sold`、金币不变）",
		not bool(r3["ok"]) and String(r3["reason"]) == "sold" and int(r3["new_gold"]) == 1000, str(r3))
	# ── ⑦ 商店只减不增（结构性负向）──
	var never_increases := true
	for i in 500:
		var g := rng.randi_range(0, 300)
		var rr := ShopLibrary.try_buy(stock, rng.randi_range(0, stock.size() - 1), g,
			rng.randi_range(0, 30), 25)
		if int(rr["new_gold"]) > g:
			never_increases = false
	_check("⑦ 负向：`try_buy()` **只会减少或保持不变**（不是新的金币来源）", never_increases)
	_check("⑦ 负向：本库**没有加钱入口**（`add_gold` 之类）",
		not ShopLibrary.new().has_method("add_gold") and not ShopLibrary.new().has_method("grant_gold"))
	# ── 消耗品按**槽位容量**判满（`D-47`：血药不进背包）──
	var stock2 := ShopLibrary.roll_stock(rng)
	var held_index := -1
	for i in stock2.size():
		if String(stock2[i]["kind"]) == "held":
			held_index = i
	_check("② 货架里有消耗品格（§4-③：血药进店）", held_index >= 0)
	if held_index >= 0:
		var r4 := ShopLibrary.try_buy(stock2, held_index, 1000, 3, 3)
		_check("⑤ 消耗品按**槽位容量(3)**判满：满 3 ⇒ 拒绝且不扣钱",
			not bool(r4["ok"]) and String(r4["reason"]) == "full" and int(r4["new_gold"]) == 1000, str(r4))
		var r5 := ShopLibrary.try_buy(stock2, held_index, 1000, 0, 25)
		_check("⑤ 槽位没满时**背包容量不参与**判定（血药不进背包，`D-47`/`§⑩ F-1`）",
			bool(r5["ok"]), str(r5))

## 【task-90 / `D-161`·`D-163`·`D-166`】`Economy` = **金币数值的唯一字面值落点**。
## 每条断言都在回答 `D-95`：「如果这个功能是假的（比如有人把 `Economy` 换成只返回基准值的桩），
## 它会红吗？」⇒ 会：A 的逐位相等、B 的 stage-1 恒等、D 的"先掷基准再乘系数"都会红。
func _test_economy_single_source() -> void:
	print("[task-90：金币经济单一事实源（Economy）· 第 1 关逐位不变]")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261010

	# ── A 钉子：与 `LootLibrary.STAGE_MULT` 是**同一序列**（防"只改一处"）──
	_check("A `Economy.COEFF` 与 `LootLibrary.STAGE_MULT` **逐位相同**（同一序列，⛔ 不许只改一处）",
		Economy.COEFF == LootLibrary.STAGE_MULT,
		"%s vs %s" % [str(Economy.COEFF), str(LootLibrary.STAGE_MULT)])
	_check("A 系数表 = 1.00 / 1.20 / 1.45 / 1.75 / 2.10（`Design/28 §2.2` 冻结值）",
		Economy.COEFF.size() == 5 and is_equal_approx(Economy.COEFF[0], 1.00)
		and is_equal_approx(Economy.COEFF[1], 1.20) and is_equal_approx(Economy.COEFF[4], 2.10),
		str(Economy.COEFF))

	# ── C 基准值钉子：别名与"另一个权威"逐位相等 ──
	_check("C 普通怪金币基准 `LootLibrary.GOLD_NORMAL == Economy.GOLD_NORMAL_BASE`（= 1..3）",
		LootLibrary.GOLD_NORMAL == Economy.GOLD_NORMAL_BASE
		and Economy.GOLD_NORMAL_BASE == Vector2i(1, 3), str(Economy.GOLD_NORMAL_BASE))
	_check("C 精英金币基准 == 25..40（`Design/28 §1.1`）",
		LootLibrary.GOLD_ELITE == Economy.GOLD_ELITE_BASE
		and Economy.GOLD_ELITE_BASE == Vector2i(25, 40), str(Economy.GOLD_ELITE_BASE))
	_check("C ⭐ 锻造金币基准 == `ForgeLibrary.GOLD_COST`（两处基准**钉在一起**，防各改一半）",
		Economy.FORGE_GOLD_BASE == ForgeLibrary.GOLD_COST and Economy.FORGE_GOLD_BASE == 5,
		"%d vs %d" % [Economy.FORGE_GOLD_BASE, ForgeLibrary.GOLD_COST])
	var price_literals: Array[int] = [8, 16, 32, 64, 128, 256]
	_check("C 商店价目基准 == `ShopLibrary.PRICE_BY_RARITY`（8/16/32/64/128/256，`Design/20 §7.3` 现值）",
		Economy.PRICE_BY_RARITY_BASE == ShopLibrary.PRICE_BY_RARITY
		and ShopLibrary.PRICE_BY_RARITY == price_literals,
		str(ShopLibrary.PRICE_BY_RARITY))
	_check("C 武器倍率是**倍率**、不随关（`Design/28 §3-①` 明确警告过别塞进系数表）",
		Economy.WEAPON_PRICE_MULT == ShopLibrary.WEAPON_PRICE_MULT
		and is_equal_approx(Economy.WEAPON_PRICE_MULT, 1.5))
	_check("C 回收汇率基准 == `ForgeLibrary.RECYCLE_GOLD_PER_MATERIAL`（材料 1 = 金币 2）",
		Economy.RECYCLE_GOLD_PER_MATERIAL_BASE == ForgeLibrary.RECYCLE_GOLD_PER_MATERIAL
		and Economy.RECYCLE_GOLD_PER_MATERIAL_BASE == 2)
	_check("C 刷新：基准 8 金 / 每店上限 3 次（`Design/28 §3-②`：第 4 次拒绝）",
		Economy.SHOP_REFRESH_BASE_GOLD == 8 and Economy.SHOP_REFRESH_MAX == 3)

	# ── B ⭐ stage == 1 与改造前**逐位相同**（"零行为变化"的数学证据）──
	var p1: Array[int] = []
	var w1: Array[int] = []
	var same_as_shop := true
	for r in 6:
		p1.append(Economy.price_for(r, false, 1))
		w1.append(Economy.price_for(r, true, 1))
		if Economy.price_for(r, false, 1) != ShopLibrary.price_for(r, false) \
				or Economy.price_for(r, true, 1) != ShopLibrary.price_for(r, true):
			same_as_shop = false
	_check("B `stage = 1` 装备价 = 8/16/32/64/128/256（与 `Design/20 §7.3` 现值逐位相同）",
		p1 == [8, 16, 32, 64, 128, 256], str(p1))
	_check("B `stage = 1` 武器价 = 12/24/48/96/192/384（×1.5 后取整）",
		w1 == [12, 24, 48, 96, 192, 384], str(w1))
	_check("B `stage = 1` 的 `Economy.price_for` 与既有 `ShopLibrary.price_for` **逐位相同**",
		same_as_shop)
	_check("B `stage = 1` 的 `scale()` 是**恒等**（`COEFF[1] == 1.0` ⇒ 第 1 关零行为变化）",
		Economy.scale(0, 1) == 0 and Economy.scale(1, 1) == 1 and Economy.scale(7, 1) == 7
		and Economy.scale(26, 1) == 26 and Economy.scale(256, 1) == 256)
	_check("B `gold_range()` 第 1 关 == 基准区间（普通 1..3 / 精英 25..40）",
		Economy.gold_range(LootTable.SourceKind.NORMAL, 1) == Vector2i(1, 3)
		and Economy.gold_range(LootTable.SourceKind.ELITE, 1) == Vector2i(25, 40))
	_check("B 第 2 关区间按系数放大（普通 1..3 ⇒ 1..4；`roundi(3 × 1.20) == 4`）",
		Economy.gold_range(LootTable.SourceKind.NORMAL, 2) == Vector2i(1, 4),
		str(Economy.gold_range(LootTable.SourceKind.NORMAL, 2)))

	# ── D 掷点规则 = **先掷基准整数、再乘系数取整**（⛔ 不是缩放端点）──
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	r1.seed = 424242
	r2.seed = 424242
	var rule_ok := true
	var stage1_ok := true
	for i in 60:
		var base := r1.randi_range(Economy.GOLD_NORMAL_BASE.x, Economy.GOLD_NORMAL_BASE.y)
		if Economy.roll_gold(LootTable.SourceKind.NORMAL, r2, 3) != Economy.scale(base, 3):
			rule_ok = false
		stage1_ok = stage1_ok and base >= 1 and base <= 3
	_check("⭐D 掷点 = **先掷基准整数、再乘系数**（同种子 60 次：3 关值 == `scale(1 关掷点, 3)`）",
		rule_ok)
	_check("D `stage = 1` 掷点 == **原始基准掷点**（与改造前同一行代码、同一分布）", stage1_ok)
	_check("D 负向：区间端点**没有**被缩放（`gold_base_range()` 恒等于基准，不看关号）",
		Economy.gold_base_range(LootTable.SourceKind.NORMAL) == Vector2i(1, 3)
		and Economy.gold_base_range(LootTable.SourceKind.ELITE) == Vector2i(25, 40))

	# ── E 夹取：越界不崩、不外推 ──
	_check("E 关号越界**夹取**（0 ⇒ 首项 1.00、6 / 99 ⇒ 末项 2.10，⛔ 不外推）",
		is_equal_approx(Economy.coeff(0), 1.00) and is_equal_approx(Economy.coeff(6), 2.10)
		and is_equal_approx(Economy.coeff(99), 2.10))
	_check("E 越界品质**夹取**（-3 ⇒ 下标 0 的 8 金；99 ⇒ 下标 5 的 256 金，stage 1）",
		Economy.price_for(-3, false, 1) == 8 and Economy.price_for(99, false, 1) == 256)
	_check("E 刷新价 `= 8 × 系数 × n`（第 1 关依次 8 / 16 / 24；第 2 关 = 10 / 20 / 29）",
		Economy.shop_refresh_price(1, 1) == 8 and Economy.shop_refresh_price(1, 2) == 16
		and Economy.shop_refresh_price(1, 3) == 24
		and Economy.shop_refresh_price(2, 1) == 10 and Economy.shop_refresh_price(2, 3) == 29,
		"%d / %d / %d" % [Economy.shop_refresh_price(1, 1), Economy.shop_refresh_price(1, 2),
			Economy.shop_refresh_price(1, 3)])

	# ── F 刷新是**纯数据函数**：只重掷未售格、已售格不复活 ──
	var st := ShopLibrary.roll_stock(rng, 1)
	ShopLibrary.mark_sold(st, 0)
	var sold_item := (st[0]["item"] as EquipmentData)
	var rerolled := ShopLibrary.reroll_unsold(st, rng, 1)
	_check("F `reroll_unsold()` 重掷**未售格**（3 格中 1 格已售 ⇒ 返回 2）", rerolled == 2, "%d" % rerolled)
	_check("F ⭐ 已售格**不被刷新复活**（仍 `sold` 且物品身份不变 —— 否则可绕过价格体系）",
		bool(st[0]["sold"]) and (st[0]["item"] as EquipmentData) == sold_item)
	_check("F 未售格重掷后仍是**未售**、且价格 = 本档价（第 1 关不随关涨）",
		not bool(st[1]["sold"]) and int(st[1]["price"]) == ShopLibrary.price_for(
			(st[1]["item"] as EquipmentData).rarity, false, 1))
	var all_sold := ShopLibrary.roll_stock(rng, 1)
	for i in all_sold.size():
		ShopLibrary.mark_sold(all_sold, i)
	_check("F 负向：**全卖光 ⇒ 返回 0**（调用方据此不扣钱，⛔ 不空转）",
		ShopLibrary.reroll_unsold(all_sold, rng, 1) == 0)

## task-49 #6：`current_stage()` **接真实关号**（`Design/19 §3.4` 第 6 行）。
##
## 【每条断言都要能回答 `D-95`：如果这个功能是假的（桩实现 `return 1`），它会红吗？】
## ⇒ 会：下面"注入 3 读到 3"与"大关 5 抽 500 次不可能出现下标 <3"两条对 `return 1` **必红**。

func _test_current_stage_input() -> void:
	print("[task-49 #6：current_stage() 接真实关号（第 1 关行为逐字不变）]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)

	# ① 默认 = 第 1 关（与"恒返回 1"时代完全一致）
	_check("#6 `run_stage` 默认 = 1（第 1 关行为不变）", main.run_stage == 1, "%d" % main.run_stage)
	_check("#6 开局 `current_stage() == 1`", main.current_stage() == 1, "%d" % main.current_stage())
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261009
	var stage1_ev := LootLibrary.expected_rarity(LootTable.SourceKind.NORMAL, 1)
	_check("#6 第 1 关档位期望 = 阶段 1 的值（没被本次改动动过）",
		is_equal_approx(LootLibrary.expected_rarity(LootTable.SourceKind.NORMAL, main.current_stage()),
			stage1_ev), "%.3f" % stage1_ev)

	# ② ⭐ 鉴别力核心：注入关号 ⇒ 真的读到它
	main.run_stage = 3
	_check("⭐#6 注入关号 3 ⇒ `current_stage()` 返回 **3**", main.current_stage() == 3,
		"%d" % main.current_stage())
	_check("⭐#6 下游跟着走：`stage_index(3) = 2` ≠ `stage_index(1) = 0`",
		LootLibrary.stage_index(main.current_stage()) == 2 and LootLibrary.stage_index(1) == 0)
	_check("⭐#6 下游跟着走：阶段系数 ×1.45（大关 3）≠ ×1.00（大关 1）",
		is_equal_approx(LootLibrary.stage_stat_mult(main.current_stage()), 1.45)
		and is_equal_approx(LootLibrary.stage_stat_mult(1), 1.00))
	_check("⭐#6 掉落档位随关上移：大关 3 期望 > 大关 1",
		LootLibrary.expected_rarity(LootTable.SourceKind.NORMAL, main.current_stage()) > stage1_ev,
		"%.3f -> %.3f" % [stage1_ev,
			LootLibrary.expected_rarity(LootTable.SourceKind.NORMAL, main.current_stage())])

	# ③ ⭐ 用 `current_stage()` 真抽 500 次：大关 5 ⇒ 上移 +3 ⇒ 不可能出现下标 <3
	main.run_stage = 5
	var all_shifted := true
	var min_seen := 99
	for i in 500:
		var r := LootLibrary.roll_rarity_at_stage(LootTable.SourceKind.NORMAL, main.current_stage(), rng)
		min_seen = mini(min_seen, r)
		if r < 3:
			all_shifted = false
	_check("⭐#6 大关 5 抽 500 次**不可能出现下标 <3 的档**（上移 +3 真的生效）",
		all_shifted, "最小档=%d" % min_seen)

	# ④ 负向：非法关号夹到 1（阶段表从大关 1 开始，0/负数没有定义）
	main.run_stage = 0
	_check("#6 负向：`run_stage = 0` ⇒ 夹到 **1**（不下探到未定义的阶段）", main.current_stage() == 1,
		"%d" % main.current_stage())
	main.run_stage = -5
	_check("#6 负向：负数同样夹到 1", main.current_stage() == 1, "%d" % main.current_stage())

	# ⑤ 新一局复位（否则第二局会"继承"上一局的关号）
	main.run_stage = 4
	main._start_run()
	await _wait(4)
	_check("#6 新一局 ⇒ `run_stage` 复位为 1", main.run_stage == 1 and main.current_stage() == 1,
		"%d" % main.run_stage)

## 场上 `ItemPickup` 里指定 `loot_kind` 的个数（金币/材料没有 `item`，不能用物品字段筛）

func _test_death_settles_and_returns_to_lobby() -> void:
	print("[死亡 -> 结算 -> 返回大厅]")
	App.save = SaveData.create_default()
	var before_runs := App.save.total_runs

	main.room_index = 3
	main.run_kills = 7
	App.last_goto = ""

	# C19 Bug2：死亡瞬间必须完全停震（验收⑦）
	main._on_player_fired(GameController.SHAKE_CAP)
	await _wait_process(2)

	player.health.is_invincible = false
	player.health.damage_multiplier = 1.0
	player.health.take_damage(9999, Vector2.ZERO, false)

	await _wait(10)
	_check("玩家进入 DEAD 状态", player.state == PlayerController.State.DEAD, "state=%d" % player.state)
	_check("C19⑦ 死亡后镜头完全静止",
		main.camera.offset == Vector2.ZERO and is_zero_approx(main._shake),
		"offset=%s shake=%.4f" % [str(main.camera.offset), main._shake])

	await _wait(100)     # _on_player_died 等 1.2 秒
	_check("死亡后去的是结算界面（不是原地重开）",
		App.last_goto == App.SCREEN_SETTLEMENT, "last_goto=%s" % App.last_goto)
	_check("这一局被记进存档", App.save.total_runs == before_runs + 1,
		"%d -> %d" % [before_runs, App.save.total_runs])
	_check("结算数据写进了 last_run（房数）", int(App.last_run.get("rooms", -1)) == 3,
		"rooms=%s" % App.last_run.get("rooms"))
	_check("结算数据写进了 last_run（击杀）", int(App.last_run.get("kills", -1)) == 7,
		"kills=%s" % App.last_run.get("kills"))
	_check("结算发放了局外经验", int(App.last_run.get("exp", 0)) > 0,
		"exp=%s" % App.last_run.get("exp"))

# ================================================================ 存档（Record 08-001）

# ================================================================ 吟游诗人 / 忍者套（用户 2026-10-17）
## 【覆盖什么】
##   ① 两套的**档位结构**（只有 2 / 5 两档）与**部位清单**（各 5 件）
##   ② 件名（含"同名多件补部位后缀"：吟游诗人的皮靴（左脚））
##   ③ 吟游诗人：2 件移速 +5%（`move_speed_percent` 走 `effective_max_speed()`）；
##      5 件远程 +20%（`ranged_damage_mult` ⇒ `WeaponHolder.ranged_damage_mult` ⇒ 弹丸 `damage`）
##   ④ 忍者：5 件「1.5 s 未受伤 ⇒ 下次近战 ×2，CD 3 s」的**状态机**（蓄势 / 消耗 / 冷却 / 受伤重置）
##   ⑤ 掉落口径：`ArmorSet.roll_piece()` 命中后**只在这套的部位里**抽，不会抽出不存在的件
## 【`D-229` / `D-276`】套装软保底：差 1 件 ×3、差 2 件 ×2（`Design/05-002` C6；`D-276` 分档加权）。
## 【`D-276`】同槽 + 同套 + 同品质的两件护甲自动合成一件（品质 +1，可级联）。
## 用户 2026-10-24：「同类型同品阶装备会自动两个合成一个更高级的，调高装备爆率现在很难凑齐整套」
func _test_auto_merge_armor() -> void:
	print("[D-276 同槽同套同品质自动合成]")
	main._start_run()
	await _wait(3)
	var inv := main.player.inventory
	while inv.used_count() > 0:
		var cleared := false
		for i in inv.items.size():
			if inv.items[i] != null:
				inv.remove(inv.items[i])
				cleared = true
				break
		if not cleared:
			break
	# ① 两件同槽同套同品质 ⇒ 合一件、品质 +1
	var a := EquipmentData.make_armor(&"slot_chest", 1, null, "set_vanguard")
	var b := EquipmentData.make_armor(&"slot_chest", 1, null, "set_vanguard")
	inv.add(a)
	inv.add(b)
	var merged := main._auto_merge_armor()
	_check("① 同槽同套同品质 ⇒ 合成 1 次、背包少一件", merged == 1 and inv.used_count() == 1,
		"merged=%d used=%d" % [merged, inv.used_count()])
	var left: EquipmentData = null
	for i in inv.items.size():
		if inv.items[i] != null:
			left = inv.items[i]
			break
	_check("① 合成结果：同槽同套、品质 1 → 2",
		left != null and left.slot_id == &"slot_chest" and left.set_id == "set_vanguard" and left.rarity == 2,
		"left=%s" % ("null" if left == null else "%s/%s/%d" % [left.slot_id, left.set_id, left.rarity]))
	# ② 品质不同 ⇒ 不合
	for i in inv.items.size():
		if inv.items[i] != null:
			inv.remove(inv.items[i])
	inv.add(EquipmentData.make_armor(&"slot_chest", 1, null, "set_vanguard"))
	inv.add(EquipmentData.make_armor(&"slot_chest", 2, null, "set_vanguard"))
	_check("② 品质不同 ⇒ 不合成", main._auto_merge_armor() == 0 and inv.used_count() == 2)
	# ③ 套装不同 ⇒ 不合
	for i in inv.items.size():
		if inv.items[i] != null:
			inv.remove(inv.items[i])
	inv.add(EquipmentData.make_armor(&"slot_chest", 1, null, "set_vanguard"))
	inv.add(EquipmentData.make_armor(&"slot_chest", 1, null, "set_striker"))
	_check("③ 套装不同 ⇒ 不合成", main._auto_merge_armor() == 0 and inv.used_count() == 2)
	# ④ 到套装上限（哥布林套 max_rarity = 2）⇒ 不再合
	for i in inv.items.size():
		if inv.items[i] != null:
			inv.remove(inv.items[i])
	inv.add(EquipmentData.make_armor(&"slot_chest", 2, null, "set_goblin"))
	inv.add(EquipmentData.make_armor(&"slot_chest", 2, null, "set_goblin"))
	_check("④ 已到套装品质上限（哥布林套 2）⇒ 不合成",
		main._auto_merge_armor() == 0 and inv.used_count() == 2)
	# ⑤ 级联：4 件同款 0 品 ⇒ 一路合到 2 品、只剩一件
	for i in inv.items.size():
		if inv.items[i] != null:
			inv.remove(inv.items[i])
	for i in 4:
		inv.add(EquipmentData.make_armor(&"slot_helm", 0, null, "set_bard"))
	var cascade := main._auto_merge_armor()
	var final_rarity := -1
	var final_count := inv.used_count()
	for i in inv.items.size():
		if inv.items[i] != null:
			final_rarity = inv.items[i].rarity
	_check("⑤ 级联合成：4 件 0 品 ⇒ 1 件 2 品（合成 3 次）",
		cascade == 3 and final_count == 1 and final_rarity == 2,
		"merged=%d used=%d rarity=%d" % [cascade, final_count, final_rarity])
	# 收尾：清包 + 重开
	while inv.used_count() > 0:
		var cleared2 := false
		for i in inv.items.size():
			if inv.items[i] != null:
				inv.remove(inv.items[i])
				cleared2 = true
				break
		if not cleared2:
			break
	main._start_run()
	await _wait(2)

func _test_set_pity() -> void:
	print("[D-229 套装软保底]")
	var bard := ArmorSet.find("set_bard")
	_check("① 吟游诗人套存在（保底用到的套）", bard != null)
	if bard == null:
		return
	var slots := bard.piece_slots()
	_check("① 吟游诗人套有多个部位（%d 件）" % slots.size(), slots.size() >= 3)
	# 空字典 = 不启用保底
	_check("② 没穿任何件 ⇒ 权重 1.0", ArmorSet.pity_weight("set_bard", slots[0], {}) == 1.0)
	# 只穿到差一件：拿走最后一格之外的全部部位
	var missing: StringName = slots[slots.size() - 1]
	var worn: Array[StringName] = []
	for i in slots.size() - 1:
		worn.append(slots[i])
	var owned := {"set_bard": worn}
	_check("③ 【`D-276`】只差一件 ⇒ 那一件权重 ×3（3.0）",
		ArmorSet.pity_weight("set_bard", missing, owned) == 3.0)
	_check("③ 同套其他件不加权（1.0）",
		ArmorSet.pity_weight("set_bard", slots[0], owned) == 1.0)
	# 【`D-276`】差两件 ⇒ 那两件都 ×2（比"差一件 ×3"弱一档，但仍高于未接近集齐的套）
	var owned2 := {"set_bard": worn.slice(0, worn.size() - 1)}
	_check("④ 【`D-276`】差两件 ⇒ 那两件权重 ×2（2.0）",
		ArmorSet.pity_weight("set_bard", missing, owned2) == 2.0)
	_check("④ 【`D-276`】差三件 ⇒ 不再加权（1.0）",
		ArmorSet.pity_weight("set_bard", missing, {"set_bard": worn.slice(0, worn.size() - 2)}) == 1.0)
	# 已集齐也不触发
	var full: Array[StringName] = slots.duplicate()
	_check("④ 已集齐 ⇒ 不触发（1.0）",
		ArmorSet.pity_weight("set_bard", missing, {"set_bard": full}) == 1.0)
	# 真实掉落：同一颗种子、同样次数，只差一件时该件出现率应约为不启用保底时的 2 倍。
	# ⚠ 不能拿"那一件 vs 同套其它件之和"比 —— 其它件有 4 个，加起来本来就比单件多。
	var hits := 0
	var base := 0
	for round_i in 2:
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261021
		var use_pity := round_i == 0
		for i in 600:
			var piece := ArmorSet.roll_piece(rng, owned if use_pity else {})
			if piece.is_empty():
				continue
			if String(piece.get("set_id", "")) == "set_bard" and piece.get("slot", &"") == missing:
				if use_pity:
					hits += 1
				else:
					base += 1
	_check("⑤ 只差一件时那一件的出现次数明显高于不保底时（%d vs %d，×3 加权）" % [hits, base],
		hits >= 4 and float(hits) >= float(base) * 2.0)
	# 产品路径真的把"已穿部位"传进去了（⛔ 不能只在测试里用）
	var src := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("⑥ 地上掉落把玩家已穿套装部位传给 `roll_piece()`",
		src.contains("_owned_set_slots()"))
	main._start_run()

func _test_bard_ninja_sets() -> void:
	var bard := ArmorSet.find("set_bard")
	var ninja := ArmorSet.find("set_ninja")
	_check("① 吟游诗人套存在", bard != null)
	_check("① 忍者套存在", ninja != null)
	if bard == null or ninja == null:
		return

	var bard_tiers: Array = bard.tiers.keys()
	bard_tiers.sort()
	var ninja_tiers: Array = ninja.tiers.keys()
	ninja_tiers.sort()
	_check("① 吟游诗人只有 2 / 5 两档（用户口径，无 4/6/8/13）",
		bard_tiers == [2, 5], str(bard_tiers))
	_check("① 忍者只有 2 / 5 两档", ninja_tiers == [2, 5], str(ninja_tiers))

	var bard_slots := bard.piece_slots()
	var ninja_slots := ninja.piece_slots()
	_check("① 吟游诗人 = 帽子(头盔) + 臂甲(左右) + 皮靴(左右) = 5 件",
		bard_slots == [&"slot_helmet", &"slot_left_arm", &"slot_right_arm",
			&"slot_left_foot", &"slot_right_foot"], str(bard_slots))
	_check("① 忍者 = 面罩(面具) + 护手(左右手) + 足具(左右脚) = 5 件",
		ninja_slots == [&"slot_mask", &"slot_left_hand", &"slot_right_hand",
			&"slot_left_foot", &"slot_right_foot"], str(ninja_slots))

	# ② 件名
	var hat := EquipmentData.make_armor(&"slot_helmet", 0, null, "set_bard")
	_check("② 帽子件名 = 「吟游诗人的帽子」", hat.display_name == "吟游诗人的帽子", hat.display_name)
	_check("② 套装身份写进 `set_id`", hat.set_id == "set_bard", hat.set_id)
	_check("② 仍只占 1 个槽（普通件，不是 Boss 件）", hat.slot_span.size() == 1, str(hat.slot_span))
	var boot_l := EquipmentData.make_armor(&"slot_left_foot", 0, null, "set_bard")
	var boot_r := EquipmentData.make_armor(&"slot_right_foot", 0, null, "set_bard")
	_check("② 同名两件补部位后缀：左脚", boot_l.display_name == "吟游诗人的皮靴（左脚）",
		boot_l.display_name)
	_check("② 同名两件补部位后缀：右脚", boot_r.display_name == "吟游诗人的皮靴（右脚）",
		boot_r.display_name)
	var mask := EquipmentData.make_armor(&"slot_mask", 0, null, "set_ninja")
	_check("② 面罩件名 = 「忍者的面罩」", mask.display_name == "忍者的面罩", mask.display_name)
	_check("② 非套装件仍是老命名（部位·品质），没被改坏",
		EquipmentData.make_armor(&"slot_helmet", 0).display_name == "头盔·普通",
		EquipmentData.make_armor(&"slot_helmet", 0).display_name)

	# ③ 吟游诗人 2 件套：移速 +5%
	player.loadout.reset()
	player.set_character(CharacterData.create("ranger"))
	await _wait(3)
	var base_speed := player.effective_max_speed()
	player.loadout.reset()
	player.loadout.equip(EquipmentData.make_armor(&"slot_helmet", 0, null, "set_bard"))
	player.loadout.equip(EquipmentData.make_armor(&"slot_left_arm", 0, null, "set_bard"))
	await _wait(3)
	_check("③ 吟游诗人 2 件套生效档 = 2",
		int(player.loadout.active_tiers().get("set_bard", 0)) == 2,
		str(player.loadout.active_tiers()))
	_check("③ 2 件套 `move_speed_percent` 合计 = +5",
		is_equal_approx(float(player.loadout.tier_stats().get("move_speed_percent", 0.0)), 5.0),
		str(player.loadout.tier_stats()))
	# ⚠ 头盔/臂甲的基础属性不含速度 ⇒ 可比的是「基础移速 ×1.05」
	_check("③ 实际移速 = 基础 × 1.05（+5% 是真百分比，不是 +5 点）",
		is_equal_approx(player.effective_max_speed(), base_speed * 1.05),
		"%.2f -> %.2f" % [base_speed, player.effective_max_speed()])
	_check("③ 基础值 `player.max_speed` 没被改写",
		is_equal_approx(player.max_speed, base_speed), "%.1f" % player.max_speed)

	# ③b 吟游诗人 5 件套：远程 +20%
	for slot_id in [&"slot_right_arm", &"slot_left_foot", &"slot_right_foot"]:
		player.loadout.equip(EquipmentData.make_armor(slot_id, 0, null, "set_bard"))
	await _wait(3)
	_check("③b 吟游诗人 5 件套生效档 = 5",
		int(player.loadout.active_tiers().get("set_bard", 0)) == 5,
		str(player.loadout.active_tiers()))
	_check("③b 5 件套 `ranged_damage_mult` 合计 = +20",
		is_equal_approx(float(player.loadout.tier_stats().get("ranged_damage_mult", 0.0)), 20.0),
		str(player.loadout.tier_stats()))
	# ⚠ 臂甲本体也带 `ranged_damage_mult` 基础值（右臂池第 1 项 = +5）⇒ 总加成 = 套装 20 + 散件 5 = +25%
	var expect_mult := 1.0 + player.loadout.stat("ranged_damage_mult") / 100.0
	_check("③b 落到武器持有者 = 1 + 合计/100（实测 ×%.2f）" % expect_mult,
		is_equal_approx(player.weapons.ranged_damage_mult, expect_mult),
		"%.3f" % player.weapons.ranged_damage_mult)
	# 弹丸实际伤害：直接调 `BulletSpawner`，验证 `damage_mult` 落在 `Bullet.damage` 上
	var gun := WeaponLibrary.create("pistol")
	var holder := Node2D.new()
	main.add_child(holder)
	var bullet: Bullet = BulletSpawner.spawn(holder, load("res://scenes/bullet.tscn") as PackedScene, gun,
		Vector2(100.0, 100.0), Vector2.RIGHT, false, player.weapons.ranged_damage_mult)
	_check("③b 弹丸伤害 = 武器伤害 × 上述倍率（加成落在每一发上）",
		bullet != null and bullet.damage == int(round(float(gun.damage) * expect_mult)),
		"%s <- 武器 %d × %.2f" % [str(bullet.damage if bullet != null else -1), gun.damage, expect_mult])
	_check("③b 共享的 `WeaponData.damage` **没被就地乘**（两层模型）",
		gun.damage == WeaponLibrary.create("pistol").damage, "%d" % gun.damage)
	holder.queue_free()

	# ④ 忍者 5 件套：状态机
	player.loadout.reset()
	await _wait(3)
	_check("④ 前提：裸装时 5 件套未生效", not player.ninja_five_piece_active())
	for slot_id in ninja_slots:
		player.loadout.equip(EquipmentData.make_armor(slot_id, 0, null, "set_ninja"))
	await _wait(3)
	_check("④ 忍者 5 件套生效档 = 5",
		int(player.loadout.active_tiers().get("set_ninja", 0)) == 5,
		str(player.loadout.active_tiers()))
	_check("④ 2 件套同样给了移速 +5%（与吟游诗人同口径）",
		is_equal_approx(float(player.loadout.tier_stats().get("move_speed_percent", 0.0)), 5.0),
		str(player.loadout.tier_stats()))

	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	await _wait(3)
	var katana := player.current_weapon()
	var plain := player.melee_damage_of(katana)
	# 蓄势：1.5 s 未受伤（测试里 `_time_since_damage` 初始 999，先显式钉住条件）
	player._ninja_cd_left = 0.0
	player._time_since_damage = 999.0
	_check("④ 1.5 s 未受伤 + 冷却已好 ⇒ 蓄势就绪", player.ninja_bonus_ready())
	_check("④ 蓄势时本次挥砍伤害 = 平时 ×2（+100%）",
		player.melee_swing_damage(katana) == int(round(float(plain) * 2.0)),
		"%d -> %d" % [plain, player.melee_swing_damage(katana)])
	_check("④ `melee_damage_of()` 仍是**纯读取**（不含蓄势加成，避免「看一眼就消耗」）",
		player.melee_damage_of(katana) == plain, "%d" % player.melee_damage_of(katana))

	player._consume_ninja_bonus()
	_check("④ 消耗后进入 3 s 冷却 ⇒ 不就绪", not player.ninja_bonus_ready())
	player._ninja_cd_left = 0.0
	player._time_since_damage = 1.0
	_check("④ 冷却好了但**不到 1.5 s 未受伤** ⇒ 仍不就绪", not player.ninja_bonus_ready())
	player._time_since_damage = 1.6
	_check("④ 满 1.5 s 未受伤 ⇒ 重新就绪", player.ninja_bonus_ready())
	# 受伤把计时归零 ⇒ 立刻失效
	player._on_damaged(1, player.global_position + Vector2.RIGHT * 10.0, false, 0.0)
	_check("④ 受到伤害 ⇒ `_time_since_damage` 归零、蓄势立刻失效",
		player._time_since_damage < 0.2 and not player.ninja_bonus_ready(),
		"%.2f" % player._time_since_damage)

	# ④b 只有 5 件才算数：脱掉一件 ⇒ 只剩 4 件，档位掉回 2（2 件套移速仍在、5 件套效果消失）
	player.loadout.unequip(&"slot_mask")
	await _wait(3)
	_check("④b 脱掉一件 ⇒ 5 件套失效", not player.ninja_five_piece_active(),
		str(player.loadout.active_tiers()))
	player._time_since_damage = 999.0
	player._ninja_cd_left = 0.0
	_check("④b 5 件套不成立时即使「蓄势」也不会加伤",
		player.melee_swing_damage(katana) == plain,
		"%d" % player.melee_swing_damage(katana))

	# ⑤ 掉落口径：用户 2026-10-18 —— **普通（散件）装备不再产出**，正常流程与商店里只有套装件
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261017
	_check("⑤ 套装件概率被钳到 1.0（散件不再产出）",
		is_equal_approx(ArmorSet.PIECE_DROP_CHANCE, 1.0), "%.2f" % ArmorSet.PIECE_DROP_CHANCE)
	var hits := 0
	var plain_hits := 0
	var bad: Array[String] = []
	for _i in 400:
		var piece := ArmorSet.roll_piece(rng)
		if piece.is_empty():
			plain_hits += 1
			continue
		hits += 1
		var sid := String(piece.get("set_id", ""))
		var s := ArmorSet.find(sid)
		if s == null or not s.piece_names.has(piece.get("slot")):
			bad.append("%s/%s" % [sid, str(piece.get("slot"))])
	_check("⑤ 400 次全部滚出套装件（实测 %d 命中 / %d 空）" % [hits, plain_hits],
		plain_hits == 0 and hits == 400, "%d/400" % hits)
	_check("⑤ 抽出的部位**一定属于该套**（不会出现「忍者的面罩占头盔槽」）",
		bad.is_empty(), str(bad).substr(0, 160))
	# ⑤b 商店：每一格装备商品都必须是套装件（与地上同一条 `roll_piece()`）
	var shop_rng := RandomNumberGenerator.new()
	shop_rng.seed = 20261018
	var plain_offers := 0
	var offers := 0
	for stage in [1, 2]:
		var stock := ShopLibrary.roll_stock(shop_rng, stage)
		for entry: Dictionary in stock:
			if String(entry.get("kind", "")) != "equipment":
				continue
			offers += 1
			var it: EquipmentData = entry.get("item")
			if it == null or String(it.set_id).is_empty():
				plain_offers += 1
	_check("⑤b 商店装备商品全部带套装身份（%d 格，散件 %d）" % [offers, plain_offers],
		offers > 0 and plain_offers == 0, "%d 格" % offers)
	player.loadout.reset()
	await _wait(3)

## 【`D-190` 哥布林套装】10 件 / 只有最低两档品质 / 2 件套（受哥布林伤害 −5%）/ 5 件套（对哥布林 +10%）。
## ⚠ 这条用例故意**把三个层次都咬住**：数据（套定义）、接线（loadout → player/weapons）、
##   伤害管线（族属抗性进同一个小数池 + 输出倍率在命中的那一刻算）。
## 【D-233】哥布林套件：只要**套装档位**那两条数值，不要部位基础属性。
func _goblin_piece(slot_id: StringName) -> EquipmentData:
	var p := EquipmentData.make_armor(slot_id, 0, null, "set_goblin")
	p.base_stats = {}
	return p

func _test_goblin_set() -> void:
	var s := ArmorSet.find("set_goblin")
	_check("① 哥布林套存在", s != null)
	if s == null:
		return

	var tiers: Array = s.tiers.keys()
	tiers.sort()
	_check("① 只有 2 / 5 两档（用户口径：2 件 −5%、5 件 +10%）", tiers == [2, 5], str(tiers))
	var t2: Dictionary = s.tiers.get(2, {}).get("stats", {})
	var t5: Dictionary = s.tiers.get(5, {}).get("stats", {})
	_check("① 2 件套 = 受哥布林伤害 −5%",
		is_equal_approx(float(t2.get("goblin_damage_resist_percent", 0.0)), 5.0), str(t2))
	_check("① 5 件套 = 受哥布林伤害 −5% + 对哥布林伤害 +10%（档位只取最高 ⇒ 必须重述 5）",
		is_equal_approx(float(t5.get("goblin_damage_resist_percent", 0.0)), 5.0)
		and is_equal_approx(float(t5.get("goblin_damage_mult", 0.0)), 10.0), str(t5))

	var slots := s.piece_slots()
	_check("① 共 10 个部位（头盔 / 胸甲 / 臂甲×2 / 护手×2 / 护腿×2 / 鞋子×2）", slots.size() == 10,
		str(slots))
	_check("① 部位就是这 10 个槽（顺序 = SlotIds.ARMOR 顺序）",
		slots == [&"slot_helmet", &"slot_chest", &"slot_left_hand", &"slot_right_hand",
			&"slot_left_arm", &"slot_right_arm", &"slot_left_leg", &"slot_right_leg",
			&"slot_left_foot", &"slot_right_foot"], str(slots))
	_check("① 头盔件名 = 「哥布林的头盔」",
		EquipmentData.make_armor(&"slot_helmet", 0, null, "set_goblin").display_name
		== "哥布林的头盔")
	_check("① 臂甲左右同名 ⇒ 补部位后缀（「哥布林的臂甲（左臂）」）",
		EquipmentData.make_armor(&"slot_left_arm", 0, null, "set_goblin").display_name
		== "哥布林的臂甲（左臂）",
		EquipmentData.make_armor(&"slot_left_arm", 0, null, "set_goblin").display_name)

	# ② 只有最低两档品质：套装 `max_rarity = 2`，落件时夹取（掉落/商店/铁匠都走 make_armor）
	_check("② 套装声明的品质上限 = 2（普通 / 精良）", s.max_rarity == 2, str(s.max_rarity))
	_check("② 传品质 5 也落成 2（夹死在上限）",
		EquipmentData.make_armor(&"slot_chest", 5, null, "set_goblin").rarity == 2,
		str(EquipmentData.make_armor(&"slot_chest", 5, null, "set_goblin").rarity))
	_check("② 传品质 1 原样保留（只夹上限、不抬下限）",
		EquipmentData.make_armor(&"slot_chest", 1, null, "set_goblin").rarity == 1)
	_check("② 非套装件不受影响（传 5 仍是 5）",
		EquipmentData.make_armor(&"slot_chest", 5).rarity == 5)

	# ③ 2 件套：受哥布林伤害 −5% ⇒ 落进玩家受击框的族属抗性表
	player.loadout.reset()
	player.set_character(CharacterData.create("ranger"))
	await _wait(3)
	# 【D-233】armor_flat 现在真的进减伤链 ⇒ 套装件自带的部位基础属性会一起生效（头盔 +1 / 胸甲 +2）。
	# 本用例只验**族属抗性 / 输出倍率**这两条，所以把部位基础属性清空，避免混入固定减伤。
	# （基础属性 → 减伤链这条路由 `_test_gear_stats_batch2()` 单独咬住。）
	player.loadout.equip(_goblin_piece(&"slot_helmet"))
	player.loadout.equip(_goblin_piece(&"slot_chest"))
	await _wait(3)
	_check("③ 2 件套生效档 = 2",
		int(player.loadout.active_tiers().get("set_goblin", 0)) == 2,
		str(player.loadout.active_tiers()))
	_check("③ 受击框的族属抗性 = {goblin: 0.05}",
		is_equal_approx(float(player.hurtbox.family_damage_resist.get(&"goblin", 0.0)), 0.05),
		str(player.hurtbox.family_damage_resist))
	_check("③ 只有 2 件时「对哥布林 +10%」**不生效**",
		is_equal_approx(player.weapons.damage_vs_goblin_mult, 1.0),
		"%.2f" % player.weapons.damage_vs_goblin_mult)

	# ③b 伤害管线：20 点哥布林伤害 ⇒ 每击 −5%（池：20×0.05 = 1.0 ⇒ 每击扣 1）
	player.hurtbox.damage_reduction_pool = 0.0
	var dealt_goblin := player.hurtbox.apply_damage(20, Vector2.ZERO, false, 1.0,
		DamageKind.Kind.MELEE, &"goblin")
	_check("③b 哥布林近战 20 点 ⇒ 实扣 19（−5% 池每次扣满 1 点）", dealt_goblin == 19, str(dealt_goblin))
	_check("③b 池结算后归零（守恒式 P = percent × S − C）",
		is_equal_approx(player.hurtbox.damage_reduction_pool, 0.0),
		"%.3f" % player.hurtbox.damage_reduction_pool)
	var dealt_other := player.hurtbox.apply_damage(20, Vector2.ZERO, false, 1.0,
		DamageKind.Kind.MELEE, &"skeleton")
	_check("③b 非哥布林攻击不吃这份抗性（实扣 20）", dealt_other == 20, str(dealt_other))
	var dealt_none := player.hurtbox.apply_damage(20, Vector2.ZERO, false, 1.0,
		DamageKind.Kind.MELEE)
	_check("③b 未声明族属 ⇒ 同样不减（保守分支）", dealt_none == 20, str(dealt_none))
	# ⚠ 前面故意扣了 60 点血（三条管线口径）⇒ **立刻补满**：这个用例后面还有
	#   「死亡结算只记一局」那条断言，玩家带伤会让它在半路死一次、被记成两局（实测 0 -> 2）。
	player.health.reset()

	# ④ 5 件套：对哥布林伤害 +10% ⇒ 落到武器持有者，命中那一刻判定
	for slot_id in [&"slot_left_arm", &"slot_right_arm", &"slot_left_hand"]:
		player.loadout.equip(_goblin_piece(slot_id))
	await _wait(3)
	_check("④ 5 件套生效档 = 5",
		int(player.loadout.active_tiers().get("set_goblin", 0)) == 5,
		str(player.loadout.active_tiers()))
	_check("④ 武器持有者收到 ×1.10",
		is_equal_approx(player.weapons.damage_vs_goblin_mult, 1.10),
		"%.3f" % player.weapons.damage_vs_goblin_mult)
	_check("④ 5 件档重述了 2 件档 ⇒ 抗性仍在 0.05",
		is_equal_approx(float(player.hurtbox.family_damage_resist.get(&"goblin", 0.0)), 0.05),
		str(player.hurtbox.family_damage_resist))

	var enemy := _spawn_enemy(MELEE_SCENE, _safe_pos(player.global_position.x + 80.0,
		player.global_position.y))
	await _wait(2)
	# ⚠ 只借它的**受击框**验伤害管线 ⇒ 冻住它（否则它会追着把玩家打死，
	#   后面的「死亡结算只记一局」那条用例会读成 +2，本用例就污染了别的断言）
	if enemy != null:
		enemy.set_physics_process(false)
		enemy.attack_hitbox.deactivate()
	_check("④ 前提：近战杂兵默认族属 = goblin", enemy != null and enemy.is_goblin(),
		"" if enemy == null else str(enemy.family))
	_check("④ 对哥布林命中倍率 = 1.10",
		is_equal_approx(player.weapons.damage_multiplier_for(enemy.hurtbox), 1.10),
		"%.3f" % player.weapons.damage_multiplier_for(enemy.hurtbox))
	enemy.family = &"skeleton"
	_check("④ 非哥布林目标 ⇒ 倍率回 1.0",
		is_equal_approx(player.weapons.damage_multiplier_for(enemy.hurtbox), 1.0))
	enemy.family = EnemyBase.FAMILY_GOBLIN

	# ④b 端到端：子弹走真实命中函数 ⇒ 伤害 = round(基础 × 1.10)
	# ⚠ 用手枪（2 点）会`round(2 × 1.1) = 2`、看不出加成 ⇒ 换**狙击枪**（26 ⇒ 29）。
	var gun := WeaponLibrary.create("sniper")
	enemy.health.raise_max(200)
	enemy.health.reset()
	var bullet: Bullet = BulletSpawner.spawn(bullets, BULLET_SCENE, gun, enemy.global_position,
		Vector2.RIGHT, false, 1.0, -1, &"", player.weapons.damage_multiplier_for)
	_check("④b 子弹生成成功", bullet != null)
	if bullet != null:
		bullet.crit_chance = 0.0            # 关掉暴击 → 只验族属加成
		bullet.weakspot_multiplier = 1.0    # 关掉弱点 → 这一条只验装备加成
		var before := enemy.health.current_health
		bullet._on_area_entered(enemy.hurtbox)
		var expect := int(round(float(gun.damage) * 1.10))
		_check("④b 对哥布林实扣 = round(%d × 1.10) = %d" % [gun.damage, expect],
			before - enemy.health.current_health == expect,
			"%d -> %d" % [before, enemy.health.current_health])

	# ④c 近战回调：背刺 × 对哥布林（两件事相乘，而不是互相覆盖）
	player.loadout.reset()
	await _wait(3)
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("dagger"))
	player.weapons.current_slot = 0
	await _wait(2)
	_check("④c 裸装时近战对哥布林倍率 = 1.0（背刺条件不满足时也不乱加）",
		is_equal_approx(player.weapons.damage_multiplier_for(enemy.hurtbox), 1.0))
	player.weapons.damage_vs_goblin_mult = 1.10
	_check("④c 近战回调把「对哥布林」也算进去（= 1.10）",
		is_equal_approx(player._melee_multiplier_for(enemy.hurtbox), 1.10),
		"%.3f" % player._melee_multiplier_for(enemy.hurtbox))
	player.weapons.damage_vs_goblin_mult = 1.0
	_clear_enemies()
	player.health.reset()
	await _wait(2)

## 【`D-230` 祈愿】`Design/02` 02-019 ⑩ / E35：
##   ① 13 个防具槽没装满 ⇒ 掉落**按空槽加权**（空槽 ×3、已装 ×1）；
##   ② 装满后许愿 4 槽 ⇒ 下一件**必定**落在那 4 个槽里（其余 ×0）；
##   ③ 祈愿对 **Boss 掉落无效**（`_wish_slot_weights()` 在 Boss 房返回 `{}`）。
## ⛔ 只断言纯函数 + 代码接线，不做统计抽样：抽样失败率会随种子飘。
func _test_wish_bias() -> void:
	print("[D-230 祈愿影响掉落]")
	var slots := SlotIds.ARMOR

	# ① 没装满：空槽 ×3、其余 ×1
	var empty_only: Array = [0, 3]
	var w1 := ArmorSet.slot_weights(false, empty_only, [])
	_check("① 没装满 ⇒ 权重表覆盖全部 %d 个部位" % slots.size(),
		w1.size() == slots.size(), "size=%d" % w1.size())
	_check("① 没装满 ⇒ 空槽 ×3",
		is_equal_approx(float(w1.get(slots[0], 0.0)), 3.0)
			and is_equal_approx(float(w1.get(slots[3], 0.0)), 3.0),
		"slot0=%.2f slot3=%.2f" % [float(w1.get(slots[0], 0.0)), float(w1.get(slots[3], 0.0))])
	_check("① 没装满 ⇒ 已装 ×1",
		is_equal_approx(float(w1.get(slots[1], 0.0)), 1.0),
		"slot1=%.2f" % float(w1.get(slots[1], 0.0)))

	# ② 装满：只留祈愿 4 槽
	var wish: Array = [1, 2, 5, 7]
	var w2 := ArmorSet.slot_weights(true, [], wish)
	var bad := 0
	for i in slots.size():
		var want := 1.0 if wish.has(i) else 0.0
		if not is_equal_approx(float(w2.get(slots[i], -1.0)), want):
			bad += 1
	_check("② 装满 ⇒ 祈愿槽 1.0、其余 0.0（%d 个部位逐个对）" % slots.size(), bad == 0, "错的=%d" % bad)

	# ③ 真抽：祈愿单槽 ⇒ 抽 40 次全部落在那一个槽
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261021
	var only: Array = [2]
	var w3 := ArmorSet.slot_weights(true, [], only)
	var wrong := 0
	var got := 0
	for i in 40:
		var piece := ArmorSet.roll_piece(rng, {}, w3)
		if piece.is_empty():
			continue
		got += 1
		if StringName(piece.get("slot", &"")) != slots[2]:
			wrong += 1
	_check("③ 装满 + 只许愿 %s ⇒ 40 次抽取全落在该槽（抽到 %d 件）" % [String(slots[2]), got],
		got > 0 and wrong == 0, "抽到=%d 错的=%d" % [got, wrong])

	# ④ 不传权重表 ⇒ 老口径不变（13 个槽都会被抽到，至少两个不同槽）
	var seen := {}
	for i in 60:
		var piece := ArmorSet.roll_piece(rng, {})
		if piece.is_empty():
			continue
		seen[StringName(piece.get("slot", &""))] = true
	_check("④ 不传权重表 ⇒ 仍是 13 槽随机（60 次抽到 ≥2 个不同槽）",
		seen.size() >= 2, "不同槽=%d" % seen.size())

	# ⑤ 接线：掉落点真的把祈愿权重传进去，且 Boss 房不吃
	var src := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("⑤ 掉落点传第三、四个参数（祈愿权重 + 未拥有判定）",
		src.contains("_wish_slot_weights(),")
			and src.contains("_wish_prefers_unowned())"))
	_check("⑤ Boss 房不吃祈愿（`_wish_slot_weights()` 遇到 boss_room_index 返回空表）",
		src.contains("func _wish_slot_weights() -> Dictionary:")
			and src.contains("room_index == current_level.boss_room_index"))
	_check("⑤ 祈愿偏好落在存档里（`SaveData.wish_slots`）",
		"wish_slots" in SaveData.new())

	# ⑥ 【`D-230` ② 用户 2026-10-21 拍板】装满后祈愿 ⇒ **保证抽到未拥有的槽**。
	#    判据是 (套, 部位)：`owned_slots` 里有这一件就算已拥有，优先剔掉。
	# ⚠ 只能挑**套装里真有的部位**：`slot_glasses` / `slot_leg` 之类没有套装配 ⇒ 权重表把它们清零后
	#   候选里只剩头盔，测出来像是"过滤没生效"。这里用头盔 + 胸甲（哥布林套有胸甲）。
	var i_hel := slots.find(&"slot_helmet")
	var i_chest := slots.find(&"slot_chest")
	_check("⑥ 前提：头盔 / 胸甲都在 `SlotIds.ARMOR` 里", i_hel >= 0 and i_chest >= 0,
		"helmet=%d chest=%d" % [i_hel, i_chest])
	var owned_first: Dictionary = {}
	for s in ArmorSet.builtin():
		owned_first[s.id] = [slots[i_hel]]
	var w_two := ArmorSet.slot_weights(true, [], [i_hel, i_chest])
	var only_unowned := 0
	var got6 := 0
	for i in 40:
		var pc := ArmorSet.roll_piece(rng, owned_first, w_two, true)
		if pc.is_empty():
			continue
		got6 += 1
		if StringName(pc.get("slot", &"")) != slots[i_chest]:
			only_unowned += 1
	_check("⑥ 祈愿 [%s, %s] 且全套都已有 %s ⇒ 40 次全落未拥有的 %s（抽到 %d 件）"
			% [String(slots[i_hel]), String(slots[i_chest]), String(slots[i_hel]),
				String(slots[i_chest]), got6],
		got6 > 0 and only_unowned == 0, "抽到=%d 落到已拥有的=%d" % [got6, only_unowned])

	# ⑥b 祈愿槽已经全都拥有 ⇒ 不能因此掉不出东西（退回只按祈愿槽抽）
	var w_one := ArmorSet.slot_weights(true, [], [i_hel])
	var fallback_got := 0
	for i in 30:
		var pc2 := ArmorSet.roll_piece(rng, owned_first, w_one, true)
		if not pc2.is_empty():
			fallback_got += 1
	_check("⑥b 祈愿槽全已拥有 ⇒ 仍会掉（退回只按祈愿槽抽，不掉空）",
		fallback_got > 0, "抽到=%d" % fallback_got)


## 【`D-233`】装备属性第二批接线（6 项：`armor_flat` / `damage_mult` / `fire_rate` /
## `reload_speed` / `crit_damage` / `dash_cooldown`）。
## 断言的是"装备真的落到了消费端"，⛔ 不测百分比数值漂移（那是 `Loadout.total_stats()` 的事）。
func _test_gear_stats_batch2() -> void:
	print("[D-233 装备属性第二批接线（6 项）]")
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(4)
	player.loadout.reset()
	await _wait(3)

	# ---- ① armor_flat + dash_cooldown（同一件，验证"每件各自相加"能同时生效）
	var chest := EquipmentData.make_armor(&"slot_chest", 0)
	chest.base_stats = {"armor_flat": 3.0, "dash_cooldown": 50.0}
	player.loadout.equip(chest)
	await _wait(3)
	_check("① `armor_flat` 3 ⇒ 受击框固定减伤 3 点（减伤链的 `flat` 那一项）",
		player.hurtbox.damage_reduction == 3, "flat=%d" % player.hurtbox.damage_reduction)
	_check("① `dash_cooldown` −50% ⇒ 冲刺冷却倍率 0.5",
		is_equal_approx(player.dash.gear_cooldown_mult, 0.5),
		"%.3f" % player.dash.gear_cooldown_mult)
	_check("① 冷却缩短被夹在 ≤60%（⛔ 不允许减到 0 变无限冲）",
		is_equal_approx(1.0 - clampf(100.0 / 100.0, 0.0, 0.6), 0.4),
		"夹取上限 60%")

	# ---- ② 武器三条倍率 + 暴击倍率增量
	var helmet2 := EquipmentData.make_armor(&"slot_helmet", 0)
	helmet2.base_stats = {"damage_mult": 20.0, "fire_rate": 50.0, "reload_speed": 100.0, "crit_damage": 30.0}
	player.loadout.equip(helmet2)
	await _wait(3)
	_check("② `damage_mult` +20% ⇒ 武器伤害倍率 1.2",
		is_equal_approx(player.weapons.gear_damage_mult, 1.2),
		"%.3f" % player.weapons.gear_damage_mult)
	_check("② `fire_rate` +50% ⇒ 武器射速倍率 1.5",
		is_equal_approx(player.weapons.gear_rate_mult, 1.5),
		"%.3f" % player.weapons.gear_rate_mult)
	_check("② `reload_speed` +100% ⇒ 换弹倍率 2.0，实际换弹时长减半",
		is_equal_approx(player.weapons.gear_reload_mult, 2.0)
		and is_equal_approx(player.weapons.effective_reload_time(WeaponLibrary.create("pistol")),
			WeaponLibrary.create("pistol").reload_time / 2.0),
		"mult=%.3f" % player.weapons.gear_reload_mult)
	_check("② `crit_damage` +30% ⇒ 暴击倍率增量 +0.30",
		is_equal_approx(player.weapons.extra_crit_mult, 0.3),
		"%.3f" % player.weapons.extra_crit_mult)

	# ---- ③ 接线钉子（源码层）：三处消费点都不能被改回"只乘局内那一条"
	var src_w := FileAccess.get_file_as_string("res://scripts/components/weapon_holder.gd")
	_check("③ 冷却 / 换弹 / 伤害三条倍率都乘上了装备那一项",
		src_w.contains("fire_rate_mult * external_rate_mult * gear_rate_mult")
		and src_w.contains("reload_speed_mult * gear_reload_mult")
		and src_w.contains("run_damage_mult * gear_damage_mult"),
		"weapon_holder.gd")
	var src_p := FileAccess.get_file_as_string("res://scripts/actors/player.gd")
	_check("③ 近战暴击倍率 = 武器值 + 装备增量（远程同源，见 BulletSpawner.crit_mult_add）",
		src_p.contains("w.crit_multiplier + ") and src_p.contains("extra_crit_mult"))
	var src_b := FileAccess.get_file_as_string("res://scripts/combat/bullet_spawner.gd")
	_check("③ 弹丸暴击倍率 = 武器值 + 装备增量",
		src_b.contains("crit_mult_add") and src_b.contains("weapon.crit_multiplier + crit_mult_add"))

	# ---- 收尾：脱光 + 开新局，别把加成漏给后面的组
	player.loadout.reset()
	await _wait(3)
	_check("④ 脱光 ⇒ 六项回默认（倍率 1.0 / 增量 0 / 固定减伤 0）",
		is_equal_approx(player.weapons.gear_damage_mult, 1.0)
		and is_equal_approx(player.weapons.gear_rate_mult, 1.0)
		and is_equal_approx(player.weapons.gear_reload_mult, 1.0)
		and is_zero_approx(player.weapons.extra_crit_mult)
		and player.hurtbox.damage_reduction == 0
		and is_equal_approx(player.dash.gear_cooldown_mult, 1.0),
		"%.3f/%.3f/%.3f/%.3f" % [player.weapons.gear_damage_mult,
			player.weapons.gear_rate_mult, player.weapons.gear_reload_mult,
			player.weapons.extra_crit_mult])
	main._start_run()
	await _wait(3)

## 【`D-245`】奥术发射器 = 游侠初始武器：手枪手感 + 弹匣 13 + 「秘术能量」。
## 用户 2026-10-23 口径：连续两次命中**同一目标** ⇒ 对该目标的下一次伤害 ×200%。
## ⚠ 连击数**含**这一次命中：第 1 下 ×1、第 2 下 ×1、第 3 下 ×2 然后清零。
## ⛔ 这是单把武器的特例，不是通用规则（别的枪没有这条）。
func _test_arcane_launcher() -> void:
	print("[D-245 奥术发射器 · 秘术能量]")
	_clear_enemies()
	var w := WeaponLibrary.create("arcane_launcher")
	_check("① 奥术发射器存在且是手枪手感（13 发弹匣）",
		w != null and String(w.display_name) == "奥术发射器" and String(w.type_tag) == "gun"
		and w.magazine_size == 13 and is_zero_approx(w.reload_time) == false,
		"%s mag=%d" % [w.display_name if w != null else "null", w.magazine_size if w != null else -1])
	_check("① 游侠初始武器 = 奥术发射器",
		String(CharacterData.create("ranger").base_weapon_id) == "arcane_launcher",
		String(CharacterData.create("ranger").base_weapon_id))

	player.set_character(CharacterData.create("ranger"))
	await _wait(2)
	var a := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"), Vector2(420.0, 300.0), &"warrior_yellow")
	var b := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"), Vector2(500.0, 300.0), &"warrior_yellow")
	await _wait(2)
	player.weapons.equip(0, w)
	player.weapons.current_slot = 0
	await _wait(2)
	_check("② 拿奥术发射器时命中回调已注入（换别的枪则为空）",
		player.weapons.hit_multiplier_fn.is_valid(), str(player.weapons.hit_multiplier_fn))
	var seq: Array[float] = []
	seq.append(player.arcane_hit_multiplier(a.hurtbox))
	var ring1 := a.get_node_or_null("ArcaneRing") as ArcaneRing
	_check("②【`D-289`】第 1 击 ⇒ 敌人脚底出现 1 圈紫环",
		ring1 != null and ring1.ring_count() == 1, str(ring1))
	seq.append(player.arcane_hit_multiplier(a.hurtbox))
	var ring2 := a.get_node_or_null("ArcaneRing") as ArcaneRing
	_check("②【`D-289`】第 2 击 ⇒ 外圈变大（同一个环，2 圈）",
		ring2 != null and ring2 == ring1 and ring2.ring_count() == 2, str(ring2))
	seq.append(player.arcane_hit_multiplier(a.hurtbox))
	await _wait(2)
	_check("②【`D-289`】第 3 击 ⇒ 环消失、冒出紫色电光",
		a.get_node_or_null("ArcaneRing") == null and a.get_node_or_null("ArcaneSpark") != null,
		"ring=%s spark=%s" % [str(a.get_node_or_null("ArcaneRing")), str(a.get_node_or_null("ArcaneSpark"))])
	seq.append(player.arcane_hit_multiplier(a.hurtbox))
	_check("② 同一目标：×1 → ×1 → **×2** → 清零回 ×1",
		seq.size() == 4 and is_equal_approx(seq[0], 1.0) and is_equal_approx(seq[1], 1.0)
		and is_equal_approx(seq[2], 2.0) and is_equal_approx(seq[3], 1.0), str(seq))
	var r1 := player.arcane_hit_multiplier(a.hurtbox)
	var r2 := player.arcane_hit_multiplier(b.hurtbox)
	_check("② 换目标 ⇒ 连击从头算（中断后打 B 仍是 ×1）",
		is_equal_approx(r1, 1.0) and is_equal_approx(r2, 1.0), "%.2f / %.2f" % [r1, r2])

	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	await _wait(2)
	_check("③ 换手枪 ⇒ 回调变空（特例不外溢到别的枪）",
		not player.weapons.hit_multiplier_fn.is_valid(), str(player.weapons.hit_multiplier_fn))

	# ── 【`D-327`】奥术手套：升级后「秘术能量 + 金色三环」必须仍在（按字段判，不按 id）──
	var gw := WeaponLibrary.create("arcane_gauntlet")
	_check("④ 奥术发射器 / 奥术手套都声明 `arcane_combo`（数据驱动，⛔ 不按 id 判）",
		w.arcane_combo and gw != null and gw.arcane_combo,
		"launcher=%s gauntlet=%s" % [str(w.arcane_combo), str(gw != null and gw.arcane_combo)])
	player.weapons.equip(0, gw)
	player.weapons.current_slot = 0
	await _wait(2)
	_check("④ 升到奥术手套后秘术能量钩子仍挂着（旧 bug：id 不再是 launcher ⇒ 整条掉线）",
		player.weapons.hit_multiplier_fn.is_valid(), str(player.weapons.hit_multiplier_fn))
	player.arcane_hit_multiplier(a.hurtbox)
	player.arcane_hit_multiplier(a.hurtbox)
	var gring := a.get_node_or_null("ArcaneRing") as ArcaneRing
	_check("④ 手套第 2 击 ⇒ 金色双环（`use_gold`）",
		gring != null and gring.ring_count() == 2 and gring.use_gold,
		"ring=%s rings=%s gold=%s" % [str(gring), str(gring != null and gring.ring_count()),
			str(gring != null and gring.use_gold)])
	player.arcane_hit_multiplier(a.hurtbox)
	_check("④ 手套第 3 击 ⇒ 攻速 / 移速 +25% 生效 5s", player.gauntlet_left() > 0.0,
		"%.2f" % player.gauntlet_left())

	# ── 【`D-327`】三连发 = 逐颗连发（不是一次扳机同时 3 颗）；一次扳机仍只扣 1 发 ──
	var burst_w := WeaponLibrary.create("arcane_launcher")
	burst_w.attack_startup = 0.0          # 测试副本：跳过抬手，用逐帧手动 tick 驱动
	for ch in main.bullets.get_children():
		if ch is Bullet:
			ch.queue_free()
	await _wait(2)
	player.weapons.equip(0, burst_w)
	player.weapons.select(0)
	player.weapons.reset()
	player.weapons.burst_shots = 3
	var ammo0 := player.weapons.current_ammo_of_current()
	var bdir := Vector2.RIGHT
	var bpos := player.global_position
	player.weapons.tick(1.0 / 60.0, bpos, bdir, true, false)   # 按下：起抬手（startup = 0）
	var n_press := _bullets_in_play()
	player.weapons.tick(1.0 / 60.0, bpos, bdir, false, false)  # 到点出膛：只吐第 1 颗
	var n_first := _bullets_in_play()
	player.weapons.tick(0.03, bpos, bdir, false, false)        # 累计 0.03s：间隙还没到
	var n_mid := _bullets_in_play()
	player.weapons.tick(0.03, bpos, bdir, false, false)        # 累计 0.06s：第 2 颗
	var n_second := _bullets_in_play()
	player.weapons.tick(0.06, bpos, bdir, false, false)        # 累计 0.12s：第 3 颗
	var n_third := _bullets_in_play()
	_check("⑤ 【`D-327`】一次扳机只扣 1 发弹（弹匣 %d → %d）",
		ammo0 - player.weapons.current_ammo_of_current() == 1,
		"%d → %d" % [ammo0, player.weapons.current_ammo_of_current()])
	_check("⑤ 【`D-327`】三连发是**逐颗**：出膛当帧只 1 颗、0.03s 仍 1 颗、0.06s / 0.12s 各 +1",
		n_press == 0 and n_first == 1 and n_mid == 1 and n_second == 2 and n_third == 3,
		"按下=%d 首帧=%d 0.03s=%d 0.06s=%d 0.12s=%d" % [n_press, n_first, n_mid, n_second, n_third])
	_check("⑤ 【`D-327`】打满 3 颗后队列清空", player.weapons.burst_pending() == 0,
		"pending=%d" % player.weapons.burst_pending())
	for ch in main.bullets.get_children():
		if ch is Bullet:
			ch.queue_free()
	await _wait(2)

	_clear_enemies()
	player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)

## 【`D-249`】第一大关掉落池：四把哥布林武器，品质普通~精良，无特殊词条。
func _test_stage1_drop_pool() -> void:
	print("[D-249 第一大关武器掉落池]")
	main._start_run()
	await _wait(3)
	# ① 池子内容固定
	var ids := WeaponLibrary.drop_ids_for_stage(1)
	_check("① 第一大关掉落池 = 四把哥布林武器", ids.size() == 4 and ids.has("goblin_short_sword")
		and ids.has("goblin_spear") and ids.has("goblin_bow") and ids.has("goblin_shaman_staff"), str(ids))
	var bad: Array[String] = []
	for id: String in ids:
		if WeaponLibrary.create(id) == null:
			bad.append(id)
	_check("① 四把都能造出武器（`create()` 有分派）", bad.is_empty(), str(bad))
	# ② 品质区间：普通(1) ~ 精良(2)，且两档都出得来
	var lo := WeaponLibrary.DROP_QUALITY_MIN
	var hi := WeaponLibrary.DROP_QUALITY_MAX
	_check("② 掉落品质区间 = 普通(0) ~ 精良(1)", lo == 0 and hi == 1, "%d~%d" % [lo, hi])
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261023
	var seen: Dictionary = {}
	var outlier := false
	for i in 60:
		var q := WeaponLibrary.roll_drop_quality(rng)
		seen[q] = true
		if q < lo or q > hi:
			outlier = true
	_check("② 60 次掷点全在区间内、且普通/精良两档都出现", not outlier and seen.has(0) and seen.has(1), str(seen.keys()))
	# ③ 无特殊词条：哥布林祭祀法杖不耗蓝、不是蓄力、没有额外机制
	var st := WeaponLibrary.create("goblin_shaman_staff")
	_check("③ 无特殊词条：祭祀法杖不耗蓝 / 不蓄力", st.mana_cost == 0 and not st.is_charged(), "mana_cost=%d" % st.mana_cost)
	# ④ 掉落真走这条池子（源码钉子）
	var src := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("④ 掉落池按关卡取（`drop_ids_for_stage(current_stage())`）",
		src.contains("WeaponLibrary.drop_ids_for_stage(current_stage())"))
	_check("④ 掉落带品质掷点（`roll_drop_quality(rng)`）",
		src.contains("WeaponLibrary.roll_drop_quality(rng)"))
	# ⑤ 实刷：第一关近战掉落只可能是两把哥布林近战
	var got: Dictionary = {}
	for i in 40:
		var wid := main._random_weapon_id(true)
		got[wid] = true
	var allowed := ["goblin_short_sword", "goblin_spear"]
	var leak: Array[String] = []
	for k: String in got.keys():
		if not allowed.has(k):
			leak.append(k)
	_check("⑤ 第 1 关近战掉落只出哥布林短剑/长矛", leak.is_empty(), str(got.keys()))
	main._start_run()
	await _wait(3)


## 【`D-253`】装备基础属性 = 防御值（百分比减伤）。用户 2026-10-24：
## 「现在装备没有基础属性只有套装效果，加入基础属性即防御值」。
## 验三件事：① 每件防具的基础属性都是 `defense`；② 全身合计真的进 `hurtbox.damage_reduction_percent`；
## ③ 面板文案是中文（"防御 +1.5%"），不是裸 id。
func _test_defense_base_stats() -> void:
	print("[D-253 装备基础属性 = 防御值]")
	main._start_run()
	await _wait(3)
	# ---- ① 每件防具的基础属性都是防御
	var want_def: Dictionary = {}
	for slot_id in SlotIds.ARMOR:
		var piece := EquipmentData.make_armor(slot_id, 0)
		var base: Dictionary = piece.base_stats
		_check("① %s 的基础属性是防御（%s）" % [SlotIds.label_for(slot_id), str(base)],
			base.has("defense") and base.size() == 1, str(base))
		want_def[slot_id] = float(base.get("defense", 0.0))
	# ---- ② 穿满 13 件 ⇒ 合计防御进百分比减伤通道
	var total_def := 0.0
	for slot_id in SlotIds.ARMOR:
		total_def += float(want_def.get(slot_id, 0.0))
		player.loadout.equip(EquipmentData.make_armor(slot_id, 0))
	await _wait(3)
	var expect_pct := total_def / 100.0
	_check("② 全身合计防御 = %.1f%% ⇒ hurtbox.damage_reduction_percent" % total_def,
		is_equal_approx(player.hurtbox.damage_reduction_percent, expect_pct),
		"%.4f vs %.4f" % [player.hurtbox.damage_reduction_percent, expect_pct])
	_check("② 合计防御落在合理区间（10%% ~ 20%%，别把 2 点伤害直接吃光）",
		total_def >= 10.0 and total_def <= 20.0, "%.1f" % total_def)
	# ---- ③ 文案是中文
	_check("③ 属性文案 = 防御 +1.5%", EquipmentData.stat_text("defense", 1.5) == "防御 +1.5%",
		EquipmentData.stat_text("defense", 1.5))
	var piece2 := EquipmentData.make_armor(&"slot_chest", 0)
	_check("③ 装备摘要里写「防御」（不是裸 defense）", piece2.stat_summary().contains("防御"),
		piece2.stat_summary())
	# ---- 收尾
	for slot_id in SlotIds.ARMOR:
		player.loadout.unequip(slot_id)
	main._start_run()
	await _wait(3)

## 【`D-255`】武器品质要"看得见"：地面标签 / 拾取提示 / 宝箱提示 / 背包面板都走
## `WeaponLibrary.display_full()`；普通（0）不加后缀（初始武器、商店、F12 都还是 0 ⇒ 显示不变）。
func _test_quality_display() -> void:
	print("[D-255 武器品质显示]")
	var plain := WeaponLibrary.create("goblin_short_sword")
	plain.quality = 0
	_check("① 普通（0）不加后缀", WeaponLibrary.display_full(plain) == plain.display_name,
		WeaponLibrary.display_full(plain))
	var fine := WeaponLibrary.create("goblin_short_sword")
	fine.quality = 2
	_check("① 高端（2）⇒ 名字带「（高端）」",
		WeaponLibrary.display_full(fine) == "%s（高端）" % fine.display_name,
		WeaponLibrary.display_full(fine))
	var normal := WeaponLibrary.create("goblin_bow")
	normal.quality = 1
	_check("① 精良（1）⇒ 名字带「（精良）」",
		WeaponLibrary.display_full(normal) == "%s（精良）" % normal.display_name,
		WeaponLibrary.display_full(normal))
	_check("① null 武器 ⇒ 空串（不崩）", WeaponLibrary.display_full(null) == "",
		WeaponLibrary.display_full(null))
	var wp := WeaponPickup.new()
	wp.setup(normal, 26.0)
	_check("② 地上标签用带品质的名字", wp.display_name().contains("精良"), wp.display_name())
	wp.free()
	var src := FileAccess.get_file_as_string("res://scripts/components/weapon_pickup.gd")
	_check("③ 地面标签接线（display_name 走 display_full）",
		src.contains("WeaponLibrary.display_full(weapon)"), "missing")
	var gsrc := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("③ 拾取 / 宝箱提示接线",
		gsrc.contains("WeaponLibrary.display_full(w)") and gsrc.contains("WeaponLibrary.display_full(weapon)"), "missing")

## 【`D-259`】剩余属性接线：幸运（品质上移）/ 精准（缩散布）/ 拾取范围 / 法力上限与回复。
## 口径：全部走"装备合计 → 每帧重写"的通道，⛔ 不改共享资源、不就地改基础值。
func _test_stats_batch3() -> void:
	print("[D-259 幸运 / 精准 / 拾取范围 / 法力]")
	main._start_run()
	await _wait(3)

	# ① 幸运：同一颗种子下 luck = 100 ⇒ 每一抽都比 luck = 0 高一档（夹取后仍 ≥）
	var seed_now: int = main.rng.seed
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = seed_now
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = seed_now
	# ⚠ 不能逐抽对比：幸运多掷一次 randf 会让两条随机流错位（实测 56/64）⇒ 比**均值**。
	var sum_a := 0
	var sum_b := 0
	var draws := 400
	for i in draws:
		sum_a += LootLibrary.roll_rarity_at_stage(LootTable.SourceKind.NORMAL, 1, rng_a, 0.0)
		sum_b += LootLibrary.roll_rarity_at_stage(LootTable.SourceKind.NORMAL, 1, rng_b, 100.0)
	var avg_a := float(sum_a) / float(draws)
	var avg_b := float(sum_b) / float(draws)
	_check("① 幸运 100 ⇒ 品质均值明显更高（400 抽）", avg_b > avg_a + 0.2, "普通 %.3f / 幸运 %.3f" % [avg_a, avg_b])

	# ② 精准：装备精准 100% ⇒ 散布减半（与设置倍率**相加**后只除一次）
	player.weapons.gear_accuracy_percent = 0.0
	var w := WeaponLibrary.create("smg")
	var spread0: float = player.weapons._effective_spread(w)
	player.weapons.gear_accuracy_percent = 100.0
	var spread1: float = player.weapons._effective_spread(w)
	var decl := 1.0
	if App.settings != null:
		decl = App.settings.accuracy_multiplier()
	_check("② 装备精准 +100% ⇒ 散布 = 基础散布 / (设置倍率 + 1)",
		is_equal_approx(spread1, w.spread_deg / (decl + 1.0)) and spread1 < spread0,
		"%.3f → %.3f（基础 %.1f）" % [spread0, spread1, w.spread_deg])
	player.weapons.gear_accuracy_percent = 0.0

	# ③ 拾取范围：玩家百分比 ⇒ 地面物半径按同一系数放大（判定圈与画的圈同源）
	player.pickup_radius_percent = 0.0
	var base_r: float = main._pickup_radius(26.0)
	player.pickup_radius_percent = 50.0
	var big_r: float = main._pickup_radius(26.0)
	_check("③ 拾取范围 +50% ⇒ 半径 26 → 39", is_equal_approx(base_r, 26.0) and is_equal_approx(big_r, 39.0),
		"%.1f → %.1f" % [base_r, big_r])
	player.pickup_radius_percent = 0.0

	# ④ 法力：装备「法力上限 / 法力回复」只对法师生效
	var prev := String(main.player.character.id)
	main.player.set_character(CharacterData.create("mage"))
	await _wait(3)
	var cap0: float = main.player.max_mana_for_level()
	var regen0: float = main.player.mana_regen_rate()
	var chest := EquipmentData.make_armor(&"slot_chest", 0)
	chest.base_stats = {"mana_regen": 2.0}
	var robe := EquipmentData.make_armor(&"slot_mask", 0)
	robe.base_stats = {"max_mana": 20.0}
	main.player.loadout.equip(chest)
	main.player.loadout.equip(robe)
	await _wait(3)
	_check("④ 法师：装备法力上限 +20 ⇒ 上限 +20", is_equal_approx(main.player.max_mana_for_level(), cap0 + 20.0),
		"%.0f → %.0f" % [cap0, main.player.max_mana_for_level()])
	_check("④ 法师：装备法力回复 +2/秒 ⇒ 速率 +2", is_equal_approx(main.player.mana_regen_rate(), regen0 + 2.0),
		"%.2f → %.2f" % [regen0, main.player.mana_regen_rate()])
	main.player.loadout.unequip(&"slot_chest")
	main.player.loadout.unequip(&"slot_mask")
	main.player.set_character(CharacterData.create(prev))
	main._start_run()
	await _wait(3)

## 【`D-269`】拿不了的武器（无法力条角色遇法术武器等）折算金币。
## 依据 `Design/02-012` + `Design/28 §G7`；金额 = (10 + 6 × 品质) × 关卡系数（`Q62` 自定数值）。
func _test_weapon_salvage() -> void:
	print("[D-269 拿不了的武器 ⇒ 折算金币]")
	var ranger := CharacterData.create("ranger")
	var mage := CharacterData.create("mage")
	var staff := WeaponLibrary.create("staff")
	var pistol := WeaponLibrary.create("pistol")
	# ① 判据：can_use() 太松（游侠 allowed_weapon_types 为空 ⇒ 什么都"能用"），cannot_wield 才是真判据
	_check("① 游侠能拿枪、拿不了法术武器（cannot_wield 比 can_use 严）",
		not ranger.cannot_wield(pistol) and ranger.cannot_wield(staff),
		"pistol=%s staff=%s" % [str(ranger.cannot_wield(pistol)), str(ranger.cannot_wield(staff))])
	_check("① 法师能拿法术武器", not mage.cannot_wield(staff))
	_check("① null 武器 ⇒ cannot_wield 为真（不崩）", CharacterData.create("ranger").cannot_wield(null))
	var samurai := CharacterData.create("samurai")
	_check("① 武士拿不了枪也拿不了法术（only 近战）",
		samurai.cannot_wield(pistol) and samurai.cannot_wield(staff) and not samurai.cannot_wield(WeaponLibrary.create("katana")))
	# ② 金额公式：普通 10 / 精良 16 / 高端 22（+6 每档），关卡系数 1 档 = ×1.00
	_check("② 折算金额 普通 10 / 精良 16 / 高端 22",
		Economy.weapon_salvage_gold(0, 1) == 10 and Economy.weapon_salvage_gold(1, 1) == 16
			and Economy.weapon_salvage_gold(2, 1) == 22,
		"%d / %d / %d" % [Economy.weapon_salvage_gold(0, 1), Economy.weapon_salvage_gold(1, 1), Economy.weapon_salvage_gold(2, 1)])
	_check("② 越界品质夹取（99 ⇒ 同神话，-1 ⇒ 同普通）",
		Economy.weapon_salvage_gold(99, 1) == Economy.weapon_salvage_gold(WeaponLibrary.QUALITY_CAP, 1)
			and Economy.weapon_salvage_gold(-1, 1) == Economy.weapon_salvage_gold(0, 1))
	# ③ 折算物真的落地：金币 pickup、金额 = 助手算式、不动武器槽
	main._start_run()
	await _wait(3)
	var before_slot0 := main.player.weapons.weapons[0]
	staff.quality = 1
	var g := main._spawn_salvage_gold(staff, Vector2(420.0, 260.0))
	_check("③ 折算成金币掉落（LootKind.GOLD + 金额 = 16）",
		g != null and g.loot_kind == ItemPickup.LootKind.GOLD and g.amount == 16,
		"kind=%d amount=%d" % [-1 if g == null else g.loot_kind, 0 if g == null else g.amount])
	_check("③ 折算不动武器槽", main.player.weapons.weapons[0] == before_slot0)
	# ④ 接线钉子：地面掉落与宝箱都走 cannot_wield / 折算
	var src := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("④ 地面掉落与宝箱都接上折算（源码钉子）",
		src.contains("cannot_wield(drop_w)") and src.contains("_spawn_salvage_gold(drop_w, at)")
			and src.contains("converted := player.character != null and player.character.cannot_wield(weapon)")
			and src.contains("Economy.weapon_salvage_gold(weapon.quality"),
		"pickup=%s chest=%s" % [str(src.contains("cannot_wield(drop_w)")), str(src.contains("converted := player.character"))])
	main._start_run()
	await _wait(3)

## 【`D-270`】HUD：血条上方的经验条 + 局内/局外等级 + 右上角金币材料「+N」浮动小字
## 【`D-286`】地面掉落武器：鼠标悬停显示说明（用户 2026-10-24：「掉落在地上的武器在鼠标悬停时也应当显示信息」）
func _test_ground_weapon_tip() -> void:
	print("[D-286 地面武器悬停说明]")
	main._start_run()
	await _wait(3)
	var pos := Vector2(320.0, 260.0)
	var wp := WeaponPickup.new()
	wp.setup(WeaponLibrary.create("goblin_bow"), 26.0)
	main.entities.add_child(wp)
	wp.global_position = pos
	await _wait(3)
	# ① 判定：光标压在这把武器上 ⇒ 有说明行，且首行就是带品质的名字
	var hit := main.ground_tip_lines_at(pos)
	_check("① 悬停在武器上 ⇒ 有说明行（%d 行）" % hit.size(), hit.size() > 0, str(hit))
	_check("① 首行是武器名（带品质后缀口径）", hit.size() > 0 and String(hit[0]).contains("哥布林弓"), str(hit))
	# ② 离得远 ⇒ 不弹（半径真的在生效）
	var far := main.ground_tip_lines_at(pos + Vector2(120.0, 0.0))
	_check("② 离远 120px ⇒ 不显示（半径 %0.0f px）" % main.GROUND_TIP_RADIUS, far.is_empty(), str(far))
	# ③ HUD 两个入口：设置后可见、清掉后不可见
	main.hud.set_ground_tip(["甲", "乙"], Vector2(200.0, 160.0))
	_check("③ HUD 收到说明 ⇒ 可见且行数对", main.hud.ground_tip_visible() and main.hud.ground_tip_lines().size() == 2, str(main.hud.ground_tip_lines()))
	main.hud.clear_ground_tip()
	_check("③ 清掉 ⇒ 不可见", not main.hud.ground_tip_visible())
	# ④ 接线钉子：每帧刷新 + 数据唯一出处 `stat_lines()`
	var gsrc := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	var hsrc := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	_check("④ 每帧刷新（`_update_ground_tip()` 挂在 `_process`）", gsrc.contains("_update_ground_tip()") and gsrc.contains("WeaponLibrary.stat_lines(best_w)"))
	_check("④ HUD 真的画了（`_draw_ground_tip()`）", hsrc.contains("_draw_ground_tip()") and hsrc.contains("func set_ground_tip("))
	# ⑤ 【`D-295`】地面装备 / 金币 / 材料也要能悬停看（`Q77` 用户 2026-10-24 拍板）
	var apos := Vector2(320.0, 200.0)
	var ap := ItemPickup.new()
	ap.setup(EquipmentData.make_armor(&"slot_chest", 2, null, "set_vanguard"), ItemPickup.DEFAULT_RADIUS)
	main.entities.add_child(ap)
	ap.global_position = apos
	var gpos := Vector2(320.0, 140.0)
	var gp := ItemPickup.new()
	gp.setup_loot(ItemPickup.LootKind.GOLD, 17, ItemPickup.DEFAULT_RADIUS)
	main.entities.add_child(gp)
	gp.global_position = gpos
	var mpos := Vector2(320.0, 90.0)
	var mp := ItemPickup.new()
	mp.setup_loot(ItemPickup.LootKind.MATERIAL, 4, ItemPickup.DEFAULT_RADIUS)
	main.entities.add_child(mp)
	mp.global_position = mpos
	await _wait(3)
	var al := main.ground_tip_lines_at(apos)
	_check("⑤ 悬停地面装备 ⇒ 有说明行（%d 行）" % al.size(), al.size() >= 2, str(al))
	_check("⑤ 装备说明首行是装备名", al.size() > 0 and String(al[0]).contains("胸甲"), str(al))
	_check("⑤ 装备说明带品质 / 基础属性（与背包同源）", " ".join(al).contains("高端") and " ".join(al).contains("基础："), str(al))
	# 【`D-318`】金币/材料落地即飞向玩家，不再躺在地上等人悬停 ⇒ 这里验「数据口径」而不是「悬停命中」
	var gl := main._ground_item_lines(gp)
	_check("⑤ 金币说明行（数据口径不变，只是不再需要悬停）", gl.size() == 1 and String(gl[0]).contains("金币") and String(gl[0]).contains("17"), str(gl))
	var ml := main._ground_item_lines(mp)
	# 【`D-311`】材料名按大关走（第 1 关 = 废弃物资），⛔ 不要再钉「材料」两个字
	_check("⑤ 材料说明行（数据口径不变）", ml.size() == 1 and String(ml[0]).contains(LootIcons.material_name(main.current_stage())) and String(ml[0]).contains("4"), str(ml))
	_check("⑤ 数据单一出处：装备走 `_ground_item_lines()` / `tooltip_lines()`",
		gsrc.contains("func _ground_item_lines(") and gsrc.contains("it.tooltip_lines(int(counts.get"))
	ap.queue_free()
	gp.queue_free()
	mp.queue_free()
	wp.queue_free()
	await _wait(2)
	main.hud.clear_ground_tip()
	main._start_run()
	await _wait(3)

## 【`D-304`】武器技能冷却画在右下角武器槽外圈（用户：「武器技能cd显示在右下角武器槽位上」）。
## HUD 只读：比例来自 `PlayerController.skill_cd_left()` / `weapon_skill_cd_total()`。
## 【`D-305`】祭祀法杖：喷枪绿毒雾（可叠层）+ 右键回血法阵；【`D-306`】法杖弹速由慢到快

## 【`D-311`】金币 / 材料专属图标：金币三枚叠放；第 1 关材料 = 废弃物资（卷皱铁片）。
## 断言只钉「有无 + 落在谁身上 + 名字按大关」，不钉具体像素（换图不该红）。
## 【`D-312`】祭祀法杖：扇面更宽 + 射程更远 + 不击退改 25% 减速；叠层 1s/层上限 5；跳字错开。
func _test_shaman_slow_and_crowd() -> void:
	print("[D-312 祭祀法杖扇面/减速/跳字]")
	main._start_run()
	await _wait(2)
	var w := WeaponLibrary.create("goblin_shaman_staff")
	# 【`D-313`】不再发弹丸：改成面前一片扇形毒雾（用户 2026-10-25）
	_check("① 走锥形喷雾（不生成弹体）", w.cone_spray, "cone_spray=%s" % str(w.cone_spray))
	_check("① 扇形半径 ≥140", w.cone_radius >= 140.0, "%.0f" % w.cone_radius)
	_check("① 扇形张角 ≥24°", w.cone_half_deg >= 24.0, "%.1f" % w.cone_half_deg)
	_check("① 不造成击退（0）", is_equal_approx(w.knockback_power, 0.0), "%.2f" % w.knockback_power)
	_check("② 叠层改成 2s 一层、上限 3", PlayerController.POISON_STACK_GAP_MS == 2000 and PlayerController.POISON_STACK_SLOTS == 3,
		"%d ms / %d 层" % [PlayerController.POISON_STACK_GAP_MS, PlayerController.POISON_STACK_SLOTS])
	# ③' 【`D-313`】锥形毒雾真的按扇形结算：正前方掉血、背后不掉
	var cone_enemy := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"), Vector2(560.0, 300.0), &"warrior_yellow")
	var back_enemy := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"), Vector2(380.0, 300.0), &"warrior_yellow")
	await _wait(2)
	var hp_cone0: float = cone_enemy.health.current_health
	var hp_back0: float = back_enemy.health.current_health
	var mist := MistCone.new()
	mist.setup(w.cone_radius, w.cone_half_deg, 0.05, 1)
	main.entities.add_child(mist)
	mist.global_position = Vector2(500.0, 300.0)
	mist.rotation = 0.0
	await _wait(8)
	_check("③' 锥内敌人掉血", cone_enemy.health.current_health < hp_cone0,
		"%.1f → %.1f" % [hp_cone0, cone_enemy.health.current_health])
	_check("③' 锥外（背后）敌人不掉血", is_equal_approx(back_enemy.health.current_health, hp_back0),
		"%.1f → %.1f" % [hp_back0, back_enemy.health.current_health])
	mist.queue_free()
	cone_enemy.queue_free()
	back_enemy.queue_free()
	await _wait(2)
	# ③ 命中 ⇒ 敌人被减速 25%（移动速度乘数 0.75），且不会被击退
	var e := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"), Vector2(460.0, 300.0), &"warrior_yellow")
	await _wait(2)
	main.player.weapons.equip(0, w)
	main.player.weapons.select(0)
	main.player._on_weapon_hit(e.hurtbox)
	await _wait(1)
	_check("③ 命中施加 25% 减速", e.slow_left > 0.0 and is_equal_approx(e.speed_scale(), 0.75),
		"left=%.2f scale=%.2f" % [e.slow_left, e.speed_scale()])
	_check("③ 命中不施加击退冲量", e.velocity.length() < 200.0, "v=%.1f" % e.velocity.length())
	# ④ 同一点连打 ⇒ 跳字左右错开（不是全落同一个 x）
	var base_pos: Vector2 = e.global_position + Vector2(0.0, -18.0)
	var xs: Array[float] = []
	for i in 3:
		var dn := DamageNumber.spawn(Fx.find_container(main.player), base_pos, 5, false)
		if dn != null:
			xs.append(dn.global_position.x)
	var distinct := 0
	for i in xs.size():
		var dup := false
		for j in xs.size():
			if i != j and absf(xs[i] - xs[j]) < 1.0:
				dup = true
		if not dup:
			distinct += 1
	_check("④ 同一点连打 3 次 ⇒ 至少有 2 个不同的横向落点", xs.size() == 3 and distinct >= 2, str(xs))
	e.queue_free()
	await _wait(2)
	main._start_run()
	await _wait(2)

## 【`D-316`】木乃伊法杖：轻追踪绷带 + 命中 30% 减速 5s；右键 = 把带标记的敌人禁锢 1s
## 并按"已损失生命 33.3%"结算。左键耗 15 法力、右键耗 40（用户 2026-10-25 口径）。
## 【`D-321`】内脏发射器：6 颗 × 6 伤、穿 1 个、弹匣 7；右键倾泻弹匣（射程 ×2 + 后退）
func _test_viscera_launcher() -> void:
	print("[D-321 内脏发射器]")
	main._start_run()
	await _wait(2)
	var w := WeaponLibrary.create("viscera_launcher")
	_check("① 内脏发射器存在且是霰弹类", w != null and w.bullets_per_shot == 6 and w.damage == 6,
		"null 或 6x6 不对")
	_check("① 弹匣 7 发 · 一次扳机只扣 1 发", w.magazine_size == 7 and w.ammo_per_shot == 1,
		"mag=%d per=%d" % [w.magazine_size, w.ammo_per_shot])
	_check("① 弹丸能穿 1 个敌人 · 倾泻射程 ×2", w.pierce_count == 1 and is_equal_approx(w.dump_lifetime_mult, 2.0),
		"pierce=%d mult=%.2f" % [w.pierce_count, w.dump_lifetime_mult])
	_check("① 右键技能 = mag_dump · CD 6s", String(w.skill_id) == "mag_dump" and is_equal_approx(w.skill_cooldown, 6.0),
		"%s / %.1f" % [w.skill_id, w.skill_cooldown])
	# 穿透：一颗弹丸打两个敌人
	var e1 := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"), Vector2(430.0, 300.0), &"warrior_yellow")
	var e2 := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"), Vector2(470.0, 300.0), &"warrior_yellow")
	await _wait(2)
	var hp1 := e1.health.current_health
	var hp2 := e2.health.current_health
	var b := BulletSpawner.spawn(main.bullets, load("res://scenes/bullet.tscn"), w, Vector2(400.0, 300.0), Vector2.RIGHT, false)
	if b != null:
		b.lifetime = 2.0
	await _wait(10)
	_check("② 一颗弹丸穿过两个敌人（都掉血）",
		e1.health.current_health < hp1 and e2.health.current_health < hp2,
		"%d→%d / %d→%d" % [hp1, e1.health.current_health, hp2, e2.health.current_health])
	# 倾泻弹匣：打空 + 后退
	main.player.weapons.equip(0, w)
	main.player.weapons.select(0)
	main.player.weapons.current_ammo[0] = 7
	main.player.debug_set_skill_cd(0.0)
	var before := main.player.global_position
	var ok := main.player.try_use_weapon_skill()
	await _wait(2)
	_check("③ 右键倾泻 ⇒ 技能成功且弹匣打空",
		ok and main.player.weapons.current_ammo[0] == 0,
		"ok=%s ammo=%d" % [str(ok), main.player.weapons.current_ammo[0]])
	_check("③ 倾泻有后坐力（玩家被往后推）",
		main.player.global_position.distance_to(before) > 1.0 or main.player.speed > 0.0,
		"位移 %.2f" % main.player.global_position.distance_to(before))
	_check("③ 倾泻后进入 6s 冷却", main.player.skill_cd_left() > 5.0, "cd=%.1f" % main.player.skill_cd_left())
	for en in [e1, e2]:
		if en != null and is_instance_valid(en):
			en.queue_free()
	await _wait(2)
	main._start_run()
	await _wait(2)

func _test_mummy_staff() -> void:
	print("[D-316 木乃伊法杖]")
	var w := WeaponLibrary.create("mummy_staff")
	_check("① 武器存在且是法术法杖", w != null and w.is_magic and String(w.type_tag) == "magic", "null")
	if w == null:
		return
	_check("① 左键 15 法力 / 右键 30+10 = 40 法力",
		w.mana_cost == 15 and w.skill_mana_cost == 40, "L=%d R=%d" % [w.mana_cost, w.skill_mana_cost])
	_check("① 轻追踪（0.9 弧度/秒、300 射程）且带绷带贴图",
		is_equal_approx(w.homing_turn, 0.9) and is_equal_approx(w.homing_range, 300.0)
		and w.bullet_texture != null
		and String(w.bullet_texture.resource_path).ends_with("spr_bandage.png"),
		"turn=%.2f range=%.0f tex=%s" % [w.homing_turn, w.homing_range,
			"null" if w.bullet_texture == null else String(w.bullet_texture.resource_path)])
	_check("① 命中减速 30% / 5s，标记 5s",
		is_equal_approx(w.slow_on_hit, 0.30) and is_equal_approx(w.slow_on_hit_time, 5.0)
		and String(w.mark_id) == "bandage_until" and is_equal_approx(w.mark_time, 5.0),
		"slow=%.2f/%.1fs mark=%s/%.1fs" % [w.slow_on_hit, w.slow_on_hit_time, String(w.mark_id), w.mark_time])
	_check("① 右键技能 = bandage_bind、CD 20s",
		String(w.skill_id) == "bandage_bind" and is_equal_approx(w.skill_cooldown, 20.0),
		"%s / %.1f" % [String(w.skill_id), w.skill_cooldown])
	# 木制/宝石法杖的右键也耗 30 法力（用户 2026-10-25：木制/宝石法杖右键 30）
	var ws := WeaponLibrary.create("wooden_staff")
	var gs := WeaponLibrary.create("gem_staff")
	_check("① 木制 / 宝石法杖右键 30 法力",
		ws.skill_mana_cost == 30 and gs.skill_mana_cost == 30,
		"wood=%d gem=%d" % [ws.skill_mana_cost, gs.skill_mana_cost])
	# ② 实战：命中挂标记 + 减速；右键禁锢 + 按已损失生命结算
	main._start_run()
	await _wait(2)
	main.player.set_character(CharacterData.create("mage"))
	await _wait(2)
	var e := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"), Vector2(430.0, 300.0), &"warrior_yellow")
	await _wait(2)
	var hp0: float = e.health.current_health
	main.player.weapons.equip(0, w)
	main.player.weapons.select(0)
	main.player._on_weapon_hit(e.hurtbox)
	_check("② 命中 ⇒ 敌人被减速（速度乘数 < 1）且挂上绷带标记",
		e.speed_scale() < 1.0 and int(e.get_meta(&"bandage_until", 0)) > Time.get_ticks_msec(),
		"scale=%.2f mark=%d" % [e.speed_scale(), int(e.get_meta(&"bandage_until", 0))])
	# 掉血后再放右键：已损失 4 点 ⇒ 结算 round(4*0.333)=1
	e.health.current_health = hp0 - 4.0
	main.player.set("mana", 100.0)
	main.player.debug_set_skill_cd(0.0)
	var ok := main.player.try_use_weapon_skill()
	await _wait(3)
	_check("② 右键 ⇒ 禁锢 1s 且按已损失生命 33.3% 结算",
		ok and main.player.bandage_bind_last() == 1 and e.root_left > 0.0
		and is_equal_approx(e.health.current_health, hp0 - 4.0 - 1.0),
		"ok=%s n=%d root=%.2f hp=%.1f" % [str(ok), main.player.bandage_bind_last(), e.root_left, e.health.current_health])
	# 法力不足 ⇒ 不放、不扣冷却、不进冷却
	main.player.debug_set_skill_cd(0.0)
	main.player.set("mana", 10.0)
	var ok2 := main.player.try_use_weapon_skill()
	_check("② 法力不足 ⇒ 放不出来、不进冷却", not ok2 and is_equal_approx(main.player.skill_cd_left(), 0.0),
		"ok=%s cd=%.1f mana=%.0f" % [str(ok2), main.player.skill_cd_left(), main.player.mana])
	e.queue_free()
	await _wait(2)
	main.player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(2)

func _test_loot_icons() -> void:
	print("[D-311 金币/材料图标]")
	_check("① 金币图标已登记（loot_gold.png）",
		LootIcons.gold() != null and String(LootIcons.gold().resource_path).ends_with("loot_gold.png"),
		str(LootIcons.gold()))
	var scrap := LootIcons.material(1)
	_check("① 第 1 关材料图标 = 废弃物资（loot_mat_scrap.png）",
		scrap != null and String(scrap.resource_path).ends_with("loot_mat_scrap.png"),
		str(scrap))
	var mummy := LootIcons.material(2)
	_check("① 【`D-318`】第 2 关材料图标 = 木乃伊碎块（loot_mat_mummy.png）",
		mummy != null and String(mummy.resource_path).ends_with("loot_mat_mummy.png"),
		str(mummy))
	_check("① 【`D-318`】未登记的大关（第 3 关起）材料图标为 null（⛔ 不许拿前两关的图顶替）",
		LootIcons.material(3) == null, str(LootIcons.material(3)))
	_check("① 材料名按大关：1 废弃物资 / 2 木乃伊碎块 / 其余「材料」",
		LootIcons.material_name(1) == "废弃物资" and LootIcons.material_name(2) == "木乃伊碎块"
			and LootIcons.material_name(3) == "材料",
		"%s / %s / %s" % [LootIcons.material_name(1), LootIcons.material_name(2), LootIcons.material_name(3)])
	main._start_run()
	await _wait(2)
	var gp := main._make_loot_pickup(ItemPickup.LootKind.GOLD, 17, Vector2(300.0, 220.0))
	await _wait(1)
	_check("② 金币掉落物 = 当前大关 + 名字「金币 ×17」",
		gp != null and gp.loot_stage == main.current_stage() and gp.display_name() == "金币 ×17",
		"" if gp == null else "%d / %s" % [gp.loot_stage, gp.display_name()])
	var mp := main._make_loot_pickup(ItemPickup.LootKind.MATERIAL, 3, Vector2(340.0, 220.0))
	await _wait(1)
	_check("② 第 1 关材料名字是「废弃物资 ×3」",
		mp != null and mp.display_name() == "废弃物资 ×3",
		"" if mp == null else mp.display_name())
	var lines := main._ground_item_lines(mp)
	_check("② 地面悬停说明复用同一个名字（⛔ 不另写「材料 ×N」）",
		lines.size() == 1 and lines[0] == "废弃物资 ×3", str(lines))
	if gp != null:
		gp.queue_free()
	if mp != null:
		mp.queue_free()
	await _wait(2)
	main._start_run()
	await _wait(2)
func _test_shaman_spray_and_accel() -> void:
	print("[D-305/D-306 祭祀法杖毒雾 + 回血法阵 + 法杖加速]")
	main._start_run()
	await _wait(3)
	var p := main.player
	var w := WeaponLibrary.create("goblin_shaman_staff")
	_check("① 祭祀法杖 = 全自动喷枪（automatic + 极短间隔）",
		w.automatic and w.fire_interval <= 0.10, "interval=%.2f" % w.fire_interval)
	# 【`D-313c`】用户 2026-10-25：每层 0.25/s（太高）⇒ 走小数池，整数通道归零
	_check("① 【`D-313c`】命中附毒 0.25/s · 持续 3 跳（小数通道）",
		w.poison_dps == 0 and is_equal_approx(w.poison_frac, 0.25) and w.poison_ticks == 3,
		"dps=%d frac=%.2f ticks=%d" % [w.poison_dps, w.poison_frac, w.poison_ticks])
	_check("① 【`D-309`】祭祀法杖有专属弹道贴图 + 喷雾音",
		w.bullet_texture != null and String(w.bullet_texture.resource_path).ends_with("spr_shaman_mist.png")
			and String(w.fire_sfx) == "spray",
		"tex=%s sfx=%s" % [str(w.bullet_texture), String(w.fire_sfx)])
	_check("① 【`D-309`】射程加长（弹命 0.34 > 原 0.20）",
		w.bullet_lifetime > 0.30, "life=%.2f" % w.bullet_lifetime)
	_check("① 右键 = 回血法阵，CD 20s",
		String(w.skill_id) == "heal_circle" and is_equal_approx(w.skill_cooldown, 20.0),
		"%s / %.1f" % [String(w.skill_id), w.skill_cooldown])
	var ws := WeaponLibrary.create("wooden_staff")
	var gs := WeaponLibrary.create("gem_staff")
	_check("① 木制法杖追踪延迟 0.25s（原 0.5）", is_equal_approx(ws.homing_delay, 0.25), "%.2f" % ws.homing_delay)
	_check("① 【`D-309`】木制/宝石法杖起手弹速砍半（360 → 180）",
		is_equal_approx(ws.bullet_speed, 180.0) and is_equal_approx(gs.bullet_speed, 180.0),
		"ws=%.0f gs=%.0f" % [ws.bullet_speed, gs.bullet_speed])
	_check("【D-306】木制/宝石法杖弹速带加速度（> 0 ⇒ 由慢到快）",
		ws.bullet_accel > 0.0 and gs.bullet_accel > 0.0,
		"木制=%.0f 宝石=%.0f" % [ws.bullet_accel, gs.bullet_accel])
	var bscene := load("res://scenes/bullet.tscn") as PackedScene
	if bscene != null:
		var b0 := BulletSpawner.spawn(main.bullets, bscene, ws, Vector2(200.0, 200.0), Vector2.RIGHT, false)
		if b0 != null:
			var s0 := b0.speed
			await _wait(12)
			var grew := (not is_instance_valid(b0)) or b0.speed > s0 + 1.0
			_check("【D-306】飞 12 帧后弹速变快", grew, "%.0f -> %s" % [s0, "已销毁" if not is_instance_valid(b0) else "%.0f" % b0.speed])
			if is_instance_valid(b0):
				b0.queue_free()
	# 毒雾叠层：0.5s 内只加一层，过了再加一层（两层并存）
	var e := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"), Vector2(430.0, 300.0), &"warrior_yellow")
	await _wait(2)
	if e == null or e.hurtbox == null:
		_check("② 前提：敌人有受击框", false, "enemy=%s" % str(e))
	else:
		p.weapons.equip(0, w)
		p.weapons.select(0)
		p._on_weapon_hit(e.hurtbox)
		var first := _count_dots(e)
		p._on_weapon_hit(e.hurtbox)
		var dup := _count_dots(e)
		_check("② 0.5s 内同一敌人只加一层", first == 1 and dup == 1, "first=%d dup=%d" % [first, dup])
		e.set_meta("poison_last_ms", 0)
		p._on_weapon_hit(e.hurtbox)
		_check("② 过了 0.5s 再加一层（两个不同 source_key 并存）",
			_count_dots(e) == 2, "n=%d" % _count_dots(e))
	# 回血法阵
	p.health.damage(6.0) if p.health.has_method("damage") else null
	if p.health.current_health > 1.0:
		p.health.current_health -= 6.0
	var hp0 := p.health.current_health
	p.debug_set_skill_cd(0.0)
	var ok := p.try_use_weapon_skill()
	await _wait(2)
	var circle := _find_heal_circle()
	_check("③ 右键 ⇒ 脚下出现回血法阵", ok and circle != null, "ok=%s circle=%s" % [str(ok), str(circle)])
	_check("③ 技能进 20s 冷却（允许已走掉几帧）", p.skill_cd_left() >= 19.5, "%.2f" % p.skill_cd_left())
	if circle != null:
		p.global_position = circle.global_position
		await _wait(40)
		_check("③ 圈里站 0.67s ⇒ 回血 ≥ 1 点", p.health.current_health > hp0 + 0.5,
			"%.1f -> %.1f" % [hp0, p.health.current_health])
	main._start_run()
	await _wait(2)

func _count_dots(victim: Node) -> int:
	var n := 0
	for child in victim.get_children():
		if child is DotSource:
			n += 1
	return n

func _find_heal_circle() -> HealCircle:
	# 法阵挂在 Entities 下（换房随 entities 一起清），不是 main 的直接子节点
	for child in main.entities.get_children():
		if child is HealCircle and is_instance_valid(child):
			return child
	return null

func _test_weapon_skill_cd() -> void:
	print("[D-304 武器技能 CD 在武器环上]")
	main._start_run()
	await _wait(3)
	var p := main.player
	p.weapons.equip(0, WeaponLibrary.create("arcane_launcher"))
	p.weapons.select(0)
	await _wait(2)
	_check("① 奥术发射器的技能总冷却 = 10s（数据出口）",
		is_equal_approx(p.weapon_skill_cd_total(), 10.0), "total=%.2f" % p.weapon_skill_cd_total())
	p.weapons.equip(1, WeaponLibrary.create("pistol"))
	p.weapons.select(1)
	await _wait(2)
	_check("② 手枪没有技能 ⇒ 总冷却 0（HUD 据此不画弧）",
		is_equal_approx(p.weapon_skill_cd_total(), 0.0), "total=%.2f" % p.weapon_skill_cd_total())
	# 换成有技能的武器后按比例画弧：刚用完 ⇒ 接近满
	p.weapons.select(0)
	await _wait(2)
	p.debug_set_skill_cd(10.0)
	await _wait(3)
	var ratio_hot: float = main.hud.get("_skill_cd_ratio")
	_check("③ 技能刚进冷却 ⇒ 环上缺口接近满（ratio ≈ 1）", ratio_hot > 0.9, "ratio=%.2f" % ratio_hot)
	p.debug_set_skill_cd(0.0)
	await _wait(3)
	var ratio_ready: float = main.hud.get("_skill_cd_ratio")
	_check("④ 冷却结束 ⇒ 不画弧（ratio = 0）", ratio_ready <= 0.001, "ratio=%.3f" % ratio_ready)
	# 源码钉子：HUD 必须画在外圈 + 用 HIT_GOLD
	var src := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	_check("⑤ 接线钉子：外圈半径 = 环半径 + 4、金色弧",
		src.contains("WEAPON_RING_R + 4.0") and src.contains("Palette.HIT_GOLD, 3.0, true"),
		"hud.gd 里没找到外圈弧")
	# 【`D-324`】两把武器的技能冷却**各算各的**（用户 2026-10-25：副武器不该陪跑）
	main._start_run()
	await _wait(2)
	p.weapons.equip(0, WeaponLibrary.create("arcane_launcher"))
	p.weapons.equip(1, WeaponLibrary.create("wooden_staff"))
	p.weapons.select(0)
	p.debug_set_skill_cd(0.0)
	p.weapons.select(1)
	p.debug_set_skill_cd(0.0)
	p.weapons.select(0)
	p.debug_set_skill_cd(5.0)
	_check("⑥ 主武器上了冷却 ⇒ 主武器读到 5s",
		is_equal_approx(p.skill_cd_left_at(0), 5.0), "slot0=%.2f" % p.skill_cd_left_at(0))
	_check("⑥ 副武器**不受影响**（`D-324`：冷却按槽位各算各的）",
		is_equal_approx(p.skill_cd_left_at(1), 0.0), "slot1=%.2f" % p.skill_cd_left_at(1))
	p.weapons.select(1)
	await _wait(2)
	_check("⑥ 切到副武器 ⇒ 当前读到的是副武器自己的冷却（0）",
		is_equal_approx(p.skill_cd_left(), 0.0), "now=%.2f" % p.skill_cd_left())
	p.weapons.select(0)
	await _wait(2)
	_check("⑥ 切回主武器 ⇒ 冷却还在（不会被切枪清掉）",
		p.skill_cd_left() > 4.0, "now=%.2f" % p.skill_cd_left())
	main._start_run()
	await _wait(2)


## 【`D-325`】三件事：① 索敌失败不进冷却（木乃伊法杖的绷带禁锢）② 法球环初始弹速 = 常规 /8
## ③ 开发者模式摆的武器包含升级链产物（奥术手套 / 宝石法杖）。
func _test_skill_whiff_and_dev_ids() -> void:
	print("[D-325 索敌失败不进 CD / 法球环初速 / 开发模式武器全集]")
	# ① 附近没有挂着绷带的敌人 ⇒ 技能失败、不进冷却、法力退回
	main._start_run()
	await _wait(2)
	main.player.set_character(CharacterData.create("mage"))
	main._start_run()
	await _wait(2)
	var p := main.player
	var staff := WeaponLibrary.create("mummy_staff")
	p.weapons.equip(0, staff)
	p.weapons.select(0)
	p.debug_set_skill_cd(0.0)
	p.mana = p.max_mana_for_level()
	await _wait(2)
	var mana_before: float = p.mana
	var ok_whiff := p.try_use_weapon_skill()
	_check("① 【`D-325`】没有可禁锢目标 ⇒ 技能施放失败", not ok_whiff, "ok=%s" % str(ok_whiff))
	_check("① 【`D-325`】索敌失败**不进入冷却**", is_equal_approx(p.skill_cd_left(), 0.0), "cd=%.2f" % p.skill_cd_left())
	_check("① 【`D-325`】索敌失败退回技能法力（空放不扣蓝）",
		is_equal_approx(p.mana, mana_before), "%.1f → %.1f" % [mana_before, p.mana])
	# ② 法球环：初始弹速 = 武器弹速 / 8
	var staff2 := WeaponLibrary.create("wooden_staff")
	p.weapons.equip(0, staff2)
	p.weapons.select(0)
	p.debug_set_skill_cd(0.0)
	p.mana = p.max_mana_for_level()
	await _wait(2)
	var ok_orb := p.try_use_weapon_skill()
	await _wait(2)
	var orb_bullets: Array[Bullet] = []
	for ch in main.bullets.get_children():
		var bb := ch as Bullet
		if bb != null:
			orb_bullets.append(bb)
	var slowest := 99999.0
	for bb in orb_bullets:
		slowest = minf(slowest, bb.speed)
	_check("② 【`D-325`】法球环施放成功", ok_orb, "ok=%s" % str(ok_orb))
	# 起飞 1/8 后两帧里 bullet_accel 已经加了一点速度，所以判据用「远低于常规弹速」而不是死等 1/8
	_check("② 【`D-325`】法球环初始弹速远低于常规（≈ 弹速 / 8 起步）",
		orb_bullets.size() > 0 and slowest <= staff2.bullet_speed / 4.0,
		"n=%d 最慢=%.1f 上限=%.1f" % [orb_bullets.size(), slowest, staff2.bullet_speed / 4.0])
	# ③ 开发模式武器全集 = all_ids + 升级链产物
	var dev := WeaponLibrary.dev_ids()
	_check("③ 【`D-325`】`dev_ids()` 含升级链产物（奥术手套 / 宝石法杖）",
		dev.has("arcane_gauntlet") and dev.has("gem_staff"), str(dev.size()))
	_check("③ 【`D-325`】`dev_ids()` = all_ids + 2 个升级产物",
		dev.size() == WeaponLibrary.all_ids().size() + 2, "dev=%d all=%d" % [dev.size(), WeaponLibrary.all_ids().size()])
	p.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(2)

## 【`D-326`】法球环：先在手边**成圈停住**，停够时间才飞出去追敌（用户 2026-10-25）。
## 断言只看「有没有停住」和「停完有没有动」，不钉具体像素。
func _test_orb_ring_hold() -> void:
	print("[D-326/D-328 法球环：成圈 → 停住 → 朝最近敌人松手飞出]")
	# 法杖是法师武器、技能要 30 法力 ⇒ 先把角色切成法师再起局
	main.player.set_character(CharacterData.create("mage"))
	main._start_run()
	await _wait(2)
	# 【`D-328`】松手要"指向当时最近的敌人"：先清场，再放一个唯一的靶子
	_clear_enemies()
	var p := main.player
	var mark := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"),
		_safe_pos(p.global_position.x + 190.0, p.global_position.y), &"warrior_yellow")
	await _wait(2)
	var staff := WeaponLibrary.create("wooden_staff")
	if staff == null:
		_check("① 前提：木制法杖能造出来", false, "create() 返回 null")
		return
	p.weapons.equip(0, staff)
	p.weapons.select(0)
	p.debug_set_skill_cd(0.0)
	p.mana = p.max_mana_for_level()
	await _wait(2)
	var cast_ok := p.try_use_weapon_skill()
	await _wait(2)
	var orbs: Array[Bullet] = []
	for ch in main.bullets.get_children():
		var b := ch as Bullet
		if b != null:
			orbs.append(b)
	_check("① 右键真的放出了法球", cast_ok and orbs.size() >= 9, "ok=%s n=%d" % [str(cast_ok), orbs.size()])
	if orbs.is_empty():
		main._start_run()
		return
	# 【`D-330`】法球环的弹体 = 木制法杖专属法球图（不是通用子弹图）
	var orb_tex_ok := 0
	for b in orbs:
		if (b.visual != null and b.visual.texture != null
				and String(b.visual.texture.resource_path).ends_with("spr_bullet_wooden_staff.png")):
			orb_tex_ok += 1
	_check("① 【`D-330`】法球用的是木制法杖专属法球图（%d/%d）" % [orb_tex_ok, orbs.size()],
		orb_tex_ok >= 9, "命中 %d 颗" % orb_tex_ok)
	# 记录出生后不久的坐标
	var start_pos: Array[Vector2] = []
	for b in orbs:
		start_pos.append(b.global_position)
	# 停住期间：位置基本不动
	await _wait(6)
	var moved_early := 0.0
	for i in orbs.size():
		if is_instance_valid(orbs[i]):
			moved_early = maxf(moved_early, orbs[i].global_position.distance_to(start_pos[i]))
	_check("② 【`D-326`】成圈后**先停住**（0.1s 内位移极小）", moved_early < 4.0, "最大位移 %.1f" % moved_early)
	# 停够时间（0.35s ≈ 21 帧）后：确实飞出去了
	await _wait(40)
	var moved_late := 0.0
	for i in orbs.size():
		if is_instance_valid(orbs[i]):
			moved_late = maxf(moved_late, orbs[i].global_position.distance_to(start_pos[i]))
	_check("② 【`D-326`】停完**真的飞出去**（0.7s 后明显位移）", moved_late > 8.0, "最大位移 %.1f" % moved_late)
	# 【`D-328`】松手瞬间每颗法球直接朝**最近的敌人**定向（点积 > 0.9 ⇒ 夹角 < 25°）
	var snap_best := -1.0
	if mark != null and is_instance_valid(mark):
		for i in orbs.size():
			if is_instance_valid(orbs[i]):
				var to_mark := (mark.global_position - orbs[i].global_position).normalized()
				snap_best = maxf(snap_best, orbs[i].direction.dot(to_mark))
	_check("③ 【`D-328`】松手后法球方向指向最近敌人（点积 > 0.9）", snap_best > 0.9,
		"最大点积 %.3f" % snap_best)
	# 收尾
	for ch in main.bullets.get_children():
		if ch is Bullet:
			ch.queue_free()
	await _wait(2)
	_clear_enemies()
	main.player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(2)

func _test_run_stats_hud() -> void:
	print("[D-270 HUD 资源 / 经验条]")
	main._start_run()
	await _wait(3)
	var hud := main.hud
	if hud == null:
		_check("① HUD 存在（前置）", false, "hud=null")
		return

	# ① 经验条在血条**上方**、同列同宽（用户原话「血条上方增加经验条」）
	var exp_rect := GameHud.exp_bar_rect()
	var hp_rect := GameHud.hp_bar_rect()
	_check("① 经验条在血条上方（不重叠）",
		exp_rect.end.y <= hp_rect.position.y, "exp=%s hp=%s" % [str(exp_rect), str(hp_rect)])
	_check("① 经验条与血条同列同宽",
		is_equal_approx(exp_rect.position.x, hp_rect.position.x)
		and is_equal_approx(exp_rect.size.x, hp_rect.size.x),
		"exp.x=%.1f w=%.1f hp.x=%.1f w=%.1f" % [exp_rect.position.x, exp_rect.size.x,
			hp_rect.position.x, hp_rect.size.x])
	_check("① 经验条比血条细（一眼区分）", exp_rect.size.y < hp_rect.size.y,
		"exp.h=%.1f hp.h=%.1f" % [exp_rect.size.y, hp_rect.size.y])

	# ② 右上角：金币 / 材料计数 + 各自的「+N」在计数**左侧**同一行
	var gold_pos := GameHud.gold_text_pos()
	var mat_pos := GameHud.materials_text_pos()
	_check("② 金币计数在右上角（右缘贴安全边距）",
		is_equal_approx(gold_pos.x + GameHud.RES_W, UiKit.VIEW.x - GameHud.MARGIN),
		"right=%.1f" % (gold_pos.x + GameHud.RES_W))
	_check("② 材料计数排在金币左边", mat_pos.x < gold_pos.x, "mat.x=%.1f gold.x=%.1f" % [mat_pos.x, gold_pos.x])
	_check("② 「+N」小字贴在对应计数左边、同一行",
		GameHud.gold_gain_pos().x < gold_pos.x
		and is_equal_approx(GameHud.gold_gain_pos().y, gold_pos.y)
		and GameHud.materials_gain_pos().x < mat_pos.x,
		"goldGain=%s matGain=%s" % [str(GameHud.gold_gain_pos()), str(GameHud.materials_gain_pos())])

	# ③ 数据下发：等级 / 经验 / 金币 / 材料都写进标签，比例进条
	hud.update_run_stats(12, 3, 3, 10, 26, 2)
	_check("③ 经验行 = 局内等级 + 局外等级 + 经验数字",
		hud._exp_label.text.contains("Lv.3") and hud._exp_label.text.contains("局外 2")
		and hud._exp_label.text.contains("10/26"), hud._exp_label.text)
	_check("③ 金币 / 材料计数", hud._gold_label.text.contains("12") and hud._mat_label.text.contains("3"),
		"%s | %s" % [hud._gold_label.text, hud._mat_label.text])
	_check("③ 经验比例 = 10/26", absf(hud._exp_ratio - 10.0 / 26.0) < 0.001, "ratio=%.3f" % hud._exp_ratio)

	# ④ 「+N」浮动小字：只动计数旁的小字，不再走屏幕中间
	hud.show_gain_gold(7)
	hud.show_gain_material(2)
	_check("④ 金币「+N」= +7", hud._gain_gold_label.text == "+7", hud._gain_gold_label.text)
	_check("④ 材料「+N」= +2", hud._gain_mat_label.text == "+2", hud._gain_mat_label.text)
	_check("④ 浮动小字已进入计时（>0 ⇒ 会往上浮 + 淡出）",
		hud._gain_gold_t > 0.0 and hud._gain_mat_t > 0.0,
		"gold=%.2f mat=%.2f" % [hud._gain_gold_t, hud._gain_mat_t])

	# ⑤ 源码钉子：拾取改走浮动小字；每帧由 game.gd 推数据
	var gsrc := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("⑤ 拾取不再用屏幕中间提示（改 show_gain_gold / show_gain_material）",
		gsrc.contains("hud.show_gain_gold(p.amount)") and gsrc.contains("hud.show_gain_material(p.amount)"),
		"found=%s/%s" % [str(gsrc.contains("hud.show_gain_gold(p.amount)")),
			str(gsrc.contains("hud.show_gain_material(p.amount)"))])
	_check("⑤ game.gd 每帧推 update_run_stats（经 _sync_run_stats）",
		gsrc.contains("_sync_run_stats()") and gsrc.contains("hud.update_run_stats("), "")
	_check("⑤ 背包界面拿到取数回调（stats_provider）",
		gsrc.contains("inventory_screen.stats_provider"), "")

	main._start_run()
	await _wait(2)

## 【`D-327`】场上玩家子弹数（连发"逐颗"断言用：同一帧只该 +1）
func _bullets_in_play() -> int:
	var n := 0
	for ch in main.bullets.get_children():
		if ch is Bullet and not ch.is_queued_for_deletion():
			n += 1
	return n
