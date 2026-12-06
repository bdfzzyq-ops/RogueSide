import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), ('\r\n' in s)

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        assert s.count(old) == 1, (rel, s.count(old), old[:70])
        s = s.replace(old, new, 1)
    wr(p, s, c)
    print('patched', rel)

# 1) weapon_data: vfx_gold
sub('scripts/data/weapon_data.gd', [
    ('@export var skill_orb_count: int = 9',
     '@export var skill_orb_count: int = 9\n## 【`D-302`】三环特效改金色（奥术手套）\n@export var vfx_gold: bool = false'),
])

# 2) bullet: homing delay field + gate
sub('scripts/combat/bullet.gd', [
    ('\tif homing_turn <= 0.0 or homing_range <= 0.0:\n\t\treturn',
     '\tif homing_turn <= 0.0 or homing_range <= 0.0:\n\t\treturn\n\t## 【`D-302`】飞行不足 `homing_delay` 秒不追踪（木制法杖：近距离要看清是三颗）\n\tif _age < homing_delay:\n\t\treturn'),
])
sub('scripts/combat/bullet.gd', [
    ('var homing_range: float = 0.0',
     'var homing_range: float = 0.0\n## 【`D-302`】起飞后多久才允许追踪\nvar homing_delay: float = 0.0'),
])

# 3) spawner
sub('scripts/combat/bullet_spawner.gd', [
    ('\tb.homing_range = weapon.homing_range',
     '\tb.homing_range = weapon.homing_range\n\tb.homing_delay = weapon.homing_delay'),
])

# 4) weapon_holder: burst / skill rate / orb ring
sub('scripts/components/weapon_holder.gd', [
    ('var hit_hook: Callable = Callable()',
     'var hit_hook: Callable = Callable()\n## 【`D-302`】>0 时这一枪打这么多发（三连发技能；弹匣仍只扣 1 发）\nvar burst_shots: int = 0\n## 【`D-302`】技能加速（奥术手套 +25% 攻速），乘进射速冷却\nvar skill_rate_mult: float = 1.0'),
    ('trait_mult * mana_mult * focus_mult, 0.01)', 'trait_mult * mana_mult * focus_mult * skill_rate_mult, 0.01)'),
    ('\tif w.bullets_per_shot > 1:\n\t\tBulletSpawner.spawn_fan(container, bullet_scene, w, muzzle, aim_dir, w.bullets_per_shot, spread, false,',
     '\t## 【`D-302`】三连发：`burst_shots > 0` ⇒ 这一枪打 3 发（弹匣仍只扣 1 发）\n\tvar shots: int = w.bullets_per_shot\n\tif burst_shots > 0:\n\t\tshots = maxi(shots, burst_shots)\n\tif shots > 1:\n\t\tBulletSpawner.spawn_fan(container, bullet_scene, w, muzzle, aim_dir, shots, spread, false,'),
    ('func _resolve_container() -> Node2D:',
     '''## 【`D-302`】法球环绕：从 `origin` 向四周打 `count` 颗，并给它们更大的追踪范围。
func fire_orb_ring(origin: Vector2, count: int, homing_mult: float) -> void:
\tvar w := current_weapon()
\tvar container := _resolve_container()
\tif w == null or container == null or bullet_scene == null:
\t\treturn
\tvar n := maxi(2, count)
\tfor i in n:
\t\tvar dir := Vector2.RIGHT.rotated(TAU * float(i) / float(n))
\t\tvar b := BulletSpawner.spawn(container, bullet_scene, w, origin + dir * 18.0, dir, false,
\t\t\tranged_damage_mult * WeaponLibrary.quality_mult(w.quality), -1, &"", damage_multiplier_for,
\t\t\textra_crit_chance, extra_crit_mult, crit_notify, hit_multiplier_fn)
\t\tif b == null:
\t\t\tcontinue
\t\tb.homing_turn = maxf(b.homing_turn, 2.4)
\t\tb.homing_range = maxf(b.homing_range, 220.0) * maxf(1.0, homing_mult)
\t\tb.homing_delay = w.homing_delay

func _resolve_container() -> Node2D:'''),
])

# 5) weapon_library: 两个升级产物 + katana 暴击
p, s, c = rd('scripts/data/weapon_library.gd')
old = '\t\t"katana":\n\t\t\treturn _katana()'
assert s.count(old) == 1
s = s.replace(old, old + '\n\t\t# 【`D-302`】铁匠升级链产物：只能由初始武器升上来，⛔ 不进 `all_ids`（不进掉落池）\n\t\t"arcane_gauntlet":\n\t\t\treturn _arcane_gauntlet()\n\t\t"gem_staff":\n\t\t\treturn _gem_staff()', 1)
anchor = 'static func _katana() -> WeaponData:'
assert s.count(anchor) == 1
add = '''## 【`D-302`】奥术手套 = 奥术发射器的升级形态：金色特效，三环触发时 +25% 攻速/移速 5 秒（可刷新）。
static func _arcane_gauntlet() -> WeaponData:
	var w := _arcane_launcher()
	w.id = "arcane_gauntlet"
	w.display_name = "奥术手套"
	w.forge_upgradable = true
	w.upgrade_to = &""
	w.vfx_gold = true
	w.damage = 3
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
	w.bullet_lifetime = w.bullet_lifetime * 1.5
	w.damage = 4
	w.color = Palette.PORTAL_LIGHT
	return w

'''
s = s.replace(anchor, add + anchor, 1)
oldk = 'w.id = "katana"\n\tw.display_name = "刀"'
assert s.count(oldk) == 1
s = s.replace(oldk, oldk + '\n\t# 【`D-302`】用户 2026-10-24：升级后的武士刀 ⇒ **暴击伤害 +50%**（2.0 ⇒ 3.0）\n\tw.crit_multiplier = CRIT_MULTIPLIER * 1.5', 1)
wr(p, s, c)
print('patched weapon_library')

# 6) player: skills + state + gauntlet
sub('scripts/actors/player.gd', [
    ('var _skill_cd_left: float = 0.0',
     'var _skill_cd_left: float = 0.0\n## 【`D-302`】三连发剩余枪数 / 蓄力冲刺剩余蓄力 / 奥术手套增益剩余\nvar _burst_left: int = 0\nvar _stab_left: float = 0.0\nvar _gauntlet_left: float = 0.0'),
    ('\tif w.skill_id == &"poison_edge":\n\t\t_poison_charges = POISON_CHARGES\n\t\t_skill_cd_left = maxf(0.4, w.skill_cooldown)\n\t\treturn true\n\treturn false',
     '''\tif w.skill_id == &"poison_edge":
\t\t_poison_charges = POISON_CHARGES
\t\t_skill_cd_left = maxf(0.4, w.skill_cooldown)
\t\treturn true
\t# 【`D-302`】奥术发射器 / 奥术手套：后 3 枪变三连发（每枪仍只扣 1 发）
\tif w.skill_id == &"burst3":
\t\tweapons.burst_shots = 3
\t\t_burst_left = 3
\t\t_skill_cd_left = maxf(0.4, w.skill_cooldown)
\t\treturn true
\t# 【`D-302`】训练木剑：蓄满朝鼠标冲刺，沿途 +25% 伤害
\tif w.skill_id == &"charge_dash":
\t\t_stab_left = maxf(0.2, w.charge_time)
\t\t_skill_cd_left = maxf(0.4, w.skill_cooldown)
\t\treturn true
\t# 【`D-302`】木制法杖 / 宝石法杖：法球环绕
\tif w.skill_id == &"orb_ring":
\t\tweapons.fire_orb_ring(global_position, w.skill_orb_count, w.skill_homing_mult)
\t\t_skill_cd_left = maxf(0.4, w.skill_cooldown)
\t\treturn true
\treturn false'''),
    ('\t_skill_cd_left = maxf(0.0, _skill_cd_left - delta)',
     '''\t_skill_cd_left = maxf(0.0, _skill_cd_left - delta)
\t# 【`D-302`】蓄力冲刺：按住蓄，松开作废，蓄满自动释放
\tif _stab_left > 0.0:
\t\t_stab_left = maxf(0.0, _stab_left - delta)
\t\tif not Input.is_action_pressed("secondary_fire"):
\t\t\t_stab_left = 0.0
\t\telif _stab_left <= 0.0:
\t\t\t_stab_release()
\t# 【`D-302`】奥术手套：+25% 攻速/移速 5 秒（可刷新）
\tif _gauntlet_left > 0.0:
\t\t_gauntlet_left = maxf(0.0, _gauntlet_left - delta)
\tif weapons != null:
\t\tweapons.skill_rate_mult = 1.25 if _gauntlet_left > 0.0 else 1.0'''),
    ('\tvar speed := base * (1.0 - wither_now() / 100.0)',
     '\tvar speed := base * (1.0 - wither_now() / 100.0)\n\t# 【`D-302`】奥术手套：三环触发后 5 秒移速 +25%\n\tif _gauntlet_left > 0.0:\n\t\tspeed *= 1.25'),
    ('func _on_weapon_fired(shake: float, recoil: Vector2) -> void:',
     '''## 【`D-302`】蓄力冲刺释放：朝鼠标冲一段，对沿途敌人结算 125% 近战伤害。
func _stab_release() -> void:
\tvar w := current_weapon()
\tif w == null:
\t\treturn
\tvar dir := aim_direction
\tif dir.length_squared() < 0.0001:
\t\tdir = Vector2.RIGHT
\tdir = dir.normalized()
\tif dash != null:
\t\tdash.try_strike(dir, 0.4, false, 0.5)
\tvar dmg := int(round(float(melee_damage_of(w)) * 1.25))
\tfor e in get_tree().get_nodes_in_group("enemies"):
\t\tvar eb := e as EnemyBase
\t\tif eb == null or not is_instance_valid(eb) or not eb.is_targetable():
\t\t\tcontinue
\t\tvar rel := eb.global_position - global_position
\t\tvar along := rel.dot(dir)
\t\tif along < -8.0 or along > 130.0 or absf(rel.cross(dir)) > 26.0:
\t\t\tcontinue
\t\tvar hb: Hurtbox = eb.hurtbox
\t\tif hb != null:
\t\t\thb.apply_damage(maxi(1, dmg), global_position, false, 0.6, DamageKind.Kind.MELEE, &"")

## 【`D-302`】技能状态读数（HUD / 测试用）
func stab_charge_left() -> float:
\treturn _stab_left

func burst_left() -> int:
\treturn _burst_left

func gauntlet_left() -> float:
\treturn _gauntlet_left

func _on_weapon_fired(shake: float, recoil: Vector2) -> void:'''),
])

p, s, c = rd('scripts/actors/player.gd')
old = 'func _on_weapon_fired(shake: float, recoil: Vector2) -> void:'
assert s.count(old) == 1
s = s.replace(old, old + '''
	# 【`D-302`】三连发：每开一枪消耗一次，用完恢复单发
	if _burst_left > 0:
		_burst_left -= 1
		if _burst_left <= 0 and weapons != null:
			weapons.burst_shots = 0''', 1)
wr(p, s, c)
print('patched player')

# 7) game.gd 铁匠限制 + 升级链
sub('scripts/level/game.gd', [
    ('\tif w.quality >= WeaponLibrary.FORGE_MAX_QUALITY:\n\t\t_play_forge_fail()\n\t\treturn {"ok": false, "reason": "maxed", "shortfall": 0}',
     '''\tif w.quality >= WeaponLibrary.FORGE_MAX_QUALITY:
\t\t_play_forge_fail()
\t\treturn {"ok": false, "reason": "maxed", "shortfall": 0}
\t# 【`D-302`】只有初始武器与明确标了的武器能升（用户 2026-10-24）
\tif not w.forge_upgradable:
\t\t_play_forge_fail()
\t\treturn {"ok": false, "reason": "forbidden", "shortfall": 0}'''),
    ('\trun_gold -= gold_cost\n\tw.quality = WeaponLibrary.FORGE_MAX_QUALITY\n\tSfx.play(&"forge_ok")',
     '''\trun_gold -= gold_cost
\tw.quality = WeaponLibrary.FORGE_MAX_QUALITY
\t# 【`D-302`】升级链：升满即换下一形态（木剑⇒刀 / 发射器⇒手套 / 法杖⇒宝石法杖）
\tif w.upgrade_to != &"":
\t\tvar nx := WeaponLibrary.create(String(w.upgrade_to))
\t\tif nx != null:
\t\t\tnx.quality = WeaponLibrary.FORGE_MAX_QUALITY
\t\t\tplayer.weapons.equip(slot_index, nx)
\t\t\tplayer.weapons.select(slot_index)
\t\t\tw = nx
\tSfx.play(&"forge_ok")'''),
])
print('done')
