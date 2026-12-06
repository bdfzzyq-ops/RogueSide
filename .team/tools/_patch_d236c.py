import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def sub1(rel, pairs):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    s = s.replace('\r\n', '\n')
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    if crlf: s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
    print('patched', rel, 'crlf=%s' % crlf)

# 1. BulletSpawner：尾参 crit_notify 透传
sub1('scripts/combat/bullet_spawner.gd', [
    ("""	crit_add: float = 0.0,
	crit_mult_add: float = 0.0
) -> Bullet:""",
     """	crit_add: float = 0.0,
	crit_mult_add: float = 0.0,
	crit_notify: Callable = Callable()
) -> Bullet:"""),
    ("""	b.crit_multiplier = weapon.crit_multiplier + crit_mult_add""",
     """	b.crit_multiplier = weapon.crit_multiplier + crit_mult_add
	# 【`D-236`】暴击落地回调（游侠被动）—— 子弹是独立节点，只能逐发注入
	b.crit_notify = crit_notify"""),
    ("""	crit_add: float = 0.0,
	crit_mult_add: float = 0.0
) -> void:""",
     """	crit_add: float = 0.0,
	crit_mult_add: float = 0.0,
	crit_notify: Callable = Callable()
) -> void:"""),
    ("""		spawn(container, scene, weapon, origin, direction, is_enemy, damage_mult, base_damage_override,
			from_family, damage_multiplier_fn, crit_add, crit_mult_add)
		return""",
     """		spawn(container, scene, weapon, origin, direction, is_enemy, damage_mult, base_damage_override,
			from_family, damage_multiplier_fn, crit_add, crit_mult_add, crit_notify)
		return"""),
    ("""		spawn(container, scene, weapon, origin, direction.rotated(offset), is_enemy, damage_mult,
			base_damage_override, from_family, damage_multiplier_fn, crit_add, crit_mult_add)""",
     """		spawn(container, scene, weapon, origin, direction.rotated(offset), is_enemy, damage_mult,
			base_damage_override, from_family, damage_multiplier_fn, crit_add, crit_mult_add, crit_notify)"""),
])

# 2. WeaponHolder：focus 三个倍率 + crit_notify 透传
sub1('scripts/components/weapon_holder.gd', [
    ("""var external_rate_mult: float = 1.0""",
     """var external_rate_mult: float = 1.0
## 【`D-236`】游侠主动「聚精会神」：远程模式（射速 / 换弹）与近战模式（攻速惩罚）分开存。
## 每帧由 `player._apply_loadout_stats()` 覆写 ⇒ 技能一结束下一帧自动回 1.0。
var focus_fire_mult: float = 1.0
var focus_reload_mult: float = 1.0
var focus_melee_rate_mult: float = 1.0
## 【`D-236`】暴击落地回调：逐发传给子弹（游侠被动「暴击后移速 +5%」）。
var crit_notify: Callable = Callable()"""),
    ("""	var trait_mult := trait_melee_rate_mult if w != null and w.type_tag == "melee" else 1.0
	var mana_mult := mana_fire_mult if w != null and w.type_tag != "magic" else 1.0
	return w.fire_interval / maxf(fire_rate_mult * external_rate_mult * gear_rate_mult * trait_mult * mana_mult, 0.01)""",
     """	var trait_mult := trait_melee_rate_mult if w != null and w.type_tag == "melee" else 1.0
	var mana_mult := mana_fire_mult if w != null and w.type_tag != "magic" else 1.0
	# 【`D-236`】聚精会神：远程只吃射速加成，近战只吃攻速惩罚 —— 两档互斥（按技能释放时的手持武器定）
	var focus_mult := 1.0
	if w != null:
		focus_mult = focus_melee_rate_mult if w.type_tag == "melee" else focus_fire_mult
	return w.fire_interval / maxf(fire_rate_mult * external_rate_mult * gear_rate_mult * trait_mult * mana_mult * focus_mult, 0.01)"""),
])
print('done step3')
