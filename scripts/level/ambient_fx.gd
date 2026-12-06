## 【`D-219`】**环境粒子**：按关卡主题给场地一层"空气里在动"的东西。
##
## 【用户口径 2026-10-20】「继续完善第一大关的视觉效果，并着手第二大关」。
## 森林（第 1 关）= 落叶 + 萤火；沙漠（第 2 关）= 横向飞沙；其余关 = 无（先不开，
## 免得石墙关凭空飘东西）。
##
## 【为什么这么实现】
## ① **纯表现**，不碰任何碰撞/判定（`D-21`/`D-22` 画与碰分离）——本节点只 `draw` 粒子；
## ② 不新增贴图：`CPUParticles2D` 不给 `texture` 时画的就是纯色方块，正好符合像素风；
## ③ 挂在 `World` 下、**排在 `Floor` 之后** ⇒ 盖住地面、又被 `Entities` 压住（角色永远在上层）；
## ④ `local_coords = false`：粒子在世界坐标系里飘，镜头移动不会拖着粒子走。
class_name AmbientFx
extends Node2D

## 森林落叶
var _leaves: CPUParticles2D = null
## 森林萤火
var _glow: CPUParticles2D = null
## 沙漠飞沙
var _sand: CPUParticles2D = null

var stage: int = 1


func _ready() -> void:
	z_index = 0
	_leaves = _make_emitter()
	_glow = _make_emitter()
	_sand = _make_emitter()
	set_stage(stage)


## 主题号（与 `ArenaFloor.set_stage()` 同源：`GameController.current_stage()`）。
func set_stage(s: int) -> void:
	stage = s
	if _leaves == null:
		return
	_stop_all()
	if stage == 1:
		_setup_leaves()
		_setup_glow()
	elif stage == 2:
		_setup_sand()
	queue_redraw()


## 场地尺寸变了 ⇒ 重新摆发射盒（房间换尺寸时粒子不能只飘一半）。
func setup(size: Vector2) -> void:
	position = Vector2.ZERO
	if _leaves != null:
		_leaves.position = size * Vector2(0.5, 0.0)
		_glow.position = size * Vector2(0.5, 0.35)
		_sand.position = size * Vector2(-0.15, 0.5)
	var half := size * 0.5
	_set_box(_leaves, half)
	_set_box(_glow, half)
	_set_box(_sand, Vector2(size.x * 0.22, size.y * 0.5))


func _make_emitter() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	# 不给 texture ⇒ 画纯色方块（像素风），省一张素材。
	p.emitting = false
	p.one_shot = false
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.explosiveness = 0.0
	p.randomness = 0.6
	p.preprocess = 2.0
	p.z_index = 0
	add_child(p)
	return p


func _stop_all() -> void:
	for p in [_leaves, _glow, _sand]:
		if p != null:
			p.emitting = false


func _set_box(p: CPUParticles2D, half: Vector2) -> void:
	if p == null:
		return
	p.emission_rect_extents = Vector2(maxf(half.x, 1.0), maxf(half.y, 1.0))


## 落叶：从上方慢慢落下，左右轻摆。
func _setup_leaves() -> void:
	var p := _leaves
	p.amount = 18
	p.lifetime = 7.0
	p.direction = Vector2(0.0, 1.0)
	p.spread = 18.0
	p.gravity = Vector2(0.0, 14.0)
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 16.0
	p.angular_velocity_min = -40.0
	p.angular_velocity_max = 40.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 2.5
	p.color = Palette.GOBLIN_Y_HI
	p.emitting = true


## 萤火：贴地慢慢往上飘，淡黄，尺寸很小。
func _setup_glow() -> void:
	var p := _glow
	p.amount = 10
	p.lifetime = 4.0
	p.direction = Vector2(0.0, -1.0)
	p.spread = 40.0
	p.gravity = Vector2(0.0, -6.0)
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 9.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.6
	p.color = Palette.BULLET_MAIN
	p.emitting = true


## 飞沙：从左侧横向吹过，快、疏、偏亮。
func _setup_sand() -> void:
	var p := _sand
	p.amount = 26
	p.lifetime = 2.2
	p.direction = Vector2(1.0, 0.12)
	p.spread = 8.0
	p.gravity = Vector2(40.0, 0.0)
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 150.0
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.0
	p.color = Color(Palette.HIT_GOLD.r, Palette.HIT_GOLD.g, Palette.HIT_GOLD.b, 0.45)
	p.emitting = true
