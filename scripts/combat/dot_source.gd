class_name DotSource
extends Node

## ============================================================================
## 持续伤害（DOT）载体 —— `Design/01-006`（唯一事实源）/ `Design/14 §9.1`
## ============================================================================
##
## 【它解决什么】`Design/01-006` 的判定表里有 `DOT`（中毒 / 灼烧），但**全工程没有任何消费点**：
## 没有"按时间跳结算"的东西。本类就是那条路径 —— **一跳一跳地**把伤害交给受击框，
## 每跳都**显式带 `DamageKind.Kind.DOT`**。
##
## 【语义（照 `Design/14 §9.1`「中毒 / 灼烧（**同源刷新、不叠层**）」）】
##   · **同源刷新**：同一个 `source_key` 再次施加 ⇒ **刷新**计时与剩余跳数，**不新增第二个实例**；
##   · **不叠层**：两跳不同源的 DOT 共存在同一目标上是允许的（那是两条来源，不是叠层）。
##
## 【⛔ 不造假的陷阱 / 毒源】第一大关**暂时没有**施加 DOT 的关卡实体 ⇒ 本类**不挂到任何场景**，
## 只提供"能真跑、能断言"的入口（`apply_to()` + `_process()` 跳结算），等设计给出毒/灼烧源再接。
## ⚠ 因此**没有**任何数值常量：每跳伤害 / 跳数 / 跳间隔**全部由调用方传入**
##（⛔ 不自己拍"毒每秒 1 点"这种规格里没有的数）。
##
## 【为什么挂在"受害者"下面】目标被 `queue_free()` 时 DOT 跟着一起消失 ⇒ 不需要额外的清理逻辑；
## 也因此"同源刷新"能靠 `get_children()` 查同 `source_key` 的兄弟实例来实现。

## 每跳的伤害（`Health.take_damage()` 只收 int ⇒ 与 `LaserBeam` 同款"定跳结算"，不按帧扣小数）。
var damage_per_tick: int = 1
## 【2026-10-17 / 用户毒阵口径】**每跳的小数伤害**（> 0 时启用"小数池"）。
## 用途：用户要求「每秒 0.5 伤害、共 2 秒」= 总 1 点 —— 整数跳表达不了 0.5
## ⇒ 累计到满 1 点才真扣一次；`damage_per_tick` 此时**不参与**。
## ⚠ 真扣到几点才消耗几点（`apply_damage()` 返回实扣值）：无敌帧/减伤吞掉的部分留到下一跳。
var damage_frac_per_tick: float = 0.0
## 一共跳几次（跳满即 `queue_free()`）。
var total_ticks: int = 1
## 每跳的间隔（秒）。
var tick_interval: float = 1.0
## 来源标识：**同一个 key = 同一个来源 ⇒ 刷新而不是叠层**。
var source_key: StringName = &"dot"
## 【task-62 / `Design/01-006` 判定管线第一步】这一跳属于哪一类伤害。
## 默认就是 `DOT`（本类只承载持续伤害）；**留成变量**是为了让断言能把类型改错去验证"类型真的被消费"
##（`D-98`⑤：字段改了而消费点没接 ⇒ 断言照样绿）。
var damage_kind: int = DamageKind.Kind.DOT
## 每跳结算的目标（必须显式绑定；未绑定只是空转，不报错 —— 与 `Hurtbox` 的"缺绑定不炸玩法"同口径）。
var hurtbox: Hurtbox = null
## 击退/上抛的来源位置（`Health.damaged` 用它算方向）。
var origin: Vector2 = Vector2.ZERO
## 击退力度（DOT 默认不推不抛：第 4 个参数给 0.0 更符合"持续伤害"的手感 ⇒ 由调用方决定）。
var knockback_power: float = 0.0
## 【`D-190` 哥布林套装】这层 DOT **是谁施加的族属**（空 = 不声明 ⇒ 不吃族属抗性）。
## 例：祭祀毒阵 = `&"goblin"` ⇒ 玩家穿了哥布林 2 件套时按 5% 进同一个减伤池。
var from_family: StringName = &""

var _ticks_done: int = 0
var _timer: float = 0.0
## 小数池（只有 `damage_frac_per_tick > 0` 时才用）
var _frac_pool: float = 0.0

## 【唯一入口】**给 `victim` 施加（或刷新）一个 DOT**。
##
## 【同源刷新、不叠层】先找 `victim` 下同 `source_key` 的既有实例：
## 找到 ⇒ `refresh()`（跳数与计时**重置**，实例数不变），返回**那个旧实例**；
## 找不到 ⇒ 新建并 `add_child(victim, true)`（force_readable_name 保持 false ⇒ 不改目标节点名）。
##
## ⚠ `hurtbox` **必须显式传**：不靠"父节点是 `EnemyBase`/`PlayerController` 所以一定有 `hurtbox`"推断
##（`Design/01-006` 的做法 1 原文：不许用"结构上大概有"来推断伤害语义）。
static func apply_to(victim: Node, hurtbox: Hurtbox, damage_per_tick: int, total_ticks: int,
		tick_interval: float = 1.0, source_key: StringName = &"dot",
		origin: Vector2 = Vector2.ZERO, knockback_power: float = 0.0,
		damage_frac_per_tick: float = 0.0, from_family: StringName = &"") -> DotSource:
	if victim == null:
		return null
	for child in victim.get_children():
		if child is DotSource and (child as DotSource).source_key == source_key:
			var existing := child as DotSource
			existing.refresh(hurtbox, damage_per_tick, total_ticks, tick_interval, origin, knockback_power,
				damage_frac_per_tick, from_family)
			return existing
	var dot := DotSource.new()
	dot.source_key = source_key
	dot.hurtbox = hurtbox
	dot.damage_per_tick = damage_per_tick
	dot.damage_frac_per_tick = damage_frac_per_tick
	dot.total_ticks = total_ticks
	dot.tick_interval = tick_interval
	dot.origin = origin
	dot.knockback_power = knockback_power
	dot.from_family = from_family
	victim.add_child(dot)
	# 【`D-302`】头顶小牌子：图标 + 每跳数值（用户 2026-10-24）。只有真的会掉血才挂。
	if damage_per_tick > 0 and total_ticks > 0:
		var badge := victim.get_node_or_null("DotBadge") as DotBadge
		if badge == null and victim is Node2D:
			badge = DotBadge.new()
			victim.add_child(badge)
		if badge != null:
			badge.set_amount(damage_per_tick)
	return dot

## 【同源刷新】同 key 的既有实例被再次施加时走这里：**重置剩余跳数与计时**（不累加跳数、不新增实例）。
func refresh(new_hurtbox: Hurtbox, damage_per_tick_now: int, total_ticks_now: int,
		interval_now: float, origin_now: Vector2, knockback_now: float,
		damage_frac_now: float = 0.0, from_family_now: StringName = &"") -> void:
	hurtbox = new_hurtbox
	damage_per_tick = damage_per_tick_now
	damage_frac_per_tick = damage_frac_now
	total_ticks = total_ticks_now
	tick_interval = interval_now
	origin = origin_now
	knockback_power = knockback_now
	from_family = from_family_now
	# 【`D-302`】刷新时同步头顶数值
	if hurtbox != null and is_instance_valid(hurtbox):
		var host := hurtbox.get_parent()
		if host != null:
			var badge := host.get_node_or_null("DotBadge") as DotBadge
			if badge != null:
				badge.set_amount(damage_per_tick)
	_ticks_done = 0
	_timer = 0.0
	_frac_pool = 0.0

## 【按时间跳结算】⭐ 本轮的"消费点"本体。
## 为什么用 `while` 而不是 `if`：`delta` 有一帧特别大（掉帧 / 测试里 `await` 大间隔）时，
## 一次 `_process` 里就该补跳多次，否则"每 `tick_interval` 秒一跳"这条语义会随帧率漂。
## ⚠ 走 `Hurtbox.apply_damage()`（**不**走 `receive_hit()`）⇒ DOT **不放命中特效/不响 `hit` 音**：
##   每跳都放会糊屏、音效还会和 `Sfx` 的同帧节流打架。⬜ 若设计要"中毒每跳有反馈"，改这里一处即可。
func _process(delta: float) -> void:
	if total_ticks <= 0 or tick_interval <= 0.0:
		queue_free()
		return
	_timer += delta
	while _timer >= tick_interval and _ticks_done < total_ticks:
		_timer -= tick_interval
		_tick()
	if _ticks_done >= total_ticks:
		queue_free()

func _tick() -> void:
	_ticks_done += 1
	if hurtbox == null or not is_instance_valid(hurtbox):
		return
	# 【2026-10-17】小数池模式：累计到满 1 点才真扣（毒阵 0.5/秒 ⇒ 第 2 跳才扣 1 点）。
	if damage_frac_per_tick > 0.0:
		_frac_pool += damage_frac_per_tick
		var whole := int(floor(_frac_pool))
		if whole <= 0:
			return
		var dealt := hurtbox.apply_damage(whole, origin, false, knockback_power, damage_kind, from_family)
		if dealt > 0:
			_frac_pool = maxf(0.0, _frac_pool - float(dealt))
		return
	# 【task-62】类型显式带上（`Design/01-006` 管线第一步）⇒ 受击方据此查表（`DOT` 可被减伤、不可被消）。
	hurtbox.apply_damage(damage_per_tick, origin, false, knockback_power, damage_kind, from_family)

## 已经结算过几跳（测试读口；⛔ 不要按帧数反推）。
func ticks_done() -> int:
	return _ticks_done

## 剩余跳数。
func ticks_left() -> int:
	return maxi(total_ticks - _ticks_done, 0)

func is_finished() -> bool:
	return _ticks_done >= total_ticks
