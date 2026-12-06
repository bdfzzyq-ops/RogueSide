## D-222 删除屏幕下方的按键提示（用户 2026-10-21：「删除屏幕下方的按键提示」）
## 做法：基类 `MenuScreen.footer_hint` / `_add_footer_hint()` 整个删掉，各屏的赋值行也删；
## 布局锚点 `footer_hint_y()` 改名叫 `bottom_line_y()`（还有 2 处布局拿它当锚点，不能删）。
## HUD 底部那行操作提示同样删掉。
import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def p(rel):
    return os.path.join(ROOT, rel.replace('/', os.sep))


def rw(rel, pairs):
    path = p(rel)
    s = io.open(path, encoding='utf-8', newline='\n').read()
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    io.open(path, 'w', encoding='utf-8', newline='\n').write(s)
    print('patched', rel)


# ---------- 基类 ----------
rw('scripts/ui/menu_screen.gd', [
    ('''## 底部提示栏要显示的操作说明，子类可覆盖
var footer_hint: String = ""

''', ''''''),
    ('''	_build()
	if footer_hint != "":
		_add_footer_hint()
	_focus_first()''', '''	_build()
	_focus_first()'''),
    ('''# ---------------------------------------------------------------- 底部提示
## 底部提示行。y 按**屏幕安全边距 16px** 反推：
## 360 - 16(下边距) - 16(行高) = 328。（贴到 332 会让下边距只剩 14px，不合规。）
func _add_footer_hint() -> void:
	var l := UiKit.label(footer_hint, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	add_rect(l, Rect2(UiKit.MARGIN, footer_hint_y(), UiKit.VIEW.x - UiKit.MARGIN * 2.0, 16.0))

static func footer_hint_y() -> float:
	return UiKit.VIEW.y - UiKit.MARGIN - 16.0''',
     '''# ---------------------------------------------------------------- 底部锚点
## 【`D-222`】屏幕**不再显示**按键提示行（用户 2026-10-21：按键看 Esc 菜单就行），
## 但有些屏拿这一行的 y 当布局锚点（主菜单底部统计、设置页按钮），所以公式留着。
## 安全边距 16px 反推：360 - 16 - 16 = 328。
static func bottom_line_y() -> float:
	return UiKit.VIEW.y - UiKit.MARGIN - 16.0'''),
])

# ---------- 各屏删掉赋值 ----------
for rel, line in [
    ('scripts/ui/collection_screen.gd', '\tfooter_hint = "Esc 返回大厅"\n'),
    ('scripts/ui/gacha_screen.gd', '\tfooter_hint = "Esc 返回大厅"\n'),
    ('scripts/ui/inventory_screen.gd',
     '\tfooter_hint = "Tab 切页签   回车 装备/卸下   Q 丢弃（拖出背包也可丢）   B / Esc 关闭"\n'),
    ('scripts/ui/lobby.gd', '\tfooter_hint = "方向键 选择   回车 确认   Esc 返回主菜单"\n'),
    ('scripts/ui/main_menu.gd', '\tfooter_hint = "方向键 选择   回车 确认"\n'),
    ('scripts/ui/reward_screen.gd', '\tfooter_hint = "1 / 2 或点击 = 选取    Esc / B = 离开"\n'),
    ('scripts/ui/settings_screen.gd', '\tfooter_hint = "方向键 选择   回车 确认   Esc 返回"\n'),
    ('scripts/ui/settlement.gd', '\tfooter_hint = "回车 确认   Esc 返回大厅"\n'),
    ('scripts/ui/shop_screen.gd',
     '\tfooter_hint = "1 / 2 / 3 或点击 = 购买    4 = 刷新货架    Esc / B = 离开"\n'),
]:
    rw(rel, [(line, '')])

# forge 有两处：赋值 + 自己的条件调用
rw('scripts/ui/forge_screen.gd', [
    ('\tfooter_hint = "点击部位 = 锻造    ← / → = 切页签    1 - 9 = 快捷    Esc / B = 离开"\n', ''),
    ('''	if footer_hint != "":
		_add_footer_hint()
''', ''),
])

# ---------- 锚点改名 ----------
rw('scripts/ui/main_menu.gd', [('footer_hint_y()', 'bottom_line_y()')])
rw('scripts/ui/settings_screen.gd', [('MenuScreen.footer_hint_y()', 'MenuScreen.bottom_line_y()')])
rw('scripts/ui/inventory_screen.gd', [
    ('底部操作提示 y=328（`MenuScreen.footer_hint_y()`）', '底部操作提示 y=328（`MenuScreen.bottom_line_y()`）'),
])
rw('scripts/ui/reward_screen.gd', [
    ('## ⚠ 同 `forge_screen.gd`：`bgm_key` / `footer_hint` **不能靠子类同名成员覆盖**',
     '## ⚠ 同 `forge_screen.gd`：`bgm_key` **不能靠子类同名成员覆盖**'),
])
rw('scripts/ui/pause_menu.gd', [
    ('''	# 【刻意不用基类的 `footer_hint`】基类把它贴在 y=328，而 HUD 的底栏提示就在那一条上 ——''',
     '''	# 【刻意不用基类的底部提示行（`D-222` 已整个删掉，这里只剩历史理由）】它贴在 y=328，而 HUD 的底栏就在那一条上 ——'''),
])

# ---------- HUD 底栏提示 ----------
rw('scripts/ui/hud.gd', [
    ('var _hint_label: Label = null\n', ''),
    ('''	_hint_label = _make_label(root, MARGIN, VIEW.y - MARGIN - SIZE_SMALL, SIZE_SMALL)
	_hint_label.modulate = Palette.TERRAIN_LIGHT
''', ''),
    ('\t_hint_label.text = "WASD 移动  左键射击  R 换弹  空格 位移  Q 换武器  F 拾取  B 背包  Esc 暂停（重开本局在菜单里）  F12 开发者"\n', ''),
])
print('D-222 code patched')
