class_name ReaperCircle
extends Node2D

## ============================================================================
## 沙漠死神 · 召唤法阵（`D-215`）
## ============================================================================
##
## 【规则】阵内的玩家：
##   ① 受到伤害 **+30%**（走 `Hurtbox.damage_taken_percent` ⇒ `DamageKind.apply_reduction` 的
##      `bonus_percent` 通道，全工程仍只有一条伤害链）；
##   ② 持续受到凋零 DoT ≈ **5% 最大生命 / 秒**（每 1.0 s 一跳，`maxi(1, round(max_hp*0.05))`）。
##
## 【为什么自己攒计时、不挂 `DotSource`】`DotSource` 的语义是"按 `source_key` 刷新、不叠层"，
## 适合"中毒/点燃"这类挂在受害者身上、离不离开效果区都持续的 DoT；法阵是**地形式**效果 ——
## 出阵就该停、再进再算。所以计时归阵，写血只走 `hurtbox.apply_damage()`（唯一出口）。
##
## 【加伤的给与还】每帧按"玩家在不在阵内"重写 `damage_taken_percent`（0.30 / 0.0），
## `_exit_tree()` 里再兜底归 0 —— ⛔ 不要改成"进阵 +0.30、出阵 −0.30"的加减法
##（阵消失顺序一变就会漏减，永久 +30% 是灾难性的）。

## 半径（px）。
var radius: float = 110.0
## 持续时间（秒）；归零后自动 `queue_free()`。
var duration: float = 6.0
## 伤害加成（0.30 = +30%）。
var damage_bonus: float = 0.30
## DoT 占最大生命的比例（0.05 = 5%/s）。
var dot_ratio: float = 0.05
## 每跳间隔（秒）。必须 ≥ 玩家 `invincible_time`(0.5) ⇒ 取 1.0，否则跳被无敌帧吃掉。
var dot_interval: float = 1.0
## 族属（写进伤害，沿用 D-190 的族属口径；木乃伊/死神算 `undead`）。
var from_family: StringName = &"undead"

var _elapsed: float = 0.0
var _dot_timer: float = 0.0
var _player: PlayerController = null
var _ring: Line2D = null

## 测试读口（⛔ 别直接读下划线字段）
func player_inside() -> bool:
	return _player != null and is_instance_valid(_player) \
		and _player.global_position.distance_to(global_position) <= radius

func elapsed() -> float:
	return _elapsed

func _ready() -> void:
	z_index = -1   # 地贴式：压在地面之上、角色之下（靠树序，不用 z=-1 沉到地板下）
	_player = get_tree().get_first_node_in_group("player") as PlayerController
	_build_ring()

func _build_ring() -> void:
	_ring = Line2D.new()
	_ring.name = "Ring"
	_ring.width = 3.0
	_ring.default_color = Palette.PORTAL_MID
	_ring.closed = true
	var pts := PackedVector2Array()
	var seg := 32
	for i in seg:
		var a := TAU * float(i) / float(seg)
		pts.append(Vector2.RIGHT.rotated(a) * radius)
	_ring.points = pts
	add_child(_ring)

func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as PlayerController
	var inside := player_inside()
	if _player != null and is_instance_valid(_player) and _player.hurtbox != null:
		_player.hurtbox.damage_taken_percent = damage_bonus if inside else 0.0
	_dot_timer += delta
	if _dot_timer >= dot_interval:
		_dot_timer -= dot_interval
		if inside and _player != null and _player.hurtbox != null and _player.health != null:
			var amount := maxi(1, int(round(float(_player.health.max_health) * dot_ratio)))
			# `DamageKind.Kind.DOT` ⇒ 走减伤链（`Design/01-006`），但**不进武器拦截**。
			_player.hurtbox.apply_damage(amount, global_position, false, 0.0,
				DamageKind.Kind.DOT, from_family)
	if _elapsed >= duration:
		queue_free()

func _exit_tree() -> void:
	# 兜底：阵没了，加伤必须跟着没。
	if _player != null and is_instance_valid(_player) and _player.hurtbox != null:
		if _player.hurtbox.damage_taken_percent == damage_bonus:
			_player.hurtbox.damage_taken_percent = 0.0
