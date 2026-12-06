extends TestBase

## ============================================================================
## 无头自动验收测试 · **runner**（`task-26` 拆分后的入口）
## ============================================================================
##
## 【运行】**全量**（= 拆分前的行为）
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn
## ```
## 【只跑一组】组 id 见 `tests/groups/*.gd` 的 `GROUP_ID`（也是文件名前缀）
## ```
##   ... res://tests/auto_test.tscn -- --group=g09_shop_boss_waves
## ```
##
## 【拆分纪律（task-26）】**零行为变更的搬运**：
##   · 组内顺序 = 拆分前 `_run()` 里的顺序（逐字照搬，不改断言内容）；
##   · 组间顺序 = 下面 `GROUP_SCRIPTS` 的顺序（同样照搬）；
##   · 公共基础设施全部在 `tests/test_base.gd`（`class_name TestBase`）。
## ⚠ **测试是顺序共享状态的**（同一棵场景树、同一局游戏）⇒ 单独跑某一组时，
##   前面各组的副作用不会发生；**依赖前置状态的组可能单独跑不过**（见 `.team/live/code.md` 的实测结论）。

## 组的执行顺序（= 拆分前 `_run()` 的调用顺序）
const GROUP_SCRIPTS: Array[String] = [
	"res://tests/groups/g01_move_aim_shoot.gd",
	"res://tests/groups/g02_character_dash.gd",
	"res://tests/groups/g03_room_save_menu.gd",
	"res://tests/groups/g04_visual_height.gd",
	"res://tests/groups/g05_pause_dev_cam.gd",
	"res://tests/groups/g06_anim_terrain.gd",
	"res://tests/groups/g07_items_inventory.gd",
	"res://tests/groups/g08_enemy_types.gd",
	"res://tests/groups/g09_shop_boss_waves.gd",
	"res://tests/groups/g10_wiring_loot.gd",
	"res://tests/groups/g11_level_data.gd",
	"res://tests/groups/g12_bgm.gd",
	"res://tests/groups/g13_boss.gd",
	# 【task-78 / `Design/27`】休息层 + 锻造房 + 奖励箱。⚠ **不注册 = 组跑永远跑不到它**
	# （`--group=g14_rest_forge_chest` 会退化成"跑全量"，而全量里根本没有这一组 ⇒ 假绿）。
	"res://tests/groups/g14_rest_forge_chest.gd",
	# 【`D-196`】局内等级 + 三选一（经验曲线 / 候选池保证 / 刷新与兜底 / 落值与复位）
	"res://tests/groups/g15_run_upgrades.gd",
	# 【`D-197`】小游戏房（老虎机）+ 事件房（恶魔祭坛）
	"res://tests/groups/g16_minigame_event.gd",
	# 【`D-206`】局外成长：角色 1~4 级固定加成（`MetaProgress`）
	"res://tests/groups/g17_meta_progress.gd",
	"res://tests/groups/g18_stage2_theme.gd",
	"res://tests/groups/g19_character_skins.gd",
	"res://tests/groups/g20_gacha.gd",
	"res://tests/groups/g21_enemy_action_layers.gd",
	"res://tests/groups/g22_reaper.gd",
	"res://tests/groups/g24_mage.gd",
	"res://tests/groups/g25_ranger.gd",
	"res://tests/groups/g26_samurai.gd",
	"res://tests/groups/g24_sniper.gd",
	"res://tests/groups/g23_chest_choice.gd",
	"res://tests/groups/g29_goblin_crown.gd",  # 【D-294】哥布林王王冠 / 召唤小怪
	"res://tests/groups/g27_room_graph.gd",
	"res://tests/groups/g28_live_graph.gd",  # 【D-283】活关卡 = 房图（与 g11 的老线性关卡分开）  # 【D-280】侧三角房间图生成
]

func _ready() -> void:
	# 【必须在加载任何场景之前】把持久化改到临时文件 + 重置为默认设置。
	App.use_test_environment()

	main = MAIN_SCENE.instantiate()
	add_child(main)
	await _wait(3)

	entities = main.get_node("Entities")
	bullets = main.get_node("Bullets")
	player = main.get_node("Entities/Player")

	# 测试期间给玩家超大血量：否则会被测试用敌人打死，触发游戏正常的"死亡→延迟重开"
	# ⚠⚠【task-29】**必须排在 `_start_run()` 之后**：`_start_run()` 会调 `player.set_character()`，
	# 而它现在是"**基础上限的唯一写入点**"（按角色写 6/10）⇒ 放在前面会被**立刻覆盖掉**
	#（`task-29` 之前不会 —— 那时 `set_character()` 不碰血量，所以旧顺序是"能跑但脆弱"）。
	main.run_seed = TEST_SEED
	# 【`D-221`】恶魔房改成"概率出现"后，**测试里默认钉成必定出现**：老用例（g14/g16/g18…）
	# 全都假设房 6 是事件房；不钉住的话 `rng.randf()` 会让同一份树有时走进"跳过恶魔房"的分支
	# ⇒ 随机红的 flaky。`demon_chance_override` 是开关，`g16` 的新用例自己改成 0.0 验"没有"。
	main.demon_chance_override = 1.0
	main._start_run()
	_apply_test_scaffold_health()

	await _run()

## 【测试脚手架 · `D-86` 口径不变】**把玩家血量上限抬到 500** ——
## ⛔ **这不是产品值**：产品值自 `task-29` / `Design/02-020` 起**按角色给**（武士 10 / 游侠 6，
## 真值在 `CharacterData.max_health`，唯一写入点 `player.gd::set_character()`）。
##
## 【为什么需要它】测试用的敌人会打玩家；玩家一死就触发游戏正常的"死亡 → 延迟重开"，
## 后面的用例会踩到重开后的世界（用例间串味）。
##
## ⚠⚠ **为什么必须"反复重设"、且必须排在 `set_character()` 之后**
## `set_character()` 会写 `CharacterData.max_health` + 回满 ⇒ **任何一次 `set_character()` /
## `main._start_run()` 都会把 500 覆盖回 6/10**。只在 `_ready()` 里设一次不够（`_start_run()` 紧随其后）
## ⇒ 这里在**每组开头统一重设一次**：
##   · 整组都不换角色的组（实测 `g03` / `g04`：一次 `set_character` 都没调）拿回历史基线的保护；
##   · 换角色的组在本组第一次 `set_character()` 之后仍会回到 6/10 —— 那是**新口径的正确行为**
##     （需要大血量的用例各自显式设，这是既有惯例，见 g04 / g07）。
func _apply_test_scaffold_health() -> void:
	player.health.max_health = 500

## 只跑一组时用的筛选（`-- --group=<id>`）；空 = 全量
##
## ⚠ **必须同时看两个参数表**：Godot 把 `--` **之后**的参数放进 `OS.get_cmdline_user_args()`，
## 但 `--` 可能被上游吃掉（PowerShell 就把它当自己的参数分隔符）
## ⇒ 只读 user_args 时**筛选会静默失效**（实测第一次交付：`--group=` 传了、却仍跑满全量）。
## 两个表都扫 ⇒ 两种传法都能用；**筛不到**时只是"跑全量"，不会假装只跑了一组。
func _selected_group() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--group="):
			return a.substr("--group=".length())
	for a in OS.get_cmdline_args():
		if a.begins_with("--group="):
			return a.substr("--group=".length())
	return ""

func _run() -> void:
	print("========== 自动验收测试 ==========")
	var only := _selected_group()
	if not only.is_empty():
		print("  （只跑一组：%s）" % only)
	for path in GROUP_SCRIPTS:
		var g: TestBase = (load(path) as GDScript).new()
		if g == null:
			push_error("测试组加载失败：%s" % path)
			failures += 1
			continue
		# 【`D-283`】每组开头清空"关卡数据覆盖"：只有显式声明要老线性口径的组才设置它，
		# ⛔ 不在这里清的话，上一组留下的覆盖会污染下面的所有组（关卡数据来自上一组的残留）。
		main.debug_level_override = null
		if not only.is_empty() and String(g.GROUP_ID) != only:
			g.free()
			continue
		# 把共享引用交给组（组**不自己**建主场景 ⇒ 全量/单组都只有一棵树）
		g.main = main
		g.player = player
		g.entities = entities
		g.bullets = bullets
		add_child(g)
		# 【task-29】每组开头重设"玩家不死"脚手架（理由见 `_apply_test_scaffold_health()`）
		_apply_test_scaffold_health()
		await g.run_all()
		checks += g.checks
		failures += g.failures
		g.queue_free()
	print("==================================")
	print("检查 %d 项，失败 %d 项" % [checks, failures])
	print("RESULT: %s" % ("PASS" if failures == 0 else "FAIL"))
	get_tree().quit(1 if failures > 0 else 0)
