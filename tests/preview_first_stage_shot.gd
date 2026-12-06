extends Node

## ============================================================================
## 【task-88 / code2】第一大关交付截图（**1~8 号，全 8 张**）
## ============================================================================
##
## 【运行】**必须带渲染器的窗口模式**（⛔ `--headless` 会卡死在 `RenderingServer.frame_post_draw`，`D-37`）：
##   & 'D:\Godot\Godot_console.exe' --path 'D:\Project\Game' res://tests/preview_first_stage_shot.tscn *> .team\tools\_t88_shots.log
##
## 【输出】`res://screenshots/deliver_*.png`（**640×360**；`screenshots/` 里有 `.gdignore`，Godot 不导入该目录）
##   ① deliver_lobby.png          大厅/选人（两张角色卡 + 立绘）
##   ② deliver_intro_ranger.png   游侠登场幕
##   ③ deliver_intro_samurai.png  武士登场幕
##   ④ deliver_boss_skills.png    Boss 三技能同框（召唤 6 只 + 刀落地 + 冲撞判定窗口）
##   ⑤ deliver_boss_enraged.png   二阶段 enraged（血量 ≤50% ⇒ 全身染红一帧）
##   ⑥ deliver_settlement.png     结算幕
##   ⑦ deliver_rest_room.png      休息层（商人 / 铁匠 / 奖励箱**三交互物同框**，`task-78`）
##   ⑧ deliver_forge_ui.png       锻造界面（**13 个部位格 + 2 个页签**「锻造 / 升级」，`task-78`）
##
## 【纪律】⛔ **不改 `scripts/**`** —— 本脚本只驱动**既有公开入口**（`_start_run()` / `_build_room()` /
##   `IntroScene.show_for()` / Boss 的 `_forced_skill` 接缝）并断言；所有判据都打印出来（图 + 数一起留档）。
##
## 【为什么不复用 `preview_code2_shot.gd`】那个是 `task-13/23/28/42/45/56/59` 的取证链（985 行，
##   只拍当时那几张）⇒ 本脚本按 `task-88` 的清单**另建一条**，互不干扰。

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const LOBBY_SCENE: PackedScene = preload("res://scenes/lobby.tscn")
const SETTLEMENT_SCENE: PackedScene = preload("res://scenes/settlement.tscn")

const OUT_DIR := "res://screenshots/"
const OUT_LOBBY := OUT_DIR + "deliver_lobby.png"
const OUT_INTRO_RANGER := OUT_DIR + "deliver_intro_ranger.png"
const OUT_INTRO_SAMURAI := OUT_DIR + "deliver_intro_samurai.png"
const OUT_BOSS_SKILLS := OUT_DIR + "deliver_boss_skills.png"
const OUT_BOSS_ENRAGED := OUT_DIR + "deliver_boss_enraged.png"
const OUT_SETTLEMENT := OUT_DIR + "deliver_settlement.png"
const OUT_REST_ROOM := OUT_DIR + "deliver_rest_room.png"
const OUT_FORGE_UI := OUT_DIR + "deliver_forge_ui.png"
const OUT_INVENTORY := OUT_DIR + "deliver_inventory.png"

## 休息层房号：**不是产品常量**，是关卡图里"第 3 列 = 休息"这个落点（`g14_rest_forge_chest.gd:48` 已钉）。
## 这里先断言 `room_kind(3) == REST` 再用它 —— 房图若改版，这条前提会先红，而不是悄悄拍出一张别的房间。
## ⚠ 历史值（`D-185` 之前休息层在房 3）——**已不使用**，只留一行防止有人再抄它。
const REST_ROOM_INDEX_LEGACY: int = 3

const EXPECT := Vector2i(640, 360)

## 交付用的**假存档 / 假战绩**（与 `preview_screens.gd` 同款：有内容才看得出排版；
## ⚠ `App.use_test_environment()` 已把落盘重定向到 `user://_test_save.tres`，⛔ 不碰真存档）。
## ⚠⚠ **这些数字是 harness 注入的**，`App.last_run` 由本脚本直接赋值 ⇒ **与真实一局的 `run_kills` 无关**
## （不是"驱动脚本额外击杀"，也没有走 `game.gd::_on_enemy_died()`）。
## 口径对齐（`g09:653-661` = 战士 10 + 射手 5 + 法师 1 + 祭祀 1 = **17**，Boss 另计 1）⇒ `kills = 18`，
## 免得交付图上的数字与"一关 17 杀 + Boss"的口径看起来矛盾（组长 `m04167` 追问过这一点）。
const FAKE_RUN := {
	"rooms": 4, "kills": 18, "exp": 96, "currency": 48,
	"levels_gained": 1, "account_level": 7, "won": true,
}

var main: GameController
var player: PlayerController
var player_hp_before := 0.0
var ok := true
var checked := 0
## 逐张登记：路径 → 场景侧判据字符串（收尾一起打印，便于抄进证据文件）
var shot_notes: Array[String] = []

func _ready() -> void:
	App.use_test_environment()
	App.save = SaveData.create_default()
	App.save.account_level = 7
	App.save.character_levels = {"ranger": 3, "samurai": 5}
	App.last_run = FAKE_RUN.duplicate()

	main = MAIN_SCENE.instantiate()
	add_child(main)
	await _wait(30)
	# 【登场幕】`task-88` 要拍它 ⇒ 用**测试接缝**显式要求（`App.test_mode == true` 时默认不弹）：
	#   `intro_force_in_tests = true`（见 `game.gd::should_show_intro()`）。
	main.intro_force_in_tests = true
	main.intro_enabled = true
	if main.intro != null and main.intro.is_active():
		main.intro.close()
		await _wait(4)
	player = main.get_node("Entities/Player")
	player_hp_before = player.health.max_health

	await _shoot_intro("ranger", OUT_INTRO_RANGER)
	await _shoot_intro("samurai", OUT_INTRO_SAMURAI)
	await _shoot_boss_skills()
	await _shoot_boss_enraged()
	await _shoot_lobby()
	await _shoot_settlement()
	# ⑦⑧（`task-78` 落地后补的两张）：休息层先拍（新起一局 ⇒ 前面 Boss 那场的残留全被 `_clear_room()` 收走），
	# 锻造界面在**休息层之上**拍 ⇒ 背景与 BGM 都是休息层的（顺带把 `bgm_key == rest` 的串味守卫带上图）。
	await _shoot_rest_room()
	await _shoot_forge_ui()
	# ⑨（`task-99`）：装备/背包界面 —— 每件装备都要有示意图（用户 2026-10-18）
	await _shoot_inventory()

	player.health.max_health = player_hp_before
	player.health.reset()

	print("")
	print("==================== task-88 截图清单 ====================")
	for line in shot_notes:
		print("[SHOT] " + line)
	print("[自检] 检查 %d 项｜%s" % [checked, ("✅ 全通过" if ok else "❌ 有失败")])
	if ok:
		get_tree().quit()
	else:
		printerr("[自检] ❌ 有判据不过 ⇒ **退出码 1**")
		get_tree().quit(1)

# ---------------------------------------------------------------- ②③ 登场幕
## 幕的版式（`Design/25 §2.2`）：立绘槽 `(0,0,320,360)`、聊天框 `(0,264,640,96)`（底贴屏底）。
## 两个角色各拍一张 ⇒ **立绘确实按 `selected_character_id` 换**（这是这组图的鉴别点）。
func _shoot_intro(char_id: String, path: String) -> void:
	App.selected_character_id = char_id
	main.intro_enabled = true
	main.intro_force_in_tests = true
	main._start_run()
	await _wait(6)
	var intro := main.intro
	_check("登场幕节点存在（%s）" % char_id, intro != null)
	if intro == null:
		return
	# 交付图要**文本全显**（打字机是玩法节奏，不是这张图要证明的东西）
	intro.typewriter_enabled = false
	intro.reveal_all()
	await _wait(6)
	var tex_path := "（无贴图）"
	if intro.portrait != null and intro.portrait.texture != null:
		tex_path = intro.portrait.texture.resource_path
	var prect := intro.portrait_rect()
	var crect := intro.chatbox_rect()
	_check("① %s：幕活跃" % char_id, intro.is_active())
	_check("② %s：立绘贴图 == portrait_%s.png" % [char_id, char_id],
		tex_path == "res://assets/portraits/portrait_%s.png" % char_id, tex_path)
	_check("③ %s：立绘可见矩形 == (0,0,320,360)" % char_id,
		prect.is_equal_approx(Rect2(0.0, 0.0, 320.0, 360.0)), str(prect))
	_check("④ %s：聊天框 == (0,264,640,96)" % char_id,
		crect.is_equal_approx(Rect2(0.0, 264.0, 640.0, 96.0)), str(crect))
	_check("⑤ %s：正文已全显" % char_id, intro.is_fully_shown(), "%d/%d 字"
		% [intro.visible_chars(), intro.total_chars()])
	await _capture(path)
	shot_notes.append("%s ｜ 角色=%s 立绘=%s 矩形=%s 幕活跃=%s 文本全显=%s"
		% [path, char_id, tex_path, str(prect), str(intro.is_active()), str(intro.is_fully_shown())])
	intro.close()
	await _wait(8)

# ---------------------------------------------------------------- ④ Boss 三技能同框
## 同框口径：**召唤物在场上 + 刀躺在地上（空手期）+ Boss 正处于冲撞的判定窗口**。
## ⚠ 编排**全程手动定步**（`set_physics_process(false)` + 手调 `_tick_attack()` / `_physics_process()`）：
##   引擎自动步进会先让 Boss 冲过去**把刀捡走**（`§2-E`：落地后 Boss 优先捡刀）⇒ 拍不到"三技能同框"。
func _shoot_boss_skills() -> void:
	main.intro_enabled = false
	main.intro_force_in_tests = false
	if main.intro != null and main.intro.is_active():
		main.intro.close()
		await _wait(6)
	main._start_run()
	await _wait(8)
	if main.current_level == null:
		_check("当前关卡数据存在", false)
		return
	main.room_index = main.current_level.boss_room_index
	main._build_room()
	await _wait(10)
	var boss := _boss()
	_check("Boss 房刷出的是 EnemyBoss", boss != null)
	if boss == null:
		return
	# 玩家必须不死：`_on_player_died()` ⇒ `App.goto_settlement()` **切场景** ⇒ 本脚本根节点被释放
	# ⇒ 协程在 null tree 上挂死（`preview_code2_shot.gd` 里记过这条坑）
	player.health.max_health = 999.0
	player.health.reset()
	# ⚠ 同时**冻结玩家**：召唤物会不停打它（999 血打不死，但**击退会把它推走**，而相机跟着玩家
	#   ⇒ 取景会在 1.5s 的等待里漂掉；上一版 Boss 被挤到屏幕 y=25 就是这个原因）。
	player.set_physics_process(false)
	var waited := 0
	while boss.in_entry() and waited < 300:
		waited += 1
		await _wait(1)
	# 构图：玩家在房间中下（相机跟着它）、Boss 在中上 ⇒ 两者与房间中心都在 640×360 里
	var arena: Vector2 = main.arena_size
	# ⚠ 取景：相机跟玩家 + 夹在房间边界内 ⇒ 玩家**别贴房底**（否则相机被夹住、Boss 被推出上边缘；
	#   上一版 Boss 屏幕 y=20 差点出框）。玩家放房间中段、Boss 在其上方 120px ⇒ 两者与召唤物同框。
	player.global_position = Vector2(arena.x * 0.5, arena.y * 0.60)
	player.velocity = Vector2.ZERO
	player.aim_override = Vector2.UP
	boss.global_position = Vector2(arena.x * 0.5, arena.y * 0.60 - 70.0)
	boss.velocity = Vector2.ZERO
	boss.aim_pivot.rotation = 0.0
	var cam: Camera2D = main.get_node("Camera2D")
	cam.reset_smoothing()
	await _wait(6)
	# ⚠ 取景自检：Boss 是 **96px 高**的精灵（从基准点向上画）⇒ 基准点必须在屏幕 y ≥ 96 处，
	#   否则截图会切掉它的头（上一版实测 y=20~25 就是切头的）。这条把"构图"变成可断言的判据。
	var xf_frame := get_viewport().get_canvas_transform()
	var boss_base_sp := (xf_frame * boss.global_position).y
	_check("④a 取景：Boss 基准点离顶边 ≥ 96px（装得下 96px 精灵、不切头）",
		boss_base_sp >= 96.0, "Boss 基准屏幕 y=%.1f" % boss_base_sp)
	boss.set_physics_process(false)

	# ── ① 召唤（走真信号链路 ⇒ `game.gd::_on_boss_summon_requested()`）──
	# 【`D-180`】召唤**按血量分档**：> 50% 只放 **3** 个弓箭手，≤ 50% 才 6 只。
	# 这张图要"6 只围殴"的名场面 ⇒ 先把 Boss 压到 45%（真 `Health` 链路，会顺带把 enraged 置真，
	# 但那层红色 modulate 在 ② 之后会被本函数末尾的统一染色覆盖，不影响构图）。
	boss.health.take_damage(int(boss.health.max_health * 0.55), Vector2.ZERO, false)
	await _wait(2)
	boss._forced_skill = &"summon"
	boss._enter_attack()
	for i in 80:
		boss._tick_attack(1.0 / 60.0)
	var minions := get_tree().get_nodes_in_group(EnemyBoss.MINION_GROUP)
	_check("① 召唤：半血以下 ⇒ 场上召唤物（组 `boss_minion`）== 6", minions.size() == 6,
		"实得 %d" % minions.size())
	_check("①b 召唤：Boss 自维护计数 == 6（`D-180` 半血分档）", boss.summoned_alive() == 6,
		"实得 %d" % boss.summoned_alive())
	_check("①c 召唤：`wave_enemies_alive` 恒 0（召唤物不计波次）", main.wave_enemies_alive == 0,
		"实得 %d" % main.wave_enemies_alive)
	# 让召唤物走完入场弧、落地并聚过来（它们是**活的**，只有 Boss 被冻结）
	await _wait(90)

	# ── ② 丢刀（前摇 0.50 ⇒ 手动推 34 帧把刀掷出；刀自己的物理由引擎驱动，不受 Boss 冻结影响）──
	boss._cd_throw = 0.0
	boss._forced_skill = &"throw_pickup"
	boss._enter_attack()
	for i in 34:
		boss._tick_attack(1.0 / 60.0)
	var blade := _blade()
	_check("② 丢刀：刀已生成（`BossBlade`）", blade != null)
	var fly := 0
	while blade != null and not blade.is_grounded() and fly < 300:
		fly += 1
		await _wait(1)
		blade = _blade()
	_check("②b 丢刀：刀已落地（`§2-E`：落地**不消失**、等 Boss 走回来捡）",
		blade != null and blade.is_grounded(), "Boss 的 `_blade_state`=%s" % str(boss._blade_state))

	# ── ③ 冲撞（手动跑 `_physics_process()` 才会真的位移 —— `move_and_slide()` 在里面）──
	boss._forced_skill = &"charge"
	boss._enter_attack()
	for i in 32:
		boss._physics_process(1.0 / 60.0)
	_check("③ 冲撞：技能 == charge 且判定框在判定窗口内",
		boss._skill == &"charge" and boss.attack_hitbox.is_active(),
		"技能=%s 判定激活=%s" % [str(boss._skill), str(boss.attack_hitbox.is_active())])

	# ── 同框判据：三样都在视口里（屏幕坐标说话，⛔ 不靠"我印象里看到了"）──
	var xform := get_viewport().get_canvas_transform()
	var vp := get_viewport().get_visible_rect().size
	var boss_sp := xform * boss.global_position
	var blade_sp := xform * blade.global_position if blade != null else Vector2(-9999.0, -9999.0)
	var minions_in := 0
	for m in minions:
		if not is_instance_valid(m):
			continue
		var sp: Vector2 = xform * (m as Node2D).global_position
		if sp.x >= 0.0 and sp.x <= vp.x and sp.y >= 0.0 and sp.y <= vp.y:
			minions_in += 1
	_check("④ 同框：Boss 在视口内", boss_sp.x >= 0.0 and boss_sp.x <= vp.x and boss_sp.y >= 0.0 and boss_sp.y <= vp.y,
		"屏幕=%s 视口=%s" % [str(boss_sp), str(vp)])
	_check("④b 同框：刀在视口内",
		blade_sp.x >= 0.0 and blade_sp.x <= vp.x and blade_sp.y >= 0.0 and blade_sp.y <= vp.y,
		"屏幕=%s" % str(blade_sp))
	_check("④c 同框：视口内召唤物 ≥ 2", minions_in >= 2,
		"视口内 %d / %d" % [minions_in, minions.size()])
	_normalize_player_hp()
	await _capture(OUT_BOSS_SKILLS)
	shot_notes.append("%s ｜ 召唤物=%d（视口内 %d）｜ 刀=%s（Boss 状态 %s）｜ Boss 技能=%s 判定激活=%s ｜ Boss 屏幕=%s 刀屏幕=%s"
		% [OUT_BOSS_SKILLS, minions.size(), minions_in, str(blade != null and blade.is_grounded()),
			str(boss._blade_state), str(boss._skill), str(boss.attack_hitbox.is_active()),
			str(boss_sp.round()), str(blade_sp.round())])

# ---------------------------------------------------------------- ⑤ 二阶段 enraged
## `§2-F`：血量 `≤ max × 0.5` ⇒ **一次性** `enraged` + **全身染红一帧**（⛔ 不换贴图/不加盾/不加血）。
## ⚠ 染红只维持**一个物理帧**（`_enrage_flash = 1` 在下一帧 `_tick_cooldowns()` 里清零）⇒
##   必须**手动步进一帧**触发、然后**不再步进**再截图（Boss 物理是冻结的 ⇒ 红色不会被自动步进冲掉）。
func _shoot_boss_enraged() -> void:
	var boss := _boss()
	_check("⑤ 二阶段：Boss 仍在场（复用上一张的场）", boss != null)
	if boss == null:
		return
	# ⚠ 先把上一张的**冲撞收招**：`_tick_attack()` 的判定帧会 `set_tint(HIT_WHITE * 2.6)`，
	#   若在同一帧里先触发 enrage 再让 `super._physics_process()` 推进技能，红色会被**技能染色覆盖**
	#   —— 实测第一次跑 `body.modulate` = (2.6, 2.6, 2.6) 而不是规格的 (1.0, 0.28, 0.28)。
	#   收招后状态回 `CHASE`（`_tick_chase()` 全程不碰 tint）⇒ 染红能留到截图那一帧。
	for i in 45:
		boss._physics_process(1.0 / 60.0)
	_check("⑤a 二阶段：冲撞已收招（状态不再是 ATTACK）", boss.state != EnemyBase.State.ATTACK,
		"状态=%s" % str(boss.state))
	# 【`D-180` × 本函数：拍摄顺序上的坑，⛔ 不是产品 bug】
	#   `deliver_boss_skills.png` 为了凑"6 只围殴"已经把 Boss 压到 45% 血（`D-180` 半血才放 6 只）
	#   ⇒ 此刻 `_enraged` **已经是真**、红色闪光（`_enrage_flash`）也早就淡完了。
	#   本函数复用同一只 Boss 去拍"跨过阈值的那一帧"，若不先复位，`_check_enrage()` 会直接 return，
	#   ⑤d 读到的是全白 modulate（实测 (1,1,1,1)）。所以先复位强度档、补满血、走一帧，再重新跨阈值。
	boss._enraged = false
	boss.health.current_health = boss.health.max_health
	boss._physics_process(1.0 / 60.0)
	boss.health.current_health = boss.health.max_health * 0.4
	boss._physics_process(1.0 / 60.0)
	_check("⑤b 二阶段：`is_enraged()` == true", boss.is_enraged(),
		"血量 %.1f / %.1f" % [boss.health.current_health, boss.health.max_health])
	_check("⑤c 二阶段：CD ×0.7 == 0.84 / 7.0 / 5.6",
		is_equal_approx(boss.charge_cd(), 0.84) and is_equal_approx(boss.summon_cd(), 7.0)
			and is_equal_approx(boss.throw_cd(), 5.6),
		"实得 %.2f / %.2f / %.2f" % [boss.charge_cd(), boss.summon_cd(), boss.throw_cd()])
	_check("⑤d-前提（task-89）：Boss 的可见层**就是方向层**（`DirSprite.visible` 且 `Body` 隐藏）"
		+ " —— 否则下面那条读的可能是个没在画的节点",
		boss._dir_sprite != null and boss._dir_sprite.visible and not boss.body.visible,
		"dir 存在=%s ｜ dir.visible=%s ｜ body.visible=%s" % [str(boss._dir_sprite != null),
			str(boss._dir_sprite != null and boss._dir_sprite.visible), str(boss.body.visible)])
	_check("⑤d 二阶段：**画面上真正在画的那一层**染红（`task-89`：方向层可见 ⇒ 判据落在它身上）",
		_visible_art_modulate(boss).is_equal_approx(EnemyBoss.ENRAGE_TINT),
		"可见层=%s（方向层=%s ｜ body=%s）｜ 规格 %s" % [str(_visible_art_modulate(boss)),
			str(boss._dir_sprite.modulate if boss._dir_sprite != null else Color.BLACK),
			str(boss.body.modulate), str(EnemyBoss.ENRAGE_TINT)])
	_normalize_player_hp()
	await _capture(OUT_BOSS_ENRAGED)
	shot_notes.append("%s ｜ enraged=%s ｜ CD=%.2f/%.2f/%.2f ｜ 可见层.modulate=%s"
		% [OUT_BOSS_ENRAGED, str(boss.is_enraged()), boss.charge_cd(), boss.summon_cd(),
			boss.throw_cd(), str(_visible_art_modulate(boss))])
	boss.set_physics_process(true)      # 还原（后续不再依赖这只 Boss）
	player.set_physics_process(true)    # 还原玩家

# ---------------------------------------------------------------- ① 大厅 / 选人
## 大厅是**独立场景**；叠在运行中的游戏上要过三关（都是 `task-56/59` 实测踩出来的）：
##   ① 只 `main.visible = false` **不够** —— HUD 在 `CanvasLayer` 上，父节点隐藏传不到它；
##   ② `MenuScreen` 是**纯 `Control`**（画在默认 canvas）⇒ 会被游戏的 `Camera2D` 带偏（整屏位移 ~120px）；
##   ③ 解法 = 藏 main + 藏所有 `CanvasLayer` + 把大厅放进**临时 `CanvasLayer`**（不受相机影响）。
func _shoot_lobby() -> void:
	var hidden := _hide_game_for_ui()
	var layer := CanvasLayer.new()
	layer.name = "FirstStageShotLayer"
	layer.layer = 100
	add_child(layer)
	var lobby := LOBBY_SCENE.instantiate()
	layer.add_child(lobby)
	await _wait(10)
	var vp := get_viewport().get_visible_rect()
	var cards: Array[Control] = []
	_collect_cards(lobby, cards)
	_check("⑥ 大厅：角色卡 == 2 张", cards.size() == 2, "实得 %d" % cards.size())
	var paths: Array[String] = []
	var detail: Array[String] = []
	for c in cards:
		var pic: TextureRect = lobby.call("card_portrait", c)
		var prect: Rect2 = lobby.call("card_portrait_rect", c)
		var card_rect := Rect2(c.global_position, c.size)
		var path := "（无立绘）"
		var alpha := -1.0
		if pic != null and pic.texture != null:
			path = pic.texture.resource_path
			alpha = pic.modulate.a
		paths.append(path)
		detail.append("%s: 卡=%s 立绘=%s alpha=%.2f 立绘矩形=%s" % [c.name, str(card_rect), path, alpha, str(prect)])
		_check("⑥b 卡「%s」完全在屏幕内" % c.name, vp.encloses(card_rect), str(card_rect))
		_check("⑥c 卡「%s」立绘在卡内" % c.name, Rect2(Vector2.ZERO, c.size).encloses(prect), str(prect))
		_check("⑥d 卡「%s」立绘可见（alpha ≥ 0.9）" % c.name, alpha >= 0.9, "实得 %.2f" % alpha)
	var distinct := {}
	for p in paths:
		distinct[p] = true
	_check("⑥e 大厅：两张卡的立绘**互不相同**", distinct.size() == paths.size() and not paths.is_empty(),
		"去重 %d / 卡 %d ｜ %s" % [distinct.size(), paths.size(), str(paths)])
	await _capture(OUT_LOBBY)
	shot_notes.append("%s ｜ 卡=%d ｜ %s" % [OUT_LOBBY, cards.size(), " ｜ ".join(detail)])
	layer.queue_free()
	_restore_game_after_ui(hidden)
	await _wait(4)

# ---------------------------------------------------------------- ⑦ 结算幕
## 结算屏**只读 `App.last_run`**（`settlement.gd`：不改存档）⇒ 造一份"通关一局"的战绩再实例化它。
func _shoot_settlement() -> void:
	App.last_run = FAKE_RUN.duplicate()
	var hidden := _hide_game_for_ui()
	var layer := CanvasLayer.new()
	layer.name = "FirstStageShotLayerSettle"
	layer.layer = 100
	add_child(layer)
	var settle := SETTLEMENT_SCENE.instantiate()
	layer.add_child(settle)
	await _wait(10)
	var texts := _all_label_texts(settle)
	var has_title := "本局结束" in texts
	var has_rooms := String(str(int(FAKE_RUN["rooms"]) + 1)) in texts
	var has_kills := String(str(int(FAKE_RUN["kills"]))) in texts
	_check("⑦ 结算：标题「本局结束」在屏上", has_title)
	_check("⑦b 结算：到达房间 = 注入的 rooms + 1 = %d" % (int(FAKE_RUN["rooms"]) + 1), has_rooms)
	_check("⑦c 结算：击杀 = 注入的 App.last_run.kills = %d（一关口径 17 + Boss 1）" % int(FAKE_RUN["kills"]),
		has_kills)
	_check("⑦d 结算：这些数字来自 harness 注入的 `App.last_run`（⛔ 不是本局的 `run_kills`）",
		main.run_kills != int(FAKE_RUN["kills"]), "本局 run_kills=%d" % main.run_kills)
	await _capture(OUT_SETTLEMENT)
	shot_notes.append("%s ｜ 标签 %d 条 ｜ 标题=%s ｜ 文本=%s"
		% [OUT_SETTLEMENT, texts.size(), str(has_title), str(texts)])
	layer.queue_free()
	_restore_game_after_ui(hidden)
	await _wait(4)

# ---------------------------------------------------------------- ⑦ 休息层（三交互物同框）
## `Design/27 §2.1`：休息层房内**三个固定位**（比例 × `arena_size`）= 商人 / 铁匠 / 奖励箱。
## ⚠ 房号**由关卡数据决定**：函数里从房型表扫 `REST` 那一间（`D-185` 起 = 房 7）。
##   ⛔ 不要再写死房号 —— 写死 3 的结果是"断言红了、图照拍"。
## ⚠ 相机跟玩家 ⇒ 把玩家放到房间中心，三个固定位（30% / 50% / 70% × 42% / 38% / 42%）才装得进 640×360。
func _shoot_rest_room() -> void:
	main.intro_enabled = false
	main.intro_force_in_tests = false
	if main.intro != null and main.intro.is_active():
		main.intro.close()
		await _wait(6)
	main._start_run()
	await _wait(8)
	# 【`D-185`】房号**不写死**：从房型表里扫出哪一间是 `REST`（`LevelDef` 没有 rest_room_index 字段）。
	# ⚠ 写死过一个 3，结果 9 房改版后 "前提：房 3 是 REST" 红了、却**照样把战斗房拍成 deliver_rest_room.png**。
	var rest_index: int = -1
	if main.current_level != null:
		for _i in main.current_level.room_types.size():
			if main.current_level.room_kind(_i) == RoomType.Kind.REST:
				rest_index = _i
				break
	_check("⑦ 前提：第 1 关存在一间 `REST` 房（房号由房型表决定，⛔ 不写死）",
		rest_index >= 0, "扫到房号 = %d" % rest_index)
	if rest_index < 0:
		return                                  # ⛔ 没有休息层就别出图（宁可缺图，也不拍错的）
	main.room_index = rest_index
	main._build_room()
	await _wait(10)
	# 【构图卫生】`_start_run()` 会弹一条 1.2 s 的"出发"toast（`game.gd:1667`）；
	# 本函数**立刻跳房**，等不到它自然消失 ⇒ 图上会多一个悬空的"出发"。
	# 这里显式清空（`duration = 0` ⇒ 下一帧就淡掉），⛔ 不是产品行为改动。
	if main.hud != null:
		main.hud.show_message("", 0.0)
	await _wait(4)
	var items := _interactables()
	_check("⑦ 休息层：三交互物齐备（商人 / 铁匠 / 奖励箱）", items.size() == 3, "实得 %d 个" % items.size())
	var kinds: Array[int] = []
	for it in items:
		kinds.append(it.kind)
	kinds.sort()
	_check("⑦ 逐型齐备：MERCHANT / BLACKSMITH / CHEST", kinds == [0, 1, 2], "实得 %s" % str(kinds))
	_check("⑦ 休息层**不刷怪**（`enemies_alive == 0`，⛔ 交互物不算敌人）", main.enemies_alive == 0,
		"实得 %d" % main.enemies_alive)
	# `task-67` 口径：休息层专属曲 = `rest`（⛔ 不回落 `shop`）—— 与「HUD 房间号」一起证明"这确实是休息层"
	_check("⑦ 休息层 BGM == rest（`D-163③` 专属曲）", Bgm.requested_key() == &"rest",
		"实得 %s" % str(Bgm.requested_key()))
	var arena: Vector2 = main.arena_size
	player.global_position = Vector2(arena.x * 0.5, arena.y * 0.5)
	player.velocity = Vector2.ZERO
	player.aim_override = Vector2.UP
	player.set_physics_process(false)     # 冻住 ⇒ 相机不漂（与 Boss 那两张同款纪律）
	var cam: Camera2D = main.get_node("Camera2D")
	cam.reset_smoothing()
	await _wait(8)
	var xform := get_viewport().get_canvas_transform()
	var vp := get_viewport().get_visible_rect().size
	var in_view := 0
	var tex_ok := true
	var detail: Array[String] = []
	for it in items:
		var sp: Vector2 = xform * it.global_position
		var tex_file := "（无贴图）"
		if it.display_texture != null and it.body != null and it.body.texture != null:
			tex_file = it.display_texture.resource_path.get_file()
		else:
			tex_ok = false
		# 精灵默认 `centered = true` ⇒ 画出来的矩形 = `sp ± 贴图尺寸/2`；用它判"**没被切边**"（不是只看基准点）
		var half := Vector2(1.0, 1.0)
		if it.body != null and it.body.texture != null:
			half = Vector2(float(it.body.texture.get_width()), float(it.body.texture.get_height())) * 0.5
		var rect := Rect2(sp - half, half * 2.0)
		var inside := rect.position.x >= 0.0 and rect.position.y >= 0.0
		inside = inside and rect.end.x <= vp.x and rect.end.y <= vp.y
		if inside:
			in_view += 1
		detail.append("%s：屏幕=%s 矩形=%s 素材=%s" % [it.kind_name(), str(sp.round()), str(rect), tex_file])
	_check("⑦ 三件素材都真贴上了（`spr_merchant` / `spr_blacksmith` / `spr_reward_chest`）", tex_ok,
		" ｜ ".join(detail))
	_check("⑦ 三交互物**同框**：3 个都在 640×360 内、且**四边都没被切**（用精灵矩形判）", in_view == 3,
		"视口内 %d / %d ｜ %s" % [in_view, items.size(), " ｜ ".join(detail)])
	_check("⑦ HUD 房间号 = 第 %d 间（`room_index + 1`）" % (rest_index + 1),
		main.hud != null and main.hud._room_label.text.contains(str(rest_index + 1)),
		"实得 %s" % (main.hud._room_label.text if main.hud != null else "<无 HUD>"))
	_normalize_player_hp()
	await _capture(OUT_REST_ROOM)
	shot_notes.append("%s ｜ 交互物 %d 个（同框 %d）｜ %s"
		% [OUT_REST_ROOM, items.size(), in_view, " ｜ ".join(detail)])
	player.set_physics_process(true)

# ---------------------------------------------------------------- ⑧ 铁匠 / 锻造界面
## `Design/27 §3`：**13 个部位格（5 列 × 3 行）+ 两个页签**（「锻造」/「升级」）。
## 走**真实入口** `game.gd::open_forge()`（互斥守卫 ⇒ `paused` ⇒ `layer = 20` 的 `CanvasLayer` ⇒ 注入 `host`）；
## ⛔ 不自己实例化 `forge_screen.tscn` —— 那会绕开守卫，拍出来的东西证明不了"产品是这样打开的"。
## ⚠ `UiKit.VIEW == (640,360)` ⇒ 界面 `Control` 的矩形与截图 **1:1**，可以直接比 `get_visible_rect()`。
## ⚠ HUD 是 `main.tscn` 里的 `CanvasLayer`（默认 `layer = 1`）⇒ 在锻造层（`layer = 20`）**之下**，不会盖住界面。
func _shoot_forge_ui() -> void:
	_check("⑧ 前提：锻造界面未打开、世界未暂停（否则 `open_forge()` 会被互斥守卫挡掉）",
		main.forge_screen == null and not get_tree().paused,
		"forge 已开=%s ｜ paused=%s" % [str(main.forge_screen != null), str(get_tree().paused)])
	main.open_forge()
	await _wait(10)
	var forge: ForgeScreen = main.forge_screen
	_check("⑧ 铁匠界面打开（真实入口 `open_forge()`）", forge != null and is_instance_valid(forge))
	if forge == null:
		return
	var slots := forge.find_children("Slot*", "Button", true, false)
	var tabs := forge.find_children("Tab*", "Button", true, false)
	_check("⑧ 13 个部位格 + 2 个页签（`E36` / `Design/27 §3`）",
		slots.size() == 13 and tabs.size() == 2,
		"实得 %d 格 / %d 页签" % [slots.size(), tabs.size()])
	_check("⑧ 部位格数 = `SlotIds.ARMOR`（数据驱动，⛔ 不是写死 13）",
		slots.size() == SlotIds.ARMOR.size(),
		"实得 %d ｜ `SlotIds.ARMOR` = %d" % [slots.size(), SlotIds.ARMOR.size()])
	var tab_texts: Array[String] = []
	for t in tabs:
		tab_texts.append((t as Button).text)
	_check("⑧ 两个页签的字面与顺序 = 锻造 / 升级（`TAB_TEXTS`）", tab_texts == ["锻造", "升级"],
		"实得 %s" % str(tab_texts))
	_check("⑧ 默认停在「锻造」页（`TAB_FORGE`）", forge._tab == ForgeScreen.TAB_FORGE,
		"实得 _tab=%d" % forge._tab)
	# 版式：13 格（3 行）+ 2 页签都要落在 640×360 内、⛔ 不许出血
	var vp := get_viewport().get_visible_rect()
	var grid_ok := true
	var grid_msg := ""
	var span_msg := ""
	for s in slots:
		var b := s as Button
		var r := Rect2(b.global_position, b.size)
		if not vp.encloses(r):
			grid_ok = false
		grid_msg += "%s=%s " % [b.name, str(r)]
		span_msg = "%s=%s" % [b.name, str(r)] if span_msg.is_empty() else span_msg
	var last_grid := ""
	if not slots.is_empty():
		var lb := slots[slots.size() - 1] as Button
		last_grid = "%s=%s" % [lb.name, str(Rect2(lb.global_position, lb.size))]
	_check("⑧ 13 个部位格全部落在 640×360 内（首格 %s ／ 末格 %s）" % [span_msg, last_grid], grid_ok, grid_msg)
	var tabs_ok := true
	var tabs_msg := ""
	for t in tabs:
		var b := t as Button
		var r := Rect2(b.global_position, b.size)
		if not vp.encloses(r):
			tabs_ok = false
		tabs_msg += "%s「%s」=%s " % [b.name, b.text, str(r)]
	_check("⑧ 两个页签全部落在 640×360 内", tabs_ok, tabs_msg)
	# `D-163③` 串味守卫（组长 `m03159`）：界面 `bgm_key` 必须是 `rest` —— 写 `shop` 会把休息层音乐永久留错
	_check("⑧ 开锻造屏**不改** BGM：界面 `bgm_key` == rest 且当前仍是 rest（⛔ 不许 shop）",
		forge.bgm_key == &"rest" and Bgm.requested_key() == &"rest",
		"界面 bgm_key=%s ｜ 当前=%s" % [str(forge.bgm_key), str(Bgm.requested_key())])
	await _capture(OUT_FORGE_UI)
	shot_notes.append("%s ｜ 部位格 %d 个（首 %s ／ 末 %s）｜ 页签 %s ｜ BGM=%s"
		% [OUT_FORGE_UI, slots.size(), span_msg, last_grid, str(tab_texts), str(Bgm.requested_key())])
	main.close_forge()
	await _wait(6)
	_check("⑧ 关屏后世界恢复（`paused == false`）", not get_tree().paused,
		"实得 paused=%s" % str(get_tree().paused))

# ---------------------------------------------------------------- 工具
func _interactables() -> Array[Interactable]:
	var out: Array[Interactable] = []
	for c in main.get_node("Entities").get_children():
		var it := c as Interactable
		if it != null and not it.is_queued_for_deletion():
			out.append(it)
	return out

func _boss() -> EnemyBoss:
	for child in main.get_node("Entities").get_children():
		var b := child as EnemyBoss
		if b != null and not b.is_queued_for_deletion():
			return b
	return null

func _blade() -> BossBlade:
	for n in get_tree().get_nodes_in_group(BossBlade.GROUP):
		var b := n as BossBlade
		if b != null and is_instance_valid(b):
			return b
	return null

## 屏幕上**真正在画**的那一层的 `modulate`：方向层可见就用方向层，否则退回 `Body`。
## 【task-89】`_update_dir_layer()` 在有方向表时把 `Body` 藏掉（`body.visible = false`）⇒
## 只读 `body.modulate` 会在「断言过了、画面里却没红」的情况下照样绿 ——
## `deliver_boss_enraged.png` 第一版就是这么过的（Boss 全身没变红，自检 45/45 全绿）。
func _visible_art_modulate(e: EnemyBase) -> Color:
	if e._dir_sprite != null and e._dir_sprite.visible:
		return e._dir_sprite.modulate
	return e.body.modulate

## 藏 main + 所有可见 `CanvasLayer`（返回值用于还原；⚠ 不含本脚本自己新建的取景层 —— 那是之后建的）
func _hide_game_for_ui() -> Dictionary:
	var layers: Array[CanvasLayer] = []
	var was_visible := main.visible
	main.visible = false
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var cl := n as CanvasLayer
		if cl != null and cl.visible:
			cl.visible = false
			layers.append(cl)
	return {"main": was_visible, "layers": layers}

func _restore_game_after_ui(hidden: Dictionary) -> void:
	main.visible = bool(hidden.get("main", true))
	for cl in hidden.get("layers", []):
		if is_instance_valid(cl):
			(cl as CanvasLayer).visible = true

## ⑨ 装备 / 背包界面：**每件装备都有示意图**（用户 2026-10-18「同时为每个装备生成示意图」）。
## 造料：哥布林 3 件穿上（头 / 胸 / 右臂）+ 吟游诗人·忍者·锻造 各一件进背包
## ⇒ 一张图里同时出现「多个主题 × 多个部位」，换肤色/换部位都能看出来。
func _shoot_inventory() -> void:
	main.intro_enabled = false
	main.intro_force_in_tests = false
	if main.intro != null and main.intro.is_active():
		main.intro.close()
		await _wait(6)
	main._start_run()
	await _wait(8)
	# 构图卫生："出发"toast 与休息层一样，会悬在图上（见 `_shoot_rest_room()` 的同一处理）
	if main.hud != null:
		main.hud.show_message("", 0.0)
	await _wait(2)
	var worn: Array[EquipmentData] = []
	for slot_id in [&"slot_helmet", &"slot_chest", &"slot_right_arm"]:
		var it := EquipmentData.make_armor(slot_id, 1, null, "set_goblin")
		if player.loadout.equip(it):
			worn.append(it)
	var bagged: Array[EquipmentData] = []
	for pair in [["set_bard", &"slot_left_foot"], ["set_ninja", &"slot_mask"],
			["set_forged", &"slot_left_leg"]]:
		var it := EquipmentData.make_armor(pair[1], 2, null, String(pair[0]))
		if player.inventory.add(it):
			bagged.append(it)
	_check("⑨ 前提：身上 3 件 / 背包 3 件", worn.size() == 3 and bagged.size() == 3,
		"穿上 %d / 入包 %d" % [worn.size(), bagged.size()])
	# ① 数据层：六件都得有图（`EquipmentData.make_armor()` 里按「主题 + 部位」取）
	var missing: Array[String] = []
	for it: EquipmentData in worn + bagged:
		if it.icon == null:
			missing.append(it.display_name)
	_check("⑨ 六件装备全部带示意图（`icon != null`）", missing.is_empty(),
		str(missing).substr(0, 120))
	# ② 同一部位换主题必须换图（否则等于"所有套共用一张图"）
	_check("⑨ 同部位换主题会换图（哥布林头盔 ≠ 锻造头盔）",
		EquipmentData.armor_icon_for(&"slot_helmet", "set_goblin")
		!= EquipmentData.armor_icon_for(&"slot_helmet", "set_forged"))
	# ③ 界面层：格子里真的画出了 6 个 `TextureRect`
	# 【用户 m11009】附近掉落栏要"看得见东西" —— 先把几件装备摆到玩家脚边（截图专用布景）。
	# ⚠ 本脚本 `extends Node`（不是 `TestBase`）⇒ 不能用 `_spawn_item()` / `_collected_items()`，
	#   这里直接建 `ItemPickup`（与 `TestBase._spawn_item()` 同一套三行）。
	for child in main.entities.get_children():
		var old_ip := child as ItemPickup
		if old_ip != null:
			old_ip.queue_free()
		var old_wp := child as WeaponPickup
		if old_wp != null:
			old_wp.queue_free()
	for item: EquipmentData in bagged:
		var drop := ItemPickup.new()
		drop.setup(item, ItemPickup.DEFAULT_RADIUS)
		main.entities.add_child(drop)
		drop.global_position = player.global_position + Vector2(28.0, 0.0)
	var extra := ItemPickup.new()
	extra.setup(EquipmentData.make_armor(&"slot_hips", 3), ItemPickup.DEFAULT_RADIUS)
	main.entities.add_child(extra)
	extra.global_position = player.global_position + Vector2(0.0, 34.0)
	main.open_inventory()
	await _wait(8)
	var scr := main.inventory_screen
	_check("⑨ 装备栏建起来了", scr != null and is_instance_valid(scr))
	if scr == null:
		return
	var rects := _count_texture_rects(scr)
	# ⚠ 只断 `>= 6`：界面里另有 1 个非物品用途的 `TextureRect`（实测 7），
	#   逐个绑定来源太脆（界面改版必红），这里只保证"六件都画成了图、没退回色块"。
	_check("⑨ 界面上画出至少 6 个示意图（数 `TextureRect`）", rects >= 6, "实得 %d" % rects)
	await _capture(OUT_INVENTORY)
	main.close_inventory()
	await _wait(4)
	# 归还造料，免得影响后面的截图
	for it: EquipmentData in worn:
		player.loadout.unequip(player.loadout.main_slot(it))
	for it: EquipmentData in bagged:
		player.inventory.remove(it)
	await _wait(2)

func _count_texture_rects(n: Node) -> int:
	var count := 0
	if n is TextureRect:
		count += 1
	for child in n.get_children():
		count += _count_texture_rects(child)
	return count

func _collect_cards(n: Node, out: Array[Control]) -> void:
	if n is Control and n.get_node_or_null("Portrait") != null:
		out.append(n as Control)
	for c in n.get_children():
		_collect_cards(c, out)

func _all_label_texts(n: Node) -> Array[String]:
	var out: Array[String] = []
	if n is Label:
		var t := (n as Label).text
		if not t.is_empty():
			out.append(t)
	for c in n.get_children():
		out.append_array(_all_label_texts(c))
	return out

func _check(label: String, cond: bool, extra: String = "") -> void:
	checked += 1
	if cond:
		print("PASS %s%s" % [label, ("  ｜ " + extra) if not extra.is_empty() else ""])
	else:
		ok = false
		printerr("FAIL %s%s" % [label, ("  ｜ " + extra) if not extra.is_empty() else ""])

## 把玩家血量换成"正常一局"的读数（100 上限 / 62 当前）。
## 【为什么要做】Boss 那两张图必须先把玩家血量抬到 999 才能扛住 6 只召唤物 1.5s 的围殴，
## 但**交付图左上角会显示 `997.0/999`** —— 那是 harness 的痕迹，不是游戏里的样子。
## `Health` 只通过 `health_changed` 告诉 HUD（`hud.gd` 只读 `Health.current_health`）⇒ 改完要补发一次。
func _normalize_player_hp() -> void:
	var p := player
	if p == null or p.health == null:
		return
	p.health.max_health = 100
	p.health.current_health = 62.0
	p.health.health_changed.emit(p.health.current_health, p.health.max_health)

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var raw := Vector2i(image.get_width(), image.get_height())
	if raw != EXPECT:
		push_warning("[t88] 渲染尺寸 %s ≠ 交付尺寸 %s ⇒ 最近邻重采样后保存"
			% [str(raw), str(EXPECT)])
		image.resize(EXPECT.x, EXPECT.y, Image.INTERPOLATE_NEAREST)
	var err := image.save_png(path)
	if err != OK:
		push_error("保存截图失败：%d（%s）" % [err, path])
	_check("截图尺寸 == 640×360（%s）" % path.get_file(),
		Vector2i(image.get_width(), image.get_height()) == EXPECT,
		"渲染=%s 落盘=%dx%d" % [str(raw), image.get_width(), image.get_height()])
	print("SAVED %s  %dx%d" % [path, image.get_width(), image.get_height()])

func _wait(n: int) -> void:
	for i in n:
		# 【保险】万一根节点已被移出场景树（例如触发了 `App.goto_settlement()` 切场景），
		# 继续 `await get_tree().physics_frame` 会一直抛 `data.tree is null` 并把协程卡死。
		if not is_inside_tree():
			return
		await get_tree().physics_frame
