class_name SkinScreen
extends MenuScreen

## ============================================================================
## 皮肤选择（`D-264`，用户 2026-10-24：「点击皮肤按钮应当进入皮肤选择界面，现在没有」）
## ============================================================================
##
## 【改前】大厅立绘面板的「皮肤」按钮直接调 `lobby._cycle_skin()`，在已拥有的皮肤里
## **轮换**一格 —— 玩家看不到有哪些皮肤、也不知道哪个在用，只能盲按。
##
## 【本屏】按 `App.selected_character_id` 列出这个角色的**全部**皮肤
## （`Skins.for_character()`，含默认外观），一格一张立绘头像 + 名字 + 状态：
##   - 使用中：金框 + 「使用中」
##   - 已拥有：可点，点一下立刻换上（写 `SaveData.equipped_skins` + 存盘）
##   - 未拥有：灰掉 + 「抽奖获取」（⛔ 本屏不白送皮肤，也不扣任何货币）
##
## 【只读边界】除"换皮肤"这一件事外不写任何状态：不改等级、不给皮肤、不动局内数据。
## 立绘与头像统一走 `Skins.portrait_path()`（和 `D-232` 大厅头像同一个函数，
## ⛔ 别在这里自己拼 `portrait_<id>.png`）。

## 一格卡片：立绘 140×172 太大，头像只裁头部（与大厅 `ACTOR_HEAD_REGION` 同口径）
const HEAD_REGION := Rect2(90.0, 8.0, 160.0, 176.0)
const CARD := Vector2(140.0, 196.0)
const CARD_GAP := 16.0
const ROW_TOP: float = 60.0
const PER_ROW: int = 4

var _char_id: String = "ranger"


func _build() -> void:
	bgm_key = &"menu"
	_char_id = App.selected_character_id
	if CharacterData.create(_char_id) == null:
		_char_id = "ranger"

	var data := CharacterData.create(_char_id)
	var title := UiKit.title("皮肤 · %s" % data.display_name)
	add_child(title)
	UiKit.place(title, (UiKit.VIEW.x - 200.0) * 0.5, 6.0)

	var s := App.save_data()
	var equipped := Skins.equipped_from(s, StringName(_char_id))
	var skins := Skins.for_character(StringName(_char_id))

	var hint := UiKit.label("点已拥有的皮肤即可换上（未拥有的走抽奖）", UiKit.SIZE_SMALL)
	add_child(hint)
	UiKit.place(hint, UiKit.MARGIN, 36.0)

	var total_w := CARD.x * float(mini(PER_ROW, skins.size())) \
		+ CARD_GAP * float(maxi(0, mini(PER_ROW, skins.size()) - 1))
	var x0 := (UiKit.VIEW.x - total_w) * 0.5
	for i in skins.size():
		var sid: StringName = skins[i]
		var col := i % PER_ROW
		var row := i / PER_ROW
		var at := Vector2(x0 + float(col) * (CARD.x + CARD_GAP), ROW_TOP + float(row) * (CARD.y + 12.0))
		_build_card(sid, at, s, equipped)

	var back := UiKit.button("返回大厅", func() -> void: App.goto_lobby(), UiKit.SIZE_BODY)
	add_child(back)
	UiKit.place_rect(back, Rect2(UiKit.VIEW.x - 200.0, UiKit.VIEW.y - 40.0, 184.0, 28.0))


func _build_card(sid: StringName, at: Vector2, s: SaveData, equipped: StringName) -> void:
	var owned := s.owned_skins.has(sid) or sid == Skins.base_of(StringName(_char_id))
	var in_use := sid == equipped

	# 底板：使用中 = 金框，已拥有 = 蓝框，未拥有 = 暗框
	var bg := ColorRect.new()
	bg.color = Color(Palette.TERRAIN_DARK.r, Palette.TERRAIN_DARK.g, Palette.TERRAIN_DARK.b, 0.94)
	add_rect(bg, Rect2(at, CARD))
	var frame_color := Palette.TERRAIN_LIGHT
	if in_use:
		frame_color = Palette.HIT_GOLD
	elif owned:
		frame_color = Palette.PLAYER_MID
	_frame(Rect2(at, CARD), frame_color)

	# 头像：立绘裁头部（与大厅同一个裁法）
	var art := TextureRect.new()
	art.name = "SkinArt_%s" % String(sid)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := Skins.portrait_path(sid)
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = HEAD_REGION
			art.texture = atlas
	add_rect(art, Rect2(at + Vector2(10.0, 10.0), Vector2(CARD.x - 20.0, 110.0)))

	var name_label := UiKit.label(Skins.display_name(sid), UiKit.SIZE_SMALL, Palette.HIT_WHITE)
	add_rect(name_label, Rect2(at + Vector2(6.0, 126.0), Vector2(CARD.x - 12.0, 16.0)))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var state_text := "使用中"
	var state_color := Palette.HIT_GOLD
	if not in_use:
		if owned:
			state_text = "已拥有"
			state_color = Palette.PLAYER_MID
		else:
			state_text = "抽奖获取"
			state_color = Palette.TERRAIN_LIGHT
	var state_label := UiKit.label(state_text, UiKit.SIZE_SMALL, state_color)
	add_rect(state_label, Rect2(at + Vector2(6.0, 146.0), Vector2(CARD.x - 12.0, 16.0)))
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var b := UiKit.button("", func() -> void: _on_skin_pressed(sid), UiKit.SIZE_SMALL)
	b.name = "Skin_%s" % String(sid)
	b.flat = true
	b.disabled = not owned or in_use
	b.focus_mode = Control.FOCUS_ALL if (owned and not in_use) else Control.FOCUS_NONE
	add_rect(b, Rect2(at, CARD))


func _frame(rect: Rect2, c: Color) -> void:
	var t := 2.0
	for r in [
		Rect2(rect.position, Vector2(rect.size.x, t)),
		Rect2(rect.position + Vector2(rect.size.x - t, 0.0), Vector2(t, rect.size.y)),
		Rect2(rect.position + Vector2(0.0, rect.size.y - t), Vector2(rect.size.x, t)),
		Rect2(rect.position, Vector2(t, rect.size.y)),
	]:
		var cr := ColorRect.new()
		cr.color = c
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_rect(cr, r)


func _on_skin_pressed(sid: StringName) -> void:
	var s := App.save_data()
	if not (s.owned_skins.has(sid) or sid == Skins.base_of(StringName(_char_id))):
		return
	s.equipped_skins[StringName(_char_id)] = sid
	App.persist_save()
	rebuild()


func _on_back() -> void:
	App.goto_lobby()
