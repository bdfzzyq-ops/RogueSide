extends TestBase

## 【task-26】测试组 g02_character_dash —— 角色特质 / 冲刺 / 敌人基础走位
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g02_character_dash
## ```
## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。

const GROUP_ID := &"g02_character_dash"

## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）
func run_all() -> void:
	await _test_melee_judgement_within_visual()
	await _test_character_trait_restricts_weapon()
	await _test_prototype_loadout()
	await _test_space_triggers_skill()
	await _test_enemy_melee_approaches()
	await _test_enemy_alert_on_hit()

func _test_melee_judgement_within_visual() -> void:
	print("[C30 判定 ≤ 视觉：近战伤害判定 + 消弹幕角]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.aim_override = Vector2.RIGHT

	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	await _wait(3)

	# ── ① 伤害判定半径 ──
	var w := player.current_weapon()
	_check("前提：手上是武士刀（`melee_range` 是视觉与判定的共同基准）",
		w != null and w.is_melee(), (w.id if w != null else "空"))
	if w == null or not w.is_melee():
		return

	var circle := player.melee_shape.shape as CircleShape2D
	var reach: float = player.melee_shape.position.x + circle.radius
	var arc_max := 0.0
	for p in player.melee_arc.polygon:
		arc_max = maxf(arc_max, p.length())
	_check("C30① 刀光外弧半径 = melee_range（视觉基准）",
		absf(arc_max - w.melee_range) <= 0.01, "%.2f vs %.2f" % [arc_max, w.melee_range])
	_check("C30① MeleeHitbox 最远触及 ≤ 刀光半径（原 1.08× = 73.4px）",
		reach <= arc_max + 0.01, "reach=%.2f 刀光=%.2f" % [reach, arc_max])
	_check("C30① 最远恰好 = melee_range（收到位，但没缩过头）",
		absf(reach - w.melee_range) <= 0.01, "%.2f vs %.2f" % [reach, w.melee_range])

	# ── ② 消弹幕扇形角：视觉内该削、视觉外不该削 ──
	# 用**行为**验证角度，而不是读代码里的 cos 值：武士刀视觉半角 60°，
	# 原实现放宽到 72° ⇒ 65° 的子弹"看着在刀光外"也会被削掉。
	var ew := WeaponData.new()
	ew.damage = 2
	ew.bullet_speed = 5.0          # 几乎静止：确保它是被削的，而不是自己飞走/到期
	ew.bullet_lifetime = 4.0
	var dir := Vector2.RIGHT
	var half_deg: float = w.melee_arc_deg * 0.5

	var inside_angle := half_deg - 5.0     # 55°：视觉内
	var outside_angle := half_deg + 5.0    # 65°：视觉外（原 +12° 会误削）
	var inside := BulletSpawner.spawn(bullets, BULLET_SCENE, ew,
		player.global_position + dir.rotated(deg_to_rad(inside_angle)) * 55.0, dir, true)
	var outside := BulletSpawner.spawn(bullets, BULLET_SCENE, ew,
		player.global_position + dir.rotated(deg_to_rad(outside_angle)) * 55.0, dir, true)
	await _wait(2)
	Input.action_press("fire")
	# ⚠【task-23 / `Design/21 §1.3`】近战抬手已按"可读档"抬到 **0.10 s**（≈6~7 帧），
	# 旧注释里的"前摇 0.05s + 判定帧 0.11s ⇒ 等 4 帧就够"已过期 ⇒
	# **轮询等判定帧打开**（不写死帧数 ⇒ 不受抬手改值 / headless 物理步进漂移影响）。
	var waited_fan := 0
	while not player.weapons.active_frame() and waited_fan < 20:
		waited_fan += 1
		await _wait(1)
	Input.action_release("fire")
	await _wait(2)
	_check("C30② 视觉扇形**内**的子弹被削掉（%.0f° < %.0f°；等了 %d 帧进判定帧）"
		% [inside_angle, half_deg, waited_fan],
		not is_instance_valid(inside) or inside.is_queued_for_deletion(),
		"子弹仍然存在")
	_check("C30② 视觉扇形**外**的子弹不再被误削（%.0f° > %.0f°）" % [outside_angle, half_deg],
		is_instance_valid(outside) and not outside.is_queued_for_deletion(),
		"子弹被削掉了 —— 判定角仍大于视觉角")

	if is_instance_valid(outside):
		outside.queue_free()
	player.aim_override = Vector2.ZERO
	await _wait(40)

# ================================================================ C33 武器视觉随高度抬升
## C33：`AimPivot` 下的**纯视觉**节点（枪 / 刀光 / 炮管 / 爪）随 `z_visual` 抬升，
## 而**判定节点**（`MeleeHitbox` / `AttackHitbox`）必须留在 2D 平面。
##
## 【抓的是什么 bug】T4 的 `screenshots/launch.png` 实证：击退上抛时人被抬起来了，
## 枪和刀光却还留在地面。更隐蔽的是**反向旋转补偿** —— `AimPivot` 会转到瞄准方向，
## 不补偿的话"抬高"会跟着旋转（朝上瞄准时变成往左移），只看一张朝右的截图发现不了。

func _test_character_trait_restricts_weapon() -> void:
	print("[角色特质限制换武器]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	# 游侠：可以自由切换
	player.set_character(CharacterData.create("ranger"))
	player.weapons.equip(1, WeaponLibrary.create("smg"))
	player.weapons.current_slot = 0
	await _wait(2)
	_check("游侠可以切到第二武器槽", player.weapons.try_swap() and player.weapons.current_slot == 1)

	# 武士：不允许用远程武器
	player.set_character(CharacterData.create("samurai"))
	player.weapons.equip(1, WeaponLibrary.create("pistol"))
	player.weapons.current_slot = 0
	await _wait(2)
	var swapped := player.weapons.try_swap()
	_check("武士不能切到远程武器槽（特质限制）",
		not swapped and player.weapons.current_slot == 0,
		"swapped=%s slot=%d" % [swapped, player.weapons.current_slot])

	# 收尾：恢复成游侠，避免影响后续用例
	player.set_character(CharacterData.create("ranger"))
	await _wait(2)

## 原型便利设计的回归测试：两个武器槽都有武器，按 Q 真的能切

func _test_prototype_loadout() -> void:
	print("[原型装配：双武器槽可切换]")
	_clear_enemies()
	main.run_seed = TEST_SEED
	main._start_run()
	await _wait(5)

	_check("第一武器槽有武器", player.weapons.weapons[0] != null)
	# 【`D-315`】用户 2026-10-25：「初始武器只给主武器不给副武器」
	# ⇒ 原来「副手也塞一把刀」的原型便利已按正式规则去掉（Record 02-010）。
	_check("第二武器槽开局**为空**（`D-315`：只给主武器）",
		player.weapons.weapons[1] == null,
		"槽位内容=%s" % [player.weapons.weapons])
	_check("只剩一把时按 Q **切不过去**（负向：没有副手就不该假装切了）",
		not player.weapons.try_swap() and player.weapons.current_slot == 0,
		"current_slot=%d" % player.weapons.current_slot)
	# 但「有副手时能切」这条能力本身仍要覆盖 —— 手动装一把再切。
	player.weapons.equip(1, WeaponLibrary.create("katana"))
	_check("手动装副手后按 Q 能真切过去", player.weapons.try_swap(),
		"current_slot=%d" % player.weapons.current_slot)

# ================================================================ 位移

## 【`D-240`】空格键现在**统一是角色主动技能**，通用"翻滚"已删（用户 2026-10-23：
## 「翻滚原本是武士技能的前身，而非每个角色都有的能力」）。
## 所以这里改成验"按空格 ⇒ 本角色技能起来了"：武士 = 会心一击（冲刺斩，复用 DashAbility）。
func _test_space_triggers_skill() -> void:
	print("[空格 = 角色主动技能（D-240）]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	player.set_character(CharacterData.create("samurai"))
	player.health.is_invincible = false
	player.dash.reset()
	await _wait(3)

	player.aim_direction = Vector2.RIGHT
	Input.action_press("dash")
	await _wait(1)
	Input.action_release("dash")
	await _wait(2)

	_check("按空格 ⇒ 武士进入会心一击（冲刺斩）", player.dash.is_striking(), "state=%d" % player.state)
	_check("会心一击期间一档减伤 80% ⇒ damage_multiplier ≈ 0.2",
		absf(player.health.damage_multiplier - 0.2) < 0.05,
		"倍率=%.2f" % player.health.damage_multiplier)

	await _wait(20)
	_check("结束后 damage_multiplier 回 1.0（不留老冲刺尾巴）",
		is_equal_approx(player.health.damage_multiplier, 1.0),
		"倍率=%.2f" % player.health.damage_multiplier)

	# 法师：真没目标时技能不生效（cast_at_nearest 失败 ⇒ 不扣 CD、比例仍是 1.0）
	player.set_character(CharacterData.create("mage"))
	player.dash.reset()
	await _wait(3)
	_check("法师没目标时按空格 ⇒ 技能不生效（比例仍 1.0）",
		is_equal_approx(player.active_skill_ratio(), 1.0),
		"ratio=%.2f" % player.active_skill_ratio())


# ================================================================ 敌人 AI

func _test_enemy_melee_approaches() -> void:
	print("[近战怪会靠近玩家]")
	_clear_enemies()
	await _place_player(_safe_pos(200.0, 300.0))

	# 距离必须放在 detect_radius(240) 以内，否则它根本发现不了玩家，
	# 表现是"待机不动"—— 那是正确行为，不是 bug
	var enemy := _spawn_enemy(MELEE_SCENE, _safe_pos(370.0, 300.0))
	enemy.require_line_of_sight = false     # 测试不测视线，避免被掩体挡住的偶发失败
	await _wait(10)

	var s := enemy.state
	_check("发现玩家后进入追击/攻击",
		s == EnemyBase.State.CHASE or s == EnemyBase.State.ATTACK,
		"state=%d" % s)

	var d0 := enemy.global_position.distance_to(player.global_position)
	await _wait(45)
	var d1 := enemy.global_position.distance_to(player.global_position)
	_check("追击时会缩短距离", d1 < d0 - 20.0, "距离 %.0f -> %.0f" % [d0, d1])

	enemy.queue_free()
	await _wait(3)

## 回归测试："看不见玩家时被攻击，怪物原地不动"

func _test_enemy_alert_on_hit() -> void:
	print("[挨打一定会索敌]")
	_clear_enemies()
	await _place_player(_safe_pos(120.0, 300.0))

	var enemy := _spawn_enemy(MELEE_SCENE, _safe_pos(820.0, 300.0))
	enemy.require_line_of_sight = true
	enemy.detect_radius = 80.0
	enemy.lose_radius = 80.0
	enemy.alert_duration = 5.0
	await _wait(20)

	_check("远处敌人保持在待机/巡逻",
		enemy.state == EnemyBase.State.IDLE or enemy.state == EnemyBase.State.PATROL,
		"state=%d" % enemy.state)
	_check("前提成立：它看不见玩家", not enemy.can_see_player())

	enemy.health.take_damage(1, player.global_position, false)

	await _wait(5)
	_check("被打中后进入受击", enemy.state == EnemyBase.State.HURT, "state=%d" % enemy.state)

	await _wait(14)
	_check("受击结束进入警戒（不是原地发呆）",
		enemy.state == EnemyBase.State.ALERT, "state=%d" % enemy.state)

	var x0 := enemy.global_position.x
	await _wait(80)
	var moved := enemy.global_position.x - x0
	_check("警戒时朝挨打方向移动（向左朝玩家）", moved < -20.0, "位移=%.1f" % moved)

	enemy.queue_free()
	await _wait(3)

