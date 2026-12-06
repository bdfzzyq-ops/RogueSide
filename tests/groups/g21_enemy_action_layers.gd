extends TestBase

## 【D-211 / D-213】测试组 g21_enemy_action_layers —— 敌人**动作层**契约
##
## 锁死三件事：
## ① 动作层文件齐全（`<变体>/<动作>/<方向>.png`）且**帧数 = 图宽 / 48**（`EnemyBase` 自动推 `hframes`）；
## ② `deep` 皮肤 = `yellow` 的**调色映射**产物（同相对路径、同尺寸、颜色不同、只含调色板色）；
## ③ 缺动作层 ⇒ 退静态（不崩、不空白）。
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=g21_enemy_action_layers`
## ⚠ 本组只读素材 + 只读数据，**不改任何游戏状态**（最后一个用例会收尾 `_start_run()`）。

const GROUP_ID := &"g21_enemy_action_layers"

const DIR_ROOT := "res://assets/goblin8dir"

## 每个动作的**设计帧数**（`Design/14 §3`：idle 4 / walk 6 / hurt 4 / dead 6；attack|cast 6 见 `Design/21 §1.5`）
const FRAMES_OF := {
	&"idle": 4,
	&"walk": 6,
	&"hurt": 4,
	&"dead": 6,
	&"attack": 6,
	&"cast": 6,
}

## 已整套重出的变体 → 它的动作名（祭司用 `cast`，其余 `attack`）
const FULL_SETS := {
	&"warrior_yellow": &"attack",
	&"mummy_warrior_yellow": &"attack",
	&"mummy_archer_yellow": &"attack",
	&"mummy_priest_yellow": &"cast",
}

## 弓手还差 `dead/`（8 方向）与 `walk/south-east`（`D-211` 遗留，等额度补）。
## ⛔ 这里**显式记账**而不是"默默放过"：回归时若缺得更多，测试立刻红。
const ARCHER_YELLOW := &"archer_yellow"
const ARCHER_KNOWN_GAPS := ["dead/south", "dead/south-east", "dead/east", "dead/north-east",
	"dead/north", "dead/north-west", "dead/west", "dead/south-west", "walk/south-east"]

## `deep` 皮肤从 `yellow` 派生（`D-213`）
const DEEP_BASES := ["warrior", "archer", "mage", "shaman", "boss_goblin_king"]


func run_all() -> void:
	await _test_action_files_and_frames()
	await _test_deep_derived_from_yellow()
	await _test_missing_action_falls_back()


## ① 动作层文件 + 帧数
func _test_action_files_and_frames() -> void:
	print("[D-211：动作层文件与帧数]")
	var missing: Array[String] = []
	var bad_width: Array[String] = []
	for variant in FULL_SETS.keys():
		var atk: StringName = FULL_SETS[variant]
		for action in [&"idle", &"walk", &"hurt", &"dead", atk]:
			for d in PlayerController.DIR_FRAME_NAMES:
				var path := "%s/%s/%s/%s.png" % [DIR_ROOT, variant, action, d]
				if not FileAccess.file_exists(path):
					missing.append("%s/%s/%s" % [variant, action, d])
					continue
				var img := Image.load_from_file(ProjectSettings.globalize_path(path))
				if img == null:
					missing.append("%s/%s/%s(读不出)" % [variant, action, d])
					continue
				var want := int(FRAMES_OF[action]) * 48
				if img.get_width() != want or img.get_height() != 48:
					bad_width.append("%s/%s/%s=%dx%d(应 %dx48)"
						% [variant, action, d, img.get_width(), img.get_height(), want])
	_check("① 4 个整套变体 × 5 动作 × 8 方向 = 160 张齐全（缺 %d：%s）"
		% [missing.size(), str(missing.slice(0, 6))], missing.is_empty())
	_check("① 帧数 = 图宽 / 48（idle 4 / walk 6 / hurt 4 / dead 6 / attack|cast 6；不合 %d 张：%s）"
		% [bad_width.size(), str(bad_width.slice(0, 6))], bad_width.is_empty())

	# 弓手：整套重出过，但 `dead` 8 方向 + `walk/south-east` 缺（等额度补，见 `BOARD` T7-1）
	var archer_missing: Array[String] = []
	for action in [&"idle", &"walk", &"hurt", &"dead", &"attack"]:
		for d in PlayerController.DIR_FRAME_NAMES:
			var p := "%s/%s/%s/%s.png" % [DIR_ROOT, ARCHER_YELLOW, action, d]
			if not FileAccess.file_exists(p):
				archer_missing.append("%s/%s" % [action, d])
	var unexpected: Array[String] = []
	for m in archer_missing:
		if not ARCHER_KNOWN_GAPS.has(m):
			unexpected.append(m)
	_check("① 弓手缺口 == `D-211` 已知清单（实缺 %d / 已知 %d；多出的：%s）"
		% [archer_missing.size(), ARCHER_KNOWN_GAPS.size(), str(unexpected)],
		unexpected.is_empty())
	_check("① 弓手**已有** idle/walk/hurt/attack 四层（不能连这些都没有）",
		FileAccess.file_exists("%s/%s/idle/south.png" % [DIR_ROOT, ARCHER_YELLOW])
		and FileAccess.file_exists("%s/%s/walk/south.png" % [DIR_ROOT, ARCHER_YELLOW])
		and FileAccess.file_exists("%s/%s/hurt/south.png" % [DIR_ROOT, ARCHER_YELLOW])
		and FileAccess.file_exists("%s/%s/attack/south.png" % [DIR_ROOT, ARCHER_YELLOW]))


## ② `deep` = `yellow` 的调色映射
func _test_deep_derived_from_yellow() -> void:
	print("[D-213：deep 皮肤由 yellow 调色派生]")
	# ⛔ 不在这里重复"⊆ 调色板"的检查：42 色单源在 `scripts/data/palette.gd`，
	# 越界审计由 `tools/verify_assets.py`（`tools/palette_io.read_palette()`）跑，
	# 本组只证明"deep 是 yellow 的派生、尺寸一致、确实换过色"。
	var missing: Array[String] = []
	var size_bad: Array[String] = []
	var same: Array[String] = []
	var checked := 0
	for base in DEEP_BASES:
		var ydir := "%s/%s_yellow" % [DIR_ROOT, base]
		var ddir := "%s/%s_deep" % [DIR_ROOT, base]
		var yfiles := _png_relpaths(ydir)
		for rel in yfiles:
			var ip := "%s/%s" % [ydir, rel]
			var op := "%s/%s" % [ddir, rel]
			if not FileAccess.file_exists(op):
				missing.append("%s/%s" % [base, rel])
				continue
			var iy := Image.load_from_file(ProjectSettings.globalize_path(ip))
			var io := Image.load_from_file(ProjectSettings.globalize_path(op))
			if iy == null or io == null:
				missing.append("%s/%s(读不出)" % [base, rel])
				continue
			if iy.get_size() != io.get_size():
				size_bad.append("%s/%s %s≠%s" % [base, rel, iy.get_size(), io.get_size()])
			if iy.get_data() == io.get_data():
				same.append("%s/%s" % [base, rel])
			checked += 1
	_check("② 5 个基型 × 全部 yellow 帧 = deep 同路径齐全（查了 %d 张，缺 %d：%s）"
		% [checked, missing.size(), str(missing.slice(0, 6))], missing.is_empty())
	_check("② deep 与 yellow **同尺寸**（不合 %d：%s）"
		% [size_bad.size(), str(size_bad.slice(0, 6))], size_bad.is_empty())
	_check("② deep 确实换过色（与 yellow 逐字节全同的帧数 %d，应为 0）" % same.size(), same.is_empty())


## ③ 缺动作层 ⇒ 退静态
func _test_missing_action_falls_back() -> void:
	print("[D-211：缺动作层退静态]")
	main._start_run()
	await _wait(2)
	var e := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn") as PackedScene,
		Vector2(430.0, 260.0), &"archer_yellow")
	await _wait(2)

	# 静态：任何变体都能取到（退回老素材）
	var static_ok := e.dir_sheet_for(&"archer_yellow", &"south") != null
	_check("③ 静态帧可取（`<变体>/<方向>.png`）", static_ok)

	# `deep` 与 `yellow` 同帧数：动作层能取到，且两者路径不同
	var ysheet := e.dir_sheet_for(&"warrior_yellow", &"south", &"dead")
	var dsheet := e.dir_sheet_for(&"warrior_deep", &"south", &"dead")
	_check("③ `deep` 的 `dead` 动作层能取到（不是只会取 yellow）", dsheet != null)
	_check("③ `deep` 与 `yellow` 取到的是两份不同贴图",
		ysheet != null and dsheet != null and ysheet.resource_path != dsheet.resource_path,
		"%s ｜ %s" % [ysheet.resource_path if ysheet else "<null>",
			dsheet.resource_path if dsheet else "<null>"])

	# 不存在的动作 ⇒ **回退旧层静态**（`Design/21 §1.8` 明文：素材可陆续到、零破坏）
	var legacy := "%s/%s/south.png" % [DIR_ROOT, ARCHER_YELLOW]
	var none := e.dir_sheet_for(&"archer_yellow", &"south", &"no_such_action")
	_check("③ 不存在的动作名 ⇒ 回退旧层静态（不是 null、也不崩）",
		none != null and none.resource_path == legacy,
		"%s" % (none.resource_path if none != null else "<null>"))
	# 弓手 `dead` 缺 ⇒ 同样回退静态（`D-211` 已知缺口；补上后这条会红 ⇒ 那时改断言）
	var archer_dead := e.dir_sheet_for(&"archer_yellow", &"south", &"dead")
	_check("③ 弓手 `dead` 缺 ⇒ 回退静态（补帧后本断言要改成动作层路径）",
		archer_dead != null and archer_dead.resource_path == legacy,
		"%s" % (archer_dead.resource_path if archer_dead != null else "<null>"))

	e.queue_free()
	await _wait(2)
	main._start_run()


## 递归列出 `root` 下所有 png 的相对路径（正斜杠）
func _png_relpaths(root: String) -> Array[String]:
	var out: Array[String] = []
	_walk_png(ProjectSettings.globalize_path(root), "", out)
	return out


func _walk_png(abs_dir: String, rel_dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(abs_dir)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		var rel := name if rel_dir == "" else "%s/%s" % [rel_dir, name]
		if d.current_is_dir():
			if not name.begins_with("."):
				_walk_png(abs_dir.path_join(name), rel, out)
		elif name.ends_with(".png"):
			out.append(rel)
		name = d.get_next()
	d.list_dir_end()
