class_name SlotScreen
extends MenuScreen

## ============================================================================
## 老虎机（`D-197` 规则 / `D-273` 机器外观 / `D-277` 平滑滚轮）
## ============================================================================
##
## 用户 2026-10-24：「小游戏老虎机也改成老虎机的样子，素材你自己画吧」⇒ 原来按 F 直接
## 出一行 `hud.show_message`，改成一台机器：三格转轮转起来、拉杆、停轮、结算，一眼看得出
## 在玩老虎机。规则（押注比例 10% / 50% / 100%、成功率 75% / 30% / 10%、每房 3 次）
## **一点都不改** —— 全在 `GameController.play_slot_machine()` 里，本屏只负责"演"。
##
## 【`D-277` 用户 2026-10-24】「老虎机换成平滑动画现在直接切换太死板了」⇒ 转轮不再是
## 每 0.06s 直接换一张图，而是**连续滚动**：内层 `Strip` 画一条符号带，`scroll` 每帧按
## 速度推进（外层 `Reel` 用 `clip_contents` 裁切），到点后逐轮减速停到目标符号上。
## 三个轮子**错开**停（右轮最晚），停轮有先后才像老虎机。
##
## 【钱的真相仍在 game.gd】本屏 ⛔ 不扣钱、不发钱、不写存档；按拉杆只调
## `host.play_slot_machine()`，再读 `host.last_slot_result` 拿"这一把发生了什么"。
##
## 【为什么用 `_draw()` 画】要的是一台机器的**形状**（柜体、窗口、转轮、拉杆）。
## 用 PIL 出图要处理 48×48/光栅对齐；`_draw()` 直接用调色板颜色画矩形/圆，
## 零素材、零导入、任意分辨率不糊。颜色只取 `Palette`（《美术规范》§六）。

## 转轮开始减速停轮的时刻（秒，从拉杆那一下算）；三格错开，越右越晚
## 【`D-322`】五个符号：香蕉 0.5 / 樱桃 2 / 草莓 3 / 桃子 5 / 三个 7 = 100
## 数值唯一出处是 `GameController.SLOT_MULTS`；这里只用 `SYMBOL_COUNT` 决定画几种。
const SYMBOL_COUNT: int = 5
## 右侧赔率图例的位置（柜体右边，拉杆之外还有空）
const LEGEND := Rect2(496.0, 44.0, 136.0, 258.0)
const STOP_AT: Array[float] = [0.55, 0.72, 0.89]
## 减速系数：越大停得越干脆（每帧向目标插值）
const DECEL := 9.0
## 滚动速度（格/秒）——一格 = 一个符号高度
const SPIN_CELLS_PER_SEC := 13.0

## 机柜 / 窗口几何：**唯一出处**，转轮与拉杆的位置都从这里推
const CABINET := Rect2(150.0, 44.0, 300.0, 258.0)
const MARQUEE := Rect2(150.0, 44.0, 300.0, 44.0)
const CELL := 76.0
const CELL_GAP := 8.0
const REEL_Y := 116.0
const LEVER := Rect2(468.0, 96.0, 22.0, 120.0)

var host: Node = null

var _reels: Array[Reel] = []
var _lever_button: Button = null
var _bet_label: Label = null
var _plays_label: Label = null
var _gold_label: Label = null
var _result_label: Label = null

var _spinning: bool = false
var _spin_elapsed: float = 0.0
## 每一格是否已经发出"停轮"指令（每格只发一次）
var _stop_sent: Array[bool] = [false, false, false]
## 已经停稳的格数：三格都停 ⇒ 结算
var _landed: int = 0
var _pending: Dictionary = {}


## 符号带（真正画滚动内容的那一层）：被外层 `Reel` 裁切
class Strip extends Control:
	## 已经滚过的像素；停下来时是整数倍格高 ⇒ 正中永远是完整一格
	var scroll: float = 0.0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.TERRAIN_DARK, true)
		var h := size.y
		if h <= 0.0:
			return
		var base := int(floor(scroll / h))
		var frac := scroll - float(base) * h
		# 画三格：上一格探进来一点、正中一格、下一格探进来一点
		for k in 3:
			var idx := base + k
			var y := float(k) * h - frac
			if y > h or y + h < 0.0:
				continue
			_draw_symbol(Vector2(size.x * 0.5, y + h * 0.5), posmod(idx, SlotScreen.SYMBOL_COUNT))

	func _draw_symbol(c: Vector2, sym: int) -> void:
		SlotScreen.draw_symbol(self, c, sym, 1.0)


## 【`D-322`】符号绘制唯一出处：转轮（k=1）与右侧图例（k≈0.42）共用。
## ⛔ 不要在 `Strip` 里再写一套彩色矩形，否则图例和转轮会慢慢长得不一样。
static func draw_symbol(ci: CanvasItem, c: Vector2, sym: int, k: float) -> void:
	var gold := Palette.HIT_GOLD
	var red := Palette.ENEMY_MID
	var green := Palette.GOBLIN_Y_MID
	match sym:
		0:  # 香蕉：弯月由一串圆连成，两头加深色梗
			var pts := [Vector2(-16.0, 6.0), Vector2(-13.0, -2.0), Vector2(-7.0, -9.0),
				Vector2(1.0, -13.0), Vector2(9.0, -12.0), Vector2(15.0, -7.0), Vector2(17.0, 0.0)]
			var rads := [4.0, 6.0, 7.0, 7.0, 7.0, 6.0, 4.0]
			for i in pts.size():
				ci.draw_circle(c + (pts[i] as Vector2) * k, rads[i] * k, gold)
			ci.draw_circle(c + Vector2(-17.0, 7.0) * k, 3.0 * k, Palette.SKIN_DARK)
			ci.draw_circle(c + Vector2(18.0, 1.0) * k, 3.0 * k, Palette.SKIN_DARK)
		1:  # 樱桃：两颗红果 + 绿梗 + 小叶子
			ci.draw_line(c + Vector2(-9.0, 6.0) * k, c + Vector2(2.0, -16.0) * k, green, 2.0 * k)
			ci.draw_line(c + Vector2(9.0, 9.0) * k, c + Vector2(2.0, -16.0) * k, green, 2.0 * k)
			ci.draw_circle(c + Vector2(2.0, -14.0) * k, 4.0 * k, green)
			ci.draw_circle(c + Vector2(-9.0, 9.0) * k, 9.0 * k, red)
			ci.draw_circle(c + Vector2(9.0, 12.0) * k, 9.0 * k, red)
			ci.draw_circle(c + Vector2(-11.0, 6.0) * k, 3.0 * k, Palette.ENEMY_LIGHT)
			ci.draw_circle(c + Vector2(7.0, 9.0) * k, 3.0 * k, Palette.ENEMY_LIGHT)
		2:  # 草莓：上圆下尖 + 白籽 + 绿萼
			ci.draw_circle(c + Vector2(0.0, -4.0) * k, 13.0 * k, red)
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-13.0, -2.0) * k, c + Vector2(13.0, -2.0) * k, c + Vector2(0.0, 20.0) * k,
			]), red)
			for s_pos in [Vector2(-6.0, 0.0), Vector2(4.0, -2.0), Vector2(-2.0, 7.0), Vector2(7.0, 6.0)]:
				ci.draw_rect(Rect2(c + (s_pos as Vector2) * k, Vector2(2.0, 3.0) * k), Palette.HIT_WHITE, true)
			for a in [-1.0, 0.0, 1.0]:
				ci.draw_line(c + Vector2(0.0, -14.0) * k,
					c + Vector2(12.0 * a, -20.0) * k, green, 3.0 * k)
		3:  # 桃子：果身 + 中缝 + 叶
			ci.draw_circle(c + Vector2(0.0, 2.0) * k, 15.0 * k, Palette.SKIN_MID)
			ci.draw_circle(c + Vector2(-4.0, -2.0) * k, 7.0 * k, Palette.SKIN_MID)
			ci.draw_line(c + Vector2(0.0, -12.0) * k, c + Vector2(0.0, 16.0) * k, Palette.SKIN_DARK, 2.0 * k)
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(2.0, -14.0) * k, c + Vector2(14.0, -20.0) * k, c + Vector2(8.0, -8.0) * k,
			]), green)
		_:  # 三个 7：红底金边，两个矩形拼
			ci.draw_rect(Rect2(c + Vector2(-18.0, -22.0) * k, Vector2(36.0, 10.0) * k), red, true)
			ci.draw_rect(Rect2(c + Vector2(4.0, -12.0) * k, Vector2(10.0, 34.0) * k), red, true)
			ci.draw_rect(Rect2(c + Vector2(-18.0, -22.0) * k, Vector2(36.0, 10.0) * k), gold, false, 1.0 * k)

## 【`D-322`】右侧赔率图例：每行「图标 + ×倍率」。倍率读 `host.SLOT_MULTS`，⛔ 不在此抄数。
class Legend extends Control:
	var host: Node = null

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.TERRAIN_DARK, true)
		draw_rect(Rect2(Vector2.ZERO, size), Palette.OUTLINE, false, 1.0)
		var mults: Array = host.SLOT_MULTS if (host != null and host.get("SLOT_MULTS") != null) else [0.5, 2.0, 3.0, 5.0, 100.0]
		var font := UiKit.font()
		var row_h := size.y / float(maxi(1, mults.size()))
		for i in mults.size():
			var cy := row_h * (float(i) + 0.5)
			SlotScreen.draw_symbol(self, Vector2(30.0, cy), i, 0.42)
			var txt := "×" + SlotScreen.mult_text(float(mults[i]))
			draw_string(font, Vector2(58.0, cy + 4.0), txt,
				HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SIZE_SMALL,
				Palette.HIT_GOLD if i == mults.size() - 1 else Palette.TERRAIN_LIGHT)

## 倍率文本：0.5 ⇒ "0.5"，100 ⇒ "100"
static func mult_text(m: float) -> String:
	return String.num(m, 1).trim_suffix(".0")

## 单格转轮：外层只管裁切 + 边框，内容在 `Strip` 上滚
class Reel extends Control:
	var strip: Strip = null
	var lit: bool = false
	var _landing: bool = false
	var _land_target: float = 0.0
	var _speed: float = 0.0

	func setup() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		# ⚠ 裁切必须开在**外层**：`_draw()` 自己不会被裁，子节点的绘制才会
		clip_contents = true
		strip = Strip.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(strip)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.STEEL_DARK, false, 2.0)
		if lit:
			draw_rect(Rect2(Vector2.ZERO, size), Palette.HIT_GOLD, false, 2.0)

	## 设置静止时显示的符号（开局摆位 / 结算用）
	func set_symbol(sym: int, animate: bool = false) -> void:
		if strip == null:
			return
		var h := maxf(size.y, 1.0)
		var cur := int(round(strip.scroll / h))
		var want := posmod(sym, SlotScreen.SYMBOL_COUNT)
		while posmod(cur, SlotScreen.SYMBOL_COUNT) != want:
			cur += 1
		if animate:
			_land_target = float(cur) * h
			_landing = true
		else:
			strip.scroll = float(cur) * h
			strip.queue_redraw()

	func begin_spin() -> void:
		_landing = false
		_speed = maxf(size.y, 1.0) * SPIN_CELLS_PER_SEC

	## 请求停到某个符号：从当前位置往后至少再滚 2 格，停在同余的位置
	func request_stop(sym: int) -> void:
		var h := maxf(size.y, 1.0)
		var want := posmod(sym, SlotScreen.SYMBOL_COUNT)
		var n := int(floor(strip.scroll / h)) + 2
		while posmod(n, SlotScreen.SYMBOL_COUNT) != want:
			n += 1
		_land_target = float(n) * h
		_landing = true

	## 每帧推进；返回 true 表示这一格刚刚停稳
	func tick(delta: float) -> bool:
		if strip == null:
			return false
		if _landing:
			strip.scroll = lerpf(strip.scroll, _land_target,
				clampf(delta * DECEL, 0.0, 1.0))
			if absf(_land_target - strip.scroll) < 0.6:
				strip.scroll = _land_target
				_landing = false
				strip.queue_redraw()
				return true
		else:
			strip.scroll += _speed * delta
		strip.queue_redraw()
		return false


## 机柜框（静态底图，画一次）
class Cabinet extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.STEEL_DARK, true)
		draw_rect(Rect2(Vector2.ZERO, size), Palette.OUTLINE, false, 2.0)
		# 顶部灯带 + 三颗跑灯
		var top := Rect2(0.0, 0.0, size.x, 44.0)
		draw_rect(top, Palette.TERRAIN_MID, true)
		draw_rect(top, Palette.OUTLINE, false, 2.0)
		for i in 3:
			var p := Vector2(size.x * 0.5 + (float(i) - 1.0) * 44.0, 22.0)
			draw_circle(p, 5.0, Palette.HIT_GOLD if i == 1 else Palette.ENEMY_EYE)
		# 拉杆底座
		draw_rect(Rect2(size.x - 96.0, 60.0, 64.0, 132.0), Palette.TERRAIN_MID, true)
		draw_rect(Rect2(size.x - 96.0, 60.0, 64.0, 132.0), Palette.OUTLINE, false, 2.0)


func _build() -> void:
	bgm_key = &"menu"

	var t := UiKit.title("老虎机")
	add_child(t)
	UiKit.place(t, (UiKit.VIEW.x - 96.0) * 0.5, 6.0)

	var cab := Cabinet.new()
	cab.name = "Cabinet"
	cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cab)
	UiKit.place_rect(cab, CABINET)

	var x0 := CABINET.position.x + (CABINET.size.x - (CELL * 3.0 + CELL_GAP * 2.0)) * 0.5
	for i in 3:
		var r := Reel.new()
		r.name = "Reel%d" % i
		r.setup()
		add_child(r)
		UiKit.place_rect(r, Rect2(x0 + float(i) * (CELL + CELL_GAP), REEL_Y, CELL, CELL))
		# 开局三格各显示一个不同符号（先摆好再进树，避免首帧闪一下）
		r.strip.scroll = float(i % SlotScreen.SYMBOL_COUNT) * CELL
		_reels.append(r)

	# 拉杆当成一个按钮：点它 = 玩一把（键盘也能聚焦）
	# 【`D-322`】右侧赔率图例（图标 + 倍率）：数值由 game.gd 提供
	var legend := Legend.new()
	legend.name = "SlotLegend"
	legend.host = host
	UiKit.place_rect(legend, LEGEND)
	add_child(legend)

	_lever_button = UiKit.button("", _on_pull, UiKit.SIZE_SMALL)
	_lever_button.name = "LeverButton"
	add_child(_lever_button)
	UiKit.place_rect(_lever_button, LEVER)

	_bet_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	add_child(_bet_label)
	UiKit.place(_bet_label, CABINET.position.x, 206.0)

	_plays_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	add_child(_plays_label)
	UiKit.place(_plays_label, CABINET.position.x, 224.0)

	_gold_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.HIT_GOLD)
	add_child(_gold_label)
	UiKit.place(_gold_label, CABINET.position.x, 242.0)

	_result_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	add_child(_result_label)
	UiKit.place(_result_label, CABINET.position.x, 268.0)
	_result_label.size = Vector2(CABINET.size.x, 32.0)
	_result_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY

	var close := UiKit.button("离开（Esc）", func() -> void: _on_back(), UiKit.SIZE_SMALL)
	close.name = "CloseButton"
	add_child(close)
	UiKit.place_rect(close, Rect2(UiKit.VIEW.x - 200.0, UiKit.VIEW.y - 40.0, 184.0, 28.0))

	_refresh()


func _process(delta: float) -> void:
	super._process(delta)
	if not _spinning:
		return
	_spin_elapsed += delta
	var syms: Array = _pending.get("symbols", [])
	# ① 到点就发"停轮"指令（三格错开）
	for i in _reels.size():
		if _stop_sent[i]:
			continue
		if _spin_elapsed >= float(STOP_AT[mini(i, STOP_AT.size() - 1)]):
			_stop_sent[i] = true
			_reels[i].request_stop(int(syms[i]) if i < syms.size() else 0)
	# ② 每格连续推进（含减速段）
	for r in _reels:
		if r.tick(delta):
			_landed += 1
	# ③ 三格全停稳才算这一把结束
	if _landed >= _reels.size():
		_finish_spin()


func _on_pull() -> void:
	if _spinning:
		return
	if host == null or not host.has_method("play_slot_machine"):
		_result_label.text = "这里不能玩"
		return
	var played: bool = bool(host.play_slot_machine())
	_pending = host.last_slot_result.duplicate()
	if not played:
		_result_label.text = String(_pending.get("reason", "现在玩不了"))
		_refresh()
		return
	_start_spin()


## 【`D-322`】停轮：直接用 `last_slot_result["symbols"]`（规则层已经抽好三个）。
## 界面⛔ 不再自己抽随机数——抽了就等于"显示的和结算的不是同一把"。
func _start_spin() -> void:
	var idx := int(_pending.get("index", 0))
	var win := bool(_pending.get("win", false))
	# 【`D-322`】结算已在 game.gd 定好三个符号，这里只管「停在哪」
	var syms: Array[int] = []
	var given: Variant = _pending.get("symbols", null)
	if given is Array and (given as Array).size() == 3:
		for v in given:
			syms.append(int(v))
	else:
		var base := idx % SlotScreen.SYMBOL_COUNT
		syms = [base, base, base if win else (base + 1) % SlotScreen.SYMBOL_COUNT]
	_spinning = true
	_spin_elapsed = 0.0
	_landed = 0
	for i in _stop_sent.size():
		_stop_sent[i] = false
	for r in _reels:
		r.lit = false
		r.queue_redraw()
		r.begin_spin()
	_result_label.text = "转动中…"
	_lever_button.disabled = true
	_pending["symbols"] = syms


func _finish_spin() -> void:
	_spinning = false
	var syms: Array = _pending.get("symbols", [])
	for i in _reels.size():
		if i < syms.size():
			_reels[i].set_symbol(int(syms[i]))
		_reels[i].lit = bool(_pending.get("win", false))
		_reels[i].queue_redraw()
	var win := bool(_pending.get("win", false))
	var bet := int(_pending.get("bet", 0))
	# 【`D-322`】显示"三个X ×倍率 ⇒ 赢多少"；payout 已由 game.gd 算好，⛔ 不在此算钱
	if win:
		var mult := float(_pending.get("mult", 0.0))
		var payout := int(_pending.get("payout", 0))
		var sym_i: int = int(syms[0]) if syms.size() > 0 else 0
		_result_label.text = "三个%s ×%s ⇒ 赢了 +%d（押 %d）" % [
			host.SLOT_SYMBOL_NAMES[sym_i], mult_text(mult), payout, bet]
	else:
		_result_label.text = "输了 -%d" % bet
	_lever_button.disabled = false
	_refresh()


func _refresh() -> void:
	if host == null:
		return
	var plays := int(host.slot_plays()) if host.has_method("slot_plays") else 0
	var max_plays := int(host.SLOT_MAX_PLAYS) if host.get("SLOT_MAX_PLAYS") != null else 0
	_plays_label.text = "机会：%d / %d" % [plays, max_plays]
	_gold_label.text = "金币：%d" % int(host.run_gold)
	# 下一把押多少：比例表在 game.gd（⛔ 不在这里抄 10/50/100）
	if plays < max_plays:
		var pct := float(host.SLOT_BET_PERCENT[plays])
		var bet := int(maxi(1, floor(float(host.run_gold) * pct)))
		_bet_label.text = "下一把押：%d 金币（%d%%）" % [bet, int(round(pct * 100.0))]
		_lever_button.text = "拉杆"
	else:
		_bet_label.text = "机会用完了"
		_lever_button.text = "拉杆"
		_lever_button.disabled = true


func _on_back() -> void:
	if host != null and host.has_method("close_slot_machine"):
		host.close_slot_machine()
	else:
		App.goto_lobby()
