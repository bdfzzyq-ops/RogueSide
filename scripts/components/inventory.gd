class_name Inventory
extends Node

## ============================================================================
## 背包（25 格）—— **只装装备**（`Design/02-角色与成长.md` 02-019 ④/⑥ + §⑩ D/F）
## ============================================================================
##
## 【容量 25（5×5）的出处】`DECISIONS.md` **`D-65`**（用户 2026-10-09 裁决：「**左右并列，
##   屏幕左半边是这个 5*5 表格，右边则是 5*5 的背包，背包改为 25 格**」）。
##   ⚠ 它**覆盖** `Design/02-019` 的旧口径「容量 24 格（8 列 × 3 行）」 ⇒ **25 为现行真值**，
##   界面的 `InventoryScreen.BAG_COLS/BAG_ROWS = 5/5` 必须与本常量一致（有断言钉住）。
##
## 【D-39 最需要写死的一条】**背包不能装武器和消耗品（手持物）**：
##   `accepts()` 判 `category == ARMOR`；`add()` 的**第一行**就再判一次。
##   **两层保险是刻意的** —— 只在调用方判，调用方一多必然漏（拾取、界面、将来的奖励发放都是调用方）。
##
## 【为什么 `items` 不保证紧凑】`remove()` 会把格子置 `null` 而不是塌缩数组：
##   格子下标 = 界面上的位置，塌缩会让"我选中的第 7 格"突然变成别的东西。
##   ⇒ 遍历一律 `for i in capacity`，**不要用 while 找空格**（§⑨D）。

signal changed
## ④.7 的「丢弃」出口：关卡层接它生成地面可拾取物
signal item_dropped(index: int, item: EquipmentData)

const DEFAULT_CAPACITY: int = 25

var items: Array[EquipmentData] = []
var capacity: int = DEFAULT_CAPACITY
## 选中式交互的当前格（④.5 的"与选中格交换"、⑤ 的"选中后 Enter"都依赖它）
var selected_index: int = 0

func _ready() -> void:
	_ensure_size()

# ---------------------------------------------------------------- 查询

## **只有装备（ARMOR）能进背包**。武器与消耗品（手持物）一律拒收（§⑩ D-1/D-2）。
func accepts(item: EquipmentData) -> bool:
	return item != null and item.category == EquipmentData.Category.ARMOR

## 已用格数（`null` 不算占位）
func used_count() -> int:
	var n := 0
	for i in capacity:
		if i < items.size() and items[i] != null:
			n += 1
	return n

func is_full() -> bool:
	return first_empty() < 0

## 第一个空格的下标；全满返回 -1
func first_empty() -> int:
	for i in capacity:
		if i >= items.size() or items[i] == null:
			return i
	return -1

func get_at(index: int) -> EquipmentData:
	if index < 0 or index >= items.size():
		return null
	return items[index]

# ---------------------------------------------------------------- 增删

## 入包。**第一行就是 `accepts()` 拒收**（双层保险的第一层在这里，第二层在 `can_add` 调用方）。
func add(item: EquipmentData) -> bool:
	if not accepts(item):
		return false
	_ensure_size()
	var slot := first_empty()
	if slot < 0:
		return false
	items[slot] = item
	changed.emit()
	return true

func remove(item: EquipmentData) -> bool:
	if item == null:
		return false
	for i in capacity:
		if i < items.size() and items[i] == item:
			items[i] = null
			changed.emit()
			return true
	return false

## 【`D-174` 拖拽换位】背包内两格互换（`to` 可以是空格）。越界 / 同一格返回 `false`。
## ⚠ 只动位置、不动数量：格子数恒定（`_ensure_size()` 保证 `items.size() == capacity`）。
func move_at(from: int, to: int) -> bool:
	_ensure_size()
	if from == to or from < 0 or to < 0 or from >= items.size() or to >= items.size():
		return false
	var tmp: EquipmentData = items[from]
	items[from] = items[to]
	items[to] = tmp
	changed.emit()
	return true

## 把选中格里的东西与地面上的交换（④.5：**只对装备成立**，背包里没有别的类别）
func swap_with_ground(index: int, ground_item: EquipmentData) -> EquipmentData:
	if not accepts(ground_item):
		return null
	_ensure_size()
	if index < 0 or index >= capacity:
		return null
	var old := items[index]
	items[index] = ground_item
	changed.emit()
	return old

## 丢弃选中格（或指定格）：先发信号让**关卡层**生成地面物，再从背包里清掉
func drop(index: int) -> EquipmentData:
	var item := get_at(index)
	if item == null:
		return null
	items[index] = null
	item_dropped.emit(index, item)
	changed.emit()
	return item

# ---------------------------------------------------------------- 内部

func _ensure_size() -> void:
	while items.size() < capacity:
		items.append(null)
	while items.size() > capacity:
		items.pop_back()

## 【task-13】新一局清空背包（`game.gd::_start_run()` 调）。
## **保持格子数组长度 = `capacity`**（每格置 `null`，不塌缩），与 `remove()` 同一条口径：
## 格子下标 = 界面上的位置，塌缩会让选中格指向别的东西。
func reset() -> void:
	_ensure_size()
	for i in items.size():
		items[i] = null
	selected_index = 0
	changed.emit()
