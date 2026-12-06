class_name RewardScreen
extends MenuScreen

## ============================================================================
## 奖励箱界面（`task-78` / `Design/27-休息层与锻造房规格.md` §4）
## ============================================================================
##
## 【怎么进出的】与商店/铁匠**同一条通路**：`game.gd::open_chest()` 把它实例化在一个
## `process_mode = ALWAYS` 的 `CanvasLayer` 里、`get_tree().paused = true` 冻结世界。
## `_unhandled_input` 里 `ui_cancel` / `interact` / `inventory` 都 `accept_event()` 后
## 发 `close_requested`（与 `shop_screen.gd` 一字不差）。
##
## 【没有选择：直接开】`D-297` 起奖励箱**不再让玩家挑近战/远程** —— 武器由
## `game.gd::_random_usable_weapon_id()` 随机给，并按角色特质过滤池子
## （武士拿不了远程 ⇒ 池子里没有远程）。⇒ 本屏只有一个「打开」按钮，
## **只调** `game.gd::try_open_chest()`，⛔ 界面**不碰背包、不发金币/材料**（免费）。
##
## 【一次性】发放成功 ⇒ 箱子被消耗（`opened = true` + `queue_free()`）⇒ 本屏直接关掉，
## 由 HUD 报"获得：…"。⛔ 再按 F 也不会有第二次（`game.gd` 侧的守卫负责）。
##
## ⛔ 【不新增输入动作】键 `1` / `2` 是**直接读 keycode**（不是新 action）；`InputMap` 仍 12 个。

signal close_requested

## 注入（与商店/铁匠同一条纪律：**`add_child()` 之前**赋值）
var host: Node = null

const BTN_W: float = 200.0
const BTN_H: float = 32.0
const ROW_Y: float = 140.0
const HINT_Y: float = 76.0

var _message: String = ""

## ⚠ 同 `forge_screen.gd`：`bgm_key` **不能靠子类同名成员覆盖**
##（GDScript 禁止成员遮蔽 ⇒ `Parse Error`），必须在 `_ready()` 里先改、再 `super._ready()`。
## BGM = `rest`（`D-163③`）：奖励箱与锻造屏、休息层**同一首**；关屏不重播 ⇒ 必须与休息层一致，否则静默串味。
func _ready() -> void:
	bgm_key = &"rest"
	super._ready()

func _build() -> void:
	add_title("奖励箱")
	var hint := UiKit.label("免费奖励：随机 1 把武器 + 2 件装备（武器按你的角色特质给）",
		UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(hint, Rect2(0.0, HINT_Y, UiKit.VIEW.x, 16.0))
	var x := (UiKit.VIEW.x - BTN_W) * 0.5
	var b := UiKit.button("打开", func() -> void: _choose())
	b.name = "OpenButton"
	add_rect(b, Rect2(Vector2(x, ROW_Y), Vector2(BTN_W, BTN_H)))
	if not _message.is_empty():
		var msg := UiKit.label(_message, UiKit.SIZE_SMALL, Palette.HIT_WHITE)
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_rect(msg, Rect2(0.0, ROW_Y + BTN_H + 24.0, UiKit.VIEW.x, 16.0))

## 开箱 ⇒ **只调** `game.gd::try_open_chest()`（界面自己绝不给东西）
func _choose() -> void:
	if host == null or not host.has_method("try_open_chest"):
		return
	var res: Dictionary = host.try_open_chest()
	if bool(res.get("ok", false)):
		# 成功 ⇒ 箱子已消耗、奖励已入包（HUD 会报"获得：…"）⇒ 关屏，让玩家看得见那句话
		close_requested.emit()
		return
	match String(res.get("reason", "")):
		"full":
			_message = "背包满了，先腾出空间"
		"opened":
			_message = "这个箱子已经开过了"
		_:
			_message = "开不了（%s）" % String(res.get("reason", "?"))
	rebuild()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory") or event.is_action_pressed("interact"):
		accept_event()
		close_requested.emit()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_1 or k == KEY_ENTER or k == KEY_SPACE:
			accept_event()
			_choose()
			return
	super._unhandled_input(event)

func _on_back() -> void:
	close_requested.emit()
