class_name LightningSkill
extends Node2D

## 【`D-235`】法师主动技能：闪电劈向**离自己最近**的敌人。
## 用户口径（2026-10-23）：
##   · 升级前：造成击杀 ⇒ 恢复 50% 法力上限；
##   · 升级后：额外**返还主动技能冷却**（由 `PlayerController.use_active_skill()` 处理）。
## ⛔ 伤害值用户没给 ⇒ 本版 8 点（记 `Q37 ③`）。
## ⛔ 不给敌人上"眩晕/感电"状态：用户没要求，加了会影响已有数值平衡。
const DAMAGE: int = 8
## 【`D-314b`】最大射程：用户 2026-10-25「为法师技能加入最大半径，现在无视距离太超模」
## 原来 420 已接近半个战场（864×544），看着就像"全图劈"。220 ≈ 屏幕短边的 40%，
## 需要往敌群里靠才能劈到 ⇒ 有代价，才不会站着点满。
const RANGE: float = 220.0
## 【`D-314b`】0.22 → 0.30：用户说"没看到新的技能贴图"，一闪而过也是原因之一
const FLASH_TIME: float = 0.30

## 【`D-314`】特效贴图（用户 2026-10-25「法师的雷击没有特效贴图，你画一个」）。
## `fx_lightning_bolt.png` 32×64 竖直主干（白芯 + 浅蓝 + 蓝色辉光 + 三条分叉），
## `fx_lightning_impact.png` 32×32 落点爆点（椭圆环 + 放射尖刺）。
## 画的时候**按 a→b 的方向旋转、按长度纵向拉伸**；分叉会跟着一起拉伸，所以别把贴图做太长。
const BOLT_TEX: Texture2D = preload("res://assets/sprites/fx_lightning_bolt.png")
const IMPACT_TEX: Texture2D = preload("res://assets/sprites/fx_lightning_impact.png")
const BOLT_TEX_H: float = 64.0   # 贴图纵向长度（竖直主干）
const BOLT_TEX_HALF_W: float = 16.0

var _player: Node2D = null
var _flash: float = 0.0
var _a: Vector2 = Vector2.ZERO
var _b: Vector2 = Vector2.ZERO
var _bolts: Array[PackedVector2Array] = []

func setup(p: Node2D) -> void:
	## 【`D-314b`】致命点：`_a`/`_b` 存的是**全局坐标**，而本节点是玩家的子节点
	## ⇒ 不设 `top_level` 的话所有 draw_* 都会叠上加一次玩家坐标，效果被画到屏幕外
	## （用户 2026-10-25："开发者模式没看到新的技能贴图"就是这个，不是贴图没导入）
	top_level = true
	position = Vector2.ZERO
	_player = p
	visible = false
	set_process(true)

func player_ref() -> Node2D:
	return _player

## 找最近的活着的敌人（敌对 = `EnemyBase` 且 `is_targetable()`）。
## ⚠ 工程没有 enemies group ⇒ 和 `game.gd` 一样遍历父节点（`Entities`）的子节点。
func nearest_enemy() -> Node2D:
	if _player == null:
		return null
	var parent := _player.get_parent()
	if parent == null:
		return null
	var best: Node2D = null
	var best_d := RANGE
	for c in parent.get_children():
		var e := c as EnemyBase
		if e == null or not is_instance_valid(e):
			continue
		if e.health == null or not e.health.is_alive():
			continue
		if not e.is_targetable():
			continue
		var d := _player.global_position.distance_to(e.global_position)
		if d <= best_d:
			best_d = d
			best = e
	return best

## 上一次施放是否造成击杀（`use_active_skill()` 读它决定回蓝 / 返 CD）。
var last_killed: bool = false

## 放一次闪电。返回 **是否命中**（没目标 ⇒ false，玩家据此不进入冷却）。
## ⚠ 击杀信息放在 `last_killed`：一次施放有"命中 / 击杀"两件事，一个 bool 装不下，
##   以前用"击杀"当返回值导致空放也被当成施放成功（冷却白扣）。
func cast_at_nearest() -> bool:
	last_killed = false
	var target := nearest_enemy()
	if target == null:
		return false
	_a = _player.global_position + Vector2(0.0, -18.0)
	_b = target.global_position + Vector2(0.0, -10.0)
	_build_bolt()
	_flash = FLASH_TIME
	visible = true
	queue_redraw()

	# ⚠ 显式标类型：`hurtbox` / `health` 在 EnemyBase 上是无类型成员 ⇒ 用 `:=` 会
	# 「Cannot infer the type」parse error（GDScript 把 Warning 当错误）。
	var hb: Hurtbox = target.hurtbox
	if hb == null:
		return false
	hb.apply_damage(DAMAGE, _b, false, 0.0, DamageKind.Kind.EXPLOSION)
	last_killed = target.health == null or not target.health.is_alive()
	if last_killed:
		# 用户口径：击杀 ⇒ 恢复 50% 法力上限（档位加成由玩家侧处理）
		_player.restore_mana_fraction(0.5)
	return true

func _build_bolt() -> void:
	_bolts.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234567
	var seg := 6
	var pts := PackedVector2Array()
	for i in seg + 1:
		var t := float(i) / float(seg)
		var p := _a.lerp(_b, t)
		if i > 0 and i < seg:
			p += Vector2(rng.randf_range(-7.0, 7.0), 0.0)
		pts.append(p)
	_bolts.append(pts)

func _process(delta: float) -> void:
	if _flash <= 0.0:
		return
	_flash -= delta
	if _flash <= 0.0:
		visible = false
	queue_redraw()

func _draw() -> void:
	if _flash <= 0.0:
		return
	# `_flash` 从 FLASH_TIME 递减到 0；`k` 是剩余比例（1 = 刚劈下，0 = 结束）
	var k := clampf(_flash / FLASH_TIME, 0.0, 1.0)
	var fade := Color(1.0, 1.0, 1.0, k)

	# ① 主干贴图：绕 a 点旋到 a→b 方向，纵向拉伸到实际长度
	var delta := _b - _a
	var length := maxf(1.0, delta.length())
	draw_set_transform(_a, delta.angle() - PI * 0.5, Vector2(1.0, length / BOLT_TEX_H))
	draw_texture(BOLT_TEX, Vector2(-BOLT_TEX_HALF_W, 0.0), fade)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# ② 细白芯：沿实际折线再描一遍，让主干和落点对得上（贴图是直的可它有分叉）
	for pts in _bolts:
		draw_polyline(pts, Color(Palette.HIT_WHITE.r, Palette.HIT_WHITE.g, Palette.HIT_WHITE.b, 0.85 * k), 1.0)

	# ③ 落点爆点：一开始小而亮，随后放大淡出
	var t := 1.0 - k
	var half := 14.0 + 8.0 * t
	var irect := Rect2(_b - Vector2(half, half * 0.5), Vector2(half * 2.0, half))
	draw_texture_rect(IMPACT_TEX, irect, false, Color(1.0, 1.0, 1.0, 0.9 * k))
