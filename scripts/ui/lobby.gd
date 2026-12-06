extends MenuScreen

## ============================================================================
## 大厅 —— 一个"房间"里放着元进度的全部入口
## ============================================================================
##
## 【`D-226` 用户 2026-10-21 原话】「大厅改为类似元气骑士、霓虹深渊 的一个大房间」：
##   - 中间 = 篝火营地
##   - 左上 = 靶场（游侠在这儿练靶、武士在这儿劈稻草人）
##   - 右上 = 武器库
##   - 左下 = 田地
##   - 右下 = 工坊
##   - **右侧 = 可选人物列表**；点房间里的人或列表里的人 ⇒ 弹出**立绘面板**
##     （角色局外升级、皮肤选择、初始武器、特性、技能介绍 + 选择按钮）
##
## 【为什么不是"卡片墙"】旧版是一排 260×150 的角色卡（task-55/57/58 那套版式），
## 信息密度高但没有"场所感"，用户要的是**能看出角色在干什么**的大厅。
##
## 【硬约束】房间区（`ROOM_RECT`）与右栏（`LIST_X` 起）**水平投影不相交**：
## 房间宽 456（x 8..464），右栏从 472 起 ⇒ 两者永远不会叠，与各自高度无关。
## 面板（`_build_detail`）铺在房间区上，右栏始终可见 —— 选人不会让列表消失。
##
## 【三条进度仍然分开显示】账号等级（右栏顶部）/ 角色局外等级（列表每行 "Lv.N"）/
## 局内等级（局内才有，HUD 画）—— 规范要求区分，所以文案里都带前缀。

const ROOM_RECT := Rect2(8.0, 36.0, 456.0, 300.0)
const LIST_X := 472.0
const LIST_W := 160.0
const ROW_H := 26.0

## 房间里的五个功能区（只画色块 + 标签，⛔ 不参与任何判定）
const ZONE_CAMPFIRE := Rect2(180.0, 150.0, 110.0, 84.0)
const ZONE_RANGE := Rect2(20.0, 60.0, 140.0, 84.0)
const ZONE_ARMORY := Rect2(300.0, 60.0, 144.0, 74.0)
const ZONE_FIELD := Rect2(20.0, 220.0, 140.0, 72.0)
const ZONE_WORKSHOP := Rect2(300.0, 220.0, 144.0, 72.0)

## 角色的站位（房间里的小人：用立绘帧表的第一格裁出来当缩略图）
const SPOT_RANGER := Vector2(40.0, 108.0)
const SPOT_SAMURAI := Vector2(96.0, 108.0)
const SPOT_MAGE := Vector2(272.0, 168.0)   # 【`D-240`】法师站**篝火营地**（用户 2026-10-23）

const CELL := 48.0
const DETAIL_RECT := Rect2(8.0, 36.0, 456.0, 300.0)

var _detail_id: String = ""
## 【`D-271`】立绘面板「下一档预览」是否展开（Q56 的答复；只在本次界面生命周期内有效，不写存档）。
var _show_next: bool = false

func _build() -> void:
	add_title("大厅", 6.0)
	_build_room()
	_build_list()
	_build_actions()
	if _detail_id != "":
		_build_detail(_detail_id)

## ---------------------------------------------------------------- 房间区
## 【`D-232`】房间区不再只有纯色底：草皮平铺（`forest_floor`）+ 树篱描边（`forest_hedge`）
## + 每个功能区一层半透明地毯 + 各自的装饰道具。素材全是现成的，⛔ 不新画贴图（用户 2026-10-21
## 「美化大厅贴图」；森林那套本来就是大厅所在场景的素材）。
func _build_room() -> void:
	var bg := ColorRect.new()
	bg.color = Palette.TERRAIN_DARK
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(bg, ROOM_RECT)

	# 草皮：`STRETCH_TILE` 平铺 32×32，和关卡地板同一张图 ⇒ 大厅与关卡观感一致
	_add_tile("res://assets/sprites/decor/forest_floor.png", ROOM_RECT)

	var zones := [
		[ZONE_CAMPFIRE, "篝火营地", Palette.HIT_GOLD],
		[ZONE_RANGE, "靶场", Palette.PLAYER_DARK],
		[ZONE_ARMORY, "武器库", Palette.STEEL_DARK],
		[ZONE_FIELD, "田地", Palette.GOBLIN_D_MID],
		[ZONE_WORKSHOP, "工坊", Palette.SKIN_DARK],
	]
	for z in zones:
		var r: Rect2 = z[0]
		var block := ColorRect.new()
		block.color = z[2]
		block.modulate.a = 0.30
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_rect(block, r)
		# 区名底下垫一小块深色，避免压在草皮纹理上看不清
		var plate := ColorRect.new()
		plate.color = Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.72)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_rect(plate, Rect2(r.position.x + 4.0, r.position.y + 2.0, r.size.x - 8.0, 16.0))
		var lab := UiKit.label(String(z[1]), UiKit.SIZE_SMALL, Palette.STEEL_HI)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_rect(lab, Rect2(r.position.x + 6.0, r.position.y + 3.0, r.size.x - 12.0, 14.0))

	# 装饰：全部复用现成素材，⛔ 不新画
	_add_deco("res://assets/sprites/decor/decor_campfire.png",
		Rect2(ZONE_CAMPFIRE.position + Vector2(23.0, 18.0), Vector2(64.0, 64.0)))
	_add_deco("res://assets/sprites/decor/decor_target.png",
		Rect2(ZONE_RANGE.position + Vector2(8.0, 2.0), Vector2(40.0, 40.0)))
	_add_deco("res://assets/sprites/decor/decor_statue.png",
		Rect2(ZONE_ARMORY.position + Vector2(48.0, 6.0), Vector2(48.0, 66.0)))
	_add_deco("res://assets/sprites/decor/decor_tree.png",
		Rect2(ZONE_FIELD.position + Vector2(10.0, 2.0), Vector2(56.0, 56.0)))
	_add_deco("res://assets/sprites/decor/decor_pots.png",
		Rect2(ZONE_WORKSHOP.position + Vector2(84.0, 16.0), Vector2(48.0, 48.0)))

	# 四周树篱：上/下/左/右各一条，把房间"围起来"
	_add_tile_border("res://assets/sprites/decor/forest_hedge.png", ROOM_RECT, 12.0)

	# 房间里的人：游侠在靶场练靶、武士在靶场劈稻草人（用户原话）
	_add_actor_button("ranger", SPOT_RANGER)
	_add_actor_button("samurai", SPOT_SAMURAI)
	_add_actor_button("mage", SPOT_MAGE)

## 平铺一张 32×32 素材填满矩形（`STRETCH_TILE` 由显示器按整数倍平铺）
func _add_tile(path: String, rect: Rect2) -> void:
	if not ResourceLoader.exists(path):
		return
	var pic := TextureRect.new()
	pic.name = "Tile"
	pic.texture = load(path) as Texture2D
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_TILE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(pic, rect)

## 四周描边（上/下/左/右四条），`thick` = 厚度
func _add_tile_border(path: String, rect: Rect2, thick: float) -> void:
	_add_tile(path, Rect2(rect.position, Vector2(rect.size.x, thick)))
	_add_tile(path, Rect2(rect.position + Vector2(0.0, rect.size.y - thick),
		Vector2(rect.size.x, thick)))
	_add_tile(path, Rect2(rect.position + Vector2(0.0, thick),
		Vector2(thick, rect.size.y - thick * 2.0)))
	_add_tile(path, Rect2(rect.position + Vector2(rect.size.x - thick, thick),
		Vector2(thick, rect.size.y - thick * 2.0)))

## 角色在房间里的小人：贴图 = 该角色**当前皮肤立绘**的头部裁切。
## 【为什么不用帧表】两个角色共用同一份帧表（`assets/animframes`，见 `D-209`）⇒ 都裁第一格
## 就会是**同一个小人**（用户 2026-10-21 报的就是这个）。立绘本来就是按角色画的
## （游侠金发猫耳、武士黑发），裁头部既区分得开、又不用新画素材。
func _add_actor_button(id: String, at: Vector2) -> void:
	var b := UiKit.button("", func() -> void: _open_detail(id))
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	add_rect(b, Rect2(at, Vector2(CELL, CELL)))

	var sheet := _actor_portrait(id)
	if sheet == null:
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = ACTOR_HEAD_REGION
	var pic := TextureRect.new()
	pic.name = "ActorArt"
	pic.texture = atlas
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	pic.position = Vector2.ZERO
	pic.size = Vector2(CELL, CELL)

## 【`D-232`】角色当前皮肤的**立绘**（`Skins.portrait_path()`，换皮肤立绘跟着换）。
## 立绘 320×360 ⇒ 裁头部区域进 48×48 按钮。
func _actor_portrait(id: String) -> Texture2D:
	var skin_id := Skins.equipped_from(App.save_data(), StringName(id))
	var path := Skins.portrait_path(skin_id)
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

## 立绘里"头 + 肩"的裁切区（320×360 画布，人物头部大致落在 x 90..250、y 10..190）
const ACTOR_HEAD_REGION := Rect2(90.0, 8.0, 160.0, 176.0)

func _add_deco(path: String, rect: Rect2) -> void:
	if not ResourceLoader.exists(path):
		return
	var pic := TextureRect.new()
	pic.texture = load(path) as Texture2D
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(pic, rect)

## ---------------------------------------------------------------- 右栏：账号 + 人物列表
func _build_list() -> void:
	var s := App.save_data()
	var x := LIST_X

	var panel := ColorRect.new()
	panel.color = Palette.TERRAIN_MID
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(panel, Rect2(x - 4.0, 36.0, LIST_W + 8.0, 300.0))

	var lvl := UiKit.label("账号 Lv.%d" % s.account_level, UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	add_rect(lvl, Rect2(x, 42.0, LIST_W, 14.0))
	var cur := UiKit.label("高级货币 %d" % s.premium_currency, UiKit.SIZE_SMALL,
		Palette.HIT_GOLD)
	add_rect(cur, Rect2(x, 58.0, LIST_W, 14.0))
	add_rect(UiKit.progress_bar(_exp_ratio(s)), Rect2(x, 76.0, LIST_W, 8.0))

	var ids := CharacterData.all_ids()
	for i in ids.size():
		_make_list_row(String(ids[i]), x, 92.0 + float(i) * ROW_H)

func _exp_ratio(s: SaveData) -> float:
	var need := SaveData.exp_to_next_level(s.account_level)
	return float(s.account_exp) / float(maxi(1, need))

func _make_list_row(id: String, x: float, y: float) -> void:
	var s := App.save_data()
	var data := CharacterData.create(id)
	var selected := App.selected_character_id == id
	var mark := "● " if selected else ""
	var text := "%s%s  Lv.%d" % [mark, data.display_name, s.character_level(id)]
	var b := UiKit.button(text, func() -> void: _open_detail(id))
	b.add_theme_font_size_override("font_size", UiKit.SIZE_SMALL)
	add_rect(b, Rect2(x, y, LIST_W, ROW_H - 4.0))

## ---------------------------------------------------------------- 房间下方的动作
func _build_actions() -> void:
	var y := 340.0
	var texts := ["收藏室", "抽奖", "设置", "返回"]
	# ⚠ `goto_settings(screen)` 是带参调用 ⇒ 用 lambda 包一层（Callable 里不能直接写"返回 void 的调用"）
	var cbs: Array[Callable] = [
		App.goto_collection,
		App.goto_gacha,
		func() -> void: App.goto_settings(App.SCREEN_LOBBY),
		App.goto_main_menu,
	]
	var w := 108.0
	var gap := 8.0
	var x := 8.0
	for i in texts.size():
		var b := UiKit.button(String(texts[i]), cbs[i] as Callable)
		b.add_theme_font_size_override("font_size", UiKit.SIZE_SMALL)
		add_rect(b, Rect2(x, y, w, 18.0))
		x += w + gap

## ---------------------------------------------------------------- 立绘面板
## 【内容顺序照用户列的】**局外升级 → 皮肤 → 初始武器 → 特性 → 技能（+ 选择）**。
## 局外升级这一格现在只能"看"（`MetaProgress.tooltip_for()`），加点 UI 还没做（Q28/Q31 那批）。
func _build_detail(id: String) -> void:
	var dim := ColorRect.new()
	dim.color = Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.88)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_rect(dim, DETAIL_RECT)

	var data := CharacterData.create(id)
	var s := App.save_data()

	# 立绘：140×172（NPC 立绘同尺寸档），按原始比例摆放
	var por := TextureRect.new()
	por.name = "DetailPortrait"
	var skin_id := Skins.equipped_from(s, StringName(id))
	var ppath := Skins.portrait_path(skin_id)
	if ResourceLoader.exists(ppath):
		por.texture = load(ppath) as Texture2D
	por.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	por.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	por.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(por, Rect2(24.0, 92.0, 140.0, 172.0))

	var nx := 180.0
	var nw := 268.0
	var title := UiKit.label("%s  Lv.%d" % [data.display_name, s.character_level(id)],
		UiKit.SIZE_BODY, Palette.PLAYER_HILIGHT)
	add_rect(title, Rect2(nx, 56.0, nw, 24.0))

	# 【`D-261`】详细档文案会很长（法师被动两档一屏放不下）⇒ 文本列放进 ScrollContainer，
	# 鼠标滚轮可以上下翻。`DetailText` 仍是那条 VBox（测试按名字找），只是父节点换成了滚动容器。
	var scroll := ScrollContainer.new()
	scroll.name = "DetailScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_rect(scroll, Rect2(nx, 84.0, nw, 176.0))

	var col := VBoxContainer.new()
	col.name = "DetailText"
	col.add_theme_constant_override("separation", 1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.custom_minimum_size = Vector2(nw - 12.0, 0.0)
	scroll.add_child(col)
	# 【`D-274`】局外升级行后面补一句经验进度（满级不显示，避免"0/0"）。
	var meta_lv := s.character_level(id)
	var meta_need := MetaProgress.exp_need(meta_lv)
	if meta_need > 0:
		_add_line(col, "局外升级：" + MetaProgress.tooltip_for(id, meta_lv) + "（经验 %d/%d）" % [s.character_exp_of(id), meta_need], true)
	else:
		_add_line(col, "局外升级：" + MetaProgress.tooltip_for(id, meta_lv), true)
	_add_line(col, "皮肤：" + Skins.display_name(skin_id), false)
	# 【`D-240`】初始武器只**展示**不给选（用户：「不应该是能选择初始武器而是显示初始武器是什么」）
	_add_line(col, "初始武器：" + _starter_weapon_name(id), false)
	if s.skill_detail:
		# 【`D-263`】只显示**当前档**的数值（用户在 2026-10-24 指出：不该出现「20/10」这种两档并列）
		var tier := _tier_of(id)
		for line in data.trait_lines(tier):
			_add_line(col, "特性：" + line, false)
		_add_line(col, "技能：" + _skill_text(data, tier), false)
	else:
		# 【`D-241`】"大致"档：游侠的文案由用户 2026-10-23 定稿，⛔ 不要在这里另写一份解释。
		for line in _short_text_lines(data):
			_add_line(col, line, false)

	# 【`D-271`】可折叠的下一档预览：用户 2026-10-24「留一个可折叠的下一档预览，并且在局外角色升级界面应当也能看到」
	# ⇒ 折叠条放在正文末尾（跟着滚动），展开后既写「局外等级下一级加什么」，也写「技能升到二档变成什么」。
	# ⚠ 只在用户主动展开时给数字（简略档也不破「不写数值」的口径：那是默认态）。
	var nxt := UiKit.button("▾ 收起下一档预览" if _show_next else "▸ 下一档预览（局外等级 / 技能）",
		func() -> void: _toggle_next_tier(), UiKit.SIZE_SMALL)
	nxt.name = "Detail_下一档预览"
	nxt.flat = true
	col.add_child(nxt)
	if _show_next:
		for line in _next_tier_lines(data, id):
			_add_line(col, line, true)
		# 展开后把滚动条拉到底，否则预览行在视口外，看着像没反应
		scroll.set_deferred("scroll_vertical", 100000)

	var btn_y := 268.0
	var bw := 84.0
	_detail_button("皮肤", Rect2(nx, btn_y, bw, 24.0), func() -> void: _open_skins(id))
	# 【`D-240`】技能描述档开关：简略 ⇄ 详细（写存档，重开界面保持）
	_detail_button("技能描述：" + ("详细" if s.skill_detail else "简略"),
		Rect2(nx + bw + 8.0, btn_y, 96.0, 24.0), func() -> void: _toggle_skill_detail())
	_detail_button("选择并出发", Rect2(nx + bw + 112.0, btn_y, 96.0, 24.0),
		func() -> void: _choose_and_start(id))
	# 【`D-265`】局外升级：花局外货币升 1 级（满级/钱不够 ⇒ 禁用；价格只认 `MetaProgress.level_cost()`）
	var lv_now := s.character_level(id)
	var up_cost := MetaProgress.level_cost(lv_now)
	var up_text := "已满级 Lv.%d" % lv_now if up_cost < 0 else "升级 Lv.%d → %d（%d 货币）" % [lv_now, lv_now + 1, up_cost]
	var up := _detail_button(up_text, Rect2(nx + 92.0, btn_y + 32.0, 176.0, 22.0),
		func() -> void: _upgrade_character_level(id))
	if up_cost < 0 or s.premium_currency < up_cost:
		up.disabled = true
	_detail_button("关闭", Rect2(nx, btn_y + 32.0, bw, 22.0),
		func() -> void: _close_detail())

## 【`D-265`】升一级：真正的扣钱/存档在 `App.try_upgrade_character_level()`（本函数只负责提示与刷新）。
func _upgrade_character_level(id: String) -> void:
	var r := App.try_upgrade_character_level(id)
	if bool(r.get("ok", false)):
		rebuild()
		return
	if String(r.get("reason", "")) == "currency":
		push_warning("[Lobby] 局外货币不足（还差 %d）" % int(r.get("shortfall", 0)))

func _add_line(col: VBoxContainer, text: String, small: bool) -> void:
	var l := UiKit.label(text, UiKit.SIZE_SMALL,
		Palette.TERRAIN_LIGHT if small else Palette.PLAYER_HILIGHT)
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(l)

## 返回按钮本身（`D-265` 起要按状态置灰/改字）。
func _detail_button(text: String, rect: Rect2, cb: Callable) -> Button:
	var b := UiKit.button(text, cb)
	b.add_theme_font_size_override("font_size", UiKit.SIZE_SMALL)
	add_rect(b, rect)
	b.name = "Detail_" + text
	return b

## 【`D-263`】当前局外等级档（1 = 未升级 / 2 = 满级）。只用来决定"显示哪一档数值"。
func _tier_of(id: String) -> int:
	return 2 if App.save_data().character_level(id) >= MetaProgress.MAX_LEVEL else 1

func _skill_text(data: CharacterData, tier: int = 1) -> String:
	# 【`D-235`】主动技能不再是"所有角色都是冲刺" ⇒ 按 `active_skill` 分支，
	# 数值也从实现里取（⛔ 不在这里另写一份）。
	# 【`D-262`】技能名统一从 `PlayerController.skill_name_for()` 取（⛔ 别在这里再写一份中文名）
	var sname := PlayerController.skill_name_for(data.active_skill)
	var t2 := tier >= 2
	if data.active_skill == "lightning":
		var cd := PlayerController.LIGHTNING_CD_UPGRADED if t2 else PlayerController.LIGHTNING_CD_BASE
		if t2:
			return "%s：劈最近敌人 %d 伤害，冷却 %.1fs；击杀回 50%% 法力并重置冷却" % [
				sname, LightningSkill.DAMAGE, cd]
		return "%s：劈最近敌人 %d 伤害，冷却 %.1fs；击杀回 50%% 法力" % [
			sname, LightningSkill.DAMAGE, cd]
	if data.active_skill == "focus":
		# 【`D-236`】数值只在 `PlayerController.focus_values()` 出一份（⛔ 这里不另写一份）
		var rng_v: Dictionary = PlayerController.focus_values_for(true, t2)
		var melee: Dictionary = PlayerController.focus_values_for(false, t2)
		var cd_f := PlayerController.FOCUS_CD_UPGRADED if t2 else PlayerController.FOCUS_CD_BASE
		return "%s：持续 %.0fs；远程武器 ⇒ 精准 +%.0f%%、移速 −%.0f%%、射速 +%.0f%%、换弹 +%.0f%%（受击 −%.0fs，CD %.0fs 从结束算）；近战武器 ⇒ 暴击 +%.0f%%、移速 +%.0f%%、近战伤害 +%.0f%%" % [
			sname, PlayerController.FOCUS_DURATION,
			float(rng_v.get("accuracy", 0.0)) * 100.0,
			(1.0 - float(rng_v.get("move", 1.0))) * 100.0,
			(float(rng_v.get("fire", 1.0)) - 1.0) * 100.0,
			(float(rng_v.get("reload", 1.0)) - 1.0) * 100.0,
			PlayerController.FOCUS_HURT_CUT, cd_f,
			float(melee.get("crit", 0.0)) * 100.0,
			(float(melee.get("move", 1.0)) - 1.0) * 100.0,
			(float(melee.get("melee_dmg", 1.0)) - 1.0) * 100.0]
	if data.active_skill == "strike":
		var first := PlayerController.STRIKE_FIRST_MULT_T2 if t2 else PlayerController.STRIKE_FIRST_MULT_T1
		var rest := PlayerController.STRIKE_REST_MULT_T2 if t2 else PlayerController.STRIKE_REST_MULT_T1
		var cd_s := PlayerController.STRIKE_CD_T2 if t2 else PlayerController.STRIKE_CD_BASE
		return "%s：朝鼠标方向冲刺斩，冲刺中大幅减伤；首个命中 ×%.1f、后续 ×%.1f；受非 DOT 伤害返还冷却，击杀再返剩余 %.0f%%（CD %.1fs）" % [
			sname, first, rest, PlayerController.STRIKE_KILL_REFUND * 100.0, cd_s]
	return "位移 %.0fpx、%.2fs，冷却 %.2fs（位移伤害 ×%.2f）" % [
		data.dash_distance, data.dash_duration, data.dash_cooldown,
		data.dash_damage_multiplier]

## ---------------------------------------------------------------- 面板交互
func _open_detail(id: String) -> void:
	_detail_id = id
	App.selected_character_id = id
	rebuild()

func _close_detail() -> void:
	_detail_id = ""
	_show_next = false
	rebuild()

## 列表行点击 = 选中 + 开面板（g11 仍在调 `_select()`：只改选中、不弹面板）
func _select(id: String) -> void:
	App.selected_character_id = id
	rebuild()

## 【`D-264`】皮肤按钮 ⇒ 进皮肤选择屏（用户 2026-10-24：点皮肤应当进入选择界面）。
## 先把这个角色设为当前选中，皮肤屏读 `App.selected_character_id`。
func _open_skins(id: String) -> void:
	App.selected_character_id = id
	App.goto_skins()

## 旧行为（在已拥有里轮换）——`D-264` 后不再挂按钮，保留供测试/兼容。
func _cycle_skin(id: String) -> void:
	var s := App.save_data()
	var options: Array[StringName] = []
	for skin in Skins.for_character(id):
		var sid: StringName = skin
		if s.owned_skins.has(sid) or sid == Skins.base_of(StringName(id)):
			options.append(sid)
	if options.is_empty():
		return
	var cur := Skins.equipped_from(s, StringName(id))
	var at := options.find(cur)
	var nxt := options[(at + 1) % options.size()]
	s.equipped_skins[StringName(id)] = nxt
	App.persist_save()
	rebuild()

## 初始武器：只在**这个角色能用**的武器里轮换（武士只能近战 ⇒ 不会轮出枪）
## 【`D-240`】技能描述档：简略 ⇄ 详细，写存档（用户口径：默认看大致，想看细节自己开）。
func _toggle_skill_detail() -> void:
	var s := App.save_data()
	s.skill_detail = not s.skill_detail
	App.persist_save()
	rebuild()

## 【`D-271`】展开 / 收起「下一档预览」。重建界面即可（`_detail_id` 记住面板还开着）。
func _toggle_next_tier() -> void:
	_show_next = not _show_next
	rebuild()

## 【`D-271`】下一档预览的正文行（调用方只在展开时用）。
## ⚠ 数值全部来自 `MetaProgress` / `_skill_text(data, 2)` / `trait_lines(2)`，⛔ 不在这里另写一份。
func _next_tier_lines(data: CharacterData, id: String) -> Array[String]:
	var out: Array[String] = []
	if data == null:
		return out
	var lv := App.save_data().character_level(id)
	var up := MetaProgress.level_up_bonus(StringName(id), lv + 1)
	if up.is_empty():
		out.append("局外等级：已满级（Lv.%d）" % MetaProgress.MAX_LEVEL)
	else:
		var parts := PackedStringArray()
		for k in up.keys():
			parts.append(MetaProgress.describe(String(k), float(up[k])))
		out.append("局外等级 Lv.%d → %d：%s" % [lv, lv + 1, "、".join(parts)])
	if _tier_of(id) >= 2:
		out.append("技能：已是满档（局外 Lv.%d）" % MetaProgress.MAX_LEVEL)
		return out
	var t1 := data.trait_lines(1)
	var t2 := data.trait_lines(2)
	var delta := PackedStringArray()
	for line in t2:
		if not t1.has(line):
			delta.append(line)
	if not delta.is_empty():
		out.append("升到二档新增：" + "；".join(delta))
	out.append("二档技能：" + _skill_text(data, 2))
	return out

## 【`D-240`】简略版技能文案：一句话说清"这技能干什么"，数值只留最关键的。
## ⚠ 数值仍然只从 `PlayerController`、`LightningSkill` 取（⛔ 不在这里抄第二份）。
func _skill_text_short(data: CharacterData) -> String:
	if data == null:
		return "—"
	var sname := PlayerController.skill_name_for(data.active_skill)
	if data.active_skill == "lightning":
		return "%s：劈最近的敌人（%d 伤害），耗 %d 法力；击杀回一半法力" % [
			sname, int(LightningSkill.DAMAGE), int(PlayerController.LIGHTNING_MANA_COST)]
	if data.active_skill == "focus":
		# 【`D-241`】用户 2026-10-23 定稿的"大致"描述（⛔ 不写具体数值）
		return "%s：一定时间内进入专注状态，提高作战能力，受击会提前退出专注状态的时间" % sname
	if data.active_skill == "strike":
		return "%s：朝鼠标冲刺斩，冲刺中大幅减伤；受击返还冷却" % sname
	return "—"

## 【`D-241`】大厅立绘面板的"大致"文案行。
## 游侠（用户 2026-10-23 定稿）：特质 = 无敌时间翻倍；主动 = 专注状态；被动 = 升级更快（二档再加两条）。
## 其他角色：暂时沿用详细条目 + 简略技能，等用户给文案再改。
func _short_text_lines(data: CharacterData) -> Array[String]:
	var out: Array[String] = []
	if data == null:
		return out
	var id := String(data.id)
	if id == "ranger":
		out.append("特性：受伤后的无敌时间翻倍")
		out.append("技能：" + _skill_text_short(data))
		var lv := App.save_data().character_level(id)
		if lv >= MetaProgress.MAX_LEVEL:
			out.append("被动：升级更快；使用恢复品时移动不会减缓恢复速度，暴击加速")
		else:
			out.append("被动：升级更快")
		return out
	if id == "samurai":
		# 【`D-241`】武士大致档：用户 2026-10-23 定稿 ⇒ 只写"做什么"，⛔ 不写数值。
		out.append("特性：只会用近战武器，但是伤害更高，移速更快")
		var tier2 := App.save_data().character_level(id) >= MetaProgress.MAX_LEVEL
		if tier2:
			out.append("技能：" + PlayerController.skill_name_for("strike") + "：向鼠标位置冲刺对沿途敌人造成伤害，受伤、杀敌时会加快技能回转")
			out.append("被动：所受伤害减少，受伤后反击伤害增高")
		else:
			out.append("技能：" + PlayerController.skill_name_for("strike") + "：向鼠标位置冲刺对沿途敌人造成伤害，受伤时会加快技能回转")
			out.append("被动：所受伤害减少")
		return out
	if id == "mage":
		# 【`D-243`】法师大致档：用户 2026-10-23 定稿（特性、主动一档·二档、被动各一句）。
		out.append("特性：拥有法术条，但是不善于使用近战武器")
		var m2 := App.save_data().character_level(id) >= MetaProgress.MAX_LEVEL
		if m2:
			out.append("技能：" + PlayerController.skill_name_for("lightning") + "：降下雷击，并能从击杀中汲取法力并加快技能回转")
		else:
			out.append("技能：" + PlayerController.skill_name_for("lightning") + "：降下雷击，并能从击杀中汲取法力")
		out.append("被动：使用法力强化武器，利用法杖加快法力恢复速度")
		return out
	for line in data.trait_lines(_tier_of(id)):
		out.append("特性：" + line)
	out.append("技能：" + _skill_text_short(data))
	return out

func _starter_weapon_name(id: String) -> String:
	# 存档没写过这件（新角色、老档）⇒ 用角色自带的初始武器兜底，
	# ⛔ 别拿空 id 去查 WeaponLibrary（会 push_error「未知武器 id：」）。
	# 【`D-252`】初始武器 = 角色数据里的 `base_weapon_id`（唯一真相源）；存档里那份旧选择已退役。
	var wid := String(CharacterData.create(id).base_weapon_id)
	if wid.is_empty():
		wid = String(CharacterData.create(id).base_weapon_id)
	var w := WeaponLibrary.create(wid)
	return wid if w == null else "%s（%s）" % [w.display_name, wid]

func _choose_and_start(id: String) -> void:
	App.selected_character_id = id
	App.start_run()
