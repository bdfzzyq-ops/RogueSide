extends SceneTree

## 【`D-284`】把第 1 关的房图 dump 成文本，给 mock 脚本画图用（一次性工具，不进测试）。
## 7 列 = 5 关内容 + 休息层 + BOSS。

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261024
	var cols := RoomGraph.columns_for_stage(1)
	var g := RoomGraph.generate(cols, rng)
	print("column_count=%d size=%d filled=%d start=%d content=%d center=%d" % [
		g.column_count, g.size(), g.filled_count(), g.start_node,
		g.content_rooms_per_run(), g.center_row])
	for i in g.size():
		print("NODE %d col=%d row=%d kind=%d links=%s dirs=%s" % [i, g.column_of[i], g.row_of[i], g.kind_of(i), str(g.targets_of(i)), str(g.edge_kinds_of(i))])
	for i in g.boss_nodes():
		print("BOSS %d tier=%s" % [i, g.boss_tier_at(i)])
	quit()
