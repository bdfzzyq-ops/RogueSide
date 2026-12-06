class_name WeaponLibrary
extends RefCounted

## ============================================================================
## 武器库
## ============================================================================
##
## 【职责】把字符串 id 变成 WeaponData 实例。全部武器定义集中在这一个文件里，
## 想调数值只来这里，不用翻遍工程。
##
## 【尺寸基准】《美术规范》§4.1：zoom = 1.0 ⇒ **1 世界单位 = 1 画布像素**。
## 所以下面的数字直接就是屏幕像素，不需要再乘任何系数。
##   角色视觉 36px / 判定 28px / 子弹视觉 8~12px
##   近战范围 68px ≈ 角色身高的 1.9 倍，视觉上像"一刀扫过去"
## 改尺度时这里要整体跟着改（见 制作指南.md 10.0 的重标定清单）。
##
## 【子弹视觉】素材 `spr_bullet_*.png` 是 16×16，而规范预算 8~12px。
## 程序**不做缩放**（缩放会破坏像素完美），所以当前子弹实际显示 16px，
## 略超预算但满足"硬下限 8px"。素材重出到 12×12 后这里不用改。
## `bullet_size` 只用来定**碰撞体**尺寸。
##
## 【加一把新武器】
##   1. 在 all_ids() 里加上 id
##   2. 在 create() 的 match 里加一个分支
##   3. 照着下面的例子写一个 _xxx() 构造函数
## 其它任何文件都不用改 —— 武器槽、开火、子弹全都读 WeaponData。

## 【`D-246`】武器品质：**武器专用**的四档（装备那 6 档是 `EquipmentData.RARITY_LABELS`）。
## 用户 2026-10-24 口径纠正：**没有「粗糙」这一档**（那是早期版本说法的混淆）——
## 初始武器一律「普通」，休息区铁匠可升到「高端」。
const QUALITY_NAMES: Array[String] = ["普通", "精良", "高端", "史诗", "传说", "神话"]
## 品质 = 纯伤害倍率（`D-246` 自定值，见 `Q42`）：⛔ 不再加别的词条。
## 【`D-258`】后三档（史诗 / 传说 / 神话）沿用装备品质的尾段倍率 1.75 / 2.10 / 2.50，
## 保证"武器品质"和"装备品质"从第 4 档起口径一致；前三档保持 1.00 / 1.20 / 1.50 不动。
const QUALITY_DAMAGE_MULT: Array[float] = [1.00, 1.20, 1.50, 1.75, 2.10, 2.50]
## 品质表的上限 = 神话（`D-258`）
const QUALITY_CAP: int = 5
## 【`D-258`】铁匠「升级」当前只能升到「高端」——史诗~神话暂时没有产出渠道
## （价格曲线与掉落来源都还没设计，见 `Q53`）。⛔ 别把这两个常量合并。
const FORGE_MAX_QUALITY: int = 2

static func quality_name(q: int) -> String:
	return QUALITY_NAMES[clampi(q, 0, QUALITY_NAMES.size() - 1)]

static func quality_mult(q: int) -> float:
	return QUALITY_DAMAGE_MULT[clampi(q, 0, QUALITY_DAMAGE_MULT.size() - 1)]

## 【`D-255`】带品质的名字：**普通（0）不加后缀**（初始武器 / 商店 / F12 都还是 0 ⇒ 显示不变），
## 掉落与宝箱掷出的 1~2 档才补「（普通）」「（精良）」——玩家要能在地上一眼分出品质。
static func display_full(w: WeaponData) -> String:
	if w == null:
		return ""
	if w.quality <= 0:
		return w.display_name
	return "%s（%s）" % [w.display_name, quality_name(w.quality)]

## 【`D-256`】悬停 / 详情用的多行属性（数字全部从 `WeaponData` 读，⛔ 不另抄一份）。
static func stat_lines(w: WeaponData) -> Array[String]:
	var out: Array[String] = []
	if w == null:
		return out
	out.append(display_full(w))
	var kind := "枪械"
	if w.type_tag == "melee":
		kind = "近战"
	elif w.type_tag == "bow":
		kind = "弓"
	elif w.type_tag == "magic":
		kind = "法术"
	out.append("类别：%s｜%s" % [kind, "近战" if w.kind == WeaponData.Kind.MELEE else "远程"])
	if w.kind == WeaponData.Kind.MELEE:
		out.append("伤害 %d｜前摇 %.2fs｜范围 %.0fpx｜扇形 %.0f°" % [w.damage, w.attack_startup, w.melee_range, w.melee_arc_deg])
	else:
		out.append("伤害 %d%s｜间隔 %.2fs｜弹速 %.0f" % [w.damage, (" ×%d 发" % w.bullets_per_shot) if w.bullets_per_shot > 1 else "", w.fire_interval, w.bullet_speed])
		out.append("散布 %.1f°｜暴击 %d%%（×%.1f）" % [w.spread_deg, int(round(w.crit_chance * 100.0)), w.crit_multiplier])
	if w.magazine_size > 0:
		out.append("弹匣 %d 发｜换弹 %.2fs" % [w.magazine_size, w.reload_time])
	else:
		out.append("无需换弹")
	if w.charge_time > 0.0:
		out.append("蓄力 %.2fs ⇒ 满蓄 %d 伤害" % [w.charge_time, w.charge_max_damage])
	var extra: Array[String] = []
	if w.automatic:
		extra.append("全自动")
	if w.requires_stationary:
		extra.append("需站定")
	if w.disables_auto_aim:
		extra.append("无辅助瞄准")
	if w.weakspot_multiplier > 1.0:
		extra.append("弱点 ×%.0f" % w.weakspot_multiplier)
	if w.mana_cost > 0:
		extra.append("每发耗蓝 %d" % w.mana_cost)
	if w.homing_turn > 0.0:
		extra.append("弱追踪")
	if w.lunge_px > 0.0:
		extra.append("突进 %.0fpx" % w.lunge_px)
	if not extra.is_empty():
		out.append("特性：" + "、".join(extra))
	if w.quality > 0:
		out.append("品质：%s（伤害 ×%.2f）" % [quality_name(w.quality), quality_mult(w.quality)])
	return out

## 【`D-325`】升级链产物的 id（只能由铁匠升上来，不进 `all_ids` / 掉落池）。
## 开发者模式要把它们也摆出来——用户 2026-10-25：「开发者模式中没有升级后的初始武器」。
static func upgrade_only_ids() -> Array[String]:
	return ["arcane_gauntlet", "gem_staff"]

## 【`D-325`】开发者模式摆放用的全集 = 全部可掉落/初始武器 + 升级链产物。
## ⛔ 只有开发模式用它：正常掉落仍走 `drop_ids_for_stage()`。
static func dev_ids() -> Array[String]:
	var out: Array[String] = all_ids()
	for id in upgrade_only_ids():
		if not out.has(id):
			out.append(id)
	return out

static func all_ids() -> Array[String]:
	# ⚠【task-34 / S1】后 9 把是**组长出的新武器素材**（`AI-post/<id>_held.png` 手持图已就位），
	# 但**数值尚未由设计定案** ⇒ `create()` 里给的是**占位数值**并标注「待设计定」。
	# 它们现在的作用是"能在开发者模式里拿在手上试手感"，**不是平衡后的数值**。
	return ["pistol", "smg", "shotgun", "katana",
		"sword", "dagger", "rapier", "spear", "bow", "rifle", "sniper", "laser", "staff",
		"arcane_launcher",
		"training_wood",
		"wooden_staff",
		"goblin_short_sword", "goblin_spear", "goblin_bow", "goblin_shaman_staff",
		# 【`D-316`/`D-317`】第二关（沙漠）掉落：木乃伊法杖 / 木乃伊断肢
		"mummy_staff", "mummy_limb",
		# 【`D-321`】第二关：内脏发射器（霰弹 · 穿透 · 倾泻弹匣）
		"viscera_launcher"]

## 【`D-330`】所有**玩家武器**的弹体贴图（唯一出处）。用户 2026-10-25：
## 「所有的武器弹体都改成独有的」⇒ 每把武器一支专属弹体，路径两两不同。
## ⚠ 只覆盖玩家武器；敌人弓箭由 `enemy_ranged.gd` 的场景参数注入（`spr_arrow_enemy.png`），不在这张表里。
## ⚠ 木制法杖 / 宝石法杖各有一张法球图（用户点名）；内脏发射器是血肉弹。
## ⚠ 祭祀法杖走锥形喷雾、不生成弹体，但字段沿用（`MistCone` 表现仍读 mist 图）。
## ⚠ 改这里 = 改所有玩家武器的弹体外观；⛔ 不要在工厂函数里再写一份 `load()` 路径。
const BULLET_TEXTURES := {
	"pistol": "res://assets/sprites/spr_bullet_pistol.png",
	"smg": "res://assets/sprites/spr_bullet_smg.png",
	"shotgun": "res://assets/sprites/spr_bullet_shotgun.png",
	"rifle": "res://assets/sprites/spr_bullet_rifle.png",
	"sniper": "res://assets/sprites/spr_bullet_sniper.png",
	"laser": "res://assets/sprites/spr_bullet_laser.png",
	"staff": "res://assets/sprites/spr_bullet_staff.png",
	"arcane_launcher": "res://assets/sprites/spr_bullet_arcane_launcher.png",
	"arcane_gauntlet": "res://assets/sprites/spr_bullet_arcane_gauntlet.png",
	"bow": "res://assets/sprites/spr_bullet_bow.png",
	"goblin_bow": "res://assets/sprites/spr_bullet_goblin_bow.png",
	"wooden_staff": "res://assets/sprites/spr_bullet_wooden_staff.png",
	"gem_staff": "res://assets/sprites/spr_bullet_gem_staff.png",
	"viscera_launcher": "res://assets/sprites/spr_bullet_viscera_launcher.png",
	"mummy_staff": "res://assets/sprites/spr_bandage.png",
	"goblin_shaman_staff": "res://assets/sprites/spr_shaman_mist.png",
}

## 【`D-332`】所有**玩家武器**的攻击音效 key（唯一出处）。用户 2026-10-25：
## 「武器的攻击音效每一把武器也都尽量选择不同的」⇒ 25 把武器 25 个 key（两两不同）。
## ⚠ 只覆盖玩家武器；敌人射箭 / 法师光束用自己的 key（`arrow` / `laser`），不在这张表里。
## ⚠ 近战写进 `WeaponData.melee_sfx`、远程写进 `fire_sfx`（由 `create()` 分流）。
## ⚠ 祭祀法杖是锥形喷雾：仍是 `spray`（`weapon_holder.gd::_tick_mist()` 按固定间隔续播）。
## ⚠ 改这里 = 改所有玩家武器的攻击音色；⛔ 不要在工厂函数里再写 `fire_sfx` 字面量。
const ATTACK_SFX := {
	"pistol": "fire",
	"smg": "fire_smg",
	"shotgun": "fire_shotgun",
	"rifle": "fire_rifle",
	"sniper": "fire_sniper",
	"laser": "fire_laser",
	"staff": "fire_staff",
	"arcane_launcher": "fire_arcane_launcher",
	"arcane_gauntlet": "fire_arcane_gauntlet",
	"bow": "fire_bow",
	"goblin_bow": "fire_goblin_bow",
	"wooden_staff": "fire_wooden_staff",
	"gem_staff": "fire_gem_staff",
	"mummy_staff": "fire_mummy_staff",
	"viscera_launcher": "fire_viscera_launcher",
	"goblin_shaman_staff": "spray",
	"katana": "melee_katana",
	"sword": "melee_sword",
	"dagger": "melee_dagger",
	"rapier": "melee_rapier",
	"spear": "melee_spear",
	"training_wood": "melee_training_wood",
	"goblin_short_sword": "melee_goblin_short_sword",
	"goblin_spear": "melee_goblin_spear",
	"mummy_limb": "melee_mummy_limb",
}


## 造一把武器。
##
## 【H1 / task-22 追加】建完**立刻做弹药配置自检**（`WeaponData.validate_ammo_config()`）：
## "弹匣配了、换弹时长忘了配"在运行时只表现为"按 R 没反应"，看起来像按键坏了；
## 在这里 `push_warning` 能把它提前到加载时可见。
static func create(id: String) -> WeaponData:
	var w := _make(id)
	if w != null:
		# 【`D-330`】弹体贴图统一由 `BULLET_TEXTURES` 下发（唯一出处；工厂里不再写 `load()` 路径）
		if BULLET_TEXTURES.has(id):
			w.bullet_texture = load(BULLET_TEXTURES[id])
		# 【`D-332`】攻击音效统一由 `ATTACK_SFX` 下发（唯一出处；工厂里不再写 `fire_sfx` 字面量）
		if ATTACK_SFX.has(id):
			var sfx_key := StringName(ATTACK_SFX[id])
			if w.is_melee():
				w.melee_sfx = sfx_key
			else:
				w.fire_sfx = sfx_key
		var problem := w.validate_ammo_config()
		if not problem.is_empty():
			push_warning("[WeaponLibrary] %s 的弹药配置有问题：%s" % [id, problem])
	return w

static func _make(id: String) -> WeaponData:
	match id:
		"pistol":
			return _pistol()
		# 【`D-245`】游侠初始武器（用户 2026-10-23 口径）
		"arcane_launcher":
			return _arcane_launcher()
		"training_wood":
			return _training_wood()
		"wooden_staff":
			return _wooden_staff()
		"goblin_short_sword":
			return _goblin_short_sword()
		"goblin_spear":
			return _goblin_spear()
		"goblin_bow":
			return _goblin_bow()
		"goblin_shaman_staff":
			return _goblin_shaman_staff()
		"mummy_staff":
			return _mummy_staff()
		"mummy_limb":
			return _mummy_limb()
		"viscera_launcher":
			return _viscera_launcher()
		"smg":
			return _smg()
		"shotgun":
			return _shotgun()
		"katana":
			return _katana()
		# 【`D-302`】铁匠升级链产物：只能由初始武器升上来，⛔ 不进 `all_ids`（不进掉落池）
		"arcane_gauntlet":
			return _arcane_gauntlet()
		"gem_staff":
			return _gem_staff()
		# 【task-34 / S1 接线 · task-37 / V1 数值】9 把新武器：数值照 `Design/16-武器数值规格.md`
		# ⚠ 每把的注释里列清"**哪些机制填了也还不生效**"（规格 §4 的 8 项），别让人以为已经有那些玩法。
		"sword":
			return _sword()
		"dagger":
			return _dagger()
		"rapier":
			return _rapier()
		"spear":
			return _spear()
		"bow":
			return _bow()
		"rifle":
			return _rifle()
		"sniper":
			return _sniper()
		"laser":
			return _laser()
		"staff":
			return _staff()
		_:
			push_error("[WeaponLibrary] 未知武器 id：%s" % id)
			return _pistol()

# ============================================================ 新武器（`Design/16` §1 近战）
## 数值的**唯一来源** = `Design/16-武器数值规格.md`（2026-10-09 由设计给出，本文照抄）。
## ⚠ **规格没给的字段**（`bullet_speed`/`bullet_lifetime`/`recoil`/`knockback_power`/`shake`/`color`）
## 沿用"新武器占位"的一套（见文件尾 `_new_weapon_defaults()`）—— **不要把它们当平衡结论**。

## 剑（基准近战，**快 + 中等范围 + 窄弧**）。
## ⚠ 未实现：无（剑本身没有专属机制；规格里它只作"基准"）。
static func _sword() -> WeaponData:
	var w := _new_melee("sword", "长剑", 5, 0.05, 0.09, 0.14, 72.0, 30.0, 0.15)
	# 【task-42 / `Design/26 §2.2-A`】逐攻击上抛力度（`v_eff = 300 p`、峰值 `50 p²`）：
	# 剑 = **0.75** ⇒ 峰值 28.1px（中档）
	w.knockback_power = 0.75
	return w

## 匕首（**最快 + 最短范围 + 最窄弧**）。
## ⚠ **未实现：背刺**（背后 216° 内 ×2.0，`E61` / 规格 §4）—— 现在从背后砍也是 3 点。
static func _dagger() -> WeaponData:
	var w := _new_melee("dagger", "匕首", 3, 0.03, 0.06, 0.10, 68.0, 5.0, 0.20)
	# 【task-42 / `Design/26 §2.2-A`】匕首 = **0.55** ⇒ 峰值 15.1px（**最轻**：最快的一把推得最近）
	w.knockback_power = 0.55
	return w

## 刺剑（长范围 + 极窄弧 + 快）。
## ⚠ **未实现：攻击时朝攻击方向位移（突进）** —— 现在站着不动地戳。
static func _rapier() -> WeaponData:
	var w := _new_melee("rapier", "刺剑", 4, 0.04, 0.08, 0.12, 96.0, 10.0, 0.15)
	# 【task-43 / P4】突进 24px（`Design/05-006:520` 的"攻击时朝攻击方向移动"）；
	# ⚠ 数值规格没给 ⇒ 24px 是**可调平衡项**（约半个身位），要改只改这一个数。
	w.lunge_px = 24.0
	# 【task-42 / `Design/26 §2.2-A`】刺剑 = **0.71** ⇒ 峰值 25.2px（中档）
	w.knockback_power = 0.71
	return w

## 长柄枪（**双模式**：主要键 = 戳刺）。
## ⚠ **未实现：`secondary_fire` 输入动作 ⇒ 挥劈模式**（规格 §4 第 1 行）。本函数填的是**戳刺**：
##   伤害 6 / 0.05·0.09·0.15 / 范围 96 / 弧 10°；
##   待立项后挥劈为：伤害 7 / 0.10·0.16·0.24 / 范围 76 / 弧 **270°**（同切换模式，不是第二把武器）。
static func _spear() -> WeaponData:
	var w := _new_melee("spear", "长枪", 6, 0.05, 0.09, 0.15, 96.0, 10.0, 0.15)
	# 【task-42 / `Design/26 §2.2-A`】**戳刺** = **1.10** ⇒ 峰值 60.5px（最重档）
	# ⚠ **挥劈**（次要模式）另有 **1.18**（峰值 69.6px = 本规格最重的一击）——
	#   它走 `SECONDARY_KNOCKBACK` 表 + `player.gd::_apply_melee_stats()`（理由见那里的注释）。
	w.knockback_power = 1.10
	# 【task-43 / P3 双模式】主键 = **戳刺**（上面这组）；次键 = **挥劈**（下面这组）。
	# ⚠ 与规格一致：挥劈 伤害 7 / 0.10·0.16·0.24 / 范围 76 / **弧 270°**
	#（270° 接近半圆 ⇒ 是"横扫"，代价是慢：整刀 0.50s vs 戳刺 0.29s）。
	w.secondary_enabled = true
	w.secondary_damage = 7
	# 【task-23 / `Design/21 §1.3`】挥劈本来就是 0.10 抬手 ⇒ "可读档"折算对它**是恒等变换**
	#（0.24 的收招一秒不扣）。仍走同一个函数，免得将来改数值时漏掉这条口径。
	var sec := _readable_melee_window(0.10, 0.24)
	w.secondary_startup = sec.x
	w.secondary_active = 0.16
	w.secondary_recovery = sec.y
	w.secondary_range = 76.0
	w.secondary_arc_deg = 270.0
	return w

## 【task-42 / `Design/26 §2.2-A`】**次要模式（挥劈）的上抛/击退力度**。
##
## 【为什么需要这张表】`WeaponData.secondary_variant()` **不搬运 `knockback_power`**
##（它只管 三段 / 范围 / 弧角 / 伤害）⇒ 挥劈若沿用主模式的 `p`，"戳刺 1.10 / **挥劈 1.18**"
## 这条规格就落不了地。落点选在**本库**（而不是给 `WeaponData` 加字段）：
## `player.gd::_apply_melee_stats()` 在**挥砍起手**时会读这里 ⇒ **逐攻击数值仍然集中在一处**。
## ⚠ 未登记的武器 ⇒ 沿用主模式的 `knockback_power`（= 现在唯一有次要模式的只有 `spear`）。
const SECONDARY_KNOCKBACK: Dictionary = {"spear": 1.18}

static func secondary_knockback_of(id: String, fallback: float) -> float:
	return float(SECONDARY_KNOCKBACK.get(id, fallback))

# ============================================================ 新武器（`Design/16` §2 远程）
## 弓（**蓄力**武器，`Design/16:106`）。
## 规格：`8`（满蓄力）/ `3`（轻射）、**蓄力 0.65s**（`fire_interval` 0.70 = **总周期下限**）、无弹匣。
## ✅ 2026-10-17 蓄力落地（`D-184`）：按住开火蓄力、**松开出箭**，伤害按蓄力比例**线性**从 3 到 8。
## ⚠ `damage = 3` 是**轻射下限**（不是满伤），蓄满值在 `charge_max_damage`。
## ⚠ **可以边走边蓄**（与狙击的 `requires_stationary` 相反：弓是机动武器）。
## ⚠ **无弹匣**：`magazine_size = 0` + `reload_time = 0` + `uses_ammo = false`（箭袋后续做）。
static func _bow() -> WeaponData:
	var w := _new_ranged("bow", "弓", 3, 0.70, 2.0, 0, 0.0, 0.05)
	w.type_tag = "bow"
	w.magazine_size = 0
	w.reload_time = 0.0
	w.uses_ammo = false
	w.charge_time = 0.65
	w.charge_max_damage = 8
	# 【task-42 / `Design/26 §2.2-B`】弓 = **0.90** ⇒ 峰值 40.5px（重档）
	w.knockback_power = 0.90
	return w

## 步枪（**精准基准**：高精度 + 中等弹匣）。
## ⚠ 未实现：无专属机制。
static func _rifle() -> WeaponData:
	var w := _new_ranged("rifle", "步枪", 3, 0.16, 1.5, 24, 1.10, 0.05)
	# 【task-43 / P2】**全自动**（用户报"步枪应当是全自动"）：按住不放 ⇒ 0.16s 一发。
	# 【数值是否合理（组长要求说明）】3 伤害 / 0.16s = **18.75 DPS**，正是 `Design/16 §2` 给的量级 ✓；
	# 弹匣 24 ⇒ **连续 3.84s**（比 SMG 的 1.80s 更耐久、比手枪的 2.40s 长）——
	# 「精准 + 全自动 + 大弹匣」三条叠起来确实是全库最舒服的枪，但**这就是设计表给的数**
	#（`rifle` = "精准基准"），我**不擅自调**；若你觉得偏强，请把"射速/弹匣"的调整方向告诉设计侧。
	w.automatic = true
	# 【task-42 / `Design/26 §2.2-B`】步枪 = **0.83** ⇒ 峰值 34.4px（中档）
	w.knockback_power = 0.83
	return w

## 狙击枪（**一击 26 点**，代价是慢 + 弹匣小）。
## ✅ 2026-10-17：「**前摇大**」（首发抬手 `SNIPER_WINDUP` = 0.34s）与
##   「**不能移动中射击**」（`requires_stationary`）已落地；
## ⚠ 仍缺：**弱点系统**（头/胸 +200%，可与暴击叠加）。
static func _sniper() -> WeaponData:
	var w := _new_ranged("sniper", "狙击枪", 26, 1.10, 0.5, 4, 2.00, 0.25)
	# 【task-42 / `Design/26 §2.2-B`】狙击枪 = **1.06** ⇒ 峰值 56.2px（最重档，远程里第二重）
	w.knockback_power = 1.06
	# 【`Design/16:161` / 用户 m08545】按住开火 ⇒ **玩家被钉住不能移动**（举枪瞄准）；
	# `fire_interval` 1.10 一位不动 ⇒ 持续 DPS 不变，只有"举枪到出膛"变长。
	w.requires_stationary = true
	w.attack_startup = SNIPER_WINDUP
	# 【`Design/16:162` / `Design/05:569/608`】弱点（头/胸）+200% ⇒ **×3**，可与暴击叠乘
	#（2 × 3 = **×6**，`Design/16:27` 的上限算式）。命中点由 `Bullet` 拿世界坐标问敌人。
	w.weakspot_multiplier = 3.0
	# 【`D-225` 用户 2026-10-21】狙击枪：① 辅助瞄准不生效（要精确点杀）
	# ② 镜头改成以鼠标为中心（仍保证玩家在屏内）⇒ 才看得清远处目标
	w.disables_auto_aim = true
	w.mouse_centered_camera = true
	return w

## 激光枪（规格给的是"**6 / 秒**"，不是每发伤害）。
## ⚠ **未实现：连续光束 + `DamageKind = LASER`**（与法师激光同一前置，规格 §4）。
##   ⇒ 这里用**每发 1 点、0.16s 一发 ≈ 6.25 DPS** 近似那条"每秒 6"，
##   免得把"6"当成每发伤害（那会变成 37 DPS）。光束立项后整段替换。
## ⚠ 无弹匣：`magazine_size = 0` + `reload_time = 0`。
static func _laser() -> WeaponData:
	var w := _new_ranged("laser", "激光枪", 1, 0.16, 0.0, 0, 0.0, 0.0)   # 激光**不暴击**
	w.magazine_size = 0
	w.reload_time = 0.0
	w.uses_ammo = false
	# 【task-42 / `Design/26 §2.2-B`】激光 = **0.53** ⇒ 峰值 14.0px（轻档：每跳一下，推得最近之一）
	w.knockback_power = 0.53
	return w

## 法杖（高伤慢射，**仅法师可用**）。
## ⚠ **未实现：`is_magic` 的法力消耗流程**（字段已留、流程未做，规格 §4）
##   ⇒ 现在它**不耗法力、也不换弹**（`magazine_size = 0` + `uses_ammo = false`）。
## ⚠ `type_tag = "magic"` ⇒ `CharacterData.can_use()` 会把它过滤掉（只有 `can_use_magic` 的角色能用）。
static func _staff() -> WeaponData:
	var w := _new_ranged("staff", "法杖", 9, 0.85, 1.0, 0, 0.0, 0.05)
	w.type_tag = "magic"
	w.is_magic = true
	w.magazine_size = 0
	w.reload_time = 0.0
	w.uses_ammo = false
	# 【task-42 / `Design/26 §2.2-B`】法杖 = **0.96** ⇒ 峰值 46.1px（重档）
	w.knockback_power = 0.96
	return w

# ============================================================ 第一大关掉落武器（D-249）
## 【`D-249`】用户 2026-10-23：第一大关只掉这四把哥布林武器，**普通~精良**品质、**无特殊词条**。
## ⚠ 不进任何角色的开局武器（`base_weapon_id` 不动）；它们是"掉落池"武器。
## ⚠ 基础伤害刻意低于同类的普通武器 —— 它们出生就带品质 1~2（伤害 ×1.10 / ×1.25）。
static func _goblin_short_sword() -> WeaponData:
	var w := _new_melee("goblin_short_sword", "哥布林短剑", 3, 0.05, 0.08, 0.13, 60.0, 35.0, 0.10)
	# 【task-42 / `Design/26 §2.2-A`】短剑比长剑轻一档
	w.knockback_power = 0.70
	w.shake = 0.4
	# 【`D-301`】哥布林系列武器技能：毒刃（右键）
	w.skill_id = &"poison_edge"
	w.skill_cooldown = 8.0
	return w

static func _goblin_spear() -> WeaponData:
	var w := _new_melee("goblin_spear", "哥布林长矛", 4, 0.05, 0.09, 0.16, 80.0, 25.0, 0.08)
	# 长矛：窄弧长杆，推得略远
	w.knockback_power = 0.80
	w.shake = 0.4
	# 【`D-301`】哥布林系列武器技能：毒刃（右键）
	w.skill_id = &"poison_edge"
	w.skill_cooldown = 8.0
	return w

static func _goblin_bow() -> WeaponData:
	var w := _new_ranged("goblin_bow", "哥布林弓", 2, 0.80, 2.5, 0, 0.0, 0.05)
	w.type_tag = "bow"
	# 与 `bow` 同机制：蓄力越久伤害越高（`Design/16:106`）
	w.charge_time = 0.55
	w.charge_max_damage = 6
	w.knockback_power = 0.75
	w.shake = 0.4
	# 【`D-301`】哥布林系列武器技能：毒刃（右键）
	w.skill_id = &"poison_edge"
	w.skill_cooldown = 8.0
	return w

static func _goblin_shaman_staff() -> WeaponData:
	var w := _new_ranged("goblin_shaman_staff", "哥布林祭祀法杖", 5, 0.95, 1.0, 0, 0.0, 0.05)
	w.type_tag = "magic"
	w.is_magic = true
	w.magazine_size = 0
	w.reload_time = 0.0
	w.uses_ammo = false
	# 祭祀法杖**不耗法力**（用户：无特殊词条 ⇒ 不做耗蓝；`D-248` 的耗蓝只给木制法杖）
	w.mana_cost = 0
	# 【`D-305`】用户 2026-10-24：像喷火枪一样持续喷绿色毒雾
	# 喷枪做法 = 全自动 + 极短间隔 + 极短寿命（射程短）+ 宽散布 + 低单发伤害
	w.automatic = true
	w.fire_interval = 0.06
	w.damage = 1
	w.bullet_speed = 320.0
	# 【`D-312`】用户 2026-10-24：扇面再大一点、射程再远一点
	w.bullet_lifetime = 0.46
	w.spread_deg = 26.0
	w.color = Palette.GOBLIN_Y_MID
	# 命中附毒：3 /秒，持续 3 跳（叠层由玩家侧按 0.5s 一层的节奏加，见 D-305）
	# 【`D-310`】用户 2026-10-24：毒从 0.5/s 改成 1/s（回到整数通道，头顶每跳都看得见掉血）
	# 【`D-313c`】用户 2026-10-25：「每层毒还是 0.25/s 伤害吧现在太高了」⇒ 走小数通道
	w.poison_dps = 0
	w.poison_frac = 0.25
	w.poison_ticks = 3
	# 【`D-332`】音效 key 统一由 `ATTACK_SFX` 下发（祭祀法杖 = `spray`，锥形喷雾的续播音）
	# 【`D-312`】不造成击退，改成对被打中的敌人施加减速（25%）
	# 【`D-313`】不再发弹丸：面前一片扇形毒雾，按 `cone_tick` 结算
	w.cone_spray = true
	w.cone_radius = 150.0
	w.cone_half_deg = 26.0
	w.cone_tick = 0.25
	w.knockback_power = 0.0
	w.shake = 0.30
	# 【`D-305`】右键 = 回血法阵（法阵内每秒回 3 点，存在 3s，CD 20s）
	# 【`D-317`】减速改数据驱动（原写死在 `player.gd` 的毒素分支）
	w.slow_on_hit = 0.25
	w.slow_on_hit_time = 1.0
	w.skill_id = &"heal_circle"
	w.skill_cooldown = 20.0
	return w

## 第一大关的武器掉落池（`D-249`）。⛔ 其它大关的池子设计还没给 ⇒ 沿用全库。
const STAGE1_DROP_IDS: Array[String] = ["goblin_short_sword", "goblin_spear", "goblin_bow", "goblin_shaman_staff"]
## 【`D-318`】第二关（沙漠/木乃伊）的掉落池
const STAGE2_DROP_IDS: Array[String] = ["mummy_staff", "mummy_limb"]

## 掉落品质区间（`D-249`：普通~精良）。索引见 `QUALITY_NAMES`（0 = 普通 / 1 = 精良）。
const DROP_QUALITY_MIN: int = 0
const DROP_QUALITY_MAX: int = 1

static func drop_ids_for_stage(stage: int) -> Array[String]:
	if stage <= 1:
		return STAGE1_DROP_IDS.duplicate()
	if stage == 2:
		return STAGE2_DROP_IDS.duplicate()
	return all_ids()

## 掉落的品质掷点（`D-249`）。⛔ 只走这一个入口，UI/掉落别各掷一份。
static func roll_drop_quality(rng: RandomNumberGenerator) -> int:
	if rng == null:
		return DROP_QUALITY_MIN
	return rng.randi_range(DROP_QUALITY_MIN, DROP_QUALITY_MAX)

# ============================================================ 新武器的公共骨架
## 【task-23 / `Design/21 §1.3` + `D-116`④a】近战"**可读档**"抬手的目标值 = **0.10 s**。
## ⚠ 实现口径（钉死）：`attack_startup` 抬到 `min(本值, startup + 可从 recovery 扣出的量)`，
## **从 `recovery` 同额扣回** ⇒ `total_attack_time()` 与 DPS **一个字都不变**。
## ⛔ **不许用"加总时长"来凑 100 ms**（那等于降 DPS）；扣不够的武器**自然拿更短的抬手**。
const READABLE_WINDUP: float = 0.10

## 把"规格原始三段"折算成"可读档三段"：返回 `Vector2(新 startup, 新 recovery)`，**总时长不变**。
static func _readable_melee_window(startup: float, recovery: float) -> Vector2:
	var need := maxf(READABLE_WINDUP - startup, 0.0)
	var deduct := minf(need, recovery)          # 扣不够（recovery 不足）⇒ 自然拿更短的抬手
	return Vector2(startup + deduct, recovery - deduct)

## 近战骨架：伤害 + 前摇/判定/后摇 + 范围 + 弧角（`Design/16` §1 的五个数值）。
## ⚠ 传入的 `startup/active/recovery` 是 **`Design/16 §1` 的规格原始值**；本函数会按
## `Design/21 §1.3` 把它折算成"可读档"（抬手 ≥ 0.10，**总时长逐位不变**）—— 见 `_readable_melee_window()`。
static func _new_melee(id: String, label: String, dmg: int, startup: float, active: float,
		recovery: float, range_px: float, arc_deg: float, crit: float) -> WeaponData:
	var w := _new_weapon_defaults(id, label, WeaponData.Kind.MELEE, "melee")
	w.damage = dmg
	var win := _readable_melee_window(startup, recovery)
	w.attack_startup = win.x
	w.attack_active = active
	w.attack_recovery = win.y
	w.melee_range = range_px
	w.melee_arc_deg = arc_deg
	w.fire_interval = w.total_attack_time()      # 近战的"射速"就是一刀的总时长
	# 【task-51】暴击：**每把显式传**（不靠默认值 —— 将来改默认不会静默改掉全部武器）
	w.crit_chance = crit
	w.crit_multiplier = CRIT_MULTIPLIER
	w.uses_ammo = false
	w.magazine_size = 0
	w.reload_time = 0.0
	w.color = Palette.PLAYER_LIGHT
	return w

## 远程骨架：伤害 + 射速 + 散布（+ 可选弹匣/换弹）。
## 【task-23 / `Design/21 §1.4`】**首发抬手**：13 把（远程 8 把）**逐把显式**写
## `attack_startup = RANGED_WINDUP`（`D-98`⑥「不依赖默认值」）——本函数原来**一个字都不写它**
## ⇒ 全部静默掉到 `WeaponData` 的默认 `0.06`（那正是"远程没有前摇窗口"的结构性原因）。
const RANGED_WINDUP: float = 0.10
## 【`Design/16:161`】狙击枪的"前摇大"：**3.4 倍**于普通枪的首发抬手。
## ⚠ 只影响首发抬手；`fire_interval` 不动 ⇒ 持续 DPS 与改动前一模一样。
const SNIPER_WINDUP: float = 0.34

static func _new_ranged(id: String, label: String, dmg: int, interval: float, spread: float,
		mag: int = 0, reload: float = 0.0, crit: float = 0.0) -> WeaponData:
	var w := _new_weapon_defaults(id, label, WeaponData.Kind.RANGED, "gun")
	w.damage = dmg
	w.fire_interval = interval
	w.spread_deg = spread
	# 【task-23 / `Design/21 §1.4`】首发真前摇（`fire_interval` **一位不动** ⇒ 持续 DPS 不变）
	w.attack_startup = RANGED_WINDUP
	w.magazine_size = mag
	w.reload_time = reload
	w.uses_ammo = mag > 0
	# 【task-51】暴击：**每把显式传**（`laser` 传 0.0 = 不暴击；其余远程 0.05，狙击 0.25）
	w.crit_chance = crit
	w.crit_multiplier = CRIT_MULTIPLIER
	return w

## 【task-51 / 暴击】全库统一倍率 **2.0**（`Design/01-001`：5% / 200%）。
## ⚠ **组合口径（本轮只写注释、不实现）**：
##   · **狙击枪 0.25 × 弱点 +200% ⇒ 最高 ×6（600%）** —— `Design/05:569/608`「弱点与暴击**可以叠加**」，
##     **弱点系统未实现**（`Design/16 §4`）；
##   · **激光不暴击 ≠ 无增伤** —— 它的强度来自**持续接触时间**（`Design/05-006`），不是暴击。
const CRIT_MULTIPLIER: float = 2.0

## 新武器的**规格未给字段**（速度/存活/后坐/击退/抖动/颜色）—— 一套统一占位。
## ⚠ **不是平衡结论**：`Design/16` 只给了伤害/攻速/范围/弧角/散布/弹匣，
## 这几项要么沿用 `pistol` 的量级，要么按类型给一个中性值。设计补表后替换。
static func _new_weapon_defaults(id: String, label: String, kind: int, tag: String) -> WeaponData:
	var w := WeaponData.new()
	w.id = id
	w.display_name = label
	w.kind = kind
	w.type_tag = tag
	w.bullet_speed = 540.0
	w.bullet_lifetime = 1.3
	w.bullet_size = Vector2(12, 8)
	w.recoil = 26.0
	w.knockback_power = 1.0
	w.shake = 0.35
	w.color = Color.WHITE
	w.quality = 0  # 【`D-246`/`D-257`】新造的武器一律「普通」；升品质在休息层铁匠（`try_upgrade_weapon()`）
	return w


## 【task-34 留档：新武器的"素材事实"与一个实测坑】
## 手持贴图的画布与"挂点→尖"长度（`AI-post/<id>_held.png`，挂点画布内 `(8,4)`，尖端朝 +X）：
##   `sword 40×8/29px · dagger 24×8/13px · rapier 48×8/35px · spear 64×8/53px · bow 40×20/29px ·
##    rifle 48×14/37px · sniper 56×14/45px · laser 44×14/33px · staff 48×14/37px`
## ⚠ **这些长度现在进不了数据**：`WeaponData` **没有 `muzzle_offset` 字段**，
## 运行时枪口/出膛点读的是 `WeaponHolder.muzzle_offset`（export = 30，**全局一个值**）。
## 实测踩过：写 `w.muzzle_offset = ...` 会**运行时报 "Invalid assignment of property"**
## 并让 `create()` 返回 `null`（9 把全造不出来），而 `--check-only` **查不出来**（动态属性赋值）。
## ⇒ 长枪（53px）与匕首（13px）现在共用同一个出膛点；要按武器变，**先给 `WeaponData` 加字段**
## 再让 `weapon_holder` 读它（见 `roles/code.md §31.5`）。

## 当前角色能用的武器 id 列表（角色特质过滤，Record 02-017）
static func ids_usable_by(character: CharacterData) -> Array[String]:
	var out: Array[String] = []
	for id in all_ids():
		if character == null or character.can_use(create(id)):
			out.append(id)
	return out

# ============================================================ 远程
## 手枪：基准武器。单发、准、中等伤害。
static func _pistol() -> WeaponData:
	var w := WeaponData.new()
	w.id = "pistol"
	w.display_name = "手枪"
	w.kind = WeaponData.Kind.RANGED
	w.type_tag = "gun"
	w.damage = 2
	w.fire_interval = 0.20
	w.automatic = false
	w.bullet_speed = 540.0
	w.bullet_lifetime = 1.3
	w.spread_deg = 2.5
	w.bullet_size = Vector2(12, 8)
	w.recoil = 26.0
	# 【task-51】暴击（显式）：远程基准 **5%** / 倍率 2.0
	w.crit_chance = 0.05
	w.crit_multiplier = CRIT_MULTIPLIER
	# 【task-23 / `Design/21 §1.4`】首发抬手 **0.10 s**（**显式写**，不靠 `WeaponData` 的默认 0.06）
	w.attack_startup = RANGED_WINDUP
	# 【task-42 / `Design/26 §2.2-B`】手枪 = **0.63** ⇒ 峰值 19.8px（轻档）
	w.knockback_power = 0.63
	# 【C19】镜头震动 trauma。峰值单轴位移 = shake² × 12 × 档位倍率。
	# 0.45 → 标准档 ±2.4px、弱档 ±1.2px。（旧值 1.0 + 线性系数 = 单发 ±11px，太大）
	w.shake = 0.45
	# 【H1 / task-22】弹匣 12 发 / 换弹 0.90s（`Design/01` 01-002-A 的 C 表）⇒ 单匣持续 ≈ 2.40s
	w.magazine_size = 12
	w.reload_time = 0.90
	w.uses_ammo = true
	# 白色 = 子弹保持素材原色。只有近战武器用这个颜色当刀光色。
	w.color = Color.WHITE
	return w

## 【`D-245`】奥术发射器：**游侠的初始武器**（用户 2026-10-23 口径）。
## 拿手枪当底子（同类手枪），弹匣 13 发，并带**秘术能量**特效：
## 同一目标连续两次命中 ⇒ 对它的**下一次**伤害 ×200%（连击断了就从头算；
## 判定在 `player.gd::arcane_hit_multiplier()`，子弹侧走 `Bullet.hit_multiplier_fn`）。
## ⚠ 这是**单把武器的特例**，⛔ 不要做成通用规则（别的枪没有这条）。
static func _arcane_launcher() -> WeaponData:
	var w := WeaponData.new()
	w.id = "arcane_launcher"
	w.display_name = "奥术发射器"
	w.kind = WeaponData.Kind.RANGED
	w.type_tag = "gun"
	w.damage = 2
	w.fire_interval = 0.20
	w.automatic = false
	w.bullet_speed = 560.0
	w.bullet_lifetime = 1.3
	w.spread_deg = 2.0
	w.bullet_size = Vector2(12, 8)
	w.recoil = 24.0
	w.crit_chance = 0.05
	w.crit_multiplier = CRIT_MULTIPLIER
	w.attack_startup = RANGED_WINDUP
	w.knockback_power = 0.63
	w.shake = 0.45
	# 【`D-302`】奥术发射器：右键 = 接下来 3 次攻击变三连发（每次只耗 1 发），CD 10s
	w.skill_id = &"burst3"
	w.skill_cooldown = 10.0
	# 【`D-327`】奥术连击标记：升级成手套后 id 会变，钩子按字段挂（⛔ 不按 id）
	w.arcane_combo = true
	w.forge_upgradable = true
	w.upgrade_to = &"arcane_gauntlet"
	w.magazine_size = 13       # 用户口径：13 发
	w.reload_time = 0.90
	w.uses_ammo = true
	w.color = Color.WHITE
	return w

## 冲锋枪：按住连射。单发伤害低、散布大，用"持续压制"换精度。
static func _smg() -> WeaponData:
	var w := WeaponData.new()
	w.id = "smg"
	w.display_name = "冲锋枪"
	w.kind = WeaponData.Kind.RANGED
	w.type_tag = "gun"
	w.damage = 1
	w.fire_interval = 0.075
	w.automatic = true
	w.bullet_speed = 495.0
	w.bullet_lifetime = 1.1
	w.spread_deg = 7.5
	w.bullet_size = Vector2(10, 7)
	w.recoil = 9.0
	# 【task-51】暴击（显式）：远程 **5%**
	w.crit_chance = 0.05
	w.crit_multiplier = CRIT_MULTIPLIER
	# 【task-23 / `Design/21 §1.4`】首发抬手 **0.10 s**（**显式写**）
	w.attack_startup = RANGED_WINDUP
	# 【task-42 / `Design/26 §2.2-B`】冲锋枪 = **0.51** ⇒ 峰值 13.0px（**全库最轻**：每发 1 伤）
	w.knockback_power = 0.51
	# 【C19】连射武器必须更小：震动取 maxf 不累加，所以这里就是**恒定**的抖动强度。
	# 0.22 → 标准档 ±0.58px。
	w.shake = 0.22
	# 【H1 / task-22】弹匣 24 发 / 换弹 1.20s ⇒ 单匣持续 ≈ 1.80s（`automatic` 按住连发每发扣 1）
	w.magazine_size = 24
	w.reload_time = 1.20
	w.uses_ammo = true
	w.color = Color.WHITE
	return w

## 霰弹枪：一次 6 发扇形。用"很短射程 + 大后坐力"作为代价，否则它没有缺点。
static func _shotgun() -> WeaponData:
	var w := WeaponData.new()
	w.id = "shotgun"
	w.display_name = "霰弹枪"
	w.kind = WeaponData.Kind.RANGED
	w.type_tag = "gun"
	w.damage = 2
	w.fire_interval = 0.62
	w.automatic = false
	w.bullets_per_shot = 6
	w.spread_deg = 15.0
	w.bullet_speed = 420.0
	w.bullet_lifetime = 0.5      # 短射程 = 它的代价
	w.bullet_size = Vector2(10, 8)
	w.recoil = 112.0             # 后坐力也是代价
	# 【C19】霰弹枪是全库最强的一击，抖动也最大，但**不得超过 ±8px**（验收②）。
	# 0.8 → 标准档 ±7.68px ✓
	w.shake = 0.8
	# 【task-42 / `Design/26 §2.2-B`】霰弹枪 = **1.16**（原 1.6）⇒ 峰值 67.3px（最重档）
	# ⚠ 平面击退**同源**：平面初速 = `150 p` ⇒ 从 1.6 降到 1.16 = **−27.5%**（规格 §5 标为**有意**：
	#   旧值在 `z_max = 28` 下"高度白给"，现在把高度兑现，代价是平面略降）。
	w.knockback_power = 1.16
	# 【task-51】暴击（显式）：远程 **5%**
	w.crit_chance = 0.05
	w.crit_multiplier = CRIT_MULTIPLIER
	# 【task-23 / `Design/21 §1.4`】首发抬手 **0.10 s**（**显式写**）
	w.attack_startup = RANGED_WINDUP
	# 【H1 / task-22】弹匣 **6 发** / 换弹 1.50s ⇒ 单匣持续 ≈ 3.72s。
	# ⚠ `bullets_per_shot = 6` 但**一次射击只扣 1 发**（`ammo_per_shot` 默认 1）——
	# 弹匣的语义是"扳机次数"，不是弹丸数（规格 §A7，最容易写错的一点）。
	w.magazine_size = 6
	w.reload_time = 1.50
	w.uses_ammo = true
	w.color = Palette.BULLET_ALT
	return w

## 【`D-247`】武士初始武器「训练木剑」：刀类（`type_tag = "melee"`），
## 数值比「刀」低一档（用户 2026-10-23：初始武器 = 训练木剑，种类为刀）。
## 它的特性「近战伤害增幅」不在这里 —— 那是 `PlayerController._melee_multiplier_for()` 里
## 的每命中叠加（每次 +1%，上限 +100%），⛔ 不要写成武器数据里的固定倍率。
## 【`D-248`】木制法杖（法师初始武器）：三发弱追踪法球，每次开火扣 5 点法力。
## 与旧 `staff`（单发 9 伤害/不耗蓝）**并存**：那把仍在掉落池里。
static func _wooden_staff() -> WeaponData:
	var w := _new_ranged("wooden_staff", "木制法杖", 3, 0.55, 14.0, 0, 0.0, 0.05)
	w.type_tag = "magic"
	w.is_magic = true
	w.bullets_per_shot = 3
	w.bullet_speed = 180.0
	w.bullet_size = Vector2(10, 10)
	w.mana_cost = 5
	# 【`D-306`】用户 2026-10-24：弹速改为「由慢到快」——起手 360，越飞越快
	w.bullet_accel = 520.0
	# 【`D-303`】飞出去一小段才开始追踪（近距离时三颗各走各的，看得出是几颗）
	# 【`D-305`】用户 2026-10-24：0.5 -> 0.25
	w.homing_delay = 0.25
	w.homing_turn = 1.6
	w.homing_range = 220.0
	# 【`D-302`】右键 = 身边炸开 9 颗环弹（追踪范围更大），CD 10s
	w.skill_id = &"orb_ring"
	w.skill_cooldown = 10.0
	w.skill_orb_count = 9
	# 【`D-316`】用户 2026-10-25：木制/宝石法杖右键消耗 30 法力
	w.skill_mana_cost = 30
	w.forge_upgradable = true
	w.upgrade_to = &"gem_staff"
	w.knockback_power = 0.55
	w.magazine_size = 0
	w.reload_time = 0.0
	w.uses_ammo = false
	return w

static func _training_wood() -> WeaponData:
	var w := WeaponData.new()
	w.id = "training_wood"
	w.display_name = "训练木剑"
	w.kind = WeaponData.Kind.MELEE
	w.type_tag = "melee"
	w.damage = 4                     # 比「刀」的 6 低一档：训练用
	w.fire_interval = 0.34
	w.melee_range = 72.0
	w.melee_arc_deg = 45.0
	var win := _readable_melee_window(0.05, 0.17)
	w.attack_startup = win.x
	w.attack_active = 0.11
	w.attack_recovery = win.y
	w.knockback_power = 0.85         # 木头比钢轻
	w.crit_chance = 0.10
	w.crit_multiplier = CRIT_MULTIPLIER
	w.shake = 0.4
	# 【`D-302`】右键 = 像弓一样蓄力，蓄满朝鼠标突进，沿途敌人 +25% 伤害，CD 10s
	w.skill_id = &"charge_dash"
	w.skill_cooldown = 10.0
	w.forge_upgradable = true
	w.upgrade_to = &"katana"
	w.magazine_size = 0
	w.reload_time = 0.0
	w.uses_ammo = false
	return w

# ============================================================ 近战
## **刀**（`katana` = "刀"**类型**的代表武器，不是"武士刀"这个具体武器）。
##
## 【task-39 / 用户裁定 + `Design/16`】**类型化改动**：弧角 **120°→45°**、范围 **68→72**、
## 显示名「武士刀」→**「刀」**、伤害 **4→6**。
## 【为什么只改数据、`player.gd` 不动】刀光多边形、判定扇形、挥砍位移幅度**全部由
## `melee_arc_deg` / `melee_range` 生成**（`player.gd::_apply_melee_weapon_visual()` 与
## `_melee_hits()` 用同一对字段）⇒ 改数据即自动满足 `D-28`（**判定 ≤ 视觉**）：
## 判定角 = `melee_arc_deg`、最远 = `melee_range`，**不会出现"改了一边忘了另一边"**。
## 消弹幕能力不在这里 —— 那是**角色特质**（武士），见 character_data.gd 与 02-017。
## 【`D-302`】奥术手套 = 奥术发射器的升级形态：金色特效，三环触发时 +25% 攻速/移速 5 秒（可刷新）。
static func _arcane_gauntlet() -> WeaponData:
	var w := _arcane_launcher()
	w.id = "arcane_gauntlet"
	w.display_name = "奥术手套"
	w.forge_upgradable = true
	w.upgrade_to = &""
	w.vfx_gold = true
	w.damage = 3
	return w

## 【`D-316`】木乃伊法杖（第二关）。
## 用户 2026-10-25：「带有轻微追踪效果，发射一条绷带，命中敌人后造成 5s 减速，右键可以让所有受绷带
## 影响的敌人禁锢 1s 并受到已损失生命值 33.3% 的伤害」；法力：左键 15、右键 40。
static func _mummy_staff() -> WeaponData:
	var w := WeaponData.new()
	w.id = "mummy_staff"
	w.display_name = "木乃伊法杖"
	w.kind = WeaponData.Kind.RANGED
	w.type_tag = "magic"
	w.is_magic = true
	w.damage = 4
	w.fire_interval = 0.85
	w.mana_cost = 15
	w.magazine_size = 0
	w.reload_time = 0.0
	w.uses_ammo = false
	w.bullet_speed = 300.0
	w.bullet_lifetime = 1.0
	w.bullet_size = Vector2(14.0, 8.0)
	w.color = Palette.STEEL_HI
	# 轻微追踪：比木制法杖弱一档（0.9 vs 1.6），3s 内只修一点方向，主要靠玩家瞄
	w.homing_turn = 0.9
	w.homing_range = 300.0
	w.attack_startup = RANGED_WINDUP  # `Design/21 §1.4`：远程一律显式写前摇
	w.homing_delay = 0.1
	w.knockback_power = 0.6
	w.shake = 0.4
	w.crit_chance = 0.05
	# 命中：5 秒减速 30%，并打上绷带标记（右键技能只作用于有标记的敌人）
	w.slow_on_hit = 0.30
	w.slow_on_hit_time = 5.0
	w.mark_id = &"bandage_until"
	w.mark_time = 5.0
	w.skill_id = &"bandage_bind"
	w.skill_cooldown = 20.0
	w.skill_mana_cost = 40
	return w

## 【`D-321`】内脏发射器：霰弹类，一次 6 颗、每颗 6 点，弹匣 7 发、换弹一次装满；
## 弹丸能穿过 1 个敌人；右键「倾泻弹匣」把余弹一口气打空（射程 ×2、后退）。
static func _viscera_launcher() -> WeaponData:
	var w := WeaponData.new()
	w.id = "viscera_launcher"
	w.display_name = "内脏发射器"
	w.kind = WeaponData.Kind.RANGED
	w.type_tag = "gun"
	w.damage = 6
	w.fire_interval = 0.85
	w.automatic = false
	w.bullets_per_shot = 6
	w.ammo_per_shot = 1          # 一次扳机只扣 1 发（6 颗是"一次喷出去"，不是 6 发子弹）
	w.spread_deg = 15.0
	w.bullet_speed = 460.0
	w.bullet_lifetime = 0.42
	w.bullet_size = Vector2(10, 8)
	w.pierce_count = 1
	w.attack_startup = RANGED_WINDUP
	w.magazine_size = 7
	w.reload_time = 1.15
	w.uses_ammo = true
	w.recoil = 120.0
	w.shake = 0.55
	w.knockback_power = 0.55
	w.crit_chance = 0.05
	w.crit_multiplier = CRIT_MULTIPLIER
	w.color = Palette.ENEMY_MID
	w.dump_lifetime_mult = 2.0
	w.skill_id = &"mag_dump"
	w.skill_cooldown = 6.0
	w.forge_upgradable = false
	return w

## 【`D-317`】木乃伊断肢（第二关近战，刀类）：伤害 8，命中腐蚀掉目标 33.3% 防御；
## 右键「生命汲取」15s CD，5s 内造成伤害的 30% 回血。
static func _mummy_limb() -> WeaponData:
	var w := _new_melee("mummy_limb", "木乃伊断肢", 8, 0.06, 0.12, 0.14, 76.0, 48.0, 0.14)
	w.knockback_power = 0.95
	w.shake = 0.45
	w.type_tag = "melee"
	w.corrode_percent = 0.333
	w.corrode_time = 5.0
	w.lifesteal_percent = 0.30
	w.lifesteal_time = 5.0
	w.skill_id = &"blood_drain"
	w.skill_cooldown = 15.0
	return w

## 【`D-302`】宝石法杖 = 木制法杖的升级形态：紫色、每枪 5 颗、次要技能 12 颗、射程 +50%。
static func _gem_staff() -> WeaponData:
	var w := _wooden_staff()
	w.id = "gem_staff"
	w.display_name = "宝石法杖"
	w.forge_upgradable = true
	w.upgrade_to = &""
	w.bullets_per_shot = 5
	w.skill_orb_count = 12
	# 【`D-316`】升级形态同样 30 法力
	w.skill_mana_cost = 30
	w.bullet_lifetime = w.bullet_lifetime * 1.5
	w.damage = 4
	w.color = Palette.PORTAL_LIGHT
	return w

static func _katana() -> WeaponData:
	var w := WeaponData.new()
	w.id = "katana"
	w.display_name = "刀"
	# 【`D-302`】用户 2026-10-24：升级后的武士刀 ⇒ **暴击伤害 +50%**（2.0 ⇒ 3.0）
	w.crit_multiplier = CRIT_MULTIPLIER * 1.5
	w.kind = WeaponData.Kind.MELEE
	w.type_tag = "melee"
	w.damage = 6
	w.fire_interval = 0.34
	w.melee_range = 72.0
	w.melee_arc_deg = 45.0
	# 【task-23 / `Design/21 §1.3`】规格原始三段 = 0.05 / 0.11 / 0.17（总 0.33）；
	# "可读档"折算后 = **0.10 / 0.11 / 0.12**（抬手 +0.05 从收招同额扣回 ⇒ **总时长不变**）。
	var win := _readable_melee_window(0.05, 0.17)
	w.attack_startup = win.x
	w.attack_active = 0.11
	w.attack_recovery = win.y
	# 【task-42 / `Design/26 §2.2-A`】刀 = **1.00**（原 1.5）⇒ 峰值 50.0px（重档）
	# ⚠ 平面击退**同源**：从 1.5 → 1.00 = **−33%**（规格 §5 标为**有意**："轻武器推得近、重武器推得远"；
	#   旧值的高度部分被 `z_max = 28` 整块吃掉、只剩平面生效；现在两侧都按同一个 `p` 走）。
	w.knockback_power = 1.0
	# 【task-51】暴击（显式）：近战（刀）**15%**
	w.crit_chance = 0.15
	w.crit_multiplier = CRIT_MULTIPLIER
	# 【C19】近战原来**没有显式设 shake**，于是吃到 `WeaponData` 的默认 1.0 ——
	# 每挥一刀都在整屏抖。近距离高频挥砍尤其明显，所以给一个明显更小的值。
	# 0.4 → 标准档 ±1.92px。
	w.shake = 0.4
	# 【H1 / task-22】近战**不消耗弹药、不换弹**：`magazine_size = 0` + `uses_ammo = false`。
	# ⚠ 近战耐久/能量本版**明确不做**（规格 §A12-4 给了三条理由：容错窗口、辨识度、语义）；
	# 将来要做就复用同一字段，不需要新结构。
	w.magazine_size = 0
	w.reload_time = 0.0
	w.uses_ammo = false
	w.color = Palette.PLAYER_LIGHT
	return w
