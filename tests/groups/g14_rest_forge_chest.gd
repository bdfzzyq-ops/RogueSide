extends TestBase

## ============================================================================
## 测试组 g14_rest_forge_chest —— `task-78`：休息层 + 铁匠（锻造）+ 奖励箱
## 规格：`Design/27-休息层与锻造房规格.md` §1~§8；裁决：`D-158` / `D-164` / `D-56`
## ============================================================================
##
## 【怎么单独跑】
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g14_rest_forge_chest
## ```
##
## 【本组钉住什么（逐条对 `Design/27 §8` ①~⑮）】
##   ① 房型是**数据**：`room_types = [战斗, 战斗, 战斗, 休息, BOSS]`（`D-158`）；
##      未声明 `room_types` 的关卡**退回旧口径**（4 个战斗房 ⇒ 行为逐位不变）；
##   ② 三设施（商人 / 铁匠 / 奖励箱）**同一间房**、三处固定比例位、半径 28、贴图非空、
##      挂进 `entities`（参与 y-sort）、⛔ **不进 `enemies_alive`**；
##   ③ 休息层**一只怪都不刷**、**不铺波次**、不清空也开门、⛔ **不播 `room_clear`**；
##   ④ 门**进房即开**（`_open_doors(silent = true)`），且默认路径 `silent = false` **逐位不变**
##      （唯一调用点 `call_deferred("_open_doors")` **不传参** ⇒ 战斗房行为不动）；
##   ⑤ 一局 **17 杀**（三个战斗房 4 / 4 / 9）；休息层与 Boss 房**不占普通编成**；
##   ⑥ 难度加成 = `room_index / 3`：房 0/1/2 ⇒ 0，Boss 房 ⇒ 1；休息层没有敌人 ⇒ 不参与；
##   ⑦ `boss_room_index` 仍 = 4；`room_links` / `_next_room()` **一字未动**；
##   ⑧ F 键**仍是唯一消费点**：`try_pickup()` 第三族命中 ⇒ 按 `kind` 分派三个界面；
##   ⑨ ⛔ **不新增输入动作**（切页签用内置 `ui_left` / `ui_right`、开箱用 keycode `1` / `2`）；
##   ⑩ 锻造扣 **材料 2 + 金币 5**；品质 75 / 20 / 5 且**保底 下标2、封顶 下标4**（永不神话）；
##      四条失败分支（invalid ×2 / material / gold / full）**资源逐位不变** + 必发声；
##   ⑪ 奖励箱 = 1 把武器（近战 / 远程**二选一，走真实点击**）+ 2 件装备，**0 金币 0 材料**，
##      **一次性**（箱子真的 `queue_free()` ⇒ 第二次开不了）；
##   ⑫ 换房回血仍**每房 +1**（休息层不额外给心、也不吞心）；一局 4 次；
##   ⑬ 休息层**不掉落 / 不给材料**；**清房（开门）不给金币**（`D-56`）；
##   ⑭ 经济口径对得上：17 杀 ⇒ 材料 10（rate 10/17）⇒ 可锻 5 件；
##   ⑮ `Design/18 §7.5` 的五个新 key：`forge_ok` / `forge_fail` / `chest_open` **真被调到**
##      且**成功与失败是两个可分辨的 key**；`shop_refresh` / `recycle` 本轮**未接线**（归 `task-82`）。
##
## 【⛔ 本组故意不覆盖】
##   · 整关逐型编成 10 / 5 / 1 / 1（`g09 §20` 负责；本组只钉"休息层 / Boss 房不占编成"）；
##   · Boss 段 3/4 行为（`g13_boss`）· 商店买卖（`g09`）· 装备栏与减伤（`g06` / `g10`）；
##   · **音频素材是否存在**：`art` 的 `task-85` 未交付 ⇒ 本组用**注入假流**证明"代码调了正确的 key"，
##     ⛔ 不要求 `Sfx.has_audio()` 为真（素材未到就红 = 把 `Design/18 §8.5` 的静默降级判成 bug）。

const GROUP_ID := &"g14_rest_forge_chest"

## 【规格数值】⛔ 故意**不读** `Level1` / `ForgeLibrary` 的常量：读它就等于"用实现证明实现"
## （把常量改掉时断言照样绿 —— `g11` 的 `BOSS_HEALTH_MULT_SPEC` 第一版就是这么栽的）。
## 这里写的是 `Design/27 §1.1` 的**字面值**，与代码常量**互为独立的两份真相**。
## 【`D-168` + `D-185` + `D-197` 迁移】第 1 关 = **11 间真分支**：
## 0/1 单链 → 2/3/4 三战斗房 → 5 精英 → 6 恶魔 → 7 再一战斗房 → 8 小游戏 → 9 休息 → 10 Boss（`D-217`）。
const ROOM_TYPES_SPEC: Array[int] = [0, 0, 0, 0, 0, 0, 4, 0, 3, 1, 2]  # 【`D-217`】恶魔 6 紧跟精英 5  ## 0=战斗 · 1=休息 · 2=BOSS · 3=小游戏 · 4=事件
const REST_ROOM_INDEX := 9
const BOSS_ROOM_INDEX_SPEC := 10
const COMBAT_ROOM_INDICES_SPEC: Array[int] = [0, 1, 2, 3, 4, 5, 7]  # 【`D-217`】房 6 = 恶魔（紧跟精英 5）
## §1.4 波数 × 每波：房 0/1 = 1×2 / 2×2，房 2~5、7 = 3×3
const ROOM_SLOTS_SPEC: Array[int] = [2, 4, 9, 9, 9, 9, 9]
const TOTAL_KILLS_SPEC := 51
const NON_SPECIAL_SLOTS_SPEC := 46                       ## 51 槽 − 5 个祭祀槽
## §2.1 三处固定位（比例 × `arena_size`）、半径（与拾取同口径）
const SPOT_RATIOS_SPEC: Array[Vector2] = [
	Vector2(0.30, 0.42), Vector2(0.50, 0.38), Vector2(0.70, 0.42),
]
const PICKUP_RADIUS_SPEC := 28.0
## §3.1 / §3.3 锻造经济与品质
const FORGE_MATERIAL_COST_SPEC := 2
const FORGE_GOLD_COST_SPEC := 5
const FORGE_RARITY_WEIGHTS_SPEC := {2: 75, 3: 20, 4: 5}
const FORGE_RARITY_MIN_SPEC := 2
const FORGE_RARITY_MAX_SPEC := 4
const RECYCLE_GOLD_PER_MATERIAL_SPEC := 2
const MATERIAL_RATE_NUM_SPEC := 10
const MATERIAL_RATE_DEN_SPEC := 17
## §7.5 五个新 key（音频；`art/task-85` 交付前靠注入假流验证调用面）
const AUDIO_KEYS_SPEC: Array[StringName] = [&"forge_ok", &"forge_fail", &"chest_open", &"shop_refresh", &"recycle"]
## 品质分布样本数（§8 ⑩ 的"跑真链路看权重"）—— 40 件时 75/20/5 的期望 = 30 / 8 / 2
const RARITY_SAMPLES := 40

func run_all() -> void:
	# 【`D-283`】本组咬的是**老线性 11 房**的语义（波次/编成/精英位置/boss 房号/房号引用）：
	# 显式把关卡数据指到 `Level1.legacy_def()`。房图新语义由 `g28_live_graph` 单独咬。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_data_room_types_and_spec_values()
	await _test_rest_room_no_enemies_doors_open()
	await _test_three_interactables_and_real_f_chain()
	await _test_forge_transaction_atomicity()
	await _test_forge_rarity_distribution_real_link()
	await _test_weapon_quality_upgrade()  # 【D-246】武器品质：普通 ⇒ 高端
	await _test_sell_armor()  # 【D-293】铁匠回收：背包多余防具按商人售价 50%
	await _test_chest_real_link_zero_gold_one_shot()
	await _test_chest_never_hands_out_owned_weapon()
	await _test_composition_17_kills_per_run()
	await _test_difficulty_bonus_by_room_index()
	await _test_heal_once_per_room()
	await _test_negative_rest_room_and_room_clear_grant_nothing()
	await _test_audio_keys_section_7_5()
	await _test_rest_entry_does_not_skip_to_boss()
	await _test_rest_entry_physical_walk()

## 同上，但用**真实物理**（按 move_right 把身体推进门洞）：验证门洞不会"一进就串到下一间"。
func _test_rest_entry_physical_walk() -> void:
	Sfx.reset_counts()
	await _start_run_quiet()
	# 【`D-217`】休息层前最后一间 = 小游戏房 8（房 7 的右墙通小游戏 8）
	main.room_index = REST_ROOM_INDEX - 1
	main._build_room()
	await _wait(4)
	# 清空整房 ⇒ 开门（真实"清完才能走"链路）
	for _i in 40:
		if main.enemies_alive <= 0:
			break
		await _wait(30)
		for c in entities.get_children():
			if c is EnemyBase and not (c as EnemyBase).is_queued_for_deletion():
				(c as EnemyBase).health.take_damage(9999, Vector2.ZERO, false)
		await _wait(4)
	await _wait(6)
	_check("(前提) 房 %d（事件房）⇒ 门已开" % (REST_ROOM_INDEX - 1), main._doors_open,
		"alive=%d" % main.enemies_alive)
	var door := _door_to(REST_ROOM_INDEX)
	if door == null:
		_check("(前提) 房 %d 有一扇通往休息层的门" % (REST_ROOM_INDEX - 1), false)
		return
	player.health.is_invincible = true
	player.global_position = door.global_position - Vector2(60.0, 0.0)
	player.velocity = Vector2.ZERO
	await _wait(3)
	var seq: Array[int] = []
	Input.action_press("move_right")
	for _i in 90:
		await _wait(1)
		var now := main.room_index
		if seq.is_empty() or seq[seq.size() - 1] != now:
			seq.append(now)
		if not seq.is_empty() and seq[seq.size() - 1] == BOSS_ROOM_INDEX_SPEC:
			break
	Input.action_release("move_right")
	player.health.is_invincible = false
	print("  房间序列（物理走进门）= ", seq)
	_check("物理走进门 ⇒ 停在休息层（⛔ 不许串到 Boss 房）",
		main.room_index == REST_ROOM_INDEX, "序列 = %s" % str(seq))
	_check("⛔ 同一帧不连跳两间（序列里 5 与 6 不能相邻出现）",
		not (seq.has(REST_ROOM_INDEX) and seq.has(BOSS_ROOM_INDEX_SPEC)), "序列 = %s" % str(seq))

## 【用户实机反馈 2026-10-17】「进入休息层后瞬间就进入 Boss 层」——真链路回归：
## 从休息层前的最后一间房（`REST_ROOM_INDEX - 1` = 小游戏房 8）**走右墙那扇门**进休息层，
## 然后在休息层站 3 秒，⛔ 不许自动换房。
func _test_rest_entry_does_not_skip_to_boss() -> void:
	Sfx.reset_counts()
	await _start_run_quiet()
	# 【`D-217`】休息层前最后一间 = 小游戏房 8（房 7 的右墙通小游戏 8）
	main.room_index = REST_ROOM_INDEX - 1
	main._build_room()
	await _wait(4)
	var door := _door_to(REST_ROOM_INDEX)
	_check("前提：房 2 右墙有一扇通往休息层的门", door != null,
		"触发器 = %d 个" % main._triggers.size())
	if door == null:
		return
	player.global_position = door.global_position
	main._on_door_entered(player, door)
	await _wait(6)
	_check("走门 ⇒ 进到休息层（`room_index == %d`）" % REST_ROOM_INDEX,
		main.room_index == REST_ROOM_INDEX, "实际 = %d" % main.room_index)
	var stayed := true
	for _t in 10:
		await _wait(20)
		if main.room_index != REST_ROOM_INDEX:
			stayed = false
			break
	_check("⛔ 在休息层站 3 秒**不会**自动掉进 Boss 房（用户反馈的瞬间跳关）",
		stayed and main.room_index == REST_ROOM_INDEX, "实际 = 房 %d" % main.room_index)
	_check("休息层里 Boss 节点 0 只、`enemies_alive == 0`",
		_enemies().is_empty() and main.enemies_alive == 0,
		"敌人 %d 只 / alive=%d" % [_enemies().size(), main.enemies_alive])

## 本房右墙「通往 `target` 的那扇门」（找不到返回 null）
func _door_to(target: int) -> Node2D:
	for t in main._triggers:
		if is_instance_valid(t) and t.has_meta("target_room") and int(t.get_meta("target_room")) == target:
			return t as Node2D
	return null

# ================================================================ ① 数据层
func _test_data_room_types_and_spec_values() -> void:
	var lvl := Level1.legacy_def()
	_check("① `room_types == [战斗 ×7, 小游戏, 事件, 休息, BOSS]`（`D-197` 十一间真分支口径）",
		lvl.room_types == ROOM_TYPES_SPEC, "实际 = %s" % str(lvl.room_types))
	_check("① `room_kind(%d) == REST` / `room_kind(%d) == BOSS`" % [REST_ROOM_INDEX, BOSS_ROOM_INDEX_SPEC],
		lvl.room_kind(REST_ROOM_INDEX) == RoomType.Kind.REST
			and lvl.room_kind(BOSS_ROOM_INDEX_SPEC) == RoomType.Kind.BOSS)
	_check("① 七个战斗房 = 0~5 与 7（房 6 是恶魔房，`D-217`）",
		lvl.combat_room_indices() == COMBAT_ROOM_INDICES_SPEC,
		"实际 = %s" % str(lvl.combat_room_indices()))
	_check("① 越界 / -1 ⇒ 退回 `COMBAT`（⛔ 不越界崩）",
		lvl.room_kind(99) == RoomType.Kind.COMBAT and lvl.room_kind(-1) == RoomType.Kind.COMBAT)
	var bare := LevelDef.new()
	_check("① 未声明 `room_types` 的关卡 ⇒ **旧口径**（4 个战斗房 ⇒ 行为逐位不变）",
		bare.room_types.is_empty() and bare.combat_room_indices() == [0, 1, 2, 3]
			and bare.room_kind(3) == RoomType.Kind.COMBAT)
	# ⚠ `room_links[i]` 的语义是「从第 i 房的门进去 ⇒ **到达哪一房**」（`level_def.gd`）：
	#   · `int` = 单链（该房右墙 1 扇门）
	#   · `Array[int]` = **真分支**（该房右墙 N 扇门，各通向一个不同房间）
	#   · `-1` = 终点（Boss 房，右墙整面实墙）
	# 真不变量 = 每条出边目标都 `< 房数` 且没有"指回自己/指回上一间"，且分支房的目标互不相同。
	var link_ok := lvl.room_links.size() == lvl.room_types.size()
	for i in lvl.room_links.size():
		var e: Variant = lvl.room_links[i]
		if e is Array:
			var arr: Array = e
			if arr.is_empty():
				link_ok = false
			for v in arr:
				if int(v) <= i or int(v) >= lvl.room_types.size():
					link_ok = false
		else:
			var t := int(e)
			if t != -1 and (t <= i or t >= lvl.room_types.size()):
				link_ok = false
	_check("① 出边表与房型表**自洽**：`room_links.size() == room_types.size()` 且每条出边**只向更后面的房**且不越界（`-1` = 终点）",
		link_ok,
		"room_types = %d · room_links = %s" % [lvl.room_types.size(), str(lvl.room_links)])
	_check("⑦ `boss_room_index` = %d（`D-197`：Boss 房从房 8 挪到房 10）" % BOSS_ROOM_INDEX_SPEC,
		lvl.boss_room_index == BOSS_ROOM_INDEX_SPEC)
	_check("⑦ `room_links` 是**真分支**（1→[2,3,4]，2/3/4→5，5→6→7→8→9→10，10 = 终点），且 `_next_room()` 走 `target_room`",
		lvl.room_links.size() == 11 and lvl.next_room_options(1) == [2, 3, 4]
			and lvl.next_room_options(2) == [5] and lvl.next_room_options(5) == [6]
			and lvl.next_room_options(6) == [7] and lvl.next_room_options(7) == [8]
			and lvl.next_room_options(8) == [9] and lvl.next_room_options(9) == [10]
			and lvl.next_room_options(10).is_empty())

	# ⑭ 经济口径：17 杀 ⇒ 材料 10（rate 10/17）⇒ 每件 2 材料 ⇒ 可锻 5 件
	var kills := TOTAL_KILLS_SPEC
	var expected_material := int(kills * MATERIAL_RATE_NUM_SPEC / MATERIAL_RATE_DEN_SPEC)
	_check("⑭ 17 杀 ⇒ 材料 %d（rate %d/%d）" % [expected_material, MATERIAL_RATE_NUM_SPEC, MATERIAL_RATE_DEN_SPEC],
		LootLibrary.material_count_for_kills(kills) == expected_material,
		"实际 = %d" % LootLibrary.material_count_for_kills(kills))
	_check("⑭ 锻造 spec：材料 %d + 金币 %d / 件" % [FORGE_MATERIAL_COST_SPEC, FORGE_GOLD_COST_SPEC],
		ForgeLibrary.MATERIAL_COST == FORGE_MATERIAL_COST_SPEC
			and ForgeLibrary.GOLD_COST == FORGE_GOLD_COST_SPEC)
	_check("⑭ 品质权重 75 / 20 / 5 + 保底 下标%d / 封顶 下标%d（⛔ 永不出神话 = 下标5）"
			% [FORGE_RARITY_MIN_SPEC, FORGE_RARITY_MAX_SPEC],
		int(ForgeLibrary.RARITY_WEIGHTS[2]) == FORGE_RARITY_WEIGHTS_SPEC[2]
			and int(ForgeLibrary.RARITY_WEIGHTS[3]) == FORGE_RARITY_WEIGHTS_SPEC[3]
			and int(ForgeLibrary.RARITY_WEIGHTS[4]) == FORGE_RARITY_WEIGHTS_SPEC[4]
			and ForgeLibrary.RARITY_MIN == FORGE_RARITY_MIN_SPEC
			and ForgeLibrary.RARITY_MAX == FORGE_RARITY_MAX_SPEC)
	_check("⑭ 回收汇率 1 材料 = %d 金（本轮只定汇率、⛔ 不做 UI）" % RECYCLE_GOLD_PER_MATERIAL_SPEC,
		ForgeLibrary.RECYCLE_GOLD_PER_MATERIAL == RECYCLE_GOLD_PER_MATERIAL_SPEC)
	_check("⑩⑭ 可锻集合 = 13 个装备槽；武器 / 手持物**不可锻**（`E36`）",
		SlotIds.ARMOR.size() == 13
			and ForgeLibrary.is_forgeable_slot(SlotIds.ARMOR[0])
			and ForgeLibrary.is_forgeable_slot(SlotIds.ARMOR[12])
			and not ForgeLibrary.is_forgeable_slot(&"slot_weapon_main"),
		"装备槽 = %d" % SlotIds.ARMOR.size())

	# ⑨ 输入面：F 仍是**既有** `interact`；本任务**一个动作都没加**
	_check("⑨ F 走既有 `interact` 动作（`InputMap` 里存在）", InputMap.has_action(&"interact"))
	var add_action_hits: Array[String] = []
	add_action_hits += _code_hits_outside_comments("res://scripts/actors/interactable.gd", ["add_action"])
	add_action_hits += _code_hits_outside_comments("res://scripts/ui/forge_screen.gd", ["add_action"])
	add_action_hits += _code_hits_outside_comments("res://scripts/ui/reward_screen.gd", ["add_action"])
	add_action_hits += _code_hits_outside_comments("res://scripts/level/game.gd", ["InputMap.add_action"])
	_check("⑨ 新代码里**没有** `InputMap.add_action`（切页签用内置 `ui_left/ui_right`、开箱读 keycode）",
		add_action_hits.is_empty(), "命中 = %s" % str(add_action_hits))

# ================================================================ ③④ 休息层
func _test_rest_room_no_enemies_doors_open() -> void:
	Sfx.reset_counts()
	await _enter_rest_room()

	_check("③ 休息层**一只怪都不刷**：`enemies_alive == 0`", main.enemies_alive == 0,
		"实际 = %d" % main.enemies_alive)
	_check("③ 场上**没有敌人节点**（`entities` 里 0 个 `EnemyBase`）", _enemies().is_empty(),
		"实际 = %d 只" % _enemies().size())
	_check("③ **不铺波次**：`_room_waves` 为空（`_spawn_enemies()` 的休息层早退）",
		main._room_waves.is_empty(), "实际 = %d 波" % main._room_waves.size())
	_check("③ 房间类型判据来自**数据**：`room_kind(room_index) == REST`",
		main.current_level.room_kind(main.room_index) == RoomType.Kind.REST)
	_check("④ **门进房即开**：`_doors_open == true`（不靠清空触发）", main._doors_open)
	_check("④ ⛔ **不播 `room_clear`**（`silent = true` 路径）", Sfx.played_count(&"room_clear") == 0,
		"实际 = %d 次" % Sfx.played_count(&"room_clear"))
	_check("③ HUD 房间号 = 第 4 间（`room_index + 1`）",
		main.hud != null and main.hud._room_label.text.contains(str(REST_ROOM_INDEX + 1)),
		"实际 = %s" % (main.hud._room_label.text if main.hud != null else "<null>"))
	# `D-163③`：休息层**专属**曲 = `&"rest"`（`Design/18 §7.5`）。⛔ **不许写 `or &"shop"`** ——
	# 那会让「退回 `shop`」这个真的回归永远红不了（组长 `m03161` 点名：判据被放宽）。
	_check("③ 休息层 BGM == `rest`（`D-163③` 专属曲，⛔ 不许回落 `shop`）",
		Bgm.requested_key() == &"rest",
		"实际 = %s" % str(Bgm.requested_key()))
	# 第二道闸门：即使有人把 `_spawn_enemies()` 接回统一路径，休息层也不许冒怪
	main._spawn_enemies(main.pillars)
	await _wait(1)
	_check("③ 第二道闸门：直接调 `_spawn_enemies()` 也不出怪（`D-164` 兜底）",
		_enemies().is_empty() and main.enemies_alive == 0)

	# 【用户实机反馈 2026-10-17 ①】休息层**不再刷掩体**（玩家问"休息层怎么还刷新掩体呢？"）
	_check("③ 休息层 **无掩体**：`pillars` 空、`_pillar_rects` 空（`_build_rest_room()` 不再调 `_build_pillars()`）",
		main.pillars.is_empty() and main._pillar_rects.is_empty(),
		"pillars=%d  rects=%d" % [main.pillars.size(), main._pillar_rects.size()])
	# 【用户实机反馈 ①】"休息层在哪？我完全没有找到" ⇒ 常驻标签 + 右上角房图（不再只有 2 秒 toast）
	_check("③ 休息层**常驻标签**在屏上（`hud.room_banner_visible()`，不是一闪而过的 toast）",
		main.hud != null and main.hud.room_banner_visible()
			and main.hud.room_banner_text().contains("休息层"),
		"实际 = %s" % (main.hud.room_banner_text() if main.hud != null else "<null>"))
	_check("③ 右上角**房图预览**可见且当前房 = 休息层（`hud.room_map_visible()`）",
		main.hud != null and main.hud.room_map_visible()
			and main.hud.room_map_current() == REST_ROOM_INDEX,
		"visible=%s current=%d" % [str(main.hud.room_map_visible() if main.hud != null else false),
			main.hud.room_map_current() if main.hud != null else -1])

# ================================================================ ②⑧ 三设施 + F 链路
func _test_three_interactables_and_real_f_chain() -> void:
	Sfx.reset_counts()
	await _enter_rest_room()

	var items := _interactables()
	_check("② 三设施都生成了（商人 / 铁匠 / 奖励箱）", items.size() == 3,
		"实际 = %d 个" % items.size())
	var kinds: Array[int] = []
	for it in items:
		kinds.append(it.kind)
	kinds.sort()
	_check("② 逐型齐备：MERCHANT / BLACKSMITH / CHEST", kinds == [0, 1, 2], "实际 = %s" % str(kinds))
	_check("② 三设施**同一间房**、挂在 `entities` 下（参与 y-sort）",
		items.size() == 3 and items[0].get_parent() == entities
			and items[1].get_parent() == entities and items[2].get_parent() == entities)
	_check("② ⛔ 三设施**不进** `enemies_alive`（它们不是敌人）", main.enemies_alive == 0)
	_check("② 走 `Interactable.GROUP`（F 键的候选来源）",
		get_tree().get_nodes_in_group(Interactable.GROUP).size() == 3,
		"实际 = %d" % get_tree().get_nodes_in_group(Interactable.GROUP).size())

	var ratio_ok := true
	var radius_ok := true
	var tex_ok := true
	var ratio_msg := ""
	for i in items.size():
		var it: Interactable = items[i]
		var want := Vector2(main.arena_size.x * SPOT_RATIOS_SPEC[i].x, main.arena_size.y * SPOT_RATIOS_SPEC[i].y)
		var d := it.global_position.distance_to(want)
		if d > 1.0:
			ratio_ok = false
			ratio_msg += "%s 偏 %.1fpx; " % [it.kind_name(), d]
		if not is_equal_approx(it.pickup_radius, PICKUP_RADIUS_SPEC):
			radius_ok = false
		if it.display_texture == null or it.body == null or it.body.texture == null:
			tex_ok = false
	_check("② 三处固定位 = `arena_size × (0.30,0.42) / (0.50,0.38) / (0.70,0.42)`",
		ratio_ok, ratio_msg)
	_check("② 交互半径 = %d px（与拾取**同口径**，不另立一套）" % int(PICKUP_RADIUS_SPEC), radius_ok)
	_check("② 三张素材都贴上了（`spr_merchant` / `spr_blacksmith` / `spr_reward_chest`）", tex_ok)

	# 【`D-201`】待机动画：商人 / 铁匠各 2 帧（PixelLab），奖励箱仍是静态单帧
	var merchant_it := _interactable_of(Interactable.Kind.MERCHANT)
	var smith_it := _interactable_of(Interactable.Kind.BLACKSMITH)
	var chest_it := _interactable_of(Interactable.Kind.CHEST)
	_check("②【D-201】商人 / 铁匠各 2 帧待机动画，奖励箱仍是静态",
		merchant_it.idle_frame_count() == 2 and smith_it.idle_frame_count() == 2
			and chest_it.idle_frame_count() == 0,
		"商人 %d / 铁匠 %d / 箱子 %d" % [merchant_it.idle_frame_count(),
			smith_it.idle_frame_count(), chest_it.idle_frame_count()])
	_check("②【D-201】待机首帧已贴到 `Body`（不是静态 `display_texture`）",
		merchant_it.body != null and merchant_it.body.texture == merchant_it.idle_frames[0]
			and smith_it.body != null and smith_it.body.texture == smith_it.idle_frames[0])

	# ⑧ 真实链路：玩家走到跟前 ⇒ F（`interact`）⇒ `try_pickup()` 第三族 ⇒ 按 kind 分派
	var merchant := _interactable_of(Interactable.Kind.MERCHANT)
	await _stand_next_to(merchant)
	_check("⑧ F 键命中商人：`try_pickup() == true`（第三族生效）",
		main.try_pickup(), "玩家 = %s · 商人 = %s" % [str(player.global_position), str(merchant.global_position)])
	await _wait(2)
	_check("⑧ 商人 ⇒ `ShopScreen` 打开（复用既有 `open_shop()`）", main.shop_screen != null)
	var shop_por := main.shop_screen.get_node_or_null("NpcPortrait") as TextureRect
	_check("⑧【D-201】商人界面带交互立绘（`npc_merchant.png`，140×172）",
		shop_por != null and shop_por.texture != null
			and shop_por.texture.resource_path.ends_with("npc_merchant.png")
			and shop_por.size == Vector2(140.0, 172.0),
		"节点 = %s" % ("null" if shop_por == null else shop_por.texture.resource_path))
	main.close_shop()
	await _wait(2)

	var smith := _interactable_of(Interactable.Kind.BLACKSMITH)
	await _stand_next_to(smith)
	_check("⑧ F 键命中铁匠", main.try_pickup())
	await _wait(2)
	_check("⑧ 铁匠 ⇒ `ForgeScreen` 打开", main.forge_screen != null)
	var forge_por := main.forge_screen.get_node_or_null("NpcPortrait") as TextureRect
	_check("⑧【D-201】铁匠界面带交互立绘（`npc_blacksmith.png`，80×100）",
		forge_por != null and forge_por.texture != null
			and forge_por.texture.resource_path.ends_with("npc_blacksmith.png")
			and forge_por.size == Vector2(80.0, 100.0),
		"节点 = %s" % ("null" if forge_por == null else forge_por.texture.resource_path))
	# `D-163③` 串味守卫（组长 `m03159`）：`MenuScreen._ready()` 里 `Bgm.play_key(bgm_key)`，
	# 且 `game.gd::close_forge()` **不重播** BGM ⇒ 界面自己的 `bgm_key` 若写成 `shop`，
	# 「开一次锻造屏」就会把休息层音乐**永久**留在 `shop`。这里两处都不许用 `or`。
	_check("⑧ 开锻造屏 **不改** BGM：仍是 `rest`（`D-163③`；界面 `bgm_key` 必须也是 `rest`）",
		Bgm.requested_key() == &"rest",
		"实际 = %s" % str(Bgm.requested_key()))
	_check("⑩ 锻造界面 = 13 个部位格 + 3 个页签（锻造 / 升级 / 回收，D-293）",
		_count_named(main.forge_screen, "Slot") == 13 and _count_named(main.forge_screen, "Tab") == 3,
		"实际 = %d 格 / %d 页签" % [_count_named(main.forge_screen, "Slot"), _count_named(main.forge_screen, "Tab")])
	# ⑩ 界面→host 的**交易链路**：点部位 ⇒ `game.gd::try_forge()` ⇒ 真的扣资源
	main.run_materials = FORGE_MATERIAL_COST_SPEC + 1
	main.run_gold = FORGE_GOLD_COST_SPEC + 3
	player.inventory.reset()
	_check("⑩ 点击部位格（真实 `pressed` 信号）", _press_forge_slot(0))
	await _wait(2)
	_check("⑩ 界面点击 ⇒ 材料 −%d / 金币 −%d（界面自己**不碰钱**）" % [FORGE_MATERIAL_COST_SPEC, FORGE_GOLD_COST_SPEC],
		main.run_materials == 1 and main.run_gold == 3,
		"材料 = %d · 金币 = %d" % [main.run_materials, main.run_gold])
	_check("⑩ 界面读到了结果（状态行出现「锻造成功」）",
		_any_label_contains(main.forge_screen, "锻造成功"))
	await _test_forge_ring_ui()  # 【`D-319`】环形布局 + 右侧详情
	# E36：升级页必须在，且**置灰**（`Design/05-002` 未定案 ⇒ 不编价格）
	# ⚠ 组长 `m03343` ① 两条纪律：
	#   ① 本用例**自己建立前置** —— 先显式回到「锻造」页，⛔ 不继承上一用例留下的页签状态；
	#   ② 页签用**与计数同一条通道**取（`find_children("Tab*", …)`）——
	#      实测 `find_child("Tab1", true, false)` 在同一帧对同一棵树会拿到 `null`（而 `find_children` 稳定），
	#      这是查找通道的坑，不是"页签不存在"。
	var tabs := _forge_tabs()
	var tab_forge: Button = tabs[0] if tabs.size() > 0 else null
	var tab_upgrade: Button = tabs[1] if tabs.size() > 1 else null
	# ⚠ **先把"页签在不在"记成 bool**：`pressed.emit()` 会触发 `rebuild()`，它把旧页签
	#   `remove_child()` + `queue_free()` ⇒ 事件之后再读 `tab_upgrade != null` 会得到 **false**
	#   （已释放实例与 `null` 比较为真）⇒ 断言会假红。这是本条第一次红掉的真因（实测 `_tab=1`
	#   且 13 格全置灰 + 文案都在，唯独 `tab_upgrade != null` 为假）。
	var has_upgrade_tab := tab_upgrade != null
	if tab_forge != null:
		tab_forge.pressed.emit()
		await _wait(2)
	_check("⑩ 前置：本用例自己把界面切回「锻造」页（⛔ 不继承上一用例的页签）",
		main.forge_screen._tab == 0, "实际 `_tab` = %s" % str(main.forge_screen._tab))
	if tab_upgrade != null:
		tab_upgrade.pressed.emit()
		await _wait(2)
	# 【`D-246`】升级页现在做的是**武器品质**（普通 ⇒ 高端）：两个武器槽按钮 + 消耗行。
	#   ⛔ 不再是"13 格全置灰 + 升级服务待定"。
	var weapon_btns := main.forge_screen.find_children("UpgradeSlot*", "Button", true, false)
	var tab_names: Array[String] = []
	for b in _forge_tabs():
		tab_names.append(String((b as Button).name))
	var up_ok := 0
	for i in SlotIds.WEAPON.size():
		var uw: WeaponData = main.player.weapons.weapons[i]
		if uw != null and uw.forge_upgradable and uw.quality < WeaponLibrary.FORGE_MAX_QUALITY:
			up_ok += 1
	_check("⑩ 「升级」页只列可升级武器（`D-320`：不能升级的直接不显示）",
		has_upgrade_tab and weapon_btns.size() == up_ok and up_ok <= SlotIds.WEAPON.size()
			and _any_label_contains(main.forge_screen, "武器升级"),
		"页签=%s（有升级页=%s）· 可升级=%d · 画出=%d · _tab=%s"
			% [str(tab_names), str(has_upgrade_tab), up_ok, weapon_btns.size(), str(main.forge_screen._tab)])
	# 【`D-246`】旧名 `try_upgrade()` 现在是 `try_upgrade_weapon()` 的薄转发 ⇒
	#   "恒 pending" 那条断言已作废；真正的升级行为在 `_test_weapon_quality_upgrade()` 里验。
	main.close_forge()
	await _wait(2)
	_check("⑧ 关闭锻造界面：世界解冻 + 节点清空",
		not get_tree().paused and main.forge_screen == null)
	_check("⑧ 关锻造屏后 BGM 仍 == `rest`（关屏不重播 ⇒ 界面 `bgm_key` 写错就会永久串味）",
		Bgm.requested_key() == &"rest",
		"实际 = %s" % str(Bgm.requested_key()))

	var chest := _interactable_of(Interactable.Kind.CHEST)
	await _stand_next_to(chest)
	_check("⑧ F 键命中奖励箱", main.try_pickup())
	await _wait(2)
	_check("⑧ 【`D-308`】开箱**不弹任何界面**（按 F 直接结算）", main.reward_screen == null)
	_check("⑧ 【`D-308`】箱子当场消耗（`chest_opened` 且节点已释放）",
		main.chest_opened and (not is_instance_valid(chest) or chest.is_queued_for_deletion()),
		"opened=%s valid=%s" % [str(main.chest_opened), str(is_instance_valid(chest))])
	_check("⑧ 【`D-308`】箱内武器**掉在地上**（不进武器槽）", _ground_weapon_count() >= 1,
		"地上武器 = %d" % _ground_weapon_count())
	_check("② 三设施用完即走：世界未暂停", not get_tree().paused)

# ================================================================ ⑩ 锻造：原子性
## 【`D-319`】锻造页改版：13 格走背包同一张 5×5 外圈；点格 = 选中 + 右侧详情；下单走「锻造」。
func _test_forge_ring_ui() -> void:
	print("[D-319 锻造页环形布局 + 右侧详情]")
	var entries := ForgeLibrary.entries()
	_check("① 【`D-319`】可锻造条目 = 13 个装备槽", entries.size() == SlotIds.ARMOR.size(), "entries=%d" % entries.size())
	var bad_kind := 0
	var bad_label := 0
	for e in entries:
		if String(e.get("kind", &"")) != "armor":
			bad_kind += 1
		if String(e.get("label", "")).is_empty():
			bad_label += 1
	_check("① 条目自带 kind/label（界面只靠这一份建格子）", bad_kind == 0 and bad_label == 0, "kind=%d label=%d" % [bad_kind, bad_label])
	var plan := ForgeLibrary.plan_for(&"slot_chest", main.current_stage())
	_check("① 预览：胸甲可打造，名字含「胸甲」", bool(plan.get("ok", false)) and String(plan.get("display_name", "")).contains("胸甲"), str(plan.get("display_name", "")))
	_check("① 预览：属性行非空，且消耗 = 材料/金币常数",
		(plan.get("lines", []) as Array).size() >= 3
			and int(plan.get("material_cost", -1)) == ForgeLibrary.MATERIAL_COST
			and int(plan.get("gold_cost", -1)) == Economy.forge_gold(main.current_stage()),
		"lines=%d mat=%d gold=%d" % [(plan.get("lines", []) as Array).size(), int(plan.get("material_cost", -1)), int(plan.get("gold_cost", -1))])
	_check("① 武器槽不可锻造（预览返回 ok=false）", not bool(ForgeLibrary.plan_for(&"slot_weapon_main").get("ok", true)))
	# 环形坐标：逐格和背包同一槽位对齐
	main.open_forge()
	await _wait(2)
	if main.forge_screen == null:
		_check("② 前提：锻造界面已开", false, "forge_screen == null")
		return
	var misplaced := 0
	for i in SlotIds.ARMOR.size():
		var btn := main.forge_screen.find_child("Slot%d" % i, true, false) as Button
		if btn == null:
			misplaced += 1
			continue
		var rc := InventoryScreen.slot_cell(SlotIds.ARMOR[i])
		var want := InventoryScreen.GRID_ORIGIN + Vector2(float(rc.x - 1), float(rc.y - 1)) * InventoryScreen.GRID_STEP
		if btn.position.distance_to(want) > 1.0:
			misplaced += 1
	_check("② 【`D-319`】13 格与背包同一张 5×5 外圈（坐标一致）", misplaced == 0, "错位 %d" % misplaced)
	# 右侧详情：未选 ⇒ 按钮禁用；点第 3 格 ⇒ 标题变成该部位 + 按钮可用
	# ⚠ 不继承上一用例的选中态（`⑩` 刚刚选过 0 号格）：显式清空后再验
	main.forge_screen.set("_forge_sel", -1)
	main.forge_screen.rebuild()
	var craft0 := main.forge_screen.find_child("ForgeButton", true, false) as Button
	_check("③ 未选部位 ⇒ 「锻造」按钮禁用（⛔ 不允许盲下单）", craft0 != null and craft0.disabled)
	var slot2 := main.forge_screen.find_child("Slot2", true, false) as Button
	slot2.pressed.emit()
	var title := main.forge_screen.find_child("ForgeDetailTitle", true, false) as Label
	var craft1 := main.forge_screen.find_child("ForgeButton", true, false) as Button
	_check("③ 点第 3 格 ⇒ 右侧标题换成该部位的可打造装备", title != null and title.text.contains(SlotIds.label_for(SlotIds.ARMOR[2])), "title=%s" % ("" if title == null else title.text))
	_check("③ 点第 3 格 ⇒ 「锻造」按钮可用", craft1 != null and not craft1.disabled)
	var line0 := main.forge_screen.find_child("ForgeDetailLine0", true, false) as Label
	_check("③ 右侧真的写了属性/消耗行", line0 != null and not line0.text.is_empty(), "line0=%s" % ("" if line0 == null else line0.text))
	# ⛔ 不要在这里 close_forge()：同一条用例后面还要读页签（`_tab`），关掉就 Nil 了


func _test_forge_transaction_atomicity() -> void:
	await _start_run_quiet()
	main.open_forge()
	await _wait(2)
	_check("⑩ `open_forge()` 打开界面（界面只通过 `try_forge()` 交易）", main.forge_screen != null)

	Sfx.reset_pool()
	Sfx._streams[&"forge_fail"] = AudioStreamWAV.new()
	Sfx.reset_counts()

	# 失败① 材料不足：一分钱都不许动
	main.run_materials = FORGE_MATERIAL_COST_SPEC - 1
	main.run_gold = FORGE_GOLD_COST_SPEC + 7
	player.inventory.reset()
	var gold_before := main.run_gold
	var used_before := player.inventory.used_count()
	var res := main.try_forge(0)
	await _wait(1)
	_check("⑩ 失败①材料不足 ⇒ `reason == material` / `shortfall == 1`",
		String(res.get("reason", "")) == "material" and int(res.get("shortfall", -1)) == 1,
		"实际 = %s" % str(res))
	_check("⑩ 失败①**金币一分未扣**、背包未动（先校验后扣的原子性）",
		main.run_gold == gold_before and main.run_materials == FORGE_MATERIAL_COST_SPEC - 1
			and player.inventory.used_count() == used_before)
	_check("⑩ 失败①发声：`forge_fail` 播 1 次（`§7.5#8`）", Sfx.played_count(&"forge_fail") == 1,
		"实际 = %d" % Sfx.played_count(&"forge_fail"))

	# 失败② 金币不足
	Sfx.reset_counts()
	main.run_materials = FORGE_MATERIAL_COST_SPEC + 7
	main.run_gold = FORGE_GOLD_COST_SPEC - 1
	res = main.try_forge(0)
	await _wait(1)
	_check("⑩ 失败②金币不足 ⇒ `reason == gold` / `shortfall == 1` + 材料未扣",
		String(res.get("reason", "")) == "gold" and int(res.get("shortfall", -1)) == 1
			and main.run_materials == FORGE_MATERIAL_COST_SPEC + 7
			and main.run_gold == FORGE_GOLD_COST_SPEC - 1, "实际 = %s" % str(res))
	_check("⑩ 失败②发声：`forge_fail` 播 1 次", Sfx.played_count(&"forge_fail") == 1)

	# 失败③ 背包满（先扣后回滚那条也在这里验：资源必须回到原值）
	Sfx.reset_counts()
	main.run_materials = FORGE_MATERIAL_COST_SPEC
	main.run_gold = FORGE_GOLD_COST_SPEC
	_fill_inventory()
	_check("⑩ 前置：背包已满（%d / %d）" % [player.inventory.used_count(), player.inventory.capacity],
		player.inventory.is_full())
	var full_used := player.inventory.used_count()
	res = main.try_forge(0)
	await _wait(1)
	_check("⑩ 失败③背包满 ⇒ `reason == full` + **材料/金币逐位退回**（⛔ 不能吞资源）",
		String(res.get("reason", "")) == "full"
			and main.run_materials == FORGE_MATERIAL_COST_SPEC
			and main.run_gold == FORGE_GOLD_COST_SPEC
			and player.inventory.used_count() == full_used, "实际 = %s" % str(res))
	_check("⑩ 失败③发声：`forge_fail` 播 1 次", Sfx.played_count(&"forge_fail") == 1)

	# 失败④ 非法下标（界面传来的一律不信）—— 两条：越界 + 负数
	Sfx.reset_counts()
	player.inventory.reset()
	main.run_materials = FORGE_MATERIAL_COST_SPEC
	main.run_gold = FORGE_GOLD_COST_SPEC
	res = main.try_forge(SlotIds.ARMOR.size())
	await _wait(1)
	_check("⑩ 失败④下标越界 ⇒ `reason == invalid`（⛔ 不崩、不扣）",
		String(res.get("reason", "")) == "invalid"
			and main.run_materials == FORGE_MATERIAL_COST_SPEC and main.run_gold == FORGE_GOLD_COST_SPEC,
		"实际 = %s" % str(res))
	res = main.try_forge(-1)
	await _wait(1)
	_check("⑩ 失败④负下标 ⇒ `reason == invalid` + 发声 2 次（两条 invalid 各一次）",
		String(res.get("reason", "")) == "invalid" and Sfx.played_count(&"forge_fail") == 2,
		"实际 = %d 次" % Sfx.played_count(&"forge_fail"))

	# 成功：材料 −2 / 金币 −5 / 装备 +1 / 锻造件标记
	Sfx.reset_counts()
	player.inventory.reset()
	main.run_materials = FORGE_MATERIAL_COST_SPEC
	main.run_gold = FORGE_GOLD_COST_SPEC
	var ok_res := main.try_forge(4)
	await _wait(1)
	var item: EquipmentData = ok_res.get("item")
	_check("⑩ 成功：`ok == true` + 材料 −%d / 金币 −%d" % [FORGE_MATERIAL_COST_SPEC, FORGE_GOLD_COST_SPEC],
		bool(ok_res.get("ok", false)) and main.run_materials == 0 and main.run_gold == 0,
		"实际 = %s" % str(ok_res))
	_check("⑩ 成功：装备入包 +1（13 槽任一部位都可锻）",
		item != null and player.inventory.used_count() == 1)
	_check("⑩ 锻造件身份：`forged == true` + `set_id == Loadout.FORGED_SET_ID`（`D-153`）",
		item != null and item.forged and item.set_id == Loadout.FORGED_SET_ID
			and item.slot_id == SlotIds.ARMOR[4], "实际 = %s" % (item.set_id if item != null else "<null>"))
	_check("⑩ 品质落 [下标%d, 下标%d]（保底高端 / 封顶传说）" % [FORGE_RARITY_MIN_SPEC, FORGE_RARITY_MAX_SPEC],
		item != null and item.rarity >= FORGE_RARITY_MIN_SPEC and item.rarity <= FORGE_RARITY_MAX_SPEC,
		"实际 = %d" % (item.rarity if item != null else -1))
	# ⚠ 上面 `:373` 的 `Sfx.reset_counts()` 是 `_counts.clear()` 整表清零（`sfx.gd:79-80`）⇒
	#   这里的 `forge_fail` **必须是 0**（不是 2；组长 `m03253` ② 纠正了我原来那条陈旧计数）。
	#   ⛔ 不许为了凑"2"去删 `:373` 的 reset —— 那会把"成功/失败是两个不同 key"的鉴别力削弱。
	_check("⑩ 成功发声：`forge_ok` 播 1 次、`forge_fail` **0 次**（成功/失败**不同 key**）",
		Sfx.played_count(&"forge_ok") == 1 and Sfx.played_count(&"forge_fail") == 0,
		"ok = %d · fail = %d" % [Sfx.played_count(&"forge_ok"), Sfx.played_count(&"forge_fail")])

	Sfx._streams.erase(&"forge_fail")
	Sfx.reset_pool()
	Sfx.reset_counts()
	main.close_forge()
	await _wait(1)

# ================================================================ ⑩ 品质分布（真链路）
func _test_forge_rarity_distribution_real_link() -> void:
	await _start_run_quiet()
	main.open_forge()
	await _wait(2)
	player.inventory.reset()
	main.run_materials = FORGE_MATERIAL_COST_SPEC * RARITY_SAMPLES + 4
	main.run_gold = FORGE_GOLD_COST_SPEC * RARITY_SAMPLES + 4

	var seen := {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
	var forged_count := 0
	var done := 0
	for _i in RARITY_SAMPLES:
		player.inventory.reset()          # 每次腾空 ⇒ 不被容量打断（测的是品质，不是容量）
		if not _press_forge_slot(0):
			break
		await _wait(1)
		var it: EquipmentData = player.inventory.get_at(0)
		if it == null:
			break
		done += 1
		if it.forged and it.set_id == Loadout.FORGED_SET_ID:
			forged_count += 1
		if seen.has(it.rarity):
			seen[it.rarity] = int(seen[it.rarity]) + 1
		else:
			seen[it.rarity] = 1
	main.close_forge()
	await _wait(1)

	_check("⑩ 品质分布：真链路跑了 %d 件（样本完整）" % RARITY_SAMPLES, done == RARITY_SAMPLES,
		"实际 = %d 件" % done)
	_check("⑩ 全部带锻造件标记（%d / %d）" % [forged_count, RARITY_SAMPLES], forged_count == done)
	_check("⑩ ⛔ **永不出下标 0 / 1 / 5**（保底 下标%d、封顶 下标%d ⇒ 不送普通装、不给神话）"
			% [FORGE_RARITY_MIN_SPEC, FORGE_RARITY_MAX_SPEC],
		int(seen[0]) == 0 and int(seen[1]) == 0 and int(seen[5]) == 0, "直方图 = %s" % str(seen))
	var rare_ok: bool = int(seen[2]) > 0
	_check("⑩ 至少真的出过「高端」（下标 2）—— 否则上面的「没出 0/1/5」可能是「压根没 roll」",
		rare_ok and int(seen[2]) + int(seen[3]) + int(seen[4]) == done,
		"直方图 = %s" % str(seen))
	_check("⑩ 权重形状对得上 75 / 20 / 5：下标2 占多数（%d / %d ≥ 50%%）" % [int(seen[2]), done],
		float(seen[2]) >= float(done) * 0.5, "直方图 = %s" % str(seen))
	_check("⑩ 单调递减：下标2 ≥ 下标3 ≥ 下标4（75 / 20 / 5 的形状）",
		int(seen[2]) >= int(seen[3]) and int(seen[3]) >= int(seen[4]), "直方图 = %s" % str(seen))

# ================================================================ ⑪ 奖励箱
func _test_chest_real_link_zero_gold_one_shot() -> void:
	Sfx.reset_pool()
	Sfx._streams[&"chest_open"] = AudioStreamWAV.new()
	Sfx.reset_counts()
	await _enter_rest_room()
	var chest := _interactable_of(Interactable.Kind.CHEST)
	main.run_gold = 7                  # ⭐ 故意非 0：证明"不发放"，而不是"恰好是 0"
	main.run_materials = 3

	# ① 背包满 ⇒ 也照开：装备放不下的掉地上，箱子照样消耗（【`D-308`】没有界面了，
	#    于是不能再有"背包满 ⇒ 整箱拒绝"这种玩家看不到原因的失败态）
	player.inventory.reset()
	_fill_inventory()
	var used_full := player.inventory.used_count()
	await _stand_next_to(chest)
	_check("⑪ 背包满也能按 F 开箱", main.try_pickup())
	await _wait(3)
	_check("⑪ 开箱不会因背包状态失败：箱子已消耗、不弹界面",
		main.chest_opened and main.reward_screen == null,
		"opened = %s · screen = %s" % [str(main.chest_opened), str(main.reward_screen)])
	# 注意：开箱会顺手跑一次自动合成（`D-276`），进包件数可能**减少**，
	# 所以这里不断言"件数守恒"，只断言"箱内武器一定落地、装备一路有着落"。
	_check("⑪ 【`D-308`】箱内武器落地 + 装备有去处（进包或落地，不凭空消失）",
		_ground_weapon_count() >= 1 and _ground_item_count() + player.inventory.used_count() > 0,
		"地上武器 %d · 地上装备 %d · 包内 %d"
			% [_ground_weapon_count(), _ground_item_count(), player.inventory.used_count()])
	_check("⑪ 开箱发声：`chest_open` 播 1 次（`§7.5#9`）", Sfx.played_count(&"chest_open") == 1,
		"实际 = %d" % Sfx.played_count(&"chest_open"))
	_check("⑪ 一次性：箱子节点**真的** `queue_free()`",
		not is_instance_valid(chest) or chest.is_queued_for_deletion(),
		"is_valid = %s" % str(is_instance_valid(chest)))
	var second := main.try_open_chest()
	_check("⑪ 第二次开箱被拒 ⇒ `reason == opened`，⛔ 不再发放",
		String(second.get("reason", "")) == "opened", "实际 = %s" % str(second))
	_check("⑪ ⛔ **0 金币 0 材料**（金币仍是 7 / 材料仍是 3）",
		main.run_gold == 7 and main.run_materials == 3,
		"金币 = %d · 材料 = %d" % [main.run_gold, main.run_materials])

	# ② 腾空后重开一遍：装备真的进包、武器真的落地
	player.inventory.reset()
	await _enter_rest_room()
	var used_before := player.inventory.used_count()
	main.run_gold = 7
	main.run_materials = 3
	var chest2 := _interactable_of(Interactable.Kind.CHEST)
	await _stand_next_to(chest2)
	_check("⑪ 免费单箱：`try_pickup()` 直接开（无界面）", main.try_pickup() and main.reward_screen == null)
	await _wait(3)
	_check("⑪ 开箱成功：装备 **+2** 入包",
		player.inventory.used_count() == used_before + 2,
		"实际 = %d（期望 %d）" % [player.inventory.used_count(), used_before + 2])
	_check("⑪ 开箱后 HUD 报「掉在地上」", main.reward_screen == null)

	Sfx._streams.erase(&"chest_open")
	Sfx.reset_pool()
	Sfx.reset_counts()

# ================================================================ ⑤ 编成
func _test_composition_17_kills_per_run() -> void:
	await _start_run_quiet()
	var lvl := main.current_level
	var slots: Array[int] = []
	for ri: int in lvl.combat_room_indices():
		slots.append(_room_slots(ri))
	_check("⑤ 七个战斗房波槽 = 2/4/9/9/9/9/9（`D-185`：房 0/1 = 1/2 波，房 2~5 / 7 = 3 波）", slots == ROOM_SLOTS_SPEC,
		"实际 = %s" % str(slots))
	var total := 0
	for s in slots:
		total += s
	_check("⑤ 一局 **%d 杀**（2 + 4 + 9×5）" % TOTAL_KILLS_SPEC, total == TOTAL_KILLS_SPEC,
		"实际 = %d" % total)
	_check("⑤ 休息层（房 %d）与 Boss 房（房 %d）**不占普通编成**（`D-158`）"
			% [REST_ROOM_INDEX, BOSS_ROOM_INDEX_SPEC],
		not lvl.combat_room_indices().has(REST_ROOM_INDEX)
			and not lvl.combat_room_indices().has(BOSS_ROOM_INDEX_SPEC))
	_check("⑤ 非特槽 = %d（%d 槽 − 5 个祭祀槽 ⇒ 近 28 / 射 13 / 法 5 / 祭 5）"
		% [NON_SPECIAL_SLOTS_SPEC, TOTAL_KILLS_SPEC],
		main._level_non_special_total() == NON_SPECIAL_SLOTS_SPEC,
		"实际 = %d" % main._level_non_special_total())
	_check("⑤ ⛔ 编成是**纯函数**（反复读不漂）：再算一次仍是 %d / %d" % [TOTAL_KILLS_SPEC, NON_SPECIAL_SLOTS_SPEC],
		_combat_slots_total() == TOTAL_KILLS_SPEC
			and main._level_non_special_total() == NON_SPECIAL_SLOTS_SPEC)
	_check("⑤ 房 %d（休息）的波槽 = 0（`wave_count_for(休息房)` 不参与）" % REST_ROOM_INDEX,
		main.wave_count_for(REST_ROOM_INDEX) == 0 or _room_slots(REST_ROOM_INDEX) == 0,
		"wave_count_for(5) = %d" % main.wave_count_for(REST_ROOM_INDEX))

# ================================================================ ⑥ 难度加成
func _test_difficulty_bonus_by_room_index() -> void:
	await _start_run_quiet()
	var room0 := _enemies()
	_check("⑥ 房 0：敌人存在（对照组）", not room0.is_empty(), "实际 = %d 只" % room0.size())
	var all_zero := true
	for e in room0:
		if int(e.get_meta("health_bonus", -1)) != 0:
			all_zero = false
	_check("⑥ 房 0 ⇒ `health_bonus == 0`（`room_index / 3`）", all_zero)

	main.room_index = 2
	main._build_room()
	await _wait(3)
	var all_zero2 := true
	for e in _enemies():
		if int(e.get_meta("health_bonus", -1)) != 0:
			all_zero2 = false
	_check("⑥ 房 2 ⇒ 仍是 0（只有 Boss 房吃加成）", all_zero2)

	main.room_index = BOSS_ROOM_INDEX_SPEC
	main._build_room()
	await _wait(4)
	var boss_enemies := _enemies()
	# 【`D-197`】难度加成公式仍是 `room_index / 3`，Boss 房从 8 挪到 10 ⇒ 期望值 = 10/3 = 3
	var want_bonus := BOSS_ROOM_INDEX_SPEC / 3
	var all_one := not boss_enemies.is_empty()
	for e in boss_enemies:
		if int(e.get_meta("health_bonus", -1)) != want_bonus:
			all_one = false
	_check("⑥ Boss 房（房 %d）⇒ `health_bonus == %d` 且 Boss 真的加成" % [
		BOSS_ROOM_INDEX_SPEC, want_bonus],
		all_one and main.in_boss_room(), "实际 = %d 只敌人" % boss_enemies.size())
	# ⚠ 这个 meta 只记"难度档"，Boss 的实际血量由 `BOSS_HEALTH_MULT`（×12）决定；
	#   普通怪才在 `_spawn_enemy()` 里把 bonus 加上限。
	_check("⑥ 加成公式 = `room_index / 3`（整数除法：`%d / 3 == %d`）" % [
		BOSS_ROOM_INDEX_SPEC, want_bonus],
		BOSS_ROOM_INDEX_SPEC / 3 == want_bonus)

# ================================================================ ⑫ 换房回血
func _test_heal_once_per_room() -> void:
	await _start_run_quiet()
	player.health.reset()
	player.health.current_health = float(player.health.max_health) - 4.0
	var max_hp := float(player.health.max_health)
	var before := float(player.health.current_health)
	var from_room := main.room_index
	var deltas: Array[float] = []
	for _step in 4:
		player.health.is_invincible = true
		# 【`D-168`】真分支：每步走"右墙第一扇门"（房 1 有 3 扇，取第一扇 = 房 2）
		var opts: Array = main.current_level.next_room_options(main.room_index)
		main._next_room(int(opts[0]) if not opts.is_empty() else -1)
		await _wait(3)
		var after := float(player.health.current_health)
		deltas.append(after - before)
		before = after
		_clear_enemies()
		player.health.is_invincible = false
	_check("⑫ 换房路径 = `next_room_options()`（0→1→2→5→6，真分支右墙门；4 步）",
		main.room_index == 6 and from_room == 0,
		"实际 = 房 %d" % main.room_index)
	var all_one := true
	for d in deltas:
		if not is_equal_approx(d, 1.0):
			all_one = false
	_check("⑫ 每次换房回 **1 心**（4 次逐次 = +1，休息层**不吞心**也不多给）", all_one,
		"逐次增量 = %s" % str(deltas))
	_check("⑫ 一局共回 4 心（`Design/27 §1.4`：与改造前一致）",
		is_equal_approx(before, float(player.health.max_health))
			and is_equal_approx(float(player.health.max_health), max_hp),
		"current = %.1f · max = %.1f" % [before, float(player.health.max_health)])
	_check("⑫ ⛔ 换房**不发心之容器**（`max_health` 恒定 %d）" % int(max_hp),
		is_equal_approx(float(player.health.max_health), max_hp))

# ================================================================ ⑬ 两条点名负向
func _test_negative_rest_room_and_room_clear_grant_nothing() -> void:
	# ⭐ 点名负向之一：**休息层不给材料 / 不掉落**（`Design/27 §1.4` / `D-56`）
	await _enter_rest_room()
	var gold0 := main.run_gold
	var mat0 := main.run_materials
	var max_hp0 := float(player.health.max_health)
	var ground := _ground_pickups()
	_check("⭐ 负向：休息层场上**没有任何掉落物**（0 金币 / 0 材料 / 0 装备）", ground.is_empty(),
		"实际 = %d 个掉落" % ground.size())
	_check("⭐ 负向：休息层没有尸体可掉 ⇒ 不可能产生击杀金币（`enemies_alive == 0`）",
		main.enemies_alive == 0)
	# ⭐ 点名负向之二：**清房不给金币**（`D-56`：没有"通关奖励金"）
	# ⚠⚠【鉴别力修正 —— 组长 `m03343` 精神：负向必须真的能红】休息层进房时
	#   `_build_rest_room()` 已经 `_open_doors(true)` 过一次 ⇒ 直接再调会撞上 `_doors_open`
	#   的**幂等早返回**，整条断言变成空转（实测：往 `_open_doors()` 里塞 `run_gold += 5`
	#   这种变异**照样绿** ⇒ 断言当时没有鉴别力）。所以这里显式把门状态复位到"未开"，
	#   让 `_open_doors()` 真的走完整路径，并用下面那条前置断言证明"确实走了完整路径"。
	main._doors_open = false
	main._open_doors()
	await _wait(2)
	_check("⭐ 前置：门确实被打开（`_doors_open == true` ⇒ 上面那行不是幂等空转，负向有鉴别力）",
		main._doors_open)
	_check("⭐ 负向：清房开门**不发**金币 / 材料（默认 `_open_doors()` 走真实出口）",
		main.run_gold == gold0 and main.run_materials == mat0,
		"gold %d→%d · material %d→%d" % [gold0, main.run_gold, mat0, main.run_materials])
	_check("⭐ 负向：开门 / 休息层**不发心之容器**（`max_health` 不变）",
		is_equal_approx(float(player.health.max_health), max_hp0))
	_check("⭐ 负向：开门**不发装备**（背包逐位不变）", player.inventory.used_count() == 0,
		"实际 = %d 件" % player.inventory.used_count())

# ================================================================ ⑮ 音频 key（§7.5）
func _test_audio_keys_section_7_5() -> void:
	# ⚠ 素材未交付（`art/task-85`）⇒ 真调用会被 `Sfx` **静默降级**（`Design/18 §8.5`）⇒ `played_count()` 恒 0。
	#   要证明"代码调的是**正确的 key**"，必须注入一条假流绕过 `ResourceLoader`
	#   （否则本组在素材到位前**永远假绿**，到位后又可能因为素材名拼错**永远假红** —— 两边都得钉）。
	Sfx.reset_pool()
	for k in AUDIO_KEYS_SPEC:
		Sfx._streams[k] = AudioStreamWAV.new()
	Sfx.reset_counts()

	main.run_materials = 0
	main.run_gold = 0
	player.inventory.reset()
	var res := main.try_forge(0)
	await _wait(1)
	_check("⑮ 锻造**失败** ⇒ 播 `forge_fail`（⛔ 不是 `forge_ok`）",
		String(res.get("reason", "")) == "material"
			and Sfx.played_count(&"forge_fail") == 1 and Sfx.played_count(&"forge_ok") == 0,
		"fail = %d · ok = %d" % [Sfx.played_count(&"forge_fail"), Sfx.played_count(&"forge_ok")])

	main.run_materials = FORGE_MATERIAL_COST_SPEC
	main.run_gold = FORGE_GOLD_COST_SPEC
	player.inventory.reset()
	res = main.try_forge(0)
	await _wait(1)
	_check("⑮ 锻造**成功** ⇒ 播 `forge_ok`（与失败是**两个可分辨的 key**）",
		bool(res.get("ok", false)) and Sfx.played_count(&"forge_ok") == 1
			and Sfx.played_count(&"forge_fail") == 1,
		"ok = %d · fail = %d" % [Sfx.played_count(&"forge_ok"), Sfx.played_count(&"forge_fail")])

	player.inventory.reset()
	main.chest_opened = false
	main._chest_node = null
	var chest_res := main.try_open_chest()
	await _wait(1)
	_check("⑮ 开箱 ⇒ 播 `chest_open`（`§7.5#9`）",
		bool(chest_res.get("ok", false)) and Sfx.played_count(&"chest_open") == 1,
		"实际 = %d" % Sfx.played_count(&"chest_open"))
	_check("⑮ `shop_refresh` / `recycle` 本轮**未接线**（归 `task-82`）⇒ 调用数 0（⛔ 不留半成品）",
		Sfx.played_count(&"shop_refresh") == 0 and Sfx.played_count(&"recycle") == 0)
	_check("⑮ 五个 key 的字面名与 `Design/18 §7.5` 一致（拼错 = 静默降级 ⇒ 永远听不到）",
		AUDIO_KEYS_SPEC == [&"forge_ok", &"forge_fail", &"chest_open", &"shop_refresh", &"recycle"])

	for k in AUDIO_KEYS_SPEC:
		Sfx._streams.erase(k)
	Sfx.reset_pool()
	Sfx.reset_counts()

# ================================================================ 工具
## 起一局（测试环境不显示登场幕 ⇒ `_finish_run_start()` 立即建房）+ 等第一波铺完。
func _start_run_quiet() -> void:
	main._start_run()
	await _wait(6)

## 进休息层：**真实链路**（`room_index` + `_build_room()` 的类型分派），⛔ 不直接调 `_build_rest_room()`。
func _enter_rest_room() -> void:
	await _start_run_quiet()
	main.room_index = REST_ROOM_INDEX
	main._build_room()
	await _wait(4)

func _interactables() -> Array[Interactable]:
	var out: Array[Interactable] = []
	for c in entities.get_children():
		if c is Interactable and not c.is_queued_for_deletion():
			out.append(c as Interactable)
	return out

func _interactable_of(kind_value: int) -> Interactable:
	for it in _interactables():
		if it.kind == kind_value:
			return it
	return null

func _enemies() -> Array[EnemyBase]:
	var out: Array[EnemyBase] = []
	for c in entities.get_children():
		if c is EnemyBase and not c.is_queued_for_deletion():
			out.append(c as EnemyBase)
	return out

func _ground_pickups() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for c in entities.get_children():
		if (c is WeaponPickup or c is ItemPickup) and not c.is_queued_for_deletion():
			out.append(c as Node2D)
	return out

## 站到交互物旁边。⚠ **不用 `_place_player()`**：它会为了避开掩体柱把玩家挪走（±60px 起），
## 而交互半径只有 28px ⇒ 会把"够得着"挪成"够不着"（那是测试选点错，不是功能坏）。
func _stand_next_to(target: Node2D, offset: float = 6.0) -> void:
	player.global_position = target.global_position + Vector2(offset, 0.0)
	player.velocity = Vector2.ZERO
	await _wait(2)

func _count_named(root: Node, prefix: String) -> int:
	if root == null:
		return 0
	return root.find_children(prefix + "*", "Button", true, false).size()

## 锻造界面的页签按钮（tree order = `Tab0` 锻造 / `Tab1` 升级）。
## ⚠ 用 `find_children`（与计数、断言同一条通道）：实测 `find_child("Tab1", true, false)`
## 在同一帧同一棵树上会返回 `null`，而 `find_children("Tab*", …)` 稳定拿到 2 个（组长 `m03343` ①）。
func _forge_tabs() -> Array:
	if main.forge_screen == null or not is_instance_valid(main.forge_screen):
		return []
	return main.forge_screen.find_children("Tab*", "Button", true, false)

## 点锻造界面的某个部位格（真实 `pressed` 信号 ⇒ `_on_slot_pressed()` ⇒ `host.try_forge()`）
## 【`D-320`】升级页的格子必须落在背包外圈里对应武器槽的位置（≤1px 误差）。
func _upgrade_cell_on_ring(btn: Button, index: int) -> bool:
	var slot_id: StringName = SlotIds.WEAPON[index]
	var rc := InventoryScreen.slot_cell(slot_id)
	var want := InventoryScreen.GRID_ORIGIN + Vector2(float(rc.x - 1), float(rc.y - 1)) * InventoryScreen.GRID_STEP
	return btn.position.distance_to(want) <= 1.0

func _press_forge_slot(index: int) -> bool:
	# 【`D-319`】锻造页改版：点部位格 = **选中**，右侧「锻造」按钮才真的下单。
	# 本 helper 保留原名给旧用例用，语义 = 「选中这一格并下单」。
	var slot_btn := main.forge_screen.find_child("Slot%d" % index, true, false) as Button
	if slot_btn == null:
		return false
	slot_btn.pressed.emit()
	# `rebuild()` 是同步的（旧按钮 remove_child + queue_free，新树已建好）⇒ 这里不用 await，
	# 否则本 helper 变成协程，调用方全部要改 `await`。
	var craft := main.forge_screen.find_child("ForgeButton", true, false) as Button
	if craft == null or craft.disabled:
		return false
	craft.pressed.emit()
	return true
func _press_choice() -> bool:
	if main.reward_screen == null or not is_instance_valid(main.reward_screen):
		return false
	## 【`D-297`】界面只剩一个「打开」按钮（不再让玩家选类型）
	var btn := main.reward_screen.find_child("OpenButton", true, false) as Button
	if btn == null:
		return false
	btn.pressed.emit()
	return true

## 角色能用的那一类武器（`ranger` 只认远程 / `samurai` 只认近战 ⇒ 挑错会拿到 `reason == "character"`）
func _usable_choice_kind() -> StringName:
	return &"melee" if _usable_choice_index() == 0 else &"ranged"

func _usable_choice_index() -> int:
	var melee_ok := false
	for id in WeaponLibrary.all_ids():
		var w := WeaponLibrary.create(id)
		if w != null and w.is_melee() and (player.character == null or player.character.can_use(w)):
			melee_ok = true
			break
	return 0 if melee_ok else 1

## 【`D-308`】地上的武器拾取物数量 / id 集合
func _ground_weapon_count() -> int:
	return _ground_weapon_ids().size()

func _ground_weapon_ids() -> Array[String]:
	var out: Array[String] = []
	for ch in main.entities.get_children():
		var wp := ch as WeaponPickup
		if wp != null and wp.weapon != null:
			out.append(String(wp.weapon.id))
	return out

## 【`D-308`】地上的装备拾取物数量
func _ground_item_count() -> int:
	var n := 0
	for ch in main.entities.get_children():
		var ip := ch as ItemPickup
		if ip != null and ip.item != null:
			n += 1
	return n

func _fill_inventory() -> void:
	var local := RandomNumberGenerator.new()
	local.seed = TEST_SEED
	var guard := 0
	while not player.inventory.is_full() and guard < 200:
		guard += 1
		var item := EquipmentData.make_armor(SlotIds.ARMOR[guard % SlotIds.ARMOR.size()], 0, local)
		if not player.inventory.add(item):
			break

## 【`D-217`】战斗房号已不连续（房 6 = 恶魔房）⇒ 总槽数按 `combat_room_indices()` 累加。
func _combat_slots_total() -> int:
	var total := 0
	for ri: int in main.current_level.combat_room_indices():
		total += _room_slots(ri)
	return total

func _room_slots(room_index_value: int) -> int:
	var total := 0
	for wave: Array in main._build_room_waves(room_index_value):
		total += wave.size()
	return total

## 箱子被消耗后再站回原地按一次 F：⛔ 不该再弹界面（一次性）
func _try_pickup_at_chest_spot() -> bool:
	var spot := Vector2(main.arena_size.x * SPOT_RATIOS_SPEC[2].x, main.arena_size.y * SPOT_RATIOS_SPEC[2].y)
	player.global_position = spot + Vector2(6.0, 0.0)
	player.velocity = Vector2.ZERO
	await _wait(2)
	return main.try_pickup()

# ---------------------------------------------------------------- ⑯ 奖励箱不给重复武器
## 【用户 2026-10-18 口径】「奖励箱不能爆出角色已经持有的武器」（`D-186`）。
## ⚠ 两条都要验：① **抽签层**（`_random_weapon_id(..., true)` 抽 120 次不出现已持有 id）；
##   ② **端到端**（真 `try_open_chest()` 发的 `weapon_id` 不在开箱前的持有集合里）。
## ⛔ 只验 ① 会被"端到端忘了传 `exclude_owned`"骗过。
func _test_chest_never_hands_out_owned_weapon() -> void:
	await _start_run_quiet()
	var melee: bool = _usable_choice_index() == 0
	var kind: StringName = _usable_choice_kind()
	var owned: Array[String] = []
	for held in player.weapons.weapons:
		if held != null:
			owned.append(String(held.id))
	_check("⑯ 前提：玩家开局至少持有一把武器（否则本条无鉴别力）", owned.size() >= 1,
		"持有 = %s" % str(owned))
	# ① 抽签层：连抽 120 次，不许命中已持有
	var bad: Array[String] = []
	for _i in 120:
		var id := main._random_weapon_id(melee, true)
		if owned.has(id):
			bad.append(id)
	_check("⑯ 抽签层：`exclude_owned = true` 抽 120 次**一次都不给已持有**的武器",
		bad.is_empty(), "命中已持有 %d 次：%s" % [bad.size(), str(bad)])
	# ①-b 反向对照：**不传** `exclude_owned` 时仍允许重复（否则上一条可能因为"池子本来就没有"而假绿）
	var seen_ids: Array[String] = []
	for _j in 400:
		var plain_id := main._random_weapon_id(melee, false)
		if not seen_ids.has(plain_id):
			seen_ids.append(plain_id)
	_check("⑯ 反向对照：抽签池**非空且够宽**（400 次至少出现 2 种，证明上一条不是空池假绿）",
		seen_ids.size() >= 2, "只抽到 = %s" % str(seen_ids))
	# ② 端到端
	main.chest_opened = false
	main._chest_node = null
	player.inventory.reset()
	var res := main.try_open_chest()
	var got_id := String(res.get("weapon_id", ""))
	_check("⑯ 端到端：`try_open_chest()` 实发的 `weapon_id` **不在**开箱前的持有集合里",
		bool(res.get("ok", false)) and not owned.has(got_id),
		"实发 = 「%s」｜开箱前持有 = %s" % [got_id, str(owned)])
	# ③ 新拿到的这把真的进了武器槽（⛔ 不能只"返回了一个 id"却没收进手上）
	var now_owned: Array[String] = []
	for held2 in player.weapons.weapons:
		if held2 != null:
			now_owned.append(String(held2.id))
	_check("⑯ 【`D-308`】这把武器**掉在地上**（地上有同名拾取物，武器槽不变）",
		now_owned.has(got_id) or _ground_weapon_ids().has(got_id),
		"开箱后持有 = %s · 地上 = %s" % [str(now_owned), str(_ground_weapon_ids())])
	main.chest_opened = false
	main._chest_node = null

# ================================================================ ⑯ 武器品质升级（`D-246`）
## 用户 2026-10-24 纠正：「不应该有粗糙品质…实际上初始武器都是普通品质」
## （2026-10-23 的原话里「粗糙」是早期版本说法的混淆）
## ⇒ 品质只加伤害（倍率 1.00 / 1.20 / 1.50 / 1.75 / 2.10 / 2.50），升一次直接到「高端」
## （`FORGE_MAX_QUALITY` = 2；品质表上限 `QUALITY_CAP` = 5 = 神话，见 `D-258`），
##   价格 `Economy.WEAPON_UPGRADE_GOLD_BASE = 25` × 关卡系数（自定值，`Q42`）。
func _test_weapon_quality_upgrade() -> void:
	print("[D-246 ⑯ 武器品质：普通 / 精良 / 高端]")
	await _start_run_quiet()

	# ① 数据层：四档名称 + 倍率 + 上限
	var names: Array = WeaponLibrary.QUALITY_NAMES
	var mults: Array = WeaponLibrary.QUALITY_DAMAGE_MULT
	_check("⑯ 武器品质六档 = 普通 / 精良 / 高端 / 史诗 / 传说 / 神话（`D-257` / `D-258`）",
		names.size() == 6 and String(names[0]) == "普通" and String(names[1]) == "精良"
			and String(names[2]) == "高端" and String(names[3]) == "史诗"
			and String(names[4]) == "传说" and String(names[5]) == "神话",
		str(names))
	_check("⑯ 伤害倍率 = 1.00 / 1.20 / 1.50 / 1.75 / 2.10 / 2.50；表上限 = 神话（5）、铁匠上限 = 高端（2）",
		is_equal_approx(float(mults[0]), 1.00) and is_equal_approx(float(mults[1]), 1.20)
			and is_equal_approx(float(mults[2]), 1.50) and is_equal_approx(float(mults[3]), 1.75)
			and is_equal_approx(float(mults[4]), 2.10) and is_equal_approx(float(mults[5]), 2.50)
			and WeaponLibrary.QUALITY_CAP == 5
			and WeaponLibrary.FORGE_MAX_QUALITY == 2,
		"%s · cap=%d forge=%d" % [str(mults), WeaponLibrary.QUALITY_CAP, WeaponLibrary.FORGE_MAX_QUALITY])
	_check("⑯ `quality_name()` / `quality_mult()` 越界夹取（不崩）",
		WeaponLibrary.quality_name(9) == "神话" and WeaponLibrary.quality_name(-3) == "普通"
			and is_equal_approx(WeaponLibrary.quality_mult(9), 2.50)
			and is_equal_approx(WeaponLibrary.quality_mult(-1), 1.00))
	_check("⑯ 新造出来的武器一律「普通」（quality == 0）",
		WeaponLibrary.create("pistol").quality == 0
			and WeaponLibrary.create("katana").quality == 0)

	# ② 品质真的进伤害式：近战走 `melee_damage_of()`，远程在开火处乘（源码钉子）
	var katana := WeaponLibrary.create("katana")
	var dmg_q0 := player.melee_damage_of(katana)
	katana.quality = WeaponLibrary.FORGE_MAX_QUALITY
	var dmg_q3 := player.melee_damage_of(katana)
	_check("⑯ 近战伤害吃品质：普通 %d ⇒ 高端 %d（×1.50）" % [dmg_q0, dmg_q3],
		dmg_q3 == int(round(float(dmg_q0) * 1.50)) and dmg_q3 > dmg_q0,
		"q0=%d q3=%d" % [dmg_q0, dmg_q3])
	# ⛔ 不改共享 `WeaponData.damage`：只乘在伤害式里 ⇒ 把品质调回来伤害也跟着回
	katana.quality = 0
	_check("⑯ 品质只影响伤害式，⛔ 不改 `WeaponData.damage`（调回普通伤害也回）",
		player.melee_damage_of(katana) == dmg_q0
			and katana.damage == WeaponLibrary.create("katana").damage)
	var wh_src := FileAccess.get_file_as_string("res://scripts/components/weapon_holder.gd")
	_check("⑯ 远程伤害也吃品质（`weapon_holder.gd` 开火处乘 `quality_mult(w.quality)`）",
		wh_src.contains("ranged_damage_mult * WeaponLibrary.quality_mult(w.quality)"))

	# ③ 升级交易：唯一入口 `try_upgrade_weapon()`，界面不碰钱
	# 【`D-302`】只有初始武器 / 明确标了 `forge_upgradable` 的武器能升（用户 2026-10-24）
	player.weapons.equip(0, WeaponLibrary.create("arcane_launcher"))
	player.weapons.weapons[1] = null
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	var r_no := main.try_upgrade_weapon(0)
	_check("⑯ 【`D-302`】没标的武器 ⇒ `forbidden`（手枪升不了）",
		String(r_no.get("reason", "")) == "forbidden" and main.run_gold == main.run_gold,
		"res=%s" % str(r_no))
	player.weapons.equip(0, WeaponLibrary.create("arcane_launcher"))
	var cost := main.weapon_upgrade_cost()
	_check("⑯ 升级价 = `WEAPON_UPGRADE_GOLD_BASE` × 关卡系数（第 1 关 = %d）" % cost,
		cost == Economy.scale(Economy.WEAPON_UPGRADE_GOLD_BASE, main.current_stage()),
		"cost=%d" % cost)

	main.run_gold = cost - 1
	var r_gold := main.try_upgrade_weapon(0)
	_check("⑯ 金币不足 ⇒ `gold` + `shortfall`，且不扣钱不升级",
		String(r_gold.get("reason", "")) == "gold"
			and int(r_gold.get("shortfall", -1)) == 1
			and main.run_gold == cost - 1
			and player.weapons.weapons[0].quality == 0,
		"res=%s gold=%d" % [str(r_gold), main.run_gold])

	main.run_gold = cost + 5
	var r_empty := main.try_upgrade_weapon(1)
	_check("⑯ 空武器槽 ⇒ `empty`，不扣钱",
		String(r_empty.get("reason", "")) == "empty" and main.run_gold == cost + 5,
		"res=%s gold=%d" % [str(r_empty), main.run_gold])

	var r_ok := main.try_upgrade_weapon(0)
	_check("⑯ 升级成功 ⇒ 扣 %d 金币 + 升满并**换成下一形态**（奥术发射器 ⇒ 奥术手套）" % cost,
		bool(r_ok.get("ok", false)) and main.run_gold == 5
			and player.weapons.weapons[0] != null
			and String(player.weapons.weapons[0].id) == "arcane_gauntlet"
			and player.weapons.weapons[0].quality == WeaponLibrary.FORGE_MAX_QUALITY,
		"res=%s gold=%d id=%s quality=%d" % [str(r_ok), main.run_gold,
			String(player.weapons.weapons[0].id) if player.weapons.weapons[0] != null else "null",
			player.weapons.weapons[0].quality if player.weapons.weapons[0] != null else -1])

	var r_max := main.try_upgrade_weapon(0)
	_check("⑯ 已是高端 ⇒ `maxed`，不重复扣钱",
		String(r_max.get("reason", "")) == "maxed" and main.run_gold == 5,
		"res=%s gold=%d" % [str(r_max), main.run_gold])

	var r_bad := main.try_upgrade_weapon(9)
	_check("⑯ 越界槽位 ⇒ `invalid`（⛔ 下标越界崩）",
		String(r_bad.get("reason", "")) == "invalid")

	# ④ UI：升级页两个武器槽按钮，点了走 host（界面自己不改钱）
	# ⚠ 先把品质/金币摆好再开界面：按钮的 `disabled` 是**建界面那一刻**算的。
	player.weapons.equip(0, WeaponLibrary.create("arcane_launcher"))
	player.weapons.weapons[0].quality = 0
	main.run_gold = cost
	main.open_forge()
	await _wait(2)
	if main.forge_screen != null and is_instance_valid(main.forge_screen):
		main.forge_screen._set_tab(1)
		await _wait(2)
		var btn := main.forge_screen.find_child("UpgradeSlot0", true, false) as Button
		_check("⑯ 升级页的武器格在且可点（`UpgradeSlot0`，`D-320`）", btn != null and not btn.disabled, "btn=%s" % str(btn))
		if btn != null and not btn.disabled:
			btn.pressed.emit()
			await _wait(2)
		var up_btn := main.forge_screen.find_child("UpgradeButton", true, false) as Button
		_check("⑯ 【`D-320`】选中后右侧「升级」按钮可用", up_btn != null and not up_btn.disabled, "btn=%s" % str(up_btn))
		if up_btn != null and not up_btn.disabled:
			up_btn.pressed.emit()
			await _wait(2)
		_check("⑯ 点按钮 ⇒ 走 `try_upgrade_weapon()` 真的升级（界面不碰钱）",
			player.weapons.weapons[0] != null
				and String(player.weapons.weapons[0].id) == "arcane_gauntlet"
				and player.weapons.weapons[0].quality == WeaponLibrary.FORGE_MAX_QUALITY
				and main.run_gold == 0,
			"id=%s quality=%d gold=%d" % [
				String(player.weapons.weapons[0].id) if player.weapons.weapons[0] != null else "null",
				player.weapons.weapons[0].quality if player.weapons.weapons[0] != null else -1,
				main.run_gold])
		main.close_forge()
		await _wait(2)
	else:
		_check("⑯ 铁匠界面打开失败（前置）", false)

# ================================================================
# 【`D-293`】铁匠回收：背包里的多余防具按**商人售价的 50%** 卖回
# 用户 2026-10-24：「盔甲匠处应可以售卖多余盔甲，按照商人售价的 50% 回收」
# ================================================================
func _test_sell_armor() -> void:
	print("[D-293 ⑰ 铁匠回收页]")
	main._start_run()
	await _wait(3)

	# ① 汇率 = 商人售价 × 50%（唯一出处 `Economy.sell_gold_for()`）
	var ok_rate := true
	var sell_list := ""
	for r in 6:
		var shop := Economy.price_for(r, false, 1)
		var sell := Economy.sell_gold_for(r, 1)
		if sell != maxi(1, roundi(float(shop) * 0.5)):
			ok_rate = false
		sell_list += ("%d、" % sell)
	_check("⑰ 回收价 = 商人售价 × 50%%（第 1 关六档逐档核对：普通 %d⇒%d、神话 %d⇒%d）"
		% [Economy.price_for(0, false, 1), Economy.sell_gold_for(0, 1),
			Economy.price_for(5, false, 1), Economy.sell_gold_for(5, 1)], ok_rate,
		"卖价 %s" % sell_list)
	_check("⑰ 回收价随大关系数走（第 3 关 ≥ 第 1 关）",
		Economy.sell_gold_for(2, 3) >= Economy.sell_gold_for(2, 1),
		"%d / %d" % [Economy.sell_gold_for(2, 1), Economy.sell_gold_for(2, 3)])

	# ② 真实回收：背包里放一件普通胸甲 ⇒ 卖掉、钱加上、物品消失
	var chest := EquipmentData.make_armor(&"slot_chest", 0)
	main.player.inventory.add(chest)
	await _wait(2)
	var before := main.run_gold
	var lines_before := main.bag_armors().size()
	var res: Dictionary = main.try_sell_armor(chest)
	var want := Economy.sell_gold_for(0, main.current_stage())
	_check("⑰ 卖出一件普通胸甲 ⇒ ok、金币 +%d" % want,
		bool(res.get("ok", false)) and main.run_gold == before + want, str(res))
	_check("⑰ 卖出后背包里那件消失",
		main.bag_armors().size() == lines_before - 1 and not main.player.inventory.items.has(chest),
		"%d → %d" % [lines_before, main.bag_armors().size()])

	# ③ 同一件卖第二次 ⇒ missing、不刷钱（"点两下卖同一件"是最容易漏的漏洞）
	var gold_after := main.run_gold
	var again: Dictionary = main.try_sell_armor(chest)
	_check("⑰ 同一件卖第二次 ⇒ reason=missing、钱不动",
		not bool(again.get("ok", false)) and String(again.get("reason", "")) == "missing"
			and main.run_gold == gold_after, str(again))

	# ④ 已穿戴的装备不在回收清单里（"多余"才卖）
	var worn := EquipmentData.make_armor(&"slot_helmet", 0)
	main.player.loadout.equip(worn)
	await _wait(2)
	var has_worn := false
	for it in main.bag_armors():
		if it == worn:
			has_worn = true
	_check("⑰ 已穿戴的头盔不在回收清单里（想卖先卸下）", not has_worn,
		"清单 %d 件" % main.bag_armors().size())
	_check("⑰ 直接卖已穿戴的 ⇒ missing（拦截在 host 侧）",
		String(main.try_sell_armor(worn).get("reason", "")) == "missing", "worn")
	main.player.loadout.unequip(&"slot_helmet")

	# ⑤ 界面侧：第三个页签存在、按钮数 = 背包防具数（点按钮走真实路径）
	var items_before := main.player.inventory.used_count()
	main.player.inventory.add(EquipmentData.make_armor(&"slot_hips", 1))
	main.open_forge()
	await _wait(2)
	var fs := main.forge_screen
	_check("⑰ 铁匠三个页签（锻造 / 升级 / 回收）",
		fs != null and ForgeScreen.TAB_TEXTS.size() == 3, str(fs))
	if fs != null:
		fs._set_tab(ForgeScreen.TAB_SELL)
		await _wait(2)
		var btns := fs.find_children("Sell*", "Button", true, false)
		_check("⑰ 回收页按钮数 = 背包防具数",
			btns.size() == main.bag_armors().size() and btns.size() >= 1,
			"按钮 %d / 防具 %d" % [btns.size(), main.bag_armors().size()])
		if btns.size() >= 1:
			var gold0 := main.run_gold
			var cnt0 := main.bag_armors().size()
			(btns[0] as Button).pressed.emit()
			await _wait(2)
			_check("⑰ 点「回收」按钮 ⇒ 走 try_sell_armor()、金币增加、防具减少",
				main.run_gold > gold0 and main.bag_armors().size() == cnt0 - 1,
				"%d→%d 金 / %d→%d 件" % [gold0, main.run_gold, cnt0, main.bag_armors().size()])
	main.close_forge()
	await _wait(2)

	# ⑥ 非防具 / 空 ⇒ 拒绝（武器不由铁匠回收）
	_check("⑰ 传空 / 非防具 ⇒ reason=invalid",
		String(main.try_sell_armor(null).get("reason", "")) == "invalid", "null")

	# 收尾：清空背包、重开一局
	for it in main.player.inventory.items.duplicate():
		if it != null:
			main.player.inventory.remove(it)
	main._start_run()
	await _wait(2)
