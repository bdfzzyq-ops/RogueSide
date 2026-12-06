extends TestBase

## ============================================================================
## `D-206` 局外成长（角色 1~4 级固定加成）—— `Design/02` 02-015 / A4
## ============================================================================
## 用户 2026-10-19 给定值：
##   游侠 1 血+2 / 2 攻速+5% / 3 移速+2.5% / 4 暴击+5%
##   武士 1 血+4 / 2 攻速+10% / 3 移速+5% / 4 近战伤害+5%
## 本组验"表 → 开局施加 → 不跨局叠加"这条链；【`D-274`】起角色局外经验有生产端，另验经验曲线/升级/满级封顶。

const GROUP_ID := &"g17_meta_progress"

var _saved_levels: Dictionary = {}
var _saved_exp: Dictionary = {}


func run_all() -> void:
	_saved_levels = App.save.character_levels.duplicate(true)
	_saved_exp = App.save.character_exp.duplicate(true)
	await _test_table()
	await _test_ranger_apply()
	await _test_samurai_apply()
	await _test_no_stacking()
	await _test_default_level()
	await _test_character_exp()  # 【D-274】角色局外经验（按本局进度发）
	# 收尾：还原存档等级 + 回到干净的一局（`D-195` 的教训：非默认状态收尾会污染后面的组）
	App.save.character_levels = _saved_levels
	App.save.character_exp = _saved_exp.duplicate(true)
	main.player.set_character(CharacterData.create("samurai"))
	main._start_run()
	await _wait(4)
	print("  [g17] done")


func _set_level(id: String, lv: int) -> void:
	App.save.set_character_level(id, lv)


func _test_table() -> void:
	print("  [g17] ① 等级表")
	var r1 := MetaProgress.bonus_for("ranger", 1)
	var r4 := MetaProgress.bonus_for("ranger", 4)
	var s4 := MetaProgress.bonus_for("samurai", 4)
	var s1 := MetaProgress.bonus_for("samurai", 1)
	_check("① 游侠 Lv1 = 初始血量 +2", int(r1.get("hp", 0)) == 2 and r1.size() == 1,
		str(r1))
	_check("① 游侠 Lv4 = 血+2 / 攻速+5% / 移速+2.5% / 暴击+5%（累计）",
		int(r4.get("hp", 0)) == 2 and is_equal_approx(float(r4.get("attack_speed_pct", 0.0)), 5.0)
			and is_equal_approx(float(r4.get("move_speed_pct", 0.0)), 2.5)
			and is_equal_approx(float(r4.get("crit_pct", 0.0)), 5.0)
			and not r4.has("melee_damage_pct"),
		str(r4))
	_check("① 武士 Lv1 = 初始血量 +4", int(s1.get("hp", 0)) == 4 and s1.size() == 1, str(s1))
	_check("① 武士 Lv4 = 血+4 / 攻速+10% / 移速+5% / 近战伤害+5%（累计，无暴击）",
		int(s4.get("hp", 0)) == 4 and is_equal_approx(float(s4.get("attack_speed_pct", 0.0)), 10.0)
			and is_equal_approx(float(s4.get("move_speed_pct", 0.0)), 5.0)
			and is_equal_approx(float(s4.get("melee_damage_pct", 0.0)), 5.0)
			and not s4.has("crit_pct"),
		str(s4))
	_check("① 表是**数据驱动**的：`MAX_LEVEL = 4`、越界等级被夹取（Lv99 = Lv4）",
		MetaProgress.MAX_LEVEL == 4
			and MetaProgress.bonus_for("ranger", 99) == r4,
		"max=%d" % MetaProgress.MAX_LEVEL)
	_check("① 文案由 `describe()` 生成（不写死第二份）",
		MetaProgress.describe("hp", 2.0).contains("+2")
			and MetaProgress.describe("move_speed_pct", 2.5).contains("2.5%")
			and MetaProgress.describe("melee_damage_pct", 5.0).contains("近战武器伤害"),
		MetaProgress.describe("move_speed_pct", 2.5))


func _ranger_base_hp() -> int:
	return CharacterData.create("ranger").max_health


func _samurai_base_hp() -> int:
	return CharacterData.create("samurai").max_health


func _test_ranger_apply() -> void:
	print("  [g17] ② 游侠 Lv4 开局施加")
	_set_level("ranger", 4)
	main.player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)
	var p := main.player
	_check("② 血量上限 = 基础 %d + 2" % _ranger_base_hp(),
		p.health.max_health == _ranger_base_hp() + 2, "max=%d" % p.health.max_health)
	_check("② 移速 +2.5%", is_equal_approx(p.run_speed_percent, 2.5), "%s" % p.run_speed_percent)
	_check("② 暴击 +5%（近战侧）", is_equal_approx(p.run_crit_add, 0.05), "%s" % p.run_crit_add)
	_check("② 攻速 +5%（射速倍率 1.05）",
		is_equal_approx(p.weapons.fire_rate_mult, 1.05), "%s" % p.weapons.fire_rate_mult)
	_check("② 远程也吃到这 5%（`extra_crit_chance`，`D-206` 新通路，⛔ 不改 WeaponData）",
		is_equal_approx(p.weapons.extra_crit_chance, 0.05), "%s" % p.weapons.extra_crit_chance)
	_check("② 游侠没有近战伤害加成", is_equal_approx(p.run_melee_damage_mult, 1.0),
		"%s" % p.run_melee_damage_mult)


func _test_samurai_apply() -> void:
	print("  [g17] ③ 武士 Lv4 开局施加")
	_set_level("samurai", 4)
	main.player.set_character(CharacterData.create("samurai"))
	main._start_run()
	await _wait(3)
	var p := main.player
	_check("③ 血量上限 = 基础 %d + 4" % _samurai_base_hp(),
		p.health.max_health == _samurai_base_hp() + 4, "max=%d" % p.health.max_health)
	_check("③ 移速 +5%", is_equal_approx(p.run_speed_percent, 5.0), "%s" % p.run_speed_percent)
	_check("③ 攻速 +10%（射速倍率 1.10）",
		is_equal_approx(p.weapons.fire_rate_mult, 1.10), "%s" % p.weapons.fire_rate_mult)
	_check("③ 近战武器伤害 +5%（`run_melee_damage_mult`）",
		is_equal_approx(p.run_melee_damage_mult, 1.05), "%s" % p.run_melee_damage_mult)
	_check("③ 武士没有暴击加成", is_equal_approx(p.run_crit_add, 0.0), "%s" % p.run_crit_add)


func _test_no_stacking() -> void:
	print("  [g17] ④ 不跨局叠加")
	_set_level("samurai", 4)
	main.player.set_character(CharacterData.create("samurai"))
	main._start_run()
	await _wait(3)
	var first := main.player.health.max_health
	main._start_run()
	await _wait(3)
	_check("④ 连开两局血量上限不叠加（每次都是 基础 + 4）",
		main.player.health.max_health == first and first == _samurai_base_hp() + 4,
		"%d → %d" % [first, main.player.health.max_health])


func _test_default_level() -> void:
	print("  [g17] ⑤ 缺省等级 = 1，只给 Lv1 的一条")
	App.save.character_levels = {}
	main.player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)
	var p := main.player
	_check("⑤ 没有存档等级 ⇒ Lv1：只 +2 血，其余为零",
		p.health.max_health == _ranger_base_hp() + 2
			and is_equal_approx(p.run_speed_percent, 0.0)
			and is_equal_approx(p.run_crit_add, 0.0)
			and is_equal_approx(p.weapons.fire_rate_mult, 1.0),
		"max=%d spd=%s crit=%s rate=%s" % [
			p.health.max_health, p.run_speed_percent, p.run_crit_add, p.weapons.fire_rate_mult])


## 【`D-274`】角色局外经验：曲线 / 公式 / 累加升级 / 满级封顶。
## 用户 2026-10-24：「角色也会根据局内通关进度获得局外经验」。
func _test_character_exp() -> void:
	print("[D-274 角色局外经验]")
	# ① 升级所需经验：120 / 240 / 360，满级 -1（和 level_cost() 同约定）
	_check("① 升 1→2 需要 120 经验", MetaProgress.exp_need(1) == 120, str(MetaProgress.exp_need(1)))
	_check("① 升 2→3 需要 240", MetaProgress.exp_need(2) == 240, str(MetaProgress.exp_need(2)))
	_check("① 升 3→4 需要 360", MetaProgress.exp_need(3) == 360, str(MetaProgress.exp_need(3)))
	_check("① 满级没有下一级（-1）", MetaProgress.exp_need(MetaProgress.MAX_LEVEL) == -1,
		str(MetaProgress.exp_need(MetaProgress.MAX_LEVEL)))

	# ② 本局应发：房间 × 8 + 关卡 × 20 + 通关 60
	_check("② 9 房 / 第 1 关 / 没通关 = 72 + 20 = 92", MetaProgress.run_exp(9, 1, false) == 92,
		str(MetaProgress.run_exp(9, 1, false)))
	_check("② 通关额外 +60（9 房第 1 关通关 = 152）", MetaProgress.run_exp(9, 1, true) == 152,
		str(MetaProgress.run_exp(9, 1, true)))
	_check("② 打到第 2 关才算第 2 关的份（stage 项 ×20）",
		MetaProgress.run_exp(0, 2, false) == 40, str(MetaProgress.run_exp(0, 2, false)))

	# ③ 累加 + 自动升级：一局 152 经验 ⇒ 升到 2 级，余 32
	var sid := "ranger"
	App.save.character_levels[sid] = 1
	App.save.character_exp[sid] = 0
	var gained := App.save.add_character_exp(sid, MetaProgress.run_exp(9, 1, true))
	_check("③ 152 经验 ⇒ 升 1 级、到 Lv.2", gained == 1 and App.save.character_level(sid) == 2,
		"gained=%d lv=%d" % [gained, App.save.character_level(sid)])
	_check("③ 扣掉 120 后余 32", App.save.character_exp_of(sid) == 32, str(App.save.character_exp_of(sid)))

	# ④ 一次给很多 ⇒ 连升多级，且不会超过 MAX_LEVEL
	App.save.character_levels[sid] = 1
	App.save.character_exp[sid] = 0
	var many := App.save.add_character_exp(sid, 100000)
	_check("④ 一次给 10 万 ⇒ 连升到满级（不越界）",
		App.save.character_level(sid) == MetaProgress.MAX_LEVEL and many == MetaProgress.MAX_LEVEL - 1,
		"gained=%d lv=%d" % [many, App.save.character_level(sid)])
	_check("④ 满级后经验清零、不再攒", App.save.character_exp_of(sid) == 0, str(App.save.character_exp_of(sid)))
	var again := App.save.add_character_exp(sid, 500)
	_check("④ 满级后再加 ⇒ 不升级也不攒", again == 0 and App.save.character_exp_of(sid) == 0,
		"gained=%d exp=%d" % [again, App.save.character_exp_of(sid)])

	# ⑤ 接线钉子：结算里真的发了，且唯一累加点是 add_character_exp()
	var src := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("⑤ 结算按进度发角色经验（`MetaProgress.run_exp()`）",
		src.contains("MetaProgress.run_exp(rooms_total, current_stage(), won)"), "")
	_check("⑤ 累加只走 `add_character_exp()`",
		src.contains("add_character_exp(char_id, char_exp)"), "")
	_check("⑤ 结算结果塞进 `last_run` 给结算屏显示",
		src.contains('rewards["character_exp"] = char_exp'), "")

	App.save.character_levels[sid] = 1
	App.save.character_exp[sid] = 0
