extends SceneTree
## ============================================================================
## task-14 / A8 独立复核：A1 设置显示刷新 / A2 拾取掉落 / A3 滚轮 / A4 木桩复活
## ============================================================================
## 【运行】
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' --script res://.team/tools/final_verify_a8.gd *> .team\tools\_test_a8_verify.log; "EXIT=$LASTEXITCODE"
## 退出码：全过 0 / 有失败 1
##
## 【设计原则】全部读**运行时对象**、**模拟真实交互**（`Button.pressed.emit()`、真发滚轮事件），
## 不读注释、不采信任何人的结论。每个数字都打印，失败原样报。
## ⚠ 不碰 `tests/**`（`code` 的排他作用域）。

const MAIN := "res://scenes/main.tscn"
const SETTINGS_SCENE := "res://scenes/settings_screen.tscn"
const WEAPON_LIB := preload("res://scripts/data/weapon_library.gd")
const CHAR_DATA := preload("res://scripts/data/character_data.gd")

const FILES := [
	"res://tests/auto_test.gd",
	"res://scripts/level/game.gd",
	"res://scripts/ui/ui_kit.gd",
	"res://scripts/ui/settings_screen.gd",
	"res://project.godot",
]

var checks := 0
var failures := 0
var app: Node = null
var main: Node = null
var player: Node2D = null
var _labels: Array = []
var _ctrls: Array = []

func _initialize() -> void:
	await _main()

func _mtime(p: String) -> String:
	var abs := ProjectSettings.globalize_path(p)
	if not FileAccess.file_exists(abs):
		return "n/a"
	var t := FileAccess.get_modified_time(abs)
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return Time.get_datetime_string_from_unix_time(t + bias, true)

func _main() -> void:
	print("========== task-14 / A8 独立复核（test owner） ==========")
	print("运行时刻 = %s" % Time.get_datetime_string_from_system(true))
	for f in FILES:
		print("  %-40s mtime %s" % [f, _mtime(f)])

	app = get_root().get_node_or_null("App")
	if app != null and app.has_method("use_test_environment"):
		app.use_test_environment()

	await _section_a1()

	var ps := load(MAIN) as PackedScene
	main = ps.instantiate()
	get_root().add_child(main)
	await _wait_phys(3)
	player = main.get_node_or_null("Entities/Player")
	if player == null:
		print("FATAL 没有玩家")
		quit(1)
		return
	var entities: Node2D = main.get_node("Entities")
	for c in entities.get_children():
		if c != player:
			entities.remove_child(c)
			c.queue_free()
	player.health.max_health = 500
	player.health.reset()

	await _section_a3()
	await _section_a2()
	await _section_a4()

	print("==================================")
	print("检查 %d 项，失败 %d 项" % [checks, failures])
	print("RESULT: %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(1 if failures > 0 else 0)

# ============================================================ A1 设置显示刷新
func _section_a1() -> void:
	print("[A1 设置开关/档位：点击后「数据变了」且「控件显示也变了」]")
	var ps := load(SETTINGS_SCENE) as PackedScene
	var scr: Node = ps.instantiate()
	get_root().add_child(scr)
	await _wait_phys(3)
	if scr.has_method("rebuild"):
		scr.rebuild()
		await _wait_phys(2)
	_scan_ui(scr)
	var rows := _map_rows()
	print("  扫描到 %d 个设置行控件：%s" % [rows.size(), str(rows.keys())])

	# ── 开关行：每一步都比对「数据 / 文字 / 颜色」
	var toggles := [
		["自动瞄准辅助", "auto_aim_enabled"],
		["显示瞄准辅助线", "show_aim_line"],
		["伤害闪白", "show_damage_flash"],
	]
	for entry in toggles:
		var name: String = entry[0]
		var field: String = entry[1]
		var btn: Control = rows.get(name)
		if btn == null or not (btn is Button):
			_check("A1 找到开关行「%s」" % name, false, "rows=%s" % str(rows.keys()))
			continue
		var b := btn as Button
		print("  ──「%s」起始：data=%s 控件=%s" % [name, str(app.settings.get(field)), b.text])
		for step in 2:
			var before: bool = app.settings.get(field)
			b.pressed.emit()                    # 模拟真实点击
			await _wait_phys(1)
			var after: bool = app.settings.get(field)
			var want_text: String = "开" if after else "关"
			var want_col: Color = Palette.PLAYER_MID if after else Palette.TERRAIN_LIGHT
			var got_col: Color = b.get_theme_color("font_color")
			print("     第%d次点击：data %s→%s ｜ 控件文字=「%s」 ｜ 控件色=%s" % [
				step + 1, str(before), str(after), b.text, str(got_col)])
			_check("A1 「%s」第%d次：数据真的翻转（%s→%s）" % [name, step + 1, str(before), str(after)], after != before)
			_check("A1 「%s」第%d次：控件文字 == 数据（期望「%s」）" % [name, step + 1, want_text], b.text == want_text, "实际「%s」" % b.text)
			_check("A1 「%s」第%d次：控件颜色也跟着变" % [name, step + 1], got_col == want_col,
				"实际 %s / 期望 %s" % [str(got_col), str(want_col)])

	# 自动瞄准关掉后，「吸附强度」必须变灰（用户报的就是"显示不同步"这一类）
	var slider: Control = rows.get("吸附强度")
	if slider != null:
		var editable: bool = slider.get("editable")
		var want_edit: bool = app.settings.auto_aim_enabled
		print("  吸附强度滑条 editable=%s（auto_aim_enabled=%s）" % [str(editable), str(want_edit)])
		_check("A1 关掉自动瞄准后「吸附强度」滑条变灰（editable 跟着刷）", editable == want_edit)
	else:
		_check("A1 找到「吸附强度」滑条行", false, "rows=%s" % str(rows.keys()))

	# ── 档位行：走完整循环 关 → 弱 → 标准 → 关，每步比对显示
	var cyc: Control = rows.get("屏幕震动")
	if cyc == null or not (cyc is Button):
		_check("A1 找到档位行「屏幕震动」", false, "rows=%s" % str(rows.keys()))
	else:
		var cb := cyc as Button
		var labels: Array = SettingsData.SHAKE_LEVEL_LABELS
		var start: int = app.settings.screen_shake_level
		print("  档位表=%s 起点=%d(%s) 控件文字=「%s」" % [str(labels), start, str(labels[start]), cb.text])
		for step in labels.size():
			var before_i: int = app.settings.screen_shake_level
			var before_t: String = cb.text
			cb.pressed.emit()
			await _wait_phys(1)
			var after_i: int = app.settings.screen_shake_level
			var want_i: int = (before_i + 1) % labels.size()
			var want_t: String = String(labels[after_i])
			print("     第%d次点击：data %d→%d ｜ 控件「%s」→「%s」（期望「%s」）" % [
				step + 1, before_i, after_i, before_t, cb.text, want_t])
			_check("A1 档位 第%d次：数据前进一档" % (step + 1), after_i == want_i, "%d→%d" % [before_i, after_i])
			_check("A1 档位 第%d次：控件显示 == 数据（期望「%s」）" % [step + 1, want_t], cb.text == want_t, "实际「%s」" % cb.text)
			_check("A1 档位 第%d次：显示**确实变了**（证伪『只改数据不改显示』）" % (step + 1), cb.text != before_t, "前后都是「%s」" % cb.text)
		_check("A1 档位走完一轮回到起点（%d）" % start, app.settings.screen_shake_level == start)

	# ── 键位页：swap_weapon 仍在可改键列表里（A3 的第 4 条）
	var tab_btn: Control = null
	for c in _ctrls:
		if c is Button and (c as Button).text == "键位":
			tab_btn = c
			break
	if tab_btn == null:
		_check("A1/A3 找到「键位」页签按钮", false)
	else:
		(tab_btn as Button).pressed.emit()
		await _wait_phys(3)
		_labels = []
		_ctrls = []
		_scan_ui(scr)
		var rebind_btns: Array = []
		for c in _ctrls:
			if c is Button and is_equal_approx((c as Control).custom_minimum_size.x, 120.0):
				rebind_btns.append(c)
		var all_actions: Array = DefaultBindings.ALL
		print("  键位页可改键按钮数 = %d，DefaultBindings.ALL = %d（含 swap_weapon=%s）" % [
			rebind_btns.size(), all_actions.size(), str(all_actions.has(&"swap_weapon"))])
		_check("A1/A3 键位页为每个可改键动作都建了按钮", rebind_btns.size() == all_actions.size(),
			"按钮 %d vs 动作 %d" % [rebind_btns.size(), all_actions.size()])
		_check("A1/A3 swap_weapon 仍在可重绑定清单里", all_actions.has(&"swap_weapon"))

	scr.queue_free()
	await _wait_phys(1)
	app.settings = SettingsData.create_default()      # 复位，别影响后面的用例
	app.apply_settings()

# ============================================================ A3 滚轮换武器
func _section_a3() -> void:
	print("[A3 滚轮换武器：上滚=4 / 下滚=5 各自都能切；键盘仍可用]")
	var evs: Array = InputMap.action_get_events(&"swap_weapon")
	var kinds: Array = []
	for e in evs:
		if e is InputEventKey:
			kinds.append("键盘 %s" % OS.get_keycode_string((e as InputEventKey).physical_keycode))
		elif e is InputEventMouseButton:
			kinds.append("鼠标键 %d" % (e as InputEventMouseButton).button_index)
	print("  InputMap[swap_weapon] = %s" % str(kinds))
	_check("A3 配了滚轮上（=4）", _has_mouse(evs, MOUSE_BUTTON_WHEEL_UP))
	_check("A3 配了滚轮下（=5）—— 用户报的就是这条缺", _has_mouse(evs, MOUSE_BUTTON_WHEEL_DOWN))
	_check("A3 仍保留键盘绑定", _has_key(evs))

	player.set_character(CHAR_DATA.create("ranger"))
	await _wait_phys(5)
	var slot0: int = player.weapons.current_slot
	_send_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await _wait_phys(3)
	var slot_down: int = player.weapons.current_slot
	print("  下滚（=5）：slot %d → %d" % [slot0, slot_down])
	_check("A3 **下滚真的切了武器**（用户报『往下滚无反应』）", slot_down != slot0, "slot 没变")

	_send_wheel(MOUSE_BUTTON_WHEEL_UP)
	await _wait_phys(3)
	var slot_up: int = player.weapons.current_slot
	print("  上滚（=4）：slot %d → %d" % [slot_down, slot_up])
	_check("A3 上滚也切了武器", slot_up != slot_down, "slot 没变")

	Input.action_press(&"swap_weapon")
	await _wait_phys(2)
	Input.action_release(&"swap_weapon")
	await _wait_phys(1)
	var slot_kb: int = player.weapons.current_slot
	print("  键盘（action_press swap_weapon）：slot %d → %d" % [slot_up, slot_kb])
	_check("A3 键盘绑定仍可用", slot_kb != slot_up, "slot 没变")

func _has_mouse(evs: Array, idx: int) -> bool:
	for e in evs:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == idx:
			return true
	return false

func _has_key(evs: Array) -> bool:
	for e in evs:
		if e is InputEventKey:
			return true
	return false

func _send_wheel(idx: int) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = idx
	down.pressed = true
	down.position = Vector2(320, 180)
	down.global_position = Vector2(320, 180)
	Input.parse_input_event(down)
	var up := InputEventMouseButton.new()
	up.button_index = idx
	up.pressed = false
	up.position = Vector2(320, 180)
	up.global_position = Vector2(320, 180)
	Input.parse_input_event(up)
	Input.flush_buffered_events()

# ============================================================ A2 拾取掉落
func _section_a2() -> void:
	print("[A2 拾取掉旧武器（PICKUP_RADIUS=%.0f / DROP_OFFSET=%.0f）]" % [main.PICKUP_RADIUS, main.DROP_OFFSET])
	print("  当前 dev_mode=%s" % str(main.dev_mode))
	player.global_position = Vector2(432, 272)
	player.velocity = Vector2.ZERO
	player.set_character(CHAR_DATA.create("ranger"))
	await _wait_phys(5)
	var n_slots: int = player.weapons.weapons.size()
	var filled := 0
	for w in player.weapons.weapons:
		if w != null:
			filled += 1
	print("  武器槽 %d 个，已占 %d 个（槽0=%s 槽1=%s）" % [
		n_slots, filled, str(player.weapons.weapons[0]), str(player.weapons.weapons[1] if n_slots > 1 else null)])

	# ① 满槽拾取 → 旧武器落地、离玩家 = DROP_OFFSET（> PICKUP_RADIUS）、不与其它拾取物重叠
	var before_ids := _pickup_nodes()
	var old_id: String = player.weapons.weapons[player.weapons.current_slot].id
	var p1 := _make_pickup(WEAPON_LIB.create("smg"), Vector2(10.0, 0.0))
	var ok1: bool = main.pick_up(p1)
	await _wait_phys(2)
	var after_nodes := _pickup_nodes()
	var dropped: Array = []
	for n in after_nodes:
		if String(n.name).begins_with("DroppedWeapon_"):
			dropped.append(n)
	print("  ① 满槽拾取：pick_up=%s；拾取前 %d 个地面物 → 拾取后 %d 个（其中掉落 %d 个）" % [
		str(ok1), before_ids.size(), after_nodes.size(), dropped.size()])
	_check("A2① 满槽拾取成功", ok1)
	_check("A2① 被换下的武器掉到了地上（新增 1 个 DroppedWeapon_*）", dropped.size() == 1, "实际 %d 个" % dropped.size())
	if dropped.size() == 1:
		var d: Node2D = dropped[0]
		var dist: float = d.global_position.distance_to(player.global_position)
		var did: String = d.weapon.id
		print("     掉落物 name=%s weapon.id=%s 落点=%s 距玩家=%.3f px" % [
			String(d.name), did, str(d.global_position), dist])
		_check("A2① 掉落的正是被换下的那把（%s）" % old_id, did == old_id, "实际 %s" % did)
		_check("A2① 落点距玩家 = DROP_OFFSET（%.1f±1）" % main.DROP_OFFSET, absf(dist - main.DROP_OFFSET) <= 1.0, "实际 %.3f" % dist)
		_check("A2① 落点距离 > PICKUP_RADIUS（%.0f）⇒ 不会立刻被自己捡回" % main.PICKUP_RADIUS, dist > main.PICKUP_RADIUS, "实际 %.3f" % dist)
		var min_other := 99999.0
		for n2 in after_nodes:
			if n2 == d:
				continue
			min_other = minf(min_other, d.global_position.distance_to((n2 as Node2D).global_position))
		print("     与其它地面物的最近距离 = %.3f px（共比 %d 个）" % [min_other, after_nodes.size() - 1])
		_check("A2① 不与其它拾取物重叠（>1px）", min_other > 1.0, "最近 %.3f" % min_other)

	# ② 有空槽 → 不产生掉落
	player.weapons.weapons[1] = null
	await _wait_phys(2)
	var before2 := _pickup_nodes().size()
	var p2 := _make_pickup(WEAPON_LIB.create("shotgun"), Vector2(0.0, 10.0))
	var ok2: bool = main.pick_up(p2)
	await _wait_phys(2)
	var after2 := _pickup_nodes()
	var dropped2 := 0
	for n in after2:
		if String(n.name).begins_with("DroppedWeapon_"):
			dropped2 += 1
	print("  ② 空槽拾取：pick_up=%s；地面物 %d → %d，掉落物总数=%d（期望与①相同）" % [
		str(ok2), before2, after2.size(), dropped2])
	_check("A2② 有空格时拾取成功", ok2)
	_check("A2② 有空槽 ⇒ **不产生掉落**", dropped2 == dropped.size(), "掉落 %d vs ① %d" % [dropped2, dropped.size()])

	# ③ F12 直装例外 → 不产生掉落
	if not main.dev_mode:
		main.toggle_dev_mode()
	await _wait_phys(8)
	_check("A2③ 前提：已进入开发者模式", main.dev_mode)
	var before3 := _pickup_nodes().size()
	var p3 := _make_pickup(WEAPON_LIB.create("smg"), Vector2(-10.0, 0.0))
	var ok3: bool = main.pick_up(p3)
	await _wait_phys(2)
	var after3 := _pickup_nodes()
	var dropped3 := 0
	for n in after3:
		if String(n.name).begins_with("DroppedWeapon_"):
			dropped3 += 1
	print("  ③ 开发者模式直装：pick_up=%s；地面物 %d → %d，掉落物总数=%d（期望仍 %d）" % [
		str(ok3), before3, after3.size(), dropped3, dropped.size()])
	_check("A2③ 开发者模式拾取成功", ok3)
	_check("A2③ 开发者模式直装 ⇒ **不产生掉落**（INTERFACE §9 例外）", dropped3 == dropped.size(),
		"掉落 %d vs 期望 %d" % [dropped3, dropped.size()])

func _pickup_nodes() -> Array:
	var out: Array = []
	for n in get_nodes_in_group("weapon_pickups"):
		if is_instance_valid(n):
			out.append(n)
	return out

func _make_pickup(w, offset: Vector2) -> Node:
	var p = WeaponPickup.new()
	p.setup(w, main.PICKUP_RADIUS)
	main.get_node("Entities").add_child(p)
	p.global_position = player.global_position + offset
	return p

# ============================================================ A4 木桩复活
func _section_a4() -> void:
	print("[A4 开发者模式木桩：1 秒后原地满血复活；普通房间不受影响]")
	if not main.dev_mode:
		main.toggle_dev_mode()
		await _wait_phys(8)
	_check("A4 前提：处于开发者模式", main.dev_mode)
	var dummies := _dev_dummies()
	print("  开发者房间木桩数 = %d" % dummies.size())
	_check("A4 前提：大房间里有木桩", dummies.size() > 0, "n=%d" % dummies.size())
	if dummies.is_empty():
		return
	var d: Node2D = dummies[0]
	var d_pos: Vector2 = d.global_position
	var d_path: String = d.scene_file_path
	var d_max_hp: int = d.health.max_health
	print("  目标木桩：name=%s 类型=%s 出生点=%s 最大血=%d" % [String(d.name), d_path, str(d_pos), d_max_hp])

	# 击杀（走真实 take_damage；若被无敌帧挡住则退回直接置 0 并注明）
	d.health.take_damage(9999, d.global_position, false, 1.0)
	if d.health.is_alive():
		print("     ⚠ take_damage 未致死（无敌帧？），退回 current_health=0 + died.emit()")
		d.health.current_health = 0
		d.health.died.emit()
	_check("A4 木桩已被击杀", not d.health.is_alive())
	var t0 := Time.get_ticks_msec()

	# 0.5s 时不该复活
	await _wait_phys(30)
	var at_500 := _find_respawn(d_path, d_pos)
	print("  击杀后 +%d ms（≈0.5s）：复活体 %s" % [Time.get_ticks_msec() - t0, "已出现" if at_500 != null else "尚未出现"])
	_check("A4 0.5s 时**还没复活**", at_500 == null)

	# 轮询到 1.5s，记录真实复活时刻
	var found: Node2D = null
	var elapsed := Time.get_ticks_msec() - t0
	for i in 90:
		await physics_frame
		var f := _find_respawn(d_path, d_pos)
		if f != null:
			found = f
			elapsed = Time.get_ticks_msec() - t0
			break
	print("  复活体出现时刻 = +%d ms（DEV_RESPAWN_DELAY=%.2fs）" % [elapsed, main.DEV_RESPAWN_DELAY])
	_check("A4 约 1.0s 复活（600~1500ms）", found != null and elapsed >= 600 and elapsed <= 1500,
		"elapsed=%d found=%s" % [elapsed, str(found != null)])
	if found != null:
		var hp: int = found.health.current_health
		var mx: int = found.health.max_health
		var pos_d: float = found.global_position.distance_to(d_pos)
		print("     复活体：name=%s 类型=%s 血=%d/%d 位置=%s 与出生点距离=%.4f px" % [
			String(found.name), found.scene_file_path, hp, mx, str(found.global_position), pos_d])
		_check("A4 复活体**满血**（%d/%d）" % [hp, mx], hp == mx and hp > 0)
		_check("A4 复活体**同类型**", found.scene_file_path == d_path, "%s vs %s" % [found.scene_file_path, d_path])
		_check("A4 复活体在**原出生点**（距出生点 ≤0.01px）", pos_d <= 0.01, "距离 %.4f" % pos_d)
		_check("A4 复活体仍是木桩（dummy=true）", bool(found.dummy))

	# ⑤ 1 秒内退出 F12 ⇒ 不往普通房间塞木桩
	var d2 := _dev_dummies()
	if d2.size() > 0:
		var victim: Node2D = d2[0]
		victim.health.take_damage(9999, victim.global_position, false, 1.0)
		if victim.health.is_alive():
			victim.health.current_health = 0
			victim.health.died.emit()
		main.toggle_dev_mode()            # 立刻退出（< 1s）
		print("  ⑤ 击杀后立刻退出 F12：dev_mode=%s" % str(main.dev_mode))
		await _wait_phys(80)              # 1.33s
		var strays := _dev_dummies()
		print("     退出后 1.3s：场上 DevDummy 数 = %d（期望 0）" % strays.size())
		_check("A4⑤ 1 秒内退出 F12 ⇒ 不会往普通房间塞木桩", strays.is_empty(), "仍剩 %d 个" % strays.size())
		_check("A4⑤ 退出后是普通房间（864×544）", is_equal_approx(main.arena_size.x, main.ARENA_W) and is_equal_approx(main.arena_size.y, main.ARENA_H),
			str(main.arena_size))
	else:
		_check("A4⑤ 找到可击杀的木桩", false)

	# ④ 普通房间：击杀普通敌人 ⇒ 不复活、也不出现木桩
	var normal: Array = []
	for c in main.get_node("Entities").get_children():
		if c is EnemyBase:
			normal.append(c)
	print("  ④ 普通房间敌人数 = %d" % normal.size())
	if normal.size() > 0:
		var ne: Node2D = normal[0]
		ne.health.take_damage(9999, ne.global_position, false, 1.0)
		if ne.health.is_alive():
			ne.health.current_health = 0
			ne.health.died.emit()
		await _wait_phys(80)
		var strays2 := _dev_dummies()
		print("     普通房间击杀后 1.3s：DevDummy 数 = %d（期望 0）" % strays2.size())
		_check("A4④ 普通房间不复活木桩", strays2.is_empty(), "出现 %d 个" % strays2.size())
	else:
		_check("A4④ 普通房间有敌人可测", false, "n=0")

func _dev_dummies() -> Array:
	var out: Array = []
	for c in main.get_node("Entities").get_children():
		if c is EnemyBase and String(c.name).begins_with("DevDummy_"):
			out.append(c)
	return out

func _find_respawn(path: String, pos: Vector2) -> Node2D:
	for c in _dev_dummies():
		var e: Node2D = c
		if e.scene_file_path == path and e.global_position.distance_to(pos) <= 0.01 and e.health.is_alive():
			return e
	return null

# ============================================================ 工具
func _scan_ui(n: Node) -> void:
	for c in n.get_children():
		if c is Label:
			var l := c as Label
			_labels.append({"t": l.text, "y": roundf(l.position.y), "x": roundf(l.position.x), "w": l.size.x})
		elif c is Control:
			_ctrls.append(c)
		_scan_ui(c)

func _map_rows() -> Dictionary:
	var out := {}
	for l in _labels:
		if absf(float(l["w"]) - 150.0) > 0.5:
			continue
		for c in _ctrls:
			var cc: Control = c
			if absf(roundf(cc.position.y) - float(l["y"])) < 0.5 and cc.position.x > float(l["x"]):
				out[String(l["t"])] = cc
				break
	return out

func _check(label: String, ok: bool, extra: String = "") -> void:
	checks += 1
	if ok:
		print("  PASS  %s" % label)
	else:
		failures += 1
		print("  FAIL  %s   %s" % [label, extra])

func _wait_phys(n: int) -> void:
	for i in n:
		await physics_frame
