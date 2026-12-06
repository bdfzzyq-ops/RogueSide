import io, os

ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    if crlf:
        s = s.replace('\r\n', '\n')
    return p, s, crlf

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
        assert n == 1, (rel, n, old[:80])
        s = s.replace(old, new)
    wr(p, s, crlf)
    print('patched', rel, 'crlf=%s' % crlf)

# ---- 1. WeaponData: mana_cost / homing_turn / homing_range
sub1('scripts/data/weapon_data.gd', [(
    '@export var is_magic: bool = false\n',
    '@export var is_magic: bool = false\n'
    '## \u3010`D-248`\u3011\u6bcf\u6b21\u5f00\u706b\u6d88\u8017\u7684\u6cd5\u529b\u70b9\u6570\uff080 = \u4e0d\u8017\u84dd\uff09\u3002'
    '\u6263\u8d39\u65f6\u673a = **\u771f\u7684\u751f\u6210\u5f39\u4f53\u90a3\u4e00\u523b**\uff08`weapon_holder.gd::_fire_gun()` \u5f00\u5934\uff09\uff0c\n'
    '## \u23d4 \u4e0d\u5728"\u8d77\u624b"\u65f6\u6263\uff1a\u8d77\u624b\u540e\u53ef\u80fd\u88ab\u53d6\u6d88\uff08\u6362\u67aa/\u6ca1\u84dd/\u91cd\u7f6e\uff09\u3002\n'
    '@export var mana_cost: int = 0\n'
    '## \u3010`D-248`\u3011\u5f31\u8ffd\u8e2a\uff1a\u6bcf\u79d2\u6700\u5927\u8f6c\u5411\u89d2\u5ea6\uff08\u5f27\u5ea6\uff09\uff0c0 = \u4e0d\u8ffd\u8e2a\u3002\n'
    '## \u4ec5\u73a9\u5bb6\u5f39\u4e38\u4f1a\u8ffd\u8e2a\uff08\u654c\u4eba\u7684\u90a3\u4e9b\u4e0d\u7ed9\u8fd9\u4e24\u4e2a\u503c\uff09\u3002\n'
    '@export var homing_turn: float = 0.0\n'
    '## \u3010`D-248`\u3011\u8ffd\u8e2a\u641c\u7d22\u534a\u5f84\uff08\u50cf\u7d20\uff09\uff1b\u8d85\u51fa\u8fd9\u4e2a\u8ddd\u79bb\u5c31\u4e0d\u8f6c\u4e86\u3002\n'
    '@export var homing_range: float = 0.0\n',
)])

# ---- 2. WeaponLibrary: all_ids + match + factory
sub1('scripts/data/weapon_library.gd', [(
    '\t\t"training_wood"]',
    '\t\t"training_wood",\n\t\t"wooden_staff"]',
), (
    '\t\t"training_wood":\n\t\t\treturn _training_wood()\n',
    '\t\t"training_wood":\n\t\t\treturn _training_wood()\n'
    '\t\t"wooden_staff":\n\t\t\treturn _wooden_staff()\n',
)])

FACTORY = '''## \u3010`D-248`\u3011\u6728\u5236\u6cd5\u6756\uff08\u6cd5\u5e08\u521d\u59cb\u6b66\u5668\uff09\uff1a\u4e09\u53d1\u5f31\u8ffd\u8e2a\u6cd5\u7403\uff0c\u6bcf\u6b21\u5f00\u706b\u6263 5 \u70b9\u6cd5\u529b\u3002
## \u4e0e\u65e7 `staff`\uff08\u5355\u53d1 9 \u4f24\u5bb3/\u4e0d\u8017\u84dd\uff09**\u5e76\u5b58**\uff1a\u90a3\u628a\u4ecd\u5728\u6389\u843d\u6c60\u91cc\u3002
static func _wooden_staff() -> WeaponData:
\tvar w := _new_ranged("wooden_staff", "\u6728\u5236\u6cd5\u6756", 3, 0.55, 14.0, 0, 0.0, 0.05)
\tw.type_tag = "magic"
\tw.is_magic = true
\tw.bullets_per_shot = 3
\tw.bullet_speed = 360.0
\tw.bullet_size = Vector2(10, 10)
\tw.mana_cost = 5
\tw.homing_turn = 1.6
\tw.homing_range = 220.0
\tw.knockback_power = 0.55
\tw.magazine_size = 0
\tw.reload_time = 0.0
\tw.uses_ammo = false
\treturn w

static func _training_wood() -> WeaponData:'''
sub1('scripts/data/weapon_library.gd', [(
    'static func _training_wood() -> WeaponData:',
    FACTORY,
)])

# ---- 3. \u6cd5\u5e08\u521d\u59cb\u6b66\u5668
sub1('scripts/data/character_data.gd', [(
    '\tc.base_weapon_id = "staff"           # \u6cd5\u672f\u6b66\u5668\u5f00\u5c40\uff08\u6cd5\u529b\u89d2\u8272\u4e0d\u7528"\u975e\u6cd5\u672f\u6b66\u5668"\u8d77\u624b\uff09\n',
    '\t# \u3010`D-248`\u3011\u6cd5\u5e08\u5f00\u5c40 = \u6728\u5236\u6cd5\u6756\uff08\u4e09\u53d1\u5f31\u8ffd\u8e2a\uff0c\u6bcf\u53d1\u6263 5 \u6cd5\u529b\uff09\n'
    '\tc.base_weapon_id = "wooden_staff"\n',
)])

# ---- 4. WeaponHolder: attack_cost_cb + gate
sub1('scripts/components/weapon_holder.gd', [(
    'var hit_multiplier_fn: Callable = Callable()\n',
    'var hit_multiplier_fn: Callable = Callable()\n'
    '## \u3010`D-248`\u3011\u5f00\u706b\u4ee3\u4ef7\u56de\u8c03\uff1a`(cost: int) -> bool`\u2014\u2014\u201c\u591f\u4e0d\u591f + \u6263\u4e0d\u6263\u201d\u4e00\u6b21\u505a\u5b8c\u3002\n'
    '## \u7531 `PlayerController._apply_loadout_stats()` \u6bcf\u5e27\u5199\uff1b\u7a7a Callable = \u4e0d\u6263\u4ee3\u4ef7\uff08\u6076\u610f\u7528\u6cd5\u4f1a\u53d8\u514d\u8d39\uff0c\u4f46\u6ca1\u4eba\u4f1a\u8fd9\u4e48\u63a5\uff09\u3002\n'
    'var attack_cost_cb: Callable = Callable()\n',
), (
    'func _fire_gun(w: WeaponData, origin: Vector2, aim_dir: Vector2, arm_cooldown: bool = true,\n'
    '\t\tbase_damage_override: int = -1) -> void:\n'
    '\tvar container := _resolve_container()\n',
    'func _fire_gun(w: WeaponData, origin: Vector2, aim_dir: Vector2, arm_cooldown: bool = true,\n'
    '\t\tbase_damage_override: int = -1) -> void:\n'
    '\t# \u3010`D-248`\u3011\u6cd5\u529b\u4ee3\u4ef7\uff1a\u5728"\u771f\u7684\u751f\u6210\u5f39\u4f53"\u8fd9\u4e00\u5904\u6263\uff0c\u23d4 \u4e0d\u5728\u8d77\u624b\u65f6\u6263\n'
    '\t# \uff08\u8d77\u624b\u540e\u53ef\u80fd\u88ab\u53d6\u6d88\uff1a\u6362\u67aa / \u5f39\u836f\u4e0d\u8db3 / \u88ab\u6253\u65ad\uff09\u3002\u6263\u4e0d\u6210\u5c31\u4e0d\u5f00\u67aa\u3002\n'
    '\tif w.mana_cost > 0 and attack_cost_cb.is_valid():\n'
    '\t\tif not bool(attack_cost_cb.call(w.mana_cost)):\n'
    '\t\t\t_abort_windup()\n'
    '\t\t\treturn\n'
    '\tvar container := _resolve_container()\n',
)])

# ---- 5. Bullet: \u8ffd\u8e2a\u5b57\u6bb5 + \u8f6c\u5411
sub1('scripts/combat/bullet.gd', [(
    'func _physics_process(delta: float) -> void:\n\tglobal_position += direction * speed * delta\n',
    '## \u3010`D-248`\u3011\u5f31\u8ffd\u8e2a\uff1a\u6bcf\u79d2\u6700\u5927\u8f6c\u5411\u5f27\u5ea6 / \u641c\u7d22\u534a\u5f84\uff080 = \u4e0d\u8ffd\u8e2a\uff09\u3002\n'
    '## \u53ea\u5bf9\u5f52\u5728 `"enemies"` \u7ec4\u91cc\u3001\u4e14 `is_targetable()` \u7684\u654c\u4eba\u751f\u6548\u3002\n'
    'var homing_turn: float = 0.0\n'
    'var homing_range: float = 0.0\n\n'
    'func _steer_homing(delta: float) -> void:\n'
    '\tif homing_turn <= 0.0 or homing_range <= 0.0:\n'
    '\t\treturn\n'
    '\tvar best: Node2D = null\n'
    '\tvar best_d := homing_range * homing_range\n'
    '\tfor n in get_tree().get_nodes_in_group("enemies"):\n'
    '\t\tvar e := n as Node2D\n'
    '\t\tif e == null or not is_instance_valid(e):\n'
    '\t\t\tcontinue\n'
    '\t\tif e.has_method("is_targetable") and not bool(e.call("is_targetable")):\n'
    '\t\t\tcontinue\n'
    '\t\tvar d := global_position.distance_squared_to(e.global_position)\n'
    '\t\tif d < best_d:\n'
    '\t\t\tbest_d = d\n'
    '\t\t\tbest = e\n'
    '\tif best == null:\n'
    '\t\treturn\n'
    '\tvar want := (best.global_position - global_position).angle()\n'
    '\tvar step := clampf(angle_difference(direction.angle(), want), -homing_turn * delta, homing_turn * delta)\n'
    '\tdirection = Vector2.RIGHT.rotated(direction.angle() + step)\n'
    '\trotation = direction.angle()\n\n'
    'func _physics_process(delta: float) -> void:\n'
    '\t_steer_homing(delta)\n'
    '\tglobal_position += direction * speed * delta\n',
)])

# ---- 6. BulletSpawner: \u4ece\u6b66\u5668\u5e26\u8d70\u8ffd\u8e2a\u53c2\u6570
sub1('scripts/combat/bullet_spawner.gd', [(
    '\tb.hit_multiplier_fn = hit_multiplier_fn\n',
    '\tb.hit_multiplier_fn = hit_multiplier_fn\n'
    '\t# \u3010`D-248`\u3011\u5f31\u8ffd\u8e2a\u4e5f\u8ddf\u7740\u6b66\u5668\u8d70\uff1b0 = \u4e0d\u8ffd\u8e2a\uff08\u5927\u591a\u6570\u6b66\u5668\uff09\u3002\n'
    '\tb.homing_turn = weapon.homing_turn\n'
    '\tb.homing_range = weapon.homing_range\n',
)])

# ---- 7. Player: \u6cd5\u529b\u6263\u8d39 + \u6ce8\u5165
sub1('scripts/actors/player.gd', [(
    '\t\tvar w_now := current_weapon()\n'
    '\t\tif w_now != null and String(w_now.id) == "arcane_launcher":\n'
    '\t\t\tweapons.hit_multiplier_fn = Callable(self, "arcane_hit_multiplier")\n'
    '\t\telse:\n'
    '\t\t\tweapons.hit_multiplier_fn = Callable()\n',
    '\t\tvar w_now := current_weapon()\n'
    '\t\tif w_now != null and String(w_now.id) == "arcane_launcher":\n'
    '\t\t\tweapons.hit_multiplier_fn = Callable(self, "arcane_hit_multiplier")\n'
    '\t\telse:\n'
    '\t\t\tweapons.hit_multiplier_fn = Callable()\n'
    '\t\t# \u3010`D-248`\u3011\u6cd5\u529b\u4ee3\u4ef7\u56de\u8c03\uff08\u6728\u5236\u6cd5\u6756\u7b49 `mana_cost > 0` \u7684\u6b66\u5668\u624d\u4f1a\u771f\u6263\uff09\u3002\n'
    '\t\t# \u23d4 \u6bcf\u5e27\u91cd\u5199\uff1a\u6ca1\u84dd\u7684\u89d2\u8272\u81ea\u52a8\u4e0d\u6263\uff0c\u4e0d\u9700\u8981\u610f\u5fd7\u5206\u652f\u3002\n'
    '\t\tweapons.attack_cost_cb = Callable(self, "_spend_attack_mana")\n',
), (
    'func arcane_hit_multiplier(hb: Hurtbox) -> float:\n',
    '## \u3010`D-248`\u3011\u5f00\u706b\u4ee3\u4ef7\u7ed3\u7b97\uff1a\u591f\u5c31\u6263\u5e76\u8fd4\u56de true\uff1b\u4e0d\u591f\u5c31\u4e00\u5206\u4e0d\u6263\u5e76\u8fd4\u56de false\u3002\n'
    '## \u6ca1\u6cd5\u529b\u7cfb\u7edf\u7684\u89d2\u8272\uff08\u6e38\u4fa0/\u6b66\u58eb\uff09\u76f4\u63a5\u653e\u884c\u3002\n'
    'func _spend_attack_mana(cost: int) -> bool:\n'
    '\tif cost <= 0:\n'
    '\t\treturn true\n'
    '\tif character == null or not character.has_mana:\n'
    '\t\treturn true\n'
    '\tif mana < float(cost):\n'
    '\t\treturn false\n'
    '\tmana = maxf(0.0, mana - float(cost))\n'
    '\tmana_regen_left = character.mana_regen_delay\n'
    '\treturn true\n\n'
    'func arcane_hit_multiplier(hb: Hurtbox) -> float:\n',
)])

print('code patched')
