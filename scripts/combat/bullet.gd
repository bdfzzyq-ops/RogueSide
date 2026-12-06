class_name Bullet
extends Area2D

## ============================================================================
## 子弹（玩家和敌人共用同一个场景，贴图在运行时切换）
## ============================================================================
##
## 【敌我怎么区分】不写任何 if，靠物理层：
##   玩家子弹   layer=4(PlayerBullet)  mask=1(World) + 64(EnemyHurtbox)  = 65
##   敌方子弹   layer=5(EnemyBullet)   mask=1(World) + 32(PlayerHurtbox) = 33
## 贴图由 `mark_as_enemy()` 一并切换。
##
## 【分组】
##   "projectile"        所有子弹
##   "enemy_projectile"  敌方子弹 —— 武士的近战消弹幕查的就是这个组（Record 02-011）
##
## 【素材】`assets/sprites/spr_bullet_player.png` / `spr_bullet_enemy.png`（16×16）

@export var speed: float = 620.0
## 【`D-306`】由慢到快：> 0 时每帧 `speed += bullet_accel * delta`（默认 0 ⇒ 旧行为等价）
@export var bullet_accel: float = 0.0
@export var damage: int = 1
@export var lifetime: float = 1.2
## 【`D-321`】穿透剩余次数（> 0 时命中后继续飞）
@export var pierce_left: int = 0
## 【`D-326`】悬停阶段：> 0 时子弹**停在** `hold_center + hold_offset` 不动、不老化、不追踪，
## 倒计时结束后才开始正常飞行（法球环「先出现一圈、停一下、再飞出去」）。
@export var hold_left: float = 0.0
var hold_center: Vector2 = Vector2.ZERO
var hold_offset: Vector2 = Vector2.ZERO
var _pierced: Array = []
@export var crit_chance: float = 0.0
@export var crit_multiplier: float = 2.0
## 【`D-236`】暴击落地回调（见 `Hitbox.crit_notify`）。子弹由 `BulletSpawner` 注入。
var crit_notify: Callable = Callable()
## 【`Design/16:162`】弱点倍率（1.0 = 不做弱点判定）。命中时**再问敌人**"这一点是不是头/胸"
##（`EnemyBase.weakspot_multiplier_at()`）⇒ 两者的乘积、再乘暴击，就是这一发的最终伤害。
## ⚠ 判定用**命中点世界坐标**（子弹的 `global_position`），不是"瞄准点"：
##   擦边命中头、或者被击退后在头前爆掉，都按真实的接触位置算。
@export var weakspot_multiplier: float = 1.0
## 击退力度（← `WeaponData.knockback_power`）。受击方用它**同时**缩放
## 平面击退与视觉高度上抛（P-01）。
@export var knockback_power: float = 1.0
## 【`Design/14 §9` / `task-47`】伤害类型。**消弹幕的唯一判据**（`player.gd::_deflect_enemy_bullets()`
## 按它查表，不再按节点组推断）。
##   玩家子弹：`MELEE`（默认 `0`，本轮**没有**为它接任何消费路径 —— 消弹幕只作用于敌方）。
##   敌方子弹：`mark_as_enemy()` 里**显式**改成 `PROJECTILE_INTERCEPTABLE`。
## ⚠ **默认值刻意取 `0` = `MELEE`（"不可消"那一侧）**：`D-101` ③ 的教训是"给个看起来合理的
## 默认值 ⇒ 漏传静默降级"，所以默认必须落在**不会误消**的一侧；敌人子弹走的是**显式**赋值。
@export var damage_kind: int = DamageKind.Kind.MELEE
## 碰撞体尺寸。《美术规范》§13.3 定 12×8。
## 注意：这**不控制视觉大小** —— 视觉按素材 1:1 显示（见 _apply_look）。
@export var size: Vector2 = Vector2(12, 8)
## 染色。Color.WHITE = 保持素材原色。
@export var color: Color = Color.WHITE
@export var player_texture: Texture2D
@export var enemy_texture: Texture2D

var direction: Vector2 = Vector2.RIGHT

## 【`D-190` 哥布林套装 · 受击方向】**这一发是谁打的族属**（空 = 不声明，玩家子弹恒为空）。
## 落在命中那一刻传给受击方：`Hurtbox.family_damage_resist` 据此决定要不要吃"受该族伤害 −X%"。
var from_family: StringName = &""

## 【`D-190` 哥布林套装 · 输出方向】**命中前的额外伤害倍率回调**（由发射方注入）。
## 入参 = 被命中的 `Hurtbox`，返回倍率（`1.0` = 不变）。
## ⚠ 用回调而不是 `Bullet` 上存一个数：装备可能在飞行途中变化（换装/死亡），
##   命中那一刻读当前值才是玩家看到的口径；空回调 ⇒ 行为与改前**逐位相同**。
var damage_multiplier_fn: Callable = Callable()
## 【`D-245`】命中那一刻的**额外倍率**（秘术能量 = 连续两次命中同一目标后 ×2）。
## 与 `damage_multiplier_fn` 同一套注入方式（开枪时注入、命中时才取值），但**独立字段**：
## 归因不同（装备百分比 vs 武器特效），混在一起出问题时查不出来。
var hit_multiplier_fn: Callable = Callable()

var _age: float = 0.0
var _spent: bool = false

@onready var visual: Sprite2D = $Visual

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

	if visual != null and player_texture != null:
		visual.texture = player_texture
	_apply_look()
	rotation = direction.angle()

## 由发射方调用。必须在 add_child() 之后调用。
func launch(dir: Vector2, p_speed: float, p_damage: int, p_crit_chance: float, p_crit_mult: float) -> void:
	direction = dir.normalized()
	speed = p_speed
	damage = p_damage
	crit_chance = p_crit_chance
	crit_multiplier = p_crit_mult
	rotation = direction.angle()

## 【task-23 / `Design/21 §B`】给这一发换上"武器声明的弹丸贴图"（空 = 什么都不做）。
##
## 【为什么单独一个函数、不塞进 `launch()`】`launch()` 是既有签名（很多调用点/测试在用），
## 动它等于给所有发射点改接口 ⇒ 用**可选**的独立入口：`BulletSpawner` 只在"武器确实声明了贴图"
## 时才调它 ⇒ 没声明的武器（玩家全部枪械 / 法师 / 近战）**行为与改前逐字相同**。
## ⚠ `player_texture` / `enemy_texture` 是场景里的**默认**贴图；本函数只覆盖"当前这一发"的
## `visual.texture`，**不动层/掩码/伤害/速度/判定/lifetime/可消性**（`Design/21 §B`：只改表现）。
## ⚠ 旋转已由上面 `rotation = direction.angle()` 负责 ⇒ 贴图**必须画成"指向 +X"**（箭尖 +X）。
func apply_projectile_texture(tex: Texture2D) -> void:
	if tex == null or visual == null:
		return
	visual.texture = tex

## 标记为敌方子弹：切层 + 切贴图 + **显式声明伤害类型**。必须在 add_child 之前调用。
##
## 【`Design/14 §9` / `task-47`】这里是"敌方子弹 = 可击落弹幕"的**唯一声明点**：
## 普通弹幕声称 `PROJECTILE_INTERCEPTABLE` ⇒ 显式可消；法师光束**不走这条函数**、
## 自称 `LASER` + **不进 `"enemy_projectile"` 组** ⇒ 结构上不可消。
func mark_as_enemy(family: StringName = &"") -> void:
	collision_layer = 16     # EnemyBullet
	collision_mask = 1 | 32  # World + PlayerHurtbox
	damage_kind = DamageKind.Kind.PROJECTILE_INTERCEPTABLE
	from_family = family
	if visual != null and enemy_texture != null:
		visual.texture = enemy_texture

func _apply_look() -> void:
	if visual == null:
		return
	visual.modulate = color
	# 刻意**不按 size 缩放**：缩放像素画会破坏像素完美。
	# 视觉永远是素材原尺寸，size 只用来定碰撞体。

## 【`D-248`】弱追踪：每秒最大转向弧度 / 搜索半径（0 = 不追踪）。
## 只对归在 `"enemies"` 组里、且 `is_targetable()` 的敌人生效。
var homing_turn: float = 0.0
var homing_range: float = 0.0
## 【`D-302`】起飞后多久才允许追踪
var homing_delay: float = 0.0

func _steer_homing(delta: float) -> void:
	if homing_turn <= 0.0 or homing_range <= 0.0:
		return
	## 【`D-302`】飞行不足 `homing_delay` 秒不追踪（木制法杖：近距离要看清是三颗）
	if _age < homing_delay:
		return
	var best: Node2D = null
	var best_d := homing_range * homing_range
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Node2D
		if e == null or not is_instance_valid(e):
			continue
		if e.has_method("is_targetable") and not bool(e.call("is_targetable")):
			continue
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return
	var want := (best.global_position - global_position).angle()
	var step := clampf(angle_difference(direction.angle(), want), -homing_turn * delta, homing_turn * delta)
	direction = Vector2.RIGHT.rotated(direction.angle() + step)
	rotation = direction.angle()

## 【`D-328`】悬停结束（"松手"）的瞬间：方向直接指向当时最近的敌人。
## 用户口径：不是"各自沿原径向飞出、再靠 homing_turn 慢慢掰过去"，而是松手就朝最近的敌人。
## 只在这一帧做一次；没有可索敌的敌人 ⇒ 保持当前方向（不报错、不原地打转）。
## ⚠ **不受 `homing_delay` 限制**：那一项管的是"起飞后多久开始转向"，这里是松手时的初始朝向。
## ⚠ 也不限 `homing_range`：松手那一刻看到谁就朝谁（之后的追踪仍按武器参数）。
func _snap_to_nearest_enemy() -> void:
	var best: Node2D = null
	var best_d: float = INF
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Node2D
		if e == null or not is_instance_valid(e):
			continue
		if e.has_method("is_targetable") and not bool(e.call("is_targetable")):
			continue
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return
	var to := best.global_position - global_position
	if to.length_squared() < 0.0001:
		return
	direction = to.normalized()
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	# 【`D-326`】悬停：位置钉在环上，不移动、不追踪、不计寿命（否则还没起飞就过期）
	if hold_left > 0.0:
		hold_left = maxf(0.0, hold_left - delta)
		global_position = hold_center + hold_offset
		# 【`D-328`】松手那一帧：每颗法球直接朝**当时最近的敌人**定向（只做一次），
		# 之后照常走 `_steer_homing()` / `bullet_accel`。
		if hold_left <= 0.0:
			_snap_to_nearest_enemy()
		return
	_steer_homing(delta)
	if bullet_accel > 0.0:
		speed += bullet_accel * delta
	global_position += direction * speed * delta
	_age += delta
	_keep_screen_size()
	if _age >= lifetime:
		queue_free()

## 《美术规范》第五节「信息载体豁免」：
## 子弹属于信息载体，**不应跟随镜头缩放** —— 否则拉远镜头时弹幕会一起变小，
## 结果就是"看不清 → 躲不掉"。
##
## 【实现方式的说明】规范建议"做成单独的 CanvasLayer"，但那条路走不通：
## CanvasLayer 的变换是统一的，做不到"位置跟随镜头、尺寸不跟随"——
## 一旦去掉缩放，位置也会跟着错位。
## 所以用等价做法：只把**视觉**按 1/zoom 反向补偿，位置照常走世界坐标。
##
## 【关键】只补偿视觉，**不动碰撞体**。碰撞体跟着镜头放大会让判定随镜头漂移，
## 手感变得不可预测；视觉略大于判定反而更宽容，是常见做法。
func _keep_screen_size() -> void:
	if visual == null:
		return
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var z := cam.zoom
	if z.x <= 0.001 or z.y <= 0.001:
		return
	visual.scale = Vector2.ONE / z

## mask 里的 body 层只有 World，所以撞到的必然是墙
func _on_body_entered(_body: Node2D) -> void:
	_spend()

func _on_area_entered(area: Area2D) -> void:
	if _spent or area is not Hurtbox:
		return
	## 【`D-321`】同一颗弹丸不许对同一个受击框重复结算
	if area in _pierced:
		return

	# 【`D-227`】同 `Hitbox`：封顶 100%，溢出 1:1 转暴伤（⛔ 两个消费点共用 `Crit`，不许各写一份）
	var rate := Crit.effective_rate(crit_chance)
	var is_crit := rate > 0.0 and randf() < rate
	# 【`Design/16:162`】弱点：拿**命中点**问受击方"这一点是不是头/胸"。
	# ⚠ 语义分工（避免重复乘）：**"头/胸 +200%" 是系统规则**（`×3`），由**武器的
	#   `weakspot_multiplier`** 声明"这把枪吃弱点"；受击方只回答 **是/不是**（`weakspot_hit`）。
	#   若让受击方也返回倍率，两边各乘一次会变成 ×9。
	# ⚠ 与暴击**叠乘**（`Design/16:27`：暴击 ×2 × 弱点 ×3 = ×6）。
	var weak_hit := false
	if weakspot_multiplier > 1.0:
		var victim := (area as Hurtbox).get_parent()
		if victim != null and victim.has_method("weakspot_hit"):
			weak_hit = bool(victim.call("weakspot_hit", global_position))
	var mult := weakspot_multiplier if weak_hit else 1.0
	var amount := int(round(float(damage) * mult))
	if is_crit:
		amount = int(round(float(amount) * Crit.multiplier(crit_multiplier, crit_chance)))
		if crit_notify.is_valid():
			crit_notify.call()
	# 弱点命中在表现上"按暴击处理"（金闪 + 大号金字）：玩家要能一眼看出这一下打到了要害
	var shown_crit := is_crit or weak_hit
	# 【`D-190` 哥布林套装 · 输出】额外倍率回调（例：对哥布林 +10%）：
	# ⚠ **放在弱点/暴击之后、传出去之前** ⇒ 与 `D-183` 的 ×3 ×2 照样叠乘，且**不写进 `damage`**
	#（`weapon.damage` 是共享资源，就地改会污染同名武器）。
	if damage_multiplier_fn.is_valid():
		var extra := maxf(0.0, float(damage_multiplier_fn.call(area)))
		amount = int(round(float(amount) * extra))
	# 【`D-245`】武器特效倍率（秘术能量）——放在装备倍率之后再乘，口径 = "这一下打多少"
	if hit_multiplier_fn.is_valid():
		var fx := maxf(0.0, float(hit_multiplier_fn.call(area)))
		amount = int(round(float(amount) * fx))
	# 【task-62】`damage_kind` 一起传过去：敌人子弹是 `PROJECTILE_INTERCEPTABLE`（已显式声明），
	# 玩家子弹默认 `MELEE`（兼容既有场景，见本文件 `damage_kind` 的说明）⇒ 受击方据此查表。
	# 【`D-190`】`from_family` 一起传：受击方按族属查抗性（空 = 不吃族属抗性）。
	(area as Hurtbox).receive_hit(amount, global_position, shown_crit, knockback_power, damage_kind,
		from_family)
	## 【`D-321`】穿透：还有次数就只记账、不消失（⛔ 不要在这里改 `monitoring`）
	if pierce_left > 0:
		pierce_left -= 1
		_pierced.append(area)
		return
	_spend()

func _spend() -> void:
	if _spent:
		return
	_spent = true
	# 这里绝对不能碰 monitoring —— 子弹很可能是在 area_entered 回调里被消耗的，
	# 那一刻物理服务器正在刷新查询，改 monitoring 会报 flushing queries。
	# _spent 已经足够防止同一帧重复结算。
	queue_free()
