extends MenuScreen

## ============================================================================
## 结算界面 —— Record D8 流程的最后一环
## ============================================================================
##
## 主菜单 → 大厅 → 关卡 → **结算** → 返回大厅
##
## 【数据从哪来】关卡结束的那一刻由 `game.gd::_finish_run()` 写好
## `App.last_run` 并落盘（Record 08-001：**结算时自动保存**）。
## 这一屏**只负责显示，不改存档** —— 否则重建界面就会重复发奖励。
##
## 【自主决定】记录 02-009 的待定项①问的是"账号经验按时长还是按表现发放"，
## 用户没答。我先按**一局表现**发放（房间数 + 击杀数），理由与公式见
## `SaveData.run_exp_reward()`。改公式只改那一个函数。

## 【task-67 / `Design/18 §8.4`】本屏的 BGM = `settle`（结算/局末）。
## ⚠ **不能用"子类同名成员覆盖"** —— GDScript 禁止成员遮蔽（实测 `--check-only` 直接
##    `Parse Error: The member "bgm_key" already exists in parent class MenuScreen.`）。
##    ⇒ 改成在 `_ready()` 里**先把 key 改掉、再调 `super._ready()`** —— 父类 `_ready()`
##    里才 `Bgm.play_key(bgm_key)`，所以顺序必须是这样（反过来会先播 `menu` 再切 `settle`）。
func _ready() -> void:
	bgm_key = &"settle"
	super._ready()

func _build() -> void:

	var r := App.last_run
	var rooms := int(r.get("rooms", 0))
	var kills := int(r.get("kills", 0))
	var exp := int(r.get("exp", 0))
	var currency := int(r.get("currency", 0))
	var levels := int(r.get("levels_gained", 0))
	var account_level := int(r.get("account_level", 1))
	# 【`D-195`】一局可能跨多个大关（打完 Boss 直接续关）⇒ 结算要交代"走到第几关"，
	# 否则一局打过两关时"到达房间 9"看起来像 bug。旧记录没有这个键 ⇒ 默认 1（第 1 关）。
	var stage := int(r.get("stage", 1))

	add_title("本局结束", 28.0)

	var i := 0
	const TOP := 84.0
	_add_stat(i, "到达大关", "%d / %d" % [stage, Levels.MAX_STAGE], Palette.PLAYER_HILIGHT, TOP)
	i += 1
	_add_stat(i, "到达房间", "%d" % (rooms + 1), Palette.PLAYER_HILIGHT, TOP)
	i += 1
	_add_stat(i, "击杀", "%d" % kills, Palette.PLAYER_HILIGHT, TOP)
	i += 1
	_add_stat(i, "获得经验", "+%d" % exp, Palette.BULLET_MAIN, TOP)
	i += 1
	_add_stat(i, "高级货币", "+%d" % currency, Palette.HIT_GOLD, TOP)
	i += 1

	# 【`D-274`】角色局外经验（与上面的"获得经验/账号等级"是两套：那个是账号等级，这个角色）
	var char_exp := int(r.get("character_exp", 0))
	var char_gain := int(r.get("character_levels_gained", 0))
	var char_lv := int(r.get("character_level", 1))
	if char_exp > 0:
		if char_gain > 0:
			_add_stat(i, "角色经验", "+%d   Lv.%d → %d 升级！" % [char_exp, char_lv - char_gain, char_lv],
				Palette.PORTAL_LIGHT, TOP)
		else:
			_add_stat(i, "角色经验", "+%d" % char_exp, Palette.PORTAL_LIGHT, TOP)
		i += 1

	if levels > 0:
		_add_stat(i, "账号等级", "%d → %d  升级！" % [account_level - levels, account_level],
			Palette.PLAYER_MID, TOP)
	else:
		_add_stat(i, "账号等级", "%d" % account_level, Palette.TERRAIN_LIGHT, TOP)
	i += 1

	add_button_row(
		["再来一局", "返回大厅"],
		[
			func() -> void: App.start_run(),
			func() -> void: App.goto_lobby(),
		],
		250.0)

func _add_stat(index: int, name: String, value: String, color: Color, top: float) -> void:
	var y := row_y(index, top)
	var l := UiKit.label(name, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	add_rect(l, Rect2(200.0, y, 100.0, 16.0))
	var v := UiKit.label(value, UiKit.SIZE_SMALL, color)
	add_rect(v, Rect2(310.0, y, 200.0, 16.0))

func _on_back() -> void:
	App.goto_lobby()
