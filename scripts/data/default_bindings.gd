class_name DefaultBindings
extends RefCounted

## ============================================================================
## 输入动作的默认绑定
## ============================================================================
##
## 【为什么是"快照"而不是"在代码里抄一份默认键码"】
## 默认绑定的**唯一事实来源是 `project.godot`**。
## 如果在代码里再抄一份，两边一旦不一致（改了 project.godot 忘了改代码），
## 玩家点"恢复默认"会恢复成**错误的东西**，而且很难发现。
##
## 所以这里在**第一次需要时**把 `InputMap` 的当前状态拍一张快照；
## "恢复默认" = 回滚到这张快照。代码里不重复任何键码。
##
## ⚠ 前提：快照必须在**玩家覆盖被应用之前**拍。
## `SettingsData._apply_keybinds()` 会先调 `DefaultBindings.events_for()`，
## 而那次调用顺手完成快照 —— 顺序天然正确。

## 支持自定义键位的 action，顺序 = 设置界面里的显示顺序。
## 【自主决定】只收"玩的时候要按的键"；`switch_character` 是原型专用、`ui_*` 归引擎管，都不收。
## 【C25/C26 追加】`pause`（ESC，局内暂停）与 `dev_mode`（F12，开发者模式）也走同一套机制 ——
## 走 `DefaultBindings` 才有"恢复默认"可回滚，硬编码键码的键位是回不去的。
## 【task-13】`inventory`（B，装备 / 背包）同样走这套机制。
## 【H1 / task-22】`reload`（R，换弹）同样走这套机制。
## 【task-35 / T1】`drop`（**Q**，丢弃）也纳入 —— 它是**玩的时候要按的键**（在装备栏里按），
## 不纳入就回不了默认（硬编码键位 = 玩家改坏了恢复不回来）。
## 【task-36 / U1】`use_item`（**Z**，使用手持物）同理纳入。
## 【task-43 / P3】`secondary_fire`（**鼠标右键**，次要开火）同样纳入。
## ⇒ **当前 16 条**。
## ⚠ **`restart` 保留在清单里，但默认无任何键位**（用户 2026-10-09 裁决：「重开不再用键位，
## 挪进 ESC 暂停菜单里」）—— 保留条目是为了设置界面仍能给它绑手柄 / 将来重绑；
## 功能入口 = 暂停菜单第 4 项「重新开始本局」。**不要**把 R 绑回来（会与 `reload` 同时触发）。
const ALL := [
	&"move_up", &"move_down", &"move_left", &"move_right",
	&"fire", &"reload", &"dash", &"swap_weapon", &"interact", &"restart",
	&"pause", &"dev_mode", &"inventory", &"drop", &"use_item", &"secondary_fire",
]

## 给玩家看的名字。【自主决定】Record 没给中文名，这里按操作语义命名。
const LABELS := {
	&"move_up": "向上移动",
	&"move_down": "向下移动",
	&"move_left": "向左移动",
	&"move_right": "向右移动",
	&"fire": "攻击",
	&"reload": "换弹",
	&"dash": "位移",
	&"swap_weapon": "切换武器",
	&"interact": "交互 / 拾取",
	&"restart": "重开一局",
	&"pause": "暂停",
	&"dev_mode": "开发者模式",
	&"inventory": "装备 / 背包",
	&"drop": "丢弃",
	&"use_item": "使用手持物",
	&"secondary_fire": "次要开火",
}

static var _snapshot: Dictionary = {}
static var _captured: bool = false

## 拍快照（幂等）。第一次调用时记录 InputMap 的原始状态。
static func ensure_captured() -> void:
	if _captured:
		return
	_captured = true
	for action in ALL:
		var list: Array = []
		if InputMap.has_action(action):
			for ev in InputMap.action_get_events(action):
				list.append(ev.duplicate())
		_snapshot[action] = list

## 某个 action 的默认事件列表（返回副本，调用方可以随便改）
static func events_for(action: StringName) -> Array:
	ensure_captured()
	var out: Array = []
	for ev in _snapshot.get(action, []):
		out.append((ev as InputEvent).duplicate())
	return out

## 快照里有没有这个 action（用于判断"这个动作是否支持自定义"）
static func has(action: StringName) -> bool:
	ensure_captured()
	return _snapshot.has(action)

static func label_for(action: StringName) -> String:
	return String(LABELS.get(action, String(action)))
