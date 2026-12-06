class_name PoisonPatch
extends Node2D

## ============================================================================
## 毒阵（`DOT` 的第一批「源」——`Design/01-006` 的类型判定早已贯通，但一直没人放毒）
## ============================================================================
##
## 【用户口径（2026-10-17）】「dot 源可以设计为祭司在队友全部死亡之后会在玩家脚下放毒阵，
##   在玩家总计在毒阵上踩 1.5s 后对玩家施加每秒 0.5 伤害、共两秒的 dot 伤害」
##   ⇒ 三条硬口径：
##     ① **施加者 = 祭祀**，触发条件 = **同房间只剩它自己**（见 `enemy_shaman.gd::_only_self_left()`）；
##     ② **站够 1.5 s 累计**才生效（离开毒阵不清零 —— 用户说的是"总计"，不是"连续"）；
##     ③ DOT = **0.5/秒 × 2 秒 = 共 1 点**（`DotSource` 走小数池，见下）。
##
## 【为什么用小数池】`Health.take_damage()` 只收 `int`，`DotSource` 原本也是整数跳。
##   "每跳 0.5" 无法直接表达 ⇒ 给 `DotSource` 加了 `damage_frac_per_tick`（累计到 1 点才真扣）。
##   ⚠ 这样 2 跳的**总伤害就是 1 点**，与用户口径逐字一致（不是"取整成 2 点"）。
##
## 【生命周期】踩满 1.5 s ⇒ 施加 DOT ⇒ **本毒阵立即消失**（一次性消耗；用户没要求常驻）。
##   毒阵自身 `LIFE = 8 s` 后也会自然消散（防止玩家绕开它时地上留一堆绿圈）。
##
## 【视觉】程序化绘制（不需要美术资源）：半透明绿紫圆 + 冒泡点，按 `_pulse` 呼吸。
##   绘制在 `z_index = -1`（压在角色下面，像地上的水渍/毒洼）。

## 生效半径（px）
const RADIUS: float = 46.0
## 累计踩踏时长（秒）
const STAND_TIME: float = 1.5
## 自然消散时长（秒）
const LIFE: float = 8.0
## DOT：每跳间隔 / 跳数 / 每跳伤害（小数）
const DOT_INTERVAL: float = 1.0
const DOT_TICKS: int = 2
const DOT_DAMAGE_FRAC: float = 0.5
const DOT_SOURCE_KEY: StringName = &"poison_patch"

const COLOR_FILL := Color(0.36, 0.62, 0.30, 0.30)
const COLOR_RIM := Color(0.55, 0.86, 0.42, 0.72)
const COLOR_BUBBLE := Color(0.72, 0.95, 0.50, 0.60)

var _stand_time: float = 0.0
var _age: float = 0.0
var _pulse: float = 0.0
var _applied: bool = false
var _player: Node2D = null
var _hurtbox: Hurtbox = null

func _ready() -> void:
	z_index = -1
	add_to_group(&"poison_patches")
	_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player != null and "hurtbox" in _player:
		_hurtbox = (_player as Node).get("hurtbox") as Hurtbox

func _process(delta: float) -> void:
	_age += delta
	_pulse += delta * 5.0
	if _age >= LIFE:
		queue_free()
		return
	if _applied:
		return
	if _player == null or not is_instance_valid(_player):
		return
	# 玩家死了就不踩了（否则死亡动画期间还会被毒）
	var pc := _player as PlayerController
	if pc != null and pc.state == PlayerController.State.DEAD:
		return
	if global_position.distance_to(_player.global_position) <= RADIUS:
		_stand_time += delta
		if _stand_time >= STAND_TIME:
			_apply_dot()
	queue_redraw()

## 累计踩够 ⇒ 施加 DOT 并消耗掉本毒阵。
func _apply_dot() -> void:
	if _applied:
		return
	_applied = true
	if _hurtbox != null and is_instance_valid(_hurtbox):
		# 【`D-190`】末参数 = 族属：祭祀的毒阵也算「哥布林造成的伤害」⇒ 与箭矢/挥砍同口径。
		DotSource.apply_to(_player, _hurtbox, 1, DOT_TICKS, DOT_INTERVAL, DOT_SOURCE_KEY,
			global_position, 0.0, DOT_DAMAGE_FRAC, &"goblin")
		Sfx.play(&"laser")   # 毒发的"嗡"（复用能量音，`Design/18` 未列毒音）
	queue_free()

func _draw() -> void:
	var breathe := 1.0 + 0.06 * sin(_pulse)
	var r := RADIUS * breathe
	draw_circle(Vector2.ZERO, r, COLOR_FILL)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, COLOR_RIM, 2.0)
	draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 28, Color(COLOR_RIM.r, COLOR_RIM.g, COLOR_RIM.b, 0.32), 1.0)
	# 三个冒泡点（相位错开，看起来在"咕嘟"）
	for i in 3:
		var phase := _pulse + float(i) * 2.1
		var ang := phase
		var rad := r * (0.30 + 0.42 * fposmod(phase * 0.35, 1.0))
		var p := Vector2(cos(ang), sin(ang) * 0.72) * rad
		draw_circle(p, 2.0, COLOR_BUBBLE)

# ——— 测试读口（⛔ 不参与玩法）———
func stand_time() -> float:
	return _stand_time

func applied() -> bool:
	return _applied

func radius() -> float:
	return RADIUS
