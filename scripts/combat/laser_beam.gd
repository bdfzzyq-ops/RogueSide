class_name LaserBeam
extends Node2D

## ============================================================================
## 法师持续光束（`Design/14 §8` / `§9` · `task-47`）
## ============================================================================
##
## 【它是什么】法师 `FIRING` 阶段的**站桩持续光束**：锁定方向、不穿透、不可被武器消除、
## **每 1.0 s 结算一次**（`take_damage()` 只收 int ⇒ 不能按帧扣小数 ⇒ 必须"累计 + 定跳结算"）。
##
## 【为什么"每跳 1 点"不行、要"每跳 2 点"】`Design/14 §8.3`：跳间隔必须 > 玩家无敌
## `invincible_time = 0.5 s`（否则第 2 跳被无敌吃掉），而"正好 0.5 s"是浮点/帧序相关的
## **不稳定边界** ⇒ 取 **1.0 s**。在"只收整数 + 跳 ≥ 1.0 s"下，2.0 s 的持续时间只够 **2 跳**
## ⇒ 每跳 2 点才有 DPS 2.0（站满全吃 4 点 = 玩家 6 血的 67%：重伤但不一击必杀）。
##
## 【"不可被武器消除"的两件事（`Design/14 §8.4`，缺一条就是"看起来像"）】
##   ① **本节点不进 `"enemy_projectile"` 组**（本文件全文没有 `add_to_group` —— 这是有意的）；
##   ② `player.gd::_deflect_enemy_bullets()` **按 `damage_kind` 查表**：本节点
##      `damage_kind = DamageKind.Kind.LASER` ⇒ `can_be_intercepted == false` ⇒ **砍不掉**。
## ⚠ 哪怕有人误把它加进组，② 仍然成立（那条负向断言就是钉这个）。
##
## 【判定宽 10 / 视觉宽 12】`D-28`「判定 ≤ 视觉」**对敌方攻击判定依然有效**
##（`D-107` 只管"敌方**受击框**"、不管"敌方**攻击框**"，见 `Design/14 §6.1` 的边界澄清）
## ⇒ 判定 10 px、视觉 12 px，两侧各留 1 px，避免"擦边即中"。
##
## 【墙截断】视觉与判定**同时**截断（`Design/14 §8.1` 结束条件），复用墙体物理层。

signal finished

## 光束从哪里发出（**世界坐标**）。由法师在 `setup()` 时注入。
var origin: Vector2 = Vector2.ZERO
## 锁定的方向（**释放瞬间锁死**，`FIRING` 期间不再转向 —— `Design/14 §8.1`）
## 【`D-215` 沙漠死神】**追踪光束**：`track_target` 非空时本字段每帧被改写（见 `_track`），
## 法师的光束不设它 ⇒ 逐位保持"锁死"语义。
var direction: Vector2 = Vector2.RIGHT
## 追踪目标（null = 不追踪）。⚠ 只改 `direction`，`origin` 由调用方每帧同步。
var track_target: Node2D = null
## 追踪角速度（rad/s）＝ 3.0 ⇒ 约 172°/s：玩家横向绕圈能甩开，站着不动必被打满
var track_speed: float = 3.0
## 伤害（每跳）。`take_damage()` 只收 int。
var damage: int = 2
## 每跳间隔（秒）。**必须 > 玩家 `invincible_time = 0.5`** ⇒ 取 1.0
var tick_interval: float = 1.0
## 光束持续时间（秒）＝ **2.0**（2 跳）
var duration: float = 2.0
## 射程（px）＝ **300**（= `enemy_ranged.gd::fire_range`，同"中远距离"口径）
var range: float = 300.0
## **判定宽**（px）＝ **10**（小于视觉宽 12，`D-28` 敌方攻击框口径）
var judge_width: float = 10.0
## **视觉宽**（px）＝ **12**（= 预警线宽，`Design/14 §8.2`）
var visual_width: float = 12.0
## 伤害类型。**显式 `LASER`** —— 消弹幕查表就看它（`Design/01-006`：不许用"在不在某个组"推断）
var damage_kind: int = DamageKind.Kind.LASER
## 【task-42 / `Design/26 §2.2-C`】**每跳施加的上抛/击退力度 = 0.59**（峰值 17.4px，轻档；
## 敌人→玩家三种攻击里介于箭矢 0.57 与战士挥砍 0.77 之间）。
## ⚠ **原来是 `0.0`**（光束既不推远也不抛高）⇒ 那会让"所有攻击的上抛都不同"这条规格在光束上失效；
##   `Design/26` 把它纳入"逐攻击"表 ⇒ 这里改成可配置并传给 `take_damage()`。
## ⚠ 这是法师专属，**玩家侧的激光武器** (`laser` = 普通远程武器) 走 `WeaponData.knockback_power = 0.53`，
##   两条路径**互不影响**。
var knockback_power: float = 0.59
## 【`D-190` 哥布林套装】这道光束**是谁放的族属**（空 = 不声明 ⇒ 不吃族属抗性）。
## 由 `enemy_mage.gd` 在造 `LaserBeam` 时写；逐跳结算时透传给 `Hurtbox.apply_damage()`。
var from_family: StringName = &""

## 【`D-278`】**光束头部的飞行速度**（px/s）。`0` = 瞬间全长（旧行为，死神追踪光束仍用这个）；
## `> 0` = 光束从 `origin` 以这个速度**长出去**，判定与视觉都只到头部位置 ⇒
## 出招后还有一段"看得见它过来"的时间，玩家可以横向躲开（用户 2026-10-24：
## 「给法师的激光弹道加上飞行速度，现在只要出手就无法躲避了」）。
var travel_speed: float = 0.0

var _elapsed: float = 0.0
var _next_tick: float = 0.0
var _hits_used: int = 0
var _player: PlayerController = null
var _line: Line2D = null
var _done: bool = false
## 【`D-278`】头部已经飞过的长度（只在 `travel_speed > 0` 时有意义）。
var _head: float = 0.0

func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as PlayerController
	_line = Line2D.new()
	_line.name = "Beam"
	_line.width = visual_width
	_line.default_color = Palette.HIT_ORANGE
	_line.z_index = 1
	add_child(_line)
	# ⚠ **刻意不 `add_to_group("enemy_projectile")`** —— 见文件头 ①。
	# 第 1 跳在释放瞬间（t = 0）结算：这样 2.0 s 内恰好 2 跳（t=0 / t=1.0），
	# 且与"玩家受击无敌 0.5 s"天然错开（不会出现"第 2 跳被无敌吃掉"）。
	if travel_speed <= 0.0:
		_tick_damage()
		_next_tick = tick_interval
	else:
		# 【`D-278`】有飞行速度时，第 1 跳必须在**头部长到全长之后**才算
		#（否则 t=0 那一跳打的是长度 0 的光束 ⇒ 白吃一跳、DPS 悄悄掉一半）。
		# 用射程上限估算到达时间（被墙截短只会更早到齐）。
		_next_tick = maxf(0.0, range / travel_speed)

func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	_track(delta)
	# 【`D-278`】头部往前飞：判定与视觉都跟随 `live_length()`
	if travel_speed > 0.0:
		_head = minf(beam_length(), _head + travel_speed * delta)
	while _elapsed >= _next_tick:
		_next_tick += tick_interval
		_tick_damage()
	_update_visual()
	if _elapsed >= duration:
		_finish()

## 【`D-215`】把方向朝目标缓慢转过去（限角速度，不是瞬间锁定 ⇒ 玩家有"绕开"的操作空间）。
func _track(delta: float) -> void:
	if track_target == null or not is_instance_valid(track_target):
		return
	var want := track_target.global_position - origin
	if want.length_squared() < 1.0:
		return
	var cur := direction.angle()
	var step := clampf(angle_difference(cur, want.angle()), -track_speed * delta, track_speed * delta)
	direction = Vector2.RIGHT.rotated(cur + step)

## 当前光束的实际长度（被墙截断后变短；`Design/14 §8.1`：视觉与判定同时截断）
func beam_length() -> float:
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(origin, origin + direction * range)
	query.collision_mask = 1          # World（与 `SightCheck` 同一层）
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return range
	return origin.distance_to(hit["position"])

func _tick_damage() -> void:
	_hits_used += 1
	if _player == null or not is_instance_valid(_player) or not _player.health.is_alive():
		return
	var len_now := live_length()
	if len_now <= 0.0:
		return
	# 判定 = "玩家到光束轴线的垂距 ≤ 判定宽/2" 且 "投影落在 [0, len] 内"
	#（**纯几何**，不做"整条线必中" —— `Design/14 §9.4` ③：横移出判定宽就必须不掉血）
	var to_player := _player.global_position - origin
	var along := to_player.dot(direction)
	if along < 0.0 or along > len_now:
		return
	var perp := absf(to_player.cross(direction))
	if perp > judge_width * 0.5:
		return
	# 【task-62】改走受击框的**唯一结算出口** `Hurtbox.apply_damage()`（原来直连 `take_damage()`）：
	# 减伤判定（`Design/01-006` 管线第二步）从此对光束也生效；`LASER` 可被减伤（表里 `true`）。
	# ⚠ 当前玩家减伤恒为 `0`（`Hurtbox.damage_reduction`；`armor_flat` 未接线）⇒ 本行**行为与改前逐位一致**。
	# ⚠ 不走 `receive_hit()`：光束没有"命中特效/音效"那套（`Design/14 §8.4` 按跳结算）。
	# 【task-42 / `Design/26 §2.2-C`】最后一个参数 = `knockback_power`（原为 `0.0` ⇒ 光束不推不抛）
	if _player.hurtbox != null:
		_player.hurtbox.apply_damage(damage, origin, false, knockback_power, damage_kind, from_family)
	else:
		_player.health.take_damage(damage, origin, false, knockback_power)

func _update_visual() -> void:
	if _line == null:
		return
	_line.width = visual_width
	_line.points = PackedVector2Array([origin, origin + direction * live_length()])

func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	queue_free()

## 本光束结算过几跳（测试用它断言"跳数"与"横移后不再掉血"）
func ticks_done() -> int:
	return _hits_used

## 【`D-278`】**当前有效长度**：判定与视觉都只到头部。
## `travel_speed <= 0` ⇒ 直接全长（旧行为逐位一致）；否则 `min(头部, 墙截断)`。
func live_length() -> float:
	var full := beam_length()
	if travel_speed <= 0.0:
		return full
	return minf(_head, full)

## 【`D-278`】头部还要飞多少秒才到全长（测试/调试用；已到齐返回 0）。
func travel_left() -> float:
	if travel_speed <= 0.0:
		return 0.0
	return maxf(0.0, (beam_length() - _head) / travel_speed)
