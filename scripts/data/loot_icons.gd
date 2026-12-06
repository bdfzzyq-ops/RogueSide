class_name LootIcons
extends RefCounted

## 【`D-311`】金币 / 材料 的专属图标（用户 2026-10-24：「为金币、材料单独制作新的素材，
##   第一关材料为废弃物资，像是卷皱的铁片一样」）。
##
## 口径：
##   - 图标是**资源**，`ItemPickup` 只负责画；⛔ 不要在 `_draw()` 里 if 关号硬编码文件名。
##   - 材料按大关换图：第 1 关 = 废弃物资（卷皱铁片）；没有登记的大关 ⇒ 返回 null，
##     调用方退回「色块 + 首字」老口径（⛔ 不要拿第 1 关的图顶替，那会让后续关卡看起来一样）。
const GOLD: Texture2D = preload("res://assets/sprites/loot_gold.png")
const MAT_SCRAP: Texture2D = preload("res://assets/sprites/loot_mat_scrap.png")
## 【`D-318`】第二关：木乃伊碎块（绷带布片 + 碎骨）
const MAT_MUMMY: Texture2D = preload("res://assets/sprites/loot_mat_mummy.png")

## 大关号 → 材料图标（只登记做过的；缺省 = null ⇒ 老口径）
const MAT_BY_STAGE: Dictionary = {
	1: MAT_SCRAP,
	2: MAT_MUMMY,
}

## 大关号 → 材料名（第 1 关叫「废弃物资」，其余先叫「材料」）
const MAT_NAME_BY_STAGE: Dictionary = {
	1: "废弃物资",
	2: "木乃伊碎块",
}

static func gold() -> Texture2D:
	return GOLD

static func material(stage: int) -> Texture2D:
	return MAT_BY_STAGE.get(stage, null)

static func material_name(stage: int) -> String:
	return String(MAT_NAME_BY_STAGE.get(stage, "材料"))
