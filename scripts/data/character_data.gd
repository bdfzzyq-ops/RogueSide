class_name CharacterData
extends Resource

## ============================================================================
## 角色定义
## ============================================================================
##
## Record 02-017 把角色能力分成三层。**这三层必须分开实现，不能混成一个列表**：
##
##   特质 trait        先天固有、不需解锁、不可被掉落替换  ← 本文件描述的就是它
##   主动技能          1 个，角色自带（v1 = 位移：闪现、翻滚）
##   被动技能          2 个，分阶段解锁（v1 未实现，留字段）
##
## 【为什么一定要分开】
## 混在一起的后果是：像"武士只能使用近战"这种**限制**会被当成可解锁、
## 可被掉落的对象，设计上立刻自相矛盾（Record 02-011 就踩过这个分类错误）。
##
## 【加一个新角色】
##   1. 在 all_ids() 和 create() 里注册
##   2. 写一个 _xxx() 构造函数
## 角色的初始武器、限制、补偿全在这一个函数里，一眼能看完。

@export_group("标识")
@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""

@export_group("特质（先天固有，不需解锁）")
## 允许使用的武器类型标签。空数组 = 不限制。武士 = ["melee"]
@export var allowed_weapon_types: Array[String] = []
## 近战武器能否削掉敌方子弹（武士特质的核心，02-011）
@export var melee_destroys_bullets: bool = false
## 近战伤害倍率（武士 = 1.6，作为"只能用近战"的补偿）
@export var melee_damage_multiplier: float = 1.0
## 移速倍率
@export var move_speed_multiplier: float = 1.0

## ============================================================
## 【H1、task-22】**法力 = 角色特质**（`Design/01` 01-002-A §B、`D-17`）
## ============================================================
## ⚠ **留钩子，有意的未接线**：本轮**只落字段**（默认值 = 现状行为），
## **不挂法力组件、不实装消耗与自回**、不画蓝条 —— 因为**现役两个角色都是 `has_mana = false`**
##（游侠 = 基准对照组、武士的补偿是近战 ×1.6 + 消弹幕，`character_data.gd:128-131`）。
## 法师角色尚未存在（C 表里的 `100/8/6/4` 是**建议初值、标"待调、先不进代码"**）。
## 将来接线的三个消费点已写在规格 §B8/E22：开火扣 `mana_per_shot`、`mana_regen_per_sec` 自回、
## `mana_on_kill` 击杀回蓝（外加 `mana_regen_delay` 防"边打边回"）。
@export_group("法力（角色特质；本轮只落字段）")
## 是否是"有法力条的角色"。`false` ⇒ 不挂法力、不画蓝条、魔法武器不可用（呼应 02-017）。
@export var has_mana: bool = false
## 法力上限（点）；`has_mana == false` 时必须为 0。
@export var max_mana: float = 0.0
## 每次射击扣固定值（**按扳机次数扣，不按弹丸数** —— 与 `ammo_per_shot` 同口径）。
@export var mana_per_shot: float = 0.0
## 自动缓慢回复（点/秒）
@export var mana_regen_per_sec: float = 0.0
## 击杀小额回蓝（鼓励进攻）
@export var mana_on_kill: float = 0.0
## 开火后暂停自回的时间（秒）—— 防"边打边回"抵消消耗
@export var mana_regen_delay: float = 0.8

@export_group("主动技能：位移（闪现、翻滚）")
## 位移距离。角色视觉 36px，所以 180 ≈ 5 个身位
@export var dash_distance: float = 180.0
@export var dash_duration: float = 0.16
@export var dash_cooldown: float = 1.0
## 位移结束后的伤害倍率。0.25 = 减伤 75%（02-013「位移后短暂高额减伤」）
@export var dash_damage_multiplier: float = 0.6
@export var dash_reduction_time: float = 0.9

@export_group("生命")
## 【task-29、`Design/02-020` + `D-110`②】**角色初始血量上限**（用户裁决：**武士 10、游侠 6**）。
## ⚠ **这是"基础上限"的唯一真值来源**：`player.gd::set_character()` 把它写进 `Health` 并回满
##（`game.gd` 的开局/换角色路径已经在调那个函数 ⇒ 不需要新调用点）。
## ⚠ `scenes/player.tscn` 的 `max_health = 6` 只是**场景默认、未选角色时的兜底**（保留、不删），
##   运行时**一律以本字段为准**。
## ⚠ 类型是 **`int`**（`current_health` 仍是 `float` —— `D-92`④ 的有意设计，不许"顺手统一成 float"）。
## ⚠ 装备的 `max_health +N` 是**在它之上的增量**（`player.gd::_apply_loadout_stats()`）
##   ⇒ **不要**改成"基数 + 加成"的覆盖式赋值（会抹掉房间回血、局内升级、测试抬高等别的来源）。
@export var max_health: int = 6

@export_group("开局")
@export var base_weapon_id: String = "pistol"

## 【`D-209`】该角色用的玩家美术根目录（多方向帧表）。默认 = 共用原版素材；
## 皮肤 = **整棵目录**换掉（离线调色，发色/肤色/轮廓不变），运行期只切根。
## 【`D-235`】主动技能：`dash` = 位移（现役两个角色），`lightning` = 召唤闪电劈最近的敌人（法师）。
## ⚠ 主动技能只有**一个**槽位（`Record 02-017`：特质、主动、被动三层分离，⛔ 不能合并成一张表）。
@export var active_skill: String = "dash"
## 【`D-235`】近战武器攻速倍率（1.0 = 无惩罚；法师 0.25 = 攻速 -75%）。
## ⚠ 只乘**近战**武器，远程/魔法不受影响（`player.gd` 每帧写进 `WeaponHolder.trait_melee_rate_mult`）。
@export var melee_fire_rate_mult: float = 1.0
## 【`D-236`】游侠特质「受伤后的无敌时间翻倍」：受击无敌时长倍数（1.0 = 不变，游侠 2.0）。
## 消费点 = `player.gd::set_character()`、`reset_run_bonuses()` 写 `Health.invincible_time`。
@export var invincible_multiplier: float = 1.0
## 【`D-236`】游侠被动「经验老道」：局内经验获取加成（0.05 = +5%）。
## 消费点 = `game.gd::_gain_run_exp()`，⛔ 不要直接改 `RunUpgrades.add_exp()`（升级曲线是全局的）。
@export var exp_bonus: float = 0.0
## 【`D-237`】武士被动「久经磨练」：按**伤害类型**减伤（0.10 = 受该类伤害 −10%）。
## 消费点 = `player.gd::_apply_loadout_stats()` 写 `Hurtbox.damage_kind_resist`（每帧重写）。
@export var resist_melee_pct: float = 0.0
@export var resist_ranged_pct: float = 0.0
## 【`D-237`】武士被动二档「受伤后 3 秒内造成伤害 +75%」：0.75 = +75%（0 = 无此被动）。
@export var rage_damage: float = 0.0

## 【`D-235`、`D-244`】法力强化（被动）：拿**非法术的远程武器**时，用法力换射速/换弹。
## `mana_boost_fire`、`mana_boost_reload` 是**升级前一档**的加成比例（0.05 = +5%）；
## `mana_drain_per_sec` 是**"射击窗口内"每秒扣的法力**（含前摇后摇，⛔ 不是"每发一次"，
## 否则单点能省蓝）。升级后一档由 `PlayerController.mana_boost_values()` 按下面三个
## `MANA_T2_*` 系数算出来（⛔ 不要在这里再存一份升后的值，否则两处必然漂移）。
## 【`D-244` 用户 2026-10-23 口径】升前 +5%、+10%、20 点每秒；升后 +10%、+20%、10 点每秒。
const MANA_T2_FIRE_MULT: float = 2.0
const MANA_T2_RELOAD_MULT: float = 2.0
const MANA_T2_DRAIN_MULT: float = 0.5
## 【`D-244`】手持**法术武器**（`type_tag == "magic"`）时的法力恢复加成：升前 +15%、升后 +25%。
const MANA_REGEN_BONUS_T1: float = 0.15
const MANA_REGEN_BONUS_T2: float = 0.25
@export var mana_boost_fire: float = 0.0
@export var mana_boost_reload: float = 0.0
@export var mana_drain_per_sec: float = 0.0
## 1 = 升级前，2 = 升级后（第二档数值 + 主动技能击杀回 CD）。
@export var mana_passive_tier: int = 1

@export var anim_dir_root: String = "res://assets/animframes"

## 【H1、task-22 §B7】便捷读取：这个角色有没有法力条。
## ⚠ **真正的门槛仍是 `can_use(weapon)`**（魔法武器靠 `type_tag = "magic"` 走 02-012 的过滤链）
## —— 这里只是给 UI/HUD 一个语义清晰的读法，**不要**用它替代可用性判断（两处判断会打架）。
func can_use_magic() -> bool:
	return has_mana

## 角色特质限制的查询入口。掉落/拾取/换武器都走这里，不要各写各的判断。
func can_use(weapon: WeaponData) -> bool:
	if weapon == null:
		return false
	if allowed_weapon_types.is_empty():
		return true
	return weapon.type_tag in allowed_weapon_types

## 【`D-269`】**角色根本拿不了**的武器（比 `can_use()` 更严）：
## `can_use()` 只管 `allowed_weapon_types`，而**没有法力条的角色**（游侠/武士）
## `allowed_weapon_types` 是空数组 ⇒ 机制上"什么都能捡"，但法术武器对他们没有意义
## （用户 2026-10-24：「无法力条角色掉落法杖时自动转化为金币」）。
## 掉落生成、宝箱发放都先问这个；⛔ 别在调用点各写一遍 `is_magic and not has_mana`。
func cannot_wield(weapon: WeaponData) -> bool:
	if weapon == null:
		return true
	if weapon.is_magic and not can_use_magic():
		return true
	return not can_use(weapon)

## 特质摘要，供**角色选择界面**显示。
##
## 【为什么从字段推导而不是在 UI 里写死文案】
## Record D9 明确：「特质**必须显示**在角色选择界面」，玩家选角色时就要看到"限制与补偿"。
## 如果 UI 里写一份"武士：只能用近战"的固定文案，那么改了角色的数值之后，
## **UI 会继续显示旧说法** —— 玩家看到的和实际生效的不一致，这是最坏的一类 bug。
## 从字段推导就永远不会不一致。
## 【`D-263`】`tier` = 当前局外等级档（1 或 2）。用户口径：文案只显示**这一档**的数值，
## ⛔ 不写「20/10」这种两档并列——玩家看自己的面板，只想知道现在是多少。
func trait_lines(tier: int = 1) -> Array[String]:
	var out: Array[String] = []
	if not allowed_weapon_types.is_empty():
		out.append("限制：只能用%s" % _weapon_type_text())
	if melee_destroys_bullets:
		out.append("补偿：近战可削掉子弹")
	if not is_equal_approx(melee_damage_multiplier, 1.0):
		out.append("补偿：近战伤害 ×%.1f" % melee_damage_multiplier)
	if not is_equal_approx(move_speed_multiplier, 1.0):
		out.append("补偿：移速 ×%.2f" % move_speed_multiplier)
	# 【`D-235`】法力角色：蓝条 + 近战攻速惩罚都要在选人界面看得到（Record D9）
	if has_mana:
		out.append("法力：%.0f 点（随局外等级 +10/级）" % max_mana)
		# 【`D-244`】两档都写出来（详细档才显示数值；大致档由 `lobby._short_text_lines()` 负责）
		var t2 := tier >= 2
		var regen := MANA_REGEN_BONUS_T2 if t2 else MANA_REGEN_BONUS_T1
		var fire := mana_boost_fire * (MANA_T2_FIRE_MULT if t2 else 1.0)
		var reload := mana_boost_reload * (MANA_T2_RELOAD_MULT if t2 else 1.0)
		var drain := mana_drain_per_sec * (MANA_T2_DRAIN_MULT if t2 else 1.0)
		out.append("被动：法术武器回蓝 +%.0f%%；非法术远程武器 射速 +%.0f%%、换弹 +%.0f%%、耗 %.0f 点每秒（射击窗口内）" % [
			regen * 100.0, fire * 100.0, reload * 100.0, drain])
	if melee_fire_rate_mult < 0.999:
		out.append("限制：近战攻速 ×%.2f" % melee_fire_rate_mult)
	# 【`D-236`】游侠：特质、主动、被动三层都要在选人界面看得到（Record 02-017）
	if invincible_multiplier > 1.0:
		out.append("特质：受伤后无敌时间 ×%.1f" % invincible_multiplier)
	if exp_bonus > 0.0:
		out.append("被动：局内经验 +%.0f%%" % (exp_bonus * 100.0))
	# 【`D-237`】武士：按伤害类型减伤 + 受伤后增伤
	if resist_melee_pct > 0.0:
		out.append("被动：受近战伤害 −%.0f%%、受远程伤害 −%.0f%%" % [
			resist_melee_pct * 100.0, resist_ranged_pct * 100.0])
	if rage_damage > 0.0 and tier >= 2:
		out.append("被动：受伤后 %.0f 秒内造成伤害 +%.0f%%" % [3.0, rage_damage * 100.0])
	if out.is_empty():
		out.append("无限制（基准角色）")
	return out

func _weapon_type_text() -> String:
	# `magic` 是 `WeaponData.type_tag` 预留的类型（规格 §B7/F-6），先给它一个中文名，
	# 将来法师角色的 `trait_lines()` 才不会显示成生英文。
	var names := {"melee": "近战", "gun": "远程", "magic": "魔法"}
	var parts := PackedStringArray()
	for t in allowed_weapon_types:
		parts.append(String(names.get(t, t)))
	return "／".join(parts)

# ============================================================ 角色库
# 原型阶段先放两个：一个无限制的基准角色，一个带限制的武士。
# 正式版这里应该改为读取局外解锁数据（Record 02-008）。

static func all_ids() -> Array[String]:
	return ["ranger", "samurai", "mage"]

static func create(id: String) -> CharacterData:
	match id:
		"ranger":
			return _ranger()
		"samurai":
			return _samurai()
		"mage":
			return _mage()
		_:
			push_error("[CharacterData] 未知角色 id：%s" % id)
			return _ranger()

## 游侠：基准角色，全武器通用、无限制。用来当"对照组"。
static func _ranger() -> CharacterData:
	var c := CharacterData.new()
	c.id = "ranger"
	c.display_name = "游侠"
	c.description = "全武器通用，无限制"
	c.allowed_weapon_types = []
	c.melee_destroys_bullets = false
	c.melee_damage_multiplier = 1.0
	c.move_speed_multiplier = 1.0
	# 【`D-245`】游侠初始武器 = 奥术发射器（用户 2026-10-23 口径）
	c.base_weapon_id = "arcane_launcher"
	# 【task-29、`Design/02-020`】游侠 = 基准角色 ⇒ **6 血**（= 现状基线，第 1 关画面/手感不变）
	c.max_health = 6
	c.dash_damage_multiplier = 0.55
	c.dash_reduction_time = 0.9
	# 【H1、task-22】**无蓝条**：基准角色刻意不带法力（规格 C 表 ranger 行）
	c.has_mana = false
	c.max_mana = 0.0
	# 【`D-236`】特质 = 受伤后无敌时间翻倍；主动 = 聚精会神；被动 = 经验老道
	c.invincible_multiplier = 2.0
	c.active_skill = "focus"
	c.exp_bonus = 0.05
	# 【`D-209`】游侠皮肤 = 校园 JK（藏青水手 + 红领结）
	# 【D-210】皮肤改成抽奖解锁 ⇒ 角色默认外观 = 原版帧表（装备皮肤由 game.gd 施加）
	return c

## 武士：Record 02-011 的示范案例。四项能力全部属于「特质」。
##   限制   只能使用近战武器
##   补偿 1 近战可消弹幕
##   补偿 2 近战伤害更高
##   补偿 3 移速略高（贴身作战需要）
static func _samurai() -> CharacterData:
	var c := CharacterData.new()
	c.id = "samurai"
	c.display_name = "武士"
	c.description = "只能用近战；近战可消弹幕、伤害更高"
	c.allowed_weapon_types = ["melee"]
	c.melee_destroys_bullets = true
	c.melee_damage_multiplier = 1.6
	c.move_speed_multiplier = 1.2
	c.base_weapon_id = "training_wood"   # 【`D-247`】训练木剑
	# 【task-29、`Design/02-020` + `D-110`②】武士 = **10 血**（用"只能用近战 + 必须贴脸"换来的容错）
	c.max_health = 10
	c.dash_damage_multiplier = 0.25
	c.dash_reduction_time = 1.0
	# 【H1、task-22】**无蓝条**：武士的补偿已经给足（近战 ×1.6 + 消弹幕），**不要再加法力**
	# —— 规格 C 表 samurai 行明确写了这一条。
	c.has_mana = false
	c.max_mana = 0.0
	# 【`D-237`】主动 = 会心一击（冲刺斩，⛔ 不是位移技能）；被动 = 久经磨练（按类型减伤）
	c.active_skill = "strike"
	c.resist_melee_pct = 0.10
	c.resist_ranged_pct = 0.05
	c.rage_damage = 0.75
	# 【`D-209`】武士皮肤 = 蕾丝忍者（近黑 + 白蕾丝边 + 紫饰带）
	# 【D-210】默认外观 = 原版；蕾丝忍者皮肤见 Skins.LIST
	return c

## 【`D-235`】法师：初始血 4（最脆）、法力条 100、近战攻速 -75%（惩罚换法力强度）。
## 主动技能 = 闪电（⛔ 不是位移）；被动 = 拿非法术远程武器时用法力换射速/换弹。
static func _mage() -> CharacterData:
	var c := CharacterData.new()
	c.id = "mage"
	c.display_name = "法师"
	c.description = "拿命换输出的法力角色：血最少，近战打不快，但远程能用法力换射速。"
	c.allowed_weapon_types = []          # 什么都能拿（近战吃 -75% 攻速惩罚）
	c.melee_destroys_bullets = false
	c.melee_damage_multiplier = 1.0
	c.move_speed_multiplier = 1.0
	c.max_health = 4                     # 用户 2026-10-23 口径：初始血量 4
	# 【`D-248`】法师开局 = 木制法杖（三发弱追踪，每发扣 5 法力）
	c.base_weapon_id = "wooden_staff"
	c.dash_damage_multiplier = 0.55
	c.dash_reduction_time = 0.9
	c.has_mana = true
	c.max_mana = 100.0                   # 用户口径：初始 100，随等级提升（`max_mana_for_level()`）
	c.mana_per_shot = 0.0
	c.mana_regen_per_sec = 6.0           # 自回（C 表建议 6/秒；用户没给，先按建议值）
	c.mana_on_kill = 0.0
	c.mana_regen_delay = 0.8
	c.active_skill = "lightning"
	c.melee_fire_rate_mult = 0.25        # 用户口径：近战攻速 -75%
	# 【`D-244`】升前一档：射速 +5%、换弹 +10%、20 点每秒；升后由 `MANA_T2_*` 推（+10%、+20%、10）
	c.mana_boost_fire = 0.05
	c.mana_boost_reload = 0.10
	c.mana_drain_per_sec = 20.0
	c.anim_dir_root = "res://assets/animframes"
	return c
