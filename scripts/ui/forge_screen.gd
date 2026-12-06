class_name ForgeScreen
extends MenuScreen

## ============================================================================
## 铁匠 / 锻造界面（`task-78` / `Design/27-休息层与锻造房规格.md` §3）
## ============================================================================
##
## 【怎么进出的】与商店**同一条通路**：`game.gd::open_forge()` 把它实例化在一个
## `process_mode = ALWAYS` 的 `CanvasLayer` 里、`get_tree().paused = true` 冻结世界；
## **不是** `App.goto()` 切场景（切场景会把关卡一起销毁）。
## ⇒ `_unhandled_input` 里 `ui_cancel` / `interact` / `inventory` 都 `accept_event()`
## 后发 `close_requested` —— 与 `shop_screen.gd` 一字不差，否则"界面开着还能开枪/走路"。
##
## 【交易只走一个入口】`game.gd::try_forge(slot_index)` —— ⛔ **界面绝不自己扣材料/金币**：
## 校验、扣除、生成、回滚全在 `game.gd`（`Design/27 §3.2` 的原子性）。界面只**读结果 + 显示**。
##
## 【两个页签必须都在】`E36` 要求「锻造」/「升级」分开；用户已确认"允许升级"（`05-007 §5⑤`）
## ⇒ 「升级」页**必须存在**（可断言），但 `Design/05-002` 的消耗曲线仍未定案
## ⇒ 该页**只做入口 + 置灰**、显示"升级服务待定"、**不扣任何资源**。
##
## 【⛔ 本轮不做】回收按钮（汇率已定但 UI 不做）· 武器槽（**只有 13 个装备槽**）·
## 头顶提示/动画 · ⛔ **不新增输入动作**（`InputMap` 仍 12 个：切页签用内置 `ui_left`/`ui_right`）。

signal close_requested

## 注入（与商店/装备栏同一条纪律：**`add_child()` 之前**赋值，否则 `_ready()` 时拿不到）
var host: Node = null

const TAB_FORGE: int = 0
const TAB_UPGRADE: int = 1
const TAB_SELL: int = 2
## 【`D-293`】第三个页签「回收」= 把背包里多余的防具按商人售价 50% 卖回。
const TAB_TEXTS: Array[String] = ["锻造", "升级", "回收"]

## 13 个部位格的栅格（5 列 × 3 行，⛔ 顺序 = `SlotIds.ARMOR` 的顺序）
const SLOT_COLS: int = 5
const SLOT_W: float = 112.0
const SLOT_H: float = 40.0
const SLOT_GAP: float = 8.0
const GRID_Y: float = 112.0
const TAB_Y: float = 56.0
const TAB_W: float = 120.0
const COST_Y: float = 88.0
const MSG_Y: float = 252.0
const STATUS_Y: float = 276.0
## 【`D-201` 用户要求】交互立绘：铁匠本人（PixelLab `create-image-pixflux`，80×100）。
## ⚠ 锻造页的 5×3 栅格几乎占满宽度（592/640）⇒ 立绘只能放**标题左侧的空白带**（x 8..88、y 6..106），
##   不与标题（居中）、页签（y56 起、居中）和栅格（y112 起）重叠。
const PORTRAIT_TEX: Texture2D = preload("res://assets/portraits/npc/npc_blacksmith.png")
const PORTRAIT_RECT := Rect2(8.0, 6.0, 80.0, 100.0)

## 当前页签 / 上一次交易的结果文案 / 从 host 现读的资源（**真相在 `game.gd`**，这里只读不存）
var _tab: int = TAB_FORGE
var _message: String = ""
## 【`D-293`】回收页上次画了几行（测试探针，只读）
var _sell_rows: int = 0
## 【`D-319`】锻造页当前选中的部位下标（-1 = 未选）
var _forge_sel: int = -1
## 【`D-320`】升级页当前选中的武器槽（-1 = 未选）；只列**能升级**的武器
var _upgrade_sel: int = -1
var _materials: int = 0
var _gold: int = 0

## ⚠ 【BGM 与底部提示都不能用"子类同名成员覆盖"】GDScript **禁止成员遮蔽**
##（实测 `--check-only` 直接 `Parse Error: The member "bgm_key" already exists in parent class MenuScreen.`
## —— 同 `settlement.gd` 的注释）。⇒ 两件都在 `_ready()` 里**先改、再 `super._ready()`**：
## 父类 `_ready()` 里才 `Bgm.play_key(bgm_key)`，顺序反了会先播 `menu` 再切 `shop`。
## BGM = `rest`（`D-163③` 休息层**专属**曲）：`bgm.gd` 的 `KEYS` 已含 `&"rest"`（`Design/18 §7.5`），
## 素材缺失时 `Bgm` **静默降级**、⛔ **不回落到 `shop`**（`Design/18 §8.1`）。
## ⚠ 本题材缺失否则会静默串味：关屏时 `game.gd::close_forge()` **不重播** BGM ⇒ 若这里写 `shop`，
##   开一次锻造屏就会把休息层音乐**永久**留在 `shop`（组长 `m03157`/`m03159`/`m03161` 点名）。
func _ready() -> void:
	bgm_key = &"rest"
	super._ready()

## 覆盖：`MenuScreen.rebuild()` 会把底部提示行一并清掉（它只由 `_ready()` 补一次）
## ⇒ 锻造每次成功/失败都会 `rebuild()`，不补的话提示行会在第一次锻造后消失。
func rebuild() -> void:
	super.rebuild()
	if not _tab_buttons.is_empty():
		_tab_buttons[0].grab_focus()

func _build() -> void:
	add_title("铁匠")
	var por := TextureRect.new()
	por.name = "NpcPortrait"
	por.texture = PORTRAIT_TEX
	por.stretch_mode = TextureRect.STRETCH_KEEP
	por.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(por, PORTRAIT_RECT)
	_sync_from_host()
	_build_tabs()
	_build_cost_line()
	if _tab == TAB_UPGRADE:
		_build_upgrade_tab()
	elif _tab == TAB_SELL:
		_build_sell_tab()
	else:
		_build_forge_tab()
	_build_status()

# ---------------------------------------------------------------- 页签
var _tab_buttons: Array = []

func _build_tabs() -> void:
	_tab_buttons.clear()
	var total := float(TAB_TEXTS.size()) * TAB_W + float(TAB_TEXTS.size() - 1) * SLOT_GAP
	var x := (UiKit.VIEW.x - total) * 0.5
	for i in TAB_TEXTS.size():
		var b := UiKit.button(TAB_TEXTS[i], func() -> void: _set_tab(i))
		b.name = "Tab%d" % i
		var active := i == _tab
		b.add_theme_stylebox_override("normal",
			UiKit.panel(Palette.TERRAIN_MID if active else Palette.TERRAIN_DARK, 1,
				Palette.HIT_WHITE if active else Palette.OUTLINE))
		add_rect(b, Rect2(Vector2(x, TAB_Y), Vector2(TAB_W, UiKit.BUTTON_H)))
		x += TAB_W + SLOT_GAP
		_tab_buttons.append(b)

func _set_tab(tab: int) -> void:
	if tab == _tab:
		return
	_tab = tab
	_message = ""
	rebuild()

# ---------------------------------------------------------------- 消耗与概率行
## ⚠ 数值**全部从 `ForgeLibrary` 现读**（⛔ 不在界面里写死第二份 —— `D-131` 家族）
func _build_cost_line() -> void:
	var line := "消耗：材料 %d + 金币 %d　　品质：高端 %d%% / 史诗 %d%% / 传说 %d%%（保底高端、封顶传说）" % [
		ForgeLibrary.MATERIAL_COST, ForgeLibrary.GOLD_COST,
		int(ForgeLibrary.RARITY_WEIGHTS[2]), int(ForgeLibrary.RARITY_WEIGHTS[3]),
		int(ForgeLibrary.RARITY_WEIGHTS[4]),
	]
	var l := UiKit.label(line, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(l, Rect2(0.0, COST_Y, UiKit.VIEW.x, 16.0))

# ---------------------------------------------------------------- 锻造页
## 【`D-319`】锻造页改成**和背包同一张 5×5 外圈**（用户 2026-10-25）：
## 左圈 13 个装备格（坐标只从 `InventoryScreen.SLOT_CELL` 推，⛔ 不另算一套），
## 点格子 = 选中并在右侧显示「可打造装备名 / 属性 / 消耗」，再点右侧「锻造」才真的下单。
## ⚠ 条目来源是 `ForgeLibrary.entries()`（以后要加可锻造武器只改那里）。
func _build_forge_tab() -> void:
	for i in SlotIds.ARMOR.size():
		_build_slot_button(i, false)
	_build_forge_detail()

## 【`D-319`】单个装备格：坐标与背包**逐格对齐**（`InventoryScreen.SLOT_CELL` 唯一出处）。
## 点击 = 选中（`_forge_sel`），⛔ 不直接下单 —— 下单在右侧「锻造」按钮。
func _build_slot_button(index: int, disabled: bool) -> void:
	var slot_id: StringName = SlotIds.ARMOR[index]
	var rc := InventoryScreen.slot_cell(slot_id)
	var pos := InventoryScreen.GRID_ORIGIN + Vector2(float(rc.x - 1), float(rc.y - 1)) * InventoryScreen.GRID_STEP
	var b := UiKit.button(SlotIds.label_for(slot_id), func() -> void: _on_slot_selected(index))
	b.name = "Slot%d" % index
	b.disabled = disabled
	var border := Palette.HIT_GOLD if index == _forge_sel else Palette.OUTLINE
	b.add_theme_stylebox_override("normal",
		UiKit.panel(Palette.TERRAIN_MID if index == _forge_sel else Palette.TERRAIN_DARK, 2 if index == _forge_sel else 1, border))
	add_rect(b, Rect2(pos, InventoryScreen.CELL))

## 【`D-319`】右侧详情：名字 + 属性 + 消耗 + 「锻造」按钮。
## 数值只吃 `ForgeLibrary.plan_for()`（⛔ 界面不算价格）。
func _build_forge_detail() -> void:
	var rect := Rect2(196.0, 64.0, 300.0, 168.0)
	var panel_node := Panel.new()
	panel_node.add_theme_stylebox_override("panel", UiKit.panel(Palette.TERRAIN_DARK, 1, Palette.OUTLINE))
	panel_node.name = "ForgeDetail"
	add_rect(panel_node, rect)
	var title := "可打造装备（点左侧部位查看）"
	var lines: Array = []
	if _forge_sel >= 0 and _forge_sel < SlotIds.ARMOR.size():
		var plan := ForgeLibrary.plan_for(SlotIds.ARMOR[_forge_sel], host.current_stage() if host != null and host.has_method("current_stage") else 1)
		if bool(plan.get("ok", false)):
			title = String(plan.get("display_name", ""))
			lines = plan.get("lines", [])
	var t := UiKit.label(title, UiKit.SIZE_SMALL, Palette.HIT_WHITE)
	t.name = "ForgeDetailTitle"
	add_rect(t, Rect2(rect.position.x + 8.0, rect.position.y + 6.0, rect.size.x - 16.0, 16.0))
	var y := rect.position.y + 26.0
	for i in lines.size():
		var l := UiKit.label(String(lines[i]), UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
		l.name = "ForgeDetailLine%d" % i
		add_rect(l, Rect2(rect.position.x + 8.0, y, rect.size.x - 16.0, 16.0))
		y += 16.0
	var craft := UiKit.button("锻造", func() -> void: _on_forge_pressed())
	craft.name = "ForgeButton"
	craft.disabled = _forge_sel < 0
	add_rect(craft, Rect2(rect.position.x + 8.0, rect.end.y - 30.0, 120.0, 24.0))
	if _forge_sel < 0:
		craft.add_theme_stylebox_override("normal", UiKit.panel(Palette.TERRAIN_DARK, 1, Palette.OUTLINE))

## 【`D-319`】选中某格（只改选中态 + 重建，不下单）
func _on_slot_selected(index: int) -> void:
	_forge_sel = index
	_message = ""
	_sync_from_host()
	rebuild()

## 【`D-319`】右侧「锻造」按钮 ⇒ 仍然是 `game.gd::try_forge()`（⛔ 界面绝不自己扣资源）
func _on_forge_pressed() -> void:
	if _forge_sel >= 0:
		_on_slot_pressed(_forge_sel)

# ---------------------------------------------------------------- 升级页（本轮只做入口 + 置灰）
## 【`D-246`】升级页 = **武器品质**（普通 ⇒ 高端，一次到位）；装备品质不在这升（那是锻造重铸）。
## 数值全部现读 `host.weapon_upgrade_cost()` / `WeaponLibrary.QUALITY_*`，⛔ 界面不写死第二份。
## 【`D-320`】升级页 = 与背包同一张 5×5 外圈（只画两个武器槽的位置），
## 并且**不能升级的武器直接不显示**（用户 2026-10-25：「升级页面不能升级的直接不显示」）：
##   - 槽空 ⇒ 不画
##   - 不是初始武器 / 没标 `forge_upgradable` ⇒ 不画（升不了，画出来只会让人点）
##   - 已经是高端（`FORGE_MAX_QUALITY`）⇒ 不画（`try_upgrade_weapon()` 只会回 `maxed`）
## 剩下的武器点一下 = 选中，右侧看「当前品质 ⇒ 升级后品质 / 升满后的形态 / 消耗」，再按「升级」按钮。
func _build_upgrade_tab() -> void:
	var shown := 0
	for i in SlotIds.WEAPON.size():
		if _upgrade_candidate(i) == null:
			continue
		_build_upgrade_cell(i)
		shown += 1
	if shown == 0:
		var hint := UiKit.label("现在没有能升级的武器（只有初始武器与标注了可升级的武器能升；已到%s的不再列出）"
			% WeaponLibrary.quality_name(WeaponLibrary.FORGE_MAX_QUALITY), UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_rect(hint, Rect2(0.0, GRID_Y + 40.0, UiKit.VIEW.x, 16.0))
	_build_upgrade_detail()

## 这个武器槽「能不能升级」——返回可升级的武器，否则 null。
## 口径只看数据（`forge_upgradable` + 品质未满），⛔ 这里不判断金币够不够（金币不足要点了才知道差多少）。
func _upgrade_candidate(index: int) -> WeaponData:
	if host == null or not host.has_method("weapon_in_slot"):
		return null
	var w: WeaponData = host.weapon_in_slot(index)
	if w == null:
		return null
	if not w.forge_upgradable:
		return null
	if w.quality >= WeaponLibrary.FORGE_MAX_QUALITY:
		return null
	return w

## 单个可升级武器格：坐标只从 `InventoryScreen` 推（与锻造页/背包同一张外圈，⛔ 不另算一套）。
func _build_upgrade_cell(index: int) -> void:
	var slot_id: StringName = SlotIds.WEAPON[index]
	var rc := InventoryScreen.slot_cell(slot_id)
	var pos := InventoryScreen.GRID_ORIGIN + Vector2(float(rc.x - 1), float(rc.y - 1)) * InventoryScreen.GRID_STEP
	var on := index == _upgrade_sel
	var b := UiKit.button("")
	b.name = "UpgradeSlot%d" % index
	b.custom_minimum_size = InventoryScreen.CELL
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.pressed.connect(func() -> void: _on_upgrade_selected(index))
	b.add_theme_stylebox_override("normal", UiKit.panel(
		Palette.TERRAIN_MID if on else Palette.TERRAIN_DARK, 2 if on else 1,
		Palette.HIT_GOLD if on else Palette.OUTLINE))
	var icon_rect := TextureRect.new()
	icon_rect.texture = WeaponPickup.icon_for(String(SlotIds.WEAPON[index]))
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.position = Vector2(2.0, 2.0)
	icon_rect.size = InventoryScreen.CELL - Vector2(4.0, 4.0)
	b.add_child(icon_rect)
	add_rect(b, Rect2(pos, InventoryScreen.CELL))

## 右侧详情：名称（品质）⇒ 升到高端 + 升满后的形态 + 消耗；底部「升级」按钮。
func _build_upgrade_detail() -> void:
	var rect := Rect2(196.0, 64.0, 300.0, 168.0)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel(Palette.TERRAIN_DARK, 1, Palette.OUTLINE))
	add_rect(panel, rect)
	var cost := 0
	if host != null and host.has_method("weapon_upgrade_cost"):
		cost = int(host.weapon_upgrade_cost())
	var title_text := "武器升级（点左侧武器格查看）"
	var lines: Array[String] = []
	var w := _upgrade_candidate(_upgrade_sel) if _upgrade_sel >= 0 else null
	if w != null:
		title_text = "%s（%s）" % [w.display_name, WeaponLibrary.quality_name(w.quality)]
		lines.append("品质：%s ⇒ %s" % [WeaponLibrary.quality_name(w.quality),
			WeaponLibrary.quality_name(WeaponLibrary.FORGE_MAX_QUALITY)])
		if String(w.upgrade_to) != "":
			var nxt := WeaponLibrary.create(String(w.upgrade_to))
			if nxt != null:
				lines.append("升满后变为：%s（金色/紫色专属外观）" % nxt.display_name
					if String(w.id) == "arcane_launcher" else "升满后变为：%s" % nxt.display_name)
		lines.append("消耗：金币 %d" % cost)
		lines.append("升级只走铁匠，界面不碰金币")
	else:
		lines.append("选一把可升级的武器，右侧会列出品质与消耗")
	var t := UiKit.label(title_text, UiKit.SIZE_SMALL, Palette.HIT_GOLD)
	t.name = "UpgradeDetailTitle"
	add_rect(t, Rect2(rect.position.x + 8.0, rect.position.y + 8.0, rect.size.x - 16.0, 16.0))
	for i in lines.size():
		var l := UiKit.label(lines[i], UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
		l.name = "UpgradeDetailLine%d" % i
		add_rect(l, Rect2(rect.position.x + 8.0, rect.position.y + 30.0 + float(i) * 16.0, rect.size.x - 16.0, 16.0))
	var btn := UiKit.button("升级", func() -> void: _on_upgrade_confirm())
	btn.name = "UpgradeButton"
	btn.disabled = w == null
	if w == null:
		btn.add_theme_stylebox_override("normal", UiKit.panel(Palette.TERRAIN_DARK, 1, Palette.OUTLINE))
	add_rect(btn, Rect2(rect.position.x + 8.0, rect.end.y - 30.0, 120.0, 24.0))

## 【`D-320`】点武器格 = 只选中（不扣钱）；真正升级在右侧「升级」按钮。
func _on_upgrade_selected(index: int) -> void:
	_upgrade_sel = index
	_message = ""
	_sync_from_host()
	rebuild()

## 【`D-320`】右侧「升级」按钮 ⇒ 仍然只调 `host.try_upgrade_weapon()`（界面不碰金币）。
func _on_upgrade_confirm() -> void:
	if _upgrade_sel < 0:
		return
	_on_upgrade_pressed(_upgrade_sel)

func _build_weapon_button(index: int) -> void:
	var w: WeaponData = null
	if host != null and host.has_method("weapon_in_slot"):
		w = host.weapon_in_slot(index)
	var text := "武器槽 %d：空" % (index + 1)
	if w != null:
		text = "武器槽 %d：%s（%s）" % [index + 1, w.display_name,
			WeaponLibrary.quality_name(w.quality)]
	var b := UiKit.button(text, func() -> void: _on_upgrade_pressed(index))
	b.name = "WeaponSlot%d" % index
	b.disabled = w == null or w.quality >= WeaponLibrary.FORGE_MAX_QUALITY
	add_rect(b, Rect2(UiKit.MARGIN + float(index) * 304.0, GRID_Y + 16.0, 288.0, 40.0))

# ---------------------------------------------------------------- 回收页（`D-293`）
## 列背包里的防具（已穿戴的不出现）；价格现读 `host.sell_price_of()`，⛔ 界面不自己算汇率。
## ⚠ **不给数字键**：卖东西按错一下就是不可逆，必须点按钮（与锻造 1..13 键不同）。
func _build_sell_tab() -> void:
	var items: Array = []
	if host != null and host.has_method("bag_armors"):
		items = host.bag_armors()
	var hint := "回收：背包里的多余防具按商人售价的 50% 卖出（已穿戴的不在此列）"
	var l := UiKit.label(hint, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(l, Rect2(0.0, COST_Y, UiKit.VIEW.x, 16.0))
	if items.is_empty():
		var empty := UiKit.label("背包里没有可回收的防具", UiKit.SIZE_SMALL, Palette.HIT_WHITE)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_rect(empty, Rect2(0.0, GRID_Y + 40.0, UiKit.VIEW.x, 16.0))
		return
	# 5 列 × 最多 5 行（背包上限 25 格，其中防具不会超过 25）
	const PER_ROW: int = 5
	const CELL_W: float = 112.0
	const CELL_H: float = 26.0
	var max_row := int(ceil(float(items.size()) / float(PER_ROW)))
	var x0 := (UiKit.VIEW.x - (float(PER_ROW) * CELL_W + float(PER_ROW - 1) * SLOT_GAP)) * 0.5
	for i in items.size():
		var item: EquipmentData = items[i]
		@warning_ignore("integer_division")
		var row := i / PER_ROW
		var col := i % PER_ROW
		if row >= 5:
			break
		var price := 0
		if host != null and host.has_method("sell_price_of"):
			price = int(host.sell_price_of(item))
		var b := UiKit.button("%s（%s）\n+%d 金" % [item.display_name,
			item.rarity_label(), price], func() -> void: _on_sell_pressed(item))
		b.name = "Sell%d" % i
		add_rect(b, Rect2(Vector2(x0 + float(col) * (CELL_W + SLOT_GAP),
			GRID_Y + 20.0 + float(row) * (CELL_H + SLOT_GAP)), Vector2(CELL_W, CELL_H)))
	# 行数断言用（测试读它，避免"看不出到底画了几件"）
	_sell_rows = max_row

func sell_row_count() -> int:
	return _sell_rows

## 【`D-293`】只调 `host.try_sell_armor()`，⛔ 界面不自己加钱/删物品
func _on_sell_pressed(item: EquipmentData) -> void:
	if host == null or not host.has_method("try_sell_armor"):
		return
	var res: Dictionary = host.try_sell_armor(item)
	if bool(res.get("ok", false)):
		_message = "回收「%s」⇒ +%d 金币" % [String(res.get("display_name", "装备")), int(res.get("gold", 0))]
	else:
		match String(res.get("reason", "")):
			"missing": _message = "这件已经不在背包里了"
			"invalid": _message = "只有防具能回收"
			_: _message = "回收不了（%s）" % String(res.get("reason", "?"))
	_sync_from_host()
	rebuild()

## 【`D-246`】只调 `host.try_upgrade_weapon()`，⛔ 界面不自己扣钱（与锻造同一条纪律）
func _on_upgrade_pressed(index: int) -> void:
	if host == null or not host.has_method("try_upgrade_weapon"):
		return
	var res: Dictionary = host.try_upgrade_weapon(index)
	if bool(res.get("ok", false)):
		_message = "升级成功：%s ⇒ %s" % [String(res.get("display_name", "武器")),
			WeaponLibrary.quality_name(int(res.get("quality", 0)))]
	else:
		match String(res.get("reason", "")):
			"empty": _message = "这个槽没有武器"
			"maxed": _message = "已经是最高品质（%s）" % WeaponLibrary.quality_name(WeaponLibrary.FORGE_MAX_QUALITY)
			"gold": _message = "金币不足（还差 %d）" % int(res.get("shortfall", 0))
			_: _message = "升不了（%s）" % String(res.get("reason", "?"))
	_sync_from_host()
	rebuild()

# ---------------------------------------------------------------- 资源与结果
func _build_status() -> void:
	var res := UiKit.label("材料 %d　　金币 %d" % [_materials, _gold],
		UiKit.SIZE_SMALL, Palette.HIT_GOLD)
	res.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_rect(res, Rect2(0.0, STATUS_Y, UiKit.VIEW.x - UiKit.MARGIN, 16.0))
	if not _message.is_empty():
		var msg := UiKit.label(_message, UiKit.SIZE_SMALL, Palette.HIT_WHITE)
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_rect(msg, Rect2(0.0, MSG_Y, UiKit.VIEW.x, 16.0))

func _sync_from_host() -> void:
	if host == null:
		return
	_materials = int(host.run_materials)
	_gold = int(host.run_gold)

# ---------------------------------------------------------------- 下订单（⛔ 界面不碰钱）
func _on_slot_pressed(index: int) -> void:
	if host == null or not host.has_method("try_forge"):
		return
	var res: Dictionary = host.try_forge(index)
	if bool(res.get("ok", false)):
		_message = "锻造成功：%s" % String(res.get("display_name", "装备"))
	else:
		match String(res.get("reason", "")):
			"material":
				_message = "材料不足（还差 %d）" % int(res.get("shortfall", 0))
			"gold":
				_message = "金币不足（还差 %d）" % int(res.get("shortfall", 0))
			"full":
				_message = "背包满了，先腾出空间"
			"invalid":
				_message = "这个部位不能锻造"
			_:
				_message = "锻造不了（%s）" % String(res.get("reason", "?"))
	_sync_from_host()
	rebuild()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		accept_event()
		# 【`D-293`】三个页签循环 锻造 → 升级 → 回收 → 锻造
		var back := event.is_action_pressed("ui_left")
		_set_tab((_tab - 1 + TAB_TEXTS.size()) % TAB_TEXTS.size() if back
			else (_tab + 1) % TAB_TEXTS.size())
		return
	if event.is_action_pressed("inventory") or event.is_action_pressed("interact"):
		accept_event()
		close_requested.emit()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := (event as InputEventKey).keycode
		if k >= KEY_1 and k <= KEY_9:
			accept_event()
			if _tab == TAB_FORGE:
				# 【`D-319`】数字键 = 选中（下单走右侧「锻造」按钮）
				_on_slot_selected(int(k - KEY_1))
			elif _tab == TAB_UPGRADE:
				# 【`D-320`】升级页数字键 = 选中（升级走右侧「升级」按钮）
				_on_upgrade_selected(int(k - KEY_1))
			return
	super._unhandled_input(event)

func _on_back() -> void:
	close_requested.emit()
