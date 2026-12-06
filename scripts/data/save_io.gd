class_name SaveIO
extends RefCounted

## ============================================================================
## 存档文件读写（设置档与游戏存档共用）
## ============================================================================
##
## 【为什么单独抽出来】设置档和游戏存档都需要"原子写入 + 损坏兜底"，
## 两套各写一遍必然有一套会漏掉某个边界情况。抽出来只做一次、只测一次。
##
## 【Record 08-001 的两条硬要求】
##   第 4 点：**写入要原子化** —— 先写临时文件再替换，避免写到一半崩溃导致存档损坏。
##            "玩家丢档 = 致命差评"。
##   第 3 点：读档失败要有**兜底** —— 备份旧档 + 重建新档，**绝不能直接崩**。

const TMP_SUFFIX := ".tmp.tres"
const BAK_SUFFIX := ".bak"

## 原子写入 `user://` 下的资源。
##
## 步骤：写 .tmp → 旧档退成 .bak → .tmp 改名成正式档。
## 任何一步崩掉都能从 .bak / .tmp 恢复，不会出现"存档没了"。
##
## ⚠ **临时档也必须以 `.tres` 结尾**：`ResourceSaver` 是**靠扩展名**挑序列化器的，
## 传 `.tmp` 会直接以 `ERR_FILE_CANT_WRITE(15)` 失败（踩过一次，报错信息完全看不出原因）。
static func write_atomically(res: Resource, path: String) -> bool:
	var tmp := path + TMP_SUFFIX
	var bak := path + BAK_SUFFIX

	var err := ResourceSaver.save(res, tmp)
	if err != OK:
		push_error("[SaveIO] 写临时档失败（%d）：%s" % [err, tmp])
		return false

	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		push_error("[SaveIO] 打不开目录：%s" % path.get_base_dir())
		return false

	var file := path.get_file()
	var tmp_file := tmp.get_file()
	var bak_file := bak.get_file()

	if dir.file_exists(file):
		if dir.file_exists(bak_file):
			dir.remove(bak_file)
		if dir.rename(file, bak_file) != OK:
			push_error("[SaveIO] 旧档备份失败：%s" % file)
			return false

	if dir.rename(tmp_file, file) != OK:
		# 改名失败：把 .bak 放回去，宁可保留旧档也不能让玩家空手
		push_error("[SaveIO] 正式档替换失败：%s" % file)
		if dir.file_exists(bak_file):
			dir.rename(bak_file, file)
		return false

	return true

## 坏档备份。加时间戳，避免第二次损坏把第一次的证据覆盖掉。
static func backup_corrupt(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var target := "%s.corrupt-%s" % [path.get_file(), stamp]
	if dir.rename(path.get_file(), target) != OK:
		push_warning("[SaveIO] 坏档备份失败，将直接覆盖：%s" % path)

## 是否存在可用的备份档（读档失败时可以提示玩家"已从备份恢复"）
static func has_backup(path: String) -> bool:
	return FileAccess.file_exists(path + BAK_SUFFIX)
