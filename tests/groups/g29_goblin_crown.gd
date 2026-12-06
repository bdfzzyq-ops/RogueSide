## 【`D-294`】哥布林王王冠 / 召唤小怪
##
## 用户 2026-10-24：「哥布林王掉落哥布林王王冠，效果为攻击时会召唤一个友方随机哥布林小怪，
## 例如战士射手法师祭祀，当触发哥布林五件套效果时，小怪所有属性 +75% 且能上限增加为两个」
##
## 单独跑：
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g29_goblin_crown
extends TestBase

const GROUP_ID := &"g29_goblin_crown"


func run_all() -> void:
	await _test_crown_item()
	await _test_effect_detection()
	await _test_summon_on_attack()
	await _test_five_piece_scaling()
	await _test_boss_drop()
	await _cleanup()


# ---------------------------------------------------------------- ① 王冠本体
func _test_crown_item() -> void:
	print("[D-294 ① 王冠数据]")
	var crown := EquipmentData.make_goblin_king_crown()
	_check("① 王冠存在且占头盔位", crown != null and crown.slot_id == &"slot_helmet", str(crown.slot_id if crown else "null"))
	_check("① 王冠 = 神话品质（rarity 5）", crown.rarity == EquipmentData.RARITY_MULT.size() - 1, str(crown.rarity))
	_check("① 王冠不属于任何套装（⛔ 不能影响哥布林套装件数）", crown.set_id.is_empty(), crown.set_id)
	_check("① 王冠带召唤特效", crown.effect_id == ItemEffects.SUMMON_GOBLIN, String(crown.effect_id))
	_check("① 特效有中文说明（唯一出处 ItemEffects）", not ItemEffects.text(ItemEffects.SUMMON_GOBLIN).is_empty(),
		ItemEffects.text(ItemEffects.SUMMON_GOBLIN))
	var lines := crown.tooltip_lines()
	var joined := "\n".join(lines)
	_check("① 悬停行里有「特效：」", joined.contains("特效："), joined)


# ---------------------------------------------------------------- ② 穿 / 卸 检测
func _test_effect_detection() -> void:
	print("[D-294 ② 装备检测]")
	var p := main.player
	main._start_run()
	await _wait(2)
	p.loadout.unequip(&"slot_helmet")
	await _wait(1)
	_check("② 没戴王冠 ⇒ 无特效", not p.has_item_effect(ItemEffects.SUMMON_GOBLIN))
	p.loadout.equip(EquipmentData.make_goblin_king_crown())
	await _wait(1)
	_check("② 戴上王冠 ⇒ 有特效", p.has_item_effect(ItemEffects.SUMMON_GOBLIN))
	p.loadout.unequip(&"slot_helmet")
	await _wait(1)
	_check("② 卸下后特效消失（每帧重算，不缓存）", not p.has_item_effect(ItemEffects.SUMMON_GOBLIN))


# ---------------------------------------------------------------- ③ 攻击召唤 + 上限
func _test_summon_on_attack() -> void:
	print("[D-294 ③ 攻击召唤]")
	var p := main.player
	main._start_run()
	await _wait(2)
	p.loadout.equip(EquipmentData.make_goblin_king_crown())
	await _wait(1)
	p.set("_summon_cd_left", 0.0)
	var got := p._maybe_summon_goblin()
	await _wait(2)
	_check("③ 有王冠 ⇒ 攻击时召唤出 1 只小怪", got and p.allies().size() == 1,
		"got=%s n=%d" % [str(got), p.allies().size()])
	_check("③ 小怪在 entities 下（换房会被 _clear_room 一起清）",
		p.allies()[0].get_parent() == main.entities if p.allies().size() > 0 else false)
	# 冷却未好时不该再来一只
	var again := p._maybe_summon_goblin()
	await _wait(1)
	_check("③ 冷却中再攻击 ⇒ 不会多出一只", not again and p.allies().size() == 1,
		"again=%s n=%d" % [str(again), p.allies().size()])
	# 无王冠时不召唤
	p.loadout.unequip(&"slot_helmet")
	p.set("_summon_cd_left", 0.0)
	await _wait(1)
	var none := p._maybe_summon_goblin()
	_check("③ 没有王冠 ⇒ 不召唤", not none)


# ---------------------------------------------------------------- ④ 五件套：+75% 与上限 2
func _test_five_piece_scaling() -> void:
	print("[D-294 ④ 哥布林五件套加成]")
	var p := main.player
	main._start_run()
	await _wait(2)
	for slot_id in SlotIds.ARMOR:
		p.loadout.unequip(slot_id)
	# ⚠ 五件不包括头盔：王冠占的就是头盔位，戴上会顶掉一件哥布林套
	var pieces: Array[StringName] = [&"slot_chest", &"slot_left_arm", &"slot_right_arm", &"slot_left_hand", &"slot_right_hand"]
	for slot_id in pieces:
		var it := EquipmentData.make_armor(slot_id, 1, null, "set_goblin")
		p.loadout.equip(it)
	await _wait(2)
	_check("④ 前提：哥布林 5 件套已生效", p.goblin_five_piece_active(), str(p.loadout.active_tiers()))
	_check("④ 五件套 ⇒ 小怪上限 2", p.ally_cap() == 2, str(p.ally_cap()))
	_check("④ 五件套 ⇒ 小怪倍率 1.75", is_equal_approx(p.ally_power(), 1.75), "%.2f" % p.ally_power())
	var base := AllyGoblin.stats(1.0)
	var buffed := AllyGoblin.stats(1.75)
	_check("④ 伤害 3 → 5（四舍五入）", int(base["damage"]) == 3 and int(buffed["damage"]) == 5,
		"%d → %d" % [int(base["damage"]), int(buffed["damage"])])
	_check("④ 移速 / 攻速同步 ×1.75",
		is_equal_approx(float(buffed["speed"]), float(base["speed"]) * 1.75)
		and is_equal_approx(float(buffed["interval"]), float(base["interval"]) / 1.75),
		"speed %.1f→%.1f interval %.2f→%.2f" % [float(base["speed"]), float(buffed["speed"]),
			float(base["interval"]), float(buffed["interval"])])
	# 两只上限真的能到 2
	var crown_ok := p.loadout.equip(EquipmentData.make_goblin_king_crown())
	_check("④ 前提：王冠戴上后五件套仍然生效（王冠不在头盔以外的位置）",
		crown_ok and p.goblin_five_piece_active(), "equip=%s tiers=%s" % [str(crown_ok), str(p.loadout.active_tiers())])
	p.set("_summon_cd_left", 0.0)
	var one := p._maybe_summon_goblin()
	p.set("_summon_cd_left", 0.0)
	var two := p._maybe_summon_goblin()
	await _wait(2)
	_check("④ 两次召唤都成功（上限 2）", one and two, "one=%s two=%s n=%d" % [str(one), str(two), p.allies().size()])
	_check("④ 五件套 ⇒ 场上能有 2 只", p.allies().size() == 2, "n=%d" % p.allies().size())
	var third := p._maybe_summon_goblin()
	_check("④ 到上限后不再召唤", not third and p.allies().size() == 2, "n=%d" % p.allies().size())
	for a in p.allies():
		_check("④ 五件套下小怪倍率 = 1.75", is_equal_approx(a.power_mult(), 1.75), "%.2f" % a.power_mult())


# ---------------------------------------------------------------- ⑤ Boss 掉落
func _test_boss_drop() -> void:
	print("[D-294 ⑤ 哥布林王掉落]")
	var p := main.player
	main._start_run()
	await _wait(3)
	_check("⑤ 前提：第 1 关 Boss 是哥布林王", main.current_level.boss_type_id == &"boss_goblin_king",
		String(main.current_level.boss_type_id))
	main._crown_dropped = false
	var before := _count_crown_pickups()
	main._spawn_boss_crown(p.global_position + Vector2(24.0, 0.0))
	await _wait(2)
	var after := _count_crown_pickups()
	_check("⑤ Boss 死后地上出现王冠", after == before + 1, "%d → %d" % [before, after])
	main._spawn_boss_crown(p.global_position + Vector2(24.0, 0.0))
	await _wait(2)
	_check("⑤ 一局只掉一次（重复调用无副作用）", _count_crown_pickups() == after,
		"%d → %d" % [after, _count_crown_pickups()])


func _count_crown_pickups() -> int:
	var n := 0
	for node in main.entities.get_children():
		var ip := node as ItemPickup
		if ip != null and ip.item != null and ip.item.id == "goblin_king_crown":
			n += 1
	return n


# ---------------------------------------------------------------- 收尾
func _cleanup() -> void:
	var p := main.player
	for slot_id in SlotIds.ARMOR:
		p.loadout.unequip(slot_id)
	for node in main.entities.get_children():
		if node is AllyGoblin:
			node.queue_free()
	main._crown_dropped = false
	main._start_run()
	await _wait(3)
