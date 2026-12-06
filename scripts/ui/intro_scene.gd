class_name IntroScene
extends CanvasLayer

## ============================================================================
## 【task-38 / `Design/25`】开局"登场幕"：左半屏立绘 + 下方聊天框 + 打字机
## ============================================================================
##
## 【用户原话（`D-110`①）】「**生成一张全屏高的角色立绘……放在屏幕左半边，屏幕下方为聊天框**」。
##
## 【版式（`Design/25 §2.2`，逐值钉死 · 视口 640×360 · 原点左上）】
##   立绘槽 / 可见矩形 `Rect2(0, 0, 320, 360)`（= 铺满**整个左半边**，`640/2 = 320`）
##   右半边          `Rect2(320, 0, 320, 360)`（**本轮留空**）
##   聊天框          `Rect2(0, 264, 640, 96)`（横跨整屏、**底贴屏底** 264+96=360）
##     ⇒ 与立绘重叠 96px = **标准 VN 版式**；⚠ **立绘画满 360，不是被裁小**
##   框内边距 8 · 名字行 y=272 / 行高 16 · 正文 y=288 / 行高 16 / **最多 3 行**
##
## 【打字机（`Design/25 §3`）】**30 字/秒 = 33 ms/字**，且**由累计时间驱动**
##（⛔ 不是"每帧 +1 字" —— 掉帧会让节奏漂，`D-108`④a 同族纪律）。
##
## 【两次按键语义】**① 打字中按任意键/鼠标左键 ⇒ 立即全显（不关闭）；② 已全显再按 ⇒ 关闭**。
##
## 【缩放（`Design/25 §1/§2.2` + `D-21`/`D-22`）】**立绘按 1:1 像素绘制**（`Sprite2D` 不设 `scale`）
## ⇒ 跟随全局 `stretch`（`scale_mode = integer`、最近邻）；⛔ **不许运行时缩放**，想改大小只能改画布。
##
## 【不做什么】⛔ 不设 `get_tree().paused`（避免与 pause 菜单 / `process_mode` 纠缠）——
## "幕期间玩家不可操作"由 `game.gd` 冻结玩家的物理处理来达成（见 `game.gd::_show_intro()`）。

signal closed

# ---------------------------------------------------------------- 版式常量（`Design/25 §2.2/§3`）
const VIEW := Vector2(640.0, 360.0)
const PORTRAIT_SIZE := Vector2(320.0, 360.0)
const PORTRAIT_POS := Vector2(0.0, 0.0)
const CHAT_POS := Vector2(0.0, 264.0)
const CHAT_SIZE := Vector2(640.0, 96.0)
const PAD := 8.0
const NAME_Y := 272.0
const BODY_Y := 288.0
const LINE_H := 16.0
const MAX_LINES := 3
## 打字机：30 字/秒（≈ 33 ms/字）
const CHARS_PER_SEC := 30.0
const CHAR_INTERVAL := 1.0 / CHARS_PER_SEC

const PORTRAIT_DIR := "res://assets/portraits"

# ---------------------------------------------------------------- 节点
var portrait: Sprite2D = null
var chatbox: Panel = null
var name_label: Label = null
var body_label: Label = null

## 幕是否正在显示（`visible` 之外还有"打字/全显"的状态）
var _active: bool = false
## 当前句子的总字数 / 已用时间（秒）—— **累计时间驱动**的打字机
var _total_chars: int = 0
var _typed_seconds: float = 0.0
## 【测试接缝】关掉它 = 文本一次全显（用来做 `Design/25 §7-⑦` 的"打字机改成一次全显 ⇒ ④必红"）
var typewriter_enabled: bool = true

func _ready() -> void:
	layer = 10                       # 压在 HUD（layer 1）与暂停层之上——开局幕是**最上层**
	_build_nodes()
	visible = false
	set_process(false)

# ---------------------------------------------------------------- 构建（纯代码，风格与 pause/inventory 层一致）
func _build_nodes() -> void:
	# ① 立绘：**1:1、贴左上**（`centered = false` + `position = (0,0)` ⇒ 可见矩形 = Rect2(0,0,320,360)）
	portrait = Sprite2D.new()
	portrait.name = "Portrait"
	portrait.centered = false
	portrait.position = PORTRAIT_POS
	add_child(portrait)

	# ② 聊天框：整屏宽、底贴屏底（复用 `UiKit.panel()` 的既有样式 + `Palette` 既有色）
	chatbox = Panel.new()
	chatbox.name = "ChatBox"
	UiKit.apply_panel(chatbox, Palette.BG, 1, Palette.OUTLINE)
	UiKit.place_rect(chatbox, Rect2(CHAT_POS, CHAT_SIZE))
	add_child(chatbox)

	# ③ 名字行（y = 272 ⇒ 框内 8px，正是内边距）
	name_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
	name_label.name = "NameLabel"
	name_label.size = Vector2(CHAT_SIZE.x - PAD * 2.0, LINE_H)
	UiKit.place(name_label, PAD, NAME_Y - CHAT_POS.y)
	chatbox.add_child(name_label)

	# ④ 正文（y = 288 ⇒ 框内 24px；最多 3 行；`visible_characters` 由打字机驱动）
	body_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	body_label.name = "BodyLabel"
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.size = Vector2(CHAT_SIZE.x - PAD * 2.0, LINE_H * float(MAX_LINES))
	UiKit.place(body_label, PAD, BODY_Y - CHAT_POS.y)
	chatbox.add_child(body_label)

# ---------------------------------------------------------------- 显示 / 关闭
## 显示本幕（`character` = 进关的角色；立绘按 `character_id` 取、名字按 `display_name`）。
func show_for(character: CharacterData) -> void:
	_build_nodes_if_needed()
	var char_id := character.id if character != null else "ranger"
	var tex := _load_portrait(char_id)
	portrait.texture = tex
	# ⚠ 缺图要优雅降级（`D-27`）：留空但不报错 —— 幕本身仍然成立（聊天框与文本还在）
	portrait.visible = tex != null
	name_label.text = character.display_name if character != null else ""
	body_label.text = StoryData.opening_line(char_id)
	_total_chars = body_label.text.length()
	_typed_seconds = 0.0
	body_label.visible_characters = 0
	_active = true
	visible = true
	set_process(true)
	if not typewriter_enabled:
		reveal_all()                  # 测试接缝：关掉打字机 ⇒ 立刻全显
	_refresh_visible_chars()

## 关闭本幕（**不 `queue_free`** —— `Design/25 §5` 要求便于调试重看）。
func close() -> void:
	if not _active:
		return
	_active = false
	visible = false
	set_process(false)
	closed.emit()

## 幕是否正在显示
func is_active() -> bool:
	return _active

## 打字机：**累计时间驱动**（`30 字/秒`）。掉帧只会晚一点，不会把节奏改成"每帧一字"。
func _process(delta: float) -> void:
	if not _active or not typewriter_enabled:
		return
	if is_fully_shown():
		set_process(false)            # 全部显完 ⇒ 不必再逐帧算
		return
	_typed_seconds += delta
	_refresh_visible_chars()

## 立即全显（第 1 次按键的语义）
func reveal_all() -> void:
	if not _active:
		return
	_typed_seconds = float(_total_chars) * CHAR_INTERVAL
	_refresh_visible_chars()

## 一次按键/点击的**两段语义**：先全显、再关闭。返回本次是否**关闭**了本幕。
func advance() -> bool:
	if not _active:
		return false
	if not is_fully_shown():
		reveal_all()
		return false
	close()
	return true

# ---------------------------------------------------------------- 查询（测试 / 调试用；不参与玩法）
## 立绘的**可见矩形**（本地坐标；`centered = false` + `position(0,0)` ⇒ `Rect2(0,0,320,360)`）。
## ⚠ 刻意从**真实节点**算（`Sprite2D.get_rect()`），不返回常量 —— 否则"把立绘挪到右半边"抓不到。
func portrait_rect() -> Rect2:
	if portrait == null:
		return Rect2()
	return Rect2(portrait.position + portrait.get_rect().position, portrait.get_rect().size)

## 聊天框矩形
func chatbox_rect() -> Rect2:
	if chatbox == null:
		return Rect2()
	return Rect2(chatbox.position, chatbox.size)

## 名字行的**绝对**矩形（视口坐标）
func name_line_rect() -> Rect2:
	if name_label == null:
		return Rect2()
	return Rect2(chatbox.position + name_label.position, name_label.size)

## 正文区的**绝对**起点
func body_origin() -> Vector2:
	if body_label == null:
		return Vector2.ZERO
	return chatbox.position + body_label.position

## 句子总字数
func total_chars() -> int:
	return _total_chars

## 当前可见字符数（打字机进度）
func visible_chars() -> int:
	if body_label == null:
		return 0
	return maxi(body_label.visible_characters, 0)

## 是否已全显
func is_fully_shown() -> bool:
	return _total_chars <= 0 or visible_chars() >= _total_chars

## 已用的打字时间（秒）——测试用它验证"30 字/秒"
func typed_seconds() -> float:
	return _typed_seconds

# ---------------------------------------------------------------- 内部
func _build_nodes_if_needed() -> void:
	if portrait == null or chatbox == null:
		_build_nodes()

func _refresh_visible_chars() -> void:
	var shown := int(floor(_typed_seconds / CHAR_INTERVAL))
	body_label.visible_characters = clampi(shown, 0, _total_chars)

func _load_portrait(char_id: String) -> Texture2D:
	# 【`D-210`】登场幕与大厅同源：按当前装备皮肤取立绘
	var skin_id := Skins.equipped_from(App.save_data(), StringName(char_id))
	var path := Skins.portrait_path(skin_id)
	if not ResourceLoader.exists(path):
		return null                    # 缺图 ⇒ 静默降级（`D-27`），不报错
	return load(path) as Texture2D
