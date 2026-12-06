class_name VisualHeight
extends Node

## ============================================================================
## 视觉高度轴（P-01 · 2.5D 方案①「纯俯视 + 高度渲染」）
## ============================================================================
##
## 【它是什么】实体维护一个 `z_visual`（0 = 地面，正 = 离地像素），**只用于渲染**。
## 逻辑位置、碰撞、命中判定、子弹、AI、寻路**全部保持 2D 平面不变**
## （`Design/01-005` §⑤⑥ 按"不影响"执行；`INTERFACE.md` §8）。
##
## 【铁律 —— 视觉高度轴 ≠ 地牢分层】
## `Design/03-002` 的电梯/隧道/楼梯是**逻辑分层**，与本组件无关。两套系统不许合并。
##
## ---------------------------------------------------------------------------
## ⚠ 三条"踩了就返工"的约束（`BOARD.md` P-01「关键技术点」）
## ---------------------------------------------------------------------------
##
## 1. **只动 `Visual/Body`，绝不动 Actor、绝不动 `Visual`。**
##    `Main/Entities` 开了 `y_sort_enabled`，它按**节点自身**的 `position.y` 排序 ——
##    一旦为了高度去改 Actor 或 `Visual` 的 Y，会**同时**改坏排序（抛高时穿到错误的
##    前后层）**和**逻辑位置（等于玩法被污染）。所以本组件只写 `Body.position.y`。
##
## 2. **本体绝不缩放**（`DECISIONS.md` D-21 / D-22）。
##    对单个精灵做 0.85 倍缩放，和把 `zoom` 设成 0.85 是同一类错误 ——
##    重采样 + 边缘粗细不均，会让「36px 角色 / 32px 地砖 / 12px 子弹」整套尺寸体系失效。
##    高度只用：① `Body` 的 Y 偏移 ② **影子**分离并随高度缩小变淡（影子是 Polygon2D
##    矢量，缩它不涉及像素重采样，安全）③ 落地压扁用**美术帧**，不用运行时缩放。
##
## 3. **不借引擎重力**。`project.godot` 的 `2d/default_gravity = 0.0` 是俯视的前提；
##    去改它会影响击退与 AI。高度轴自带 `visual_gravity`，与物理完全隔离。

## 落地信号。`height_from` = **本次滞空达到的最高点**（不是上一帧的高度）。
##
## 【为什么给峰值而不是瞬时高度】落地伤害/顿帧这类反馈要的是"摔得多重"，
## 那取决于坠落高度 = 本次最高点，而不是落地前一帧那个已经衰减到接近 0 的值。
##
## 【只发一次】`z_visual` 归零那一帧发一次，之后在地面上不再发 ——
## 否则站着不动就会每帧触发（见下面的 `_grounded` 标志）。
signal landed(height_from: float)

@export_group("高度轴参数（设计侧定值见 `Design/26` 参数表，2026-10-10 已改值）")
## 视觉重力（px/s²）。**与 `project.godot` 的物理重力无关**，纯表现。
@export var visual_gravity: float = 900.0
## 上抛初速（px/s）。实际用的是 `launch_v0 × 攻击方 knockback_power`。
##
## 【⚠ 任务 42 更新（`Design/26`）】本节旧叙述（"`220` 的自由顶点 26.9px < `z_max=28` ⇒
## 上限永不触发、`z_max` 成了死参数；`300` 的自由顶点 50px ⇒ 钳制才真正生效、**重击靠滞空时长区分**"）
## **已作废**：它描述的正是"**所有击退被削平成同一个 28px、攻击之间没有区别**"的那个缺陷。
## 新口径：**基准 `launch_v0 = 300` 不变**，差异化**完全由攻击方的 `knockback_power` 表达**
##（`Design/26 §2.2`：`v_eff = 300 p`、峰值 `h = 50 p²`），`z_max` 退化为**安全网**。
@export var launch_v0: float = 300.0
## 最大高度上限（px）。**全局单值** —— ⛔ **不按攻击覆盖**（`Design/26 §1`：一旦按攻击给值，
## 它就同时是"上限"和"实际值"，那正是旧缺陷的成因）。
##
## 【职责（`task-42` 重新定义）】**防飞出画面的高度预算**（旧文档"不盖住血条"的理由已被推翻：
## `hud.gd` **`extends CanvasLayer`** ⇒ HUD 永远画在世界之上，被抛起的贴图不可能盖住它）。
## `96 = 1.5 × WALL(64)`、= 26.7% 视口高、≈ 玩家本体 56 的 1.7 倍。
## 余量：最重的击退（`spear` 挥劈 `p=1.18` ⇒ 69.6px）与入场弧（80.2px）都 < 96。
@export var z_max: float = 96.0

@export_group("影子（留在地面，随高度缩小变淡）")
## 影子在**最高点**时的缩放倍率
@export var shadow_min_scale: float = 0.55
## 影子在**最高点**时的透明度（**绝对值**，不是倍率）。
## 内部会除以素材本来的 alpha 换算成 `modulate` —— 这样调参看到的就是最终效果，
## 不用心算"0.55 × ? = 我要的值"。
##
## 【C34 / 美术 T4 实测（2026-10-08 23:xx）】三个场景的影子本体 alpha 都是 **0.55**
## （`player.tscn:57`、`enemy_melee.tscn:48`、`enemy_ranged.tscn:46`），所以最终曲线是
## **`alpha(t) = 0.55 − 0.15 × t`**（t = 高度占 `z_max` 的比例）。
## 原值 0.25 的问题是：压在深色地面（`#1A1F2E`）上只差 4~6 个亮度，**最高点几乎看不见**，
## 玩家读不出"离地多高"。美术给的下限是 0.40（硬下限 0.35，见 `BOARD.md` C21/C34）。
@export var shadow_min_alpha: float = 0.40

@export_group("影子：恒定偏移 + 外层柔光（M1-B / 美术规范 §7.6.10）")
## **恒定偏移**（整数 px）。光从**西北**来 ⇒ 影子往**东南**偏 `(4, 7)`（§7.6.10.1）。
##
## 【为什么写在 `offset` 上而不是 `position`】`Shadow.position` 是 **y_sort 的排序锚**
## （`Visual` 与 `Body` 同属一个实体，动它会同时改坏前后层与逻辑位置的语义）。
## `Polygon2D.offset` 只平移**顶点绘制**，与排序锚无关。
##
## ⚠ **不随 `z_visual` 变化**：高度只改 `scale` / `alpha`，影子永远留在地面
## —— 这是 `§7.6.2` 改写后**仍然没放宽**的那条目的。
@export var shadow_offset: Vector2 = Vector2(4.0, 7.0)
## 外层柔光的**缩放端点**：`scale(t) = 1.35 − 0.74t`（t=0 ⇒ 1.35、t=1 ⇒ 0.61）。
## ⚠ 这是**相对核心层基准**的绝对倍率（规范表就是这么写的）⇒ 曲线里直接乘核心基准，
## 不要先给外层节点设一个 ×1.35 的基准再乘一次（会变成 1.35²）。
@export var shadow_outer_scale_max: float = 1.35
@export var shadow_outer_scale_min: float = 0.61
## 外层柔光的 **alpha 端点**（**绝对值**，与 `shadow_min_alpha` 同一口径）：
## `alpha(t) = 0.22 − 0.16t`（t=0 ⇒ 0.22、t=1 ⇒ 0.06）。
@export var shadow_outer_alpha_max: float = 0.22
@export var shadow_outer_alpha_min: float = 0.06

@export_group("额外抬升的纯视觉节点（挂在会旋转的节点下）")
## 【C33】这些节点**只用于渲染** —— 枪（`Gun`）/ 刀光（`MeleeArc`）/ 炮管（`Barrel`）/
## 爪（`Claw`）。它们挂在 `AimPivot` 这类**会旋转**的节点下，所以"向上抬 z 像素"
## **不能**直接写 `position.y -= z`：父节点的 rotation 会把这个局部偏移一起转走
## （枪口朝右时抬得对，朝上时会变成往左抬）。本组件做**反向旋转补偿**，
## 保证"抬升"永远是**世界坐标的向上**，与瞄准方向无关。
##
## ⚠ **绝不要把带判定/碰撞的节点写进来**（`MeleeHitbox` / `AttackHitbox`）——
## `INTERFACE.md` §8 定死"玩法零改动"：高度轴只影响渲染，判定必须留在 2D 平面。
## 路径相对**本组件的父节点**（= Actor），例：`AimPivot/Gun`。
@export var lift_paths: Array[NodePath] = []

## 已解析的抬升目标：`{node, base, parent}`
var _lifts: Array[Dictionary] = []

## 当前离地高度（像素）。0 = 在地面。
var z_visual: float = 0.0
## 当前垂直速度（px/s，正 = 向上）
var z_vel: float = 0.0

## 本次滞空达到过的最高点，`landed` 带的就是它。
## ⚠【task-14】在 `_process()` 里**无条件下**更新（封顶帧也要记，见那里的长注释）；
## 只有 `launch()`（从地面起跳）与 `reset_height()` 会清零。
var _peak: float = 0.0
## 是否已在地面。**这是 `landed` 只发一次的保证** ——
## 光判断 `z_visual <= 0` 会让站着不动时每帧都触发。
var _grounded: bool = true

var _body: Node2D = null
var _shadow: Node2D = null
## 【M1-B】外层柔光影子（`Visual/ShadowOuter`，画在核心**之前** = 下层）
var _shadow_outer: Node2D = null
var _body_base_y: float = 0.0
var _shadow_base_scale: Vector2 = Vector2.ONE
var _shadow_base_alpha: float = 1.0
## 场景原本给影子设的 `offset`（现在三个场景都是 `(0,0)`）。
## 记下来是**加法**施加偏移：`offset = 基准 + shadow_offset` —— 偏移是**新增维度**，
## 不是"把美术已经设好的偏移覆盖掉"（与 `_body_base_y` / `_shadow_base_scale` 同一套口径）。
var _shadow_base_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	# 组件挂在 Actor 上，Body / Shadow 在兄弟节点 Visual 下面
	var host := get_parent()
	if host == null:
		push_warning("[VisualHeight] 没有父节点，已禁用")
		set_process(false)
		return

	_body = host.get_node_or_null("Visual/Body")
	_shadow = host.get_node_or_null("Visual/Shadow")
	if _body == null:
		push_warning("[VisualHeight] 找不到 Visual/Body：%s（高度不会显示）" % host.name)

	# 记下基准值：高度是**相对**这些基准施加的偏移/缩放，
	# 这样将来某个场景给 Body 设了初始偏移也不会被这里覆盖掉
	if _body != null:
		_body_base_y = _body.position.y
	if _shadow != null:
		_shadow_base_scale = _shadow.scale
		_shadow_base_alpha = _shadow_color_alpha()
		_shadow_base_offset = _shadow_offset_of(_shadow)
		# 【M1-B】外层柔光：运行时克隆核心影子的顶点（见 `_ensure_outer_shadow()` 的三条理由）
		_shadow_outer = _ensure_outer_shadow()

	_resolve_lifts()
	set_process(false)
	_apply_visual()

## 外层柔光节点：**运行时**克隆核心影子的顶点。
##
## 【为什么不写进 `.tscn`】① 三个场景（`player` / `enemy_melee` / `enemy_ranged`）的影子
##   顶点**各不相同** ⇒ 写进场景要抄三份；② 规范 `§7.6.10.2` 的硬要求是"顶点与核心
##   **完全相同**"——克隆天然满足，抄写则靠人眼；③ 将来新增实体不会漏（少写一份就少一层影）。
## 节点名 / 父节点 / 绘制顺序**照规范**：`Visual/ShadowOuter`，插在 `Shadow` **之前**（先画 = 下层）。
func _ensure_outer_shadow() -> Node2D:
	if _shadow == null:
		return null
	var core := _shadow as Polygon2D
	var parent := _shadow.get_parent()
	if core == null or parent == null:
		return null
	var found := parent.get_node_or_null("ShadowOuter") as Polygon2D
	if found != null:
		return found
	var outer := Polygon2D.new()
	outer.name = "ShadowOuter"
	outer.polygon = core.polygon          # 顶点**完全相同**（§7.6.10.2）
	outer.position = core.position        # 排序锚同样不动：两层 `position` 一致
	outer.offset = _shadow_base_offset
	outer.color = Color(core.color.r, core.color.g, core.color.b, shadow_outer_alpha_max)
	outer.scale = _shadow_base_scale * shadow_outer_scale_max
	parent.add_child(outer)
	parent.move_child(outer, core.get_index())   # 插到核心**之前** ⇒ 先画（在下层）
	return outer


# ============================================================ 查询

func is_airborne() -> bool:
	return z_visual > 0.0 or z_vel > 0.0

## 是否在地面（含"刚好落地"）
func is_grounded() -> bool:
	return _grounded

## 当前高度占上限的比例（0~1），影子缩放/淡出用它
func height_ratio() -> float:
	return clampf(z_visual / maxf(z_max, 1.0), 0.0, 1.0)

# ============================================================ 额外抬升（纯视觉）

## 注册/替换"额外抬升的纯视觉节点"。
##
## 【为什么需要这个函数】场景里的 `lift_paths` 导出属性是在本组件 `_ready()` 里解析的；
## 而 actor 的 `_ready()` 比子组件的**晚**执行 —— 想按角色/武器动态登记时，
## 只能走这个方法（在 actor 的 `_ready()` 里调用）。
func set_lift_paths(paths: Array[NodePath]) -> void:
	lift_paths = paths
	_resolve_lifts()
	_apply_visual()

## 【task-45 / 产品 bug 修复】**直接登记一个节点**（不走 `NodePath`）—— 给**运行时新建**的视觉层用。
##
## 【⚠ 这条修的是什么（"z 有值 ≠ 画面可见"）】
## 抬升原本只写给 `Visual/Body` + `lift_paths` 登记过的节点。而 **`enemy_base.gd::_update_dir_layer()`
## 的方向层 `DirSprite` 是运行时 `Sprite2D.new()` 创建**的 ⇒ **从未被登记**；
## 与此同时方向层就绪时 **`body.visible = false`** ⇒ 抬升被画在**隐藏节点**上：
##   `z` 一路到 49.5/69.0（数据正确）、画面里敌人却**始终贴地**（只有影子在缩）
## ⇒ `task-42`「不同攻击不同上抛」与「敌人从黑暗中跳进来」**在真实外观上完全看不见**。
## ⚠ 教训：**只断言 `z` 数值的测试全绿，也证明不了"看得见"**（`task-45` 的行为断言就是补这一课）。
##
## 【语义】与 `Visual/Body` 的抬升**同一口径**：只按 `-z_visual` 写 **Y**（X 不动），
## 基准 = 登记那一刻的 `position`（场景/调用方给的初始偏移不被覆盖）。
## 【幂等】同一节点重复登记只保留一条（`_update_dir_layer()` 会被反复调用）。
## 【切层怎么办】敌方是 `Body` ↔ `DirSprite` 两套**互斥显示**的层：`Body` 走 `_body` 通路（一直在抬），
## `DirSprite` 登记一次后一直在抬 ⇒ **两层都被抬**，谁可见都对 ⇒ 不需要"切换目标"。
func register_visual_node(node: Node2D) -> void:
	if node == null or not is_instance_valid(node):
		return
	for entry in _lifts:
		if entry["node"] == node:
			return
	_lifts.append({
		"node": node,
		"base": node.position,
		"parent": node.get_parent() as Node2D,
	})
	# 立刻用**当前** `z_visual` 施加一次：创建/切换那一刻不会"先贴地一帧再跳上去"
	_apply_lift_visual()

## 注销一个直接登记的节点（测试的负向实验 / 将来换层用）。节点被释放时不注销也安全 ——
## `_apply_lift_visual()` 会跳过失效节点。
## ⚠ 用 `remove_at(i)` 而**不是** `erase(i)`：`Array.erase()` 收的是**值不是下标**
##（`Array[Dictionary].erase(int)` 会**静默不删**——本函数第一版就栽在这上面，
## 负向实验因此没能复现 bug、看起来像"去掉登记也没用"）。
func unregister_visual_node(node: Node2D) -> void:
	for i in range(_lifts.size() - 1, -1, -1):
		if _lifts[i]["node"] == node:
			_lifts.remove_at(i)

## 当前被抬升的节点数（测试/调试用）
func lift_count() -> int:
	return _lifts.size()

## 把 `lift_paths` 解析成 `{node, base, parent}` 列表。
## 记下 `base` 是为了"高度是相对基准施加的"——场景给节点设过初始偏移也不会被覆盖。
func _resolve_lifts() -> void:
	_lifts.clear()
	var host := get_parent()
	if host == null:
		return
	for path in lift_paths:
		var lift_node := host.get_node_or_null(path) as Node2D
		if lift_node == null:
			push_warning("[VisualHeight] 找不到要抬升的视觉节点：%s/%s" % [host.name, str(path)])
			continue
		_lifts.append({
			"node": lift_node,
			"base": lift_node.position,
			"parent": lift_node.get_parent() as Node2D,
		})

# ============================================================ 上抛

## 上抛。`v0` 是初速（px/s，正数向上）。
##
## 【叠加规则：取最大值，不累加】连续被击退时不应该越打越飞 ——
## 与 C19 镜头震动同一个道理：**可预测 > 数值叠加**。
##
## ⚠【task-14 · 发现但**未改**（属裁决项，见交付报告）】**在空中被再次上抛时 `_peak` 不清零**：
## `_grounded == false` ⇒ 跳过 `_peak = 0.0` ⇒ 新的一次上抛会把**上一次滞空的峰值**一起带进
## `landed`。语义上"本次滞空"从哪一帧重新开始算，是设计口径（`landed(height_from)` 的文档说
## "本次滞空达到的最高点"）⇒ **我不擅自改**，只登记。要改的话就是在这里（或"每次都清零"）。
func launch(v0: float) -> void:
	if v0 <= 0.0:
		return
	z_vel = maxf(z_vel, v0)
	if _grounded:
		_grounded = false
		_peak = 0.0          # 新的一次滞空，重新记峰值
		set_process(true)

## 立刻归零（换房 / 开局 / 死亡 / 复位时用）。
## 【为什么需要】不清的话，换房间那一刻实体可能还在半空 —— 新房间会以一个
## 悬空的角色开场，而 `landed` 也永远不会发（因为新房间的 z 从 0 开始）。
func reset_height() -> void:
	z_visual = 0.0
	z_vel = 0.0
	_peak = 0.0
	_grounded = true
	set_process(false)
	_apply_visual()

# ============================================================ 每帧

func _process(delta: float) -> void:
	z_vel -= visual_gravity * delta
	z_visual += z_vel * delta

	# 封顶：到最高点就停住上升（**安全网**：防飞出画面）。
	# 【task-42 / `Design/26`】正常情况下**不再触发**：最重击退 69.6px、入场弧 80.2px 都 < 96
	# ⇒ 攻击之间的高度差**保留下来**（旧值 28 会把一切削平成同一个高度，那正是用户报的缺陷）。
	if z_visual > z_max:
		z_visual = z_max
		z_vel = minf(z_vel, 0.0)

	# 【task-14 修产品 bug】记峰**必须在封顶之后、且无条件下**执行。
	#
	# 【原来的写法错在哪】`if z_vel > 0.0: _peak = maxf(_peak, z_visual)` ——
	# 封顶那一帧上面刚把 `z_vel` 压到 `≤ 0`（`minf(z_vel, 0.0)`）⇒ **封顶帧被整个跳过**，
	# `_peak` 只记到"封顶**前**一帧"的高度。
	# 后果（组长复跑实测，**旧参数** `z_max = 28` 下）：自由顶点约 50px > 28 ⇒ 必然封顶
	# ⇒ `landed.emit(_peak)` 带的是封顶前一帧的 **26.49**，而真实峰值是 **28.00**；
	# 差 1.51 刚好卡在旧断言容差 `< 1.5` 的边界上 ⇒ **时红时绿的 flake**。
	# ⚠ `task-42` 之后 `z_max = 96` ⇒ 击退/入场弧都不再触顶，这条通路**很少被走到**了，
	#   但它仍是**安全网**：任何超过 96px 的异常上抛都必须被正确记峰 ⇒ **保留**。
	#
	# 【为什么无条件 `maxf` 是安全的】`_peak` 是**单调非减**的：下落帧 `z_visual` 更小，
	# `maxf` 原样保留旧值 ⇒ 无条件下执行**不会**把峰值抬高，也不会被下落帧写坏。
	# ⛔ **不要**改回 `if z_vel > 0.0` —— 那等于重新漏掉封顶帧的真实峰值。
	_peak = maxf(_peak, z_visual)

	if z_visual <= 0.0:
		z_visual = 0.0
		z_vel = 0.0
		_grounded = true
		set_process(false)
		_apply_visual()
		landed.emit(_peak)
		return

	_apply_visual()

# ============================================================ 渲染

## 把 `z_visual` 反映到画面上。**只写 `Body.position.y`、影子和登记过的纯视觉节点**，
## 别的都不碰（判定/碰撞节点一律不在此列）。
func _apply_visual() -> void:
	if _body != null:
		# 负号：Y 向下为正，所以要"向上抬"就是减
		_body.position.y = _body_base_y - z_visual

	_apply_shadow_visual()
	_apply_lift_visual()

## 影子：**留在地面**（`position` / 排序锚一动不动），随高度**缩小 + 变淡**。
##
## 【M1-B】在"缩小 + 变淡"之外新增两个维度（都**不随 `z_visual` 变化**）：
##   ① **恒定 `offset`**（光西北 → 影东南，整数 px，`§7.6.10.1`）；
##   ② **外层柔光**（同顶点、更宽更淡，`§7.6.10.2`）——两层同心、同色，只靠 `scale`/`alpha` 区分。
## 绘制顺序由节点顺序保证（`ShadowOuter` 在 `Shadow` 之前 ⇒ 先画 = 在下层）。
func _apply_shadow_visual() -> void:
	var t := height_ratio()
	# 核心层：`scale = 1.00 − 0.45t`、`alpha = 0.55 − 0.15t`（= 现有 `shadow_min_*`，**未改**）
	_apply_one_shadow(_shadow, _shadow_base_scale, _shadow_base_alpha,
		_shadow_base_offset + shadow_offset, 1.0, shadow_min_scale,
		_shadow_base_alpha, shadow_min_alpha, t)
	# 外层柔光：`scale = 1.35 − 0.74t`、`alpha = 0.22 − 0.16t`
	if _shadow_outer != null:
		_apply_one_shadow(_shadow_outer, _shadow_base_scale, _shadow_outer_color_alpha(),
			_shadow_base_offset + shadow_offset, shadow_outer_scale_max, shadow_outer_scale_min,
			shadow_outer_alpha_max, shadow_outer_alpha_min, t)

## 单层影子的应用。`scale(t) = base × lerp(scale_max, scale_min, t)`；
## `alpha(t)` 用**绝对值**端点，再除以该层素材本来的 alpha 换算成 `modulate`
##（沿用 `shadow_min_alpha` 的口径：调参看到的就是最终画出来的 alpha）。
##
## ⚠ **只写 `offset` / `scale` / `modulate.a`** —— 三个都进不了判定，`position` 一律不碰
##（`D-21`：视觉高度轴只影响渲染）。
func _apply_one_shadow(layer: Node2D, base_scale: Vector2, base_alpha: float, off: Vector2,
		scale_max: float, scale_min: float, alpha_max: float, alpha_min: float, t: float) -> void:
	if layer == null:
		return
	var poly := layer as Polygon2D
	if poly != null:
		poly.offset = off
	layer.scale = base_scale * lerpf(scale_max, scale_min, t)
	if base_alpha > 0.001:
		layer.modulate.a = lerpf(alpha_max, alpha_min, t) / base_alpha
	else:
		layer.modulate.a = lerpf(1.0, alpha_min, t)

## 某个影子节点的 `offset`（非 `Polygon2D` 时返回零向量）
func _shadow_offset_of(node: Node2D) -> Vector2:
	var poly := node as Polygon2D
	return poly.offset if poly != null else Vector2.ZERO

## 【C33】额外抬升的纯视觉节点（枪 / 刀光 / 炮管 / 爪）。
##
## 【为什么必须反向旋转】父节点（`AimPivot`）会转到瞄准方向，而"抬高"是**世界坐标**
## 的向上 ⇒ 局部偏移要按 `-父节点全局旋转` 转回去。不做这一步的话，
## 瞄准朝右时正常，朝上时会变成"往左抬"。
func _apply_lift_visual() -> void:
	if _lifts.is_empty():
		return
	for entry in _lifts:
		var lift_node: Node2D = entry["node"]
		if not is_instance_valid(lift_node):
			continue
		var offset := Vector2(0.0, -z_visual)
		var parent_2d: Node2D = entry["parent"]
		if parent_2d != null:
			offset = offset.rotated(-parent_2d.global_rotation)
		var base: Vector2 = entry["base"]
		lift_node.position = base + offset

## 影子素材本来的 alpha（Polygon2D 的 color.a）。
## 影子节点是 Polygon2D 而不是 Sprite2D，alpha 写在 `color` 里。
func _shadow_color_alpha() -> float:
	var poly := _shadow as Polygon2D
	if poly != null:
		return poly.color.a
	return _shadow.modulate.a

## 【M1-B】外层柔光素材本来的 alpha。外层是运行时克隆出来的，基准 `color.a = 0.22`。
func _shadow_outer_color_alpha() -> float:
	if _shadow_outer == null:
		return shadow_outer_alpha_max
	var poly := _shadow_outer as Polygon2D
	if poly != null:
		return poly.color.a
	return _shadow_outer.modulate.a
