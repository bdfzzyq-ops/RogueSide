class_name ExplosiveBarrel
extends Node2D

## ============================================================================
## 爆桶 —— 关卡里的**第一个「爆炸源」**（`Design/14 §9.3-A` 的最小切口）
## ============================================================================
##
## 【为什么是它】`Design/14 §9.3` 明确：第一关**不**需要陷阱 / 毒池，
## 但若要有"环境危险"，**最小切口 = 只做 1 个源：爆桶**，规格只有四句：
##   ① 房间内放置数 **0~2**
##   ② 触发方式 = **被任意伤害打中**（不分敌我、不分伤害类型）
##   ③ 效果 = **复用 `explosion.gd` 已有能力**
##   ④ **不阻挡开门、不计入 `enemies_alive`**
##
## 【它不是什么】⛔ 不是可被消弹幕的飞行物、⛔ 不是敌人（不进 `enemies_alive`）、
## ⛔ 不是可破坏物系统的一员（没有掉落、不计 `run_kills`）。
##
## 【自绘，不用贴图】本工程 `Palette` 里**没有木色**，也不许在素材里出现越界色
##（《美术规范》§六）⇒ 用**危险品语义**的既有色：桶身 `ENEMY_DARK`、高光 `ENEMY_MID`、
## 箍 `STEEL_DARK`、警示条 `BULLET_MAIN`。⛔ 不要在场景里写死字面色值。
##
## 【数值（⚠ 待设计拍板，先按最小可玩值落）】半径 56px（≈1.75 格）、伤害 10、
## 击退 1.2 —— 一发手枪(2)打不炸敌人、一发霰弹(6)也炸不死战士(4)但能炸残，
## 定位是"走位诱饵"而不是"免费清场"。改动只需改下面三个 const。

const GROUP: StringName = &"explosive_barrels"

const RADIUS: float = 56.0
const DAMAGE: int = 10
const KNOCKBACK: float = 1.2

## 两个受击层：敌方受击框 = 64、玩家受击框 = 32。
## 桶**两边都算靶子**（规格②：被**任意**伤害打中）⇒ 层 = 96，敌方子弹/玩家子弹都能命中。
const LAYER_ENEMY_HURTBOX: int = 64
const LAYER_PLAYER_HURTBOX: int = 32
const HIT_LAYERS: int = LAYER_ENEMY_HURTBOX | LAYER_PLAYER_HURTBOX

const BODY_SIZE: Vector2 = Vector2(26.0, 32.0)

## 自绘用的色（⛔ 全部来自 `Palette`）
const C_BODY: Color = Palette.ENEMY_DARK
const C_BODY_LIGHT: Color = Palette.ENEMY_MID
const C_HOOP: Color = Palette.STEEL_DARK
const C_HOOP_LIGHT: Color = Palette.STEEL_LIGHT
const C_WARN: Color = Palette.BULLET_MAIN
const C_OUTLINE: Color = Palette.OUTLINE

## 【测试读口】本局累计爆炸次数 / 最近一次爆炸中心（⛔ 不参与玩法）。
static var _exploded_total: int = 0
static var _last_center: Vector2 = Vector2.ZERO

static func reset_stats() -> void:
	_exploded_total = 0
	_last_center = Vector2.ZERO

static func exploded_total() -> int:
	return _exploded_total

static func last_center() -> Vector2:
	return _last_center

var _health: Health = null
var _hurtbox: Hurtbox = null
var _fired: bool = false

func _ready() -> void:
	add_to_group(GROUP)
	_build_hitbox()
	queue_redraw()

## 一个受击框 + 1 点血：**任何伤害都够**（规格② = 被任意伤害打中即炸）。
func _build_hitbox() -> void:
	_health = Health.new()
	_health.name = "Health"
	_health.max_health = 1
	_health.invincible_time = 0.0
	add_child(_health)

	_hurtbox = Hurtbox.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.health = _health
	_hurtbox.collision_layer = HIT_LAYERS
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurtbox.monitorable = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	shape.shape = circle
	_hurtbox.add_child(shape)
	add_child(_hurtbox)

	_health.damaged.connect(_on_damaged)

func _on_damaged(_amount: int, _source: Vector2, _crit: bool, _knock: float) -> void:
	explode()

## 爆炸：**先摘下自己的受击框**（否则会被自己的爆炸再打一次、也避免"自爆伤害自己"的歧义），
## 再复用 `Explosion.apply()` 结算，然后自毁。
func explode() -> void:
	if _fired:
		return
	_fired = true
	if _hurtbox != null and is_instance_valid(_hurtbox):
		_hurtbox.collision_layer = 0
		_hurtbox.monitorable = false
		_hurtbox.remove_from_group(Hurtbox.GROUP)
	var world := get_parent()
	if world != null and is_instance_valid(world):
		Explosion.apply(world, global_position, RADIUS, DAMAGE, HIT_LAYERS, KNOCKBACK)
		var burst := ExplosionBurst.new()
		burst.radius = RADIUS
		world.add_child(burst)
		burst.global_position = global_position
	_exploded_total += 1
	_last_center = global_position
	queue_free()

func is_fired() -> bool:
	return _fired

# ---------------------------------------------------------------- 自绘
func _draw() -> void:
	var half := BODY_SIZE * 0.5
	var body := Rect2(-half.x, -BODY_SIZE.y + 6.0, BODY_SIZE.x, BODY_SIZE.y)
	# 地影（与掩体同一套视觉语言：南沿一圈暗带）
	draw_rect(Rect2(body.position.x - 3.0, body.end.y - 2.0, body.size.x + 6.0, 3.0),
		Color(C_OUTLINE, 0.35), true)
	# 桶身
	draw_rect(body, C_BODY, true)
	# 左侧高光（3px 竖条，暗示圆柱）
	draw_rect(Rect2(body.position.x + 2.0, body.position.y + 2.0, 3.0, body.size.y - 4.0),
		C_BODY_LIGHT, true)
	# 两道钢箍
	for y: float in [body.position.y + 6.0, body.end.y - 9.0]:
		draw_rect(Rect2(body.position.x, y, body.size.x, 3.0), C_HOOP, true)
		draw_rect(Rect2(body.position.x, y, body.size.x, 1.0), C_HOOP_LIGHT, true)
	# 警示条 + 中心标记
	draw_rect(Rect2(body.position.x + 8.0, body.position.y + 13.0, body.size.x - 16.0, 3.0),
		C_WARN, true)
	draw_circle(Vector2(0.0, body.position.y + 20.0), 2.5, C_WARN)
	# 轮廓（1px，与地形块同一套描边习惯）
	draw_rect(body, C_OUTLINE, false, 1.0)
