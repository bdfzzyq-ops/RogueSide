# -*- coding: utf-8 -*-
"""D-220 补丁第二段：只改 _spawn_dev_goblins 的函数体（第一段已落其余五处）。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PATH = os.path.join(ROOT, 'scripts/level/game.gd')
s = io.open(PATH, encoding='utf-8', newline='\n').read()

START = 'func _spawn_dev_goblins() -> void:\n'
END = '\n## 【task-42 / G1-D】这一排是为了"看得见变体"'
i = s.index(START)
j = s.index(END, i)
old = s[i:j]

new = '''func _spawn_dev_goblins() -> void:
	var types := EnemyTypeData.all_types()
	if types.is_empty():
		return
	const COL_GAP := 150.0
	const ROW_H := 110.0
	const PER_ROW := 5
	var total := float(PER_ROW - 1) * COL_GAP
	var x0 := arena_size.x * 0.5 - total * 0.5
	var placed := 0
	for type_id in types:
		var scene := enemy_scene_for_type(type_id)
		if scene == null:
			continue                    # 没有外壳的型显式跳过（⛔ 不随便挑一个）
		var skins := EnemyTypeData.skins_for(type_id)
		var skin: StringName = skins[0] if not skins.is_empty() else &"yellow"
		var variant := EnemyTypeData.variant_id(type_id, skin)
		var e := scene.instantiate() as EnemyBase
		if e == null:
			continue
		# 【与木桩同一条纪律】`dummy = true` 必须在 `add_child()` **之前**设（`_ready()` 里就可能进 AI 分支）
		e.dummy = true
		e.variant_id = variant            # ← 方向层靠它取 `assets/goblin8dir/<variant>/<dir>.png`
		# 【`D-220`】Boss 素材是 96×96 单帧（`_spawn_boss()` 里也是这一句）⇒ 这里同样要改，
		# 否则方向层按 48 算 hframes，会把一张图切成 12 帧抖。
		if EnemyTypeData.is_boss(type_id):
			e.dir_frame_w = 96
		e.apply_type_hurt_radius()        # 【D-107】判定半径跟型走（每实例 duplicate 一份 shape）
		e.name = "DevGoblin_%s" % type_id
		entities.add_child(e)
		var col := placed % PER_ROW
		var row := placed / PER_ROW
		e.global_position = Vector2(x0 + float(col) * COL_GAP,
			arena_size.y * 0.14 + float(row) * ROW_H)
		placed += 1
'''

s = s[:i] + new + s[j:]
io.open(PATH, 'w', encoding='utf-8', newline='\n').write(s)
print('goblins rewritten')
