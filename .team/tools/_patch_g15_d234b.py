import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
p = os.path.join(ROOT, 'tests/groups/g15_run_upgrades.gd')
s = io.open(p, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
if crlf:
    s = s.replace('\r\n', '\n')

old = """			counted[tier] += 1
"""
new = """			# 【`D-234`】装备类**没有白银档**（E41）⇒ 统计档位分布时把它排掉，
			# 否则它会把白银占比系统性拉低（实测 54.5%，看着像权重坏了，其实是对的口径）。
			if StringName(o.get("id", &"")) != &"eq_upgrade":
				counted[tier] += 1
"""
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

old2 = """	_check("⑥ 档位分布 ≈ 白银 60 / 黄金 30 / 棱彩 10（实测 %.1f / %.1f / %.1f）" % [r0, r1, r2],"""
new2 = """	_check("⑥ 档位分布 ≈ 白银 60 / 黄金 30 / 棱彩 10（不含装备类；实测 %.1f / %.1f / %.1f）" % [r0, r1, r2],"""
assert s.count(old2) == 1, s.count(old2)
s = s.replace(old2, new2)

if crlf:
    s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('tier distribution excludes equip crlf=%s' % crlf)
