class_name WeaponHolder
extends Node

## ============================================================================
## 武器槽与开火组件
## ============================================================================
##
## 【职责】只管四件事：
##   1. 两个武器槽（Record 02-001）
##   2. 什么时候能开火（冷却）
##   3. 开火时把子弹交给 BulletSpawner
##   4. 近战挥砍的时间线（前摇 → 判定帧 → 后摇）
##
## 【不负责】不管移动、不管瞄准、不管状态机、不管动画。
## 那些都在 PlayerController 里。判定框的开关也由玩家控制，
## 本组件只回答"现在是不是判定帧"。
##
## 【为什么近战时序放在这里而不是玩家脚本里】
## 因为"能不能打"是武器的事。以后加"蓄力斩""三连突刺"，
## 全都改这个文件，玩家脚本一行不动。
##
## 【装配方式】挂在玩家场景下，bullet_scene 在检查器里指定。

## shake = 镜头震动强度；recoil = 后坐力向量（玩家自己决定要不要施加到速度上）
signal fired(shake: float, recoil: Vector2)
signal weapon_changed
signal swing_started(weapon: WeaponData)
## 【task-23 / `Design/21 §1.4`】**首发抬手（真前摇）开始** —— 只在"从停火转入开火"时发一次。
## 玩家订阅它，把开火动画**在按下扳机那一刻**起播（改前是出膛后才起播 ⇒ 前面没有任何窗口）。
signal windup_started(weapon: WeaponData)
## 【H1 / task-22】换弹生命周期。HUD（进度条 / "换弹中"提示）与玩家（速度不变但不可切枪·冲刺）
## 都订阅这三个，而不是各自去轮询内部计时。
signal reload_started(reload_time: float)
signal reload_finished
signal ammo_changed(current: int, capacity: int)

@export var slot_count: int = 2
## 枪口离角色中心多远。子弹从身体边缘出射，否则会从身体中心穿出去。
## 角色 48px（半径 24），所以 30 刚好在体外一点。
@export var muzzle_offset: float = 30.0
@export var bullet_scene: PackedScene

## 两个槽位。用 null 表示空槽 —— 必须是显式状态，不能用"数组长度 0"表达（02-010）
var weapons: Array[WeaponData] = []
var current_slot: int = 0
var character: CharacterData = null
## 子弹挂到哪个节点下。留空会自动按分组查找，见 _resolve_container()
var bullet_container: Node2D = null

var _cooldown: float = 0.0
## 【装备接线】远程伤害倍率（`1.0` = 无加成）。由 `player.gd::_apply_loadout_stats()` 从
## `Loadout.ranged_damage_mult` 折算写进来（+X% ⇒ `1 + X/100`），在 `_fire_gun()` 里
## 作为 `BulletSpawner` 的 `damage_mult` 落在**每一发**上。
## ⛔ 不要拿它去乘 `WeaponData.damage`（共享资源，会污染所有同名武器）。
var ranged_damage_mult: float = 1.0
## 【`D-190` 哥布林套装】「对哥布林伤害 +X%」⇒ `1 + X/100`（5 件套 = 1.10；默认为 1.0）。
## 由 `player.gd::_apply_loadout_stats()` 写入；**不改 `WeaponData.damage`**（那是共享资源）。
## 消费点 = 命中那一刻的回调（见下面的 `damage_multiplier_for()`）⇒ 换装/飞行途中变化都读当前值。
var damage_vs_goblin_mult: float = 1.0
## 【`D-196` 局内升级】三选一里"武器强化"的落值（`1.0` = 无加成）。
## 由 `player.gd::reset_run_bonuses()` / 每次选完选项后写；⛔ 同样**不改 `WeaponData.damage`**。
## 消费点 = `damage_multiplier_for()`（命中那一刻）⇒ 远程/近战**同一条**倍率通路。
var run_damage_mult: float = 1.0
## 射速倍率（`1.0` = 原速）。冷却 = `fire_interval / fire_rate_mult`。
var fire_rate_mult: float = 1.0
## 【`D-215` 枯萎】外部攻速惩罚（`1.0` = 原速，`0.5` = 每轮冷却翻倍）。
## ⚠ 与 `fire_rate_mult` **分开存**：后者是局内三选一的成长，两个同乘、各记各的账。
var external_rate_mult: float = 1.0
## 【`D-236`】游侠主动「聚精会神」：远程模式（射速 / 换弹）与近战模式（攻速惩罚）分开存。
## 每帧由 `player._apply_loadout_stats()` 覆写 ⇒ 技能一结束下一帧自动回 1.0。
var focus_fire_mult: float = 1.0
var focus_reload_mult: float = 1.0
var focus_melee_rate_mult: float = 1.0
## 【`D-236`】暴击落地回调：逐发传给子弹（游侠被动「暴击后移速 +5%」）。
var crit_notify: Callable = Callable()
## 换弹速度倍率（`1.0` = 原速）。换弹时长 = `reload_time / reload_speed_mult`。
var reload_speed_mult: float = 1.0
## 【`D-206`】额外暴击率（小数，**加到每一发子弹上**）。
## 为什么放在这里：`WeaponData` 是**全工程共享**的只读资源，往它上面写 `crit_chance` 会污染所有同型武器
## （`D-196` 当初正是因为这个没接远程暴击）。⇒ 加成放在 holder 上、出膛那一刻逐发带走。
var extra_crit_chance: float = 0.0

## 【`D-233`】**装备**侧的三个倍率 + 暴击倍率增量（每帧由 `player._apply_loadout_stats()` 覆盖）。
## ⚠ 与上面的 `fire_rate_mult`（局内三选一）/ `reload_speed_mult`（局内三选一）**分开存**：
##   两条来源不同（装备 vs 局内升级），合到一个字段后就没法分别断言、也没法分别归零。
## ⚠ 缺省 1.0 / 0.0 ⇒ 没穿装备时与改动前逐位相同。
var gear_damage_mult: float = 1.0
## 【`D-237`】武士被动二档：受伤后短时间内的**输出**倍率（1.75 = +75%）。
var rage_damage_mult: float = 1.0
## 【`D-245`】武器特效倍率回调（秘术能量）：由 `PlayerController._apply_loadout_stats()` 每帧写。
## 空 Callable = 没有特效（默认）。
var hit_multiplier_fn: Callable = Callable()

## 【`D-259`】装备「精准」百分比（0.0 = 无）：与设置里的精准相加后作用于散布。
var gear_accuracy_percent: float = 0.0
## 【`D-248`】开火代价回调：`(cost: int) -> bool`——“够不够 + 扣不扣”一次做完。
## 由 `PlayerController._apply_loadout_stats()` 每帧写；空 Callable = 不扣代价（恶意用法会变免费，但没人会这么接）。
var attack_cost_cb: Callable = Callable()
var gear_rate_mult: float = 1.0
## 【`D-235`】角色特质：近战攻速倍率（法师 0.25 = -75%）。⛔ 只对 `type_tag == "melee"` 生效。
var trait_melee_rate_mult: float = 1.0
## 【`D-235`】法力强化倍率（非法术远程武器 + 有蓝时 >1）。
var mana_fire_mult: float = 1.0
var mana_reload_mult: float = 1.0
var gear_reload_mult: float = 1.0
var extra_crit_mult: float = 0.0
var _swing_weapon: WeaponData = null
var _swing_time: float = 0.0

## ============================================================
## 【task-23 / `Design/21 §1.4`】远程"首发抬手"（真前摇，用户 2026-10-10 选 B 档）
## ============================================================
## 语义（五步，一行都不许改成串行）：
##   1. 按下 + 冷却就绪 + 有弹 ⇒ 若**本串首发**：起播开火动画 + **从这一刻起算冷却（与抬手并行）**；
##   2. 记 `_shot_at = 现在 + attack_startup`（默认 0.10 s）；
##   3. **到 `_shot_at` 才生成弹体**（此前一帧都不许生成）；
##   4. **按住时后续各发不再走抬手**（冷却就绪直接进下一发）；
##   5. **松开再按 ⇒ 重新抬手**。
##
## ⚠ `_shot_at` 用**绝对时刻**（`_clock + attack_startup`），**不是每帧累减的倒计时** ——
##   掉帧只会让这一发晚一帧，不会把抬手拉长（`D-108`④a 的时序纪律）。
## ⚠ `fire_interval` **一个都没动**（`D-49` 的唯一射速闸门不动）⇒ 持续 DPS 不变。
var _shot_at: float = -1.0
## 待发那一发用的武器。中途换枪 / 换弹 ⇒ 这一发作废（不生成弹体、不扣弹）。
var _shot_weapon: WeaponData = null
## 上一帧是否在开火（判"停火 → 开火"）⇒ **只有这一跳走抬手**；松开扳机立刻置 false。
var _was_firing: bool = false
## 单调时钟（秒）。只由 `tick()` 推进 ⇒ 与 `_cooldown` 走同一条时间轴。
var _clock: float = 0.0
## 已经走过几次抬手（测试 / 日志用）。**按住不重复抬手** ⇒ 一串持续开火只 +1。
var _windup_count: int = 0
## 最近这一发是不是"走抬手"打出去的（`player.gd` 用它决定开火动画要不要跳过抬手段）。
var _last_shot_had_windup: bool = false

## ============================================================
## 【`Design/16:106 / 160`、`D-184`】蓄力（弓）
## ============================================================
## 语义（与"首发抬手"是**两条互斥的时间线**，蓄力武器**不走抬手**）：
##   1. 按下 + 冷却就绪 ⇒ 开始蓄力（`charge_started`）；
##   2. 按住期间 `_charge_elapsed` 单调累加、**封顶 `charge_time`**（不会"过蓄"衰减）；
##   3. **松开 ⇒ 出箭**：伤害 = `damage_for_charge(比例)`，线性从 `damage` 到 `charge_max_damage`；
##   4. 冷却 = `max(fire_interval - charge_time, 0)` ⇒ 蓄满一次的总周期 ≈ `fire_interval`（弓 0.70）；
##   5. ⚠ **可以边走边蓄**（弓不做 `requires_stationary`）；换枪 / 换弹 / 死亡 ⇒ `_cancel_charge()`。
var _charging: bool = false
var _charge_weapon: WeaponData = null
var _charge_elapsed: float = 0.0
## 蓄力开始 / 出箭（HUD 与音效可订阅；`ratio` = 本次实际蓄力比例 0..1）
signal charge_started(weapon: WeaponData)
signal charge_released(weapon: WeaponData, ratio: float)

## ============================================================
## 【H1 / task-22】弹匣运行时状态（`Design/01` 01-002-A / `D-49`）
## ============================================================
## ⚠ **`current_ammo` 必须挂在这里，绝不能放进 `WeaponData`** ——
## `WeaponData` 是 `Resource`，同一个实例可能被两把枪（甚至两个角色）共享，
## 把"还剩几发"写进去会**串弹**（规格 §A9 点名的坑）。
##
## 与 `weapons[0..1]` **一一对应、同长**；切枪时两把枪**各自保留自己的弹匣**（不共享、不清空）。
## `magazine_size == 0`（近战）时这里恒为 0，语义是"无限"（`uses_magazine()` 判 false）。
var current_ammo: Array[int] = []
## 是否正在换弹。
var is_reloading: bool = false
## 本次换弹已用时（秒），给 HUD 进度条用。
var reload_elapsed: float = 0.0

func _ready() -> void:
	_ensure_slots()

# ============================================================ 装配
## 一局开始时调用：按角色的初始武器装配槽位（Record 02-010）
func setup(p_character: CharacterData) -> void:
	character = p_character
	_ensure_slots()
	for i in weapons.size():
		weapons[i] = null
	current_slot = 0
	if character != null:
		weapons[0] = WeaponLibrary.create(character.base_weapon_id)
	# 【H1】换角色 / 开局：弹匣**全部装满**（规格 §A12-1「初始弹匣 = 满」）
	_refill_all()
	# 【`D-327`】"接下来 N 枪"这类临时状态属于**上一局**：换角色 / 新开局必须清零
	#（实测踩坑：g10 的三连发用例没清 ⇒ 漏进 g24 的木制法杖用例，正常三发只出 1 发）
	burst_shots = 0
	_clear_burst()
	weapon_changed.emit()

func _ensure_slots() -> void:
	while weapons.size() < slot_count:
		weapons.append(null)
	while weapons.size() > slot_count:
		weapons.pop_back()
	# `current_ammo` 与 `weapons` **必须等长**（一一对应）；新槽是空槽 ⇒ 记 0
	while current_ammo.size() < weapons.size():
		current_ammo.append(0)
	while current_ammo.size() > weapons.size():
		current_ammo.pop_back()

func equip(slot: int, weapon: WeaponData) -> void:
	_ensure_slots()
	if slot < 0 or slot >= weapons.size():
		return
	_abort_windup()
	_clear_burst()          # 【`D-327`】连发队列不许跨枪继续吐
	weapons[slot] = weapon
	# 【H1】拾取到手就是**满匣**（规格 §A12-1）；空槽记 0
	current_ammo[slot] = weapon.magazine_size if weapon != null else 0
	weapon_changed.emit()

## 第一个空槽的下标；全满时返回 -1。
##
## 【C26 用途】地面拾取（F）优先塞空槽，两把都满时才替换当前槽 ——
## 拾取规则本身还没被设计定案（`BOARD.md` C8 / P4 地面拾取），
## 所以这条规则写在**调用方**（`game.gd::pick_up`），本组件只提供查询。
func first_empty_slot() -> int:
	_ensure_slots()
	for i in weapons.size():
		if weapons[i] == null:
			return i
	return -1

## 明确切到某个槽（越界 / 空槽 / 角色不可用都拒绝）。
## 与 `try_swap()`（在两个槽之间轮换）不同：拾取后要"立刻拿在手上"，
## 这时目标槽是已知的，而不是"另一个槽"。
func select(slot: int) -> bool:
	_ensure_slots()
	if slot < 0 or slot >= weapons.size():
		return false
	if weapons[slot] == null:
		return false
	if character != null and not character.can_use(weapons[slot]):
		return false
	# 【task-23 / `Design/21 §1.4`】换槽 ⇒ 作废待出膛的那一发（否则新枪会被上一把的截止时刻堵住）
	_abort_windup()
	_clear_burst()          # 【`D-327`】上一把的连发队列不许跨枪继续吐
	current_slot = slot
	weapon_changed.emit()
	return true

# ============================================================ 查询
func current_weapon() -> WeaponData:
	if current_slot < 0 or current_slot >= weapons.size():
		return null
	return weapons[current_slot]

## 是否正在挥砍（近战）
func is_swinging() -> bool:
	return _swing_weapon != null

## 现在是不是判定帧。玩家用它决定要不要开判定框。
func active_frame() -> bool:
	if _swing_weapon == null:
		return false
	var w := _swing_weapon
	return _swing_time >= w.attack_startup and _swing_time < w.attack_startup + w.attack_active

## 挥砍进度 0~1，给动画/刀光淡出用
func swing_progress() -> float:
	if _swing_weapon == null:
		return 0.0
	return clampf(_swing_time / maxf(_swing_weapon.total_attack_time(), 0.001), 0.0, 1.0)

func swing_weapon() -> WeaponData:
	return _swing_weapon

## 切槽。角色特质不允许的武器不能切过去（02-017）。
##
## 【H1 / task-22 §A11】**切枪 = 中断换弹**（进度清零）：换枪是"主动放弃这次换弹"；
## **被换下的那把枪保留它自己的弹匣余量**（弹匣按槽存，见 `current_ammo`）。
func try_swap() -> bool:
	_ensure_slots()
	if weapons.size() < 2:
		return false
	var other := 1 - current_slot
	if weapons[other] == null:
		return false
	if character != null and not character.can_use(weapons[other]):
		return false
	# 只有"真的换成功了"才中断 —— 目标槽是空的/不可用时什么都没发生，不该白丢一次换弹
	cancel_reload()
	_abort_windup()
	_clear_burst()          # 【`D-327`】换枪 ⇒ 连发队列作废（不补发）
	current_slot = other
	weapon_changed.emit()
	return true

# ============================================================ 每帧驱动
## 玩家每帧调用一次。传入这一帧的输入状态，组件自己决定要不要开火 / 换弹。
##
## 【H1 结构说明：两条正交闸门】
##   ① `_cooldown <= 0`（= `fire_interval`，**唯一射速闸门**，没有动过）；
##   ② `current_ammo >= ammo_per_shot`（弹药闸门，`magazine_size == 0` 时恒为真）。
## ⚠ 弹药闸门**刻意排在 `_cooldown` 之前**：空仓时按下扳机要**立刻**开始换弹，
## 而不是等这一发的冷却走完（否则打空的最后一发之后要罚站 0.62s 才看到"换弹中"）。
func tick(delta: float, origin: Vector2, aim_dir: Vector2, fire_just: bool, fire_held: bool) -> void:
	_clock += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	# 【`D-327`】连发队列独立于射速闸门：扣过 1 发弹之后，剩下几颗按 `BURST_INTERVAL` 继续吐
	_advance_burst(delta)
	_advance_swing(delta)
	_advance_reload(delta)
	# 【`D-323`】弹匣打空 ⇒ **自动开始换弹**（用户 2026-10-25：不必先按一下左键）
	# ⛔ 只在"打空"时自动；没打空不自动（手动 R 换弹的口径不变），近战/激光 `uses_magazine() == false` 不受影响。
	if not is_reloading:
		var aw := current_weapon()
		if aw != null and aw.uses_magazine() and current_ammo_of_current() < maxi(1, aw.ammo_per_shot):
			_start_reload()

	# 【H1 §A10-5】换弹期间**扳机被忽略**（不缓存、不排队 —— "攻击输入缓冲"是 01-003 的独立待定项）
	if is_reloading:
		return
	if is_swinging():
		return          # 挥砍期间不接新指令

	var w := current_weapon()
	if w == null:
		return

	# ── 【`D-313`】锥形喷雾（祭祀法杖）：不生成弹体，面前扇形持续结算 ──
	#  ⚠ 必须排在 `_shot_at` / 蓄力之前：它整条线都不走那一套
	if w.cone_spray:
		_was_firing = fire_held
		_tick_mist(delta, w, origin, aim_dir, fire_held if w.automatic else fire_just)
		return
	if _mist != null and is_instance_valid(_mist):
		_mist.queue_free()
		_mist = null

	if w.is_melee():
		_was_firing = false
		if _cooldown > 0.0:
			return
		if fire_just:
			_begin_swing(w)
		return

	# ── 【`Design/16:106`】蓄力武器（弓）：按住蓄力、松开出箭 ──
	# ⚠ 必须排在下面的"首发抬手 / 到点出膛"之前：蓄力武器**不走 `_shot_at` 那条线**，
	#   否则按下的当帧会被当成普通枪去起抬手（0.05s 后就自己射出去了，蓄力形同不存在）。
	if w.is_charged():
		_tick_charge(delta, w, origin, aim_dir, fire_just, fire_held)
		return

	# ── 【`Design/21 §1.4` 第 3 行】到 `_shot_at` 才生成弹体（**此前一帧都不许生成**）──
	# ⚠ 这一条**必须排在输入判定之前**：按下那一刻已经承诺了这一发 ⇒ 中途松手也要把它打出去
	#   （真前摇不是"松手即取消"；而且单发武器松手后 `fire_just` 再也不为真，
	#    放到后面就**永远**出不了膛 —— 实测最容易写成这样）。
	if _shot_at >= 0.0 and _clock >= _shot_at:
		_release_pending_shot(origin, aim_dir)

	var want := fire_held if w.automatic else fire_just
	if not want:
		# 【第 5 行末】松开扳机 ⇒ 清"上次在开火"⇒ 下次按下**重新走抬手**。
		_was_firing = false
		return

	# 【H1 §A10-1】空仓时按下扳机：**不能开火 ⇒ 自动开始换弹**（HUD 会提示「换弹中」）
	if not can_fire_ammo():
		_abort_windup()
		_start_reload()
		return

	if _cooldown > 0.0:
		return
	if _shot_at >= 0.0:
		return                  # 已有一发在待出膛 ⇒ 不重复提交（它到点会自己出去）
	# 【第 4 行】按住中后续各发：**不再走抬手**，直接出膛（冷却就绪即进下一发）。
	if _was_firing:
		_last_shot_had_windup = false
		_fire_gun(w, origin, aim_dir, true)
		return
	_begin_windup(w)

# ============================================================ 首发抬手（`Design/21 §1.4`）
## 起一次首发抬手：起播动画 + **从这一刻起算冷却** + 记下出膛的绝对时刻。
func _begin_windup(w: WeaponData) -> void:
	_shot_weapon = w
	_shot_at = _clock + maxf(w.attack_startup, 0.0)
	_windup_count += 1
	# 【`§1.4` 第 3 行】冷却**从按下起算、与抬手并行**（不是"出膛后重算"）⇒
	# 只要 `fire_interval ≥ attack_startup`，**点射周期仍 = `fire_interval`**（持续 DPS 不变）。
	_cooldown = _cooldown_for(w)
	_was_firing = true
	windup_started.emit(w)

# ============================================================ 蓄力（弓，`Design/16:106`）
## 【`D-287`】蓄力不足这个比例 ⇒ 松手放空（不出箭）。一半 = 轻射与满蓄的中点。
const MIN_CHARGE_RATIO: float = 0.5

## 蓄力武器每帧的唯一入口。返回前**不会**再走普通枪的"首发抬手/到点出膛"分支。
func _tick_charge(delta: float, w: WeaponData, origin: Vector2, aim_dir: Vector2,
		fire_just: bool, fire_held: bool) -> void:
	_was_firing = fire_held
	if not _charging:
		# 只认"按下"这一跳；冷却没好 / 没箭时按下什么也不发生（不排队、不缓存）
		# 【`D-254`】用户 2026-10-24：「弓的开始蓄力指令应当可以在射击后摇时输入，不然会很卡手」
		# ⇒ 冷却里也允许**开始**蓄力（不再排队丢弃输入）；放箭本身仍受冷却约束，
		#   循环不会变快：松开时 `_cooldown = fire_interval - charge_time`，与旧口径逐位一致。
		if fire_just and can_fire_ammo():
			_charging = true
			_charge_weapon = w
			_charge_elapsed = 0.0
			windup_started.emit(w)      # 借这条既有信号起播"举弓"动画（与枪的抬手同义）
			charge_started.emit(w)
		return

	if _charge_weapon != w:
		_cancel_charge()                # 蓄力途中换枪 ⇒ 这一箭作废（不生成、不扣弹）
		return

	_charge_elapsed = minf(_charge_elapsed + delta, maxf(w.charge_time, 0.0001))
	if fire_held:
		return                          # 按住：继续蓄（封顶后保持满蓄力，不自动放箭）

	# ── 松开 ⇒ 出箭（蓄力不足一半则**放空**） ──
	# 【`D-287`】用户 2026-10-24：「弓能快速连点的 bug 还没有修复，改为蓄力时间不足一半的时候无法发射」
	# 改前：点一下就松 ⇒ 蓄力 5% 也照样出箭（3 点）⇒ 连点比蓄满 DPS 更高，弓变成"点射手枪"。
	# 改后：`ratio < MIN_CHARGE_RATIO` ⇒ 这一箭作废、不出箭、不扣弹、不计冷却（可以立刻重拉）。
	var ratio := charge_ratio()
	if ratio < MIN_CHARGE_RATIO:
		_charging = false
		_charge_weapon = null
		_charge_elapsed = 0.0
		_cooldown = 0.0
		return
	var charged_damage := w.damage_for_charge(ratio)
	_charging = false
	_charge_weapon = null
	_charge_elapsed = 0.0
	# 冷却 = 总周期 - 蓄力时长（弓：0.70 - 0.65 = 0.05）⇒ 蓄满的循环 ≈ `fire_interval`
	_cooldown = maxf(w.fire_interval - maxf(w.charge_time, 0.0), 0.0) \
		/ maxf(fire_rate_mult * external_rate_mult * gear_rate_mult, 0.01)
	_last_shot_had_windup = false
	_fire_gun(w, origin, aim_dir, false, charged_damage)
	charge_released.emit(w, ratio)

## 现在是否正在蓄力（HUD / 测试读口）
func is_charging() -> bool:
	return _charging

## 蓄力进度 0..1（没有蓄力 ⇒ 0）。HUD 用它画条。
func charge_ratio() -> float:
	if not _charging or _charge_weapon == null or _charge_weapon.charge_time <= 0.0:
		return 0.0
	return clampf(_charge_elapsed / _charge_weapon.charge_time, 0.0, 1.0)

## 取消蓄力（换枪 / 换弹 / 死亡 / 复位）。不生成弹体、不扣弹。
func _cancel_charge() -> void:
	_charging = false
	_charge_weapon = null
	_charge_elapsed = 0.0

## 到点出膛。返回是否真的生成了弹体。
func _release_pending_shot(origin: Vector2, aim_dir: Vector2) -> bool:
	var pending := _shot_weapon
	_shot_at = -1.0
	_shot_weapon = null
	var w := current_weapon()
	if pending == null or w != pending:
		return false            # 中途换枪/换槽 ⇒ 这一发作废（不生成、不扣弹）
	if not can_fire_ammo():
		return false            # 弹药被别处改掉 ⇒ 作废（宁可少一发，不许凭空生成）
	_last_shot_had_windup = true
	# ⚠ **只有"这一串还会继续打"时才在出膛时重新起算冷却**（判据 = `_was_firing`，即按下到出膛
	#   期间扳机一直没松）：
	#   · **按住连发**（`_was_firing` 真）⇒ 重新起算 ⇒ 后续各发按 `fire_interval` 接上、**不会同帧双发**；
	#   · **松手点射**（`_was_firing` 假）⇒ **不重算**（冷却已在按下那一刻起算）⇒ 点射周期 =
	#     `max(fire_interval, attack_startup)`（`§1.4` 的 ⑪：`pistol` 仍 0.20、`smg` 被拉到 0.10）。
	#   ⛔ 无条件重算的话：`smg` 松开点射的周期会变成 `0.10 + 0.075`（实测口径：会红）。
	_fire_gun(w, origin, aim_dir, w.automatic and _was_firing)
	return true

## 作废待出膛的那一发 + 清"上次在开火"（换枪 / 换弹 / 复位 / 空仓）。
func _abort_windup() -> void:
	_shot_at = -1.0
	_shot_weapon = null
	_was_firing = false
	# 【`D-184`】蓄力与"首发抬手"是两条时间线，但**取消语义共用**（换枪/换弹/复位/空仓都要断掉）
	_cancel_charge()

## 现在是不是"已经抬手、还没出膛"（测试 / 日志用）
func is_winding_up() -> bool:
	return _shot_at >= 0.0

## 已经走过几次抬手。**按住不重复抬手** ⇒ 一串持续开火只有 1。
func windup_count() -> int:
	return _windup_count

## 距离这一发出膛还有多久（秒；没有待发 ⇒ -1）
func time_until_shot() -> float:
	return maxf(_shot_at - _clock, 0.0) if _shot_at >= 0.0 else -1.0

## 最近这一发是不是走抬手打出去的（开火动画据此决定要不要跳过抬手段）
func last_shot_had_windup() -> bool:
	return _last_shot_had_windup

## 中止当前挥砍（位移、死亡时调用）
func abort_swing() -> void:
	_swing_weapon = null
	_swing_time = 0.0

## 一局开始 / 重开 / **进下一间房**时复位。
##
## 【H1 §A11 第 5 行】进下一间 = **中断换弹 + 弹匣免费装满**：房间切换是清场后的补给点，
## 让玩家在门口罚站换弹与"无限储量"的初衷相悖（设计选择，非技术约束）。
func reset() -> void:
	_cooldown = 0.0
	_clock = 0.0
	_windup_count = 0
	_abort_windup()
	_clear_burst()
	burst_shots = 0
	abort_swing()
	cancel_reload()
	_refill_all()

# ============================================================ H1 弹匣与换弹
## 某个槽当前还剩几发（越界返回 0；`magazine_size == 0` 的槽恒为 0）
func ammo_at(slot: int) -> int:
	if slot < 0 or slot >= current_ammo.size():
		return 0
	return current_ammo[slot]

func current_ammo_of_current() -> int:
	return ammo_at(current_slot)

## 当前武器是不是"走弹匣流程"的（`magazine_size > 0`）。近战 / 激光 = false。
func uses_magazine_now() -> bool:
	var w := current_weapon()
	return w != null and w.uses_magazine()

## 当前武器的弹匣容量（近战 = 0）
func magazine_size_of_current() -> int:
	var w := current_weapon()
	return w.magazine_size if w != null else 0

## 弹匣已满？（近战 / 空手恒 false —— "满"对它们没有意义）
func ammo_full() -> bool:
	var w := current_weapon()
	if w == null or not w.uses_magazine():
		return false
	return current_ammo_of_current() >= w.magazine_size

## 【第二条闸门】现在**有足够的弹**开一枪吗。`magazine_size == 0` ⇒ 无限 ⇒ 恒真。
func can_fire_ammo() -> bool:
	var w := current_weapon()
	if w == null:
		return false
	if not w.uses_magazine():
		return true
	return current_ammo_of_current() >= maxi(1, w.ammo_per_shot)

## 换弹进度 0~1（没在换弹 = 0），给 HUD 的进度条用。
func reload_progress() -> float:
	if not is_reloading:
		return 0.0
	var w := current_weapon()
	if w == null or w.reload_time <= 0.0:
		return 0.0
	return clampf(reload_elapsed / effective_reload_time(w), 0.0, 1.0)

## 手动 / 自动换弹的**统一入口**（`reload` 键 与 空仓自动 都走这里）。
## 返回是否真的开始换弹 —— 近战（`magazine_size == 0`）、正在换弹、**弹匣已满**都返回 false
##（规格 §A10-4：满匣时按键无反应）。
func try_reload() -> bool:
	var w := current_weapon()
	if w == null or not w.uses_magazine():
		return false
	if is_reloading:
		return false
	_ensure_slots()
	if current_ammo_of_current() >= w.magazine_size:
		return false
	_start_reload()
	return true

## 中断换弹（**切枪 / 死亡 / 重开**）。**进度清零** ——
## ⚠ 【D-52 / 2026-10-09 用户裁决】**冲刺不再走这里**（原 E21"闪避可以打断换弹"已作废）：
## 用户原话「**冲刺时应当也可以换弹**」⇒ `player.gd::_tick_dash()` 会改用 `tick_reload()`
## 继续推进换弹计时。E21 的另一半「**受伤不打断换弹**」仍然有效（本来就不经过这里）。
## 【留钩子】`WeaponData.reload_keeps_progress` 本版一律 `false`（中断即从头）；
## 将来做"战术换弹"时，在这里改成"按字段决定是否保留 `reload_elapsed`"，不需要新结构。
func cancel_reload() -> void:
	if not is_reloading:
		return
	is_reloading = false
	reload_elapsed = 0.0

## 【D-52】只推进换弹计时（不碰 `_cooldown` / 挥砍时间线 / 开火闸门）。
##
## 【为什么需要这个"半 tick"而不是直接调 `tick()`】冲刺态下 `player.gd::_tick_dash()`
## 本来**完全不调** `weapons.tick()` ⇒ 换弹计时会冻结（task-22 报过的那条边界）。
## D-52 要求"冲刺时也可以换弹" ⇒ 至少要让换弹在冲刺期间走完；
## 但**整个 `tick()` 会顺带推进 `_cooldown` 与挥砍时间线** —— 那会顺手改掉
## "冲刺时武器冷却冻结"的既有手感，**不属于 D-52 的范围** ⇒ 只推进换弹，改动面最小。
func tick_reload(delta: float) -> void:
	_advance_reload(delta)

# ============================================================ 内部
## 【`D-196`】这一发之间的冷却（射速强化 = 只缩间隔，不改 `fire_interval` 本身）。
## 射速闸门还剩多少秒（只读；测试与 HUD 用）。【`D-254`】加来断言"后摇里也能起蓄力"。
func cooldown_left() -> float:
	return maxf(0.0, _cooldown)

func _cooldown_for(w: WeaponData) -> float:
	## 【`D-235`】近战攻速惩罚（角色特质）只乘近战；法力强化倍率对远程生效。
	var trait_mult := trait_melee_rate_mult if w != null and w.type_tag == "melee" else 1.0
	var mana_mult := mana_fire_mult if w != null and w.type_tag != "magic" else 1.0
	# 【`D-236`】聚精会神：远程只吃射速加成，近战只吃攻速惩罚 —— 两档互斥（按技能释放时的手持武器定）
	var focus_mult := 1.0
	if w != null:
		focus_mult = focus_melee_rate_mult if w.type_tag == "melee" else focus_fire_mult
	return w.fire_interval / maxf(fire_rate_mult * external_rate_mult * gear_rate_mult * trait_mult * mana_mult * focus_mult * skill_rate_mult, 0.01)

## 【`D-196`】有效换弹时长（换弹速度强化 = 只缩时长，不改 `reload_time` 本身）。
func effective_reload_time(w: WeaponData) -> float:
	## 【`D-235`】法力强化只加在**非法术**武器上（法术武器不吃法力的"强化"）。
	var mana_mult := mana_reload_mult if w != null and w.type_tag != "magic" else 1.0
	# 【`D-236`】聚精会神（远程档）：换弹 +10%；近战档不给换弹加成
	var focus_mult := focus_reload_mult if w != null and w.type_tag != "melee" else 1.0
	return w.reload_time / maxf(reload_speed_mult * gear_reload_mult * mana_mult * focus_mult, 0.01)

func _start_reload() -> void:
	var w := current_weapon()
	if w == null or not w.uses_magazine() or is_reloading:
		return
	# 【task-23 / `Design/21 §1.4`】换弹 ⇒ 作废待出膛的那一发（"换弹中不能开火"同一条口径）
	_abort_windup()
	if effective_reload_time(w) <= 0.0:
		# 配置错误（`validate_ammo_config()` 会在加载时报过）；这里**直接装满**，
		# 免得玩家卡在"永远换不完"的状态里
		is_reloading = true
		_finish_reload()
		return
	is_reloading = true
	reload_elapsed = 0.0
	# 【task-23 / `Design/18 §2` #5】换弹开始音（`reload`）。⚠ 只响**开始**（不在结束时再响一次，
	# 否则一次换弹两声音效 ⇒ 违反 `§5②`"不重复触发"）。
	Sfx.play(&"reload")
	reload_started.emit(effective_reload_time(w))

func _advance_reload(delta: float) -> void:
	if not is_reloading:
		return
	var w := current_weapon()
	if w == null or not w.uses_magazine():
		cancel_reload()          # 武器已经被换掉（理论上 `try_swap` 会先 cancel，这里是兜底）
		return
	reload_elapsed += delta
	if reload_elapsed >= effective_reload_time(w):
		_finish_reload()

func _finish_reload() -> void:
	is_reloading = false
	reload_elapsed = 0.0
	var w := current_weapon()
	if w != null and w.uses_magazine():
		_ensure_slots()
		current_ammo[current_slot] = w.magazine_size
		ammo_changed.emit(current_ammo[current_slot], w.magazine_size)
	reload_finished.emit()
	# ⚠ **刻意不动 `_cooldown`**（规格 §A8）：换弹结束"立刻能射"，但射速上限仍由
	# `fire_interval` 管 —— 换弹不该成为缩短射击间隔的手段。

## 把所有槽的弹匣装满（开局 / 换角色 / 进下一间 / 重开）
func _refill_all() -> void:
	_ensure_slots()
	for i in weapons.size():
		var w := weapons[i]
		current_ammo[i] = w.magazine_size if w != null else 0
	ammo_changed.emit(current_ammo_of_current(), magazine_size_of_current())
## 【task-43 / P3】下一次挥砍要不要用**次要模式**（由 `player.gd` 在读输入时设置）
var next_swing_secondary: bool = false
## 当前这一刀是不是次要模式（测试/日志用）
var _swing_is_secondary: bool = false

func swing_is_secondary() -> bool:
	return _swing_is_secondary

func _begin_swing(w: WeaponData) -> void:
	# 【task-43 / P3】次要键按下 且 这把武器有次要模式 ⇒ 换成"次要副本"
	#（副本把 6 个关键字段换成挥劈那组 ⇒ 时间线/判定/刀光自动全部跟着走）
	if next_swing_secondary and w.has_secondary():
		w = w.secondary_variant()
		_swing_is_secondary = true
	else:
		_swing_is_secondary = false
	_swing_weapon = w
	_swing_time = 0.0
	_cooldown = _cooldown_for(w)
	# 【task-23 / `Design/18 §2` #9】近战挥砍起手音。
	# 【`D-332`】每把近战武器用自己的 key（`WeaponData.melee_sfx`，默认 `melee`）。
	# ⚠ **与 `fire` 分开**：挥砍走 `melee_sfx`、枪械走 `fire_sfx`（`Design/18 §4` 的 key 契约）。
	# ⚠ 纯行为不变、纯表现：只调 `Sfx`，不参与任何时间线/判定。
	Sfx.play(w.melee_sfx if not w.melee_sfx.is_empty() else &"melee")
	swing_started.emit(w)

func _advance_swing(delta: float) -> void:
	if _swing_weapon == null:
		return
	_swing_time += delta
	if _swing_time >= _swing_weapon.total_attack_time():
		_swing_weapon = null
		_swing_time = 0.0

## 【task-23 / `Design/21 §1.4`】`arm_cooldown`：这一发出膛后要不要**重新起算冷却**。
##   · `true`（默认，也是唯一给"按住连发的后续各发"用的值）= 出膛时起算下一发的间隔；
##   · `false` = **首发抬手那一发**：它的冷却**在按下那一刻就已经起算**（与抬手并行），
##     这里再算一次会把点射周期从 `fire_interval` 拉成 `fire_interval + startup`（实测口径）。
func _fire_gun(w: WeaponData, origin: Vector2, aim_dir: Vector2, arm_cooldown: bool = true,
		base_damage_override: int = -1, lifetime_mult: float = 1.0) -> void:
	# 【`D-248`】法力代价：在"真的生成弹体"这一处扣，⏔ 不在起手时扣
	# （起手后可能被取消：换枪 / 弹药不足 / 被打断）。扣不成就不开枪。
	if w.mana_cost > 0 and attack_cost_cb.is_valid():
		if not bool(attack_cost_cb.call(w.mana_cost)):
			_abort_windup()
			return
	var container := _resolve_container()
	if container == null:
		return

	var muzzle := origin + aim_dir * muzzle_offset
	var spread := _effective_spread(w)

	## 【`D-302`】三连发：`burst_shots > 0` ⇒ 这一枪打 N 发（弹匣仍只扣 1 发）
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
			extra_crit_mult, crit_notify, hit_multiplier_fn, lifetime_mult)

	# 【H1 / task-22 §A7】扣弹：**一次射击扣 `ammo_per_shot` 发（默认 1），与弹丸数无关**。
	# ⚠ 霰弹枪 `bullets_per_shot = 6` 也只扣 **1** 发 —— 弹匣的语义是"扳机次数"，
	# 不是"弹丸数"；扣 6 发的话 6 发弹匣 = 一次射击，荒谬（这是本任务最容易写错的一点）。
	# ⚠ 伤害仍是"每颗弹丸各算"（`Bullet` 各自判定暴击）：**弹药与伤害是两个维度**。
	if w.uses_magazine() and current_slot >= 0 and current_slot < current_ammo.size():
		current_ammo[current_slot] = maxi(0, current_ammo[current_slot] - maxi(1, w.ammo_per_shot))
		ammo_changed.emit(current_ammo[current_slot], w.magazine_size)

	if arm_cooldown:
		_cooldown = _cooldown_for(w)
	# 【task-23 / `Design/18 §2` #1】**玩家开火**音（`fire`）。
	# ⚠ 与敌人的 `arrow` **是两个 key**（`Design/18 §7.1-1`：射手射箭必须与玩家枪声能分辨）
	#   ⇒ 这里**只**用 `fire`，敌人侧 `enemy_ranged.gd::_fire_once()` **只**用 `arrow`。
	# ⚠ 同帧节流在 `Sfx` 内部（同一 key、同一物理帧只响一次）⇒ 霰弹 6 弹丸不会叠爆。
	Sfx.play(w.fire_sfx if not w.fire_sfx.is_empty() else &"fire")
	# 后坐力方向与射击方向相反，由玩家决定施加到速度上
	fired.emit(w.shake, -aim_dir * w.recoil)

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

## 【`D-190` 哥布林套装】**命中那一刻**的额外倍率（对哥布林 +X%）。
## 传进 `Bullet.damage_multiplier_fn` 与近战 `Hitbox.damage_multiplier_fn`（近战由 player 转调）。
## 返回 `1.0` = 目标不是哥布林 / 没穿这套件 ⇒ 与改前逐位相同。
func damage_multiplier_for(area: Area2D) -> float:
	# 【`D-196`】局内"武器伤害"强化先乘进来（对所有目标生效）。
	# 【`D-237`】武士二档「受伤后 3 秒伤害 +75%」：单独字段，⛔ 不并进 `run_damage_mult`
	# （那是三选一通道，混存就分不清加成来源；每帧由 `player._apply_loadout_stats()` 重写）
	if hit_hook.is_valid():
		hit_hook.call(area)
	var mult := run_damage_mult * gear_damage_mult * rage_damage_mult
	if not is_equal_approx(damage_vs_goblin_mult, 1.0) and area != null:
		var enemy := area.get_parent()
		if enemy != null and enemy.has_method("is_goblin") and bool(enemy.call("is_goblin")):
			mult *= damage_vs_goblin_mult
	return maxf(0.0, mult)

## 【`D-301`】命中钩子：`damage_multiplier_for()` 每次被调用（即每次命中结算）时回调一次。
## 玩家侧拿它做「下 N 次攻击附带毒」这类**基于命中次数**的武器技能，⛔ 不要为每把武器各加一个字段。
var hit_hook: Callable = Callable()

## 【`D-313`】锥形喷雾的现役节点（祭祀法杖）
var _mist: MistCone = null
## 【`D-313b`】喷雾音：用户 2026-10-25「声音太吵了」⇒ 续播间隔 0.18 → 0.40s、音量降 9dB
## （仍是"长按一直有声音"，但不再每 0.18s 叠一层）
## 【`D-325`】法球环（右键）的初始弹速 = 正常弹速 / 8（之后靠 bullet_accel 加速）
const ORB_RING_SPEED_DIV: float = 8.0
## 【`D-326`】法球环：先在手边成圈**停住** `ORB_RING_HOLD` 秒，再一起飞出去追敌。
const ORB_RING_RADIUS: float = 34.0
const ORB_RING_HOLD: float = 0.35
const MIST_SFX_GAP: float = 0.40
const MIST_SFX_DB: float = -9.0
## 喷雾音的续播计时（长按期间每隔 `MIST_SFX_GAP` 补一次）
var _mist_sfx_left: float = 0.0
## 【`D-302`】>0 时这一枪打这么多发（三连发技能；弹匣仍只扣 1 发）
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
var _burst_lifetime_mult: float = 1.0
## 【`D-302`】技能加速（奥术手套 +25% 攻速），乘进射速冷却
var skill_rate_mult: float = 1.0

## 交给 `Bullet` 的回调（`Bullet` 只认 `Callable`，不认本组件）—— 直接用 `damage_multiplier_for`
## 的方法引用，**不做缓存属性**（GDScript 里"属性自引用 + 自身赋值"会无限递归，别写那种懒加载）。

## 有效散布角 = 武器基础散布 ÷ 精准度倍率。
##
## Record 02-009 / E39：**关闭自动瞄准辅助 ⇒ 武器精准度 +30%**（放弃吸附容错换精准）。
## E39 还要求「多个精准度来源用**加法叠加到一个精准度倍率**后再作用于散布，
## 避免多个乘法项叠乘」—— 所以倍率的计算放在 `SettingsData.accuracy_multiplier()`，
## 以后眼镜之类的来源往那里加即可，这里只做除法。
func _effective_spread(w: WeaponData) -> float:
	var mult := 1.0
	if App.settings != null:
		mult = App.settings.accuracy_multiplier()
	# 【`D-259`】装备「精准」与设置里的精准**相加**成同一个倍率（E39：多来源加法后只除一次散布）。
	mult += gear_accuracy_percent / 100.0
	return w.spread_deg / maxf(mult, 0.01)

## 子弹容器：优先用注入的，否则按分组查。
## 用分组而不是全局单例，是为了避免引入 autoload 全局状态。
## 【`D-302`】法球环绕：从 `origin` 向四周打 `count` 颗，并给它们更大的追踪范围。
func fire_orb_ring(origin: Vector2, count: int, homing_mult: float) -> void:
	var w := current_weapon()
	var container := _resolve_container()
	if w == null or container == null or bullet_scene == null:
		return
	var n := maxi(2, count)
	for i in n:
		var dir := Vector2.RIGHT.rotated(TAU * float(i) / float(n))
		var ring_at := origin + dir * ORB_RING_RADIUS
		var b := BulletSpawner.spawn(container, bullet_scene, w, ring_at, dir, false,
			ranged_damage_mult * WeaponLibrary.quality_mult(w.quality), -1, &"", damage_multiplier_for,
			extra_crit_chance, extra_crit_mult, crit_notify, hit_multiplier_fn)
		if b == null:
			continue
		# 【`D-325`】用户 2026-10-25：右键法球环的**初始弹速**降到 1/8
		# （之后仍按武器的 bullet_accel 加速，所以是「慢慢起飞、越飞越快」）
		# 【`D-326`】先成圈停住，再起飞（停住期间不追踪、不计寿命）
		b.hold_left = ORB_RING_HOLD
		b.hold_center = origin
		b.hold_offset = dir * ORB_RING_RADIUS
		b.speed = maxf(8.0, b.speed / ORB_RING_SPEED_DIV)
		b.homing_turn = maxf(b.homing_turn, 2.4)
		b.homing_range = maxf(b.homing_range, 220.0) * maxf(1.0, homing_mult)
		b.homing_delay = w.homing_delay

## 【`D-321`】内脏发射器右键「倾泻弹匣」：把当前弹匣一轮一轮打空。
## 每打一发都走 `_fire_gun()`（伤害/暴击/耗弹全部同源），只是射程按 `dump_lifetime_mult` 放大。
## ⛔ 不要在这里手搓 `BulletSpawner` 参数表：那会绕开倍率/暴击/钩子，等于第二套伤害实现。
func dump_magazine(origin: Vector2, aim_dir: Vector2) -> int:
	var w := current_weapon()
	if w == null or current_slot < 0 or current_slot >= current_ammo.size():
		return 0
	var n := 0
	while current_ammo[current_slot] > 0 and n < 64:
		_fire_gun(w, origin, aim_dir, false, -1, w.dump_lifetime_mult)
		n += 1
	return n

## 【`D-313`】锥形喷雾的每帧维护：起/停、跟随瞄准、持续音效。
## 伤害的"附毒 + 减速"不在本函数里 —— 由 `MistCone.hit_hook` 回调玩家侧
## `_on_weapon_hit()`（唯一实现处）。
func _tick_mist(delta: float, w: WeaponData, origin: Vector2, aim_dir: Vector2, want: bool) -> void:
	if not want:
		if _mist != null and is_instance_valid(_mist):
			_mist.queue_free()
		_mist = null
		_mist_sfx_left = 0.0
		return
	if _mist == null or not is_instance_valid(_mist):
		var container := _resolve_container()
		if container == null:
			return
		_mist = MistCone.new()
		var base_dmg: int = maxi(1, int(round(float(w.damage) * damage_multiplier_for(null))))
		_mist.setup(w.cone_radius, w.cone_half_deg, w.cone_tick, base_dmg)
		container.add_child(_mist)
	_mist.hit_hook = hit_hook
	_mist.global_position = origin
	_mist.rotation = aim_dir.angle()
	# 长按期间"一直有声音"：按固定间隔续播（Sfx.play 是一次性的，节流同帧只响一次）
	_mist_sfx_left -= delta
	if _mist_sfx_left <= 0.0:
		_mist_sfx_left = MIST_SFX_GAP
		Sfx.play(w.fire_sfx if not w.fire_sfx.is_empty() else &"fire", MIST_SFX_DB)

func _resolve_container() -> Node2D:
	if bullet_container != null and is_instance_valid(bullet_container):
		return bullet_container
	bullet_container = get_tree().get_first_node_in_group("bullet_container") as Node2D
	return bullet_container
