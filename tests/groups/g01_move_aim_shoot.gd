extends TestBase

## 【task-26】测试组 g01_move_aim_shoot —— 移动 / 八方向 / 瞄准 / 射击 / 近战基础
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g01_move_aim_shoot
## ```
## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。

const GROUP_ID := &"g01_move_aim_shoot"

## 【task-23 / `Design/21 §1.4`】把"秒"换成"物理帧数"（**多给 2 帧余量**）：
## 首发抬手后"要等几帧才可能出膛"的断言必须按 `attack_startup` 算出来，**不许写死帧数**
##（`D-114`④ 实测 headless 的物理步进不固定 ⇒ 写死帧数 = 造 flake）。
func _frames_for(seconds: float) -> int:
	return int(ceil(seconds / maxf(player.get_physics_process_delta_time(), 0.001))) + 2

## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）
func run_all() -> void:
	await _test_movement()
	await _test_diagonal_speed()
	await _test_auto_aim()
	await _test_aim_cone_rejection()
	await _test_shooting()
	await _test_bullet_hits_enemy()
	await _test_bullet_does_not_hit_shooter()
	await _test_bullet_stops_on_wall()
	await _test_melee_hit()
	await _test_melee_single_hit_regression()
	await _test_backstab_dagger()
	await _test_melee_deflects_bullets()
	await _test_melee_deflect_is_continuous()
	await _test_damage_numbers()
	await _test_weakspot_sniper()
	await _test_sniper_requires_stationary()
	await _test_bow_charge()

func _test_movement() -> void:
	print("[八向移动]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	var x0 := player.global_position.x
	Input.action_press("move_right")
	await _wait(30)
	Input.action_release("move_right")
	_check("按右键向右移动", player.global_position.x > x0 + 20.0,
		"位移=%.1f" % (player.global_position.x - x0))

	await _wait(25)
	_check("松开后速度归零", player.velocity.length() < 2.0, "速度=%.2f" % player.velocity.length())

	var y0 := player.global_position.y
	Input.action_press("move_up")
	await _wait(30)
	Input.action_release("move_up")
	_check("按上键向上移动", player.global_position.y < y0 - 20.0,
		"位移=%.1f" % (player.global_position.y - y0))
	await _wait(25)

## 俯视角最经典的 bug：对角线速度比直线快 √2 ≈ 41%

func _test_diagonal_speed() -> void:
	print("[对角线速度不超速]")
	_clear_enemies()
	# clearance 给足，保证加速到最高速之前不会撞上掩体 ——
	# 撞上之后 move_and_slide 会把速度清零（这是正确行为），测出来的就不是"移动速度"了
	await _place_player(Vector2(300.0, 300.0), 150.0)

	Input.action_press("move_right")
	await _wait(20)
	var straight := player.velocity.length()
	Input.action_release("move_right")
	await _wait(30)

	Input.action_press("move_right")
	Input.action_press("move_up")
	await _wait(20)
	var diagonal := player.velocity.length()
	Input.action_release("move_right")
	Input.action_release("move_up")
	await _wait(30)

	_check("对角线速度不超过直线速度的 2%",
		diagonal <= straight * 1.02,
		"直线=%.1f 斜向=%.1f（比值 %.3f）" % [straight, diagonal, diagonal / maxf(straight, 1.0)])
	_check("对角线确实在移动（不是被卡住）", diagonal > 50.0, "速度=%.1f" % diagonal)

# ================================================================ 瞄准

func _test_auto_aim() -> void:
	print("[自动瞄准辅助]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	await _wait(3)

	_check("没有敌人时瞄准 = 原始方向",
		player.aim_direction.dot(Vector2.RIGHT) > 0.999,
		"点积=%.4f" % player.aim_direction.dot(Vector2.RIGHT))

	# 目标偏 25 度（在 32 度锥角内）
	var enemy := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2.RIGHT.rotated(deg_to_rad(25.0)) * 110.0)
	enemy.require_line_of_sight = false
	enemy.set_physics_process(false)
	await _wait(3)

	var to_target := (enemy.global_position - player.global_position).normalized()
	var residual := absf(rad_to_deg(player.aim_direction.angle_to(to_target)))
	_check("锥角内的目标会被吸附（残差 < 原始夹角的一半）", residual < 12.5,
		"残差=%.1f 度（原始偏 25 度）" % residual)

	# 准星标记应该指向被锁定的目标
	_check("自动瞄准目标已锁定", player.auto_aim.target == enemy)

	enemy.queue_free()
	await _wait(3)


func _test_aim_cone_rejection() -> void:
	print("[自动瞄准的边界]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	await _wait(3)

	# 锥角外（80 度）
	var far_angle := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2.RIGHT.rotated(deg_to_rad(80.0)) * 110.0)
	far_angle.require_line_of_sight = false
	far_angle.set_physics_process(false)
	await _wait(3)
	_check("锥角外的目标不吸附",
		player.aim_direction.dot(Vector2.RIGHT) > 0.999,
		"点积=%.4f" % player.aim_direction.dot(Vector2.RIGHT))
	far_angle.queue_free()

	# 超出半径（400 > 200）
	var too_far := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2.RIGHT.rotated(deg_to_rad(15.0)) * 400.0)
	too_far.require_line_of_sight = false
	too_far.set_physics_process(false)
	await _wait(3)
	_check("超出辅助半径的目标不吸附",
		player.aim_direction.dot(Vector2.RIGHT) > 0.999,
		"点积=%.4f" % player.aim_direction.dot(Vector2.RIGHT))
	too_far.queue_free()
	await _wait(3)

# ================================================================ 射击

func _test_shooting() -> void:
	print("[射击]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	player.set_character(CharacterData.create("ranger"))   # 手枪：单发、damage 2
	await _wait(3)

	# ⚠【task-23 / `Design/21 §1.4`】**远程首发有 0.10 s 真前摇**（用户 2026-10-10 选 B 档）⇒
	# "按下就出膛"的旧口径**已作废**；断言必须分成两半：
	#   ⑧a **抬手期一帧都不许生成弹体**（负向 —— 否则"抬手"只是装饰）；
	#   ⑧b 抬手播完（`attack_startup`）之后才出膛。
	var startup := WeaponLibrary.create("pistol").attack_startup
	var before := bullets.get_child_count()
	Input.action_press("fire")
	# ⚠ 采样 3 帧，不能只看 `_wait(1)` 后那一瞬（`Input.action_press()` 从协程发出时可能要到下一两个
	# 物理帧才被 `is_action_just_pressed` 认到 —— 本工程既有用例也都等 ≥2 帧）。
	var windup_seen := false
	var leaked := 0
	for i in 3:
		if player.weapons.is_winding_up():
			windup_seen = true
			if bullets.get_child_count() != before:
				leaked += 1
		await _wait(1)
	_check("⭐§21§1.9⑧a **按下扳机 ⇒ 抬手开始，且这段采样里不得生成弹体**"
		+ "（见到抬手 = %s、子弹 %d → %d）"
		% [str(windup_seen), before, bullets.get_child_count()],
		windup_seen and leaked == 0 and bullets.get_child_count() == before,
		"winding=%s until=%.3f bullets=%d" % [str(player.weapons.is_winding_up()),
			player.weapons.time_until_shot(), bullets.get_child_count()])
	await _wait(_frames_for(startup))
	Input.action_release("fire")
	await _wait(2)
	var after := bullets.get_child_count()
	_check("左键射击生成子弹（⚠ **抬手 %.2f s 之后**才出膛；子弹数 %d → %d）"
		% [startup, before, after], after > before, "子弹数 %d -> %d" % [before, after])

	# 手枪 fire_interval = 0.20s：**冷却没走完时按下扳机必须被忽略（不排队）** —— 此刻距首次按下
	# 只有 ≈0.18 s（< 0.20），所以这一按应当什么都不发生。
	Input.action_press("fire")
	await _wait(2)
	Input.action_release("fire")
	var burst := bullets.get_child_count() - after
	_check("射速限制生效（冷却没走完 ⇒ 按下被忽略、不排队 ⇒ 这一按不出弹）",
		burst <= 0, "又多了 %d 发" % burst)
	# ⭐ 冷却走完之后**必须能打** —— 否则"被忽略"可能只是"永远打不出来"（单向断言会假绿）
	await _wait(20)
	Input.action_press("fire")
	await _wait(_frames_for(startup) + 3)
	Input.action_release("fire")
	await _wait(2)
	_check("⭐ 冷却走完 ⇒ 再按能出膛（证明上一条是「冷却闸门」而不是「打不出来」）",
		bullets.get_child_count() > after, "子弹数 %d" % bullets.get_child_count())
	await _wait(30)


func _test_bullet_hits_enemy() -> void:
	print("[子弹命中敌人]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	await _wait(3)

	# 位置必须相对玩家算：_place_player 可能会为了避开掩体而挪动 y
	var enemy := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2(130.0, 0.0))
	enemy.require_line_of_sight = false
	enemy.set_physics_process(false)     # 冻住，保证不会自己走出弹道
	var hp0 := enemy.health.current_health
	await _wait(3)

	Input.action_press("fire")
	await _wait(2)
	Input.action_release("fire")
	await _wait(30)

	_check("子弹命中敌人并造成伤害", enemy.health.current_health < hp0,
		"HP %d -> %d" % [hp0, enemy.health.current_health])

	enemy.queue_free()
	await _wait(3)


func _test_bullet_does_not_hit_shooter() -> void:
	print("[自己的子弹打不到自己]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	player.health.reset()
	var hp0 := player.health.current_health
	await _wait(3)

	Input.action_press("fire")
	await _wait(2)
	Input.action_release("fire")
	await _wait(30)

	_check("玩家不会被自己的子弹打中（碰撞层隔离）",
		player.health.current_health == hp0,
		"HP %d -> %d" % [hp0, player.health.current_health])


func _test_bullet_stops_on_wall() -> void:
	print("[子弹撞墙消失]")
	_clear_enemies()
	# 离墙要留够距离：玩家贴墙站的话，子弹一生成就已经嵌在墙里，
	# 第一帧就被销毁 —— 那是正确行为，但测不出"飞行途中撞墙"
	await _place_player(_safe_pos(170.0, 300.0))
	player.aim_override = Vector2.LEFT
	await _wait(3)

	Input.action_press("fire")
	# ⚠【task-23 / `Design/21 §1.4`】首发有 **0.10 s 抬手** ⇒ "按 2 帧就有子弹"的旧口径已废；
	# 这里**轮询等出膛**（不写死帧数）。
	var waited_shot := 0
	while bullets.get_child_count() == 0 and waited_shot < 30:
		waited_shot += 1
		await _wait(1)
	Input.action_release("fire")
	var mid := bullets.get_child_count()
	await _wait(25)
	var end := bullets.get_child_count()

	_check("开火（抬手 %.2f s ⇒ 第 %d 帧出膛）后子弹存在"
		% [WeaponLibrary.create("pistol").attack_startup, waited_shot],
		mid > 0, "子弹数=%d" % mid)
	_check("撞墙后子弹被销毁", end == 0, "子弹数=%d" % end)

# ================================================================ 近战

func _test_melee_hit() -> void:
	print("[近战命中]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	await _wait(3)

	var enemy := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2(35.0, 0.0))
	enemy.require_line_of_sight = false
	enemy.set_physics_process(false)
	# ⚠【task-12 修 flake】**血量必须给足**：`enemy_melee.tscn` 的 `max_health` 只有 **3**，
	# 而这一刀是 6（暴击 12）⇒ 敌人**当场死亡并 `queue_free()`**，25 帧后读 `enemy.health`
	# 就是在读**已释放对象** ⇒ 每次全量都在 stderr 打一条
	# `Invalid access to property or key 'health' on a base object of type 'previously freed'`
	#（基线起就有；它是**确定性**的，不是 flake，但同样会掩盖真错误）。
	# 与 `_test_melee_single_hit_regression()` 用同一条纪律：**先把血量给足再挥**。
	enemy.health.max_health = 200
	enemy.health.reset()
	var hp0 := enemy.health.current_health
	await _wait(3)

	Input.action_press("fire")
	await _wait(2)
	Input.action_release("fire")
	await _wait(25)

	_check("近战挥砍命中敌人", enemy.health.current_health < hp0,
		"HP %d -> %d" % [hp0, enemy.health.current_health])

	enemy.queue_free()
	await _wait(3)

## 回归测试：判定窗口曾经写成两个独立 if，窗口一关下一帧又打开，
## 导致一次挥砍在后摇期间逐帧重复结算（打出十几倍伤害）。

## 【背刺（`E61` / `Design/16:159` / `Design/05:590`）】
## 口径 = 攻击者位于敌人**背后 216° 扇形**内（半角 108°）⇒ 匕首近战 ×`BACKSTAB_MULT`（200%）。
## ⚠ 三条纪律：① 把暴击锁死（`crit_chance = 0`）否则倍率比不出来；② 敌人 `set_physics_process(false)`
## 之后手动定 `aim_pivot.rotation`（朝向真相），否则它每帧转向玩家、背刺永远成立/永远不成立；
## ③ 血量给足，别让敌人当场死掉（否则读的是已释放对象）。
func _test_backstab_dagger() -> void:
	print("[背刺（匕首 · 背后 216°）]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("ranger"))
	var dag := WeaponLibrary.create("dagger")
	dag.crit_chance = 0.0
	player.weapons.equip(0, dag)
	player.weapons.current_slot = 0
	player.aim_override = Vector2.RIGHT
	player.loadout.reset()
	player._apply_loadout_stats()
	await _wait(3)
	var enemy := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2(35.0, 0.0))
	enemy.require_line_of_sight = false
	enemy.set_physics_process(false)
	enemy.health.max_health = 400
	enemy.health.reset()
	enemy.aim_pivot.rotation = 0.0        # 敌人朝 +x ⇒ 玩家在它左边 = 正后方
	await _wait(3)

	# ① 几何口径（不依赖挥砍，先把判据钉死）
	var gp := enemy.global_position
	_check("① 正后方（背向量方向）⇒ 倍率 2.0",
		is_equal_approx(enemy.backstab_multiplier_from(gp + Vector2(-10.0, 0.0), 2.0), 2.0),
		str(enemy.backstab_multiplier_from(gp + Vector2(-10.0, 0.0), 2.0)))
	_check("① 正前方 ⇒ 倍率 1.0",
		is_equal_approx(enemy.backstab_multiplier_from(gp + Vector2(10.0, 0.0), 2.0), 1.0),
		str(enemy.backstab_multiplier_from(gp + Vector2(10.0, 0.0), 2.0)))
	var inside := gp + Vector2.from_angle(PI - deg_to_rad(107.0)) * 10.0
	var outside := gp + Vector2.from_angle(PI - deg_to_rad(109.0)) * 10.0
	_check("① 216° 内边界（离背向量 107°）⇒ 仍算背刺",
		is_equal_approx(enemy.backstab_multiplier_from(inside, 2.0), 2.0),
		str(enemy.backstab_multiplier_from(inside, 2.0)))
	_check("① 216° 外边界（离背向量 109°）⇒ 不算背刺",
		is_equal_approx(enemy.backstab_multiplier_from(outside, 2.0), 1.0),
		str(enemy.backstab_multiplier_from(outside, 2.0)))
	_check("① 负向：`backstab_vulnerable = false` 的敌人（多眼/无背面）不吃背刺",
		(func() -> bool:
			var keep := enemy.backstab_vulnerable
			enemy.backstab_vulnerable = false
			var got := is_equal_approx(enemy.backstab_multiplier_from(gp + Vector2(-10.0, 0.0), 2.0), 1.0)
			enemy.backstab_vulnerable = keep
			return got).call())

	# ② 实打：背后一刀 = 2 × 基础伤害
	var base := player.melee_damage_of(dag)
	var hp0 := enemy.health.current_health
	Input.action_press("fire")
	await _wait(2)
	Input.action_release("fire")
	await _wait(25)
	var back_dmg := hp0 - enemy.health.current_health
	_check("② 从背后砍 ⇒ 掉血 = 2 × 基础伤害（%d → 实得 %d）" % [base * 2, back_dmg],
		back_dmg == base * 2 and base > 0, "基础=%d 实得=%d" % [base, back_dmg])

	# ③ 正面一刀 = 基础伤害（同一把刀、同一个敌人，只换站位）
	enemy.aim_pivot.rotation = 0.0
	player.global_position = enemy.global_position + Vector2(30.0, 0.0)
	player.velocity = Vector2.ZERO
	player.state = PlayerController.State.MOVE
	player.aim_override = Vector2.LEFT
	await _wait(8)
	var hp1 := enemy.health.current_health
	Input.action_press("fire")
	await _wait(2)
	Input.action_release("fire")
	await _wait(25)
	var front_dmg := hp1 - enemy.health.current_health
	_check("③ 从正面砍 ⇒ 掉血 = 基础伤害（%d → 实得 %d）" % [base, front_dmg],
		front_dmg == base, "基础=%d 实得=%d" % [base, front_dmg])

	enemy.queue_free()
	await _wait(3)

func _test_melee_single_hit_regression() -> void:
	print("[单次挥砍只结算一次（回归）]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	player.set_character(CharacterData.create("ranger"))
	# ⚠⭐【task-12 · flake 真因】**这把刀必须关掉暴击**再挥。
	# 刀（`katana`）自 `task-51` 起 `crit_chance = 0.15`、`crit_multiplier = 2.0`
	# ⇒ **单次命中**就会在 15% 的局数里打出 `6 × 2 = 12`，而本用例断言的是 `dealt == 6`
	# ⇒ 大约每 6~7 次全量红 1 次（`review` 独立复现 3 次红 1 次，我这边 6 次全量里也红 1 次）。
	# **这不是"结算两次"**，是"这一下暴击了"；把暴击关掉，`dealt == 6` 才是**确定性**的契约。
	# 暴击本身由 `_test_crit_chance_wiring()` 单独覆盖（含判定边界），这里不重复也不必牺牲。
	var katana := WeaponLibrary.create("katana")
	katana.crit_chance = 0.0
	player.weapons.equip(0, katana)
	player.weapons.current_slot = 0
	await _wait(3)

	var enemy := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2(35.0, 0.0))
	enemy.require_line_of_sight = false
	enemy.set_physics_process(false)
	enemy.health.max_health = 200
	enemy.health.reset()
	await _wait(3)

	Input.action_press("fire")
	await _wait(2)
	Input.action_release("fire")
	await _wait(30)

	# 【task-39 迁移】刀 damage 由 4 → **6**（`Design/16` + 用户裁定），游侠 melee_damage_multiplier = 1.0
	var dealt := 200 - enemy.health.current_health
	_check("一次挥砍恰好结算一次（伤害 = 武器伤害 6；**本用例已关暴击**，见 `crit_chance = 0.0`）",
		dealt == 6, "实际伤害=%d" % dealt)

	# ⭐【task-12】**真因钉住**：同一条链路，把暴击率设成 **1.0**（必暴）⇒ 同一刀必须打出 `6 × 2 = 12`。
	# 这条断言有三个作用：① 把"12"这个数字**写进测试**（下次它再出现，一眼能看出是暴击而不是双结算）；
	# ② 证明"本用例关掉暴击"这件事**真的生效**（否则上面那条会随机红）；
	# ③ 反向守住"双结算"：真结算两次时，关暴击那一条会是 `12 ≠ 6` ⇒ 仍然红（见改坏实验）。
	var katana_crit := WeaponLibrary.create("katana")
	katana_crit.crit_chance = 1.0
	player.weapons.equip(0, katana_crit)
	player.weapons.current_slot = 0
	player.weapons.reset()          # 清掉上一刀的 `fire_interval` 冷却 ⇒ 下一次 fire 立刻起手（否则要等 0.34s）
	await _wait(3)
	if enemy != null and is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
		enemy.health.reset()
		var before_crit := enemy.health.current_health
		Input.action_press("fire")
		await _wait(2)
		Input.action_release("fire")
		await _wait(45)
		var dealt_crit := before_crit - enemy.health.current_health
		_check("⭐[task-12] **必暴（`crit_chance = 1.0`）⇒ 同一刀打出 `6 × 2 = 12`**"
			+ "—— 这就是那个 flake 的真因（**不是**结算两次）",
			dealt_crit == 12, "必暴实际伤害=%d" % dealt_crit)

	enemy.queue_free()
	await _wait(3)


func _test_melee_deflects_bullets() -> void:
	print("[武士特质：近战消弹幕]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	await _wait(3)

	var enemy_weapon := WeaponData.new()
	enemy_weapon.damage = 2
	# 速度压到极低、存活时间拉长：让这颗子弹在测试期间"停"在玩家身边，
	# 这样才能确定它到底是被挥砍消掉的、还是自己到期消失的
	enemy_weapon.bullet_speed = 20.0
	enemy_weapon.bullet_lifetime = 3.0

	# --- 游侠：不应该消弹幕 ---
	# 生成位置要放在**玩家受击框之外**（判定是半径 22 的圆，圆心在节点原点；A1 前是 14），
	# 否则敌方子弹会立刻打中玩家被消耗掉，测出来的就不是"消弹幕"了。
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	await _wait(2)
	var b1 := BulletSpawner.spawn(bullets, BULLET_SCENE, enemy_weapon,
		player.global_position + Vector2(58.0, 0.0), Vector2.RIGHT, true)
	await _wait(2)
	Input.action_press("fire")
	await _wait(2)
	Input.action_release("fire")
	await _wait(3)
	_check("游侠没有消弹幕特质，子弹仍在", is_instance_valid(b1), "子弹已被销毁")
	if is_instance_valid(b1):
		b1.queue_free()
	await _wait(30)

	# --- 武士：应该消掉 ---
	# ⚠【task-23 / `Design/21 §1.3`】**近战抬手已按"可读档"抬到 `attack_startup = 0.10 s`**
	# （`katana` 由 0.05 → 0.10，总时长仍 0.33 不变）⇒ "按 2 帧就进判定帧"的旧等待已不够。
	# 这里**轮询等判定帧打开**（而不是写死帧数）：既不受抬手改值影响，也不受物理步进漂移影响。
	player.set_character(CharacterData.create("samurai"))
	await _wait(2)
	var b2 := BulletSpawner.spawn(bullets, BULLET_SCENE, enemy_weapon,
		player.global_position + Vector2(58.0, 0.0), Vector2.RIGHT, true)
	await _wait(2)
	Input.action_press("fire")
	var waited_katana := 0
	while not player.weapons.active_frame() and waited_katana < 20:
		waited_katana += 1
		await _wait(1)
	Input.action_release("fire")
	await _wait(3)
	_check("武士近战挥砍会消掉范围内的敌方子弹（等了 %d 帧进判定帧，抬手 %.2f s）"
		% [waited_katana, WeaponLibrary.create("katana").attack_startup],
		not is_instance_valid(b2), "子弹仍然存在")

	await _wait(30)

## 回归：消弹幕必须在**整个判定帧**内持续生效。
##
## 【抓的是什么 bug】曾经的写法把 `_deflect_enemy_bullets()` 放在
## "判定帧刚打开"的那个分支里，只有那一帧会采样；判定帧持续 0.11s（约 7 帧）
## 却不再检查。子弹 285px/s，要在那一帧恰好落进 68px 圆里 —— 实战中几乎打不中，
## 玩起来就像"消弹幕根本没做"。
##
## 上一条测试没抓住，是因为它**先放子弹再挥刀**：子弹恰好在开窗那一帧就在范围内。
## 这条反过来 —— **先挥刀，等判定帧开了，再把子弹送进范围**。

func _test_melee_deflect_is_continuous() -> void:
	print("[回归：消弹幕在判定帧内持续生效]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT

	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	await _wait(3)

	var enemy_weapon := WeaponData.new()
	enemy_weapon.damage = 2
	enemy_weapon.bullet_speed = 20.0
	enemy_weapon.bullet_lifetime = 3.0

	# 先挥刀
	Input.action_press("fire")
	await _wait(1)
	Input.action_release("fire")
	# ⚠【task-23 / `Design/21 §1.3`】`katana` 抬手已按"可读档"抬到 **0.10 s**（≈6~7 帧），
	# 旧注释里的"前摇 0.05 s ≈ 3 帧"已过期 ⇒ **轮询等判定帧打开**（不写死帧数 ⇒ 不受改值/步进漂移影响）。
	var waited_open := 0
	while not player.weapons.active_frame() and waited_open < 20:
		waited_open += 1
		await _wait(1)
	_check("前提成立：已进入判定帧", player.weapons.active_frame(), "当前不在判定帧")

	# 判定帧**已经打开之后**才把子弹送进范围
	var b := BulletSpawner.spawn(bullets, BULLET_SCENE, enemy_weapon,
		player.global_position + Vector2(50.0, 0.0), Vector2.RIGHT, true)
	await _wait(3)

	_check("判定帧中途进入范围的子弹也会被削掉",
		not is_instance_valid(b) or b.is_queued_for_deletion(), "子弹仍然存在")

	if is_instance_valid(b):
		b.queue_free()
	await _wait(40)

# ================================================================ 伤害数字
## 【`Design/12:239` / `Design/01:54`】打中敌人要冒数字；玩家挨打要冒**红**数字。
func _test_damage_numbers() -> void:
	print("[浮动伤害数字]")
	_clear_enemies()
	DamageNumber.reset_stats()
	await _place_player(Vector2(260.0, 300.0))
	player.aim_override = Vector2.RIGHT
	player.set_character(CharacterData.create("ranger"))
	var gun := WeaponLibrary.create("pistol")
	gun.crit_chance = 0.0                 # 锁死暴击 ⇒ 断言"数字等于基础伤害"
	player.weapons.equip(0, gun)
	player.weapons.current_slot = 0
	await _wait(3)

	var enemy := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2(120.0, 0.0))
	enemy.require_line_of_sight = false
	enemy.set_physics_process(false)
	enemy.health.max_health = 200
	enemy.health.reset()
	await _wait(3)

	var before := DamageNumber.total_shown()
	Input.action_press("fire")
	await _wait(_frames_for(gun.attack_startup) + 24)
	Input.action_release("fire")
	await _wait(4)
	_check("打中敌人 ⇒ 冒出伤害数字（%d → %d）"
		% [before, DamageNumber.total_shown()], DamageNumber.total_shown() > before,
		"total=%d" % DamageNumber.total_shown())
	_check("数字 = 本次伤害（手枪 2 点、无暴击 ⇒ 2）", DamageNumber.last_amount() == 2,
		"last=%d" % DamageNumber.last_amount())
	_check("非暴击 ⇒ `last_is_crit() == false`", not DamageNumber.last_is_crit(),
		str(DamageNumber.last_is_crit()))

	# 玩家挨打：数字照旧冒，但颜色是红色分支（`last_is_crit` 恒 false）
	var before_player := DamageNumber.total_shown()
	player.hurtbox.apply_damage(3, player.global_position + Vector2(20.0, 0.0), false, 1.0,
		DamageKind.Kind.MELEE)
	await _wait(3)
	_check("玩家挨打 ⇒ 也冒数字（%d → %d）" % [before_player, DamageNumber.total_shown()],
		DamageNumber.total_shown() > before_player, "total=%d" % DamageNumber.total_shown())
	await _wait(40)

# ================================================================ 狙击枪「不能移动中射击」
## 【`Design/16:161`】站定才打得出；移动中扣扳机 ⇒ 被忽略且**不消耗冷却**（站定后立刻能打）。
func _test_sniper_requires_stationary() -> void:
	print("[狙击枪：按住开火 ⇒ 禁止移动]")
	_clear_enemies()
	await _place_player(Vector2(240.0, 300.0))
	player.aim_override = Vector2.RIGHT
	player.set_character(CharacterData.create("ranger"))
	var sniper := WeaponLibrary.create("sniper")
	sniper.crit_chance = 0.0
	player.weapons.equip(0, sniper)
	player.weapons.current_slot = 0
	await _wait(6)
	_check("前提：狙击枪 `requires_stationary == true`", sniper.requires_stationary,
		"requires_stationary=false")

	# ① 按住开火 + 按住移动 ⇒ **人不动**（速度被 friction 收零），但枪照样打出去
	var start := player.global_position
	var shots_before := bullets.get_child_count()
	Input.action_press("fire")
	Input.action_press("move_right")
	await _wait(_frames_for(sniper.attack_startup) + 14)
	_check("⭐ 按住开火 ⇒ `movement_locked()` 为真", player.movement_locked(), "locked=false")
	_check("⭐ 按住开火 + 按方向键 ⇒ 速度被钉住（%.1f px/s ≤ %.1f）"
		% [player.velocity.length(), 12.0], player.velocity.length() <= 12.0,
		"velocity=%.1f" % player.velocity.length())
	var drifted := player.global_position.distance_to(start)
	_check("⭐ 按住开火 + 按方向键 ⇒ 位移可忽略（%.1f px）" % drifted, drifted <= 24.0,
		"位移 %.1f px" % drifted)
	_check("⭐ 但**照样打得出去**（%d → %d）" % [shots_before, bullets.get_child_count()],
		bullets.get_child_count() > shots_before, "子弹数 %d" % bullets.get_child_count())

	# ② 松开开火（移动键仍按着）⇒ 立刻恢复移动
	Input.action_release("fire")
	await _wait(14)
	_check("⭐ 松开开火 ⇒ `movement_locked()` 为假", not player.movement_locked(), "locked=true")
	_check("⭐ 松开开火 ⇒ 立刻能走（速度 %.1f px/s > 20）" % player.velocity.length(),
		player.velocity.length() > 20.0, "velocity=%.1f" % player.velocity.length())
	Input.action_release("move_right")
	await _wait(40)

## ================================================================ 弱点系统（D-183）
## 【口径】`Design/16:162` + `Design/05:569/608`：命中**头/胸** ⇒ ×3（"+200%"），可与暴击叠乘
## （`Design/16:27` 的 ×2 × ×3 = ×6）。**吃不吃弱点由武器声明**（`WeaponData.weakspot_multiplier`，
## 当前只有狙击 = 3.0）；敌人只回答"这一点是不是头/胸"（`EnemyBase.weakspot_hit()`）。
func _test_weakspot_sniper() -> void:
	print("[弱点系统：狙击打头 ×3]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	await _wait(3)

	# ---------------------------------------------------------- ① 几何
	var enemy := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2(130.0, 0.0))
	enemy.require_line_of_sight = false
	enemy.set_physics_process(false)
	enemy.aim_pivot.rotation = PI            # 面朝玩家（-x）⇒ 头圆在敌人左侧 = 朝玩家那侧
	await _wait(3)
	var ep := enemy.global_position
	var head_pt := enemy.weakspot_head_center()
	var back_pt := ep * 2.0 - head_pt        # 以敌人中心镜像 ⇒ 正后方同距离
	_check("⭐ 几何：命中点在敌人**正前方**头圆内 ⇒ 是弱点",
		enemy.weakspot_hit(head_pt), "head=%s r=%.1f" % [str(head_pt), enemy._weakspot_radius()])
	_check("⭐ 几何：命中点在敌人**背后**同距离 ⇒ 不是弱点",
		not enemy.weakspot_hit(back_pt), "背后也被判成弱点")
	_check("⭐ 几何：命中点离身体 40px ⇒ 不是弱点",
		not enemy.weakspot_hit(ep + Vector2(0.0, 40.0)), "40px 外也算弱点")

	# ⚠ 用 `damaged` 信号记账，别用 `current_health` 差值：狙击 ×3 = 78 点会**一发打死**木桩，
	#   读 HP 时会撞上 `previously freed`（实测踩坑）。同时把血量拉高，保证两次都能读到。
	var hits: Array[int] = []
	enemy.health.damaged.connect(
		func(amount: int, _pos: Vector2, _crit: bool, _kb: float) -> void: hits.append(amount))
	enemy.health.raise_max(400)
	enemy.health.reset()

	# ---------------------------------------------------------- ② 狙击端到端
	var sniper := WeaponLibrary.create("sniper")
	sniper.crit_chance = 0.0
	_check("前提：狙击 `weakspot_multiplier` = 3.0", is_equal_approx(sniper.weakspot_multiplier, 3.0),
		"mult=%.2f" % sniper.weakspot_multiplier)
	var base := sniper.damage
	player.weapons.equip(0, sniper)
	player.weapons.current_slot = 0
	hits.clear()
	DamageNumber.reset_stats()
	Input.action_press("fire")
	await _wait(_frames_for(sniper.attack_startup) + 4)
	Input.action_release("fire")
	await _wait(36)
	_check("⭐ 狙击正面命中 ⇒ 伤害 = %d × 3 = %d（实得 %s）" % [base, base * 3, str(hits)],
		hits.size() == 1 and hits[0] == base * 3, "hits=%s" % str(hits))
	_check("⭐【`D-290`】暴击数字用橙色（`Palette.HIT_ORANGE`）", DamageNumber.COLOR_CRIT == Palette.HIT_ORANGE,
		str(DamageNumber.COLOR_CRIT))
	_check("⭐【`D-290`】暴击数字明显更大（%d vs 普通 %d）" % [DamageNumber.FONT_SIZE_CRIT, DamageNumber.FONT_SIZE],
		DamageNumber.FONT_SIZE_CRIT >= DamageNumber.FONT_SIZE + 6,
		"%d vs %d" % [DamageNumber.FONT_SIZE_CRIT, DamageNumber.FONT_SIZE])
	_check("⭐ 弱点命中按暴击表现（橙色 + 大号字）",
		DamageNumber.total_shown() == 1 and DamageNumber.last_is_crit()
			and DamageNumber.last_amount() == base * 3,
		"shown=%d last=%d crit=%s" % [DamageNumber.total_shown(), DamageNumber.last_amount(),
			str(DamageNumber.last_is_crit())])

	# ---------------------------------------------------------- ③ 非弱点武器不吃
	var pistol := WeaponLibrary.create("pistol")
	pistol.crit_chance = 0.0
	_check("前提：手枪 `weakspot_multiplier` = 1.0",
		is_equal_approx(pistol.weakspot_multiplier, 1.0), "mult=%.2f" % pistol.weakspot_multiplier)
	player.weapons.equip(0, pistol)
	player.weapons.current_slot = 0
	hits.clear()
	DamageNumber.reset_stats()
	await _wait(4)
	Input.action_press("fire")
	await _wait(_frames_for(pistol.attack_startup) + 4)
	Input.action_release("fire")
	await _wait(36)
	_check("⭐ 手枪命中同一点 ⇒ 只有基础伤害 %d（实得 %s）" % [pistol.damage, str(hits)],
		hits.size() == 1 and hits[0] == pistol.damage, "hits=%s" % str(hits))
	_check("⭐ 非弱点命中不按暴击表现",
		DamageNumber.total_shown() == 1 and not DamageNumber.last_is_crit(),
		"shown=%d crit=%s" % [DamageNumber.total_shown(), str(DamageNumber.last_is_crit())])

	# ---------------------------------------------------------- ④ 与暴击**叠乘**（不重复乘）
	# `Design/16:27`：0.25 暴击 × 弱点 +200% ⇒ 最高 **×6**。这里把暴击钉成必然命中再验一次：
	# 26 × 3（弱点）× 2（暴击）= 156。⛔ 若弱点被乘两遍会是 468，这条能抓住。
	var sniper_crit := WeaponLibrary.create("sniper")
	sniper_crit.crit_chance = 1.0
	player.weapons.equip(0, sniper_crit)
	player.weapons.current_slot = 0
	hits.clear()
	await _wait(4)
	Input.action_press("fire")
	await _wait(_frames_for(sniper_crit.attack_startup) + 4)
	Input.action_release("fire")
	await _wait(36)
	_check("⭐ 弱点 × 暴击 ⇒ %d × 3 × 2 = %d（实得 %s，⛔ 不许是 ×9 的 %d）"
		% [base, base * 6, str(hits), base * 9],
		hits.size() == 1 and hits[0] == base * 6, "hits=%s" % str(hits))

	enemy.queue_free()
	await _wait(3)


## ================================================================ 弓蓄力（D-184）
## 【口径】`Design/16:106 / 160`：弓 = **蓄力 0.65s**、轻射 3 点、蓄满 8 点、总周期 0.70s；
## 按住开火蓄力、**松开出箭**，伤害按蓄力比例**二次**插值（`WeaponData.damage_for_charge()` 里的 `t = t * t`）。
## 【为什么这批断言必须成对】"能蓄力"最容易假绿：只看"蓄满 8 点"的话，
## 一个"按下就按 8 点打出来"的实现也能过 ⇒ 必须同时验**轻射只有 3**、**中途介于两者之间**、
## 以及**蓄力期间一帧都没有弹体提前出膛**。
func _test_bow_charge() -> void:
	print("[弓蓄力：按住蓄力、松开出箭]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT
	player.set_character(CharacterData.create("ranger"))
	await _wait(3)

	# ---------------------------------------------------------- ① 数据层
	var bow := WeaponLibrary.create("bow")
	bow.crit_chance = 0.0
	_check("前提：弓是蓄力武器（charge_time = %.2f s）" % bow.charge_time,
		bow.is_charged() and is_equal_approx(bow.charge_time, 0.65), "charge_time=%.3f" % bow.charge_time)
	_check("前提：弓 轻射 %d / 蓄满 %d 点" % [bow.damage, bow.charge_max_damage],
		bow.damage == 3 and bow.charge_max_damage == 8,
		"damage=%d max=%d" % [bow.damage, bow.charge_max_damage])
	# 【`D-184` 2026-10-17 用户拍板】曲线 = **二次**（`ratio²`）"前段慢、后段猛"：
	#   0 → 3、0.25 → 3、0.5 → 4、0.75 → 6、1.0 → 8。⚠ 半蓄力只有 4 点（线性会是 6）——
	#   这条钉子就是"曲线确实是二次不是线性"的证据，别顺手把它改回 6。
	_check("⭐ 伤害曲线**二次**（前段慢后段猛）：0%% ⇒ 3、25%% ⇒ 3、50%% ⇒ 4、75%% ⇒ 6、100%% ⇒ 8"
		+ "（实得 %d / %d / %d / %d / %d）"
		% [bow.damage_for_charge(0.0), bow.damage_for_charge(0.25), bow.damage_for_charge(0.5),
			bow.damage_for_charge(0.75), bow.damage_for_charge(1.0)],
		bow.damage_for_charge(0.0) == 3 and bow.damage_for_charge(0.25) == 3
			and bow.damage_for_charge(0.5) == 4 and bow.damage_for_charge(0.75) == 6
			and bow.damage_for_charge(1.0) == 8,
		"0=%.0f .25=%.0f .5=%.0f .75=%.0f 1=%.0f" % [bow.damage_for_charge(0.0),
			bow.damage_for_charge(0.25), bow.damage_for_charge(0.5),
			bow.damage_for_charge(0.75), bow.damage_for_charge(1.0)])
	_check("前提：普通枪**不受**蓄力影响（手枪 charge_time = 0、damage_for_charge 恒等于 damage）",
		not WeaponLibrary.create("pistol").is_charged()
			and WeaponLibrary.create("pistol").damage_for_charge(1.0) == 2,
		"pistol charged=%s" % str(WeaponLibrary.create("pistol").is_charged()))

	# ---------------------------------------------------------- ② 木桩
	var enemy := _spawn_enemy(MELEE_SCENE, player.global_position + Vector2(130.0, 0.0))
	enemy.require_line_of_sight = false
	enemy.set_physics_process(false)
	enemy.health.raise_max(400)
	enemy.health.reset()
	var hits: Array[int] = []
	enemy.health.damaged.connect(
		func(amount: int, _pos: Vector2, _crit: bool, _kb: float) -> void: hits.append(amount))
	player.weapons.equip(0, bow)
	player.weapons.current_slot = 0
	await _wait(4)

	# ---------------------------------------------------------- ③ 蓄力不足一半 ⇒ 放空（D-287）
	var shots := bullets.get_child_count()
	Input.action_press("fire")
	await _wait(2)                      # ≈ 0.03 s ⇒ 蓄力 ≈ 5%
	_check("⭐ 蓄力期间**不出膛**（弹体数仍 %d）" % shots, bullets.get_child_count() == shots,
		"弹体 %d → %d" % [shots, bullets.get_child_count()])
	Input.action_release("fire")
	await _wait(34)
	_check("⭐ 【`D-287`】快速点射（蓄力 ≈5%%）⇒ **不出箭**（实得 %s）" % str(hits),
		hits.is_empty(), "hits=%s" % str(hits))
	# 连点 6 次也不该骗出箭（这是用户报的"快速连点"复现路径）
	for _i in 6:
		Input.action_press("fire")
		await _wait(2)
		Input.action_release("fire")
		await _wait(2)
	await _wait(20)
	_check("⭐ 【`D-287`】连点 6 次也一箭不出（实得 %d 次命中）" % hits.size(),
		hits.is_empty(), "hits=%s" % str(hits))

	# ---------------------------------------------------------- ④ 蓄满 = 8 点
	hits.clear()
	await _wait(6)
	Input.action_press("fire")
	await _wait(_frames_for(bow.charge_time) + 12)   # 蓄满后再按 0.2 s（封顶不会"过蓄衰减"）
	_check("⭐ 蓄力进度已满（%.2f）" % player.weapons.charge_ratio(),
		is_equal_approx(player.weapons.charge_ratio(), 1.0),
		"ratio=%.3f" % player.weapons.charge_ratio())
	_check("⭐ 蓄满**仍然不出膛**（必须松开才放箭；弹体 %d）" % shots,
		bullets.get_child_count() == shots, "弹体 %d" % bullets.get_child_count())
	Input.action_release("fire")
	await _wait(34)
	_check("⭐ 蓄满出箭 ⇒ %d 点（实得 %s）" % [bow.charge_max_damage, str(hits)],
		hits.size() == 1 and hits[0] == bow.charge_max_damage, "hits=%s" % str(hits))

	# ---------------------------------------------------------- ⑤ 中途松开 = 介于 3 和 8 之间
	hits.clear()
	await _wait(6)
	Input.action_press("fire")
	await _wait(_frames_for(bow.charge_time * 0.7))
	Input.action_release("fire")
	await _wait(34)
	_check("⭐ 过半蓄力出箭 ⇒ 介于轻射与满伤之间（实得 %s）" % str(hits),
		hits.size() == 1 and hits[0] > bow.damage and hits[0] < bow.charge_max_damage,
		"hits=%s" % str(hits))

	# ---------------------------------------------------------- ⑥ 可以边走边蓄（与狙击相反）
	hits.clear()
	await _wait(6)
	var from := player.global_position
	Input.action_press("fire")
	Input.action_press("move_right")
	await _wait(_frames_for(bow.charge_time * 0.5))
	_check("⭐ 弓**可以移动中蓄力**（`is_charging()` = %s、位移 %.1f px）"
		% [str(player.weapons.is_charging()), player.global_position.distance_to(from)],
		player.weapons.is_charging() and player.global_position.distance_to(from) > 8.0,
		"charging=%s 位移=%.1f" % [str(player.weapons.is_charging()),
			player.global_position.distance_to(from)])
	Input.action_release("fire")
	Input.action_release("move_right")
	await _wait(34)

	# ---------------------------------------------------------- ⑥b 后摇（冷却）里也能开始蓄力
	# 【`D-254`】用户 2026-10-24：「弓的开始蓄力指令应当可以在射击后摇时输入，不然会很卡手」
	# 用 `goblin_bow`（0.80 − 0.55 = 0.25s 冷却）才测得出：普通弓放完只剩 0.05s（≈3 帧）。
	hits.clear()
	var gbow := WeaponLibrary.create("goblin_bow")
	player.weapons.equip(0, gbow)
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(6)
	Input.action_press("fire")
	await _wait(_frames_for(gbow.charge_time) + 6)
	Input.action_release("fire")
	await _wait(3)                     # 放完箭立刻查：冷却还剩 ≈0.2s（⛔ 别先等 34 帧，冷却早走完了）
	_check("前提：刚放完箭、冷却未走完（还剩 %.2f s）" % player.weapons.cooldown_left(),
		player.weapons.cooldown_left() > 0.05, "%.3f" % player.weapons.cooldown_left())
	Input.action_press("fire")
	await _wait(2)
	_check("⭐ 【`D-254`】冷却里按扳机 ⇒ **已经开始蓄力**（不再丢输入、不卡手）",
		player.weapons.is_charging(),
		"charging=%s 冷却剩=%.2f" % [str(player.weapons.is_charging()), player.weapons.cooldown_left()])
	Input.action_release("fire")
	await _wait(_frames_for(gbow.charge_time) + 34)
	player.weapons.equip(0, bow)
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(4)

	# ---------------------------------------------------------- ⑦ 换枪 ⇒ 这一箭作废
	hits.clear()
	await _wait(6)
	Input.action_press("fire")
	await _wait(10)
	_check("前提：正在蓄力（%s）" % str(player.weapons.is_charging()), player.weapons.is_charging(),
		"charging=false")
	var pistol := WeaponLibrary.create("pistol")
	player.weapons.equip(1, pistol)
	var switched := player.weapons.select(1)
	await _wait(4)
	_check("⭐ 蓄力途中换枪 ⇒ 蓄力被取消（`is_charging()` 为假）",
		switched and not player.weapons.is_charging(), "switched=%s charging=%s"
			% [str(switched), str(player.weapons.is_charging())])
	Input.action_release("fire")
	await _wait(20)
	_check("⭐ 换枪后松开 ⇒ 上一把弓的箭**不会**补射出来（实得 %s）" % str(hits), hits.is_empty(),
		"hits=%s" % str(hits))

	# ---------------------------------------------------------- ⑧ HUD 复用弹药条画蓄力
	player.weapons.select(0)
	await _wait(4)
	Input.action_press("fire")
	await _wait(_frames_for(bow.charge_time * 0.5))
	var hud_ratio: float = main.hud._charge_ratio if main != null and main.hud != null else -1.0
	_check("⭐ HUD 蓄力条跟着走（_charge_ratio = %.2f，蓄力中 = %s）"
		% [hud_ratio, str(main.hud._charging) if main != null and main.hud != null else "n/a"],
		hud_ratio > 0.2 and hud_ratio < 1.0 and main.hud._charging, "ratio=%.3f" % hud_ratio)
	Input.action_release("fire")
	await _wait(40)

	enemy.queue_free()
	await _wait(3)
