class_name Fx
extends Node2D

## ============================================================================
## 一次性特效（枪口闪光 / 命中爆点 / 尘土）
## ============================================================================
##
## 【职责】播一次动画然后自己销毁。三组素材共用这一个脚本，
## 靠传入的 `SpriteFrames` + 动画名区分，加新特效不用写新脚本。
##
## 【信息载体豁免】特效和子弹一样属于"信息载体"，不能跟着镜头缩放 ——
## 拉远镜头时打击感会一起消失。这里同样只补偿**视觉**，节点位置照常走世界坐标。
## 详见 bullet.gd 里的完整说明。
##
## 【素材与动画名（assets/fx/）】
##   fx_muzzle.png → `flash` (3 帧)  枪口闪光
##   fx_hit.png    → `burst` (4 帧)  命中爆点
##   fx_dust.png   → `puff`  (4 帧)  位移扬尘

## 用 load() 而不是 preload()：fx.tscn 引用了本脚本，preload 会形成循环依赖。
const SCENE_PATH := "res://scenes/fx.tscn"

@onready var sprite: AnimatedSprite2D = $Sprite

var _scale_mul: float = 1.0
var _played: bool = false

## 生成一个特效。
## container 一般是主线里那个 "effect_container" 分组节点。
static func spawn(container: Node, frames: SpriteFrames, anim: StringName,
		pos: Vector2, rot: float = 0.0, scale_mul: float = 1.0) -> Fx:
	if container == null or frames == null:
		return null
	var scene := load(SCENE_PATH) as PackedScene
	if scene == null:
		return null

	var fx := scene.instantiate() as Fx
	container.add_child(fx)          # _ready 跑完 sprite 才存在
	fx.global_position = pos
	fx.rotation = rot
	fx.start(frames, anim, scale_mul)
	return fx

## 找一个可用的特效容器。主线里 `Bullets` 节点同时挂了
## "bullet_container" 和 "effect_container" 两个分组，兼作临时世界物件容器。
static func find_container(node: Node) -> Node:
	if node == null or not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group("effect_container")

func start(frames: SpriteFrames, anim: StringName, scale_mul: float = 1.0) -> void:
	if _played or sprite == null:
		return
	_played = true
	_scale_mul = scale_mul
	sprite.sprite_frames = frames
	sprite.animation = anim
	sprite.play()
	_keep_screen_size()
	# 不循环的动画播完就销毁自己；万一素材是循环的，兜底加个超时
	if sprite.sprite_frames.has_animation(anim) and not sprite.sprite_frames.get_animation_loop(anim):
		sprite.animation_finished.connect(_on_animation_finished)
	else:
		get_tree().create_timer(0.6).timeout.connect(queue_free)

func _on_animation_finished() -> void:
	queue_free()

func _keep_screen_size() -> void:
	if sprite == null:
		return
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var z := cam.zoom
	if z.x <= 0.001 or z.y <= 0.001:
		return
	sprite.scale = Vector2.ONE * (_scale_mul / z.x)
