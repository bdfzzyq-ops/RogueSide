import io, os, re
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

def sub(rel, old, new, n=1):
    p, s, c = rd(rel)
    got = s.count(old)
    assert got == n, (rel, got, old[:70])
    s = s.replace(old, new)
    wr(p, s, c)
    print('patched', rel)


# ---------------------------------------------------------------- 1. RoomType.is_boss
sub('scripts/data/room_type.gd',
'''## 【`D-280`】精英房也是"要打的房间"''',
'''## 【`D-283`】Boss 房判定：房图关卡可能有多个 Boss 节点 ⇒ 一律按**房型**判，⛔ 别再比房号。
static func is_boss(kind: int) -> bool:
	return kind == Kind.BOSS

## 【`D-280`】精英房也是"要打的房间"''')

# ---------------------------------------------------------------- 2. LevelDef.room_edge_dirs
sub('scripts/data/level_def.gd',
'''var room_column: Array[int] = []''',
'''var room_edge_dirs: Array = []
var room_column: Array[int] = []''')

sub('scripts/data/level_def.gd',
'''func is_graph_level() -> bool:''',
'''## 【`D-283`】房图关卡：`room_edge_dirs[i]` 与 `room_links[i]` 一一对应（0 上 / 1 前 / 2 下）。
func edge_dirs_of(node: int) -> Array[int]:
	var out: Array[int] = []
	if node < 0 or node >= room_edge_dirs.size():
		return out
	var row: Variant = room_edge_dirs[node]
	if row is Array:
		for v in row:
			out.append(int(v))
	elif int(row) >= 0:
		out.append(int(row))
	return out

func is_graph_level() -> bool:''')

sub('scripts/data/level_def.gd',
'''	d.room_column = room_column.duplicate()''',
'''	d.room_edge_dirs = room_edge_dirs.duplicate(true)
	d.room_column = room_column.duplicate()''')

# ---------------------------------------------------------------- 3. game.gd helpers
sub('scripts/level/game.gd',
'''func in_boss_room() -> bool:
	return current_level != null and room_index == current_level.boss_room_index''',
'''func in_boss_room() -> bool:
	if current_level == null:
		return false
	# 【`D-283`】房图关卡：Boss 可能有多个节点（上/中/下）⇒ 只认房型，不认房号。
	if current_level.is_graph_level():
		return RoomType.is_boss(current_level.room_kind(room_index))
	return room_index == current_level.boss_room_index''')

# 2199 / 2282 / 2975 / 4039 四处比较统一改走 in_boss_room()
sub('scripts/level/game.gd',
'''	if room_index == current_level.boss_room_index:
		# 【`Design/20 §1.4`】Boss 房**不参与波次**''',
'''	if in_boss_room():
		# 【`Design/20 §1.4`】Boss 房**不参与波次**''')

sub('scripts/level/game.gd',
'''	if room_index != current_level.boss_room_index:''',
'''	if not in_boss_room():''')

sub('scripts/level/game.gd',
'''	if current_level == null or room_index == current_level.boss_room_index:
		return {}''',
'''	if current_level == null or in_boss_room():
		return {}''')

sub('scripts/level/game.gd',
'''func _elite_room_list() -> Array:
	if current_level == null or current_level.elite_room_index < 0:
		return []
	return [current_level.elite_room_index]''',
'''func _elite_room_list() -> Array:
	if current_level == null:
		return []
	# 【`D-283`】房图关卡：精英是节点类型（可能有多个）⇒ 扫全图。
	if current_level.is_graph_level():
		var out: Array = []
		for i in current_level.room_types.size():
			if int(current_level.room_types[i]) == RoomType.Kind.ELITE:
				out.append(i)
		return out
	if current_level.elite_room_index < 0:
		return []
	return [current_level.elite_room_index]''')

sub('scripts/level/game.gd',
'''func _is_elite_room() -> bool:
	# 【`D-217`】优先读关卡数据里的 `elite_room_index`（房 5）；没有该字段的老关卡
	# 退回旧口径（按房号 % 5），行为逐位不变。
	if current_level != null and current_level.elite_room_index >= 0:''',
'''func _is_elite_room() -> bool:
	# 【`D-283`】房图关卡：精英是节点类型。
	if current_level != null and current_level.is_graph_level():
		return current_level.room_kind(room_index) == RoomType.Kind.ELITE
	# 【`D-217`】优先读关卡数据里的 `elite_room_index`（房 5）；没有该字段的老关卡
	# 退回旧口径（按房号 % 5），行为逐位不变。
	if current_level != null and current_level.elite_room_index >= 0:''')

sub('scripts/level/game.gd',
'''	if room_index == current_level.boss_room_index:
		return false
	return not RoomType.is_safe(current_level.room_kind(room_index))''',
'''	if in_boss_room():
		return false
	return not RoomType.is_safe(current_level.room_kind(room_index))''')

sub('scripts/level/game.gd',
'''func _demon_room_allowed() -> bool:
	if current_level == null or current_level.elite_room_index < 0:''',
'''func _demon_room_allowed() -> bool:
	# 【`D-283`】房图关卡：恶魔房是节点类型，生成器已保证"只在第 3 列起且上一列有精英"。
	if current_level != null and current_level.is_graph_level():
		return current_level.room_kind(room_index) == RoomType.Kind.EVENT
	if current_level == null or current_level.elite_room_index < 0:''')

sub('scripts/level/game.gd',
'''func _bgm_key_for_room() -> StringName:
	if room_index == current_level.boss_room_index:''',
'''func _bgm_key_for_room() -> StringName:
	if in_boss_room():''')

# ---------------------------------------------------------------- 4. 波次：按列
sub('scripts/level/game.gd',
'''func wave_size_for(room_index_value: int) -> int:''',
'''## 【`D-283`】房图关卡：波数按**列**（第 1 列 1 波、第 2 列 2 波、第 3 列起 3 波）。
func _graph_wave_count(room_index_value: int) -> int:
	if current_level == null or not current_level.is_graph_level():
		return wave_count_for(room_index_value)
	var col := current_level.column_of_node(room_index_value)
	if col <= 0:
		return 1
	return clampi(col, 1, 3)

func wave_size_for(room_index_value: int) -> int:''')

# wave_size_for 本体：图形关卡按列
p, s, c = rd('scripts/level/game.gd')
i = s.index('func wave_size_for(room_index_value: int) -> int:')
j = s.index('\n\n', i)
body = s[i:j]
assert 'clampi(2 + room_index_value / 2, 2, 3)' in body, body
new_body = '''func wave_size_for(room_index_value: int) -> int:
	# 【`D-283`】房图关卡按列；老线性关卡保持旧公式逐位不变。
	if current_level != null and current_level.is_graph_level():
		var col := current_level.column_of_node(room_index_value)
		return clampi(1 + maxi(col, 1), 2, 3)
	return clampi(2 + room_index_value / 2, 2, 3)'''
s = s[:i] + new_body + s[j:]
wr(p, s, c)
print('patched wave_size_for')

sub('scripts/level/game.gd',
'''func _build_room_waves(room_index_value: int) -> Array:''',
'''## 【`D-283`】房图关卡的一份自包含波次：每间房自己按列铺，不从"整关累加器"里切片。
func _build_graph_room_waves(room_index_value: int) -> Array:
	var waves: Array = []
	if current_level == null:
		return waves
	var col := current_level.column_of_node(room_index_value)
	var count := _graph_wave_count(room_index_value)
	var size := wave_size_for(room_index_value)
	var special_type := _pick_roster_by_role(EnemyTypeData.ROLE_SPECIAL, 0)
	var archer_type := _pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 0)
	var mage_type := _pick_roster_by_role(EnemyTypeData.ROLE_RANGED, 1)
	var melee_type := _pick_roster_by_role(EnemyTypeData.ROLE_MELEE, 0)
	var total := count * size
	var special_at := -1
	if not special_type.is_empty() and col >= 2:
		special_at = total - 1
	var non_special := total - (1 if special_at >= 0 else 0)
	var ranged_total := int(floor(float(non_special) * COMPOSE_RANGED_RATIO))
	var mage_total := int(floor(float(ranged_total) * COMPOSE_MAGE_RATIO))
	var rank := 0
	var mage_rank := 0
	var idx := 0
	for k in count:
		var wave: Array[StringName] = []
		for slot in size:
			if idx == special_at:
				wave.append(special_type)
			else:
				@warning_ignore("integer_division")
				var is_ranged: bool = ((rank + 1) * ranged_total) / maxi(non_special, 1) > (rank * ranged_total) / maxi(non_special, 1)
				rank += 1
				if not is_ranged:
					wave.append(melee_type)
				else:
					@warning_ignore("integer_division")
					var mb: int = (mage_rank * mage_total) / maxi(ranged_total, 1)
					@warning_ignore("integer_division")
					var ma: int = ((mage_rank + 1) * mage_total) / maxi(ranged_total, 1)
					mage_rank += 1
					wave.append(mage_type if ma > mb else archer_type)
			idx += 1
		waves.append(wave)
	return waves

func _build_room_waves(room_index_value: int) -> Array:''')

# _build_room_waves 开头分流
p, s, c = rd('scripts/level/game.gd')
i = s.index('func _build_room_waves(room_index_value: int) -> Array:')
j = s.index('\n', i)
head = s[i:j]
new_head = head + '\n\tif current_level != null and current_level.is_graph_level():\n\t\treturn _build_graph_room_waves(room_index_value)'
s = s[:i] + new_head + s[j:]
wr(p, s, c)
print('patched _build_room_waves branch')

# ---------------------------------------------------------------- 5. 三面墙开门
sub('scripts/level/game.gd',
'''	# 【`D-168` 单向房间图】**只有右墙有门**：上/下/左三面整面实墙''',
'''	# 【`D-283`】房图关卡：按每条边的方向把门摆到对应墙上（上墙=楼梯 / 右墙=门 / 下墙=隧道）。
	if current_level != null and current_level.is_graph_level():
		_build_graph_walls(w, h)
		return

	# 【`D-168` 单向房间图】**只有右墙有门**：上/下/左三面整面实墙''')

sub('scripts/level/game.gd',
'''## 【用户 2026-10-17】非起始房的左墙 = 一扇**关闭的大门**''',
'''## 【`D-283`】房图关卡的三面墙开门：每条边一个方向（上 0 / 前 1 / 下 2），
## 同一方向最多一条边 ⇒ 每面墙最多一个门洞。左墙仍是实墙 + 来路大门（单向图不变）。
func _build_graph_walls(w: float, h: float) -> void:
	var targets := current_level.next_room_options(room_index)
	var dirs := current_level.edge_dirs_of(room_index)
	var up_target := -1
	var fwd_target := -1
	var down_target := -1
	for i in mini(targets.size(), dirs.size()):
		match int(dirs[i]):
			0: up_target = int(targets[i])
			1: fwd_target = int(targets[i])
			2: down_target = int(targets[i])
	if dirs.size() < targets.size() and fwd_target < 0:
		fwd_target = int(targets[0])
	var half := minf(DOOR_W * 0.5, minf(w, h) * 0.25)
	# 上墙
	if up_target < 0:
		_add_wall(Rect2(0.0, 0.0, w, WALL))
	else:
		var cx := w * 0.5
		_add_wall(Rect2(0.0, 0.0, cx - half, WALL))
		_add_wall(Rect2(cx + half, 0.0, w - (cx + half), WALL))
		_make_door(Rect2(cx - half, 0.0, half * 2.0, WALL), "up", up_target)
	# 下墙
	if down_target < 0:
		_add_wall(Rect2(0.0, h - WALL, w, WALL))
	else:
		var cx2 := w * 0.5
		_add_wall(Rect2(0.0, h - WALL, cx2 - half, WALL))
		_add_wall(Rect2(cx2 + half, h - WALL, w - (cx2 + half), WALL))
		_make_door(Rect2(cx2 - half, h - WALL, half * 2.0, WALL), "down", down_target)
	# 左墙（实墙 + 来路大门）
	_build_left_gate(w, h)
	_add_wall(Rect2(0.0, WALL, WALL, h - WALL * 2.0))
	# 右墙
	if fwd_target < 0:
		_add_wall(Rect2(w - WALL, WALL, WALL, h - WALL * 2.0))
		return
	var cy := h * 0.5
	var top := cy - half
	var bottom := cy + half
	if top > WALL:
		_add_wall(Rect2(w - WALL, WALL, WALL, top - WALL))
	if (h - WALL) - bottom > 0.0:
		_add_wall(Rect2(w - WALL, bottom, WALL, (h - WALL) - bottom))
	_make_door(Rect2(w - WALL, top, WALL, half * 2.0), "right", fwd_target)

## 【用户 2026-10-17】非起始房的左墙 = 一扇**关闭的大门**''')

print('game.gd stage 2a done')
