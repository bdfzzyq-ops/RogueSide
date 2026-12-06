class_name EnemyShaman
extends EnemyBase

## ============================================================================
## 哥布林祭祀（`Design/14 §7` · `task-47`）
## ============================================================================
##
## 【行为】找**附近血量百分比最低的队友**（含自己）→ 走到**队友背离玩家的那一侧**（"躲在他身后"）
## → 引导 **3.0 s**、每 **1.0 s** 一跳、每跳 = **被治疗者上限的 10%**（一轮 30%）→ CD **5.0 s**。
## **受击即打断**（`_cd_left = 5.0` 重算）、**对 Boss 无效**（精英留白名单过滤位）。
##
## 【来源】用户原话（`D-79`③）：「祭祀完整规则 = 找附近血量最低的队友 → 躲到队友身后 →
## 治疗 3s / 每秒 10% 最大生命 / 5s CD / 受击即打断 / 对精英与 Boss 无效」。
## 本节每个"程序必须猜的点"都由 `Design/14 §7.1~7.7` 钉成唯一取值，下面逐条对上。
##
## 【这是第三个 AI 模式】基类只有"追"与"保持距离"两套；祭祀需要"找最低血队友 → 走到其背离玩家一侧"
## ⇒ 是**新增模式**，不是参数改动（§7.4 明文）。
##
## ⚠ **不要做成"连续流"**（§7.2）：用户说的是"每秒" ⇒ 做成连续 `dt × 10%` 会把 3 跳变成无数跳，
## HUD 的小数跳动不可读，而且**打断的收益**会变得难以感知 —— 而"打断有实际收益"正是这个设计的核心。

## 治疗 / 搜索半径（px）＝ **140**（§7.3；用户"按推荐的来"，原建议区间 120~160）
@export var heal_radius: float = 140.0
## 引导时长（s）＝ **3.0**
@export var channel_time: float = 3.0
## 每跳间隔（s）＝ **1.0** ⇒ **3 跳**（t = 1.0 / 2.0 / 3.0）
@export var tick_interval: float = 1.0
## **每跳比例** = 被治疗者 `max_health × 0.10`；一轮 = 30%（三跳合计）
@export var heal_ratio_per_tick: float = 0.10
## CD（s）＝ **5.0**。⚠ 与"打断后重算"**共用同一个变量** `_cd_left`（§7.6）：
## 起手（进 `SEEK`）起算 5.0 s ⇒ 完整一轮 ≈ 3.0 s 引导 + 约 2.0 s 空档。
@export var attack_cooldown: float = 5.0
## "躲到队友身后"的偏移（px）＝ **48**。
## ⚠ **必须 > `enemy_base.gd::separation_radius = 39`**（否则躲位点会被敌我分离力推开，
## 变成一个不稳定平衡 —— §7.4 明写了这条理由）。48 仍在治疗半径 140 内（余量 92 px）。
@export var seek_offset: float = 48.0
## 就位判据（px）＝ **6**
@export var arrive_tolerance: float = 6.0
## 就位超时（s）＝ **1.5** ⇒ 放弃位移、原地开始引导（房间有柱子会挡路，卡死会被当成 AI 坏了）
@export var seek_timeout: float = 1.5
## 引导期动画（`Design/14 §3`：祭祀/法师另有 `cast`）。素材未到时回退 `attack`。
@export var cast_anim: StringName = &"cast"

## 子状态。基类的 `State` 只有 IDLE/PATROL/CHASE/ALERT/ATTACK/HURT/DEAD，
## 祭祀的"找位 → 引导"两段都跑在 `State.ATTACK` 里（这样受击/死亡链路完全复用基类）。
enum Phase { NONE, SEEK, CHANNEL }

var _phase: Phase = Phase.NONE
var _cd_left: float = 0.0
var _target: EnemyBase = null
var _seek_timer: float = 0.0
var _channel_timer: float = 0.0
var _next_tick: float = 0.0
var _ticks_done: int = 0

# ================================================================ 毒阵（DOT 的第一个"源"）
## 【用户口径 2026-10-17】「祭司在队友全部死亡之后会在玩家脚下放毒阵」。
## ⇒ 触发条件 = **同房间只剩自己**；毒阵本体（1.5 s 积累 + 0.5/秒 × 2 秒）在 `PoisonPatch` 里，
## 这里只负责"什么时候、放在哪"。
## ⚠ 与治疗**互斥**：只剩自己时已经没有"队友"可治 ⇒ `_pick_target()` 自然返回 null，
## 不会出现"边奶边放毒"的两套循环抢 `State.ATTACK`。
const POISON_CD: float = 4.0
## 放毒的有效距离（px）：玩家太远时先靠近（仍走"远离玩家"会让它永远放不到 ⇒ 超过这个距离就往玩家走）
const POISON_RANGE: float = 240.0

var _poison_cd_left: float = 0.0
var _poison_spawned: int = 0

func _ready() -> void:
	super._ready()
	_cooldown = 0.0

# ================================================================ 主循环
## ⚠ **不要覆写 `_physics_process()`**（第一版我写错了）：基类在**它自己**的
## `_physics_process()` 里处理 `dummy` 短路、`HURT` 硬直与 `move_and_slide()`；
## 覆写并 `super.` 之后自己再跑一遍逻辑，会得到"冷却减两次 / 状态机跑两遍"。
## 基类为此留了钩子 `_process_cooldown(delta)`（每帧调用一次，`dummy` 时也调用）——
## `_cd_left` 是**本类**的 5 s CD 唯一真相源（§7.6：与"打断后重算"共用同一个变量），
## 与基类的 `_cooldown`（那是"多久能再打一次"的通用字段）**刻意分开**。
func _process_cooldown(delta: float) -> void:
	if _cd_left > 0.0:
		_cd_left = maxf(0.0, _cd_left - delta)
	if _poison_cd_left > 0.0:
		_poison_cd_left = maxf(0.0, _poison_cd_left - delta)

## 进入条件三条全满足才起手（§7.4）：① CD 就绪；② 目标池非空；③ 自身不在受击硬直
func _can_start() -> bool:
	return _cd_left <= 0.0 and state != State.DEAD and _timer <= 0.0

## ⚠ **必须覆写 `_tick_chase()` —— 否则祭祀永远不会施法。**
##
## 【为什么】基类的追击是"`_can_attack(dist)` 成立就 `_enter_attack()`"，而
## **`attack_range` 默认只有 34 px**（贴脸）。祭祀的治疗半径是 **140 px**：它要治的是
## **远处的残血队友**，不是"走到玩家脸上才开始奶"。所以这里自己判"谁该被治"，命中就进 ATTACK。
##
## 【为什么"非施法期 = 远离玩家"放在这里】§7.4：祭祀的距离口径是"**离玩家最远**"，
## 那不是基类的"追玩家"、也不是 `enemy_ranged` 的"维持 prefer_distance" ⇒ 第三种位移模式。
func _tick_chase(delta: float) -> void:
	# ① 只剩自己 ⇒ 开始放毒（与治疗互斥：没有队友可治时 `_pick_target()` 恒为 null）
	if _only_self_left():
		_tick_poison(delta)
	# ② 有活可干（有残血可治 + CD 就绪 + 不在受击硬直）⇒ 起手（进 ATTACK：SEEK → CHANNEL）
	if _can_start() and _pick_target() != null:
		_enter_attack()
		return
	# ③ 没活干：**远离玩家**（§4.4 / §7.4）
	#   ⚠ 只剩自己且玩家在放毒射程外 ⇒ 反过来**靠近**（否则永远够不到，毒阵形同不存在）
	var away := Vector2.RIGHT
	if _player != null and is_instance_valid(_player):
		var p := global_position - _player.global_position
		if p.length() > 0.01:
			away = p.normalized()
		if _only_self_left() and p.length() > POISON_RANGE * 0.9:
			away = -away
		_face(away)
	_move(away, move_speed, delta)

func _can_attack(distance: float) -> bool:
	return distance <= detect_radius and has_line_of_sight()

# ================================================================ 毒阵
## 同房间是否只剩自己（= 队友全部死亡）。`group "enemies"` 里其他还活着的敌人都算队友。
## ⚠ 用 `State.DEAD` 判活，不用 `health.is_alive()`：死亡动画期间两者可能短暂不一致，
##   而"只剩自己"这条是**一次性状态切换**，用状态机字段更稳定。
func _only_self_left() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not is_instance_valid(e):
			continue
		var enemy := e as EnemyBase
		if enemy == null or enemy.state == State.DEAD:
			continue
		return false
	return true

func _tick_poison(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _poison_cd_left > 0.0:
		return
	if not has_line_of_sight():
		return
	if global_position.distance_to(_player.global_position) > POISON_RANGE:
		return
	_poison_cd_left = POISON_CD
	_poison_spawned += 1
	_play_cast_anim()
	var patch := PoisonPatch.new()
	var container := Fx.find_container(self)
	if container == null:
		container = get_parent()
	if container == null:
		return
	container.add_child(patch)
	patch.global_position = _player.global_position

# ——— 测试读口（⛔ 不参与玩法）———
func poison_spawned() -> int:
	return _poison_spawned

func poison_cd_left() -> float:
	return _poison_cd_left

func _enter_attack() -> void:
	super._enter_attack()
	velocity = Vector2.ZERO
	_target = _pick_target()
	if _target == null:
		# **全员满血 ⇒ 不施法**（池为空不进 CHANNEL，**CD 不启动** —— 避免 5 s 一次的空放，§7.3）
		_phase = Phase.NONE
		_enter_idle()
		return
	_phase = Phase.SEEK
	_seek_timer = 0.0
	_cd_left = attack_cooldown          # ← **从"起手"起算** 5.0 s（§7.6）
	_play_cast_anim()

## 【`Design/21 §1.5`】祭祀的动作目录是 **`cast`**（与法师同款；不是 `attack`）。
func attack_action_name() -> StringName:
	return &"cast"

## 【task-23 / `Design/21 §1.5`】祭祀 `cast` 的表现窗口 = **施法前 0.6 s**（4/1/1 分段）；
## 之后 **2.4 s 停在引导帧**（见 `attack_anim_hold_frame()`）——⛔ **不循环、不回到抬手首帧**。
const CAST_ANIM_WINDOW: float = 0.6
## 抬手段占整段的比例（规格 4/1/1 ⇒ 抬手 4 帧 / 6 帧）。
const CAST_WINDUP_SHARE: float = 4.0 / 6.0

func attack_anim_window() -> float:
	return CAST_ANIM_WINDOW

## 播到**引导帧**（= 抬手结束后的第一帧）就停住 —— 这正是规格说的"之后 2.4 s 停在引导帧"。
func attack_anim_hold_frame(total_frames: int) -> int:
	if total_frames <= 0:
		return -1
	return clampi(int(round(float(total_frames) * CAST_WINDUP_SHARE)), 0, total_frames - 1)

func _tick_attack(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, friction * 1.5 * delta)
	if _target == null or not is_instance_valid(_target) or not _target.health.is_alive():
		# 目标死亡 ⇒ 中断引导（进 CD，`_cd_left` **从 5.0 重算**，§7.3）
		_interrupt()
		return
	if _target.global_position.distance_to(global_position) > heal_radius:
		# 目标走出 140 px ⇒ 中断引导（同上）
		_interrupt()
		return
	if _phase == Phase.SEEK:
		_tick_seek(delta)
	else:
		_tick_channel(delta)

# ================================================================ SEEK
func _tick_seek(delta: float) -> void:
	_seek_timer += delta
	var spot := _seek_spot()
	var to_spot := spot - global_position
	if to_spot.length() > 0.01:
		_face(to_spot)
		_move(to_spot.normalized(), move_speed, delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	# 到位 ≤ 6 px **或** 超时 1.5 s ⇒ 开始引导（超时是为了"柱子挡路时不卡死"）
	if to_spot.length() <= arrive_tolerance or _seek_timer >= seek_timeout:
		_enter_channel()

## 躲位点 = `target.pos + away × 48`，`away = (target.pos − player.pos).normalized()`
##（= **队友背离玩家的那一侧** —— 用户裁决原文，§7.4）
func _seek_spot() -> Vector2:
	var t_pos := _target.global_position
	var p_pos := _player.global_position if (_player != null and is_instance_valid(_player)) \
		else t_pos + Vector2.RIGHT
	var away := t_pos - p_pos
	if away.length() < 1.0:
		# 退化（§7.4）：队友与玩家几乎重合 ⇒ 取**祭祀当前朝向的反方向**，避免 `normalized()` 抖动
		away = Vector2.RIGHT.rotated(aim_pivot.rotation + PI)
		if away.length() < 1.0:
			away = Vector2.RIGHT
	return t_pos + away.normalized() * seek_offset

# ================================================================ CHANNEL
func _enter_channel() -> void:
	_phase = Phase.CHANNEL
	_channel_timer = 0.0
	_next_tick = tick_interval           # 第一跳在 t = 1.0（3.0 s 内恰好 3 跳）
	_ticks_done = 0
	velocity = Vector2.ZERO
	_play_cast_anim()

func _tick_channel(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, friction * 2.0 * delta)
	_channel_timer += delta
	while _channel_timer >= _next_tick:
		_next_tick += tick_interval
		_heal_tick()
	if _channel_timer >= channel_time:
		# 正常跑完一轮 ⇒ 回 CD 余量（`_cd_left` 从起手算起 5.0 ⇒ 还剩约 2.0 s）
		_phase = Phase.NONE
		_enter_chase()

## 单跳治疗。**基数 = 被治疗者的 `max_health`**（§7.1 明确采用目标的上限，不是施法者的）
## ⇒ 治疗量收敛在这**一个函数**里（§7.1「落点收敛到一处」：将来要改只翻这里）。
func _heal_tick() -> void:
	_ticks_done += 1
	if _target == null or not is_instance_valid(_target) or not _target.health.is_alive():
		return
	# 【task-23 / `Design/18 §7.1-3】治疗音（`heal`）—— **每一跳**响一次（3 跳/轮 ⇒ 每秒 ≤1 次）。
	# ⚠ 放在"目标有效"判断**之后**：目标没了就不该响（否则空放也出声）。
	Sfx.play(&"heal")
	var before := _target.health.current_health
	_target.health.heal(_heal_amount_for(_target))
	var healed := _target.health.current_health - before
	# 强制反馈（§7.8）：被治疗者身上必须看得见"这一跳奶了多少"。
	# ⚠ 显示**实际回复量**（满血跳会被 `heal()` 截断，显示名义值会骗人）。
	_feedback_heal(_target, healed)

func _heal_amount_for(target: EnemyBase) -> float:
	if target == null:
		return 0.0
	return float(target.health.max_health) * heal_ratio_per_tick

func _feedback_heal(target: EnemyBase, healed: float) -> void:
	if healed <= 0.01:
		return
	# 【本轮做法】复用既有 `Fx` 的尘/命中特效做"落到被治疗者身上"的可见反馈，
	# 不走 HUD 飘字（那需要一个全局飘字层，属另一件事）。
	# ⚠ 绿色光环/`+N` 的**完整**表现见 `Design/14 §7.8`；程序侧本轮先保证"看得见有治疗发生"，
	# 形态要不要细化等美术/设计给口径（已写进交付报告的对外需求）。
	Fx.spawn(Fx.find_container(self), FX_DUST, &"puff", target.global_position)

# ================================================================ 目标池（§7.3）
## 选"附近血量**百分比**最低的队友"（含自己）。
## 平手（比例相同）⇒ **距离最近** ⇒ 再平手 ⇒ `instance_id` 最小（**只为确定性/可复现**，§7.3）。
## ⚠ 过滤写成**白名单（= 杂兵）而不是黑名单（= 非 Boss）**（§7.7 明文要求）。
func _pick_target() -> EnemyBase:
	var best: EnemyBase = null
	var best_ratio := 2.0
	var best_dist := 1e20
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as EnemyBase
		if e == null or not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		if not _is_healable(e):
			continue
		var r := e.health.ratio()
		var d := e.global_position.distance_to(global_position)
		var better := false
		if r < best_ratio - 0.0001:
			better = true
		elif absf(r - best_ratio) <= 0.0001 and d < best_dist - 0.0001:
			better = true
		elif absf(r - best_ratio) <= 0.0001 and absf(d - best_dist) <= 0.0001 \
				and (best == null or e.get_instance_id() < best.get_instance_id()):
			better = true
		if better:
			best = e
			best_ratio = r
			best_dist = d
	return best

## **白名单过滤（= 可被治疗的杂兵）**。四项排除全在这里，别散到调用点：
##   ① 已死亡；② 满血（`current_health >= max_health`，§7.3）；
##   ③ **Boss**（`GoblinData.is_boss(type_of(variant_id))`，§7.7）；④ **精英**（本轮无此档位 ⇒ 留白名单位）。
func _is_healable(e: EnemyBase) -> bool:
	if not e.health.is_alive():
		return false
	if e.health.current_health >= float(e.health.max_health):
		return false
	if _is_boss_enemy(e):
		return false
	if _is_elite(e):
		return false
	return true

func _is_boss_enemy(e: EnemyBase) -> bool:
	if e.variant_id.is_empty():
		return false
	return GoblinData.is_boss(EnemyTypeData.type_of(e.variant_id))

## 【本轮**永远 false** —— 工程里还没有"精英"这一档】留成**过滤位**（§7.7）：
## 精英待后续设计（`Design/14 §4.3` / `D-96`④）。将来加精英档位时**只改这里**，
## 目标池的白名单形状不用动。
func _is_elite(_e: EnemyBase) -> bool:
	return false

# ================================================================ 打断（§7.6）
## **只有祭祀自身**的 `damaged` 才算打断（被治疗者受击不算 —— 用户原话主语是"祭祀受击"）。
## 【为什么读 `damaged` 而不是 `health_changed`】`health.gd::take_damage()` 被
## `is_invincible` / `damage_multiplier == 0` / 已死亡吃掉时**返回 false 且不发 `damaged`**
## ⇒ "只有真实生效的伤害才算打断"这件事**天然成立**，本函数**不需要**自己判无敌。
func _on_damaged(amount: int, source_position: Vector2, is_crit: bool,
		knockback_power: float = 1.0) -> void:
	if state == State.DEAD:
		return
	var was_active := _phase != Phase.NONE
	if was_active:
		_interrupt()
	super._on_damaged(amount, source_position, is_crit, knockback_power)

## 打断的**唯一落点**：SEEK 与 CHANNEL **都可打断**（受击即整轮放弃，§7.6），
## 且 **`_cd_left = 5.0` 从被打断那一刻重算**（用户原话「否则会变成贴脸奶」）。
func _interrupt() -> void:
	_phase = Phase.NONE
	_target = null
	_ticks_done = 0
	_cd_left = attack_cooldown
	set_tint(Color.WHITE)

# ================================================================ 视觉
func _play_cast_anim() -> void:
	if body == null:
		return
	var frames := body.sprite_frames
	if frames != null and frames.has_animation(cast_anim):
		body.play(cast_anim)
	elif frames != null and frames.has_animation(&"attack"):
		body.play(&"attack")

# ================================================================ 查询（测试/调试用，不参与玩法）
func phase_name() -> StringName:
	match _phase:
		Phase.SEEK:
			return &"SEEK"
		Phase.CHANNEL:
			return &"CHANNEL"
		_:
			return &"NONE"

func cd_left() -> float:
	return _cd_left

## 【测试/调试用】把状态复位到"可以立刻起手"（CD 就绪、受击硬直计时清零、跳数清零）。
## ⚠ **为什么连 `_timer` 也要清**：`_timer` 在 `State.HURT` 里是**受击硬直**计时、
## 在 IDLE/PATROL 里是**状态超时**计时 —— 它不为 0 时 `_can_start()` 会拒绝起手
##（实测：上一次受击遗留的 `_timer` 让"引导 ③"整个没进 CHANNEL，红成 `ticks=0`）。
## ⚠ 也清 `_ticks_done`：它在正常跑完一轮后**不归零**（只在 `_interrupt()`/进 CHANNEL 时清），
## 测试拿它当"本轮跳数"读会读到上一轮的值。
func ready_cooldown() -> void:
	_cd_left = 0.0
	_cooldown = 0.0
	_timer = 0.0
	_ticks_done = 0

## 【测试/调试用】直接注入一个"引导进行中"的状态（相位 / 目标 / 计数 / CD 一次到位）。
## ⚠ 为什么要注入而不是"起手后等着观察"：① 起手后先走 `SEEK`（要走到队友背离玩家那一侧 48px），
## 不是立刻 `CHANNEL`；② `ticks_done` 在上一轮结束时**不归零**；③ 帧数 ↔ 秒数在本工程
## headless 下**不能换算**（实测每 20 帧 ≈ 1.1 s）。⇒ 想确定性地测"打断进行中的引导"，
## 只能把状态直接摆好（这正是 `D-95` 说的"构造真实交互"，而不是等运气）。
func begin_channel_for_test(target: EnemyBase) -> void:
	_target = target
	_cd_left = attack_cooldown
	_enter_channel()

func ticks_done() -> int:
	return _ticks_done

func current_target() -> EnemyBase:
	return _target
