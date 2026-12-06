class_name Hitbox
extends Area2D

## ============================================================================
## 近战攻击判定框
## ============================================================================
##
## 【职责】把"一次挥砍"变成伤害。常驻 monitoring，但只在判定帧内结算。
##
## 【为什么不用开关 monitoring 的方式】
## 每帧切 monitoring 需要 set_deferred，而且很容易在物理回调里踩到
## "Can't change this state while flushing queries"。用一个 _active 标志
## 加"已命中列表"更简单也更好读。
##
## 【必须注意的一点】
## activate() 时要主动补一次 get_overlapping_areas()。
## 因为 area_entered 只在"刚进入"时触发，如果敌人已经站在判定范围里，
## 那一刻不会再触发信号 —— 不补这一次检测，"贴脸砍"会打空。

@export var damage: int = 1
@export var knockback_power: float = 1.0
## 【task-62 / `Design/01-006` 判定表】**这次挥砍属于哪一类伤害**。
## 默认 `-1` = **未声明**（⛔ 不借 `MELEE=0` 当默认：`D-101`③「默认值 ⇒ 漏传静默降级」的教训），
## 未声明走**保守分支**（不可消、不减伤，见 `DamageKind.apply_reduction()`）；
## ⇒ **攻击方必须显式声明**：玩家近战在 `player.gd::_apply_melee_stats()`、敌人近战在
## `enemy_melee.gd::_ready()` 里各自打上 `DamageKind.Kind.MELEE`（`Design/01-006` 待定项④：类型由攻击方声明）。
## 【近战是否含冲撞】含（`01-006` E47 已确认：冲撞也归 `MELEE`）。
@export var damage_kind: int = -1
## 暴击率。0 = 不暴击。翻滚后提高暴击率（Record 02-013）就是把这里临时调高。
@export var crit_chance: float = 0.0
@export var crit_multiplier: float = 2.0
## 【`D-236`】暴击**真的打出去**时回调（游侠被动「暴击后移速 +5%」用）。
## ⚠ 只在 `is_crit` 为真时 `call()`；默认空 `Callable()` ⇒ 不调用 = 零成本。
var crit_notify: Callable = Callable()

## 【背刺（`E61` / `Design/16:159`）】**位置加成**回调，由攻击方注入。
## 入参 = 被命中的 `Hurtbox`，返回倍率（`1.0` = 不加成，匕首背刺 = `2.0`）。
## ⚠ 空回调时行为与从前**逐位相同**（`round(base * 1.0) == base`），杂兵攻击方不用接。
var damage_multiplier_fn: Callable = Callable()

## 【`D-190` 哥布林套装】**这一击的族属**（`&"goblin"` / 空 = 不声明）。
## 受击方按它决定要不要吃"受该族伤害 −X%"（`Hurtbox.family_damage_resist`）。
## ⚠ 敌人攻击方在 `_ready()` 里显式写（`enemy_melee.gd` 的 `AttackHitbox`、Boss 的冲撞判定框）；
##   玩家近战保持空串（空 = 不吃任何族属抗性，零漂移）。
var from_family: StringName = &""

var _active: bool = false
var _already_hit: Array[Area2D] = []

func _ready() -> void:
	monitoring = true
	area_entered.connect(_on_area_entered)

## 进入判定帧
func activate() -> void:
	_active = true
	_already_hit.clear()
	# 补检：处理"目标已经站在判定范围里"的情况
	for area in get_overlapping_areas():
		_try_hit(area)

func deactivate() -> void:
	_active = false
	_already_hit.clear()

func is_active() -> bool:
	return _active

## 【task-23 / `Design/18 §7.2-6`】本判定窗口**已经命中过几个目标**。
##
## 【为什么需要这个读口】"挥空"（零命中）必须按**判定窗口**统计，而窗口结束时的收尾是
## `deactivate()` —— 它**会清空 `_already_hit`** ⇒ 调用方**必须先读再清**。
## ⚠ **不要**绕过这个读口直接摸 `_already_hit`（私有字段；且将来若改成"按目标计数"会静默漂）。
func hit_count() -> int:
	return _already_hit.size()

func _on_area_entered(area: Area2D) -> void:
	_try_hit(area)

func _try_hit(area: Area2D) -> void:
	if not _active:
		return
	if area is not Hurtbox:
		return
	# 同一次判定里每个目标只吃一下（否则多帧判定会打出成倍伤害）
	if _already_hit.has(area):
		return
	_already_hit.append(area)

	# 【`D-227`】暴击率封顶 100%，溢出按 1:1 转暴伤（`Design/01:61-77` E58/E69）⇒ 统一走 `Crit`
	var rate := Crit.effective_rate(crit_chance)
	var is_crit := rate > 0.0 and randf() < rate
	var base_amount := int(round(float(damage) * Crit.multiplier(crit_multiplier, crit_chance))) if is_crit else damage
	# 【背刺（`E61` / `Design/16:159`）】位置加成由攻击方注入（见 `damage_multiplier_fn` 的说明）。
	var mult := 1.0
	if damage_multiplier_fn.is_valid():
		mult = maxf(0.0, float(damage_multiplier_fn.call(area)))
	var amount := int(round(float(base_amount) * mult))
	# `knockback_power` 一起传过去：受击方用它**同时**缩放平面击退与视觉高度上抛
	# （P-01；见 `Health.damaged` 的说明）
	# 【task-62】`damage_kind` 一起传过去 ⇒ 受击方按类型查表（消弹幕 / 减伤）。
	if is_crit and crit_notify.is_valid():
		crit_notify.call()
	(area as Hurtbox).receive_hit(amount, global_position, is_crit, knockback_power, damage_kind,
		from_family)
