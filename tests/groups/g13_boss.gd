extends TestBase

## 【task-75 / 段 1】测试组 g13_boss —— 哥布林王：脚本接线 + `charge` 数据 + 撞飞眩晕
##
## 【怎么单独跑】
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g13_boss
## ```
##
## 【本组钉住什么（= 段 1 的验收面）】
##   ① **脚本接线真的生效**：`_spawn_boss()` 里 `set_script(BOSS_SCRIPT)` 让 Boss 实例变成 `EnemyBoss`
##      （⛔ 不是"文件写了但没挂上"—— 那正是本工程反复踩的 `D-151` 型假通过）；
##   ② 换脚本**没有**毁掉 `D-107`：`variant_id` 仍被赋值、受击判定半径仍是 **48**（`Design/14 §6.1⑤`）；
##   ③ `charge` 的**数据值**逐条 == 规格表（`Design/04-002 §2-A`）：前摇 0.45 / 伤害 3 / 击退 1.20 /
##      伤害类型 MELEE / 射程 96 / CD 1.2（⚠ 按 `§5-A ④` 读**数据**，⛔ 不读"实测伤害帧"）；
##   ④ 入场期与射程外都**拒绝**发起（`Design/24 点7`：Boss 也走入场 ⇒ 入场期不可攻击）；
##   ⑤ ⛔ **不留半成品分支**（`04-003 §1 ⑨`）：段 1 只有 `charge` 可用，`summon`/`throw_pickup`
##      的触发条件下 `_available_skill()` 必须返回 `&""`（而不是"先返回个名字、函数体是空的"）；
##   ⑥ 撞飞眩晕**走真实命中链**：`attack_hitbox.activate()` + 玩家站进判定圈 ⇒ `_tick_attack()` 内部
##      读到 `hit_count() > 0` ⇒ 玩家 `stun_left == 0.6`；且 ⛔ **不是无敌**（`damage_multiplier` 不动）；
##   ⑦ 眩晕期**输入真被拒**（冲刺不启动 / 副武器不挥 / 移动不响应），眩晕结束后**真的能再用**
##      （后半条是"负向对照"：证明前面的拒绝是眩晕造成的，不是脚本本来就坏了）。
##
## 【段 3 追加（`throw_pickup` 丢刀-捡刀）—— 本组新增的验收面】
##   ⑮ **刀的数据**（`Design/04-002 §2-A` S3 / `§2-E`）：射程 288（下界 = `charge` 的 96，两段不重叠）/
##      前摇 0.50 s（举刀，夹在 charge 与 summon 之间）/ CD 8.0 s（⚠ **从捡回起算**）/ 捡刀判定 24 px；
##   ⑯ **刀是独立飞行体**（`§2-E`）：直线 285 px/s、`rotation == direction.angle()`、判定 **12×8**
##      （沿用弹丸口径）、贴图 = **大刀** `weapon_sword_held.png`（40×8，视觉 2×）、⛔ 不进 `enemy_projectile`
##      组（不可被消弹幕消）、⛔ 无血条（不可摧毁）、⛔ Boss 自身全程不产生近战判定；
##   ⑰ **命中玩家 ⇒ 伤害 3 + 击退 0.90 且落地不消失**（走真实飞行 + `area_entered` 链路）；
##      打到墙/掩体 ⇒ 直接落地（不消失、不销毁）；
##   ⑱ **空手期**（`§2-E`）：Boss **必定转向刀并 `CHASE`（优先级高于追玩家）** ·
##      ⛔ **不会停下打玩家**（玩家就站在 40 px、`charge` 已就绪也不出手、也不朝玩家走）·
##      与刀 ≤ 24 px ⇒ 拾回 ⇒ `HELD` + 刀节点消失 + 恢复完整技能表；
##   ⑲ ⚠ **CD 起算点**：掷出时 `_cd_throw` 仍是 0（⛔ 不是掷出起算）⇒ 拾回那一刻才落 8.0 s；
##      "空手期不可用"是**状态**判据（`§2-D` 第 3 条），⛔ 不是靠 CD 表达。
##
## 【⚠ 段 3 让段 1/2 的 4 条断言必须迁移（不是放宽）】
##   · `_can_attack(200)` / `_available_skill(200)`：200 ∈ (96, 288] 且手上有刀 ⇒ 段 3 起**为真 / `throw_pickup`**
##     （段 1/2 时是"两条射程都够不着"）⇒ 改成用 **300** 验"三条都够不着"，并另钉 200 的新语义；
##   · `_test_summon_data_and_priority()` 的 d=110（召唤 CD 顶住）⇒ 改由 `throw_pickup` 接住；
##   · `_test_charge_hit_stuns_player()` 必须把 `_cd_throw` 一起顶住（否则那段"手动 `activate()` +
##     连等物理帧"的窗口里 Boss 可能掷刀，刀的命中会搅进受击链路的读数）。
##
## 【本组**故意不覆盖**什么（留给后续段 / 别的组）】
##   · 丢刀-捡刀（`throw_pickup`）/ 半血强度档2（`enraged`）/ Boss 死即结算 = **段 3~4**（`task-72`）；
##   · `g11 ⑤c/⑥`、`g09 §20-9` 三条旧断言的**迁移** = 段 4 一并做。
##
## 【段 2 追加（`summon`）—— 本组新增的验收面】
##   ⑧ **召唤的数据**（`Design/04-002 §2-A` S2）：射程 192 / 前摇 0.70 s（三条里最长）/ CD 10.0 s /
##      一次 6 只 = 3 × `mage_yellow` + 3 × `warrior_yellow`；
##   ⑨ **选择规则优先级**（`§2-D`）：`summon` > `throw_pickup` > `charge`，三条 CD **各自独立**
##      （⇒ d=40 且三条都就绪时要选 `summon`，把 `_cd_summon` 顶住才轮得到 `charge`）；
##   ⑩ 召唤**不是攻击**（`§2-A` 明文：无伤害判定）⇒ 全程判定框不激活；前摇期可打断；
##   ⑪ 四个计数逐一分清（`§2-C`）：`enemies_alive` 1→7 · `wave_enemies_alive` **恒 0** ·
##      `run_kills` **不涨** · Boss 自维护的召唤物计数 == 6（⛔ 不靠 `enemies_alive` 反推）；
##   ⑫ 6 只**逐只**落在房内（`Design/24` 点7 的**严格**不等式）+ 6 个固定方位槽两两不重合；
##   ⑬ **零产出**：召唤物死亡不掉落 / 不计击杀 / 不打材料差分 / 不参与"房间清空"（`§5-A ⑰`）；
##   ⑭ Boss 死 ⇒ 召唤物**整批消失**、计数一起带走（`04-003 ④`）。
##      ⚠ 段 4（`task-72`）会把 ⑭ 换成"Boss 死即结算（⛔ 不再以 `enemies_alive == 0` 为通关判据）"，
##        并把本组里标了「临时口径」的那条**一起改掉**（已就地留了注释）。
##
## 【⚠ 段 2 让段 1 的 4 条断言必须迁移（不是放宽）】
##   · `_can_attack(120)`：120 ≤ 192 ⇒ 段 2 起**为真**（召唤够得着）⇒ 改成用 200 验"两条射程都够不着"；
##   · `_available_skill(40)`：优先级下 ⇒ `summon` ⇒ 要看 `charge` 必须先把 `_cd_summon` 顶住；
##   · "CD 未就绪 ⇒ `&\"\"`"：必须把**两条** CD 都置非 0（只顶 `charge` 会退到 `summon`）；
##   · `_available_skill(150)`：段 2 起 ⇒ `summon`（不再是 `&\"\"`）；200 仍是 `&\"\"`（丢刀段 3 才接）。

const GROUP_ID := &"g13_boss"

## 【规格数值（`Design/04-002 §2-A` 技能表）】⛔ 故意**不读** `enemy_boss.gd` 的常量：
## 读它就等于"用实现证明实现"（把常量改掉时断言照样绿）。
## —— `g11` 的 `BOSS_HEALTH_MULT_SPEC` 第一版就是这么栽的（`task-61 C` 靠负向实验抓出来）。
const CHARGE_STARTUP_SPEC := 0.45
const CHARGE_DAMAGE_SPEC := 3
const CHARGE_KNOCKBACK_SPEC := 1.20
const CHARGE_RANGE_SPEC := 96.0
const CHARGE_CD_SPEC := 1.2
const STUN_TIME_SPEC := 0.6
## `Design/14 §6.1⑤`（`D-107`）：Boss 受击判定**半径 48**（直径 96），靠 `variant_id` 早于 `add_child()`。
const BOSS_HURT_RADIUS_SPEC := 48.0

## 【规格数值（`Design/04-002 §2-A` S2 / `§2-C`）】同样**独立写死**，⛔ 不读 `enemy_boss.gd` 常量。
const SUMMON_RANGE_SPEC := 192.0
const SUMMON_STARTUP_SPEC := 0.70
const SUMMON_CD_SPEC := 10.0
const MINION_TOTAL_SPEC := 6

## 【规格数值（`Design/04-002 §2-A` S3 行 / `§2-E`）】⛔ 不读 `enemy_boss.gd` / `boss_blade.gd` 的常量
##（读实现 = 用实现证明实现；`task-61 C` 的负向实验就是这么抓到 `g11` 那条的）。
const THROW_RANGE_SPEC := 288.0
const THROW_STARTUP_SPEC := 0.50
const THROW_CD_SPEC := 8.0
const PICKUP_RANGE_SPEC := 24.0
## 刀的**飞行**口径（`§2-E`：直线 285 px/s）。
const BLADE_SPEED_SPEC := 285.0
## 刀的**命中**口径（`§2-A` S3 行："命中玩家 ⇒ 伤害 3 + 击退 0.90"）。
const BLADE_DAMAGE_SPEC := 3
const BLADE_KNOCKBACK_SPEC := 0.90
## 判定尺寸：`§2-A` S3 行明文"沿用既有弹丸判定尺寸 12×8"（= `scenes/bullet.tscn` 的口径）。
const BLADE_HITBOX_SPEC := Vector2(12, 8)
## 贴图（`§2-E` 原文是"贴图复用 `weapon_dagger_held.png`"⇒ **2026-10-17 用户反馈推翻**：改用 `weapon_sword_held.png` 40×8，视觉 2×）。
const BLADE_TEXTURE_PATH_SPEC := "res://assets/sprites/weapon_sword_held.png"
const BLADE_TEXTURE_SIZE_SPEC := Vector2(40, 8)

## 【规格数值（`Design/04-002 §2-F` 强度档2 + `04-003` Boss 死即结算）】同样⛔ 不读实现常量。
## 阈值：`current_health <= max_health * 0.5`（用**血量**、⛔ 不用计时 ⇒ 可复现）。
const ENRAGE_THRESHOLD_SPEC := 0.5
## 后段三条 CD（`§2-F` 第 3 行 ×0.7）：`charge` 1.2 → **0.84** / `summon` 10.0 → **7.0** /
## `throw_pickup` 8.0 → **5.6**。⚠ 三条**逐条写死**（⛔ 不写成 `CHARGE_CD_SPEC * 0.7`：
## 那样"规格值"就藏在算式里，实现与测试会一起漂）。
const ENRAGE_CHARGE_CD_SPEC := 0.84
const ENRAGE_SUMMON_CD_SPEC := 7.0
const ENRAGE_THROW_CD_SPEC := 5.6
## 二连间隔（`§2-F` 第 4 行："第一段结算后 **0.35 s** 立刻接第二段"）。
const DOUBLE_GAP_SPEC := 0.35
## 后段 `charge` 的判定圈半径（`§2-A` S1 行：沿用 `CircleShape2D_attack` r=22，⛔ 不改场景）。
const ATTACK_CIRCLE_RADIUS_SPEC := 22.0
## Boss 死 ⇒ 结算的延迟（`04-003 ②`：与 `_on_player_died()` 同款的 **1.2 s**）。
const BOSS_DEATH_SETTLE_DELAY_SPEC := 1.2


func run_all() -> void:
	# 【`D-283`】本组咬的是**老线性 11 房**的语义（波次/编成/精英位置/boss 房号/房号引用）：
	# 显式把关卡数据指到 `Level1.legacy_def()`。房图新语义由 `g28_live_graph` 单独咬。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_boss_script_wiring()
	await _test_charge_data_and_gating()
	await _test_charge_hit_stuns_player()
	await _test_summon_data_and_priority()
	await _test_summon_cast_counts_and_geometry()
	await _test_boss_death_clears_minions()
	await _test_throw_data_and_priority()
	await _test_blade_flight_damage_and_wall()
	await _test_empty_hand_chase_and_pickup()
	await _test_enrage_threshold_and_cds()
	await _test_double_charge()
	await _test_boss_death_settles()
	await _test_tint_reaches_visible_dir_layer()
	await _test_boss_hp_bar()
	await _test_boss_super_armor_no_interrupt()

# ─────────────────────────────────── ⑭【用户实机反馈 2026-10-17】Boss 不许被连续攻击定住
## 原话：「boss不应当被我的攻击打断行动，不然我可以通过连续攻击使得boss完全无法行动」。
## 判据：前摇期挨打 ⇒ **仍停在 `ATTACK`**（⛔ 不进 `HURT`）、⛔ 不产生击退位移、**技能照常结算**。
func _test_boss_super_armor_no_interrupt() -> void:
	print("[D-170 / 用户反馈：Boss 霸体 —— 受击不打断行动]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)

	_check("⭐[D-170] Boss `super_armor == true`（杂兵保持 false）", boss.super_armor,
		"实得 %s" % str(boss.super_armor))

	# ── ① 前摇期挨打：状态与速度都不许被改写
	boss._cd_charge = 0.0
	boss._cd_summon = 0.0
	boss._seen_distance = 100.0
	boss._enter_attack()
	var state_before: int = boss.state
	var vel_before := boss.velocity
	var hp_before: int = int(boss.health.current_health)
	_check("前提：已经进入 ATTACK 且技能 = `summon`", boss.state == EnemyBase.State.ATTACK and boss._skill == &"summon",
		"state=%d ｜ skill=%s" % [boss.state, boss._skill])

	boss.health.take_damage(5, boss.global_position + Vector2(-40.0, 0.0))
	_check("⭐[D-170] 前摇期受击 ⇒ **不被打断**（`state` 仍是 ATTACK、⛔ 不是 HURT）",
		boss.state == state_before and boss.state != EnemyBase.State.HURT,
		"state %d → %d" % [state_before, boss.state])
	_check("⭐[D-170] 受击**不产生击退速度**（速度与受击前逐位相同）",
		boss.velocity.is_equal_approx(vel_before),
		"受击前 %s → 受击后 %s" % [str(vel_before), str(boss.velocity)])
	_check("⭐[D-170] 血照掉（霸体只取消打断，⛔ 不取消伤害）",
		boss.health.current_health < float(hp_before), "%d → %d" % [hp_before, int(boss.health.current_health)])

	# ── ② 连着打三下：依旧打断不了，技能照常结算
	for _i in 3:
		boss.health.take_damage(2, boss.global_position + Vector2(30.0, 0.0))
		await _wait(1)
	_check("⭐[D-170] 连续受击 3 次后仍在 ATTACK（这就是用户说的「无法定住」）",
		boss.state == EnemyBase.State.ATTACK, "state=%d" % boss.state)
	# `_timer` 是**累加**的（`_tick_summon(delta)` 里 `_timer += delta`）⇒ 一次跨过整段前摇才必然结算。
	boss._tick_attack(SUMMON_STARTUP_SPEC + 0.001)
	await _wait(1)
	_check("⭐[D-170] 受击**不取消技能**：召唤照样生成（满血口径 = 3 个弓箭手）",
		boss.summoned_alive() == EnemyBoss.MINION_TOTAL_EARLY, "实得 %d 只" % boss.summoned_alive())

# ──────────────────────────────────────────────── ⑬【用户实机反馈 2026-10-17 ③】Boss 独立血条
func _test_boss_hp_bar() -> void:
	print("[用户反馈③：屏幕上方 Boss 独立血条（`Design/04` 要求专用 UI）]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(6)
	_check("③ Boss 房里血条**可见**（`hud.boss_bar_visible()`）",
		main.hud != null and main.hud.boss_bar_visible(),
		"visible=%s" % str(main.hud.boss_bar_visible() if main.hud != null else false))
	var ratio := main.hud.boss_bar_ratio() if main.hud != null else -1.0
	_check("③ 血条比例 = `current / max`（满血 = 1.0）", is_equal_approx(ratio, 1.0),
		"实际 = %.3f" % ratio)
	boss.health.take_damage(boss.health.max_health * 0.5, boss.global_position)
	await _wait(2)
	ratio = main.hud.boss_bar_ratio() if main.hud != null else -1.0
	_check("③ 掉一半血 ⇒ 血条跟着收缩（0.4~0.6）", ratio > 0.4 and ratio < 0.6, "实际 = %.3f" % ratio)
	boss.health.take_damage(999999, boss.global_position)
	await _wait(3)
	_check("③ Boss 死 ⇒ 血条**收起**（`boss_bar_visible() == false`）",
		main.hud != null and not main.hud.boss_bar_visible(),
		"visible=%s" % str(main.hud.boss_bar_visible() if main.hud != null else true))
	await _wait(90)


# ──────────────────────────────────────────────── ① 接线：脚本 + `D-107` 前提
func _test_boss_script_wiring() -> void:
	print("[task-75 段1 / Boss 脚本接线与 D-107 前提]")
	var boss := _build_boss_room()
	if boss == null:
		return

	_check("⭐[段1] Boss 实例的脚本是 `EnemyBoss`（`_spawn_boss()` 的 `set_script()` 真生效）",
		boss is EnemyBoss and boss.get_script() == GameController.BOSS_SCRIPT,
		"实得 class=%s ｜ script=%s ｜ 期望=%s" % [boss.get_class(), str(boss.get_script()),
		str(GameController.BOSS_SCRIPT)])

	_check("⭐[段1] 换脚本没把 `variant_id` 冲掉（`D-107` 的前提：`_ready()` 靠它套半径）",
		boss.variant_id == EnemyTypeData.variant_id(GameController.BOSS_TYPE_ID, GameController.BOSS_SKIN),
		"实得 %s ｜ 期望 %s" % [boss.variant_id,
		EnemyTypeData.variant_id(GameController.BOSS_TYPE_ID, GameController.BOSS_SKIN)])

	# 受击判定半径：直接从**实际生效的碰撞形状**读（这是 `D-107` 唯一有意义的判据）
	var hud := boss.get_node_or_null("Hurtbox")
	var cs := (hud.get_node_or_null("CollisionShape2D") if hud != null else null) as CollisionShape2D
	var circle := (cs.shape if cs != null else null) as CircleShape2D
	_check("⭐[段1] 受击判定半径 == %.0f（`D-107`：`variant_id` 早于 `add_child()`）" % BOSS_HURT_RADIUS_SPEC,
		circle != null and is_equal_approx(circle.radius, BOSS_HURT_RADIUS_SPEC),
		"实得 %s" % (circle.radius if circle != null else -1.0))

	_check("⭐[段1] `dir_frame_w == 96`（Boss 是 96px 单帧，方向层按它算帧数）",
		boss.dir_frame_w == 96, "实得 %d" % boss.dir_frame_w)

	_check("⭐[段1] 血量仍是场景原始上限 × BOSS_HEALTH_MULT（换脚本没有动血量链路）",
		is_equal_approx(float(boss.health.max_health),
		_boss_scene_base_hp(boss) * float(GameController.BOSS_HEALTH_MULT)),
		"实得 %.1f" % float(boss.health.max_health))


# ──────────────────────────────────────────────── ② `charge` 数据 + 触发闸门
func _test_charge_data_and_gating() -> void:
	print("[task-75 段1 / charge 数据值与触发闸门]")
	var boss := _build_boss_room()
	if boss == null:
		return

	# ── 数据值（`§5-A ④`：读数据，⛔ 不读实测伤害帧）
	_check("⭐[段1] `charge` 前摇 == %.2f s（规格表）" % CHARGE_STARTUP_SPEC,
		is_equal_approx(boss.attack_startup, CHARGE_STARTUP_SPEC),
		"实得 %.3f" % boss.attack_startup)
	_check("⭐[段1] `charge` 判定伤害 == %d" % CHARGE_DAMAGE_SPEC,
		boss.attack_hitbox.damage == CHARGE_DAMAGE_SPEC, "实得 %d" % boss.attack_hitbox.damage)
	_check("⭐[段1] `charge` 击退 == %.2f（撞飞档）" % CHARGE_KNOCKBACK_SPEC,
		is_equal_approx(boss.attack_hitbox.knockback_power, CHARGE_KNOCKBACK_SPEC),
		"实得 %.3f" % boss.attack_hitbox.knockback_power)
	_check("⭐[段1] `charge` 的伤害类型 == `MELEE`（⇒ 走 `apply_damage()` 的减伤口径）",
		boss.attack_hitbox.damage_kind == DamageKind.Kind.MELEE,
		"实得 %d" % boss.attack_hitbox.damage_kind)
	_check("⭐[段1] 判定圈仍是场景的 r=22（`§2-A`：⛔ 不改 `enemy_melee.tscn`）",
		_boss_attack_radius(boss) > 0.0 and is_equal_approx(_boss_attack_radius(boss), 22.0),
		"实得 %.1f" % _boss_attack_radius(boss))

	# ── 入场期必须拒绝（`Design/24 点7` + `§3-A`）
	_check("⭐[段1] 入场期 `_can_attack()` 为假（Boss 也走入场，入场期不可攻击）",
		(not boss.in_entry()) or (not boss._can_attack(40.0)),
		"in_entry=%s ｜ _can_attack(40)=%s" % [boss.in_entry(), boss._can_attack(40.0)])

	await _wait(90)   # 入场弧约 0.84 s（`task-42` 后峰值 844 ms）⇒ 90 帧足够
	_check("前提：入场已结束（否则下面的射程断言会**假绿**）", not boss.in_entry(),
		"in_entry 仍为真")

	# ── 射程闸门
	# ⚠【段 2 迁移】原来这条用 120 验"射程外"，段 2 落地召唤（射程 192）后 120 **就在射程内**了 ⇒
	#    改用 200（同时超出 96 与 192）验"两条射程都够不着"；120 那条改成显式记录新语义。
	boss._cd_charge = 0.0
	boss._cd_summon = 0.0
	_check("⭐[段1] 射程内（40 ≤ %.0f）且 CD 就绪 ⇒ `_can_attack()` 为真" % CHARGE_RANGE_SPEC,
		boss._can_attack(40.0), "_can_attack(40)=false")
	_check("⭐[段2 迁移] 120 > %.0f（冲撞射程）但 ≤ %.0f（召唤射程）⇒ `_can_attack()` **为真**"
		% [CHARGE_RANGE_SPEC, SUMMON_RANGE_SPEC],
		boss._can_attack(120.0), "_can_attack(120)=false")
	# ⚠【段 3 迁移】200 原来是"两条射程都够不着"（段 2 时 200 > 192 且 > 96 ⇒ 假）。
	#    段 3 落地丢刀（射程 288）后，`96 < 200 ≤ 288` 且手上**有刀** ⇒ 200 **在丢刀射程内** ⇒ 为真。
	#    ⇒ 这条改成 **300**（> 288，三条射程真的都够不着），并补一条显式记录 200 的新语义。
	_check("⭐[段3 迁移] 200 现在落在**丢刀**射程内（96 < 200 ≤ %.0f）⇒ `_can_attack()` **为真**"
		% THROW_RANGE_SPEC,
		boss._can_attack(200.0), "_can_attack(200)=false")
	_check("⭐[段3 迁移] 三条射程都够不着（300 > %.0f 丢刀射程）⇒ `_can_attack()` 为假"
		% THROW_RANGE_SPEC,
		not boss._can_attack(300.0), "_can_attack(300)=true")
	# ⚠【段 2 迁移】优先级（`§2-D`）：三条都就绪 + 无召唤物 + d=40 ⇒ 先选 `summon`（不是 `charge`）⇒
	#    要把 `_cd_summon` 顶住才轮得到 `charge`（"选了谁"的完整面在 `_test_summon_data_and_priority()`）。
	boss._cd_summon = 999.0
	_check("⭐[段1] `_available_skill(40)` == `charge`（召唤 CD 顶住后的隔离读数）",
		boss._available_skill(40.0) == &"charge", "实得 %s" % boss._available_skill(40.0))

	# ── CD 闸门
	boss._cd_charge = CHARGE_CD_SPEC
	_check("⭐[段1] `charge` 的 CD 常量口径 == %.1f s（读数据）" % CHARGE_CD_SPEC,
		is_equal_approx(EnemyBoss.CHARGE_CD, CHARGE_CD_SPEC), "实得 %.3f" % EnemyBoss.CHARGE_CD)
	_check("⭐[段1] `charge` CD 未归零 ⇒ 无可选技能（`&\"\"`；召唤 CD 仍是 999）",
		boss._available_skill(40.0) == &"", "实得 %s" % boss._available_skill(40.0))

	# ── 段 2 起：`summon`（d ≤ 192）已实现 ⇒ 那些条件下**应当**返回技能名；
	#    `throw_pickup`（段 3 才接）在 200 处仍必须返回 `&""`（⛔ 不留半成品分支，`04-003 §1 ⑨`）。
	boss._cd_charge = 0.0
	boss._cd_summon = 0.0
	_check("⭐[段2 迁移] 召唤的触发条件下 ⇒ 返回 `summon`（段 2 已实现；段 1 时这里是 `&\"\"`）",
		boss._available_skill(150.0) == &"summon", "d=150 实得 %s" % boss._available_skill(150.0))
	# ⚠【段 3 迁移】这条原来断言 d=200 ⇒ `&\"\"`（注释写"丢刀段 3 才接"）。段 3 接上后 ⇒ `throw_pickup`：
	#    200 > 192（召唤够不着）+ 96 < 200 ≤ 288（丢刀够得着）+ 手上**有刀** + 丢刀 CD 就绪。
	_check("⭐[段3 迁移] 丢刀的触发条件下 ⇒ `throw_pickup`（段 1/2 时这里是 `&\"\"`）",
		boss._available_skill(200.0) == &"throw_pickup", "d=200 实得 %s" % boss._available_skill(200.0))
	_check("⛔[段3] 三条射程都够不着的距离（300 > %.0f）⇒ 仍然 `&\"\"`（⛔ 不许发明没有的技能）"
		% THROW_RANGE_SPEC,
		boss._available_skill(300.0) == &"", "d=300 实得 %s" % boss._available_skill(300.0))


# ──────────────────────────────────────────────── ③ 命中 ⇒ 眩晕 ⇒ 输入失效 ⇒ 到点恢复
func _test_charge_hit_stuns_player() -> void:
	print("[task-75 段1 / charge 命中 ⇒ 撞飞眩晕（真实命中链）]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)                      # 等入场结束（入场期 `_can_attack()` 会拒，与本用例无关）

	# ── 先把 Boss 的**自主出招**停掉（`§2-D` 的选择规则不在本用例的验收面内）：
	#    CD 停在 999 ⇒ `_available_skill()` 恒空 ⇒ `_can_attack()` 恒假 ⇒ 不会再有别的
	#    `_enter_attack()` 在我们手动 `activate()` **之后**把 `_already_hit` 清空。
	# ⚠ 第一版没停在这一步：`hit_count()` 恒 0 —— 因为 `EnemyMelee._enter_attack()` 里有
	#    `attack_hitbox.deactivate()`，而 Boss 的物理帧正好在那两个 `_wait_process` 里进了 ATTACK。
	boss._cd_charge = 999.0
	boss._cd_summon = 999.0   # ⚠【段 2】召唤也必须顶住：否则它会召 6 只小怪进来，小怪打中玩家
	#                          会把 `stun_left` 重新写满 ⇒ 下面那条"眩晕结束后冲刺能启动"的**对照**会假红。
	boss._cd_throw = 999.0    # ⚠【段 3】丢刀同样要顶住：本用例会手动 `activate()` 判定框并连等若干物理帧，
	#                          那段窗口里 Boss 若把刀掷出去，刀的命中会把受击链路搅进本用例的读数。
	player.stun_left = 0.0
	player.velocity = Vector2.ZERO
	player.dash.reset()
	_check("前提：位移技处于就绪态（否则下面那条\"眩晕期冲刺被拒\"是**空断言**）",
		player.dash.is_ready(), "is_ready=false ｜ cooldown_ratio=%.2f" % player.dash.cooldown_ratio())

	# ── 让 `charge` 判定圈真的套住玩家：站到 `AttackHitbox` 的**世界坐标**（本地 (30,0)，随 `AimPivot` 转）
	# ⚠⚠ **必须等 `physics_frame`（`_wait`），不能用 `_wait_process`**：headless 下 process 帧可以快到
	#    3 帧还跨不过一个物理步 ⇒ `Area2D` 的重叠表没更新 ⇒ `hit_count()` 恒 0。
	#    （实测：`_wait_process(3)` 版本 run2 过、run3 红 —— 典型的时序抖动；我第一版就是这么栽的。）
	#    这里再加一个有界的重试（最多 6 次），只为等引擎把重叠表刷出来，不减任何断言强度。
	var hits := 0
	var tries := 0
	for attempt in 6:
		tries = attempt + 1
		player.global_position = boss.attack_hitbox.global_position
		await _wait(2)
		boss._skill = &"charge"
		boss._charge_hit_checked = false
		boss.attack_hitbox.activate()
		hits = boss.attack_hitbox.hit_count()
		if hits > 0:
			break
	_check("前提：`charge` 判定圈真的套住了玩家（`hit_count() > 0`，否则下面全是假绿）",
		hits > 0,
		"hit_count=%d（试了 %d 次）｜ 玩家=%s ｜ 判定圈=%s ｜ 玩家判定层=%d ｜ 圈掩码=%d ｜ 重叠=%d" % [
			hits, tries, str(player.global_position), str(boss.attack_hitbox.global_position),
			player.hurtbox.collision_layer, boss.attack_hitbox.collision_mask,
			boss.attack_hitbox.get_overlapping_areas().size()])

	var mult_before: float = player.health.damage_multiplier
	boss._tick_attack(0.0)               # ← 走 Boss 自己的"命中 ⇒ 眩晕"分支
	_check("⭐[段1] `charge` 命中 ⇒ 玩家被眩晕（`stun_left == %.1f`）" % STUN_TIME_SPEC,
		is_equal_approx(player.stun_left, STUN_TIME_SPEC),
		"实得 %.3f" % player.stun_left)
	_check("⭐[段1] `is_stunned()` 与 `stun_left` 一致（给别处用的读口）",
		player.is_stunned(), "stun_left=%.3f" % player.stun_left)
	_check("⛔[段1] 眩晕**不是无敌**：`health.damage_multiplier` 一点没动（`§2-A-补` 明文禁）",
		is_equal_approx(player.health.damage_multiplier, mult_before),
		"前 %.3f ⇒ 后 %.3f" % [mult_before, player.health.damage_multiplier])
	# ── 重复触发 = **重置**（⛔ 不叠加、⛔ 不无限锁）：先人为压到 0.1，再走同一入口命中一次
	player.stun_left = 0.1
	boss.attack_hitbox.activate()        # `activate()` 会清 `_already_hit` 并对**当前**重叠区补检
	boss._charge_hit_checked = false
	boss._tick_attack(0.0)
	_check("⭐[段1] 重复触发 = **重置**而不是叠加（0.1 ⇒ 又回到 %.1f）" % STUN_TIME_SPEC,
		is_equal_approx(player.stun_left, STUN_TIME_SPEC), "实得 %.3f" % player.stun_left)

	# ── 输入失效（逐条走**真实输入管线**）
	# ⚠⚠ 两条坑都踩过，缺一条就是**空断言**：
	#   ① 必须**同时按住方向键** —— `_read_actions()` 的冲刺分支是 `_read_move_input()` + `try_start(dir)`，
	#      只按 `dash` 时 `try_start(ZERO)` 自己就会失败 ⇒ "没启动"成了与眩晕无关的假绿；
	#   ② 必须**交给物理帧去消费输入**（`await _wait(n)`），⛔ 不要同步手动 `player._read_actions()` ——
	#      `Input.action_press()` 的 `just_pressed` 语义要到下一两帧才稳定（`g01` 第 161 行同款注释；
	#      我第一版同步调用 ⇒ "眩晕结束后冲刺能启动"这条对照**假红**）。
	player.velocity = Vector2.ZERO
	Input.action_press(&"move_right")
	await _wait(2)
	Input.action_press(&"dash")
	await _wait(3)
	Input.action_release(&"dash")
	_check("⭐[段1] 眩晕期按住方向 + 按空格 ⇒ 主动技能**不启动**（输入真被拒）",
		(not player.dash.is_dashing()) and player.focus_left() <= 0.0,
		"is_dashing=true ｜ focus_left=%.2f" % player.focus_left())
	_check("⭐[段1] 眩晕期按住方向 ⇒ 速度没被推起来（不接受移动输入）",
		player.velocity == Vector2.ZERO, "velocity=%s" % str(player.velocity))

	Input.action_press(&"secondary_fire")
	await _wait(3)
	_check("⭐[段1] 眩晕期按副武器 ⇒ 不进入副武器挥砍",
		not player.weapons.next_swing_secondary, "next_swing_secondary=true")
	Input.action_release(&"secondary_fire")
	Input.action_release(&"move_right")

	# ── 递减 + 到点恢复
	await _wait(18)                      # ≈ 0.3 s
	_check("⭐[段1] 眩晕在递减（0 < `stun_left` < %.1f）" % STUN_TIME_SPEC,
		player.stun_left > 0.0 and player.stun_left < STUN_TIME_SPEC,
		"实得 %.3f" % player.stun_left)
	await _wait(45)                      # 再 ≈ 0.75 s ⇒ 总计 > 0.6 s
	_check("⭐[段1] 眩晕到点 ⇒ `is_stunned()` 为假", not player.is_stunned(),
		"stun_left=%.3f" % player.stun_left)

	# ── 负向对照：眩晕结束后**同样的输入真的能用**（证明前面的拒绝是眩晕造成的，不是脚本本来就坏）
	_check("前提：眩晕已到点 且 位移技仍就绪（对照不成立的话，下面的\"能用\"也说明不了问题）",
		(not player.is_stunned()) and player.dash.is_ready(),
		"stun_left=%.3f ｜ is_ready=%s" % [player.stun_left, player.dash.is_ready()])
	player.velocity = Vector2.ZERO
	Input.action_press(&"move_right")
	await _wait(2)
	Input.action_press(&"dash")
	await _wait(3)
	_check("⭐[段1] 眩晕结束后同款输入 ⇒ 主动技能**真的能启动**（对照）",
		player.focus_left() > 0.0, "focus_left=%.2f" % player.focus_left())
	Input.action_release(&"dash")
	# 【`D-240`】空格起的是聚精会神（默认游侠）⇒ 收尾手动清掉，别让 15s 的加成漏到后面
	player.set("_focus_left", 0.0)
	player.set("_focus_cd", 0.0)
	player.dash.cancel()
	player.velocity = Vector2.ZERO
	await _wait(3)
	_check("⭐[段1] 眩晕结束后按住方向 ⇒ 速度被推起来了（对照）",
		player.velocity != Vector2.ZERO, "velocity=ZERO")
	Input.action_release(&"move_right")
	player.velocity = Vector2.ZERO
	player.stun_left = 0.0


# ──────────────────────────────────────────────── ④ 段 2：`summon` 数据 + 选择规则优先级
func _test_summon_data_and_priority() -> void:
	print("[task-75 段2 / summon 数据 + 选择规则优先级 §2-D]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)                      # 等入场结束（入场期 `_can_attack()` 恒假）
	boss._seen_distance = 100.0          # 让 `_can_attack(d)` 有个确定的读数（`_tick_chase` 的镜像）

	# ── 数据值（实现常量 vs **独立**规格字面值 ⇒ 两边都在，改常量必红）
	_check("⭐[段2] 召唤触发距离常量 == %.0f（`§2-A` S2）" % SUMMON_RANGE_SPEC,
		is_equal_approx(EnemyBoss.SUMMON_RANGE, SUMMON_RANGE_SPEC),
		"实得 %.1f" % EnemyBoss.SUMMON_RANGE)
	_check("⭐[段2] 召唤前摇常量 == %.2f s（三条里最长）" % SUMMON_STARTUP_SPEC,
		is_equal_approx(EnemyBoss.SUMMON_STARTUP, SUMMON_STARTUP_SPEC),
		"实得 %.3f" % EnemyBoss.SUMMON_STARTUP)
	_check("⭐[段2] 召唤 CD 常量 == %.1f s" % SUMMON_CD_SPEC,
		is_equal_approx(EnemyBoss.SUMMON_CD, SUMMON_CD_SPEC), "实得 %.3f" % EnemyBoss.SUMMON_CD)
	_check("⭐[段2] 一次召唤数量常量 == %d（3 法师 + 3 近战）" % MINION_TOTAL_SPEC,
		EnemyBoss.MINION_TOTAL == MINION_TOTAL_SPEC, "实得 %d" % EnemyBoss.MINION_TOTAL)
	_check("⭐[段2] 前摇 0.70 **确实**是三条里最长的（>`charge` 的 %.2f）" % CHARGE_STARTUP_SPEC,
		EnemyBoss.SUMMON_STARTUP > EnemyBoss.CHARGE_STARTUP,
		"summon=%.2f ｜ charge=%.2f" % [EnemyBoss.SUMMON_STARTUP, EnemyBoss.CHARGE_STARTUP])

	# ── 选择规则优先级（`§2-D`：summon > throw_pickup > charge；三条 CD 各自独立）
	boss._cd_charge = 0.0
	boss._cd_summon = 0.0
	_check("⭐[段2] 三条都就绪 + 场上无召唤物 + d=40 ⇒ **优先 `summon`**（不是 `charge`）",
		boss._available_skill(40.0) == &"summon", "实得 %s" % boss._available_skill(40.0))
	boss._cd_summon = 999.0
	_check("⭐[段2] 把召唤 CD 顶住 ⇒ 同一距离退回 `charge`（隔离出第二档）",
		boss._available_skill(40.0) == &"charge", "实得 %s" % boss._available_skill(40.0))
	boss._cd_summon = 0.0
	_check("⭐[段2] d=110（> %.0f，≤ %.0f）⇒ `charge` 够不着，仍选 `summon`"
		% [CHARGE_RANGE_SPEC, SUMMON_RANGE_SPEC],
		boss._available_skill(110.0) == &"summon", "实得 %s" % boss._available_skill(110.0))
	boss._cd_summon = 999.0
	# ⚠【段 3 迁移】d=110 原来 ⇒ `&\"\"`（当时只有 summon/charge 两条，110 > 96 ⇒ charge 够不着）。
	#    段 3 起 `96 < 110 ≤ 288` 且手上**有刀** ⇒ 由第三档 `throw_pickup` 接住。
	_check("⭐[段3 迁移] 召唤不可用 + d=110 ⇒ `throw_pickup`（段 1/2 时这里是 `&\"\"`）",
		boss._available_skill(110.0) == &"throw_pickup", "实得 %s" % boss._available_skill(110.0))
	# 把**三条** CD 都顶住 ⇒ 这才回到"真的一个技能都选不出来"，⛔ 而不是退回一个够不着的 `charge`。
	boss._cd_throw = 999.0
	_check("⛔[段2/3] 三条都不可用 + d=110 ⇒ `&\"\"`（⛔ 不许退回一个**够不着**的 `charge`）",
		boss._available_skill(110.0) == &"", "实得 %s" % boss._available_skill(110.0))
	boss._cd_throw = 0.0
	boss._cd_summon = 0.0
	_check("⭐[段2] d=150（96 < 150 ≤ 192）⇒ 只有 `summon` 够得着",
		boss._available_skill(150.0) == &"summon", "实得 %s" % boss._available_skill(150.0))
	_check("⭐[段3 迁移] d=200（> %.0f 召唤射程）⇒ 由 `throw_pickup` 接住（段 2 时这里是 `&\"\"`）"
		% SUMMON_RANGE_SPEC,
		boss._available_skill(200.0) == &"throw_pickup", "实得 %s" % boss._available_skill(200.0))
	_check("⛔[段3] d=300（> %.0f 丢刀射程）⇒ `&\"\"`（三条射程全部够不着）" % THROW_RANGE_SPEC,
		boss._available_skill(300.0) == &"", "实得 %s" % boss._available_skill(300.0))


# ──────────────────────────────────────────────── ⑤ 段 2：真的生成 6 只 + 四个计数 + 落点几何 + 零产出
func _test_summon_cast_counts_and_geometry() -> void:
	print("[task-75 段2 / 召唤落地：6 只 · 计数口径 · 落点几何 · 零产出]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)

	_check("前提：Boss 房 `enemies_alive == 1`（`§2-B ①`：整房总数在 `_build_room()` 里就含 Boss）",
		main.enemies_alive == 1, "实得 %d" % main.enemies_alive)
	_check("前提：场上召唤物 == 0", boss.summoned_alive() == 0,
		"实得 %d" % boss.summoned_alive())

	# ── 【用户口径 2026-10-17】Boss **> 50% 血 ⇒ 只召唤 3 个弓箭手**；≤ 50% 才是 6 只（3 法 + 3 近）
	boss.health.current_health = boss.health.max_health
	boss._cd_charge = 0.0
	boss._cd_summon = 0.0
	boss._seen_distance = 100.0
	boss._enter_attack()
	boss._tick_attack(SUMMON_STARTUP_SPEC + 0.001)
	await _wait(1)
	var early_minions := main.get_tree().get_nodes_in_group(EnemyBoss.MINION_GROUP)
	_check("⭐[半血口径] 满血 ⇒ 只召唤 **3 只**（实得 %d）" % early_minions.size(),
		early_minions.size() == 3, "实得 %d 只" % early_minions.size())
	var early_archers := 0
	for m in early_minions:
		if String((m as EnemyBase).variant_id).begins_with("archer"):
			early_archers += 1
	_check("⭐[半血口径] 满血编成 == **3 个弓箭手**（`archer_yellow`）", early_archers == 3,
		"archer=%d / %d" % [early_archers, early_minions.size()])
	# 清掉这批、CD 归零、血量压到 50% ⇒ 下面走回"6 只"的既有流程
	main._disappear_boss_minions()
	await _wait(2)
	boss._cd_summon = 0.0
	boss._skill = &""
	boss.health.current_health = int(boss.health.max_health * 0.5)

	# ── 走真实链路：选择规则选中 `summon` ⇒ `_enter_attack()` ⇒ 前摇走完 ⇒ 生成
	boss._cd_charge = 0.0
	boss._cd_summon = 0.0
	boss._seen_distance = 100.0
	boss._enter_attack()
	_check("⭐[段2] `_enter_attack()` 选中的技能是 `summon`（d=100 ≤ %.0f）" % SUMMON_RANGE_SPEC,
		boss._skill == &"summon", "实得 %s" % boss._skill)
	_check("⭐[段2] 召唤前摇真的被切到 %.2f s（不是 `charge` 的 %.2f s）"
		% [SUMMON_STARTUP_SPEC, CHARGE_STARTUP_SPEC],
		is_equal_approx(boss.attack_startup, SUMMON_STARTUP_SPEC),
		"实得 %.3f" % boss.attack_startup)
	_check("⛔[段2] 召唤**不是攻击**：整个过程伤害判定框都不激活（`§2-A` 明文）",
		not boss.attack_hitbox.is_active(), "is_active=true")

	# 前摇中段：一只都不该有（否则等于没有前摇）
	boss._tick_attack(SUMMON_STARTUP_SPEC * 0.5)
	_check("⭐[段2] 前摇没走完 ⇒ 一只都没生成、`enemies_alive` 仍是 1",
		boss.summoned_alive() == 0 and main.enemies_alive == 1,
		"召唤物=%d ｜ enemies_alive=%d" % [boss.summoned_alive(), main.enemies_alive])

	# 走到点（`_tick_summon` 在 `attack_startup` 那一刻 emit）
	boss._tick_attack(SUMMON_STARTUP_SPEC * 0.5 + 0.001)
	await _wait(1)

	var minions := main.get_tree().get_nodes_in_group(EnemyBoss.MINION_GROUP)
	_check("⭐[段2] 到点 ⇒ 生成**恰好 %d 只**（`§2-C`）" % MINION_TOTAL_SPEC,
		minions.size() == MINION_TOTAL_SPEC, "实得 %d 只" % minions.size())
	var mage := 0
	var warrior := 0
	var other := 0
	for m in minions:
		var vid := String((m as EnemyBase).variant_id)
		if vid.begins_with("mage"):
			mage += 1
		elif vid.begins_with("warrior"):
			warrior += 1
		else:
			other += 1
	_check("⭐[段2] 编成 == 3 `mage_yellow` + 3 `warrior_yellow`（`§2-A` S2）",
		mage == 3 and warrior == 3 and other == 0,
		"mage=%d ｜ warrior=%d ｜ 其它=%d" % [mage, warrior, other])
	_check("⭐[段2] `enemies_alive` 1 → **7**（召唤物逐只 +1；`§2-B ①`）",
		main.enemies_alive == 7, "实得 %d" % main.enemies_alive)
	_check("⭐[段2] `wave_enemies_alive` **恒为 0**（召唤物不进波次编制；`§2-B ②`）",
		main.wave_enemies_alive == 0, "实得 %d" % main.wave_enemies_alive)
	_check("⭐[段2] Boss 自维护的召唤物计数 == 6（`§2-B ④`：⛔ 不靠 `enemies_alive` 反推）",
		boss.summoned_alive() == 6, "实得 %d" % boss.summoned_alive())

	# ── ⭐ **回归（负向实验 A 抓出的产品缺陷的正向钉子）**：收招那刻召唤 CD 必须真的落账。
	#    §2-A 表 S2 的 CD = 10.0 s。原实现 `_tick_attack()` 在 `summon` 分支里 `return`，
	#    把末尾 `if _cooldown > 0.0: _on_skill_finished()` 整段跳过 ⇒ **CD 永不落账、召唤可无限连放**，
	#    而当时 80 条用例里**没有一条**覆盖到它（只验了"生成几只/落点/计数"，没验"下一次什么时候能再放"）。
	_check("前提：召唤到点后技能仍在收招阶段（`_skill` 还是 `summon`）",
		boss._skill == &"summon", "实得 %s" % boss._skill)
	boss._tick_attack(0.6)
	# ⚠ 上面已把血量压到 50%（验"满血 3 只 / 半血 6 只"）⇒ 处于**后段** ⇒ CD 口径是 7.0 s
	#（`summon_cd()` = 后段 `ENRAGE_SUMMON_CD` / 前段 `SUMMON_CD`）。这条钉的是"收招那刻真的
	# 落了账"，⛔ 不是"阶段阈值"，所以期望值取 `boss.summon_cd()`，别写死 10.0。
	var summon_cd_want: float = boss.summon_cd()
	_check("⭐[段2] 召唤收招 ⇒ `_cd_summon` 落到 %.1f s（CD 只在收招那刻落账；按当前阶段口径）"
		% summon_cd_want,
		is_equal_approx(boss._cd_summon, summon_cd_want),
		"实得 %.3f（期望 %.3f）" % [boss._cd_summon, summon_cd_want])
	_check("⭐[段2] 收招后 `_skill` 被清空（⛔ 不会停在 `summon` 上无限重入）",
		boss._skill == &"", "实得 %s" % boss._skill)

	# ── 入场期（`§5-A ⑧`）：召唤物也走入场 ⇒ 不可选中 + 判定层 0
	var entry_bad := ""
	for m in minions:
		var e := m as EnemyBase
		if e.is_targetable() or e.hurtbox.collision_layer != 0:
			entry_bad = "is_targetable=%s ｜ hurtbox.layer=%d" % [e.is_targetable(), e.hurtbox.collision_layer]
			break
	_check("⭐[段2] 召唤物也走入场弧：入场期不可选中且判定层为 0（`§5-A ⑧`）",
		entry_bad.is_empty(), entry_bad)

	# ── 落点几何：**逐只**验严格不等式（`Design/24` 点7 / `§5-A ⑦`）
	var wall := 64.0                     # = `game.gd` 的 `const WALL`（规格锚：`Design/24` 点7）
	var bad: Array[String] = []
	for m in minions:
		var p: Vector2 = (m as Node2D).global_position
		if p.x <= wall or p.x >= main.arena_size.x - wall \
				or p.y <= wall or p.y >= main.arena_size.y - wall:
			bad.append(str(p))
	_check("⭐[段2] 6 只**逐只**都落在房内（**严格**不等式 `WALL < x < arena.x - WALL`）",
		bad.is_empty(),
		"越界=%s ｜ arena=%s ｜ WALL=%.0f" % [str(bad), str(main.arena_size), wall])
	var close: Array[String] = []
	for i in minions.size():
		for j in range(i + 1, minions.size()):
			var a: Vector2 = (minions[i] as Node2D).global_position
			var b: Vector2 = (minions[j] as Node2D).global_position
			if a.distance_to(b) < 24.0:
				close.append("%d-%d(%.1f)" % [i, j, a.distance_to(b)])
	_check("⭐[段2] 6 个固定方位槽互不重合（两两间距 ≥ 24 px）", close.is_empty(),
		"过近=%s" % str(close))

	# ── 场上已有召唤物 ⇒ 召唤被「场上 == 0」这条**结构性**规则挡住（不是靠 CD）
	boss._cd_summon = 0.0
	_check("⭐[段2] 场上还有召唤物 ⇒ `summon` 不再可选（`§2-C`：条件是场上 == 0）",
		boss._available_skill(150.0) != &"summon", "实得 %s" % boss._available_skill(150.0))
	boss._cd_charge = 0.0
	_check("⭐[段2] 同一时刻 d=40 ⇒ 退到 `charge`（`§5-A ⑥` 的同一条规则）",
		boss._available_skill(40.0) == &"charge", "实得 %s" % boss._available_skill(40.0))

	# ── 零产出（`§2-C ③` + `§5-A ⑰`）：打死一只召唤物，走**真实死亡链**
	#    `health.take_damage()` → `health.died` → `EnemyBase._on_died()` → `died.emit()` → `_on_enemy_died()`
	var kills_before: int = main.run_kills
	var gold_before: int = main.run_gold
	var mats_before: int = main.run_materials
	var mat_spec_before: int = LootLibrary.material_count_for_kills(kills_before)
	var alive_before: int = main.enemies_alive
	var drops_before: int = main.get_tree().get_nodes_in_group(ItemPickup.GROUP).size()
	var victim := minions[0] as EnemyBase
	victim.health.take_damage(99999, victim.global_position)
	await _wait(2)
	_check("⭐[段2] 召唤物被打死 ⇒ `enemies_alive` 对称 −1（7 → 6）",
		main.enemies_alive == alive_before - 1,
		"前 %d ⇒ 后 %d" % [alive_before, main.enemies_alive])
	_check("⛔[段2] 召唤物**不计击杀**：`run_kills` 一点没涨（`§2-C ③`）",
		main.run_kills == kills_before, "前 %d ⇒ 后 %d" % [kills_before, main.run_kills])
	_check("⛔[段2] 召唤物**不掉落**：拾取物节点数没变（`_on_enemy_died()` 整段跳过 `drop_loot()`）",
		main.get_tree().get_nodes_in_group(ItemPickup.GROUP).size() == drops_before,
		"前 %d ⇒ 后 %d" % [drops_before,
		main.get_tree().get_nodes_in_group(ItemPickup.GROUP).size()])
	_check("⛔[段2] 材料差分也没被提前：`material_count_for_kills(run_kills)` 逐值不变",
		LootLibrary.material_count_for_kills(main.run_kills) == mat_spec_before,
		"前 %d ⇒ 后 %d" % [mat_spec_before, LootLibrary.material_count_for_kills(main.run_kills)])
	_check("⛔[段2] 金币/材料口袋计数没被这条死亡碰到",
		main.run_gold == gold_before and main.run_materials == mats_before,
		"gold %d→%d ｜ materials %d→%d" % [gold_before, main.run_gold, mats_before, main.run_materials])
	_check("⛔[段2] 召唤物死亡**不参与清空判定**：门没开、`wave_enemies_alive` 没被动过",
		(not main._doors_open) and main.wave_enemies_alive == 0,
		"_doors_open=%s ｜ wave_enemies_alive=%d" % [main._doors_open, main.wave_enemies_alive])


# ──────────────────────────────────────────────── ⑥ 段 2：Boss 死 ⇒ 召唤物整批消失（`04-003 ④`）
func _test_boss_death_clears_minions() -> void:
	print("[task-75 段2 / Boss 死 ⇒ 召唤物整批消失（⚠ 段 4 会把这套口径换成「Boss 死即结算」）]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)

	boss._cd_charge = 0.0
	boss._cd_summon = 0.0
	boss._seen_distance = 100.0
	# 【2026-10-17 半血口径】满血只放 3 个弓箭手 ⇒ 本用例要"6 只一起消失"的完整编成，
	# 先把血量压到 50%（否则 `summoned_alive()` 只有 3，下面的"整批"断言就名不副实）。
	boss.health.current_health = int(boss.health.max_health * 0.5)
	boss._enter_attack()
	boss._tick_attack(SUMMON_STARTUP_SPEC + 0.001)
	await _wait(1)
	_check("前提：Boss 死之前场上**真有** %d 只召唤物（否则下面全是**空断言**）" % MINION_TOTAL_SPEC,
		boss.summoned_alive() == MINION_TOTAL_SPEC, "实得 %d" % boss.summoned_alive())
	_check("前提：`enemies_alive == 7`（Boss + 6）", main.enemies_alive == 7,
		"实得 %d" % main.enemies_alive)
	var kills_before: int = main.run_kills
	# 【段4 迁移】"门不开"要有鉴别力 ⇒ 先记下**死之前**的挡板数，并确认它非 0
	#   （若 Boss 房本来就没有挡板，下面那条"挡板没被释放"就是自我比较 = 空断言）。
	# 【`D-168` 迁移】Boss 房现在**根本没有门**（右墙整面实墙）⇒ 前提改成这个结构事实；
	#   下面那条"挡板没被释放"因此不再是自我比较：它证明的是"整场没有任何门被开出来"。
	var blockers_before := main._blockers.size()
	_check("前提：Boss 房**没有门**（`D-168`：右墙整面实墙 ⇒ 挡板 0 / 门触发器 0）",
		blockers_before == 0 and main._triggers.is_empty(),
		"挡板 %d 个 ｜ 触发器 %d 个" % [blockers_before, main._triggers.size()])

	boss.health.take_damage(999999, boss.global_position)
	await _wait(2)
	_check("⭐[段2] Boss 死 ⇒ 召唤物**整批消失**（`04-003 ④`：不逐个走 `_on_enemy_died()`）",
		main.get_tree().get_nodes_in_group(EnemyBoss.MINION_GROUP).size() == 0,
		"实得 %d 只" % main.get_tree().get_nodes_in_group(EnemyBoss.MINION_GROUP).size())
	_check("⭐[段2] 那 6 只占用的计数被一起带走 ⇒ `enemies_alive == 0`（不是停在 6）",
		main.enemies_alive == 0, "实得 %d" % main.enemies_alive)
	_check("⭐[段2] Boss 房**没有**被铺普通波次（召唤物不是波次编制：`_wave_pending` 没被点亮）",
		(not main._wave_pending) and main.wave_enemies_alive == 0,
		"_wave_pending=%s ｜ wave_enemies_alive=%d" % [main._wave_pending, main.wave_enemies_alive])
	_check("⭐[段2] Boss 自己那只**计入**击杀（`run_kills` 只涨 Boss 那 1；`§2-C ③`）",
		main.run_kills == kills_before + 1,
		"前 %d ⇒ 后 %d" % [kills_before, main.run_kills])
	# 【段4 迁移】段 2 留的那条"临时口径"（"Boss 死 ⇒ 现有链路仍按「房间清空」把门开了"）已按
	#   `04-003 ③` **反转**：Boss 房**不存在"门已开"这个状态** ⇒ `_doors_open` 必须仍为 false、
	#   挡板一个都没被释放、场上没有 `OpenMark`。（完整结算链在 `_test_boss_death_settles()` 里验。）
	var blockers_after := main._blockers.size()
	_check("⭐[段4 迁移] Boss 死 ⇒ **门不开**：`_doors_open == false` + 挡板一个都没被释放（`04-003 ③`）",
		(not main._doors_open) and blockers_after == blockers_before,
		"_doors_open=%s ｜ blockers 前 %d ⇒ 后 %d" % [str(main._doors_open), blockers_before, blockers_after])
	_check("⭐[段4 迁移] 场上**没有** `OpenMark`（门开才会生成的节点；`04-003 ③`）",
		main.find_children("OpenMark", "", true, false).is_empty(),
		"实得 %d 个" % main.find_children("OpenMark", "", true, false).size())
	# 【段4】本用例只验"召唤物整批消失 + 门不开"⇒ 主动**作废**那条 1.2 s 结算链：
	#   `_run_id` 是既有的防重入闸门（`_on_boss_died()` 醒来时会比对它）⇒ 不这么做，
	#   那次结算会在**后面的用例**里突然发生，把 `App.last_run` / `total_runs` 污染掉。
	main._run_id += 1


# ──────────────────────────────────────────────── ⑦ 段 3：`throw_pickup` 数据 + 空手期"不可用"
func _test_throw_data_and_priority() -> void:
	print("[task-75 段3 / throw_pickup 数据 + 选择规则（含空手期「不可用」而不是「CD 中」）]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)                      # 等入场结束（入场期 `_can_attack()` 恒假）

	# ── 数据值（实现常量 vs **独立**规格字面值 ⇒ 两边都在，改常量必红）
	_check("⭐[段3] 丢刀射程常量 == %.0f（`§2-A` S3：距离 > 96 且 ≤ 288）" % THROW_RANGE_SPEC,
		is_equal_approx(EnemyBoss.THROW_RANGE, THROW_RANGE_SPEC), "实得 %.1f" % EnemyBoss.THROW_RANGE)
	_check("⭐[段3] 丢刀前摇常量 == %.2f s（举刀）" % THROW_STARTUP_SPEC,
		is_equal_approx(EnemyBoss.THROW_STARTUP, THROW_STARTUP_SPEC),
		"实得 %.3f" % EnemyBoss.THROW_STARTUP)
	_check("⭐[段3] 丢刀 CD 常量 == %.1f s（⚠ 从**捡回**起算，见 `_test_empty_hand_chase_and_pickup`）"
		% THROW_CD_SPEC,
		is_equal_approx(EnemyBoss.THROW_CD, THROW_CD_SPEC), "实得 %.3f" % EnemyBoss.THROW_CD)
	_check("⭐[段3] 捡刀判定距离常量 == %.0f px（`§2-E`）" % PICKUP_RANGE_SPEC,
		is_equal_approx(EnemyBoss.PICKUP_RANGE, PICKUP_RANGE_SPEC),
		"实得 %.1f" % EnemyBoss.PICKUP_RANGE)
	_check("⭐[段3] 前摇 0.50 **确实**夹在 charge 与 summon 之间（`§2-D`：撞车取最长者的排序不乱）",
		EnemyBoss.THROW_STARTUP > EnemyBoss.CHARGE_STARTUP
			and EnemyBoss.THROW_STARTUP < EnemyBoss.SUMMON_STARTUP,
		"charge=%.2f ｜ throw=%.2f ｜ summon=%.2f" % [
			EnemyBoss.CHARGE_STARTUP, EnemyBoss.THROW_STARTUP, EnemyBoss.SUMMON_STARTUP])
	_check("⭐[段3] 初始状态 = 手上**有刀**（`§2-A` S3 的触发列前提就是 `_blade_state == HELD`）",
		boss._blade_state == EnemyBoss.BLADE_HELD, "实得 %s" % boss._blade_state)

	# ── 优先级（`§2-D` 第 1 条）：d=200 时 summon（192）与 charge（96）都够不着 ⇒ 第二档接住
	boss._cd_charge = 0.0
	boss._cd_summon = 0.0
	boss._cd_throw = 0.0
	_check("⭐[段3] d=200 + 三条都就绪 ⇒ 选中 `throw_pickup`（另外两条射程都够不着）",
		boss._available_skill(200.0) == &"throw_pickup", "实得 %s" % boss._available_skill(200.0))

	# ── 空手期 = 「**不可用**」而不是「CD 中」（`§2-D` 第 3 条）⇒ 状态一变整档消失，⛔ 不靠 CD 表达。
	#    ⚠ 这里**直接写状态**是刻意的：本段要验的正是"状态本身"这条判据（真实掷出-落地链路
	#      在 `_test_empty_hand_chase_and_pickup()` 里走）。
	boss._blade_state = EnemyBoss.BLADE_GROUND
	_check("⭐[段3] 空手期（`ground`）⇒ 同一距离 `throw_pickup` **整档消失**（`§2-D` 第 3 条）",
		boss._available_skill(200.0) == &"", "实得 %s" % boss._available_skill(200.0))
	# ⚠ 隔离 `charge` 必须**把 `summon` 也顶住**（`§2-D` 优先级：d=40 ≤ 192 ⇒ 不顶就永远是 `summon`；
	#    我第一版就漏了这一步 ⇒ 两条断言假红，实得 `summon`）。
	boss._cd_summon = 999.0
	_check("⭐[段3] 空手期**仍可** `charge`（d=40 ≤ 96；`§2-E`：只少丢刀这一条）",
		boss._available_skill(40.0) == &"charge", "实得 %s" % boss._available_skill(40.0))
	boss._cd_summon = 0.0
	_check("⭐[段3] 空手期**仍可** `summon`（d=150 ≤ 192；`§2-E` 明文）",
		boss._available_skill(150.0) == &"summon", "实得 %s" % boss._available_skill(150.0))
	# 三条里只要有**一条**够得着就会返回它 ⇒ 这一步把 summon 也顶住，才真的"一个都选不出来"。
	boss._cd_summon = 999.0
	_check("⛔[段3] 空手期 + d=110 ⇒ `&\"\"`（charge 够不着 + 丢刀不可用 ⇒ ⛔ 不许凑一个够不着的技能）",
		boss._available_skill(110.0) == &"", "实得 %s" % boss._available_skill(110.0))
	boss._cd_summon = 0.0
	boss._blade_state = EnemyBoss.BLADE_HELD


# ──────────────────────────────────────────────── ⑧ 段 3：刀的实体（真实掷出链路 · 命中 · 撞墙）
func _test_blade_flight_damage_and_wall() -> void:
	print("[task-75 段3 / 刀的实体：真实掷出 · 直线 285 · 12×8 · 命中玩家 3 · 撞墙落地]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)
	# 【task-84】先把掩体从物理世界拿掉：掩体布局是随机的 ⇒ 不移除的话，掷刀路径上有没有掩体
	#   取决于**这次跑之前谁消耗了随机数**（单组 vs 全量的差别就在这里）。
	await _clear_pillars_for_physics_isolation()
	# 只留丢刀这一档：另外两条 CD 顶住 ⇒ 掷出之后 Boss 不会再出别的招搅进本用例的读数。
	boss._cd_charge = 999.0
	boss._cd_summon = 999.0
	boss._cd_throw = 0.0

	# ── 走**真实选择链路**（⛔ 不手写 `_skill`）：玩家摆到 200 px ⇒ `_enter_attack()` 应当选丢刀
	player.global_position = boss.global_position + Vector2(200.0, 0.0)
	player.velocity = Vector2.ZERO
	player.stun_left = 0.0
	boss._seen_distance = 200.0
	boss._enter_attack()
	_check("⭐[段3] `_enter_attack()` 在 d=200 选中 `throw_pickup`（走真实选择规则）",
		boss._skill == &"throw_pickup", "实得 %s" % boss._skill)
	_check("⭐[段3] 前摇真的被切到 %.2f s（不是 charge 的 %.2f s）"
		% [THROW_STARTUP_SPEC, CHARGE_STARTUP_SPEC],
		is_equal_approx(boss.attack_startup, THROW_STARTUP_SPEC), "实得 %.3f" % boss.attack_startup)
	_check("⛔[段3] 丢刀**不是近战**：整个过程 Boss 自己的判定框都不激活（`§2-A` S3 明文）",
		not boss.attack_hitbox.is_active(), "is_active=true")

	boss._tick_attack(THROW_STARTUP_SPEC * 0.5)
	_check("⭐[段3] 前摇没走完 ⇒ 手上还有刀、场上没有刀实体（`§2-A` S3：前摇期可打断）",
		boss._blade_state == EnemyBoss.BLADE_HELD
			and main.get_tree().get_nodes_in_group(BossBlade.GROUP).is_empty(),
		"_blade_state=%s ｜ 场上刀=%d" % [boss._blade_state,
			main.get_tree().get_nodes_in_group(BossBlade.GROUP).size()])

	boss._tick_attack(THROW_STARTUP_SPEC * 0.5 + 0.001)
	# 【task-84】刀一旦出现就**立刻冻结 Boss**（`set_physics_process(false)`）：`§2-E` 规定刀落地后
	#   Boss 必定去捡（≤24 px）并把刀 `queue_free()` ⇒ 不冻结的话，下面"刀还在飞 / 命中玩家 /
	#   落地不消失"的读数会随帧长漂成 `刀=<已释放>`（**那是规格行为，不是产品缺陷**）。
	#   ⚠ 冻的是 Boss 的 `_physics_process`，刀自己的 `_physics_process` 与 `grounded` 信号都不受影响。
	#   轮询"刀出现"而不是死等固定帧数：帧长在全量下会变（这条用例原来就是被这个咬到的）。
	var blade: BossBlade = null
	for attempt in 90:
		await _wait(1)
		var found := main.get_tree().get_nodes_in_group(BossBlade.GROUP)
		if found.size() > 0:
			blade = found[0] as BossBlade
			break
	_check("前提：前摇到点后场上出现了刀实体（task-84：轮询而非死等）", blade != null,
		"实得 %s" % str(blade))
	if blade == null:
		boss.set_physics_process(true)
		return
	boss.set_physics_process(false)
	var blades := main.get_tree().get_nodes_in_group(BossBlade.GROUP)
	_check("⭐[段3] 前摇到点 ⇒ 场上出现**恰好 1 把**刀，且状态切到 `flying`",
		blades.size() == 1 and boss._blade_state == EnemyBoss.BLADE_FLYING,
		"场上=%d ｜ _blade_state=%s" % [blades.size(), boss._blade_state])
	if blades.size() != 1:
		boss.set_physics_process(true)
		return
	_check("⭐[段3] 刀真的在飞（`is_flying()` 且未落地）",
		blade.is_flying() and not blade.is_grounded(),
		"is_flying=%s ｜ is_grounded=%s" % [blade.is_flying(), blade.is_grounded()])
	_check("⛔[段3] 刀**不进** `enemy_projectile` 组（`§2-E`：⛔ 不能被玩家消弹幕消掉）",
		not blade.is_in_group(&"enemy_projectile"), "groups=%s" % str(blade.get_groups()))
	_check("⛔[段3] 刀**不可摧毁**（`§2-E`：没有血条、没有可被打的判定）",
		blade.get_node_or_null("Health") == null and blade.get_node_or_null("Hurtbox") == null,
		"Health=%s ｜ Hurtbox=%s" % [str(blade.get_node_or_null("Health")),
			str(blade.get_node_or_null("Hurtbox"))])

	# ── 【2026-10-17 用户实机反馈】「我说的掷刀是**他手上那把大刀**」
	#    飞出去的必须**读作大刀**：贴图 = `weapon_sword_held.png`、整数 2× ⇒ 80×16。
	var bvis := blade.get_node_or_null("Visual") as Sprite2D
	_check("⭐[用户反馈] 掷出的刀**就是 Boss 手上那把大刀**（贴图 = `weapon_sword_held.png`，不是小匕首）",
		bvis != null and bvis.texture == BossBlade.TEXTURE
		and String(BossBlade.TEXTURE.resource_path).ends_with("weapon_sword_held.png"),
		"texture=%s" % (str(bvis.texture.resource_path) if bvis != null else "<无 Visual>"))
	_check("⭐[用户反馈] 视觉 **80×16**（40×8 整数 2×；⛔ 非整数倍缩放会糊像素）且 **判定仍是 12×8**",
		bvis != null and bvis.scale == BossBlade.VISUAL_SCALE
		and is_equal_approx(bvis.texture.get_width() * bvis.scale.x, 80.0)
		and (blade.get_node("Shape") as CollisionShape2D).shape is RectangleShape2D
		and ((blade.get_node("Shape") as CollisionShape2D).shape as RectangleShape2D).size == BossBlade.HITBOX_SIZE,
		"scale=%s ｜ 视觉宽=%.0f ｜ 判定=%s" % [str(bvis.scale) if bvis != null else "?",
			(bvis.texture.get_width() * bvis.scale.x) if bvis != null else 0.0,
			str((blade.get_node("Shape") as CollisionShape2D).shape)])

	# ── 判定尺寸 12×8（`§2-A` S3 行明文"沿用既有弹丸判定尺寸"）
	var bs := _blade_shape_size(blade)
	_check("⭐[段3] 刀的判定尺寸 == %s（沿用弹丸口径）" % str(BLADE_HITBOX_SPEC),
		bs == BLADE_HITBOX_SPEC, "实得 %s" % str(bs))

	# ── 贴图 = Boss 手上那把大刀（2026-10-17 用户反馈：`weapon_sword_held.png` 40×8，视觉整数 2×）
	var spr := blade.get_node_or_null("Visual") as Sprite2D
	_check("⭐[段3] 刀的贴图 == %s" % BLADE_TEXTURE_PATH_SPEC,
		spr != null and spr.texture != null and spr.texture.resource_path == BLADE_TEXTURE_PATH_SPEC,
		"实得 %s" % (spr.texture.resource_path if spr != null and spr.texture != null else "<null>"))
	_check("⭐[段3] 贴图尺寸 == %s（复用既有素材，⛔ 没有新画一张）" % str(BLADE_TEXTURE_SIZE_SPEC),
		spr != null and spr.texture != null and spr.texture.get_size() == BLADE_TEXTURE_SIZE_SPEC,
		"实得 %s" % str(spr.texture.get_size() if spr != null and spr.texture != null
			else Vector2.ZERO))

	# ── 直线：量 0.1 s 的位移（`global_position += direction * SPEED * delta`）
	var p0: Vector2 = blade.global_position
	blade._physics_process(0.1)
	var moved := blade.global_position.distance_to(p0)
	_check("⭐[段3] 直线速度 == %.0f px/s（0.1 s 实测走了 %.2f px）"
		% [BLADE_SPEED_SPEC, moved],
		is_equal_approx(moved, BLADE_SPEED_SPEC * 0.1), "实得 %.2f px" % moved)
	_check("⭐[段3] 朝向 == 飞行方向（`rotation == direction.angle()`）",
		is_equal_approx(blade.rotation, blade.direction.angle()),
		"rotation=%.4f ｜ angle=%.4f" % [blade.rotation, blade.direction.angle()])

	# ── 命中玩家：走**真实飞行 + `area_entered` 链路**（⛔ 不手调 `receive_hit`）
	var hp_before := player.health.current_health
	var hits_before: int = player.hurtbox.last_hit_count
	var landed_on_player := false
	for attempt in 90:
		await _wait(1)
		if player.hurtbox.last_hit_count > hits_before:
			landed_on_player = true
			break
	_check("⭐[段3] 刀真的命中了玩家（真实飞行 ⇒ `area_entered` ⇒ `apply_damage()`）",
		landed_on_player,
		"hit_count %d → %d ｜ 刀=%s ｜ 玩家=%s" % [hits_before, player.hurtbox.last_hit_count,
			str(blade.global_position) if is_instance_valid(blade) else "<已释放>",
			str(player.global_position)])
	_check("⭐[段3] 命中伤害的**原始值** == %d（`§2-A` S3 行：伤害 3，⛔ 不是杂兵的 2）"
		% BLADE_DAMAGE_SPEC,
		player.hurtbox.last_raw_amount == BLADE_DAMAGE_SPEC,
		"实得 %d" % player.hurtbox.last_raw_amount)
	_check("⭐[段3] 伤害类型 == `MELEE`（⇒ 走 `apply_damage()` 的减伤口径、结构上不可被消）",
		player.hurtbox.last_damage_kind == DamageKind.Kind.MELEE,
		"实得 %d" % player.hurtbox.last_damage_kind)
	_check("⭐[段3] 玩家真的掉了血", player.health.current_health < hp_before,
		"%.1f → %.1f" % [hp_before, player.health.current_health])
	_check("⭐[段3] 命中玩家后刀**随即落地**且**不消失**（`§2-E`：刀留在地上等 Boss 走回来捡）",
		is_instance_valid(blade) and blade.is_grounded(),
		"valid=%s ｜ is_grounded=%s" % [is_instance_valid(blade),
			(blade.is_grounded() if is_instance_valid(blade) else false)])
	_check("⭐[段3] 刀落地 ⇒ Boss 进空手期（`ground`）",
		boss._blade_state == EnemyBoss.BLADE_GROUND, "实得 %s" % boss._blade_state)

	# ── 打到墙/掩体 ⇒ 直接落地（`§2-E`）。用一把**独立**的刀从房间中心朝 +x 飞出去，必先撞右墙。
	var wall_blade := BossBlade.new()
	main.entities.add_child(wall_blade)
	wall_blade.launch(Vector2.RIGHT, main.arena_size * 0.5)
	await _wait(2)
	_check("前提：撞墙实验用的刀已入树且在飞",
		wall_blade.is_inside_tree() and wall_blade.is_flying(),
		"inside_tree=%s ｜ is_flying=%s" % [wall_blade.is_inside_tree(), wall_blade.is_flying()])
	var hit_wall := false
	for attempt in 240:
		await _wait(1)
		if not is_instance_valid(wall_blade) or wall_blade.is_grounded():
			hit_wall = true
			break
	_check("⭐[段3] 刀打到墙/掩体 ⇒ **直接落地**（`§2-E`）",
		hit_wall and is_instance_valid(wall_blade) and wall_blade.is_grounded(),
		"grounded=%s ｜ 刀=%s ｜ arena=%s" % [
			(is_instance_valid(wall_blade) and wall_blade.is_grounded()),
			(str(wall_blade.global_position) if is_instance_valid(wall_blade) else "<已释放>"),
			str(main.arena_size)])
	if is_instance_valid(wall_blade):
		wall_blade.queue_free()
	# 【task-84】恢复 Boss 的物理（本用例开头顶住了它的 `_physics_process`）⇒ ⛔ 不把冻结状态
	#   泄给后面的用例。
	boss.set_physics_process(true)


# ──────────────────────────────────────────────── ⑨ 段 3：空手期（优先捡刀 · 不停下打玩家 · CD 从捡回起算）
func _test_empty_hand_chase_and_pickup() -> void:
	print("[task-75 段3 / 空手期：优先捡刀（⛔ 不停下打玩家）· ≤24 px 拾回 · ⚠ CD 从捡回起算]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)
	# 【task-84】掩体布局是随机的（单组/全量不同房间）⇒ 先移除，让"刀飞多远才落地"变成确定量。
	await _clear_pillars_for_physics_isolation()
	boss._cd_charge = 999.0
	boss._cd_summon = 999.0
	boss._cd_throw = 0.0

	# ── 真实掷出：玩家摆到 200 px ⇒ 掷刀；掷出后立刻把玩家移到 Boss **背后**（避开刀的直线）
	player.global_position = boss.global_position + Vector2(200.0, 0.0)
	player.velocity = Vector2.ZERO
	boss._seen_distance = 200.0
	boss._enter_attack()
	_check("前提：本次真的选中了 `throw_pickup`", boss._skill == &"throw_pickup",
		"实得 %s" % boss._skill)
	boss._tick_attack(THROW_STARTUP_SPEC + 0.001)
	player.global_position = boss.global_position + Vector2(-40.0, 0.0)
	await _wait(1)
	var blades := main.get_tree().get_nodes_in_group(BossBlade.GROUP)
	_check("前提：场上真有 1 把刀在飞（否则下面全是**空断言**）", blades.size() == 1,
		"实得 %d 把" % blades.size())
	if blades.size() != 1:
		return
	var blade := blades[0] as BossBlade

	# ── ⭐ 先**确定性地**把这条技能推完（⛔ 不依赖"刀飞多远才撞墙"这种会随出生点漂的量）：
	#    技能收招的那一刻就是错误实现（"掷出起算"）会落 CD 的时刻。
	#    ⚠ 这一步是本用例对 `§2-E` "CD 从捡回起算"的**唯一有鉴别力**的判据：
	#      若把 CD 写在 `_on_skill_finished()` 里（掷出起算），这一条必红；写在 `_pick_up_blade()` 里才绿。
	boss._tick_attack(0.6)                # 0.501 + 0.6 > 前摇 0.50 + 判定 0.12 + 后摇 0.40 = 1.02 ⇒ 收招
	_check("前提：这条技能已经收招（`_skill` 已清空）", boss._skill == &"",
		"实得 %s" % boss._skill)
	_check("⭐[段3] ⚠ 技能已收招、刀还在飞 ⇒ 丢刀 CD **仍然为 0**（`§2-E`：从**捡回**起算，⛔ 不是掷出起算）",
		boss._cd_throw <= 0.0, "实得 %.3f（若 > 0 就是\"掷出起算\"的错误实现）" % boss._cd_throw)

	# ── 等它撞墙落地（`§2-E`：打掩体/墙 ⇒ 直接落地）
	var grounded := false
	for attempt in 300:
		await _wait(1)
		if not is_instance_valid(blade):
			break
		if blade.is_grounded():
			grounded = true
			break
	_check("⭐[段3] 刀撞墙落地（真实飞行链路，⛔ 不手调 `land()`）", grounded,
		"刀=%s" % (str(blade.global_position) if is_instance_valid(blade) else "<已释放>"))
	_check("⭐[段3] 刀落地 ⇒ `_blade_state` 切到 `ground`（= 空手期）",
		boss._blade_state == EnemyBoss.BLADE_GROUND, "实得 %s" % boss._blade_state)
	# ── 【`D-173`】空手期贴图：刀已经离手 ⇒ 手上**真的**空了（`empty/` 图层），⛔ 不是"刀没了但手里还有一把"
	_check("⭐[D-173] 空手期动作层被强制成 `empty`（`dir_action_override`）",
		boss.dir_action_override == &"empty", "实得 %s" % boss.dir_action_override)
	var empty_sheet: Texture2D = boss.dir_sheet_for(boss.variant_id, &"south", &"empty")
	_check("⭐[D-173] `empty/` 图层真实存在（缺图会回退旧图层 ⇒ 手上仍有刀）",
		empty_sheet != null, "实得 %s" % str(empty_sheet))
	if empty_sheet != null:
		_check("⭐[D-173] 空手帧是 96×96 单帧（与 Boss 身高同尺寸）",
			empty_sheet.get_size() == Vector2(96, 96), "实得 %s" % str(empty_sheet.get_size()))
		_check("⭐[D-173] 当前帧表键真的是 `empty` 层（`_dir_sheet_key`）",
			boss._dir_sheet_key.begins_with("%s|empty|" % boss.variant_id),
			"实得 %s" % boss._dir_sheet_key)
	_check("⭐[段3] ⚠ 此刻丢刀 CD **还没起算**（`§2-E`：从捡回起算，⛔ 不是掷出起算）",
		boss._cd_throw <= 0.0, "实得 %.3f" % boss._cd_throw)

	# ── 空手期的移动意图：**朝刀**、⛔ **不朝玩家**、⛔ **不出手**
	#    刻意把 `charge` 的 CD 归零（d=40 ⇒ 常规状态机下这一帧就该冲撞）⇒ 才能暴露"是否停下打玩家"。
	boss._cd_charge = 0.0
	_check("前提：Boss 处于 `CHASE`（否则 `_tick_chase()` 根本不会被调用 ⇒ 下面全是空断言）",
		boss.state == EnemyBase.State.CHASE, "实得 %d" % boss.state)
	var attacked := 0
	var sampled := 0
	var d_blade0 := 0.0
	var d_player0 := 0.0
	var d_blade1 := 0.0
	var d_player1 := 0.0
	for i in 40:
		await _wait(1)
		if not is_instance_valid(blade):
			break
		# 【task-84】只统计**空手期仍在**的那些帧：刀一旦被捡回（`_blade_state` 变 `HELD`、刀被
		# `queue_free()`），Boss 就恢复"追玩家"的正常状态机 —— 那是 `§2-E` 规定的**正常行为**，
		# 不该被算进"空手期是否朝玩家走"。
		if boss._blade_state != EnemyBoss.BLADE_GROUND:
			break
		var to_blade := blade.global_position - boss.global_position
		var to_player := player.global_position - boss.global_position
		if sampled == 0:
			d_blade0 = to_blade.length()
			d_player0 = to_player.length()
		sampled += 1
		d_blade1 = to_blade.length()
		d_player1 = to_player.length()
		if boss.state == EnemyBase.State.ATTACK:
			attacked += 1
	# 【task-84】判据从"逐帧 `velocity` 的朝向"改成"**位移**（距离变化）"：
	#   逐帧 `velocity` 会被两件与"意图"无关的事污染 —— ① `move_and_slide()` 写回的是**滑动后**速度；
	#   ② 帧序（刀的 `_physics_process` 排在 Boss **之后** ⇒ 刀落地那一帧 Boss 用的还是上一帧
	#   "追玩家"的意图，而 `_blade_state` 已经变 `GROUND`）。这两条在单组 / 全量下表现不同 ——
	#   这正是本用例"单组绿、全量红"的第二个根因（组长冻结实测那条 `朝玩家的帧 4/40`）。
	#   位移判据与帧序、滑动都无关：真的朝刀走 ⇒ 与刀距离必缩短；真的朝玩家走 ⇒ 与玩家距离必缩短。
	_check("前提：空手期真的被观测到了足够帧数（否则下面三条是**空断言**）", sampled >= 20,
		"sampled=%d/40" % sampled)
	_check("⛔[段3] 空手期**不会停下打玩家**（采样帧里 ATTACK 帧数 == 0；`§2-E` 明文）",
		attacked == 0, "ATTACK 帧 %d/%d" % [attacked, sampled])
	_check("⭐[段3] 空手期**真的在朝刀走**（与刀距离缩短 ≥ 10 px；`_tick_chase()` 覆写生效）",
		d_blade1 <= d_blade0 - 10.0,
		"与刀距离 %.1f → %.1f（采样 %d 帧）" % [d_blade0, d_blade1, sampled])
	_check("⛔[段3] 空手期**没有朝玩家走**（玩家就在 40 px 处、`charge` 已就绪也一样）：与玩家距离没缩短",
		d_player1 >= d_player0 - 1.0, "与玩家距离 %.1f → %.1f" % [d_player0, d_player1])

	# ── ≤ 24 px ⇒ 拾回：`HELD` + 刀节点消失 + **CD 从这里起算**
	var cd_before_pickup: float = boss._cd_throw
	blade.global_position = boss.global_position + Vector2(20.0, 0.0)
	await _wait(3)
	_check("⭐[段3] 与刀 ≤ %.0f px ⇒ `_blade_state` 回到 `HELD`（恢复完整技能表）" % PICKUP_RANGE_SPEC,
		boss._blade_state == EnemyBoss.BLADE_HELD, "实得 %s" % boss._blade_state)
	_check("⭐[D-173] 刀捡回手上 ⇒ 动作层强制被清掉（`dir_action_override` 回空串）",
		boss.dir_action_override == &"", "实得 %s" % boss.dir_action_override)
	_check("⭐[段3] 拾回 ⇒ 刀节点从场上消失（`§2-E`：\"刀节点消失\"）",
		main.get_tree().get_nodes_in_group(BossBlade.GROUP).size() == 0,
		"场上刀=%d" % main.get_tree().get_nodes_in_group(BossBlade.GROUP).size())
	_check("⭐[段3] ⚠ 拾回那一刻 CD 才落账：== %.1f（拾回前是 %.3f）"
		% [THROW_CD_SPEC, cd_before_pickup],
		boss._cd_throw > THROW_CD_SPEC - 0.2 and boss._cd_throw <= THROW_CD_SPEC,
		"实得 %.3f" % boss._cd_throw)
	_check("⭐[段3] CD 真的在挡：CD 中就绪距离（200）此时**不可选丢刀**",
		boss._available_skill(200.0) == &"", "实得 %s" % boss._available_skill(200.0))
	# ── "恢复完整技能表" = 空手期那条"不可用"**解除**（⛔ 不是永久禁用）：把 CD 归零后同距离又可丢
	boss._cd_throw = 0.0
	_check("⭐[段3] 刀回到手上 + CD 归零 ⇒ 同一距离**又能**丢（⛔ 空手期不是永久禁用）",
		boss._available_skill(200.0) == &"throw_pickup",
		"实得 %s" % boss._available_skill(200.0))


# ──────────────────────────────────────────────── ⑩ 段 4：强度档2（阈值 · 一次性 · 三条 CD ×0.7）
## 【`§2-F`】血量 `<= 50%` ⇒ **一次性** `enraged`；三条 CD 换成 0.84 / 7.0 / 5.6；红一帧 + 震屏接线。
func _test_enrage_threshold_and_cds() -> void:
	print("[task-75 段4 / 强度档2：阈值 <=50%% 一次性 + CD ×0.7（0.84/7.0/5.6）+ 红一帧 + 震屏接线]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)                       # 等入场结束（入场期不评估技能）
	var hp_player_before := _make_player_invulnerable()
	# 本用例只验"血量阈值 + 后段口径" ⇒ 先把三条 CD 全顶住，并等它把**手上正在打的招**收完：
	#   ⛔ 否则在飞的技能会自己染色（`_tick_attack()` 里 `set_tint`），把后面"红一帧 / 不残留"
	#   这类**表现**断言染成假红。
	boss._cd_charge = 999.0
	boss._cd_summon = 999.0
	boss._cd_throw = 999.0
	var guard_idle := 0
	while boss.state == EnemyBase.State.ATTACK and guard_idle < 150:
		guard_idle += 1
		await _wait(1)

	# ── 数据：实现常量 vs **独立**规格字面值（⛔ 不读实现）
	_check("⭐[段4] 触发阈值 == %.2f（`§2-F`：`current_health <= max_health * 0.5`）" % ENRAGE_THRESHOLD_SPEC,
		is_equal_approx(EnemyBoss.ENRAGE_THRESHOLD, ENRAGE_THRESHOLD_SPEC),
		"实得 %.3f" % EnemyBoss.ENRAGE_THRESHOLD)
	_check("⭐[段4] 后段三条 CD == %.2f / %.1f / %.1f（`§2-F`：前段 1.2 / 10.0 / 8.0 各 ×0.7）"
		% [ENRAGE_CHARGE_CD_SPEC, ENRAGE_SUMMON_CD_SPEC, ENRAGE_THROW_CD_SPEC],
		is_equal_approx(EnemyBoss.ENRAGE_CHARGE_CD, ENRAGE_CHARGE_CD_SPEC)
		and is_equal_approx(EnemyBoss.ENRAGE_SUMMON_CD, ENRAGE_SUMMON_CD_SPEC)
		and is_equal_approx(EnemyBoss.ENRAGE_THROW_CD, ENRAGE_THROW_CD_SPEC),
		"实得 %.3f / %.3f / %.3f" % [EnemyBoss.ENRAGE_CHARGE_CD, EnemyBoss.ENRAGE_SUMMON_CD,
			EnemyBoss.ENRAGE_THROW_CD])
	_check("⭐[段4] 二连间隔 == %.2f s（`§2-F`：第一段结算后立刻接第二段）" % DOUBLE_GAP_SPEC,
		is_equal_approx(EnemyBoss.DOUBLE_CHARGE_GAP, DOUBLE_GAP_SPEC),
		"实得 %.3f" % EnemyBoss.DOUBLE_CHARGE_GAP)
	_check("⭐[段4] 后段表现色确实是**红**（`§2-F`：全身染红一帧）：实得 %s" % str(EnemyBoss.ENRAGE_TINT),
		EnemyBoss.ENRAGE_TINT.r > 0.9 and EnemyBoss.ENRAGE_TINT.g < 0.5 and EnemyBoss.ENRAGE_TINT.b < 0.5)

	# ── 前段口径（还没进后段）
	var hp_max := float(boss.health.max_health)
	_check("前提：满血（%.0f）且**还没**进后段" % hp_max,
		is_equal_approx(boss.health.current_health, hp_max) and not boss.is_enraged(),
		"hp=%.1f ｜ enraged=%s" % [boss.health.current_health, str(boss.is_enraged())])
	_check("⭐[段4] 前段三个 CD 读口 == %.1f / %.1f / %.1f（后段 ×0.7 此时**不该**生效）"
		% [CHARGE_CD_SPEC, SUMMON_CD_SPEC, THROW_CD_SPEC],
		is_equal_approx(boss.charge_cd(), CHARGE_CD_SPEC)
		and is_equal_approx(boss.summon_cd(), SUMMON_CD_SPEC)
		and is_equal_approx(boss.throw_cd(), THROW_CD_SPEC),
		"实得 %.3f / %.3f / %.3f" % [boss.charge_cd(), boss.summon_cd(), boss.throw_cd()])
	_check("⭐[段4] `enrage_started` **已接线**（震屏靠 `_spawn_boss()` 里那条 connect；"
		+ "⛔ 没接线就只剩玩法、没有表现，而纯玩法断言照样全绿）",
		not boss.enrage_started.get_connections().is_empty())

	# ── 阈值**上侧**：比 50% 高 0.5 点 ⇒ ⛔ 不许进后段（这条是"`<=` 而不是 `<`"的鉴别力）
	var half := hp_max * ENRAGE_THRESHOLD_SPEC
	boss.health.current_health = half + 0.5
	await _wait(3)
	_check("⭐[段4] 血量 %.1f 仍在 50%%（%.1f）**以上** ⇒ **仍未**进后段（边界是 `<=`）"
		% [boss.health.current_health, half],
		not boss.is_enraged(), "enraged=%s" % str(boss.is_enraged()))

	# ── 真的由**伤害链路**跌破阈值（⛔ 不是直接把 `_enraged` 写 true）+ **一次性**
	#    ⚠"红一帧"的**瞬时**那一帧在 60Hz 下无法从测试稳定采样（帧内时序 + 受击白闪 tween 会覆盖）
	#      ⇒ 改在 `enrage_started` 回调里**当场**读 `body.modulate`：`_check_enrage()` 的顺序是
	#      `set_tint(红)` → `emit()` ⇒ 回调里读到的就是那一刻的颜色（确定性，不靠轮询）。
	var fired := [0]
	var tints: Array[Color] = []
	boss.enrage_started.connect(func() -> void:
		fired[0] += 1
		tints.append(boss.body.modulate))
	var drop := int(ceilf(boss.health.current_health - half)) + 1
	boss.health.take_damage(drop)
	await _wait(3)
	_check("⭐[段4] 真实 `take_damage()` 把血量打到 %.1f（< 阈值 %.1f）⇒ **进入后段**"
		% [boss.health.current_health, half],
		boss.is_enraged(), "enraged=%s ｜ hp=%.1f" % [str(boss.is_enraged()), boss.health.current_health])
	_check("⭐[段4] 进入后段那一下**发了一次** `enrage_started`（震屏的触发源）", fired[0] == 1,
		"实得 %d 次" % fired[0])
	_check("⭐[段4] 触发那一刻**全身染红**（在信号回调里当场采样 `body.modulate`）",
		tints.size() == 1 and tints[0] == EnemyBoss.ENRAGE_TINT,
		"实得 %s（期望 %s）" % [str(tints), str(EnemyBoss.ENRAGE_TINT)])
	_check("⭐[段4] 后段三条 CD 读口**当帧**换成 %.2f / %.1f / %.1f"
		% [ENRAGE_CHARGE_CD_SPEC, ENRAGE_SUMMON_CD_SPEC, ENRAGE_THROW_CD_SPEC],
		is_equal_approx(boss.charge_cd(), ENRAGE_CHARGE_CD_SPEC)
		and is_equal_approx(boss.summon_cd(), ENRAGE_SUMMON_CD_SPEC)
		and is_equal_approx(boss.throw_cd(), ENRAGE_THROW_CD_SPEC),
		"实得 %.3f / %.3f / %.3f" % [boss.charge_cd(), boss.summon_cd(), boss.throw_cd()])
	# ── **一次性**：继续掉血 ⇒ ⛔ 不许第二次（否则震屏反复来 + 状态被反复重置）
	boss.health.current_health = 1.0
	await _wait(3)
	_check("⭐[段4] 继续掉血（→ 1.0）⇒ **不再**触发第二次（`§2-F` 明文「一次性」）", fired[0] == 1,
		"实得 %d 次" % fired[0])
	# ── 红**不残留**：三条 CD 已在用例开头顶住 ⇒ 期间不会有技能染色，等受击白闪 tween 走完即可
	await _wait(20)
	_check("⭐[段4] 红只染有限帧 ⇒ 之后自动复位成白（`§2-F`：⛔ 不是常驻状态；期间无技能染色）",
		boss.body.modulate == Color.WHITE, "实得 %s" % str(boss.body.modulate))

	_restore_player_health(hp_player_before)


# ──────────────────────────────────────────────── ⑪ 段 4：后段 `charge` **二连** + 两段共享 CD
## 【`§2-F`】第一段结算 ⇒ 0.35 s 后**第二段**（同前摇 / 同判定 / 伤害仍 3 / ⛔ 不重新过滤距离）；
## **两段共享 CD** ⇒ 第二段结束才把 `_cd_charge` 落成后段值 0.84。
func _test_double_charge() -> void:
	print("[task-75 段4 / 冲撞二连：0.35 s 接第二段 + 两段共享 CD + ⛔ 不重新过滤距离]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)
	var hp_player_before := _make_player_invulnerable()
	# 本用例只验 Boss 侧 ⇒ 把玩家挪到突进够不着的地方（两段合计前冲约 54 px，160 px 有富余）
	player.global_position = boss.global_position + Vector2(160.0, 0.0)
	await _wait(2)
	# 先把三条 CD 顶住 + 等它收掉正在打的招 + 清掉可能已经掷出去的刀（`§2-E`：地上的刀会改变
	# `_tick_chase()` 的走向）⇒ 后面每一步都是**我们**触发的。
	boss._cd_charge = 999.0
	boss._cd_summon = 999.0
	boss._cd_throw = 999.0
	var guard_idle := 0
	while boss.state == EnemyBase.State.ATTACK and guard_idle < 150:
		guard_idle += 1
		await _wait(1)
	for b in main.get_tree().get_nodes_in_group(BossBlade.GROUP):
		(b as Node).queue_free()
	await _wait(2)

	# ── 布置：直接进后段（"怎么进后段"归 ⑩ 验，这里只验"进去之后的行为"）
	boss.health.current_health = float(boss.health.max_health) * ENRAGE_THRESHOLD_SPEC - 1.0
	await _wait(3)
	_check("前提：已进入后段（`is_enraged()`）", boss.is_enraged(),
		"hp=%.1f ｜ enraged=%s" % [boss.health.current_health, str(boss.is_enraged())])
	# `§2-D` 优先级：不顶住另外两条，`_available_skill()` 会先返回 `summon` / `throw_pickup`
	boss._cd_charge = 0.0
	boss._cd_summon = 999.0
	boss._cd_throw = 999.0
	boss._seen_distance = 60.0
	boss._enter_attack()
	_check("前提：第一段选中 `charge`、前摇 == %.2f s（后段⛔ 不改前摇）" % CHARGE_STARTUP_SPEC,
		boss._skill == &"charge" and is_equal_approx(boss.attack_startup, CHARGE_STARTUP_SPEC),
		"skill=%s startup=%.3f" % [boss._skill, boss.attack_startup])

	# ── 第一段跑到收招（真实物理帧；`_tick_attack()` 收尾会清空 `_skill`）
	var guard := 0
	while boss._skill != &"" and guard < 150:
		guard += 1
		await _wait(1)
	_check("前提：第一段已收招（`_skill` 清空）", boss._skill == &"",
		"实得 %s（%d 帧）" % [boss._skill, guard])
	# ⭐ **共享 CD 的唯一鉴别点**：第一段结算后 ⛔ 不许把 `_cd_charge` 落账
	#   （落了的话第二段会被自己的 CD 挡住 ⇒ 二连根本不成立）
	_check("⭐[段4] 第一段结算 ⇒ `_cd_charge` **仍为 0** 且挂起了二连（共享 CD ⇒ 第二段结束才落账）",
		is_zero_approx(boss._cd_charge) and boss._pending_double,
		"_cd_charge=%.3f ｜ pending=%s" % [boss._cd_charge, str(boss._pending_double)])
	_check("⭐[段4] 二连间隔 == %.2f s（挂起那一刻读 `_double_timer`）" % DOUBLE_GAP_SPEC,
		boss._double_timer > DOUBLE_GAP_SPEC - 0.1 and boss._double_timer <= DOUBLE_GAP_SPEC,
		"实得 %.3f" % boss._double_timer)

	# ── ⛔ **不重新过滤距离**：故意把缓存距离改成"任何招都够不着"（500 > 288），
	#    并把 `summon` 放开 ⇒ 第二段若**仍**是 `charge`，只可能是强制路径，⛔ 不是选择规则。
	boss._seen_distance = 500.0
	boss._cd_summon = 0.0
	guard = 0
	while boss._skill == &"" and guard < 60:
		guard += 1
		await _wait(1)
	_check("⭐[段4] 0.35 s 后**第二段真的来了**（距离被改成 500 + `summon` 已就绪 ⇒ 只有强制路径能解释）",
		boss._skill == &"charge" and boss._second_charge,
		"skill=%s second=%s（%d 帧）" % [boss._skill, str(boss._second_charge), guard])
	if boss._skill == &"charge":
		_check("⭐[段4] 第二段同前摇 %.2f s / 同判定 r%.0f / **伤害仍 %d**（⛔ 不翻倍、⛔ 不加无敌帧）"
			% [CHARGE_STARTUP_SPEC, ATTACK_CIRCLE_RADIUS_SPEC, CHARGE_DAMAGE_SPEC],
			is_equal_approx(boss.attack_startup, CHARGE_STARTUP_SPEC)
			and is_equal_approx(_boss_attack_radius(boss), ATTACK_CIRCLE_RADIUS_SPEC)
			and boss.attack_hitbox.damage == CHARGE_DAMAGE_SPEC,
			"startup=%.3f r=%.1f dmg=%d" % [boss.attack_startup, _boss_attack_radius(boss),
				boss.attack_hitbox.damage])
	# 把另外两条顶回去（否则第二段一结束就会放召唤，干扰下面的 CD 读数）
	boss._cd_summon = 999.0
	boss._cd_throw = 999.0
	guard = 0
	while boss._skill != &"" and guard < 150:
		guard += 1
		await _wait(1)
	_check("⭐[段4] 第二段结算 ⇒ `_cd_charge` 落到**后段**值 %.2f（前段是 %.1f ⇒ 这条是 ×0.7 的落账）"
		% [ENRAGE_CHARGE_CD_SPEC, CHARGE_CD_SPEC],
		boss._cd_charge > ENRAGE_CHARGE_CD_SPEC - 0.25 and boss._cd_charge <= ENRAGE_CHARGE_CD_SPEC,
		"实得 %.3f" % boss._cd_charge)
	_check("⭐[段4] 二连**只有两段**：结算后 `_pending_double` / `_second_charge` 都归 false"
		+ "（否则会无限连 ⇒ CD 形同虚设）",
		(not boss._pending_double) and (not boss._second_charge),
		"pending=%s second=%s" % [str(boss._pending_double), str(boss._second_charge)])

	_restore_player_health(hp_player_before)


# ──────────────────────────────────────────────── ⑫ 段 4 / `task-72`：Boss 死 ⇒ 门不开 + 召唤物消失 + 1.2 s 自动结算
## 【`04-003 §1/§4`】Boss 死 ⇒ ⛔ 不开门（`_doors_open` 保持 false / 挡板不释放 / 无 `OpenMark`）
## + 召唤物整批消失 ⇒ **1.2 s 后**走与玩家死亡**同一条** `_finish_run(true)` ⇒ `SCREEN_SETTLEMENT`。
func _test_boss_death_settles() -> void:
	print("[task-75 段4 / task-72：Boss 死 ⇒ 门不开 + 召唤物整批消失 + 1.2 s 后自动结算（won=true）]")
	var boss := _build_boss_room()
	if boss == null:
		return
	await _wait(90)
	var hp_player_before := _make_player_invulnerable()
	# 先等它收掉正在打的招（⛔ 免得"我手动 `_enter_attack()` 选 summon"与在飞的招叠在一起）
	boss._cd_throw = 999.0
	var guard_idle := 0
	while boss.state == EnemyBase.State.ATTACK and guard_idle < 150:
		guard_idle += 1
		await _wait(1)

	# ── 先让场上**真有**召唤物（否则"整批消失"是空断言）
	boss._cd_charge = 0.0
	boss._cd_summon = 0.0
	boss._cd_throw = 999.0
	boss._seen_distance = 100.0
	# 【2026-10-17 半血口径】要 6 只 ⇒ 先把血量压到 50%（满血现在只放 3 个弓箭手）
	boss.health.current_health = int(boss.health.max_health * 0.5)
	boss._enter_attack()
	_check("前提：Boss 选了 `summon`（`§2-D` 优先级最高）", boss._skill == &"summon",
		"实得 %s" % boss._skill)
	boss._tick_attack(SUMMON_STARTUP_SPEC + 0.01)
	await _wait(2)
	_check("前提：Boss 死之前场上**真有** %d 只召唤物" % MINION_TOTAL_SPEC,
		boss.summoned_alive() == MINION_TOTAL_SPEC, "实得 %d" % boss.summoned_alive())

	var runs_before: int = App.save.total_runs
	var blockers_before := main._blockers.size()
	App.last_goto = ""
	App.last_run = {}
	# 【`D-195` 2026-10-18】Boss 死默认续到下一大关、只有最后一关才结算 ⇒ 本用例验的是**结算链**，
	# 把局号钉到最后一关（续关本身由 `g11::_test_stage_advance()` 专测）。
	# ⚠ `rooms_now` 必须在钉完之后取：`rooms_reached()` 是**跨大关累计**（第 1 关 9 + 本房 8 = 17）。
	main.run_stage = Levels.MAX_STAGE
	main.current_level = Levels.for_stage(Levels.MAX_STAGE)
	var rooms_now := main.rooms_reached()
	_check("前提：Boss 房**没有门**（`D-168`：右墙整面实墙 ⇒ 挡板 0 / 门触发器 0）",
		blockers_before == 0 and main._triggers.is_empty(),
		"挡板 %d 个 ｜ 触发器 %d 个" % [blockers_before, main._triggers.size()])

	boss.health.take_damage(999999, boss.global_position)
	await _wait(2)
	var kills_now: int = main.run_kills
	# ── 死的那一瞬间（1.2 s 结算之前）
	_check("⭐[段4] Boss 死 ⇒ 召唤物**整批消失**（`04-003 ④`）",
		main.get_tree().get_nodes_in_group(EnemyBoss.MINION_GROUP).size() == 0,
		"实得 %d 只" % main.get_tree().get_nodes_in_group(EnemyBoss.MINION_GROUP).size())
	_check("⭐[段4] **门不开**：`_doors_open == false` + 挡板一个都没释放（`04-003 ③`）",
		(not main._doors_open) and main._blockers.size() == blockers_before,
		"_doors_open=%s ｜ blockers 前 %d ⇒ 后 %d" % [str(main._doors_open), blockers_before,
			main._blockers.size()])
	_check("⭐[段4] 场上**没有** `OpenMark`（门开才会生成的节点；`04-003 ③`）",
		main.find_children("OpenMark", "", true, false).is_empty(),
		"实得 %d 个" % main.find_children("OpenMark", "", true, false).size())
	_check("⭐[段4] 结算**还没**发生（`04-003 ②`：1.2 s 延迟未到）", App.last_goto == "",
		"last_goto=%s" % App.last_goto)
	# ── 1.2 s 之后（≈73 物理帧 ⇒ 留到 90）
	await _wait(88)
	# 【`D-250`】Boss 必掉战利品 ⇒ 停在"等按 F"：先验传送门，再走同一个 F 入口
	_check("⭐[`D-250`] 1.2 s 后 ⇒ 地上有战利品，**不自动结算**、生成传送门等按 F",
		main.boss_advance_pending() and main.boss_portal != null,
		"pending=%s portal=%s" % [str(main.boss_advance_pending()), str(main.boss_portal != null)])
	_boss_advance_via_portal()
	await _wait(3)
	_check("⭐⭐[段4] 按 F 走传送门 ⇒ 结算（`App.goto_settlement()`；⛔ 不是用例手动调 `_finish_run()`）",
		App.last_goto == App.SCREEN_SETTLEMENT, "last_goto=%s" % App.last_goto)
	_check("⭐[段4] `total_runs` +1（走真实 `record_run()` 落档）",
		App.save.total_runs == runs_before + 1, "%d → %d" % [runs_before, App.save.total_runs])
	_check("⭐[段4] `last_run[\"won\"] == true`（⛔ 玩家死亡那条链是 false）",
		bool(App.last_run.get("won", false)), "last_run=%s" % str(App.last_run))
	_check("⭐[段4] 结算内容 = 本局实况：`rooms` == %d / `kills` == %d（⛔ 召唤物不计击杀）"
		% [rooms_now, kills_now],
		int(App.last_run.get("rooms", -1)) == rooms_now and int(App.last_run.get("kills", -1)) == kills_now,
		"last_run=%s ｜ 实况 rooms=%d kills=%d" % [str(App.last_run), rooms_now, kills_now])

	# ── 收尾：把 `App` 的痕迹还原（别的组也读它）；本用例的 Boss 死链已自然走完 ⇒ 无需作废挂起链
	App.last_run = {}
	App.last_goto = ""
	App.save.total_runs = runs_before
	_restore_player_health(hp_player_before)
	# 【`D-195`】局号还原（`_start_run()` 也会复位，这里保留它原来的收尾动作）
	main.run_stage = 1
	main.current_level = Level1.legacy_def().clone()
	main._start_run()
	await _wait(4)


# ──────────────────────────────────────────────── ⑬ task-89：染色必须落在**可见**的那一层
## 【task-89 · 产品缺陷】`enemy_base.gd::set_tint()` / `_flash()` 原来只写 `body.modulate`，
## 而 `_update_dir_layer()` 在有方向表时把 `Body` 藏起来（`:883-884 body.visible = false`）、
## 屏幕上真正在画的是运行时新建的 `_dir_sprite` ⇒ 二阶段狂暴变红 / 受击白闪 / 预警染色
## **在真实画面里全都看不见**（交付图 `deliver_boss_enraged.png` 就是这么暴露的：
## 断言的 `body.modulate` 过了，画面里 Boss 却没红）。
## 本用例钉两件事：① 染色真的到**可见层**；② 白闪 tween 把**两层都**还原
##（⛔ 方向层不许永远停在染色态）。
## ⚠ 既有断言（读 `body.modulate` 的那几条：⑩ 的 `:1032/1041/1058`）⛔ 一个字不改、必须仍绿
##   ⇒ 这里只**另加**"方向层"判据，验的是"两层都被染"而不是"改用方向层"。
func _test_tint_reaches_visible_dir_layer() -> void:
	print("[task-89 / 染色落在可见层：Body 隐藏时 DirSprite 也要变色 + 白闪要还原两层]")
	var boss := _build_boss_room()
	if boss == null:
		return
	# 方向层是 `_update_dir_layer()` 在 `_physics_process` 里建的 ⇒ 等几帧
	await _wait(4)
	var dir: Sprite2D = boss._dir_sprite
	_check("前提（task-89）：方向层已建好、**且它就是屏幕上那一层**"
		+ "（`_dir_sprite.visible == true` 且 `body.visible == false`）—— 否则本用例无鉴别力",
		dir != null and dir.visible and not boss.body.visible,
		"dir 存在=%s ｜ dir.visible=%s ｜ body.visible=%s" % [str(dir != null),
			str(dir != null and dir.visible), str(boss.body.visible)])
	if dir == null:
		return
	# 隔离：停物理 + 顶住三条 CD ⇒ 期间没有任何技能/受击会自己 `set_tint()` 来抢读数
	boss.set_physics_process(false)
	boss._cd_charge = 999.0
	boss._cd_summon = 999.0
	boss._cd_throw = 999.0

	var tint := EnemyBoss.ENRAGE_TINT
	boss.set_tint(tint)
	_check("⭐[task-89] `set_tint()` 染到**可见的方向层**（`_dir_sprite.modulate` == 狂暴红）",
		dir.modulate == tint, "实得 %s（期望 %s）" % [str(dir.modulate), str(tint)])
	_check("[task-89] 隐藏的 `Body` **同时也被染**（⛔ 不是「改成只染方向层」；"
		+ "既有 `body.modulate` 断言靠这条继续成立）",
		boss.body.modulate == tint, "实得 %s" % str(boss.body.modulate))

	var flash := Color(1.0, 0.55, 0.2, 1.0)
	boss._flash(flash)
	_check("⭐[task-89] `_flash()` 当帧染到**两层**（方向层 %s ｜ body %s）"
		% [str(dir.modulate), str(boss.body.modulate)],
		dir.modulate == flash and boss.body.modulate == flash)
	# 白闪 tween = 0.18 s（≈11 物理帧）⇒ 等 20 帧再读（⛔ 不许留残余）
	await _wait(20)
	_check("⭐[task-89] 白闪走完 ⇒ **两层都**回白（方向层不许永远停在染色态）",
		dir.modulate == Color.WHITE and boss.body.modulate == Color.WHITE,
		"方向层=%s ｜ body=%s" % [str(dir.modulate), str(boss.body.modulate)])

	boss.set_tint(Color.WHITE)
	boss.set_physics_process(true)
	# ── 真实链路同一件事：狂暴那一刻走 `enemy_boss.gd::_check_enrage()` ⇒ `set_tint(红)`。
	#    仍用"信号回调当场采样"（与 ⑩ 同手法），这次采样的对象是**可见层**。
	#    先等可能的收招走完（`_tick_attack()` 判定帧会 `set_tint(HIT_WHITE * 2.6)` 抢色）
	var guard := 0
	while boss.state == EnemyBase.State.ATTACK and guard < 90:
		guard += 1
		await _wait(1)
	var dir_tints: Array[Color] = []
	boss.enrage_started.connect(func() -> void:
		dir_tints.append(dir.modulate))
	await _wait(2)
	boss.health.current_health = boss.health.max_health * 0.4
	await _wait(3)
	_check("⭐[task-89] 走**真实狂暴链路**（`_check_enrage()`）时，可见层当场也是红的",
		dir_tints.size() == 1 and dir_tints[0] == EnemyBoss.ENRAGE_TINT,
		"采样 %s（期望 1 次 %s）" % [str(dir_tints), str(EnemyBoss.ENRAGE_TINT)])
	boss.set_tint(Color.WHITE)


# ──────────────────────────────────────────────── 脚手架
## 起一个**真实**的 Boss 房并返回那只 Boss（不自己 `instantiate()` —— 那样就绕过了 `_spawn_boss()`，
## 而本组要验的正是"`_spawn_boss()` 里的接线真的生效"）。

## 【`D-250`】Boss 死且地上还有战利品时不再自动转场 ⇒ 用例按 F 走传送门（真实 `_use_interactable()` 入口）。
func _boss_advance_via_portal() -> void:
	if main.boss_advance_pending() and main.boss_portal != null:
		main._use_interactable(main.boss_portal)

func _build_boss_room() -> EnemyBase:
	# 【`D-195` 2026-10-18】Boss 死不再一律结算（会先续到下一大关）⇒ 每条用例都从**确定的第 1 关**
	# 出发；顺带作废上一条用例可能挂着的 1.2 s 链（`_run_id` 是既有防重入闸门 —— 不这么做，
	# 那次"续关"会在本用例中途重建房间，把断言全带偏）。
	main._run_id += 1
	main.run_stage = 1
	main.current_level = Level1.legacy_def().clone()
	# 【`D-215`】关卡数据换了，Boss **类型**也得一起钉回第 1 关 —— 否则会继承别的组留下的
	# `boss_type_id`（`D-207` 后它从常量变成运行时变量），本用例就拿到沙漠死神：既没有
	# `_cd_charge` 会抛 SCRIPT ERROR，脚本类型也不是 `EnemyBoss`。
	main.boss_type_id = main.BOSS_TYPE_ID
	var lv := main.current_level
	main.room_index = lv.boss_room_index
	main.arena_size = lv.arena_size
	main._build_room()
	var bosses: Array[EnemyBase] = []
	for e in entities.get_children():
		if e is EnemyBase and (e as EnemyBase).is_boss_type():
			bosses.append(e as EnemyBase)
	_check("前提：Boss 房（序号 %d）刷出**恰好 1 只** Boss" % lv.boss_room_index,
		bosses.size() == 1, "找到 %d 只 ｜ entities=%d" % [bosses.size(), entities.get_child_count()])
	if bosses.size() != 1:
		return null
	return bosses[0]

## Boss 外壳的**原始**血量上限：另实例化一份、不经 `_spawn_boss()`（⛔ 不用"把 Boss 血量自己除 12"当基线）。
## ⚠ **不能读 `fresh.health`** —— `health` 是 `@onready` 解析的，实例**没进树**时它还是 `null`
## （我第一版就这么写：`Invalid access to property or key 'max_health' on a base object of type 'Nil'`
##  ⇒ 基线恒 0 ⇒ 断言的"实得 72.0"其实是**假红**）。直接读场景里的 `Health` 子节点即可。
func _boss_scene_base_hp(_boss: EnemyBase) -> float:
	var scene: PackedScene = main.enemy_scene_for_type(main.BOSS_TYPE_ID)
	if scene == null:
		return 0.0
	var fresh := scene.instantiate()
	var h := fresh.get_node_or_null("Health") as Health
	var hp := float(h.max_health) if h != null else 0.0
	fresh.free()
	return hp

func _boss_attack_radius(boss: EnemyBase) -> float:
	var hb := (boss as EnemyMelee).attack_hitbox
	if hb == null:
		return -1.0
	for c in hb.get_children():
		var cs := c as CollisionShape2D
		if cs != null and cs.shape is CircleShape2D:
			return (cs.shape as CircleShape2D).radius
	return -1.0

## 读刀**实际生效的**矩形判定尺寸（`§2-A` S3："命中判定沿用既有弹丸判定尺寸 12×8"）。
## ⚠ 从 `CollisionShape2D.shape` 读，⛔ 不读脚本常量 —— 否则"脚本里写了 12×8 但形状没设"照样绿。
func _blade_shape_size(blade: BossBlade) -> Vector2:
	for c in blade.get_children():
		var cs := c as CollisionShape2D
		if cs != null and cs.shape is RectangleShape2D:
			return (cs.shape as RectangleShape2D).size
	return Vector2.ZERO

## 【task-84 隔离脚手架】把房间里的**掩体**从物理世界拿掉。
## 为什么必须这么做：掩体是 `game.gd::_build_pillars()` 里 `rng.randi_range(...)` **随机**生成的 ⇒
## **单组跑**与**全量跑**的 RNG 状态不同（前面 g01~g12 消耗了随机数）⇒ 同一段用例在两种跑法下
## 面对的是**不同房间**：全量下掷刀路径上可能正好立着一根掩体 ⇒ 刀**当帧**落地（0.00 px）⇒
## 紧接着被 Boss 按 `§2-E` 优先捡走（≤24 px）`queue_free()` ⇒ 后面"刀还在飞 / 命中玩家 / 朝刀走"
## 的读数全被带偏（组长冻结实测：单组 177/0、全量 8 红，红行里就有 `刀=<已释放>`）。
## 掩体 = `World/Walls` 下位置等于 `main._pillar_solids` 矩形中心的那些 `Solid` StaticBody2D
## （`game.gd::_add_solid()`：`body.position = rect.position + rect.size * 0.5`）。
## ⚠ **`D-189` 起要用 `_pillar_solids` 而不是 `_pillar_rects`**：森林主题的掩体碰撞体
##   是按**装饰图实心区**建的（帐篷 96×96 画得比碰撞箱大、木桩 32×48 画得比碰撞箱小），
##   两者的中心不再重合 ⇒ 按 `_pillar_rects` 找会一块也删不掉（前置断言红）。（`_pillar_rects` 仍是**渲染**口径，别拿它找物理体。）
## ⚠ 只给**飞行链路**的用例用；掩体自身的玩法（召唤落点避让掩体）由 ⑤ 覆盖，⛔ 不被本函数影响。
func _clear_pillars_for_physics_isolation() -> void:
	var centers: Array[Vector2] = []
	for r in main._pillar_solids:
		centers.append(r.position + r.size * 0.5)
	var removed := 0
	for c in main.walls.get_children():
		var body := c as StaticBody2D
		if body == null:
			continue
		for p in centers:
			if body.position.distance_to(p) < 0.5:
				body.queue_free()
				removed += 1
				break
	main.pillars.clear()
	main._pillar_rects.clear()
	main._pillar_solids.clear()
	_check("前提（task-84 隔离）：掩体已从物理世界移除（%d 块 / 声明 %d 块）"
		% [removed, centers.size()], removed == centers.size(),
		"removed=%d ｜ centers=%d ｜ walls 子节点=%d" % [removed, centers.size(), main.walls.get_child_count()])
	await _wait(2)

## 把玩家临时做成"打不死"：段 4 的三段只验 **Boss 侧**，而玩家一旦被打死，
## `_on_player_died()` 会在 1.2 s 后调 `_finish_run(false)` 结算 ⇒ 反过来污染 `App`
## （`last_run` / `total_runs` / 跳转）与**后面的用例**。返回原来的上限，供用例收尾还原。
func _make_player_invulnerable() -> float:
	var before := float(player.health.max_health)
	player.health.max_health = 9999.0
	player.health.current_health = 9999.0
	return before

func _restore_player_health(before: float) -> void:
	if before <= 0.0:
		return
	player.health.max_health = before
	player.health.reset()
