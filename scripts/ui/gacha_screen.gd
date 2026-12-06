class_name GachaScreen
extends MenuScreen

## ============================================================================
## 抽奖（`D-210` 奖池 / `D-272` 转盘外观）
## ============================================================================
##
## 用户 2026-10-24：「抽奖页面改为转盘…素材你自己画吧」⇒ 从"文字列表 + 按钮"改成
## 一台**转盘**：扇区按概率成比例画、指针固定在正上方、按一下转起来、停在结果上。
##
## 【数据来源】**全部**从 `Gacha.sectors()` / `Gacha.odds_lines()` / `Gacha.COST` 取，
## ⛔ 本文件不写任何概率、金额、货币名。改奖池只动 `scripts/data/gacha.gd`。
##
## 【美术为什么用 `_draw()` 画】这里要的是**形状**（圆弧扇区、指针、轮毂）：用 PIL 出图
## 还得处理像素对齐；`_draw()` 直接用调色板颜色画多边形，零素材、零导入、缩放不糊。
## 颜色仍只取 `Palette`（《美术规范》§六）。
##
## 【旋转与结果的关系】`App.gacha_pull()` **立即**返回结果（先扣钱、先发奖），所以这里
## 先拿结果 → 反查扇区下标 → 再算"转多少度能把那个扇区送到指针下"，动画只是把已经
## 发生的事演出来。⛔ 不要反过来"先转再看落点"——那等于抽两次。

## 转盘几何：圆心/半径是**唯一出处**，指针位置由它推出来。
const WHEEL_CENTER := Vector2(176.0, 196.0)
const WHEEL_RADIUS := 138.0
const SPIN_TIME := 1.6
## 至少转 3 整圈，观感才有"转盘"味（少转会像闪一下）
const SPIN_TURNS := 3.0

## 扇区配色：按扇区下标循环取，全部来自调色板（⛔ 不新造颜色）
const SECTOR_COLORS: Array[Color] = [
	Palette.TERRAIN_MID,
	Palette.PLAYER_DARK,
	Palette.STEEL_DARK,
	Palette.PORTAL_DARK,
	Palette.ENEMY_DARK,
	Palette.HIT_ORANGE,
]

var _currency_label: Label = null
var _free_label: Label = null
var _result_label: Label = null
var _pull_button: Button = null
var _wheel: Wheel = null

var _spinning: bool = false
var _spin_left: float = 0.0
var _spin_from: float = 0.0
var _spin_to: float = 0.0
var _pending_text: String = ""
var _pending_used_free: bool = false


## 转盘本体：整体旋转的 Control，指针不在里面（所以指针不动）。
class Wheel extends Control:
	var sectors: Array[Dictionary] = []
	var radius: float = 100.0

	func _draw() -> void:
		var total := 0.0
		for row in sectors:
			total += float(row.get("chance", 0.0))
		if total <= 0.0:
			return
		var center := size * 0.5
		var angle := -PI * 0.5
		for i in sectors.size():
			var sweep: float = TAU * float(sectors[i].get("chance", 0.0)) / total
			var steps := maxi(2, int(ceil(sweep / (PI / 32.0))))
			# 扇形：中心 + 一段圆弧上的点
			var pts: PackedVector2Array = PackedVector2Array()
			pts.append(center)
			for s in steps + 1:
				var a := angle + sweep * float(s) / float(steps)
				pts.append(center + Vector2(cos(a), sin(a)) * radius)
			draw_colored_polygon(pts, SECTOR_COLORS[i % SECTOR_COLORS.size()])
			# 边线：中心到弧、弧上相邻点各画一段（`draw_colored_polygon` 不描边）
			for s in steps:
				var a0 := angle + sweep * float(s) / float(steps)
				var a1 := angle + sweep * float(s + 1) / float(steps)
				var p0 := center + Vector2(cos(a0), sin(a0)) * radius
				var p1 := center + Vector2(cos(a1), sin(a1)) * radius
				draw_line(center, p0, Palette.OUTLINE, 1.0)
				draw_line(p0, p1, Palette.OUTLINE, 1.0)
			# 标签：放在扇区中线 0.62R 处（横写，扇区小的时候也读得出）
			var mid := angle + sweep * 0.5
			var pos := center + Vector2(cos(mid), sin(mid)) * radius * 0.62
			var text := String(sectors[i].get("label", ""))
			var tw := UiKit.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				UiKit.SIZE_SMALL).x
			draw_string(UiKit.font(), pos - Vector2(tw * 0.5, -4.0), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SIZE_SMALL, Palette.HIT_WHITE)
			angle += sweep
		draw_arc(center, radius, 0.0, TAU, 64, Palette.HIT_GOLD, 2.0)
		draw_circle(center, 10.0, Palette.TERRAIN_DARK)
		draw_arc(center, 10.0, 0.0, TAU, 24, Palette.HIT_GOLD, 1.0)


## 顶部固定的三角指针（⛔ 不要塞进 Wheel 里，否则会跟着转）
class Pointer extends Control:
	func _draw() -> void:
		var pts: PackedVector2Array = PackedVector2Array([
			Vector2(size.x * 0.5, size.y),
			Vector2(0.0, 0.0),
			Vector2(size.x, 0.0),
		])
		draw_colored_polygon(pts, Palette.HIT_GOLD)
		draw_polyline(pts, Palette.OUTLINE, 1.0)


func _build() -> void:
	bgm_key = &"menu"

	var t := UiKit.title("抽奖")
	add_child(t)
	UiKit.place(t, (UiKit.VIEW.x - 80.0) * 0.5, 6.0)

	_currency_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.HIT_WHITE)
	add_child(_currency_label)
	UiKit.place(_currency_label, UiKit.MARGIN, 30.0)

	_free_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	add_child(_free_label)
	UiKit.place(_free_label, UiKit.MARGIN, 48.0)

	_wheel = Wheel.new()
	_wheel.name = "Wheel"
	_wheel.sectors = Gacha.sectors()
	_wheel.radius = WHEEL_RADIUS
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.pivot_offset = Vector2(WHEEL_RADIUS, WHEEL_RADIUS)
	add_child(_wheel)
	UiKit.place_rect(_wheel, Rect2(
		WHEEL_CENTER - Vector2(WHEEL_RADIUS, WHEEL_RADIUS),
		Vector2(WHEEL_RADIUS, WHEEL_RADIUS) * 2.0))

	var pointer := Pointer.new()
	pointer.name = "Pointer"
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pointer)
	UiKit.place_rect(pointer, Rect2(
		WHEEL_CENTER.x - 9.0, WHEEL_CENTER.y - WHEEL_RADIUS - 16.0, 18.0, 20.0))

	# 右侧：奖池说明（文字来自 `Gacha.odds_lines()`，⛔ 不在这里抄概率）
	var header := UiKit.label("奖池", UiKit.SIZE_SMALL, Palette.HIT_GOLD)
	add_child(header)
	UiKit.place(header, 344.0, 84.0)

	var y := 104.0
	for line in Gacha.odds_lines():
		var row := UiKit.label("· " + line, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
		add_child(row)
		UiKit.place(row, 344.0, y)
		y += 18.0

	_result_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	add_child(_result_label)
	UiKit.place(_result_label, 344.0, 224.0)
	_result_label.size = Vector2(280.0, 36.0)
	_result_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY

	_pull_button = UiKit.button("抽一次", _on_pull, UiKit.SIZE_SMALL)
	_pull_button.name = "PullButton"
	add_child(_pull_button)
	UiKit.place_rect(_pull_button, Rect2(UiKit.VIEW.x - 200.0, 268.0, 184.0, 28.0))

	var back := UiKit.button("返回大厅", func() -> void: App.goto_lobby(), UiKit.SIZE_SMALL)
	back.name = "BackButton"
	add_child(back)
	UiKit.place_rect(back, Rect2(UiKit.VIEW.x - 200.0, UiKit.VIEW.y - 40.0, 184.0, 28.0))

	_refresh()


## 【`D-272`】转盘动画用 `_process`；⚠ 基类同名的 `_process` 在跑 toast 计时，
## 所以必须先 `super._process(delta)`，⛔ 不能整段替换掉（否则 toast 永远不消失）。
func _process(delta: float) -> void:
	super._process(delta)
	if not _spinning:
		return
	_spin_left = maxf(0.0, _spin_left - delta)
	var k := 1.0 - _spin_left / SPIN_TIME
	var eased := 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)
	_wheel.rotation = _spin_from + (_spin_to - _spin_from) * eased
	if _spin_left <= 0.0:
		_finish_spin()


func _finish_spin() -> void:
	_spinning = false
	_wheel.rotation = fposmod(_spin_to, TAU)
	_result_label.text = (("（本次用免费抽）" + _pending_text) if _pending_used_free
		else _pending_text)
	_refresh()


func _on_pull() -> void:
	if _spinning:
		return
	var r := App.gacha_pull()
	if not bool(r.get("ok", false)):
		_result_label.text = String(r.get("reason", "抽奖失败"))
		_refresh()
		return
	var out: Dictionary = r.get("result", {})
	_pending_text = String(out.get("text", ""))
	_pending_used_free = bool(r.get("used_free", false))
	_start_spin(_sector_index_for(out))
	_refresh()


## 结果 → 扇区下标（扇区表唯一来源 `Gacha.sectors()`）
func _sector_index_for(out: Dictionary) -> int:
	var kind := StringName(out.get("kind", &""))
	var amount := int(out.get("amount", 0))
	var rows := Gacha.sectors()
	for i in rows.size():
		var row: Dictionary = rows[i]
		if StringName(row.get("kind", &"")) != kind:
			continue
		if kind == &"currency" and int(row.get("amount", 0)) != amount:
			continue
		return i
	return 0


## 把扇区 `index` 的中线送到正上方（指针处）。`⛔` 不要在别处再算一遍角度。
func _start_spin(index: int) -> void:
	if _wheel == null:
		return
	var rows := Gacha.sectors()
	var total := 0.0
	for row in rows:
		total += float(row.get("chance", 0.0))
	if total <= 0.0:
		return
	var sweep_sum := 0.0
	for i in index:
		sweep_sum += TAU * float(rows[i].get("chance", 0.0)) / total
	var sweep := TAU * float(rows[index].get("chance", 0.0)) / total
	var mid_angle := -PI * 0.5 + sweep_sum + sweep * 0.5
	# 目标绝对角（未取模）：让中线落到 -90°，再补 SPIN_TURNS 整圈
	var target_abs := -PI * 0.5 - mid_angle
	_spin_from = _wheel.rotation
	_spin_to = _spin_from + fposmod(target_abs - _spin_from, TAU) + TAU * SPIN_TURNS
	_spin_left = SPIN_TIME
	_spinning = true


func _refresh() -> void:
	var s := App.save_data()
	_currency_label.text = "局外货币：%d" % s.premium_currency
	var free: int = s.gacha_free_pulls
	_free_label.text = "免费抽：%d 次" % free
	if _spinning:
		_pull_button.text = "转动中…"
		_pull_button.disabled = true
		return
	if free > 0:
		_pull_button.text = "免费抽一次"
	else:
		_pull_button.text = "抽一次（%d 货币）" % Gacha.COST
	# 货币不足且没有免费次数 ⇒ 禁用（键盘仍可用 Esc 返回）
	_pull_button.disabled = free <= 0 and s.premium_currency < Gacha.COST


func _on_back() -> void:
	App.goto_lobby()
