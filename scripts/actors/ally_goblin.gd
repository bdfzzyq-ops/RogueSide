## 【`D-294`】友方哥布林小怪：哥布林王王冠的召唤物。
##
## 口径：
## · 由 `PlayerController._maybe_summon_goblin()` 生成，挂在 `entities` 下 ⇒ 换房时随 `_clear_room()` 清掉；
## · 没有 `Hurtbox` ⇒ 敌人打不到它（「友方召唤物」不做血量管理，免得和 `enemies_alive` 纠缠）；
## · 自己找 `"enemies"` 组里**最近且可选中**的敌人，贴上去按冷却砍一刀；
## · 属性只由 `power` 一个乘数控制（哥布林 5 件套 = 1.75）—— 伤害/移速/攻速同步放大，
##   展示与判定只认 `stats()` 一处（测试也读它，⛔ 不要各写一份）。
class_name AllyGoblin extends CharacterBody2D

const VARIANTS: Array[StringName] = [&"warrior", &"archer", &"mage", &"shaman"]
const ATTACK_RANGE: float = 30.0
const SEPARATION: float = 22.0

## `warrior` / `archer` / `mage` / `shaman`（贴图与命名跟敌方一致，只是不打玩家）
var variant: StringName = &"warrior"
## 全属性倍率（1.0 = 常规；哥布林 5 件套 = 1.75）
var power: float = 1.0
var lifetime: float = 30.0

var _cd_left: float = 0.0
var _life_left: float = 0.0

## 由倍率推导的三项属性（唯一出处）。
static func stats(mult: float) -> Dictionary:
	var m := maxf(0.1, mult)
	return {
		"damage": maxi(1, int(round(3.0 * m))),
		"speed": 90.0 * m,
		"interval": 1.1 / m,
	}


func setup(p_variant: StringName, p_power: float, p_lifetime: float = 30.0) -> void:
	variant = p_variant if VARIANTS.has(p_variant) else &"warrior"
	power = maxf(0.1, p_power)
	lifetime = maxf(1.0, p_lifetime)


func _ready() -> void:
	name = "AllyGoblin_%s" % String(variant)
	collision_layer = 0
	collision_mask = 0
	_life_left = lifetime
	_cd_left = 0.0
	_build_visual()


func power_mult() -> float:
	return power


func _build_visual() -> void:
	var path := "res://assets/goblin8dir/%s_yellow/idle/south.png" % String(variant)
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		# 动作条是「N 帧 × 48」横向拼接；idle 第 1 帧 = 左上 48×48（`D-211`）
		atlas.region = Rect2(0.0, 0.0, 48.0, 48.0)
		var sprite := Sprite2D.new()
		sprite.texture = atlas
		sprite.z_index = 1
		add_child(sprite)
		return
	# 兜底：绿方块（贴图缺失也不至于隐形）
	var poly := Polygon2D.new()
	var s := 14.0
	poly.polygon = PackedVector2Array([
		Vector2(-s, -s * 1.4), Vector2(s, -s * 1.4), Vector2(s, s), Vector2(-s, s),
	])
	poly.color = Palette.GOBLIN_Y_MID
	poly.z_index = 1
	add_child(poly)


func _physics_process(delta: float) -> void:
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()
		return
	_cd_left = maxf(0.0, _cd_left - delta)
	var target := _nearest_enemy()
	if target == null:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var to := target.global_position - global_position
	if to.length() > ATTACK_RANGE:
		var st := stats(power)
		velocity = to.normalized() * float(st["speed"])
	else:
		velocity = Vector2.ZERO
		_attack(target)
	move_and_slide()
	_separate()


func _nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_d := 1.0e9
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Node2D
		if e == null or not is_instance_valid(e):
			continue
		if e.has_method("is_targetable") and not bool(e.call("is_targetable")):
			continue
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _attack(target: Node2D) -> void:
	if _cd_left > 0.0:
		return
	var hb: Variant = target.get("hurtbox")
	if hb == null or not is_instance_valid(hb):
		return
	var st := stats(power)
	_cd_left = float(st["interval"])
	(hb as Hurtbox).apply_damage(int(st["damage"]), global_position, false, 0.4,
		DamageKind.Kind.MELEE, &"")


## 轻微散开，避免多只小怪叠成一个点（只动自己）
func _separate() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for node in parent.get_children():
		if node == self or not (node is AllyGoblin):
			continue
		var other := node as AllyGoblin
		var d := global_position - other.global_position
		var dist := d.length()
		if dist < SEPARATION and dist > 0.01:
			global_position += d.normalized() * (SEPARATION - dist) * 0.5
