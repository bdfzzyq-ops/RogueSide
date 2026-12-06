## 【`D-235`】法师角色：法力 / 闪电主动技能 / 法力强化被动 / 近战攻速惩罚。
##
## 用户 2026-10-23 口径：
##   · 初始血量 4；有法力条，初始 100，随等级提升；
##   · 特质：近战武器攻速 -75%；
##   · 主动（升级前）：闪电劈最近敌人，击杀回 50% 法力；
##     主动（升级后）：同上 + 击杀时主动技能冷却清零；
##   · 被动（升级前）：用**非法术**远程武器时，法力强化射击速度 +10% / 换弹 +20%，
##     射击窗口内每秒耗 20 点法力（窗口含前摇后摇，⛔ 不是"每次开火"）；
##     被动（升级后）：+20% / +30% / 10 点每秒。
##
## 单独跑：& 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' \
##            res://tests/auto_test.tscn -- --group=g24_mage
extends TestBase

const GROUP_ID := &"g24_mage"


func run_all() -> void:
	await _test_data_layer()
	await _test_mana_and_multipliers()
	await _test_lightning_skill()
	await _test_tier_two()
	await _test_wooden_staff_behavior()  # 【D-248】木制法杖：法力代价 + 三发 + 弱追踪
	await _test_lightning_fx()  # 【D-314】雷击特效贴图
	# 收尾：换回游侠 + 开新局，别把法师的蓝条留给后面的组
	main.player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)


func _test_data_layer() -> void:
	print("[D-235 ① 法师数据层]")
	var ids := CharacterData.all_ids()
	_check("① 角色表里有法师", ids.has("mage"), str(ids))
	var m := CharacterData.create("mage")
	_check("① 初始血量 4（用户口径）", m.max_health == 4, "hp=%d" % m.max_health)
	_check("① 有法力条，初始上限 100", m.has_mana and is_equal_approx(m.max_mana, 100.0),
		"has_mana=%s max=%d" % [str(m.has_mana), int(m.max_mana)])
	_check("① 主动技能 = 闪电（不是冲刺）", m.active_skill == "lightning", m.active_skill)
	_check("① 近战攻速 -75% ⇒ 倍率 0.25", is_equal_approx(m.melee_fire_rate_mult, 0.25),
		"%.2f" % m.melee_fire_rate_mult)
	_check("① 被动（升级前）= 射速 +5% / 换弹 +10% / 20 点每秒（`D-244`）",
		is_equal_approx(m.mana_boost_fire, 0.05) and is_equal_approx(m.mana_boost_reload, 0.10)
			and is_equal_approx(m.mana_drain_per_sec, 20.0))
	_check("① 升级后系数：射速 ×2 / 换弹 ×2 / 耗蓝 ×0.5（⇒ +10% / +20% / 10 点）",
		is_equal_approx(CharacterData.MANA_T2_FIRE_MULT, 2.0)
			and is_equal_approx(CharacterData.MANA_T2_RELOAD_MULT, 2.0)
			and is_equal_approx(CharacterData.MANA_T2_DRAIN_MULT, 0.5)
			and is_equal_approx(CharacterData.MANA_REGEN_BONUS_T1, 0.15)
			and is_equal_approx(CharacterData.MANA_REGEN_BONUS_T2, 0.25))
	# 【`D-248`】法师开局 = 木制法杖（三发弱追踪 + 每发 5 点法力）
	_check("① 开局武器 = 木制法杖（法术武器，不触发被动）", m.base_weapon_id == "wooden_staff",
		m.base_weapon_id)
	var ws := WeaponLibrary.create("wooden_staff")
	_check("① 木制法杖：法术武器 / 三发 / 每发耗 5 法力 / 不换弹",
		ws != null and ws.type_tag == "magic" and ws.is_magic
			and ws.bullets_per_shot == 3 and ws.mana_cost == 5
			and ws.magazine_size == 0 and ws.reload_time == 0.0
			and ws.homing_turn > 0.0 and ws.homing_range > 0.0,
		"" if ws == null else "shots=%d mana=%d homing=%.2f/%.0f" % [ws.bullets_per_shot, ws.mana_cost, ws.homing_turn, ws.homing_range])
	_check("① 特性文案里有法力与近战惩罚（Record D9：选人界面要显示限制）",
		String("\n".join(m.trait_lines())).contains("法力")
			and String("\n".join(m.trait_lines())).contains("近战攻速"))

	var w := WeaponLibrary.create("staff")
	_check("① 法杖的 type_tag 是 magic（被动只认非法术武器）", w != null and w.type_tag == "magic",
		"" if w == null else w.type_tag)


func _test_mana_and_multipliers() -> void:
	print("[D-235 ② 法力运行时 + 武器倍率]")
	var p := player
	p.set_character(CharacterData.create("mage"))
	main._start_run()
	await _wait(3)

	var cap := p.max_mana_for_level()
	_check("② 开新局满蓝（= max_mana_for_level）", is_equal_approx(p.mana, cap),
		"mana=%.1f cap=%.1f" % [p.mana, cap])
	_check("② mana_ratio() = 1.0", is_equal_approx(p.mana_ratio(), 1.0), "%.2f" % p.mana_ratio())

	# 近战武器：0.25 ⇒ 冷却 ×4
	p.weapons.equip(0, WeaponLibrary.create("sword"))
	await _wait(2)
	_check("② 近战 ⇒ trait_melee_rate_mult 生效 0.25",
		is_equal_approx(p.weapons.trait_melee_rate_mult, 0.25),
		"%.2f" % p.weapons.trait_melee_rate_mult)
	var sword_cd: float = p.weapons._cooldown_for(WeaponLibrary.create("sword"))
	var sword_base: float = WeaponLibrary.create("sword").fire_interval
	_check("② 近战冷却变成 4 倍（-75% 攻速）", sword_cd >= sword_base * 3.9,
		"%.3f vs %.3f" % [sword_cd, sword_base])

	# 非法术远程武器：法力强化 +5% 射速 / +10% 换弹（`D-244`）
	p.weapons.equip(0, WeaponLibrary.create("pistol"))
	await _wait(2)
	_check("② 非法术远程 ⇒ 法力强化射速 ×1.05",
		is_equal_approx(p.weapons.mana_fire_mult, 1.05), "%.2f" % p.weapons.mana_fire_mult)
	_check("② 非法术远程 ⇒ 法力强化换弹 ×1.10",
		is_equal_approx(p.weapons.mana_reload_mult, 1.10), "%.2f" % p.weapons.mana_reload_mult)

	# 法术武器：不吃被动
	p.weapons.equip(0, WeaponLibrary.create("staff"))
	await _wait(2)
	_check("② 法术武器（法杖）⇒ 法力强化倍率回 1.0",
		is_equal_approx(p.weapons.mana_fire_mult, 1.0)
			and is_equal_approx(p.weapons.mana_reload_mult, 1.0),
		"%.2f/%.2f" % [p.weapons.mana_fire_mult, p.weapons.mana_reload_mult])

	# 【`D-244`】法术武器回蓝加成：升前 +15%
	var rate_gun_t1 := p.mana_regen_rate()
	_check("② 升前：拿法杖回蓝 ×1.15",
		is_equal_approx(rate_gun_t1, p.character.mana_regen_per_sec * 1.15),
		"%.3f" % rate_gun_t1)

	# 射击窗口内按秒扣蓝（含前摇后摇）
	p.weapons.equip(0, WeaponLibrary.create("pistol"))
	await _wait(2)
	p.mana = p.max_mana_for_level()
	var before: float = p.mana
	# 直接顶一个"正在开火"的动画计时器 ⇒ 窗口开启（用户要求含前摇后摇，不许单点省蓝）
	p.set("_fire_anim_timer", 0.6)
	for i in 30:
		await _wait(1)
	var drained: float = before - p.mana
	_check("② 射击窗口内每秒扣 20 点（约 0.5s ⇒ 约 10 点）", drained > 4.0 and drained < 16.0,
		"扣了 %.1f" % drained)

	# 停火后延迟回蓝
	p.set("_fire_anim_timer", 0.0)
	var low: float = p.mana
	for i in 120:
		await _wait(1)
	_check("② 停火后法力回升（延迟 %.1fs 后按 %.0f/秒）" % [
		p.character.mana_regen_delay, p.character.mana_regen_per_sec], p.mana > low,
		"%.1f → %.1f" % [low, p.mana])


func _test_lightning_skill() -> void:
	print("[D-235 ③ 闪电主动技能]")
	var p := player
	p.set_character(CharacterData.create("mage"))
	main._start_run()
	await _wait(3)

	var e := _spawn_enemy(preload("res://scenes/enemy_melee.tscn"), p.global_position + Vector2(120.0, 0.0))
	await _wait(3)
	var hp0: float = e.health.current_health
	p.set("_lightning_cd", 0.0)
	var cast_ok: bool = p.use_active_skill()
	await _wait(2)
	_check("③ 按主动技能 ⇒ 闪电真的劈到最近敌人",
		# 单发 8 点打 6 血的小兵是溢出 ⇒ 血量夹到 0，别拿负数比
		cast_ok and e.health.current_health <= maxf(0.0, hp0 - float(LightningSkill.DAMAGE)),
		"ok=%s %.0f → %.0f" % [str(cast_ok), hp0, e.health.current_health])
	_check("③ 施放后进入冷却", p.get("_lightning_cd") > 0.0, "%.2f" % float(p.get("_lightning_cd")))
	_check("③ 冷却中再按不生效", not p.use_active_skill())
	# 【`D-238`】用户口径：升级前 CD 8s、升级后 6s，每次消耗 25 法力
	# ⚠ 断言里已经过了几帧 ⇒ 冷却掉了一点，给下界留余量（上界仍是 8.0）
	var cd8: float = float(p.get("_lightning_cd"))
	_check("③ 升级前 CD = 8s", cd8 > 7.5 and cd8 <= 8.0,
		"%.2f" % float(p.get("_lightning_cd")))
	# ⚠ GDScript 没有反斜杠续行 ⇒ 用括号包住整个条件
	var spent: bool = (p.mana <= p.max_mana_for_level() - 25.0 + 2.0)
	_check("③ 施放消耗 25 法力", spent,
		"mana=%.1f / %.1f" % [p.mana, p.max_mana_for_level()])

	# 击杀 ⇒ 回 50% 法力（升级前：冷却不清零）
	# ⚠ 上一只已经被劈死了（状态 DEAD ⇒ is_targetable() 为假），⛔ 不能原地改血量"复活"，
	#   那会让闪电找不到目标、返回 false。另起一只残血怪。
	if is_instance_valid(e):
		e.queue_free()
	await _wait(2)
	var e2 := _spawn_enemy(preload("res://scenes/enemy_melee.tscn"), p.global_position + Vector2(110.0, 0.0))
	await _wait(3)
	e2.health.current_health = 1.0
	# 【`D-238`】施放要 25 法力 ⇒ 先给够，否则放不出来（回蓝断言仍按 50% 上限算）
	p.mana = PlayerController.LIGHTNING_MANA_COST
	p.set("_lightning_cd", 0.0)
	var cap: float = p.max_mana_for_level()
	var kill_ok: bool = p.use_active_skill()
	await _wait(3)
	# ⚠ 回蓝之后还在自然回蓝（6/秒 ⇒ 3 帧 ≈ 0.3），所以给上界留 2.0 的余量
	_check("③ 击杀 ⇒ 回 50% 法力", kill_ok and p.mana >= cap * 0.5 - 0.01 and p.mana <= cap * 0.5 + 2.0,
		"kill=%s mana=%.1f / %.1f" % [str(kill_ok), p.mana, cap])
	_check("③ 升级前：击杀**不**清冷却", p.get("_lightning_cd") > 0.0,
		"%.2f" % float(p.get("_lightning_cd")))

	if is_instance_valid(e2):
		e2.queue_free()
	main._start_run()
	await _wait(2)


func _test_tier_two() -> void:
	print("[D-235 ④ 被动升级后（第二档）]")
	var s := App.save_data()
	var prev := int(s.character_levels.get("mage", 1))
	s.character_levels["mage"] = MetaProgress.MAX_LEVEL
	var p := player
	p.set_character(CharacterData.create("mage"))
	main._start_run()
	await _wait(3)

	_check("④ 局外等级满 ⇒ 被动第二档", p.mana_passive_tier_now() == 2,
		"tier=%d" % p.mana_passive_tier_now())
	p.weapons.equip(0, WeaponLibrary.create("pistol"))
	await _wait(2)
	_check("④ 第二档：射速 ×1.10（`D-244`）", is_equal_approx(p.weapons.mana_fire_mult, 1.10),
		"%.2f" % p.weapons.mana_fire_mult)
	_check("④ 第二档：换弹 ×1.20（`D-244`）", is_equal_approx(p.weapons.mana_reload_mult, 1.20),
		"%.2f" % p.weapons.mana_reload_mult)
	_check("④ 第二档：耗蓝 10 点每秒（升前 20）",
		is_equal_approx(float(p.mana_boost_values()["drain"]), 10.0),
		"%.1f" % float(p.mana_boost_values()["drain"]))

	# 第二档击杀 ⇒ 冷却一起清零
	var e := _spawn_enemy(preload("res://scenes/enemy_melee.tscn"), p.global_position + Vector2(110.0, 0.0))
	await _wait(3)
	e.health.current_health = 1.0
	p.mana = p.max_mana_for_level()
	p.set("_lightning_cd", 0.0)
	p.use_active_skill()
	await _wait(3)
	_check("④ 第二档 CD = 6s（升级前 8s）", p.lightning_cd_total() == 6.0,
		"%.2f" % p.lightning_cd_total())
	_check("④ 第二档：击杀时主动技能冷却清零", is_zero_approx(float(p.get("_lightning_cd"))),
		"%.2f" % float(p.get("_lightning_cd")))
	if is_instance_valid(e):
		e.queue_free()

	# 【`D-243`】法杖回蓝：拿法杖（magic）比拿枪快 —— 大致档写了「利用法杖加快法力恢复速度」就得有实现兜着
	p.weapons.equip(0, WeaponLibrary.create("pistol"))
	await _wait(2)
	var rate_gun := p.mana_regen_rate()
	p.weapons.equip(0, WeaponLibrary.create("staff"))
	await _wait(2)
	var rate_staff := p.mana_regen_rate()
	_check("⑤ 第二档：拿法杖回蓝 ×1.25（`D-244`）",
		rate_staff > rate_gun and is_equal_approx(rate_staff, rate_gun * 1.25),
		"gun=%.2f staff=%.2f" % [rate_gun, rate_staff])
	_check("⑤ 第二档：回蓝加成常量 = 0.25",
		is_equal_approx(p.mana_regen_bonus(), 0.25), "%.2f" % p.mana_regen_bonus())

	# 还原
	s.character_levels["mage"] = prev
	main._start_run()
	await _wait(2)


## 【`D-248`】木制法杖：每次开火扣 5 法力、三发弱追踪、蓝不够就不开火。
## 【`D-314`】雷击必须有**专属特效贴图**（用户 2026-10-25：法师的雷击没有特效贴图）。
## 断言只钉「贴图真的接进去了」，不钉像素：贴图细节属于美术可调项。
func _test_lightning_fx() -> void:
	print("[D-314 雷击特效贴图]")
	# 【`D-314b`】贴图坐标是全局的 ⇒ 节点必须 top_level，否则整条雷被玩家坐标再叠加一次、画到屏幕外
	var lsrc := FileAccess.get_file_as_string("res://scripts/components/lightning_skill.gd")
	_check("① 【`D-314b`】雷击节点 `top_level = true`（全局坐标绘制，⛔ 别去掉）",
		lsrc.contains("top_level = true"), "源码里没有 top_level")
	# 【`D-314b`】用户 2026-10-25：雷击"无视距离太超模" ⇒ 加最大半径（220）
	_check("① 【`D-314b`】雷击射程封顶 220（不再半屏秒人）",
		LightningSkill.RANGE <= 240.0 and LightningSkill.RANGE >= 120.0,
		"RANGE=%.0f" % LightningSkill.RANGE)
	var bolt: Texture2D = LightningSkill.BOLT_TEX
	var impact: Texture2D = LightningSkill.IMPACT_TEX
	_check("① 【`D-314`】主干贴图已接入（32×64 竖直主干）",
		bolt != null and String(bolt.resource_path).ends_with("fx_lightning_bolt.png")
		and bolt.get_size() == Vector2(32.0, 64.0),
		"tex=%s" % ("" if bolt == null else "%s %s" % [String(bolt.resource_path), str(bolt.get_size())]))
	_check("① 【`D-314`】落点爆点贴图已接入（32×32）",
		impact != null and String(impact.resource_path).ends_with("fx_lightning_impact.png")
		and impact.get_size() == Vector2(32.0, 32.0),
		"tex=%s" % ("" if impact == null else String(impact.resource_path)))
	var src := FileAccess.get_file_as_string("res://scripts/components/lightning_skill.gd")
	_check("② 【`D-314`】绘制里真的用了贴图（不是只有常量）",
		src.contains("draw_texture(BOLT_TEX") and src.contains("draw_texture_rect(IMPACT_TEX"),
		"len=%d" % src.length())
	_check("② 【`D-314`】贴图按 a→b 方向旋转 + 按长度拉伸",
		src.contains("delta.angle() - PI * 0.5") and src.contains("length / BOLT_TEX_H"),
		"len=%d" % src.length())
	# 真放一次：命中敌人后应可见
	# 必须切成法师：`_lightning.visible` 只在「当前角色是闪电系」时为真（`player.gd::_sync_lightning`）
	main.player.set_character(CharacterData.create("mage"))
	main._start_run()
	await _wait(2)
	var p := main.player
	var e := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"), p.global_position + Vector2(60.0, 0.0), &"warrior_yellow")
	await _wait(2)
	var ok := p.use_active_skill()
	await _wait(2)
	# `_lightning` 是私有节点（player.gd:476），测试用 `get()` 读，⛔ 不要为测试加公开字段
	var lnode: Node2D = p.get("_lightning") as Node2D
	_check("③ 施放成功且雷击可见", ok and lnode != null and lnode.visible, "ok=%s lnode=%s" % [str(ok), str(lnode)])
	e.queue_free()
	await _wait(2)
	main._start_run()
	await _wait(2)

func _test_wooden_staff_behavior() -> void:
	print("[D-248 木制法杖：法力代价 / 三发 / 弱追踪]")
	var p := main.player
	p.set_character(CharacterData.create("mage"))
	main._start_run()
	await _wait(3)
	var w := WeaponLibrary.create("wooden_staff")
	p.weapons.equip(0, w)
	p.weapons.current_slot = 0
	await _wait(2)

	# ① 扣费函数：够就扣、不够就一分不扣
	p.mana = 100.0
	_check("① 法力 100 ⇒ 扣 5 后余 95", p._spend_attack_mana(5) and is_equal_approx(p.mana, 95.0),
		"mana=%.1f" % p.mana)
	p.mana = 3.0
	_check("① 法力 3 < 5 ⇒ 返回 false 且不扣", not p._spend_attack_mana(5) and is_equal_approx(p.mana, 3.0),
		"mana=%.1f" % p.mana)

	# ② 真开火：够蓝 ⇒ 一次三发；不够蓝 ⇒ 一发都不出
	var scene: PackedScene = load("res://scenes/bullet.tscn")
	p.mana = 100.0
	var before := _bullet_count()
	p.weapons._fire_gun(w, p.global_position, Vector2.RIGHT, false)
	await _wait(2)
	var after := _bullet_count()
	_check("② 一次开火生成 3 发（三连法球）", after - before == 3, "before=%d after=%d" % [before, after])
	_check("② 开火扣了 5 点法力", p.mana <= 95.1, "mana=%.1f" % p.mana)

	p.mana = 1.0
	var before2 := _bullet_count()
	p.weapons._fire_gun(w, p.global_position, Vector2.RIGHT, false)
	await _wait(2)
	_check("② 法力不足 ⇒ 一发都不生成（门禁生效）", _bullet_count() == before2,
		"before=%d after=%d" % [before2, _bullet_count()])

	# ③ 弱追踪：目标在正上方，朝右飞的法球应当被掰向上
	_clear_enemies()
	for c in main.bullets.get_children():
		c.queue_free()
	await _wait(2)
	var e := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"),
		p.global_position + Vector2(0.0, -110.0), &"warrior_yellow")
	e.health.reset()
	await _wait(2)
	var b := BulletSpawner.spawn(main.bullets, scene, w, p.global_position, Vector2.RIGHT, false)
	if b != null:
		# 【`D-302`】追踪要等 0.5s；把弹速压慢，免得还没开始追就撞墙自毁
		b.speed = 120.0
		# 【`D-314`】法杖现在还有加速度（`D-306`，520 px/s²）⇒ 不关掉的话 0.67s 后已加速到 ~470，
		# 飞行距离翻几倍撞墙自毁，`b` 被释放后断言读到 0（曾经因此假红过一次）
		b.bullet_accel = 0.0
	_check("③ 法球带着追踪参数出生", b != null and b.homing_turn > 0.0 and b.homing_range > 0.0,
		"" if b == null else "turn=%.2f range=%.0f" % [b.homing_turn, b.homing_range])
	# 【`D-302`】木制法杖加了 `homing_delay = 0.5`：近距离先看清是三颗，再开始追
	await _wait(10)
	var early_y := 0.0
	if b != null and is_instance_valid(b):
		early_y = b.direction.y
	_check("③ 【`D-302`】起飞 0.17s 内**还没开始追踪**（各飞各的，看清颗数）",
		absf(early_y) < 0.02, "dir.y=%.3f" % early_y)
	await _wait(30)
	var dir_y := 0.0
	if b != null and is_instance_valid(b):
		dir_y = b.direction.y
	_check("③ 过了 `homing_delay` 后方向被掰向目标（direction.y < 0）", dir_y < -0.02,
		"dir.y=%.3f" % dir_y)

	_clear_enemies()
	for c in main.bullets.get_children():
		if is_instance_valid(c):
			c.queue_free()
	p.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)


func _bullet_count() -> int:
	var n := 0
	for c in main.bullets.get_children():
		if c is Bullet and is_instance_valid(c):
			n += 1
	return n
