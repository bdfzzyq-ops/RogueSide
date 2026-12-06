class_name ArenaFloor
extends Node2D

## ============================================================================
## 地面与地形绘制
## ============================================================================
##
## 【职责】把"地板 + 外围墙 + 掩体柱"画出来。
## 碰撞体不在这里 —— 它们由 `game.gd` 生成 `StaticBody2D`，
## 本节点只负责**画**。刻意把"画"和"碰"分开，是因为：
##   - 碰撞体是一堆带形状的节点，绘制只需要一组矩形，混在一起会写得很乱；
##   - 用 `draw_texture_rect(..., tile=true)` 画贴图是**保证平铺**的，
##     而给每个碰撞体挂 Sprite2D 得靠 region + texture_repeat，行为更微妙。
##
## 【地砖 32×32】取自美术产出的 `assets/tiles/tile_*.png`。
## 房间 864×544 正好是 27×17 格，所有墙/掩体的坐标也都是 32 的整数倍，
## 所以每个矩形各自平铺也能与全局网格对齐（不会出现砖缝错位）。
##
## ---------------------------------------------------------------------------
## 【C28 地形 2.5D 化（2026-10-08，用户二次强调"障碍物仍然是 2D 风格没有立体感"）】
## ---------------------------------------------------------------------------
## 每个墙/掩体从"一块平面砖纹"改成**两段式**：
##
##     ┌──────────────────────────┐  ← 顶面：平铺 `tile_*_top.png`（亮 `#4A5474`）
##     │  顶 面（俯视投影，亮）    │     尺寸 = 物件矩形本身（D-04 的 64 / 96，32 的整数倍）
##     └──────────────────────────┘  ← 接缝 1px 由侧面贴图第 0 行承担
##     │  侧 面（南向立面，暗）    │  ← `side_height()` = **8px = cell/4**
##     ────────────────────────────  ← 末行 1px 接地暗带
##
## **硬约束（逐条都有裁决背书，别顺手改）**：
##   ① 立面**不参与碰撞/判定**（`D-21`：视觉高度轴只影响渲染）——碰撞矩形 `r` 一个字没动；
##   ② 立面**在矩形南边外侧** `cell/4`，**不覆盖顶面**（`美术规范 §7.7.3`）；
##   ③ 不做任何运行时缩放（`D-21`），不改 `zoom`（`D-02`），不用独立 `CanvasLayer`（`D-05`）；
##   ④ ~~本节点在 `World` 下、**不参与 `Entities` 的 y_sort**，只按固定 5 层顺序一次画完。~~
##      ⚠ **2026-10-09 已改（task-38 / BUG-2-A，用户报"影子被投在本应遮住角色的障碍物上"）**：
##      **当初为什么这么定**：C28 的 2.5D 只是"顶面 + 南向立面"，本节点一个 `_draw()` 一次画完 5 层
##      最简单、也最容易验证（纯几何函数 `facade_rect()`/`ao_rect()` 可断言）；
##      而且那时所有实体（玩家/敌人）都在 `Entities` 里，**同 `z_index` 下 `Entities` 整体在 `World` 之上**
##      ⇒ 障碍物**永远不可能挡住角色**。当时没觉得这是问题（俯视角里"挡不住"看起来也能接受）。
##      **为什么现在改**：用户实测发现**角色走到障碍物北侧时不被遮挡**、且**影子压在障碍物顶面上** ——
##      2.5D 的立意在"谁挡住谁"上必须成立，否则立面只是贴纸。
##      **代价**：① 障碍物从"1 个节点一次画完"变成"**每个矩形一个 `ObstacleVisual` 节点**"
##      （绘制调用数 = 矩形数；矩形数是个位数~十位数，实测无压力）；
##      ② 排序键取"矩形**南沿** `r.end.y`"这件事**必须写死并保持**，否则角色在墙边会闪烁；
##      ③ 新增节点**不得**带任何 `CollisionShape2D`/`Area2D`（判定/碰撞一位不动，`D-21`/`D-22`）。
##      **现在**：本节点只画"地板 + 接地暗带（AO）"（贴地、永远在角色之下）；
##      **顶面与立面**由 `ObstacleVisual` 画（`Entities` 的直接子节点 ⇒ 参与 y-sort）。
##      ⇒ **不要把这行改回"固定 5 层"**，那是被用户实测否掉的旧口径。
##
## ⚠ **名字陷阱（踩过就会"改了没效果"）**：旧素材 `tile_wall.png` / `tile_crate.png` 是
## **字节冻结**的（C31 要求既有素材零改动），新图是**另起名字**的 `*_top` / `*_face`。
## 所以 C28 必须**显式改这里的 `preload` 路径** —— 只改绘制逻辑不改路径 = 画面零变化。
## 旧两张 PNG **保留不删**（已无引用，留作备份）。

@export var size: Vector2 = Vector2(864, 544)
## 地砖边长。必须与素材一致（`assets/tiles/tile_*.png` 是 32×32），否则砖缝会错位。
@export var cell: float = 32.0

@export_group("贴图（来自 assets/tiles/）")
@export var floor_texture: Texture2D = preload("res://assets/tiles/tile_floor.png")
## 墙**顶面**（64×32）。【C28】取代旧的 `tile_wall.png`（32×32 平面砖纹）。
@export var wall_texture: Texture2D = preload("res://assets/tiles/tile_wall_top.png")
## 掩体**顶面**（64×64）。【C28】取代旧的 `tile_crate.png`。
@export var crate_texture: Texture2D = preload("res://assets/tiles/tile_crate_top.png")
## 墙**南向立面**（32×8，暗 `#2A3145`）。纯视觉外延，按 `cell` 一循环无缝平铺。
@export var wall_face_texture: Texture2D = preload("res://assets/tiles/tile_wall_face.png")
## 掩体**南向立面**（32×8）。
@export var crate_face_texture: Texture2D = preload("res://assets/tiles/tile_crate_face.png")

## 贴图缺失时的兜底颜色（不会真的缺，但别让地板变透明）
## ⚠【task-30 / `Design/22`】这是**场景默认值**（= 第 1 关的 `TERRAIN_DARK`）⇒ 关卡色必须
## **运行时覆盖**：`GameController` 在 `_build_room()` 里调 `set_stage()`，否则第 2 关仍用第 1 关的色。
@export var fallback_color: Color = Palette.TERRAIN_DARK

## **A/B 对照开关**（默认 `true`）。关掉它就回到 M1-A 之前的样子（画面上没有接地暗带）。
## 【为什么留这个开关】M1 的两项（AO / 影子双层）是**观感**改动，验收要靠**同场景开/关对照截图**；
## 没有开关就只能靠"换代码再跑一遍"来对照，既慢又容易把两次的机位拍歪。
## ⚠ 它**只影响绘制**，不参与碰撞/判定（`D-21`）。
@export var ao_enabled: bool = true

## 立面高度的分母：`cell / SIDE_DIVISOR` = 32 / 4 = **8px**（`美术规范 §7.7.3` 的 `CELL/4`）。
##
## 【为什么不直接写死 8】规范给的是**比例**（`CELL/4`）而不是"永远 8 像素"：
## 32 的地砖下恰好是 8；把它写成由 `cell` 推导，将来地砖尺寸一变立面跟着走，
## 不会出现"地砖换了、立面还是 8px"的错位。
const SIDE_DIVISOR: float = 4.0

## 接地暗带（AO）宽度：**1px 硬值**（`美术规范 §7.7.9.1`）。
## ⚠ **不许加粗到 2px** —— 那会与 `§7.7.4` 的 1px 接缝一起被读成"描边加粗"（违反 `§7.7.2` 铁律）。
## 要更明显只能调 `AO_ALPHA`（`§7.7.9.4`）。
const AO_WIDTH: float = 1.0
## AO 的 alpha。**只调 alpha、不许换色**（`§7.7.9.4`：换色会破坏 `§7.7.2` 的三级明度阶梯）。
const AO_ALPHA: float = 0.40

## 墙与掩体的矩形列表，由 GameController 在生成房间时灌进来
var _wall_rects: Array[Rect2] = []
var _pillar_rects: Array[Rect2] = []

## 【task-30 / `Design/22`】本关序号（大关 1~5）—— **关卡内容层 6 个键的取色依据**。
## ⛔ UI/HUD 的色**不走这里**（它们继续直接用 `Palette.*` 常量：UI 不该随关变色）。
var stage: int = 1

## ---------------------------------------------------------------- 【森林主题（第 1 关）】
## 用户 2026-10-17：「第一关的场地应该为森林，生成一些素材替换掉现在的墙壁和掩体」。
## ⇒ 第 1 关：地板换草地、边界换树墙、掩体换营地装饰（篝火/帐篷/树/木桩/箭靶/王像）。
## ⚠ **只换"看起来是什么"，不碰任何碰撞矩形**：碰撞仍由 `game.gd` 的 `_wall_rects`/`_pillar_rects` 决定
##（`D-21`/`D-22` 的"画与碰分离"在这里继续保持）。
const FOREST_FLOOR: Texture2D = preload("res://assets/sprites/decor/forest_floor.png")
const FOREST_HEDGE: Texture2D = preload("res://assets/sprites/decor/forest_hedge.png")
const DECOR_TREE: Texture2D = preload("res://assets/sprites/decor/decor_tree.png")
const DECOR_TENT: Texture2D = preload("res://assets/sprites/decor/decor_tent.png")
const DECOR_CAMPFIRE: Texture2D = preload("res://assets/sprites/decor/decor_campfire.png")
const DECOR_POST: Texture2D = preload("res://assets/sprites/decor/decor_post.png")
const DECOR_TARGET: Texture2D = preload("res://assets/sprites/decor/decor_target.png")
const DECOR_STATUE: Texture2D = preload("res://assets/sprites/decor/decor_statue.png")

## 【`D-218`】第 2 关（沙漠）的地形与掩体贴图 —— 与森林那套同尺寸、同风格（平涂硬边、1px 描边）。
## ⛔ 与森林并列而不是替换：`is_forest()` 那条线逐位不变（g06 钉着森林的 α 包围盒与碰撞口径）。
const DESERT_FLOOR: Texture2D = preload("res://assets/sprites/decor/desert_floor.png")
const DESERT_WALL: Texture2D = preload("res://assets/sprites/decor/desert_wall.png")
const DECOR_OBELISK: Texture2D = preload("res://assets/sprites/decor/decor_obelisk.png")
const DECOR_RUIN: Texture2D = preload("res://assets/sprites/decor/decor_ruin.png")
const DECOR_BONES: Texture2D = preload("res://assets/sprites/decor/decor_bones.png")
const DECOR_CACTUS: Texture2D = preload("res://assets/sprites/decor/decor_cactus.png")
const DECOR_POTS: Texture2D = preload("res://assets/sprites/decor/decor_pots.png")
const DECOR_SKULL: Texture2D = preload("res://assets/sprites/decor/decor_skull.png")

var _default_floor_texture: Texture2D = null
var _default_wall_texture: Texture2D = null

func _ready() -> void:
	_default_floor_texture = floor_texture
	_default_wall_texture = wall_texture

## 本关是不是森林主题（第 1 关 = 是；其它关维持原石质主题）
func is_forest() -> bool:
	return stage == 1

## 【`D-218`】第 2 关 = 沙漠主题。
func is_desert() -> bool:
	return stage == 2

## 某个掩体矩形用哪张装饰贴图（**确定性**：同一个矩形永远同一张，否则每帧闪烁）。
## 尺寸优先：96 宽 → 帐篷/王像；64 宽 → 树/篝火/箭靶；更窄 → 木桩。
func decor_texture_for(r: Rect2) -> Texture2D:
	var wider := int(maxf(r.size.x, r.size.y))
	var pool: Array[Texture2D] = []
	if is_desert():
		# 沙漠：按矩形尺寸选池（确定性，⛔ 不用随机 —— 随机会让掩体每帧变脸）
		if wider >= 96:
			pool = [DECOR_RUIN, DECOR_OBELISK]
		elif wider >= 64:
			pool = [DECOR_BONES, DECOR_CACTUS, DECOR_POTS]
		else:
			pool = [DECOR_SKULL]
	elif is_forest():
		if wider >= 96:
			pool = [DECOR_TENT, DECOR_STATUE]
		elif wider >= 64:
			pool = [DECOR_TREE, DECOR_CAMPFIRE, DECOR_TARGET]
		else:
			pool = [DECOR_POST]
	if pool.is_empty():
		return null
	var h := int(r.position.x) * 31 + int(r.position.y) * 17 + wider * 7
	return pool[posmod(h, pool.size())]

## 装饰贴图画在哪：居中于矩形（贴图比矩形大时也居中 ⇒ 掩体"露出"一点是刻意的，读起来像树冠）
func decor_rect(r: Rect2, tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2(r.position, Vector2.ZERO)
	var ts := tex.get_size()
	return Rect2(r.position + (r.size - ts) * 0.5, ts)

# ---------------------------------------------------------------- 装饰图的"实心区"（碰撞对齐用）
## 【用户 2026-10-18 实机反馈】"新的障碍物视觉效果看起来和碰撞箱差别过大，针对其视觉效果调整碰撞箱"
##
## 真因：掩体的**碰撞体**一直是逻辑矩形（2~3 格 = 64/96 方箱），而森林主题把它画成
## **不同尺寸、不同形状**的装饰图（`decor_rect()` 居中于矩形）：
##   · 帐篷 96×96 / 王像 64×96 ⇒ **画得比碰撞箱大**（能走进帐篷的帆布里）；
##   · 木桩 32×48 / 箭靶 48×48 ⇒ **画得比碰撞箱小**（离老远就被一堵看不见的墙挡住）。
## 两侧都差 16~32px，玩家一上手就能感觉到"手感不对"。
##
## 修法：碰撞体改成**贴图自己的实心区**——α 包围盒四边各内收 `DECOR_SOLID_MARGIN`，
## 底部再让出 `DECOR_SOLID_SHADOW_FRAC × 高度`（脚下那圈**地影**是纯装饰，不该挡人）。
## ⚠ 只改**掩体**的碰撞；边界墙（树篱贴图按矩形平铺，画多大就占多大）一位不动。
## ⚠ 只改**碰撞**，渲染/y-sort/寻路用的仍是逻辑矩形 `r`（画的位置一个像素都没动）。

## 实心区四周内收（px）。4 = 半格地砖的 1/8，够吃掉像素画的锯齿边，又不至于让角色"贴不上"物件。
const DECOR_SOLID_MARGIN: float = 4.0
## 底部额外让出的地影高度占比（按贴图高度算）。帐篷/王像的椭圆地影约 12 行。
const DECOR_SOLID_SHADOW_FRAC: float = 0.12

## 每张装饰贴图的 **α 包围盒**（贴图像素坐标，`Rect2(x, y, w, h)`）。
## 【为什么要写死】运行时逐像素扫 α 太贵（每间房 2~4 个掩体 × 每张 96×96）；
## 而这张表**可以被测出来**：`g06` 有一条断言逐张重扫 α，与本表逐项比对
## ⇒ 美术换图/改图后**立刻红**，不会静悄悄让碰撞箱飘走。
## 键 = 贴图文件名（`decor_texture_for()` 的返回值的 `resource_path` 末段）。
const DECOR_ALPHA_BBOX: Dictionary = {
	&"decor_tent": Rect2(7, 0, 83, 94),
	&"decor_tree": Rect2(9, 6, 47, 56),
	&"decor_campfire": Rect2(5, 7, 55, 51),
	&"decor_post": Rect2(3, 1, 27, 47),
	&"decor_target": Rect2(5, 4, 39, 44),
	&"decor_statue": Rect2(5, 3, 59, 93),
	# 【`D-218`】沙漠掩体（值与 `assets/sprites/decor/decor_*.png` 的 α 包围盒逐像素一致）
	&"decor_obelisk": Rect2(12, 11, 40, 85),
	&"decor_ruin": Rect2(8, 44, 88, 52),
	&"decor_bones": Rect2(6, 18, 53, 46),
	&"decor_cactus": Rect2(12, 12, 44, 52),
	&"decor_pots": Rect2(6, 22, 40, 26),
	&"decor_skull": Rect2(1, 9, 31, 39),
}

## 贴图 → 它的 α 包围盒（贴图局部坐标）。表里没有的退化成整张贴图（**不会崩、也不会漏碰撞**）。
func decor_alpha_bbox(tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2()
	var key := StringName(tex.resource_path.get_file().get_basename())
	if DECOR_ALPHA_BBOX.has(key):
		return DECOR_ALPHA_BBOX[key]
	return Rect2(Vector2.ZERO, tex.get_size())

## 底部要让出的**地影高度**（px，按 α 包围盒高度算，不是按贴图尺寸 ——
## 贴图四周有透明留白，用贴图尺寸会把留白也当成"地影"多让一截）。
## 抽成独立函数，测试才能与实现用**同一个口径**断言（`g06` 曾经因为一处用 bbox、一处用 tex.size 差 1px 而红）。
func decor_shadow_trim(tex: Texture2D) -> float:
	if tex == null:
		return 0.0
	return roundf(decor_alpha_bbox(tex).size.y * DECOR_SOLID_SHADOW_FRAC)

## 某件装饰图的**实心区**（世界坐标）：α 包围盒内收后的矩形，再搬到 `decor_rect()` 的位置上。
func decor_solid_rect(r: Rect2, tex: Texture2D) -> Rect2:
	if tex == null:
		return r
	var bb := decor_alpha_bbox(tex)
	var bottom_trim := decor_shadow_trim(tex)
	var m := DECOR_SOLID_MARGIN
	var solid := Rect2(
		bb.position + Vector2(m, m),
		bb.size - Vector2(m * 2.0, m + bottom_trim))
	if solid.size.x <= 0.0 or solid.size.y <= 0.0:
		return decor_rect(r, tex)          # 退化兜底：绝不返回空矩形（空碰撞 = 能穿模）
	return Rect2(decor_rect(r, tex).position + solid.position, solid.size)

## 【**唯一的碰撞口径**】某个掩体矩形实际该占多大：
## 森林 + 能拿到装饰图 ⇒ 贴图实心区；否则 = 逻辑矩形（木箱/石墙主题逐位不变）。
func pillar_collision_rect(r: Rect2) -> Rect2:
	var tex := decor_texture_for(r)
	if tex == null:
		return r
	return decor_solid_rect(r, tex)


## 设置本关序号 ⇒ **运行时覆盖** `fallback_color`（见它的注释）+ 立刻重画。
## 第 1 关顺带把"地形/边界"贴图换成森林（第 2 关起换回原贴图）。
## 越界（0 / 99 / 负数）由 `Palette.stage_color()` 内部回退第 1 关，这里不做二次判断。
func set_stage(s: int) -> void:
	stage = s
	fallback_color = Palette.stage_color(stage, &"terrain_dark")
	if is_forest():
		floor_texture = FOREST_FLOOR
		wall_texture = FOREST_HEDGE
	elif is_desert():
		floor_texture = DESERT_FLOOR
		wall_texture = DESERT_WALL
	else:
		if _default_floor_texture != null:
			floor_texture = _default_floor_texture
		if _default_wall_texture != null:
			wall_texture = _default_wall_texture
	queue_redraw()

func setup(arena_size: Vector2, wall_rects: Array[Rect2], pillar_rects: Array[Rect2]) -> void:
	size = arena_size
	_wall_rects = wall_rects
	_pillar_rects = pillar_rects
	queue_redraw()

# ---------------------------------------------------------------- C28 查询（也给测试用）

## 南向立面的高度（px）= `cell / 4`。`cell = 32` ⇒ **8.0**。
func side_height() -> float:
	return cell / SIDE_DIVISOR

## 某个物件矩形的**南向立面**矩形：从 `r` 的**下沿**开始、同宽、高 `side_height()`。
##
## 【这个函数独立出来的意义】"两段式（顶面 + 立面）"这件事因此可以**纯几何**验证：
## 立面必须 ① 与顶面**严丝合缝**（`facade.position.y == r.end.y`，不叠不缝）、
## ② **不覆盖顶面**（`facade.position.y >= r.end.y`）、③ 不与 `r` 相交。
## 测试直接断言这三条，比"跑一遍没崩"强得多。
func facade_rect(r: Rect2) -> Rect2:
	return Rect2(r.position + Vector2(0.0, r.size.y), Vector2(r.size.x, side_height()))

## 某个物件矩形的**接地暗带（AO）**矩形（M1-A，`美术规范 §7.7.9.1` / §7.7.9.5）：
## 从**立面之外**再往南 `AO_WIDTH` 那一条（`r.end.y + side_height()` 起，同宽、恒 1px）。
##
## 【为什么也做成纯几何函数】"AO 在立面之外、不与接缝/顶面重叠、不与立面相交、不越出物件宽度"
## 这四条因此能**直接断言**（与 `facade_rect()` 同一套做法），比"跑一遍没崩"强得多。
##
## ⚠ **AO 只是画**：它不参与碰撞、判定、AI、寻路（`D-21`），也不改碰撞矩形的尺寸。
func ao_rect(r: Rect2) -> Rect2:
	return Rect2(r.position + Vector2(0.0, r.size.y + side_height()),
		Vector2(r.size.x, AO_WIDTH))

## AO 的颜色：`OUTLINE` `#0B0E17` + `alpha 0.40`。
## ⚠ **不能换成 `TERRAIN_DARK`**：`#1A1F2E` 与地板基色**逐字节相同** ⇒ 叠上去 Δ=0、完全不可见
##（`美术规范 §7.7.9.2` 的踩坑记录：这是本节最重要的一处纠正）。
## 【task-30】色值改走 `stage_color(stage, &"ao")`（第 1 关 = `OUTLINE`，**逐位不变**）；
## `AO_ALPHA` 仍是本文件的常量（**只调 alpha、不许换色**这条不变）。
func ao_color() -> Color:
	var c := Palette.stage_color(stage, &"ao")
	return Color(c.r, c.g, c.b, AO_ALPHA)

# ---------------------------------------------------------------- 绘制（5 层，顺序见 §10.4）

func _draw() -> void:
	# 第 1 层：地板。按地砖平铺、不要拉伸（拉伸会毁掉像素画）。
	# 地板是**无高度**的平面 ⇒ C28 不给它画立面。
	if floor_texture != null:
		draw_texture_rect(floor_texture, Rect2(Vector2.ZERO, size), true)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), fallback_color, true)

	# ⚠ 【task-38 / BUG-2-A（2026-10-09）】**障碍物的顶面与立面已从这里移走** ——
	# 它们现在由 `ObstacleVisual`（`Entities` 的**直接子节点**）逐个绘制，以便参与 y-sort 遮挡角色。
	# 这里只保留"地板 + 接地暗带（AO）"这两层**贴地**的东西 ——
	# 它们是地面装饰，必须永远在角色之下（AO 若跟着参与 y-sort，角色踩上去会被压住）。
	# 新绘制入口：`draw_obstacle_layers()`（同一个文件的纹理/口径，供 `ObstacleVisual` 调用，避免两套实现）。

	# 第 6 层（M1-A）：**接地暗带（AO）** —— 每个物件的南沿、**在立面之外 1px**。
	# ⚠ 与"哪一侧"有关的三条（§7.7.9.1）：只画南侧；内侧（东/西/北）**不画**；
	#    多矩形相接时各画各的 1px（X 区间不相交 ⇒ 既不重叠也不加粗，相接处看不到竖线）。
	# ⚠ 与 `§7.7.4` 的 1px 接缝**不在同一行**（接缝在立面第 0 行 = 北端；AO 在南端之外）⇒ 不会被读成"描边加粗"。
	_draw_landing_ao(_wall_rects)
	# 【用户 2026-10-18 实机反馈】"新的障碍物如帐篷下边都有一条细线"
	#   真因：森林主题（第 1 关）的掩体**不是方箱**，而是帐篷 / 树 / 篝火这类**装饰图**
	#   （`draw_obstacle_layers()` 里 `pillar` + 拿得到装饰图那条分支；`D-218` 起沙漠同理），可 AO 仍按**矩形**在南沿
	#   外 8px 画一根 1px 直线 ⇒ 那根线落在装饰图旁边/下方，像凭空多出来的一条缝。
	#   ⇒ 只要掩体走"装饰图"这条分支，就**不画掩体的 AO**；边界墙照旧（树墙下沿本来就该是一条连续底边）。
	if not pillar_decor_active():
		_draw_landing_ao(_pillar_rects)

## 掩体是否正在用**装饰图**绘制（森林 / 沙漠主题的那条分支）。
## ⚠ 必须**与 `draw_obstacle_layers()` 的判断保持一致**：那边是 `pillar` 且
##   `decor_texture_for(r) != null` 才走装饰 —— 这里也按"至少有一个掩体能拿到装饰图"来判，
##   否则会出现在"装饰图缺失、退回木箱"时掩体没有 AO 的空缺。
## 【`D-218`】不再按 `is_forest()` 硬判：沙漠主题同样有装饰图（否则第 2 关会在装饰旁边多出一根细线）。
func pillar_decor_active() -> bool:
	for r in _pillar_rects:
		if decor_texture_for(r) != null:
			return true
	return false

## 【task-38 / BUG-2-A】把**单个障碍物**的"顶面 → 南向立面"画到任意 `CanvasItem` 上
##（`ci` = `ObstacleVisual`，它自己的原点是该矩形的**南沿** ⇒ 这里把世界坐标换算成它的局部坐标）。
## ⚠ **只此一处实现**：`ArenaFloor._draw()` 已不再画障碍物，`ObstacleVisual` 调本函数 ⇒ 不会两套漂移。
## ⚠ 顺序与 §7.7.3 一致：**先顶面、后立面**（立面画在矩形之外、不覆盖顶面）。
func draw_obstacle_layers(ci: CanvasItem, r: Rect2, pillar: bool) -> void:
	if ci == null or r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var local := Rect2(r.position - ci.global_position, r.size)
	# 【森林主题（第 1 关）】掩体不再画"木箱顶面 + 立面"，而是画一件营地装饰（帐篷/树/篝火/…）。
	# 边界墙仍是树墙（`wall_texture` 已在 `set_stage()` 换过），照常平铺。
	# 【`D-218`】判据改成"拿得到装饰图"，不再是 `is_forest()` —— 沙漠主题也有自己的一套装饰，
	# 只认森林会害得第 2 关的掩体画成木箱。
	if pillar:
		var decor := decor_texture_for(r)
		if decor != null:
			var dr := decor_rect(r, decor)
			ci.draw_texture(decor, dr.position - ci.global_position)
			return
	var top_tex := crate_texture if pillar else wall_texture
	var face_tex := crate_face_texture if pillar else wall_face_texture
	var top_fb := Palette.stage_color(stage, &"terrain_mid" if pillar else &"terrain_dark")
	var face_fb := Palette.stage_color(stage, &"terrain_dark" if pillar else &"terrain_mid")
	if top_tex != null:
		ci.draw_texture_rect(top_tex, local, true)
	else:
		ci.draw_rect(local, top_fb, true)
	var h := side_height()
	if h > 0.0:
		var face := Rect2(local.position + Vector2(0.0, local.size.y), Vector2(local.size.x, h))
		if face_tex != null:
			ci.draw_texture_rect(face_tex, face, true)
		else:
			ci.draw_rect(face, face_fb, true)


## 顶面：按地砖网格平铺（`tile = true` 保证无缝，且不会重采样）
func _draw_tiled_rects(rects: Array[Rect2], texture: Texture2D, fallback: Color) -> void:
	for r in rects:
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		if texture != null:
			draw_texture_rect(texture, r, true)
		else:
			draw_rect(r, fallback, true)

## 南向立面：贴在每个矩形**南边（下沿）外侧** `side_height()` 那一条。
##
## 【为什么立面必须在顶面之后画】它画在矩形**外面**、不覆盖顶面；顺序反了会把顶面下沿盖住，
## 掩体会看起来被压扁（§7.7.3 的图就是"顶面在上、立面在下"）。
func _draw_facades(rects: Array[Rect2], texture: Texture2D, fallback: Color) -> void:
	var h := side_height()
	if h <= 0.0:
		return
	for r in rects:
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		var face := facade_rect(r)
		if texture != null:
			draw_texture_rect(texture, face, true)
		else:
			draw_rect(face, fallback, true)

## 第 6 层：**接地暗带（AO）**（M1-A）。逐个物件在南沿之外画 1px 的 `OUTLINE @ 0.40`。
##
## 【为什么不合并相邻矩形再画】合并要引入"扫描线合并"这类额外几何；而**相邻矩形各自画**
## 天然满足"相接处不加粗"——两个矩形的 X 区间首尾相接但**不相交**，画出来就是一条连续的 1px
## 横线（没有像素被画两次），且全程不画竖线 ⇒ 拐角也不会出现 2px 厚块（`§7.7.9.1`）。
func _draw_landing_ao(rects: Array[Rect2]) -> void:
	if not ao_enabled:
		return
	var c := ao_color()
	for r in rects:
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		draw_rect(ao_rect(r), c, true)
