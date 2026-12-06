import io, os
ROOT = r'D:\Project\Game'
p = os.path.join(ROOT, 'tests/groups/g14_rest_forge_chest.gd')
s = io.open(p, encoding='utf-8', newline='').read()
c = '\r\n' in s
s = s.replace('\r\n', '\n')

pairs = [
    # ① 换成初始武器（可升级），并补一条「非升级武器被拒」的钉子
    ('''	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	player.weapons.weapons[1] = null''',
     '''	# 【`D-302`】只有初始武器 / 明确标了 `forge_upgradable` 的武器能升（用户 2026-10-24）
	player.weapons.equip(0, WeaponLibrary.create("arcane_launcher"))
	player.weapons.weapons[1] = null
	var r_forbid := main.try_upgrade_weapon(0)
	player.weapons.equip(0, WeaponLibrary.create("pistol"))
	var r_no := main.try_upgrade_weapon(0)
	_check("⑯ 【`D-302`】没标的武器 ⇒ `forbidden`（手枪升不了）",
		String(r_no.get("reason", "")) == "forbidden" and main.run_gold == main.run_gold,
		"res=%s" % str(r_no))
	player.weapons.equip(0, WeaponLibrary.create("arcane_launcher"))'''),
    ('''	var r_ok := main.try_upgrade_weapon(0)
	_check("⑯ 升级成功 ⇒ 普通直接到高端（`FORGE_MAX_QUALITY`）+ 扣 %d 金币" % cost,
		bool(r_ok.get("ok", false)) and int(r_ok.get("quality", -1)) == WeaponLibrary.FORGE_MAX_QUALITY
			and player.weapons.weapons[0].quality == WeaponLibrary.FORGE_MAX_QUALITY
			and main.run_gold == 5,
		"res=%s gold=%d quality=%d" % [str(r_ok), main.run_gold, player.weapons.weapons[0].quality])''',
     '''	var r_ok := main.try_upgrade_weapon(0)
	_check("⑯ 升级成功 ⇒ 扣 %d 金币 + 升满并**换成下一形态**（奥术发射器 ⇒ 奥术手套）" % cost,
		bool(r_ok.get("ok", false)) and main.run_gold == 5
			and player.weapons.weapons[0] != null
			and String(player.weapons.weapons[0].id) == "arcane_gauntlet"
			and player.weapons.weapons[0].quality == WeaponLibrary.FORGE_MAX_QUALITY,
		"res=%s gold=%d id=%s quality=%d" % [str(r_ok), main.run_gold,
			String(player.weapons.weapons[0].id) if player.weapons.weapons[0] != null else "null",
			player.weapons.weapons[0].quality if player.weapons.weapons[0] != null else -1])'''),
    ('''	# ④ UI：升级页两个武器槽按钮，点了走 host（界面自己不改钱）
	# ⚠ 先把品质/金币摆好再开界面：按钮的 `disabled` 是**建界面那一刻**算的。
	player.weapons.weapons[0].quality = 0''',
     '''	# ④ UI：升级页两个武器槽按钮，点了走 host（界面自己不改钱）
	# ⚠ 先把品质/金币摆好再开界面：按钮的 `disabled` 是**建界面那一刻**算的。
	player.weapons.equip(0, WeaponLibrary.create("arcane_launcher"))
	player.weapons.weapons[0].quality = 0'''),
    ('''		_check("⑯ 点按钮 ⇒ 走 `try_upgrade_weapon()` 真的升级（界面不碰钱）",
			player.weapons.weapons[0].quality == WeaponLibrary.FORGE_MAX_QUALITY
				and main.run_gold == 0,
			"quality=%d gold=%d" % [player.weapons.weapons[0].quality, main.run_gold])''',
     '''		_check("⑯ 点按钮 ⇒ 走 `try_upgrade_weapon()` 真的升级（界面不碰钱）",
			player.weapons.weapons[0] != null
				and String(player.weapons.weapons[0].id) == "arcane_gauntlet"
				and player.weapons.weapons[0].quality == WeaponLibrary.FORGE_MAX_QUALITY
				and main.run_gold == 0,
			"id=%s quality=%d gold=%d" % [
				String(player.weapons.weapons[0].id) if player.weapons.weapons[0] != null else "null",
				player.weapons.weapons[0].quality if player.weapons.weapons[0] != null else -1,
				main.run_gold])'''),
]

for old, new in pairs:
    assert s.count(old) == 1, (s.count(old), old[:60])
    s = s.replace(old, new, 1)

# 删掉多余的 r_forbid 变量（只做占用，避免 UNUSED_VARIABLE）
s = s.replace('''	var r_forbid := main.try_upgrade_weapon(0)
	player.weapons.equip(0, WeaponLibrary.create("pistol"))''',
              '''	player.weapons.equip(0, WeaponLibrary.create("pistol"))''', 1)

if c:
    s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('g14 forge test updated')
