extends TestBase

## ============================================================================
## g18 · 第二大关主题：沙漠 / 木乃伊系列 / 沙漠死神（`D-207`）
## ============================================================================
## 用户口径（2026-10-19）：第二大关定为沙漠主题，小怪为木乃伊系列，Boss 为沙漠死神。
## 本组只钉**数据 + 接线**（素材由 `D-207` 的 PixelLab 批次交付，缺图时引擎优雅回退）。

const GROUP_ID: StringName = &"g18_stage2_theme"


func run_all() -> void:
	await _test_roster_data()
	await _test_type_table()
	await _test_scene_mapping()
	await _test_desert_palette()
	await _test_runtime_switch()
	await _test_spawn_mummies()
	main._start_run()
	await _wait(2)


func _test_roster_data() -> void:
	var lv1 := Level1.get_def()
	var lv2 := Level2.get_def()
	_check("① 第 1 关名单 / Boss 未被改动（行为零变化）",
		lv1.enemy_roster == [&"warrior", &"archer", &"mage", &"shaman"]
		and lv1.boss_type_id == &"boss_goblin_king",
		"roster=%s boss=%s" % [str(lv1.enemy_roster), lv1.boss_type_id])
	_check("① 第 2 关名单 = 木乃伊三型（战士 / 弓手 / 祭司）",
		lv2.enemy_roster == [&"mummy_warrior", &"mummy_archer", &"mummy_priest"],
		str(lv2.enemy_roster))
	_check("① 第 2 关 Boss = `desert_reaper`（沙漠死神）",
		lv2.boss_type_id == &"desert_reaper", String(lv2.boss_type_id))
	_check("① `clone()` 会带走名单与 Boss（关卡数据拷贝不丢字段）",
		lv2.clone().enemy_roster == lv2.enemy_roster
		and lv2.clone().boss_type_id == lv2.boss_type_id)


func _test_type_table() -> void:
	var roles := {
		&"mummy_warrior": "melee",
		&"mummy_archer": "ranged",
		&"mummy_priest": "special",
	}
	for id: StringName in roles:
		_check("② `%s` 在敌型表里、role = %s" % [id, roles[id]],
			EnemyTypeData.TYPES.has(id) and EnemyTypeData.role_of(id) == roles[id],
			"role=%s" % EnemyTypeData.role_of(id))
	_check("② 木乃伊都是单皮肤 `yellow`（没有第二套换色素材）",
		EnemyTypeData.skins_for(&"mummy_warrior") == [&"yellow"]
		and EnemyTypeData.skins_for(&"mummy_archer") == [&"yellow"]
		and EnemyTypeData.skins_for(&"mummy_priest") == [&"yellow"])
	_check("② 沙漠死神是 Boss 型、96px、无 role（不参与编成）",
		EnemyTypeData.is_boss(&"desert_reaper")
		and float(EnemyTypeData.TYPES[&"desert_reaper"]["height"]) == 96.0
		and EnemyTypeData.role_of(&"desert_reaper") == "")
	_check("② 木乃伊身材 = 战士 44 / 弓手 40 / 祭司 42（`Design/14` 尺码链）",
		float(EnemyTypeData.TYPES[&"mummy_warrior"]["height"]) == 44.0
		and float(EnemyTypeData.TYPES[&"mummy_archer"]["height"]) == 40.0
		and float(EnemyTypeData.TYPES[&"mummy_priest"]["height"]) == 42.0)


func _test_scene_mapping() -> void:
	_check("③ 木乃伊祭司必须落到 `enemy_shaman.tscn`（否则治疗 AI 不跑）",
		main.enemy_scene_for_type(&"mummy_priest") != null
		and main.enemy_scene_for_type(&"mummy_priest").resource_path == "res://scenes/enemy_shaman.tscn",
		main.enemy_scene_for_type(&"mummy_priest").resource_path if main.enemy_scene_for_type(&"mummy_priest") else "null")
	_check("③ 战士 / 弓手 / Boss 都解析得到场景",
		main.enemy_scene_for_type(&"mummy_warrior") != null
		and main.enemy_scene_for_type(&"mummy_archer") != null
		and main.enemy_scene_for_type(&"desert_reaper") != null)
	_check("③ 变体 id = `<type>_yellow`（素材目录名契约）",
		EnemyTypeData.variant_id(&"mummy_warrior", &"yellow") == &"mummy_warrior_yellow"
		and EnemyTypeData.variant_id(&"desert_reaper", &"yellow") == &"desert_reaper_yellow")


func _test_desert_palette() -> void:
	_check("④ 第 2 关地形 = 沙漠暖色（沙地取 `SKIN_*`，不自造新色）",
		Palette.stage_color(2, &"terrain_mid") == Palette.SKIN_MID
		and Palette.stage_color(2, &"terrain_light") == Palette.SKIN_LIGHT
		and Palette.stage_color(2, &"terrain_dark") == Palette.SKIN_DARK)
	_check("④ 第 1 关地形仍与常量逐位一致（硬验收）",
		Palette.stage_color(1, &"terrain_dark") == Palette.TERRAIN_DARK
		and Palette.stage_color(1, &"terrain_mid") == Palette.TERRAIN_MID
		and Palette.stage_color(1, &"terrain_light") == Palette.TERRAIN_LIGHT
		and Palette.stage_color(1, &"blocker") == Palette.ENEMY_DARK)
	_check("④ 第 2 关 blocker 用沙色（不再借 `ENEMY_DARK` 当地形块）",
		Palette.stage_color(2, &"blocker") != Palette.ENEMY_DARK)


func _test_runtime_switch() -> void:
	main._start_run()
	await _wait(2)
	_check("⑤ 开新局 = 第 1 关名单 + 哥布林王",
		main.enemy_roster == Level1.get_def().enemy_roster
		and main.boss_type_id == &"boss_goblin_king"
		and main.current_stage() == 1,
		"roster=%s boss=%s" % [str(main.enemy_roster), main.boss_type_id])
	main._advance_stage()
	await _wait(2)
	_check("⑤ 续到第 2 关 ⇒ 名单换成木乃伊、Boss 换成沙漠死神",
		main.current_stage() == 2
		and main.enemy_roster == Level2.get_def().enemy_roster
		and main.boss_type_id == &"desert_reaper",
		"stage=%d roster=%s boss=%s" % [main.current_stage(), str(main.enemy_roster), main.boss_type_id])
	_check("⑤ 换关后房间从头开始（房 0）", main.room_index == 0, "room=%d" % main.room_index)


func _test_spawn_mummies() -> void:
	# 第 2 关房 5：普通战斗房 ⇒ 场上的怪都必须来自木乃伊名单
	main.run_stage = 2
	main.current_level = Level2.get_def()
	main.room_index = 5
	main._build_room()
	await _wait(3)
	var kinds := {}
	for e in main.entities.get_children():
		if e is EnemyBase and not (e as EnemyBase).dummy:
			kinds[String((e as EnemyBase).variant_id)] = true
	_check("⑥ 第 2 关战斗房刷出来的都是木乃伊（变体以 `mummy_` 开头）",
		not kinds.is_empty() and kinds.keys().all(func(k: String) -> bool: return k.begins_with("mummy_")),
		str(kinds.keys()))
	# Boss 房：沙漠死神
	main.room_index = Level2.get_def().boss_room_index
	main._build_room()
	await _wait(3)
	var boss: EnemyBase = null
	for e in main.entities.get_children():
		if e is EnemyBase and (e as EnemyBase).is_boss_type():
			boss = e as EnemyBase
			break
	_check("⑥ 第 2 关 Boss 房刷出沙漠死神（变体 `desert_reaper_yellow`）",
		boss != null and boss.variant_id == &"desert_reaper_yellow",
		String(boss.variant_id) if boss != null else "null")
	main._start_run()
	await _wait(2)
