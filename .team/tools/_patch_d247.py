# -*- coding: utf-8 -*-
"""D-247：武士初始武器「训练木剑」+ 特性「近战伤害增幅」（每次命中 +1%，上限 +100%）。"""
import io, os, sys

ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, s.replace('\r\n', '\n'), crlf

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

# ---------------- 1. weapon_library：注册 + 工厂
sub1('scripts/data/weapon_library.gd', [
    ('\t\t"arcane_launcher"]',
     '\t\t"arcane_launcher",\n\t\t"training_wood"]'),
    ('\t\t"arcane_launcher":\n\t\t\treturn _arcane_launcher()\n',
     '\t\t"arcane_launcher":\n\t\t\treturn _arcane_launcher()\n\t\t"training_wood":\n\t\t\treturn _training_wood()\n'),
    ('# ============================================================ 近战\n',
     '''## 【`D-247`】武士初始武器「训练木剑」：刀类（`type_tag = "melee"`），
## 数值比「刀」低一档（用户 2026-10-23：初始武器 = 训练木剑，种类为刀）。
## 它的特性「近战伤害增幅」不在这里 —— 那是 `PlayerController._melee_multiplier_for()` 里
## 的每命中叠加（每次 +1%，上限 +100%），⛔ 不要写成武器数据里的固定倍率。
static func _training_wood() -> WeaponData:
\tvar w := WeaponData.new()
\tw.id = "training_wood"
\tw.display_name = "训练木剑"
\tw.kind = WeaponData.Kind.MELEE
\tw.type_tag = "melee"
\tw.damage = 4                     # 比「刀」的 6 低一档：训练用
\tw.fire_interval = 0.34
\tw.melee_range = 72.0
\tw.melee_arc_deg = 45.0
\tvar win := _readable_melee_window(0.05, 0.17)
\tw.attack_startup = win.x
\tw.attack_active = 0.11
\tw.attack_recovery = win.y
\tw.knockback_power = 0.85         # 木头比钢轻
\tw.crit_chance = 0.10
\tw.crit_multiplier = CRIT_MULTIPLIER
\tw.shake = 0.4
\tw.magazine_size = 0
\tw.reload_time = 0.0
\tw.uses_ammo = false
\treturn w

# ============================================================ 近战
'''),
])

# ---------------- 2. character_data：武士初始武器
sub1('scripts/data/character_data.gd', [
    ('\tc.base_weapon_id = "katana"', '\tc.base_weapon_id = "training_wood"   # 【`D-247`】训练木剑'),
])

# ---------------- 3. player.gd：近战伤害增幅 + 手持贴图候选
sub1('scripts/actors/player.gd', [
    # 3a 手持贴图候选
    ('\t"arcane_launcher": ["res://assets/sprites/weapon_arcane_launcher_held.png"],\n',
     '\t"arcane_launcher": ["res://assets/sprites/weapon_arcane_launcher_held.png"],\n'
     '\t# 【`D-247`】训练木剑：刀的贴图调木色（未额外消耗生成额度）\n'
     '\t"training_wood": ["res://assets/sprites/weapon_training_wood_held.png"],\n'),
    # 3b 字段
    ('var _arcane_target: int = 0\n',
     '''## 【`D-247`】近战伤害增幅（训练木剑特性）：每次**命中敌方** +1%，上限 +100%（= 1.0）。
## 连击式叠加，⛔ 与局内三选一 / 装备倍率分开存（归因不同）。
var _melee_amp: float = 0.0
var _arcane_target: int = 0
'''),
    # 3c 结算点：在 return 之前叠上并累加
    ('''\tif focus_active() and not _focus_ranged:
\t\tmult *= float(focus_values().get("melee_dmg", 1.0))
\treturn mult''',
     '''\tif focus_active() and not _focus_ranged:
\t\tmult *= float(focus_values().get("melee_dmg", 1.0))
\t# 【`D-247`】训练木剑「近战伤害增幅」：**这一次命中**就把 +1% 算进去（含本次），上限 +100%。
\t# ⚠ 只在这把武器上生效；判据用武器 id（单把武器特例，⛔ 不做成通用规则）。
\tvar w_melee := current_weapon()
\tif w_melee != null and String(w_melee.id) == "training_wood":
\t\t_melee_amp = minf(1.0, _melee_amp + 0.01)
\t\tmult *= 1.0 + _melee_amp
\treturn mult'''),
    # 3d 访问器
    ('func arcane_hit_multiplier(hb: Hurtbox) -> float:',
     '''## 【`D-247`】当前近战伤害增幅（0.0~1.0；大厅/测试读它）。
func melee_amp() -> float:
\treturn _melee_amp


func arcane_hit_multiplier(hb: Hurtbox) -> float:'''),
    # 3e 开新局清零
    ('\t_arcane_target = 0\n\t_arcane_streak = 0\n',
     '\t_arcane_target = 0\n\t_arcane_streak = 0\n\t_melee_amp = 0.0\n'),
])

print('code patched')
