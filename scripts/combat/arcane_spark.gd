class_name ArcaneSpark
extends Node2D

## ============================================================================
## 奥术发射器 · 秘术能量：第三击的紫色电光（`D-289`）
## ============================================================================
##
## 【用户要求 2026-10-24】第三次命中「圆环消失产生紫色电光特效」。
##
## 【纯表现】不产生伤害、不进判定、不碰 `Hurtbox`/`Health`；播完自己 `queue_free()`。
## 【为什么不用 `Fx` 动画帧】`Fx.spawn()` 需要 `SpriteFrames` 素材，工程里没有紫色电光的；
##   这里用 `_draw()` 画折线（同 `ReaperCircle` 的画法），零素材、零生成额度。

## 存活时长（秒）。
var duration: float = 0.18
## 折线根数。
const BOLTS := 3
## 折线向上延伸的高度（px）。
const REACH := 26.0

var _left: float = 0.0

func _ready() -> void:
	name = "ArcaneSpark"
	_left = duration
	queue_redraw()

func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	if _left <= 0.0:
		queue_free()
		return
	queue_redraw()

func time_left() -> float:
	return _left

func _draw() -> void:
	var k := clampf(_left / maxf(duration, 0.0001), 0.0, 1.0)
	var col := Palette.PORTAL_LIGHT
	col.a = k
	# 中心亮核
	draw_circle(Vector2.ZERO, 4.0, Color(Palette.PORTAL_MID.r, Palette.PORTAL_MID.g, Palette.PORTAL_MID.b, k))
	# 三条锯齿状电光：每条先向上、左右交替折
	for i in BOLTS:
		var spread := (float(i) - 1.0) * 0.55          # -0.55 / 0 / +0.55 弧度张开
		var dir := Vector2.UP.rotated(spread)
		var pts := PackedVector2Array()
		pts.append(Vector2.ZERO)
		var seg := 4
		for s in range(1, seg + 1):
			var t := float(s) / float(seg)
			var p := dir * (REACH * t)
			var wobble := 3.5 * (1.0 if s % 2 == 1 else -1.0) * (1.0 - t * 0.5)
			pts.append(p + p.orthogonal().normalized() * wobble)
		draw_polyline(pts, col, 2.0)
