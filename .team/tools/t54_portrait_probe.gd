extends Node

## 【task-57 自测 · 一次性脚本】不打进 tests/**。
## 三条硬判据：① 立绘完整可见（不裁剪/保比例/在卡内）② `modulate.a == 1.0`
##             ③ 立绘矩形与**卡内每个** Label/Button 的**相交面积 = 0**
## 并跑两条负向证明判据有鉴别力。

const LOBBY_SCENE: PackedScene = preload("res://scenes/lobby.tscn")

var _fails: int = 0

func _ready() -> void:
	App.use_test_environment()
	var lobby: Control = LOBBY_SCENE.instantiate()
	add_child(lobby)
	for i in 4:
		await get_tree().process_frame
	lobby.rebuild()
	for i in 4:
		await get_tree().process_frame

	var cards := _cards(lobby)
	print("[t57] 卡片数 = %d" % cards.size())
	var paths: Array[String] = []

	for card in cards:
		var pic: TextureRect = lobby.card_portrait(card)
		if pic == null or pic.texture == null:
			print("  FAIL 该卡没有立绘节点")
			_fails += 1
			continue
		var path := String(pic.texture.resource_path)
		paths.append(path)
		var prect: Rect2 = lobby.card_portrait_rect(card)
		var card_rect := Rect2(Vector2.ZERO, Vector2(lobby.CARD_W, lobby.CARD_H))
		print("[t57] 卡: portrait=%s | alpha=%.2f | 立绘矩形=%s" % [path, pic.modulate.a, str(prect)])
		# ① 完整可见：在卡内 + 保长宽比
		if not card_rect.encloses(prect):
			print("  FAIL 立绘越出卡片：%s vs %s" % [str(prect), str(card_rect)])
			_fails += 1
		var tex_ar := float(pic.texture.get_width()) / float(pic.texture.get_height())
		var draw_ar := prect.size.x / maxf(prect.size.y, 0.001)
		if absf(tex_ar - draw_ar) > 0.01:
			print("  FAIL 长宽比被改：贴图 %.5f vs 绘制 %.5f" % [tex_ar, draw_ar])
			_fails += 1
		# ② 不透明
		if not is_equal_approx(pic.modulate.a, 1.0):
			print("  FAIL 立绘不是不透明：alpha=%.3f" % pic.modulate.a)
			_fails += 1
		# ③ 与卡内每个 Label/Button 相交面积为 0（**递归**收集，卡片局部坐标）
		var txts := _text_rects(card, pic)
		for entry in txts:
			var ctl: Control = entry["node"]
			var trect: Rect2 = entry["rect"]
			var inter := prect.intersection(trect)
			var area := inter.size.x * inter.size.y
			print("    文字节点 %-14s rect=%s | 相交面积=%.2f" % [ctl.name, str(trect), area])
			if area > 0.0:
				print("  FAIL 与文字重叠！%s ∩ %s = %.2f" % [str(prect), str(trect), area])
				_fails += 1
		if txts.is_empty():
			print("  ⚠ 该卡没有文字节点（判据③没有分母 ⇒ 记一条 FAIL 免得假绿）")
			_fails += 1
		# 文字节点也必须留在卡内（版式自检）
		for entry in txts:
			var ctl2: Control = entry["node"]
			var r2: Rect2 = entry["rect"]
			if r2.position.x < 0.0 or r2.end.x > lobby.CARD_W + 0.5 or r2.end.y > lobby.CARD_H + 0.5:
				print("  FAIL 文字越出卡片：%s %s" % [ctl2.name, str(r2)])
				_fails += 1

	# 两张卡的立绘必须不同
	if paths.size() == cards.size() and paths.size() >= 2 and paths[0] != paths[1]:
		print("  PASS 两张卡各自独立的立绘：%s" % str(paths))
	else:
		print("  FAIL 两张卡立绘不独立/缺失：%s" % str(paths))
		_fails += 1

	# ---------------- 负向 1：alpha 调回 0.55 ⇒ 不透明判据必须红 ----------------
	if cards.size() > 0:
		var p0: TextureRect = lobby.card_portrait(cards[0])
		if p0 != null:
			p0.modulate = Color(1, 1, 1, 0.55)
			var red1: bool = not is_equal_approx(p0.modulate.a, 1.0)
			print("[t57] 负向1（alpha 调回 0.55 ⇒ 不透明判据变红）：%s"
				% ("RED ✅" if red1 else "FAIL（判据没红）"))
			if not red1:
				_fails += 1
			p0.modulate = Color.WHITE

	# ---------------- 负向 2：把立绘扩到与文字重叠 ⇒ 相交判据必须红 ----------------
	if cards.size() > 0:
		var p1: TextureRect = lobby.card_portrait(cards[0])
		if p1 != null:
			var keep_pos := p1.position
			var keep_size := p1.size
			p1.position = Vector2(lobby.CARD_TEXT_X, 0.0)      # 人为挪进文字栏
			p1.size = Vector2(lobby.CARD_W, lobby.CARD_H)
			var hits := 0
			for entry in _text_rects(cards[0], p1):
				var r3: Rect2 = entry["rect"]
				var i3 := Rect2(p1.position, p1.size).intersection(r3)
				if i3.size.x * i3.size.y > 0.0:
					hits += 1
			print("[t57] 负向2（立绘挪进文字栏 ⇒ 相交判据变红）：%s（命中 %d 个文字节点）"
				% ["RED ✅" if hits > 0 else "FAIL（判据没红）", hits])
			if hits == 0:
				_fails += 1
			p1.position = keep_pos
			p1.size = keep_size

	print("[t57] 失败 %d 项 / RESULT: %s" % [_fails, "PASS" if _fails == 0 else "FAIL"])
	get_tree().quit(0 if _fails == 0 else 1)

## 收集卡内**所有** Label/Button 的矩形（**卡片局部坐标系**）。
## ⚠ 必须**递归**：`task-57` 起文字住在 `VBoxContainer` 里 ⇒ 直接子节点只看得到容器。
## ⚠ 用**全局矩形相减**换算，而不是自己累加 `position`（嵌套后累加容易漏）。
func _text_rects(card: Control, exclude: Control) -> Array:
	var out := []
	var card_origin := card.get_global_rect().position
	_collect(card, exclude, card_origin, out)
	return out

func _collect(node: Node, exclude: Control, card_origin: Vector2, out: Array) -> void:
	for c in node.get_children():
		var ctl := c as Control
		if ctl != null and ctl != exclude and (ctl is Label or ctl is Button):
			out.append({"node": ctl, "rect": Rect2(ctl.get_global_rect().position - card_origin,
				ctl.size)})
		_collect(c, exclude, card_origin, out)

## 收集角色卡（`UiKit.button("")` ⇒ Button，尺寸 = CARD_W×CARD_H）
func _cards(lobby: Control) -> Array[Control]:
	var out: Array[Control] = []
	for c in lobby.get_children():
		var ctl := c as Control
		if ctl == null or not (ctl is Button):
			continue
		if absf(ctl.size.x - lobby.CARD_W) < 0.5 and absf(ctl.size.y - lobby.CARD_H) < 0.5:
			out.append(ctl)
	return out
