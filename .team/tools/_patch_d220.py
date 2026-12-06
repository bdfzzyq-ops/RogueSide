# -*- coding: utf-8 -*-
"""D-220：开发者模式改成「每种敌人一个 + 地上摆全部装备」。
用户原话（2026-10-20）：「f12 开发者模式中，每种敌人应当生成一个而非复数个，
每种装备都应该出现在地上，武器也是，现在只有两个随机装备」。
"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def p(rel):
    return os.path.join(ROOT, rel)


def rw(rel, pairs):
    path = p(rel)
    s = io.open(path, encoding='utf-8', newline='\n').read()
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    io.open(path, 'w', encoding='utf-8', newline='\n').write(s)
    print('patched', rel)


# ---------- 1. _build_dev_room：改布局 + 去掉「每种外壳摆 3 个」那排 ----------
rw('scripts/level/game.gd', [(
    """	# 站在房间下沿中间：正对上方那一排武器
	player.global_position = Vector2(arena_size.x * 0.5, arena_size.y * 0.84)
	player.reset_for_new_room()

	_spawn_dev_pickups()
	_spawn_dev_item_samples()
	_spawn_dev_dummies()
	_spawn_dev_goblins()          # 【task-42 / G1-D】8 个变体（4 型 × 2 族）全摆出来
""",
    """	# 站在房间最下沿中间（`D-220`：下面多了 5 排装备，原来 0.84 会站在装备上）
	player.global_position = Vector2(arena_size.x * 0.5, arena_size.y * 0.94)
	player.reset_for_new_room()

	_spawn_dev_pickups()
	_spawn_dev_item_samples()
	_spawn_dev_armor_grid()       # 【`D-220`】5 套 × 13 部位 = 65 件全部摆地上
	_spawn_dev_goblins()          # 【`D-220`】9 个敌型，**每种一个**
""")])

# ---------- 2. 手持物 / 装备样品那排挪到 0.52（原 0.72 让给装备网格） ----------
rw('scripts/level/game.gd', [(
    """func _spawn_dev_item_samples() -> void:
	if player == null or player.loadout == null:
		return
	var y := arena_size.y * 0.72""",
    """func _spawn_dev_item_samples() -> void:
	if player == null or player.loadout == null:
		return
	# 【`D-220`】0.62（武器排）与 0.70（装备网格首排）之间只剩这一条缝 ⇒ 挪到 0.52
	var y := arena_size.y * 0.52""")])

# 原「装备 2 件」结束，改成只剩注释（装备网格接管）；先删掉这段两件样品
rw('scripts/level/game.gd', [(
    """	# 装备 2 件（两个部位、两种品质：看得到占位色块与入包流程）
	var specs: Array = [[&"slot_helmet", 0], [&"slot_chest", 2]]
	for i in specs.size():
		var spec: Array = specs[i]
		var armor := EquipmentData.make_armor(spec[0], int(spec[1]))
		var ap := ItemPickup.new()
		ap.name = "ArmorPickup_%d" % i
		ap.setup(armor, ItemPickup.DEFAULT_RADIUS)
		entities.add_child(ap)
		ap.global_position = Vector2(x0 + gap * 1.5 + float(i) * gap, y)
""",
    """	# 【`D-220`】原来这里只摆 2 件装备（头盔 0 / 胸甲 2）当样品 —— 用户要求
	# 「每种装备都应该出现在地上」⇒ 改成整套网格 `_spawn_dev_armor_grid()`（65 件）。
	# ⛔ 别再在这里加零散样品：两处都摆会让"地上有几件装备"变成不唯一的数。
""")])

# ---------- 3. _spawn_dev_dummies：整个函数删掉（被 _spawn_dev_goblins 的"每型一个"取代） ----------
rw('scripts/level/game.gd', [(
    """## 摆全部敌人类型，每种一排木桩。
## 【`Design/19 §3.4 #2`】场景集合**从注册表推导**（不再是一个写死的 2 元素数组）⇒
## 注册表里加一个外壳，这里自动多一排；顺序稳定（按注册表声明序）。
func _spawn_dev_dummies() -> void:
	const PER_TYPE := 3
	const COL_GAP := 132.0
	var scenes := _unique_enemy_scenes()
	for ti in scenes.size():
		var total := float(PER_TYPE - 1) * COL_GAP
		var x0 := arena_size.x * 0.5 - total * 0.5
		var y := arena_size.y * (0.18 + 0.14 * float(ti))
		for i in PER_TYPE:
			_spawn_dev_dummy(scenes[ti], Vector2(x0 + float(i) * COL_GAP, y))

""",
    """## 【`D-220`】原来这里按"行为外壳"每种摆 **3 个**木桩（`PER_TYPE := 3`）。
## 用户要求「每种敌人应当生成一个而非复数个」⇒ 整段删除，改由 `_spawn_dev_goblins()`
## 按**敌型**（9 型，含 Boss）各摆 1 个。⛔ 别把"每型 3 个"加回来。

""")])

# ---------- 4. _spawn_dev_goblins：变体 → 敌型，每种一个 ----------
rw('scripts/level/game.gd', [(
    """## 【task-42 / G1-D】把 **8 个哥布林变体**（4 型 × 2 族）全摆出来（用户要求"开发者模式里也要有"）。
##
## 【为什么单独一排在 `_spawn_dev_dummies()` 下面】木桩排是"按场景类型摆 2 种"；
## 这一排是"按**变体**摆 8 种"（`EnemyTypeData.all_variants()` 是唯一事实源，**不写死**）⇒
## 以后加皮肤/加敌型，这里**自动多摆一个**。
## ⚠ **仍是木桩口径**（`dummy = true`、不接 `_on_enemy_died`）⇒ **不参与"清空开门"**。
""",
    """## 【task-42 / G1-D → `D-220` 改口径】**每个敌型摆 1 个**木桩（9 型，含 2 个 Boss）。
##
## 【`D-220` 用户原话 2026-10-20】「f12 开发者模式中，每种敌人应当生成一个而非复数个」
##   ⇒ 从"按变体摆 11 个（4 型 × 2 族 + 3 木乃伊）"改成"按**敌型**摆 9 个"：
##   一个型只出现一次，玩家一眼能数清"这一局有哪些敌人"。
##   ⚠ 皮肤（`_yellow` / `_deep`）不再各摆一个 —— 皮肤是同一型的换色，不是新敌人。
##   事实源仍是 `EnemyTypeData.all_types()`（**不写死**）⇒ 加型自动多摆一个。
## ⚠ **仍是木桩口径**（`dummy = true`、不接 `_on_enemy_died`）⇒ **不参与"清空开门"**。
""")])

rw('scripts/level/game.gd', [(
    """func _spawn_dev_goblins() -> void:
	var variants := EnemyTypeData.all_variants()
	if variants.is_empty():
		return
	const COL_GAP := 150.0
	const ROW_H := 110.0
	const PER_ROW := 4
	var total := float(PER_ROW - 1) * COL_GAP
	for i in variants.size():
		var variant: StringName = variants[i]
		var scene := enemy_scene_for_variant(variant)
		if scene == null:
			continue
		var e := scene.instantiate() as EnemyBase
		# ⚠ `dummy` 必须在 `add_child()` **之前**设：`_ready()` 里会读它决定要不要进 AI 分支
		e.dummy = true
		e.variant_id = variant
		e.apply_type_hurt_radius()          # `D-107`：按变体把受击框形状复制一份
		e.name = "DevGoblin_%s" % variant
		entities.add_child(e)
		var col := i % PER_ROW
		var row := i / PER_ROW
		var x0 := arena_size.x * 0.5 - total * 0.5
		e.global_position = Vector2(x0 + float(col) * COL_GAP,
			arena_size.y * 0.26 + float(row) * ROW_H)
""",
    """func _spawn_dev_goblins() -> void:
	var types := EnemyTypeData.all_types()
	if types.is_empty():
		return
	const COL_GAP := 150.0
	const ROW_H := 110.0
	const PER_ROW := 5
	var total := float(PER_ROW - 1) * COL_GAP
	var x0 := arena_size.x * 0.5 - total * 0.5
	var placed := 0
	for type_id in types:
		var scene := enemy_scene_for_type(type_id)
		if scene == null:
			continue                    # 没有外壳的型显式跳过（⛔ 不随便挑一个）
		var skins := EnemyTypeData.skins_for(type_id)
		var skin: StringName = skins[0] if not skins.is_empty() else &"yellow"
		var variant := EnemyTypeData.variant_id(type_id, skin)
		var e := scene.instantiate() as EnemyBase
		# ⚠ `dummy` 必须在 `add_child()` **之前**设：`_ready()` 里会读它决定要不要进 AI 分支
		e.dummy = true
		e.variant_id = variant
		# 【`D-220`】Boss 素材是 96×96 单帧（`_spawn_boss()` 里也是这句）⇒ 这里同样得改，
		# 否则方向层按 48 算 hframes，会把一张图当成 12 帧切开发抖。
		if EnemyTypeData.is_boss(type_id):
			e.dir_frame_w = 96
		e.apply_type_hurt_radius()          # `D-107`：按变体把受击框形状复制一份
		e.name = "DevGoblin_%s" % type_id
		entities.add_child(e)
		var col := placed % PER_ROW
		var row := placed / PER_ROW
		e.global_position = Vector2(x0 + float(col) * COL_GAP,
			arena_size.y * 0.14 + float(row) * ROW_H)
		placed += 1
""")])

# ---------- 5. 新增 _spawn_dev_armor_grid（插在 _spawn_dev_item_samples 之后） ----------
rw('scripts/level/game.gd', [(
    """## 【`D-220`】原来这里只摆 2 件装备（头盔 0 / 胸甲 2）当样品 —— 用户要求
## 「每种装备都应该出现在地上」⇒ 改成整套网格 `_spawn_dev_armor_grid()`（65 件）。
## ⛔ 别再在这里加零散样品：两处都摆会让"地上有几件装备"变成不唯一的数。
""",
    """## 【`D-220`】原来这里只摆 2 件装备（头盔 0 / 胸甲 2）当样品 —— 用户要求
## 「每种装备都应该出现在地上」⇒ 改成整套网格 `_spawn_dev_armor_grid()`（65 件）。
## ⛔ 别再在这里加零散样品：两处都摆会让"地上有几件装备"变成不唯一的数。

## 【`D-220` 用户原话】「每种装备都应该出现在地上」⇒ **5 套 × 13 部位 = 65 件**全摆出来。
## 品质统一 0（普通）：这里要的是"看得到每一件长什么样"，不是"看品质"（品质靠铁匠/掉落）。
## 布局：一排 = 一套（13 列 × 104px），5 排往下排；玩家出生点已挪到 0.94 让位。
func _spawn_dev_armor_grid() -> void:
	var sets := ArmorSet.builtin()
	if sets.is_empty():
		return
	const GAP := 104.0
	const ROW_STEP := 36.0
	var cols: int = SlotIds.ARMOR.size()
	var x0 := arena_size.x * 0.5 - float(cols - 1) * GAP * 0.5
	var y0 := arena_size.y * 0.70
	for si in sets.size():
		for k in cols:
			var slot: StringName = SlotIds.ARMOR[k]
			var armor := EquipmentData.make_armor(slot, 0, null, sets[si].id)
			var ap := ItemPickup.new()
			ap.name = "DevArmor_%d_%s" % [si, slot]
			ap.setup(armor, ItemPickup.DEFAULT_RADIUS)
			entities.add_child(ap)
			ap.global_position = Vector2(x0 + float(k) * GAP, y0 + float(si) * ROW_STEP)
""")])

print('dev room rewritten')
