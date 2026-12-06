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

# A) 奥术手套：三环触发 ⇒ +25% 攻速/移速 5 秒
sub('scripts/actors/player.gd', [
    ('''	else:
		var spark := ArcaneSpark.new()''',
     '''	else:
		# 【`D-302`】奥术手套：三环触发 ⇒ 攻速/移速 +25% 5 秒（可刷新，不叠层）
		if weapons != null:
			var cw := weapons.current_weapon()
			if cw != null and String(cw.id) == "arcane_gauntlet":
				_gauntlet_left = 5.0
		var spark := ArcaneSpark.new()'''),
])

# B) 金色三环：ArcaneRing 加开关
sub('scripts/combat/arcane_ring.gd', [
    ('var rings: int = 1',
     'var rings: int = 1\n## 【`D-302`】奥术手套：三环改金色\nvar use_gold: bool = false'),
    ('\tdraw_arc(Vector2.ZERO, R_INNER, 0.0, TAU, SEGMENTS, Palette.PORTAL_MID, WIDTH)',
     '\tvar inner_col: Color = Palette.HIT_GOLD if use_gold else Palette.PORTAL_MID\n\tdraw_arc(Vector2.ZERO, R_INNER, 0.0, TAU, SEGMENTS, inner_col, WIDTH)'),
    ('\t\tdraw_arc(Vector2.ZERO, R_OUTER, 0.0, TAU, SEGMENTS, Palette.PORTAL_LIGHT, WIDTH)',
     '\t\tvar outer_col: Color = Palette.HIT_ORANGE if use_gold else Palette.PORTAL_LIGHT\n\t\tdraw_arc(Vector2.ZERO, R_OUTER, 0.0, TAU, SEGMENTS, outer_col, WIDTH)'),
])

# C) 三环画出来时把金色开关传进去
sub('scripts/actors/player.gd', [
    ('''	var ring := host.get_node_or_null("ArcaneRing") as ArcaneRing
	if step == 1:''',
     '''	var ring := host.get_node_or_null("ArcaneRing") as ArcaneRing
	# 【`D-302`】奥术手套 ⇒ 金色三环
	var gold := false
	if weapons != null:
		var gw := weapons.current_weapon()
		gold = gw != null and String(gw.id) == "arcane_gauntlet"
	if step == 1:'''),
])
p, s, c = rd('scripts/actors/player.gd')
s = s.replace('''			host.move_child(ring, 0)   # ⛔ 不要用 z_index=-1（会沉到地板下面看不见，D-204 踩过）
		ring.set_rings(1)''', '''			host.move_child(ring, 0)   # ⛔ 不要用 z_index=-1（会沉到地板下面看不见，D-204 踩过）
		ring.use_gold = gold
		ring.set_rings(1)''', 1)
s = s.replace('''			host.move_child(ring, 0)
		ring.set_rings(2)''', '''			host.move_child(ring, 0)
		ring.use_gold = gold
		ring.set_rings(2)''', 1)
wr(p, s, c)
print('patched ring gold')
