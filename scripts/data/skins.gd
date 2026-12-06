class_name Skins
extends RefCounted

## ============================================================================
## 角色皮肤注册表（`D-209` / `D-210`）
## ============================================================================
##
## 皮肤 = **一套帧表根目录 + 一张立绘**；染发改衣由 `t209_skins.py` 离线生成，
## 发色 / 体型逐像素不变（`g19` 钉住）。
##
## 【契约】
## - `LIST[skin_id]` 的字段：`char`（角色 id）/ `name`（显示名）/ `anim`（帧表根目录）/
##   `portrait`（立绘路径）。⛔ 加皮肤只加一行，不要在 UI 里写死职业名。
## - `<char>_base` = 默认外观（`assets/animframes`），**不进抽奖池**。
## - 抽奖池 = `pool()`（只含非 base 的皮肤）。

const LIST: Dictionary = {
	&"ranger_base": {
		"char": &"ranger", "name": "默认",
		"anim": "res://assets/animframes",
		"portrait": "res://assets/portraits/portrait_ranger.png",
	},
	&"samurai_base": {
		"char": &"samurai", "name": "默认",
		"anim": "res://assets/animframes",
		"portrait": "res://assets/portraits/portrait_samurai.png",
	},
	# 【`D-235`】法师：帧表仍是全体共用的 `assets/animframes`（Q34：三职业还没有各自的动作图），
	# 立绘暂借游侠那张（同一张共用素材 ⇒ 大厅里和游侠长得一样，等 Q34 出图才分得开）。
	&"mage_base": {
		"char": &"mage", "name": "默认",
		"anim": "res://assets/animframes",
		"portrait": "res://assets/portraits/portrait_ranger.png",
	},
	&"ranger_jk": {
		"char": &"ranger", "name": "校园 JK",
		"anim": "res://assets/animframes_jk",
		"portrait": "res://assets/portraits/portrait_ranger_jk.png",
	},
	&"samurai_lace": {
		"char": &"samurai", "name": "蕾丝忍者",
		"anim": "res://assets/animframes_lace",
		"portrait": "res://assets/portraits/portrait_samurai_lace.png",
	},
}


static func has(skin_id: StringName) -> bool:
	return LIST.has(skin_id)


static func info(skin_id: StringName) -> Dictionary:
	return LIST.get(skin_id, {})


static func display_name(skin_id: StringName) -> String:
	return String(info(skin_id).get("name", "默认"))


static func char_of(skin_id: StringName) -> StringName:
	return info(skin_id).get("char", &"")


static func anim_root(skin_id: StringName) -> String:
	return String(info(skin_id).get("anim", "res://assets/animframes"))


static func portrait_path(skin_id: StringName) -> String:
	return String(info(skin_id).get("portrait", ""))


## 可抽到的皮肤（⛔ 不含 `<char>_base`）。
static func pool() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in LIST.keys():
		if not String(id).ends_with("_base"):
			out.append(id)
	return out


## 某角色的默认皮肤 id。
static func base_of(char_id: StringName) -> StringName:
	return StringName(String(char_id) + "_base")


## 某角色可选的皮肤（含默认）。
static func for_character(char_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in LIST.keys():
		if char_of(id) == char_id:
			out.append(id)
	return out


## 当前装备的皮肤：存档里没有 / 没拥有 / 角色对不上 ⇒ 回默认。
static func equipped_from(save: SaveData, char_id: StringName) -> StringName:
	if save == null:
		return base_of(char_id)
	var raw: Variant = save.equipped_skins.get(char_id, &"")
	var id := StringName(raw) if raw != null else &""
	if has(id) and char_of(id) == char_id and save.owned_skins.has(id):
		return id
	return base_of(char_id)
