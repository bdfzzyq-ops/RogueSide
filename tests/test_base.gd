class_name TestBase
extends Node


## ============================================================================
## 无头自动验收测试
## ============================================================================
##
## 【运行】
##   Godot_console.exe --headless --path "工程目录" res://tests/auto_test.tscn
## 全部通过时进程退出码 0，有失败为 1（可直接挂 CI）。
##
## 【为什么值得写】游戏 bug 大量集中在**时序**上，而时序错误读代码看不出来。
## 之前横版时期"一次挥砍结算十几次伤害"就是这套测试抓出来的。
##
## 【无头环境的限制与对策】
## 没有真实鼠标 → 用 player.aim_override 覆写瞄准方向（见 player.gd 的说明）。
## 没有渲染     → 不测任何视觉，只测行为与数值。

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const MELEE_SCENE: PackedScene = preload("res://scenes/enemy_melee.tscn")
const RANGED_SCENE: PackedScene = preload("res://scenes/enemy_ranged.tscn")
const BULLET_SCENE: PackedScene = preload("res://scenes/bullet.tscn")

## 固定种子：游戏里 run_seed 是 randi()（每局房间不同，这是对的），
## 但测试必须可复现，所以钉死一个。
const TEST_SEED: int = 20261008

var main: GameController
var player: PlayerController
var entities: Node2D
var bullets: Node2D

var checks: int = 0
var failures: int = 0


func _has_focusable(node: Node) -> bool:
	for child in node.get_children():
		if child is Control and (child as Control).focus_mode == Control.FOCUS_ALL:
			return true
		if _has_focusable(child):
			return true
	return false

## 设置界面里某一行的**右侧控件**（按左侧标签文字找）。
## `add_setting_row()` 的排版是「先 Label、后控件」，所以是"标签的下一个兄弟"。

func _setting_control(screen: Node, row_text: String) -> Control:
	var kids := screen.get_children()
	for i in kids.size():
		var l := kids[i] as Label
		if l != null and l.text == row_text and i + 1 < kids.size():
			return kids[i + 1] as Control
	return null

## A1：设置界面的开关 / 档位**点击后必须刷新控件显示**。
##
## 【为什么这条测试非写不可】这个 bug 的形态就是"数据变了、界面不变"：
## 如果只断言 `SettingsData` 的值，这种 bug 会**跑绿** —— 这正是它一直没被发现的原因。
## 所以下面每条都同时断言「值变了」+「控件显示也变了」+「显示与值一致」。

func _shake_peak(trauma: float) -> float:
	var t := minf(trauma, GameController.SHAKE_CAP)
	return t * t * GameController.SHAKE_PIXELS * main._shake_scale()

## 每帧重新注入 trauma 并采样 offset，返回单轴最大绝对值（集成验证用）

func _sample_shake_peak(trauma: float, level: int) -> float:
	App.settings.screen_shake_level = level
	main._reset_shake()
	var peak := 0.0
	for i in 24:
		main._on_player_fired(trauma)
		await _wait_process(1)
		peak = maxf(peak, maxf(absf(main.camera.offset.x), absf(main.camera.offset.y)))
	return peak

## 验收⑤：连射**不叠加**（Bug 1）。
##
## 这里每帧都注入一次 trauma —— 比真实射速（冲锋枪 0.075s/发）**更极端**。
## 旧实现是累加 `minf(_shake + shake, 6.0)`：按这个注入频率早就顶到上限 6.0，
## 而新实现是 `maxf`，所以 `_shake` 必须**恒等于该武器的 shake 值**。

func _check_camera_room_corners(tag: String) -> void:
	var camera: Camera2D = main.camera
	# zoom = 1（`main.tscn`，D-02）⇒ 1 世界单位 = 1 视口像素
	var vp := camera.get_viewport_rect().size / camera.zoom
	var half := vp * 0.5
	var room_lo := Vector2(camera.limit_left, camera.limit_top)
	var room_hi := Vector2(camera.limit_right, camera.limit_bottom)
	var centre_lo := room_lo + half      # 屏幕中心允许的最小值
	var centre_hi := room_hi - half      # 屏幕中心允许的最大值
	_check("C32 %s：房间比视口大（限位真的会被触发）" % tag,
		room_hi.x - room_lo.x > vp.x and room_hi.y - room_lo.y > vp.y,
		"房间=%s..%s 视口=%s" % [str(room_lo), str(room_hi), str(vp)])

	# ── 中部：跟随 ──
	var mid := (room_lo + room_hi) * 0.5
	player.global_position = mid
	player.velocity = Vector2.ZERO
	main._reset_shake()                  # 清残留 offset + `reset_smoothing()` 直接落位
	await _wait_process(8)
	var c_mid := camera.get_screen_center_position()
	_check("C32 %s 中部：屏幕中心 = 玩家位置（跟随，不是钉死）" % tag,
		c_mid.distance_to(mid) <= 1.5, "center=%s 玩家=%s" % [str(c_mid), str(mid)])

	# ── 四角：贴边夹紧 ──
	var corners := [
		["左上", Vector2(room_lo.x, room_lo.y)],
		["右上", Vector2(room_hi.x, room_lo.y)],
		["左下", Vector2(room_lo.x, room_hi.y)],
		["右下", Vector2(room_hi.x, room_hi.y)],
	]
	for entry in corners:
		var label: String = entry[0]
		var corner: Vector2 = entry[1]
		player.global_position = corner
		player.velocity = Vector2.ZERO
		main._reset_shake()
		await _wait_process(8)

		var want: Vector2 = corner.clamp(centre_lo, centre_hi)
		var got := camera.get_screen_center_position()
		_check("C32 %s %s：屏幕中心 = 夹紧值（不越界）" % [tag, label],
			got.distance_to(want) <= 1.5,
			"center=%s want=%s 玩家=%s" % [str(got), str(want), str(corner)])
		_check("C32 %s %s：限位真的生效（屏幕中心明显偏离玩家）" % [tag, label],
			got.distance_to(corner) > 100.0,
			"center=%s 玩家=%s" % [str(got), str(corner)])

		# 独立第二证据：本帧真实渲染的世界范围
		var visible := Rect2(-get_viewport().get_canvas_transform().origin, vp)
		_check("C32 %s %s：视野不露出房间外" % [tag, label],
			visible.position.x >= room_lo.x - 1.5
			and visible.position.y >= room_lo.y - 1.5
			and visible.end.x <= room_hi.x + 1.5
			and visible.end.y <= room_hi.y + 1.5,
			"visible=%s 房间=%s..%s" % [str(visible), str(room_lo), str(room_hi)])

# ================================================================ C30 判定 ≤ 视觉
## C30 / `DECISIONS.md` D-28 / `Design/01` 01-003 修法 A：近战有**两处判定 > 视觉**。
##   ① `MeleeHitbox` 最远 `0.36 + 0.72 = 1.08 × melee_range`（武士刀 73.4px vs 刀光 68px）
##   ② 消弹幕扇形角 `melee_arc_deg × 0.5 + 12°`（视觉 120° vs 判定 144° = 120%）
## 修法 A = **收判定**（不是放大刀光，判定绝不许超过视觉）。本用例把两条都钉住。

func _is_cell_multiple(r: Rect2, cell: float) -> bool:
	return is_zero_approx(fmod(r.position.x, cell)) and is_zero_approx(fmod(r.position.y, cell)) \
		and _is_cell_multiple_size(r, cell)

## 只查尺寸（不看位置）

func _is_cell_multiple_size(r: Rect2, cell: float) -> bool:
	return is_zero_approx(fmod(r.size.x, cell)) and is_zero_approx(fmod(r.size.y, cell))

## 贴图的"文件名 宽×高"（断言失败时打日志用）

func _tex_size(t: Texture2D) -> String:
	if t == null:
		return "null"
	return "%s %d×%d" % [t.resource_path.get_file(), t.get_width(), t.get_height()]

# ================================================================ M1（D-68）立体感 A/B
## **A = 环境光遮蔽（AO）接地暗带** + **B = 影子「偏移 + 双层」**（用户 2026-10-09 裁决「AB先做」）。
##
## 参数表出处：`美术规范.md` **§7.6.10.1 / §7.6.10.2**（影子，含 8 条验收）与
## **§7.7.9.1 / §7.7.9.5**（AO，含 6 条验收）。
##
## 【为什么每条都要数字】"立体感"是观感，但参数是**定值**：偏移 `(4,7)`、两层曲线、
## AO `1px` / `OUTLINE@0.40`。一旦漂移，画面会悄悄变脏（影子跟着本体飞、AO 与 1px 接缝
## 叠成"描边加粗"、`TERRAIN_DARK` 做 AO 直接不可见）—— 而"看着还行"永远发现不了。

func _sample_screen_deltas(cam: Camera2D, frames: int) -> Dictionary:
	var raw: Array[Vector2] = []
	Input.action_press("move_right")
	for i in frames:
		await _wait(1)
		raw.append(player.global_position - cam.get_screen_center_position())
	Input.action_release("move_right")
	# 稳定段：前 10 帧是起步（加速）阶段，不参与统计
	var out: Dictionary = {}
	for i in range(11, raw.size()):
		var d := raw[i] - raw[i - 1]
		out[Vector2(snappedf(d.x, 0.001), snappedf(d.y, 0.001))] = true
	return out

## 【task-35 / T1】背包 + 装备两片区的**丢弃**（Q / 拖出 / 右键）+ 丢出后的**抛物线**。
##
## 【四条负向（任务书）】
## ① 丢弃后**不在背包**；② 地面物**不与玩家重叠**；③ **总数守恒**（不许复制）；
## ④ ⚠ `selected_pane == PANE_EQUIP` 时**不得把 `selected` 当背包下标**（文件头点明的老坑）。

func _first_mouse_button(action: StringName) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventMouseButton:
			return (ev as InputEventMouseButton).button_index
	return 0

## 有几把武器声明了次要模式（本轮只该有 `spear` 一把）

func _secondary_count() -> int:
	var n := 0
	for id: String in WeaponLibrary.all_ids():
		if WeaponLibrary.create(id).has_secondary():
			n += 1
	return n

## 发一个鼠标按键事件（验"界面内右键 = 丢弃、不是次要开火"）

func _send_mouse_button(button: int, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

## 【task-44 / G1-第一组】每型都用**自己那份** 8 方向素材 + 第二组**显式标注未实现**。

func _count_enemies_by_class(only: Array[String] = []) -> Dictionary:
	var melee := 0
	var ranged := 0
	for c in entities.get_children():
		var e := c as EnemyBase
		if e == null:
			continue
		var key := ""
		if not e.variant_id.is_empty():
			key = EnemyTypeData.scene_key_of_type(EnemyTypeData.type_of(e.variant_id))
		elif e.is_in_group(EnemyBase.RANGED_SCENE_MARKER):
			key = "ranged"
		elif e.is_in_group(EnemyBase.MELEE_SCENE_MARKER):
			key = "melee"
		if key == "melee":
			melee += 1
		elif key == "ranged":
			ranged += 1
	var out: Dictionary = {"melee": melee, "ranged": ranged}
	if only.has("melee"):
		out = {"melee": melee}
	elif only.has("ranged"):
		out = {"ranged": ranged}
	return out

## 取某个 `func <名字>(` 的**函数体代码**（按缩进界定：函数体 = `func` 行之后仍然缩进的行）。
## ⚠ 不用行号：本工程的行号已经漂移多次（`roles/code.md §39.4` 的提醒）。
## ⚠ **整行注释被剥掉**：函数体内常常写着"改前是 `is_ranged` 二选一"这类说明，
## 不剥的话结构断言会被**自己的注释**判红（假红）。

func _func_code(path: String, func_header: String) -> String:
	var lines := FileAccess.get_file_as_string(path).split("\n")
	var body := ""
	var inside := false
	for i in lines.size():
		var line := lines[i]
		if not inside:
			if line.begins_with(func_header):
				inside = true
			continue
		# 函数体结束：出现一个**顶格的非空行**（下一个 `func` / 注释块 / 常量声明）
		if line.strip_edges().length() > 0 and not line.begins_with("\t") and not line.begins_with(" "):
			break
		var stripped := line.strip_edges()
		if stripped.is_empty() or stripped.begins_with("#"):
			continue
		body += line + "\n"
	return body

## 读源码文本，**剥掉注释行**后统计子串命中（用来断言"代码里不再出现某个常量"——
## 直接搜全文会被文档注释里的"旧写法已删"说明命中，那是假红）。

func _code_hits_outside_comments(path: String, needles: Array) -> Array[String]:
	var out: Array[String] = []
	for raw in FileAccess.get_file_as_string(path).split("\n"):
		var line := String(raw).strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		for n in needles:
			if line.contains(String(n)):
				out.append(String(n))
	return out

## 【R-1】**从源码里数出** `GoblinData` 到底有几个静态助手（不信任何转述的数字）。
## 返回顺序 = 文件声明序；只认 `static func <名字>(`（剥掉注释行 ⇒ 不会数到说明文字里的名字）。

func _goblin_helper_names() -> Array[String]:
	var out: Array[String] = []
	for raw in FileAccess.get_file_as_string("res://scripts/data/goblin_data.gd").split("\n"):
		var line := String(raw).strip_edges()
		if line.is_empty() or line.begins_with("#") or not line.begins_with("static func "):
			continue
		var name_part := line.substr("static func ".length())
		var idx := name_part.find("(")
		if idx > 0:
			out.append(name_part.substr(0, idx).strip_edges())
	return out

## 【R-1】权威的 **14 个**名字（`Design/14` 与既有测试的引用面；顺序 = `goblin_data.gd` 声明序）。
## ⚠ 这个清单是**双向**契约：任一**被删**（旧引用面崩）或**被加**（口径又要重数）都会让断言变红。

func _goblin_expected_helper_names() -> Array[String]:
	return [
		"all_types", "skins_for", "variant_id", "all_variants", "all_boss_variants",
		"type_of", "skin_of", "scene_key_of", "display_name_of", "is_boss",
		"behavior_implemented", "behavior_note", "height_of", "radius_of",
	]

## 递归深比较两个 `Dictionary` / `Array`（浅比较 `==` 对嵌套容器在 GDScript 里不可靠）

func _dict_deep_equal(a: Variant, b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		var da: Dictionary = a
		var db: Dictionary = b
		if da.size() != db.size():
			return false
		for k in da.keys():
			if not db.has(k) or not _dict_deep_equal(da[k], db[k]):
				return false
		return true
	if a is Array and b is Array:
		var aa: Array = a
		var ba: Array = b
		if aa.size() != ba.size():
			return false
		for i in aa.size():
			if not _dict_deep_equal(aa[i], ba[i]):
				return false
		return true
	if a is float or b is float:
		return is_equal_approx(float(a), float(b))
	return a == b

## ============================================================================
## 【task-47】祭祀 / 法师真实行为 + `DamageKind`（LASER）+ `D-107` 敌方判定 ≥ 视觉
## ============================================================================
## ⚠ 本组**只认运行时事实**，不认数据表/场景字面量（组长 `task-15` ② 点名的四种假通过写法）：
##   · 判定半径**只**读 `Hurtbox/CollisionShape2D` 的 `shape.radius`（**不是**根下那个 = `Body`）；
##   · 视觉高基准**写死 `D-89`① 的字面值 44/40/42/42/96**，⛔ **不用 `height_of()` 当基准**
##     （否则 warrior 写 r=18（直径 36 ≥ 旧 height 34）也会过 —— 那是本任务最危险的假通过）。

func _spawn_enemy_variant(scene: PackedScene, pos: Vector2, variant: StringName) -> EnemyBase:
	var e := scene.instantiate() as EnemyBase
	e.variant_id = variant
	entities.add_child(e)          # _ready() 在这里跑（会按 variant 设判定半径）
	e.global_position = pos
	return e

## 【task-51】暴击率：13 把**显式**写入 + ⭐**引擎真的消费到**（不是只看字段）。

func _find_bag_index(item: EquipmentData) -> int:
	if item == null or player.inventory == null:
		return -1
	for i in player.inventory.capacity:
		if player.inventory.get_at(i) == item:
			return i
	return -1

## 背包里第一个空格的下标（-1 = 没有空格）

func _find_empty_bag_index() -> int:
	for i in player.inventory.capacity:
		if player.inventory.get_at(i) == null:
			return i
	return -1

## 场上某个 `ItemPickup`（按装备本体比对；不是按名字 —— 名字可能重复）

func _find_ground_item(item: EquipmentData) -> ItemPickup:
	for c in entities.get_children():
		var p := c as ItemPickup
		if p != null and p.item == item:
			return p
	return null



func _first_untrusted(actions: Dictionary) -> StringName:
	for a in actions:
		if not PlayerController.is_dir_sheet_trusted(a):
			return a
	return &""

## 【task-34 测试侧】某个节点有没有读 `HeldWeapon` 的姿态？
## 便宜的静态检查：判定/刀光节点的脚本里不该出现 `held_weapon` 字样。

func _node_reads_held_pose(root: Node, node_name: String) -> bool:
	var n := root.get_node_or_null("AimPivot/" + node_name)
	if n == null:
		return false
	for s in [n.get_script()]:
		if s != null and String(s.source_code).contains("held_weapon"):
			return true
	return false

## 【task-33 测试侧】期望的帧表：按"**方向表（仅已校验动作）→ 南向单表**"**独立算一遍**
##（不调产品的私有取表函数 —— "同源同错"是这类断言最容易失效的原因）。
## ⚠ 方向表**不是"文件在就是对的"**：`ANIM_MULTIDIR_ACTIONS` 之外的动作只认南向单表
##（实测过一整批 56 张数量齐、8 个方向全都是正面朝向 —— 哈希各不相同也没用）。

func _expect_anim_sheet(action: StringName, dir: StringName) -> Texture2D:
	if PlayerController.is_dir_sheet_trusted(action):
		var p := "%s/%s/%s.png" % [PlayerController.ANIM_DIR_ROOT, action, dir]
		if ResourceLoader.exists(p):
			return load(p) as Texture2D
	if dir != PlayerController.DIR_FRAME_NAMES[PlayerController.ANIM_FALLBACK_DIR_FRAME]:
		return null
	var s := String(PlayerController.ANIM_PATHS_DEFAULT[action])
	if ResourceLoader.exists(s):
		return load(s) as Texture2D
	return null

## 【task-33 测试侧】造一张合成帧表（从已有图集裁一段 ⇒ 宽 = `frames × 64`）。
## 【为什么要它】"按方向取表"这条链路不该等"多方向素材到货"才能验证。

func _make_sheet(frames: int) -> Texture2D:
	var base := load("res://assets/sprites/spr_player_8dir.png") as Texture2D
	var img := base.get_image().get_region(Rect2i(0, 0, 64 * frames, 64))
	return ImageTexture.create_from_image(img)

# ================================================================ task-11 / B4 武器图标 + 拾取高亮
## task-11：① 武器图标（16×16、**按 id 取图**）用于地面拾取物与 HUD 槽位；
## ② 手持武士刀（`weapon_katana_held.png`，与 `gun_poly` 互斥、挂点口径 `centered=false` + `offset=(−8,−4)`）；
## ③ 拾取物 **只有 idle / active 两态**，边界严格 = `pickup_radius`（与 `game.gd::try_pickup` 同源）。
##
## 【为什么这些断言"看得见"却仍然必须写成自动断言】图标/高亮都是**视觉**产物，
## 截图只能证明"某一帧好看"；把"哪把武器 → 哪张图""什么距离 → 哪个状态""脉冲频率/范围"
## 钉成数字，才能在以后换素材/改半径时立刻发现回归。

func _first_bullet() -> Node2D:
	for b in _bullets():
		return b
	return null

## 离某点最近的子弹（**不能取"容器里第一发"** —— 上一次测试留下的子弹还活着，会取错）

func _nearest_bullet(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for b in _bullets():
		var d := b.global_position.distance_to(pos)
		if d < best_d:
			best = b
			best_d = d
	return best

## 场上全部子弹（`Bullets` 容器下的 `Bullet` 实例；子弹**没有**入分组，所以按类型取）

func _bullets() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for child in bullets.get_children():
		var b := child as Bullet
		if b != null and not b.is_queued_for_deletion():
			out.append(b)
	return out

# ================================================================ task-13 / C27 装备栏 + 背包
## ① `inventory` = B 开 / 关 + **冻结玩法**。
## 【为什么这条必须有】`Design/02-019 §⑤` 的硬口径是"**复用 C25 暂停的同一套冻结通路，
## 不要写第二套暂停**"；而 `D-44` 又要求"暂停态按 B 无反应"。两条都只能靠实测证明：
## 光看"界面建出来了"完全区分不出"世界冻住了没有"。

func _cell_button_at(node: Node, rect: Rect2) -> Button:
	if node == null:
		return null
	for child in node.get_children():
		var b := child as Button
		if b != null and b.position.is_equal_approx(rect.position) \
				and b.size.is_equal_approx(rect.size):
			return b
	return null

## 往视口投一个"左键按下 + 抬起"（走完整 GUI 命中测试）。
## 【为什么要真投事件】无头环境没有真实鼠标，但 `Viewport.push_input()` 的 GUI 命中测试
## **与渲染无关** —— 它能证明"这个位置上没有控件接管输入"（`selected` 一动不动）。

func _click_at(pos: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		get_viewport().push_input(ev)
		await _wait(1)

## ⑥ 拾取**三条专线各走各的路**（武器 → 武器槽 / 手持物 → `slot_held` / 装备 → 背包）
## + **D-47 负向三件套**（第 4 件：槽仍 3 / 背包仍 0 / 地面仍在）+ 暂停态按 B 无反应。

static func _rect_inside_circle(rect: Rect2, center: Vector2, radius: float, tol: float) -> bool:
	var corners: Array[Vector2] = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		Vector2(rect.position.x, rect.end.y),
		rect.end,
	]
	for corner in corners:
		if corner.distance_to(center) > radius + tol:
			return false
	return true

# ================================================================ J1 / task-24 掉落数据层
## `Design/05-001`「📌 掉落定值总览」+ `D-53`~`D-61` 的**纯数据 / 纯函数**验收（第一片）。
## ⚠ 本片只验到"抽档 + 内容规则 + 金币区间"；**掉落发放与金币/材料的地面拾取是第二片**，
## 所以这里**不碰场景树**（掉落是随机抽样，只有纯函数才能在几千次里验证统计性质）。

func _count_loot_kind(kind: int) -> int:
	var n := 0
	for p in _collected_items():
		if p.loot_kind == kind:
			n += 1
	return n

## 场上的血药个数（`EquipmentData.make_held()` 的 id = `proto_held`）

func _count_potions() -> int:
	var n := 0
	for p in _collected_items():
		if p.item != null and p.item.is_held():
			n += 1
	return n

## 逐元素近似比较两个浮点数组（**不用 `==`**：`Array[float]` 与字面量数组的类型不同）

static func _floats_eq(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if not is_equal_approx(float(a[i]), float(b[i])):
			return false
	return true


static func _in_range(v: int, lo: int, hi: int) -> bool:
	return v >= lo and v <= hi

## 普通怪金币掷 `n` 次，返回出现过的**不同数值个数**（用来证明"均匀随机、不是固定值"）

static func _distinct_gold(rng: RandomNumberGenerator, n: int) -> int:
	var seen: Dictionary = {}
	for i in n:
		seen[LootLibrary.roll_gold(LootTable.SourceKind.NORMAL, rng)] = true
	return seen.size()

# ================================================================ 工具
## 造一个**真实**按键事件并走完整输入管线（按一下：按下 → 投递 → 抬起 → 投递）。
##
## 【为什么不直接用 `Input.action_press`】它是"轮询式"输入状态，
## 不会调用任何 `_unhandled_input` —— 暂停 / 开发者模式 / 交互都是事件式的，
## 用它测等于没测。`Input.parse_input_event` 会把事件推给整条输入管线。
##
## `keycode` 与 `physical_keycode` **都**要设：本工程的 `pause`/`dev_mode`/`interact`
## 绑的是物理键码，而引擎内置的 `ui_cancel` 绑的是普通键码（ESC）。
## 只设一个的话，另一套匹配会静默失败。
##
## 【`flush_buffered_events` 不能省】默认 `use_accumulated_input = true`，
## 事件会被攒到下一帧才派发 —— 那样"按下/抬起"可能挤在同一帧里，
## 中间状态读出来就是不确定的。这里立即投递，让每一步都可复现。

func _press_key(code: int) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _wait(1)

## 某个动作的第一个键盘键码（0 = 没有键盘绑定）

func _first_keycode(action: StringName) -> int:
	for ev in InputMap.action_get_events(action):
		var k := ev as InputEventKey
		if k != null:
			return k.physical_keycode if k.physical_keycode != 0 else k.keycode
	return 0

## 菜单里全部按钮的文案（按场景树顺序）

func _button_texts(node: Node) -> Array:
	var out: Array = []
	_collect_button_texts(node, out)
	return out

## 菜单里有没有**任意一个 Label 的文案包含** `needle`。
## 【用途】H1 的暂停菜单提示行（"重开本局在菜单里"）是 `Label` 不是 `Button`，
## `_button_texts()` 看不到它 —— 而"提示行有没有同步"正是本轮要防的漂移（旧的写着"R 重开"）。

func _any_label_contains(node: Node, needle: String) -> bool:
	for child in node.get_children():
		var l := child as Label
		if l != null and l.text.contains(needle):
			return true
		if _any_label_contains(child, needle):
			return true
	return false


func _collect_button_texts(node: Node, out: Array) -> void:
	for child in node.get_children():
		var b := child as Button
		if b != null:
			out.append(b.text)
		_collect_button_texts(child, out)

## 点一个按钮（按文案找）。返回是否找到。
## 【为什么用 `pressed.emit()` 而不是模拟鼠标】无头环境没有真实鼠标，
## 而且这样测的正是"按钮连的回调对不对"这件事本身。

func _press_button(node: Node, text: String) -> bool:
	for child in node.get_children():
		var b := child as Button
		if b != null and b.text == text:
			b.pressed.emit()
			return true
		if _press_button(child, text):
			return true
	return false

## 场上全部地面武器

func _collected_pickups() -> Array[WeaponPickup]:
	var out: Array[WeaponPickup] = []
	for child in entities.get_children():
		var p := child as WeaponPickup
		if p != null:
			out.append(p)
	return out

## 场上全部木桩怪

func _dummy_enemies() -> Array[EnemyBase]:
	var out: Array[EnemyBase] = []
	for child in entities.get_children():
		var e := child as EnemyBase
		if e != null and e.dummy:
			out.append(e)
	return out

## 玩家两个武器槽里的武器 id（空槽跳过）

func _equipped_ids() -> Array[String]:
	var out: Array[String] = []
	for w in player.weapons.weapons:
		if w != null:
			out.append(w.id)
	return out

## 避开掩体柱的选点。
## 直接照抄一个坐标很可能正好落在柱子里，怪物会被卡住 ——
## 表现为"AI 不动"，但其实是测试自己选点不对。沿垂直方向找空位。
## 避开掩体柱，并夹进可玩区域。
## 余量按"墙厚 + 最大实体半径"算：只夹 70 的话，敌人会卡在墙里（墙厚就有 64）。
## clearance 更大时保证四周有足够助跑距离，测速度必须用大的。

func _safe_pos(x: float, y: float, clearance: float = 30.0) -> Vector2:
	const EDGE := 90.0
	x = clampf(x, EDGE, main.ARENA_W - EDGE)
	for offset in [0.0, -60.0, 60.0, -120.0, 120.0, -180.0, 180.0]:
		var p := Vector2(x, y + offset)
		if p.y < EDGE or p.y > main.ARENA_H - EDGE:
			continue
		var blocked := false
		for rect in main.pillars:
			if rect.grow(clearance).has_point(p):
				blocked = true
				break
		if not blocked:
			return p
	return Vector2(x, clampf(y, EDGE, main.ARENA_H - EDGE))


func _place_player(pos: Vector2, clearance: float = 30.0) -> void:
	# 自动避开掩体柱。直接照抄坐标很容易正好落在柱子里或紧贴柱子，
	# 表现是"速度被碰撞清零 / 原地卡住"，看起来像移动坏了，其实是测试选点不对。
	# clearance 更大时保证四周有足够助跑距离，测速度必须用大的。
	player.global_position = _safe_pos(pos.x, pos.y, clearance)
	player.velocity = Vector2.ZERO
	player.state = PlayerController.State.MOVE
	player.health.reset()
	await _wait(8)


func _clear_enemies() -> void:
	for child in entities.get_children():
		if child is EnemyBase:
			entities.remove_child(child)
			child.queue_free()
	main.enemies_alive = 0


func _spawn_enemy(scene: PackedScene, pos: Vector2) -> EnemyBase:
	var enemy := scene.instantiate() as EnemyBase
	entities.add_child(enemy)          # _ready 在这里跑，health 之后才存在
	enemy.global_position = pos
	return enemy


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

## 造一个"真实"的鼠标滚轮事件（按下 + 抬起）并立刻投递，走完整输入管线。
## 【为什么不用 `Input.action_press`】滚轮是**事件式**的：只有 `parse_input_event`
## 才能证明 `project.godot` 里那个 `button_index` 真的被引擎认成这个动作。

func _wheel(index: int) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = index
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _wait(1)

## 某个动作当前绑了哪些鼠标键（读**运行时** InputMap，含玩家覆盖）

func _mouse_buttons_of(action: StringName) -> Array:
	var out: Array = []
	for ev in InputMap.action_get_events(action):
		var mb := ev as InputEventMouseButton
		if mb != null:
			out.append(mb.button_index)
	return out

## 在场上放一件地面武器（复用 `WeaponPickup`，与开发者模式摆的完全同一种对象）

func _spawn_pickup(w: WeaponData, pos: Vector2) -> WeaponPickup:
	var p := WeaponPickup.new()
	p.setup(w, GameController.PICKUP_RADIUS)
	entities.add_child(p)              # `_ready()` 在这里跑（入分组 + 首绘）
	p.global_position = pos
	return p

## 场上全部地面**装备 / 手持物**（`ItemPickup`）—— 与 `_collected_pickups()`（武器）是
## **两条独立专线**：武器走 `WeaponHolder`、装备进背包、手持物进 `slot_held`。

func _collected_items() -> Array[ItemPickup]:
	var out: Array[ItemPickup] = []
	for child in entities.get_children():
		var p := child as ItemPickup
		if p != null and not p.is_queued_for_deletion():
			out.append(p)
	return out

## 在场上放一件地面装备 / 手持物（与开发者模式的样品是同一种对象）

func _spawn_item(item: EquipmentData, pos: Vector2) -> ItemPickup:
	var p := ItemPickup.new()
	p.setup(item, ItemPickup.DEFAULT_RADIUS)
	entities.add_child(p)              # `_ready()` 在这里跑（入分组 + 首绘）
	p.global_position = pos
	return p

## 场上地面武器的 id 列表（断言失败时用来打日志）

func _ground_ids() -> Array[String]:
	var out: Array[String] = []
	for p in _collected_pickups():
		if p.weapon != null:
			out.append(p.weapon.id)
	return out

## 等**渲染帧**（`_process`）而不是物理帧。
## 镜头震动在 `game.gd::_process` 里更新，用物理帧等有可能读到的还是上一帧的 offset。

func _wait_process(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(label: String, ok: bool, extra: String = "") -> void:
	checks += 1
	if ok:
		print("  PASS  %s" % label)
	else:
		failures += 1
		print("  FAIL  %s   %s" % [label, extra])
