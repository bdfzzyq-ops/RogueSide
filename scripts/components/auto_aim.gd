class_name AutoAim
extends Node

## ============================================================================
## 自动瞄准辅助组件
## ============================================================================
##
## 【职责】把"玩家鼠标指的方向"修正成"实际弹道方向"。纯计算，不动任何节点。
##
## 【为什么需要它】
## 元气骑士手感的关键就是这个。俯视角射击里，玩家同时在处理走位和瞄准，
## 如果还要求像素级对准，手部负担会大到没法享受走位。
## 自动瞄准把精度要求从"像素级"降到"方向级" —— 它不是降低难度，
## 而是把玩家的注意力从"对准"转移到"走位和决策"上。
##
## 【排序规则：角度优先，距离其次】
## 这一点很关键。如果按距离优先，枪会无视你的鼠标指向去锁最近的敌人，
## 玩起来像"枪自己在乱跑"。角度优先才让玩家仍然能用鼠标表达意图。
##
## 【装配方式】挂在玩家场景下，参数在检查器里直接调。

signal target_changed(target: Node2D)

@export var enabled: bool = true
## 辅助半径（像素）。zoom = 1.0 下一屏是 640×360，
## 195 约等于"屏内偏外一圈"。
@export var radius: float = 195.0
## 只在鼠标方向这个夹角内才吸附。太大会变成无脑锁敌。
@export var max_angle_deg: float = 32.0
## 吸附强度：0 = 纯手动瞄准，1 = 完全锁死到目标
@export var strength: float = 0.7
## 目标所在的节点分组名
@export var target_group: String = "enemies"

## 当前锁定的目标（null = 没锁到）。瞄准线/准星可以读它来做反馈。
var target: Node2D = null

## 输入：射击起点 + 玩家原始瞄准方向
## 输出：修正后的方向（永远是归一化向量）
func resolve(origin: Vector2, raw_dir: Vector2) -> Vector2:
	if not enabled:
		_set_target(null)
		return raw_dir

	var best := _find_best(origin, raw_dir)
	_set_target(best)

	if best == null:
		return raw_dir

	var to_target := (best.global_position - origin).normalized()
	# slerp 在单位圆上插值，保证结果仍是单位向量方向
	return raw_dir.slerp(to_target, clampf(strength, 0.0, 1.0)).normalized()

func has_target() -> bool:
	return target != null and is_instance_valid(target)

# ---------------------------------------------------------------- 内部
func _find_best(origin: Vector2, raw_dir: Vector2) -> Node2D:
	var max_angle := deg_to_rad(max_angle_deg)
	var best: Node2D = null
	var best_score := -INF

	for node in get_tree().get_nodes_in_group(target_group):
		var enemy := node as EnemyBase
		if enemy == null or not is_instance_valid(enemy) or not enemy.is_targetable():
			continue

		var to := enemy.global_position - origin
		var dist := to.length()
		if dist > radius or dist < 1.0:
			continue

		var angle := absf(raw_dir.angle_to(to.normalized()))
		if angle > max_angle:
			continue

		# 角度权重远大于距离权重 —— 见文件头"排序规则"
		var score := -angle * 2.0 - (dist / radius) * 0.5
		if score > best_score:
			best_score = score
			best = enemy

	return best

func _set_target(new_target: Node2D) -> void:
	if new_target == target:
		return
	target = new_target
	target_changed.emit(target)
