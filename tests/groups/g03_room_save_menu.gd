extends TestBase

## 【task-26】测试组 g03_room_save_menu —— 房间流 / 存档 / 设置 / 菜单 / 镜头震动
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g03_room_save_menu
## ```
## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。

const GROUP_ID := &"g03_room_save_menu"

## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）
func run_all() -> void:
	# 【`D-283`】本组咬老线性 11 房（房 0 单链 1 扇门 / 换房震动复位）：显式指到 `Level1.legacy_def()`。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_enemy_ranged_keeps_distance()
	await _test_room_clear_opens_doors()
	await _test_camera_follows_and_clamps_at_walls()
	await _test_character_traits_are_shown()
	await _test_accuracy_bonus_when_aim_assist_off()
	await _test_lobby_selection_feeds_level()
	await _test_save_persistence()
	await _test_save_corruption_recovery()
	await _test_save_migration_fallback()
	await _test_settings_persistence_and_keybinds()
	await _test_menu_screens_build()
	await _test_collection_screen()
	await _test_collection_weapon_detail()  # 【D-266】点武器格开详情页（含三项统计）
	await _test_settings_rows_refresh()
	await _test_shake_magnitude_and_levels()
	await _test_shake_does_not_accumulate()
	await _test_shake_reset_on_room_change()
	await _test_opening_intro_scene()
	await _test_lobby_room_layout()
	await _test_skin_screen()  # 【D-264】皮肤选择屏
	await _test_next_tier_preview()  # 【D-271】下一档预览（可折叠）
	await _test_meta_level_upgrade()  # 【D-265】局外货币升局外等级

# ================================================================ task-55 / task-54：大厅角色卡立绘
## 【用户裁决】立绘接入范围 = **A：登场幕 + 大厅角色卡**（登场幕见上面 `_test_opening_intro_scene`）。
## 本用例钉**大厅两张角色卡各自显示「自己那个角色」的立绘**，防三类回归：
##   ① 只有一张卡有图 / ② 两张卡都用同一张图 / ③ 有天改路径命名导致静默缺图（缺图**不建节点、不报错**，
##   所以"没图"这件事**只能靠断言**发现）。
## 【口径】路径**从节点实读**（`TextureRect.texture.resource_path`，⛔ 不读常量、不自己拼期望以外的东西）；
## 缩略矩形**读实现给的 `card_portrait_rect()`**（与 `STRETCH_KEEP_ASPECT_CENTERED` 同源，
## ⛔ 不自己另算一份 —— 否则"判据"会和实现漂）。
## ================================================================ `D-226` 大厅 = 一个大房间
## 【用户原话 2026-10-21】「大厅改为类似元气骑士 / 霓虹深渊 的一个大房间」：
## 房间五个功能区（篝火营地 / 靶场 / 武器库 / 田地 / 工坊）+ 右侧人物列表 + 点角色弹**立绘面板**。
##
## 【为什么不保留旧的角色卡断言】旧版是一排 260×150 卡片（task-55/57/58 的版式），
## 这次是**整屏改版**：卡片几何不存在了 ⇒ 旧断言（卡数 / 立绘 index==1 / 卡内文字不重叠）
## 全部失去意义。⛔ 不许假装它们还成立；改成钉新版的硬骨头：
##   ① 五个功能区标签都在（少一个 = 房间版式退化）
##   ② 房间里两个代表人物按钮 + 右栏两条人物行（数量钉死 ⇒ 防"少一个角色"）
##   ③ 点角色 ⇒ 面板出现，立绘路径按皮肤解析、尺寸 140×172、五类文案 + 选择按钮齐全
##   ④ 初始武器轮换**只在该角色能用的武器里**转，并**落盘**
func _test_lobby_room_layout() -> void:
	print("[D-226 大厅：房间 + 右侧列表 + 立绘面板]")
	var lobby := (load(App.SCREEN_LOBBY) as PackedScene).instantiate()
	add_child(lobby)
	await _wait(2)

	var texts: Array[String] = []
	_collect_label_text(lobby, texts)

	var zones := ["篝火营地", "靶场", "武器库", "田地", "工坊"]
	var missing: Array[String] = []
	for z in zones:
		if not texts.has(z):
			missing.append(z)
	_check("① 房间五个功能区标签都在（%s）" % str(zones), missing.is_empty(), str(missing))

	# 房间里的人：按钮 + `ActorArt` 贴图（贴图 = 该角色当前皮肤 idle 第一格）
	# 房间里的角色按钮是 `flat = true` 的透明按钮（只放一张 48×48 裁图）⇒ 靠 `ActorArt` 认人
	var actors := 0
	for c in lobby.get_children():
		if c.get_node_or_null("ActorArt") != null:
			actors += 1
	_check("② 房间里站着 3 个角色（透明按钮 + 立绘头像裁图）", actors == 3, "actors=%d" % actors)

	# 【`D-232`】两个角色**不能是同一张贴图**：之前都拿共用帧表 `animframes` 的第一格 ⇒ 小人一样。
	# 现在各用自己的立绘 ⇒ 底图 `resource_path` 必须不同，且都是 portrait_*.png。
	var actor_atlas: Array[String] = []
	for c in lobby.get_children():
		var art := c.get_node_or_null("ActorArt") as TextureRect
		if art == null:
			continue
		var at := art.texture as AtlasTexture
		if at != null and at.atlas != null:
			actor_atlas.append(at.atlas.resource_path)
	# 【`D-235`】三个角色：游侠 / 武士 / 法师。法师暂时借游侠的立绘（还没有法师专属美术，
	# 见 `Q34`）⇒ 只要求**前两个不同**，且三张都是 portrait_*.png；⛔ 不允许靠染色区分（`INTERFACE §29`）。
	var all_portrait := true
	for pth in actor_atlas:
		if not pth.contains("portrait_"):
			all_portrait = false
	_check("② 游侠 / 武士 用各自的立绘（路径不同；法师暂借游侠 ⇒ 不要求三者全不同）",
		actor_atlas.size() == 3 and actor_atlas[0] != actor_atlas[1] and all_portrait,
		str(actor_atlas))

	# 右栏人物行是**按钮**（文案在 `Button.text` 里，不是 Label）⇒ 按按钮数
	var rows := 0
	for c in lobby.get_children():
		var b := c as Button
		if b != null and b.text.contains("Lv.") and not b.flat:
			rows += 1
	_check("② 右侧人物列表 = 3 行（名字 + 角色局外等级）", rows == 3, str(texts))

	# 点武士 ⇒ 面板
	lobby._open_detail("samurai")
	await _wait(2)
	var por := lobby.get_node_or_null("DetailPortrait") as TextureRect
	_check("③ 点角色 ⇒ 立绘面板出现（`DetailPortrait` 存在）", por != null)
	if por != null:
		var want := Skins.portrait_path(Skins.equipped_from(App.save_data(), &"samurai"))
		_check("③ 面板立绘 = 该角色当前皮肤那张（%s）" % want,
			por.texture != null and por.texture.resource_path == want,
			"" if por.texture == null else por.texture.resource_path)
		_check("③ 面板立绘 140×172（NPC 立绘同尺寸档）",
			por.size.is_equal_approx(Vector2(140.0, 172.0)), str(por.size))

	var body := lobby.find_child("DetailText", true, false) as VBoxContainer
	var lines := 0 if body == null else body.get_child_count()
	_check("③ 面板五类文案齐（局外升级 / 皮肤 / 初始武器 / 特性 / 技能 ⇒ 至少 5 行）",
		lines >= 5, "lines=%d" % lines)
	var start_btn := lobby.get_node_or_null("Detail_选择并出发") as Button
	_check("③ 面板有「选择并出发」", start_btn != null)

	# 【`D-240`】初始武器只读：用户 2026-10-23 要求面板里"不提供初始武器选择，只说明是什么"
	var starter_btn := lobby.get_node_or_null("Detail_初始武器") as Button
	_check("④ 面板**不再**有「初始武器」按钮（只显示是什么）", starter_btn == null)

	# 技能描述档开关：简略 ⇄ 详细，落盘到 `SaveData.skill_detail`
	var s := App.save_data()
	var had_detail: bool = s.skill_detail
	var toggle := lobby.get_node_or_null("Detail_技能描述：简略") as Button
	_check("④ 面板有技能描述档开关（默认简略）", toggle != null)
	lobby._toggle_skill_detail()
	await _wait(2)
	_check("④ 点开关 ⇒ 落到详细档并**存盘**", s.skill_detail and s.skill_detail != had_detail)
	_check("④ 按钮文案随档位变（详细）",
		lobby.get_node_or_null("Detail_技能描述：详细") != null)
	lobby._toggle_skill_detail()
	await _wait(2)
	_check("④ 再点 ⇒ 回到简略档", not s.skill_detail)

	# 【`D-241`】简略档文案：游侠由用户 2026-10-23 定稿（特质 / 主动 / 被动各一句）
	s.skill_detail = false
	lobby._open_detail("ranger")
	await _wait(2)
	var rtext := ""
	var rbody := lobby.find_child("DetailText", true, false) as VBoxContainer
	if rbody != null:
		for c in rbody.get_children():
			var l2 := c as Label
			if l2 != null:
				rtext += l2.text + "
"
	_check("④ 游侠简略档：特质 = 受伤后的无敌时间翻倍",
		rtext.contains("受伤后的无敌时间翻倍"), rtext)
	_check("④ 游侠简略档：主动 = 进入专注状态、受击提前退出",
		rtext.contains("专注状态") and rtext.contains("受击"), rtext)
	_check("④ 游侠简略档：被动 = 升级更快（一档口径）",
		rtext.contains("升级更快"), rtext)
	# 【`D-241`】武士大致档同样由用户 2026-10-23 定稿 ⇒ 换个角色再验一遍三条
	lobby._open_detail("samurai")
	await _wait(2)
	var stext := ""
	var sbody := lobby.find_child("DetailText", true, false) as VBoxContainer
	if sbody != null:
		for c in sbody.get_children():
			var l3 := c as Label
			if l3 != null:
				stext += l3.text + "
"
	_check("④ 武士简略档：特性 = 只会用近战武器、伤害更高、移速更快",
		stext.contains("只会用近战武器") and stext.contains("移速更快"), stext)
	_check("④ 武士简略档：主动 = 向鼠标冲刺、受伤加速回转",
		stext.contains("向鼠标位置冲刺") and stext.contains("受伤时会加快技能回转"), stext)
	_check("④ 武士简略档：被动 = 所受伤害减少（一档口径）",
		stext.contains("所受伤害减少") and not stext.contains("反击伤害增高"), stext)
	# 【`D-243`】法师大致档（用户 2026-10-23 定稿）
	lobby._open_detail("mage")
	await _wait(2)
	var mtext := ""
	var mbody := lobby.find_child("DetailText", true, false) as VBoxContainer
	if mbody != null:
		for c2 in mbody.get_children():
			var l4 := c2 as Label
			if l4 != null:
				mtext += l4.text + "
"
	_check("④ 法师简略档：特性 = 拥有法术条、不擅近战",
		mtext.contains("拥有法术条") and mtext.contains("不善于使用近战武器"), mtext)
	_check("④ 法师简略档：主动 = 降下雷击、击杀汲取法力",
		mtext.contains("降下雷击") and mtext.contains("从击杀中汲取法力"), mtext)
	_check("④ 法师简略档：被动 = 法力强化武器、法杖加快回蓝",
		mtext.contains("使用法力强化武器") and mtext.contains("法杖加快法力恢复速度"), mtext)
	_check("④ 法师一档不应出现「加快技能回转」（那是二档）",
		not mtext.contains("加快技能回转"), mtext)
	# 【`D-262`】技能名必须显示（以前简略档只写"做什么"，玩家看不到技能叫什么）
	var name_cases: Array = [["ranger", "聚精会神"], ["samurai", "会心一击"], ["mage", "闪电"]]
	for nc in name_cases:
		s.skill_detail = false
		lobby._open_detail(String(nc[0]))
		await _wait(2)
		var nt := ""
		var nb := lobby.find_child("DetailText", true, false) as VBoxContainer
		if nb != null:
			for nc2 in nb.get_children():
				var nl := nc2 as Label
				if nl != null:
					nt += nl.text + "
"
		_check("④ 【`D-262`】%s 的技能名显示为「%s」" % [String(nc[0]), String(nc[1])],
			nt.contains(String(nc[1])), nt)
	# 【`D-261`】详细档文案很长（法师被动两档一屏放不下）⇒ 文本列包在 ScrollContainer 里可滚
	s.skill_detail = true
	lobby._open_detail("mage")
	await _wait(3)
	var sc := lobby.find_child("DetailScroll", true, false) as ScrollContainer
	_check("④ 详细档：文本列在 ScrollContainer 里（可滚动）", sc != null, "scroll=%s" % str(sc))
	# 【`D-263`】D-261 靠"法师两档并列文案超长"来验滚动；现在每档只写一份 ⇒ 文案不再超屏，
	# 所以这里**临时塞一段长文本**，验的是"滚动容器真的能滚"，不依赖具体文案长度。
	var can_scroll := false
	var bar_max := 0.0
	var view_h := 0.0
	var dbody := lobby.find_child("DetailText", true, false) as VBoxContainer
	var probe_label: Label = null
	if sc != null and dbody != null:
		probe_label = UiKit.label("滚动探针 ".repeat(20), UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
		probe_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		probe_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dbody.add_child(probe_label)
		await _wait(3)
		var bar := sc.get_v_scroll_bar()
		bar_max = bar.max_value if bar != null else 0.0
		view_h = sc.size.y
		can_scroll = bar != null and bar_max > view_h
		probe_label.queue_free()
		await _wait(2)
	_check("④ 详细档：内容比可视区高 ⇒ 纵向可滚", can_scroll,
		"max=%.1f h=%.1f" % [bar_max, view_h])
	var dtext := ""
	if dbody != null:
		for dc in dbody.get_children():
			var dl := dc as Label
			if dl != null:
				dtext += dl.text + "
"
	_check("④ 详细档里不再用「/」当分隔符（改「、」）", not dtext.contains(" / "), dtext)

	# 【`D-274`】局外升级行要带"当前等级内的经验进度"
	var had_lv_274: int = int(App.save.character_levels.get("ranger", 1))
	var had_exp_274 := int(App.save.character_exp.get("ranger", 0))
	App.save.character_levels["ranger"] = 1
	App.save.character_exp["ranger"] = 40
	lobby._open_detail("ranger")
	await _wait(2)
	var et := ""
	var eb := lobby.find_child("DetailText", true, false) as VBoxContainer
	if eb != null:
		for ec in eb.get_children():
			var el := ec as Label
			if el != null:
				et += el.text + "\n"
	_check("④ 局外升级行带角色经验进度（40/120）", et.contains("经验 40/120"), et)
	# 还原（测试态别把等级留在 1 级，后面依赖局外等级的组会读到它）
	App.save.character_levels["ranger"] = had_lv_274
	App.save.character_exp["ranger"] = had_exp_274
	_check("④ 【`D-262`】详细档也带技能名（闪电）", dtext.contains("闪电"), dtext)

	# 【`D-263`】数值只显示**当前档**（用户 2026-10-24：不该看到「耗 20、10」这种两档并列）
	var lv_before := s.character_level("mage")
	s.character_levels["mage"] = 1
	s.skill_detail = true
	lobby._open_detail("mage")
	await _wait(3)
	var t1 := ""
	var b1 := lobby.find_child("DetailText", true, false) as VBoxContainer
	if b1 != null:
		for nd in b1.get_children():
			var lb := nd as Label
			if lb != null:
				t1 += lb.text + "
"
	_check("④ 【`D-263`】一档详细档：蓝量被动只写一档数值（耗 20 点每秒）", t1.contains("耗 20 点每秒"), t1)
	_check("④ 【`D-263`】一档详细档里没有「升后」「、10」这种两档并列", not t1.contains("升后") and not t1.contains("、10"), t1)
	s.character_levels["mage"] = MetaProgress.MAX_LEVEL
	lobby._open_detail("mage")
	await _wait(3)
	var t2w := ""
	var b2 := lobby.find_child("DetailText", true, false) as VBoxContainer
	if b2 != null:
		for nd in b2.get_children():
			var lb2 := nd as Label
			if lb2 != null:
				t2w += lb2.text + "
"
	_check("④ 【`D-263`】二档详细档：数值换成升级后的（耗 10 点每秒）", t2w.contains("耗 10 点每秒"), t2w)
	s.character_levels["mage"] = lv_before
	s.skill_detail = had_detail
	App.persist_save()
	lobby.queue_free()
	await _wait(1)

## 递归收集所有 Label 文案（房间区与右栏都是直接挂在屏幕上，面板里的是 VBox 子节点）
func _collect_label_text(node: Node, out: Array[String]) -> void:
	var l := node as Label
	if l != null:
		out.append(l.text)
	for c in node.get_children():
		_collect_label_text(c, out)

func _card_text_nodes(card: Control) -> Array[Control]:
	var out: Array[Control] = []
	_collect_card_text_nodes(card, card, out)
	return out

func _collect_card_text_nodes(node: Node, card: Control, out: Array[Control]) -> void:
	for c in node.get_children():
		var ctl := c as Control
		if ctl == null:
			continue
		if ctl != card and (ctl is Label or ctl is Button):
			out.append(ctl)
		_collect_card_text_nodes(ctl, card, out)

## 把 `node` 的矩形换算到 `ancestor` 的坐标系（本工程的 UI 链只有 `Control`、**无旋转/缩放** ⇒
## 沿父链累加 `position` 即可）。
## 【为什么必须换算】文字节点嵌在 `VBoxContainer`/`HBoxContainer` 里 ⇒ 它们的 `position` 是
## **相对各自的父容器**；而 `card_portrait_rect()` 返回的是**卡片坐标系** ⇒ 不换算就变成拿
## 两套坐标系的矩形求交（会算出假结果）。
func _rect_in_ancestor(node: Control, ancestor: Control) -> Rect2:
	var pos := Vector2.ZERO
	var cur: Control = node
	while cur != null and cur != ancestor:
		pos += cur.position
		cur = cur.get_parent() as Control
	return Rect2(pos, node.size)

## 两个矩形（**同一坐标系**）的相交面积；无交 ⇒ 0
func _rect_overlap_area(a: Rect2, b: Rect2) -> float:
	var i := a.intersection(b)
	return maxf(i.size.x, 0.0) * maxf(i.size.y, 0.0)

# ================================================================ task-38：开局登场幕
## 【`Design/25 §7`】7 条可断言 + 3 条负向鉴别力。
## ⚠ 第 ⑧ 条"是否幼态化 / 是否正对屏幕微微向右方侧身"**本质不可自动判定** ⇒ 留给组长/用户看图
##（本文件⛔ **不拿自动断言充数**；实机图见 `screenshots/intro_scene_*.png`）。
func _test_opening_intro_scene() -> void:
	print("[task-38 / Design/25：开局登场幕（左半屏立绘 + 下方聊天框 + 打字机）]")
	_clear_enemies()
	# ⚠ 幕在**测试环境默认不显示**（否则会挡住所有"`_start_run()` 后立刻驱动输入"的既有用例）
	# ⇒ 本用例显式打开它（`intro_force_in_tests`），收尾再关掉。
	main.intro_force_in_tests = true
	main._start_run()
	await _wait(2)
	var intr: IntroScene = main.intro
	_check("前提：登场幕已出现（`main.intro != null` 且 `is_active()`）",
		intr != null and intr.is_active(), str(intr))
	if intr == null or not intr.is_active():
		main.intro_force_in_tests = false
		main._start_run()
		await _wait(3)
		return

	# ── ① 素材尺寸（读 Texture2D，逐值）──
	var tex := intr.portrait.texture
	_check("① 立绘尺寸 == **320×360**（实测 %dx%d）"
		% [tex.get_width() if tex != null else -1, tex.get_height() if tex != null else -1],
		tex != null and tex.get_width() == 320 and tex.get_height() == 360)
	_check("①b 立绘路径按 `character_id` 取（`portrait_%s.png`；`Design/25 §4`）"
		% App.selected_character_id,
		tex != null and String(tex.resource_path).ends_with("portrait_%s.png" % App.selected_character_id),
		String(tex.resource_path) if tex != null else "<null>")

	# ── ② 立绘**铺满整个左半边** ──
	var pr := intr.portrait_rect()
	_check("② 立绘可见矩形 == `Rect2(0,0,320,360)`（实测 %s：x==0 且 x+320==320、y==0、高==360 ⇒"
		% str(pr) + " 不越到右半边、也不在左半边内缩）",
		pr.position == Vector2(0.0, 0.0) and pr.size == Vector2(320.0, 360.0))

	# ── ③ 聊天框位置 / 尺寸 / 版式细节 ──
	var cr := intr.chatbox_rect()
	_check("③ 聊天框 == `Rect2(0,264,640,96)`（横跨整屏、底贴屏底）：实测 %s" % str(cr),
		cr == Rect2(0.0, 264.0, 640.0, 96.0))
	_check("③b 框在立绘的**下方区域**（`chat.y %.1f ≥ portrait.y %.1f`）且**底贴屏底**（`y+96 == %.1f`）"
		% [cr.position.y, pr.position.y, cr.position.y + cr.size.y],
		cr.position.y >= pr.position.y and is_equal_approx(cr.position.y + cr.size.y, 360.0))
	var nr := intr.name_line_rect()
	_check("③c 版式细节：名字行 y=**272**、正文 y=**288**、行高常量 **16**、最多 **3** 行"
		+ "（实测 名字 y=%.0f、正文 y=%.0f；⚠ `Label` 节点自身高度会被字体最小高度撑到 23，"
		% [nr.position.y, intr.body_origin().y]
		+ "所以这里断言的是**基线 y + 版式常量**，不是节点高度）",
		is_equal_approx(nr.position.y, 272.0)
		and is_equal_approx(intr.body_origin().y, 288.0)
		and is_equal_approx(IntroScene.LINE_H, 16.0) and IntroScene.MAX_LINES == 3)
	_check("③d 名字行 = `CharacterData.display_name`（实测「%s」）" % intr.name_label.text,
		intr.name_label.text == CharacterData.create(App.selected_character_id).display_name)
	_check("③e 正文来自 `StoryData.opening_line()`，且本轮仍是**占位句 + TODO(文案)**"
		+ "（`Design/25 §3`：文案定稿后**只改数据、不改 UI**）",
		intr.body_label.text == StoryData.opening_line(App.selected_character_id)
		and StoryData.is_placeholder(intr.body_label.text))

	# ── ④ 打字机（`t=0` 未全显；累计时间驱动）──
	var total := intr.total_chars()
	_check("④a 幕开始后 `t = 0`：可见字符 **%d < 总字数 %d**（打字机生效；30 字/秒 = 33 ms/字）"
		% [intr.visible_chars(), total], total > 0 and intr.visible_chars() < total)
	await _wait(15)                       # ≈ 0.25 s ⇒ 30 字/秒 ≈ 7 字
	var mid := intr.visible_chars()
	_check("④b **累计时间驱动**：+0.25 s（15 物理帧）后可见字符 **%d**（> 0 且 < %d ⇒ 按 30 字/秒推进）"
		% [mid, total], mid > 0 and mid < total)

	# ── ④c/④d 两次按键语义：先全显、再关闭 ──
	# ⚠ **必须趁"还在打字"时按第 1 次**（否则一次按键就关闭了）—— 此刻只过了 ≈0.28 s（23 字要 0.77 s）
	# ⇒ 先钉住前置，再按键（真实事件走 `TestBase._press_key()` 的完整输入管线）。
	_check("④c 前置：此刻**还没打完**（可见 %d < %d）" % [intr.visible_chars(), total],
		not intr.is_fully_shown())
	await _press_key(KEY_SPACE)
	await _wait(2)
	_check("④c **第 1 次按键 ⇒ 立即全显**（可见 %d == 总字数 %d）且**幕不关闭**"
		% [intr.visible_chars(), total],
		intr.visible_chars() == total and intr.is_active())

	# ── ⑤ 幕期间**不可操作**（按 W 0.5 s ⇒ 位置逐位不变）──
	# 顺手记下两条"幕期间"的状态：**HUD 隐藏** + **玩家物理处理被关**（"吃掉输入"的机制）
	var hud_during := main.hud.visible
	var phys_during := player.is_physics_processing()
	var p_before := player.global_position
	Input.action_press("move_up")
	await _wait(30)
	Input.action_release("move_up")
	_check("⑤ 幕期间按 W 0.5 s ⇒ 玩家位置**逐位不变**（%s → %s）"
		% [str(p_before), str(player.global_position)],
		player.global_position.is_equal_approx(p_before))
	_check("⑤c **吃掉输入的机制可断言**：幕期间玩家物理处理被关（`is_physics_processing()` = %s ⇒"
		% str(phys_during) + "轮询式 `Input.is_action_pressed` 也无效）、且**藏 HUD**（`hud.visible` = %s）"
		% str(hud_during), not phys_during and not hud_during)

	# ── ⑥ 幕期间**场上无敌人**（`_build_room()` 还没跑）──
	_check("⑥ 幕期间 `enemies_alive == 0`（第 1 房还没构建）且场上敵兵 %d 只" % _count_enemies(),
		main.enemies_alive == 0 and _count_enemies() == 0,
		"alive=%d 场上=%d" % [main.enemies_alive, _count_enemies()])

	# ── ④d 第 2 次按键 ⇒ 关闭 ──
	await _press_key(KEY_SPACE)
	await _wait(3)
	_check("④d **第 2 次按键 ⇒ 关闭**（`is_active()` = %s、覆盖层 `visible` = %s）"
		% [str(intr.is_active()), str(intr.visible)], not intr.is_active() and not intr.visible)
	_check("⑨ **关闭时把幕期间的改动都还原**：HUD 回可见（%s → %s）、玩家物理处理回开（%s → %s）"
		% [str(hud_during), str(main.hud.visible), str(phys_during),
			str(player.is_physics_processing())],
		main.hud.visible and player.is_physics_processing())

	# ── ⑥b/⑤b 关闭后才开第一波 + 玩家能动了 ──
	_check("⑥b **关闭后**才开第一波：`enemies_alive` 0 → **%d**、场上敵兵 **%d** 只"
		% [main.enemies_alive, _count_enemies()],
		main.enemies_alive > 0 and _count_enemies() > 0)
	# ⚠ 出生点是否贴墙/卡柱由随机房间决定（本工程既有惯例是 `_place_player()` 先找安全点再测移动）
	await _place_player(Vector2(300.0, 300.0))
	var p_after := player.global_position
	Input.action_press("move_up")
	await _wait(20)
	Input.action_release("move_up")
	_check("⑤b 幕关闭后再按 W ⇒ 位置**改变**（%s → %s）"
		% [str(p_after), str(player.global_position)],
		player.global_position.distance_to(p_after) > 1.0)

	# ── ⑦ 三条**负向鉴别力**（改坏 ⇒ 判据必假；改完立刻还原）──
	main._start_run()                     # `intro_force_in_tests` 仍为 true ⇒ 再要一幕
	await _wait(2)
	intr.portrait.position.x = 384.0      # ⑦a 立绘挪到右半边
	_check("⑦a **负向（鉴别力）**：把立绘放到右半边（x=384）⇒ ② 的判据为假（实测 %s）"
		% str(intr.portrait_rect()), not (intr.portrait_rect().position == Vector2.ZERO))
	intr.portrait.position.x = 0.0
	intr.chatbox.position.y = 0.0         # ⑦b 聊天框移到上方
	_check("⑦b **负向**：把聊天框移到 `y = 0`（上方）⇒ ③ 的判据为假（实测 %s）"
		% str(intr.chatbox_rect()), intr.chatbox_rect() != Rect2(0.0, 264.0, 640.0, 96.0))
	intr.chatbox.position.y = 264.0
	intr.typewriter_enabled = false       # ⑦c 打字机改成"一次全显"
	intr.show_for(CharacterData.create(App.selected_character_id))
	_check("⑦c **负向**：把打字机改成「一次全显」⇒ ④a 的判据为假（`t=0` 可见 %d == 总字数 %d）"
		% [intr.visible_chars(), intr.total_chars()],
		intr.visible_chars() == intr.total_chars() and intr.total_chars() > 0)
	intr.typewriter_enabled = true

	# ── ⑧ ⭐ **闸门的两分支都必须钉住**（组长点名：只测"测试不弹"= 用一个接缝把**产品行为
	# 移出测试覆盖** ⇒ "生产悄悄不弹而测试全绿"这种假绿永远抓不到，`D-95` 家族）──
	# ⚠ 这一段**全程同步、无 `await`**：`App.test_mode = false` 的窗口要尽可能短
	#（`app.gd::goto()` 会看它决定"真切场景 / 只记录"，窗口里跑帧有风险）。
	intr.close()
	await _wait(2)
	var saved_test_mode := App.test_mode
	var saved_force := main.intro_force_in_tests
	main.intro_force_in_tests = false          # 只看闸门本身，不看测试接缝
	App.test_mode = true                       # 分支 A：测试模式
	var gate_in_test := main.should_show_intro()
	App.test_mode = false                      # 分支 B：**生产模式**
	var gate_in_prod := main.should_show_intro()
	main.intro_enabled = false                 # 负向：等价于"产品侧永不弹"
	var gate_broken_prod := main.should_show_intro()
	main.intro_enabled = true
	App.test_mode = saved_test_mode            # ← 立刻还原（下面用测试接缝驱动行为）
	_check("⑧ ⭐ **闸门两分支**：测试模式（`App.test_mode = true`）⇒ `should_show_intro()` = **%s**（不弹）；"
		% str(gate_in_test)
		+ "**非测试模式（生产）⇒ %s（弹）** —— 后者才是这条闸门存在的全部价值" % str(gate_in_prod),
		not gate_in_test and gate_in_prod)
	_check("⑧ 负向（鉴别力）：把生产分支改成「**永不弹**」（`intro_enabled = false`）⇒ 生产判据变假（%s）"
		% str(gate_broken_prod) + " ⇒ 上面那条两分支断言**必红**（不是恒绿）",
		not gate_broken_prod)
	# ⑧b/⑧c **行为**（组长点名：用 `intro_force_in_tests = true` 验"幕真的出现 + 关闭后开第一波"）
	main.intro_force_in_tests = true
	main._start_run()
	await _wait(3)
	_check("⑧b **行为**：`intro_force_in_tests = true` + `_start_run()` ⇒ 幕**真的出现**"
		+ "（`intro != null` 且 `is_active()`）", main.intro != null and main.intro.is_active())
	main.intro.close()
	await _wait(3)
	_check("⑧c **行为**：关幕后**第一波才开始**（`enemies_alive` = **%d**、场上 %d 只）"
		% [main.enemies_alive, _count_enemies()],
		main.enemies_alive > 0 and _count_enemies() > 0)
	main.intro_force_in_tests = saved_force

	# ── 收尾：关幕 + 关掉测试开关 + 一次正常开局（不留脏状态给后面的用例）──
	intr.close()
	await _wait(2)
	main.intro_force_in_tests = false
	main._start_run()
	await _wait(4)
	_check("收尾：开关回默认（`intro_enabled` = true、`intro_force_in_tests` = false）且幕已关闭",
		main.intro_enabled and not main.intro_force_in_tests and not intr.is_active())

## 场上 `EnemyBase` 的数量
## ⚠ **不要**在这里再定义 `_press_key()`：`TestBase` 已经有一个**异步**版本
##（`keycode` + `physical_keycode` 都设，且 between press/release `await` 一帧）——
## 覆盖它会让"按下/抬起挤在同一帧"，测出来的按键语义不可信。
func _count_enemies() -> int:
	var n := 0
	for c in entities.get_children():
		if c is EnemyBase:
			n += 1
	return n

func _test_enemy_ranged_keeps_distance() -> void:
	print("[远程怪保持距离并开火]")
	_clear_enemies()
	await _place_player(Vector2(200.0, 300.0))

	var enemy := _spawn_enemy(RANGED_SCENE, Vector2(300.0, 300.0))
	enemy.require_line_of_sight = false
	var hp0 := player.health.current_health
	await _wait(90)      # 前摇 0.45s + 连发

	var dist := enemy.global_position.distance_to(player.global_position)
	_check("远程怪不会贴脸（保持在最小距离外）", dist > 40.0, "距离=%.0f" % dist)
	_check("远程怪会向玩家开火并造成伤害",
		player.health.current_health < hp0,
		"玩家 HP %d -> %d" % [hp0, player.health.current_health])

	enemy.queue_free()
	await _wait(3)

# ================================================================ 房间流程

func _test_room_clear_opens_doors() -> void:
	print("[清空房间 -> 开门]")
	main.run_seed = TEST_SEED
	main._start_run()
	await _wait(5)

	var enemies: Array = []
	for child in entities.get_children():
		if child is EnemyBase:
			enemies.append(child)
	_check("房间生成了敌人", enemies.size() > 0, "数量=%d" % enemies.size())
	_check("战斗期间门是关的", not main._doors_open)

	# 【`D-168`】只留右墙 ⇒ 门的数量 = 该房的分支数（房 0 = 单链 = 1 扇门）
	var blockers_before := main._blockers.size()
	_check("本房右墙有门洞且都有挡板（房 0 单链 ⇒ 1 扇）", blockers_before == 1,
		"挡板数=%d" % blockers_before)

	# ⚠【task-6 迁移】现在是**多波**：只清掉"场上这一波"**不会**开门（`enemies_alive` 是整房剩余）。
	# 【`D-168`】房 0 只有 1 波 ⇒ 换到 3 波的房 2 来测"还有后备波时门不开"。
	main.room_index = 2
	main._build_room()
	await _wait(6)
	enemies = []
	for child in entities.get_children():
		if child is EnemyBase:
			enemies.append(child)
	for e in enemies:
		(e as EnemyBase).health.take_damage(999, Vector2.ZERO, false)
	await _wait(6)
	_check("⚠[task-6] **只清掉第 1 波 ⇒ 门仍然关着**（`enemies_alive` = 整房剩余 > 0；"
		+ "这正是\"改成当前波剩余\"会踩的坑）",
		not main._doors_open and main.enemies_alive > 0,
		"alive=%d doors=%s" % [main.enemies_alive, str(main._doors_open)])
	# 把后续各波也清掉（等波间隔把下一波放出来，再全部清掉，直到整房归零）
	for round_i in 12:
		if main.enemies_alive <= 0:
			break
		await _wait(40)                       # 跨过 WAVE_GAP，让下一波出来
		for child in entities.get_children():
			if child is EnemyBase and not (child as EnemyBase).is_queued_for_deletion():
				(child as EnemyBase).health.take_damage(999, Vector2.ZERO, false)
		await _wait(6)
	await _wait(6)

	_check("敌人清空后门打开", main._doors_open and main.enemies_alive == 0,
		"alive=%d doors=%s" % [main.enemies_alive, str(main._doors_open)])

## 死亡 → 结算。Record D8 场景流的最后一环。
##
## 【测试环境里不真的切场景】`App.test_mode` 开启后 `goto()` 只记录路径 ——
## 因为测试场景本身就是 `current_scene`，真的 `change_scene_to_file` 会把测试脚本
## 连同它的协程一起释放，表现为**测试卡死、不打印 RESULT、不退进程**（踩过一次）。
## 所以这里断言"去了哪一屏" + "存档有没有结算"，反而比真切场景更能定位问题。

func _test_camera_follows_and_clamps_at_walls() -> void:
	print("[C32 相机：跟随 + 贴边夹紧（普通房间 + 开发者大房间）]")
	_clear_enemies()
	var camera: Camera2D = main.camera
	var mid := Vector2(main.ARENA_W, main.ARENA_H) * 0.5

	# 四角在**墙体内**，物理会把角色推出来（推出来就测不到极限位了）⇒ 本用例临时
	# 关掉玩家碰撞：测的是**镜头**，不是碰撞。测完恢复。
	var layer := player.collision_layer
	var mask := player.collision_mask
	player.collision_layer = 0
	player.collision_mask = 0

	# ── ① 普通房间 ──
	await _check_camera_room_corners("普通房间")
	_check("C32 普通房间：limit 与 arena_size 一致（864×544）",
		camera.limit_right == int(main.arena_size.x)
		and camera.limit_bottom == int(main.arena_size.y),
		"limit=%d,%d arena=%s" % [camera.limit_right, camera.limit_bottom, str(main.arena_size)])

	# ── ② 开发者大房间：1600×1088，同样必须贴边夹紧 ──
	main.enter_dev_mode()
	await _wait(5)
	_check("C32 大房间：limit 跟着 arena_size 换到 1600×1088",
		camera.limit_right == int(main.arena_size.x)
		and camera.limit_bottom == int(main.arena_size.y),
		"limit=%d,%d arena=%s" % [camera.limit_right, camera.limit_bottom, str(main.arena_size)])
	await _check_camera_room_corners("开发者大房间")
	main.exit_dev_mode()
	await _wait(5)
	_check("C32 退出大房间：limit 回到普通房间",
		camera.limit_right == int(main.ARENA_W) and camera.limit_bottom == int(main.ARENA_H),
		"limit=%d,%d" % [camera.limit_right, camera.limit_bottom])

	# 收尾：恢复碰撞与居中，免得影响后面的用例
	player.collision_layer = layer
	player.collision_mask = mask
	main._start_run()
	await _wait(4)
	player.global_position = mid
	player.velocity = Vector2.ZERO
	main._reset_shake()
	await _wait_process(4)

## 对**当前**房间（房间边界 = `camera.limit_*`）断言：中部跟随 + 四角贴边夹紧 + 视野不越界。
## 房间尺寸取自 limit 本身，所以普通房间与开发者大房间共用同一套断言。

func _test_character_traits_are_shown() -> void:
	print("[Record D9：角色特质必须显示在角色选择界面]")

	var ranger := CharacterData.create("ranger")
	var samurai := CharacterData.create("samurai")

	var r_lines := ranger.trait_lines()
	var s_lines := samurai.trait_lines()

	_check("游侠有特质文案", r_lines.size() > 0, "0 条")
	_check("武士的特质包含限制", s_lines.any(func(t: String) -> bool: return t.begins_with("限制：")),
		str(s_lines))
	_check("武士的特质包含消弹幕补偿",
		s_lines.any(func(t: String) -> bool: return t.contains("削掉子弹")), str(s_lines))
	_check("武士的特质包含近战伤害补偿",
		s_lines.any(func(t: String) -> bool: return t.contains("近战伤害")), str(s_lines))

	# 文案必须**从数据推导**：改了字段，文案要跟着变
	var custom := CharacterData.create("ranger")
	custom.allowed_weapon_types = ["gun"]
	custom.melee_damage_multiplier = 2.0
	var c_lines := custom.trait_lines()
	_check("改字段后文案跟着变（不是写死的）",
		c_lines.any(func(t: String) -> bool: return t.begins_with("限制：")) and
		c_lines.any(func(t: String) -> bool: return t.contains("×2.0")),
		str(c_lines))


func _test_accuracy_bonus_when_aim_assist_off() -> void:
	print("[Record E39：关闭自动瞄准 -> 武器精准度 +30%]")
	var w := WeaponLibrary.create("smg")     # 冲锋枪散布大，差异明显

	App.settings = SettingsData.create_default()
	App.settings.auto_aim_enabled = true
	var assist_spread := player.weapons._effective_spread(w)

	App.settings.auto_aim_enabled = false
	var manual_spread := player.weapons._effective_spread(w)

	_check("关闭辅助后散布变小", manual_spread < assist_spread,
		"开=%.2f 关=%.2f" % [assist_spread, manual_spread])
	_check("精准度倍率正好是 1.3（+30%）",
		is_equal_approx(App.settings.accuracy_multiplier(), 1.3),
		"倍率=%.2f" % App.settings.accuracy_multiplier())
	_check("散布比例与倍率一致",
		is_equal_approx(assist_spread / manual_spread, 1.3),
		"比值=%.3f" % (assist_spread / manual_spread))

	App.settings = SettingsData.create_default()


func _test_lobby_selection_feeds_level() -> void:
	print("[场景流：大厅选的角色会带进关卡]")
	var original := App.selected_character_id

	for id in ["ranger", "samurai"]:
		App.selected_character_id = id
		var c := main.character_from_lobby()
		_check("选 %s 后关卡拿到的是 %s" % [id, id], c.id == id, "实际=%s" % c.id)

	App.selected_character_id = original


func _test_save_persistence() -> void:
	print("[存档：写入 / 读回 / 原子替换]")

	var s := SaveData.create_default()
	s.premium_currency = 777
	s.account_level = 5
	s.account_exp = 33
	s.unlocked_characters = ["ranger"]
	_check("写入存档成功", s.persist(), "persist() 返回 false")

	# 原子写入的中间文件不能留下残渣
	_check("没有残留临时档", not FileAccess.file_exists(SaveData.path + SaveIO.TMP_SUFFIX),
		"存在 .tmp 残留")

	var loaded := SaveData.load_or_create()
	_check("读回高级货币", loaded.premium_currency == 777, "=%d" % loaded.premium_currency)
	_check("读回账号等级", loaded.account_level == 5, "=%d" % loaded.account_level)
	_check("读回解锁列表", loaded.unlocked_characters == ["ranger"],
		"=%s" % str(loaded.unlocked_characters))
	_check("当前版本的档不会被迁移改动", loaded.version == SaveData.CURRENT_VERSION,
		"version=%d" % loaded.version)


func _test_save_corruption_recovery() -> void:
	print("[存档：损坏兜底（Record 08-001 要求绝不能崩）]")

	# 写一个语法上就不是 .tres 的文件
	var f := FileAccess.open(SaveData.path, FileAccess.WRITE)
	_check("能写入损坏内容", f != null)
	if f != null:
		f.store_string("这不是一个合法的资源文件 {{{")
		f.close()

	var recovered := SaveData.load_or_create()
	_check("损坏档被兜底重建（没有崩）", recovered != null, "返回 null")
	if recovered != null:
		_check("重建后是干净的新档", recovered.account_level == 1 and recovered.premium_currency == 0,
			"level=%d currency=%d" % [recovered.account_level, recovered.premium_currency])

	var found := false
	for name in DirAccess.get_files_at("user://"):
		if String(name).begins_with(SaveData.path.get_file() + ".corrupt-"):
			found = true
			break
	_check("坏档被备份保留（便于事后排查）", found, "没找到 .corrupt- 备份")


func _test_save_migration_fallback() -> void:
	print("[存档：未知旧版本走兜底而不是崩]")
	# 直接写一个 version=0 的档。没有任何迁移函数能处理它，
	# 按 08-001 的"绝不能直接崩"要求，应当重建新档。
	var s := SaveData.create_default()
	s.account_level = 9
	s.premium_currency = 500
	s.version = 0
	ResourceSaver.save(s, SaveData.path)

	var loaded := SaveData.load_or_create()
	_check("未知旧版本被重建，没有崩", loaded != null and loaded.account_level == 1,
		"account_level=%s" % (str(loaded.account_level) if loaded != null else "null"))


func _test_settings_persistence_and_keybinds() -> void:
	print("[设置：持久化 + 键位覆盖真的生效]")

	var s := SettingsData.create_default()
	s.auto_aim_enabled = false
	s.auto_aim_strength = 0.42
	# 把"位移"改到 J（物理键码 74）
	s.keybinds = {"dash": 74}
	_check("写入设置成功", s.persist())
	s.apply_all()

	var code := 0
	for ev in InputMap.action_get_events(&"dash"):
		if ev is InputEventKey:
			code = (ev as InputEventKey).physical_keycode
			break
	_check("键位覆盖真的写进了 InputMap", code == 74, "实际键码=%d" % code)

	var loaded := SettingsData.load_or_create()
	_check("读回自动瞄准开关", loaded.auto_aim_enabled == false, "=%s" % str(loaded.auto_aim_enabled))
	_check("读回吸附强度", is_equal_approx(loaded.auto_aim_strength, 0.42),
		"=%f" % loaded.auto_aim_strength)

	# 【C19 三档验收②：改档后重启仍是所选档】BOARD「C19 三档验收」② 原先没有用例 ——
	# 迁移用例只证明"旧档能迁进来"，不证明"新档位能存出去再读回来"。
	# 【为什么取 0（关）而不是最高档】`screen_shake_level` 的默认值 `DEFAULT_SHAKE_LEVEL`
	#（`K1 ③` 起 = **2 标准**）：一旦 round-trip 掉了这个字段，Godot 会退回默认值 ——
	# 玩家"关掉震动"会**静默失效**，而 2 是最容易被误当成"本来就是默认"的值。
	# 0 是最危险的那个值（关掉→又抖起来），先钉它。⚠ 默认值另有一条专门断言（见 K1 用例）。
	s.screen_shake_level = 0
	_check("C19② 写入设置成功（带档位）", s.persist())
	loaded = SettingsData.load_or_create()
	_check("C19② 屏幕震动档位持久化：改档后重启仍是所选档",
		loaded.screen_shake_level == 0, "level=%d" % loaded.screen_shake_level)

	# 绑定显示必须**认得鼠标键**：默认的 fire 绑的就是鼠标左键，
	# 只认键盘事件会把它显示成"未绑定"（曾经就是这样，误导玩家）。
	var fire_binding := loaded.binding_for(&"fire")
	_check("能读出鼠标绑定（不是 0）", fire_binding != 0, "binding=%d" % fire_binding)
	_check("鼠标绑定显示为鼠标左键", SettingsData.binding_text(fire_binding) == "鼠标左键",
		"显示为「%s」" % SettingsData.binding_text(fire_binding))
	_check("键盘绑定显示为按键名", SettingsData.binding_text(74) == OS.get_keycode_string(74),
		"显示为「%s」" % SettingsData.binding_text(74))

	# 恢复默认：键位必须回到 project.godot 的原绑定，而不是被清空
	var fresh := SettingsData.create_default()
	fresh.apply_all()
	code = 0
	for ev in InputMap.action_get_events(&"dash"):
		if ev is InputEventKey:
			code = (ev as InputEventKey).physical_keycode
			break
	_check("恢复默认后位移键回到默认绑定（32=空格）", code == 32, "实际键码=%d" % code)

	# 收尾：把设置还原成默认，免得影响后面的测试
	App.settings = SettingsData.create_default()
	App.settings.apply_all()


func _test_menu_screens_build() -> void:
	print("[菜单界面：四屏都能构建（无报错、有内容）]")
	var paths := [
		App.SCREEN_MAIN_MENU, App.SCREEN_LOBBY,
		App.SCREEN_SETTINGS, App.SCREEN_SETTLEMENT,
		App.SCREEN_COLLECTION, App.SCREEN_GACHA, App.SCREEN_SKINS,
	]
	for path in paths:
		var scene := load(path) as PackedScene
		_check("能加载 %s" % path.get_file(), scene != null, "load 返回 null")
		if scene == null:
			continue
		var inst := scene.instantiate()
		add_child(inst)
		await _wait(2)
		_check("%s 构建出了内容" % path.get_file(), inst.get_child_count() > 0,
			"子节点数=%d" % inst.get_child_count())
		# 界面里必须至少有一个能聚焦的按钮，否则纯键盘玩家走不下去
		_check("%s 有可聚焦控件" % path.get_file(), _has_focusable(inst), "找不到 focus_mode=ALL 的控件")
		remove_child(inst)
		inst.queue_free()
		await _wait(1)


func _test_settings_rows_refresh() -> void:
	print("[A1 设置开关 / 档位点击后刷新显示]")
	App.settings = SettingsData.create_default()
	var screen := (load(App.SCREEN_SETTINGS) as PackedScene).instantiate() as MenuScreen
	add_child(screen)
	await _wait(2)

	App.settings.auto_aim_enabled = true
	App.settings.screen_shake_level = 1
	screen.rebuild()                    # 从已知状态开始（顺带验证重建路径）
	await _wait(2)

	# ── 开关行 ──
	var toggle := _setting_control(screen, "自动瞄准辅助") as Button
	_check("A1 前提：找得到「自动瞄准辅助」的开关控件", toggle != null)
	if toggle != null:
		var text0 := toggle.text
		var value0 := App.settings.auto_aim_enabled
		toggle.pressed.emit()
		await _wait(2)
		_check("A1 开关：数据被翻了（开 → 关）",
			App.settings.auto_aim_enabled != value0, "仍是 %s" % str(value0))
		_check("A1 开关：**控件文字也跟着变了**（只测数据会漏掉这个 bug）",
			toggle.text != text0, "文字仍是「%s」" % text0)
		_check("A1 开关：文字与数据一致",
			toggle.text == ("开" if App.settings.auto_aim_enabled else "关"),
			"文字=%s 数据=%s" % [toggle.text, str(App.settings.auto_aim_enabled)])
		toggle.pressed.emit()
		await _wait(2)
		_check("A1 开关：再点一下回得去（关 → 开）",
			toggle.text == "开" and App.settings.auto_aim_enabled, "文字=%s" % toggle.text)

	# ── 档位行（三档循环：关 → 弱 → 标准 → 关）──
	App.settings.screen_shake_level = 2          # 先直接跳到最后一档「标准」
	screen.rebuild()
	await _wait(2)
	var cycle := _setting_control(screen, "屏幕震动") as Button
	_check("A1 前提：找得到「屏幕震动」的档位控件", cycle != null)
	if cycle != null:
		_check("A1 档位：初始显示 = 标准", cycle.text == "标准", "文字=%s" % cycle.text)
		cycle.pressed.emit()
		await _wait(2)
		_check("A1 档位：标准 → 关（末档回卷）",
			App.settings.screen_shake_level == 0 and cycle.text == "关",
			"数据=%d 文字=%s" % [App.settings.screen_shake_level, cycle.text])
		cycle.pressed.emit()
		await _wait(2)
		_check("A1 档位：关 → 弱",
			App.settings.screen_shake_level == 1 and cycle.text == "弱",
			"数据=%d 文字=%s" % [App.settings.screen_shake_level, cycle.text])
		cycle.pressed.emit()
		await _wait(2)
		_check("A1 档位：弱 → 标准（一轮走完，文字全程跟着数据）",
			App.settings.screen_shake_level == 2 and cycle.text == "标准",
			"数据=%d 文字=%s" % [App.settings.screen_shake_level, cycle.text])

	# ── 两个页签都能复现修复：切到键位页再切回来 ──
	var tabs := _button_texts(screen)
	_check("A1 前提：设置界面有「常规 / 键位」两个页签",
		tabs.has("常规") and tabs.has("键位"), str(tabs))
	_press_button(screen, "键位")
	await _wait(2)
	_press_button(screen, "常规")
	await _wait(2)
	var cycle2 := _setting_control(screen, "屏幕震动") as Button
	_check("A1 切页签来回后：档位文字仍与数据一致（重建路径也正确）",
		cycle2 != null and cycle2.text == String(SettingsData.SHAKE_LEVEL_LABELS[App.settings.screen_shake_level]),
		"文字=%s" % (cycle2.text if cycle2 != null else "找不到控件"))

	# 收尾：恢复默认设置，免得影响后面的用例
	App.settings = SettingsData.create_default()
	App.apply_settings()
	remove_child(screen)
	screen.queue_free()
	await _wait(2)

# ================================================================ C19 镜头震动
## 验收 ①②③④：幅度预算 + 三档倍率。
##
## 【为什么用公式算而不是只靠采样】`camera.offset` 每帧取随机数，
## 采 20 次不一定撞到最大值 —— 那样的测试"有时过有时挂"。
## 所以主判据用**与 game.gd 同源的公式**算峰值（确定性），
## 采样只用来验证"offset 真的按档位在变"这个集成事实。

func _test_shake_magnitude_and_levels() -> void:
	print("[C19：震动幅度与三档倍率]")
	var saved_level := App.settings.screen_shake_level

	# ── ③ 三档幅度的比例必须是 0 : 0.5 : 1.0 ──
	var trauma := 0.8                       # 取霰弹枪档，信号明显
	var peaks: Array[float] = []
	for level in [0, 1, 2]:
		App.settings.screen_shake_level = level
		peaks.append(_shake_peak(trauma))

	_check("③ 关档峰值恒为 0", is_zero_approx(peaks[0]), "%.3f px" % peaks[0])
	_check("③ 弱 : 标准 = 0.5 : 1.0",
		is_equal_approx(peaks[1] / maxf(peaks[2], 0.0001), 0.5),
		"弱 %.3f / 标准 %.3f" % [peaks[1], peaks[2]])

	# ── ①② 幅度预算（标准档 = 最坏情况）──
	App.settings.screen_shake_level = 2
	var pistol := WeaponLibrary.create("pistol")
	var smg := WeaponLibrary.create("smg")
	var shotgun := WeaponLibrary.create("shotgun")
	var katana := WeaponLibrary.create("katana")

	var p_peak := _shake_peak(pistol.shake)
	var m_peak := _shake_peak(smg.shake)
	var s_peak := _shake_peak(shotgun.shake)
	var k_peak := _shake_peak(katana.shake)

	_check("① 手枪单轴峰值 ≤ 3px", p_peak <= 3.0, "%.2f px" % p_peak)
	_check("② 霰弹枪单轴峰值 ≤ 8px", s_peak <= 8.0, "%.2f px" % s_peak)
	_check("霰弹枪是全库最强震动（数值有区分度）", s_peak > p_peak and s_peak > m_peak,
		"手枪 %.2f / 冲锋 %.2f / 霰弹 %.2f" % [p_peak, m_peak, s_peak])
	_check("武士刀显式设了 shake，不再吃 WeaponData 的默认值", katana.shake < 0.5,
		"katana.shake=%.2f" % katana.shake)
	_check("近战震动比手枪更轻（贴脸高频挥砍不能晃）", k_peak < p_peak,
		"刀 %.2f / 手枪 %.2f" % [k_peak, p_peak])

	# ── 实机采样：offset 真的按档位变，关档恒为 0（验收④）──
	var off := await _sample_shake_peak(smg.shake, 0)
	var weak := await _sample_shake_peak(smg.shake, 1)
	var std := await _sample_shake_peak(smg.shake, 2)
	_check("④ 关档时相机 offset 恒为 0，完全静止", is_zero_approx(off), "%.4f px" % off)
	_check("④ 标准档抖得比弱档大（档位真的生效）", std > weak, "标准 %.3f / 弱 %.3f" % [std, weak])

	App.settings.screen_shake_level = saved_level
	main._reset_shake()

## 由 trauma 反推**单轴峰值像素**。与 `game.gd::_update_camera` 的公式同源 ——
## 那里是 `rand(-1..1) * _shake² * SHAKE_PIXELS * scale`，单轴最大即系数本身。

func _test_shake_does_not_accumulate() -> void:
	print("[C19 Bug1：连射震动不叠加]")
	var saved := App.settings.screen_shake_level
	App.settings.screen_shake_level = 2

	var smg := WeaponLibrary.create("smg")
	main._reset_shake()

	var early := 0.0
	var late := 0.0
	for i in 300:                            # 300 帧 = 5 秒
		main._on_player_fired(smg.shake)
		await _wait_process(1)
		if i < 30:
			early = maxf(early, main._shake)
		if i >= 270:
			late = maxf(late, main._shake)

	_check("⑤ 连射 5 秒后 trauma 恒定在武器强度（不累加）",
		late <= smg.shake + 0.001, "末段 %.3f vs 武器值 %.3f" % [late, smg.shake])
	_check("⑤ 前段与末段一致（不是随时间爬升）",
		absf(late - early) < 0.02, "前段 %.3f / 末段 %.3f" % [early, late])

	App.settings.screen_shake_level = saved
	main._reset_shake()

## 验收⑥：换房必须复位震动、清 offset、相机直接落位（Bug 2）。

func _test_shake_reset_on_room_change() -> void:
	print("[C19 Bug2：换房复位震动 + 相机落位]")
	var saved := App.settings.screen_shake_level
	App.settings.screen_shake_level = 2

	# 先制造明显的残留震动
	main._on_player_fired(GameController.SHAKE_CAP)
	await _wait_process(2)
	_check("前提成立：换房前确实在抖",
		main._shake > 0.1 and main.camera.offset != Vector2.ZERO,
		"shake=%.3f offset=%s" % [main._shake, str(main.camera.offset)])

	main._next_room()
	await _wait_process(1)

	_check("⑥ 换房后 trauma 归零", is_zero_approx(main._shake), "%.4f" % main._shake)
	_check("⑥ 换房后 1 帧内 camera.offset 归零", main.camera.offset == Vector2.ZERO,
		str(main.camera.offset))
	_check("⑥ 相机直接落在玩家身上（不是滑过去）",
		main.camera.global_position.distance_to(main.player.global_position) < 1.0,
		"相机 %s / 玩家 %s" % [str(main.camera.global_position), str(main.player.global_position)])

	# 收尾：把这局复位，免得后面的用例继承了刚换过的房间
	main._start_run()
	await _wait(3)
	App.settings.screen_shake_level = saved

## 验收④：v1 设置档（布尔 screen_shake）必须正确迁移到三档。
##
## 【这条测试的真正价值】它证明"保留 `screen_shake` 字段"这个方案是**有效的** ——
## 如果那个字段被删掉，Godot 加载旧档时按名字赋值会失败，
## 迁移函数只能拿到默认 `true`，于是"玩家关过震动"这件事**静默丢失**。


## ============================================================================
## 【`Design/02` 02-009】收藏室：入口在大厅里挂了很久，2026-10-18 才做成真界面
## ============================================================================
## 断言的取舍：这一屏**只读**（不改存档、不扣钱），所以测的是
##   ① 能构建 + 有可聚焦控件（纯键盘可达）；
##   ② 图鉴的**条数对得上数据**（13 把武器 / 5 主题）；
##   ③ **每张图都真的存在**（素材缺一张就红 —— `D-192` 全 45 张图落地后才有这条）；
##   ④ Esc/返回按钮回大厅（`App.test_mode` 下只记录 `last_goto`）。
func _test_collection_screen() -> void:
	print("[收藏室：只读图鉴（武器 13 + 套装 5 主题 × 9 部位）]")
	var scene := load(App.SCREEN_COLLECTION) as PackedScene
	_check("收藏室场景能加载", scene != null)
	if scene == null:
		return
	var screen := scene.instantiate()
	add_child(screen)
	await _wait(2)

	_check("收藏室构建出了内容", screen.get_child_count() > 0,
		"子节点数=%d" % screen.get_child_count())
	_check("收藏室有可聚焦控件（纯键盘能返回）", _has_focusable(screen))

	var ids := WeaponLibrary.all_ids()
	_check("武器图鉴条数 = WeaponLibrary.all_ids().size()（%d）" % ids.size(),
		screen.weapon_cell_count() == ids.size())
	_check("武器图鉴至少 10 把（防「数据被清空」）", ids.size() >= 10,
		"实际 %d" % ids.size())
	_check("套装图鉴 5 个主题", screen.set_row_count() == 5)

	# 【`D-288`】页内三行文字互不重叠：收藏室标题 / 武器图鉴小标题 / 第一批武器格
	var t_title: Label = null
	var t_head: Label = null
	for c in screen.get_children():
		var lb := c as Label
		if lb == null:
			continue
		if lb.text == "收藏室":
			t_title = lb
		elif lb.text.begins_with("武器图鉴"):
			t_head = lb
	_check("④ 页内「收藏室」标题存在", t_title != null)
	_check("④ 页内「武器图鉴」小标题存在", t_head != null)
	if t_title != null and t_head != null:
		var title_bottom: float = t_title.position.y + t_title.size.y
		var head_bottom: float = t_head.position.y + t_head.size.y
		_check("④ 收藏室标题不与「武器图鉴」重叠（被压住的 bug 回归）",
			title_bottom <= t_head.position.y + 0.5,
			"title底=%.1f head顶=%.1f" % [title_bottom, t_head.position.y])
		_check("④ 「武器图鉴」不与第一批武器格重叠（D-288 修的就是这条）",
			head_bottom <= CollectionScreen.WEAPON_ORIGIN.y + 0.5,
			"head底=%.1f 首格=%.1f" % [head_bottom, CollectionScreen.WEAPON_ORIGIN.y])

	# 每个主题的 9 张图都必须能取到（`EquipmentData.armor_icon_for`）
	var themes := ["set_bard", "set_ninja", "set_goblin", "set_forged", ""]
	for set_id in themes:
		var label: String = set_id if set_id != "" else "（散件 plain）"
		_check("主题 %s 的 9 张部位图齐全" % label, screen.missing_icons(String(set_id)) == 0,
			"缺 %d 张" % screen.missing_icons(String(set_id)))

	# 武器图标：13 把里每把都得有图（`WeaponPickup.icon_for` 与 HUD 主圆同一个函数）
	var no_icon := 0
	for id in ids:
		if WeaponPickup.icon_for(String(id)) == null:
			no_icon += 1
	_check("13 把武器图标齐全", no_icon == 0, "缺 %d 张" % no_icon)

	# 返回大厅：测试模式下 `App.test_mode` 只记录目标路径
	# ⚠ **必须存/还原**：整个测试套件本身就跑在 `test_mode = true` 下，
	# 这里若无脑置 false 会污染后面所有用例（踩过一次：收尾断言 intro 开关红了）。
	var prev_test_mode := App.test_mode
	App.test_mode = true
	App.last_goto = ""
	screen._on_back()
	_check("收藏室 Esc/返回 ⇒ 回大厅", App.last_goto == App.SCREEN_LOBBY,
		"last_goto=%s" % App.last_goto)
	App.test_mode = prev_test_mode

	remove_child(screen)
	screen.queue_free()
	await _wait(1)

# ================================================================ 【`D-266`】收藏室武器详情
## 用户 2026-10-24：「改为不直接显示武器数值，点击可以打开当前武器装备的详细页面，
## 武器除了数值还会额外显示你的获取次数，持有通关次数，使用武器击杀次数」。
## 本用例钉四件事：① 网格里只剩图标+名字（不再挤数值、一屏放得下）；
## ② 每格都有 `WeaponCell_<id>` 透明按钮（点击入口）；③ 点开详情 ⇒ 既有属性行也有三项统计，
## 且统计数字**读存档**（不自己编）；④ 详情开着时 `_on_back()` 先关详情、第二次才回大厅。
func _test_collection_weapon_detail() -> void:
	print("[D-266 收藏室武器详情页]")
	var s := App.save_data()
	var had_stats: Dictionary = s.weapon_stats.duplicate(true)

	var scene := load(App.SCREEN_COLLECTION) as PackedScene
	_check("① 收藏室场景能加载", scene != null)
	if scene == null:
		return
	var screen := scene.instantiate()
	add_child(screen)
	await _wait(2)

	var ids := WeaponLibrary.all_ids()
	var cells := screen.find_children("WeaponCell_*", "Button", true, false)
	_check("① 每把武器一格可点（WeaponCell_* 按钮数 = %d）" % ids.size(),
		cells.size() == ids.size(), "按钮数=%d" % cells.size())

	# 网格里不许再出现数值文案（"伤害" 只允许出现在详情页）
	var grid_has_number := false
	for node in screen.find_children("*", "Label", true, false):
		var l := node as Label
		if l != null and l.text.contains("伤害"):
			grid_has_number = true
	_check("① 网格里不再直接显示武器数值（无「伤害」文案）", not grid_has_number)

	# ② 点开弓的详情
	s.weapon_stats["bow"] = {"acquired": 7, "clears": 3, "kills": 42}
	var bow_cell := screen.find_child("WeaponCell_bow", true, false) as Button
	_check("② 弓那一格在（WeaponCell_bow）", bow_cell != null)
	if bow_cell != null:
		bow_cell.pressed.emit()
		await _wait(2)
	var detail := screen.find_child("WeaponDetail", true, false)
	_check("② 点一格 ⇒ 弹出详情页（WeaponDetail）", detail != null)
	var dtext := ""
	for node in screen.find_children("*", "Label", true, false):
		var dl := node as Label
		if dl != null:
			dtext += dl.text + "
"
	_check("③ 详情页有武器数值（伤害 / 间隔）", dtext.contains("伤害") and dtext.contains("间隔"), dtext)
	_check("③ 详情页有「获取次数：7」（读存档，不是自己编）", dtext.contains("获取次数：7"), dtext)
	_check("③ 详情页有「持有通关次数：3」", dtext.contains("持有通关次数：3"), dtext)
	_check("③ 详情页有「使用武器击杀次数：42」", dtext.contains("使用武器击杀次数：42"), dtext)

	# ④ Esc 先关详情、再按才回大厅
	var prev_test_mode := App.test_mode
	App.test_mode = true
	App.last_goto = ""
	screen._on_back()
	await _wait(1)
	_check("④ 详情开着 ⇒ 第一次返回只关详情（不回大厅）",
		screen.detail_open() == false and App.last_goto == "", "last_goto=%s" % App.last_goto)
	screen._on_back()
	_check("④ 再按一次 ⇒ 回大厅", App.last_goto == App.SCREEN_LOBBY, "last_goto=%s" % App.last_goto)
	App.test_mode = prev_test_mode

	s.weapon_stats = had_stats
	remove_child(screen)
	screen.queue_free()
	await _wait(1)


# ================================================================ 【`D-264`】皮肤选择屏
## 用户 2026-10-24：「点击皮肤按钮应当进入皮肤选择界面，现在没有」。
## 本用例钉三件事：① 该角色**全部**皮肤都列出（含默认外观与未拥有的）；
## ② 点已拥有的那格 ⇒ 换上并存盘；③ 未拥有的格子不能点（⛔ 本屏不白送皮肤）。
func _test_skin_screen() -> void:
	print("[D-264 皮肤选择屏]")
	var s := App.save_data()
	var had_owned: Array = s.owned_skins.duplicate()
	var had_equipped: Dictionary = s.equipped_skins.duplicate()
	var had_char := App.selected_character_id

	App.selected_character_id = "ranger"
	s.owned_skins = [&"ranger_jk"]
	s.equipped_skins = {&"ranger": &"ranger_base"}

	var scene := load(App.SCREEN_SKINS) as PackedScene
	var inst := scene.instantiate() if scene != null else null
	if inst == null:
		_check("① 皮肤屏场景能加载", false, "load null")
		s.owned_skins = had_owned
		s.equipped_skins = had_equipped
		App.selected_character_id = had_char
		return
	add_child(inst)
	await _wait(3)

	var skins := Skins.for_character(&"ranger")
	var cards := inst.find_children("Skin_*", "Button", true, false)
	_check("① 游侠的皮肤全列出来（含默认与未拥有）", cards.size() == skins.size(),
		"cards=%d skins=%d" % [cards.size(), skins.size()])

	# 接线钉子：大厅「皮肤」按钮必须进这个屏（而不是在已拥有里轮换）
	var lobby_src := FileAccess.get_file_as_string("res://scripts/ui/lobby.gd")
	var app_src := FileAccess.get_file_as_string("res://scripts/app.gd")
	_check("① 大厅「皮肤」按钮接到皮肤屏（⛔ 不再原地轮换）",
		lobby_src.contains("_open_skins(id))") and lobby_src.contains("App.goto_skins()")
			and app_src.contains("SCREEN_SKINS") and app_src.contains("func goto_skins()"),
		"lobby=%s app=%s" % [lobby_src.contains("_open_skins(id))"), app_src.contains("SCREEN_SKINS")])

	var jk := inst.find_child("Skin_ranger_jk", true, false) as Button
	_check("② 已拥有的「校园 JK」那格可点、且标注已拥有", jk != null and not jk.disabled, str(jk))
	# 未拥有的：造一个不存在的持有状态 ⇒ 同屏另建一次，钉子更直接
	s.owned_skins = []
	var inst2 := scene.instantiate()
	add_child(inst2)
	await _wait(3)
	var jk2 := inst2.find_child("Skin_ranger_jk", true, false) as Button
	_check("③ 未拥有的皮肤 ⇒ 按钮不可点（⛔ 不白送）", jk2 != null and jk2.disabled, str(jk2))
	remove_child(inst2)
	inst2.queue_free()

	# 点已拥有的那格 ⇒ 换上并存盘
	s.owned_skins = [&"ranger_jk"]
	if jk != null and not jk.disabled:
		jk.pressed.emit()
		await _wait(3)
	_check("② 点「校园 JK」⇒ 存档里游侠换成它", String(s.equipped_skins.get(&"ranger", &"")) == "ranger_jk",
		str(s.equipped_skins))

	remove_child(inst)
	inst.queue_free()
	await _wait(1)
	s.owned_skins = had_owned
	s.equipped_skins = had_equipped
	App.selected_character_id = had_char
	App.persist_save()
	await _wait(2)

## 【`D-265`】局外货币升级角色局外等级：唯一入口 `App.try_upgrade_character_level()`。
func _test_meta_level_upgrade() -> void:
	print("[D-265 局外货币升局外等级]")
	var s := App.save_data()
	var lobby := (load(App.SCREEN_LOBBY) as PackedScene).instantiate()
	add_child(lobby)
	await _wait(2)
	var lv_before := s.character_level("ranger")
	var cur_before := s.premium_currency
	s.set_character_level("ranger", 1)

	# ① 钱不够：拒绝、不扣钱、等级不动
	s.premium_currency = MetaProgress.level_cost(1) - 1
	var r1 := App.try_upgrade_character_level("ranger")
	_check("① 局外货币不够 ⇒ 拒绝升级（reason=currency，还差 1）",
		not bool(r1.get("ok", false)) and String(r1.get("reason", "")) == "currency"
			and int(r1.get("shortfall", 0)) == 1
			and s.character_level("ranger") == 1
			and s.premium_currency == MetaProgress.level_cost(1) - 1,
		str(r1))

	# ② 钱够：升 1 级并真的扣钱、写存档
	s.premium_currency = MetaProgress.level_cost(1)
	var cost1 := MetaProgress.level_cost(1)
	var r2 := App.try_upgrade_character_level("ranger")
	_check("② 局外货币够 ⇒ 升到 2 级、扣 %d 货币" % cost1,
		bool(r2.get("ok", false)) and s.character_level("ranger") == 2
			and s.premium_currency == 0,
		"lv=%d cur=%d r=%s" % [s.character_level("ranger"), s.premium_currency, str(r2)])

	# ③ 满级：拒绝，且不扣钱
	s.set_character_level("ranger", MetaProgress.MAX_LEVEL)
	s.premium_currency = 999
	var r3 := App.try_upgrade_character_level("ranger")
	_check("③ 已满级（Lv.%d）⇒ 拒绝升级、不扣钱" % MetaProgress.MAX_LEVEL,
		not bool(r3.get("ok", false)) and String(r3.get("reason", "")) == "maxed"
			and s.premium_currency == 999,
		str(r3))

	# ④ 大厅按钮：钱不够置灰、钱够可点（文字带「升级」）
	s.set_character_level("ranger", 1)
	s.premium_currency = 0
	lobby._open_detail("ranger")
	await _wait(2)
	var up_btn := _find_detail_button_prefix(lobby, "Detail_升级")
	_check("④ 钱不够 ⇒ 升级按钮在但禁用", up_btn != null and up_btn.disabled,
		str(up_btn))
	s.premium_currency = MetaProgress.level_cost(1)
	lobby._open_detail("ranger")
	await _wait(2)
	var up_btn2 := _find_detail_button_prefix(lobby, "Detail_升级")
	_check("④ 钱够 ⇒ 升级按钮可点", up_btn2 != null and not up_btn2.disabled, str(up_btn2))

	# ⑤ 每个角色都有局外表（`D-265` 补了法师，否则升了等于白花）
	var all_have := true
	for cid in CharacterData.all_ids():
		if MetaProgress.level_up_bonus(StringName(cid), 2).is_empty():
			all_have = false
	_check("⑤ 三个角色在 2 级都有加成（法师表是 D-265 补的）", all_have,
		str(CharacterData.all_ids()))

	# 收尾
	s.set_character_level("ranger", lv_before)
	s.premium_currency = cur_before
	App.persist_save()
	lobby._close_detail()
	await _wait(2)
	lobby.queue_free()
	await _wait(1)

## 按名字前缀找详情面板按钮（`D-265` 的升级按钮文字随等级/价格变）。
func _find_detail_button_prefix(root: Control, prefix: String) -> Button:
	for c in root.get_children():
		var b := c as Button
		if b != null and String(b.name).begins_with(prefix):
			return b
	return null

## 【`D-271`】下一档预览：默认折叠；展开后既给「局外等级下一级加什么」，也给「技能升到二档变成什么」。
## 用户 2026-10-24：「留一个可折叠的下一档预览，并且在局外角色升级界面应当也能看到」。
func _test_next_tier_preview() -> void:
	print("[D-271 下一档预览]")
	var s := App.save_data()
	var had_cur := s.character_level("ranger")
	var had_cur_currency := int(s.premium_currency)
	var had_detail := s.skill_detail
	s.character_levels["ranger"] = 1
	s.skill_detail = true
	var lobby := (load(App.SCREEN_LOBBY) as PackedScene).instantiate()
	add_child(lobby)
	await _wait(2)
	lobby._open_detail("ranger")
	await _wait(2)

	var btn := lobby.find_child("Detail_下一档预览", true, false) as Button
	_check("① 详细档里有折叠条（Detail_下一档预览）", btn != null, "btn=%s" % str(btn))

	var body := ""
	var vb := lobby.find_child("DetailText", true, false) as VBoxContainer
	if vb != null:
		for child in vb.get_children():
			var l := child as Label
			if l != null:
				body += l.text + "\n"
	_check("① 默认折叠：默认态不该出现「下一档」数值", not body.contains("局外等级 Lv.") and not body.contains("二档技能："), body)

	if btn != null:
		btn.pressed.emit()
		await _wait(3)
	var body2 := ""
	var vb2 := lobby.find_child("DetailText", true, false) as VBoxContainer
	if vb2 != null:
		for child in vb2.get_children():
			var l2 := child as Label
			if l2 != null:
				body2 += l2.text + "\n"
	_check("② 展开后：显示局外等级下一级的加成", body2.contains("局外等级 Lv.1 → 2"), body2)
	_check("② 展开后：显示技能升到二档变成什么", body2.contains("二档技能："), body2)
	_check("② 展开后：折叠条换文案（可收起）", body2.contains("收起下一档预览") or (lobby.find_child("Detail_下一档预览", true, false) != null), body2)

	s.character_levels["ranger"] = MetaProgress.MAX_LEVEL
	# 重开面板回到折叠态（关掉再开；直接 rebuild 会保留上次的展开状态，再按一下反而收起了）
	lobby._close_detail()
	await _wait(2)
	lobby._open_detail("ranger")
	await _wait(2)
	var body3 := ""
	var vb3 := lobby.find_child("DetailText", true, false) as VBoxContainer
	if vb3 != null:
		for child in vb3.get_children():
			var l3 := child as Label
			if l3 != null:
				body3 += l3.text + "\n"
	# 满级后重开界面 ⇒ 折叠态；再展开应写「已满级」
	var btn3 := lobby.find_child("Detail_下一档预览", true, false) as Button
	if btn3 != null:
		btn3.pressed.emit()
		await _wait(3)
	var body4 := ""
	var vb4 := lobby.find_child("DetailText", true, false) as VBoxContainer
	if vb4 != null:
		for child in vb4.get_children():
			var l4 := child as Label
			if l4 != null:
				body4 += l4.text + "\n"
	_check("③ 满级后展开：局外等级写「已满级」、技能写「已是满档」",
		body4.contains("已满级") and body4.contains("已是满档"), body4)

	s.character_levels["ranger"] = had_cur
	s.premium_currency = had_cur_currency
	s.skill_detail = had_detail
	App.persist_save()
	lobby._close_detail()
	await _wait(1)
	lobby.queue_free()
	await _wait(1)
