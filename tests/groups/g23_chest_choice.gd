extends TestBase
## 【`D-275` / `D-297`】奖励箱发武器的口径，两层：
## ① `_random_weapon_id(melee, ...)` 只返回对应类型（底层抽签器，Boss/精英掉落还在用）。
## ② 【`D-297`】奖励箱**不再让玩家选类型**：随机给一把「这个角色拿得了的」武器
##    —— 池子先过 `cannot_wield()`，武士一颗远程/法术都抽不到（不再靠折算金币兜）。
## ③ 源码钉子：过滤条件与界面侧不再出现 `Choice0/Choice1` 二选一。
## 单独跑：`& 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g23_chest_choice`

const GROUP_ID := &"g23_chest_choice"
const ROLLS: int = 40
const CHEST_ROUNDS: int = 8


func run_all() -> void:
	await _test_random_id_filter()
	await _test_chest_pool_by_character()
	await _test_source_pins()
	main.player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)


## ① `_random_weapon_id(melee, ...)` 只返回对应类型（含兜底池）
func _test_random_id_filter() -> void:
	print("[D-275 ① 抽签器按类型过滤]")
	main._start_run()
	await _wait(3)
	var bad_ranged: Array[String] = []
	var bad_melee: Array[String] = []
	for _i in ROLLS:
		var rid := main._random_weapon_id(false, true)
		var rw := WeaponLibrary.create(rid)
		if rw != null and bool(rw.is_melee()):
			bad_ranged.append(rid)
		var mid := main._random_weapon_id(true, true)
		var mw := WeaponLibrary.create(mid)
		if mw != null and not bool(mw.is_melee()):
			bad_melee.append(mid)
	_check("① 远程类型：抽 %d 次全是远程" % ROLLS, bad_ranged.is_empty(), str(bad_ranged))
	_check("① 近战类型：抽 %d 次全是近战" % ROLLS, bad_melee.is_empty(), str(bad_melee))
	await _wait(1)


## ② 【`D-297`】宝箱发的武器必须"这个角色拿得了"，且不再有类型二选一
func _test_chest_pool_by_character() -> void:
	print("[D-297 ② 宝箱池按角色特质过滤]")
	var ranger_bad := await _chest_rounds("ranger")
	_check("② 游侠：连开 %d 次，拿到的一律能装备（含近战/远程混合）" % CHEST_ROUNDS,
		ranger_bad == 0, "拿不了 %d 次" % ranger_bad)
	var samurai_bad := await _chest_rounds("samurai")
	_check("② 武士：连开 %d 次，**一次都不出远程/法术**（池子按特质过滤）" % CHEST_ROUNDS,
		samurai_bad == 0, "拿不了 %d 次" % samurai_bad)
	var mage_bad := await _chest_rounds("mage")
	_check("② 法师：连开 %d 次，拿到的一律能装备（法杖不算拿不了）" % CHEST_ROUNDS,
		mage_bad == 0, "拿不了 %d 次" % mage_bad)
	main.player.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(2)


## 开 CHEST_ROUNDS 次奖励箱，返回"这个角色拿不了"的次数。
## 【`D-308`】开箱**不再弹界面** ⇒ 直接 `try_open_chest()`，再看地上的武器拾取物。
func _chest_rounds(char_id: String) -> int:
	main.player.set_character(CharacterData.create(char_id))
	main._start_run()
	await _wait(3)
	var bad := 0
	for _i in CHEST_ROUNDS:
		# 先清场上的旧拾取物，免得上一轮的武器被重复统计
		for ch in main.entities.get_children():
			if ch is WeaponPickup:
				ch.queue_free()
		await _wait(1)
		main.chest_opened = false
		var res := main.try_open_chest()
		await _wait(2)
		if not bool(res.get("ok", false)):
			# 池子空（`reason == "weapon"`）在数据上不该出现，出现就算错
			bad += 1
			print("[D-308] 开箱失败：%s" % str(res.get("reason", "")))
			continue
		var got := 0
		for ch in main.entities.get_children():
			var wp := ch as WeaponPickup
			if wp == null or wp.weapon == null:
				continue
			got += 1
			if main.player.character.cannot_wield(wp.weapon):
				bad += 1
				print("[D-308] 拿不了：char=%s got=%s" % [char_id, wp.weapon.id])
		if got == 0:
			bad += 1
			print("[D-308] 地上没有武器：char=%s" % char_id)
		if main.reward_screen != null:
			bad += 1
			main.close_chest()
		await _wait(1)
	return bad


## ③ 源码钉子：过滤条件与界面侧不再出现 `Choice0/Choice1` 二选一。
## 单独跑：`& 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g23_chest_choice`

## ③ 源码钉子：过滤条件与"没有类型二选一"这条口径不能再写反
func _test_source_pins() -> void:
	print("[D-275/D-297 ③ 源码钉子]")
	var src := FileAccess.get_file_as_string("res://scripts/level/game.gd")
	_check("③ `_random_weapon_id()` 里按 `w.is_melee() != melee ⇒ continue` 过滤",
		src.contains("if w.is_melee() != melee:"), "")
	_check("③ `try_open_chest()` 走 `_random_usable_weapon_id(true)`（不再看 choice_kind）",
		src.contains("var wid := _random_usable_weapon_id(true)"), "")
	_check("③ 宝箱池先过 `cannot_wield()` 再抽",
		src.contains("player.character.cannot_wield(w)"), "")
	var rs_src := FileAccess.get_file_as_string("res://scripts/ui/reward_screen.gd")
	_check("③ 界面不再有 `Choice0/Choice1` 二选一",
		not rs_src.contains("Choice%d") and not rs_src.contains("CHOICE_MELEE"), "")
	_check("③ 界面只有 `OpenButton`，且调 `try_open_chest()` 不带参数",
		rs_src.contains("OpenButton") and rs_src.contains("host.try_open_chest()"), "")
