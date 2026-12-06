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
    assert got == n, (old[:60], got)
    return s.replace(old, new)

rel = 'scripts/ui/hud.gd'
p, s, c = rd(rel)

old_color = '''func _room_kind_color(r: int) -> Color:
	var kind: int = RoomType.Kind.COMBAT
	if r >= 0 and r < _room_map_kinds.size():
		kind = int(_room_map_kinds[r])
	if kind == RoomType.Kind.REST:
		return Color(0.36, 0.86, 0.52)
	if kind == RoomType.Kind.BOSS:
		return Color(0.86, 0.32, 0.86)
	return Color(0.62, 0.62, 0.70)
'''
new_color = '''func _room_kind_color(r: int) -> Color:
	var kind: int = RoomType.Kind.COMBAT
	if r >= 0 and r < _room_map_kinds.size():
		kind = int(_room_map_kinds[r])
	return room_kind_color(kind)

## 【`D-279`】房图按**节点类型**上色（`Design/03` E27 / E26：类型必须一眼可辨，否则选路没有依据）。
## ⛔ 只上色不够：颜色相近的方块在小尺寸下仍难区分 ⇒ `_draw_room_mark()` 再叠一个记号。
static func room_kind_color(kind: int) -> Color:
	if kind == RoomType.Kind.REST:
		return Color(0.36, 0.86, 0.52)      # 绿 = 休息层
	if kind == RoomType.Kind.BOSS:
		return Color(0.86, 0.32, 0.86)      # 紫 = BOSS
	if kind == RoomType.Kind.MINIGAME:
		return Palette.PLAYER_LIGHT          # 亮蓝 = 小游戏（老虎机）
	if kind == RoomType.Kind.EVENT:
		return Palette.ENEMY_MID             # 红 = 恶魔房（事件）
	return Color(0.62, 0.62, 0.70)          # 灰 = 普通战斗房
'''
s = sub(s, old_color, new_color)

# 在画方块之后、白框之前插入记号绘制
old_cell = '''			if r == _room_map_current:
				_status.draw_rect(rect.grow(1.0), Color(1, 1, 1, 0.95), false, 1.0)
'''
new_cell = '''			# 【`D-279`】类型记号（色块之上的 1 个像素级符号，⛔ 不写文字）
			var kind_now: int = RoomType.Kind.COMBAT
			if r >= 0 and r < _room_map_kinds.size():
				kind_now = int(_room_map_kinds[r])
			_draw_room_mark(rect, kind_now, c.a)
			if r == _room_map_current:
				_status.draw_rect(rect.grow(1.0), Color(1, 1, 1, 0.95), false, 1.0)
'''
s = sub(s, old_cell, new_cell)

# 追加记号函数（放在 map_link_targets 之前）
old_anchor = '## 某房的出边（与 `LevelDef.next_room_options()` 同口径，但 HUD 不依赖 LevelDef 实例）：'
new_anchor = '''## 【`D-279`】类型记号：小游戏 = 圆点（转轮）、恶魔房 = 菱形、休息层 = 两道横条（床）、BOSS = 大 X。
## 颜色取 `Palette`，尺寸都压在 12×12 的格子内（`MAP_CELL`）。
func _draw_room_mark(rect: Rect2, kind: int, alpha: float) -> void:
	var c := Vector2(rect.position.x + MAP_CELL * 0.5, rect.position.y + MAP_CELL * 0.5)
	if kind == RoomType.Kind.MINIGAME:
		_status.draw_circle(c, 2.5, Color(Palette.HIT_GOLD.r, Palette.HIT_GOLD.g, Palette.HIT_GOLD.b, alpha))
	elif kind == RoomType.Kind.EVENT:
		var k := 3.0
		var pts := PackedVector2Array([c + Vector2(0.0, -k), c + Vector2(k, 0.0), c + Vector2(0.0, k), c + Vector2(-k, 0.0)])
		_status.draw_colored_polygon(pts, Color(Palette.HIT_WHITE.r, Palette.HIT_WHITE.g, Palette.HIT_WHITE.b, alpha))
	elif kind == RoomType.Kind.REST:
		var col := Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, alpha)
		_status.draw_rect(Rect2(c.x - 3.0, c.y - 2.0, 6.0, 1.0), col, true)
		_status.draw_rect(Rect2(c.x - 3.0, c.y + 1.0, 6.0, 1.0), col, true)
	elif kind == RoomType.Kind.BOSS:
		var col2 := Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, alpha)
		_status.draw_line(c + Vector2(-3.0, -3.0), c + Vector2(3.0, 3.0), col2, 1.0)
		_status.draw_line(c + Vector2(-3.0, 3.0), c + Vector2(3.0, -3.0), col2, 1.0)

''' + old_anchor
s = sub(s, old_anchor, new_anchor)

# 最远一列渐暗：暗示"前方还有路"（E26 实现含义）
old_dim = '''			var c := _room_kind_color(r)
			if ci < cur_col:
				c.a *= MAP_DIM_ALPHA
'''
new_dim = '''			var c := _room_kind_color(r)
			if ci < cur_col:
				c.a *= MAP_DIM_ALPHA
			# 【`D-279`】最远一列（第 2 层）渐暗 ⇒ 暗示前方还有路（E26：更远的节点不画，用边界渐隐提示）
			if total > 1 and ci == total - 1:
				c.a *= 0.62
'''
s = sub(s, old_dim, new_dim)

wr(p, s, c)
print('hud room map patched crlf=%s' % c)
