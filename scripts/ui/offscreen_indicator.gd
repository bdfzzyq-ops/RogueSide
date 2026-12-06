class_name OffscreenIndicator
extends Control

## ============================================================================
## 屏外敌人指示器
## ============================================================================
##
## 【为什么必须有】
## 基座分辨率是 640×360，玩家视野很小。敌人在屏幕外时完全看不见，
## 这在射击游戏里就是"莫名其妙掉血"的主要来源 —— 不是难度，是信息缺失。
## 在屏幕边缘画个小三角指向屏外敌人，成本极低但体验差别巨大。
##
## 【坐标换算】用 viewport 的 canvas_transform 把世界坐标转成屏幕坐标，
## 这样自动考虑镜头位置和缩放，不用手算。

@export var margin: float = 12.0
@export var marker_size: float = 7.0
@export var max_markers: int = 8
@export var color: Color = Color(1.0, 0.34, 0.4, 0.8)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var vp := get_viewport()
	if vp == null:
		return

	var view_rect := Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	var inner := view_rect.grow(-margin)
	var canvas_xform := vp.get_canvas_transform()

	var drawn := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		if drawn >= max_markers:
			break
		var enemy := node as EnemyBase
		if enemy == null or not is_instance_valid(enemy) or not enemy.is_targetable():
			continue

		# 世界坐标 → 屏幕坐标（已包含镜头变换）
		var screen_pos: Vector2 = canvas_xform * enemy.global_position
		if inner.has_point(screen_pos):
			continue        # 在屏幕内，不需要指示

		var edge := Vector2(
			clampf(screen_pos.x, inner.position.x, inner.end.x),
			clampf(screen_pos.y, inner.position.y, inner.end.y)
		)
		var outward := screen_pos - edge
		if outward.length() < 0.01:
			continue

		_draw_arrow(edge, outward.normalized())
		drawn += 1

func _draw_arrow(pos: Vector2, dir: Vector2) -> void:
	var perp := dir.rotated(PI * 0.5)
	var tip := pos + dir * marker_size
	var left := pos - dir * marker_size * 0.55 + perp * marker_size * 0.8
	var right := pos - dir * marker_size * 0.55 - perp * marker_size * 0.8
	draw_colored_polygon(PackedVector2Array([tip, left, right]), color)
