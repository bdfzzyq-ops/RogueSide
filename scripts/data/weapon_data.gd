class_name WeaponData
extends Resource

## ============================================================================
## 武器数据
## ============================================================================
##
## 【为什么要有这个文件】
## 这是整个设计的枢纽。Record 02-001 / 02-011 / 02-013 / 05-001 全都要求
## "武器类型改写攻击表现" —— 那前提就是**攻击的所有参数必须从武器取，
## 绝不能写死在玩家脚本里**。否则每加一把武器就要改 player.gd，
## 加到第 5 把就没人敢动了。
##
## 【怎么改武器数值】改 WeaponLibrary 里对应的构造函数即可，
## 或者在编辑器里改这上面的 @export 默认值。
##
## 【以后怎么换成 .tres 资源文件】
## 把 WeaponLibrary.create() 改成 load("res://resources/xxx.tres") 就行，
## 所有调用方（WeaponHolder）一行都不用动。

enum Kind { RANGED, MELEE }

@export_group("标识")
@export var id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.RANGED
## 武器类型标签。角色特质用它做禁用判断（02-017），如武士 allowed = ["melee"]
@export var type_tag: String = "gun"

@export_group("通用")
@export var damage: int = 1
## 【`D-246`】武器品质（**只有武器**有；装备走 `EquipmentData.rarity` 那 6 档）。
## 0 普通 / 1 精良 / 2 高端 / 3 史诗 / 4 传说 / 5 神话（`WeaponLibrary.QUALITY_NAMES`；
## `D-257` 去掉了早期的「粗糙」档，`D-258` 补齐后三档）。
## ⚠ 只做**伤害**加成（`WeaponLibrary.quality_mult()`）：⛔ 不改显示名、⛔ 不改掉落表。
@export var quality: int = 0
## 射击间隔（秒）。近战武器是两次挥砍之间的最短间隔。
@export var fire_interval: float = 0.25
## true = 按住持续射击；false = 每点一次射一发
@export var automatic: bool = false
@export var crit_chance: float = 0.0
@export var crit_multiplier: float = 2.0
@export var knockback_power: float = 1.0
## 【`Design/16-武器数值规格.md:161` / 用户 2026-10-17 m08545】「不能移动中射击」
## —— 当前只有狙击枪为 true。**语义 = 按住开火键期间禁止移动**（举枪瞄准把人钉住，
## 松开立刻恢复；速度走 friction 自然收零）。⛔ 不是"移动中扣不动扳机"，
## ⛔ 也不是"减速 50%"那种软限制。落点在 `PlayerController::_tick_move()` 的 `_movement_locked`。
@export var requires_stationary: bool = false
## 【`Design/16-武器数值规格.md:162` / `Design/05:569/608`】**弱点倍率**（1.0 = 不做弱点判定）。
## 语义：命中敌人**头/胸**（`EnemyBase.weakspot_hit()` 的圆）时把这一发伤害乘上去，
## **再乘暴击**（`Design/16:27`：「0.25 暴击 × 弱点 +200% ⇒ 最高 ×6」⇒ 2 × 3 = 6）。
## ⚠ "+200%" = **×3**（伤害变成 3 倍），不是"额外 2 倍"——依据就是那条 ×6 的算式。
## 当前只有狙击枪 = 3.0（「狙击枪（及后续）」）。
@export var weakspot_multiplier: float = 1.0

## 【`D-225` 用户 2026-10-21】拿着这把武器时**关掉自动瞄准**：狙击要的是精确点杀，
## 辅助吸附会把准星从远处目标上掰开。默认 false（其余 12 把照旧吃辅助）。
@export var disables_auto_aim: bool = false

## 【`D-225`】拿着这把武器时**镜头以鼠标为中心**（同时保证玩家仍在屏幕内）。
## 狙击要看清远处，镜头钉在玩家身上只能看到半屏；默认 false。
@export var mouse_centered_camera: bool = false
## 【`Design/16:106`】**蓄力时长（秒）**：`0` = 不蓄力（普通枪，按下/按住就出膛）；
## `> 0` = **按住开火蓄力、松开出箭**（当前只有弓 = 0.65）。
## ⚠ 与 `automatic` 无关：蓄力武器**只看松开**，按住超过满蓄力也不会自动放箭（玩家自己控制节奏）。
@export var charge_time: float = 0.0
## 蓄满时的伤害（**`damage` 字段此时 = 轻射下限**，弓 = 3 / 蓄满 8）。
## ⚠ 伤害曲线 = **二次曲线 `ratio²`**：前段慢、后段猛（用户 2026-10-17 拍板，见 `damage_for_charge()`）：
## 这是 `Design/05-006 ④`「蓄满与未蓄满的伤害曲线」尚未由用户拍板时的**推荐默认**（现记入 `D-184`）。
@export var charge_max_damage: int = 0
## 武器主题色，用于子弹和刀光
@export var color: Color = Color(0.8, 0.85, 1.0)

@export_group("远程")
@export var bullet_speed: float = 620.0
@export var bullet_lifetime: float = 1.2
@export var bullets_per_shot: int = 1
## 总散布角（度）。6 发 × 15 度就是典型霰弹枪。
@export var spread_deg: float = 2.5
@export var bullet_size: Vector2 = Vector2(11, 4)
## 【task-23 / `Design/21 §B` 射手箭矢】**可选**的弹丸贴图。
## 为 `null` 时 = **行为与改前完全一致**（玩家所有枪械、以及任何没填的武器都走这条，
## 用 `bullet.tscn` 里那个按敌我切换的默认贴图）。
##
## 【为什么放在 `WeaponData` 而不是"在敌人脚本里按敌型名判断"】
## 弹丸长什么样是**武器的表现属性**（就像 `color` / `bullet_size` 一样）⇒ 放数据里，
## 敌人只要在 `_make_weapon()` 里填一次；**代码里没有任何"如果是射手就换贴图"的分支**
##（`Design/21 §B` 的硬要求：数据驱动、不许写死路径或敌型名判断）。
## ⚠ **只影响表现**：速度 / 伤害 / 判定 / lifetime / 可被消 **一个都不动**（`Design/21 §B`）。
@export var bullet_texture: Texture2D = null
## 后坐力：开火瞬间把玩家往反方向推一下。霰弹枪的"重量"就靠这个。
@export var recoil: float = 0.0
## 开火镜头震动强度（trauma）。
##
## 【C19】峰值单轴位移 = `shake² × 12 × 档位倍率`（标准档倍率 1.0）。
## 默认值从 `1.0` 降到 `0.4`：`1.0` 对应单发 ±12px、占了 360 高视口的 3.3%，
## 被用户判定"实在太大了"。**新武器忘了设这个字段时不应该默认抖得很厉害**，
## 所以默认取一个明显温和的值；要更猛自己往上写（上限见 `game.gd::SHAKE_CAP`）。
@export var shake: float = 0.4

@export_group("弹药与法力（`Design/01` 01-002-A / `DECISIONS.md` D-49）")
## 弹匣容量（发）。**0 = 不消耗弹药**（近战；将来的激光）⇒ HUD 不画弹药、`reload` 对它无效。
@export var magazine_size: int = 0
## 换弹总时长（秒）。`magazine_size > 0` 时必须 `> 0`（否则是配置错误，见 `validate_ammo_config()`）。
@export var reload_time: float = 0.0
## 是否走弹匣流程（显式声明 + 可读性）。
## ⚠ **实际判据统一为 `magazine_size > 0`**（见 `uses_magazine()`）—— 与 `Design/05-006:497`
## 的 `uses_ammo = false` 同名同义，**全库只有一个名字**。
@export var uses_ammo: bool = true
## 【**留钩子，有意的未接线**】魔法武器：走法力、**永不换弹**。默认 `false` = 现状行为。
## 本轮只落字段 + 配置自检，**不实现魔法流程**（`has_mana` 挂 `CharacterData`，见 B7）。
## 【`D-301`】武器技能：次要开火键（右键）触发的技能 id（空 = 没有技能）。
## 数值（次数/时长/冷却）由技能实现自己持有，⛔ 不在这里写死。
@export var skill_id: StringName = &""
@export var skill_cooldown: float = 8.0
## 【`D-302`】铁匠升级链：升到高端时替换成这把（空 = 原地升品质）。
@export var upgrade_to: StringName = &""
## 【`D-302`】能不能在铁匠升到高端（只有初始武器与指定的几把可以）。
@export var forge_upgradable: bool = false
## 【`D-303`】追踪延迟：发射后这么久才开始追踪（避免近距离几颗弹道叠在一起看不清）。
@export var homing_delay: float = 0.0
## 【`D-303`】次要技能「环弹」的颗数与追踪倍率。
@export var skill_orb_count: int = 9
## 【`D-302`】三环特效改金色（奥术手套）
@export var vfx_gold: bool = false
## 【`D-327`】奥术连击武器（奥术发射器 / 奥术手套）：玩家侧据此注入"秘术能量"命中钩子。
## ⛔ 不要再用 `id == "arcane_launcher"` 判 —— 升级后 id 变成 `arcane_gauntlet`，钩子会整条掉线。
@export var arcane_combo: bool = false
## 【`D-305`】命中附带毒：每秒伤害 / 持续跳数（0 = 不带毒）。祭祀法杖 = 3 / 3
## 【`D-306`】弹速加速度（px/s²）：> 0 时子弹边飞边加速（木制/宝石法杖「由慢到快」）
@export var bullet_accel: float = 0.0
## 【`D-309`】小数毒伤：每层每跳造成的**血量小数**（配合 `damage_frac_per_tick`，用于 0.5/s 这种小于 1 的毒）
@export var poison_frac: float = 0.0
## 【`D-309`/`D-332`】远程攻击音效 key（唯一出处 `WeaponLibrary.ATTACK_SFX`；默认 `fire`，祭祀法杖 `spray`）
@export var fire_sfx: StringName = &"fire"
## 【`D-332`】近战挥砍音效 key（唯一出处同上；默认 `melee`）。
## 与 `fire_sfx` 分开：挥砍与开火是两条播放路径（`WeaponHolder._begin_swing()` / `_fire_gun()`）。
@export var melee_sfx: StringName = &"melee"
@export var poison_dps: int = 0
@export var poison_ticks: int = 0

## 【`D-313`】锥形喷雾：为 true 时**不生成弹体**，改为玩家面前一块扇形区域持续结算
## （祭祀法杖）。半径/张角/结算间隔全在这里，`MistCone` 自己不拍数值。
@export var cone_spray: bool = false
@export var cone_radius: float = 150.0
@export var cone_half_deg: float = 26.0
@export var cone_tick: float = 0.25
@export var skill_homing_mult: float = 2.0
## 【`D-316`】武器技能的法力消耗（0 = 不耗蓝）。扣费在 `PlayerController.try_use_weapon_skill()`
## 派发**之前**（与开火的 `mana_cost` 分开：左键和右键是两笔账）。
@export var skill_mana_cost: int = 0
## 【`D-316`】命中给目标挂减速：百分比（0 = 不减）与持续时间（秒）。
@export var slow_on_hit: float = 0.0
@export var slow_on_hit_time: float = 0.0
## 【`D-316`】命中给目标打标记（meta 键名）与标记存活时间（秒）；用于"只对被标记目标生效"的技能。
## 【`D-321`】穿透：一颗弹丸最多再穿过几个敌人（0 = 命中即消失）
@export var pierce_count: int = 0
## 【`D-321`】倾泻弹匣时的射程倍率（内脏发射器 = 2 倍）
@export var dump_lifetime_mult: float = 2.0

@export var mark_id: StringName = &""
## 【`D-317`】命中腐蚀：削掉目标 `corrode_percent` 比例的防御，持续 `corrode_time` 秒
@export var corrode_percent: float = 0.0
@export var corrode_time: float = 0.0
## 【`D-317`】吸血：命中造成的真实伤害按 `lifesteal_percent` 回血（持续 `lifesteal_time` 秒的窗口）
@export var lifesteal_percent: float = 0.0
@export var lifesteal_time: float = 0.0
@export var mark_time: float = 0.0

@export var is_magic: bool = false
## 【`D-248`】每次开火消耗的法力点数（0 = 不耗蓝）。扣费时机 = **真的生成弹体那一刻**（`weapon_holder.gd::_fire_gun()` 开头），
## ⏔ 不在"起手"时扣：起手后可能被取消（换枪/没蓝/重置）。
@export var mana_cost: int = 0
## 【`D-248`】弱追踪：每秒最大转向角度（弧度），0 = 不追踪。
## 仅玩家弹丸会追踪（敌人的那些不给这两个值）。
@export var homing_turn: float = 0.0
## 【`D-248`】追踪搜索半径（像素）；超出这个距离就不转了。
@export var homing_range: float = 0.0
## 一次射击扣几发。⚠ **不是"每颗弹丸扣 1 发"**：霰弹枪 6 颗弹丸也只扣 1 发（规格 §A7）。
@export var ammo_per_shot: int = 1
## 【**留钩子，有意的未接线**】中断后是否保留换弹进度。本版一律 `false`（中断即从头）。
## 留字段是为了将来做"战术换弹"时不必再加字段。
@export var reload_keeps_progress: bool = false

@export_group("近战")
## 【task-43 / P4】攻击时的**突进距离**（px，0 = 不突进）。`Design/05-006:520`：
## 「刺剑**攻击时会朝向攻击方向移动**」。
## 【怎么用】只在前摇 + 判定窗口内位移，速度 = `lunge_px / (startup + active)`；
## ⚠ **数值 `Design/16` 没给** ⇒ 属**可调平衡项**（我取 24px：一刀约半个身位，明显但不等于冲刺）。
## ⚠ **纯位移**：范围/弧角/伤害一个字不动（`D-28` 判定 ≤ 视觉不受影响）。
## 【task-43 / P3】**次要开火模式**（`Design/05-006:566` + `E49①`）。默认"无次要模式"= 全字段 0/false。
## 有次要模式的武器（当前只有长柄枪 `spear`）由 `WeaponLibrary` 填这一组；
## ⚠ **刀光多边形与判定角从"当前生效的那一组"生成** ⇒ `D-28`（判定 ≤ 视觉）结构性成立。
@export var secondary_enabled: bool = false
@export var secondary_damage: int = 0
@export var secondary_startup: float = 0.0
@export var secondary_active: float = 0.0
@export var secondary_recovery: float = 0.0
@export var secondary_range: float = 0.0
@export var secondary_arc_deg: float = 0.0

## 有没有次要模式（远程枪本轮**只留接口**：默认 false）
func has_secondary() -> bool:
	return secondary_enabled

## 造一份"次要模式副本"：把次要那组参数覆盖到 `startup/active/recovery/range/arc/damage` 上。
## 【为什么用副本而不是加 `bool` 标志】`weapon_holder.tick()/_advance_swing()` 全部只读
## `_swing_weapon` 的这 6 个字段 ⇒ **副本一放进去，时间线/判定/刀光自动全部跟着走**，
## 一处都不用改（也不会出现"某个地方忘了看标志"）。
func secondary_variant() -> WeaponData:
	var c := duplicate() as WeaponData
	c.damage = secondary_damage
	c.attack_startup = secondary_startup
	c.attack_active = secondary_active
	c.attack_recovery = secondary_recovery
	c.melee_range = secondary_range
	c.melee_arc_deg = secondary_arc_deg
	c.fire_interval = c.total_attack_time()
	return c
@export var lunge_px: float = 0.0
@export var melee_range: float = 46.0
@export var melee_arc_deg: float = 110.0
@export var attack_startup: float = 0.06
@export var attack_active: float = 0.10
@export var attack_recovery: float = 0.16

func is_melee() -> bool:
	return kind == Kind.MELEE

## 是否走弹匣流程。**唯一判据**：`magazine_size > 0`
##（`uses_ammo` 只是显式声明 —— 两处判断会打架，所以只认这个函数）。
func uses_magazine() -> bool:
	return magazine_size > 0

## 【`Design/16:106`】是不是**蓄力武器**（弓）。唯一判据：`charge_time > 0`。
func is_charged() -> bool:
	return charge_time > 0.0

## 蓄力比例 `ratio`（0..1）对应的这一箭伤害。
## 曲线 = **二次**（`ratio²`）：**前段慢、后段猛** —— 用户 2026-10-17 选定的手感
##（`Design/05-006 ④` 那条"蓄满/未蓄满的伤害曲线"至此拍板，见 `D-184`）。
##   弓：0 → 3、0.25 → 3（3+5×0.0625=3.3）、0.5 → 4（3+5×0.25=4.25）、0.75 → 6、1.0 → 8。
## ⚠ 语义要点：**半蓄力只有 4 点**（线性会是 6）⇒ 逼玩家"要么别蓄、要么蓄满"，
##   短线点射不亏、长按才有收益；这正是"前段慢后段猛"想要的拉开感。
## ⚠ 只有弓这种"蓄满才高伤"的武器用它；普通枪 `is_charged()` 为 false ⇒ 直接返回 `damage`。
func damage_for_charge(ratio: float) -> int:
	if not is_charged():
		return damage
	var hi := charge_max_damage if charge_max_damage > 0 else damage
	var t := clampf(ratio, 0.0, 1.0)
	t = t * t                                  # ← 曲线本体：改这里 = 改手感
	return int(round(lerpf(float(damage), float(hi), t)))

## 弹药配置自检（规格 §A2 / §B7）。返回问题描述，空串 = 正常。
##
## 【为什么要有它】"弹匣配了、时长忘了配"这类错误**在运行时表现为按 R 没反应**（看起来像按键坏了），
## 而不是报错；`WeaponLibrary.create()` 会调它并 `push_warning`，把配置错误提前到加载时可见。
func validate_ammo_config() -> String:
	if is_magic and magazine_size > 0:
		return "is_magic=true 却配了 magazine_size=%d（魔法武器不换弹，应为 0）" % magazine_size
	if magazine_size > 0 and reload_time <= 0.0:
		return "magazine_size=%d 但 reload_time=%.2f（有弹匣就必须有换弹时长）" % [magazine_size, reload_time]
	if ammo_per_shot < 1:
		return "ammo_per_shot=%d（至少 1）" % ammo_per_shot
	return ""

## 一次近战攻击的总时长（前摇 + 判定 + 后摇）
func total_attack_time() -> float:
	return attack_startup + attack_active + attack_recovery
