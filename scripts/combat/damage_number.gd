class_name DamageNumber
extends Node2D

## ============================================================================
## 浮动伤害数字（`Design/12-重建后工程基线.md:239` 的「伤害数字 24px 点阵 ⏳ 未实现」）
## ============================================================================
##
## 【为什么要有】`Design/01-战斗与手感.md:54` 要求暴击**必须可见**：
##   「数字更大/异色 + 音效变化 + 轻微顿帧」。音效（`hit_crit`）与顿帧已有，
##   **数字这一半一直是空的** —— 玩家只能从血条抖动猜自己打了几下、有没有暴击。
##
## 【尺寸口径】本作内部分辨率 **640×360**，UI 按 2× 放大到 1280×720 看。
##   ⇒ 这里 `FONT_SIZE = 12`（= 文档的 24px 点阵 ÷ 2）、暴击 `FONT_SIZE_CRIT = 20`（`D-290` 再放大一号）。
##   ⛔ 不要因为"看起来小"就改成 24：那是外部分辨率下的数字，改了两倍就溢出。
##
## 【信息载体豁免】和 `Fx` / `Bullet` 一样：数字属于**信息载体**，不跟镜头缩放（本作 `zoom` 恒 1.0）。
##
## 【谁的伤害用什么色】
##   敌人掉血 = 白 → 暴击金；玩家掉血 = 红（`player.gd` 传 `COLOR_PLAYER`）。
##   这样一眼能分清"我打中了"和"我挨打了"。
##
## 【测试钩子】静态计数（`total_shown()` / `last_amount()` / `last_is_crit()` / `reset_stats()`）
##   —— 断言"打中敌人应当冒出一个数字"时不必去遍历容器子节点。

const LIFE: float = 0.62                 ## 存在时长（秒）
const RISE_SPEED: float = 46.0           ## 上飘速度（px/s）
const FONT_SIZE: int = 12
const FONT_SIZE_CRIT: int = 20   ## 【`D-290`】暴击再大一号（用户 2026-10-24：暴击时字体增大）
const OUTLINE: int = 2

const COLOR_NORMAL: Color = Color(1.0, 1.0, 1.0)
## 【`D-290`】暴击用**橙色**（用户 2026-10-24：「暴击时伤害应该改为橙色显示并且字体增大」）。
## ⚠ 取 `Palette.HIT_ORANGE`（#FF6B2C）而不是自造橙色：配色只认调色板（《美术规范》§六）。
const COLOR_CRIT: Color = Palette.HIT_ORANGE
const COLOR_PLAYER: Color = Color(1.0, 0.34, 0.34)
const COLOR_OUTLINE: Color = Color(0.06, 0.04, 0.10)

## ——— 静态统计（只给测试/调试看，⛔ 不参与玩法）———
static var _total_shown: int = 0
static var _last_amount: int = 0
static var _last_is_crit: bool = false

static func total_shown() -> int:
	return _total_shown

static func last_amount() -> int:
	return _last_amount

static func last_is_crit() -> bool:
	return _last_is_crit

static func reset_stats() -> void:
	_total_shown = 0
	_last_amount = 0
	_last_is_crit = false

var _amount: int = 0
var _crit: bool = false
var _color: Color = COLOR_NORMAL
var _elapsed: float = 0.0
var _drift: Vector2 = Vector2.ZERO

## 在 `container`（一般是 `effect_container` 分组节点）里生成一个数字。
static func spawn(container: Node, pos: Vector2, amount: int, is_crit: bool = false,
		color: Color = COLOR_NORMAL) -> DamageNumber:
	if container == null or not container.is_inside_tree():
		return null
	if amount <= 0:
		return null
	var node := DamageNumber.new()
	node._amount = amount
	node._crit = is_crit
	node._color = color
	container.add_child(node)
	# 【`D-312`】同一点连打时，后来的数字**左右错开落点**（不是只在原地往上飘）：
	# 数一下附近已有的数字，越多错得越开，并且左右交替，免得糊成一条竖线。
	var crowd := 0
	for c in container.get_children():
		var other := c as DamageNumber
		if other != null and other != node and other.global_position.distance_to(pos) < 16.0:
			crowd += 1
	var side := 1.0 if crowd % 2 == 0 else -1.0
	var spread := float(mini(crowd, 5)) * 7.0 + randf_range(0.0, 3.0)
	node.global_position = pos + Vector2(side * spread, -float(mini(crowd, 3)) * 2.0)
	# 轻微横向散开，连打时数字不会叠成一坨
	node._drift = Vector2(randf_range(-9.0, 9.0) + side * spread * 0.35, -RISE_SPEED)
	_total_shown += 1
	_last_amount = amount
	_last_is_crit = is_crit
	return node

func _ready() -> void:
	# 数字永远画在角色/敌人之上，但不吃镜头缩放（本作 zoom 恒 1.0 ⇒ 无补偿代码）
	z_index = 90
	set_process(true)

func _process(delta: float) -> void:
	_elapsed += delta
	position += _drift * delta
	_drift.y = move_toward(_drift.y, -RISE_SPEED * 0.35, 40.0 * delta)
	if _elapsed >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var size: int = FONT_SIZE_CRIT if _crit else FONT_SIZE
	var text: String = str(_amount) + ("!" if _crit else "")
	# 淡出：最后 40% 生命里 alpha 递减（避免数字"啪"地消失）
	var fade := 1.0
	var tail := LIFE * 0.4
	if _elapsed > LIFE - tail:
		fade = clampf((LIFE - _elapsed) / tail, 0.0, 1.0)
	var fill := Color(_color.r, _color.g, _color.b, _color.a * fade)
	var out := Color(COLOR_OUTLINE.r, COLOR_OUTLINE.g, COLOR_OUTLINE.b, fade)
	# 以自身原点为中心（draw_string 走左上角 ⇒ 先估半宽做居中）
	var half := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	for dx in [-OUTLINE, 0, OUTLINE]:
		for dy in [-OUTLINE, 0, OUTLINE]:
			if dx == 0 and dy == 0:
				continue
			draw_string(font, Vector2(-half + dx, dy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, out)
	draw_string(font, Vector2(-half, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, fill)
