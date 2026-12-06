class_name BulletSpawner
extends RefCounted

## ============================================================================
## 子弹生成工具
## ============================================================================
##
## 【职责】一处生成子弹，玩家和敌人共用。
##
## 【为什么单独抽出来】
## 不然"instantiate → 设参数 → 设位置 → 设分组 → launch"这一串会在
## 玩家脚本、敌人脚本里各写一遍，改一处忘一处。
##
## 【参数紧凑的原因】伤害/速度/散布/外形这些全都装在 WeaponData 里，
## 所以只需要传"用什么武器、从哪打、往哪打、是谁的子弹"。

## 生成一发子弹。is_enemy = true 时会切到敌方层和敌方分组，
## 这样玩家可以打敌人、敌人可以打玩家，但两边都打不到自己人。
static func spawn(
	container: Node2D,
	scene: PackedScene,
	weapon: WeaponData,
	origin: Vector2,
	direction: Vector2,
	is_enemy: bool = false,
	damage_mult: float = 1.0,
	base_damage_override: int = -1,
	from_family: StringName = &"",
	damage_multiplier_fn: Callable = Callable(),
	crit_add: float = 0.0,
	crit_mult_add: float = 0.0,
	crit_notify: Callable = Callable(),
	hit_multiplier_fn: Callable = Callable(),
	lifetime_mult: float = 1.0
) -> Bullet:
	if container == null or scene == null or weapon == null:
		return null

	var b: Bullet = scene.instantiate()
	b.speed = weapon.bullet_speed
	## 【`D-321`】倾泻弹匣时射程 ×2（只作用于这一发，⛔ 不改共享 `WeaponData`）
	b.lifetime = weapon.bullet_lifetime * maxf(0.1, lifetime_mult)
	b.pierce_left = weapon.pierce_count
	b.size = weapon.bullet_size
	b.color = weapon.color
	# 【`D-206`】额外暴击率逐发叠加（来源 = 局外等级 / 局内升级；⛔ 不改 `WeaponData` 本身）
	b.crit_chance = weapon.crit_chance + crit_add
	# 【`D-233`】暴击**倍率**同样逐发叠加（来源 = 装备 `crit_damage`；`+50%` ⇒ `+0.5`）
	b.crit_multiplier = weapon.crit_multiplier + crit_mult_add
	# 【`D-236`】暴击落地回调（游侠被动）—— 子弹是独立节点，只能逐发注入
	b.crit_notify = crit_notify
	# 【`D-245`】武器特效倍率（秘术能量），空 Callable = 零行为变化
	b.hit_multiplier_fn = hit_multiplier_fn
	# 【`D-248`】弱追踪也跟着武器走；0 = 不追踪（大多数武器）。
	b.homing_turn = weapon.homing_turn
	b.homing_range = weapon.homing_range

	b.homing_delay = weapon.homing_delay
	# 【`D-306`】由慢到快：0 = 匀速（旧行为逐位不变）
	b.bullet_accel = weapon.bullet_accel
	# P-01：击退力度也跟着武器走，受击方用它同时缩放平面击退与高度上抛
	b.knockback_power = weapon.knockback_power
	# 【`Design/16:162` / `Design/05:569 608`】**弱点倍率也逐发带走**：
	# 1.0 = 这把武器不做弱点判定（大多数枪）；狙击 = 3.0（+200%）。
	# ⚠ 必须显式赋值：`Bullet` 的 @export 默认值是 1.0，靠默认值会让"狙击打头"静默失效。
	b.weakspot_multiplier = weapon.weakspot_multiplier
	# 【`D-190` 哥布林套装】两个族属相关的口子逐发带走：
	#   · `from_family` = **谁打的**（受击方按它查"受该族伤害 −X%"）—— 玩家子弹恒为空；
	#   · `damage_multiplier_fn` = **命中那一刻算额外倍率**（对哥布林 +10%）—— 空回调 = 零漂移。
	b.from_family = from_family
	b.damage_multiplier_fn = damage_multiplier_fn
	if is_enemy:
		b.mark_as_enemy(from_family)

	container.add_child(b)
	# 必须入树之后再设 global_position，否则算的是局部坐标
	b.global_position = origin
	# 【装备接线】`damage_mult` 把装备的百分比加成（如吟游诗人 5 件套远程 +20%）落在**这一发**上 ——
	# ⚠ 不就地改 `weapon.damage`：`WeaponData` 是共享资源，就地写会污染所有同名武器。
	# 【`Design/16:106` 蓄力】`base_damage_override ≥ 0` 时用调用方算好的"这一箭的基础伤害"
	#（弓：3 → 8 按蓄力比例插值），**仍然乘 `damage_mult`**（装备加成不能因为蓄力而丢掉）。
	var base_damage := base_damage_override if base_damage_override >= 0 else weapon.damage
	var dmg := int(round(float(base_damage) * maxf(damage_mult, 0.0)))
	b.launch(direction, weapon.bullet_speed, dmg, weapon.crit_chance, weapon.crit_multiplier)
	# 【task-23 / `Design/21 §B`】**武器可选地声明弹丸贴图**（`null` ⇒ 完全不动，走场景默认）。
	# ⚠ 放在 `launch()` 之后：`launch()` 会设 `rotation`，而 `mark_as_enemy()` 可能刚改过贴图 ——
	#   这里是**最后一道**覆盖，语义 = "这把武器的弹丸长这样"。
	b.apply_projectile_texture(weapon.bullet_texture)

	b.add_to_group("projectile")
	# 【`Design/14 §9.2` / `task-47`】**进组前先问类型**：组是"可被近战清掉"的候选集，
	# 而"能不能被清"由 `damage_kind` 决定 ⇒ 两者必须一致，不能靠调用方记得。
	# 目前敌人子弹都是 `PROJECTILE_INTERCEPTABLE`（`mark_as_enemy()` 显式声明）⇒ 行为与改前一致；
	# 将来若有人做出"敌方不可消的投射物"，只要它**不声明** `PROJECTILE_INTERCEPTABLE`，
	# 这里就**不会**把它放进组 ⇒ 不会出现"看起来可消、其实不该消"的两套真相。
	if is_enemy and DamageKind.can_be_intercepted(b.damage_kind):
		b.add_to_group("enemy_projectile")

	return b

## 扇形齐射（霰弹枪、敌人的散射弹幕都用这个）
static func spawn_fan(
	container: Node2D,
	scene: PackedScene,
	weapon: WeaponData,
	origin: Vector2,
	direction: Vector2,
	count: int,
	spread_deg: float,
	is_enemy: bool = false,
	damage_mult: float = 1.0,
	base_damage_override: int = -1,
	from_family: StringName = &"",
	damage_multiplier_fn: Callable = Callable(),
	crit_add: float = 0.0,
	crit_mult_add: float = 0.0,
	crit_notify: Callable = Callable(),
	hit_multiplier_fn: Callable = Callable(),
	lifetime_mult: float = 1.0
) -> void:
	if count <= 1:
		spawn(container, scene, weapon, origin, direction, is_enemy, damage_mult, base_damage_override,
			from_family, damage_multiplier_fn, crit_add, crit_mult_add, crit_notify, hit_multiplier_fn,
			lifetime_mult)
		return

	var spread := deg_to_rad(spread_deg)
	for i in count:
		# 均匀铺开，再叠一点随机，避免每次弹型一模一样
		var t := float(i) / float(count - 1) - 0.5
		var offset := t * spread + randf_range(-spread * 0.10, spread * 0.10)
		spawn(container, scene, weapon, origin, direction.rotated(offset), is_enemy, damage_mult,
			base_damage_override, from_family, damage_multiplier_fn, crit_add, crit_mult_add, crit_notify,
			hit_multiplier_fn, lifetime_mult)
