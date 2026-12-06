import io, os, shutil
ROOT = r'D:\Project\Game'
def rd(rel):
    p = os.path.join(ROOT, rel); s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), ('\r\n' in s)
def wr(p, s, c):
    if c: s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new, 1)
    wr(p, s, c); print('patched', rel)

# ---- WeaponData fields ----
sub('scripts/data/weapon_data.gd', [(
'''@export var skill_id: StringName = &""
@export var skill_cooldown: float = 8.0''',
'''@export var skill_id: StringName = &""
@export var skill_cooldown: float = 8.0
## 【`D-302`】铁匠升级链：升到高端时替换成这把（空 = 原地升品质）。
@export var upgrade_to: StringName = &""
## 【`D-302`】能不能在铁匠升到高端（只有初始武器与指定的几把可以）。
@export var forge_upgradable: bool = false
## 【`D-303`】追踪延迟：发射后这么久才开始追踪（避免近距离几颗弹道叠在一起看不清）。
@export var homing_delay: float = 0.0
## 【`D-303`】次要技能「环弹」的颗数与追踪倍率。
@export var skill_orb_count: int = 9
@export var skill_homing_mult: float = 2.0''')])

# ---- library: skills / upgrade chain / new weapons ----
sub('scripts/data/weapon_library.gd', [
# arcane launcher: skill + forge chain
('''	w.magazine_size = 13''',
'''	# 【`D-302`】奥术发射器：右键 = 接下来 3 次攻击变三连发（每次只耗 1 发），CD 10s
	w.skill_id = &"burst3"
	w.skill_cooldown = 10.0
	w.forge_upgradable = true
	w.upgrade_to = &"arcane_gauntlet"
	w.magazine_size = 13'''),
# wooden staff: skill + upgrade chain + homing delay
('''	w.homing_turn = 1.6
	w.homing_range = 220.0''',
'''	# 【`D-303`】飞出去 0.5s 才开始追踪（近距离时三颗各走各的，看得出是几颗）
	w.homing_delay = 0.5
	w.homing_turn = 1.6
	w.homing_range = 220.0
	# 【`D-302`】右键 = 身边炸开 9 颗环弹（追踪范围更大），CD 10s
	w.skill_id = &"orb_ring"
	w.skill_cooldown = 10.0
	w.skill_orb_count = 9
	w.forge_upgradable = true
	w.upgrade_to = &"gem_staff"'''),
# training wood: skill + upgrade chain
('''	w.crit_chance = 0.10
	w.crit_multiplier = CRIT_MULTIPLIER
	w.shake = 0.4''',
'''	w.crit_chance = 0.10
	w.crit_multiplier = CRIT_MULTIPLIER
	w.shake = 0.4
	# 【`D-302`】右键 = 像弓一样蓄力，蓄满朝鼠标突进，沿途敌人 +25% 伤害，CD 10s
	w.skill_id = &"charge_dash"
	w.skill_cooldown = 10.0
	w.forge_upgradable = true
	w.upgrade_to = &"katana"'''),
# all_ids: add the two upgrade-only weapons
('''		"goblin_short_sword", "goblin_spear", "goblin_bow", "goblin_shaman_staff"]''',
'''		"goblin_short_sword", "goblin_spear", "goblin_bow", "goblin_shaman_staff",
		# 【`D-302`】升级链产物：只能由铁匠升上来，不进掉落池
		"arcane_gauntlet", "gem_staff"]'''),
])
print('ok')
