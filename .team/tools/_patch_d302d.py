import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), ('\r\n' in s)

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        assert s.count(old) == 1, (rel, s.count(old), old[:70])
        s = s.replace(old, new, 1)
    wr(p, s, c)
    print('patched', rel)

# DotSource：施加/刷新时顺带维护头顶小牌子
sub('scripts/combat/dot_source.gd', [
    ('''	victim.add_child(dot)
	return dot''',
     '''	victim.add_child(dot)
	# 【`D-302`】头顶小牌子：图标 + 每跳数值（用户 2026-10-24）。只有真的会掉血才挂。
	if damage_per_tick > 0 and total_ticks > 0:
		var badge := victim.get_node_or_null("DotBadge") as DotBadge
		if badge == null and victim is Node2D:
			badge = DotBadge.new()
			victim.add_child(badge)
		if badge != null:
			badge.set_amount(damage_per_tick)
	return dot'''),
    ('''	from_family = from_family_now''',
     '''	from_family = from_family_now
	# 【`D-302`】刷新时同步头顶数值
	if hurtbox != null and is_instance_valid(hurtbox):
		var host := hurtbox.get_parent()
		if host != null:
			var badge := host.get_node_or_null("DotBadge") as DotBadge
			if badge != null:
				badge.set_amount(damage_per_tick)'''),
])
print('done')
