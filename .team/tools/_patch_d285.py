# -*- coding: utf-8 -*-
## D-285：装备左右难区分 ⇒ 左右侧槽位加「朝向三角」角标 + 右侧件贴图水平镜像。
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
    assert s.count(old) == n, (s.count(old), old[:70])
    return s.replace(old, new)

# ------------------------------------------------------------------ 1. 内嵌类 SideMark
p, s, c = rd('scripts/ui/inventory_screen.gd')

anchor = 'func _make_slot_cell(slot_id: StringName, index: int) -> Control:\n'
assert s.count(anchor) == 1
side_class = '''## 【`D-285`】左右侧槽位的朝向角标：左下/右下角一个小三角，尖端指向那一侧。
## 为什么不用文字：格子只有 24×24、字体只有 12/24 两档，写「左/右」会把图标压掉一半。
## 为什么不用换边框颜色：边框已经承担"武器=蓝 / 消耗品=紫"，再混一层颜色玩家分不清谁是谁。
## ⚠ 必须 `MOUSE_FILTER_IGNORE`：图标盖住的话 24×24 格子的点击会被它吃掉。
class SideMark extends Control:
\tvar dir: int = 0

\tfunc _ready() -> void:
\t\tmouse_filter = Control.MOUSE_FILTER_IGNORE
\t\tsize = Vector2(24.0, 24.0)

\tfunc _draw() -> void:
\t\tif dir == 0:
\t\t\treturn
\t\tvar k := 3.0
\t\tvar cx := 4.5 if dir < 0 else size.x - 4.5
\t\tvar cy := size.y - 4.5
\t\tvar pts := PackedVector2Array()
\t\tif dir < 0:
\t\t\tpts.append(Vector2(cx + k, cy - k))
\t\t\tpts.append(Vector2(cx + k, cy + k))
\t\t\tpts.append(Vector2(cx - k, cy))
\t\telse:
\t\t\tpts.append(Vector2(cx - k, cy - k))
\t\t\tpts.append(Vector2(cx - k, cy + k))
\t\t\tpts.append(Vector2(cx + k, cy))
\t\tdraw_colored_polygon(pts, Palette.PLAYER_HILIGHT)


## 【`D-285`】`slot_left_*` ⇒ -1、`slot_right_*` ⇒ 1、其余 ⇒ 0。
## ⚠ 只认 `slot_` 前缀里的 left/right，⛔ 别按 `SlotIds.ARMOR` 的下标猜（顺序会变）。
static func side_of_slot(slot_id: StringName) -> int:
\tvar t := String(slot_id)
\tif t.begins_with("slot_left_"):
\t\treturn -1
\tif t.begins_with("slot_right_"):
\t\treturn 1
\treturn 0


'''
s = sub(s, anchor, side_class + anchor)

# ------------------------------------------------------------------ 2. 计算 side
old = '''	var border := Palette.OUTLINE
	if SlotIds.is_weapon(slot_id):'''
new = '''	var side := side_of_slot(slot_id)
	var border := Palette.OUTLINE
	if SlotIds.is_weapon(slot_id):'''
s = sub(s, old, new)

# ------------------------------------------------------------------ 3. 武器图标 + 右侧镜像
old = '''		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)
		tr.position = Vector2(2.0, 2.0)
		tr.size = CELL - Vector2(4.0, 4.0)'''
new = '''		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# 【`D-285`】右侧件镜像：同一张图左右看起来就不一样，配合角标双保险
		tr.flip_h = side > 0
		b.add_child(tr)
		tr.position = Vector2(2.0, 2.0)
		tr.size = CELL - Vector2(4.0, 4.0)'''
s = sub(s, old, new)

# ------------------------------------------------------------------ 4. 装备图标 + 右侧镜像
old = '''		var face := UiKit.item_face(item)
		b.add_child(face)
		face.position = Vector2(2.0, 2.0)'''
new = '''		var face := UiKit.item_face(item)
		# 【`D-285`】右侧件镜像（`item_face` 在没 `icon` 时返回 Label，`Label` 没有 `flip_h` ⇒ 先判类型）
		var face_tex := face as TextureRect
		if face_tex != null:
			face_tex.flip_h = side > 0
		b.add_child(face)
		face.position = Vector2(2.0, 2.0)'''
s = sub(s, old, new)

# ------------------------------------------------------------------ 5. 角标（空槽也画，才解决"空格分不出左右"）
old = '''			pip.position = Vector2(4.0 + float(k) * 6.0, 18.0)
			pip.size = Vector2(4.0, 3.0)
	return b'''
new = '''			pip.position = Vector2(4.0 + float(k) * 6.0, 18.0)
			pip.size = Vector2(4.0, 3.0)
	if side != 0:
		# 【`D-285`】角标对空槽也画 —— 玩家抱怨的正是"5×5 一片空格分不出左右手/左右脚"
		var mark := SideMark.new()
		mark.name = "SideMark"
		mark.dir = side
		b.add_child(mark)
		mark.position = Vector2.ZERO
		mark.size = CELL
	return b'''
s = sub(s, old, new)

wr(p, s, c)
print('inventory side marks ok crlf=%s' % c)
