class_name HealCircle
extends Node2D
## 【`D-305`】回血法阵（祭祀法杖右键）
##
## 用户 2026-10-24：「右键可以召唤回血法阵，在法阵中每秒可以恢复 3 点血量，
## 法阵存在时间为 3s，该技能 cd 为 20s」。
##
## 设计口径：
##   ① 只在**玩家踩在圈里**时回血；走出去就停，但法阵本身继续存在到时间结束
##   ② 回血走 `Health.heal()`，不绕过受击/无敌等任何既有通道
##   ③ 纯地面表现：不参与碰撞、不进 `enemies_alive`、不挡子弹
##   ④ 挂房间 `entities` 下（`PlayerController._cast_heal_circle()`），换房自动清场

const RADIUS: float = 48.0
const DURATION: float = 3.0
const HEAL_PER_SEC: float = 3.0
## 每 0.2s 结算一次小步长，避免"最后 1 帧补一大口"的观感
const STEP: float = 0.2

var _left: float = DURATION
var _tick: float = 0.0
var _player: PlayerController = null


func _ready() -> void:
	name = "HealCircle"
	z_index = -1
	_player = get_tree().get_first_node_in_group("player") as PlayerController
	queue_redraw()


func time_left() -> float:
	return _left


func player_inside() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	return _player.global_position.distance_to(global_position) <= RADIUS


func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	_tick += delta
	while _tick >= STEP:
		_tick -= STEP
		if player_inside() and _player.health != null:
			_player.health.heal(HEAL_PER_SEC * STEP)
	queue_redraw()
	if _left <= 0.0:
		queue_free()


func _draw() -> void:
	var fade := clampf(_left / maxf(DURATION, 0.0001), 0.0, 1.0)
	# 地面椭圆（俯视透视）：与其它地面环同一套口径
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	var fill := Color(Palette.PLAYER_MID.r, Palette.PLAYER_MID.g, Palette.PLAYER_MID.b, 0.18 * fade)
	draw_circle(Vector2.ZERO, RADIUS, fill)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 40,
		Color(Palette.PLAYER_LIGHT.r, Palette.PLAYER_LIGHT.g, Palette.PLAYER_LIGHT.b, 0.85 * fade), 2.0)
	draw_arc(Vector2.ZERO, RADIUS * 0.62, 0.0, TAU, 28,
		Color(Palette.HIT_WHITE.r, Palette.HIT_WHITE.g, Palette.HIT_WHITE.b, 0.35 * fade), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
