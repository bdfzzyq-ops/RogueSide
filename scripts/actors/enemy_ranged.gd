class_name EnemyRanged
extends EnemyBase

## ============================================================================
## 远程射手
## ============================================================================
##
## 【行为】和玩家保持中距离（太近就后撤、太远就靠近），
## 进入射程且有视线时，先亮出一条**瞄准线**（前摇预警），再连发几颗子弹。
##
## 【和近战怪的区别只有两处】
##   1. _chase_direction 被覆写成"拉开距离"，实现走位风筝
##   2. _tick_attack 是打子弹而不是突刺
## 状态机、感知、警戒、受击全部复用基类 —— 这就是把状态机放进基类的价值。
##
## 【瞄准线不能省】远程敌人如果没有前摇预警，玩家会觉得"无缘无故掉血"。
## 那条线是玩家做躲避决策的唯一依据。

@export_group("射击")
## 开火距离
@export var fire_range: float = 300.0
## 理想站位距离：比这近就后撤，比这远就靠近
@export var prefer_distance: float = 172.0
## 前摇：亮瞄准线的时间。越长越好躲。
@export var attack_startup: float = 0.45
@export var attack_recovery: float = 0.3
@export var attack_cooldown: float = 1.3
## 一轮打几发
@export var burst_count: int = 2
@export var burst_interval: float = 0.14
@export var spread_deg: float = 7.0
@export var bullet_speed: float = 285.0
@export var bullet_damage: int = 2
## 【task-42 / `Design/26 §2.2-C`】**射手箭矢打在玩家身上的上抛/击退力度 = 0.57**
##（峰值 `50 × 0.57² = 16.2px`，轻档；敌人→玩家的三种攻击里**最轻** = 远程推得近）。
@export var bullet_knockback_power: float = 0.57
@export var muzzle_offset: float = 21.0
@export var telegraph_color: Color = Palette.HIT_ORANGE
## 【task-23 / `Design/21 §B`】**射手箭矢贴图**（可选）。
## 填了就由 `BulletSpawner` 覆盖**这一把武器打出的每一发**的贴图；**空 ⇒ 与改前完全一致**
##（走 `bullet.tscn` 的默认敌方弹丸贴图）。
##
## 【数据驱动的落点】"弹丸长什么样"是**武器的表现属性** ⇒ 挂在 `WeaponData` 上（见
## `weapon_data.gd::bullet_texture`），这里只是**把场景/导出参数填进武器**。
## ⛔ 代码里**没有任何"如果是射手就换贴图"的分支**、也没有写死的资源路径判断敌型名
##（`Design/21 §B` 的硬要求）。
## ⚠ **只影响表现**：速度 285 / 伤害 2 / 判定 12×8 / lifetime / 可被消 —— **一个都不动**。
## ⚠ 素材 `spr_arrow_enemy.png` 是 **16×16、箭尖指向 +X、单帧** ⇒ 与 `Bullet.rotation`
##（= 飞行方向角）天然对齐，**不需要额外的翻转/偏移**。
@export var bullet_texture: Texture2D

# 特效素材（assets/fx/）
const FX_MUZZLE: SpriteFrames = preload("res://assets/fx/fx_muzzle_frames.tres")
@export var bullet_scene: PackedScene

@onready var telegraph: Line2D = $Telegraph

var _weapon: WeaponData = null
var _fired_count: int = 0
var _burst_timer: float = 0.0
var _locked_direction: Vector2 = Vector2.RIGHT

func _ready() -> void:
	super._ready()          # 必须调用：血量/感知/分组都在基类 _ready 里初始化
	# 【C33】炮管是纯视觉：被击退上抛时跟着抬起来。
	# 子弹的出膛点仍按**平面**算（`_fire_once()` 用 global_position + 方向 × muzzle_offset），
	# 所以抬升炮管不会改变弹道 —— 高度轴不参与玩法。
	var lifts: Array[NodePath] = [NodePath("AimPivot/Barrel")]
	register_visual_lifts(lifts)
	_weapon = _make_weapon()
	if telegraph != null:
		telegraph.visible = false

## 敌人用的枪也用 WeaponData 描述，这样子弹外观/速度/伤害只有一处定义
func _make_weapon() -> WeaponData:
	var w := WeaponData.new()
	w.id = "enemy_blaster"
	w.display_name = "能量弹"
	w.kind = WeaponData.Kind.RANGED
	w.type_tag = "gun"
	w.damage = bullet_damage
	w.bullet_speed = bullet_speed
	w.bullet_lifetime = fire_range / maxf(bullet_speed, 1.0) + 0.3
	w.bullet_size = Vector2(10, 10)      # 圆形能量弹；§13.3 定的碰撞尺寸
	# 【task-42 / `Design/26 §2.2-C`】逐攻击上抛/击退力度（弹丸从武器读 ⇒ 由 `BulletSpawner` 传给命中）
	w.knockback_power = bullet_knockback_power
	w.color = Color.WHITE      # 保持素材原色（spr_bullet_enemy.png 本身是红的）
	# 【task-23 / `Design/21 §B`】把"射手箭矢"的贴图交给武器（**空则不覆盖**）。
	w.bullet_texture = bullet_texture
	return w
# ================================================================ 走位
## 覆写基类：远程怪不冲脸，而是维持 prefer_distance
func _chase_direction(to_player: Vector2, distance: float) -> Vector2:
	var dir := to_player.normalized()
	if distance < prefer_distance * 0.75:
		return -dir                          # 太近：后撤
	if distance > prefer_distance * 1.15:
		return dir                           # 太远：靠近
	# 站在舒适圈内：绕着玩家横向移动（走位，也让自己的威胁更持续）
	return dir.rotated(PI * 0.5) * (1.0 if int(get_instance_id()) % 2 == 0 else -1.0)

# ================================================================ 攻击
func _can_attack(distance: float) -> bool:
	return distance <= fire_range and _cooldown <= 0.0 and has_line_of_sight()

## 【task-23 / `Design/21 §1.5`】射手 `attack` 的表现窗口 = **`startup + recovery` = 0.75 s**（4/1/1 分段）：
## 6 帧铺满它 ⇒ 抬手 4 帧 ≈ 0.5 s（实测 `attack_startup = 0.45`，正好对齐第 4 帧边界）、
## 出招 ≈ 0.125 s、收招 ≈ 0.125 s。⚠ 连发间隔（`burst_interval`）**不进窗口**（它不改动画）。
func attack_anim_window() -> float:
	return attack_startup + attack_recovery

func _enter_attack() -> void:
	super._enter_attack()
	_fired_count = 0
	_burst_timer = 0.0
	# 【task-23 / `Design/18 §7.2-5】敌人抬手/蓄力开始音（`enemy_windup`）。
	# ⭐ 它是"抬手可读性"的一半：**听到抬手比看到抬手更早**（音效在第 0 帧响，动画要几帧才看出）。
	Sfx.play(&"enemy_windup")
	# 前摇开始时锁定方向。之后玩家能躲开 —— 这是"有预警"而不是"自动命中"
	_locked_direction = (_player.global_position - global_position).normalized()
	_face(_locked_direction)
	if telegraph != null:
		telegraph.visible = true
		telegraph.points = PackedVector2Array([Vector2.ZERO, _locked_direction * fire_range])

func _tick_attack(delta: float) -> void:
	_timer += delta
	velocity = velocity.move_toward(Vector2.ZERO, friction * 1.5 * delta)
	_face(_locked_direction)

	if _timer < attack_startup:
		# 前摇：`attack` 动画 + 瞄准线由暗变亮，越亮说明越接近开火
		set_tint(telegraph_color * 2.0)
		if telegraph != null:
			var c := telegraph.modulate
			c.a = 0.25 + 0.55 * (_timer / maxf(attack_startup, 0.001))
			telegraph.modulate = c
		return

	# 前摇结束：关预警线，开始连发
	set_tint(Color.WHITE)
	if telegraph != null:
		telegraph.visible = false

	_burst_timer -= delta
	if _fired_count < burst_count and _burst_timer <= 0.0:
		_fired_count += 1
		_burst_timer = burst_interval
		_fire_once()
		return

	if _fired_count >= burst_count and _burst_timer <= 0.0:
		_finish_attack()

func _finish_attack() -> void:
	if telegraph != null:
		telegraph.visible = false
	set_tint(Color.WHITE)
	# 【`D-312`】被减速时出手也更慢
	_cooldown = attack_cooldown / maxf(0.1, speed_scale())
	_enter_chase()

func _fire_once() -> void:
	var container := get_tree().get_first_node_in_group("bullet_container") as Node2D
	if container == null or bullet_scene == null or _weapon == null:
		return

	var aim := _locked_direction.rotated(deg_to_rad(randf_range(-spread_deg * 0.5, spread_deg * 0.5)))
	var origin := global_position + _locked_direction * muzzle_offset
	# 【`D-190`】末两个参数：`from_family` = 这支箭是谁射的（场景里 `family`，第 1 关 = goblin）；
	# `damage_multiplier_fn` 留空（敌人不吃"对某族加成"，那是玩家的装备效果）。
	BulletSpawner.spawn(container, bullet_scene, _weapon, origin, aim, true, 1.0, -1, damage_family())
	# 【task-23 / `Design/18 §7.1-1】**射手射箭**音（`arrow`）。
	# ⚠ **不许借用玩家的 `fire`**（枪声）：两者必须能分辨（`§7.1-1` 听感要求 + `§7.4` ⑧ 负向断言）。
	# ⚠ 一次 burst = 2 发（`burst_interval = 0.14`）⇒ 允许短促叠两次；同帧不会叠爆（`Sfx` 内部节流）。
	Sfx.play(&"arrow")
	# 枪口闪光：远程敌人的开火必须有明确的视觉落点，否则玩家分不清子弹从哪来
	Fx.spawn(Fx.find_container(self), FX_MUZZLE, &"flash", origin, _locked_direction.angle())
