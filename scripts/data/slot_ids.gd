class_name SlotIds
extends RefCounted

## ============================================================================
## 槽位 id 的**唯一来源**（`Design/02-角色与成长.md` 02-019 §⑩ B；`DECISIONS.md` D-39）
## ============================================================================
##
## **16 槽 = 13 装备 + 2 武器 + 1 手持物**（用户 2026-10-08 原话裁决 Q1）。
## ⚠ 术语：用户口径的「**装备**」= 这里的 **13 个部位槽**（`ARMOR`），**不是**"所有物品"。
## 常量名 `ARMOR` 按设计侧要求保留（`02-019 §⑩ F-8`），但它**不叫盔甲**、界面文案用「装备」。
##
## 【为什么顺序写死成一张表】`ALL` 的顺序 = UI 的遍历顺序（§⑩ B 末），
## `for i in SlotIds.ALL.size()` 就是装备页的格子生成顺序 ⇒ 增删部位不用改界面逻辑。
## ⚠ 【task-26 / `D-64`】屏幕**位置**已经不靠顺序推：5×5 外圈的 `(列,行)` 另立映射表
## `InventoryScreen.SLOT_CELL`（顺序与坐标解耦）—— 本表**顺序不变**，位置由映射表决定。
## 所以这里**不**用"拼接常量"生成 `ALL`（GDScript 的常量拼接易踩坑），而是逐行写明、
## 再用 `validate()` 把三者的一致性钉住（测试也会调它）。

## 武器槽（2）。⚠ **真相不在这里** —— 武器永远存在 `WeaponHolder.weapons[0..1]`，
## 这两个 id 只是"槽位的名字"（`Loadout` 收到武器时**转交**、不复制）。
const WEAPON: Array[StringName] = [
	&"slot_weapon_main",
	&"slot_weapon_off",
]

## 装备槽（13）。⚠ 命名规则 `slot_<左右>_<部位>`（旧的 `slot_hand_l` 写法**已作废**）。
const ARMOR: Array[StringName] = [
	&"slot_helmet",
	&"slot_glasses",
	&"slot_mask",
	&"slot_chest",
	&"slot_hips",
	&"slot_left_hand",
	&"slot_right_hand",
	&"slot_left_arm",
	&"slot_right_arm",
	&"slot_left_leg",
	&"slot_right_leg",
	&"slot_left_foot",
	&"slot_right_foot",
]

## 手持物槽（1）。**它只是入口**：真实数据是 `Loadout.held_items`（容量 3，见 §⑩ C）。
const HELD: StringName = &"slot_held"

## 全部 16 槽，顺序 = `WEAPON` → `ARMOR` → `HELD`（= UI 顺序）
const ALL: Array[StringName] = [
	&"slot_weapon_main",
	&"slot_weapon_off",
	&"slot_helmet",
	&"slot_glasses",
	&"slot_mask",
	&"slot_chest",
	&"slot_hips",
	&"slot_left_hand",
	&"slot_right_hand",
	&"slot_left_arm",
	&"slot_right_arm",
	&"slot_left_leg",
	&"slot_right_leg",
	&"slot_left_foot",
	&"slot_right_foot",
	&"slot_held",
]

## 界面用的中文名（§⑩ B 表逐行）。分类标题用「装备 / 武器 / 消耗品」三词（§⑩ F-7）。
## ⚠ **task-26 / `D-64`（用户 2026-10-09）：面向玩家的名字由「手持物」改为「消耗品」**
##（用户口语；`E42` 已确认"手持物栏位"与"消耗品槽位"是同一系统）——
## **只改这一个词**：`id`（`slot_held`）、`ALL` 的顺序、`HELD_CAPACITY = 3` **一律不动**。
const LABELS: Dictionary = {
	&"slot_weapon_main": "主武器",
	&"slot_weapon_off": "副武器",
	&"slot_helmet": "头盔",
	&"slot_glasses": "眼镜",
	&"slot_mask": "面罩",
	&"slot_chest": "胸甲",
	&"slot_hips": "胯部",
	&"slot_left_hand": "左手",
	&"slot_right_hand": "右手",
	&"slot_left_arm": "左臂",
	&"slot_right_arm": "右臂",
	&"slot_left_leg": "左腿",
	&"slot_right_leg": "右腿",
	&"slot_left_foot": "左脚",
	&"slot_right_foot": "右脚",
	&"slot_held": "消耗品",
}

## 某个槽的中文名（未知槽返回原 id，不返回空串 —— 界面上宁可看到 `slot_xxx` 也不要看到空白）
static func label_for(slot_id: StringName) -> String:
	return String(LABELS.get(slot_id, String(slot_id)))

## 这个槽是不是武器槽（武器槽的真相在 `WeaponHolder`）
static func is_weapon(slot_id: StringName) -> bool:
	return WEAPON.has(slot_id)

## 这个槽是不是手持物槽
static func is_held(slot_id: StringName) -> bool:
	return slot_id == HELD

## 三者一致性自检：`ALL == WEAPON + ARMOR + [HELD]`、无重复、总数 16。
## 【为什么要有它】`ALL` 是手写表（为了顺序稳定），手写就有写漏/写重/写错序的风险；
## 这个函数让"表写坏了"在测试里立刻暴露，而不是等到 UI 少一格才发现。
static func validate() -> Array[String]:
	var problems: Array[String] = []
	if ALL.size() != 16:
		problems.append("ALL.size() = %d（应为 16）" % ALL.size())
	if WEAPON.size() != 2:
		problems.append("WEAPON.size() = %d（应为 2）" % WEAPON.size())
	if ARMOR.size() != 13:
		problems.append("ARMOR.size() = %d（应为 13）" % ARMOR.size())
	var expected: Array[StringName] = []
	expected.append_array(WEAPON)
	expected.append_array(ARMOR)
	expected.append(HELD)
	if expected.size() != ALL.size():
		problems.append("WEAPON+ARMOR+HELD = %d ≠ ALL = %d" % [expected.size(), ALL.size()])
	else:
		for i in ALL.size():
			if ALL[i] != expected[i]:
				problems.append("第 %d 项：ALL=%s ≠ 期望 %s" % [i + 1, ALL[i], expected[i]])
	var seen: Dictionary = {}
	for s in ALL:
		if seen.has(s):
			problems.append("重复槽 id：%s" % s)
		seen[s] = true
		if not LABELS.has(s):
			problems.append("缺中文名：%s" % s)
	return problems
