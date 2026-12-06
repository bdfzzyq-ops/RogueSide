## 【`D-294`】物品级特效表（挂在**单件装备**上的效果，与套装档位效果是两件事）。
##
## 套装档位效果在 `ArmorSet.tiers[...].effect_id`（按件数触发）；
## 这里的特效挂在 `EquipmentData.effect_id` 上（穿上就生效，和件数无关）。
## ⛔ 文案只在这里写一份，界面/工具提示都从 `ItemEffects.text()` 取。
##
## 目前已用：
## · `summon_goblin` —— 哥布林王王冠：攻击时召唤一只友方哥布林小怪（`D-294`）
class_name ItemEffects extends RefCounted

const SUMMON_GOBLIN: StringName = &"summon_goblin"

const TEXTS: Dictionary = {
	SUMMON_GOBLIN: "攻击时召唤一只友方哥布林小怪（战士/射手/法师/祭祀）；穿满哥布林 5 件套时小怪全属性 +75%、上限 2 只",
}

## 人类可读的效果说明；未知 id 返回空串（界面据此决定要不要加这一行）。
static func text(effect_id: StringName) -> String:
	return String(TEXTS.get(effect_id, ""))


static func has(effect_id: StringName) -> bool:
	return TEXTS.has(effect_id)
