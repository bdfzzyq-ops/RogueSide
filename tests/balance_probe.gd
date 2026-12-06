extends TestBase

## ============================================================================
## 【task-33】**武士平衡探针**（headless · 只读玩法数值，⛔ 一个数都不改）
## ============================================================================
##
## 【为什么需要它】用户裁决「血量按角色：**武士 10 / 游侠 6**」（`D-110`②/`D-123`④），
## 并明确留了一条待办：**武士 10 血 + 近战 ×1.6 是否过强**（`task-29` 只落码、未实测）。
## 本探针用**真实链路**量四组数字 + 两档混编：
##   ① 游侠 6 血 **TTD**（time-to-death，站桩挨打）  ② 武士 10 血 **TTD**
##   ③ 游侠**远程**打死 1 只 `warrior` 的 **TTK**    ④ 武士**近战**打死 1 只 `warrior` 的 **TTK**
##   ⑤⑥ 同样的 TTD，但**3 只混编**（2 战士 + 1 射手）
##
## 【真实链路（`D-95`：⛔ 不许 mock / 不许自算公式当结论）】
##   真实 `scenes/main.tscn` + 真实 `GameController._start_run()`（真刷怪/真房间）
##   + 真实 `player.set_character()`（角色上限/武器/特质全走 `task-29` 的落点）
##   + 真实 `enemy_melee.tscn` / `enemy_ranged.tscn` 的 AI（追击 → 前摇 → 判定 → 收招 → 冷却）
##   + 真实 `Input.action_press("fire")`（走 `WeaponHolder` 的冷却/抬手/弹药闸门）。
##   ⛔ 探针**不写**任何玩法数值：只`读`、只`驱动`、只`统计`。
##
## 【确定性（`D-114`④：headless 物理步进不固定）】
##   · 时间一律用 **物理步数** 计（`await get_tree().physics_frame` 每步 +1），秒 = 步数 / 60
##     ⇒ **不依赖真实时间**，也不看 `_process` 的墙钟；
##   · 起始 `seed(固定)`、每个场景**重新 seed** ⇒ 散布/暴击/敌方巡逻 的随机序列可复现；
##   · 场景之间先 `reset_for_new_room()` + `set_character()` + 清场，回到同一初态；
##   · ⭐ **清空 `_room_waves`**：否则本关自带的波次会在 `WAVE_GAP = 1.5 s` 后中途塞怪 ⇒ 数字不可比
##     （这是**竞技场隔离**，不是改玩法数值）。
##
## 【跑法】⛔ **不进 `auto_test` 套件**（不污染全量）：
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --fixed-fps 60 --path 'D:\Project\Game' \
##       res://tests/balance_probe.tscn
## ```
##   退出码：0 = 全部前置 sanity 通过；1 = 有场景没量到（例如敌人根本没走到玩家身边 / 敌人打不死）。

## ⚠ `MAIN_SCENE` / `main` / `player` / `entities` / `bullets` **都由 `TestBase` 提供**（本文件不重复声明）。
## 固定种子（房间布局 / 散布 / 暴击 / 巡逻都用它）⇒ 三次跑逐位一致
const RUN_SEED: int = 20261010
const TICKS_PER_SEC: float = 60.0
## 竞技场：玩家锚点（`_place_player` 会自动避掩体）+ 敌人起始距离
const ARENA_ANCHOR := Vector2(300.0, 300.0)
const SPAWN_DIST: float = 140.0
## 单场景步数上限 = 60 s（防"敌人卡住"时死循环）
const CAP_STEPS: int = 3600

## 场景内累计：玩家受击 / 造成伤害（由真实 `Health.damaged` 信号统计）
var _dmg_in: float = 0.0
var _hits_in: int = 0
var _dmg_out: float = 0.0
var _hits_out: int = 0
## 每一次命中/受击发生的**物理步号**（用来证明"真实射速/挥砍节奏"，不是只看总数）
var _in_steps: Array[int] = []
var _out_steps: Array[int] = []
## 当前步号（信号回调里用）
var _step: int = 0

## 逐场景结果（打印 + 汇总表用）
var _rows: Array[Dictionary] = []

func _ready() -> void:
	seed(RUN_SEED)
	App.use_test_environment()
	main = MAIN_SCENE.instantiate()
	add_child(main)
	await _wait(3)
	entities = main.get_node("Entities")
	bullets = main.get_node("Bullets")
	player = main.get_node("Entities/Player")
	player.health.damaged.connect(_on_player_damaged)
	main.run_seed = RUN_SEED
	main._start_run()
	# 【竞技场隔离】清掉关卡自带的第一波 + 清空波次表（`WAVE_GAP` 之后不会再刷）
	_clear_enemies()
	main._room_waves = []
	main._wave_pending = false
	main.enemies_alive = 0

	print("========== 平衡探针（task-33） ==========")
	print("[env] physics_ticks_per_second=%d · 秒 = 物理步数 / %.0f · seed=%d"
		% [Engine.physics_ticks_per_second, TICKS_PER_SEC, RUN_SEED])
	print("[env] cmdline=%s" % str(OS.get_cmdline_args()))
	print("[env] 角色上限：ranger=%d · samurai=%d（读 `CharacterData`，不写死）"
		% [CharacterData.create("ranger").max_health, CharacterData.create("samurai").max_health])

	# ① 游侠 TTD（单只 warrior）② 武士 TTD（单只 warrior）
	await _run_scenario("S1", "TTD", "ranger", [&"warrior"], false)
	await _run_scenario("S2", "TTD", "samurai", [&"warrior"], false)
	# ③ 游侠远程 TTK ④ 武士近战 TTK（单只 warrior，真实开火）
	await _run_scenario("S3", "TTK", "ranger", [&"warrior"], true)
	await _run_scenario("S4", "TTK", "samurai", [&"warrior"], true)
	# ⑤⑥ 3 只混编（2 战士 + 1 射手）的 TTD
	await _run_scenario("S5", "TTD", "ranger", [&"warrior", &"warrior", &"archer"], false)
	await _run_scenario("S6", "TTD", "samurai", [&"warrior", &"warrior", &"archer"], false)

	_print_table()
	print("=========================================")
	print("检查 %d 项，失败 %d 项" % [checks, failures])
	print("RESULT: %s" % ("PASS" if failures == 0 else "FAIL"))
	get_tree().quit(1 if failures > 0 else 0)

# ============================================================ 场景驱动
## 跑一个场景。`kind` = `"TTD"`（站桩挨打，量玩家多快死）或 `"TTK"`（真实开火，量敌人多快死）。
func _run_scenario(tag: String, kind: String, char_id: String, types: Array, shoot: bool) -> void:
	# ── 回到同一初态（都是真实链路：房间复位 + 换角色 + 避掩体落位）──
	seed(RUN_SEED)                       # 每个场景从同一 RNG 状态开始 ⇒ 场景之间互不污染
	_clear_enemies()
	for n in bullets.get_children():
		n.queue_free()
	player.reset_for_new_room()
	player.set_character(CharacterData.create(char_id))     # ⭐ 写角色上限 + 回满（task-29 的落点）
	await _place_player(ARENA_ANCHOR)                       # 自动避开掩体柱 + health.reset()
	player.aim_override = Vector2.RIGHT
	_dmg_in = 0.0
	_hits_in = 0
	_dmg_out = 0.0
	_hits_out = 0
	_in_steps = []
	_out_steps = []
	_step = 0

	# ── 真实刷怪：走 `GameController.enemy_scene_for_type()`（注册表）+ 变体 id（决定真实判定半径）──
	var dir := _free_dir()
	var spawned: Array[EnemyBase] = []
	for i in types.size():
		var type_id: StringName = types[i]
		var variant := EnemyTypeData.variant_id(type_id, &"yellow")
		var scene := main.enemy_scene_for_type(type_id)
		var pos := player.global_position + dir * (SPAWN_DIST + 30.0 * float(i))
		var e := _spawn_enemy_variant(scene, pos, variant)
		e.require_line_of_sight = false           # 关掉视线要求 ⇒ 不受掩体遮挡影响（可复现）
		e.health.damaged.connect(_on_enemy_damaged)
		spawned.append(e)
	var enemy_hp_total := 0.0
	for e in spawned:
		enemy_hp_total += float(e.health.max_health)

	# ── 逐物理步驱动（**固定步数计时**；真实 `_physics_process` 在跑）──
	var player_died := false
	var all_enemies_dead := false
	var steps := 0
	while steps < CAP_STEPS:
		if shoot:
			# 真实玩家会**连点**（手枪/刀都不是"按住就自动连发"）⇒ 隔帧按一次，冷却由组件自己闸
			if steps % 2 == 0:
				Input.action_press("fire")
			else:
				Input.action_release("fire")
		var tgt := _nearest_enemy()
		if tgt != null:
			player.aim_override = (tgt.global_position - player.global_position).normalized()
		steps += 1
		_step = steps
		await _wait(1)
		if player.health.current_health <= 0.0 or player.state == PlayerController.State.DEAD:
			player_died = true
			break
		if not _any_enemy_alive():
			all_enemies_dead = true
			break
	Input.action_release("fire")

	var seconds := float(steps) / TICKS_PER_SEC
	var row := {
		"tag": tag, "kind": kind, "char": char_id, "n": types.size(),
		"seconds": seconds, "steps": steps,
		"dmg_in": _dmg_in, "hits_in": _hits_in,
		"dmg_out": _dmg_out, "hits_out": _hits_out,
		"player_died": player_died, "enemies_dead": all_enemies_dead,
		"player_hp": player.health.current_health, "player_max": player.health.max_health,
		"enemy_hp_total": enemy_hp_total,
	}
	_rows.append(row)

	var enemy_dps := _dmg_in / maxf(seconds, 0.001)
	var out_dps := _dmg_out / maxf(seconds, 0.001)
	# 命中节奏（步号 → 秒）：`受击@[t...]` / `输出@[t...]` —— 用来证明"真的是真实射速/挥砍节奏"
	var in_times := _steps_to_seconds(_in_steps)
	var out_times := _steps_to_seconds(_out_steps)
	print("[%s] %s · %s ×%d · **%.2f s**（%d 步）· 受击 %d 次/%.1f 伤（敌 DPS %.2f）· "
		% [tag, kind, char_id, types.size(), seconds, steps, _hits_in, _dmg_in, enemy_dps]
		+ "输出 %d 次/%.1f 伤（我方 DPS %.2f）· 玩家 %s · 敌人 %s"
		% [_hits_out, _dmg_out, out_dps,
			("阵亡" if player_died else "存活 %.0f/%.0f" % [player.health.current_health,
				float(player.health.max_health)]),
			("全灭" if all_enemies_dead else "存活")])
	print("     └ 受击时刻 %s · 输出时刻 %s（首击 %.2f s / 首次挨打 %.2f s）"
		% [str(in_times), str(out_times),
			(out_times[0] if out_times.size() > 0 else -1.0),
			(in_times[0] if in_times.size() > 0 else -1.0)])

	# ── sanity（前置成立才有资格当数字用）──
	if kind == "TTD":
		_check("%s 真被打了（受击 ≥1 次）" % tag, _hits_in >= 1, "hits=%d" % _hits_in)
		_check("%s 玩家真的死了（TTD 有意义）" % tag, player_died,
			"hp=%.1f" % player.health.current_health)
	else:
		_check("%s 敌人真的死了（TTK 有意义）" % tag, all_enemies_dead,
			"enemy_alive=%s" % str(_any_enemy_alive()))
		_check("%s 我方真的打出了伤害" % tag, _hits_out >= 1, "hits=%d" % _hits_out)

	# 收尾：清场（下次场景开头也会清，这里做一次让残留不参与下一场景的首帧）
	_clear_enemies()
	for n in bullets.get_children():
		n.queue_free()

# ============================================================ 统计 / 工具
func _on_player_damaged(amount: int, _src: Vector2, _crit: bool, _kb: float) -> void:
	_hits_in += 1
	_dmg_in += float(amount)
	_in_steps.append(_step)

func _on_enemy_damaged(amount: int, _src: Vector2, _crit: bool, _kb: float) -> void:
	_hits_out += 1
	_dmg_out += float(amount)
	_out_steps.append(_step)

func _steps_to_seconds(steps_list: Array[int]) -> Array[float]:
	var out: Array[float] = []
	for s in steps_list:
		out.append(float(s) / TICKS_PER_SEC)
	return out

func _nearest_enemy() -> EnemyBase:
	var best: EnemyBase = null
	var best_d := INF
	for c in entities.get_children():
		if c is EnemyBase and (c as EnemyBase).health.is_alive():
			var d := player.global_position.distance_squared_to((c as EnemyBase).global_position)
			if d < best_d:
				best_d = d
				best = c as EnemyBase
	return best

func _any_enemy_alive() -> bool:
	return _nearest_enemy() != null

## 选一条**没有被墙挡住**的方向放敌人（只查碰撞层 1 = 墙；排除玩家自己）
func _free_dir() -> Vector2:
	var space := player.get_world_2d().direct_space_state
	for i in 16:
		var dir := Vector2.RIGHT.rotated(TAU * float(i) / 16.0)
		var q := PhysicsRayQueryParameters2D.create(player.global_position,
			player.global_position + dir * (SPAWN_DIST + 120.0))
		q.collision_mask = 1
		q.exclude = [player.get_rid()]
		if space.intersect_ray(q).is_empty():
			return dir
	return Vector2.RIGHT

func _print_table() -> void:
	print("---------- 汇总表 ----------")
	print("tag | 含义 | 秒 | 物理步 | 我方输出(次数/伤害/有效DPS) | 敌方输出(次数/伤害/有效DPS) | 结果")
	for r in _rows:
		var secs: float = r["seconds"]
		print("%s | %s %s ×%d | %.2f | %d | %d / %.1f / %.2f | %d / %.1f / %.2f | %s" % [
			r["tag"], r["kind"], r["char"], r["n"], secs, r["steps"],
			r["hits_out"], r["dmg_out"], float(r["dmg_out"]) / maxf(secs, 0.001),
			r["hits_in"], r["dmg_in"], float(r["dmg_in"]) / maxf(secs, 0.001),
			("玩家阵亡" if r["player_died"] else ("敌人全灭" if r["enemies_dead"] else "超时"))])
	# 容错比（武士 TTD ÷ 游侠 TTD）—— 用同档场景对比
	var ttd := {}
	for r in _rows:
		if r["kind"] == "TTD":
			ttd["%s_%d" % [r["char"], r["n"]]] = r["seconds"]
	if ttd.has("samurai_1") and ttd.has("ranger_1"):
		print("[容错] 单只怪 TTD：武士 %.2f s ÷ 游侠 %.2f s = **%.2f ×**（+%.0f%%）"
			% [ttd["samurai_1"], ttd["ranger_1"], ttd["samurai_1"] / maxf(ttd["ranger_1"], 0.001),
				(ttd["samurai_1"] / maxf(ttd["ranger_1"], 0.001) - 1.0) * 100.0])
	if ttd.has("samurai_3") and ttd.has("ranger_3"):
		print("[容错] 3 只混编 TTD：武士 %.2f s ÷ 游侠 %.2f s = **%.2f ×**（+%.0f%%）"
			% [ttd["samurai_3"], ttd["ranger_3"], ttd["samurai_3"] / maxf(ttd["ranger_3"], 0.001),
				(ttd["samurai_3"] / maxf(ttd["ranger_3"], 0.001) - 1.0) * 100.0])
	# TTK 对比
	var ttk := {}
	for r in _rows:
		if r["kind"] == "TTK":
			ttk[r["char"]] = r["seconds"]
	if ttk.has("samurai") and ttk.has("ranger"):
		print("[TTK] 单只 warrior：游侠(远程) %.2f s · 武士(近战) %.2f s ⇒ 武士/游侠 = **%.2f ×**"
			% [ttk["ranger"], ttk["samurai"], ttk["samurai"] / maxf(ttk["ranger"], 0.001)])
