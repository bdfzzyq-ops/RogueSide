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

rel = 'scripts/data/level1.gd'
p, s, c = rd(rel)
i = s.index('static func _make() -> LevelDef:')
head = s[:i]
new = '''static func _make() -> LevelDef:
	# 【`D-283`】第 1 关改用**侧三角房图**（`Design/03` E51）：5 列 ⇒ 一局走 5 间。
	# 生成是纯函数、种子固定 ⇒ 同一版本每次都长一样（可测），每局的变化走 `run_seed` 的后续工作。
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261024
	var g := RoomGraph.generate(RoomGraph.columns_for_stage(1), rng)
	var d := LevelDef.new()
	d.id = &"level1"
	d.arena_size = Vector2(864.0, 544.0)
	d.pillar_count_min = 2
	d.pillar_count_max = 4
	d.pillar_size_min = 2
	d.pillar_size_max = 3
	d.pillar_gap_tiles = 3.0
	d.enemy_roster = [&"warrior", &"archer", &"mage", &"shaman"]
	d.boss_type_id = &"boss_goblin_king"
	d.room_links = g.links_array()
	d.room_edge_dirs = g.edge_kinds.duplicate(true)
	d.room_types = g.kinds_array()
	d.room_column = g.column_of.duplicate()
	d.room_row = g.row_of.duplicate()
	# Boss 节点可能有多个（上/中/下），Boss 判定按房型走；这里只留一个兼容用的首节点。
	var bosses := g.boss_nodes()
	d.boss_room_index = bosses[0] if not bosses.is_empty() else -1
	d.elite_room_index = -1
	var waves: Array[int] = []
	for node in d.room_types.size():
		if RoomType.is_combat(int(d.room_types[node])):
			var col := g.column_of[node]
			waves.append(clampi(col, 1, 3))
		else:
			waves.append(0)
	d.wave_counts = waves
	return d
'''
s = head + new
wr(p, s, c)
print('level1 graphised')
