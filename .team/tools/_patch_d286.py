# -*- coding: utf-8 -*-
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

def sub(s, old, new, n=1):
    assert s.count(old) == n, (old[:60], s.count(old))
    return s.replace(old, new)

# ---------------- hud.gd ----------------
p, s, c = rd('scripts/ui/hud.gd')

# 1) 字段：贴图提示行 + 屏幕坐标
s = sub(s, 
'''var _status: Control = null''',
'''var _status: Control = null

## 【`D-286`】鼠标悬停地面武器时的说明行（世界里的东西没有菜单层可挂，只能画在这里）。
## 空数组 = 不显示。行内容由 `GameController` 拼（数据唯一出处仍是 `WeaponLibrary.stat_lines()`）。
var _ground_tip: Array = []
var _ground_tip_pos: Vector2 = Vector2.ZERO''')

# 2) 公开入口 + 断言钩子，插在 room_map 之前
s = sub(s,
'''## 传"按层分列"的房号表''',
'''## 【`D-286`】设置/清除地面武器悬停说明。`at` 是**屏幕坐标**（调用方用 `get_viewport().get_mouse_position()`）。
func set_ground_tip(lines: Array, at: Vector2) -> void:
	_ground_tip = lines.duplicate()
	_ground_tip_pos = at
	if _status != null:
		_status.queue_redraw()

func clear_ground_tip() -> void:
	if _ground_tip.is_empty():
		return
	_ground_tip.clear()
	if _status != null:
		_status.queue_redraw()

## 断言用（深拷贝）
func ground_tip_lines() -> Array:
	return _ground_tip.duplicate()

func ground_tip_visible() -> bool:
	return not _ground_tip.is_empty()

## 传"按层分列"的房号表''')

# 3) 在 _on_status_draw 末尾调用（找到该函数的最后一行之前不好锚，改在函数开头之外：
#    直接在 _on_status_draw 定义后第一行插入绘制调用）
s = sub(s,
'''func _on_status_draw() -> void:''',
'''func _on_status_draw() -> void:
	_draw_ground_tip()''')

# 4) 绘制实现：放在 room_map 颜色函数之前
s = sub(s,
'''## 【`D-279`】类型记号''',
'''## 【`D-286`】地面武器悬停说明：半透明底板 + 首行高亮 + 其余行灰白。
## 坐标是屏幕坐标，⛔ 不要在这里做世界→屏幕换算（调用方给的就是屏幕坐标）。
func _draw_ground_tip() -> void:
	if _ground_tip.is_empty() or _status == null:
		return
	var font := UiKit.font()
	var size := UiKit.SIZE_SMALL
	var line_h := 14.0
	var pad := 6.0
	var max_w := 0.0
	for line in _ground_tip:
		var w := font.get_string_size(String(line), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		max_w = maxf(max_w, w)
	var box := Vector2(max_w + pad * 2.0, line_h * float(_ground_tip.size()) + pad * 2.0)
	var pos := _ground_tip_pos + Vector2(14.0, -box.y * 0.5)
	pos.x = clampf(pos.x, 2.0, UiKit.VIEW.x - box.x - 2.0)
	pos.y = clampf(pos.y, 2.0, UiKit.VIEW.y - box.y - 2.0)
	var rect := Rect2(pos.round(), box.round())
	_status.draw_rect(rect, Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.92), true)
	_status.draw_rect(rect, Palette.OUTLINE, false, 1.0)
	for i in _ground_tip.size():
		var col := Palette.HIT_WHITE if i == 0 else Palette.TERRAIN_LIGHT
		_status.draw_string(font, rect.position + Vector2(pad, pad + line_h * float(i) + 11.0),
			String(_ground_tip[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

## 【`D-279`】类型记号''')

wr(p, s, c)
print('hud patched crlf=%s' % c)

# ---------------- game.gd ----------------
p, s, c = rd('scripts/level/game.gd')

# 1) 常量 + 字段：放在 _rooms_before_stage 之后
s = sub(s,
'''var _rooms_before_stage: int = 0''',
'''var _rooms_before_stage: int = 0

## 【`D-286`】地面武器悬停判定半径（px）。武器图标约 24×24，给一点宽容度但不至于隔着半个房间就弹。
const GROUND_TIP_RADIUS: float = 20.0''')

# 2) _process 里每帧刷新（挂在 _sync_run_stats() 之后）
s = sub(s,
'''	_sync_run_stats()''',
'''	_sync_run_stats()
	_update_ground_tip()''')

# 3) 实现：插在 _sync_run_stats 定义之前
s = sub(s,
'''func _sync_run_stats() -> void:''',
'''## 【`D-286`】鼠标悬停地面武器 ⇒ 屏幕右下弹说明（数据来自 `WeaponLibrary.stat_lines()`，⛔ 不另拼一份）。
## 菜单/暂停时清掉（那些层自己会画提示，混在一起会挡 UI）。
func _update_ground_tip() -> void:
	if hud == null:
		return
	if get_tree().paused or player == null:
		hud.clear_ground_tip()
		return
	var world_tag := get_global_mouse_position()
	var lines := ground_tip_lines_at(world_tag)
	if lines.is_empty():
		hud.clear_ground_tip()
	else:
		hud.set_ground_tip(lines, get_viewport().get_mouse_position())

## 某个世界坐标附近（`GROUND_TIP_RADIUS` 内）的**地面武器**说明行；没有则空数组。
## 单独抽出来是为了能确定性测试（不依赖真实鼠标位置）。
func ground_tip_lines_at(world_pos: Vector2) -> Array[String]:
	var out: Array[String] = []
	if entities == null:
		return out
	var best: WeaponPickup = null
	var best_d := GROUND_TIP_RADIUS
	for node in entities.get_children():
		var wp := node as WeaponPickup
		if wp == null or wp.weapon == null or not is_instance_valid(wp):
			continue
		var d := wp.global_position.distance_to(world_pos)
		if d <= best_d:
			best_d = d
			best = wp
	if best == null:
		return out
	out = WeaponLibrary.stat_lines(best.weapon)
	# 说明框不吃满屏幕：最多 8 行（`stat_lines()` 有十几行，地面提示只给关键几行）
	if out.size() > 8:
		out = out.slice(0, 8)
	return out

func _sync_run_stats() -> void:''')

wr(p, s, c)
print('game patched crlf=%s' % c)
print('code patched')
