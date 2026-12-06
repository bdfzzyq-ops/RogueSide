import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel.replace('/', os.sep))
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

# ---------- 1. weapon_library.gd：id 列表 / 分派 / 工厂 / 关卡掉落池
GOBLIN_FACTORIES = '''
# ============================================================ 第一大关掉落武器（D-249）
## 【`D-249`】用户 2026-10-23：第一大关只掉这四把哥布林武器，**普通~精良**品质、**无特殊词条**。
## ⚠ 不进任何角色的开局武器（`base_weapon_id` 不动）；它们是"掉落池"武器。
## ⚠ 基础伤害刻意低于同类的普通武器 —— 它们出生就带品质 1~2（伤害 ×1.10 / ×1.25）。
static func _goblin_short_sword() -> WeaponData:
	var w := _new_melee("goblin_short_sword", "哥布林短剑", 3, 0.05, 0.08, 0.13, 60.0, 35.0, 0.10)
	# 【task-42 / `Design/26 §2.2-A`】短剑比长剑轻一档
	w.knockback_power = 0.70
	w.shake = 0.4
	return w

static func _goblin_spear() -> WeaponData:
	var w := _new_melee("goblin_spear", "哥布林长矛", 4, 0.05, 0.09, 0.16, 80.0, 25.0, 0.08)
	# 长矛：窄弧长杆，推得略远
	w.knockback_power = 0.80
	w.shake = 0.4
	return w

static func _goblin_bow() -> WeaponData:
	var w := _new_ranged("goblin_bow", "哥布林弓", 2, 0.80, 2.5, 0, 0.0, 0.05)
	w.type_tag = "bow"
	# 与 `bow` 同机制：蓄力越久伤害越高（`Design/16:106`）
	w.charge_time = 0.55
	w.charge_max_damage = 6
	w.knockback_power = 0.75
	w.shake = 0.4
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
	w.bullet_speed = 340.0
	w.knockback_power = 0.80
	w.shake = 0.45
	return w

## 第一大关的武器掉落池（`D-249`）。⛔ 其它大关的池子设计还没给 ⇒ 沿用全库。
const STAGE1_DROP_IDS: Array[String] = ["goblin_short_sword", "goblin_spear", "goblin_bow", "goblin_shaman_staff"]

## 掉落品质区间（`D-249`：普通~精良）。索引见 `QUALITY_NAMES`。
const DROP_QUALITY_MIN: int = 1
const DROP_QUALITY_MAX: int = 2

static func drop_ids_for_stage(stage: int) -> Array[String]:
	if stage <= 1:
		return STAGE1_DROP_IDS.duplicate()
	return all_ids()

## 掉落的品质掷点（`D-249`）。⛔ 只走这一个入口，UI/掉落别各掷一份。
static func roll_drop_quality(rng: RandomNumberGenerator) -> int:
	if rng == null:
		return DROP_QUALITY_MIN
	return rng.randi_range(DROP_QUALITY_MIN, DROP_QUALITY_MAX)

# ============================================================ 新武器的公共骨架
'''
sub1('scripts/data/weapon_library.gd', [
    ('\t\t"wooden_staff"]', '\t\t"wooden_staff",\n\t\t"goblin_short_sword", "goblin_spear", "goblin_bow", "goblin_shaman_staff"]'),
    ('\t\t"wooden_staff":\n\t\t\treturn _wooden_staff()\n',
     '\t\t"wooden_staff":\n\t\t\treturn _wooden_staff()\n'
     '\t\t"goblin_short_sword":\n\t\t\treturn _goblin_short_sword()\n'
     '\t\t"goblin_spear":\n\t\t\treturn _goblin_spear()\n'
     '\t\t"goblin_bow":\n\t\t\treturn _goblin_bow()\n'
     '\t\t"goblin_shaman_staff":\n\t\t\treturn _goblin_shaman_staff()\n'),
    ('\n# ============================================================ 新武器的公共骨架\n', GOBLIN_FACTORIES),
])

# ---------- 2. player.gd：手持贴图
sub1('scripts/actors/player.gd', [
    ('\t"wooden_staff": ["res://assets/sprites/weapon_wooden_staff_held.png"],',
     '\t"wooden_staff": ["res://assets/sprites/weapon_wooden_staff_held.png"],\n'
     '\t# 【`D-249`】第一大关四把哥布林武器（原贴图调哥布林绿/骨色，未额外消耗生成额度）\n'
     '\t"goblin_short_sword": ["res://assets/sprites/weapon_goblin_sword_held.png"],\n'
     '\t"goblin_spear": ["res://assets/sprites/weapon_goblin_spear_held.png"],\n'
     '\t"goblin_bow": ["res://assets/sprites/weapon_goblin_bow_held.png"],\n'
     '\t"goblin_shaman_staff": ["res://assets/sprites/weapon_goblin_staff_held.png"],'),
])

# ---------- 3. game.gd：掉落池按关卡 + 品质掷点
sub1('scripts/level/game.gd', [
    ('\tfor id in WeaponLibrary.all_ids():\n\t\tvar w := WeaponLibrary.create(id)\n\t\tif w.is_melee() != melee:',
     '\t# 【`D-249`】掉落池按关卡取（第一大关 = 四把哥布林武器）；开发模式另走 `all_ids()`，不受影响。\n'
     '\tfor id in WeaponLibrary.drop_ids_for_stage(current_stage()):\n'
     '\t\tvar w := WeaponLibrary.create(id)\n\t\tif w.is_melee() != melee:'),
    ('\t\t\t\t\tvar wp := WeaponPickup.new()\n\t\t\t\t\twp.setup(WeaponLibrary.create(wid), PICKUP_RADIUS)',
     '\t\t\t\t\tvar drop_w := WeaponLibrary.create(wid)\n'
     '\t\t\t\t\tdrop_w.quality = WeaponLibrary.roll_drop_quality(rng)\n'
     '\t\t\t\t\tvar wp := WeaponPickup.new()\n\t\t\t\t\twp.setup(drop_w, PICKUP_RADIUS)'),
    ('\tvar weapon := WeaponLibrary.create(wid)\n\tif weapon == null:\n\t\treturn {"ok": false, "reason": "weapon", "shortfall": 0}',
     '\tvar weapon := WeaponLibrary.create(wid)\n'
     '\tweapon.quality = WeaponLibrary.roll_drop_quality(rng)\n'
     '\tif weapon == null:\n\t\treturn {"ok": false, "reason": "weapon", "shortfall": 0}'),
])

# ---------- 4. 测试钉子：16 → 20 把、远程 10 → 12
sub1('tests/groups/g06_anim_terrain.gd', [
    ('**全库 16 把武器逐把显式写 `attack_startup`**（远程 **%d** 把：10 把 = 0.10、',
     '**全库 20 把武器逐把显式写 `attack_startup`**（远程 **%d** 把：12 把 = 0.10、'),
    ('startup_bad.is_empty() and ranged_ids.size() == 10',
     'startup_bad.is_empty() and ranged_ids.size() == 12'),
    ('\t\t_check("① `WeaponLibrary.all_ids()` = 16 把（旧 4 + 新 9 + 奥术发射器 + 训练木剑）", all_ids.size() == 16, str(all_ids))',
     '\t\t_check("① `WeaponLibrary.all_ids()` = 20 把（含 `D-249` 四把哥布林武器）", all_ids.size() == 20, str(all_ids))'),
    ('PlayerController.held_texture_ids().size() == 16',
     'PlayerController.held_texture_ids().size() == 20'),
])
sub1('tests/groups/g07_items_inventory.gd', [
    ('ids.size() == 16 and null_bad.is_empty()', 'ids.size() == 20 and null_bad.is_empty()'),
])
sub1('tests/groups/g08_enemy_types.gd', [
    ('WeaponLibrary.all_ids().size() == 16', 'WeaponLibrary.all_ids().size() == 20'),
])
print('code patched')
