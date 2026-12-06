extends TestBase

## ============================================================================
## `g22_reaper` —— 沙漠死神（第二大关 Boss，`D-215`）Slice 1
## ============================================================================
##
## 覆盖：脚本接线 / 枯萎减速与衰减曲线 / 法阵 +30% 受伤通道 / 法阵凋零 DOT /
##       追踪激光会转向 / 50% 二阶段切换与一阶段技能下线 / 15% 斩杀。
## 单独跑：
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' `
##       res://tests/auto_test.tscn -- --group=g22_reaper

const GROUP_ID := &"g22_reaper"

func run_all() -> void:
	# 【`D-283`】本组咬的是**老线性 11 房**的语义（波次/编成/精英位置/boss 房号/房号引用）：
	# 显式把关卡数据指到 `Level1.legacy_def()`。房图新语义由 `g28_live_graph` 单独咬。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_bonus_channel()
	await _test_wither_debuff()
	await _test_circle_zone()
	await _test_laser_tracks()
	await _test_laser_beam_travel()
	await _test_phase_and_execute()
	main.upgrade_force_in_tests = false
	main._start_run()

# ---------------------------------------------------------------- ① 伤害加成通道
func _test_bonus_channel() -> void:
	print("[D-215 ① 法阵 +30% 受伤通道]")
	var plain := DamageKind.apply_reduction(DamageKind.Kind.MELEE, 2)
	var boosted := DamageKind.apply_reduction(DamageKind.Kind.MELEE, 2, 0, 0.0, 0.0, 0.0, 0.30)
	_check("① 默认 bonus=0 ⇒ 与旧行为逐位一致（2 点仍是 2 点）",
		int(plain["dealt"]) == 2 and int(boosted["dealt"]) == 3,
		"plain=%d boosted=%d" % [int(plain["dealt"]), int(boosted["dealt"])])
	var one := DamageKind.apply_reduction(DamageKind.Kind.MELEE, 1, 0, 0.0, 0.0, 0.0, 0.30)
	_check("① 1 点 ×1.3 仍是 1 点（用 round 不用 ceil，法阵不该把每一下都抬成 2）",
		int(one["dealt"]) == 1, "dealt=%d" % int(one["dealt"]))
	# 减伤池守恒不受 bonus 影响：15% 减伤 + 30% 加成，池子只按 amount×0.15 走
	var with_bonus := DamageKind.apply_reduction(DamageKind.Kind.MELEE, 10, 0, 0.15, 0.0, 0.0, 0.30)
	var no_bonus := DamageKind.apply_reduction(DamageKind.Kind.MELEE, 10, 0, 0.15)
	# ⚠ 池里存的是**未用掉的零头**：10×0.15 = 1.5，扣掉整数 1 点后剩 0.5。
	_check("① 加成不进减伤池（有/无 bonus 池子逐位相同，都是 0.5）",
		is_equal_approx(float(with_bonus["pool"]), float(no_bonus["pool"]))
			and is_equal_approx(float(no_bonus["pool"]), 0.5),
		"with=%s without=%s" % [str(with_bonus["pool"]), str(no_bonus["pool"])])

# ---------------------------------------------------------------- ② 枯萎
func _test_wither_debuff() -> void:
	print("[D-215 ② 枯萎：移速/攻速 −50%，3 s 内先快后慢回 0]")
	main._start_run()
	await _wait(2)
	var base_speed := player.effective_max_speed()
	player.apply_wither(50.0, 3.0)
	_check("② 起手立刻 −50% 移速",
		is_equal_approx(player.effective_max_speed(), base_speed * 0.5),
		"%.1f → %.1f（基准 %.1f）" % [base_speed, player.effective_max_speed(), base_speed])
	_check("② 攻速同扣：`external_rate_mult` = 0.5",
		is_equal_approx(player.weapons.external_rate_mult, 0.5),
		"%.3f" % player.weapons.external_rate_mult)
	# 1.5 s（半程）：二次曲线 (1-k)² = 0.25 ⇒ 只剩 12.5%
	await _wait(90)
	var half := player.wither_now()
	_check("② 半程只剩 ~12.5%（先快后慢，不是线性 25%）",
		half > 10.0 and half < 16.0, "wither_now=%.2f%%" % half)
	await _wait(110)
	_check("② 3 s 后归零（移速回满速，攻速倍率回 1.0）",
		is_zero_approx(player.wither_now()) and is_equal_approx(player.weapons.external_rate_mult, 1.0)
			and is_equal_approx(player.effective_max_speed(), base_speed),
		"wither=%.2f speed=%.1f" % [player.wither_now(), player.effective_max_speed()])

# ---------------------------------------------------------------- ③ 法阵
func _test_circle_zone() -> void:
	print("[D-215 ③ 法阵：阵内 +30% 受伤 + 5% 最大生命/秒凋零]")
	main._start_run()
	await _wait(2)
	var c := ReaperCircle.new()
	c.radius = 120.0
	c.duration = 3.0
	c.global_position = player.global_position
	main.get_parent().add_child(c)
	await _wait(2)
	_check("③ 玩家在阵内 ⇒ `damage_taken_percent` = 0.30",
		is_equal_approx(player.hurtbox.damage_taken_percent, 0.30),
		"%.2f" % player.hurtbox.damage_taken_percent)
	var hp0 := player.health.current_health
	# 走满 1 s 的 DOT tick（0.05 × 6 = 0.3 ⇒ 至少 1 点）
	await _wait(70)
	var lost := hp0 - player.health.current_health
	_check("③ 阵内每秒吃凋零伤害（5% 最大生命，整数至少 1 点）",
		lost >= 1.0, "hp %.1f → %.1f（损失 %.1f）" % [hp0, player.health.current_health, lost])
	# 走出法阵 ⇒ 加成立刻归 0
	player.global_position = c.global_position + Vector2(400.0, 0.0)
	await _wait(3)
	_check("③ 出阵 ⇒ 加成归 0（不是永久 +30%）",
		is_zero_approx(player.hurtbox.damage_taken_percent),
		"%.2f" % player.hurtbox.damage_taken_percent)
	c.queue_free()
	await _wait(2)
	main._start_run()

# ---------------------------------------------------------------- ④ 追踪激光
func _test_laser_tracks() -> void:
	print("[D-215 ④ 激光追踪玩家]")
	main._start_run()
	await _wait(2)
	var beam := LaserBeam.new()
	beam.name = "TestTrackBeam"
	beam.origin = player.global_position + Vector2(-200.0, 0.0)
	beam.direction = Vector2.RIGHT
	beam.duration = 1.0
	beam.range = 340.0
	beam.judge_width = 8.0
	beam.visual_width = 10.0
	beam.damage = 0
	beam.track_target = player
	beam.track_speed = 3.0
	main.get_parent().add_child(beam)
	await _wait(1)
	# 把玩家挪到光束上方 ⇒ 追踪应当把方向转过去
	player.global_position = beam.origin + Vector2(120.0, -120.0)
	var before := beam.direction
	await _wait(20)
	var after := beam.direction
	_check("④ 目标移位后光束方向实时转向（不再锁死在释放那一刻）",
		not before.is_equal_approx(after) and after.y < -0.15,
		"before=%s after=%s" % [str(before), str(after)])
	beam.queue_free()
	await _wait(2)
	main._start_run()

# ---------------------------------------------------------------- ④b 光束头部飞行（【D-278】）
func _test_laser_beam_travel() -> void:
	print("[D-278 ④b 光束头部飞行速度（可躲）]")
	main._start_run()
	await _wait(2)
	# ① 默认 0 ⇒ 瞬间全长（死神追踪光束与旧行为不受影响）
	# ⚠ 别放在玩家脚边：玩家常贴墙站，射线会 40px 就撞墙（`beam_length()` 截断）
	# ⇒ 从房间中心往右放，保证 300px 射程真的通到底
	var mid: Vector2 = main.arena_size * 0.5
	var quick := LaserBeam.new()
	quick.origin = mid - Vector2(150.0, 0.0)
	quick.direction = Vector2.RIGHT
	quick.duration = 1.0
	quick.range = 300.0
	quick.damage = 0
	main.get_parent().add_child(quick)
	await _wait(2)
	_check("④b 默认 `travel_speed = 0` ⇒ 瞬间全长（旧行为不变）",
		is_equal_approx(quick.travel_speed, 0.0) and is_equal_approx(quick.live_length(), quick.beam_length()),
		"len=%.1f full=%.1f" % [quick.live_length(), quick.beam_length()])
	quick.queue_free()
	await _wait(1)
	# ② 给了速度 ⇒ 头部一点点长出去（还没到玩家那里）
	var slow := LaserBeam.new()
	slow.origin = mid - Vector2(150.0, 0.0)
	slow.direction = Vector2.RIGHT
	slow.duration = 8.0
	slow.range = 300.0
	slow.damage = 0
	slow.travel_speed = 200.0
	main.get_parent().add_child(slow)
	await _wait(3)
	var early := slow.live_length()
	# ⚠ 全长别写死：整轮跑里房间/掩体不同，射线可能一百多 px 就撞墙
	# ⇒ 只断言"刚出招时明显短于全长、且还在飞"
	var full: float = slow.beam_length()
	_check("④b 有飞行速度 ⇒ 出招后头部才刚飞出去（判定/视觉都只到头）",
		early > 0.0 and early < full - 5.0 and slow.travel_left() > 0.0,
		"len=%.1f full=%.1f left=%.2fs" % [early, full, slow.travel_left()])
	await _wait(90)  # ≈1.5s × 200px/s ⇒ 应该到齐了
	var late := slow.live_length()
	_check("④b 飞满射程后长度到齐（不会永远短一截）",
		late > early * 2.0 and late >= full - 1.0 and is_equal_approx(slow.travel_left(), 0.0),
		"len=%.1f full=%.1f early=%.1f left=%.2fs" % [late, full, early, slow.travel_left()])
	slow.queue_free()
	await _wait(2)
	# ③ 接线钉子：法师确实把速度写进光束（⛔ 别只在测试里手动设）
	var mage_src := FileAccess.get_file_as_string("res://scripts/actors/enemy_mage.gd")
	_check("④b 法师接线：`_beam.travel_speed = beam_travel_speed`（默认 900）",
		mage_src.contains("_beam.travel_speed = beam_travel_speed") and mage_src.contains("beam_travel_speed: float = 900.0"),
		"enemy_mage.gd")
	main._start_run()
	await _wait(2)

# ---------------------------------------------------------------- ⑤ 二阶段 + 斩杀
func _test_phase_and_execute() -> void:
	print("[D-215 ⑤ 50% 二阶段 / 15% 斩杀]")
	var boss := _stage2_boss()
	if boss == null:
		return
	_check("⑤ 第 2 关 Boss 用的是 `DesertReaper` 脚本（不是哥布林王）",
		boss is DesertReaper and boss.get_script() == main.REAPER_SCRIPT,
		"脚本 %s" % str(boss.get_script()))
	var reaper := boss as DesertReaper
	if reaper == null:
		return
	# 一阶段技能表：法阵/枯萎可用、二阶段未到
	_check("⑤ 一阶段 `phase_no() == 1`", reaper.phase_no() == 1, "%d" % reaper.phase_no())
	# 打到 50% ⇒ 进入二阶段
	reaper.health.current_health = reaper.health.max_health * 0.5
	await _wait(75)
	_check("⑤ 血量 50% ⇒ `phase_no() == 2`（雷光形态）",
		reaper.phase_no() == 2, "%d" % reaper.phase_no())
	_check("⑤ 二阶段不再使用一阶段的两个技能（法阵/枯萎 CD 被拉满，只剩激光）",
		reaper.circle_cd_left() > 0.0 and reaper.wither_cd_left() > 0.0,
		"circle_cd=%.1f wither_cd=%.1f" % [reaper.circle_cd_left(), reaper.wither_cd_left()])
	# 斩杀：血量 < 15%，玩家满血 ⇒ 玩家掉 50% 最大生命、Boss 回到 25%
	player.health.current_health = player.health.max_health
	var pmax := player.health.max_health
	# ⚠ 必须走**真实受伤链路**：斩杀在 `_on_damaged()` 里判，直接改 `current_health` 不会触发。
	reaper.health.current_health = reaper.health.max_health * 0.14
	reaper.hurtbox.apply_damage(1, Vector2.ZERO, false, 0.0, DamageKind.Kind.MELEE, &"")
	await _wait(4)
	_check("⑤ 血量 < 15% ⇒ 进斩杀前摇（0.9 s）",
		reaper.execute_windup_left() > 0.0, "%.2f" % reaper.execute_windup_left())
	await _wait(60)
	_check("⑤ 血量 < 15% ⇒ 斩杀结算一次（标记置位）",
		reaper.execute_triggered(), "triggered=%s" % str(reaper.execute_triggered()))
	_check("⑤ 玩家血量百分比 > 50% ⇒ 直接掉 50% 最大生命",
		absf(player.health.current_health - pmax * 0.5) <= 1.0,
		"player hp %.1f / %.1f" % [player.health.current_health, float(pmax)])
	_check("⑤ 同时自己回到 25% 血量",
		absf(reaper.health.ratio() - 0.25) <= 0.02,
		"boss ratio %.3f" % reaper.health.ratio())

## 起一个**真实的**第 2 关 Boss 房（走 `_spawn_boss()`，不自己 instantiate）。
func _stage2_boss() -> EnemyBase:
	main._run_id += 1
	main.run_stage = 2
	main.current_level = Levels.for_stage(2)
	main.boss_type_id = main.current_level.boss_type_id
	main.enemy_roster = main._roster_for_level(main.current_level)
	var lv := main.current_level
	main.room_index = lv.boss_room_index
	main.arena_size = lv.arena_size
	main._build_room()
	var bosses: Array[EnemyBase] = []
	for e in entities.get_children():
		if e is EnemyBase and (e as EnemyBase).is_boss_type():
			bosses.append(e as EnemyBase)
	_check("前提：第 2 关 Boss 房刷出恰好 1 只 Boss", bosses.size() == 1,
		"找到 %d 只" % bosses.size())
	if bosses.size() != 1:
		return null
	return bosses[0]
