extends Node

## ============================================================================
## 全局单例（Autoload 名 = App）
## ============================================================================
##
## 【只放这三样东西】
##   1. `settings` —— 玩家设置（永久，user://settings.tres）
##   2. `save`     —— 元进度存档（永久，user://save.tres），**懒加载**
##   3. 场景流的中转状态（本局选了谁 / 上一局结算数据）
##
## 【刻意不放在这里的东西】局内状态（血量 / 金币 / 局内等级 / 装备）。
## Record 02-004 与 08-002 都强调：局内状态必须挂在**玩家实例**上，
## 不能有"当前玩家"这种全局引用 —— 否则将来多人化会被架构锁死。
##
## 【无头测试的安全性】`_ready()` **只读不写**。
## 自动化测试会先调 `use_test_environment()` 把两个路径改到临时文件，
## 再加载游戏场景 —— 保证不会污染开发者的真实存档（Record 08-001 明确警告）。
##
## 【场景流（Record D8 提高优先级的那条指令）】
##   主菜单 → 大厅 → 关卡 →（结算）→ 大厅
##   设置可以从主菜单或大厅进入，并返回来的地方。

# ---------------------------------------------------------------- 场景路径
const SCREEN_MAIN_MENU := "res://scenes/main_menu.tscn"
const SCREEN_LOBBY := "res://scenes/lobby.tscn"
const SCREEN_SETTINGS := "res://scenes/settings_screen.tscn"
## 【收藏室】大厅「收藏室」按钮的目标屏（`Design/02` 02-009："内容可以后做，入口先留"）。
const SCREEN_COLLECTION := "res://scenes/collection_screen.tscn"
## 【抽奖】大厅「抽奖」按钮的目标屏（`D-210`）。
const SCREEN_GACHA := "res://scenes/gacha_screen.tscn"
## 【`D-264`】皮肤选择屏（大厅立绘面板「皮肤」进去）
const SCREEN_SKINS := "res://scenes/skin_screen.tscn"
const SCREEN_LEVEL := "res://scenes/main.tscn"
const SCREEN_SETTLEMENT := "res://scenes/settlement.tscn"

signal save_changed
## 【C25】设置界面以**覆盖层**方式打开（局内暂停 → 设置）时，关闭它用这个信号。
##
## 【为什么需要它】正常的 `goto_settings()` 走的是 `change_scene_to_file`，
## 那会**销毁关卡场景** —— 从暂停进设置再返回，本局就没了，更不可能"回到暂停态"。
## 所以局内暂停菜单把设置界面**实例化到自己的图层里**，关闭时只发这个信号，不切场景。
signal settings_overlay_closed

var settings: SettingsData = null
var save: SaveData = null

## 大厅选了哪个角色，进关卡时由 game.gd 读它
var selected_character_id: String = "ranger"
## 关卡结束后填，结算界面读它
var last_run: Dictionary = {}
## 设置界面是从哪来的（返回用）
var settings_return_path: String = SCREEN_MAIN_MENU
## 【C25】true = 当前这个设置界面是**覆盖层**（不切场景，见 `settings_overlay_closed`）
var settings_overlay: bool = false

func _ready() -> void:
	# 只读加载。**绝不能在这里写盘** —— 无头测试也会跑这个 _ready()
	settings = SettingsData.load_or_create()

# ---------------------------------------------------------------- 存档

## 懒加载：大厅/结算真正需要时才读盘
func save_data() -> SaveData:
	if save == null:
		save = SaveData.load_or_create()
	return save

## 落盘并广播。Record 08-001：**不能每帧调用**，只在结算 / 解锁 / 购买 / 退出时用。
## 【`D-265`】局外货币升级角色局外等级：**唯一**扣钱入口（UI 永远不自己动钱包）。
## 返回 `{ok, reason, shortfall, level, cost}`；reason ∈ `"" / "maxed" / "currency"`。
func try_upgrade_character_level(char_id: String) -> Dictionary:
	var s := save_data()
	if s == null:
		return {"ok": false, "reason": "currency", "shortfall": 0, "level": 1, "cost": 0}
	var lv := s.character_level(char_id)
	var cost := MetaProgress.level_cost(lv)
	if cost < 0:
		return {"ok": false, "reason": "maxed", "shortfall": 0, "level": lv, "cost": 0}
	if s.premium_currency < cost:
		return {"ok": false, "reason": "currency", "shortfall": cost - s.premium_currency,
			"level": lv, "cost": cost}
	s.premium_currency -= cost
	s.set_character_level(char_id, lv + 1)
	persist_save()
	return {"ok": true, "reason": "", "shortfall": 0, "level": lv + 1, "cost": cost}

func persist_save() -> void:
	if save != null:
		save.persist()
	save_changed.emit()

func persist_settings() -> void:
	if settings != null:
		settings.persist()

## 设置改完立刻生效（音量 / 全屏 / 键位）
func apply_settings() -> void:
	if settings != null:
		settings.apply_all()

# ---------------------------------------------------------------- 场景流

## 测试环境开关。开启后**场景切换只记录不执行**。
##
## 【为什么必须这样】自动化测试的场景本身就是 `current_scene`，
## 真的调 `change_scene_to_file` 会把测试脚本连同它的协程一起释放 ——
## 表现是测试卡死、不打印 RESULT、不退进程（踩过一次）。
## 所以测试里改成"记录目标路径"，测试直接断言 `last_goto`，
## 反而比真的切场景更好查（能精确验证"点了按钮去的是哪一屏"）。
var test_mode: bool = false
var last_goto: String = ""

func goto(path: String) -> void:
	if test_mode:
		last_goto = path
		return
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("[App] 场景切换失败（%d）：%s" % [err, path])

func goto_main_menu() -> void:
	goto(SCREEN_MAIN_MENU)

func goto_lobby() -> void:
	goto(SCREEN_LOBBY)

## 大厅 → 收藏室（只读图鉴，见 `scripts/ui/collection_screen.gd` 顶部说明）。
func goto_collection() -> void:
	goto(SCREEN_COLLECTION)

## 大厅 → 抽奖（`D-210`）。
func goto_gacha() -> void:
	goto(SCREEN_GACHA)

## 【`D-264`】皮肤选择：角色取 `selected_character_id`（大厅点谁就是谁）。
func goto_skins() -> void:
	goto(SCREEN_SKINS)

# ---------------------------------------------------------------- 抽奖（`D-210`）

## 抽奖用的随机源（测试可注入固定种子）。
var gacha_rng := RandomNumberGenerator.new()

## 抽一次：先判定是否用免费次数（有则**不扣钱**），再滚结果并应用到存档。
## 返回 `{"ok": bool, "reason": String, "result": Dictionary}`。
func gacha_pull() -> Dictionary:
	var s := save_data()
	var free := s.gacha_free_pulls > 0
	if not free:
		if s.premium_currency < Gacha.COST:
			return {"ok": false, "reason": "局外货币不足（需要 %d）" % Gacha.COST, "result": {}}
		s.premium_currency -= Gacha.COST
	else:
		s.gacha_free_pulls -= 1
	var result := Gacha.roll(gacha_rng, s.owned_skins)
	var applied := gacha_apply(result)
	persist_save()
	return {"ok": true, "reason": "", "result": applied, "used_free": free}


## 把一次结果写进存档（**独立出来给测试直接调**，不必靠随机撞出皮肤）。
## 返回补全后的结果字典（含 `text` 文案、`skin`/`amount`）。
func gacha_apply(result: Dictionary) -> Dictionary:
	var s := save_data()
	var out := result.duplicate(true)
	match String(result.get("kind", "")):
		"currency":
			var amount := int(result.get("amount", 0))
			s.premium_currency += amount
			out["text"] = "获得 %d 局外货币" % amount
			if bool(result.get("refund", false)):
				out["text"] = "皮肤已全部拥有 ⇒ 折现 %d 局外货币" % amount
		"free_pull":
			s.gacha_free_pulls += 1
			out["text"] = "免费再抽 +1（可累计）"
		"skin":
			var id := StringName(result.get("skin", &""))
			if Skins.has(id):
				if not s.owned_skins.has(id):
					s.owned_skins.append(id)
				var char_id := Skins.char_of(id)
				s.equipped_skins[char_id] = id
				out["text"] = "获得皮肤：%s · %s（已自动装备）" % [
					CharacterData.create(String(char_id)).display_name, Skins.display_name(id)]
			else:
				out["text"] = "（未知皮肤 %s）" % id
	return out

func goto_settings(from_path: String) -> void:
	settings_return_path = from_path
	settings_overlay = false
	goto(SCREEN_SETTINGS)

## 【C25】以**覆盖层**方式打开设置：调用方自己实例化 `SCREEN_SETTINGS`，
## 关闭时 `settings_screen.gd::_on_back()` 只发 `settings_overlay_closed` 而不切场景。
## 用 `use_settings_overlay()` / `end_settings_overlay()` 成对置位，
## 免得有人忘了清（忘了清的后果：主菜单点"设置"返回时什么都不发生）。
func use_settings_overlay() -> void:
	settings_overlay = true
	settings_return_path = ""

func end_settings_overlay() -> void:
	settings_overlay = false

func goto_settlement() -> void:
	goto(SCREEN_SETTLEMENT)

## 从大厅开一局。角色由大厅写进 `selected_character_id`。
func start_run() -> void:
	goto(SCREEN_LEVEL)

# ---------------------------------------------------------------- 测试

## 自动化测试专用：把持久化改到临时文件并重置为默认值。
## 必须在加载任何游戏场景**之前**调用。
func use_test_environment() -> void:
	test_mode = true
	last_goto = ""
	SettingsData.path = "user://_test_settings.tres"
	SaveData.path = "user://_test_save.tres"
	_remove(SettingsData.path)
	_remove(SaveData.path)
	_remove(SettingsData.path + SaveIO.BAK_SUFFIX)
	_remove(SaveData.path + SaveIO.BAK_SUFFIX)

	settings = SettingsData.create_default()
	save = SaveData.create_default()
	selected_character_id = "ranger"
	last_run = {}
	settings_return_path = SCREEN_MAIN_MENU
	settings_overlay = false

func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
