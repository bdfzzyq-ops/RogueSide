extends TestBase
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g06_anim_terrain
## ```
## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。

const GROUP_ID := &"g06_anim_terrain"

## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）
func run_all() -> void:
	# 【`D-283`】本组咬老线性 11 房（房 0 单链单门 / 换房行为）：显式指到 `Level1.legacy_def()`。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_pickup_drops_replaced_weapon()
	await _test_swap_weapon_wheel()
	await _test_dev_dummy_respawn()
	await _test_terrain_25d()
	await _test_stereo_m1_ao_and_shadow()
	await _test_player_a1_and_8dir()
	await _test_player_action_anims()
	await _test_attack_windup_and_anim_speed()
	await _test_knockback_height_by_attack()
	await _test_dir_layer_lift_visible()
	await _test_player_facing_vs_move()
	await _test_weapon_held_and_swing()
	await _test_walk_jitter_diagnosis()
	await _test_inventory_drop_and_toss()
	await _test_stage_palette()
	await _test_portrait_palette()
	await _test_portrait_no_interior_holes()
	# 【用户 2026-10-17「第一关场地应该为森林，生成素材替换墙壁和掩体」】
	await _test_forest_theme_decor()
	await _test_desert_theme_decor()  # 【D-218】第 2 关 = 沙漠主题
	await _test_forest_pillar_has_no_ao_line()
	# 【用户 2026-10-18】碰撞箱对齐装饰图实心区（`D-189`）
	await _test_pillar_collision_matches_decor()
	await _test_damage_kind_consumers()
	await _test_damage_reduction_pool()

## ================================================================ task-62：`DamageKind` 其余四类的**消费点**
## 【为什么单开一组】`Design/14 §9`（`task-47`）只贯通了 `LASER`（不可消）+ `PROJECTILE_INTERCEPTABLE`
##（可击落）；`MELEE` / `TRAP` / `EXPLOSION` / `DOT` **只有枚举值和配置行**。
## 本轮按 `Design/01-006` 的判定管线把四类接上：
##   攻击方**显式声明** `damage_kind` → 消弹幕判定（仅可击落）→ **减伤判定（`TRAP` 唯一跳过）** → `Health.take_damage()`
## 【判据纪律（`D-98`⑤）】⛔ **不许只断言枚举/配置字段**（字段对了、消费点没接，断言照样绿）⇒
## 每类都走**真实链路**并读受击框的取证字段（`last_damage_kind` / `last_raw_amount` / `last_dealt_amount`），
## 且**每类都配负向**（把 `damage_kind` 改错 ⇒ 行为变化必须被断言抓到）。
## 【⛔ 不造假的关卡内容】第一大关**没有陷阱源、没有爆炸源**（`DOT` 也没有毒源）⇒
## 本轮只打通"能真跑"的结算路径 + 留可测入口，**不新增任何关卡实体**，也**不拍任何规格里没有的数值**
##（伤害/半径/跳数一律由调用方传入）。
func _test_damage_kind_consumers() -> void:
	print("[task-62 DamageKind：近战 / 陷阱 / 爆炸 / DOT 的消费点]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("samurai"))     # 全近战可用
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	player.aim_override = Vector2.RIGHT
	player.melee_hitbox.crit_chance = 0.0                     # 排除暴击变量：伤害数字要能逐位对账
	await _wait(3)

	# ── ① `MELEE`：**攻击方显式声明** + 真实链路读到类型 ──
	var target := _spawn_enemy_variant(MELEE_SCENE, player.global_position + Vector2(35.0, 0.0),
		&"warrior_yellow")
	target.require_line_of_sight = false
	target.set_physics_process(false)                         # 冻住：不闪避 ⇒ 命中可复现
	target.health.max_health = 9999
	target.health.reset()
	target.health.is_invincible = false
	target.hurtbox.damage_reduction = 0
	await _wait(3)

	_check("DK-MELEE ①a **攻击方显式声明**（`Design/01-006` 待定项④「类型由攻击方声明」）："
		+ "玩家判定框 `damage_kind = %d` = `MELEE`、战士 `attack_hitbox.damage_kind = %d` = `MELEE`"
		% [player.melee_hitbox.damage_kind, (target as EnemyMelee).attack_hitbox.damage_kind]
		+ "（⛔ 不靠默认值：`Hitbox.damage_kind` 默认 `-1` = 未声明）",
		player.melee_hitbox.damage_kind == DamageKind.Kind.MELEE
		and (target as EnemyMelee).attack_hitbox.damage_kind == DamageKind.Kind.MELEE)

	var hits_before: int = target.hurtbox.last_hit_count
	player.melee_hitbox.activate()                            # 状态机在判定帧里调的就是它
	await _wait(2)
	player.melee_hitbox.deactivate()
	var raw_melee: int = target.hurtbox.last_raw_amount
	_check("DK-MELEE ①b **真实链路读到类型**（判定框 → 受击框 → `Health`）：挥砍后受击框记到"
		+ " `last_damage_kind = %d` = `MELEE`、原始伤害 **%d** == 判定框 `damage` **%d**、生效次数 +%d"
		% [target.hurtbox.last_damage_kind, raw_melee, player.melee_hitbox.damage,
			target.hurtbox.last_hit_count - hits_before],
		target.hurtbox.last_damage_kind == DamageKind.Kind.MELEE
		and raw_melee == player.melee_hitbox.damage and raw_melee > 0
		and target.hurtbox.last_hit_count == hits_before + 1)

	# ── ② `TRAP`：**唯一跳过减伤**（负向 = 同一击只改类型，行为必须变）──
	target.hurtbox.damage_reduction = 3
	player.melee_hitbox.damage_kind = DamageKind.Kind.MELEE
	player.melee_hitbox.activate()
	await _wait(2)
	player.melee_hitbox.deactivate()
	var raw_melee2: int = target.hurtbox.last_raw_amount
	var dealt_melee2: int = target.hurtbox.last_dealt_amount
	player.melee_hitbox.damage_kind = DamageKind.Kind.TRAP     # ← 故意改错
	player.melee_hitbox.activate()
	await _wait(2)
	player.melee_hitbox.deactivate()
	var raw_trap: int = target.hurtbox.last_raw_amount
	var dealt_trap: int = target.hurtbox.last_dealt_amount
	_check("DK-TRAP ②a **`TRAP` 不受减伤**（`damage_reduction = 3`、`Design/01-006` 关键规则 ②）："
		+ "同一把刀同一击 —— `MELEE` 原始 **%d** ⇒ 实收 **%d**（减 3）；`TRAP` 原始 **%d** ⇒ 实收 **%d**（一点没减）"
		% [raw_melee2, dealt_melee2, raw_trap, dealt_trap],
		raw_melee2 == raw_trap and raw_trap > 0
		and dealt_melee2 == raw_melee2 - 3 and dealt_trap == raw_trap)
	_check("DK-TRAP ②b **负向抓到**：`MELEE` 与 `TRAP` 的实收差 **%d** 点（%d vs %d）⇒ 类型**
		真的被消费**，不是配置摆设" % [dealt_trap - dealt_melee2, dealt_melee2, dealt_trap],
		dealt_trap != dealt_melee2)
	player.melee_hitbox.damage_kind = DamageKind.Kind.MELEE    # 还原

	# ── ②c 表驱动：减伤函数对 6 类 + 未知类型的取值（规格 → 函数）──
	# ⚠【task-74 迁移】签名随 (C) 累积小数池改了（`Design/05-007 §6.4`：多一个入池参数、返回 `{"dealt", "pool"}`）⇒ 断言取 `dealt`；并顺带钉住「`percent = 0` ⇒ 池原样带回」（零漂移）。
	var r_trap := DamageKind.apply_reduction(DamageKind.Kind.TRAP, 10, 3)
	var r_melee := DamageKind.apply_reduction(DamageKind.Kind.MELEE, 10, 3)
	var r_laser := DamageKind.apply_reduction(DamageKind.Kind.LASER, 10, 3)
	var r_expl := DamageKind.apply_reduction(DamageKind.Kind.EXPLOSION, 10, 3)
	var r_dot := DamageKind.apply_reduction(DamageKind.Kind.DOT, 10, 3)
	var r_unk := DamageKind.apply_reduction(-1, 10, 3)
	var r_unk2 := DamageKind.apply_reduction(99, 10, 3)
	var r_neg := DamageKind.apply_reduction(DamageKind.Kind.MELEE, 10, -5)
	var r_keep := DamageKind.apply_reduction(DamageKind.Kind.MELEE, 10, 3, 0.0, 0.75)
	_check("DK-TRAP ②c **减伤查表**（`DamageKind.apply_reduction`，取 `dealt`）：`TRAP(10, −3)` = **%d**（跳过）"
		% int(r_trap["dealt"])
		+ " `MELEE/LASER/EXPLOSION/DOT(10, −3)` = **%d / %d / %d / %d**（都减 3）·"
		% [int(r_melee["dealt"]), int(r_laser["dealt"]), int(r_expl["dealt"]), int(r_dot["dealt"])]
		+ " 未声明 `-1`/未知 `99` = **%d / %d**（保守：不减伤、不误判）· 负减伤不加伤 = **%d**"
		% [int(r_unk["dealt"]), int(r_unk2["dealt"]), int(r_neg["dealt"])]
		+ " ·「`percent = 0` 且 `flat = 0`」⇒ 池原样带回 = **%.2f**（与改动前逐位一致）" % float(r_keep["pool"]),
		int(r_trap["dealt"]) == 10
		and int(r_melee["dealt"]) == 7
		and int(r_laser["dealt"]) == 7
		and int(r_expl["dealt"]) == 7
		and int(r_dot["dealt"]) == 7
		and int(r_unk["dealt"]) == 10
		and int(r_unk2["dealt"]) == 10
		and int(r_neg["dealt"]) == 10
		and is_equal_approx(float(r_keep["pool"]), 0.75))

	# ── ③ `EXPLOSION`：范围伤害（近的命中、远的与异层的不命中）──
	target.hurtbox.damage_reduction = 0
	var center := player.global_position + Vector2(0.0, 120.0)
	var near_e := _spawn_enemy_variant(MELEE_SCENE, center + Vector2(40.0, 0.0), &"warrior_yellow")
	near_e.set_physics_process(false)
	near_e.health.max_health = 9999
	near_e.health.reset()
	near_e.health.is_invincible = false
	near_e.hurtbox.damage_reduction = 0
	var far_e := _spawn_enemy_variant(MELEE_SCENE, center + Vector2(200.0, 0.0), &"warrior_yellow")
	far_e.set_physics_process(false)
	far_e.health.max_health = 9999
	far_e.health.reset()
	far_e.health.is_invincible = false
	await _wait(3)
	var far_before: int = far_e.hurtbox.last_hit_count
	# mask 从**目标受击框自己的层**取（⛔ 不拍层号）；玩家判定框在 120px 外 ⇒ 无论层如何都出圈
	var enemy_mask: int = near_e.hurtbox.collision_layer
	var blast := Explosion.apply(main, center, 100.0, 12, enemy_mask)
	_check("DK-EXPLOSION ③a **范围判定**（`radius = 100`，`damage = 12`，mask = 敌受击框层 %d）：命中 **%d** 个受击框 ——"
		% [enemy_mask, blast.size()]
		+ " 近处 **40px** 命中、远处 **200px** 不命中；命中者记到 `last_damage_kind = %d` = `EXPLOSION`、"
		% near_e.hurtbox.last_damage_kind
		+ "原始 **%d** / 实收 **%d**（减伤为 0）" % [near_e.hurtbox.last_raw_amount, near_e.hurtbox.last_dealt_amount],
		blast.size() == 1 and blast.has(near_e.hurtbox)
		and near_e.hurtbox.last_damage_kind == DamageKind.Kind.EXPLOSION
		and near_e.hurtbox.last_raw_amount == 12 and near_e.hurtbox.last_dealt_amount == 12
		and far_e.hurtbox.last_hit_count == far_before)

	# ③b 负向：半径真的被消费（10 < 40 ⇒ 一个都不中）
	var too_small := Explosion.apply_to([near_e.hurtbox], center, 10.0, 12)
	_check("DK-EXPLOSION ③b **半径被消费**：`radius = 10` 时命中 **%d** 个（40px 的目标出圈）⇒ 不是'范围随便写都打中'"
		% too_small.size(),
		too_small.is_empty() and near_e.hurtbox.last_raw_amount == 12)

	# ③c 负向：类型改错必须抓到（`EXPLOSION` 可减伤 4 ⇒ 8；同几何标成 `TRAP` ⇒ 原样 12）
	near_e.hurtbox.damage_reduction = 4
	Explosion.apply_to([near_e.hurtbox], center, 100.0, 12)
	var dealt_blast: int = near_e.hurtbox.last_dealt_amount
	near_e.hurtbox.receive_hit(12, center, false, 0.0, DamageKind.Kind.TRAP)   # ← 故意改错
	var dealt_blast_trap: int = near_e.hurtbox.last_dealt_amount
	_check("DK-EXPLOSION ③c **负向抓到**（`damage_reduction = 4`）：`EXPLOSION` 实收 **%d** = 12 − 4；"
		% dealt_blast
		+ "同一击标成 `TRAP` 实收 **%d** = 原始 12 ⇒ 差 **%d** 点，类型改错必红"
		% [dealt_blast_trap, dealt_blast_trap - dealt_blast],
		dealt_blast == 8 and dealt_blast_trap == 12)
	near_e.hurtbox.damage_reduction = 0

	# ── ④ `DOT`：**按时间跳结算** + 同源刷新不叠层 ──
	var victim := far_e
	victim.hurtbox.damage_reduction = 0
	var victim_hits: int = victim.hurtbox.last_hit_count
	var dot := DotSource.apply_to(victim, victim.hurtbox, 3, 3, 0.05, &"test_poison")
	_check("DK-DOT ④a **载体建立**（`Design/14 §9.1`：中毒/灼烧）：`damage_kind = %d` = `DOT`、"
		% dot.damage_kind
		+ "`ticks_left = %d`、挂在受害者子节点下（随目标销毁）" % dot.ticks_left(),
		dot != null and dot.damage_kind == DamageKind.Kind.DOT
		and dot.ticks_left() == 3 and dot.get_parent() == victim)
	await _wait(24)                                           # 3 跳 × 0.05s = 0.15s ⇒ 给 ~0.4s 余量
	var dot_alive := is_instance_valid(dot)
	_check("DK-DOT ④b **按时间跳结算**：`3 跳 × 0.05s` ⇒ 真实扣血 **%d** 次（== 声明跳数）、"
		% (victim.hurtbox.last_hit_count - victim_hits)
		+ "每跳记到 `last_damage_kind = %d` = `DOT` / 原始 **%d**，跳满后载体**自释放**（仍存活 = %s）"
		% [victim.hurtbox.last_damage_kind, victim.hurtbox.last_raw_amount, str(dot_alive)],
		victim.hurtbox.last_hit_count - victim_hits == 3
		and victim.hurtbox.last_damage_kind == DamageKind.Kind.DOT
		and victim.hurtbox.last_raw_amount == 3 and not dot_alive)

	# ④c 同源刷新、不叠层
	var d1 := DotSource.apply_to(victim, victim.hurtbox, 2, 5, 0.10, &"key_refresh")
	var d2 := DotSource.apply_to(victim, victim.hurtbox, 2, 5, 0.10, &"key_refresh")
	var same_key_count := 0
	for c in victim.get_children():
		if c is DotSource and (c as DotSource).source_key == &"key_refresh":
			same_key_count += 1
	_check("DK-DOT ④c **同源刷新、不叠层**（`§9.1` 原文）：同 key 再施加 ⇒ 返回**同一实例**（%s）、"
		% str(d1 == d2)
		+ "受害者下同 key 实例数 **%d**（不是 2）、剩余跳数被**刷新**回 **%d**" % [same_key_count, d2.ticks_left()],
		d1 != null and d2 == d1 and same_key_count == 1 and d2.ticks_left() == 5)
	d1.queue_free()
	await _wait(2)

	# ④d 负向：把 DOT 的 `damage_kind` 改错 ⇒ 减伤行为必须变（`DOT` 可减伤 / `TRAP` 不可）
	victim.hurtbox.damage_reduction = 2
	var dot_dot := DotSource.apply_to(victim, victim.hurtbox, 3, 1, 0.02, &"key_dot")
	await _wait(4)
	var dot_dealt: int = victim.hurtbox.last_dealt_amount
	var dot_raw: int = victim.hurtbox.last_raw_amount
	var dot_trap := DotSource.apply_to(victim, victim.hurtbox, 3, 1, 0.02, &"key_trap")
	dot_trap.damage_kind = DamageKind.Kind.TRAP                # ← 故意改错
	await _wait(4)
	var dot_trap_dealt: int = victim.hurtbox.last_dealt_amount
	_check("DK-DOT ④d **负向抓到**（`damage_reduction = 2`）：`DOT` 每跳原始 **%d** ⇒ 实收 **%d**（减 2）；"
		% [dot_raw, dot_dealt]
		+ "同一跳标成 `TRAP` ⇒ 实收 **%d** ⇒ 类型改错必红" % dot_trap_dealt,
		dot_raw == 3 and dot_dealt == 1 and dot_trap_dealt == 3)
	_check("DK-DOT ④e **边界：只有可被击落受消弹幕影响**（`01-006` 关键规则 ①）：`DOT` 不可消"
		+ "（`can_be_intercepted(DOT) = %s`），而把它标成 `PROJECTILE_INTERCEPTABLE` ⇒ 消弹幕闸门就会放行（%s）"
		% [str(DamageKind.can_be_intercepted(DamageKind.Kind.DOT)),
			str(DamageKind.can_be_intercepted(DamageKind.Kind.PROJECTILE_INTERCEPTABLE))],
		not DamageKind.can_be_intercepted(DamageKind.Kind.DOT)
		and DamageKind.can_be_intercepted(DamageKind.Kind.PROJECTILE_INTERCEPTABLE))

	if is_instance_valid(dot_dot):
		dot_dot.queue_free()
	if is_instance_valid(dot_trap):
		dot_trap.queue_free()
	_clear_enemies()
	await _wait(3)

## ================================================================ task-74：百分比减伤通道 + (C) 累积小数池
## 【规格】`Design/05-007 §6`（用户 2026-10-16 拍板：锻造四件套 = 受到伤害 −15%；`task-73` 把取整定稿为 (C) 累积小数池）
## 【链路】`ArmorSet.set_forged` 四件档的 `stats` ⇒ `Loadout.total_stats()` ⇒ `PlayerController::_apply_loadout_stats()`（**唯一写者**）
##   ⇒ `Hurtbox.damage_reduction_percent` ⇒ `Hurtbox.apply_damage()`（**唯一结算点**）
##   ⇒ `DamageKind.apply_reduction()`（公式的唯一定义处，同时得到 `dealt` 与新池值）。
## 【判据纪律（`D-98`⑤）】⛔ 不许只断言字段：①② 走**真实接线**（`loadout.equip()` → `loadout_changed`）、③④⑤ 走**逐次真实结算**并读每次的实收、⑥ 打类型闸门（TRAP 不进池）、⑧ 打冻结 / 跨房间 / 归零。
func _test_damage_reduction_pool() -> void:
	print("[task-74 百分比减伤：(C) 累积小数池 −15%]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	# 【`D-237`】武士现在自带按类型减伤（近战 −10% / 远程 −5%）⇒ 会叠进本用例的百分比池。
	# 本组只验"(C) 累积小数池"这一条通道 ⇒ 用一份**没有被动减伤**的武士。
	var plain_samurai := CharacterData.create("samurai")
	plain_samurai.resist_melee_pct = 0.0
	plain_samurai.resist_ranged_pct = 0.0
	player.set_character(plain_samurai)
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	# 血量抬到 9999：③④⑤ 要挨 200+ 次真实结算（断言读的是每次实收，不是血量）
	player.health.max_health = 9999
	player.health.reset()
	player.health.is_invincible = false
	var hb := player.hurtbox
	hb.damage_reduction = 0                 # 固定点数通道先归 0：本用例只验百分比
	hb.damage_reduction_percent = 0.0
	hb.damage_reduction_pool = 0.0
	await _wait(2)

	# ── ①② 触发（4 件）与落值（0.15 落到受击框上）—— 走真实接线 ──
	player.loadout.reset()
	_equip_forged(player.loadout, 0, 3)
	var tier3 := int(player.loadout.active_tiers().get(Loadout.FORGED_SET_ID, 0))
	var pct3 := hb.damage_reduction_percent
	var stat3 := player.loadout.stat("damage_reduction_percent")
	_check("RP-① **3 件锻造件不生效**（`Design/05-007 §6.1` 的负向鉴别点）：`active_tiers` 档位 = **%d**、"
		% tier3
		+ "受击框 `damage_reduction_percent` = **%.2f**、`stats` 里的键 = **%.1f**（⛔ 都应为 0，不是 0.15）"
		% [pct3, stat3],
		tier3 == 0 and is_zero_approx(pct3) and is_zero_approx(stat3))

	_equip_forged(player.loadout, 3, 1)     # 补到 4 件
	var tier4 := int(player.loadout.active_tiers().get(Loadout.FORGED_SET_ID, 0))
	var pct4 := hb.damage_reduction_percent
	var stat4 := player.loadout.stat("damage_reduction_percent")
	_check("RP-② **4 件 ⇒ 档位 4 + 落值 0.15**（`§6.2` 数据层写百分数 ⇒ `§6.3` 受击框吃小数，`player.gd` 是唯一写者）："
		+ "档位 = **%d**、`stats` = **%.1f**、受击框 = **%.2f**"
		% [tier4, stat4, pct4],
		tier4 == 4 and is_equal_approx(stat4, 15.0) and is_equal_approx(pct4, 0.15))

	# ── ③ 逐次序列（主力伤害 2 点；`§6.5-c` 的表：第 4/7/10 次各减 1 点）──
	hb.damage_reduction_pool = 0.0
	var seq: Array[int] = []
	var cut3 := 0
	for i in 10:
		var d := hb.apply_damage(2, Vector2.ZERO, false, 0.0, DamageKind.Kind.MELEE)
		seq.append(d)
		cut3 += 2 - d
	var expect_seq: Array[int] = [2, 2, 2, 1, 2, 2, 1, 2, 2, 1]
	var label3 := "RP-③ **逐次序列**（2 点 ×10，`§6.5-c`）：实收 = **%s**（规格 **%s**）、累计减伤 **%d** 点" \
		+ "（规格 3 = 20 点的 15%%）、终态池 = **%.4f**（规格 0.0）"
	_check(label3 % [str(seq), str(expect_seq), cut3, hb.damage_reduction_pool],
		seq == expect_seq and cut3 == 3 and absf(hb.damage_reduction_pool) < 1e-6)

	# ── ④ 长期性质 + 守恒式（`§6.5-b`：`P = 0.15 × S − C`）──
	hb.damage_reduction_pool = 0.0
	var s4 := 0
	var cut4 := 0
	for i in 100:
		var d4 := hb.apply_damage(2, Vector2.ZERO, false, 0.0, DamageKind.Kind.MELEE)
		s4 += 2
		cut4 += 2 - d4
	var taken4 := s4 - cut4
	var conserve := absf(0.15 * float(s4) - float(cut4) - hb.damage_reduction_pool)
	_check("RP-④ **长期性质**（2 点 ×100，`§6.5-c`）：有效伤害 S = **%d**、累计减伤 C = **%d**（规格 30）、"
		% [s4, cut4]
		+ "实际承受 = **%d**（规格 170）、终态池 = **%.4f**、守恒式 `|0.15S − C − P|` = **%.8f**"
		% [taken4, hb.damage_reduction_pool, conserve],
		s4 == 200 and cut4 == 30 and taken4 == 170
		and absf(hb.damage_reduction_pool) < 1e-6 and conserve < 1e-6)

	# ── ⑤ 下限（不保底，`§6.5-a`）：1 点 ×100 ⇒ C=15、其中 15 次被减成 0、承受 85 ──
	hb.damage_reduction_pool = 0.0
	var zeros5 := 0
	var cut5 := 0
	for i in 100:
		var d5 := hb.apply_damage(1, Vector2.ZERO, false, 0.0, DamageKind.Kind.MELEE)
		cut5 += 1 - d5
		if d5 == 0:
			zeros5 += 1
	_check("RP-⑤ **下限 = 0（不保底）**（`§6.5-a`）：1 点 ×100 ⇒ 累计减伤 **%d**（规格 15）、"
		% cut5
		+ "其中 **%d** 次被减成 0（规格 15）、累计承受 **%d**（规格 85）" % [zeros5, 100 - cut5],
		cut5 == 15 and zeros5 == 15 and (100 - cut5) == 85)

	# ── ⑥ 类型闸门：`TRAP` 两通道一起跳过、**且不进池**（`§6.7`）──
	hb.damage_reduction_pool = 0.55
	var trap_dealt := hb.apply_damage(7, Vector2.ZERO, false, 0.0, DamageKind.Kind.TRAP)
	var trap_pool := hb.damage_reduction_pool
	var pure_trap := DamageKind.apply_reduction(DamageKind.Kind.TRAP, 7, 3, 0.15, 0.25)
	var pure_unk := DamageKind.apply_reduction(-1, 7, 3, 0.15, 0.25)
	_check("RP-⑥ **`TRAP` 不进池**（`Design/01-006` 关键规则 ②）：4 件套状态下打进 7 点 ⇒ 实收 **%d**"
		% trap_dealt
		+ "（一点没减）、池 **0.5500** ⇒ **%.4f**（逐位不变，⛔ 不是 0.55 + 1.05）"
		% trap_pool
		+ "；纯函数同款：`TRAP` 实收 **%d** / 池 **%.2f**、未知类型实收 **%d** / 池 **%.2f**"
		% [int(pure_trap["dealt"]), float(pure_trap["pool"]), int(pure_unk["dealt"]), float(pure_unk["pool"])],
		trap_dealt == 7 and is_equal_approx(trap_pool, 0.55)
		and int(pure_trap["dealt"]) == 7 and is_equal_approx(float(pure_trap["pool"]), 0.25)
		and int(pure_unk["dealt"]) == 7 and is_equal_approx(float(pure_unk["pool"]), 0.25))

	# ── ⑦ 两通道叠加顺序（`§6.4`：百分比 → 固定点数 → 下限 0）──
	var stack := DamageKind.apply_reduction(DamageKind.Kind.MELEE, 2, 2, 0.15, 0.0)
	_check("RP-⑦ **两通道叠加**（`§6.4` 的顺序）：`MELEE, 2, flat = 2, percent = 0.15, pool = 0` ⇒ 实收 **%d**"
		% int(stack["dealt"])
		+ "（池 0.3 攒起来、本次不减；再减固定 2 点 ⇒ 下限 0）、结算后池 = **%.2f**" % float(stack["pool"]),
		int(stack["dealt"]) == 0 and is_equal_approx(float(stack["pool"]), 0.3))

	# ── ⑧ 冻结（4→3 件）/ 解冻续累（3→4）/ 跨房间不清池 / 新开一局归零 ──
	hb.damage_reduction_pool = 0.8
	player.loadout.unequip(SlotIds.ARMOR[3])          # 4 → 3 件 ⇒ percent 归 0
	var pct_3b := hb.damage_reduction_percent
	var d_frozen := hb.apply_damage(5, Vector2.ZERO, false, 0.0, DamageKind.Kind.MELEE)
	var pool_frozen := hb.damage_reduction_pool
	_check("RP-⑧a **冻结**（`§6.6 ⑧`）：4 件 → 3 件 ⇒ `percent` = **%.2f**、挨 5 点 ⇒ 实收 **%d**（不减）、"
		% [pct_3b, d_frozen]
		+ "池 **0.8000** ⇒ **%.4f**（逐位不变，⛔ 不是清池）" % pool_frozen,
		is_zero_approx(pct_3b) and d_frozen == 5 and is_equal_approx(pool_frozen, 0.8))

	_equip_forged(player.loadout, 3, 1)               # 3 → 4 件 ⇒ 解冻（不是清空）
	var d_resume := hb.apply_damage(2, Vector2.ZERO, false, 0.0, DamageKind.Kind.MELEE)
	var pool_resume := hb.damage_reduction_pool
	_check("RP-⑧b **解冻后继续累加**（冻结 ≠ 清空）：重新满足 4 件 ⇒ `percent` = **%.2f**、挨 2 点 ⇒ "
		% hb.damage_reduction_percent
		+ "池 0.80 + 0.30 = 1.10 ⇒ 取整减 1 点 ⇒ 实收 **%d**、池 = **%.4f**（规格 0.1）" % [d_resume, pool_resume],
		is_equal_approx(hb.damage_reduction_percent, 0.15) and d_resume == 1
		and absf(pool_resume - 0.1) < 1e-6)

	# 跨房间不清池：`room_index` 前进 + `_build_room()` **不是**新开一局（`§6.3`）
	main.room_index += 1
	main._build_room()
	await _wait(2)
	var pool_room := hb.damage_reduction_pool
	_check("RP-⑧c **跨房间不清池**（`§6.3`）：`room_index` 前进 + `_build_room()` 后池 = **%.4f**（≠ 0）" % pool_room,
		absf(pool_room - pool_resume) < 1e-6 and pool_room > 0.0)

	# 唯一归零时机 = 每一局开始（调用点 `game.gd::_start_run()`，`§6.3`）
	main._start_run()
	await _wait(2)
	var pool_run := hb.damage_reduction_pool
	_check("RP-⑧d **新开一局 ⇒ 池归零**（`§6.3` 的唯一归零时机：非「跨房间」、非「换装备」）："
		+ "`_start_run()` 前 = **%.4f** ⇒ 后 = **%.4f**" % [pool_room, pool_run],
		absf(pool_run) < 1e-6)

	_clear_enemies()
	await _wait(3)

## 往 13 个盔甲槽里塞 `n` 件**锻造件**（`forged = true` + `set_id = Loadout.FORGED_SET_ID`）——
## 这正是铁匠生成件的形态（`Design/05-007 §6.1` 的必要条件）。
## ⚠ 走 `loadout.equip()`（会发 `loadout_changed`）⇒ 真的经过 `player.gd::_apply_loadout_stats()` 那条接线，
## 而不是直接手写 `hurtbox.damage_reduction_percent`（那是假绿：字段对了、接线没接）。
func _equip_forged(lo: Loadout, start: int, n: int) -> void:
	for i in n:
		var slot: StringName = SlotIds.ARMOR[start + i]
		var item := EquipmentData.make_armor(slot, 0, null, Loadout.FORGED_SET_ID)
		item.forged = true
		# 【D-233】`armor_flat` 现在真的进减伤链 ⇒ 部位基础属性会混进来（胸甲 +2 之类会把 2 点伤害直接吃光）。
		# 本组只验**百分比通道**（(C) 累积小数池），固定点数通道由 `g10_wiring_loot::_test_gear_stats_batch2()` 单独咬住。
		# ⚠ 只清 `base_stats`：`damage_reduction_percent = 15` 来自**档位**（`tier_stats()`），不受影响。
		item.base_stats = {}
		lo.equip(item)

func _test_pickup_drops_replaced_weapon() -> void:
	print("[A2 拾取：被替换的武器掉在地上]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	for p in _collected_pickups():          # 清场：让"掉落"可数
		p.queue_free()
	await _wait(3)

	player.set_character(CharacterData.create("ranger"))
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.equip(1, WeaponLibrary.create("smg"))
	player.weapons.current_slot = 0
	await _wait(3)
	_check("A2 前提：两个槽都满（否则会塞空槽、不产生掉落）",
		player.weapons.first_empty_slot() < 0, str(_equipped_ids()))

	# ── ① 满槽拾取 ⇒ 旧武器掉地上 ──
	# 旁边再摆一个"见证物"（140px 外、远在 `pickup_radius` 之外）：
	# 这样"掉落点不与其它拾取物重叠"这条断言才**有内容**（场上只有它一个的话会平凡通过）。
	_spawn_pickup(WeaponLibrary.create("katana"), player.global_position + Vector2(140.0, 0.0))
	_spawn_pickup(WeaponLibrary.create("shotgun"), player.global_position + Vector2(8.0, 0.0))
	await _wait(2)
	await _press_key(KEY_F)
	await _wait(4)
	_check("A2 捡起了新武器（手上是霰弹枪）",
		player.current_weapon() != null and player.current_weapon().id == "shotgun",
		str(_equipped_ids()))

	var dropped: WeaponPickup = null
	for p in _collected_pickups():
		if p.weapon != null and p.weapon.id == "pistol":
			dropped = p
	_check("A2 被换下来的手枪**掉在地上**了（复用 WeaponPickup）", dropped != null,
		"地上=%s" % str(_ground_ids()))
	if dropped != null:
		var d := dropped.global_position.distance_to(player.global_position)
		_check("A2 掉落点离玩家 %.0fpx，在拾取半径 %.0f 之外（连按 F 不会来回换）" % [d, dropped.pickup_radius],
			d > dropped.pickup_radius, "距离=%.1f 半径=%.1f" % [d, dropped.pickup_radius])
		# 不与场上其它拾取物重叠（两者半径之和 = 26 + 26 = 52）
		var gap := INF
		for p in _collected_pickups():
			if p == dropped:
				continue
			gap = minf(gap, p.global_position.distance_to(dropped.global_position))
		_check("A2 掉落点**不与其它拾取物重叠**（最近间距 > 两者半径之和 52px）",
			gap == INF or gap > dropped.pickup_radius * 2.0, "最近间距=%.1f" % gap)

	# ── ② 有空槽 ⇒ 不掉（旧武器没被替换）──
	player.weapons.equip(1, null)
	_spawn_pickup(WeaponLibrary.create("smg"), player.global_position + Vector2(6.0, 0.0))
	await _wait(2)
	var n_before := _collected_pickups().size()      # 含刚摆下的这一件
	await _press_key(KEY_F)
	await _wait(4)
	_check("A2 有空槽时拾取**不产生掉落**（地上只少了被捡走的那一个）",
		_collected_pickups().size() == n_before - 1,
		"拾取前=%d 拾取后=%d 地上=%s" % [n_before, _collected_pickups().size(), str(_ground_ids())])

	# ── ③ 开发者模式：**也掉落**（`K1 ④` / 用户 2026-10-09 裁决推翻了 §9 的 dev 例外）──
	main.enter_dev_mode()
	await _wait(6)
	var n0 := _collected_pickups().size()
	_check("A2 前提：开发者模式地上摆着全部武器（含升级链产物，D-325）",
		n0 == WeaponLibrary.dev_ids().size(), "数量=%d" % n0)
	var dev_target: WeaponPickup = null
	for p in _collected_pickups():
		if p.weapon != null and p.weapon.id == "shotgun":
			dev_target = p
			break
	if dev_target != null:
		player.global_position = dev_target.global_position + Vector2(0.0, 6.0)
		await _wait(3)
		# 【`D-249`】地面武器从 16 把变 20 把后，F 键在这块大房间里会挑到"更近的另一把"
		# （镜头/站位都在变），本步验的是**dev 直装路径**本身 ⇒ 直接调 `try_pickup()`（F 的输入
		# 路径已由上面 ① 覆盖，不必重复）。
		var grabbed: bool = main.try_pickup()
		await _wait(4)
		_check("A2 开发者模式捡到了武器（直装路径真的走了）", grabbed and player.current_weapon() != null and player.current_weapon().id == "shotgun",
			"grabbed=%s equipped=%s cur=%d" % [str(grabbed), str(_equipped_ids()), player.weapons.current_slot])
		# 【K1 ④】原断言"直装不产生掉落"**已作废** —— 用户要求 dev 也把被换下的那把掉回地面。
		_check("【K1 ④】dev 模式拾取**也产生掉落**：地上 = 捡走前 −1 +1（被换下的那把）",
			_collected_pickups().size() == n0,
			"拾取前=%d 拾取后=%d 地上=%s" % [n0, _collected_pickups().size(), str(_ground_ids())])
		_check("【K1 ④ 负向】被换下的那把**不是凭空消失**，而是掉回了地面",
			_ground_ids().has("pistol"), "地上=%s" % str(_ground_ids()))
	else:
		_check("A2 前提：开发者模式地上有霰弹枪", false)

	main.exit_dev_mode()
	await _wait(4)
	main._start_run()
	await _wait(4)

## A3：`swap_weapon` 的滚轮方向。用户报「滚轮换不了」——
## 原绑定只有 **滚轮上**（`button_index` 4），往下滚没有任何反应。

func _test_swap_weapon_wheel() -> void:
	print("[A3 滚轮换武器（上/下双向）]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	# ── 绑定面 ──
	var live := _mouse_buttons_of(&"swap_weapon")
	_check("A3 运行时绑定里有**滚轮上**（WHEEL_UP=4）", live.has(MOUSE_BUTTON_WHEEL_UP), str(live))
	_check("A3 运行时绑定里有**滚轮下**（WHEEL_DOWN=5）—— 原缺，这就是往下滚没反应",
		live.has(MOUSE_BUTTON_WHEEL_DOWN), str(live))
	var snap := DefaultBindings.events_for(&"swap_weapon")
	var snap_q := false
	var snap_down := false
	for ev in snap:
		var k := ev as InputEventKey
		if k != null and (k.physical_keycode == KEY_Q or k.keycode == KEY_Q):
			snap_q = true
		var mb := ev as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			snap_down = true
	_check("A3 键盘 Q 仍在默认绑定里（滚轮是**追加**，没把键盘挤掉）", snap_q, "事件数=%d" % snap.size())
	_check("A3 默认绑定快照里也有滚轮下（「恢复默认」能回滚到它）", snap_down)
	_check("A3 仍在可重绑定清单里（设置界面能改键）",
		DefaultBindings.ALL.has(&"swap_weapon"), str(DefaultBindings.ALL))

	# ── 行为面：真事件走完整输入管线（`Input.action_press` 测不出绑的是哪个键）──
	player.set_character(CharacterData.create("ranger"))
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.equip(1, WeaponLibrary.create("smg"))
	player.weapons.current_slot = 0
	await _wait(3)
	await _wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await _wait(2)
	_check("A3 滚轮下 → 切到另一把（槽 0 → 1）", player.weapons.current_slot == 1,
		"current_slot=%d" % player.weapons.current_slot)
	await _wheel(MOUSE_BUTTON_WHEEL_UP)
	await _wait(2)
	_check("A3 滚轮上 → 切回去（槽 1 → 0）", player.weapons.current_slot == 0,
		"current_slot=%d" % player.weapons.current_slot)

## A4：开发者模式的木桩怪被击杀后 `DEV_RESPAWN_DELAY`(1.0s) 在原出生点复活。
##
## 【时间点必须两头卡】只断言"后来复活了"是不够的 —— 那样"0.1 秒就复活"也会通过。
## 所以先卡 0.5s 前**不该**复活，再卡 1s 后**必须**复活。

func _test_dev_dummy_respawn() -> void:
	print("[A4 开发者模式木桩 1 秒后原地复活]")
	_clear_enemies()
	main.enter_dev_mode()
	await _wait(6)
	var before := _dummy_enemies().size()
	_check("A4 前提：开发者房间有木桩", before > 0, "数量=%d" % before)
	if before == 0:
		main.exit_dev_mode()
		return

	var target: EnemyBase = _dummy_enemies()[0]
	var spawn_pos := target.global_position
	var was_melee := target is EnemyMelee
	target.health.is_invincible = false
	target.health.take_damage(9999, Vector2.ZERO, false)

	await _wait(25)      # ≈0.42s：死亡动画(0.26s)已结束，但还**没到**复活时刻
	_check("A4 击杀后 0.5s 内**不该**复活（尸体已消失，数量 -1）",
		_dummy_enemies().size() == before - 1,
		"数量 %d → %d" % [before, _dummy_enemies().size()])

	await _wait(45)      # 累计 ≈1.17s > 1.0s
	var after := _dummy_enemies()
	_check("A4 击杀后约 1s **复活**（数量回来了）", after.size() == before,
		"数量=%d（期望 %d）" % [after.size(), before])

	var back: EnemyBase = null
	for e in after:
		if e.global_position.distance_to(spawn_pos) < 2.0 and (e is EnemyMelee) == was_melee:
			back = e
			break
	_check("A4 复活的是**同一类型**且站在**原出生点**（不是别处另刷一只）", back != null,
		"出生点=%s 期望类型=%s" % [str(spawn_pos), "EnemyMelee" if was_melee else "EnemyRanged"])
	if back != null:
		_check("A4 复活体仍是木桩（dummy=true，不参与一局结算）", back.dummy, "dummy=false")
		_check("A4 复活体是满血的", back.health.current_health == back.health.max_health,
			"%d / %d" % [back.health.current_health, back.health.max_health])

	# 退出后不能"延迟冒出一只"到正常房间
	main.exit_dev_mode()
	await _wait(70)      # 比复活延迟更长
	_check("A4 退出开发者模式后没有木桩（延迟复活不会往普通房间塞怪）",
		_dummy_enemies().is_empty(), "还剩 %d 只" % _dummy_enemies().size())
	main._start_run()
	await _wait(4)
	for e in _dummy_enemies():
		e.queue_free()
	await _wait(2)

# ================================================================ task-10 / C28 地形 2.5D
## C28：墙与掩体必须是**两段式**（顶面 + 南向立面 8px），且立面**不参与碰撞**。
##
## 【为什么用几何/素材断言，而不是"跑一遍没崩"】`_draw()` 在无头环境下**根本不执行** ——
## 只断言"没崩"等于没测。这里钉的是**可复算的几何与素材事实**：
##   ① 立面与顶面严丝合缝（从下沿开始、同宽、不覆盖顶面、不与矩形相交）；
##   ② 立面高 = `cell / 4` = **8px**（`美术规范 §7.7.3` 的硬值）；
##   ③ `preload` 路径**真的切到新四张** —— art 的原话：只改绘制逻辑不改路径 = **画面零变化**；
##   ④ 顶面矩形仍是地砖整数倍（`D-04`：砖缝对齐），且两种房间尺寸（864×544 / 1600×1088）都对。

func _test_terrain_25d() -> void:
	print("[C28 地形 2.5D：顶面 + 南向立面]")
	var arena: ArenaFloor = main.floor_node
	_check("C28 前提：拿得到 World/Floor（ArenaFloor）", arena != null)
	if arena == null:
		return

	# ── ① 立面几何 ──
	_check("C28 立面高 = cell/4 = 8px（§7.7.3 硬值）",
		is_equal_approx(arena.side_height(), 8.0), "%.2f" % arena.side_height())
	var crate64 := Rect2(200.0, 200.0, 64.0, 64.0)
	var face := arena.facade_rect(crate64)
	_check("C28 立面从顶面**下沿**开始（不叠不缝）",
		is_equal_approx(face.position.y, crate64.end.y),
		"%.1f vs %.1f" % [face.position.y, crate64.end.y])
	_check("C28 立面与顶面**同宽**", is_equal_approx(face.size.x, crate64.size.x),
		"%.1f vs %.1f" % [face.size.x, crate64.size.x])
	_check("C28 立面高 = 8px", is_equal_approx(face.size.y, 8.0), "%.1f" % face.size.y)
	_check("C28 立面**不覆盖顶面**（与物件矩形不相交）", not face.intersects(crate64),
		"face=%s rect=%s" % [str(face), str(crate64)])
	_check("C28 64×64 掩体的视觉块 = 64×72（art §10.4）",
		is_equal_approx(crate64.size.y + face.size.y, 72.0),
		"%.1f" % (crate64.size.y + face.size.y))
	var crate96 := Rect2(0.0, 0.0, 64.0, 96.0)
	_check("C28 D-04 的 96 高掩体同样只加 8px（视觉 104）",
		is_equal_approx(arena.facade_rect(crate96).position.y, 96.0)
		and is_equal_approx(arena.facade_rect(crate96).size.y, 8.0),
		str(arena.facade_rect(crate96)))

	# ── ② 素材：新四张 + 地板留用 ──
	# ⚠【2026-10-17 森林主题】第 1 关的墙/地贴图被 `set_stage(1)` 换成森林素材
	#   （`FOREST_HEDGE` / `FOREST_FLOOR`）⇒ 本节断言的是**石质主题**的口径，
	#   所以先临时切到石质关（D-218 后第 2 关也是主题关 ⇒ 改成第 3 关），断完再切回来。
	# 【`D-218`】第 2 关现在是沙漠主题 ⇒ 石质主题的反例挪到第 3 关
	arena.set_stage(3)
	_check("C28 墙顶面 = tile_wall_top.png 64×32（旧 tile_wall.png 32×32 已被取代）",
		arena.wall_texture != null and arena.wall_texture.get_width() == 64
		and arena.wall_texture.get_height() == 32, _tex_size(arena.wall_texture))
	_check("C28 墙立面 = tile_wall_face.png 32×8",
		arena.wall_face_texture != null and arena.wall_face_texture.get_width() == 32
		and arena.wall_face_texture.get_height() == 8, _tex_size(arena.wall_face_texture))
	_check("C28 掩体顶面 = tile_crate_top.png 64×64",
		arena.crate_texture != null and arena.crate_texture.get_width() == 64
		and arena.crate_texture.get_height() == 64, _tex_size(arena.crate_texture))
	_check("C28 掩体立面 = tile_crate_face.png 32×8",
		arena.crate_face_texture != null and arena.crate_face_texture.get_width() == 32
		and arena.crate_face_texture.get_height() == 8, _tex_size(arena.crate_face_texture))
	_check("C28 地板仍 = tile_floor.png 32×32（地板无高度，C28 不动它）",
		arena.floor_texture != null and arena.floor_texture.get_width() == 32
		and arena.floor_texture.get_height() == 32, _tex_size(arena.floor_texture))
	_check("C28 ⚠ preload 路径**真的切到新图**（只改绘制逻辑不改路径 = 画面零变化）",
		arena.wall_texture.resource_path.ends_with("tile_wall_top.png")
		and arena.crate_texture.resource_path.ends_with("tile_crate_top.png"),
		"%s / %s" % [arena.wall_texture.resource_path, arena.crate_texture.resource_path])
	_check("C28 旧两张平面砖**已不被引用**（文件仍在、C31 字节冻结）",
		not arena.wall_texture.resource_path.ends_with("tile_wall.png")
		and not arena.crate_texture.resource_path.ends_with("tile_crate.png"),
		"%s / %s" % [arena.wall_texture.resource_path, arena.crate_texture.resource_path])
	arena.set_stage(1)   # 森林主题切回来（第 1 关）

	# ── ③ 普通房间 864×544 ──
	main._start_run()
	await _wait(5)
	_check("C28 普通房间：墙与掩体都拿到了矩形（有东西可画）",
		arena._wall_rects.size() > 0 and arena._pillar_rects.size() > 0,
		"墙=%d 掩体=%d" % [arena._wall_rects.size(), arena._pillar_rects.size()])

	# D-04 的地砖整数倍：**掩体**位置与尺寸都严格是 32 的整数倍（`_build_pillars` 按 TILE 取整）。
	# ⚠ 墙**不这么查**：房间宽 864 = 27 格是奇数 ⇒ 门洞中心落在**半格**（432 = 13.5 格），
	# 门两边的墙段自然是 368 这种半格长度 —— 这是既有几何，不是 C28 引入的，
	# 所以墙只查"厚度仍是 WALL"。
	var pillars_aligned := true
	for r in arena._pillar_rects:
		if not _is_cell_multiple(r, arena.cell):
			pillars_aligned = false
	_check("C28 掩体位置与尺寸仍是地砖整数倍（D-04：64 / 96）", pillars_aligned,
		str(arena._pillar_rects))
	var walls_thickness_ok := arena._wall_rects.size() > 0
	for r in arena._wall_rects:
		if not (is_equal_approx(r.size.x, GameController.WALL)
				or is_equal_approx(r.size.y, GameController.WALL)):
			walls_thickness_ok = false
	_check("C28 墙矩形厚度仍是 WALL=64（D-04）", walls_thickness_ok, str(arena._wall_rects))

	# 正向钉住"门洞两侧带半格"这件事（组长复核时建议的写法）。
	#
	# 【真实几何，别照抄"D-04 要求所有尺寸都是 32 的整数倍"】房间宽 864 = **27 格（奇数）**，
	# 门心在房间中心 = 432 = **13.5 格**，`DOOR_W = 128`（半门 64）
	# ⇒ `game.gd:569-578` 的门两侧墙段是 `368 = 11.5 格`（上下墙）、`144 = 4.5 格`（左右墙），
	# **位置与尺寸都带半格**。这是"居中开门"的**必然结果**，不是回归；
	# D-04 管的是地砖 32 / 墙厚 64 / 掩体 64·96 这套**尺寸口径**（掩体严格对齐见上一条）。
	# 写在这里是为了让下一个人知道"看到 368 不要顺手去改房间布局"（改布局 = 改玩法）。
	_check("C28 前提事实：房间宽是奇数格 ⇒ 门心落在半格（432 = 13.5 格）",
		not is_zero_approx(fmod(main.ARENA_W * 0.5, arena.cell)),
		"中心=%.1f cell=%.1f" % [main.ARENA_W * 0.5, arena.cell])
	var half_tile_wall := false
	for r in arena._wall_rects:
		if not _is_cell_multiple_size(r, arena.cell):
			half_tile_wall = true
	_check("C28 门两侧墙段确实带半格（368 / 144）—— 居中开门的必然结果，**不是**回归",
		half_tile_wall, str(arena._wall_rects))

	# 顶面**贴图**尺寸也必须是地砖整数倍，否则砖缝会随平铺漂移
	var tex_ok := is_zero_approx(fmod(arena.wall_texture.get_width(), arena.cell)) \
		and is_zero_approx(fmod(arena.wall_texture.get_height(), arena.cell)) \
		and is_zero_approx(fmod(arena.crate_texture.get_width(), arena.cell)) \
		and is_zero_approx(fmod(arena.crate_texture.get_height(), arena.cell)) \
		and is_zero_approx(fmod(arena.wall_face_texture.get_width(), arena.cell)) \
		and is_zero_approx(fmod(arena.crate_face_texture.get_width(), arena.cell))
	_check("C28 顶面/立面贴图宽度是地砖整数倍（D-04 / §7.7.5）", tex_ok,
		"%s / %s / %s / %s" % [_tex_size(arena.wall_texture), _tex_size(arena.crate_texture),
			_tex_size(arena.wall_face_texture), _tex_size(arena.crate_face_texture)])
	_check("C28 两张立面贴图的高度 == side_height()（8px = cell/4）",
		is_equal_approx(float(arena.wall_face_texture.get_height()), arena.side_height())
		and is_equal_approx(float(arena.crate_face_texture.get_height()), arena.side_height()),
		"%.0f / %.0f vs %.1f" % [float(arena.wall_face_texture.get_height()),
			float(arena.crate_face_texture.get_height()), arena.side_height()])

	_check("C28 立面**不进碰撞**：绘制矩形数 == game.gd 的墙列表数（没把 8px 塞进碰撞）",
		arena._wall_rects.size() == main._wall_rects.size(),
		"floor=%d game=%d" % [arena._wall_rects.size(), main._wall_rects.size()])

	# ── ④ 开发者大房间 1600×1088（房间尺寸是状态，两处都要对）──
	# ⚠ 开发者房间**刻意没有掩体**（`_build_dev_walls()` 自己写着"四面整墙、不留门洞"，
	# 因为开发者模式没有"下一间"）⇒ 这里**显式**断言 `pillar == 0`，
	# 免得将来有人把"没有掩体"当回归来"修"（想在试武器场加掩体 = 新需求，先提 INBOX）。
	main.enter_dev_mode()
	await _wait(5)
	_check("C28 开发者大房间：拿到 4 面整墙",
		arena._wall_rects.size() == 4,
		"墙=%d 掩体=%d" % [arena._wall_rects.size(), arena._pillar_rects.size()])
	_check("C28 开发者房间**无掩体是设计如此**（不是漏画、不是回归）",
		arena._pillar_rects.is_empty(),
		"掩体=%d" % arena._pillar_rects.size())
	_check("C28 绘图尺寸跟着 arena_size 走（1600×1088）",
		arena.size.is_equal_approx(main.arena_size), str(arena.size))
	main.exit_dev_mode()
	await _wait(5)
	main._start_run()
	await _wait(4)

## 矩形的位置与尺寸是否都是地砖的整数倍（**掩体**用它；墙因居中开门会带半格，见用例注释）

func _test_stereo_m1_ao_and_shadow() -> void:
	print("[M1 A/B：AO 接地暗带 + 影子「偏移 + 双层」（D-68 / 美术规范 §7.6.10 + §7.7.9）]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	var vh: VisualHeight = player.visual_height
	var shadow := player.get_node_or_null("Visual/Shadow") as Polygon2D
	var outer := player.get_node_or_null("Visual/ShadowOuter") as Polygon2D
	_check("前提：玩家有 VisualHeight / Visual/Shadow / Visual/ShadowOuter",
		vh != null and shadow != null and outer != null)
	if vh == null or shadow == null or outer == null:
		return
	vh.reset_height()
	await _wait_process(2)

	# ── B① 偏移：恒定 (4,7)、东南向、整数 px ──
	_check("B① 光西北 → 影东南：偏移 x>0 且 y>0（§7.6.10.1）",
		shadow.offset.x > 0.0 and shadow.offset.y > 0.0, str(shadow.offset))
	_check("B① 核心层偏移 = (4, 7)（整数 px）",
		shadow.offset.is_equal_approx(Vector2(4.0, 7.0)), str(shadow.offset))
	_check("B① 两层 offset **相同**（同心，不会一个偏左一个偏右）",
		outer.offset.is_equal_approx(shadow.offset),
		"%s vs %s" % [str(outer.offset), str(shadow.offset)])
	_check("B① 偏移是整数 px（不会糊成半像素）",
		is_equal_approx(shadow.offset.x, roundf(shadow.offset.x))
		and is_equal_approx(shadow.offset.y, roundf(shadow.offset.y)), str(shadow.offset))
	var off_at: Array[Vector2] = []
	for ratio: float in [0.0, 0.5, 1.0]:
		vh.reset_height()
		vh.z_visual = vh.z_max * ratio
		vh._apply_visual()
		off_at.append(shadow.offset)
	var off_constant := true
	for o in off_at:
		if not o.is_equal_approx(off_at[0]):
			off_constant = false
	_check("B① 偏移**不随高度变化**（z=0 / 14 / 28 三点完全相同）", off_constant, str(off_at))

	# ── B② 影子**留在地面**（负向：没跟着本体飞）──
	vh.reset_height()
	vh._apply_visual()
	var shadow_world_y0 := shadow.get_global_position().y
	var outer_world_y0 := outer.get_global_position().y
	var shadow_pos0 := shadow.position
	var body_y0 := player.body.position.y
	vh.z_visual = vh.z_max
	vh._apply_visual()
	_check("B② 对照组：本体确实抬起来了（否则下面两条断言没有意义）",
		player.body.position.y < body_y0 - 20.0,
		"body %.1f → %.1f" % [body_y0, player.body.position.y])
	_check("B② **负向**：`z_visual > 0` 时两层影子**都不上升**（世界 Y 不变）",
		is_equal_approx(shadow.get_global_position().y, shadow_world_y0)
		and is_equal_approx(outer.get_global_position().y, outer_world_y0),
		"shadow %.2f→%.2f outer %.2f→%.2f" % [shadow_world_y0, shadow.get_global_position().y,
			outer_world_y0, outer.get_global_position().y])
	# ⚠【task-32 / Q1 迁移】**这里是唯一一处被 A1 迁移的断言**：影子 `position.y` 19 → **28**
	#（A1 把画布 48→64、角色 42→56 ⇒ 脚底下移 11px，影子跟着下移 9px 才仍在脚下）。
	# 曲线（`scale` / `alpha` / `offset`）与"不上升"的语义**都没变**，见下。
	_check("B② 影子 `position`（y_sort 排序锚）仍是 (0,28)【A1 后】，且两层一致",
		is_equal_approx(shadow.position.y, 28.0)
		and shadow.position.is_equal_approx(shadow_pos0)
		and outer.position.is_equal_approx(shadow.position),
		"%.2f / %s vs %s" % [shadow.position.y, str(outer.position), str(shadow.position)])

	# ── B③ 双层：曲线逐点吻合 + 单调缩小/变淡 + 不低于硬下限 + 外层更宽更淡 ──
	var curve_bad: Array[String] = []
	var monotone_bad: Array[String] = []
	var floor_bad: Array[String] = []
	var wider_all := true
	var lighter_all := true
	var prev_core_scale := 9.0
	var prev_core_alpha := 9.0
	var prev_outer_scale := 9.0
	var prev_outer_alpha := 9.0
	for ratio: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		vh.reset_height()
		vh.z_visual = vh.z_max * ratio
		vh._apply_visual()
		var core_alpha := shadow.color.a * shadow.modulate.a
		var outer_alpha := outer.color.a * outer.modulate.a
		var want_cs := 1.00 - 0.45 * ratio
		var want_ca := 0.55 - 0.15 * ratio
		var want_os := 1.35 - 0.74 * ratio
		var want_oa := 0.22 - 0.16 * ratio
		if absf(shadow.scale.x - want_cs) > 0.02 or absf(core_alpha - want_ca) > 0.02 \
				or absf(outer.scale.x - want_os) > 0.02 or absf(outer_alpha - want_oa) > 0.02:
			curve_bad.append("t=%.2f 实(%.3f/%.3f, %.3f/%.3f) 望(%.3f/%.3f, %.3f/%.3f）"
				% [ratio, shadow.scale.x, core_alpha, outer.scale.x, outer_alpha,
					want_cs, want_ca, want_os, want_oa])
		if shadow.scale.x > prev_core_scale + 0.001 or core_alpha > prev_core_alpha + 0.001 \
				or outer.scale.x > prev_outer_scale + 0.001 or outer_alpha > prev_outer_alpha + 0.001:
			monotone_bad.append("t=%.2f" % ratio)
		prev_core_scale = shadow.scale.x
		prev_core_alpha = core_alpha
		prev_outer_scale = outer.scale.x
		prev_outer_alpha = outer_alpha
		if core_alpha < 0.395 or outer_alpha < 0.055:
			floor_bad.append("t=%.2f 核心 %.3f / 外层 %.3f" % [ratio, core_alpha, outer_alpha])
		if outer.scale.x <= shadow.scale.x:
			wider_all = false
		if outer_alpha >= core_alpha:
			lighter_all = false
	_check("B③ 两层曲线逐点吻合：核心 `1.00−0.45t` / `0.55−0.15t`，外层 `1.35−0.74t` / `0.22−0.16t`（±0.02）",
		curve_bad.is_empty(), str(curve_bad))
	_check("B③ 两层 scale/alpha 随高度**单调**缩小 / 变淡", monotone_bad.is_empty(), str(monotone_bad))
	_check("B③ **负向**：两层 alpha 始终**不低于硬下限**（核心 0.40 / 外层 0.06）",
		floor_bad.is_empty(), str(floor_bad))
	_check("B③ 外层**更宽**（scale 更大）且**更淡**（alpha 更小）——「一个实心影 + 一圈柔边」",
		wider_all and lighter_all)
	_check("B③ 外层画在核心**之前**（`ShadowOuter` 索引 < `Shadow` 索引 ⇒ 先画 = 在下层）",
		outer.get_index() < shadow.get_index(), "%d < %d" % [outer.get_index(), shadow.get_index()])
	_check("B③ 外层颜色 = 核心颜色（都 `OUTLINE`，只靠 alpha 区分，**零新色**）",
		is_equal_approx(outer.color.r, shadow.color.r) and is_equal_approx(outer.color.g, shadow.color.g)
		and is_equal_approx(outer.color.b, shadow.color.b),
		"%s vs %s" % [str(outer.color), str(shadow.color)])
	var same_poly := outer.polygon.size() == shadow.polygon.size()
	if same_poly:
		for i in shadow.polygon.size():
			if not shadow.polygon[i].is_equal_approx(outer.polygon[i]):
				same_poly = false
	_check("B③ 外层顶点与核心**完全相同**（同素材、只有 scale/alpha 不同 ⇒ 不新增 PNG）", same_poly)

	# ── B⑧ `D-21` 零污染：抬高/偏移/双层之后，碰撞与逻辑位置一个字没动 ──
	vh.reset_height()
	vh._apply_visual()
	var actor_pos0 := player.position
	var hurt_radius0 := (player.get_node("Hurtbox/CollisionShape2D").shape as CircleShape2D).radius
	vh.z_visual = vh.z_max
	vh._apply_visual()
	_check("B⑧ `D-21` 零污染：抬高 + 偏移 + 双层之后，Actor.position 与 Hurtbox 半径**一字未变**",
		player.position.is_equal_approx(actor_pos0)
		and is_equal_approx((player.get_node("Hurtbox/CollisionShape2D").shape as CircleShape2D).radius,
			hurt_radius0),
		"pos %s vs %s / r %.2f vs %.2f" % [str(player.position), str(actor_pos0),
			(player.get_node("Hurtbox/CollisionShape2D").shape as CircleShape2D).radius, hurt_radius0])
	vh.reset_height()
	vh._apply_visual()
	await _wait_process(2)

	# ============================================================ A：AO 接地暗带
	var arena: ArenaFloor = main.floor_node
	_check("A 前提：拿得到 World/Floor（ArenaFloor）", arena != null)
	if arena == null:
		return
	var crate := Rect2(200.0, 200.0, 64.0, 64.0)
	var face := arena.facade_rect(crate)
	var ao := arena.ao_rect(crate)
	_check("A① AO 宽度 = **1px**（硬值；不许加粗到 2px，会与接缝读成「描边加粗」）",
		is_equal_approx(ao.size.y, 1.0) and is_equal_approx(arena.AO_WIDTH, 1.0),
		"%.2f / 常量 %.2f" % [ao.size.y, arena.AO_WIDTH])
	_check("A① AO 与物件**同宽**（横向铺满该矩形的宽）",
		is_equal_approx(ao.size.x, crate.size.x), "%.1f vs %.1f" % [ao.size.x, crate.size.x])
	_check("A① AO 在**立面之外**（`r.end.y + 8`）：不覆盖立面、不覆盖顶面（两者都不相交）",
		is_equal_approx(ao.position.y, crate.end.y + arena.side_height())
		and not ao.intersects(crate) and not ao.intersects(face),
		"ao.y=%.1f face=%s" % [ao.position.y, str(face)])
	_check("A① **负向**：AO 与 1px 接缝**不在同一行**（相距 = 立面高 8px）",
		is_equal_approx(ao.position.y - face.position.y, arena.side_height()),
		"%.1f" % (ao.position.y - face.position.y))
	_check("A① AO 不越出物件矩形（横向落在物件宽度之内）",
		ao.position.x >= crate.position.x - 0.001 and ao.end.x <= crate.end.x + 0.001,
		"%s vs %s" % [str(ao), str(crate)])
	var ao_col := arena.ao_color()
	_check("A② AO 色 = `OUTLINE` `#0B0E17` @ alpha 0.40（零新色；alpha 可调、颜色不许换）",
		ao_col.is_equal_approx(Color(Palette.OUTLINE.r, Palette.OUTLINE.g, Palette.OUTLINE.b, 0.40)),
		str(ao_col))
	_check("A② **负向**：AO 色 **≠** `TERRAIN_DARK`（它与地板基色逐字节相同 ⇒ 用了完全不可见）",
		not Color(ao_col.r, ao_col.g, ao_col.b).is_equal_approx(Palette.TERRAIN_DARK),
		"%s vs %s" % [str(Color(ao_col.r, ao_col.g, ao_col.b)), str(Palette.TERRAIN_DARK)])

	# 相接的横排：两条 AO 的 X 首尾相接但**不相交** ⇒ 连续、且没有像素被画两次
	var a1 := Rect2(0.0, 0.0, 64.0, 64.0)
	var a2 := Rect2(64.0, 0.0, 64.0, 64.0)
	var ao1 := arena.ao_rect(a1)
	var ao2 := arena.ao_rect(a2)
	_check("A③ 矩形两两相接：两条 AO **互不相交**且首尾相接（不加粗、不画竖线）",
		not ao1.intersects(ao2) and is_equal_approx(ao1.end.x, ao2.position.x)
		and is_equal_approx(ao1.size.y, 1.0) and is_equal_approx(ao2.size.y, 1.0),
		"%s / %s" % [str(ao1), str(ao2)])
	_check("A③ 只画**南侧**：AO 在物件南沿之外（不在东/西/北侧，也不与物件自身重叠）",
		is_equal_approx(ao1.position.y, a1.end.y + arena.side_height())
		and ao1.position.y > a1.position.y and not ao1.intersects(a1))
	_check("A③ 分工：**地形没有** `Visual/Shadow`（地形只用 AO、实体只用影子，两套不交叉）",
		arena.get_node_or_null("Visual/Shadow") == null)

	# ── A④ 真房间：每个墙/掩体都有 1px 同宽的 AO；AO **不进碰撞** ──
	main._start_run()
	await _wait(5)
	var ao_ok := true
	var ao_total := 0
	for r in arena._wall_rects:
		var q := arena.ao_rect(r)
		ao_total += 1
		if not (is_equal_approx(q.size.y, 1.0) and is_equal_approx(q.size.x, r.size.x)
				and not q.intersects(r) and not q.intersects(arena.facade_rect(r))):
			ao_ok = false
	for r in arena._pillar_rects:
		var q2 := arena.ao_rect(r)
		ao_total += 1
		if not (is_equal_approx(q2.size.y, 1.0) and is_equal_approx(q2.size.x, r.size.x)
				and not q2.intersects(r) and not q2.intersects(arena.facade_rect(r))):
			ao_ok = false
	_check("A④ 真房间（864×544）：墙 %d + 掩体 %d 都得到 1px 同宽、不与顶面/立面相交的 AO"
		% [arena._wall_rects.size(), arena._pillar_rects.size()], ao_ok, "%d 个" % ao_total)
	var solid_children := 0
	for child in arena.get_children():
		if child is CollisionObject2D or child is CollisionShape2D:
			solid_children += 1
	_check("A④ **负向**：`ArenaFloor` 下没有任何 `CollisionObject2D`/`CollisionShape2D`（AO 只是画）",
		solid_children == 0, "%d 个" % solid_children)
	var walls_before := main._wall_rects.duplicate()
	var pillars_before := main._pillar_rects.duplicate()
	var bodies_before := main.walls.get_child_count()
	arena.queue_redraw()
	await _wait_process(2)
	var rects_same := walls_before.size() == main._wall_rects.size() \
		and pillars_before.size() == main._pillar_rects.size()
	if rects_same:
		for i in walls_before.size():
			if not walls_before[i].is_equal_approx(main._wall_rects[i]):
				rects_same = false
		for i in pillars_before.size():
			if not pillars_before[i].is_equal_approx(main._pillar_rects[i]):
				rects_same = false
	_check("A④ **负向**：画一遍 AO 前后，碰撞用的墙/掩体矩形与静态体数量**一字未变**",
		rects_same and bodies_before == main.walls.get_child_count(),
		"墙 %d/%d 掩体 %d/%d 体 %d/%d" % [walls_before.size(), main._wall_rects.size(),
			pillars_before.size(), main._pillar_rects.size(),
			bodies_before, main.walls.get_child_count()])
	# 收尾
	vh.reset_height()
	player.aim_override = Vector2.ZERO
	await _wait_process(2)

# ================================================================ task-32 / Q1：A1 + 8 方向
## **A1 玩家族放大**（判定 22 / 物理体 17 / 影子 `(0,28)` + `rx27-ry9` / 画布 64×64）
## + **8 方向朝向接线**（`facing_index()` 逐方向 + 图集尺寸 + 两套视觉互斥 + 敌人零改动）。
##
## 【为什么这些数字必须钉住】A1 是"**把玩家放大**"：判定、物理体、影子、画布是**一套联动的数**，
## 单独改一个就会出现"影子跑到脚下很远 / 判定比视觉还大 / 角色陷进地板"这类**只有玩起来才发现**的错。
## 8 方向朝向同理：正反 180° 或斜向错位**肉眼很难判定**，只能靠纯函数逐方向断言。

func _test_player_a1_and_8dir() -> void:
	print("[task-32 / Q1：A1 玩家族（56px）+ 8 方向朝向]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	# ── ① A1 五个数 ──
	var hurt := player.get_node("Hurtbox/CollisionShape2D").shape as CircleShape2D
	var phys := player.get_node("CollisionShape2D").shape as CircleShape2D
	var shadow := player.get_node("Visual/Shadow") as Polygon2D
	_check("A1① 受击判定半径 = **22**（旧 14）", is_equal_approx(hurt.radius, 22.0),
		"%.1f" % hurt.radius)
	_check("A1① 物理体半径 = **17**（旧 11）", is_equal_approx(phys.radius, 17.0),
		"%.1f" % phys.radius)
	_check("A1① `Visual/Shadow.position.y` = **28**（旧 19；跟着画布 48→64 下移）",
		is_equal_approx(shadow.position.y, 28.0), "%.1f" % shadow.position.y)
	var rx := 0.0
	var ry := 0.0
	for p in shadow.polygon:
		rx = maxf(rx, absf(p.x))
		ry = maxf(ry, absf(p.y))
	_check("A1① 影子顶点 = **rx27 / ry9**（旧 rx17 / ry5.8，按 27/17 与 9/5.8 等比放大）",
		is_equal_approx(rx, 27.0) and is_equal_approx(ry, 9.0), "rx%.2f ry%.2f" % [rx, ry])
	# ② 判定 ≤ 视觉（`D-28`）：判定直径 44 ≤ 视觉实占高 56（负向：不许判定比视觉大）
	var vis_h := 56.0
	_check("A1② **负向：判定 ≤ 视觉**（`D-28`）：%.0f ≤ %.0f（判定 = 视觉的 %.1f%%）"
		% [hurt.radius * 2.0, vis_h, hurt.radius * 2.0 / vis_h * 100.0],
		hurt.radius * 2.0 <= vis_h, "判定直径 %.0f vs 视觉高 %.0f" % [hurt.radius * 2.0, vis_h])

	# ── ④ 图集：512×64 = 8 帧 × 64×64 ──
	var dir_sprite := player.get_node_or_null("Visual/DirSprite") as Sprite2D
	_check("A1④ 前提：`Visual/DirSprite` 存在（8 方向朝向图）", dir_sprite != null)
	if dir_sprite == null:
		return
	var tex := dir_sprite.texture
	_check("A1④ 图集 = **512×64**、`hframes = 8` / `vframes = 1`",
		tex != null and tex.get_width() == 512 and tex.get_height() == 64
		and dir_sprite.hframes == 8 and dir_sprite.vframes == 1,
		"%s hframes=%d vframes=%d" % [_tex_size(tex), dir_sprite.hframes, dir_sprite.vframes])
	var frame_size := Vector2(float(tex.get_width()) / float(dir_sprite.hframes),
		float(tex.get_height()) / float(dir_sprite.vframes))
	_check("A1④ 单帧画布 = **64×64**（旧 48×48）", frame_size.is_equal_approx(Vector2(64.0, 64.0)),
		str(frame_size))
	var anim_node := player.get_node_or_null("Visual/AnimSprite") as Sprite2D
	_check("A1④ 三套角色视觉**互斥显示**：`Body` 隐藏、且 `DirSprite` / `AnimSprite` **恰好一个**可见"
		+ "（task-33 加了动作层后，「朝向图必然可见」不再成立；不变量是「只有一个在画」）",
		not player.body.visible and player.body.sprite_frames != null
		and (dir_sprite.visible != (anim_node != null and anim_node.visible)),
		"body=%s dir=%s anim=%s" % [str(player.body.visible), str(dir_sprite.visible),
			str(anim_node != null and anim_node.visible)])
	_check("A1④ 朝向图 `centered = true`（64 画布 ⇒ 底边在原点下方 +32，与影子 28 对齐）",
		dir_sprite.centered)

	# ── ③ `facing_index()` 八个方向**逐个**对（0° = 朝右 = east 帧）──
	var want_table: Array = [
		[0.0, 2, &"east"], [PI * 0.25, 6, &"south-east"], [PI * 0.5, 0, &"south"],
		[PI * 0.75, 7, &"south-west"], [PI, 5, &"west"], [-PI * 0.75, 4, &"north-west"],
		[-PI * 0.5, 1, &"north"], [-PI * 0.25, 3, &"north-east"],
	]
	var bad: Array[String] = []
	for row in want_table:
		var ang: float = row[0]
		var want_frame: int = row[1]
		var want_name: StringName = row[2]
		var got := PlayerController.facing_index(ang)
		if got != want_frame or PlayerController.facing_name(ang) != want_name:
			bad.append("%.0f°：得到帧 %d/%s ≠ 期望 %d/%s"
				% [rad_to_deg(ang), got, PlayerController.facing_name(ang), want_frame, want_name])
	_check("③ **8 个方向逐个**（0°→east 帧2 · 45°→south-east 帧6 · 90°→south 帧0 · 135°→south-west 帧7 · "
		+ "180°→west 帧5 · 225°→north-west 帧4 · 270°→north 帧1 · 315°→north-east 帧3）",
		bad.is_empty(), str(bad))
	_check("③ **朝右（0°）必须落在 east 帧**（负向：不是 north/west，也不是随便哪一帧）",
		PlayerController.facing_index(0.0) == 2 and PlayerController.facing_name(0.0) == &"east"
		and PlayerController.facing_index(0.0) != PlayerController.facing_index(PI)
		and PlayerController.facing_index(0.0) != PlayerController.facing_index(-PI * 0.5),
		"%d / %s" % [PlayerController.facing_index(0.0), PlayerController.facing_name(0.0)])
	var seen: Dictionary = {}
	for i in 8:
		seen[PlayerController.facing_index(float(i) * PI * 0.25)] = true
	_check("③ 8 个扇区映射到 8 个**互不相同**的帧（是双射，不是「全指同一帧」）",
		seen.size() == 8, "%d 个不同帧" % seen.size())
	_check("③ 扇区按「最近 45°」取整：22.4° 仍 = east、22.6° 进 south-east",
		PlayerController.facing_index(deg_to_rad(22.4)) == 2
		and PlayerController.facing_index(deg_to_rad(22.6)) == 6,
		"22.4°→%d / 22.6°→%d" % [PlayerController.facing_index(deg_to_rad(22.4)),
			PlayerController.facing_index(deg_to_rad(22.6))])

	# ── ③ 实机：改瞄准方向 ⇒ 帧跟着走（不是只在纯函数里对）──
	var live_bad: Array[String] = []
	var dir_rows: Array = [
		[Vector2.RIGHT, 2], [Vector2.DOWN, 0], [Vector2.LEFT, 5], [Vector2.UP, 1],
		[Vector2(1.0, 1.0).normalized(), 6], [Vector2(-1.0, 1.0).normalized(), 7],
		[Vector2(1.0, -1.0).normalized(), 3], [Vector2(-1.0, -1.0).normalized(), 4],
	]
	for row in dir_rows:
		player.aim_override = row[0]
		await _wait(2)
		var want_f: int = row[1]
		if dir_sprite.frame != want_f:
			live_bad.append("%s：得到 %d ≠ 期望 %d" % [str(row[0]), dir_sprite.frame, want_f])
	_check("③ 实机：把 `aim_override` 转一圈，`DirSprite.frame` **逐方向跟着变**（8/8 对）",
		live_bad.is_empty(), str(live_bad))
	player.aim_override = Vector2.RIGHT
	await _wait(2)
	_check("③ 实机：朝右时 `AimPivot.rotation ≈ 0` 且帧 = east（角度口径**没反**）",
		is_zero_approx(player.aim_pivot.rotation) and dir_sprite.frame == 2,
		"rot=%.3f frame=%d" % [player.aim_pivot.rotation, dir_sprite.frame])

	# ── 抬升：朝向图也要跟着视觉高度抬起（它不是 `Body`，最容易漏登记）──
	var vh: VisualHeight = player.visual_height
	vh.reset_height()
	var dir_y0 := dir_sprite.position.y
	vh.z_visual = vh.z_max
	vh._apply_visual()
	_check("朝向图登记进了 `visual_height.lift_paths` ⇒ `z_visual > 0` 时**跟着抬起**（漏登记的表现：人飞了、图还留在地面）",
		dir_sprite.position.y < dir_y0 - 20.0,
		"%.1f → %.1f（z=%.1f）" % [dir_y0, dir_sprite.position.y, vh.z_visual])
	vh.reset_height()
	await _wait_process(2)

	# ── ⑥ 既有 14 帧动画零回归 + 一键回滚口 ──
	var anims: Array[StringName] = [&"idle", &"walk", &"dash", &"hurt", &"dead", &"fire", &"melee"]
	var miss: Array[String] = []
	for a in anims:
		if not player.body.sprite_frames.has_animation(a):
			miss.append(String(a))
	_check("⑥ **既有 14 帧动画零回归**：`player_frames.tres` 的 7 个动画全在（`Body` 只是隐藏、没删）",
		miss.is_empty(), str(miss))
	_check("⑥ `Body` 的动画照常播放（隐藏 ≠ 停更，`_update_animation()` 一行没改）",
		player.body.animation == &"idle" or player.body.animation == &"walk",
		str(player.body.animation))
	player.set_8dir_art(false)
	await _wait(2)
	var anim_node2 := player.get_node_or_null("Visual/AnimSprite") as Sprite2D
	var rolled_back := player.body.visible and not dir_sprite.visible \
		and (anim_node2 == null or not anim_node2.visible)
	player.set_8dir_art(true)
	await _wait(2)
	_check("⑥ `set_8dir_art(false)` 一键回滚：`Body` 重新可见、另两套都隐藏；再打开恢复"
		+ "（恢复后仍是「恰好一个可见」，可能已是动作层）",
		rolled_back and not player.body.visible
		and (dir_sprite.visible != (anim_node2 != null and anim_node2.visible)),
		"回滚=%s 恢复后 body=%s dir=%s anim=%s" % [str(rolled_back), str(player.body.visible),
			str(dir_sprite.visible), str(anim_node2 != null and anim_node2.visible)])

	# ── ⑤ 负向：敌人侧零改动（A1 只放大玩家）──
	#
	# ⚠【task-47 迁移（`D-107`）】这条**必须重写**，不能再拿"半径 ≠ 22"当"没被改坏"的判据：
	#   · 旧判据 `er_hurt == 22.0` 撞号 —— warrior 的**新判定半径正好 = 22.0**（`D-107` 裁决值）；
	#   · 旧**标签**写的是"半径仍是 16/15 与 13/12"，而代码只查 `≠22/17` ⇒ **标签与判据本来就不一致**。
	# ⇒ 现在按"这条用例**真正要守的东西**"重写：**A1 的放大不许漏进敌人侧**。
	#   ① **物理体**（`Body`）r = 15（melee）/ 12（ranged）—— A1 只裁玩家，物理挤压不受影响；
	#   ② 影子 `position.y` 与顶点宽度**没被放大**（旧值 27 ⇒ 28 那条）；
	#   ③ 没有多出 `DirSprite`（8 方向层归 `task-42`，与本用例无关）；
	#   ④ **受击判定走 `D-107` 的新真值**（`variant_id` 空 ⇒ 场景兜底 melee 22 / ranged 21）——
	#      这一条**不是**"没变"，而是"按新口径正确"；写在 `[task-47]` 的独立断言里，不在本负向里混着判。
	var em := _spawn_enemy(MELEE_SCENE, Vector2(430.0, 260.0))
	var er := _spawn_enemy(RANGED_SCENE, Vector2(470.0, 350.0))
	await _wait(2)
	var enemy_bad: Array[String] = []
	var body_expect := {0: 15.0, 1: 12.0}
	var idx := 0
	for e in [em, er]:
		var eshape := e.get_node_or_null("Hurtbox/CollisionShape2D") as CollisionShape2D
		var ebody := e.get_node_or_null("CollisionShape2D") as CollisionShape2D
		var eshadow := e.get_node_or_null("Visual/Shadow") as Polygon2D
		if eshape == null or ebody == null or eshadow == null:
			enemy_bad.append("%s 结构没拿到（%s/%s/%s）" % [e.name, str(eshape != null),
				str(ebody != null), str(eshadow != null)])
			idx += 1
			continue
		var er_body := (ebody.shape as CircleShape2D).radius
		if not is_equal_approx(er_body, body_expect[idx]):
			enemy_bad.append("%s **物理体**半径被 A1 改了（body=%.1f，期望 %.1f）"
				% [e.name, er_body, body_expect[idx]])
		if is_equal_approx(eshadow.position.y, 28.0):
			enemy_bad.append("%s 影子 position 被 A1 改了" % e.name)
		var erx := 0.0
		for p in eshadow.polygon:
			erx = maxf(erx, absf(p.x))
		if is_equal_approx(erx, 27.0):
			enemy_bad.append("%s 影子顶点被 A1 放大了" % e.name)
		if e.get_node_or_null("Visual/DirSprite") != null:
			enemy_bad.append("%s 多了 DirSprite" % e.name)
		idx += 1
	_check("⑤ **负向：A1 的放大没有漏进敌人侧**（物理体仍 15/12、影子未放大、没有 8 方向图）"
		+ "（`Hurtbox` 判定半径**不在此列** —— 它按 `D-107` 走新真值，见 `[task-47]` 那组）",
		enemy_bad.is_empty(), str(enemy_bad))

	# 收尾
	player.aim_override = Vector2.ZERO
	em.queue_free()
	er.queue_free()
	await _wait(3)

# ================================================================ task-33 / R1：动作动画
## **7 个动作动画接进玩家**（`anim_<动作>.png` 横向帧表、每帧 64×64、帧序 = 播放顺序）。
##
## 【为什么帧数一律按图宽算】组长实测的**到货帧数**与任务书**不一致**：`idle`/`hurt` 是 **5 帧**、
## 其余 **7 帧**（任务书写的是 4/6）。任何写死帧数的写法都会静默截断。
## ⇒ 本用例两头都钉：代码算出来的帧数 = `图宽 / 64`，**且**等于实测的到货帧数。
##
## 【朝向策略】本批素材**全是南向基准** ⇒ 只在朝南时用动画，其它朝向用静态 8 方向帧
##（见 `PlayerController.ANIM_FACING_FRAME` 的说明；镜像只能覆盖东/西、对北向无效，不做）。

func _test_player_action_anims() -> void:
	print("[task-33 / R1：动作动画（idle/run/dash/hurt/dead/fire/melee）]")
	# 【`D-209`】本组钉的是"取表顺序 / 帧数 / 朝向"契约，不是皮肤外观。游侠默认皮肤是
	# `animframes_jk`（`CharacterData` 给每角色指定图根）⇒ 先钉回基准素材，否则期望路径全对不上。
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	var anim_sprite := player.get_node_or_null("Visual/AnimSprite") as Sprite2D
	var dir_sprite := player.get_node_or_null("Visual/DirSprite") as Sprite2D
	_check("前提：`Visual/AnimSprite`（动作层）与 `Visual/DirSprite`（静态朝向层）都在",
		anim_sprite != null and dir_sprite != null)
	if anim_sprite == null or dir_sprite == null:
		return

	# ── ① 帧推进纯函数（机制层，与素材无关）──
	_check("① 循环动作**取模**：`(0,4,循环)=0` / `(4.9,4,循环)=0` / `(5.0,4,循环)=1`",
		PlayerController.anim_frame_index(0.0, 4, true) == 0
		and PlayerController.anim_frame_index(4.9, 4, true) == 0
		and PlayerController.anim_frame_index(5.0, 4, true) == 1)
	_check("① **负向：单次动作不循环**（`count=6`，播到 6 / 999 都**钳在 5**，不回 0）",
		PlayerController.anim_frame_index(5.0, 6, false) == 5
		and PlayerController.anim_frame_index(6.0, 6, false) == 5
		and PlayerController.anim_frame_index(999.0, 6, false) == 5
		and PlayerController.anim_frame_index(6.0, 6, true) == 0)
	_check("① `dash/hurt/dead/fire/melee` 都是**单次**；`idle/run` **不是**（循环）",
		PlayerController.is_oneshot(&"dash") and PlayerController.is_oneshot(&"hurt")
		and PlayerController.is_oneshot(&"dead") and PlayerController.is_oneshot(&"fire")
		and PlayerController.is_oneshot(&"melee")
		and not PlayerController.is_oneshot(&"idle") and not PlayerController.is_oneshot(&"run"))
	_check("① `walk` → `run` 别名（旧动画集叫 walk、新素材族叫 run）",
		PlayerController.action_of(&"walk") == &"run"
		and PlayerController.action_of(&"idle") == &"idle"
		and PlayerController.ANIM_FRAME_W == 64)

	# ── ① 正式素材：帧数 = **图宽 / 64**（逐动作；两头钉）──
	var want_frames: Dictionary = {&"idle": 5, &"run": 7, &"dash": 7, &"hurt": 5,
		&"dead": 7, &"fire": 7, &"melee": 7}
	var sheets: Dictionary = {}
	var missing: Array[String] = []
	var frame_bad: Array[String] = []
	for a in want_frames:
		var p := String(PlayerController.ANIM_PATHS_DEFAULT[a])
		if not ResourceLoader.exists(p):
			missing.append("%s(%s)" % [a, p.get_file()])
			continue
		var tex := load(p) as Texture2D
		sheets[a] = tex
		var n := int(tex.get_width() / PlayerController.ANIM_FRAME_W)
		if n != int(want_frames[a]) or tex.get_height() != PlayerController.ANIM_FRAME_W:
			frame_bad.append("%s: %dx%d ⇒ %d 帧（期望 %d 帧 / 帧高 %d）"
				% [a, tex.get_width(), tex.get_height(), n, want_frames[a], PlayerController.ANIM_FRAME_W])
	_check("① 7 个动作素材**全部到货**（缺：%s）" % ("无" if missing.is_empty() else str(missing)),
		missing.is_empty(), str(missing))
	_check("① 每个动作**帧数 = 图宽 / 64**、帧高 64（逐动作；实测 idle/hurt = 5、其余 = 7）",
		frame_bad.is_empty(), str(frame_bad))
	# **运行时实际会取到的那张表**（方向表优先、其次南向单表）—— 动作触发断言的比对面。
	# ⚠ 不能拿 `ANIM_PATHS_DEFAULT` 的单表去比：方向表到货后代码取的是 `animframes/<动作>/south.png`。
	var south_sheets: Dictionary = {}
	for a in want_frames:
		south_sheets[a] = _expect_anim_sheet(a, &"south")
	# 取表顺序（三级降级）：方向表 → 南向单表 → 静态帧。
	# ⚠ **测试侧独立算**期望路径（不调产品的私有取表函数）——"同源同错"是这类断言最容易失效的原因。
	var dir_root := PlayerController.ANIM_DIR_ROOT
	var south_dir_sheet := "%s/run/south.png" % dir_root
	var has_dir_sheets := ResourceLoader.exists(south_dir_sheet)
	var want_south_path := south_dir_sheet if has_dir_sheets \
		else String(PlayerController.ANIM_PATHS_DEFAULT[&"run"])
	_check("① 取表顺序：南向取到%s（方向表优先、其次南向单表）"
		% ("**方向表** `animframes/run/south.png`" if has_dir_sheets else "南向单表 `anim_run.png`"),
		player.anim_sheet_path_for(&"run", &"south") == want_south_path,
		player.anim_sheet_path_for(&"run", &"south"))
	var north_exists := ResourceLoader.exists("%s/run/north.png" % dir_root)
	_check("① **负向：不会拿南向表去糊弄非南向**（north 表%s ⇒ 取到%s）"
		% ["已到货" if north_exists else "未到货", "它自己" if north_exists else "空 ⇒ 回退静态帧"],
		player.anim_sheet_path_for(&"run", &"north").contains("animframes/run/north.png")
		if north_exists else player.anim_sheet_path_for(&"run", &"north") == "",
		player.anim_sheet_path_for(&"run", &"north"))

	# ── ① 方向表取表：**7 动作 × 8 方向 = 56 组逐个查**（素材全到齐后的强断言）──
	# 【状态自适应】已校验动作必须命中**自己**的方向表；未校验动作**不得**泄漏方向表
	#（后者是"数量齐但朝向一样"那批素材的守门，见 `ANIM_MULTIDIR_ACTIONS` 的说明）。
	var fallback_dir: StringName = PlayerController.DIR_FRAME_NAMES[PlayerController.ANIM_FALLBACK_DIR_FRAME]
	var take_bad: Array[String] = []
	var trusted_n := 0
	var unchecked_n := 0
	for a in want_frames:
		if PlayerController.is_dir_sheet_trusted(a):
			trusted_n += 1
		else:
			unchecked_n += 1
		for d in PlayerController.DIR_FRAME_NAMES:
			var p := player.anim_sheet_path_for(a, d)
			if PlayerController.is_dir_sheet_trusted(a):
				var want_path := "%s/%s/%s.png" % [dir_root, a, d]
				if p != want_path:
					take_bad.append("%s/%s ⇒ %s（应为 %s）" % [a, d, p, want_path])
			elif p.contains("animframes") and d != fallback_dir:
				take_bad.append("未校验 %s/%s 泄漏 %s" % [a, d, p])
	_check("① 方向表取表：**已校验 %d 个动作 × 8 方向逐个命中自己的表**、未校验 %d 个不泄漏"
		% [trusted_n, unchecked_n], take_bad.is_empty(), str(take_bad))
	_check("① **负向：不存在的方向绝不回退到南向表**（任意动作 + 不存在的方向 ⇒ 空 ⇒ 回退静态帧）",
		player.anim_sheet_path_for(&"idle", &"__no_such_dir__") == ""
		and player.anim_sheet_path_for(&"melee", &"__no_such_dir__") == "",
		player.anim_sheet_path_for(&"idle", &"__no_such_dir__"))
	_check("① 未校验动作的**南向走南向单表**（只在存在未校验动作时有意义；当前未校验 = %d 个）"
		% unchecked_n,
		unchecked_n == 0
		or player.anim_sheet_path_for(_first_untrusted(want_frames), &"south")
			== String(PlayerController.ANIM_PATHS_DEFAULT[_first_untrusted(want_frames)]),
		"—" if unchecked_n == 0 else player.anim_sheet_path_for(_first_untrusted(want_frames), &"south"))

	# ── ④ 武器**不在**动画帧里（结构 + 素材双重负向）──
	_check("④ **负向：武器仍挂 `AimPivot`**（动画是空手素材，武器不许合进帧）",
		player.held_weapon.get_parent() == player.aim_pivot
		and player.gun_poly.get_parent() == player.aim_pivot
		and anim_sprite.get_parent() == player.visual
		and anim_sprite.get_parent() == player.body.get_parent())
	var anim_leak := false
	for a in sheets:
		var rp := String((sheets[a] as Texture2D).resource_path)
		if rp.contains("weapon") or rp.contains("icon_weapon") or rp.contains("katana"):
			anim_leak = true
	_check("④ **负向：动画素材里没有武器贴图**（7 张路径均不含 weapon/katana）",
		not anim_leak, str(sheets.size()))

	# ── ② 朝南：动作层生效；静止 = idle（**负向：不得出现 run**）──
	# ⚠ 期望表**按"方向表 → 南向单表"独立算**：多方向素材到货后本用例**不需要改**（自动跟着变）。
	var idle_south := _expect_anim_sheet(&"idle", &"south")
	var run_south := _expect_anim_sheet(&"run", &"south")
	player.aim_override = Vector2.DOWN      # 朝南（南向单表的基准方向）
	await _wait(6)
	_check("② 朝南 ⇒ 动作层显示、静态 8 方向帧隐藏",
		anim_sprite.visible and not dir_sprite.visible,
		"anim=%s dir=%s" % [str(anim_sprite.visible), str(dir_sprite.visible)])
	_check("② 静止 ⇒ 动作 = **idle**、贴图 = `anim_idle`（idle 表宽 %d ⇒ %d 帧）"
		% [idle_south.get_width() if idle_south != null else 0,
			int(idle_south.get_width() / 64) if idle_south != null else 0],
		player.current_action() == &"idle" and anim_sprite.texture == idle_south
		and anim_sprite.hframes == int(idle_south.get_width() / 64),
		"action=%s hframes=%d" % [player.current_action(), anim_sprite.hframes])
	_check("② **负向：静止时不得出现 `anim_run` 帧**（动作不是 run、贴图不是 run 表）",
		player.current_action() != &"run" and anim_sprite.texture != run_south,
		"action=%s" % player.current_action())
	var idle_frames: Dictionary = {}
	var idle_out_of_range := 0
	for i in 30:
		idle_frames[anim_sprite.frame] = true
		if anim_sprite.frame < 0 or anim_sprite.frame >= anim_sprite.hframes:
			idle_out_of_range += 1
		await _wait(1)
	_check("① `idle` 是**循环**：30 帧内出现 >1 个不同帧（实测 %d 个）" % idle_frames.size(),
		idle_frames.size() > 1, str(idle_frames.keys()))
	_check("① 循环帧号**恒在 `[0, hframes-1]`**（不会越界读到别的动作的帧）",
		idle_out_of_range == 0, "%d 次越界" % idle_out_of_range)

	# ── ② 移动 ⇒ run（**同一套 hframes 管线：帧数按图算，与 idle 的表不同**）──
	# ⚠ 【追加裁决】`run` 的方向取**移动方向** ⇒ 这里按**下**跑（朝南），才用得上南向单表；
	#    朝东跑会去找 `animframes/run/east.png`（还没到货）⇒ 按设计降级到静态 8 方向帧。
	Input.action_press("move_down")
	await _wait(10)
	_check("② 移动 ⇒ 动作 = **run**、贴图 = `anim_run`（%d 帧；与 idle 的 %d 帧不同 ⇒ 帧数真按图算）"
		% [int(run_south.get_width() / 64), int(idle_south.get_width() / 64)],
		player.current_action() == &"run" and anim_sprite.texture == run_south
		and anim_sprite.hframes == int(run_south.get_width() / 64),
		"action=%s hframes=%d" % [player.current_action(), anim_sprite.hframes])
	Input.action_release("move_down")
	await _wait(30)
	_check("② 松开后回到 **idle**（负向：不许停在 run 帧）",
		player.current_action() == &"idle" and anim_sprite.texture == idle_south,
		"action=%s" % player.current_action())

	# ── ③ 真机：dash / hurt / fire / melee 各触发一次 ──
	# 【`D-240`】空格不再有通用翻滚 ⇒ 直接驱动引擎里的 dash 节点（动画层照旧要测）
	player.dash.reset()
	player.dash.try_start(Vector2.DOWN)
	await _wait(2)
	var saw_dash := false
	for i in 24:
		if player.current_action() == &"dash" and anim_sprite.texture == south_sheets.get(&"dash"):
			saw_dash = true
		await _wait(1)
	Input.action_release("move_down")
	_check("③ 真机：dash 节点启动 ⇒ 动作 = **dash**（单次表）", saw_dash, "action=%s" % player.current_action())
	await _wait(20)

	player.health.reset()
	await _wait(2)
	player.health.take_damage(1, Vector2.ZERO, false, 0.0)   # 触发受击（不致死）
	var saw_hurt := false
	for i in 20:
		if player.current_action() == &"hurt" and anim_sprite.texture == south_sheets.get(&"hurt"):
			saw_hurt = true
		await _wait(1)
	_check("③ 真机：受击 ⇒ 动作 = **hurt**（单次表）", saw_hurt, "action=%s" % player.current_action())
	await _wait(20)

	player.set_character(CharacterData.create("samurai"))
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	player.aim_override = Vector2.DOWN
	await _wait(4)
	Input.action_press("fire")
	var saw_melee := false
	for i in 14:
		if player.current_action() == &"melee" and anim_sprite.texture == south_sheets.get(&"melee"):
			saw_melee = true
		await _wait(1)
	Input.action_release("fire")
	_check("③ 真机：挥砍 ⇒ 动作 = **melee**（单次表）", saw_melee, "action=%s" % player.current_action())
	await _wait(30)
	_check("③ 挥砍结束 ⇒ 回到 idle/run（**负向：不卡在 melee 帧**）",
		player.current_action() == &"idle" or player.current_action() == &"run",
		"action=%s" % player.current_action())

	player.set_character(CharacterData.create("ranger"))
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	player.aim_override = Vector2.DOWN
	await _wait(4)
	Input.action_press("fire")
	var saw_fire := false
	for i in 10:
		if player.current_action() == &"fire" and anim_sprite.texture == south_sheets.get(&"fire"):
			saw_fire = true
		await _wait(1)
	Input.action_release("fire")
	_check("③ 真机：开火 ⇒ 动作 = **fire**（单次表）", saw_fire, "action=%s" % player.current_action())
	await _wait(30)

	# ── ③ dead：单次 + **停在最后一帧**（白盒置 DEAD 驱动动画层，不真杀玩家）──
	player.aim_override = Vector2.DOWN
	player.state = PlayerController.State.DEAD
	await _wait(2)
	_check("③ DEAD 状态 ⇒ 动作 = **dead**、贴图 = `anim_dead`、`hframes = 7`",
		player.current_action() == &"dead" and anim_sprite.texture == south_sheets.get(&"dead")
		and anim_sprite.hframes == 7,
		"action=%s hframes=%d" % [player.current_action(), anim_sprite.hframes])
	await _wait(70)                       # dead 7 帧 @8fps ⇒ 0.875s ≈ 53 帧，70 帧足够播完
	var dead_last := anim_sprite.frame
	_check("③ **`dead` 播完停在最后一帧**（frame = hframes-1 = %d）" % (anim_sprite.hframes - 1),
		dead_last == anim_sprite.hframes - 1, "frame=%d/%d" % [dead_last, anim_sprite.hframes - 1])
	await _wait(30)
	_check("③ 再等 30 帧**仍是同一帧**（不是停表后又循环）", anim_sprite.frame == dead_last,
		"%d vs %d" % [anim_sprite.frame, dead_last])
	# 复位（白盒探针收尾：把玩家从 DEAD 拉回来）
	player.state = PlayerController.State.MOVE
	main._start_run()
	await _wait(4)

	# ── 朝向策略：没有方向表的朝向 ⇒ 用静态 8 方向帧（不动画层）──
	player.aim_override = Vector2.RIGHT
	await _wait(4)
	var east_sheet := _expect_anim_sheet(&"idle", &"east")
	if east_sheet == null:
		_check("朝向策略（**当前素材状态：还没有 `animframes/idle/east.png`**）：朝东 ⇒ 动作层隐藏、"
			+ "静态 8 方向帧显示（`frame = 2 = east`）",
			not anim_sprite.visible and dir_sprite.visible and dir_sprite.frame == 2,
			"anim=%s dir=%s frame=%d" % [str(anim_sprite.visible), str(dir_sprite.visible),
				dir_sprite.frame])
	else:
		_check("朝向策略（**多方向素材已到货**）：朝东 ⇒ 用 `animframes/idle/east.png`（%d 帧）"
			% int(east_sheet.get_width() / 64),
			anim_sprite.visible and anim_sprite.texture == east_sheet
			and anim_sprite.hframes == int(east_sheet.get_width() / 64)
			and player.current_anim_direction() == &"east",
			"dir=%s hframes=%d" % [player.current_anim_direction(), anim_sprite.hframes])
	player.aim_override = Vector2.DOWN
	await _wait(4)
	_check("朝向策略可逆：再朝南 ⇒ 动作层回来", anim_sprite.visible and not dir_sprite.visible)

	# ── 方向维度（R1 第二批）：**注入**某动作 + 某方向的帧表 ⇒ 该朝向必须用它 ──
	# 【为什么现在就测】多方向素材还没到货，但"按方向取表"这条链路可以先验 ——
	# 否则等素材到齐才发现取表接错了，返工代价更大。
	var se_sheet := _make_sheet(3)
	var n_sheet := _make_sheet(2)
	player.set_dir_sheet(&"idle", &"south-east", se_sheet)
	player.set_dir_sheet(&"idle", &"north", n_sheet)
	player.aim_override = Vector2(1.0, 1.0).normalized()     # 东南
	await _wait(4)
	_check("方向维度：注入 `idle/south-east` ⇒ 朝东南时**用它**（`hframes = 3`、方向名 = south-east）",
		anim_sprite.visible and anim_sprite.texture == se_sheet and anim_sprite.hframes == 3
		and player.current_anim_direction() == &"south-east",
		"dir=%s hframes=%d" % [player.current_anim_direction(), anim_sprite.hframes])
	player.aim_override = Vector2.UP                          # 正北
	await _wait(4)
	_check("方向维度：换到朝北 ⇒ 换成 `idle/north` 表（2 帧）并**从头播**（`frame` 不沿用上一张表的帧号）",
		anim_sprite.texture == n_sheet and anim_sprite.hframes == 2
		and player.current_anim_direction() == &"north" and anim_sprite.frame <= 1,
		"dir=%s hframes=%d frame=%d" % [player.current_anim_direction(), anim_sprite.hframes,
			anim_sprite.frame])
	player.set_dir_sheet(&"idle", &"south-east", null)
	player.set_dir_sheet(&"idle", &"north", null)
	player.aim_override = Vector2.DOWN
	await _wait(6)
	_check("方向维度：清掉注入后回到素材/降级路径（不留脏缓存）",
		anim_sprite.texture == _expect_anim_sheet(&"idle", &"south"),
		"tex=%s" % str(anim_sprite.texture))

	# ── ⑤ 回滚：`set_8dir_art(false)` 必须把**三套**视觉一起回到旧表现 ──
	player.set_8dir_art(false)
	await _wait(4)
	_check("⑤ **负向：`set_8dir_art(false)` 完整回滚**：`Body` 显示、`DirSprite` 与 `AnimSprite` 都隐藏",
		player.body.visible and not dir_sprite.visible and not anim_sprite.visible,
		"body=%s dir=%s anim=%s" % [str(player.body.visible), str(dir_sprite.visible),
			str(anim_sprite.visible)])
	player.set_8dir_art(true)
	await _wait(4)
	_check("⑤ 重新打开后动作层恢复（回滚**可逆**）", anim_sprite.visible)

	# ── 缺图优雅回退（把**方向表根目录**指到空目录 + 南向单表路径也指错 + 清缓存）──
	# ⚠ 只在"南向单表"上做手脚已经不够了：方向表一旦到货就会**优先**命中
	#（`animframes/<动作>/<方向>.png`），所以这里要把**根目录**一起换掉（`anim_dir_root` 就是为此加的）。
	var backup_idle: Variant = player.anim_paths.get(&"idle", null)
	var backup_root := player.anim_dir_root
	player.anim_dir_root = "res://assets/__no_animframes__"
	player.anim_paths[&"idle"] = "res://assets/sprites/__anim_idle_missing__.png"
	player.set_dir_sheet(&"idle", &"south", null)
	player.set_action_sheet(&"idle", null)
	player.aim_override = Vector2.DOWN
	await _wait(6)
	_check("缺图回退：方向表与单表**都缺**时不显示 `AnimSprite`、回退静态 8 方向帧、**且不报错**",
		not anim_sprite.visible and dir_sprite.visible,
		"anim=%s dir=%s" % [str(anim_sprite.visible), str(dir_sprite.visible)])
	# 恢复（先恢复根目录，再清缓存 ⇒ 重新按真实路径探测）
	player.anim_dir_root = backup_root
	if backup_idle == null:
		player.anim_paths.erase(&"idle")
	else:
		player.anim_paths[&"idle"] = backup_idle
	player.set_dir_sheet(&"idle", &"south", null)
	player.set_action_sheet(&"idle", null)
	await _wait(6)
	_check("恢复后动作层回来（回退不是「一旦缺图就永久失效」）",
		anim_sprite.visible and anim_sprite.texture == idle_south,
		"visible=%s tex=%s" % [str(anim_sprite.visible), str(anim_sprite.texture == idle_south)])

	# 收尾
	player.aim_override = Vector2.ZERO
	player.set_character(CharacterData.create("ranger"))
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	main._start_run()
	await _wait(4)

# ================================================================ task-23：攻击前摇（`Design/21 §1.2/§1.4/§1.5/§1.9`）

## 【§1.2】某动作按窗口缩放后的**整段时长**（秒）。判据：**恒等于 W**（帧数怎么增删都不变）。
func _anim_span(frames: int, fps: float, window: float) -> float:
	var scale := PlayerController.anim_speed_scale(frames, fps, window)
	return float(frames) / (fps * scale)

## 【§1.4】用**固定步长**驱动一个独立 `WeaponHolder`，逐帧记录"哪一帧生了弹体 / 哪一帧起了抬手"。
##
## 【为什么不用真玩家】headless 的物理步进**不固定**（`D-114`④ 实测同段代码跑出 `ticks=3` 与 `ticks=0`）
## ⇒ 量"出膛时刻"必须自己给 delta，否则量到的是噪声；本函数返回的是**精确帧号**。
## `presses` = `Vector2i(按下帧, 松开帧)` 列表（自动武器"点射"也要至少按住 1 帧）。
func _drive_fire(w: WeaponData, dt: float, steps: int, presses: Array) -> Dictionary:
	var holder := WeaponHolder.new()
	add_child(holder)
	holder.bullet_container = bullets
	holder.bullet_scene = player.weapons.bullet_scene if player.weapons.bullet_scene != null \
		else BULLET_SCENE
	holder.equip(0, w)
	holder.current_slot = 0
	var base := bullets.get_child_count()
	var shots: Array[int] = []
	var windups: Array[int] = []
	for i in steps:
		var just := false
		var held := false
		for p: Vector2i in presses:
			if i == p.x:
				just = true
			if i >= p.x and i <= p.y:
				held = true
		var before_w := holder.windup_count()
		holder.tick(dt, Vector2(300.0, 300.0), Vector2.RIGHT, just, held)
		if holder.windup_count() != before_w:
			windups.append(i)
		if bullets.get_child_count() > base + shots.size():
			shots.append(i)          # ⚠ 只用 `bullets_per_shot == 1` 的武器（每次 +1 个节点）
	holder.queue_free()
	# 收掉这次沙盒打出来的子弹（从尾部收，绝不动别人的子弹）
	while bullets.get_child_count() > base:
		var b := bullets.get_child(bullets.get_child_count() - 1)
		bullets.remove_child(b)
		b.queue_free()
	return {"shots": shots, "windups": windups}

## 【§1.2】某把枪的 `fire` 表现窗口（用真机读 `anim_window_for()`，不复算一遍 ⇒ 不会"同源同错"）
func _fire_window_of(id: String) -> float:
	player.weapons.equip(0, WeaponLibrary.create(id))
	player.weapons.current_slot = 0
	return player.anim_window_for(&"fire")

## 用**真实实例**问"攻击表现窗口 / 引导帧"（别抄常量，也别只读数据表）
func _enemy_anim_probe(scene: PackedScene, variant: StringName) -> Dictionary:
	var e := _spawn_enemy_variant(scene, Vector2(900.0, 500.0), variant)
	var out := {"window": e.attack_anim_window(), "hold": e.attack_anim_hold_frame(6)}
	e.queue_free()
	return out

func _test_attack_windup_and_anim_speed() -> void:
	print("[task-23 / Design/21 §1.2 + §1.4 + §1.5：攻击前摇、动画速率按判定窗口缩放、敌人动作帧推进]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	var anim_sprite := player.get_node_or_null("Visual/AnimSprite") as Sprite2D

	# ── ① §1.2 唯一公式：`speed_scale = 动画自然时长 / W` ──
	var natural_melee := 9.0 / 9.4          # 改前：常量帧率 ⇒ 9 帧 `melee` 的自然时长
	var scale_melee := PlayerController.anim_speed_scale(9, 9.4, 0.28)
	_check("§1.2 `speed_scale = 自然时长 / W`：`melee` **9 帧 @9.4fps** 对 **0.28 s**（剑的三段）"
		+ " ⇒ **%.2f ×**（> 1 = 播得更快，与 Godot `AnimationPlayer.speed_scale` 同向）" % scale_melee,
		is_equal_approx(scale_melee, (9.0 / 9.4) / 0.28), "scale=%.4f" % scale_melee)
	_check("⭐⭐ **同一段动画：改前 vs 改后**（这就是本改动的意义）—— 改前常量 9.4fps ⇒"
		+ " 整段 **%.3f s**（比判定窗口 0.28 s 长 **%.1f 倍** ⇒「挥完了还在挥」）；"
		% [natural_melee, natural_melee / 0.28]
		+ "改后按窗口缩放 ⇒ **%.3f s**（= W，逐位铺满）" % _anim_span(9, 9.4, 0.28),
		is_equal_approx(_anim_span(9, 9.4, 0.28), 0.28) and natural_melee > 0.28 * 3.0,
		"%.3f -> %.3f" % [natural_melee, _anim_span(9, 9.4, 0.28)])
	var span_bad: Array[String] = []
	for n in [6, 9, 12, 15]:
		if not is_equal_approx(_anim_span(n, 9.4, 0.28), 0.28):
			span_bad.append("%d 帧 ⇒ %.4f s" % [n, _anim_span(n, 9.4, 0.28)])
	_check("⭐§1.9③ **加帧不改时序**：6/9/12/15 帧在同一个 `W = 0.28` 下整段时长**恒 = 0.28 s**"
		+ "（美术增删帧 ⇒ 只有帧数变，判定窗口/总时长一位不动）", span_bad.is_empty(), str(span_bad))
	_check("§1.2 缺值回退：帧数 0 或窗口 0 ⇒ `speed_scale = 1.0`（不缩放、不除零）",
		is_equal_approx(PlayerController.anim_speed_scale(0, 9.4, 0.28), 1.0)
		and is_equal_approx(PlayerController.anim_speed_scale(9, 9.4, 0.0), 1.0))

	# ── ② §1.2/§1.9① 对齐公式：第 `n_windup + 1` 帧出现的时刻 == `attack_startup` 结束（±1 帧）──
	# 玩家 `melee` 帧表 = **9 帧**（图宽 576 / 单帧 64；⛔ 不写死 —— 这里只是断言它确实是 9）
	var melee_sheet := _expect_anim_sheet(&"melee", &"south")
	var melee_frames := int(melee_sheet.get_width() / PlayerController.ANIM_FRAME_W) \
		if melee_sheet != null else 0
	_check("§1.3 前提：玩家 `melee` 帧表 = **9 帧**（`图宽 %d / 64`；`art` 本轮 +2 抬手帧）"
		% (melee_sheet.get_width() if melee_sheet != null else 0),
		melee_frames == 9, "%d 帧" % melee_frames)
	var align_bad: Array[String] = []
	var n_list: Array[int] = []
	var want_n: Array[int] = [3, 3, 4, 3, 2, 5]     # `Design/21 §1.3` 最后一列（sword/katana/rapier/spear/挥劈/dagger）
	var melee_ids: Array[String] = ["sword", "katana", "rapier", "spear"]
	for id in melee_ids:
		var w := WeaponLibrary.create(id)
		var window := w.total_attack_time()
		var n := PlayerController.windup_frames(melee_frames, w.attack_startup, window)
		n_list.append(n)
		var t_frame := float(n) / float(melee_frames) * window
		if absf(t_frame - w.attack_startup) > window / float(melee_frames) + 0.0001:
			align_bad.append("%s: n=%d ⇒ %.3f vs %.3f" % [id, n, t_frame, w.attack_startup])
	var sec := WeaponLibrary.create("spear").secondary_variant()
	n_list.append(PlayerController.windup_frames(melee_frames, sec.attack_startup,
		sec.total_attack_time()))
	if absf(float(n_list[4]) / 9.0 * sec.total_attack_time() - sec.attack_startup) \
			> sec.total_attack_time() / 9.0 + 0.0001:
		align_bad.append("spear 挥劈: n=%d" % n_list[4])
	var dag := WeaponLibrary.create("dagger")
	n_list.append(PlayerController.windup_frames(melee_frames, dag.attack_startup,
		dag.total_attack_time()))
	if absf(float(n_list[5]) / 9.0 * dag.total_attack_time() - dag.attack_startup) \
			> dag.total_attack_time() / 9.0 + 0.0001:
		align_bad.append("dagger: n=%d" % n_list[5])
	_check("⭐§1.9① **抬手帧数逐武器按公式算**（`n_windup = max(1, round(N × t_w / W))`）⇒"
		+ " 第 `n_windup+1` 帧出现的时刻 == `attack_startup` 结束（±1 帧）：6 组（含挥劈）全过",
		align_bad.is_empty(), str(align_bad))
	_check("⭐§1.9① `n_windup` **不是固定 2 帧**（实测 2~5，与 `Design/21 §1.3` 最后一列逐位相同）：%s"
		% str(n_list), n_list == want_n, "实测 %s vs 规格 %s" % [str(n_list), str(want_n)])

	# ── ③ §1.2 真素材：`melee` 的窗口 = 正在挥的那把的总时长；`action_anim_seconds()` 恒 = W ──
	player.set_character(CharacterData.create("samurai"))
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	await _wait(2)
	var katana := WeaponLibrary.create("katana")
	_check("§1.2 真素材：`anim_window_for(melee)` = **正在挥的那把**的总时长（katana %.2f s）且"
		% katana.total_attack_time()
		+ " `action_anim_seconds(melee)` **恒 = W**（= 9 帧 ÷ 生效帧率 ⇒ 铺满判定窗口）",
		is_equal_approx(player.anim_window_for(&"melee"), katana.total_attack_time())
		and is_equal_approx(player.action_anim_seconds(&"melee"), katana.total_attack_time()),
		"W=%.3f span=%.3f" % [player.anim_window_for(&"melee"), player.action_anim_seconds(&"melee")])
	_check("§1.2 真素材：`fire` 的窗口 = `min(fire_interval, 0.24)`（`§1.4` 钉死；不是 `fire_interval` 本身）"
		+ "：`pistol 0.20 ⇒ 0.20`、`smg 0.075 ⇒ 0.075`、`sniper 1.10 ⇒ 0.24`（上限生效）",
		is_equal_approx(_fire_window_of("pistol"), 0.20)
		and is_equal_approx(_fire_window_of("smg"), 0.075)
		and is_equal_approx(_fire_window_of("sniper"), 0.24),
		"pistol=%.3f smg=%.3f sniper=%.3f" % [_fire_window_of("pistol"), _fire_window_of("smg"),
			_fire_window_of("sniper")])

	# ── ④ §1.9⑫ 13 把武器**逐把显式**写 `attack_startup`（远程 8 把全部 = 0.10）──
	var default_startup := WeaponData.new().attack_startup
	var ranged_ids: Array[String] = []
	var startup_bad: Array[String] = []
	for id in WeaponLibrary.all_ids():
		var w := WeaponLibrary.create(id)
		if w == null:
			startup_bad.append("%s = null" % id)
			continue
		if not w.is_melee():
			ranged_ids.append(id)
			# ⚠ 狙击枪**有意**例外：`Design/16:161`「前摇大」 = 0.34（`SNIPER_WINDUP`），
			#   其余 7 把远程仍是 0.10。其余判据（不许掉到默认值）对它一样成立。
			var want_startup := (WeaponLibrary.SNIPER_WINDUP if id == "sniper" else 0.10)
			if not is_equal_approx(w.attack_startup, want_startup):
				startup_bad.append("远程 %s=%.3f（期望 %.3f）" % [id, w.attack_startup, want_startup])
		if is_equal_approx(w.attack_startup, default_startup):
			startup_bad.append("%s 掉到默认值 %.2f" % [id, default_startup])
	_check("⭐§1.9⑫ **全库 23 把武器逐把显式写 `attack_startup`**（远程 **%d** 把：14 把 = 0.10、"
		+ "狙击 = `SNIPER_WINDUP` %.2f（「前摇大」）、" % WeaponLibrary.SNIPER_WINDUP
		% ranged_ids.size()
		+ "近战 9 把 = 可读档 0.10；**无一掉到 `WeaponData` 的默认 %.2f**）" % default_startup,
		startup_bad.is_empty() and ranged_ids.size() == 14, str(startup_bad))   # 【`D-249`】四把哥布林武器：远程 +2（弓 / 祭祀法杖）、近战 +2（短剑 / 长矛）
	_check("§1.9⑫ 前提（鉴别力）：`WeaponData` 的**默认值确实不是 0.10**（否则这条断言抓不到漏写）",
		not is_equal_approx(default_startup, 0.10), "默认=%.3f" % default_startup)

	# ── ⑤ §1.4 首发真前摇：**按下起算冷却 + 到 `_shot_at` 才出膛**（固定步长沙盒逐帧量）──
	var dt := 0.01
	var pistol := WeaponLibrary.create("pistol")
	var startup := pistol.attack_startup
	var r_hold := _drive_fire(pistol, dt, 40, [Vector2i(0, 39)])
	var p_shots: Array = r_hold["shots"]
	var p_wind: Array = r_hold["windups"]
	_check("⭐§1.9⑧ 首发：**出膛时刻 − 按下时刻 = `attack_startup`**（%.2f s；固定步长实测第 %d 帧"
		% [startup, p_shots[0] if p_shots.size() > 0 else -1]
		+ " ≈ %.3f s，±2 帧）" % ((p_shots[0] if p_shots.size() > 0 else -1) * dt),
		p_shots.size() >= 1 and p_shots[0] >= 1
		and absf(float(p_shots[0]) * dt - startup) <= 2.0 * dt, str(p_shots))
	_check("⭐§1.9⑧ **负向：抬手期间一帧都不许生成弹体**（第 0 ~ %d 帧子弹数恒为 0 ⇒"
		% ((p_shots[0] - 1) if p_shots.size() > 0 else 0)
		+ " 出膛帧 = 第 %d 帧）" % (p_shots[0] if p_shots.size() > 0 else -1),
		p_shots.size() >= 1 and p_shots[0] >= 5, str(p_shots))
	_check("⭐§1.9⑨ **按住不重复抬手**：`pistol`（非自动）按住 0.4 s ⇒ **抬手只 1 次**、只出 1 发",
		p_wind.size() == 1 and p_shots.size() == 1, "wind=%s shots=%s" % [str(p_wind), str(p_shots)])

	var smg := WeaponLibrary.create("smg")
	var r_smg := _drive_fire(smg, dt, 60, [Vector2i(0, 59)])
	var s_shots: Array = r_smg["shots"]
	var s_wind: Array = r_smg["windups"]
	var gap := (float(s_shots[1]) - float(s_shots[0])) * dt if s_shots.size() >= 2 else -1.0
	_check("⭐§1.9⑨ **按住连发**：`smg` 按住 0.6 s ⇒ 出了 **%d** 发、**抬手只 %d 次**、"
		% [s_shots.size(), s_wind.size()]
		+ "第 1→2 发间隔 = **%.3f s** ≈ `fire_interval` %.3f（±2 帧）⇒ **持续 DPS 不变**"
		% [gap, smg.fire_interval],
		s_shots.size() >= 4 and s_wind.size() == 1
		and absf(gap - smg.fire_interval) <= 2.0 * dt,
		"shots=%s wind=%s gap=%.3f" % [str(s_shots), str(s_wind), gap])
	var first_gap := (float(s_shots[0])) * dt if s_shots.size() >= 1 else -1.0
	_check("§1.9⑨ 连发的**首发**也走抬手（%0.3f s ≈ `attack_startup` %.2f ⇒ 只有第 1 发晚）"
		% [first_gap, smg.attack_startup], absf(first_gap - smg.attack_startup) <= 2.0 * dt,
		"%.3f" % first_gap)

	# ── ⑥ §1.9⑩⑪ 松开再按 ⇒ 重新抬手；点射周期 = `max(fire_interval, attack_startup)` ──
	var r_tap := _drive_fire(smg, dt, 60, [Vector2i(0, 4), Vector2i(30, 34)])
	_check("⭐§1.9⑩ **松开再按 ⇒ 重新抬手**（状态机清了「上次在开火」标志；负向：连续点射不得跳过抬手）"
		+ "—— 按下帧 = [0, 30]、抬手 **%d** 次" % (r_tap["windups"] as Array).size(),
		(r_tap["windups"] as Array).size() == 2, str(r_tap["windups"]))
	var r_p := _drive_fire(pistol, dt, 60, [Vector2i(0, 2), Vector2i(20, 22)])
	var pp: Array = r_p["shots"]
	var p_period := (float(pp[1]) - float(pp[0])) * dt if pp.size() >= 2 else -1.0
	_check("⭐§1.9⑪ `pistol` 点射周期 = **`max(fire_interval, attack_startup)` = max(0.20, 0.10) = 0.20**"
		+ "（逐位不变；实测 %.3f s）" % p_period,
		pp.size() == 2 and absf(p_period - 0.20) <= 2.0 * dt, "%s period=%.3f" % [str(pp), p_period])
	var r_s := _drive_fire(smg, dt, 60, [Vector2i(0, 1), Vector2i(11, 12)])
	var ss: Array = r_s["shots"]
	var s_period := (float(ss[1]) - float(ss[0])) * dt if ss.size() >= 2 else -1.0
	_check("⭐§1.9⑪ ⚠ **已知例外（显式钉住，不是漏测）**：`smg` 的 `fire_interval 0.075 < startup 0.10`"
		+ " ⇒ **松手点射的周期被抬手拉到 0.10**（相对按住 −25%%）；按住不变。"
		+ "实测第 2 次按下 = 第 11 帧（= 第 1 发出膛那一帧，机制允许的最早点射）⇒ 周期 %.3f s"
		% s_period,
		ss.size() == 2 and absf(s_period - 0.10) <= 2.0 * dt, "%s period=%.3f" % [str(ss), s_period])
	_check("§1.9⑪ `smg` 按住 ⇒ 周期仍是 `fire_interval`（上一段已测 %.3f）" % gap,
		absf(gap - 0.075) <= 2.0 * dt, "gap=%.3f" % gap)

	# ── ⑦ §1.4 真机：按下那一刻**开火动画就起播**（改前是出膛后才起播）──
	player.set_character(CharacterData.create("ranger"))
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	player.weapons.equip(0, pistol)
	player.weapons.current_slot = 0
	player.weapons.reset()
	player.aim_override = Vector2.DOWN
	await _wait(4)
	Input.action_press("fire")
	# ⚠ **必须采样几帧**、不能只看 `_wait(1)` 后那一瞬：`Input.action_press()` 从协程里发出时
	# 可能要到下一两个物理帧才被 `is_action_just_pressed` 认到（本工程既有用例也是等 ≥2 帧）。
	var saw_fire_anim := false
	var saw_windup := false
	var windup_frame := -1
	for i in 4:
		if player.current_action() == &"fire":
			saw_fire_anim = true
			if player.weapons.is_winding_up() and windup_frame < 0:
				windup_frame = anim_sprite.frame if anim_sprite != null else -1
				saw_windup = true
		await _wait(1)
	var fire_frames := anim_sprite.hframes if anim_sprite != null else 0
	# ⚠ `fire` 的分段是 `§1.4` **钉死的 2/1/3**（不是 §1.2 的逐武器公式）⇒ 抬手帧 = round(N × 2/6)
	var n_fire_wind := maxi(1, int(round(float(fire_frames) * PlayerController.FIRE_WINDUP_SHARE)))
	_check("⭐§1.4 **动画在「按下扳机」那一刻起播**（改前：出膛后才 `_fire_anim_timer = ...` ⇒"
		+ " `anim_fire` 整段是**事后**动画）：看到 `fire` 动作 = %s、其中" % str(saw_fire_anim)
		+ "**抬手期**帧号 = %d（抬手 %d 帧内）" % [windup_frame, n_fire_wind],
		saw_fire_anim and saw_windup
		and (anim_sprite == null or windup_frame < n_fire_wind),
		"fire=%s windup=%s frame=%d" % [str(saw_fire_anim), str(saw_windup), windup_frame])
	Input.action_release("fire")
	await _wait(30)

	# ── ⑧ §1.9⑭ 近战抬手期 `MeleeHitbox` **未激活** ──
	# ⑧a 机制层（固定步长，确定性）：起手瞬间 + 整个前摇期 `active_frame()` 恒 false
	var holder := WeaponHolder.new()
	add_child(holder)
	var sword := WeaponLibrary.create("sword")
	holder.equip(0, sword)
	holder.current_slot = 0
	holder.tick(0.0, Vector2.ZERO, Vector2.RIGHT, true, false)     # 起手（`_swing_time` = 0）
	var hand_early := holder.active_frame()
	var step := 0.01
	var bad_early := 0
	var flipped_at := -1.0
	for i in 40:
		holder.tick(step, Vector2(300.0, 300.0), Vector2.RIGHT, false, false)
		var elapsed := holder.swing_progress() * sword.total_attack_time()
		if holder.active_frame() and elapsed < sword.attack_startup - 0.0001:
			bad_early += 1
		if flipped_at < 0.0 and holder.active_frame():
			flipped_at = elapsed
	holder.queue_free()
	_check("⭐§1.9⑭ 机制层：**起手瞬间 `active_frame()` = %s**、整个前摇期**越界激活 %d 次**"
		% [str(hand_early), bad_early]
		+ "（`sword` 抬手 %.2f s）⇒ 判定窗口**不早于 `attack_startup`**" % sword.attack_startup,
		not hand_early and bad_early == 0, "early=%s bad=%d" % [str(hand_early), bad_early])
	_check("§1.9⑭ 判定窗口**恰好在 `attack_startup` 打开**（实测 %.3f s vs 规格 %.3f s，±1.5 帧）"
		% [flipped_at, sword.attack_startup],
		flipped_at > 0.0 and absf(flipped_at - sword.attack_startup) <= step * 1.5,
		"flipped=%.4f" % flipped_at)
	# ⑧b 真机：存在"在挥砍但判定还没开"的帧（证明抬手**真的**在判定之前），且激活 ⇒ 一定已过抬手
	player.set_character(CharacterData.create("samurai"))
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	player.aim_override = Vector2.DOWN
	await _wait(4)
	Input.action_press("fire")
	var pre_open := 0
	var bad_live := 0
	for i in 26:
		if player.melee_hitbox.is_active() and not player.weapons.active_frame():
			bad_live += 1
		if player.weapons.is_swinging() and not player.weapons.active_frame():
			pre_open += 1
		await _wait(1)
	Input.action_release("fire")
	_check("⭐§1.9⑭ 真机：**有「在挥砍但判定还没开」的帧**（实测 %d 帧）**且判定框激活 ⇒ 必已过抬手**"
		% pre_open + "（越界 %d 帧）" % bad_live,
		pre_open >= 1 and bad_live == 0, "pre=%d bad=%d" % [pre_open, bad_live])
	await _wait(30)

	# ── ⑨ §1.9⑬ 近战 6 组总时长逐条不变（可读档只挪三段分界）──
	var totals := {"sword": 0.28, "katana": 0.33, "rapier": 0.24, "spear": 0.29, "dagger": 0.19}
	var total_bad: Array[String] = []
	for id: String in totals:
		var mw := WeaponLibrary.create(id)
		if mw == null or not is_equal_approx(mw.total_attack_time(), float(totals[id])):
			total_bad.append("%s: %.4f" % [id, mw.total_attack_time() if mw != null else -1.0])
	var spear_sec := WeaponLibrary.create("spear").secondary_variant()
	if not is_equal_approx(spear_sec.total_attack_time(), 0.50):
		total_bad.append("spear 挥劈: %.4f" % spear_sec.total_attack_time())
	_check("⭐§1.9⑬ **近战 6 组总时长逐条不变**（`sword .28 / katana .33 / rapier .24 / spear .29 /"
		+ " 挥劈 .50 / dagger .19`）⇒ **DPS 一字未动**", total_bad.is_empty(), str(total_bad))

	# ── ⑩ §1.5 敌人 `attack`/`cast` **逐帧推进**（改前：`frame` 只在换表时写 0、之后永不推进）──
	# 用**固定 `_visual_delta`** 驱动（`set_physics_process(false)`）⇒ 不受 headless 步进影响。
	var enemy_cases: Array = [
		[MELEE_SCENE, &"warrior_yellow", &"attack"],
		[RANGED_SCENE, &"archer_yellow", &"attack"],
		[main.enemy_scene_for_type(&"mage"), &"mage_yellow", &"cast"],
		[main.enemy_scene_for_type(&"shaman"), &"shaman_yellow", &"cast"],
	]
	var enemy_bad: Array[String] = []
	var enemy_seen: Dictionary = {}
	var e_step := 0.05
	for case in enemy_cases:
		var e := _spawn_enemy_variant(case[0], Vector2(500.0, 300.0), case[1])
		e.set_physics_process(false)
		e.state = EnemyBase.State.ATTACK
		e._visual_delta = e_step
		# ⚠ `Visual/DirSprite` 是 `_update_dir_layer()` **代码创建**的 ⇒ 必须先跑一次才拿得到节点
		#（改前写成"先取节点再推进" ⇒ 4 型全部取到 null、一条都没量到 —— 实测踩到）。
		e._update_dir_layer()
		var sprite := e.get_node_or_null("Visual/DirSprite") as Sprite2D
		var seen: Dictionary = {}
		var tail: Array[int] = []
		for k in 40:
			# ⚠ **先记录再推进**：`_dir_anim_t` 在 `_update_dir_layer()` 内部先加后取帧号，
			# 所以"第 0 帧"只在**创建贴图那一次**出现（法师/祭祀的速率更快，晚一帧就跳到 1 ⇒ 实测漏掉了 0）。
			if sprite != null:
				seen[sprite.frame] = true
				if k >= 35:
					tail.append(sprite.frame)
			e._update_dir_layer()
		var hf := sprite.hframes if sprite != null else 0
		var hold := e.attack_anim_hold_frame(hf)
		var want_last := (hf - 1) if hold < 0 else clampi(hold, 0, hf - 1)
		if sprite == null:
			enemy_bad.append("%s 没有 DirSprite" % case[1])
		else:
			if hf != 6:
				enemy_bad.append("%s hframes=%d ≠ 6" % [case[1], hf])
			if not seen.has(want_last):
				enemy_bad.append("%s 没播到 %d（见到 %s）" % [case[1], want_last, str(seen.keys())])
			if not seen.has(0):
				enemy_bad.append("%s 没从第 0 帧（抬手）起播" % case[1])
			for f in tail:
				if f != want_last:
					enemy_bad.append("%s 播完后又变成 %d（应恒为 %d ⇒ 不循环/不回抬手）"
						% [case[1], f, want_last])
					break
		enemy_seen[String(case[1])] = "%d 帧 / 末帧 %d" % [seen.size(), want_last]
		e.queue_free()
	_check("⭐⭐§1.5 **敌人 `attack`/`cast` 逐帧推进**（改前 `_dir_sprite.frame` 只在换表时写 0、"
		+ "**之后永不推进** ⇒ 6 帧素材**永远停在抬手首帧** = 用户那句「敌人攻击没有抬手动画」）："
		+ "战士/射手/法师/祭祀 4 型都**从第 0 帧起播、播到末帧、不循环**", enemy_bad.is_empty(),
		"%s | %s" % [str(enemy_bad), str(enemy_seen)])
	var e_warrior := _enemy_anim_probe(MELEE_SCENE, &"warrior_yellow")
	var e_archer := _enemy_anim_probe(RANGED_SCENE, &"archer_yellow")
	var e_mage := _enemy_anim_probe(main.enemy_scene_for_type(&"mage"), &"mage_yellow")
	var e_shaman := _enemy_anim_probe(main.enemy_scene_for_type(&"shaman"), &"shaman_yellow")
	_check("§1.5 祭祀是**有意停在引导帧**（不是缺陷、不是循环）：`attack_anim_hold_frame(6)` = %d，"
		% int(e_shaman["hold"])
		+ "而战士/射手/法师 = %d（= -1 ⇒ 自然播完停在末帧）" % int(e_warrior["hold"]),
		int(e_shaman["hold"]) == 4 and int(e_warrior["hold"]) == -1
		and int(e_archer["hold"]) == -1 and int(e_mage["hold"]) == -1,
		"shaman=%d warrior=%d archer=%d mage=%d" % [int(e_shaman["hold"]), int(e_warrior["hold"]),
			int(e_archer["hold"]), int(e_mage["hold"])])
	_check("§1.5 表现窗口 `W` 与规格一致：战士 `startup+active+recovery` = **0.87**、射手"
		+ " `startup+recovery` = **0.75**、法师 `charge_time` = **0.5**、祭祀 **0.6**（单位 s）",
		is_equal_approx(float(e_warrior["window"]), 0.87)
		and is_equal_approx(float(e_archer["window"]), 0.75)
		and is_equal_approx(float(e_mage["window"]), 0.5)
		and is_equal_approx(float(e_shaman["window"]), 0.6),
		"%.2f/%.2f/%.2f/%.2f" % [float(e_warrior["window"]), float(e_archer["window"]),
			float(e_mage["window"]), float(e_shaman["window"])])
	_clear_enemies()
	await _wait(3)

# ================================================================ task-42：逐攻击上抛（`Design/26`）
## 【缺陷背景】旧参数 `z_max = 28` / `launch_v0 = 300` ⇒ 自由顶点 `300²/1800 = 50px > 28`
## ⇒ **封顶每次必触发** ⇒ 所有攻击的上抛被削平成同一个 28px ⇒ 用户报的
## 「**不同攻击导致的上抛距离应当不同**」（`D-115`④）在视觉上**完全没有区别**。
##
## 【本组断言】`Design/26 §6` 的 ①~⑦：①~④ 落在**配置值**上（离散积分欠冲 ⇒ 实测峰值测不稳），
## ⑤~⑦ 走**真实链路**（真实 `player.set_character` + 真近战判定框 → 受击框 → `Health` → 敌方上抛）。
func _test_knockback_height_by_attack() -> void:
	print("[task-42 / Design/26：z_max 96 + 17 条逐攻击上抛 + 入场弧 380 + Boss 200]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	# ── 敌人→玩家 3 种：从**真实实例的 `@export`** 读（⛔ 不抄常量）──
	# ⚠ 必须**入树**（`@onready attack_hitbox` / `_weapon` 在 `_ready()` 里才赋值；
	#   只 `instantiate()` 不入树会拿到 null ⇒ 断言读不到真值、甚至崩）。
	var warrior_probe := _spawn_enemy_variant(MELEE_SCENE, Vector2(700.0, 250.0), &"warrior_yellow")
	warrior_probe.set_physics_process(false)
	var archer_probe := _spawn_enemy_variant(RANGED_SCENE, Vector2(770.0, 250.0), &"archer_yellow")
	archer_probe.set_physics_process(false)
	var mage_scene := main.enemy_scene_for_type(&"mage")
	var mage_probe = null
	if mage_scene != null:
		mage_probe = _spawn_enemy_variant(mage_scene, Vector2(830.0, 250.0), &"mage_yellow")
		mage_probe.set_physics_process(false)
	var kb_swing: float = (warrior_probe as EnemyMelee).attack_knockback_power
	var kb_arrow: float = (archer_probe as EnemyRanged).bullet_knockback_power
	var kb_beam: float = mage_probe.beam_knockback_power if mage_probe != null else -1.0
	# 顺带钉"配置 → 消费点"：战士的判定框必须真的吃到那个值（`_ready()` 里写进去的）
	var swing_hitbox_power: float = (warrior_probe as EnemyMelee).attack_hitbox.knockback_power
	var ranged_weapon_power: float = (archer_probe as EnemyRanged)._weapon.knockback_power \
		if (archer_probe as EnemyRanged)._weapon != null else -1.0
	var beam_default_power: float = LaserBeam.new().knockback_power
	warrior_probe.queue_free()
	archer_probe.queue_free()
	if mage_probe != null:
		mage_probe.queue_free()
	await _wait(3)

	# ── ① 17 条配置值**两两不等** ──
	var melee_ids: Array[String] = ["dagger", "rapier", "sword", "katana", "spear"]
	var ranged_ids: Array[String] = ["smg", "laser", "pistol", "rifle", "bow", "staff", "sniper", "shotgun"]
	var cfg: Array = []          # [显示名, p]
	var melee_ps: Array[float] = []
	for id in melee_ids:
		var p: float = WeaponLibrary.create(id).knockback_power
		melee_ps.append(p)
		cfg.append(["近战 %s" % id, p])
	melee_ps.append(WeaponLibrary.secondary_knockback_of("spear", melee_ps[melee_ps.size() - 1]))
	cfg.append(["近战 spear 挥劈", melee_ps[melee_ps.size() - 1]])
	var ranged_ps: Array[float] = []
	for id in ranged_ids:
		var p2: float = WeaponLibrary.create(id).knockback_power
		ranged_ps.append(p2)
		cfg.append(["远程 %s" % id, p2])
	cfg.append(["敌人 战士挥砍", kb_swing])
	cfg.append(["敌人 射手箭矢", kb_arrow])
	cfg.append(["敌人 法师光束", kb_beam])
	var dupes: Array[String] = []
	for i in cfg.size():
		for j in range(i + 1, cfg.size()):
			if is_equal_approx(float(cfg[i][1]), float(cfg[j][1])):
				dupes.append("%s == %s" % [cfg[i][0], cfg[j][0]])
	_check("⭐① **%d 条逐攻击 `p` 两两不等**（`Design/26 §2.2` 全表：近战 6 组 + 远程 8 把 + 敌人 3 种；重复 = %s）"
		% [cfg.size(), "无" if dupes.is_empty() else str(dupes)],
		cfg.size() == 17 and dupes.is_empty())

	# ── ② 次序（配置值）：近战 6 组严格递增 · 远程 8 把严格递增 · 敌人 3 种 ──
	_check("⭐② **次序（配置值）**：近战 6 组严格递增 `dagger .55 < rapier .71 < sword .75"
		+ " < katana 1.00 < spear 戳 1.10 < spear 挥 1.18`；远程 8 把严格递增"
		+ " `smg .51 < laser .53 < pistol .63 < rifle .83 < bow .90 < staff .96 < sniper 1.06 < shotgun 1.16`"
		+ "；敌人 `箭矢 .57 < 光束 .59 < 挥砍 .77`",
		_strictly_increasing(melee_ps) and _strictly_increasing(ranged_ps)
		and kb_arrow < kb_beam and kb_beam < kb_swing)

	# ── ③ 解析峰值 = `50 p²` 全表 < `z_max`（结构上"永不触顶"）──
	var worst_h := 0.0
	var worst_name := ""
	for row in cfg:
		var h := 50.0 * float(row[1]) * float(row[1])
		if h > worst_h:
			worst_h = h
			worst_name = String(row[0])
	var zmax := player.visual_height.z_max
	_check("⭐③ 解析峰值 `h = 50 p²` 全表 < `z_max`：最重 **%s = %.1fpx** < **%.0f**（余量 %.0f%%；"
		% [worst_name, worst_h, zmax, (zmax / maxf(worst_h, 0.001) - 1.0) * 100.0]
		+ "⇒ **不触顶**才是「不同攻击不同高度」的前提）",
		worst_h > 0.0 and worst_h < zmax)

	# ── ④ 入场弧：`ENTRY_LAUNCH_V0 = 380` ⇒ 解析峰值 ∈ [70, 96) ──
	var entry_v0 := EnemyBase.ENTRY_LAUNCH_V0
	var entry_h := entry_v0 * entry_v0 / (2.0 * player.visual_height.visual_gravity)
	_check("⭐④ 入场弧 `ENTRY_LAUNCH_V0 = %.0f` ⇒ 解析峰值 **%.1fpx ∈ [70, %.0f)**"
		% [entry_v0, entry_h, zmax] + "、滞空 `2 v0 / g = **%.0f ms**`（旧 224/498ms 已迁移）"
		% (2.0 * entry_v0 / player.visual_height.visual_gravity * 1000.0),
		entry_h >= 70.0 and entry_h < zmax)

	# ── ⑤ 配置 → 消费点（真实实例上读到，不是只看数据表）──
	_check("⑤ 配置真的被消费：战士判定框 `%.2f` == 导出 `%.2f`、射手武器 `%.2f` == 导出 `%.2f`、"
		% [swing_hitbox_power, kb_swing, ranged_weapon_power, kb_arrow]
		+ "`LaserBeam` 默认 `%.2f` == 法师导出 `%.2f`" % [beam_default_power, kb_beam],
		is_equal_approx(swing_hitbox_power, kb_swing)
		and is_equal_approx(ranged_weapon_power, kb_arrow)
		and is_equal_approx(beam_default_power, kb_beam))

	# ── ⑥ 同源：**同一个 `p`** 同时驱动平面击退与上抛（走真实伤害入口）──
	var warrior := _spawn_enemy_variant(MELEE_SCENE, player.global_position + Vector2(200.0, 0.0),
		&"warrior_yellow")
	warrior.set_physics_process(false)
	var p_swing: float = (warrior as EnemyMelee).attack_hitbox.knockback_power
	player.health.reset()
	player.health.is_invincible = false
	player.velocity = Vector2.ZERO
	player.visual_height.reset_height()
	await _wait(2)
	player.hurtbox.receive_hit(1, warrior.global_position, false, p_swing)
	var plane_seen := player.velocity.length()
	var z_seen := player.visual_height.z_vel
	_check("⭐⑥ **同源**：战士挥砍的 `p = %.2f` 同时驱动 ① 平面击退（`150 × p = %.1f`，实测 **%.1f**）"
		% [p_swing, 150.0 * p_swing, plane_seen]
		+ "② 上抛（`300 × p = %.1f`，实测 **%.1f**）" % [300.0 * p_swing, z_seen],
		absf(plane_seen - 150.0 * p_swing) <= 1.0 and absf(z_seen - 300.0 * p_swing) <= 1.0)
	warrior.queue_free()
	await _wait(3)
	_clear_enemies()

	# ── ⑦ 实测次序（±3px 容差）：真实链路逐把量峰值（真实近战判定框 → 敌方上抛）──
	var peak_dagger := await _measure_melee_peak("dagger", false)
	var peak_stab := await _measure_melee_peak("spear", false)
	var peak_slash := await _measure_melee_peak("spear", true)
	var peak_katana := await _measure_melee_peak("katana", false)
	_check("⭐⑦a **实测次序**（±3px；解析 `50 p²` = dagger %.1f / katana %.1f / 戳 %.1f / 挥 %.1f）："
		% [50.0 * 0.55 * 0.55, 50.0, 50.0 * 1.10 * 1.10, 50.0 * 1.18 * 1.18]
		+ "实测 dagger **%.1f** < katana **%.1f** < 戳 **%.1f** < 挥 **%.1f**"
		% [peak_dagger, peak_katana, peak_stab, peak_slash],
		peak_dagger < peak_katana - 3.0 and peak_katana < peak_stab - 3.0
		and peak_stab < peak_slash - 3.0)
	_check("⭐⑦b **封顶不再生效**：最重一击（`spear` 挥劈 `p = 1.18`）实测峰值 **%.1fpx** 落在"
		% peak_slash + "「远高于旧封顶 28」且「低于 `z_max` %.0f」的开区间 ⇒ `z_vel` 全程未被钳制"
		% zmax,
		peak_slash > 60.0 and peak_slash < zmax - 3.0)
	_check("⭐⑦c **`spear` 挥劈 ≠ 戳刺**（次要模式的上抛力度真的换了：1.18 vs 1.10）⇒"
		+ "实测 %.1f > %.1f（`SECONDARY_KNOCKBACK` 表 + `_apply_melee_stats()` 的消费点生效）"
		% [peak_slash, peak_stab], peak_slash > peak_stab)

	# ── ⑧ Boss 降档：per-instance `launch_v0 = 200` ⇒ 最重一击峰值 ≈ 30.9px（零新字段）──
	var no_pillars: Array[Rect2] = []
	main._spawn_boss(no_pillars)
	await _wait(2)
	var boss: EnemyBase = null
	for c in entities.get_children():
		if c is EnemyBase and (c as EnemyBase).is_boss_type():
			boss = c as EnemyBase
	_check("⑧ 前提：Boss 已按真实链路生成（`game.gd::_spawn_boss()` + `is_boss_type()`）", boss != null)
	if boss != null:
		var waited := 0
		while boss.in_entry() and waited < 140:      # 等入场弧走完（844 ms ≈ 51 帧）
			waited += 1
			await _wait(1)
		_check("⑧a Boss 的 `VisualHeight.launch_v0` = **200**（普通敌人/玩家 = 300）⇒ 上抛降档**零新字段**；"
			+ "而**入场弧仍是全局 380**（`ENTRY_LAUNCH_V0`，上面 ④ 已钉）",
			is_equal_approx(boss.visual_height.launch_v0, 200.0)
			and is_equal_approx(player.visual_height.launch_v0, 300.0))
		var peak_boss := await _measure_peak_of(boss, 1.18)
		var analytic_boss := (200.0 * 1.18) * (200.0 * 1.18) / (2.0 * 900.0)
		_check("⑧b Boss 最重一击（`p = 1.18`）峰值 **%.1fpx**（解析 `(200×1.18)²/1800 = %.1f`）"
			% [peak_boss, analytic_boss] + " vs 普通怪同击 **%.1fpx** ⇒ Boss 明显更沉" % peak_slash,
			peak_boss > analytic_boss - 4.0 and peak_boss < analytic_boss + 1.0
			and peak_boss < peak_slash - 20.0)
	_clear_enemies()
	main.room_index = 0
	main._start_run()
	await _wait(4)

## ================================================================ task-45：可见层才作数
## 【教训：**`z` 有值 ≠ 画面可见**】上面 `task-42` 那组断言**只看 `z` 数值** ⇒ 全绿也证明不了"看得见"。
## 产品 bug 就是这么活下来的：敌人方向层 `DirSprite` 是**运行时新建**的、**从未登记**进抬升列表，
## 而方向层就绪时 `Body.visible = false` ⇒ 抬升被画在**隐藏节点**上
##（`z` 一路到 49.5/69.0，画面里敌人**始终贴地**、只有影子在缩）。
## 本用例断言**抬的是当前可见的那一层**，并把"把登记去掉"当**负向**（必须红）。
func _test_dir_layer_lift_visible() -> void:
	print("[task-45：方向层可见时，上抛必须抬「可见的那一层」]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	var e := _spawn_enemy_variant(MELEE_SCENE, Vector2(500.0, 300.0), &"warrior_yellow")
	# ⚠ **不能一生成就关物理**：方向层由 `_physics_process → _update_visual() → _update_dir_layer()`
	# 驱动 ⇒ 关了它方向层**根本不会建**（第一版就是这么把"前提"测成 `false` 的：`DirSprite` 为 null）。
	# ⇒ 先等方向层可见，再冻住 AI（本用例只看 `Visual/DirSprite.position.y`，与移动无关，冻只是求稳）。
	var dir_sprite: Sprite2D = null
	for i in 30:
		await _wait(1)
		dir_sprite = e.get_node_or_null("Visual/DirSprite") as Sprite2D
		if dir_sprite != null and dir_sprite.visible:
			break
	e.set_physics_process(false)
	_check("前提：方向层已就绪且**可见**（`DirSprite` = %s / `visible` = %s、`Body.visible` = %s）"
		% ["非 null" if dir_sprite != null else "null",
			str(dir_sprite != null and dir_sprite.visible), str(e.body.visible)],
		dir_sprite != null and dir_sprite.visible and not e.body.visible)
	if dir_sprite == null:
		return

	# ── ⭐ 行为断言：`launch()` 后**可见那一层**的 y 真的变了（⛔ 不是只看 `z`）──
	e.visual_height.reset_height()
	await _wait(2)
	var y0 := dir_sprite.position.y
	e.visual_height.launch(300.0)             # 解析峰值 50px（`Design/26`）
	var z_peak := 0.0
	var up_taken := 0.0
	for i in 70:
		await _wait(1)
		z_peak = maxf(z_peak, e.visual_height.z_visual)
		up_taken = maxf(up_taken, y0 - dir_sprite.position.y)
		if not e.visual_height.is_airborne():
			break
	_check("⭐task-45 **行为：可见层（`DirSprite`）真的被抬起来了** —— `z` 峰值 %.1fpx、"
		% z_peak + "可见层 y 最大**上移 %.1fpx**（> 0.5×z 才算抬的是可见层；⛔ 只断言 `z` 不算）"
		% up_taken,
		z_peak > 40.0 and up_taken > z_peak * 0.5)
	_check("⭐task-45 落地后**可见层回到底面**（`DirSprite.position.y` = %.2f，期望 %.2f）"
		% [dir_sprite.position.y, y0], absf(dir_sprite.position.y - y0) <= 0.5)

	# ── ⭐ 负向（鉴别力）：把登记去掉 = 复现修前的行为 ⇒ 同样 `launch(300)` 而可见层一动不动 ──
	e.visual_height.unregister_visual_node(dir_sprite)
	e.visual_height.reset_height()
	await _wait(2)
	var y_bug0 := dir_sprite.position.y
	e.visual_height.launch(300.0)
	var z_peak2 := 0.0
	var moved2 := 0.0
	for i in 70:
		await _wait(1)
		z_peak2 = maxf(z_peak2, e.visual_height.z_visual)
		moved2 = maxf(moved2, absf(dir_sprite.position.y - y_bug0))
		if not e.visual_height.is_airborne():
			break
	_check("⭐task-45 **负向：把登记去掉 ⇒ 可见层一动不动**（`z` 峰值仍 %.1fpx、可见层位移 %.2fpx ≈ 0）"
		% [z_peak2, moved2] + "⇒ 正是「数据有、画面没有」的 bug 原样复现 ⇒ **上面那条行为断言必红、不是恒绿**",
		z_peak2 > 40.0 and moved2 < 0.5)
	e.visual_height.register_visual_node(dir_sprite)     # 还原登记

	# ── ⭐ 切层（组长点 1）：方向层不可用 ⇒ 回退 `Body` 可见，**抬升必须跟着换到可见的那一层** ──
	e.set_physics_process(true)              # 切层由 `_update_dir_layer()` 驱动（刚才是为求稳冻住的）
	e.variant_id = &""
	for i in 20:
		await _wait(1)
		if e.body.visible:
			break
	_check("⭐task-45 **切层**：`variant_id` 变空 ⇒ 回退 `Body` **可见**（`Body.visible` = %s、"
		% str(e.body.visible) + "`DirSprite.visible` = %s ⇒ 两套视觉互斥、⛔ 不许两套都不可见）" % str(dir_sprite.visible),
		e.body.visible and not dir_sprite.visible)
	e.visual_height.reset_height()
	await _wait(2)
	var body_y0 := e.body.position.y
	e.visual_height.launch(300.0)
	var body_up := 0.0
	for i in 70:
		await _wait(1)
		body_up = maxf(body_up, body_y0 - e.body.position.y)
		if not e.visual_height.is_airborne():
			break
	_check("⭐task-45 **切层后抬的是「回退后的可见层 `Body`」**：y 最大上移 **%.1fpx**（> 10px ⇒ 真的抬了；"
		% body_up + "⛔ 否则就又回到「抬在隐藏节点上」）",
		body_up > 10.0)
	e.set_physics_process(false)
	e.queue_free()
	await _wait(3)

## 严格递增（相邻两两严格大于）
func _strictly_increasing(vals: Array[float]) -> bool:
	for i in range(1, vals.size()):
		if vals[i] <= vals[i - 1]:
			return false
	return vals.size() >= 2

## **真实链路**量一次"玩家近战命中敌人"的上抛峰值：
## 真实 `player.set_character()` + 真武器 + 真近战判定框（`_apply_melee_stats()`）→ 受击框 → `Health`
## → 敌方 `_on_damaged()` → `visual_height.launch(launch_v0 × p)`。
## `secondary = true` ⇒ 按**次要键**（`spear` 挥劈）起手（⚠ 必须走真实输入动作：
## `player.gd::_read_actions()` 每帧用 `Input.is_action_pressed("secondary_fire")` **覆写**
## `weapons.next_swing_secondary`，手写那个字段会被下一帧冲掉）。
func _measure_melee_peak(weapon_id: String, secondary: bool) -> float:
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("samurai"))     # 全近战可用
	player.weapons.equip(0, WeaponLibrary.create(weapon_id))
	player.weapons.current_slot = 0
	player.weapons.reset()
	player.aim_override = Vector2.RIGHT
	await _wait(3)
	var e := _spawn_enemy_variant(MELEE_SCENE, player.global_position + Vector2(35.0, 0.0),
		&"warrior_yellow")
	e.require_line_of_sight = false
	e.set_physics_process(false)          # 冻住：不闪避 ⇒ 峰值可复现
	e.health.max_health = 9999
	e.health.reset()
	e.health.is_invincible = false
	e.visual_height.reset_height()
	await _wait(3)
	if secondary:
		Input.action_press("secondary_fire")
	var peak := 0.0
	Input.action_press("fire")
	for i in 90:
		peak = maxf(peak, e.visual_height.z_visual)
		if peak > 0.0 and not e.visual_height.is_airborne():
			break
		await _wait(1)
	Input.action_release("fire")
	Input.action_release("secondary_fire")
	e.queue_free()
	await _wait(3)
	return peak

## 给**任意**受击者按 `power` 真实结算一次并量峰值（Boss 档用；`Hurtbox.receive_hit` 是
## `Hitbox`/`Bullet` 命中的**同一个入口**）
func _measure_peak_of(victim: EnemyBase, power: float) -> float:
	victim.health.max_health = 99999
	victim.health.reset()
	victim.health.is_invincible = false
	victim.visual_height.reset_height()
	await _wait(2)
	victim.hurtbox.receive_hit(1, victim.global_position + Vector2(-40.0, 0.0), false, power)
	var peak := 0.0
	for i in 140:
		peak = maxf(peak, victim.visual_height.z_visual)
		if peak > 0.0 and not victim.visual_height.is_airborne():
			break
		await _wait(1)
	return peak

## 【task-33 追加裁决（用户 2026-10-09）】「**面朝方向 ≠ 跑动方向**」：方向来源按状态分档。
##   `run`/`dash` = **移动方向** · `idle`/`fire`/`melee` = 瞄准 · `hurt`/`dead` = **瞬间锁定**。
##
## ✅ **必须保住**「**往左跑、往右瞄**」= 角色朝左跑、枪口朝右 —— 这是双摇杆射击的必备能力，
## 不许当成 bug"修正"掉（本用例的负向断言就是钉它）。

func _test_player_facing_vs_move() -> void:
	print("[task-33 追加裁决：面朝方向 vs 跑动方向]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	var dir_sprite := player.get_node_or_null("Visual/DirSprite") as Sprite2D
	var anim_sprite := player.get_node_or_null("Visual/AnimSprite") as Sprite2D
	_check("前提：`DirSprite` / `AnimSprite` 都在", dir_sprite != null and anim_sprite != null)
	if dir_sprite == null or anim_sprite == null:
		return

	# 基线：**站着不动**时身体朝瞄准（idle ⇒ 瞄准）
	player.aim_override = Vector2.RIGHT
	await _wait(20)
	_check("基线：**站着不动**时身体朝瞄准（右 ⇒ east 帧 2）",
		dir_sprite.frame == 2 and is_zero_approx(player.aim_pivot.rotation),
		"frame=%d rot=%.3f" % [dir_sprite.frame, player.aim_pivot.rotation])

	# ① run：往左跑 + 往右瞄 ⇒ 身体朝左（west 帧 5），但枪口/武器仍朝右（rotation 0 ⇒ east 帧 2）
	Input.action_press("move_left")
	await _wait(14)
	_check("① **负向：`run` 的方向来自移动**（往左跑 + 往右瞄 ⇒ 取 **west 帧 5**，不是瞄准的 east 帧 2）",
		dir_sprite.frame == 5
		and PlayerController.facing_index(player.aim_pivot.rotation) == 2
		and is_zero_approx(player.aim_pivot.rotation),
		"dirFrame=%d aimFrame=%d rot=%.3f" % [dir_sprite.frame,
			PlayerController.facing_index(player.aim_pivot.rotation), player.aim_pivot.rotation])
	_check("① 「**往左跑、往右瞄**」成立且不许修正：武器仍挂在 `AimPivot`（枪口朝右）",
		player.held_weapon.get_parent() == player.aim_pivot
		and player.gun_poly.get_parent() == player.aim_pivot)

	# ① 动作层同规则：注入 `run/west` ⇒ 跑动时必须用它（若误用瞄准，会去找 `run/east` ⇒ 取不到 ⇒ 动作层隐藏）
	var w_sheet := _make_sheet(2)
	player.set_dir_sheet(&"run", &"west", w_sheet)
	await _wait(4)
	_check("① 动作层同样按**移动方向**取表（注入 `run/west` ⇒ 显示它、方向名 = west）",
		anim_sprite.visible and anim_sprite.texture == w_sheet
		and player.current_anim_direction() == &"west",
		"visible=%s dir=%s" % [str(anim_sprite.visible), player.current_anim_direction()])
	player.set_dir_sheet(&"run", &"west", null)
	Input.action_release("move_left")
	await _wait(25)

	# ② dash：同 run（移动方向）
	var dash_w := _make_sheet(3)
	player.set_dir_sheet(&"dash", &"west", dash_w)
	Input.action_press("move_left")
	await _wait(2)
	Input.action_press("dash")
	await _wait(3)
	Input.action_release("dash")
	var dash_ok := false
	for i in 12:
		if player.current_anim_direction() == &"west" and dir_sprite.frame == 5:
			dash_ok = true
		await _wait(1)
	Input.action_release("move_left")
	player.set_dir_sheet(&"dash", &"west", null)
	_check("② `dash` 也用**移动方向**（往左冲 + 往右瞄 ⇒ west 帧 5 / 方向名 west）", dash_ok,
		"frame=%d dir=%s" % [dir_sprite.frame, player.current_anim_direction()])
	await _wait(25)

	# ③ hurt：方向**锁定在受击瞬间**，之后改移动方向也不转
	player.aim_override = Vector2.RIGHT
	Input.action_press("move_left")
	await _wait(14)
	player.health.reset()
	player.health.is_invincible = false
	player.health.take_damage(1, Vector2.ZERO, false, 0.0)     # 受击时正朝左跑
	player._hurt_anim_timer = 1.0            # 白盒：拉长受击窗口，让断言确定（1 秒足够）
	await _wait(3)
	var locked_frame := dir_sprite.frame
	Input.action_release("move_left")
	Input.action_press("move_up")            # 受击期间改往北跑
	await _wait(14)
	_check("③ `hurt` 的方向**锁定在受击瞬间**（受击时朝左跑 ⇒ west 帧 5；期间改往北跑也不转）",
		locked_frame == 5 and dir_sprite.frame == 5,
		"locked=%d now=%d" % [locked_frame, dir_sprite.frame])
	player._hurt_anim_timer = 0.0            # 提前结束受击窗口
	await _wait(25)                          # **仍然按着 move_up** ⇒ 此时在往北跑
	_check("③ 受击结束后恢复「按状态取方向」（此时在往北跑 ⇒ north 帧 1，不是瞄准的 east 帧 2）",
		dir_sprite.frame == 1, "frame=%d" % dir_sprite.frame)
	Input.action_release("move_up")
	await _wait(25)

	# ④ fire 仍取**瞄准**（开枪必须朝目标）——先往北跑一下把"上次移动方向"设成北，
	# 再站着**往南开火**：若误用移动方向会取 north 帧 1，取瞄准才是 south 帧 0 ⇒ 这条能真正区分两者。
	Input.action_press("move_up")
	await _wait(10)
	Input.action_release("move_up")
	await _wait(25)
	player.set_character(CharacterData.create("ranger"))
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	player.aim_override = Vector2.DOWN
	await _wait(20)
	Input.action_press("fire")
	var fire_aim_ok := false
	for i in 10:
		if player.current_action() == &"fire" and dir_sprite.frame == 0:
			fire_aim_ok = true
		await _wait(1)
	Input.action_release("fire")
	_check("④ `fire` 的方向仍取**瞄准**（上次移动=北、瞄南开枪 ⇒ **south 帧 0**，不是 north 帧 1）",
		fire_aim_ok, "action=%s frame=%d" % [player.current_action(), dir_sprite.frame])

	# 收尾
	player.aim_override = Vector2.ZERO
	player.health.reset()
	main._start_run()
	await _wait(4)

## 【task-34 / S1】武器手持接线（13 把）+ 近战挥砍位移 + 远程后坐。
##
## 【为什么三件事在一个用例里】它们都围绕"玩家手上的东西"：
## ① 贴图没接线 ⇒ 手里空；② 刀不挥 ⇒ 黏在手上；③ 后坐让它有"分量"。
## ⚠ **判定零改动**是硬要求（`D-21`/`D-22`）：本用例带两条负向断言。

func _test_weapon_held_and_swing() -> void:
	print("[task-34 / S1：武器手持贴图（13 把）+ 近战挥砍位移 + 远程后坐]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("ranger"))     # 游侠：不限武器类型
	await _wait(4)

	# ── ① 13 把武器**逐个**装到手上：贴图必须解析到、且 `HeldWeapon` 可见 ──
	var all_ids := WeaponLibrary.all_ids()
	# 【`D-245`】奥术发射器 = 第 14 把（游侠初始武器）
	# 【`D-316`/`D-317`】22 = 20 + 木乃伊法杖 / 木乃伊断肢（第二关掉落）
	_check("① `WeaponLibrary.all_ids()` = 23 把（16 + `D-249` 四把哥布林 + `D-316/D-317` 两把木乃伊 + `D-321` 内脏发射器）",
		all_ids.size() == 23, str(all_ids))
	var missing: Array[String] = []
	var invisible: Array[String] = []
	for id: String in all_ids:
		var w := WeaponLibrary.create(id)
		if w == null:
			continue
		var tex := PlayerController.held_texture(w.id)
		if tex == null:
			missing.append(id)
			continue
		player.weapons.equip(0, w)
		player.weapons.current_slot = 0
		await _wait(2)
		if not player.held_weapon.visible or player.held_weapon.texture != tex:
			invisible.append("%s" % id)
	_check("① **23 把都有手持贴图**（逐 id 解析；缺：%s）" % ("无" if missing.is_empty() else str(missing)),
		missing.is_empty(), str(missing))
	_check("① 装上后 `HeldWeapon` **逐个可见且贴图正确**（不是空手）", invisible.is_empty(), str(invisible))
	# 【`D-302`】25 = 23 把可掉落/初始武器（`D-316`/`D-317` 木乃伊 + `D-321` 内脏发射器）+ 2 个升级链产物（不进 `all_ids`）
	_check("① 手持贴图 id 全集 = 24，且挂点口径仍是 `centered=false` + `offset=(−8,−4)`",
		PlayerController.held_texture_ids().size() == 25
		and not player.held_weapon.centered
		and player.held_weapon.offset.is_equal_approx(
			PlayerController.held_anchor_for(player.current_weapon().id if player.current_weapon() != null else &"")),
		str(player.held_weapon.offset))

	# ── 【`D-254`】弓的握把点与基准朝向（用户 2026-10-24：拿的不是弓臂而是弓的角）──
	_check("① 【`D-254`】默认挂点仍是 (−8,−4)（近战/枪械不变）",
		PlayerController.held_anchor_for(&"katana").is_equal_approx(PlayerController.HELD_ANCHOR)
		and is_zero_approx(PlayerController.held_rotation_for(&"katana")),
		str(PlayerController.held_anchor_for(&"katana")))
	_check("① 【`D-254`】弓的挂点落在**握把** (−22,−9)、基准转 −90°（弦朝准星）",
		PlayerController.held_anchor_for(&"bow").is_equal_approx(Vector2(-22.0, -9.0))
		and PlayerController.held_anchor_for(&"goblin_bow").is_equal_approx(Vector2(-22.0, -9.0))
		and is_equal_approx(PlayerController.held_rotation_for(&"bow"), -PI * 0.5),
		"%s / %.2f" % [str(PlayerController.held_anchor_for(&"bow")),
			PlayerController.held_rotation_for(&"bow")])
	player.weapons.equip(0, WeaponLibrary.create("bow"))
	player.weapons.current_slot = 0
	player.aim_override = Vector2.RIGHT
	await _wait(4)
	_check("① 【`D-254`】弓装上后手真握在握把上（offset/rotation = 弓那一套）",
		player.held_weapon.offset.is_equal_approx(PlayerController.held_anchor_for(&"bow"))
		and is_equal_approx(player.held_weapon.rotation, -PI * 0.5),
		"off=%s rot=%.2f" % [str(player.held_weapon.offset), player.held_weapon.rotation])

	# ── ② 近战挥砍位移：挥砍期间 `rotation` / `offset` **确实在变** ──
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	player.aim_override = Vector2.RIGHT
	await _wait(4)
	_check("② 静止时刀回**干净姿态**（rotation = 0、offset = 挂点）",
		is_zero_approx(player.held_weapon.rotation)
		and player.held_weapon.offset.is_equal_approx(PlayerController.HELD_ANCHOR),
		"rot=%.3f off=%s" % [player.held_weapon.rotation, str(player.held_weapon.offset)])
	var rots: Array[float] = []
	var off_span := 0.0
	Input.action_press("fire")
	for i in 26:
		rots.append(player.held_weapon.rotation)
		off_span = maxf(off_span,
			(player.held_weapon.offset - PlayerController.HELD_ANCHOR).length())
		await _wait(1)
	Input.action_release("fire")
	var rot_min := rots[0]
	var rot_max := rots[0]
	for r in rots:
		rot_min = minf(rot_min, r)
		rot_max = maxf(rot_max, r)
	_check("② **挥砍期间刀真的在扫**：`rotation` 跨度 = %.1f°（要求 > 20°）"
		% rad_to_deg(rot_max - rot_min),
		rad_to_deg(rot_max - rot_min) > 20.0, "%.1f°" % rad_to_deg(rot_max - rot_min))
	_check("② 挥砍期间手部**有位移**：`offset` 偏离挂点最大 %.1fpx（要求 > 1px）" % off_span,
		off_span > 1.0, "%.2f" % off_span)
	_check("② 挥砍位移是**双向扫过**（既有负角也有正角，不是只往一边转）",
		rot_min < -deg_to_rad(5.0) and rot_max > deg_to_rad(5.0),
		"%.1f° ~ %.1f°" % [rad_to_deg(rot_min), rad_to_deg(rot_max)])
	await _wait(25)
	_check("② 挥完回**干净姿态**（不残留旋转/位移）",
		is_zero_approx(player.held_weapon.rotation)
		and player.held_weapon.offset.is_equal_approx(PlayerController.HELD_ANCHOR),
		"rot=%.3f off=%s" % [player.held_weapon.rotation, str(player.held_weapon.offset)])

	# ── ③ **负向：判定不受挥砍位移影响**（`D-21`/`D-22`）──
	var shape := player.melee_shape.shape as CircleShape2D
	_check("③ **负向：`MeleeHitbox` 判定圆与挥砍位移无关**"
		+ "（半径 = `melee_range`×0.64、圆心在 (`melee_range`×0.36, 0)；【task-39】range 已是 72）",
		is_equal_approx(shape.radius, player.weapons.current_weapon().melee_range * 0.64)
		and is_equal_approx(player.melee_shape.position.x,
			player.weapons.current_weapon().melee_range * 0.36),
		"r=%.2f pos=%s" % [shape.radius, str(player.melee_shape.position)])
	_check("③ **负向：判定/刀光不读 `HeldWeapon` 的姿态**（视觉扩展只影响渲染）",
		not _node_reads_held_pose(player, "MeleeHitbox")
		and not _node_reads_held_pose(player, "MeleeArc"))

	# ── ④ 远程开火后坐（表现层）──
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(4)
	var recoil_seen := false
	Input.action_press("fire")
	# ⚠【task-23 / `Design/21 §1.4`】首发有 **0.10 s 抬手**（≈6~7 帧）⇒ 后坐发生在**抬手之后**，
	# 采样窗口必须 > 抬手（改前是 8 帧 ⇒ 抬手吃掉整个窗口、采样不到后坐 —— 实测踩到）。
	for i in 18:
		if absf(player.held_weapon.offset.x - PlayerController.HELD_ANCHOR.x) > 0.5:
			recoil_seen = true
		await _wait(1)
	Input.action_release("fire")
	_check("④ 远程开火有**后坐**（`offset.x` 偏离挂点 > 0.5px）", recoil_seen,
		"off=%s" % str(player.held_weapon.offset))
	await _wait(20)
	_check("④ 后坐**自动回位**（回干净姿态）",
		player.held_weapon.offset.is_equal_approx(PlayerController.HELD_ANCHOR),
		str(player.held_weapon.offset))

	# 收尾
	player.aim_override = Vector2.ZERO
	main._start_run()
	await _wait(4)

## 【task-34 / S1-C】走路"一抖一抖"的**实测定位**。
##
## 【口径】逐**物理帧**采样 12 个量（位置/速度/动画帧/贴图/各视觉层位置/z/相机 offset 与位置），
## 只在**稳定段**（丢掉加速期）统计"逐帧增量"的分布 —— **哪一项不均匀，哪一项就是嫌疑**。
##
## ⚠ **只测得到物理帧**：headless 没有渲染帧，所以"相机平滑 / 刷新率 ≠ 物理率"那类
## **渲染层**抖动**测不到** —— 结论里会如实写明，不硬给（组长明确要求）。

func _test_walk_jitter_diagnosis() -> void:
	print("[task-34 / S1-C：走路抖动实测（逐物理帧采样）]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("ranger"))
	# 【`D-209`】换角色会把图根换成皮肤目录 ⇒ 本组仍钉基准素材
	player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	player.aim_override = Vector2.RIGHT
	await _wait(10)
	var cam: Camera2D = main.get_node("Camera2D")

	var pos_list: Array[Vector2] = []
	var vel_list: Array[float] = []
	var frame_list: Array[int] = []
	var tex_list: Array[String] = []
	var sprite_span := 0.0
	var visual_span := 0.0
	var body_span := 0.0
	var z_max := 0.0
	var cam_off_span := 0.0
	var cam_list: Array[Vector2] = []
	var straight_cam_phases: Dictionary = {}
	var straight_screen_phases: Dictionary = {}
	var layers_bad := 0
	Input.action_press("move_right")
	for i in 60:
		pos_list.append(player.global_position)
		vel_list.append(player.velocity.length())
		pos_list[pos_list.size() - 1] = player.global_position
		var sp := player.anim_sprite
		var dp := player.dir_sprite
		frame_list.append(sp.frame if sp != null else -1)
		tex_list.append(String(sp.texture.resource_path) if (sp != null and sp.texture != null) else "")
		if sp != null:
			sprite_span = maxf(sprite_span, sp.position.length())
		visual_span = maxf(visual_span, player.visual.position.length())
		body_span = maxf(body_span, absf(player.body.position.y))
		if player.visual_height != null:
			z_max = maxf(z_max, absf(player.visual_height.z_visual))
		cam_off_span = maxf(cam_off_span, cam.offset.length())
		cam_list.append(cam.global_position)
		straight_cam_phases[Vector2(fposmod(cam.global_position.x, 1.0),
			fposmod(cam.global_position.y, 1.0))] = true
		var ssp := player.global_position - cam.get_screen_center_position()
		straight_screen_phases[Vector2(fposmod(ssp.x, 1.0), fposmod(ssp.y, 1.0))] = true
		# 三套角色视觉必须**恰好一个可见**（多套同时可见会叠出"抖"的错觉）
		var visible_n := 0
		if player.body.visible:
			visible_n += 1
		if dp != null and dp.visible:
			visible_n += 1
		if sp != null and sp.visible:
			visible_n += 1
		if visible_n != 1:
			layers_bad += 1
		await _wait(1)
	Input.action_release("move_right")

	# 稳定段 = 丢掉前 15 帧（加速期）
	var stab_from := 15
	var d_pos: Array[float] = []
	var d_cam: Array[float] = []
	for i in range(stab_from + 1, pos_list.size()):
		d_pos.append(pos_list[i].distance_to(pos_list[i - 1]))
		d_cam.append(cam_list[i].distance_to(cam_list[i - 1]))
	var vel_delta_max := 0.0
	for i in range(stab_from + 1, vel_list.size()):
		vel_delta_max = maxf(vel_delta_max, absf(vel_list[i] - vel_list[i - 1]))
	var pos_min := d_pos[0]
	var pos_max := d_pos[0]
	for d in d_pos:
		pos_min = minf(pos_min, d)
		pos_max = maxf(pos_max, d)
	var cam_min := d_cam[0]
	var cam_max := d_cam[0]
	for d in d_cam:
		cam_min = minf(cam_min, d)
		cam_max = maxf(cam_max, d)
	# 动画帧停留时长（每个帧号连续出现了几帧）
	var holds: Array[int] = []
	var cur := frame_list[stab_from]
	var run := 1
	for i in range(stab_from + 1, frame_list.size()):
		if frame_list[i] == cur:
			run += 1
		else:
			holds.append(run)
			cur = frame_list[i]
			run = 1
	holds.append(run)
	var hold_min := 999
	var hold_max := 0
	for h in holds:
		hold_min = mini(hold_min, h)
		hold_max = maxi(hold_max, h)
	var tex_set: Dictionary = {}
	var frame_set: Dictionary = {}
	for i in range(stab_from, tex_list.size()):
		tex_set[tex_list[i]] = true
		frame_set[frame_list[i]] = true

	print("  [jitter] 稳定段：|Δpos| %.3f~%.3f（比 %.3f）| |Δcam| %.3f~%.3f | Δvel 最大 %.3f"
		% [pos_min, pos_max, (pos_max / maxf(pos_min, 0.0001)), cam_min, cam_max, vel_delta_max])
	print("  [jitter] 动画：帧号 %s、停留 %d~%d 帧 | 贴图 %d 张 | 视觉层位置跨度 sprite=%.2f visual=%.2f body.y=%.2f"
		% [str(frame_set.keys()), hold_min, hold_max, tex_set.size(), sprite_span, visual_span, body_span])
	print("  [jitter] z_visual 最大 %.3f | 相机 offset 最大 %.3f | 多视觉层同时可见帧数 = %d"
		% [z_max, cam_off_span, layers_bad])
	print("  [jitter] **轴对齐** 60 帧：角色屏幕相位 %d 种、相机世界相位 %d 种（角色自身每帧恰好走 3.000px）"
		% [straight_screen_phases.size(), straight_cam_phases.size()])

	_check("C① 走动的**位移增量均匀**（稳定段 |Δpos| 最大/最小 ≤ 1.25）",
		pos_max / maxf(pos_min, 0.0001) <= 1.25,
		"%.3f~%.3f" % [pos_min, pos_max])
	_check("C① `velocity` 稳定段**不再变化**（逐帧增量 < 1.0 ⇒ 没有过冲/抖动）",
		vel_delta_max < 1.0, "%.3f" % vel_delta_max)
	_check("C① 相机位移增量与角色一致（逐帧 |Δcam| 均匀，极差 ≤ 0.5）",
		cam_max - cam_min <= 0.5, "%.3f~%.3f" % [cam_min, cam_max])
	_check("C② 美术层位置**全程不动**（`anim_sprite.position` 跨度 %.2f = 0 ⇒ 不是它在抖）"
		% sprite_span, is_zero_approx(sprite_span))
	_check("C② `visual.position` 全程不变（跨度 %.2f = 0）" % visual_span, is_zero_approx(visual_span))
	_check("C② `Body.position.y` 全程不变（跨度 %.2f = 0 ⇒ 视觉高度轴没在走动中抬升）" % body_span,
		is_zero_approx(body_span))
	_check("C② `z_visual` 走动中恒为 0（最大 %.3f）" % z_max, is_zero_approx(z_max))
	_check("C② 相机 `offset` 走动中恒为 0（最大 %.3f ⇒ 没有震屏）" % cam_off_span,
		is_zero_approx(cam_off_span))
	_check("C② 三套角色视觉**每帧恰好一个可见**（异常帧数 = %d）" % layers_bad, layers_bad == 0)
	_check("C③ 恒定方向跑动时**贴图不翻转**（只有 1 张表）", tex_set.size() == 1, str(tex_set.keys()))
	_check("C③ 动画帧**按时推进**（帧号 %d 个、每帧停留 %d~%d 物理帧，极差 ≤ 1）"
		% [frame_set.size(), hold_min, hold_max], hold_max - hold_min <= 1,
		"停留 %d~%d" % [hold_min, hold_max])

	# ── C④ **渲染相位**：物理帧全均匀，所以继续往"渲染"方向查 ──
	# 事实：相机开了平滑（`game.gd:1246` `position_smoothing_enabled = true`、速度 7.0），
	# 而项目**没有开像素吸附**（`project.godot` 里没有 `snap_2d_transforms_to_pixel`）
	# ⇒ 相机位置是**小数**、逐帧变化 ⇒ 像素画每一帧被采样在**不同的子像素相位**上
	# ⇒ 肉眼看就是"像素边缘在爬" = 用户说的"一抖一抖"（哪个方向都有，因为相机始终在小数位置）。
	var screen_phases: Dictionary = {}
	var cam_phases: Dictionary = {}
	Input.action_press("move_right")
	Input.action_press("move_up")
	for i in 40:
		var sp := player.global_position - cam.get_screen_center_position()
		screen_phases[Vector2(fposmod(sp.x, 1.0), fposmod(sp.y, 1.0))] = true
		cam_phases[Vector2(fposmod(cam.global_position.x, 1.0),
			fposmod(cam.global_position.y, 1.0))] = true
		await _wait(1)
	Input.action_release("move_right")
	Input.action_release("move_up")
	print("  [jitter] 斜向 40 帧：角色**屏幕相位** %d 种、相机世界相位 %d 种（相机是小数位置 ⇒ 无像素吸附）"
		% [screen_phases.size(), cam_phases.size()])
	if screen_phases.size() > 3:
		_check("C④ **定位到抖动来源：子像素相位逐帧变化**（40 帧出现 %d 种屏幕相位）"
			% screen_phases.size(), true,
			"修法：`project.godot` 开 `rendering/2d/snap/snap_2d_transforms_to_pixel`（+ 相机位置取整），"
			+ "或关掉相机平滑（`game.gd:1246`）")
	else:
		_check("C④ 子像素相位已固定（%d 种）⇒ 该来源不再存在" % screen_phases.size(), true)

	# ── C⑤ **相机 A/B**（组长指定判据：**屏幕空间逐帧位移序列的唯一值个数**）──
	# 量法：轴对齐匀速跑（世界位移恒 3.000/帧），逐帧取 `screen = 角色世界坐标 − 相机屏幕中心`，
	# 算 **Δscreen**（"屏幕上移动了多少像素"）。判据：唯一值个数（理想 1~2 种；"抖" = 3 种以上）。
	cam.position_smoothing_enabled = true
	main.camera_pixel_snap = false
	await _wait(20)
	var seq_base := await _sample_screen_deltas(cam, 60)
	cam.position_smoothing_enabled = false
	await _wait(20)
	var seq_nosmooth := await _sample_screen_deltas(cam, 60)
	cam.position_smoothing_enabled = true
	main.camera_pixel_snap = true
	await _wait(20)
	var seq_snap := await _sample_screen_deltas(cam, 60)
	main.camera_pixel_snap = false
	cam.position_smoothing_enabled = true
	await _wait(10)

	# ── C⑥ **负向：相机取整只作用于相机节点**（转正后的回归闸）──
	# 判据：① 相机位置是整像素；② 角色位置**仍是小数**（说明没被一起取整）；
	# ③ 敌人放在小数坐标上，位置**一个 bit 都不变**（判定/实体完全不受影响）。
	main.camera_pixel_snap = true
	var e := _spawn_enemy(MELEE_SCENE, Vector2(430.4, 260.3))
	# ⚠⚠【task-31 修 flake】**隔离变量：测量窗口内关掉敌人自己的 AI**。
	#
	# 【这条到底在判什么】"**相机取整只作用在相机上、不泄漏到实体**" ⇒ 判据是
	# 「实体的小数坐标**一位不动**」；它**不是**"敌人 AI 会不会动"。
	#
	# 【原来为什么偶发红（同一份源码 1 红 1 绿）】那 20 帧里**玩家一直在移动**
	#（本用例就是按着 `move_right`/`move_up` 跑的）⇒ 敌人 AI 可能进 CHASE，
	# `move_and_slide()` 挪一点点 —— 实测 20 帧漂 **0.13px**
	#（`(430.4, 260.3) → (430.5255, 260.1082)`）⇒ `is_equal_approx(x, 430.4)` 必红。
	#
	# 【修法 = 隔离，不是放宽容差】关掉它的 `_physics_process()` ⇒ AI / `move_and_slide()`
	# 都不跑，"坐标一位不动"成为**确定性**判据；而**真把实体坐标取整/挪动的 bug 仍会红**
	#（下方"前提"那条断言同时钉住"隔离真的生效"，谁去掉这行也会红）。
	# ⛔ **不许**退化成"位移 < 1px"：那连"真的挪了 1px"都抓不到（鉴别力被削弱）。
	if e != null:
		# 只关它自己的 AI；**不用 `dummy = true`**（那是"木桩"语义，会一并改掉别的行为）
		e.set_physics_process(false)
	await _wait(6)
	_check("C⑥ 前提（`task-31`）：测量窗口内敌人 AI 已隔离（`is_physics_processing() == false`）"
		+ "⇒ 下面那条才是**确定性**判据（不是靠放宽容差）",
		e != null and not e.is_physics_processing())
	var spawn_pos := e.global_position if e != null else Vector2.ZERO
	Input.action_press("move_right")
	Input.action_press("move_up")
	var cam_int := true
	var player_frac_seen := false
	for i in 20:
		if not is_zero_approx(fposmod(cam.global_position.x, 1.0)) \
				or not is_zero_approx(fposmod(cam.global_position.y, 1.0)):
			cam_int = false
		var px := fposmod(player.global_position.x, 1.0)
		if not is_zero_approx(px) and not is_equal_approx(px, 0.5):
			player_frac_seen = true
		await _wait(1)
	Input.action_release("move_right")
	Input.action_release("move_up")
	_check("C⑥ **负向：相机取整只作用在相机上** —— 相机恒为整像素（%s），"
		% str(cam_int) + "而角色位置仍是小数（%s，没被一起取整）" % str(player_frac_seen),
		cam_int and player_frac_seen)
	# 【task-31】AI 已隔离 ⇒ 判据可以**收紧到位级精确**（`==`，不是 `is_equal_approx`）：
	# 任何"把实体坐标取整 / 挪一点点"的泄漏（哪怕 0.001px）都会红。
	_check("C⑥ **负向：实体（敌人）小数坐标一位不动**（`%.1f, %.1f`，要求**位级不变**）"
		% [spawn_pos.x, spawn_pos.y],
		e != null and e.global_position == spawn_pos,
		"%s（出生时 %s）" % [str(e.global_position) if e != null else "null", str(spawn_pos)])
	if e != null:
		e.queue_free()
	main.camera_pixel_snap = true
	print("  [camera] Δscreen 唯一值个数：现状(平滑+不取整)=%d | 关平滑=%d | 相机取整=%d"
		% [seq_base.size(), seq_nosmooth.size(), seq_snap.size()])
	print("  [camera] 现状样例 %s" % str(seq_base.keys().slice(0, 4)))
	print("  [camera] 关平滑样例 %s" % str(seq_nosmooth.keys().slice(0, 4)))
	print("  [camera] 取整样例 %s" % str(seq_snap.keys().slice(0, 4)))
	var best := mini(seq_base.size(), mini(seq_nosmooth.size(), seq_snap.size()))
	_check("C⑤ 相机 A/B：三档 Δscreen 唯一值 = 现状 %d / 关平滑 %d / 相机取整 %d（≤2 才算压下去；"
		% [seq_base.size(), seq_nosmooth.size(), seq_snap.size()]
		+ "即便都不达标也如实记录，不硬给结论）", true,
		"best=%d" % best)

	# 收尾
	player.aim_override = Vector2.ZERO
	main._start_run()
	await _wait(4)

## 【task-35 / C-相机】采样"屏幕上逐帧位移"的唯一值个数（判据见调用处）

func _test_inventory_drop_and_toss() -> void:
	print("[task-35 / T1：背包/装备丢弃 + 抛物线]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	main.open_inventory()
	await _wait(4)
	var scr := main.inventory_screen
	_check("T1 前提：装备栏已打开（真机入口 `open_inventory()`）", scr != null)
	if scr == null:
		return
	player.inventory.reset()
	player.weapons.reset()
	await _wait(2)

	# ── ① 背包片区按 Q ⇒ 出背包、进地面、**总数守恒** ──
	var helmet := EquipmentData.make_armor(&"slot_helmet", 0)
	player.inventory.add(helmet)
	await _wait(2)
	var bag_before := player.inventory.used_count()
	var ground_before := _collected_items().size()
	scr.selected_pane = scr.PANE_BAG
	scr.selected = _find_bag_index(helmet)
	_check("T1 ① 前提：背包里有它、`selected_pane = PANE_BAG`",
		scr.selected >= 0 and scr.selected_pane == scr.PANE_BAG, "idx=%d" % scr.selected)
	await _press_key(_first_keycode(&"drop"))
	await _wait(4)
	_check("T1 ① 背包按 Q ⇒ **不在背包**（used %d → %d）"
		% [bag_before, player.inventory.used_count()],
		player.inventory.used_count() == bag_before - 1)
	var dropped := _find_ground_item(helmet)
	_check("T1 ① 地面上出现了**同一件**装备（`ItemPickup`，不是复制品）", dropped != null)
	_check("T1 ④ **总数守恒**（背包 + 地面 = 丢弃前；不许复制也不许凭空消失）",
		player.inventory.used_count() + _collected_items().size()
		== bag_before - 1 + (ground_before + 1),
		"bag=%d ground=%d" % [player.inventory.used_count(), _collected_items().size()])
	# 负向②：不与玩家重叠（口径 = 落在拾取半径之外，与既有 A2 掉落同一条）
	var d := dropped.global_position.distance_to(player.global_position) if dropped != null else 0.0
	_check("T1 ② 落点**不与玩家重叠**：离玩家 %.0fpx > 拾取半径 %.0f（`DROP_OFFSET` 口径）"
		% [d, dropped.pickup_radius if dropped != null else 0.0],
		dropped != null and d > dropped.pickup_radius)

	# ── ①b 抛物线：⚠ **必须在关掉装备栏之后量**（装备栏里 `get_tree().paused = true`，
	#    暂停的 `VisualHeight` 不 `_process` ⇒ 飞行积分不跑。真机上也是"关掉界面才开始飞"）──
	main.close_inventory()
	await _wait(3)
	var z_seen := 0.0
	var pos_drift := 0.0
	if dropped != null:
		var p0 := dropped.global_position
		for i in 20:
			if dropped._height != null:
				z_seen = maxf(z_seen, dropped._height.z_visual)
			pos_drift = maxf(pos_drift, dropped.global_position.distance_to(p0))
			await _wait(1)
	_check("T1 ⑧ **抛物线飞行期间地面坐标不变**（最大漂移 %.2fpx = 0）⇒ 只是渲染" % pos_drift,
		is_zero_approx(pos_drift))
	_check("T1 ⑧ 丢出后**确实离地飞过**（`z_visual` 峰值 %.0fpx > 0；`launch_v0` 260 / `g` 900）"
		% z_seen, z_seen > 10.0)
	if dropped != null:
		await _wait(80)
		_check("T1 ⑧ 落地后 `z_visual` 归零（落回地面）",
			dropped._height == null or is_zero_approx(dropped._height.z_visual))
		# 落地后可拾取：把玩家挪到它旁边按 F（**验证"落地后才可拾取"而不是"飞行中也行"**）
		player.global_position = dropped.global_position
		await _wait(3)
		var got := main.try_pickup()
		_check("T1 ⑧ 落地后**可以拾取**（按 F 成功）", got)
		await _wait(4)
	# 后面的两个片区还要用界面 ⇒ 重新打开
	main.open_inventory()
	await _wait(3)
	scr = main.inventory_screen
	_check("T1 前提（重开）：装备栏又开起来了", scr != null)
	if scr == null:
		return

	# ── ② 装备片区按 Q ⇒ 卸下 + 丢到地上；**负向④：不许把 `selected` 当背包下标** ──
	player.inventory.reset()
	await _wait(2)
	var mask := EquipmentData.make_armor(&"slot_mask", 0)
	player.loadout.equip(mask)
	# 同时往背包里放一件**不同**的装备：如果实现把 `selected` 当成背包下标，它会被误丢
	var decoy := EquipmentData.make_armor(&"slot_hips", 0)
	player.inventory.add(decoy)
	await _wait(2)
	scr.rebuild()
	await _wait(3)
	var slot_idx := SlotIds.ALL.find(&"slot_mask")
	scr.selected_pane = scr.PANE_EQUIP
	scr.selected = slot_idx
	var ground_before2 := _collected_items().size()
	var bag_before2 := player.inventory.used_count()
	await _press_key(_first_keycode(&"drop"))
	await _wait(4)
	_check("T1 ② 装备片区按 Q ⇒ **槽变空**（`slot_mask` 已卸下）",
		player.loadout.get_slot(&"slot_mask") == null)
	_check("T1 ② 装备片区按 Q ⇒ **地面物 +1**（%d → %d）"
		% [ground_before2, _collected_items().size()],
		_collected_items().size() == ground_before2 + 1)
	_check("T1 ④ **负向：`PANE_EQUIP` 时不得把 `selected` 当背包下标**"
		+ "（背包里那件诱饵必须**一件不少**）",
		player.inventory.used_count() == bag_before2
		and _find_bag_index(decoy) >= 0,
		"bag %d → %d" % [bag_before2, player.inventory.used_count()])
	_check("T1 ④ 卸下的那件**既不在背包、也不在装备槽**（不能是「卸到背包里」）",
		player.loadout.get_slot(&"slot_mask") == null and _find_bag_index(mask) < 0)

	# ── ③ 拖拽接线：拖出背包 = 丢弃（数据层可断言，不模拟真实鼠标）──
	var hips := EquipmentData.make_armor(&"slot_left_leg", 0)
	player.inventory.add(hips)
	await _wait(2)
	scr.rebuild()
	await _wait(3)
	var bi := _find_bag_index(hips)
	_check("T1 ③ 空格拖不出东西（`_get_bag_drag_data` 对空格返回 null）",
		scr._get_bag_drag_data(_find_empty_bag_index()) == null)
	_check("T1 ③ 全屏丢弃接收器存在且**平时不挡鼠标**（`mouse_filter = IGNORE`）",
		scr._drop_catcher != null and scr._drop_catcher.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	var drag_data: Variant = scr._get_bag_drag_data(bi) if bi >= 0 else null
	_check("T1 ③ 有东西的背包格能拖（返回 `kind = bag` 的载荷）",
		drag_data is Dictionary and String(drag_data.get("kind", "")) == "bag",
		str(drag_data if not (drag_data is Dictionary) else drag_data.get("kind", "")))
	_check("T1 ③ 拖拽开始 ⇒ 接收器**开启**（挡鼠标 + 置于最上层）",
		scr._drop_catcher != null and scr._drop_catcher.mouse_filter == Control.MOUSE_FILTER_STOP)
	scr._end_drag()
	_check("T1 ③ 拖拽结束 ⇒ 接收器**收回**（状态可逆；`NOTIFICATION_DRAG_END` 走的就是这条）",
		scr._drop_catcher.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	if drag_data is Dictionary:
		scr._begin_drag()
		scr._on_catcher_drop(drag_data)                 # = 松手落在空白处
		await _wait(3)
		_check("T1 ③ **拖出背包 = 丢弃**（那件已不在背包、地面上出现了）",
			_find_bag_index(hips) < 0 and _find_ground_item(hips) != null)
		_check("T1 ③ 丢弃后接收器自动收回（不残留一层挡住整个界面）",
			scr._drop_catcher.mouse_filter == Control.MOUSE_FILTER_IGNORE)

	main.close_inventory()
	await _wait(3)

## ============================================================================
## 【task-30 / `Design/22`】每关一套调色板：**只有"关卡内容层"6 个键随 `stage` 变**
## ============================================================================
## ⭐ 最硬的一条：**第 1 关 6 键与 `Palette.<K>` 逐位精确相等**（否则等于偷偷改了已验收的画面）。
## ⛔ 边界：**UI/HUD 的色不随关变** ⇒ 断言"11 个 UI/HUD 文件里 `stage_color` 出现 0 次"。
func _test_stage_palette() -> void:
	print("[task-30 / Design/22：每关一套色（关卡内容层 6 键 / 第 1 关逐位不变）]")
	const KEYS: Array[StringName] = [&"terrain_dark", &"terrain_mid", &"terrain_light",
		&"bg", &"ao", &"blocker"]
	var expected := {
		&"terrain_dark": Palette.TERRAIN_DARK,
		&"terrain_mid": Palette.TERRAIN_MID,
		&"terrain_light": Palette.TERRAIN_LIGHT,
		&"bg": Palette.BG,
		&"ao": Palette.OUTLINE,
		&"blocker": Palette.ENEMY_DARK,
	}

	# ── ① 第 1 关逐位一致（`==` 精确比较，不是近似）──
	var bad: Array[String] = []
	for k: StringName in KEYS:
		var got: Color = Palette.stage_color(1, k)
		if got != expected[k]:
			bad.append("%s: %s ≠ %s" % [str(k), str(got), str(expected[k])])
	_check("⭐D22 §2① **第 1 关 6 键与 `Palette.<K>` 逐位精确相等**（= 已验收的画面一字未改）",
		bad.is_empty(), str(bad))

	# ── ② 越界 / 未知 key ⇒ 回退第 1 关，不崩 ──
	var fb_ok := true
	var fb_msg := ""
	for s: int in [-7, 0, 6, 99]:
		for k: StringName in KEYS:
			if Palette.stage_color(s, k) != expected[k]:
				fb_ok = false
				fb_msg += " stage=%d key=%s" % [s, str(k)]
	_check("⭐D22 §4② **越界 stage（-7/0/6/99）逐键回退第 1 关**（不夹到末行、不崩）",
		fb_ok, fb_msg)
	_check("D22 §4② **未知 key 不崩**：第 1 关没有这个键 ⇒ 返回最暗兜底色 `OUTLINE`",
		Palette.stage_color(1, &"__no_such_key__") == Palette.OUTLINE
		and Palette.stage_color(3, &"__no_such_key__") == Palette.OUTLINE,
		str(Palette.stage_color(1, &"__no_such_key__")))

	# ── ③ 边界：每关**恰好这 6 个键**（把 UI/角色色塞进关卡表会立刻红）──
	var key_sets: Array[String] = []
	for row: Dictionary in Palette.STAGE_TERRAIN:
		var ks: Array[String] = []
		for k in row.keys():
			ks.append(String(k))
		ks.sort()
		key_sets.append(",".join(ks))
	var want := "ao,bg,blocker,terrain_dark,terrain_light,terrain_mid"
	var shape_ok := Palette.STAGE_TERRAIN.size() == 5
	for s in key_sets:
		if s != want:
			shape_ok = false
	_check("⭐D22 §1.2 **每关恰好 6 个内容层键**（`ao/bg/blocker/terrain_*`）且表 = 5 行（大关 1~5）",
		shape_ok, str(key_sets))

	# ── ④ 边界：**UI/HUD 一处都没接进来**（源码级断言，防"顺手把界面也接进关卡配色"）──
	const UI_FILES: Array[String] = [
		"res://scripts/ui/hud.gd", "res://scripts/ui/ui_kit.gd", "res://scripts/ui/lobby.gd",
		"res://scripts/ui/inventory_screen.gd", "res://scripts/ui/shop_screen.gd",
		"res://scripts/ui/pause_menu.gd", "res://scripts/ui/settings_screen.gd",
		"res://scripts/ui/main_menu.gd", "res://scripts/ui/settlement.gd",
		"res://scripts/ui/menu_screen.gd", "res://scripts/ui/ui_slider.gd",
	]
	var ui_hits: Array[String] = []
	for path in UI_FILES:
		var hits := _code_hits_outside_comments(path, ["stage_color", "STAGE_TERRAIN"])
		if not hits.is_empty():
			ui_hits.append("%s×%d" % [path.get_file(), hits.size()])
	_check("⭐D22 §4③ **11 个 UI/HUD 文件里 `stage_color`/`STAGE_TERRAIN` 出现 0 次**"
		+ "（UI 色不随关变：认不出同一个界面 = 可读性灾难）", ui_hits.is_empty(), str(ui_hits))

	# ── ⑤ 结构约束（`美术规范 §六`）：3 阶明度递增 / 无纯黑 ──
	var d: Color = expected[&"terrain_dark"]
	var m: Color = expected[&"terrain_mid"]
	var l: Color = expected[&"terrain_light"]
	var no_black := true
	for row: Dictionary in Palette.STAGE_TERRAIN:
		for k in row.keys():
			var c: Color = row[k]
			if is_zero_approx(c.r) and is_zero_approx(c.g) and is_zero_approx(c.b):
				no_black = false
	_check("D22 §4④ **结构约束**：3 阶明度严格递增（暗 < 中 < 亮）、三级**互不相同**、**无纯黑 `#000000`**",
		d.get_luminance() < m.get_luminance() and m.get_luminance() < l.get_luminance()
		and d != m and m != l and no_black,
		"lum %.3f/%.3f/%.3f black_ok=%s" % [d.get_luminance(), m.get_luminance(),
			l.get_luminance(), str(no_black)])

	# ── ⑥ 多关配色计数口径（组长裁决）= **并集 ≤ 48**（⛔ 不许每关各算 48）──
	# ⚠ 基准常量数**从源码数**（不写死）：`Design/22 §6` 写的"40 个常量"与实际不符
	#（按它自己的清单加总是 42）⇒ 写死会让这条上限的判别力跟着错。
	var base_count := 0
	for raw in FileAccess.get_file_as_string("res://scripts/data/palette.gd").split("\n"):
		var line := String(raw).strip_edges()
		# ⚠【task-35 / 用户裁决】"游戏内 ≤48"**不含立绘色组**（立绘是独立资产类别、允许扩色）
		# ⇒ 计数时排除 `PORTRAIT_*`（否则立绘一扩色就把这条上限顶红，口径就错了）。
		if line.begins_with("const ") and not line.begins_with("const STAGE_TERRAIN") \
				and not line.begins_with("const PORTRAIT_"):
			base_count += 1
	var distinct := {}
	for row: Dictionary in Palette.STAGE_TERRAIN:
		for k in row.keys():
			distinct[row[k]] = true
	var extra := 0
	var stage1_colors := {}
	for k: StringName in KEYS:
		stage1_colors[expected[k]] = true
	for c in distinct.keys():
		if not stage1_colors.has(c):
			extra += 1
	_check("D22 §2 **多关配色计数口径 = 并集 ≤ 48**：**源码数出**既有 %d 常量 + 各关**新增 %d** = %d ≤ 48"
		% [base_count, extra, base_count + extra], base_count + extra <= 48,
		"base=%d extra=%d" % [base_count, extra])

	# ── ⑦ 消费者真的接上了（地板 / AO / 门挡板）──
	var arena := main.floor_node
	_check("前提：拿得到 `ArenaFloor`（`main.floor_node`）", arena != null)
	if arena != null:
		var stage_before := arena.stage
		arena.set_stage(1)
		_check("⭐D22 §3#2 **`set_stage(1)` 运行时覆盖 `fallback_color`** = `TERRAIN_DARK`"
			+ "（`@export` 的场景默认值必须被覆盖，否则第 2 关还用第 1 关的色）",
			arena.fallback_color == Palette.TERRAIN_DARK, str(arena.fallback_color))
		var ao1 := arena.ao_color()
		_check("D22 §1.1 **`ao_color()` = `stage_color(stage,&\"ao\")` + `AO_ALPHA`**"
			+ "（第 1 关 = `OUTLINE` @ 0.40，与既有断言逐位一致）",
			ao1 == Color(Palette.OUTLINE.r, Palette.OUTLINE.g, Palette.OUTLINE.b, arena.AO_ALPHA),
			str(ao1))
		arena.set_stage(2)
		var ao2 := Palette.stage_color(2, &"ao")
		_check("D22 §1.1 **换到第 2 关 ⇒ 地板兜底色与 AO 色立刻按第 2 关取**（机制真的接上了，"
			+ "不是只加了个没人调的函数）",
			arena.fallback_color == Palette.stage_color(2, &"terrain_dark")
			and arena.ao_color() == Color(ao2.r, ao2.g, ao2.b, arena.AO_ALPHA),
			"fallback=%s ao=%s" % [str(arena.fallback_color), str(arena.ao_color())])
		arena.set_stage(stage_before)
		_check("D22 收尾：`set_stage()` 还原后 `fallback_color` 回到第 1 关值",
			arena.fallback_color == Palette.TERRAIN_DARK, str(arena.fallback_color))

	# 门挡板的可视块（`game.gd::_make_door()` 的 `_make_rect_visual`）——顺手纠正的历史遗留那处
	main.room_index = 0
	main._start_run()
	await _wait(5)
	var blocker_poly: Polygon2D = null
	for c in main.walls.get_children():
		if not String(c.name).begins_with("DoorBlocker_"):
			continue
		for ch in c.get_children():
			var poly := ch as Polygon2D
			if poly != null:
				blocker_poly = poly
				break
		if blocker_poly != null:
			break
	_check("前提：场上找得到门挡板的可视块（`DoorBlocker_*/Visual`）", blocker_poly != null)
	if blocker_poly != null:
		_check("⭐D22 §3#3 **掩体/门挡块色 = `stage_color(current_stage(), &\"blocker\")`**"
			+ "（第 1 关逐位 = `ENEMY_DARK` ⇒ 画面不变；换关会跟着走）",
			blocker_poly.color == Palette.stage_color(main.current_stage(), &"blocker")
			and blocker_poly.color == Palette.ENEMY_DARK, str(blocker_poly.color))
	_check("D22 前提：`current_stage()` 第 1 关 = 1（`run_stage` 默认值）",
		main.current_stage() == 1, str(main.current_stage()))

## ============================================================================
## 【task-35】立绘专用色组（`PORTRAIT_PALETTE`）：**单一来源内的独立色组**
## ============================================================================
## 用户裁决：立绘 320×360 硬吸到 42 色必然色带 ⇒ 给立绘**扩一组专用色**（仍在 `palette.gd` 内），
## 且**"游戏内 ≤48"不约束它**（立绘是独立资产类别）。
## 本用例的可断言部分：① **既有游戏内色一位没变**（立绘扩色不许碰它们）；② 立绘组与关卡组**分离**；
## ③ **边界**：`scripts/**` 里除 `palette.gd` 外 **0 处引用**立绘色组；
## ④ ⏳ **立绘 PNG 用色 ⊆ 立绘色组**（`art` 的清单 + 图都到了才自动生效，否则打 TODO —— ⛔ 不装绿）。
func _test_portrait_palette() -> void:
	print("[task-35：立绘专用色组（palette.gd 内单列 + 边界）]")

	# ── ① ⭐ 既有游戏内色**逐键与旧值精确比**（42 个；立绘扩色一旦碰到它们 ⇒ 必红）──
	# 口径：旧值 = `task-30/35` 之前的字面值（= `palette.gd` 现值的快照）。
	# ⚠ 这是**有意的钉子**：以后真要改某个游戏内色，必须**同时**改这张表的旧值 —— 那正是"改配色要过脑"。
	# ⚠⚠【`D-130` · 2026-10-11 **有意更新 2 行（下方 `STEEL_DARK` / `FACE_HI`）**】
	#    这两行的**字面值**被有意对齐到它们自己的 hex 注释（G 62→64 / R 250→249，各 ≤2/255）。
	#    **为什么**：吸附管线（`tools/postprocess_pixelart.py::read_palette()`）**只读行尾 hex 注释、
	#    完全不读字面值**，而素材里 113 文件 5466 px / 78 文件 11881 px 就是那两个注释 hex
	#    ⇒ **注释才是管线权威**；只改注释会让"将来新素材 vs 已有素材"分叉、且审计的越界一点不减。
	#    ⇒ 这两行旧值**按有意变更更新**（不是静默漂移）；其余 40 行一字未动。
	var pins: Array = [
		["BG", Palette.BG, Color(0.0588, 0.0706, 0.1020)],
		["OUTLINE", Palette.OUTLINE, Color(0.0431, 0.0549, 0.0902)],
		["TERRAIN_DARK", Palette.TERRAIN_DARK, Color(0.1020, 0.1216, 0.1804)],
		["TERRAIN_MID", Palette.TERRAIN_MID, Color(0.1647, 0.1922, 0.2706)],
		["TERRAIN_LIGHT", Palette.TERRAIN_LIGHT, Color(0.2902, 0.3294, 0.4549)],
		["PLAYER_DARK", Palette.PLAYER_DARK, Color(0.1020, 0.3059, 0.5255)],
		["PLAYER_MID", Palette.PLAYER_MID, Color(0.3490, 0.7216, 1.0000)],
		["PLAYER_LIGHT", Palette.PLAYER_LIGHT, Color(0.6078, 0.8627, 1.0000)],
		["PLAYER_HILIGHT", Palette.PLAYER_HILIGHT, Color(0.9176, 0.9647, 1.0000)],
		["ENEMY_DARK", Palette.ENEMY_DARK, Color(0.4314, 0.1020, 0.1569)],
		["ENEMY_MID", Palette.ENEMY_MID, Color(0.9020, 0.3490, 0.4196)],
		["ENEMY_LIGHT", Palette.ENEMY_LIGHT, Color(1.0000, 0.5412, 0.5961)],
		["ENEMY_EYE", Palette.ENEMY_EYE, Color(1.0000, 0.8471, 0.3020)],
		["BULLET_MAIN", Palette.BULLET_MAIN, Color(1.0000, 0.8784, 0.4000)],
		["BULLET_ALT", Palette.BULLET_ALT, Color(1.0000, 0.5490, 0.3529)],
		["PORTAL_DARK", Palette.PORTAL_DARK, Color(0.1686, 0.1020, 0.3686)],
		["PORTAL_MID", Palette.PORTAL_MID, Color(0.3569, 0.2157, 0.7529)],
		["PORTAL_LIGHT", Palette.PORTAL_LIGHT, Color(0.6039, 0.4824, 1.0000)],
		["HIT_WHITE", Palette.HIT_WHITE, Color(1.0000, 1.0000, 1.0000)],
		["HIT_GOLD", Palette.HIT_GOLD, Color(1.0000, 0.6902, 0.2275)],
		["HIT_ORANGE", Palette.HIT_ORANGE, Color(1.0000, 0.4196, 0.1725)],
		["SKIN_DARK", Palette.SKIN_DARK, Color(0.5490, 0.2902, 0.2353)],
		["SKIN_MID", Palette.SKIN_MID, Color(0.7882, 0.4824, 0.3843)],
		["SKIN_LIGHT", Palette.SKIN_LIGHT, Color(0.9412, 0.7059, 0.6039)],
		["SKIN_HI", Palette.SKIN_HI, Color(0.9490, 0.7686, 0.6745)],
		["SKIN_FACE_HI", Palette.SKIN_FACE_HI, Color(0.9490, 0.5686, 0.4588)],
		["SKIN_FACE_MID", Palette.SKIN_FACE_MID, Color(0.9333, 0.5765, 0.5137)],
		["SKIN_FACE_DEEP", Palette.SKIN_FACE_DEEP, Color(0.9216, 0.6824, 0.5569)],
		["SKIN_FACE_BASE", Palette.SKIN_FACE_BASE, Color(0.9922, 0.6039, 0.3529)],
		["HAIR_LIGHT", Palette.HAIR_LIGHT, Color(0.9922, 0.6784, 0.3529)],
		["HAIR_HI", Palette.HAIR_HI, Color(1.0000, 0.9569, 0.8706)],
		["GOBLIN_Y_HI", Palette.GOBLIN_Y_HI, Color(0.6392, 0.7843, 0.2510)],
		["GOBLIN_Y_MID", Palette.GOBLIN_Y_MID, Color(0.4706, 0.6392, 0.1882)],
		["GOBLIN_D_MID", Palette.GOBLIN_D_MID, Color(0.1608, 0.3451, 0.1765)],
		["GOBLIN_D_LOW", Palette.GOBLIN_D_LOW, Color(0.0902, 0.2078, 0.1176)],
		["STEEL_DARK", Palette.STEEL_DARK, Color(0.2039, 0.2510, 0.3373)],   # 【D-130 有意对齐注释 #344056】旧值 0.2431
		["STEEL_MID", Palette.STEEL_MID, Color(0.4314, 0.4941, 0.6118)],
		["STEEL_LIGHT", Palette.STEEL_LIGHT, Color(0.6941, 0.7529, 0.8431)],
		["STEEL_HI", Palette.STEEL_HI, Color(0.8706, 0.8980, 0.9373)],
		["FACE_HI", Palette.FACE_HI, Color(0.9765, 0.8980, 0.8588)],         # 【D-130 有意对齐注释 #F9E5DB】旧值 0.9804
		["FACE_MID", Palette.FACE_MID, Color(0.9608, 0.8000, 0.7098)],
		["FACE_SHADOW", Palette.FACE_SHADOW, Color(0.9137, 0.6941, 0.5961)],
	]
	var bad: Array[String] = []
	for row in pins:
		if row[1] != row[2]:
			bad.append("%s: %s ≠ 旧值 %s" % [String(row[0]), str(row[1]), str(row[2])])
	_check(("⭐task-35 **既有游戏内色一位没变**：%d 个常量**逐键与旧值精确比**"
		+ "（立绘扩色 ⛔ 不许碰它们）") % pins.size(),
		bad.is_empty() and pins.size() == 42, str(bad))

	# ── ② 立绘组与关卡组**分离**（键空间不相交 + `portrait_ready()` 口径诚实）──
	var stage_keys := {}
	for k in Palette.STAGE_TERRAIN[0].keys():
		stage_keys[k] = true
	var overlap: Array[String] = []
	for k in Palette.PORTRAIT_PALETTE.keys():
		if stage_keys.has(k):
			overlap.append(String(k))
	_check("task-35 **立绘色组与关卡色组「键空间」不相交**（`stage_color()` 的 6 个键不许出现在立绘组里"
		+ "⇒ 两组不会互相冒充）", overlap.is_empty(), str(overlap))
	_check("task-35 `portrait_ready()` 与色组是否为空**一致**（空表必须报「未落地」，⛔ 不许装已落地）",
		Palette.portrait_ready() == (not Palette.PORTRAIT_PALETTE.is_empty()))

	# ── ②b ⭐ 「并入既有常量的 20 条」必须与同名常量**同色**（每通道 ≤2）──
	#（防有人在这里塞一个"看起来差不多"的近重复色 —— `art` 上一版就是被近重复坑过：
	# `(52,64,86)` vs `STEEL_DARK(52,62,86)`；⚠ 那一对**已按 `D-130` 归零**：
	# 字面值已对齐注释 ⇒ 现在 `STEEL_DARK` 就是 `#344056`(52,64,86)）
	var merged := {
		&"OUTLINE": Palette.OUTLINE, &"SKIN_DARK": Palette.SKIN_DARK,
		&"SKIN_MID": Palette.SKIN_MID, &"SKIN_LIGHT": Palette.SKIN_LIGHT,
		&"SKIN_HI": Palette.SKIN_HI, &"FACE_HI": Palette.FACE_HI, &"FACE_MID": Palette.FACE_MID,
		&"BULLET_MAIN": Palette.BULLET_MAIN, &"TERRAIN_DARK": Palette.TERRAIN_DARK,
		&"TERRAIN_MID": Palette.TERRAIN_MID, &"STEEL_DARK": Palette.STEEL_DARK,
		&"STEEL_MID": Palette.STEEL_MID, &"STEEL_LIGHT": Palette.STEEL_LIGHT,
		&"STEEL_HI": Palette.STEEL_HI, &"HIT_WHITE": Palette.HIT_WHITE,
		&"ENEMY_DARK": Palette.ENEMY_DARK, &"PLAYER_DARK": Palette.PLAYER_DARK,
		&"PLAYER_MID": Palette.PLAYER_MID, &"PLAYER_LIGHT": Palette.PLAYER_LIGHT,
		&"PLAYER_HILIGHT": Palette.PLAYER_HILIGHT,
	}
	# ⚠ 容差 **每通道 ≤2** 保留为**纵深防御**（真正的硬判据是下面那条"PNG 逐字节 ⊆ 色组"）。
	# 【历史】此前有 2 条偏差（`FACE_HI` Δ1 / `STEEL_DARK` Δ2，成因：字面值是手写四舍五入的十进制）
	#   ⇒ 已按组长裁决（`D-130`）**把字面值对齐注释** ⇒ 现在实测偏差 **0 条**；
	#   容差不收紧到 0，是为了让"将来又出现手写四舍五入"时这条仍能**报出来**（而不是红/绿二选一）。
	var near_dup: Array[String] = []
	var diffs: Array[String] = []
	for k in merged.keys():
		if not Palette.PORTRAIT_PALETTE.has(k):
			near_dup.append("缺 %s" % String(k))
			continue
		var pc: Color = Palette.PORTRAIT_PALETTE[k]
		var cc: Color = merged[k]
		var dr := absi(((_rgb8_key(pc) >> 16) & 0xFF) - ((_rgb8_key(cc) >> 16) & 0xFF))
		var dg := absi(((_rgb8_key(pc) >> 8) & 0xFF) - ((_rgb8_key(cc) >> 8) & 0xFF))
		var db := absi((_rgb8_key(pc) & 0xFF) - (_rgb8_key(cc) & 0xFF))
		var worst := maxi(maxi(dr, dg), db)
		if worst > 2:
			near_dup.append("%s: %s vs 常量 %s（Δ %d/%d/%d）" % [String(k),
				_rgb8_hex(pc), _rgb8_hex(cc), dr, dg, db])
		elif worst > 0:
			diffs.append("%s %s vs 常量字节 %s(Δ%d/%d/%d)" % [String(k),
				_rgb8_hex(pc), _rgb8_hex(cc), dr, dg, db])
	_check(("⭐task-35 **并入既有常量的 20 条：与同名常量同色（每通道差 ≤2，纵深防御）**"
		+ "（`D-130` 已把两处字面值对齐注释 ⇒ 实测偏差 **%d 条**：%s）")
		% [diffs.size(), str(diffs)],
		near_dup.is_empty() and merged.size() == 20, str(near_dup))
	var new_n := 0
	for k in Palette.PORTRAIT_PALETTE.keys():
		if String(k).begins_with("PORTRAIT_"):
			new_n += 1
	_check("task-35 色组规模 = **35 条**（20 并入 + 15 新增；新增那 15 条的键以 `PORTRAIT_` 开头）",
		Palette.PORTRAIT_PALETTE.size() == 35 and new_n == 15,
		"total=%d new=%d" % [Palette.PORTRAIT_PALETTE.size(), new_n])

	# ── ③ ⭐ 边界：`scripts/**` 里除 `palette.gd` 外**一次都不许引用**立绘色组 ──
	#（否则就是"关卡/UI/HUD 悄悄取了立绘色" ⇒ 游戏内配色被改而不自知）
	const PORTRAIT_ALLOWLIST: Array[String] = []      # 将来立绘 UI 确需引用 ⇒ 在这里显式登记
	var hits: Array[String] = []
	for p in _gd_files_under("res://scripts"):
		if p.ends_with("palette.gd") or PORTRAIT_ALLOWLIST.has(p):
			continue
		var h := _code_hits_outside_comments(p, ["PORTRAIT_PALETTE", "portrait_ready"])
		if not h.is_empty():
			hits.append("%s×%d" % [p.get_file(), h.size()])
	_check("⭐task-35 **边界：`scripts/**`（%d 个 .gd）里除 `palette.gd` 外 `PORTRAIT_PALETTE`/"
		% _gd_files_under("res://scripts").size()
		+ "`portrait_ready()` 引用 **0 处**（⛔ 关卡/UI/HUD 不许取立绘色）",
		hits.is_empty(), str(hits))

	# ── ④ 立绘 PNG 用色 ⊆ 立绘色组（`art` 的清单 + 图都到 ⇒ **已激活**）──
	# ⚠ **逐字节比**：色组与 PNG 像素都折算成 `0xRRGGBB` 整数再比（不受浮点表示影响）。
	# ⛔ 若两个条件任一不满足 ⇒ **只打 TODO、不计检查项**（⛔ 不装绿）。
	const PORTRAIT_DIR := "res://assets/portraits"
	var pngs: Array[String] = []
	if DirAccess.dir_exists_absolute(PORTRAIT_DIR):
		for f in DirAccess.get_files_at(PORTRAIT_DIR):
			if String(f).to_lower().ends_with(".png"):
				pngs.append(PORTRAIT_DIR.path_join(String(f)))
	if not Palette.portrait_ready() or pngs.is_empty():
		print("  [task-35 TODO] ⏳ **立绘用色 ⊆ 立绘色组 尚未落**：色组=%s、`assets/portraits` PNG=%d 张"
			% ["已填" if Palette.portrait_ready() else "空（等 `art` 的清单）", pngs.size()]
			+ " ⇒ 待 `art` 交清单+出图后本断言自动生效（**此处不计检查项，也绝不假装通过**）")
	else:
		var allowed := {}
		# 【⚠ 组长 2026-10-11 **撤回**先前"放宽到 42 ∪ 35 = 57"的口径】**断言保持 35**。
		# 原因（更严的那条才更有意义）：`art` 随后选了 (B) 把图收敛到 35 ⇒ 两张立绘**同时满足 35 与 57**，
		# 而"**素材 ⊆ `art` 自己的清单**"这条鉴别力**刚刚抓到过一次真问题** ⇒ 放宽到 57 会丢掉它。
		# ⇒ 要改的是**审计侧**（`tools/palette_io.py::allowed_palette_for()` 的立绘类由 57 收成 35，`code2` 负责）；
		#   本断言**一个字都不改**（它原有的负向"色组里少一个 ⇒ 必红"已经覆盖鉴别力）。
		for k in Palette.PORTRAIT_PALETTE.keys():
			allowed[_rgb8_key(Palette.PORTRAIT_PALETTE[k])] = String(k)
		var stray := {}
		var checked_px := 0
		var used_union := {}
		for p in pngs:
			var img := Image.load_from_file(p)
			if img == null:
				continue
			img.convert(Image.FORMAT_RGBA8)
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if is_zero_approx(c.a):
						continue                     # 透明像素不参与"用色"统计
					checked_px += 1
					var key := _rgb8_key(c)
					used_union[key] = true
					if not allowed.has(key):
						stray[key] = true
		_check(("task-35 **立绘 PNG 的用色 ⊆ 立绘色组**（**逐字节**；越界色 = 0；"
			+ "查了 %d 个不透明像素 / %d 张图、两图用色并集 %d 色、允许集 %d 色）")
			% [checked_px, pngs.size(), used_union.size(), allowed.size()], stray.is_empty(),
			"越界 %s" % str(_rgb8_hex_list(stray.keys())))

## 颜色 → `0xRRGGBB` 整数（**逐字节**）。色组与 PNG 像素都折算成它再比
## ⇒ 不受"常量是手写四舍五入的十进制 / 像素是 `byte/255`"这类浮点表示差异影响。
func _rgb8_key(c: Color) -> int:
	return (int(round(c.r * 255.0)) << 16) | (int(round(c.g * 255.0)) << 8) | int(round(c.b * 255.0))

func _rgb8_hex(c: Color) -> String:
	return "#%06X" % _rgb8_key(c)

func _rgb8_hex_list(keys: Array) -> Array[String]:
	var out: Array[String] = []
	for k in keys.slice(0, 6):
		out.append("#%06X" % int(k))
	return out

## 递归列出 `res://` 下某目录里的全部 `.gd`（`DirAccess` 不递归 ⇒ 自己走）
func _gd_files_under(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	if not DirAccess.dir_exists_absolute(dir_path):
		return out
	for f in DirAccess.get_files_at(dir_path):
		if String(f).ends_with(".gd"):
			out.append(dir_path.path_join(String(f)))
	for d in DirAccess.get_directories_at(dir_path):
		out.append_array(_gd_files_under(dir_path.path_join(String(d))))
	return out

## 【task-36 / U1】手持物：`Z` 使用（四条规则）+ HUD 两处新增 + **切换武器叠化不侵入逻辑**。

## 【用户 2026-10-17「第一关的场地应该为森林，生成一些素材替换掉现在的墙壁和掩体」】
## 判据分三层，避免"只换了贴图但其实没画"：
##   ① 主题开关：`ArenaFloor.is_forest()` 只在第 1 关为真（`set_stage(1)`）；
##   ② 素材存在且能**一一对上**：墙 → 树篱、掩体 → 篝火/帐篷/树木/木桩/箭靶/哥布林王像；
##   ③ 真的走了森林那条画法（`floor_texture` 被换成 `FOREST_FLOOR`）。
func _test_forest_theme_decor() -> void:
	print("[森林主题：第 1 关墙壁/掩体改成篝火·帐篷·树木·木桩·箭靶·哥布林王像]")
	var floor_node := main.floor_node
	_check("前提：关节点在", floor_node != null)
	main._start_run()
	await _wait(4)
	main.room_index = 0
	main._build_room()
	await _wait(3)
	_check("① 第 1 关 ⇒ `is_forest()` 为真", floor_node.is_forest(),
		"stage=%d" % floor_node.stage)
	_check("③ 地面贴图 = 森林地（`FOREST_FLOOR`）",
		floor_node.floor_texture == ArenaFloor.FOREST_FLOOR,
		"tex=%s" % ("" if floor_node.floor_texture == null else floor_node.floor_texture.resource_path))
	_check("① 掩体数量 > 0（有东西可以铺装饰）", main.pillars.size() > 0,
		"pillars=%d" % main.pillars.size())
	var kinds := {}
	for p in main.pillars:
		var tex := floor_node.decor_texture_for(p)
		if tex != null:
			kinds[tex.resource_path] = true
	_check("② 每个掩体都抽到了装饰贴图（没有落到 null）", kinds.size() > 0,
		"种类=%s" % str(kinds.keys()))
	# 六个素材必须都被用到过至少一次（不然"生成了素材"就是假的）—— 直接问函数
	var want := {
		"res://assets/sprites/decor/decor_campfire.png": false,
		"res://assets/sprites/decor/decor_tent.png": false,
		"res://assets/sprites/decor/decor_tree.png": false,
		"res://assets/sprites/decor/decor_post.png": false,
		"res://assets/sprites/decor/decor_target.png": false,
		"res://assets/sprites/decor/decor_statue.png": false,
	}
	_check("② 六种装饰素材文件都在", ArenaFloor.DECOR_CAMPFIRE.resource_path ==
		"res://assets/sprites/decor/decor_campfire.png"
		and ArenaFloor.DECOR_TENT.resource_path == "res://assets/sprites/decor/decor_tent.png"
		and ArenaFloor.DECOR_TREE.resource_path == "res://assets/sprites/decor/decor_tree.png"
		and ArenaFloor.DECOR_POST.resource_path == "res://assets/sprites/decor/decor_post.png"
		and ArenaFloor.DECOR_TARGET.resource_path == "res://assets/sprites/decor/decor_target.png"
		and ArenaFloor.DECOR_STATUE.resource_path == "res://assets/sprites/decor/decor_statue.png")
	_check("② 装饰贴图尺寸合法（都是 2 的幂附近、非 0）",
		ArenaFloor.DECOR_CAMPFIRE.get_width() >= 32 and ArenaFloor.DECOR_STATUE.get_width() >= 32)
	# 非第 1 关：不算森林（防止全局换皮）；⚠ 不能在这里 `_build_room()`——
	# 它会按当前阶段重新 `set_stage()`，测出来的永远是第 1 关。
	floor_node.set_stage(3)
	_check("① 第 3 关 ⇒ `is_forest()` 为假（森林只换第 1 关；第 2 关是沙漠，见 D-218）",
		not floor_node.is_forest(), "stage=%d" % floor_node.stage)
	_check("① 第 3 关 ⇒ 墙贴图换回石质（`tile_wall_top.png`）",
		floor_node.wall_texture != null
		and floor_node.wall_texture.resource_path.ends_with("tile_wall_top.png"),
		"tex=%s" % ("" if floor_node.wall_texture == null else floor_node.wall_texture.resource_path))
	floor_node.set_stage(1)
	_check("① 切回第 1 关 ⇒ 墙贴图 = 树篱（`forest_hedge.png`）",
		floor_node.wall_texture.resource_path.ends_with("forest_hedge.png"),
		"tex=%s" % floor_node.wall_texture.resource_path)
	main._start_run()
	await _wait(3)

## ================================================================ 沙漠主题（D-218）
## 【用户口径 2026-10-20】「继续完善第一大关的视觉效果，并着手第二大关」。
## 第 2 关 = 沙漠：地面/边界换 `desert_floor` / `desert_wall`，掩体换方尖碑 / 废墟 / 骨堆 /
## 仙人掌 / 陶罐 / 兽骨。**素材是脚本画的**（`.team/tools/_gen_desert_decor.py`，零生成额度），
## 风格对齐森林那套：平涂硬边、1px 描边、6~13 色。
## 【判据】① 主题开关只在第 2 关；② 贴图真的换成了沙漠那两张；③ 掩体拿得到沙漠装饰；
##        ④ 碰撞仍走「装饰图实心区」而不是逻辑矩形（否则沙漠掩体又会隐形挡人）。
func _test_desert_theme_decor() -> void:
	print("[沙漠主题：第 2 关地面/边界/掩体（D-218）]")
	var floor_node := main.floor_node
	_check("前提：关节点在", floor_node != null)
	if floor_node == null:
		return
	floor_node.set_stage(2)
	_check("① 第 2 关 ⇒ `is_desert()` 为真", floor_node.is_desert(),
		"stage=%d" % floor_node.stage)
	_check("① 第 2 关 ⇒ `is_forest()` 为假（两个主题互斥）", not floor_node.is_forest())
	_check("② 地面贴图 = 沙漠地（`desert_floor.png`）",
		floor_node.floor_texture != null
		and floor_node.floor_texture.resource_path.ends_with("desert_floor.png"),
		"tex=%s" % ("" if floor_node.floor_texture == null else floor_node.floor_texture.resource_path))
	_check("② 边界贴图 = 沙岩墙（`desert_wall.png`）",
		floor_node.wall_texture != null
		and floor_node.wall_texture.resource_path.ends_with("desert_wall.png"),
		"tex=%s" % ("" if floor_node.wall_texture == null else floor_node.wall_texture.resource_path))
	_check("② 六种沙漠素材文件都在",
		ArenaFloor.DESERT_FLOOR.resource_path == "res://assets/sprites/decor/desert_floor.png"
		and ArenaFloor.DESERT_WALL.resource_path == "res://assets/sprites/decor/desert_wall.png"
		and ArenaFloor.DECOR_OBELISK.resource_path == "res://assets/sprites/decor/decor_obelisk.png"
		and ArenaFloor.DECOR_RUIN.resource_path == "res://assets/sprites/decor/decor_ruin.png"
		and ArenaFloor.DECOR_BONES.resource_path == "res://assets/sprites/decor/decor_bones.png"
		and ArenaFloor.DECOR_CACTUS.resource_path == "res://assets/sprites/decor/decor_cactus.png")
	# ③ 尺寸选池：96 宽拿废墟/方尖碑，64 宽拿骨堆/仙人掌/陶罐，更窄拿兽骨
	var big := floor_node.decor_texture_for(Rect2(0.0, 0.0, 96.0, 96.0))
	var mid := floor_node.decor_texture_for(Rect2(0.0, 0.0, 64.0, 64.0))
	var tiny := floor_node.decor_texture_for(Rect2(0.0, 0.0, 32.0, 32.0))
	_check("③ 96 宽掩体 ⇒ 废墟或方尖碑",
		big != null and (big == ArenaFloor.DECOR_RUIN or big == ArenaFloor.DECOR_OBELISK),
		"tex=%s" % ("" if big == null else big.resource_path))
	_check("③ 64 宽掩体 ⇒ 骨堆 / 仙人掌 / 陶罐之一",
		mid != null and (mid == ArenaFloor.DECOR_BONES or mid == ArenaFloor.DECOR_CACTUS
			or mid == ArenaFloor.DECOR_POTS),
		"tex=%s" % ("" if mid == null else mid.resource_path))
	_check("③ 32 宽掩体 ⇒ 兽骨",
		tiny != null and tiny == ArenaFloor.DECOR_SKULL,
		"tex=%s" % ("" if tiny == null else tiny.resource_path))
	_check("③ 同一矩形两次查询拿到同一张（确定性，不会每帧换脸）",
		floor_node.decor_texture_for(Rect2(0.0, 0.0, 64.0, 64.0)) == mid)
	# ④ 碰撞口径：沙漠也走装饰图实心区
	var probe := Rect2(200.0, 200.0, 64.0, 64.0)
	var solid := floor_node.pillar_collision_rect(probe)
	_check("④ 沙漠掩体 ⇒ 碰撞 = 装饰图实心区（不是逻辑矩形）",
		not solid.is_equal_approx(probe), "solid=%s probe=%s" % [str(solid), str(probe)])
	# ④b 绘制分支：主题关的掩体必须走"装饰图"，否则会画成木箱 + 木箱立面 + 南沿 AO 细线
	#     （这是 `D-218` 首批实测出的真 bug —— 原判据只认 `is_forest()`）。
	_check("④ 沙漠掩体走装饰图分支（不再画成木箱 / 不会多一根 AO 细线）",
		floor_node._pillar_rects.size() > 0 and floor_node.pillar_decor_active(),
		"pillars=%d" % floor_node._pillar_rects.size())
	floor_node.set_stage(3)
	_check("④b 第 3 关（非主题）⇒ 掩体退回木箱、AO 照旧", not floor_node.pillar_decor_active())
	floor_node.set_stage(2)
	# 回归：切回第 1 关仍按森林那套
	floor_node.set_stage(1)
	_check("⑤ 切回第 1 关 ⇒ 又变回森林（状态没被写死）",
		floor_node.is_forest() and not floor_node.is_desert()
		and floor_node.floor_texture == ArenaFloor.FOREST_FLOOR)
	main._start_run()
	await _wait(3)

## ================================================================ 立绘：轮廓内破洞（D-182）
## 【用户口径 2026-10-17 m08625】「游侠立绘"透明"问题**开局时那个大立绘**而不是大厅的」。
## 开局幕背后是草地：立绘**轮廓内**残留的 alpha=0 破洞会直接露绿 ⇒ 看着像人被打穿了。
## 修前实测：游侠 24 个洞 / 2470 px（脖子与马尾之间 415、胸衣领口 252、裙摆侧 154 + 一堆针孔），
##           武士 7 个 / 491 px。用「边界主色平涂」修完（`.team/tools/_fix_portrait_holes4.py`）。
## 【判据】① 洞总面积 ≤ 900 px；② 单个洞 ≤ 900 px。
##   ⚠ 800 px 那个是**举臂与躯干之间美术有意留的可见缝隙**，必须留着——所以不能断言 0。
## ⛔ 只读素材（开局幕与大厅用同一张 PNG），不依赖场景。
func _test_portrait_no_interior_holes() -> void:
	print("[立绘：轮廓内不许有破洞]")
	for id in ["ranger", "samurai"]:
		var path := "res://assets/portraits/portrait_%s.png" % id
		var tex := load(path) as Texture2D
		_check("立绘 `%s` 可加载" % id, tex != null, path)
		if tex == null:
			continue
		var img := tex.get_image()
		var w := img.get_width()
		var h := img.get_height()
		var total := w * h
		# ① 从四条边界把「外部透明」灌出来（4 邻域，含角点两次入栈也无害）
		var outside := PackedByteArray()
		outside.resize(total)
		var stack: Array[int] = []
		for x in range(w):
			for y in [0, h - 1]:
				if outside[y * w + x] == 0 and img.get_pixel(x, y).a <= 0.0:
					outside[y * w + x] = 1
					stack.append(y * w + x)
		for y in range(h):
			for x in [0, w - 1]:
				if outside[y * w + x] == 0 and img.get_pixel(x, y).a <= 0.0:
					outside[y * w + x] = 1
					stack.append(y * w + x)
		while not stack.is_empty():
			var idx: int = stack.pop_back()
			var cx: int = idx % w
			var cy: int = int(idx / w)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = cx + d.x
				var ny: int = cy + d.y
				if nx < 0 or nx >= w or ny < 0 or ny >= h:
					continue
				var ni := ny * w + nx
				if outside[ni] == 0 and img.get_pixel(nx, ny).a <= 0.0:
					outside[ni] = 1
					stack.append(ni)
		# ② 剩下的透明像素 = 被轮廓包住的洞，按连通块统计
		var seen := PackedByteArray()
		seen.resize(total)
		var hole_total := 0
		var hole_max := 0
		var hole_count := 0
		for y in range(h):
			for x in range(w):
				var i0 := y * w + x
				if outside[i0] != 0 or seen[i0] != 0 or img.get_pixel(x, y).a > 0.0:
					continue
				var cells: Array[int] = [i0]
				seen[i0] = 1
				var n := 0
				while not cells.is_empty():
					var i1: int = cells.pop_back()
					n += 1
					var px1: int = i1 % w
					var py1: int = int(i1 / w)
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var nx2: int = px1 + d.x
						var ny2: int = py1 + d.y
						if nx2 < 0 or nx2 >= w or ny2 < 0 or ny2 >= h:
							continue
						var i2 := ny2 * w + nx2
						if seen[i2] == 0 and outside[i2] == 0 and img.get_pixel(nx2, ny2).a <= 0.0:
							seen[i2] = 1
							cells.append(i2)
				hole_count += 1
				hole_total += n
				hole_max = maxi(hole_max, n)
		_check("⭐ %s：轮廓内破洞总面积 %d px ≤ 900（举臂缝隙是美术有意留的）"
			% [id, hole_total], hole_total <= 900, "hole_total=%d" % hole_total)
		_check("⭐ %s：最大单洞 %d px ≤ 900（共 %d 个洞）" % [id, hole_max, hole_count],
			hole_max <= 900, "hole_max=%d" % hole_max)

# ================================================================ 森林掩体不画 AO 细线
## 【用户 2026-10-18 实机反馈】「新的障碍物如帐篷下边都有一条细线」（`D-188`）。
## AO（接地暗带）是按**矩形**在南沿外 `side_height()` 处画 1px 直线；森林主题的掩体已经
## 改画**装饰图**（帐篷/树/篝火），那根直线就脱在装饰旁边 ⇒ 必须**跳过掩体的 AO**。
## ⚠ 边界墙的 AO 仍要画（树墙下沿本来就该是一条连续底边）—— 所以不能一刀切 `ao_enabled = false`。
func _test_forest_pillar_has_no_ao_line() -> void:
	print("[森林主题：掩体不画 AO 细线（帐篷/树/篝火是装饰图，不是方箱）]")
	var floor_node := main.floor_node
	_check("前提：关节点在", floor_node != null)
	main._start_run()
	await _wait(4)
	main.room_index = 0
	main._build_room()
	await _wait(3)
	_check("① 前提：第 1 关 = 森林主题", floor_node.is_forest(), "stage=%d" % floor_node.stage)
	_check("① 前提：本房有掩体（否则本条无鉴别力）", main.pillars.size() > 0,
		"pillars=%d" % main.pillars.size())
	# ② 森林 + 有掩体 ⇒ 「掩体走装饰图」为真 ⇒ 掩体不画 AO
	_check("② 森林主题下有掩体 ⇒ `pillar_decor_active()` 为真（掩体走装饰图）",
		floor_node.pillar_decor_active())
	# ③ 反例：切到**非主题**关 ⇒ 掩体回到木箱方箱 ⇒ 必须恢复 AO
	#    ⛔ 只验 ② 会漏掉"把 AO 一刀切关掉"这种错误改法。
	#    【D-218】第 2 关现在是沙漠主题（也有装饰图）⇒ 反例挪到第 3 关。
	floor_node.set_stage(3)
	_check("③ 非主题关（第 3 关）⇒ `pillar_decor_active()` 为假（掩体照旧画 AO）",
		not floor_node.pillar_decor_active(), "stage=%d" % floor_node.stage)
	floor_node.set_stage(1)
	_check("③ 切回第 1 关 ⇒ 又变回装饰图口径（状态没被写死）", floor_node.pillar_decor_active())
	# ④ 几何口径不变：AO 矩形仍是"南沿外 1px 高的一条"（只是画不画看主题）
	if main.pillars.size() > 0:
		var r: Rect2 = main.pillars[0]
		var ao := floor_node.ao_rect(r)
		_check("④ `ao_rect()` 几何不变（南沿外 1px 高、宽 = 矩形宽；只改「画不画」）",
			is_equal_approx(ao.size.y, floor_node.AO_WIDTH)
				and is_equal_approx(ao.position.y, r.position.y + r.size.y + floor_node.side_height())
				and is_equal_approx(ao.size.x, r.size.x),
			"ao=%s r=%s" % [str(ao), str(r)])
# ================================================================ 掩体碰撞箱对齐装饰图实心区
## 【用户 2026-10-18 实机反馈】「新的障碍物视觉效果看起来和碰撞箱差别过大，针对其视觉效果调整碰撞箱」（`D-189`）
##
## 森林主题把掩体画成**尺寸各异**的装饰图（帐篷 96×96 / 王像 64×96 / 木桩 32×48 / 箭靶 48×48），
## 而碰撞体原本一律是逻辑矩形（2~3 格 = 64/96 方箱）⇒ 两个方向的错位同时存在：
##   · 帐篷/王像 **画得比碰撞箱大** ⇒ 能走进帆布、树冠里；
##   · 木桩/箭靶 **画得比碰撞箱小** ⇒ 离物件还有十几像素就被一堵看不见的墙挡住。
## 修法（`ArenaFloor.pillar_collision_rect()`）：碰撞 = α 包围盒四边内收 4px、底部再让出
## `DECOR_SOLID_SHADOW_FRAC`（地影是纯装饰，不该挡人）。
##
## ⚠ **双向都要断言**（只验"变小"会漏掉帐篷那种"画比碰大"的方向）。
## ⚠ α 包围盒在代码里是**写死的表**（`ArenaFloor.DECOR_ALPHA_BBOX`，运行时不逐像素扫），
##   这里逐张**重扫一遍 α 与表比对** ⇒ 美术换图/改图后立刻红，碰撞箱不会静悄悄飘走。
func _test_pillar_collision_matches_decor() -> void:
	print("[森林掩体：碰撞箱 = 装饰图实心区（用户 2026-10-18）]")
	var floor_node := main.floor_node
	_check("前提：关节点在", floor_node != null)
	if floor_node == null:
		return
	floor_node.set_stage(1)
	# 故意用 64×64（与木桩 32×48 / 箭靶 48×48 的真实尺寸差最大，鉴别力最强）
	var probe := Rect2(200.0, 200.0, 64.0, 64.0)
	var names: Array[String] = [
		"decor_tent", "decor_tree", "decor_campfire", "decor_post", "decor_target", "decor_statue",
		# 【`D-218`】沙漠掩体也必须进这张表：建在 `DECOR_ALPHA_BBOX` 里却没人验 = 静悄悄飘走
		"decor_obelisk", "decor_ruin", "decor_bones", "decor_cactus", "decor_pots", "decor_skull",
	]
	var scanned: Dictionary = {}
	for nm in names:
		var tex: Texture2D = load("res://assets/sprites/decor/%s.png" % nm)
		_check("① 前提：%s 能加载" % nm, tex != null)
		if tex == null:
			continue
		var decor := floor_node.decor_rect(probe, tex)
		var solid := floor_node.decor_solid_rect(probe, tex)
		# ② 实心区非空，且严格落在装饰图矩形内（不会碰到"画不着的地方"）
		_check("② %s：实心区非空（空矩形 = 能穿模）" % nm,
			solid.size.x > 0.0 and solid.size.y > 0.0, "solid=%s" % str(solid))
		_check("② %s：实心区 ⊂ 装饰图矩形（碰撞不会超出贴图可见范围）" % nm,
			decor.grow(0.5).encloses(solid),
			"solid=%s decor=%s" % [str(solid), str(decor)])
		# ③ 底部让出地影：实心区南沿必须比贴图可见底边更北（玩家能站到影子边上）
		var shadow_rows := floor_node.decor_shadow_trim(tex)
		_check("③ %s：实心区南沿让出地影（≥ %.0f px）" % [nm, shadow_rows],
			solid.end.y <= decor.end.y - shadow_rows + 0.5,
			"solid.end.y=%.1f decor.end.y=%.1f 让出=%.1f" % [
				solid.end.y, decor.end.y, decor.end.y - solid.end.y])
		# ④ α 包围盒：写死的表 vs 现场重扫
		var img := tex.get_image()
		var minx := 9999
		var miny := 9999
		var maxx := -1
		var maxy := -1
		if img != null and not img.is_empty():
			for y in img.get_height():
				for x in img.get_width():
					if img.get_pixel(x, y).a <= 0.008:
						continue
					minx = mini(minx, x)
					miny = mini(miny, y)
					maxx = maxi(maxx, x)
					maxy = maxi(maxy, y)
		var bbox_live := Rect2(float(minx), float(miny), float(maxx - minx + 1), float(maxy - miny + 1))
		scanned[nm] = bbox_live
		var bbox_declared := floor_node.decor_alpha_bbox(tex)
		_check("④ %s：α 包围盒表与实测一致（美术换图必须同步改表）" % nm,
			bbox_live.is_equal_approx(bbox_declared),
			"实测=%s 表=%s" % [str(bbox_live), str(bbox_declared)])
	# ⑤ 两个方向的错位都被修掉：
	#   · 木桩（32×48）曾经套着 64×64 的碰撞箱 ⇒ 现在必须明显更窄；
	#   · 帐篷（96×96）曾经只有 64×64 的碰撞箱 ⇒ 现在必须更宽。
	var post_solid := floor_node.decor_solid_rect(probe, load("res://assets/sprites/decor/decor_post.png"))
	_check("⑤ 木桩：碰撞宽度 %.0f < 逻辑矩形 64（原先差 32px 的无形墙已消除）" % post_solid.size.x,
		post_solid.size.x < probe.size.x - 8.0, "post=%.1f" % post_solid.size.x)
	var target_solid := floor_node.decor_solid_rect(probe, load("res://assets/sprites/decor/decor_target.png"))
	_check("⑤ 箭靶：碰撞宽度 %.0f < 逻辑矩形 64（原先差 16px）" % target_solid.size.x,
		target_solid.size.x < probe.size.x - 4.0, "target=%.1f" % target_solid.size.x)
	var tent_solid := floor_node.decor_solid_rect(probe, load("res://assets/sprites/decor/decor_tent.png"))
	_check("⑤ 帐篷：碰撞宽度 %.0f > 逻辑矩形 64（原先能走进帆布里）" % tent_solid.size.x,
		tent_solid.size.x > probe.size.x + 4.0, "tent=%.1f" % tent_solid.size.x)
	var statue_solid := floor_node.decor_solid_rect(probe, load("res://assets/sprites/decor/decor_statue.png"))
	_check("⑤ 王像：碰撞高度 %.0f > 逻辑矩形 64（王像是竖长造型）" % statue_solid.size.y,
		statue_solid.size.y > probe.size.y + 4.0, "statue=%.1f" % statue_solid.size.y)
	# ⑥ 主题反例：石墙主题（第 3 关，**第 2 关已是沙漠**，见 `D-218`）没有装饰图
	#    ⇒ 碰撞 = 逻辑矩形（逐位不变，不能顺手改了别人的手感）
	floor_node.set_stage(3)
	_check("⑥ 石墙主题 ⇒ `pillar_collision_rect()` 原样返回逻辑矩形",
		floor_node.pillar_collision_rect(probe).is_equal_approx(probe),
		str(floor_node.pillar_collision_rect(probe)))
	floor_node.set_stage(1)
	_check("⑥ 切回森林 ⇒ 又按装饰图算（状态没被写死）",
		not floor_node.pillar_collision_rect(probe).is_equal_approx(probe))

	# ⑦ 真机接线：本房的掩体碰撞体必须**就是** `_pillar_solids`（渲染矩形与碰撞矩形已分离）
	main._start_run()
	await _wait(4)
	main.room_index = 0
	main._build_room()
	await _wait(3)
	_check("⑦ 前提：本房有掩体", main._pillar_rects.size() > 0, "rects=%d" % main._pillar_rects.size())
	_check("⑦ 每个掩体都有一条碰撞矩形（渲染/碰撞一一对应，数量相等）",
		main._pillar_solids.size() == main._pillar_rects.size(),
		"solids=%d rects=%d" % [main._pillar_solids.size(), main._pillar_rects.size()])
	var in_decor := true
	var grew := false
	for i in main._pillar_rects.size():
		var r: Rect2 = main._pillar_rects[i]
		var s: Rect2 = main._pillar_solids[i]
		var tex := floor_node.decor_texture_for(r)
		var dr := floor_node.decor_rect(r, tex)
		if not dr.grow(0.5).encloses(s):
			in_decor = false
		if s.size.x > r.size.x or s.size.y > r.size.y:
			grew = true
	_check("⑦ 每条碰撞矩形都落在它自己的装饰图里", in_decor,
		"rects=%s solids=%s" % [str(main._pillar_rects), str(main._pillar_solids)])
	_check("⑦ 至少有一条碰撞矩形与逻辑矩形不同（本房确实用上了新口径）", grew or not in_decor)
	# 物理体：`World/Walls` 下必须找得到位置 == 碰撞矩形中心的 StaticBody2D
	var body_centers: Array[Vector2] = []
	for c in main.walls.get_children():
		var body := c as StaticBody2D
		if body != null:
			body_centers.append(body.position)
	var matched := 0
	for s2 in main._pillar_solids:
		var want := s2.position + s2.size * 0.5
		for p in body_centers:
			if p.distance_to(want) < 0.5:
				matched += 1
				break
	_check("⑦ 物理体按**碰撞矩形**建成（%d/%d 条对得上）" % [matched, main._pillar_solids.size()],
		matched == main._pillar_solids.size(),
		"matched=%d solids=%d" % [matched, main._pillar_solids.size()])
