extends SceneTree

func _init() -> void:
	var sizes := {}
	var per_col := {}
	for seed_value in range(1, 61):
		var r := RandomNumberGenerator.new()
		r.seed = seed_value
		var g := RoomGraph.generate(5, r)
		var n := g.size()
		sizes[n] = int(sizes.get(n, 0)) + 1
		var sig := ""
		for c in range(1, 6):
			sig += str(g.nodes_in_column(c).size())
			if c < 5:
				sig += "/"
		per_col[sig] = int(per_col.get(sig, 0)) + 1
	print("SIZES=", sizes)
	print("PERCOL=", per_col)
	# 抽一个种子打印细节（每间的方向）
	var r2 := RandomNumberGenerator.new()
	r2.seed = 20261024
	var g2 := RoomGraph.generate(5, r2)
	print("SEED20261024 size=", g2.size(), " filled=", g2.filled_count())
	for i in g2.size():
		print("NODE ", i, " col=", g2.column_of[i], " row=", g2.row_of[i], " kind=", g2.kinds[i], " links=", g2.links[i], " dirs=", g2.edge_kinds_of(i))
	quit()
