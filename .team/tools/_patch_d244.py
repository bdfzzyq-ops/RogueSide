# -*- coding: utf-8 -*-
"""D-244：法师被动改数值（法杖回蓝 +15% / +25%；非法术远程 射速 +5%/+10%、换弹 +10%/+20%、耗 20/10）。"""
import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def sub1(rel, pairs):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    s = s.replace('\r\n', '\n')
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:80])
        s = s.replace(old, new)
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
    print('patched', rel, 'crlf=%s' % crlf)


# ---------------------------------------------------------------- CharacterData
sub1('scripts/data/character_data.gd', [
    (
        '## 【`D-235`】法力强化（被动）：拿**非法术的远程武器**时，用法力换射速/换弹。\n'
        '## `mana_boost_fire` / `mana_boost_reload` 是**加成比例**（0.10 = +10%）；`mana_drain_per_sec` 是\n'
        '## **"射击窗口内"每秒扣的法力**（含前摇后摇，⛔ 不是"每发一次"，否则单点能省蓝）。\n'
        '## 升级前 / 升级后两档的数值都在这里，选哪一档由 `mana_passive_tier` 决定。\n',
        '## 【`D-235` / `D-244`】法力强化（被动）：拿**非法术的远程武器**时，用法力换射速/换弹。\n'
        '## `mana_boost_fire` / `mana_boost_reload` 是**升级前一档**的加成比例（0.05 = +5%）；\n'
        '## `mana_drain_per_sec` 是**"射击窗口内"每秒扣的法力**（含前摇后摇，⛔ 不是"每发一次"，\n'
        '## 否则单点能省蓝）。升级后一档由 `PlayerController.mana_boost_values()` 按下面三个\n'
        '## `MANA_T2_*` 系数算出来（⛔ 不要在这里再存一份升后的值，否则两处必然漂移）。\n'
        '## 【`D-244` 用户 2026-10-23 口径】升前 +5% / +10% / 20 点每秒；升后 +10% / +20% / 10 点每秒。\n'
        'const MANA_T2_FIRE_MULT: float = 2.0\n'
        'const MANA_T2_RELOAD_MULT: float = 2.0\n'
        'const MANA_T2_DRAIN_MULT: float = 0.5\n'
        '## 【`D-244`】手持**法术武器**（`type_tag == "magic"`）时的法力恢复加成：升前 +15% / 升后 +25%。\n'
        'const MANA_REGEN_BONUS_T1: float = 0.15\n'
        'const MANA_REGEN_BONUS_T2: float = 0.25\n',
    ),
    (
        '\t\tout.append("远程：非法术武器可用法力强化射速 %.0f%% / 换弹 %.0f%%（%.0f 点/秒）" % [\n'
        '\t\t\tmana_boost_fire * 100.0, mana_boost_reload * 100.0, mana_drain_per_sec])\n',
        '\t\t# 【`D-244`】两档都写出来（详细档才显示数值；大致档由 `lobby._short_text_lines()` 负责）\n'
        '\t\tout.append("被动：法术武器回蓝 +%.0f%%（升后 +%.0f%%）；非法术远程武器 射速 +%.0f%%/+%.0f%%、" % [\n'
        '\t\t\tMANA_REGEN_BONUS_T1 * 100.0, MANA_REGEN_BONUS_T2 * 100.0,\n'
        '\t\t\tmana_boost_fire * 100.0, mana_boost_fire * MANA_T2_FIRE_MULT * 100.0])\n'
        '\t\tout.append("      换弹 +%.0f%%/+%.0f%%、耗 %.0f/%.0f 点每秒（射击窗口内）" % [\n'
        '\t\t\tmana_boost_reload * 100.0, mana_boost_reload * MANA_T2_RELOAD_MULT * 100.0,\n'
        '\t\t\tmana_drain_per_sec, mana_drain_per_sec * MANA_T2_DRAIN_MULT])\n',
    ),
    (
        '\tc.mana_boost_fire = 0.10             # 升前 +10%；升后见 `mana_boost_fire_up`\n'
        '\tc.mana_boost_reload = 0.20\n'
        '\tc.mana_drain_per_sec = 20.0\n',
        '\t# 【`D-244`】升前一档：射速 +5% / 换弹 +10% / 20 点每秒；升后由 `MANA_T2_*` 推（+10% / +20% / 10）\n'
        '\tc.mana_boost_fire = 0.05\n'
        '\tc.mana_boost_reload = 0.10\n'
        '\tc.mana_drain_per_sec = 20.0\n',
    ),
])

# ---------------------------------------------------------------- PlayerController
sub1('scripts/actors/player.gd', [
    (
        '## 档位对应的加成（升后：射速 +20% / 换弹 +30% / 每秒扣 10）。⛔ 数值只在 `CharacterData` 里存一份。\n'
        'func mana_boost_values() -> Dictionary:\n'
        '\tif character == null:\n'
        '\t\treturn {"fire": 0.0, "reload": 0.0, "drain": 0.0}\n'
        '\tvar tier2 := mana_passive_tier_now() >= 2\n'
        '\treturn {\n'
        '\t\t"fire": character.mana_boost_fire * (2.0 if tier2 else 1.0),\n'
        '\t\t"reload": character.mana_boost_reload * (1.5 if tier2 else 1.0),\n'
        '\t\t"drain": character.mana_drain_per_sec * (0.5 if tier2 else 1.0),\n'
        '\t}\n',
        '## 档位对应的加成（`D-244` 用户口径：升后 = 射速 +10% / 换弹 +20% / 每秒扣 10）。\n'
        '## ⛔ 数值只在 `CharacterData` 里存一份；这里的系数也取自它（`MANA_T2_*`）。\n'
        'func mana_boost_values() -> Dictionary:\n'
        '\tif character == null:\n'
        '\t\treturn {"fire": 0.0, "reload": 0.0, "drain": 0.0}\n'
        '\tvar tier2 := mana_passive_tier_now() >= 2\n'
        '\treturn {\n'
        '\t\t"fire": character.mana_boost_fire * (CharacterData.MANA_T2_FIRE_MULT if tier2 else 1.0),\n'
        '\t\t"reload": character.mana_boost_reload * (CharacterData.MANA_T2_RELOAD_MULT if tier2 else 1.0),\n'
        '\t\t"drain": character.mana_drain_per_sec * (CharacterData.MANA_T2_DRAIN_MULT if tier2 else 1.0),\n'
        '\t}\n',
    ),
    (
        '## 【`D-243`】手持法杖（`type_tag == "magic"`）时法力恢复更快 —— 用户 2026-10-23 大致档\n'
        '## 写的是「利用法杖加快法力恢复速度」。倍率为本轮自定值（`Q40`），改这一个常量即可。\n'
        'const STAFF_MANA_REGEN_MULT: float = 1.5\n'
        '\n'
        '## 当前每秒法力恢复量（未生效时为 0）。测试用它比对"拿法杖 vs 拿枪"的速率。\n'
        'func mana_regen_rate() -> float:\n'
        '\tif character == null or not character.has_mana:\n'
        '\t\treturn 0.0\n'
        '\tvar base := character.mana_regen_per_sec\n'
        '\tif base <= 0.0:\n'
        '\t\treturn 0.0\n'
        '\tvar w := current_weapon()\n'
        '\tif w != null and String(w.type_tag) == "magic":\n'
        '\t\tbase *= STAFF_MANA_REGEN_MULT\n'
        '\treturn base\n',
        '## 【`D-244`】手持**法术武器**（`type_tag == "magic"`）时的回蓝加成：升前 +15% / 升后 +25%。\n'
        '## （`D-243` 的自定值 1.5 倍已被用户 2026-10-23 的正式口径取代，`Q40` 随之作废。）\n'
        'func mana_regen_bonus() -> float:\n'
        '\tvar tier2 := mana_passive_tier_now() >= 2\n'
        '\treturn CharacterData.MANA_REGEN_BONUS_T2 if tier2 else CharacterData.MANA_REGEN_BONUS_T1\n'
        '\n'
        '## 当前每秒法力恢复量（未生效时为 0）。测试用它比对"拿法术武器 vs 拿枪"的速率。\n'
        'func mana_regen_rate() -> float:\n'
        '\tif character == null or not character.has_mana:\n'
        '\t\treturn 0.0\n'
        '\tvar base := character.mana_regen_per_sec\n'
        '\tif base <= 0.0:\n'
        '\t\treturn 0.0\n'
        '\tvar w := current_weapon()\n'
        '\tif w != null and String(w.type_tag) == "magic":\n'
        '\t\tbase *= 1.0 + mana_regen_bonus()\n'
        '\treturn base\n',
    ),
])

# ---------------------------------------------------------------- g24 测试
sub1('tests/groups/g24_mage.gd', [
    (
        '\t_check("① 被动（升级前）= 射速 +10% / 换弹 +20% / 20 点每秒",\n'
        '\t\tis_equal_approx(m.mana_boost_fire, 0.10) and is_equal_approx(m.mana_boost_reload, 0.20)\n'
        '\t\t\tand is_equal_approx(m.mana_drain_per_sec, 20.0))\n',
        '\t_check("① 被动（升级前）= 射速 +5% / 换弹 +10% / 20 点每秒（`D-244`）",\n'
        '\t\tis_equal_approx(m.mana_boost_fire, 0.05) and is_equal_approx(m.mana_boost_reload, 0.10)\n'
        '\t\t\tand is_equal_approx(m.mana_drain_per_sec, 20.0))\n'
        '\t_check("① 升级后系数：射速 ×2 / 换弹 ×2 / 耗蓝 ×0.5（⇒ +10% / +20% / 10 点）",\n'
        '\t\tis_equal_approx(CharacterData.MANA_T2_FIRE_MULT, 2.0)\n'
        '\t\t\tand is_equal_approx(CharacterData.MANA_T2_RELOAD_MULT, 2.0)\n'
        '\t\t\tand is_equal_approx(CharacterData.MANA_T2_DRAIN_MULT, 0.5)\n'
        '\t\t\tand is_equal_approx(CharacterData.MANA_REGEN_BONUS_T1, 0.15)\n'
        '\t\t\tand is_equal_approx(CharacterData.MANA_REGEN_BONUS_T2, 0.25))\n',
    ),
    (
        '\t# 非法术远程武器：法力强化 +10% 射速 / +20% 换弹\n'
        '\tp.weapons.equip(0, WeaponLibrary.create("pistol"))\n'
        '\tawait _wait(2)\n'
        '\t_check("② 非法术远程 ⇒ 法力强化射速 ×1.10",\n'
        '\t\tis_equal_approx(p.weapons.mana_fire_mult, 1.10), "%.2f" % p.weapons.mana_fire_mult)\n'
        '\t_check("② 非法术远程 ⇒ 法力强化换弹 ×1.20",\n'
        '\t\tis_equal_approx(p.weapons.mana_reload_mult, 1.20), "%.2f" % p.weapons.mana_reload_mult)\n',
        '\t# 非法术远程武器：法力强化 +5% 射速 / +10% 换弹（`D-244`）\n'
        '\tp.weapons.equip(0, WeaponLibrary.create("pistol"))\n'
        '\tawait _wait(2)\n'
        '\t_check("② 非法术远程 ⇒ 法力强化射速 ×1.05",\n'
        '\t\tis_equal_approx(p.weapons.mana_fire_mult, 1.05), "%.2f" % p.weapons.mana_fire_mult)\n'
        '\t_check("② 非法术远程 ⇒ 法力强化换弹 ×1.10",\n'
        '\t\tis_equal_approx(p.weapons.mana_reload_mult, 1.10), "%.2f" % p.weapons.mana_reload_mult)\n',
    ),
    (
        '\t_check("② 法术武器（法杖）⇒ 法力强化倍率回 1.0",\n'
        '\t\tis_equal_approx(p.weapons.mana_fire_mult, 1.0)\n'
        '\t\t\tand is_equal_approx(p.weapons.mana_reload_mult, 1.0),\n'
        '\t\t"%.2f/%.2f" % [p.weapons.mana_fire_mult, p.weapons.mana_reload_mult])\n',
        '\t_check("② 法术武器（法杖）⇒ 法力强化倍率回 1.0",\n'
        '\t\tis_equal_approx(p.weapons.mana_fire_mult, 1.0)\n'
        '\t\t\tand is_equal_approx(p.weapons.mana_reload_mult, 1.0),\n'
        '\t\t"%.2f/%.2f" % [p.weapons.mana_fire_mult, p.weapons.mana_reload_mult])\n'
        '\n'
        '\t# 【`D-244`】法术武器回蓝加成：升前 +15%\n'
        '\tvar rate_gun_t1 := p.mana_regen_rate()\n'
        '\t_check("② 升前：拿法杖回蓝 ×1.15",\n'
        '\t\tis_equal_approx(rate_gun_t1, p.character.mana_regen_per_sec * 1.15),\n'
        '\t\t"%.3f" % rate_gun_t1)\n',
    ),
    (
        '\t_check("④ 第二档：射速 +20%", is_equal_approx(p.weapons.mana_fire_mult, 1.20),\n'
        '\t\t"%.2f" % p.weapons.mana_fire_mult)\n'
        '\t_check("④ 第二档：换弹 +30%", is_equal_approx(p.weapons.mana_reload_mult, 1.30),\n'
        '\t\t"%.2f" % p.weapons.mana_reload_mult)\n',
        '\t_check("④ 第二档：射速 ×1.10（`D-244`）", is_equal_approx(p.weapons.mana_fire_mult, 1.10),\n'
        '\t\t"%.2f" % p.weapons.mana_fire_mult)\n'
        '\t_check("④ 第二档：换弹 ×1.20（`D-244`）", is_equal_approx(p.weapons.mana_reload_mult, 1.20),\n'
        '\t\t"%.2f" % p.weapons.mana_reload_mult)\n'
        '\t_check("④ 第二档：耗蓝 10 点每秒（升前 20）",\n'
        '\t\tis_equal_approx(float(p.mana_boost_values()["drain"]), 10.0),\n'
        '\t\t"%.1f" % float(p.mana_boost_values()["drain"]))\n',
    ),
    (
        '\t_check("⑤ 拿法杖时回蓝更快（法杖 ×%.1f）" % PlayerController.STAFF_MANA_REGEN_MULT,\n'
        '\t\trate_staff > rate_gun and is_equal_approx(rate_staff, rate_gun * PlayerController.STAFF_MANA_REGEN_MULT),\n'
        '\t\t"gun=%.2f staff=%.2f" % [rate_gun, rate_staff])\n',
        '\t_check("⑤ 第二档：拿法杖回蓝 ×1.25（`D-244`）",\n'
        '\t\trate_staff > rate_gun and is_equal_approx(rate_staff, rate_gun * 1.25),\n'
        '\t\t"gun=%.2f staff=%.2f" % [rate_gun, rate_staff])\n'
        '\t_check("⑤ 第二档：回蓝加成常量 = 0.25",\n'
        '\t\tis_equal_approx(p.mana_regen_bonus(), 0.25), "%.2f" % p.mana_regen_bonus())\n',
    ),
])

print('code patched')
