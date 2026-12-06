class_name BossBlade
extends Area2D

## ============================================================================
## Boss 的飞刀（哥布林王 S3 `throw_pickup` 的飞行体）
## ============================================================================
##
## 【权威规格】`Design/04-敌人与Boss.md` `04-002 §2-A` 技能表 **S3 行** + `§2-E` 逐字段表。
##   · 飞行：直线、速度 **285**（= 既有箭矢速度口径）、`rotation = direction.angle()`
##     （与 `scripts/combat/bullet.gd` 同款）；⛔ 不受重力、⛔ 不做弧线。
##   · 判定：**沿用既有弹丸判定尺寸 12×8**（`scenes/bullet.tscn` 的 `RectangleShape2D` 口径）
##     ⇒ 视觉 **80×16**（`weapon_sword_held.png` 40×8 **整数 2× 放大**）≥ 判定 12×8，
##     符合 `D-28`（判定 ≤ 视觉）。
##   · **贴图换过一次（2026-10-17，用户实机反馈）**：原先是 24×8 的**匕首**
##     （`weapon_dagger_held.png`）⇒ 用户原话「我说的掷刀是**他手上那把大刀**」。
##     Boss 的 96px 哥布林王贴图里手上是**一柄大刀**（`assets/goblin8dir/boss_goblin_king_*/south.png`，
##     刀身约 40px），飞出去的却是小匕首 ⇒ 读不出来"他把刀扔了"。
##     现改为 `weapon_sword_held.png`（40×8）**整数 2×** ⇒ 80×16：与 Boss 体型同量级，
##     且整数倍缩放不破坏像素完美（`bullet.gd::_apply_look()` 反对的是**非整数**缩放）。
##     ⚠ 命中框**一点没动**（12×8）—— 这只是"看起来像大刀"，⛔ 不是判据变大。
##     ⚠ 已知瑕疵：哥布林王贴图里的刀是**烘在图里**的 ⇒ 掷出后手上的刀**画不掉**（空手期仍有刀形状）。
##       要修就得给 Boss 出一套"空手"帧（`assets/**` 属美术写作用域），本轮不做。
##   · 命中**玩家** ⇒ 伤害 **3** + `knockback_power = 0.90`，然后**刀落地、不消失**；
##     打到**掩体 / 墙** ⇒ **直接落地**。
##   · **不可摧毁**：玩家**不能**捡（碰到无任何效果）、**不能**打掉（刀没有血条）
##     ⇒ 本节点 ⛔ **不进 `"enemy_projectile"` 组**，且 `damage_kind` 取 `MELEE`
##     —— 玩家"消弹幕"那条链（`player.gd::_deflect_enemy_bullets()`）是
##     **组 + `DamageKind.can_be_intercepted()` 双重判据** ⇒ 两道闸门都过不去，结构上碰不到它。
##
## 【为什么在脚本里建子节点，而不是新建 `scenes/boss_blade.tscn`】
##   本任务（`task-75`）的写作用域不含 `scenes/**`（Boss 本身也是靠 `set_script()` 复用
##   `scenes/enemy_melee.tscn`，⛔ 没有改场景）⇒ 形态在 `_ready()` 里搭出来。
##   `_ready()` 里先 `get_node_or_null()` 探测：将来真建了场景，本脚本**照样能用**（不会重复挂）。
##
## 【"落地"是显式状态，不是"速度变成 0"】`is_grounded()` 是 Boss 唯一需要的读口
##   （`§2-E`：刀落地 ⇒ Boss 进入空手期、并且**必定**转向它去捡），`grounded` 信号
##   让 Boss 在落地那一刻就能切状态（⛔ 不必每帧轮询）。
##
## 【空手期是玩家的输出窗口（`§2-E` 明文）】本节点**不影响** Boss 的任何数值：
##   不增伤、不减伤、不改 `charge` 的判定 —— 它只是"掉在地上、等 Boss 走回来捡"。

# ================================================================ 规格数值（`§2-A` S3 / `§2-E`）
## 飞行速度（`§2-E`："直线、速度 285（= 既有箭矢速度口径）"）。
const SPEED: float = 285.0
## 命中玩家的伤害（`§2-A` S3 行：3）。
const DAMAGE: int = 3
## 命中玩家的击退力度（`§2-E`：0.90 ⇒ 上抛峰值 ≈ 40.5 px、滞空 ≈ 0.6 s，`Design/26`）。
const KNOCKBACK: float = 0.90
## 判定尺寸（`§2-A` S3 行："命中判定沿用既有弹丸判定尺寸 12×8"）。
const HITBOX_SIZE: Vector2 = Vector2(12, 8)
## 视觉素材（复用，不阻塞 art）：24×8、**横向朝右** ⇒ 与 `rotation` 天然对齐。
## 【2026-10-17 用户实机反馈】**贴图 = 大刀**（weapon_sword_held.png 40×8），见文件头。
const TEXTURE: Texture2D = preload("res://assets/sprites/weapon_sword_held.png")
## 视觉放大倍数（**整数**倍，⛔ 不许出现 1.5× 这类会糊掉像素的值）。
const VISUAL_SCALE: Vector2 = Vector2(2, 2)
## 分组：刀自己的组（⛔ 不是 `"enemy_projectile"` —— 那个组是"可被消的弹幕"，见文件头）。
const GROUP: StringName = &"boss_blade"

## 碰撞层/掩码（口径照 `scenes/bullet.tscn` 的**敌方**弹丸）：
##   layer = 16（EnemyBullet）；mask = 1（World：墙/掩体）+ 32（PlayerHurtbox）。
## ⚠ 掩码里**没有** 64（EnemyHurtbox）⇒ 刀不会打到别的敌人（包括召唤物）。
const LAYER_ENEMY_BULLET: int = 16
const MASK_WORLD: int = 1
const MASK_PLAYER_HURTBOX: int = 32

## 刀落地时报一次（Boss 据此进入空手期）。
signal grounded()

## 飞行方向（`launch()` 里归一化）。
var direction: Vector2 = Vector2.RIGHT

var _flying: bool = false
var _landed: bool = false
## 命中玩家**只结算一次**（落地后玩家再站上来也不会反复掉血）。
var _spent: bool = false

func _ready() -> void:
	collision_layer = LAYER_ENEMY_BULLET
	collision_mask = MASK_WORLD | MASK_PLAYER_HURTBOX
	add_to_group(GROUP)
	_build_nodes()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

## 搭出"判定 + 视觉"两个子节点（幂等：已存在就不动 —— 见文件头"将来若建了场景"）。
func _build_nodes() -> void:
	if get_node_or_null("Shape") == null:
		var cs := CollisionShape2D.new()
		cs.name = "Shape"
		var rect := RectangleShape2D.new()
		rect.size = HITBOX_SIZE
		cs.shape = rect
		add_child(cs)
	if get_node_or_null("Visual") == null:
		var sp := Sprite2D.new()
		sp.name = "Visual"
		sp.texture = TEXTURE
		# 【2026-10-17 用户实机反馈】整数 2× ⇒ 80×16，读作「Boss 那把大刀」。
		# ⚠ 判定框仍是 12×8（⛔ 不随视觉变；`D-28` 只要求 判定 ≤ 视觉）。
		sp.scale = VISUAL_SCALE
		add_child(sp)

## 掷出。⚠ **必须在 `add_child()` 之后调用**（`global_position` 要按世界坐标写）。
func launch(dir: Vector2, from: Vector2) -> void:
	direction = dir.normalized() if dir.length() > 0.0001 else Vector2.RIGHT
	global_position = from
	rotation = direction.angle()
	_flying = true
	_landed = false
	_spent = false

func _physics_process(delta: float) -> void:
	if not _flying or _landed:
		return
	global_position += direction * SPEED * delta

func is_flying() -> bool:
	return _flying and not _landed

func is_grounded() -> bool:
	return _landed

## 落地：停下、留在场上（⛔ **不** `queue_free()` —— 它要等 Boss 走回来捡）。
## ⚠ 幂等：撞墙与命中玩家可能在同一帧都报（顺序不定）⇒ 重复调用必须无害。
func land() -> void:
	if _landed:
		return
	_landed = true
	_flying = false
	grounded.emit()

## mask 里的 body 层只有 World ⇒ 撞到的必然是墙/掩体 ⇒ 直接落地（`§2-E`）。
func _on_body_entered(_body: Node2D) -> void:
	land()

## mask 里的 area 层只有玩家受击框 ⇒ 命中玩家：伤害 3 + 击退 0.90，然后**落地**
## （`§2-E`："刀随即落地（不消失）"）。
## ⚠ 伤害**仍然**只走 `Hurtbox.receive_hit()` → `apply_damage()`（`task-62` 铁律：
##   ⛔ 任何伤害都不许绕过那一条）；`damage_kind = MELEE` 可被减伤（`§2-A-补` 同款口径）。
func _on_area_entered(area: Area2D) -> void:
	if _landed or _spent or area is not Hurtbox:
		return
	_spent = true
	# 【`D-190` 哥布林套装】末参数 = 族属（Boss 的刀也是哥布林的攻击 ⇒ 吃「受哥布林伤害 −5%」）。
	(area as Hurtbox).receive_hit(DAMAGE, global_position, false, KNOCKBACK, DamageKind.Kind.MELEE,
		&"goblin")
	land()
