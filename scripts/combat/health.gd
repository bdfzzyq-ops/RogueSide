class_name Health
extends Node

## ============================================================================
## 生命值组件
## ============================================================================
##
## 【职责】只管三件事：血量数值、无敌帧、把伤害事件广播出去。
##
## 【不负责】不管伤害从哪来、不管被击退、不管死亡动画。
## 想加"护盾""减伤""吸血"，都通过这个组件暴露的接口做，
## 不要把逻辑写进子弹或玩家脚本里。
##
## 【为什么会有一个"伤害倍率"字段】
## Record 02-013 要求"位移后获得对近战的短暂高额减伤"。最省事的实现是给
## take_damage 加一个参数，但那会改动所有调用方（bullet.gd / hitbox.gd）。
## 改成暴露一个 damage_multiplier 属性后，调用方一行都不用懂减伤这回事。
##
##   1.0 = 正常受伤
##   0.3 = 减伤 70%
##   0.0 = 完全免疫（位移无敌帧就是用这个实现的）
##
## 【与 invincible_time 的区别 —— 不要混用】
##   damage_multiplier  主动免疫，技能/护盾用，语义是"我现在打不动"
##   invincible_time    受击保护，受伤后自动触发，语义是"刚挨打，别再连击我"
## 两者混用会互相干扰：位移中受伤会启动受击无敌，反过来吃掉位移的无敌窗口。

## 【task-40】`current` 改成 **float**：用户要求血量显示**一位小数**，而"回血是连续过程"在 int 上
## 只能一跳一跳（`3 → 4`）⇒ 小数显示才有意义。`maximum` 仍是 int（上限永远是整点）。
signal health_changed(current: float, maximum: int)
## 受击广播。
##
## `knockback_power` 来自**攻击方**（`Hitbox.knockback_power` / `Bullet.knockback_power`
## ← `WeaponData.knockback_power`），受击方用它**同时**缩放：
##   ① 平面击退（`velocity`） ② 视觉高度上抛（`VisualHeight.launch`）
##
## 【为什么两条分量必须走同一个参数】否则会出现"推得很远但没抛起来"
## 这种不自洽的手感 —— 霰弹枪 1.6 的意义就是"打得飞"，两半各用一套系数就散了。
signal damaged(amount: int, source_position: Vector2, is_crit: bool, knockback_power: float)
signal died

@export var max_health: int = 6
## 受击后的无敌时间。玩家用 0.4~0.6，敌人用 0（否则连段/连射打不出伤害）。
@export var invincible_time: float = 0.0

var damage_multiplier: float = 1.0
## 【task-40 / task-45 · 口径写死，别"修"】
## **上限是 int、当前值可以是小数 —— 这是有意设计**（`signal health_changed(current: float, maximum: int)`）：
##   · 上限永远是整点（`raise_max(int)` / 装备加成取整），所以 `max_health: int`；
##   · 当前值要能表示**连续回血**（`minf`/`maxf` 全程 float）⇒ HUD 才能显示 `3.5/6`。
## ⚠ **后人容易把它当成"类型不一致"去修**，而"修"的方向很可能是把这里改回 int ⇒
## **那会一次吃掉**：回血的小数进度、`HealRing` 的连续性、HUD 的一位小数（`task-40` 用户明确要求）。
## ⚠ 反面教训（`D-92`）：本轮有 3 处 bug 全是"**用 int 思维处理 float**"（`_heal_left < 1.0`、
##   `mini()` 静默截断、HUD 用 `%d`）⇒ **新增任何 float 字段，必须扫一遍"最小值/最大值/取整/格式化"四类操作**。
var current_health: float = 0.0
var is_invincible: bool = false

func _ready() -> void:
	current_health = float(max_health)

## 返回 true 表示这次伤害真的生效了（没被无敌/倍率/已死亡吃掉）
##
## `knockback_power` 有默认值 —— 旧调用点（测试、未来的陷阱伤害）不传也照常工作，
## 语义是"标准力度"。
func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO,
		is_crit: bool = false, knockback_power: float = 1.0) -> bool:
	if current_health <= 0 or is_invincible:
		return false

	var final_amount := int(round(float(amount) * damage_multiplier))
	if final_amount <= 0:
		return false

	current_health = maxf(0.0, current_health - float(final_amount))
	health_changed.emit(current_health, max_health)
	damaged.emit(final_amount, source_position, is_crit, knockback_power)

	if current_health <= 0:
		died.emit()
	elif invincible_time > 0.0:
		_start_invincibility()

	return true

func heal(amount: float) -> void:
	if current_health <= 0:
		return
	current_health = minf(float(max_health), current_health + amount)
	health_changed.emit(current_health, max_health)

## 提升上限并同时补满新增的部分（Record C11：两种恢复都要有）
func raise_max(amount: int) -> void:
	max_health += amount
	current_health = minf(float(max_health), current_health + amount)
	health_changed.emit(current_health, max_health)

## 一局开始 / 新房间时复位
func reset() -> void:
	current_health = float(max_health)
	is_invincible = false
	damage_multiplier = 1.0
	health_changed.emit(current_health, max_health)

func is_alive() -> bool:
	return current_health > 0

## 血量比例，给 HUD 画血条用
func ratio() -> float:
	return float(current_health) / float(maxi(max_health, 1))

func _start_invincibility() -> void:
	is_invincible = true
	await get_tree().create_timer(invincible_time).timeout
	is_invincible = false
