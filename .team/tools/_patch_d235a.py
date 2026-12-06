import io, os, sys

ROOT = r'D:\Project\Game'


def rd(rel):
    s = io.open(os.path.join(ROOT, rel), encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return (s.replace('\r\n', '\n') if crlf else s), crlf


def wr(rel, s, crlf):
    data = s.replace('\n', '\r\n') if crlf else s
    io.open(os.path.join(ROOT, rel), 'w', encoding='utf-8', newline='').write(data)


def sub1(rel, pairs):
    s, crlf = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    wr(rel, s, crlf)
    print('patched', rel, 'crlf=%s' % crlf)


# ---------------------------------------------------------------- 1. CharacterData
sub1('scripts\\data\\character_data.gd', [
    (
        "@export var anim_dir_root: String = \"res://assets/animframes\"",
        """## 【`D-235`】主动技能：`dash` = 位移（现役两个角色），`lightning` = 召唤闪电劈最近的敌人（法师）。
## ⚠ 主动技能只有**一个**槽位（`Record 02-017`：特质 / 主动 / 被动三层分离，⛔ 不能合并成一张表）。
@export var active_skill: String = "dash"
## 【`D-235`】近战武器攻速倍率（1.0 = 无惩罚；法师 0.25 = 攻速 -75%）。
## ⚠ 只乘**近战**武器，远程/魔法不受影响（`player.gd` 每帧写进 `WeaponHolder.trait_melee_rate_mult`）。
@export var melee_fire_rate_mult: float = 1.0

## 【`D-235`】法力强化（被动）：拿**非法术的远程武器**时，用法力换射速/换弹。
## `mana_boost_fire` / `mana_boost_reload` 是**加成比例**（0.10 = +10%）；`mana_drain_per_sec` 是
## **"射击窗口内"每秒扣的法力**（含前摇后摇，⛔ 不是"每发一次"，否则单点能省蓝）。
## 升级前 / 升级后两档的数值都在这里，选哪一档由 `mana_passive_tier` 决定。
@export var mana_boost_fire: float = 0.0
@export var mana_boost_reload: float = 0.0
@export var mana_drain_per_sec: float = 0.0
## 1 = 升级前，2 = 升级后（第二档数值 + 主动技能击杀回 CD）。
@export var mana_passive_tier: int = 1

@export var anim_dir_root: String = "res://assets/animframes\"""",
    ),
    (
        "static func all_ids() -> Array[String]:\n\treturn [\"ranger\", \"samurai\"]",
        "static func all_ids() -> Array[String]:\n\treturn [\"ranger\", \"samurai\", \"mage\"]",
    ),
    (
        "\t\t\"samurai\":\n\t\t\treturn _samurai()\n\t\t_:",
        "\t\t\"samurai\":\n\t\t\treturn _samurai()\n\t\t\"mage\":\n\t\t\treturn _mage()\n\t\t_:",
    ),
])

# ---------------------------------------------------------------- 2. mage factory
MAGE = '''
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
	c.base_weapon_id = "staff"           # 法术武器开局（法力角色不用"非法术武器"起手）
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
	c.mana_boost_fire = 0.10             # 升前 +10%；升后见 `mana_boost_fire_up`
	c.mana_boost_reload = 0.20
	c.mana_drain_per_sec = 20.0
	c.anim_dir_root = "res://assets/animframes"
	return c
'''
s, crlf = rd('scripts\\data\\character_data.gd')
assert 'static func _mage()' not in s
s = s.rstrip('\n') + '\n' + MAGE
wr('scripts\\data\\character_data.gd', s, crlf)
print('mage factory appended')

# ---------------------------------------------------------------- 3. WeaponHolder
sub1('scripts\\components\\weapon_holder.gd', [
    (
        "var gear_rate_mult: float = 1.0",
        """var gear_rate_mult: float = 1.0
## 【`D-235`】角色特质：近战攻速倍率（法师 0.25 = -75%）。⛔ 只对 `type_tag == "melee"` 生效。
var trait_melee_rate_mult: float = 1.0
## 【`D-235`】法力强化倍率（非法术远程武器 + 有蓝时 >1）。
var mana_fire_mult: float = 1.0
var mana_reload_mult: float = 1.0""",
    ),
    (
        "func _cooldown_for(w: WeaponData) -> float:\n\treturn w.fire_interval / maxf(fire_rate_mult * external_rate_mult * gear_rate_mult, 0.01)",
        """func _cooldown_for(w: WeaponData) -> float:
	## 【`D-235`】近战攻速惩罚（角色特质）只乘近战；法力强化倍率对远程生效。
	var trait_mult := trait_melee_rate_mult if w != null and w.type_tag == "melee" else 1.0
	var mana_mult := mana_fire_mult if w != null and w.type_tag != "magic" else 1.0
	return w.fire_interval / maxf(fire_rate_mult * external_rate_mult * gear_rate_mult * trait_mult * mana_mult, 0.01)""",
    ),
    (
        "func effective_reload_time(w: WeaponData) -> float:\n\treturn w.reload_time / maxf(reload_speed_mult * gear_reload_mult, 0.01)",
        """func effective_reload_time(w: WeaponData) -> float:
	## 【`D-235`】法力强化只加在**非法术**武器上（法术武器不吃法力的"强化"）。
	var mana_mult := mana_reload_mult if w != null and w.type_tag != "magic" else 1.0
	return w.reload_time / maxf(reload_speed_mult * gear_reload_mult * mana_mult, 0.01)""",
    ),
])
print('done')
