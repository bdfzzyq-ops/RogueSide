extends TestBase

## 【task-26】测试组 g04_visual_height —— 视觉高度轴 / 影子 / 浮空 / 抛起
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g04_visual_height
## ```
## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。

const GROUP_ID := &"g04_visual_height"

## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）
func run_all() -> void:
	await _test_settings_v1_migration()
	await _test_visual_height_lifecycle()
	await _test_visual_height_rendering()
	await _test_shadow_alpha_curve()
	await _test_airborne_still_hittable()
	await _test_knockback_height_shares_power()
	await _test_player_visible_layer_lift()

## 【task-45 · 玩家侧结论 + 行为断言】**玩家没有"抬在隐藏节点上"那个 bug**。
##
## 【为什么玩家侧不同（结论）】玩家的两套替代视觉（`Visual/DirSprite`、`Visual/AnimSprite`）
## 是**场景节点**（`scenes/player.tscn`），并且在 `player.gd::_ready()` 里**显式登记**：
## `visual_height.set_lift_paths([AimPivot/Gun, AimPivot/MeleeArc, AimPivot/HeldWeapon,
## Visual/DirSprite, Visual/AnimSprite])`（`player.gd:432-438`，`task-32`/`task-33` 两轮补的）。
## 敌方那个 bug 的成因是"**运行时 `Sprite2D.new()` 建的方向层从未登记**"（`task-45`）——
## 玩家侧不存在这个成因 ⇒ **无需修改**。
##
## ⚠ 但"登记过"只是**结构**证据；这里再给一条**行为**证据：上抛后**当前可见的那一层**
## 的 y 真的变了（`task-45` 的教训：**`z` 有值 ≠ 画面可见**）。
func _test_player_visible_layer_lift() -> void:
	print("[task-45：玩家侧——上抛抬的是「当前可见的那一层」]")
	# ① 结构：两套替代视觉都登记了
	var paths: Array[NodePath] = player.visual_height.lift_paths
	var need: Array[NodePath] = [NodePath("Visual/DirSprite"), NodePath("Visual/AnimSprite")]
	var missing: Array[String] = []
	for p in need:
		if not paths.has(p):
			missing.append(String(p))
	_check("⭐task-45 **玩家侧结构证据**：`DirSprite` / `AnimSprite` 都在 `lift_paths` 里"
		+ "（它们是**场景节点**且已显式登记 ⇒ 玩家侧不存在敌方那个「运行时新建却没登记」的成因）",
		missing.is_empty() and player.visual_height.lift_count() >= 5, str(missing))

	# ② 行为：找出**当前可见**的那一层（互斥显示），上抛后它的 y 必须变
	var layer: Node2D = null
	var layer_name := ""
	if player.anim_sprite != null and player.anim_sprite.visible:
		layer = player.anim_sprite
		layer_name = "AnimSprite"
	elif player.dir_sprite != null and player.dir_sprite.visible:
		layer = player.dir_sprite
		layer_name = "DirSprite"
	else:
		layer = player.body
		layer_name = "Body"
	_check("⭐task-45 前提：玩家当前可见层 = **%s**（三套视觉互斥显示）" % layer_name, layer != null)
	player.visual_height.reset_height()
	await _wait_process(2)
	var y0 := layer.position.y
	player.visual_height.launch(300.0)
	var z_peak := 0.0
	var up_max := 0.0
	for i in 90:
		await _wait_process(1)
		z_peak = maxf(z_peak, player.visual_height.z_visual)
		up_max = maxf(up_max, y0 - layer.position.y)
		if not player.visual_height.is_airborne():
			break
	_check("⭐task-45 **玩家侧行为证据**：上抛 `launch(300)` ⇒ `z` 峰值 %.1fpx，且**可见层 `%s`**"
		% [z_peak, layer_name]
		+ "的 y 实际上移 **%.2fpx**（> 0.5×z 才算抬的是可见层）" % up_max,
		z_peak > 40.0 and up_max > z_peak * 0.5,
		"z 峰值 %.1f / 可见层 %s 上移 %.2f" % [z_peak, layer_name, up_max])
	player.visual_height.reset_height()
	await _wait_process(2)

func _test_settings_v1_migration() -> void:
	print("[C19：设置档 v1 → v2 迁移]")

	# ① 旧档：玩家**关掉**了震动
	var v1 := SettingsData.create_default()
	v1.version = 1
	v1.screen_shake = false
	v1.screen_shake_level = 2          # 故意设成"标准"，迁移必须按旧字段覆盖它
	ResourceSaver.save(v1, SettingsData.path)   # 不走 persist()：它会改写 version

	var loaded := SettingsData.load_or_create()
	_check("迁移到当前版本", loaded.version == SettingsData.CURRENT_VERSION,
		"version=%d" % loaded.version)
	_check("旧 screen_shake=false → 档位 = 关(0)", loaded.screen_shake_level == 0,
		"level=%d" % loaded.screen_shake_level)

	# ② 旧档：玩家**开着**震动 → 映射到「弱」，不是「标准」
	v1 = SettingsData.create_default()
	v1.version = 1
	v1.screen_shake = true
	v1.screen_shake_level = 0          # 故意设成"关"，同样必须被旧字段覆盖
	ResourceSaver.save(v1, SettingsData.path)

	loaded = SettingsData.load_or_create()
	_check("旧 screen_shake=true → 档位 = 弱(1)（不是标准）", loaded.screen_shake_level == 1,
		"level=%d" % loaded.screen_shake_level)

	# ③ 收尾：回到默认设置，别把测试状态留给后面的用例
	App.settings = SettingsData.create_default()
	App.settings.persist()

# ================================================================ P-01-B 视觉高度轴
## 上抛 → 滞空 → 落地，且 `landed` **只发一次**。
##
## 【为什么要专门测"只发一次"】`landed` 的天然写法是 `if z_visual <= 0: emit`，
## 那样站着不动就会**每帧**触发 —— 落地顿帧/音效会变成永动机。
## `VisualHeight` 用 `_grounded` 标志防抖，这条用例就是钉住它。

func _test_visual_height_lifecycle() -> void:
	print("[P-01：高度轴 上抛 / 落地 / landed 只发一次]")
	var vh := player.visual_height
	_check("玩家挂了 VisualHeight 组件", vh != null, "找不到")
	if vh == null:
		return

	vh.reset_height()
	_check("初始在地面",
		vh.is_grounded() and is_zero_approx(vh.z_visual) and is_zero_approx(vh.z_vel),
		"z=%.2f grounded=%s" % [vh.z_visual, str(vh.is_grounded())])

	var landings: Array[float] = []
	var cb := func(h: float) -> void: landings.append(h)
	vh.landed.connect(cb)

	vh.launch(vh.launch_v0)
	_check("上抛后进入滞空", vh.is_airborne(), "z=%.2f z_vel=%.2f" % [vh.z_visual, vh.z_vel])

	var peak := 0.0
	for i in 120:
		await _wait_process(1)
		peak = maxf(peak, vh.z_visual)
		if not vh.is_airborne() and landings.size() > 0:
			break

	_check("确实飞过一段高度", peak > 5.0, "峰值 %.2f px" % peak)
	_check("落地后高度归零", is_zero_approx(vh.z_visual) and vh.is_grounded(),
		"z=%.2f" % vh.z_visual)
	_check("landed 恰好发了一次", landings.size() == 1, "发了 %d 次" % landings.size())
	if landings.size() > 0:
		# ⚠【task-14】**容差从 `< 1.5` 收紧到 `is_equal_approx`（≈ 1e-6）**。
		# 旧容差 1.5 是**掩盖产品 bug** 的：`_peak` 只记上升帧 ⇒ 封顶帧的真实峰值没被记进去，
		# `landed` 带的是封顶前一帧的值，差 **1.51** —— 刚好卡在边界上，于是时红时绿（组长复跑抓到）。
		# 【旧值留档（`task-42` 后的现状，原文不改写）】那组数字（**真实峰值 28.00 / 信号 26.49**）
		# 是**旧参数 `z_max = 28` 下**的读数：当时 `launch(300)` 的自由顶点 50px **必然触顶**。
		# `task-42 / Design/26` 把 `z_max` 抬到 **96** ⇒ 本用例的 `launch(300)`（顶点 ≈50）**不再触顶**
		#（上抛峰值的差异化由攻击方 `knockback_power` 表达）。⚠ **但这条收紧的断言保留**：
		# 封顶通路仍在（异常上抛 / 入场弧 80.2 接近上限），记峰逻辑一旦回退仍必须**立刻红**。
		# 现在产品已修（`_process()` 里记峰改到封顶之后、无条件 `maxf`）⇒ 信号值必须**逐位等于**
		# 实测峰值。**收紧是正确的修法：让任何一点差异都红**；放宽容差才是把 bug 藏起来（`D-95`）。
		# ⭐**数值必须一直可见**（不只失败时）：成功时也打印 `z_max` / 实测峰值，便于复核口径变化。
		print("  [task-14] landed 信号 = %.4f / 实测峰值 = %.4f（差 %.6f；`z_max` = %.2f、`launch_v0` = %.2f、g = %.2f）"
			% [landings[0], peak, absf(landings[0] - peak), vh.z_max, vh.launch_v0, vh.visual_gravity])
		_check("landed 带的是**本次峰值高度**（不是落地前一帧那个接近 0 的值）"
			+ "—— 已收紧为 `is_equal_approx`（task-14：旧容差 1.5 刚好掩盖了封顶帧漏记；"
			+ "旧读数 28.00/26.49 属 `z_max = 28` 时代，`task-42` 后 `z_max = 96`）",
			is_equal_approx(landings[0], peak) and absf(landings[0] - peak) < 0.01,
			"信号 %.4f / 实测峰值 %.4f（差 %.6f）" % [landings[0], peak, absf(landings[0] - peak)])

	# 在地面上站 30 帧：防抖必须生效
	await _wait_process(30)
	_check("在地面不会重复发 landed（防抖）", landings.size() == 1,
		"累计 %d 次" % landings.size())

	vh.landed.disconnect(cb)
	vh.reset_height()

## 高度**只**改 `Visual/Body.position.y` 与影子；Actor / Visual 的 Y 与本体缩放一律不动。
##
## 【为什么这几条是硬要求】`Main/Entities` 开了 `y_sort_enabled`，它按**节点自身**的
## `position.y` 排序 —— 一旦为了高度去改 Actor 或 `Visual` 的 Y，会同时改坏
## 排序（抛高时穿到错误的前后层）与逻辑位置（玩法被污染）。

func _test_visual_height_rendering() -> void:
	print("[P-01：高度只动 Body 与影子，不动 Actor / Visual / 本体缩放]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	var vh := player.visual_height
	if vh == null:
		_check("玩家挂了 VisualHeight 组件", false)
		return

	vh.reset_height()
	await _wait_process(2)

	var shadow: Polygon2D = player.get_node("Visual/Shadow")
	var actor_y0 := player.position.y
	var visual_y0 := player.visual.position.y
	var body_y0 := player.body.position.y
	var body_scale0 := player.body.scale
	var shadow_y0 := shadow.position.y
	var shadow_scale0 := shadow.scale
	var shadow_alpha0 := shadow.modulate.a

	vh.launch(vh.launch_v0)
	await _wait_process(6)

	_check("Body 被向上抬高", player.body.position.y < body_y0 - 1.0,
		"body.y=%.2f（基准 %.2f）" % [player.body.position.y, body_y0])
	_check("Body.position.y == 基准 − z_visual",
		is_equal_approx(player.body.position.y, body_y0 - vh.z_visual),
		"%.2f vs %.2f" % [player.body.position.y, body_y0 - vh.z_visual])
	_check("⚠ Actor 的 position.y 没被动过", is_equal_approx(player.position.y, actor_y0),
		"%.3f vs %.3f" % [player.position.y, actor_y0])
	_check("⚠ Visual 的 position.y 没被动过", is_equal_approx(player.visual.position.y, visual_y0),
		"%.3f vs %.3f" % [player.visual.position.y, visual_y0])
	_check("影子留在地面（position 不变）", is_equal_approx(shadow.position.y, shadow_y0),
		"%.2f vs %.2f" % [shadow.position.y, shadow_y0])
	_check("影子随高度缩小", shadow.scale.x < shadow_scale0.x,
		"%.3f vs %.3f" % [shadow.scale.x, shadow_scale0.x])
	_check("影子随高度变淡", shadow.modulate.a < shadow_alpha0,
		"%.3f vs %.3f" % [shadow.modulate.a, shadow_alpha0])
	_check("⚠ 本体绝无运行时缩放（像素完美，D-21/D-22）",
		player.body.scale.is_equal_approx(body_scale0),
		"%s vs %s" % [str(player.body.scale), str(body_scale0)])

	vh.reset_height()
	await _wait_process(2)
	_check("复位后高度归零、影子复原",
		is_zero_approx(vh.z_visual) and shadow.scale.is_equal_approx(shadow_scale0),
		"z=%.2f shadow=%.3f" % [vh.z_visual, shadow.scale.x])

## C34：影子最高点 alpha `0.25 → 0.40`，最终曲线 = **`0.55 − 0.15 × t`**
## （`t` = 高度占 `z_max` 的比例；0.55 是影子本体 alpha，三个场景一致）。
##
## 【为什么钉的是曲线而不是"看得出来"】美术 T4 实测：0.25 压在深色地面（`#1A1F2E`）上
## 只差 4~6 个亮度，最高点几乎读不出高度。而影子是俯视下**判断高度唯一的线索**
## （`Design/01-005` §6），所以这里锚死具体数值，不留给"顺手调一下"的余地。

func _test_shadow_alpha_curve() -> void:
	print("[C34 影子曲线：0.55 − 0.15t]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))
	var vh := player.visual_height
	var shadow: Polygon2D = player.get_node("Visual/Shadow")
	var base_alpha := shadow.color.a
	_check("前提：影子本体 alpha = 0.55（三场景一致，曲线才有统一口径）",
		is_equal_approx(base_alpha, 0.55), "%.3f" % base_alpha)

	for t: float in [0.0, 0.5, 1.0]:
		vh.reset_height()                 # 先归零，再直接置高度（不经过物理积分）
		vh.z_visual = vh.z_max * t
		vh._apply_visual()
		var final_alpha := shadow.color.a * shadow.modulate.a   # 实际画出来的 alpha
		var want := 0.55 - 0.15 * t
		_check("C34 t=%.1f：影子最终 alpha = %.3f（0.55 − 0.15t）" % [t, want],
			absf(final_alpha - want) <= 0.005, "%.4f vs %.4f" % [final_alpha, want])
		_check("C34 t=%.1f：仍不低于美术的硬下限 0.35" % t,
			final_alpha >= 0.345, "%.4f" % final_alpha)

	vh.reset_height()
	await _wait_process(2)

## 【P-01 的核心验收】抛起**只是渲染** —— 浮空时子弹照旧命中。
## 默认 `airborne_hittable = true`，所以行为必须与实现前**完全一致**。

func _test_airborne_still_hittable() -> void:
	print("[P-01：浮空时仍可被命中（默认与实现前一致）]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	var enemy_weapon := WeaponData.new()
	enemy_weapon.damage = 2
	enemy_weapon.bullet_speed = 20.0
	enemy_weapon.bullet_lifetime = 3.0

	# ── ① 默认：浮空照旧命中 ──
	player.airborne_hittable = true
	player.health.is_invincible = false
	player.health.damage_multiplier = 1.0
	player.visual_height.launch(player.visual_height.launch_v0)
	await _wait_process(4)
	_check("前提成立：玩家确实在空中", player.visual_height.is_airborne(),
		"z=%.2f" % player.visual_height.z_visual)

	var hp0 := player.health.current_health
	# 生成在受击框内一点（框半径 14，子弹 12 宽）—— 确保第一帧就重叠
	var b1 := BulletSpawner.spawn(bullets, BULLET_SCENE, enemy_weapon,
		player.global_position + Vector2(16.0, 0.0), Vector2.LEFT, true)
	await _wait(8)
	_check("① 浮空时子弹照旧命中", player.health.current_health < hp0,
		"hp %d -> %d" % [hp0, player.health.current_health])
	if is_instance_valid(b1):
		b1.queue_free()

	# ── ② 把预留接口打开：浮空免疫 ──
	player.visual_height.reset_height()
	await _wait(3)
	player.airborne_hittable = false
	player.health.is_invincible = false
	player.health.damage_multiplier = 1.0
	player.visual_height.launch(player.visual_height.launch_v0)
	await _wait_process(4)
	_check("前提成立：仍然在空中", player.visual_height.is_airborne(),
		"z=%.2f" % player.visual_height.z_visual)

	var hp1 := player.health.current_health
	var b2 := BulletSpawner.spawn(bullets, BULLET_SCENE, enemy_weapon,
		player.global_position + Vector2(16.0, 0.0), Vector2.LEFT, true)
	await _wait(8)
	_check("② airborne_hittable=false 且浮空 ⇒ 免疫（预留接口真的能生效）",
		player.health.current_health == hp1,
		"hp %d -> %d" % [hp1, player.health.current_health])
	if is_instance_valid(b2):
		b2.queue_free()

	# ── ③ 落地之后免疫必须失效（否则这个接口就成了永久无敌）──
	player.visual_height.reset_height()
	await _wait(3)
	player.health.is_invincible = false
	player.health.damage_multiplier = 1.0
	_check("前提成立：已落地（airborne_hittable 仍是 false）",
		not player.visual_height.is_airborne(), "z=%.2f" % player.visual_height.z_visual)

	var hp2 := player.health.current_health
	var b3 := BulletSpawner.spawn(bullets, BULLET_SCENE, enemy_weapon,
		player.global_position + Vector2(16.0, 0.0), Vector2.LEFT, true)
	await _wait(8)
	_check("③ 落地后恢复可被命中（不是永久无敌）",
		player.health.current_health < hp2, "hp %d -> %d" % [hp2, player.health.current_health])
	if is_instance_valid(b3):
		b3.queue_free()

	# 收尾：恢复默认，免得影响后面的用例
	player.airborne_hittable = true
	player.visual_height.reset_height()

## 平面击退与高度上抛必须**同源**：同一个 `knockback_power` 同时缩放两者。
##
## 【为什么这条重要】分两套系数会做出"推得很远却没抛起来"这种不自洽的手感；
## 而且 `knockback_power` 在此之前**根本没传到受击方**（是个死值）。

func _test_knockback_height_shares_power() -> void:
	print("[P-01：平面击退与高度上抛同源]")
	_clear_enemies()
	await _place_player(Vector2(300.0, 300.0))

	# 同一个位置、同一个攻击者，只改 power。
	# ⚠ **所有读取都必须在 `queue_free()` 之前完成**：free 之后再读会报错并让函数
	# 中途中断（后面的检查一条都跑不到，表现为"总数少几项"）；而且拿着已释放节点的
	# 引用做 `!= null` 判断也不可靠（会得到 "<Freed Object>" 却判成 null）。
	var weak := _spawn_enemy(MELEE_SCENE, _safe_pos(370.0, 300.0))
	await _wait(2)
	weak.health.is_invincible = false
	weak.health.take_damage(1, player.global_position, false, 0.5)
	var v_weak := weak.velocity.length()
	var z_weak: float = weak.visual_height.z_vel if weak.visual_height != null else 0.0
	weak.queue_free()
	await _wait(4)

	var strong := _spawn_enemy(MELEE_SCENE, _safe_pos(370.0, 300.0))
	await _wait(2)
	strong.health.is_invincible = false
	strong.health.take_damage(1, player.global_position, false, 2.0)
	var v_strong := strong.velocity.length()
	var z_strong: float = strong.visual_height.z_vel if strong.visual_height != null else 0.0
	strong.queue_free()
	await _wait(4)

	_check("两个敌人都被抛起来了（组件存在且接上了）", z_weak > 0.0 and z_strong > 0.0,
		"弱 z_vel=%.1f / 强 z_vel=%.1f" % [z_weak, z_strong])
	_check("力度更大 ⇒ 平面击退更远", v_strong > v_weak * 1.5,
		"弱 %.1f / 强 %.1f" % [v_weak, v_strong])
	_check("力度更大 ⇒ 上抛更高（同源）", z_strong > z_weak * 1.5,
		"弱 %.1f / 强 %.1f" % [z_weak, z_strong])
	_check("两个分量的缩放比例完全一致（确实是同一个 power）",
		is_equal_approx(v_strong / maxf(v_weak, 0.001), z_strong / maxf(z_weak, 0.001)),
		"平面 %.2f× vs 高度 %.2f×" % [v_strong / maxf(v_weak, 0.001), z_strong / maxf(z_weak, 0.001)])
	# ⚠ 只比"两个比值相等"是不够的：**power 完全没生效时两个比值都是 1，也会通过**。
	# 必须再钉住"确实按 power 缩放了"—— 2.0 / 0.5 = 4 倍。
	_check("力度确实按 power 生效（2.0 ÷ 0.5 = 4×）",
		is_equal_approx(v_strong / maxf(v_weak, 0.001), 4.0),
		"实测 %.2f×（应为 4.00×）" % (v_strong / maxf(v_weak, 0.001)))

## 端到端：真的挥一刀，敌人被**完整链路**抛起来。
##
## 【为什么还要一条】上面那条 `_test_knockback_height_shares_power` 是直接调
## `health.take_damage(..., power)` —— 它覆盖 `Health → actor`，
## 但**绕过了 `Hitbox → Hurtbox`** 这一段。那一段正是 `knockback_power`
## 原本断掉的地方（字段设了但从没传出去），必须单独钉住。
