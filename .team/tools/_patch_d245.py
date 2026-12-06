# D-245：游侠初始武器「奥术发射器」（秘术能量：连续两次命中同一目标 ⇒ 该目标下一次伤害 ×2）
import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, (s.replace('\r\n', '\n') if crlf else s), crlf

def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub1(rel, pairs):
    p, s, crlf = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        if n == 0 and s.count(new) >= 1:
            continue
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    wr(p, s, crlf)
    print('patched', rel, 'crlf=%s' % crlf)

# ---- 1. WeaponLibrary：加 id / 分支 / 构造函数
sub1('scripts/data/weapon_library.gd', [
    ('"sword", "dagger", "rapier", "spear", "bow", "rifle", "sniper", "laser", "staff"]',
     '"sword", "dagger", "rapier", "spear", "bow", "rifle", "sniper", "laser", "staff",\n\t\t"arcane_launcher"]'),
    ('\t\t"pistol":\n\t\t\treturn _pistol()',
     '\t\t"pistol":\n\t\t\treturn _pistol()\n\t\t# 【`D-245`】游侠初始武器（用户 2026-10-23 口径）\n\t\t"arcane_launcher":\n\t\t\treturn _arcane_launcher()'),
    ('## 冲锋枪：按住连射。单发伤害低、散布大，用"持续压制"换精度。',
     '''## 【`D-245`】奥术发射器：**游侠的初始武器**（用户 2026-10-23 口径）。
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
	w.magazine_size = 13       # 用户口径：13 发
	w.reload_time = 0.90
	w.uses_ammo = true
	w.color = Color.WHITE
	return w

## 冲锋枪：按住连射。单发伤害低、散布大，用"持续压制"换精度。'''),
])

# ---- 2. 游侠初始武器换成奥术发射器
sub1('scripts/data/character_data.gd', [
    ('\tc.base_weapon_id = "pistol"',
     '\t# 【`D-245`】游侠初始武器 = 奥术发射器（用户 2026-10-23 口径）\n\tc.base_weapon_id = "arcane_launcher"'),
])

# ---- 3. 子弹：命中那一刻的额外倍率（秘术能量）
sub1('scripts/combat/bullet.gd', [
    ('var damage_multiplier_fn: Callable = Callable()',
     '''## 【`D-245`】命中那一刻的**额外倍率**（秘术能量 = 连续两次命中同一目标后 ×2）。
## 与 `damage_multiplier_fn` 同一套注入方式（开枪时注入、命中时才取值），但**独立字段**：
## 归因不同（装备百分比 vs 武器特效），混在一起出问题时查不出来。
var hit_multiplier_fn: Callable = Callable()'''),
    ('''		amount = int(round(float(amount) * extra))
	(area as Hurtbox).receive_hit''',
     '''		amount = int(round(float(amount) * extra))
	# 【`D-245`】武器特效倍率（秘术能量）——放在装备倍率之后再乘，口径 = "这一下打多少"
	if hit_multiplier_fn.is_valid():
		var fx := maxf(0.0, float(hit_multiplier_fn.call(area)))
		amount = int(round(float(amount) * fx))
	(area as Hurtbox).receive_hit'''),
])

# ---- 4. BulletSpawner：新增尾参 + 转发
sub1('scripts/combat/bullet_spawner.gd', [
    ('\t\tcrit_notify: Callable = Callable()) -> Bullet:',
     '\t\tcrit_notify: Callable = Callable(),\n\t\thit_multiplier_fn: Callable = Callable()) -> Bullet:'),
    ('\tb.crit_notify = crit_notify',
     '\tb.crit_notify = crit_notify\n\t# 【`D-245`】武器特效倍率（秘术能量），空 Callable = 零行为变化\n\tb.hit_multiplier_fn = hit_multiplier_fn'),
    ('\t\tcrit_notify: Callable = Callable()\n) -> void:',
     '\t\tcrit_notify: Callable = Callable(),\n\t\thit_multiplier_fn: Callable = Callable()\n) -> void:'),
    ('\t\t\tfrom_family, damage_multiplier_fn, crit_add, crit_mult_add, crit_notify)',
     '\t\t\tfrom_family, damage_multiplier_fn, crit_add, crit_mult_add, crit_notify, hit_multiplier_fn)'),
])

# ---- 5. WeaponHolder：字段 + 两处 spawn 传参
sub1('scripts/components/weapon_holder.gd', [
    ('var rage_damage_mult: float = 1.0',
     '''var rage_damage_mult: float = 1.0
## 【`D-245`】武器特效倍率回调（秘术能量）：由 `PlayerController._apply_loadout_stats()` 每帧写。
## 空 Callable = 没有特效（默认）。
var hit_multiplier_fn: Callable = Callable()'''),
    ('''			ranged_damage_mult, base_damage_override, &"", damage_multiplier_for, extra_crit_chance,
			extra_crit_mult, crit_notify)
	else:''',
     '''			ranged_damage_mult, base_damage_override, &"", damage_multiplier_for, extra_crit_chance,
			extra_crit_mult, crit_notify, hit_multiplier_fn)
	else:'''),
    ('''			ranged_damage_mult, base_damage_override, &"", damage_multiplier_for, extra_crit_chance,
			extra_crit_mult, crit_notify)

	# 【H1''',
     '''			ranged_damage_mult, base_damage_override, &"", damage_multiplier_for, extra_crit_chance,
			extra_crit_mult, crit_notify, hit_multiplier_fn)

	# 【H1'''),
])

# ---- 6. Player：秘术能量计数 + 回调 + 每帧注入 + 新局清零
sub1('scripts/actors/player.gd', [
    ('\t\tweapons.rage_damage_mult = 1.0 + (character.rage_damage if (_rage_left > 0.0 and character != null) else 0.0)',
     '''\t\tweapons.rage_damage_mult = 1.0 + (character.rage_damage if (_rage_left > 0.0 and character != null) else 0.0)
		# 【`D-245`】秘术能量只挂在奥术发射器上：拿别的枪回调为空 ⇒ 零行为变化。
		# ⚠ 每帧重写：换枪后下一帧就失效，不需要额外的"换枪时清理"分支。
		var w_now := current_weapon()
		weapons.hit_multiplier_fn = Callable(self, "arcane_hit_multiplier") \\
			if (w_now != null and String(w_now.id) == "arcane_launcher") else Callable()'''),
    ('''	_focus_left = 0.0
	_focus_cd = 0.0''',
     '''	_focus_left = 0.0
	_focus_cd = 0.0
	# 【`D-245`】秘术能量连击：跨局不继承
	_arcane_target = 0
	_arcane_streak = 0'''),
    ('''var _rage_left: float = 0.0''',
     '''var _rage_left: float = 0.0
## 【`D-245`】秘术能量：上一次命中的目标 instance_id（0 = 没有）与当前连击数。
## ⚠ 连击数**含**这一次命中：第 1 下 ×1、第 2 下 ×1、第 3 下 ×2 然后清零。
var _arcane_target: int = 0
var _arcane_streak: int = 0'''),
    ('''func strike_cd_left() -> float:''',
     '''## 【`D-245`】**奥术发射器·秘术能量**：命中那一刻由 `Bullet.hit_multiplier_fn` 回调。
## 口径（用户 2026-10-23）：同一目标连续两次命中 ⇒ 对它的下一次伤害 ×200%。
## 连击数含本次：1 ⇒ ×1（streak 1）、2 ⇒ ×1（streak 2）、3 ⇒ ×2 并清零。
## 目标换人或打空不打紧（打空没有命中回调，连击自然保留到下一次命中）。
func arcane_hit_multiplier(hb: Hurtbox) -> float:
	if hb == null:
		return 1.0
	var owner_node := hb.get_parent()
	var tid := 0
	if owner_node != null and is_instance_valid(owner_node):
		tid = int(owner_node.get_instance_id())
	if tid == 0:
		return 1.0
	if tid != _arcane_target:
		_arcane_target = tid
		_arcane_streak = 1
		return 1.0
	_arcane_streak += 1
	if _arcane_streak >= 3:
		_arcane_target = 0
		_arcane_streak = 0
		return 2.0
	return 1.0

func strike_cd_left() -> float:'''),
])

# ---- 7. 手持贴图候选（奥术发射器用 recolored 手枪贴图）
sub1('scripts/actors/player.gd', [
    ('\t"staff": ["res://assets/sprites/weapon_staff_held.png", "res://AI-post/staff_held.png"],',
     '\t"staff": ["res://assets/sprites/weapon_staff_held.png", "res://AI-post/staff_held.png"],\n\t# 【`D-245`】奥术发射器：手枪贴图调色版（未额外消耗生成额度）\n\t"arcane_launcher": ["res://assets/sprites/weapon_arcane_launcher_held.png"],'),
])

print('code patched')
