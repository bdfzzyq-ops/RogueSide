class_name DotBadge
extends Node2D

## 【`D-302`】持续伤害的小图标 + 每跳数值，挂在**受击者**头顶（用户 2026-10-24：
## 「持续伤害应该显示在敌方头顶用小图标和数值展示」）。
##
## 为什么不是 `DamageNumber`：那个是「一次结算飘一次」的短命节点（0.62s 上飘消散），
## 而 DOT 是「挂着就一直掉血」的**持续状态**，需要的是**跟随敌人的常驻小牌子**。
## 为什么不是 `DotSource` 自己画：`DotSource extends Node`（不是 CanvasItem），画不了。

const OFFSET := Vector2(0.0, -44.0)
const ICON_R := 4.0
const ICON_COLOR := Color(0.55, 0.90, 0.45, 0.95)
const TEXT_COLOR := Color(0.72, 0.96, 0.62, 0.95)
const FONT_SIZE := 12
const TEXT_GAP := 7.0

var amount: int = 0

func _ready() -> void:
	name = "DotBadge"
	position = OFFSET
	z_index = 5
	queue_redraw()

func set_amount(v: int) -> void:
	var nv := maxi(1, v)
	if nv == amount:
		return
	amount = nv
	queue_redraw()

func _draw() -> void:
	# 小圆点：代表「中毒/灼烧」这类持续状态
	draw_circle(Vector2.ZERO, ICON_R, ICON_COLOR)
	draw_circle(Vector2.ZERO, ICON_R - 1.5, Color(0.16, 0.30, 0.14, 0.95))
	# 数值：每跳掉多少血
	var font := UiKit.font()
	var text := str(maxi(1, amount))
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var at := Vector2(TEXT_GAP, size.y * 0.5 - 3.0)
	draw_string(font, at + Vector2(1.0, 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.05, 0.08, 0.05, 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT_COLOR)
