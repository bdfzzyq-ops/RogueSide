class_name Hurtbox
extends Area2D

## ============================================================================
## 受击框
## ============================================================================
##
## 【职责】一个"我是靶子"的声明。自己不检测任何东西（monitoring = false），
## 只把收到的伤害转交给 Health。
##
## 【敌我怎么区分】不写代码判断，靠物理层：
##   玩家子弹的 mask 只包含 EnemyHurtbox 层
##   敌方子弹的 mask 只包含 PlayerHurtbox 层
## 所以"自己的子弹打不到自己"是碰撞层天然保证的，不需要 if 判断。
##
## 【加新角色/新敌人时】只需要在场景里挂一个 Hurtbox 子节点，
## 在检查器里把 health 拖过去，伤害链路自动就通了。

@export var health: Health

## 【task-62】**所有受击框的组名**（`Explosion` 的范围圈选靠它拿候选，再按 `collision_layer` 过滤）。
## 为什么用组：`intersect_shape` **只能在物理帧内**调用（否则报 space state inaccessible）
## ⇒ 用它会让"爆炸结算"挑时机（`_process` 里调就炸、断言里调也炸）。
## ⚠ 组**只用来"拿候选"**，敌我区分仍然**只认碰撞层**（`collision_layer & mask`）——
## 组不是"谁该被打"的判据（`Design/01-006` 做法 1：不许拿"在不在某个组里"推断伤害语义）。
const GROUP: StringName = &"hurtbox"

func _ready() -> void:
	add_to_group(GROUP)

## 【task-62 / `Design/01-006` 判定管线第二步】**这个靶子每次受击要减掉的点数**。
## ⚠ **唯一的减伤"值来源"**：管线（`apply_damage()`）只认它，而**是否真的减**由
## `DamageKind.damage_reduction_eligible(kind)` 决定（`TRAP` 唯一跳过）。
## 【为什么做成"值在受击框上"而不是现在就去接线】游戏里**还没有减伤系统**：
## `Loadout` 的 `armor_flat` 至今**只有产出、没有消费点**（`player.gd` 的 `WIRED_STATS` 四条不含它）。
## ⇒ 本轮只把**消费路径打通 + 留可测入口**（默认 `0` ⇒ 与改前**逐位一致**，零玩法漂移）；
## 将来接装备时**只需**把 `armor_flat` 写进这个字段，⛔ 不要另开第二条伤害链路。
@export var damage_reduction: int = 0

## 【`task-74` / `Design/05-007 §6.3`】**百分比减伤**（与上面的固定点数**并存**）。
## 语义 = "受到伤害 −X%"：值是 **`0.0~1.0` 的小数**（数据层 `stats` 里写百分数 `15.0`，
## `player.gd::_apply_loadout_stats()` 负责 `/100.0` —— 与 `crit_chance` / `melee_damage_mult` 同口径）。
## 【落点】锻造套（`FORGED_SET_ID` = `"set_forged"`）四件档 ⇒ `0.15`；3 件 ⇒ `0.0`（`§6.1`）。
## ⚠ **唯一写者是 `player.gd`**（本文件只读它）；⛔ 不要写进 `Health.damage_multiplier`
##   （那是无敌帧/免疫通道，`0.0` = 完全免疫，混用会打架，`§6.3` 明文）。
@export var damage_reduction_percent: float = 0.0

## 【`task-74` / `Design/05-007 §6.3 / §6.5-d`】(C) 累积小数池带来的**局内状态**：每个受击方一份。
## 【读写纪律】**只在 `apply_damage()` 一处**读写（⛔ 不许在 `player.gd` 里另算一份，
## 否则守恒式 `P = percent × S − C` 会有两份账）。取值只在 `DamageKind.apply_reduction()` 里算。
## 【归零时机（`task-73` 写死，唯一答案）】= **每一局开始时**（`game.gd` 里"新开一局"的唯一初始化
## 路径、与 `run_gold` / `run_materials` 同一处，由 `PlayerController::reset_damage_reduction_pool()`
## 落）＋ 本字段初值 `0.0` 作**结构性兜底**。
##   ⛔ **不跨房间清零**（进下一间房不清）；⛔ **不因装备变化清零** —— 4 件掉到 3 件时 `percent` 归 0，
##   池按 `p == 0` **冻结保留**，重新满足 4 件后**继续累加**（`§6.6 ⑧`）。
##   ⚠ 本工程没有复活机制 ⇒ "复活清零"那一格不适用（死亡 = 本局结束 ⇒ 下一局自然归零）。
## ⚠ **不进存档**（`SaveData` 不存局内状态，`§6.5-d`）。
var damage_reduction_pool: float = 0.0

## 【`D-190` 哥布林套装】**按攻击方族属生效的抗性**：`族属 → 百分比小数`。
## 例：`{&"goblin": 0.05}` = 受哥布林伤害 −5%（数据层 `goblin_damage_resist_percent` 写 `5.0`，
## 由 `player.gd::_apply_loadout_stats()` 除以 100 落进来）。
## ⚠ **只对声明了族属的攻击生效**（`receive_hit(..., from_family)` / `apply_damage(..., from_family)`）：
##   未声明 ⇒ 不吃这份抗性（宁可"少减"，与 `damage_kind` 的保守分支同口径）。
## ⚠ 与 `damage_reduction_percent` **相加**后进同一个小数池（`DamageKind.apply_reduction` 的
##   `extra_percent`）—— 全工程仍然只有**一条**减伤链路、**一个**池。
var family_damage_resist: Dictionary = {}
## 【`D-237`】`DamageKind.Kind -> 抗性百分比(0.10 = 减 10%)`。唯一写者
## `PlayerController._apply_loadout_stats()`（每帧重写，脱装备/换角色自动归零）。
var damage_kind_resist: Dictionary = {}

## 【`D-215` 沙漠死神法阵】**受到伤害 +N%**（`0.30` = +30%；0.0 = 关闭）。
## ⚠ 唯一写者是法阵节点（玩家在阵内时置 0.30，出阵/阵消失时归 0），
##   唯一读者是本文件 `apply_damage()` ⇒ 与减伤链同一条式子（`DamageKind.apply_reduction` 的
##   `bonus_percent`），⛔ 不许在别处再乘一次。
var damage_taken_percent: float = 0.0

## 【task-62】本次受击的**取证字段**（测试/调试读口；⛔ 不参与玩法）。
## 为什么要有：`D-98`⑤ 的教训是"字段接对了但消费点没接，断言照样绿" ⇒
## 让"这一击是什么类型、被减了多少"变成**可直接断言**的东西，而不是靠反推血量。
## ⚠ 语义边界：前三个记录的是**最近一次结算请求**（哪怕被无敌帧/已死亡吃掉，也会更新）；
##   `last_hit_count` **只数真的扣到血的那几次**（`Health.take_damage()` 返回 true 才 +1）。
var last_damage_kind: int = -1
var last_raw_amount: int = 0
var last_dealt_amount: int = 0
## 【`D-317`】腐蚀：`corrosion_percent` 比例的防御被削掉，`corrosion_until_ms` 之前有效
var corrosion_percent: float = 0.0
var corrosion_until_ms: int = 0
## 【`D-317`】伤害结算钩子（静态，由 `PlayerController` 装上）：参数 (本 hurtbox, 实扣血量, 伤害类型)。
## 用途：吸血类效果要拿"这次真正扣了多少"，命中回调 `_on_weapon_hit()` 拿不到数值。
static var dealt_hook: Callable = Callable()
var last_hit_count: int = 0

## 命中特效的素材。放在受击框而不是攻击方，是因为**所有伤害都要经过这里** ——
## 一个地方触发，玩家打敌人、敌人打玩家、陷阱伤害全都自动有反馈。
const FX_HIT: SpriteFrames = preload("res://assets/fx/fx_hit_frames.tres")

## 收到的伤害（**带类型**）。
## ⚠ `damage_kind` 默认 `-1` = **未声明**（⛔ 不借 `MELEE` 当默认：`D-101`③ 漏传静默降级）；
## 未声明 ⇒ 保守分支（不可消、不减伤）。
func receive_hit(amount: int, source_position: Vector2, is_crit: bool = false,
		knockback_power: float = 1.0, damage_kind: int = -1,
		from_family: StringName = &"") -> void:
	if health == null:
		push_warning("[Hurtbox] 没有绑定 health 节点：%s" % get_path())
		return

	# 【P-01 预留接口】实体的 `airborne_hittable` 为 false 且当前浮空 ⇒ 这次命中不生效。
	# 默认 true，也就是**与实现前完全一致**：抛起只是渲染，照旧命中
	# （`Design/01-005` §⑤ 按"不影响"执行）。
	if not _can_be_hit_while_airborne():
		return

	Fx.spawn(Fx.find_container(self), FX_HIT, &"burst", global_position)
	# 【task-23 / `Design/18 §2` #2 + §7 新增】命中音。
	# ⚠ **只有"打敌人"才响 `hit`/`hit_crit`**：玩家自己被打走 `player_hurt`（`Health.damaged`
	#   那条链路由 `player.gd` 负责）⇒ 这里用"父节点是不是敌人"分流，**不新增第二条伤害链路**。
	# ⚠ 暴击音 `hit_crit` 缺文件时**回退 `hit`**（`Design/18 §4` 明文），由 `Sfx.play` 的 `fallback` 做。
	# ⚠ 同帧节流在 `Sfx` 内部 ⇒ **霰弹枪 6 弹丸命中同一敌人只响一声**（`§5④` 反叠爆）。
	if get_parent() is EnemyBase:
		if is_crit:
			Sfx.play(&"hit_crit", 0.0, &"hit")
		else:
			Sfx.play(&"hit")
	apply_damage(amount, source_position, is_crit, knockback_power, damage_kind, from_family)

## 【task-62 / `Design/01-006 §9.2`】**伤害结算的唯一出口**（减伤判定 → `Health.take_damage()`）。
##
## 【为什么单独一个函数】法师光束原来**直连** `health.take_damage()`（绕过受击框）——
## 那样"减伤"就有两条路要改、迟早漂。现在所有伤害都从这里进：
##   ① **近战判定框**（`Hitbox`）→ `receive_hit()` → 这里
##   ② **弹丸**（`Bullet`）→ `receive_hit()` → 这里
##   ③ **法师光束**（`LaserBeam`）→ **直接调这里**（它不走 `receive_hit()`：光束没有"命中特效/音效"那套，
##      且 `Design/14 §8.4` 要求它按跳结算）✓
##   ④ **DOT / 爆炸**（`dot_source.gd` / `explosion.gd`）→ `receive_hit()` → 这里
## ⛔ **`take_damage()` 的签名一个字没改**（减伤在进它**之前**做完）。没绑 `health` 时**静默返回**
##（与 `receive_hit()` 同口径：缺绑定不该在玩法里炸）。
## ⚠【`task-74`】本函数**同时是小数池的唯一读写点**：`apply_reduction()` 收旧池、返回新池，
##   这里原样存回（⛔ 池不许在别处攒/花；`§6.5-d`）。
func apply_damage(amount: int, source_position: Vector2, is_crit: bool = false,
		knockback_power: float = 1.0, damage_kind: int = -1,
		from_family: StringName = &"") -> int:
	if health == null:
		return 0
	# 【`D-190`】族属抗性：只有**声明了族属**的攻击才查这张表（未声明 ⇒ 0，零漂移）
	var extra_percent := 0.0
	if not from_family.is_empty():
		extra_percent = float(family_damage_resist.get(from_family, 0.0))
	# 【`D-237`】按**伤害类型**的抗性（武士被动「久经磨练」）：键是 `DamageKind.Kind`。
	# ⚠ 与族属抗性叠加，都进同一条 `apply_reduction()`（⛔ 不许各自再乘一遍）。
	if damage_kind >= 0:
		extra_percent += float(damage_kind_resist.get(damage_kind, 0.0))
	# 【`D-317`】腐蚀：按比例削掉防御（只影响减伤，不改任何基础属性）
	var corr := 0.0
	if corrosion_until_ms > Time.get_ticks_msec():
		corr = clampf(corrosion_percent, 0.0, 0.9)
	var r := DamageKind.apply_reduction(
		damage_kind, amount, damage_reduction, damage_reduction_percent * (1.0 - corr),
		damage_reduction_pool, extra_percent, damage_taken_percent)
	damage_reduction_pool = float(r["pool"])
	var dealt := int(r["dealt"])
	last_damage_kind = damage_kind
	last_raw_amount = amount
	last_dealt_amount = dealt
	var landed := health.take_damage(dealt, source_position, is_crit, knockback_power)
	if landed:
		last_hit_count += 1
	# 【`D-317`】通知吸血等"按实扣血量"结算的效果（只在真的掉了血时通知）
	if dealt > 0 and dealt_hook.is_valid():
		dealt_hook.call(self, dealt, damage_kind)
	return dealt

## 【`D-317`】腐蚀：`percent` 比例的防御被抹掉，持续 `duration` 秒（取更强/更久）
func apply_corrosion(percent: float, duration: float) -> void:
	if percent <= 0.0 or duration <= 0.0:
		return
	var until := Time.get_ticks_msec() + int(duration * 1000.0)
	if percent >= corrosion_percent or corrosion_until_ms < Time.get_ticks_msec():
		corrosion_percent = clampf(percent, 0.0, 0.9)
	corrosion_until_ms = maxi(corrosion_until_ms, until)

## 浮空时是否还能被命中。
##
## 读的是**实体**（本受击框的父节点）上的 `airborne_hittable` ——
## "能不能被打中"是实体的属性，不是判定框的属性。
## 实体上没有这个字段时按 true 处理（只有玩家和敌人才有，将来的可破坏物可能不关心）。
func _can_be_hit_while_airborne() -> bool:
	var actor := get_parent()
	if actor == null:
		return true
	if not ("airborne_hittable" in actor) or bool(actor.airborne_hittable):
		return true
	# 只有"不允许浮空被命中"时才需要去查高度
	var vh := actor.get_node_or_null("VisualHeight") as VisualHeight
	return vh == null or not vh.is_airborne()
