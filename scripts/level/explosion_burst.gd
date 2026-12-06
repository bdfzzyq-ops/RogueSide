class_name ExplosionBurst
extends Node2D

## ============================================================================
## 爆炸的**视觉**（0.28 s 就消失）—— 与 `Explosion`（结算，RefCounted）分开
## ============================================================================
##
## 【为什么单独一个节点】结算类 `Explosion` 是 `RefCounted`（纯逻辑、可纯函数断言），
## 而"爆炸看起来什么样"必须进场景树才能画 ⇒ 拆成两层：
##   结算 = `Explosion.apply()`（`Design/01-006`：爆炸 = 范围伤害）
##   表现 = 本节点（⛔ 不参与任何伤害判定，纯装饰）
##
## 【画什么】一圈向外扩张的白环 + 一次橙色实心闪 + 中心亮核，全部淡出。
## 颜色只用 `Palette.HIT_*`（爆炸/命中的语义色），⛔ 不写死字面色。

const LIFE: float = 0.28
const RING_WIDTH: float = 3.0

var radius: float = 48.0

var _t: float = 0.0

func _ready() -> void:
	z_index = 8
	set_process(true)

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var p := clampf(_t / LIFE, 0.0, 1.0)
	var r := radius * (0.35 + 0.65 * p)
	var fade := 1.0 - p
	# ① 橙色实心闪（前 25% 就淡掉）
	var flash := clampf(1.0 - p / 0.25, 0.0, 1.0)
	if flash > 0.0:
		draw_circle(Vector2.ZERO, r * 0.85, Color(Palette.HIT_ORANGE, 0.55 * flash))
	# ② 白环向外推
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(Palette.HIT_WHITE, 0.85 * fade),
		RING_WIDTH, true)
	# ③ 亮核（最后一小段）
	if p < 0.45:
		draw_circle(Vector2.ZERO, r * 0.22 * (1.0 - p), Color(Palette.HIT_GOLD, 0.9 * fade))
