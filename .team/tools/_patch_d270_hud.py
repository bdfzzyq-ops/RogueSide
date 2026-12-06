import io
import os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    s = s.replace('\r\n', '\n')
    return p, s, c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub(s, old, new):
    assert s.count(old) == 1, (s.count(old), old[:70])
    return s.replace(old, new, 1)


OLD_CONST = '''const HP_TEXT_Y := MARGIN                            # 16（16..28）
const HP_BAR_Y := HP_TEXT_Y + SIZE_SMALL + 2.0       # 30（30..42：厚度仍是 12）
## 弹药：**血条正下方**（用户原话"血条下面弹药条"），同一套"文字 + 条"
const AMMO_TEXT_Y := HP_BAR_Y + BAR_H + 4.0          # 46（46..58）
const AMMO_BAR_Y := AMMO_TEXT_Y + SIZE_SMALL + 2.0   # 60（60..72）
## 蓝条：排在弹药条下方、同一列。**钩子**：现役角色 `has_mana = false` ⇒ 结构上不画。
const MANA_BAR_Y := AMMO_BAR_Y + BAR_H + 4.0         # 76（76..88）'''

NEW_CONST = '''## 【`D-270`】经验条 + 等级：用户要求「血条上方增加经验条和局外局内等级」⇒ 左上这一列改成
##   经验文字 / 细经验条 / 血量文字 / 血条 / 弹药文字 / 弹药条 / 蓝条，整体下移。
##   ⚠ 这里只动**纵向常量**：测试断言都写 `hp_bar_rect()` / `ammo_bar_rect()` 这类函数与相对关系，
##   不钉绝对 y，所以整体下移不会破测。
const EXP_TEXT_Y := MARGIN                           # 16（16..28）
const EXP_BAR_Y := EXP_TEXT_Y + SIZE_SMALL + 2.0     # 30（30..36）
const EXP_BAR_H := 6.0                               # 细条：与 12px 厚的血条一眼区分
const HP_TEXT_Y := EXP_BAR_Y + EXP_BAR_H + 4.0       # 40（40..52）
const HP_BAR_Y := HP_TEXT_Y + SIZE_SMALL + 2.0       # 54（54..66：厚度仍是 12）
## 弹药：**血条正下方**（用户原话"血条下面弹药条"），同一套"文字 + 条"
const AMMO_TEXT_Y := HP_BAR_Y + BAR_H + 4.0          # 70（70..82）
const AMMO_BAR_Y := AMMO_TEXT_Y + SIZE_SMALL + 2.0   # 84（84..96）
## 蓝条：排在弹药条下方、同一列。**钩子**：现役角色 `has_mana = false` ⇒ 结构上不画。
const MANA_BAR_Y := AMMO_BAR_Y + BAR_H + 4.0         # 100（100..112）

## 【`D-270`】右上角资源行：金币 / 材料（12px，右对齐）。房间标签整体下移一行给它让位。
##   两行布局：资源行 y=16 / 房间标签 y=32 / 房间图 `MAP_Y`=84 不动 ⇒ 三者互不重叠。
const RES_TEXT_Y := MARGIN                           # 16（16..28）
const ROOM_TEXT_Y := RES_TEXT_Y + SIZE_SMALL + 4.0   # 32（32..56，24px 字）
const RES_W := 96.0                                  # 金币 / 材料各自的标签宽（右对齐）
const RES_GAP := 8.0
## 金币标签的右缘贴安全边距；材料标签排在它左边一格
const GOLD_TEXT_X := VIEW.x - MARGIN - RES_W          # 528（528..624）
const MAT_TEXT_X := GOLD_TEXT_X - RES_GAP - RES_W     # 424（424..520）
## 「+N」小字：各自贴在对应计数**左边**，同一行往上浮
const GAIN_W := 56.0
const GAIN_TIME := 0.8
const GAIN_RISE := 8.0'''

OLD_STATIC = '''static func mana_bar_rect() -> Rect2:
	return Rect2(BAR_X, MANA_BAR_Y, BAR_W, BAR_H)'''

NEW_STATIC = OLD_STATIC + '''

## 【`D-270`】经验条矩形（细条，宽度与血条同列同宽）
static func exp_bar_rect() -> Rect2:
	return Rect2(BAR_X, EXP_BAR_Y, BAR_W, EXP_BAR_H)

## 右上角金币 / 材料标签的左上角（右对齐标签 ⇒ 真实绘制从 x 起算、到 x+RES_W 结束）
static func gold_text_pos() -> Vector2:
	return Vector2(GOLD_TEXT_X, RES_TEXT_Y)

static func materials_text_pos() -> Vector2:
	return Vector2(MAT_TEXT_X, RES_TEXT_Y)

## 「+N」小字的位置：贴在各自计数的**左侧**同一行（往上浮由 `_process` 动）
static func gold_gain_pos() -> Vector2:
	return Vector2(GOLD_TEXT_X - GAIN_W, RES_TEXT_Y)

static func materials_gain_pos() -> Vector2:
	return Vector2(MAT_TEXT_X - GAIN_W, RES_TEXT_Y)'''


def main():
    p, s, c = rd('scripts/ui/hud.gd')
    s = sub(s, OLD_CONST, NEW_CONST)
    s = sub(s, OLD_STATIC, NEW_STATIC)

    s = sub(s, '''var _hp_current: float = 0.0
var _hp_max: int = 0''', '''var _hp_current: float = 0.0
var _hp_max: int = 0
## 【`D-270`】局内经验条比例（0..1）。等级 / 经验数字由 `game.gd` 每帧推过来
##（HUD 不持有 `RunUpgrades` —— 与"只读 Health"同一条口径：真相只有一份）。
var _exp_ratio: float = 0.0
## 【`D-270`】金币 / 材料「+N」浮动小字的剩余时间（0 = 不显示）
var _gain_gold_t: float = 0.0
var _gain_mat_t: float = 0.0''')

    s = sub(s, 'var _hp_label: Label = null', '''var _hp_label: Label = null
## 【`D-270`】经验条上面的「局内 Lv.N（局外 Lv.M） 经验/所需」
var _exp_label: Label = null
## 【`D-270`】右上角金币 / 材料计数 + 两个「+N」浮动小字
var _gold_label: Label = null
var _mat_label: Label = null
var _gain_gold_label: Label = null
var _gain_mat_label: Label = null''')

    s = sub(s, '''	# 【I1】血量文字：在血条**上面**（12px，左对齐，与条的 x 对齐）
	_hp_label = _make_label(root, BAR_X, HP_TEXT_Y, SIZE_SMALL)''', '''	# 【`D-270`】经验文字：整列最上面一行（局内等级 + 局外等级 + 经验数字）
	_exp_label = _make_label(root, BAR_X, EXP_TEXT_Y, SIZE_SMALL)

	# 【I1】血量文字：在血条**上面**（12px，左对齐，与条的 x 对齐）
	_hp_label = _make_label(root, BAR_X, HP_TEXT_Y, SIZE_SMALL)

	# 【`D-270`】右上角资源行：金币 / 材料（右对齐）+ 各自的「+N」浮动小字
	_gold_label = _make_label(root, gold_text_pos().x, gold_text_pos().y, SIZE_SMALL)
	_gold_label.size = Vector2(RES_W, float(SIZE_SMALL))
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_mat_label = _make_label(root, materials_text_pos().x, materials_text_pos().y, SIZE_SMALL)
	_mat_label.size = Vector2(RES_W, float(SIZE_SMALL))
	_mat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gain_gold_label = _make_label(root, gold_gain_pos().x, gold_gain_pos().y, SIZE_SMALL)
	_gain_gold_label.size = Vector2(GAIN_W, float(SIZE_SMALL))
	_gain_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gain_gold_label.add_theme_color_override("font_color", Palette.HIT_GOLD)
	_gain_gold_label.modulate.a = 0.0
	_gain_mat_label = _make_label(root, materials_gain_pos().x, materials_gain_pos().y, SIZE_SMALL)
	_gain_mat_label.size = Vector2(GAIN_W, float(SIZE_SMALL))
	_gain_mat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gain_mat_label.add_theme_color_override("font_color", Palette.PLAYER_MID)
	_gain_mat_label.modulate.a = 0.0''')

    s = sub(s, '	_room_label = _make_label(root, VIEW.x - MARGIN - 260.0, MARGIN, SIZE_BODY)',
            '	# 【`D-270`】房间标签下移一行：上面那行（y=16）让给金币 / 材料\n'
            '	_room_label = _make_label(root, VIEW.x - MARGIN - 260.0, ROOM_TEXT_Y, SIZE_BODY)')

    s = sub(s, '''func _process(delta: float) -> void:
	if _message_timer > 0.0:''', '''func _process(delta: float) -> void:
	# 【`D-270`】「+N」浮动小字：往上浮 + 淡出（两个方向各自独立计时，互不打断）
	if _gain_gold_t > 0.0:
		_gain_gold_t = maxf(0.0, _gain_gold_t - delta)
	_tick_gain(_gain_gold_label, _gain_gold_t, gold_gain_pos().y)
	if _gain_mat_t > 0.0:
		_gain_mat_t = maxf(0.0, _gain_mat_t - delta)
	_tick_gain(_gain_mat_label, _gain_mat_t, materials_gain_pos().y)

	if _message_timer > 0.0:''')

    s = sub(s, '''func _on_status_draw() -> void:
	_draw_health_bar()''', '''func _on_status_draw() -> void:
	# 【`D-270`】经验条画在最上面（与血量条同列、更细）
	_draw_exp_bar()
	_draw_health_bar()''')

    s = sub(s, 'func _make_label(parent: Control, x: float, y: float, size: int) -> Label:',
            '''## 【`D-270`】经验条：底 + 亮蓝填充 + 1px 描边（与血条同一套画法，只是更细）
func _draw_exp_bar() -> void:
	var rect := exp_bar_rect()
	_status.draw_rect(rect, BAR_BG, true)
	if _exp_ratio > 0.0:
		_status.draw_rect(bar_fill(rect, _exp_ratio), Palette.PLAYER_MID, true)
	_status.draw_rect(rect, OUTLINE_COLOR, false, 1.0)

## 【`D-270`】「+N」小字动画：`t/GAIN_TIME` 决定透明度，同时向上浮 `GAIN_RISE` 像素。
## 时间到 ⇒ 透明度归 0（节点不删、不重建，避免每拾取一次就 new/queue_free）。
func _tick_gain(label: Label, left: float, base_y: float) -> void:
	if label == null:
		return
	if left <= 0.0:
		label.modulate.a = 0.0
		label.position.y = roundf(base_y)
		return
	var k := clampf(left / GAIN_TIME, 0.0, 1.0)
	label.modulate.a = k
	label.position.y = roundf(base_y - (1.0 - k) * GAIN_RISE)

## 【`D-270`】每帧由 `game.gd` 推过来：金币 / 材料 / 局内等级 + 经验 / 局外等级。
## ⚠ HUD **不持有** `RunUpgrades` 与 `SaveData`：只显示推过来的数，真相仍在 game / 存档里。
func update_run_stats(gold: int, materials: int, run_level: int, run_exp: int,
		run_exp_need: int, meta_level: int) -> void:
	if _gold_label != null:
		_gold_label.text = "金币 %d" % gold
	if _mat_label != null:
		_mat_label.text = "材料 %d" % materials
	if _exp_label != null:
		_exp_label.text = "Lv.%d（局外 %d）  %d/%d" % [run_level, meta_level, run_exp, run_exp_need]
	var need := maxi(1, run_exp_need)
	_exp_ratio = clampf(float(maxi(0, run_exp)) / float(need), 0.0, 1.0)

## 【`D-270`】拿到金币：计数旁边跳一个「+N」（**不再**在屏幕中间弹提示）
func show_gain_gold(amount: int) -> void:
	if amount <= 0 or _gain_gold_label == null:
		return
	_gain_gold_label.text = "+%d" % amount
	_gain_gold_label.position.y = roundf(gold_gain_pos().y)
	_gain_gold_t = GAIN_TIME

## 【`D-270`】拿到材料：同上
func show_gain_material(amount: int) -> void:
	if amount <= 0 or _gain_mat_label == null:
		return
	_gain_mat_label.text = "+%d" % amount
	_gain_mat_label.position.y = roundf(materials_gain_pos().y)
	_gain_mat_t = GAIN_TIME

func _make_label(parent: Control, x: float, y: float, size: int) -> Label:''')

    wr(p, s, c)
    print('hud patched crlf=%s' % c)


main()
