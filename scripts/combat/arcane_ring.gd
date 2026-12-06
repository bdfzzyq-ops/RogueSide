class_name ArcaneRing
extends Node2D

## ============================================================================
## 奥术发射器 · 秘术能量：叠在敌人脚底的紫色圆环（`D-289`）
## ============================================================================
##
## 【用户要求 2026-10-24】「第一次命中时向敌人脚底添加一个紫色圆环，第二次加一个
##   更大的圆环围在外边，第三次圆环消失产生紫色电光特效」
##
## 【职责边界】这是**纯表现**：
##   · 不产生伤害、不改 `Hurtbox` / `Health`、不进任何判定；
##   · 连击真值仍然只在 `PlayerController.arcane_hit_multiplier()`；
##   · 本节点挂在**敌人**身上（第 0 个子节点 ⇒ 先画、压在自己身下），敌人死了跟着一起消失。
##
## 【为什么挂在敌人身上而不是自己找位置跟】敌人会被击退/位移，独立节点就得每帧同步位置；
##   挂成子节点后引擎自动跟随，且敌人 `queue_free()` 时环也一起走，不会留孤儿环。

## 环数：1 = 第一击（内环），2 = 第二击（外面再套一圈更大的）。
var rings: int = 1
## 【`D-302`】奥术手套：三环改金色
var use_gold: bool = false

## 脚底偏移（敌人画布 48×48 centered，影子在 y=16 ⇒ 脚底就是这儿）。
const FEET_OFFSET := Vector2(0.0, 16.0)
## 内环 / 外环半径（px）。
const R_INNER := 13.0
const R_OUTER := 21.0
## 线宽（px）。像素风别用小数宽度，取 2。
const WIDTH := 2.0
const SEGMENTS := 24

func _ready() -> void:
	name = "ArcaneRing"
	position = FEET_OFFSET
	z_as_relative = true
	queue_redraw()

## 第二击时调用（第一击时保持 1）。
func set_rings(count: int) -> void:
	var n := clampi(count, 1, 2)
	if n == rings:
		return
	rings = n
	queue_redraw()

func ring_count() -> int:
	return rings

func _draw() -> void:
	# 内环：`PORTAL_MID`（紫），外环：`PORTAL_LIGHT`（亮紫）—— 都在 `Palette` 里，不新造颜色。
	var inner_col: Color = Palette.HIT_GOLD if use_gold else Palette.PORTAL_MID
	draw_arc(Vector2.ZERO, R_INNER, 0.0, TAU, SEGMENTS, inner_col, WIDTH)
	if rings >= 2:
		var outer_col: Color = Palette.HIT_ORANGE if use_gold else Palette.PORTAL_LIGHT
		draw_arc(Vector2.ZERO, R_OUTER, 0.0, TAU, SEGMENTS, outer_col, WIDTH)
