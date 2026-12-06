import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
p = os.path.join(ROOT, 'scripts/components/weapon_holder.gd')
s = io.open(p, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
s = s.replace('\r\n', '\n')
# 换弹：远程 +10%
old = """	var mana_mult := mana_reload_mult if w != null and w.type_tag != "magic" else 1.0
	return w.reload_time / maxf(reload_speed_mult * gear_reload_mult * mana_mult, 0.01)"""
assert s.count(old) == 1
s = s.replace(old, """	var mana_mult := mana_reload_mult if w != null and w.type_tag != "magic" else 1.0
	# 【`D-236`】聚精会神（远程档）：换弹 +10%；近战档不给换弹加成
	var focus_mult := focus_reload_mult if w != null and w.type_tag != "melee" else 1.0
	return w.reload_time / maxf(reload_speed_mult * gear_reload_mult * mana_mult * focus_mult, 0.01)""")
# 两个开火点：透传 crit_notify
old2 = "\t\t\textra_crit_mult)"
assert s.count(old2) == 2, s.count(old2)
s = s.replace(old2, "\t\t\textra_crit_mult, crit_notify)")
if crlf: s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('weapon_holder reload+notify ok')
