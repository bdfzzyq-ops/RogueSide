import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(s, old, new, n=1):
    got = s.count(old)
    assert got == n, (old[:80], got)
    return s.replace(old, new)

p, s, c = rd('tests/groups/g10_wiring_loot.gd')

s = sub(s,
        '''	# 【task-19 / `Design/20 §7` 迁移】血药 10% → **4%**、装备+武器 5% → **2%**。
	# 2000 次 ⇒ 血药期望 80（容差 ±40%）、内容件期望 40（容差 ±50%）。''',
        '''	# 【task-19 / `Design/20 §7` 迁移】血药 10% → **4%**、装备+武器 5% → 2% →【`D-276` 调回 **8%**】。
	# 2000 次 ⇒ 血药期望 80（容差 ±40%）、内容件期望 160（容差 ±50%）。''')

s = sub(s,
        '''	_check("普通怪：武器装备**合计** ≈ **2%**（2000 次，`Design/20 §7` 由 5% 下调）",
		eq_hits + wp_hits >= 20 and eq_hits + wp_hits <= 60, "%d/2000" % (eq_hits + wp_hits))''',
        '''	_check("普通怪：武器装备**合计** ≈ **8%**（2000 次；`D-276` 把装配率从 2% 调高）",
		eq_hits + wp_hits >= 80 and eq_hits + wp_hits <= 240, "%d/2000" % (eq_hits + wp_hits))''')

s = sub(s,
        '''	_check("【D-63】那 2% 里**装备 ≈ 70%**''',
        '''	_check("【D-63】那 8% 里**装备 ≈ 70%**''')

s = sub(s,
        '''	# ── ② **每杀产出率**采样：金币 52 / 血药 ≈1.04 / 内容件 ≈0.52（400 局 × **26 杀**采样）──''',
        '''	# ── ② **每杀产出率**采样：金币 52 / 血药 ≈1.04 / 内容件 ≈2.08（26 杀 × 8%，`D-276`）──''')

s = sub(s,
        '''	_check("⭐[task-19 ① / `D-158`：26 杀样本] 内容件 ≈ **0.52**（26 杀 × 2%%；实得 %.2f；带宽 ±0.25）"
		% loot_per_run,
		absf(loot_per_run - 0.52) <= 0.25, "%.2f" % loot_per_run)''',
        '''	_check("⭐[task-19 ① / `D-158` + `D-276`：26 杀样本] 内容件 ≈ **2.08**（26 杀 × 8%%；实得 %.2f；带宽 ±0.6）"
		% loot_per_run,
		absf(loot_per_run - 2.08) <= 0.6, "%.2f" % loot_per_run)''')

s = sub(s,
        '''	_clear_enemies()
	main.run_gold = 0
	main.run_materials = 0
	main.run_kills = 0
	player.loadout.reset()
	await _drain_auto_loot(120)
	var boss_scene := main.enemy_scene_for_type(main.BOSS_TYPE_ID)''',
        '''	_clear_enemies()
	main.run_kills = 0
	player.loadout.reset()
	# ⚠ 先抽干地面残留的金币/材料**再**清零：反过来的话前几段留下的地面金币会被算进
	#   Boss 收入（`D-276` 提高装配率后残留变多，实测这条读出 55 > 40）。
	await _drain_auto_loot(120)
	main.run_gold = 0
	main.run_materials = 0
	var boss_scene := main.enemy_scene_for_type(main.BOSS_TYPE_ID)''')

wr(p, s, c)
print('g10 drop-rate expectations updated crlf=%s' % c)
