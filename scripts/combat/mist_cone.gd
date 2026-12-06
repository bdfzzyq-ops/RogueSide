class_name MistCone
extends Node2D

## ============================================================================
## 锥形毒雾（哥布林祭祀法杖）—— `D-313`
## ============================================================================
##
## 【它解决什么】祭祀法杖原来是"每 0.06s 发一颗子弹"，视觉上是**一串弹丸**。
## 用户 2026-10-25：改成「面前一片扇形区域，像祭祀的毒阵一样，毒雾同时向扇形所有
## 方向喷出」——即**不生成弹体**，改成在玩家面前持续结算的一块区域。
##
## 【口径】
##  · 几何：以本节点为顶点、沿 `rotation` 方向张开 `±half_deg`、半径 `radius` 的扇形；
##  · 节奏：每 `tick_interval` 秒结算一次（**不是每帧**，否则几十敌同帧狂掉血且特效炸屏）；
##  · 伤害：走 `Hurtbox.apply_damage(..., DamageKind.Kind.DOT, ...)`，⛔ 不走 `receive_hit()`
##    （毒雾不是"一次命中"，走命中链会触发击退/命中特效/暴击跳字，不符合"雾"的语义）；
##  · 附毒/减速**不在这里写**：结算完调 `hit_hook`（玩家侧 `_on_weapon_hit()`），
##    保证叠毒/减速只有一处实现（`D-305`/`D-312`）。
##
## 【⛔ 不拍数值】半径/张角/伤害/间隔全部由 `WeaponData` 传入（`cone_*` 字段）。
##
## 【圈选口径】组拿候选（`"enemies"`）+ `is_targetable()` + 距离 + 点积判扇形，
## ⛔ 不用 `intersect_shape`（只在物理帧内合法）。

const SEGMENTS: int = 16

var radius: float = 150.0
var half_deg: float = 26.0
var tick_interval: float = 0.25
var damage: int = 1
## 命中回调：玩家侧 `_on_weapon_hit(area)`（叠毒/减速的唯一实现处）
var hit_hook: Callable = Callable()

var _acc: float = 0.0
var _time: float = 0.0
var _hits_total: int = 0

func setup(p_radius: float, p_half_deg: float, p_tick: float, p_damage: int) -> void:
	radius = maxf(8.0, p_radius)
	half_deg = clampf(p_half_deg, 1.0, 89.0)
	tick_interval = maxf(0.05, p_tick)
	damage = maxi(1, p_damage)
	queue_redraw()

func _ready() -> void:
	name = "MistCone"
	queue_redraw()

func hits_total() -> int:
	return _hits_total

## 扇形内的候选受击框（纯几何，测试直接用）
func boxes_in_cone(boxes: Array[Hurtbox]) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	var dir := Vector2.RIGHT.rotated(rotation)
	var cos_lim := cos(deg_to_rad(half_deg))
	for box in boxes:
		if box == null or not is_instance_valid(box):
			continue
		var off: Vector2 = box.global_position - global_position
		if off.length() > radius:
			continue
		if off.length() > 0.01 and off.normalized().dot(dir) < cos_lim:
			continue
		out.append(box)
	return out

func _physics_process(delta: float) -> void:
	_time += delta
	_acc += delta
	if _acc >= tick_interval:
		_acc = 0.0
		_tick_damage()
	# 【`D-313c`】喷流是动的 ⇒ 每帧重画（用户 2026-10-25：要"喷火"那种感觉）
	queue_redraw()

func _tick_damage() -> void:
	if not is_inside_tree():
		return
	var boxes: Array[Hurtbox] = []
	for n in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var box := n as Hurtbox
		if box == null or not (box.collision_layer & 64):
			continue
		var owner_node := box.get_parent()
		if owner_node != null and owner_node.has_method("is_targetable") and not owner_node.is_targetable():
			continue
		boxes.append(box)
	for box in boxes_in_cone(boxes):
		# 毒雾不是"命中"：不击退、无暴击、kind = DOT
		box.apply_damage(damage, global_position, false, 0.0, DamageKind.Kind.DOT, &"")
		_hits_total += 1
		if hit_hook.is_valid():
			hit_hook.call(box)

func _draw() -> void:
	# 【`D-313d`】用户 2026-10-25：「去掉梯形轮廓，增多圆形数量就对了」
	# ⇒ 不再画任何多边形（底雾梯形/枪口亮锥全删），整片雾**只由圆形雾团组成**：
	#    条数 5 → 9，每条 7 → 14 团，另在枪口补一圈小团；
	#    全部由 `_time` 驱动、确定性（⛔ 不用 rng，否则每帧重画会闪）。
	var half := deg_to_rad(half_deg)
	# ① 喷流主体：9 条 lane × 14 团，相位错开逐团往外冲
	var JETS := 9
	var PUFFS := 14
	for j in JETS:
		var lane: float = -half + 2.0 * half * (float(j) + 0.5) / float(JETS)
		var phase: float = fmod(_time * 1.7 + float(j) * 0.211, 1.0)
		for i in PUFFS:
			var u: float = fmod(phase + float(i) / float(PUFFS), 1.0)
			var dist: float = radius * (0.10 + 0.90 * u)
			# 横向摆动：越靠近枪口越大（喷出去时还在摆，远处已经拉直）
			var wob: float = sin(_time * 16.0 + float(i) * 1.3 + float(j) * 2.1) * 0.075
			var a2: float = lane + wob * (1.0 - u)
			var p := Vector2.RIGHT.rotated(a2) * dist
			var rad: float = 1.4 + 3.6 * (1.0 - u)
			var fade: float = 0.30 * (1.0 - u * 0.82)
			draw_circle(p, rad, Color(Palette.GOBLIN_Y_HI, fade))
			# 每团再压一个小的暗芯，让雾有层次（不是一片死亮）
			draw_circle(p, maxf(0.9, rad * 0.45), Color(Palette.GOBLIN_Y_MID, fade * 0.55))
	# ② 枪口一团密集小圆：代替原来的"亮锥"，让根部看起来是喷出来的
	var core_len: float = radius * 0.20
	var flick: float = 0.72 + 0.28 * sin(_time * 26.0)
	for k in 12:
		var a3: float = -half * 0.6 + 1.2 * half * float(k) / 11.0
		var d3: float = core_len * (0.25 + 0.75 * float(k % 4) / 3.0)
		var p3 := Vector2.RIGHT.rotated(a3) * d3
		var r3: float = 2.6 + 1.4 * (1.0 - d3 / maxf(core_len, 0.001))
		draw_circle(p3, r3, Color(Palette.GOBLIN_Y_HI, 0.26 * flick))
		draw_circle(p3, maxf(1.0, r3 * 0.5), Color(Palette.GOBLIN_Y_MID, 0.20 * flick))
