# -*- coding: utf-8 -*-
"""D-246：武器品质（粗糙/普通/精良/高端）+ 休息层铁匠「升级」页。"""
import io, os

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
        if n == 0 and new and s.count(new) >= 1:
            continue
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    wr(p, s, crlf)
    print('patched %s crlf=%s' % (rel, crlf))

# ---------------- 1. WeaponData：品质字段
sub1('scripts/data/weapon_data.gd', [(
    '@export var damage: int = 1\n',
    '@export var damage: int = 1\n'
    '## 【`D-246`】武器品质（**只有武器**有；装备走 `EquipmentData.rarity` 那 6 档）。\n'
    '## 0 粗糙 / 1 普通 / 2 精良 / 3 高端（`WeaponLibrary.QUALITY_NAMES`）。\n'
    '## ⚠ 只做**伤害**加成（`WeaponLibrary.quality_mult()`）：⛔ 不改显示名、⛔ 不改掉落表。\n'
    '@export var quality: int = 0\n',
)])

# ---------------- 2. WeaponLibrary：品质表 + 取值函数
sub1('scripts/data/weapon_library.gd', [(
    'static func all_ids() -> Array[String]:\n',
    '## 【`D-246`】武器品质：**武器专用**的四档（装备那 6 档是 `EquipmentData.RARITY_LABELS`）。\n'
    '## 用户 2026-10-23 口径：初始武器统一「粗糙」，休息区铁匠可升到「高端」。\n'
    'const QUALITY_NAMES: Array[String] = ["粗糙", "普通", "精良", "高端"]\n'
    '## 品质 = 纯伤害倍率（`D-246` 自定值，见 `Q42`）：⛔ 不再加别的词条。\n'
    'const QUALITY_DAMAGE_MULT: Array[float] = [1.00, 1.10, 1.25, 1.50]\n'
    '## 品质上限 = 高端（`D-246`：休息区一升到位）\n'
    'const QUALITY_CAP: int = 3\n\n'
    'static func quality_name(q: int) -> String:\n'
    '\treturn QUALITY_NAMES[clampi(q, 0, QUALITY_NAMES.size() - 1)]\n\n'
    'static func quality_mult(q: int) -> float:\n'
    '\treturn QUALITY_DAMAGE_MULT[clampi(q, 0, QUALITY_DAMAGE_MULT.size() - 1)]\n\n'
    'static func all_ids() -> Array[String]:\n',
)])

# ---------------- 3. 新武器默认品质 0（粗糙）
sub1('scripts/data/weapon_library.gd', [(
    '\tw.knockback_power = 1.0\n\tw.shake = 0.35\n\tw.color = Color.WHITE\n',
    '\tw.knockback_power = 1.0\n\tw.shake = 0.35\n\tw.color = Color.WHITE\n'
    '\tw.quality = 0  # 【`D-246`】新造的武器一律「粗糙」；升品质在休息层铁匠（`try_upgrade_weapon()`）\n',
)])

# ---------------- 4. 远程：开火时把品质倍率并进伤害倍率（spawn_fan / spawn 两处，故意都改）
_p, _s, _crlf = rd('scripts/components/weapon_holder.gd')
_old = '\t\t\tranged_damage_mult, base_damage_override'
_new = '\t\t\tranged_damage_mult * WeaponLibrary.quality_mult(w.quality), base_damage_override'
_n = _s.count(_old)
if _n == 0 and _s.count(_new) == 2:
    print('patched scripts/components/weapon_holder.gd (already)')
else:
    assert _n == 2, _n
    _s = _s.replace(_old, _new)
    wr(_p, _s, _crlf)
    print('patched scripts/components/weapon_holder.gd (spawn tails=2)')

# ---------------- 5. 近战：melee_damage_of 里乘品质
sub1('scripts/actors/player.gd', [(
    'func melee_damage_of(w: WeaponData) -> int:\n'
    '\tif w == null or character == null:\n'
    '\t\treturn 0\n'
    '\treturn int(round(float(w.damage) * character.melee_damage_multiplier\n'
    '\t\t* (1.0 + stat_of("melee_damage_mult") / 100.0)))\n',
    'func melee_damage_of(w: WeaponData) -> int:\n'
    '\tif w == null or character == null:\n'
    '\t\treturn 0\n'
    '\t# 【`D-246`】武器品质只加伤害，且从"这把武器自己"取（⛔ 不改共享 `WeaponData.damage`）\n'
    '\treturn int(round(float(w.damage) * WeaponLibrary.quality_mult(w.quality)\n'
    '\t\t* character.melee_damage_multiplier\n'
    '\t\t* (1.0 + stat_of("melee_damage_mult") / 100.0)))\n',
)])

# ---------------- 6. Economy：升级价
sub1('scripts/data/economy.gd', [(
    'const FORGE_GOLD_BASE := 5\n',
    'const FORGE_GOLD_BASE := 5\n'
    '## 【`D-246`】武器品质升级（粗糙 ⇒ 高端）的金币**基准**：25（第 1 关 25，之后 × `COEFF`）。\n'
    '## ⚠ 自定值（用户没给数字）⇒ 见 `Q42`；改这一行即可。\n'
    'const WEAPON_UPGRADE_GOLD_BASE := 25\n',
)])
sub1('scripts/data/economy.gd', [(
    'static func forge_gold(stage: int = 1) -> int:\n\treturn scale(FORGE_GOLD_BASE, stage)\n',
    'static func forge_gold(stage: int = 1) -> int:\n\treturn scale(FORGE_GOLD_BASE, stage)\n\n'
    '## 【`D-246`】武器品质升级价（第 1 关 = 25 金币）\n'
    'static func weapon_upgrade_gold(stage: int = 1) -> int:\n'
    '\treturn scale(WEAPON_UPGRADE_GOLD_BASE, stage)\n',
)])

# ---------------- 7. game.gd：升级入口 + 查询
sub1('scripts/level/game.gd', [(
    '## ⭐ **锻造的唯一入口**',
    '## 【`D-246`】武器品质升级的**唯一入口**（与 `try_forge()` 同一条纪律：界面只调它、⛔ 界面绝不自己扣钱）。\n'
    '## 口径（用户 2026-10-23）：初始武器 = 「粗糙」，休息区铁匠**一次升到「高端」**。\n'
    '## `slot_index` 只认 `SlotIds.WEAPON`（2 个武器槽）；装备品质升级走 `try_forge()`（锻造重铸）。\n'
    '## 返回 `{ok, reason, shortfall, display_name, quality}`，`reason` ∈ `invalid / empty / maxed / gold`。\n'
    '## ⚠ 品质是**每把实例**的字段：改的就是 `WeaponHolder.weapons[slot]` 那一个实例（组件按引用持有）。\n'
    'func try_upgrade_weapon(slot_index: int) -> Dictionary:\n'
    '\tif slot_index < 0 or slot_index >= SlotIds.WEAPON.size():\n'
    '\t\t_play_forge_fail()\n'
    '\t\treturn {"ok": false, "reason": "invalid", "shortfall": 0}\n'
    '\tvar w := weapon_in_slot(slot_index)\n'
    '\tif w == null:\n'
    '\t\t_play_forge_fail()\n'
    '\t\treturn {"ok": false, "reason": "empty", "shortfall": 0}\n'
    '\tif w.quality >= WeaponLibrary.QUALITY_CAP:\n'
    '\t\t_play_forge_fail()\n'
    '\t\treturn {"ok": false, "reason": "maxed", "shortfall": 0}\n'
    '\tvar gold_cost := weapon_upgrade_cost()\n'
    '\tif run_gold < gold_cost:\n'
    '\t\t_play_forge_fail()\n'
    '\t\treturn {"ok": false, "reason": "gold", "shortfall": gold_cost - run_gold}\n'
    '\trun_gold -= gold_cost\n'
    '\tw.quality = WeaponLibrary.QUALITY_CAP\n'
    '\tSfx.play(&"forge_ok")\n'
    '\tif hud != null and player != null:\n'
    '\t\thud.update_hud(player.health, player.current_weapon(), room_index + 1, enemies_alive)\n'
    '\treturn {"ok": true, "reason": "", "shortfall": 0, "display_name": w.display_name,\n'
    '\t\t"quality": w.quality}\n\n'
    '## 【`D-246`】升级价（界面展示用；数值只在 `Economy` 一处）\n'
    'func weapon_upgrade_cost() -> int:\n'
    '\treturn Economy.weapon_upgrade_gold(current_stage())\n\n'
    '## 【`D-246`】取某个武器槽上的实例（空槽 / 越界 ⇒ null）。⛔ 别让界面直接摸 `weapons.weapons`。\n'
    'func weapon_in_slot(slot_index: int) -> WeaponData:\n'
    '\tif player == null or player.weapons == null:\n'
    '\t\treturn null\n'
    '\tif slot_index < 0 or slot_index >= player.weapons.weapons.size():\n'
    '\t\treturn null\n'
    '\treturn player.weapons.weapons[slot_index]\n\n'
    '## ⭐ **锻造的唯一入口**',
)])

# ---------------- 8. forge_screen：升级页真做出来
sub1('scripts/ui/forge_screen.gd', [(
    'func _build_upgrade_tab() -> void:\n'
    '\tvar l := UiKit.label("升级服务待定", UiKit.SIZE_SMALL, Palette.HIT_GOLD)\n'
    '\tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER\n'
    '\tadd_rect(l, Rect2(0.0, GRID_Y + 40.0, UiKit.VIEW.x, 16.0))\n'
    '\tfor i in SlotIds.ARMOR.size():\n'
    '\t\t_build_slot_button(i, true)\n',
    '## 【`D-246`】升级页 = **武器品质**（粗糙 ⇒ 高端，一次到位）；装备品质不在这升（那是锻造重铸）。\n'
    '## 数值全部现读 `host.weapon_upgrade_cost()` / `WeaponLibrary.QUALITY_*`，⛔ 界面不写死第二份。\n'
    'func _build_upgrade_tab() -> void:\n'
    '\tvar cost := 0\n'
    '\tif host != null and host.has_method("weapon_upgrade_cost"):\n'
    '\t\tcost = int(host.weapon_upgrade_cost())\n'
    '\tvar line := "武器品质：%s ⇒ %s　　消耗：金币 %d" % [\n'
    '\t\tWeaponLibrary.quality_name(0), WeaponLibrary.quality_name(WeaponLibrary.QUALITY_CAP), cost]\n'
    '\tvar l := UiKit.label(line, UiKit.SIZE_SMALL, Palette.HIT_GOLD)\n'
    '\tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER\n'
    '\tadd_rect(l, Rect2(0.0, COST_Y, UiKit.VIEW.x, 16.0))\n'
    '\tfor i in SlotIds.WEAPON.size():\n'
    '\t\t_build_weapon_button(i)\n\n'
    'func _build_weapon_button(index: int) -> void:\n'
    '\tvar w: WeaponData = null\n'
    '\tif host != null and host.has_method("weapon_in_slot"):\n'
    '\t\tw = host.weapon_in_slot(index)\n'
    '\tvar text := "武器槽 %d：空" % (index + 1)\n'
    '\tif w != null:\n'
    '\t\ttext = "武器槽 %d：%s（%s）" % [index + 1, w.display_name,\n'
    '\t\t\tWeaponLibrary.quality_name(w.quality)]\n'
    '\tvar b := UiKit.button(text, func() -> void: _on_upgrade_pressed(index))\n'
    '\tb.name = "WeaponSlot%d" % index\n'
    '\tb.disabled = w == null or w.quality >= WeaponLibrary.QUALITY_CAP\n'
    '\tadd_rect(b, Rect2(UiKit.MARGIN + float(index) * 304.0, GRID_Y + 16.0, 288.0, 40.0))\n\n'
    '## 【`D-246`】只调 `host.try_upgrade_weapon()`，⛔ 界面不自己扣钱（与锻造同一条纪律）\n'
    'func _on_upgrade_pressed(index: int) -> void:\n'
    '\tif host == null or not host.has_method("try_upgrade_weapon"):\n'
    '\t\treturn\n'
    '\tvar res: Dictionary = host.try_upgrade_weapon(index)\n'
    '\tif bool(res.get("ok", false)):\n'
    '\t\t_message = "升级成功：%s ⇒ %s" % [String(res.get("display_name", "武器")),\n'
    '\t\t\tWeaponLibrary.quality_name(int(res.get("quality", 0)))]\n'
    '\telse:\n'
    '\t\tmatch String(res.get("reason", "")):\n'
    '\t\t\t"empty": _message = "这个槽没有武器"\n'
    '\t\t\t"maxed": _message = "已经是最高品质（%s）" % WeaponLibrary.quality_name(WeaponLibrary.QUALITY_CAP)\n'
    '\t\t\t"gold": _message = "金币不足（还差 %d）" % int(res.get("shortfall", 0))\n'
    '\t\t\t_: _message = "升不了（%s）" % String(res.get("reason", "?"))\n'
    '\t_sync_from_host()\n'
    '\trebuild()\n',
)])

print('code patched')
