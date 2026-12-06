class_name Explosion
extends RefCounted

## ============================================================================
## 爆炸（范围伤害）—— `Design/01-006`（唯一事实源）/ `Design/14 §9.1`
## ============================================================================
##
## 【它解决什么】`Design/01-006` 的判定表里 `EXPLOSION` = 「**爆炸属于范围伤害**」，
## 但全工程**没有任何范围伤害的结算点**（`Hitbox` 是"矩形判定、单帧、逐个进入"，
## 弹丸是"点命中"）⇒ 爆炸类型没有消费路径。
##
## 【本类只做一件事】**把一次爆炸结算掉**：以 `center` 为心、`radius` 为半径，
## 把范围内的每一个 `Hurtbox` **只打一下**，每一下**显式带 `DamageKind.Kind.EXPLOSION`**。
##
## 【⛔ 不造假的爆炸源 / 不拍数值】半径、伤害、上抛力度**全部由调用方传入**；
## 本文件**没有**任何常量（`Design/01` 只说"属于范围伤害"，没给数）——
## 第一大关暂无火箭/爆炸怪 ⇒ 等设计给出爆炸源再接（接的时候只传参数，不改这里）。
##
## 【圈选口径：组拿候选 + **碰撞层**过滤 + 距离判定】判定范围必须和**碰撞层**一致
##（`Hurtbox` 的职责说明里，敌我是靠层天然分开的）。
## ⛔ **不用 `intersect_shape`**：它只在物理帧内合法 ⇒ "爆炸结算"会被迫挑时机
##（`_process` 里调就报 space state inaccessible、断言里调也报）⇒ 用
## `get_nodes_in_group(Hurtbox.GROUP)` 拿候选，再按 `collision_layer & collision_mask` 过滤。
## ⚠ 层过滤**不是**"自己写一遍敌我判断"：`collision_layer` 就是那套约定的本体。
##
## 【命中方式】走 `Hurtbox.receive_hit()`（**不是** `apply_damage()`）：
## 爆炸是一次真实"命中" ⇒ 该有命中特效与 `hit` 音（与近战、弹丸同一条链）。
##
## 【两个入口】
##   · `apply(world, …)` —— 玩法用：圈候选 + 过滤 + 结算（世界任一节点即可，只要在场景树里）；
##   · `apply_to(boxes, …)` —— **纯几何 + 结算**：候选由调用方给（`apply()` 内部也走它）⇒ 断言最稳。
static func apply(world: Node, center: Vector2, radius: float, damage: int,
		collision_mask: int, knockback_power: float = 1.0) -> Array[Hurtbox]:
	var candidates: Array[Hurtbox] = []
	if world == null or not is_instance_valid(world) or world.get_tree() == null:
		return candidates
	# ⚠ `collision_mask` **必传**：本关暂无爆炸源 ⇒ 不预设层号（⛔ 不拍一个看着合理的数）。
	#   将来调用方直接从目标受击框上取：`hurtbox.collision_layer`（那才是"该类目标在第几层"的唯一事实源）。
	for n in world.get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var box := n as Hurtbox
		if box != null and (box.collision_layer & collision_mask) != 0:
			candidates.append(box)
	return apply_to(candidates, center, radius, damage, knockback_power)

## 【纯几何 + 结算】把"候选受击框里落在半径内的"逐个打一下（**不碰物理空间**）。
##
## 【为什么要拆出来】把**判定与结算**留在纯函数里，断言与"未来的爆炸源"都不必关心物理空间状态；
## `apply()` 只负责圈候选。
## 口径：`box.global_position` 与 `center` 的距离 `≤ radius` ⇒ 范围伤害（`Design/01-006`：爆炸属于范围伤害）。
static func apply_to(candidates: Array[Hurtbox], center: Vector2, radius: float, damage: int,
		knockback_power: float = 1.0) -> Array[Hurtbox]:
	var hit_boxes: Array[Hurtbox] = []
	if radius <= 0.0 or damage <= 0:
		return hit_boxes
	for box in candidates:
		if box == null or not is_instance_valid(box):
			continue
		if hit_boxes.has(box):
			continue
		if box.global_position.distance_to(center) > radius:
			continue
		hit_boxes.append(box)
		# 同一个受击框只吃一下（候选里重复给也只结算一次）。
		box.receive_hit(damage, center, false, knockback_power, DamageKind.Kind.EXPLOSION)
	return hit_boxes
