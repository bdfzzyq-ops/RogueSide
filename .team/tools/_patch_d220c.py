# -*- coding: utf-8 -*-
"""D-220 补丁第三段：把木桩生成/复活改成「按敌型」，保留 A4 的 1 秒原地复活。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PATH = os.path.join(ROOT, 'scripts/level/game.gd')
s = io.open(PATH, encoding='utf-8', newline='\n').read()

# ---- 1. 用「按敌型生成 + 复活」替换旧的 _spawn_dev_dummy / _on_dev_dummy_died ----
START = '## 造一个木桩怪。\n'
END = '\n# ================================================================ C26 地面拾取（F）'
i = s.index(START)
j = s.index(END, i)

new = '''## 造一只「按敌型」的木桩怪（`D-220`：从"按外壳"改成"按敌型"，每种只摆一个）。
##
## 【两个刻意的选择】
##   ① `dummy = true` 必须在 `add_child()` **之前**设 —— `_ready()` 里就可能进 AI 分支；
##   ② **不接 `_on_enemy_died`**：开发者房间的击杀不该计入 `run_kills`、也不该触发开门流程。
##      （清掉那个信号的代价是：木桩死了不会有任何房间级后果 —— 这正是想要的。）
##
## 【A4 追加】接**另一个**回调 `_on_dev_enemy_died`：只做"1 秒后原地复活"，
## 依旧不碰 `run_kills` / `enemies_alive` / 开门 —— 上面两条刻意选择全部保留。
## 【`D-220`】复活要"同一**敌型** + 原出生点"，所以绑的是 `type_id` 而不是场景对象 ——
## 场景对象里没有 variant / dir_frame_w 这些口径，直接拿它复活会丢皮肤、丢 Boss 帧宽。
func _spawn_dev_enemy_of_type(type_id: StringName, pos: Vector2) -> EnemyBase:
	var scene := enemy_scene_for_type(type_id)
	if scene == null:
		return null                    # 没有外壳的型显式跳过（⛔ 不随便挑一个）
	var skins := EnemyTypeData.skins_for(type_id)
	var skin: StringName = skins[0] if not skins.is_empty() else &"yellow"
	var e := scene.instantiate() as EnemyBase
	if e == null:
		return null
	e.dummy = true
	e.variant_id = EnemyTypeData.variant_id(type_id, skin)
	# 【`D-220`】Boss 素材是 96×96 单帧（`_spawn_boss()` 里也是这一句）⇒ 这里同样要改，
	# 否则方向层按 48 算 hframes，会把一张图切成 12 帧抖。
	if EnemyTypeData.is_boss(type_id):
		e.dir_frame_w = 96
	e.apply_type_hurt_radius()        # 【D-107】判定半径跟型走（每实例 duplicate 一份 shape）
	# 显式命名：不命名会得到 `@CharacterBody2D@32` 这种自动编号，远程调试时认不出是哪型。
	e.name = "DevGoblin_%s" % type_id
	e.position = pos
	e.died.connect(_on_dev_enemy_died.bind(type_id, pos))
	entities.add_child(e)
	# 【A4 顺带修掉的既有 bug】`Health.current_health` 初始值是 **0**，全工程只有这里
	# 没调 `reset()`（对比 `_spawn_enemy()` 的两行）⇒ 木桩怪一出生就是 0/6 血，
	# **随便擦一下就被打死**，而且血条显示 0。是 A4 的"复活体该是满血"断言把它揪出来的。
	e.health.reset()
	return e

## 【A4】木桩死亡 → `DEV_RESPAWN_DELAY` 秒后在**原出生点**复活同一**敌型**（仅开发者模式）。
##
## 【为什么到点还要再判一次 `dev_mode`】延迟窗口里玩家可能按 F12 退出（房间被清空重建）
## 或者按 R 重开一局 —— 不判的话会往**正常房间**里塞进一只木桩。
## 【为什么不直接 `queue_free` 掉旧的】旧怪在 `_play_death()` 的 tween 结束后自己销毁
##（约 0.26s < `DEV_RESPAWN_DELAY`），所以复活时旧尸体一定已经没了。
func _on_dev_enemy_died(type_id: StringName, pos: Vector2) -> void:
	if not dev_mode:
		return
	var timer := get_tree().create_timer(DEV_RESPAWN_DELAY)
	timer.timeout.connect(func() -> void:
		if not dev_mode or not is_inside_tree():
			return
		_spawn_dev_enemy_of_type(type_id, pos))
'''

s = s[:i] + new + s[j:]

# ---- 2. _spawn_dev_goblins 改成调用上面这个 helper（去重复：逻辑只留一份） ----
START2 = 'func _spawn_dev_goblins() -> void:\n'
END2 = '\n## 【task-42 / G1-D】这一排是为了"看得见变体"'
i2 = s.index(START2)
j2 = s.index(END2, i2)
new2 = '''func _spawn_dev_goblins() -> void:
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
		var col := placed % PER_ROW
		var row := placed / PER_ROW
		var pos := Vector2(x0 + float(col) * COL_GAP,
			arena_size.y * 0.14 + float(row) * ROW_H)
		if _spawn_dev_enemy_of_type(type_id, pos) != null:
			placed += 1
'''
s = s[:i2] + new2 + s[j2:]

io.open(PATH, 'w', encoding='utf-8', newline='\n').write(s)
print('dev dummy spawn collapsed to per-type helper')
