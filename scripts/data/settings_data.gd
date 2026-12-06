class_name SettingsData
extends Resource

## ============================================================================
## 玩家设置
## ============================================================================
##
## 【和游戏存档分开存】设置属于"这台机器上的偏好"，不属于"玩家进度"，
## 所以单独一个 `user://settings.tres`，不塞进 save。
##
## 【键位为什么是"覆盖 InputMap"而不是"读键码"】
## Record 03 明确：「拾取装备用交互键，默认 F，**可在设置中修改**」。
## ⇒ 输入必须走 `Input` action，**不能硬编码键码**。
## 所以这里存的是"action 名 → 新键码"的**覆盖表**，只记玩家改过的那些；
## 没改的继续用 `project.godot` 里的默认绑定。
## 这也是 Record 08-002（手柄 / 多平台）的前提。

## 【版本历史】
##   v1 —— 「屏幕震动」是布尔开关 `screen_shake`
##   v2 —— 升级为三档 `screen_shake_level`（C19，用户 2026-10-08 22:5x 裁决）
const CURRENT_VERSION := 2

## 【自主决定】存档路径做成 static，方便测试改到临时文件，避免污染开发者的真实设置。
static var path: String = "user://settings.tres"

## 【自主决定】关闭自动瞄准辅助换来的精准度加成。
## 来源是 Record 02-009 / E39（用户原话：「关闭辅助瞄准后，提升 30% 武器精准度」），
## 但"精准度倍率"这个中间量是程序侧的实现选择。
const CLOSE_AIM_ACCURACY_BONUS := 0.3

## 屏幕震动三档的显示名，与 `game.gd::SHAKE_SCALE` **一一对应**（下标即档位）。
## 放在数据层而不是界面层：设置界面和别的界面都可能要显示它，
## 放这里就不会出现"界面写完了、另一处忘了改"。
const SHAKE_LEVEL_LABELS := ["关", "弱", "标准"]

@export var version: int = CURRENT_VERSION

# ---------------------------------------------------------------- 瞄准
@export_group("瞄准")
## Record 02-009 / E4：自动瞄准辅助**可在设置中关闭**（照顾想纯手动的高玩）
@export var auto_aim_enabled: bool = true
@export var auto_aim_strength: float = 0.7
@export var show_aim_line: bool = true

# ---------------------------------------------------------------- 音频
@export_group("音频")
## 【自主决定】三项音量与默认值。Record 没有音频条目（07-表现与音效.md 只有 1.4KB），
## 但设置界面没有音量会显得残缺，所以先按常规三分法留好。
@export var master_volume: float = 1.0
@export var sfx_volume: float = 1.0
@export var bgm_volume: float = 1.0

# ---------------------------------------------------------------- 画面
@export_group("画面")
## 【K1 ③】默认档位常量（测试直接断言它；`@export` 的初值引用它，避免"两处各写一个数"）
const DEFAULT_SHAKE_LEVEL: int = 2

## 屏幕震动档位：**0 = 关 / 1 = 弱 / 2 = 标准**。
##
## 【C19，用户 2026-10-08 22:5x 裁决】由原来的布尔开关升级为三档。
## 档位 → 幅度倍率见 `game.gd::SHAKE_SCALE`（0 / 0.5 / 1.0）。
##
## 【K1 ③ / 用户 2026-10-09 裁决】默认档 **「弱」(1) → 「标准」(2)**：
## 原默认「弱」是 C19（2026-10-08）定的，用户实际试玩后要求默认给标准力度。
## ⚠ **只改默认值**：三档标签与 `SHAKE_SCALE` 倍率**一个都没动**；
## ⚠ **v1 → v2 的迁移映射也不动**（旧 `screen_shake: true → 弱(1)`，见 `_migrate()`）——
## 因此**已经存在的旧档不会被这次改默认影响**：
##   · v1 老档：只有布尔字段 ⇒ 走迁移，`true` 仍是「弱」，`false` 仍是「关」；
##   · v2 档：`screen_shake_level` 已在文件里 ⇒ Godot 按名字赋值，**不会**用新默认覆盖；
##   · 新默认只对**全新档**（首次启动 / 删档）生效 —— 这正是本次想要的效果。
@export var screen_shake_level: int = DEFAULT_SHAKE_LEVEL

## ⚠ **`@deprecated` —— 仅用于 v1 → v2 存档迁移，不要在新代码里读它。**
##
## v1 的「屏幕震动」是布尔开关，v2 起换成上面的 `screen_shake_level`。
## **这个字段不能直接删**：Godot 加载旧的 v1 `settings.tres` 时是**按名字赋值**的，
## 字段一旦不存在，那个 `false` 就取不回来了 —— 迁移函数拿不到信息，
## 后果是"玩家明明把震动关了，升级后被重新打开"，而且很难排查。
## 等 `CURRENT_VERSION` 涨到 3（那时不会再遇到 v1 档）再删。
@export var screen_shake: bool = true
@export var show_damage_flash: bool = true
## 【自主决定】默认窗口化。640×360 基座在 1280×720 下正好 2 倍整数放大。
@export var fullscreen: bool = false

# ---------------------------------------------------------------- 键位
@export_group("键位覆盖")
## action 名 → `Key` 物理键码。**只存被玩家改过的**。
@export var keybinds: Dictionary = {}

# ============================================================ 派生值

## 精准度倍率（作用于散布角：散布 = 基础散布 ÷ 本值）。
##
## Record 02-009 / E39：关闭辅助瞄准 ⇒ +30% 精准度。
## E39 还要求「多个精准度来源用**加法叠加到一个精准度倍率**后再作用于散布」，
## 避免多个乘法项叠乘 —— 所以这里是加法，后续眼镜等来源往这里加即可。
func accuracy_multiplier() -> float:
	return 1.0 if auto_aim_enabled else 1.0 + CLOSE_AIM_ACCURACY_BONUS

## 某个 action 当前的绑定。
##
## 【编码】正数 = 键盘物理键码；**负数 = 鼠标按键**（-1 左键、-2 右键、-4 滚轮上…）。
## 用 int 而不是字典，是因为 `keybinds` 要进 Resource 存档，标量最稳、以后迁移最省事；
## 键码恒为正，所以负数编码鼠标不会歧义。
##
## ⚠ 忘了支持鼠标会直接显示成错的：`fire` 默认绑的是**鼠标左键**，
## 只认键盘事件的话设置界面会把它显示成"未绑定"（踩过）。
func binding_for(action: StringName) -> int:
	if keybinds.has(String(action)):
		return int(keybinds[String(action)])
	for ev in InputMap.action_get_events(action):
		var k := ev as InputEventKey
		if k != null:
			return k.physical_keycode
		var mb := ev as InputEventMouseButton
		if mb != null:
			return mouse_binding(mb.button_index)
	return 0

static func mouse_binding(button: int) -> int:
	return -button

static func is_mouse_binding(code: int) -> bool:
	return code < 0

## 把绑定值换成给人看的名字（设置界面用）
static func binding_text(code: int) -> String:
	if code == 0:
		return "未绑定"
	if is_mouse_binding(code):
		match -code:
			MOUSE_BUTTON_LEFT:
				return "鼠标左键"
			MOUSE_BUTTON_RIGHT:
				return "鼠标右键"
			MOUSE_BUTTON_MIDDLE:
				return "鼠标中键"
			MOUSE_BUTTON_WHEEL_UP:
				return "滚轮上"
			MOUSE_BUTTON_WHEEL_DOWN:
				return "滚轮下"
			_:
				return "鼠标键 %d" % (-code)
	return OS.get_keycode_string(code)

# ============================================================ 应用

## 把设置真正生效。**这是唯一允许改引擎全局状态的地方** ——
## 散落在各处 `if settings.xxx` 会让"设置到底有没有生效"无从查证。
func apply_all() -> void:
	_apply_audio()
	_apply_display()
	_apply_keybinds()

func _apply_audio() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("SFX", sfx_volume)
	_set_bus_volume("BGM", bgm_volume)

func _set_bus_volume(bus_name: String, value: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		# 总线不存在（默认工程只有 Master）—— 不报错，音量设置先记着
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(value, 0.0, 1.0)))
	AudioServer.set_bus_mute(idx, value <= 0.001)

func _apply_display() -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	# 无头（自动化测试）没有窗口，调用会报错
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(mode)

## 键位覆盖：先把 action 恢复成默认，再套用玩家的覆盖。
## 【为什么先恢复默认】否则反复进出设置界面会把同一批覆盖叠加上去。
func _apply_keybinds() -> void:
	for action in DefaultBindings.ALL:
		InputMap.action_erase_events(action)
		for ev in DefaultBindings.events_for(action):
			InputMap.action_add_event(action, ev)
	for action_name in keybinds.keys():
		var a := StringName(action_name)
		if not InputMap.has_action(a):
			continue
		var code := int(keybinds[action_name])
		if code == 0:
			continue
		InputMap.action_erase_events(a)
		InputMap.action_add_event(a, _make_event(code))

## 把绑定值变成 `InputEvent`。键盘和鼠标都要支持 —— 默认的 `fire` 就是鼠标左键。
static func _make_event(code: int) -> InputEvent:
	if is_mouse_binding(code):
		var mb := InputEventMouseButton.new()
		mb.button_index = -code
		return mb
	var k := InputEventKey.new()
	k.physical_keycode = code
	return k

# ============================================================ 读写

static func create_default() -> SettingsData:
	return SettingsData.new()

static func load_or_create() -> SettingsData:
	if not FileAccess.file_exists(path):
		var fresh := create_default()
		fresh.persist()
		return fresh

	var res := ResourceLoader.load(path, "Resource", ResourceLoader.CACHE_MODE_IGNORE)
	var data := res as SettingsData
	if data == null:
		# 损坏兜底：备份坏档 + 重建，绝不直接崩
		push_warning("[SettingsData] 设置档无法读取，已备份并重建：%s" % path)
		_backup_corrupt()
		var fresh := create_default()
		fresh.persist()
		return fresh

	data._migrate()
	return data

func persist() -> bool:
	version = CURRENT_VERSION
	return SaveIO.write_atomically(self, path)

static func _backup_corrupt() -> void:
	SaveIO.backup_corrupt(path)

func _migrate() -> void:
	while version < CURRENT_VERSION:
		match version:
			1:
				_migrate_v1_to_v2()
			_:
				push_warning("[SettingsData] 没有 v%d 的迁移函数，按默认值补齐" % version)
				version = CURRENT_VERSION
				return

## v1 → v2：「屏幕震动」由布尔开关升级为三档。
##
## 映射规则（BOARD「C19 追加」）：
##   旧 `screen_shake == true`  → **弱 (1)**
##   旧 `screen_shake == false` → **关 (0)**
##
## 【为什么 `true` 映射到"弱"而不是"标准"】
## ① 用户裁决的默认档就是「弱」；
## ② **旧的强度正是被投诉"太大"的那一档** —— 直接给「标准」等于没有改进，
##    老玩家升级后会再被震一次，等于这个 bug 没修。
func _migrate_v1_to_v2() -> void:
	screen_shake_level = 1 if screen_shake else 0
	version = 2
