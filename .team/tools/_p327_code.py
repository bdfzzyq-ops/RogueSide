# -*- coding: utf-8 -*-
"""D-327 / D-328 代码补丁：法球松手转向 + 奥术手套数据驱动 + 三连发逐颗连发。
规则：保留原文件行尾（LF/CRLF）；每个 old 必须恰好命中 1 次。"""
import io, sys, os

ROOT = r"D:\Project\Game"


def ind(t: str) -> str:
    """把补丁里用 4 空格写的缩进转成 GDScript 的 tab。"""
    out = []
    for line in t.split("\n"):
        n = len(line) - len(line.lstrip(" "))
        assert n % 4 == 0, repr(line)
        out.append("\t" * (n // 4) + line[n:])
    return "\n".join(out)


def patch(rel: str, edits) -> None:
    path = os.path.join(ROOT, rel)
    with open(path, "r", encoding="utf-8", newline="") as f:
        raw = f.read()
    eol = "\r\n" if "\r\n" in raw else "\n"
    text = raw.replace("\r\n", "\n")
    for old, new in edits:
        old = ind(old)
        new = ind(new)
        cnt = text.count(old)
        assert cnt == 1, "%s: old 命中 %d 次（要求 1）: %r" % (rel, cnt, old[:80])
        text = text.replace(old, new)
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace("\n", eol))
    print("OK", rel, "edits=%d eol=%s" % (len(edits), "CRLF" if eol == "\r\n" else "LF"))


# ───────────────────────── 1. bullet.gd：松手瞬间指向最近敌人 ─────────────────────────
patch("scripts/combat/bullet.gd", [
    (
        """	if hold_left > 0.0:
		hold_left = maxf(0.0, hold_left - delta)
		global_position = hold_center + hold_offset
		return
	_steer_homing(delta)""",
        """	if hold_left > 0.0:
		hold_left = maxf(0.0, hold_left - delta)
		global_position = hold_center + hold_offset
		# 【`D-328`】松手那一帧：每颗法球直接朝**当时最近的敌人**定向（只做一次），
		# 之后照常走 `_steer_homing()` / `bullet_accel`。
		if hold_left <= 0.0:
			_snap_to_nearest_enemy()
		return
	_steer_homing(delta)""",
    ),
    (
        """func _physics_process(delta: float) -> void:""",
        """## 【`D-328`】悬停结束（"松手"）的瞬间：方向直接指向当时最近的敌人。
## 用户口径：不是"各自沿原径向飞出、再靠 homing_turn 慢慢掰过去"，而是松手就朝最近的敌人。
## 只在这一帧做一次；没有可索敌的敌人 ⇒ 保持当前方向（不报错、不原地打转）。
## ⚠ **不受 `homing_delay` 限制**：那一项管的是"起飞后多久开始转向"，这里是松手时的初始朝向。
## ⚠ 也不限 `homing_range`：松手那一刻看到谁就朝谁（之后的追踪仍按武器参数）。
func _snap_to_nearest_enemy() -> void:
	var best: Node2D = null
	var best_d: float = INF
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Node2D
		if e == null or not is_instance_valid(e):
			continue
		if e.has_method("is_targetable") and not bool(e.call("is_targetable")):
			continue
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return
	var to := best.global_position - global_position
	if to.length_squared() < 0.0001:
		return
	direction = to.normalized()
	rotation = direction.angle()

func _physics_process(delta: float) -> void:""",
    ),
])

# ───────────────────────── 2. weapon_data.gd：arcane_combo ─────────────────────────
patch("scripts/data/weapon_data.gd", [
    (
        """@export var vfx_gold: bool = false""",
        """@export var vfx_gold: bool = false
## 【`D-327`】奥术连击武器（奥术发射器 / 奥术手套）：玩家侧据此注入"秘术能量"命中钩子。
## ⛔ 不要再用 `id == "arcane_launcher"` 判 —— 升级后 id 变成 `arcane_gauntlet`，钩子会整条掉线。
@export var arcane_combo: bool = false""",
    ),
])

# ───────────────────────── 3. weapon_library.gd：工厂置 true ─────────────────────────
patch("scripts/data/weapon_library.gd", [
    (
        """	w.skill_id = &"burst3"
	w.skill_cooldown = 10.0
	w.forge_upgradable = true
	w.upgrade_to = &"arcane_gauntlet\"""",
        """	w.skill_id = &"burst3"
	w.skill_cooldown = 10.0
	# 【`D-327`】奥术连击标记：升级成手套后 id 会变，钩子按字段挂（⛔ 不按 id）
	w.arcane_combo = true
	w.forge_upgradable = true
	w.upgrade_to = &"arcane_gauntlet\"""",
    ),
])

# ───────────────────────── 4. player.gd：按字段挂钩子 + 金色按 vfx_gold ─────────────────────────
patch("scripts/actors/player.gd", [
    (
        """		var w_now := current_weapon()
		if w_now != null and String(w_now.id) == "arcane_launcher":
			weapons.hit_multiplier_fn = Callable(self, "arcane_hit_multiplier")
		else:
			weapons.hit_multiplier_fn = Callable()""",
        """		var w_now := current_weapon()
		# 【`D-327`】按**数据字段**判，⛔ 不按 id：奥术手套的 id 是 `arcane_gauntlet`，
		# 旧写法 `id == "arcane_launcher"` 会让升级后的「秘术能量 + 三环」整条掉线。
		if w_now != null and w_now.arcane_combo:
			weapons.hit_multiplier_fn = Callable(self, "arcane_hit_multiplier")
		else:
			weapons.hit_multiplier_fn = Callable()""",
    ),
    (
        """	var gold := false
	if weapons != null:
		var gw := weapons.current_weapon()
		gold = gw != null and String(gw.id) == "arcane_gauntlet\"""",
        """	var gold := false
	if weapons != null:
		var gw := weapons.current_weapon()
		# 【`D-327`】金色三环同样按字段判（`vfx_gold` 只有手套为 true），⛔ 不再写 id 字面量
		gold = gw != null and gw.vfx_gold""",
    ),
    (
        """			var cw := weapons.current_weapon()
			if cw != null and String(cw.id) == "arcane_gauntlet":
				_gauntlet_left = 5.0""",
        """			var cw := weapons.current_weapon()
			if cw != null and cw.vfx_gold:
				_gauntlet_left = 5.0""",
    ),
])

# ───────────────────────── 5. weapon_holder.gd：三连发逐颗连发 ─────────────────────────
patch("scripts/components/weapon_holder.gd", [
    (
        """	_clock += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_advance_swing(delta)""",
        """	_clock += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	# 【`D-327`】连发队列独立于射速闸门：扣过 1 发弹之后，剩下几颗按 `BURST_INTERVAL` 继续吐
	_advance_burst(delta)
	_advance_swing(delta)""",
    ),
    (
        """	if slot < 0 or slot >= weapons.size():
		return
	_abort_windup()
	weapons[slot] = weapon""",
        """	if slot < 0 or slot >= weapons.size():
		return
	_abort_windup()
	_clear_burst()          # 【`D-327`】连发队列不许跨枪继续吐
	weapons[slot] = weapon""",
    ),
    (
        """	# 【task-23 / `Design/21 §1.4`】换槽 ⇒ 作废待出膛的那一发（否则新枪会被上一把的截止时刻堵住）
	_abort_windup()
	current_slot = slot""",
        """	# 【task-23 / `Design/21 §1.4`】换槽 ⇒ 作废待出膛的那一发（否则新枪会被上一把的截止时刻堵住）
	_abort_windup()
	_clear_burst()          # 【`D-327`】上一把的连发队列不许跨枪继续吐
	current_slot = slot""",
    ),
    (
        """	cancel_reload()
	_abort_windup()
	current_slot = other""",
        """	cancel_reload()
	_abort_windup()
	_clear_burst()          # 【`D-327`】换枪 ⇒ 连发队列作废（不补发）
	current_slot = other""",
    ),
    (
        """	_abort_windup()
	abort_swing()
	cancel_reload()
	_refill_all()""",
        """	_abort_windup()
	_clear_burst()
	abort_swing()
	cancel_reload()
	_refill_all()""",
    ),
    (
        """	## 【`D-302`】三连发：`burst_shots > 0` ⇒ 这一枪打 3 发（弹匣仍只扣 1 发）
	var shots: int = w.bullets_per_shot
	if burst_shots > 0:
		shots = maxi(shots, burst_shots)
	if shots > 1:
		BulletSpawner.spawn_fan(container, bullet_scene, w, muzzle, aim_dir, shots, spread, false,
			ranged_damage_mult * WeaponLibrary.quality_mult(w.quality), base_damage_override, &"", damage_multiplier_for, extra_crit_chance,
			extra_crit_mult, crit_notify, hit_multiplier_fn, lifetime_mult)
	else:
		var offset := deg_to_rad(randf_range(-spread * 0.5, spread * 0.5))
		BulletSpawner.spawn(container, bullet_scene, w, muzzle, aim_dir.rotated(offset), false,
			ranged_damage_mult * WeaponLibrary.quality_mult(w.quality), base_damage_override, &"", damage_multiplier_for, extra_crit_chance,
			extra_crit_mult, crit_notify, hit_multiplier_fn, lifetime_mult)""",
        """	## 【`D-302`】三连发：`burst_shots > 0` ⇒ 这一枪打 N 发（弹匣仍只扣 1 发）
	## 【`D-327`】但**不是同时喷出**：第 1 颗当场出膛，其余按 `BURST_INTERVAL` 排队逐颗发射，
	## 每颗都走同一条 `BulletSpawner.spawn`（伤害/暴击/钩子同源）。
	var shots: int = w.bullets_per_shot
	if burst_shots > 0:
		shots = maxi(shots, burst_shots)
	if burst_shots > 1:
		_begin_burst(container, w, muzzle, aim_dir, spread, base_damage_override, lifetime_mult, shots)
	elif shots > 1:
		BulletSpawner.spawn_fan(container, bullet_scene, w, muzzle, aim_dir, shots, spread, false,
			ranged_damage_mult * WeaponLibrary.quality_mult(w.quality), base_damage_override, &"", damage_multiplier_for, extra_crit_chance,
			extra_crit_mult, crit_notify, hit_multiplier_fn, lifetime_mult)
	else:
		var offset := deg_to_rad(randf_range(-spread * 0.5, spread * 0.5))
		BulletSpawner.spawn(container, bullet_scene, w, muzzle, aim_dir.rotated(offset), false,
			ranged_damage_mult * WeaponLibrary.quality_mult(w.quality), base_damage_override, &"", damage_multiplier_for, extra_crit_chance,
			extra_crit_mult, crit_notify, hit_multiplier_fn, lifetime_mult)""",
    ),
    (
        """	fired.emit(w.shake, -aim_dir * w.recoil)

## 【`D-190` 哥布林套装】**命中那一刻**的额外倍率（对哥布林 +X%）。""",
        """	fired.emit(w.shake, -aim_dir * w.recoil)

## 【`D-327`】开始一串连发：第 1 颗当场出膛，其余按 `BURST_INTERVAL` 逐颗排队。
## ⚠ 参数在这里**快照**：之后换装/改倍率都不影响这一串；换枪会 `_clear_burst()` 整串作废。
func _begin_burst(container: Node2D, w: WeaponData, muzzle: Vector2, aim_dir: Vector2,
		spread: float, base_damage: int, lifetime_mult: float, count: int) -> void:
	_burst_weapon = w
	_burst_muzzle = muzzle
	_burst_aim = aim_dir
	_burst_spread = spread
	_burst_damage_mult = ranged_damage_mult * WeaponLibrary.quality_mult(w.quality)
	_burst_base_damage = base_damage
	_burst_lifetime_mult = lifetime_mult
	_spawn_burst_bullet(container)          # 第 1 颗：当场
	_burst_left = maxi(0, count - 1)
	_burst_timer = BURST_INTERVAL

## 吐一颗连发弹（参数全部来自 `_begin_burst()` 的快照）
func _spawn_burst_bullet(container: Node2D) -> void:
	if _burst_weapon == null or container == null:
		return
	var offset := deg_to_rad(randf_range(-_burst_spread * 0.5, _burst_spread * 0.5))
	BulletSpawner.spawn(container, bullet_scene, _burst_weapon, _burst_muzzle,
		_burst_aim.rotated(offset), false, _burst_damage_mult, _burst_base_damage, &"",
		damage_multiplier_for, extra_crit_chance, extra_crit_mult, crit_notify,
		hit_multiplier_fn, _burst_lifetime_mult)

## 推进连发队列（在 `tick()` 里、射速闸门之前推进 ⇒ 不受 `fire_interval` 影响）
func _advance_burst(delta: float) -> void:
	if _burst_left <= 0:
		return
	# 中途换枪 / 空槽：整串作废（⛔ 不要拿新枪的参数补发）
	if _burst_weapon == null or current_weapon() != _burst_weapon:
		_clear_burst()
		return
	_burst_timer -= delta
	var container := _resolve_container()
	if container == null:
		_clear_burst()
		return
	while _burst_left > 0 and _burst_timer <= 0.0:
		_spawn_burst_bullet(container)
		_burst_left -= 1
		_burst_timer += BURST_INTERVAL
	if _burst_left <= 0:
		_clear_burst()

func _clear_burst() -> void:
	_burst_left = 0
	_burst_timer = 0.0
	_burst_weapon = null

## 【`D-327`】连发队列还剩几颗没出膛（测试 / HUD 用）
func burst_pending() -> int:
	return _burst_left

## 【`D-190` 哥布林套装】**命中那一刻**的额外倍率（对哥布林 +X%）。""",
    ),
    (
        """## 【`D-302`】>0 时这一枪打这么多发（三连发技能；弹匣仍只扣 1 发）
var burst_shots: int = 0""",
        """## 【`D-302`】>0 时这一枪打这么多发（三连发技能；弹匣仍只扣 1 发）
var burst_shots: int = 0
## 【`D-327`】三连发改成**逐颗连发**：第一颗当场出膛，其余按这个间隔排队（用户：像连发点射）
const BURST_INTERVAL: float = 0.055
## 连发队列剩余颗数 / 下一颗倒计时（<= 0 ⇒ 到点）
var _burst_left: int = 0
var _burst_timer: float = 0.0
## 触发那一刻的生成参数快照（每颗都走同一条 `BulletSpawner.spawn`，伤害/暴击/钩子同源）
var _burst_weapon: WeaponData = null
var _burst_muzzle: Vector2 = Vector2.ZERO
var _burst_aim: Vector2 = Vector2.RIGHT
var _burst_spread: float = 0.0
var _burst_damage_mult: float = 1.0
var _burst_base_damage: int = -1
var _burst_lifetime_mult: float = 1.0""",
    ),
])

print("ALL CODE PATCHES DONE")
