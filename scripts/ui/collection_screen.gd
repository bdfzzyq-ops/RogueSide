class_name CollectionScreen
extends MenuScreen

## ============================================================================
## 收藏室（`Design/02-角色与成长.md` **02-009**："账号等级 → 大厅皮肤 / 收藏室皮肤 /
## 抽奖奖池"，并明示"**内容可以后做，但入口要先在**"）
## ============================================================================
##
## 【本轮范围 —— 自主决定，理由写在这里】
## 入口在大厅里挂了一段时间，点它只弹一句"还没做"。用户 2026-10-18 说"先完善大厅"，
## 所以把**不需要任何新数据就能做**的那部分做掉：
##   - **武器图鉴**：`WeaponLibrary.all_ids()` 全量，图标 = `WeaponPickup.icon_for(id)`
##     （与 HUD 主圆、背包格、地上拾取**同一个取图函数** —— `D-187` 的教训）。
##   - **套装图鉴**：5 个主题（吟游诗人 / 忍者 / 哥布林 / 锻造 / 普通）× 9 个部位，
##     图标 = `EquipmentData.armor_icon_for(slot, set_id)`（与背包/装备格同一个函数）。
##
## ⛔ **没做**（需要用户/设计拍板，已记进 `.team/NIGHT_QUESTIONS.md`）：
##   - **解锁/收集进度**（"这件我有没有拿到过"）：`SaveData` 里没有"已见过/已获得"的账本，
##     要做得先加存档字段 ⇒ 属于新系统，不在"完善大厅"范围内。
##   - 收藏室**皮肤**（`02-009` 的账号等级奖励）与抽奖奖池：纯外观，等美术与用户定。
##
## 【只读原则】整屏**不写任何游戏状态**：不扣钱、不改存档、不影响下一局。
##
## 【`D-266` 用户 2026-10-24】「收藏室的视觉效果很差改为不直接显示武器数值，点击可以打开当前武器
## 装备的详细页面，武器除了数值还会额外显示你的获取次数，持有通关次数，使用武器击杀次数」
## ⇒ 网格里**只剩图标 + 名字**（原来第二行挤着「远程 · 伤害 2 · 间隔 0.20s」，一屏 10 行还溢出屏幕）；
##   点一格弹出详情页：完整属性行（`WeaponLibrary.stat_lines()`，唯一出处）+ 三项统计（读存档 `weapon_stats`）。

const COLUMNS_WEAPON: int = 4
const WEAPON_CELL := Vector2(148.0, 26.0)
## 【`D-288`】48 时「武器图鉴 · 20」这行 24 号标题正好压在第一批武器格上 ⇒ 下移到 58，
## 标题本身降成 12 号小字放到 y=38（24 号只留给页面标题「收藏室」，它占到 y=36）。
const WEAPON_ORIGIN := Vector2(18.0, 60.0)
const WEAPON_ICON: float = 20.0

const SET_ORIGIN := Vector2(18.0, 192.0)
const SET_ROW_H: float = 28.0
const SET_ICON: float = 16.0
const SET_ICON_STEP: float = 20.0

## 详情弹层的矩形（盖住整屏，卡片居中）。
const DETAIL_RECT := Rect2(48.0, 36.0, 544.0, 284.0)

## 套装主题 → （显示名，`set_id`）。末项 = 散件（`set_id` 空串 ⇒ `armor_icon_for` 走 plain）。
const THEMES: Array = [
	["吟游诗人套", "set_bard"],
	["忍者套", "set_ninja"],
	["哥布林套", "set_goblin"],
	["锻造件", "set_forged"],
	["普通散件", ""],
]

## 每个主题展示的 9 个部位（左右共用一张图 ⇒ 只取左侧）。
const SLOTS: Array[StringName] = [
	&"slot_helmet", &"slot_mask", &"slot_glasses", &"slot_chest", &"slot_hips",
	&"slot_left_arm", &"slot_left_hand", &"slot_left_leg", &"slot_left_foot",
]

## 武器类型的中文短标签（`WeaponData.type_tag`）。
const TAG_LABELS: Dictionary = {
	"gun": "远程", "melee": "近战", "bow": "弓", "magic": "法术",
}


## 【`D-266`】详情弹层里的节点（关闭时一起清掉；空 = 没开）。
var _detail_nodes: Array[Node] = []


func _build() -> void:

	var t := UiKit.title("收藏室")
	add_child(t)
	UiKit.place(t, (UiKit.VIEW.x - 120.0) * 0.5, 4.0)

	_build_weapons()
	_build_sets()

	# 【为什么要一颗按钮】`tests/groups/g03_room_save_menu.gd::_test_menu_screens_build()`
	# 对**每一屏**都断言"至少有一个 `focus_mode = ALL` 的控件"（纯键盘/手柄玩家必须能走完流程）。
	# Esc 也能返回，但只有 Esc 的界面在这个断言下就是红的 —— 加一颗「返回大厅」既是可达性，也顺手满足断言。
	var back := UiKit.button("返回大厅", func() -> void: _on_back(), UiKit.SIZE_BODY)
	add_child(back)
	UiKit.place_rect(back, Rect2(UiKit.VIEW.x - 160.0, UiKit.VIEW.y - 40.0, 144.0, 28.0))


## ---------------------------------------------------------------- 武器图鉴
func _build_weapons() -> void:
	var ids := WeaponLibrary.all_ids()
	# 【`D-288`】12 号小字 + 固定 y=34：既保证不被页面标题（y=4..34）压住，也不压第一批武器格（y=58 起）
	var head := UiKit.label("武器图鉴 · %d（点击查看详情）" % ids.size(), UiKit.SIZE_SMALL, Palette.PLAYER_LIGHT)
	add_child(head)
	UiKit.place(head, WEAPON_ORIGIN.x, 38.0)

	for i in ids.size():
		var w := WeaponLibrary.create(String(ids[i]))
		if w == null:
			continue
		var col := i % COLUMNS_WEAPON
		var row := int(i / COLUMNS_WEAPON)
		var at := WEAPON_ORIGIN + Vector2(
			float(col) * WEAPON_CELL.x, float(row) * WEAPON_CELL.y)
		_add_weapon_cell(at, w)


func _add_weapon_cell(at: Vector2, w: WeaponData) -> void:
	var cell := Rect2(at, Vector2(WEAPON_CELL.x - 6.0, WEAPON_CELL.y - 4.0))
	var bg := Panel.new()
	UiKit.apply_panel(bg, Palette.TERRAIN_DARK)
	add_child(bg)
	UiKit.place_rect(bg, cell)

	var icon := WeaponPickup.icon_for(String(w.id))
	if icon != null:
		var tr := TextureRect.new()
		tr.texture = icon
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		UiKit.place_rect(tr, Rect2(at + Vector2(3.0, 3.0),
			Vector2(WEAPON_ICON, WEAPON_ICON)))

	# 【`D-266`】网格里只留名字；数值全部挪进详情页（一屏放不下 10 行两行文字）。
	var name_label := UiKit.label(w.display_name, UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	add_child(name_label)
	UiKit.place(name_label, at.x + WEAPON_ICON + 6.0, at.y + 3.0)

	# 透明按钮盖住整格：点哪里都算点这一格；名字兼作测试句柄（`WeaponCell_<id>`）。
	var btn := UiKit.button("", func() -> void: _open_weapon_detail(w), UiKit.SIZE_SMALL)
	btn.name = "WeaponCell_" + String(w.id)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(btn)
	UiKit.place_rect(btn, cell)


## ---------------------------------------------------------------- 武器详情（`D-266`）
## 弹层 = 半透明底 + 一张卡：完整属性行 + 三项统计 + 关闭。
## ⚠ 只读：不扣钱、不改存档（这三项统计是"看账本"，不是"改账本"）。
func _open_weapon_detail(w: WeaponData) -> void:
	_close_weapon_detail()
	if w == null:
		return

	var dim := ColorRect.new()
	dim.name = "WeaponDetailDim"
	dim.color = Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	UiKit.place_rect(dim, Rect2(Vector2.ZERO, UiKit.VIEW))

	var card := Panel.new()
	card.name = "WeaponDetail"
	UiKit.apply_panel(card, Palette.TERRAIN_MID)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(card)
	UiKit.place_rect(card, DETAIL_RECT)
	_detail_nodes.append(dim)
	_detail_nodes.append(card)

	var title := UiKit.label(WeaponLibrary.display_full(w), UiKit.SIZE_BODY, Palette.PLAYER_HILIGHT)
	add_child(title)
	UiKit.place(title, DETAIL_RECT.position.x + 16.0, DETAIL_RECT.position.y + 10.0)
	_detail_nodes.append(title)

	# 属性行：与背包/悬停同一个来源（`WeaponLibrary.stat_lines()`，⛔ 不在这里抄一份数值）
	var y := DETAIL_RECT.position.y + 44.0
	var lines := WeaponLibrary.stat_lines(w)
	var shown := 0
	for line in lines:
		if shown >= 11:
			break
		var l := UiKit.label(String(line), UiKit.SIZE_SMALL, Palette.STEEL_HI)
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		add_child(l)
		UiKit.place_rect(l, Rect2(DETAIL_RECT.position.x + 16.0, y,
			DETAIL_RECT.size.x - 32.0, 16.0))
		_detail_nodes.append(l)
		y += 16.0
		shown += 1

	# 三项统计（`D-266`）：获取次数 / 持有通关次数 / 使用击杀次数
	var st := App.save_data().weapon_stat(String(w.id))
	y += 8.0
	var head := UiKit.label("我的记录", UiKit.SIZE_SMALL, Palette.HIT_GOLD)
	add_child(head)
	UiKit.place(head, DETAIL_RECT.position.x + 16.0, y)
	_detail_nodes.append(head)
	y += 18.0
	for line_text in [
		"获取次数：%d" % int(st.get("acquired", 0)),
		"持有通关次数：%d" % int(st.get("clears", 0)),
		"使用武器击杀次数：%d" % int(st.get("kills", 0)),
	]:
		var l2 := UiKit.label(String(line_text), UiKit.SIZE_SMALL, Palette.STEEL_HI)
		add_child(l2)
		UiKit.place(l2, DETAIL_RECT.position.x + 16.0, y)
		_detail_nodes.append(l2)
		y += 16.0

	var close := UiKit.button("关闭", func() -> void: _close_weapon_detail(), UiKit.SIZE_BODY)
	close.name = "WeaponDetailClose"
	add_child(close)
	UiKit.place_rect(close, Rect2(DETAIL_RECT.position.x + DETAIL_RECT.size.x - 104.0,
		DETAIL_RECT.position.y + DETAIL_RECT.size.y - 38.0, 88.0, 26.0))
	_detail_nodes.append(close)
	close.grab_focus()


func _close_weapon_detail() -> void:
	for n in _detail_nodes:
		if n != null and is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	_detail_nodes.clear()


func detail_open() -> bool:
	return not _detail_nodes.is_empty()


## ---------------------------------------------------------------- 套装图鉴
func _build_sets() -> void:
	var head := UiKit.label("套装图鉴 · %d 主题 × %d 部位" % [THEMES.size(), SLOTS.size()],
		UiKit.SIZE_SMALL, Palette.PLAYER_LIGHT)
	add_child(head)
	UiKit.place(head, SET_ORIGIN.x, SET_ORIGIN.y)

	for i in THEMES.size():
		_add_set_row(i, String(THEMES[i][0]), String(THEMES[i][1]))


func _add_set_row(index: int, label_text: String, set_id: String) -> void:
	var at := SET_ORIGIN + Vector2(0.0, 20.0 + float(index) * SET_ROW_H)
	var name_label := UiKit.label(label_text, UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	add_child(name_label)
	UiKit.place(name_label, at.x, at.y)

	var missing := 0
	for k in SLOTS.size():
		var tex := EquipmentData.armor_icon_for(SLOTS[k], set_id)
		if tex == null:
			missing += 1
			continue
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		UiKit.place_rect(tr, Rect2(at + Vector2(float(k) * SET_ICON_STEP, 14.0),
			Vector2(SET_ICON, SET_ICON)))

	if missing > 0:
		var warn := UiKit.label("缺 %d 张" % missing, UiKit.SIZE_SMALL, Palette.ENEMY_MID)
		add_child(warn)
		UiKit.place(warn, at.x + float(SLOTS.size()) * SET_ICON_STEP, at.y + 15.0)


## ------------------------------------------------------------------ 自检口
## 给测试用：本屏画出来的武器格数 / 套装行数（只读）。
func weapon_cell_count() -> int:
	return WeaponLibrary.all_ids().size()


func set_row_count() -> int:
	return THEMES.size()


## 某主题缺几张图（0 = 全齐）。测试用它钉住"素材缺了要红"。
func missing_icons(set_id: String) -> int:
	var n := 0
	for slot in SLOTS:
		if EquipmentData.armor_icon_for(slot, set_id) == null:
			n += 1
	return n


func _on_back() -> void:
	## 【`D-266`】详情开着时 Esc 先关详情（别一按就回大厅）。
	if detail_open():
		_close_weapon_detail()
		return
	App.goto_lobby()
