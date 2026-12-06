class_name EnemyBoss
extends EnemyMelee

## ============================================================================
## 哥布林王（Boss）—— 三技能 + 后半场强度档2
## ============================================================================
##
## 【权威规格】`Design/04-敌人与Boss.md`：`04-002 v2`（§2-A 现行技能表 / §2-A-补 撞飞与眩晕 /
## §2-B `enemies_alive` 新语义 / §2-C 召唤 / §2-D 选择规则 / §2-E 丢刀-捡刀 / §2-F 强度档2）
## ＋ `04-003`（Boss 死 ⇒ 本局结束进结算，Boss 房**不开门**）。
##
## 【为什么单独一个脚本，而不是在 `enemy_melee.gd` 里加 `is_boss` 分支】`§3-A` 明文：
## Boss 与杂兵**共享** `Health` / 受击流程，额外的行为应当**单独一层**；`enemy_melee.gd` 的文件头
## 也已经把 `_can_attack` / `_tick_attack` 声明为**子类扩展点** ⇒ 这里只覆写这两个。
##
## 【未落地的部分不在这里留半成品分支（`04-003 §1 ⑨`"⛔ 不留半成品分支"）】
##   段1（已落地）= S1 `charge` 冲撞 + 撞飞眩晕；
##   段2（已落地）= S2 `summon` 召唤；
##   段3（已落地）= S3 `throw_pickup` 丢刀-捡刀（`scripts/actors/boss_blade.gd` + 空手期）；
##   段4（已落地）= 强度档2（`§2-F`：`enraged` + CD ×0.7 + 冲撞二连）。
##   ⇒ 未实现的技能**不出现在 `_available_skill()` 里**，而不是"返回一个假的可用值再空转"。
##
## 【与其他敌人的唯一差异点（其余全部继承）】攻击距离判据、三条独立 CD、技能分派。
## ⚠ 受击判定半径（96px / r=48）**不在这里**：它在 `game.gd::_spawn_boss()` 里靠
##   `add_child()` **之前**赋 `variant_id` 拿到（`D-107` / `Design/14 §6.1⑤`）——
##   本脚本改不了它，也不要试图改（改了就是第二条真相）。

# ================================================================ 召唤的对外接口
## 【段2】**召唤请求**：Boss 只决定"什么时候召"，真正的生成由 `game.gd` 执行
## （硬约束①：召唤**必须**走 `game.gd::_spawn_enemy()` ⇒ 半径 / 入场弧 / `enemies_alive` 计数
## 三项全部共用同一条路径）。
## ⚠ 用信号而不是在 Boss 里存 `game` 引用：`game.gd` 已经单向依赖本脚本
##   （`BOSS_SCRIPT` / `BOSS_MINION_GROUP`），反向再存一个引用就绕成环（GDScript 的类型注解
##   环依赖会在解析期炸）；而且落点几何（`arena_size` / `pillars` / `WALL`）本来就只存在于 `game.gd`。
signal summon_requested()

# ================================================================ S1 冲撞（`§2-A` 表第 1 行）
## 触发距离：一个身位（Boss 本体 96px）。⛔ 基类 `attack_range = 34.0` 不动（`§2-D` 第 6 条）。
const CHARGE_RANGE: float = 96.0
## 前摇 0.45 s（`enemy_melee.gd` 默认 0.35 ⇒ 加长：96px 体型需要更长的预警）。
const CHARGE_STARTUP: float = 0.45
const CHARGE_DAMAGE: int = 3
const CHARGE_CD: float = 1.2
## 撞飞力度（`§2-A-补`）：平面 150 × 1.20 = 180 px/s、上抛峰值 ≈ 50 × 1.2² = 72 px、滞空 ≈ 0.80 s
## ⇒ 比任何武器的单次击退都重（`Design/26`）。
const CHARGE_KNOCKBACK: float = 1.20
## 撞飞眩晕时长（`§2-A-补`）：0.6 s 已是上限 —— `player.gd` 文件头明写
## "**俯视角不做受击硬直：twin-stick 里被定住是最难受的体验之一**"。
## ⚠ 眩晕**不是伤害**：它由命中后的**状态通知**施加，伤害仍只走 `Hurtbox.apply_damage()`（硬约束②）。
const STUN_TIME: float = 0.6

# ================================================================ S2 召唤（`§2-A` 表第 2 行 / `§2-C`）
## 触发距离 **192**（≈ 两个身位；`§2-C` 的"距离 ≤ 192 **且场上召唤物 == 0**"）。
## ⚠ 召唤**不是攻击**：没有伤害判定，只是在场生成 6 只。
const SUMMON_RANGE: float = 192.0
## 前摇 **0.70 s** = 三条里最长（`§2-A`："三条里最长 ⇒ 最该被躲"）。
const SUMMON_STARTUP: float = 0.70
## CD **10.0 s**（`§2-A` 表；后段 ×0.7 ⇒ 7.0 s，见 `§2-F` —— 强度档在段4 接）。
const SUMMON_CD: float = 10.0
## 一次施放 **6 只**（`§2-C`：3 法师 + 3 近战；编成在 `game.gd::_on_boss_summon_requested()`）。
const MINION_TOTAL: int = 6
## 【用户口径 2026-10-17】Boss **> 50% 血**时只召唤 **3 个弓箭手**（`≤ 50%` 才是 `MINION_TOTAL` 的 6 只）。
## ⚠ 编成在 `game.gd::_on_boss_summon_requested()` 里落地；这里只提供"上限是几"的单一数据源。
const MINION_TOTAL_EARLY: int = 3
## 召唤物分组：**本常量为全工程唯一来源** —— `game.gd::_spawn_enemy()` 按它加组、
## `game.gd::_on_enemy_died()` 按它识别"零产出"、Boss 按它数"场上还有没有召唤物"。
## ⚠ 组名放本脚本而不是 `game.gd`：召唤是 Boss 的机制，而依赖方向已经是 `game.gd → 本脚本`。
const MINION_GROUP: StringName = &"boss_minion"

# ================================================================ S3 丢刀-捡刀（`§2-A` 表第 3 行 / `§2-E`）
## 触发距离 **288**（`§2-A` S3："距离 > 96 且 ≤ 288（中远距离）且 `_blade_state == HELD`"）。
## ⚠ 下界就是 `CHARGE_RANGE`（96）：贴身用冲撞、中远距离才丢刀 ⇒ 两段射程**不重叠**。
const THROW_RANGE: float = 288.0
## 前摇 **0.50 s**（举刀）。三条里居中（`charge` 0.45 < `throw_pickup` 0.50 < `summon` 0.70）。
const THROW_STARTUP: float = 0.50
## CD **8.0 s**（后段 ×0.7 ⇒ 5.6 s，`§2-F`）。
## ⚠⚠ **从"刀被捡回"那一刻起算**（`§2-E` 明文）：⛔ 不是掷出起算 —— 否则空手期与 CD 重叠、
##   节奏失控（刀刚捡回来就又能丢）。⇒ 本常量**只在 `_pick_up_blade()` 里落账**；
##   `_on_skill_finished()` 里⛔ 不碰 `_cd_throw`（那正是"掷出起算"的错误实现）。
const THROW_CD: float = 8.0
## 捡刀判定距离（`§2-E`："与刀距离 ≤ 24 px ⇒ `_blade_state = HELD`、刀节点消失、恢复完整技能表"）。
const PICKUP_RANGE: float = 24.0
## `_blade_state` 的三个取值（`§2-E`）。
## ⚠ 为什么不复用 `_skill`：`_skill` 是"本次攻击选中的技能"（一条技能结束就清空），
##   而"刀在不在手上"是**跨技能**的持久状态 —— 语义不同，混用会立刻出错。
const BLADE_HELD: StringName = &"held"     ## 刀在手上（唯一能丢刀的状态）
const BLADE_FLYING: StringName = &"flying" ## 刀已掷出、还在飞
const BLADE_GROUND: StringName = &"ground" ## 刀已落地、等 Boss 走回去捡（= 空手期）
## 掷出时刀从"身前这么远"出发（避免从身体中心出手，视觉上像从肚脐里飞出来）。
const BLADE_MUZZLE: float = 26.0

# ================================================================ 段4 强度档2（`§2-F`）
## 触发阈值：`health.current_health <= health.max_health * 0.5`（= 36 / 72）。**用血量而不是计时**
## ⇒ 与玩家输出挂钩、可复现（`§2-F` 第 1 行：⛔ 不用计时 ⇒ 不是"到点自动变凶"）。
const ENRAGE_THRESHOLD: float = 0.5
## CD 缩短 **×0.7**（`§2-F` 第 3 行）。⚠ 三个值**逐条写成字面值**、⛔ 不做乘法：
## 它们就是规格表里的数（0.84 / 7.0 / 5.6），写成 `CHARGE_CD * 0.7` 会让"规格值"藏在算式里，
## 将来有人改了前段 CD，后段就会**静默**跟着漂 —— 而 `§2-H` 明文"⛔ 不要改三条技能的伤害 / CD"。
const ENRAGE_CHARGE_CD: float = 0.84      ## 前段 1.2 × 0.7
const ENRAGE_SUMMON_CD: float = 7.0       ## 前段 10.0 × 0.7
const ENRAGE_THROW_CD: float = 5.6        ## 前段 8.0 × 0.7
## 连续冲撞：第一段结算后 **0.35 s** 立刻接第二段（`§2-F` 第 4 行）。
const DOUBLE_CHARGE_GAP: float = 0.35
## 进入强度档2 那一帧的染红（`§2-F` 表现："全身染红**一帧**"）。
const ENRAGE_TINT: Color = Color(1.0, 0.28, 0.28)

## 【段4】**进入强度档2** 的通知（`§2-F` 表现 = 染红一帧 + **震屏**）。
## ⚠ 与 `summon_requested` 同一个理由：震屏的实现（相机 / `_shake` / 设置里的三档倍率）
##   只存在于 `game.gd`，Boss 侧⛔ 不存 `game` 引用（反向依赖会绕成环）。
signal enrage_started()

## 【段4】是否已进入强度档2。⚠ **一次性且不回退**（`§2-F`：这是强度档，⛔ 不是随血量来回切的形态）。
var _enraged: bool = false
## 【段4】染红的剩余帧数（= 1 ⇒ 真的只红一帧；由 `_tick_cooldowns()` 递减并复位）。
var _enrage_flash: int = 0
## 【段4】"0.35 s 后要接第二段冲撞"的挂起标记（**两段共享 CD** ⇒ 第二段结束才算 `_cd_charge`）。
var _pending_double: bool = false
var _double_timer: float = 0.0
## 【段4】本次 `charge` 是不是二连里的**第二段**（决定这次结算落不落 `_cd_charge`）。
var _second_charge: bool = false
## 【段4】强制指定的下一招（⛔ 不走选择规则）。只给"二连第二段"用：
## `§2-F` 明文"⛔ **不重新过滤距离**"⇒ 它不能再走 `_available_skill()`（否则玩家跑远就变成别的招）。
var _forced_skill: StringName = &""

## 本次攻击选中的技能（`§2-D`：进 `ATTACK` 时选一次，整条技能期间不变）。
var _skill: StringName = &""
## 三条技能**各自独立**的 CD（`§2-D` 第 2 条：⛔ 不用全局共享 CD）。
var _cd_charge: float = 0.0
var _cd_summon: float = 0.0
var _cd_throw: float = 0.0
## 本次召唤是否已经生成过（`summon` 的整个前摇只判一次生成点）。
var _summon_done: bool = false
## 【段3】`§2-E` 的"空手期"状态机（`BLADE_HELD` / `BLADE_FLYING` / `BLADE_GROUND`）。
## 起始 = **手上就有刀**（`§2-A` S3 的前提写的正是 `_blade_state == HELD`）。
var _blade_state: StringName = BLADE_HELD
## 【段3】场上的那把刀（同一时刻最多一把：只有 `HELD` 才可能再掷）。
var _blade: BossBlade = null
## 【段3】本次丢刀是否已经掷出（`_summon_done` 同款：整条前摇只掷一次）。
var _throw_done: bool = false
## 本次冲撞是否已经结算过"命中 ⇒ 眩晕"（防止判定帧里每帧重置 `stun_left` ⇒ 变成无限锁）。
var _charge_hit_checked: bool = false
## `_can_attack(distance)` 收到的距离缓存：`_enter_attack()` 不带参数，选技能要用它。
var _seen_distance: float = 1.0e9

func _ready() -> void:
	super._ready()
	# 【D-170 / 用户 2026-10-17】**Boss 霸体**：受击不再进 `HURT`、不吃击退。
	# 原因：Boss 前摇 0.45~0.70 s，而 `_on_damaged()` 原本无条件打断 ⇒ 高射速武器能把 Boss
	# 永久定住（用户原话「不然我可以通过连续攻击使得boss完全无法行动」）。杂兵**不**开霸体。
	super_armor = true
	# 【前摇落在 `attack_startup` 上而不是改场景】`scenes/**` 不在本任务写作用域；
	# `enemy_melee.gd` 的 `attack_anim_window()` 与判定时序都只读这三个导出值 ⇒ 写一次即可。
	attack_startup = CHARGE_STARTUP
	# 伤害 3 / 撞飞 1.20 同理：场景里 `AttackHitbox.damage = 2`（杂兵口径）⇒ 这里覆盖成 Boss 口径。
	attack_hitbox.damage = CHARGE_DAMAGE
	attack_hitbox.knockback_power = CHARGE_KNOCKBACK
	attack_hitbox.deactivate()
	# 【段3】Boss 死 ⇒ 把还在地上的刀一起带走（⛔ 不留孤儿子节点：`_clear_room()` 只在换房时清理，
	# 而 Boss 死到结算之间还有一段演出窗口）。这是**我自己的整洁性选择**、⛔ 不是规格条文，
	# 所以任何玩法判据都不许依赖它。
	died.connect(_on_boss_died_cleanup)

# ================================================================ 选择规则（`§2-D`）
## 子类扩展点①：什么时候能进 `ATTACK`。
## ⚠ **入场期必须返回 false**（`§3-A` / `Design/24 §七`：Boss 也走入场、入场期不得出手）。
func _can_attack(distance: float) -> bool:
	_seen_distance = distance
	if in_entry():
		return false
	# 【段4】二连的接招窗口（0.35 s）里⛔ **不选新技能**：`§2-F` 说"第一段结算后 0.35 s **立刻**接
	#   第二段"⇒ 若这里放行，`_tick_chase()` 会先起一条别的招，二连就被顶掉了。
	if _pending_double:
		return false
	return _available_skill(distance) != &""

## 按"距离 + 前置状态"过滤、再按优先级取一条（`§2-D` 第 1 条）。
## 优先级：`summon` > `throw_pickup` > `charge`（撞车时取**前摇最长**者 ⇒ 读招窗口最大化）。
## ⚠ 段3 起三条都实现了（⛔ 不再有"留半成品分支"的位置）。
func _available_skill(distance: float) -> StringName:
	# ① `summon`：够得着 + 自己的 CD 就绪 + **场上一个召唤物都没有**（`§2-C`：上限 6 = 结构性，
	#    靠"死光才能再召"实现，⛔ 不需要额外的上限字段）。
	if distance <= SUMMON_RANGE and _cd_summon <= 0.0 and summoned_alive() == 0:
		return &"summon"
	# ② `throw_pickup`：中远距离 + **手上得有刀** + CD 就绪（`§2-A` S3 的触发列）。
	#    ⚠ 空手期（`_blade_state != HELD`）是"**不可用**"，⛔ 不是"CD 中"（`§2-D` 第 3 条明确区分）
	#      ⇒ 判据写成"状态相等"，⛔ 不去动 `_cd_throw`（否则捡回时那条 CD 会被双重计账）。
	#    ⚠ 下界用 `CHARGE_RANGE`：贴身处（≤96）留给冲撞，两段射程不重叠。
	if _blade_state == BLADE_HELD and distance > CHARGE_RANGE and distance <= THROW_RANGE \
			and _cd_throw <= 0.0:
		return &"throw_pickup"
	# ③ `charge`。
	if distance <= CHARGE_RANGE and _cd_charge <= 0.0:
		return &"charge"
	return &""

## 场上**自己召唤出来的**敌人数量（`§2-C` 的"场上召唤物 == 0"前提）。
## ⚠ 语义：这是"Boss 自己的账"，⛔ **不是**拿 `game.gd::enemies_alive` 反推 —— 那个数还含
##   Boss 自己（`_spawn_boss()` 的 `+= 1`），普通房的语义更是"整房预置总数"（`Design/20 §1.4`）。
## ⚠ 用**活体组计数**而不是自增自减的计数器：`game.gd` 在 Boss 死亡时会把召唤物整批
##   `queue_free()`（`04-003 ④`，它们**不**逐个走 `_on_enemy_died()`）⇒ 计数器那一下必然走漏，
##   组计数不会。一次查询 ≤ 6 个节点，且只在 `_can_attack()` 里调用。
func summoned_alive() -> int:
	return get_tree().get_nodes_in_group(MINION_GROUP).size()

# ---------------------------------------------------------------- 【段4】强度档2 的两个读口
## 【段4】三条 CD 的**当前口径**（前段 = `§2-A` 表值；后段 = ×0.7，`§2-F`）。
## ⚠ 落账点**只有三处**：`_on_skill_finished()`（charge / summon）与
##   `_pick_up_blade()` / `_recover_blade()`（throw）—— 都走下面这三个函数，
##   ⛔ 不要在别处再写一次乘法（那就变成第二条真相）。
func is_enraged() -> bool:
	return _enraged

func charge_cd() -> float:
	return ENRAGE_CHARGE_CD if _enraged else CHARGE_CD

func summon_cd() -> float:
	return ENRAGE_SUMMON_CD if _enraged else SUMMON_CD

func throw_cd() -> float:
	return ENRAGE_THROW_CD if _enraged else THROW_CD

func _enter_attack() -> void:
	# 【段4】二连第二段：`_forced_skill` 非空 ⇒ **跳过选择规则**（`§2-F`："⛔ 不重新过滤距离"）。
	# ⚠ `_second_charge` 在这里**重算**（而不是在 `_begin_second_charge()` 里设）：它是"本次这条技能
	#   是不是第二段"的纯标记 ⇒ 重算就不会在被打断后留下跨技能的陈旧值。
	_second_charge = _forced_skill == &"charge"
	_skill = _forced_skill if _forced_skill != &"" else _available_skill(_seen_distance)
	_forced_skill = &""
	_charge_hit_checked = false
	_summon_done = false
	_throw_done = false
	# 【前摇按技能切换】`§2-A`：`charge` 0.45 / `throw_pickup` 0.50（举刀）/ `summon` 0.70（最长）。
	# ⚠ 必须**在** `super._enter_attack()` 之前：基类那一下会把 `_timer` 清零，而
	#   `enemy_melee.gd::_tick_attack()` 的三段时序与 `attack_anim_window()` 都读 `attack_startup`。
	# ⚠ 用 `match`（不是嵌套三元）：三条技能是并列的，将来段4 加分支也不会写错。
	attack_startup = CHARGE_STARTUP
	match _skill:
		&"summon":
			attack_startup = SUMMON_STARTUP
		&"throw_pickup":
			attack_startup = THROW_STARTUP
	super._enter_attack()

# ================================================================ 技能分派（`§2-D` 第 5 条）
## 子类扩展点②：整条技能的每帧行为。
## `charge` 直接 `super` 复用现成三段突刺（零重写）；`summon` / `throw_pickup` 各走自己的时序。
func _tick_attack(delta: float) -> void:
	if _skill == &"summon":
		_tick_summon(delta)
	elif _skill == &"throw_pickup":
		_tick_throw(delta)
	else:
		# ⚠ **必须先读再让 super 收招**：`Hitbox.deactivate()` 会清空 `_already_hit`，
		# 而 `hit_count()` 读的正是它（`hitbox.gd` 的读口注释写明"调用方必须先读再清"）。
		if attack_hitbox.is_active() and not _charge_hit_checked and attack_hitbox.hit_count() > 0:
			_charge_hit_checked = true
			_on_charge_hit()
		super._tick_attack(delta)
	# ⚠⚠ 三条技能**都要**走到这里：`_tick_summon()` / `_tick_throw()` 收招时同样会把 `_cooldown` 置非 0
	#   （它们各自 `_cooldown = attack_cooldown` + `_enter_chase()`），那就是"本条技能结束"的信号。
	#   ⛔ 早期版本在 `summon` / `throw_pickup` 分支里 `return` ⇒ **CD 永远不落账**（召唤能无限连放）。
	#   这是负向实验 A 抓出来的（"CD 从捡回起算"的判据一开始因此不具鉴别力）。
	if _cooldown > 0.0:
		_on_skill_finished()

## `summon` 的整套时序：前摇预警染色 → 到点生成 6 只 → 收招站桩。
## ⚠ **一个判定框都不碰**（`§2-A` 表：`summon` "无伤害判定（不是攻击，是生成 6 只）"）
##   ⇒ 不 `attack_hitbox.activate()`、不突进（`charge` 才有 `lunge_speed`）。
## ⛔ **不可打断**（`D-170`，用户 2026-10-17 裁决推翻 `§2-A` 表第 5 条）：Boss 是**霸体**
##   （`super_armor = true`）⇒ 前摇里挨打**不进 `HURT`**、`_timer` 不被打断 ⇒ 本函数照常走到点、
##   **本次召唤必然结算**。（CD 仍在 `_on_skill_finished()` 里落账。）
func _tick_summon(delta: float) -> void:
	_timer += delta
	var active_end := attack_startup + attack_active
	if _timer < attack_startup:
		set_tint(telegraph_color * 2.0)
		velocity = velocity.move_toward(Vector2.ZERO, friction * 2.0 * delta)
	else:
		if not _summon_done:
			_summon_done = true
			_cast_summon()
			set_tint(Color.WHITE)
		velocity = velocity.move_toward(Vector2.ZERO, friction * 1.5 * delta)
	if _timer >= active_end + attack_recovery:
		_cooldown = attack_cooldown
		_enter_chase()

## 施放：**只发信号**，真正的生成由 `game.gd::_on_boss_summon_requested()` 执行（硬约束①）。
## ⚠ 没有接线时**必须出大声**：静默空召唤会让"技能触发了吗"变成假绿（`D-151` 同族）。
func _cast_summon() -> void:
	if summon_requested.get_connections().is_empty():
		push_warning("EnemyBoss: `summon_requested` 未接线 ⇒ 召唤不会发生（查 `game.gd::_spawn_boss()`）")
		return
	summon_requested.emit()

# ================================================================ S3 丢刀-捡刀（`§2-E`）
## `throw_pickup` 的整套时序：前摇举刀（预警染色）→ 到点**掷出刀实体** → 收招站桩。
## ⚠ **Boss 自身不产生近战判定**（`§2-A` S3 行明文）⇒ 全程不 `attack_hitbox.activate()`、不突进。
##   Boss 的伤害只由**刀**在命中玩家时结算（`scripts/actors/boss_blade.gd`）。
## ⚠ **前摇期可打断**（`§2-A` S3 行"✅ 前摇期"）：前摇里吃到伤害 ⇒ 基类转 `HURT` ⇒ 本函数不再被
##   调用 ⇒ **刀不掷出**、`_blade_state` 仍是 `HELD`（⛔ 不是"刀丢了但没飞出去"这种半状态）。
##   ⚠ 掷出之后不可回收、不可打断（`§2-E`："掷出后不可回收/打断"）—— 那一段是刀自己的生命周期。
func _tick_throw(delta: float) -> void:
	_timer += delta
	var active_end := attack_startup + attack_active
	if _timer < attack_startup:
		set_tint(telegraph_color * 2.0)
		velocity = velocity.move_toward(Vector2.ZERO, friction * 2.0 * delta)
	else:
		if not _throw_done:
			_throw_done = true
			_cast_blade()
			set_tint(Color.WHITE)
		velocity = velocity.move_toward(Vector2.ZERO, friction * 1.5 * delta)
	if _timer >= active_end + attack_recovery:
		_cooldown = attack_cooldown
		_enter_chase()

## 掷出刀实体：新建 `BossBlade`、挂进**与 Boss 同一个容器**（`entities`）、对着玩家直线飞出。
## ⚠ 为什么父节点取 `get_parent()`：Boss 自己就在 `entities` 里（`game.gd::_spawn_enemy()` 挂的），
##   把刀挂在同一容器 ⇒ `_clear_room()`（换房时按容器整批清）**天然**会把刀一起收走，
##   ⛔ 不需要给 `game.gd` 再加一条"清刀"的入口。
## ⚠ 顺序：**先 `add_child()` 再 `launch()`** —— `launch()` 写的是 `global_position`，
##   节点不在树里时那是"父节点坐标系"下的值（本例父节点在原点，两者恰好相等 ——
##   但这属于巧合，不能依赖）。
func _cast_blade() -> void:
	var dir := _throw_direction()
	if dir == Vector2.ZERO:
		# ⚠ 不出大声就会变成"技能演完了但刀没飞出去"的静默失败（`D-151` 同族）。
		push_warning("EnemyBoss: `throw_pickup` 拿不到掷出方向 ⇒ 本次不掷刀")
		return
	var blade := BossBlade.new()
	get_parent().add_child(blade)
	blade.launch(dir, global_position + dir * BLADE_MUZZLE)
	blade.grounded.connect(_on_blade_grounded)
	_blade = blade
	_blade_state = BLADE_FLYING
	_sync_blade_art()
	# 【task-23 / `Design/18 §7.2-5】敌人抬手音（沿用既有 `enemy_windup`：规格 `§2-G ⑥` 建议的
	# `throw` 新 key **尚未落地**，⛔ 不去发明一个会静默的 key）。
	Sfx.play(&"enemy_windup")

## 【`D-173`】空手期贴图：刀不在手上 ⇒ 换成 `empty/` 图层（`assets/goblin8dir/<变体>/empty/<方向>.png`），
## 手里**真的**空了。⚠ 缺图时 `dir_sheet_for()` 自动回退旧图层 ⇒ 退化成"手上还有刀"，
## ⛔ 绝不能退化成"敌人整块消失"（那比瑕疵严重得多）。
func _sync_blade_art() -> void:
	set_dir_action_override(&"" if _blade_state == BLADE_HELD else &"empty")

## 掷出方向：**朝玩家**（`§2-E` 没说"朝哪"，但刀的用途是打玩家 ⇒ 这就是"命中玩家"那条的前提）。
## ⚠ 玩家已死/不存在时退回"当前朝向"—— 保证技能永远掷得出去（⛔ 不留静默空转）。
func _throw_direction() -> Vector2:
	if _player != null and is_instance_valid(_player):
		var to_player := _player.global_position - global_position
		if to_player.length() > 0.0001:
			return to_player.normalized()
	var facing := Vector2.RIGHT.rotated(aim_pivot.rotation)
	return facing.normalized() if facing.length() > 0.0001 else Vector2.ZERO

## 刀落地（`boss_blade.gd` 的 `grounded` 信号）⇒ **进入空手期**，并立刻转向去捡
##（`§2-E`："刀落地后 Boss **必定**转向它并 `CHASE`，优先级高于追玩家"）。
## ⚠ 只有"正在飞"才切 `GROUND`：若刀落地时已经被捡走/被清掉（换房），⛔ 不要凭空造出一个空手期。
## ⚠ ATTACK / HURT 里**不打断**当前动作（正在收招或正在被砍）；那两种状态结束后本来就会回 `CHASE`，
##   而 `_tick_chase()` 的第一件事就是捡刀 ⇒ 不丢优先级。
func _on_blade_grounded() -> void:
	if _blade_state != BLADE_FLYING:
		return
	_blade_state = BLADE_GROUND
	if state == State.CHASE or state == State.ALERT or state == State.IDLE or state == State.PATROL:
		_enter_chase()

## 子类扩展点③（基类没有这个扩展点 —— 这是**覆写**状态机里的一个 tick）：
## **空手期优先捡刀**（`§2-E`："Boss 必定转向它并 `CHASE`（优先级高于追玩家）"）。
## ⚠⚠ 这是本段唯一"覆盖基类决策"的地方，两条纪律：
##   ① 捡刀期间**不评估 `_can_attack()`** —— 规格明文"若玩家站在 Boss 与刀之间，Boss 会正常绕过/推开，
##      **不会**停下打玩家"⇒ 若这里调了基类，玩家贴脸时 Boss 会当场改成冲撞（破坏空手期这个输出窗口）；
##   ② 不碰 `charge` 的任何数值（`§2-E`："空手期的 `charge` 数值/判定与持刀时完全一致"）——
##      本覆写只在 `GROUND` 分支生效，其余情况下逐字走 `super`。
func _tick_chase(delta: float) -> void:
	if _blade_state == BLADE_GROUND:
		if _blade == null or not is_instance_valid(_blade):
			# 刀被外部清掉了（换房 `_clear_room()` / 别的清场路径）⇒ **武器回到手上**。
			# ⚠ 不这么做会让 Boss 永久卡在"去找一把不存在的刀"的循环里（比掉一把刀更糟）。
			_recover_blade()
			return
		var to_blade := _blade.global_position - global_position
		_face(to_blade)
		if to_blade.length() <= PICKUP_RANGE:
			_pick_up_blade()
			return
		_move(to_blade.normalized(), move_speed, delta)
		return
	super._tick_chase(delta)

## 捡回刀（`§2-E`）：刀节点消失、`_blade_state = HELD`、**恢复完整技能表**、
## ⭐ CD **从这一刻**起算（`THROW_CD`）。
func _pick_up_blade() -> void:
	if _blade != null and is_instance_valid(_blade):
		_blade.queue_free()
	_blade = null
	_blade_state = BLADE_HELD
	_sync_blade_art()
	_cd_throw = throw_cd()
	_enter_chase()

## 刀已不在场上（被清掉）⇒ 武器回到手上。与 `_pick_up_blade()` 的唯一差别：CD 也照常起算
##（否则"清场"会变成一次免费的 CD 重置）。
func _recover_blade() -> void:
	_blade = null
	_blade_state = BLADE_HELD
	_sync_blade_art()
	_cd_throw = throw_cd()
	_enter_chase()

## Boss 死 ⇒ 把还在地上的刀一起带走（见 `_ready()` 里的说明：整洁性选择，⛔ 不是玩法判据）。
func _on_boss_died_cleanup() -> void:
	if _blade != null and is_instance_valid(_blade):
		_blade.queue_free()
	_blade = null
	_blade_state = BLADE_HELD
	# 【段4】死人不接二连：清掉挂起的第二段（否则 `_tick_cooldowns()` 会在尸体上起一条冲撞）。
	_pending_double = false
	_second_charge = false

## 冲撞命中（`hit_count() > 0` ⇒ 判定框打到了玩家受击框，⛔ 不是"打中了就算"：
## 没打中 ⇒ `hit_count()` 为 0 ⇒ **既不伤害也不眩晕**，与 `§2-A-补` 一致）。
func _on_charge_hit() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_player.apply_stun(STUN_TIME)

func _on_skill_finished() -> void:
	# 基类的全局 `_cooldown` 对 Boss **不用**（`§2-D` 第 2 条：三条 CD 各自独立）⇒ 立刻清零，
	# 免得它和 `_cd_charge` / `_cd_summon` / `_cd_throw` 变成两套账。
	_cooldown = 0.0
	if _skill == &"charge":
		# 【段4 / `§2-F` 第 4、5 行】后段**每次** `charge` 都带二连，且**两段共享 CD**：
		#   第一段结算 ⇒ 只挂 0.35 s 的定时器，⛔ **不写 `_cd_charge`**；第二段结束才落账。
		#   ⚠ 这正是"冲-冲-停 0.84 s"的节奏来源；若这里先写了 CD，第二段就会被 CD 挡住（二连消失）。
		if _enraged and not _second_charge:
			_pending_double = true
			_double_timer = DOUBLE_CHARGE_GAP
		else:
			_second_charge = false
			_cd_charge = charge_cd()
	elif _skill == &"summon":
		_cd_summon = summon_cd()
	# ⚠ `throw_pickup` **刻意不在这里落账**：`§2-E` 规定 CD 从**刀被捡回**那一刻起算
	#   （`_pick_up_blade()` 里写 `_cd_throw = throw_cd()`）。这里若也写一次，就等于"掷出起算"，
	#   空手期会被 CD 覆盖 ⇒ 违反规格（负向实验 A 抓的就是这一条）。
	_skill = &""

func _physics_process(delta: float) -> void:
	_tick_cooldowns(delta)
	# 【段4】强度档2 的判定放在**冷却之后、基类状态机之前**：
	#   ① 之后：同一帧里"接第二段"的判定先执行（挂起标记不会被打断）；
	#   ② 之前：进入后段的那一帧 `charge_cd()` / `summon_cd()` 就已经是新口径（测得"当帧切换"）。
	_check_enrage()
	super._physics_process(delta)

func _tick_cooldowns(delta: float) -> void:
	_cd_charge = maxf(0.0, _cd_charge - delta)
	_cd_summon = maxf(0.0, _cd_summon - delta)
	_cd_throw = maxf(0.0, _cd_throw - delta)
	# 【段4】染红只红**一帧**（`§2-F` 表现）⇒ 自己倒数并复位，⛔ 不依赖任何技能帧去清。
	if _enrage_flash > 0:
		_enrage_flash -= 1
		if _enrage_flash <= 0:
			set_tint(Color.WHITE)
	# 【段4】二连的接招窗口：0.35 s 到点 ⇒ **强制**起第二段冲撞（⛔ 不重新过滤距离）。
	if _pending_double:
		_double_timer = maxf(0.0, _double_timer - delta)
		if _double_timer <= 0.0:
			_pending_double = false
			_begin_second_charge()

# ---------------------------------------------------------------- 【段4】强度档2
## 血量掉到 `max × 0.5` 及以下 ⇒ **一次性**进入强度档2：染红一帧 + 通知宿主震屏。
## ⚠ 触发后 `_enraged` **永不回退**（`§2-F`：强度档，⛔ 不是随血量来回切的形态转换）。
## ⚠ 静默降级（震屏没接线）可以接受 —— 它是纯表现；但必须 `push_warning`，否则"接线断了"没人知道
##   （`D-151` 同族：静默失败会被当成通过）。
func _check_enrage() -> void:
	if _enraged or health == null:
		return
	if health.current_health > health.max_health * ENRAGE_THRESHOLD:
		return
	_enraged = true
	_enrage_flash = 1
	set_tint(ENRAGE_TINT)
	if enrage_started.get_connections().is_empty():
		push_warning("EnemyBoss: `enrage_started` 未接线 ⇒ 强度档2 没有震屏（查 `game.gd::_spawn_boss()`）")
	else:
		enrage_started.emit()

## 二连的第二段（`§2-F`）：同前摇 0.45 / 同判定 r22 / **伤害仍 3**（⛔ 不翻倍）、⛔ 不重新过滤距离。
## ⚠ 用 `_forced_skill` 而不是篡改 `_seen_distance`：后者是"选择规则"的输入，
##   动它等于伪造一次距离测量（下一次真选择时读到的是假值）。
func _begin_second_charge() -> void:
	if state == State.DEAD:
		return
	_forced_skill = &"charge"
	_enter_attack()
