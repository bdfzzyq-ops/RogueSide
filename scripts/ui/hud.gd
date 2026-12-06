class_name GameHud
extends CanvasLayer

## ============================================================================
## HUD
## ============================================================================
##
## 【职责】显示血量、武器、房间进度、位移冷却、临时提示、准星。
##
## 【坐标为什么写死 640×360】工程视口固定 640×360（stretch = viewport），
## 所以 Control 的坐标空间恒等于 640×360，写常量比到处算锚点更直观也更好改。
##
## 【字体】按《美术规范》第九节：
##   - 必须用点阵像素字体（不是矢量系统字体，矢量字在低分辨率下渲染再放大明显发虚）
##   - **字号只能用 12 的倍数，且规范只给了 12 / 24 两档**（12 = 小字/提示，24 = 正文/标题）
##   - 屏幕安全边距 16px
##   - **文字位置必须取整**（roundf），否则点阵字被重采样糊掉
## 字体资源是 Fusion Pixel Font（缝合像素字体）12px 比例模式，
## OFL-1.1 授权，许可证见 assets/fonts/LICENSE-OFL.txt。
## ⚠ 该字体设计尺寸就是 12px，所以 12 / 24 都是清晰的整数倍；不要用 13、18、48 这类值。

const VIEW := Vector2(640.0, 360.0)

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf"
## 字号只有这两档（《美术规范》§九）。标题也是 24，不是 48。
const SIZE_SMALL := 12
const SIZE_BODY := 24

## 颜色全部取自《美术规范》第六节的调色板（scripts/data/palette.gd）
const OUTLINE_COLOR := Palette.OUTLINE
const HP_FULL := Palette.ENEMY_MID
const HP_EMPTY := Palette.TERRAIN_DARK
const DASH_READY := Palette.PLAYER_MID
const DASH_CHARGING := Palette.PLAYER_DARK
const BAR_BG := Palette.TERRAIN_DARK
const TEXT_COLOR := Palette.PLAYER_HILIGHT

## 位移冷却条 88×6（次级信息，允许比血条薄）
const DASH_BAR := Vector2(88.0, 6.0)
## 屏幕安全边距（《美术规范》§九 / `INTERFACE.md §1`）—— **不许改**
const MARGIN := 16.0
## 【task-40】回血相关文字的颜色（治疗绿；与 `player.gd::HEAL_RING_COLOR` 同色 ⇒ 角色光环与 HUD 提示同色）
const HEAL_TEXT_COLOR := Color(0.545, 0.902, 0.588)      # `#8BE696`

## ============================================================
## 【I1 / task-23 / 用户 2026-10-09 直接指令】HUD 布局
## ============================================================
## 用户原话：「**HUD 左上角血条下面弹药条，武器名字和预览在右下角放一个圆圈**」
##          「**血量后期可能很多，所以改成横条而非分格，上面显示 当前血量/血量上限**」
##          「**弹药也是这个逻辑**」
##
## ⚠ **`INTERFACE.md §1` 的两个数字一个都不许改**：安全边距 `MARGIN = 16`、**血条厚度 12px**。
## 本次改动**没有**碰 `§1`：血条还是 12px 厚（只是从"分格行"变成"一条横条"），
## 左上仍然从 `MARGIN` 起。
##
## 【左上两条横条的公共几何】
##   `BAR_X = MARGIN = 16`（贴安全边距）· `BAR_W = 200`（右缘 216 ⇒ 离右上房间标签 `x = 364` 还有 148px）
##   `BAR_H = 12`（**= §1 的血条厚度**；弹药条沿用同一口径 —— 用户说"弹药也是这个逻辑"）
const BAR_X := MARGIN
const BAR_W := 200.0
const BAR_H := 12.0
## 血量：文字在条**上面**（用户原话"上面显示 当前血量/血量上限"），12px 字
## 【`D-270`】经验条 + 等级：用户要求「血条上方增加经验条和局外局内等级」⇒ 左上这一列改成
##   经验文字 / 细经验条 / 血量文字 / 血条 / 弹药文字 / 弹药条 / 蓝条，整体下移。
##   ⚠ 这里只动**纵向常量**：测试断言都写 `hp_bar_rect()` / `ammo_bar_rect()` 这类函数与相对关系，
##   不钉绝对 y，所以整体下移不会破测。
const EXP_TEXT_Y := MARGIN                           # 16（16..28）
const EXP_BAR_Y := EXP_TEXT_Y + SIZE_SMALL + 2.0     # 30（30..36）
const EXP_BAR_H := 6.0                               # 细条：与 12px 厚的血条一眼区分
const HP_TEXT_Y := EXP_BAR_Y + EXP_BAR_H + 4.0       # 40（40..52）
const HP_BAR_Y := HP_TEXT_Y + SIZE_SMALL + 2.0       # 54（54..66：厚度仍是 12）
## 弹药：**血条正下方**（用户原话"血条下面弹药条"），同一套"文字 + 条"
const AMMO_TEXT_Y := HP_BAR_Y + BAR_H + 4.0          # 70（70..82）
const AMMO_BAR_Y := AMMO_TEXT_Y + SIZE_SMALL + 2.0   # 84（84..96）
## 蓝条：排在弹药条下方、同一列。**钩子**：现役角色 `has_mana = false` ⇒ 结构上不画。
const MANA_BAR_Y := AMMO_BAR_Y + BAR_H + 4.0         # 100（100..112）

## 【`D-270`】右上角资源行：金币 / 材料（12px，右对齐）。房间标签整体下移一行给它让位。
##   两行布局：资源行 y=16 / 房间标签 y=32 / 房间图 `MAP_Y`=84 不动 ⇒ 三者互不重叠。
const RES_TEXT_Y := MARGIN                           # 16（16..28）
const ROOM_TEXT_Y := RES_TEXT_Y + SIZE_SMALL + 4.0   # 32（32..56，24px 字）
const RES_W := 96.0                                  # 金币 / 材料各自的标签宽（右对齐）
const RES_GAP := 8.0
## 金币标签的右缘贴安全边距；材料标签排在它左边一格
const GOLD_TEXT_X := VIEW.x - MARGIN - RES_W          # 528（528..624）
const MAT_TEXT_X := GOLD_TEXT_X - RES_GAP - RES_W     # 424（424..520）
## 「+N」小字：各自贴在对应计数**左边**，同一行往上浮
const GAIN_W := 56.0
const GAIN_TIME := 0.8
const GAIN_RISE := 8.0

## 右下角「武器名 + 预览」圆圈。**圆心与半径都是常量**，测试按它们断言。
##
## 【位置的三条约束（缺一不可）】
##   ① 右缘贴安全边距、下缘**不压底部提示行**：`CY = VIEW.y - MARGIN(16) - 字高(12) - 4 - R`
##      ⇒ 圆的下缘 = `360 - 16 - 12 - 4 = 328` < 提示行 `y = 332`；
##   ② 与右上「房间」标签（`x = 364..624`、`y = 16..46`）**不重叠**（圆的 y 从 264 起）；
##   ③ 不与左上两条横条重叠（圆 `x` 从 560 起，左区右缘 216）。
const WEAPON_RING_R := 32.0
const WEAPON_RING_CX := VIEW.x - MARGIN - WEAPON_RING_R                       # 592
const WEAPON_RING_CY := VIEW.y - MARGIN - SIZE_SMALL - 4.0 - WEAPON_RING_R    # 296

## 血量条矩形（**宽度固定** —— 不随 `max_health` 变长）
static func hp_bar_rect() -> Rect2:
	return Rect2(BAR_X, HP_BAR_Y, BAR_W, BAR_H)

static func ammo_bar_rect() -> Rect2:
	return Rect2(BAR_X, AMMO_BAR_Y, BAR_W, BAR_H)

static func mana_bar_rect() -> Rect2:
	return Rect2(BAR_X, MANA_BAR_Y, BAR_W, BAR_H)

## 【`D-270`】经验条矩形（细条，宽度与血条同列同宽）
static func exp_bar_rect() -> Rect2:
	return Rect2(BAR_X, EXP_BAR_Y, BAR_W, EXP_BAR_H)

## 右上角金币 / 材料标签的左上角（右对齐标签 ⇒ 真实绘制从 x 起算、到 x+RES_W 结束）
static func gold_text_pos() -> Vector2:
	return Vector2(GOLD_TEXT_X, RES_TEXT_Y)

static func materials_text_pos() -> Vector2:
	return Vector2(MAT_TEXT_X, RES_TEXT_Y)

## 「+N」小字的位置：贴在各自计数的**左侧**同一行（往上浮由 `_process` 动）
static func gold_gain_pos() -> Vector2:
	return Vector2(GOLD_TEXT_X - GAIN_W, RES_TEXT_Y)

static func materials_gain_pos() -> Vector2:
	return Vector2(MAT_TEXT_X - GAIN_W, RES_TEXT_Y)

static func weapon_ring_center() -> Vector2:
	return Vector2(WEAPON_RING_CX, WEAPON_RING_CY)

## 圆的**外接矩形**（测试用它判"不与房间标签 / 底部提示行重叠"）
static func weapon_ring_rect() -> Rect2:
	var c := weapon_ring_center()
	return Rect2(c - Vector2(WEAPON_RING_R, WEAPON_RING_R), Vector2(WEAPON_RING_R * 2.0, WEAPON_RING_R * 2.0))

## 条内填充矩形：`ratio ∈ [0,1]`，**永远不超出条本身**
## （测试用它证明"20/20 时条不变长"——填充比例变、条的几何不变）
static func bar_fill(rect: Rect2, ratio: float) -> Rect2:
	return Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y))

## 圆内：16×16 武器预览图的位置（水平居中、略偏上，给下面两行文字让位）
static func weapon_icon_in_ring() -> Rect2:
	return Rect2(weapon_ring_center() + Vector2(-8.0, -14.0), Vector2(16.0, 16.0))

## 圆内：武器名的左上角（12px、居中、宽度 = 圆直径）
static func weapon_name_pos() -> Vector2:
	return Vector2(WEAPON_RING_CX - WEAPON_RING_R, WEAPON_RING_CY + 2.0)

## 圆内：武器槽位文字（`1/2`）的左上角 —— 保留 task-22 之前 `_weapon_label` 里的槽位信息
static func weapon_slot_pos() -> Vector2:
	return Vector2(WEAPON_RING_CX - WEAPON_RING_R, WEAPON_RING_CY + 16.0)

# ------------------------------------------------ task-36 / U1：手持物槽 + 副武器预览

## 【task-36 / U1 3a】手持物槽 = **武器预览圆的左边**（用户原话）。
## 【为什么是 3 个小格而不是"图标 + ×N"】① 容量就是 3（`Loadout.HELD_CAPACITY`），
## "有几件"一眼看出，不用读数字；② 与**装备栏 `slot_held` 里那 3 个小格同一种画法**
##（`inventory_screen.gd::_make_slot_cell`）⇒ 同一信息在两处**不会有两种表达**。
## ⚠ **空槽是显式状态**（`Design/02 §⑩ C-3`）：没东西时**照样画 3 个空框**，不隐藏。
## 几何：3 × 16px + 2 × 4px 间距 = 56px 宽，紧贴主圆左侧 8px ⇒ x = 496..552（右缘 552 < 560 ✓）
const HELD_CELL := Vector2(16.0, 16.0)
const HELD_GAP := 4.0
const HELD_SLOT_W := HELD_CELL.x * 3.0 + HELD_GAP * 2.0          # 56
const HELD_SLOT_X := WEAPON_RING_CX - WEAPON_RING_R - 8.0 - HELD_SLOT_W   # 496
const HELD_SLOT_Y := WEAPON_RING_CY - HELD_CELL.y * 0.5          # 288（与主圆同高）

## 手持物槽整体矩形（测试断言"不越安全边距、不与主圆重叠"）
static func held_slot_rect() -> Rect2:
	return Rect2(HELD_SLOT_X, HELD_SLOT_Y, HELD_SLOT_W, HELD_CELL.y)

## 第 `i` 个小格（0..2）的矩形
static func held_cell_rect(i: int) -> Rect2:
	return Rect2(HELD_SLOT_X + float(i) * (HELD_CELL.x + HELD_GAP), HELD_SLOT_Y,
		HELD_CELL.x, HELD_CELL.y)

## 【task-36 / U1 3b】副武器预览 = **主预览的右上角后方**、**更小**、被主圆遮住一点。
## 画法：**先画副、再画主**（`z` 在主之下）⇒ 主圆自然压住副圆的一侧。
## ⚠ **副武器为空时照样画空框**（与 3a 同一条"空槽是显式状态"的口径，两处保持一致）。
const SUB_RING_R := 12.0
const SUB_RING_OFFSET := Vector2(18.0, -18.0)
## 【切换叠化】时长（秒）。过渡**纯渲染**：只插值"位置 / 半径 / alpha"，
## 武器数据（`current_weapon()` / 弹药 / 判定）在按下的那一帧就已经是新武器了。
const SWAP_TIME := 0.20

# ------------------------------------------------ task-91：Boss 血条 + 休息层常驻标签
## 【task-91 / 用户实机反馈】「BOSS 的屏幕上方独立血条我没有看到」
## ⇒ 规格要求（`Design/04-敌人与Boss.md:60`「专用 UI（血条）」）此前**完全没落地**。
##
## 【为什么是"顶部居中的一根独立条"】用户说的是**屏幕上方**；左上角那三根（血 / 弹 / 蓝）
## 已经满了，再加一根会把左边挤成四层。这里取**顶部居中**、宽度 200：
## 左边界 220 > 左上三根条的右边界 216 ⇒ 与它们**不重叠**；
## y 也刻意错开：「BOSS」小字在 y 46..58（房间标签的下沿到 46），血条本体在 y 60..72。
## ⛔ 颜色只用现有 `Palette`（`HP_FULL` = `ENEMY_MID`、`OUTLINE_COLOR`、`BAR_BG`），不引新色值。
const BOSS_BAR_W := 200.0
const BOSS_BAR_H := 12.0
const BOSS_BAR_Y := 60.0
const BOSS_TEXT_Y := BOSS_BAR_Y - SIZE_SMALL - 2.0

## 【task-91 / 用户实机反馈】「休息层在哪？我完全没有找到」
## ⇒ 休息层是**一间真实存在的房**（`D-158`：房 3），但此前只有 2 秒 toast + 三个小 sprite。
## 这里加一条**常驻**（一直显示到离开房间）的顶部居中标签，文字由 `game.gd` 传
##（HUD 不认"房间类型"这种玩法概念，只负责显示一行字）。
## y 取 140：`_message_label` 在 y 104..136（瞬时正文），常驻标签放它下面一行，两者不打架。
const BANNER_Y := 140.0

static func sub_ring_center() -> Vector2:
	return Vector2(WEAPON_RING_CX, WEAPON_RING_CY) + SUB_RING_OFFSET

static func sub_ring_rect() -> Rect2:
	var c := sub_ring_center()
	return Rect2(c - Vector2(SUB_RING_R, SUB_RING_R), Vector2(SUB_RING_R * 2.0, SUB_RING_R * 2.0))

## 圆内武器名的**实际文字宽度**（像素）。
## 【为什么留给测试用】"名字在圆里"这件事取决于**渲染后的字宽**（中间的黑体/中文字宽不定），
## 常量算不出来 ⇒ 用 `Font.get_string_size()` 实测，测试再拿它判"整个名字落在圆内"。
func weapon_name_width() -> float:
	if _weapon_name_label == null or _font == null:
		return 0.0
	return _font.get_string_size(_weapon_name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE_SMALL).x

var _health: Health = null
var _weapon: WeaponData = null
var _room: int = 1
var _enemies: int = 0
var _dash_ratio: float = 0.0
## 【`D-304`】武器技能冷却（0=可用，1=刚进冷却）；右下角武器圆环外用缺口弧画。
var _skill_cd_ratio: float = 0.0
var _player: PlayerController = null
## 【task-36 / U1 3b】切换武器叠化的状态：`_swap_t` 由 `SWAP_TIME` 递减到 0；
## `_swap_from_*` 记住"刚被换下去的那把"（画成往副位缩回、alpha 变淡的那一张）
var _swap_t: float = 0.0
var _swap_from_slot: int = -1
var _swap_from_weapon: WeaponData = null
var _last_slot_seen: int = -1
var _font: Font = null

## 【H1】每帧从 `WeaponHolder` 同步过来的弹药 / 换弹状态（HUD 不缓存真相，只缓存"这一帧要画的数"）
var _ammo_used: bool = false
var _ammo_current: int = 0
var _ammo_max: int = 0
var _reloading: bool = false
var _reload_ratio: float = 0.0
## 【`D-184`】弓的蓄力进度（0..1）。蓄力中**复用同一根弹药条**画进度（弓没有弹匣 ⇒ 平时那根条不画）
var _charging: bool = false
var _charge_ratio: float = 0.0
var _has_mana: bool = false
var _mana_ratio: float = 0.0
## 【I1】每帧从 `Health` 同步的血量（条与文字共用这两个数）
## 【task-40】当前血量改成 **float**：用户要求显示**一位小数**（回血是连续过程，整数只能一跳一跳）
## ⇒ 与 `Health.current_health` 的类型保持一致（同一个真相，不做第二份显示字段）。
var _hp_current: float = 0.0
var _hp_max: int = 0
## 【`D-270`】局内经验条比例（0..1）。等级 / 经验数字由 `game.gd` 每帧推过来
##（HUD 不持有 `RunUpgrades` —— 与"只读 Health"同一条口径：真相只有一份）。
var _exp_ratio: float = 0.0
## 【`D-270`】金币 / 材料「+N」浮动小字的剩余时间（0 = 不显示）
var _gain_gold_t: float = 0.0
var _gain_mat_t: float = 0.0

var _status: Control = null

## 【`D-286`】鼠标悬停地面武器时的说明行（世界里的东西没有菜单层可挂，只能画在这里）。
## 空数组 = 不显示。行内容由 `GameController` 拼（数据唯一出处仍是 `WeaponLibrary.stat_lines()`）。
var _ground_tip: Array = []
var _ground_tip_pos: Vector2 = Vector2.ZERO
## 【I1】血量文字（12px）：条**上面**的「当前/上限」
var _hp_label: Label = null
## 【`D-270`】经验条上面的「局内 Lv.N（局外 Lv.M） 经验/所需」
var _exp_label: Label = null
## 【`D-270`】右上角金币 / 材料计数 + 两个「+N」浮动小字
var _gold_label: Label = null
var _mat_label: Label = null
var _gain_gold_label: Label = null
var _gain_mat_label: Label = null
## 【I1】弹药文字（12px）：血条**下方**那条的「当前弹药/弹匣容量」；近战时隐藏
var _ammo_label: Label = null
## 【I1】右下角圆圈里的武器名 + 槽位（`icon` 画在 `_status` 上，文字用 Label 才好测/好居中）
var _weapon_name_label: Label = null
var _weapon_slot_label: Label = null
var _room_label: Label = null
var _message_label: Label = null
var _message_timer: float = 0.0
## 【C26】开发者模式：右上角不再显示"房间 N / 敌人 N"，
## 因为开发者房间既不是一局的房间，里面的木桩也不该被当成"要清掉的敌人"。
var _dev_mode: bool = false

## 【task-91】Boss 血条的**数据源**：`null` = 不显示。HUD **只读** `Health`，不存血量副本
##（与 `_health` 同一条口径：真相只有一份，HUD 显示的永远是下一帧要画的数）。
var _boss_bar: Health = null
var _boss_label: Label = null
## 【task-91】休息层常驻标签（文字由 `game.gd` 传；HUD 不认"房间类型"）
var _banner_label: Label = null

func _ready() -> void:
	_font = _load_pixel_font()

	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 自绘层：血条 / 弹药条 / 位移条 / 准星 / 右下武器圆
	# 用 CanvasItem 的 draw 信号而不是单独写一个 Control 脚本，少一个文件
	_status = Control.new()
	_status.name = "Status"
	_status.set_anchors_preset(Control.PRESET_FULL_RECT)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.draw.connect(_on_status_draw)
	root.add_child(_status)

	# 【`D-270`】经验文字：整列最上面一行（局内等级 + 局外等级 + 经验数字）
	_exp_label = _make_label(root, BAR_X, EXP_TEXT_Y, SIZE_SMALL)

	# 【I1】血量文字：在血条**上面**（12px，左对齐，与条的 x 对齐）
	_hp_label = _make_label(root, BAR_X, HP_TEXT_Y, SIZE_SMALL)

	# 【`D-270`】右上角资源行：金币 / 材料（右对齐）+ 各自的「+N」浮动小字
	_gold_label = _make_label(root, gold_text_pos().x, gold_text_pos().y, SIZE_SMALL)
	_gold_label.size = Vector2(RES_W, float(SIZE_SMALL))
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_mat_label = _make_label(root, materials_text_pos().x, materials_text_pos().y, SIZE_SMALL)
	_mat_label.size = Vector2(RES_W, float(SIZE_SMALL))
	_mat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gain_gold_label = _make_label(root, gold_gain_pos().x, gold_gain_pos().y, SIZE_SMALL)
	_gain_gold_label.size = Vector2(GAIN_W, float(SIZE_SMALL))
	_gain_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gain_gold_label.add_theme_color_override("font_color", Palette.HIT_GOLD)
	_gain_gold_label.modulate.a = 0.0
	_gain_mat_label = _make_label(root, materials_gain_pos().x, materials_gain_pos().y, SIZE_SMALL)
	_gain_mat_label.size = Vector2(GAIN_W, float(SIZE_SMALL))
	_gain_mat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gain_mat_label.add_theme_color_override("font_color", Palette.PLAYER_MID)
	_gain_mat_label.modulate.a = 0.0

	# 【I1】弹药文字：在血条**下面**那条之上；近战 / `magazine_size == 0` 时整条不显示
	_ammo_label = _make_label(root, BAR_X, AMMO_TEXT_Y, SIZE_SMALL)
	_ammo_label.visible = false

	# 【I1】右下角圆圈里的武器名 + 槽位（12px、水平居中；图标在 `_draw_weapon_ring()` 里画）
	_weapon_name_label = _make_label(root, weapon_name_pos().x, weapon_name_pos().y, SIZE_SMALL)
	_weapon_name_label.size = Vector2(WEAPON_RING_R * 2.0, SIZE_SMALL)
	_weapon_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_slot_label = _make_label(root, weapon_slot_pos().x, weapon_slot_pos().y, SIZE_SMALL)
	_weapon_slot_label.size = Vector2(WEAPON_RING_R * 2.0, SIZE_SMALL)
	_weapon_slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_slot_label.modulate = Palette.TERRAIN_LIGHT

	# 房间/敌人：右上角
	# 【`D-270`】房间标签下移一行：上面那行（y=16）让给金币 / 材料
	_room_label = _make_label(root, VIEW.x - MARGIN - 260.0, ROOM_TEXT_Y, SIZE_BODY)
	_room_label.size = Vector2(260.0, 30.0)
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# 居中提示：正文级 24px（§九只给 12 / 24 两档，标题同样是 24）
	_message_label = _make_label(root, 0.0, 104.0, SIZE_BODY)
	_message_label.size = Vector2(VIEW.x, 32.0)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.modulate = Color(1, 1, 1, 0)

	# 【task-91】「BOSS」小字：居中、在血条**正上方**（与血条同 x 区间，便于读成一组）
	_boss_label = _make_label(root, (VIEW.x - BOSS_BAR_W) * 0.5, BOSS_TEXT_Y, SIZE_SMALL)
	_boss_label.size = Vector2(BOSS_BAR_W, SIZE_SMALL)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.text = "BOSS"
	_boss_label.visible = false

	# 【task-91】休息层常驻标签：居中、24px（与瞬时提示同字号，但**不淡出**）
	_banner_label = _make_label(root, 0.0, BANNER_Y, SIZE_BODY)
	_banner_label.size = Vector2(VIEW.x, 32.0)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.visible = false

## 加载点阵像素字体。加载失败时退回引擎内置字体（会丢中文，但至少不崩）
func _load_pixel_font() -> Font:
	var f := load(FONT_PATH) as Font
	if f == null:
		push_error("[HUD] 找不到像素字体：%s" % FONT_PATH)
		return ThemeDB.fallback_font
	return f

func _process(delta: float) -> void:
	# 【`D-270`】「+N」浮动小字：往上浮 + 淡出（两个方向各自独立计时，互不打断）
	if _gain_gold_t > 0.0:
		_gain_gold_t = maxf(0.0, _gain_gold_t - delta)
	_tick_gain(_gain_gold_label, _gain_gold_t, gold_gain_pos().y)
	if _gain_mat_t > 0.0:
		_gain_mat_t = maxf(0.0, _gain_mat_t - delta)
	_tick_gain(_gain_mat_label, _gain_mat_t, materials_gain_pos().y)

	if _message_timer > 0.0:
		_message_timer -= delta
		_message_label.modulate.a = clampf(_message_timer / 0.4, 0.0, 1.0)

	# 【task-36 / U1 3b】切换武器叠化：`_swap_t` 递减到 0，期间保持重绘（纯渲染过渡）
	if _swap_t > 0.0:
		_swap_t = maxf(0.0, _swap_t - delta)
	# 每帧检测"当前武器槽变了没有"——变了就起一段叠化（**只影响画面**）
	_detect_weapon_swap()
	# 【task-91】Boss 死了（节点/`Health` 被释放）⇒ 血条必须自己收起来：
	# 不依赖 `game.gd` 那一句 `hide_boss_bar()`（它可能因为结算切场景而走不到）。
	_sync_boss_bar()

	if _player != null and is_instance_valid(_player):
		# 【`D-240`】空格现在是角色技能 ⇒ 左下那根条画的是**技能冷却**，不再是"翻滚冷却"。
		# `active_skill_ratio()` 内部按角色分派（聚精会神 / 会心一击 / 闪电），这里不重复判。
		_dash_ratio = 1.0 - _player.active_skill_ratio()
		# 【`D-304`】武器技能冷却：`skill_cd_total()` 由武器自身给（`skill_cooldown`），
		# 这里只算比例；没有技能或已就绪 ⇒ 0，不画弧。
		var sk_total: float = _player.weapon_skill_cd_total()
		var sk_left: float = _player.skill_cd_left()
		_skill_cd_ratio = clampf(sk_left / maxf(sk_total, 0.01), 0.0, 1.0) if sk_total > 0.0 else 0.0
		_sync_readouts()
		_status.queue_redraw()

## 【task-36 / U1 3b】当前武器槽变化 ⇒ 起一段叠化。⚠ **只记"上一把是谁" + 一个计时器**，
## 不碰 `WeaponHolder` 的任何状态（`D-21`/`D-22`：外观过渡不许侵入逻辑）。
func _detect_weapon_swap() -> void:
	if _player == null or _player.weapons == null:
		return
	var slot := _player.weapons.current_slot
	if _last_slot_seen >= 0 and slot != _last_slot_seen:
		_swap_t = SWAP_TIME
		_swap_from_slot = _last_slot_seen
		_swap_from_weapon = _player.weapons.weapons[_last_slot_seen] \
			if _last_slot_seen < _player.weapons.weapons.size() else null
	_last_slot_seen = slot

## 【I1 / H1】每帧把**血量 / 弹药 / 换弹 / 法力**从 `Health` / `WeaponHolder` / `CharacterData` 读过来。
##
## 【为什么不在 `update_hud()` 里做】`update_hud()` 只在开火 / 换房 / 拾取时被调，
## 而血量会在**受击那一下**变、弹匣会在**每一次射击**变、换弹进度**每帧**变 ⇒ 必须每帧同步
##（与 `_dash_ratio` 同一条理由）。
## 【真相在哪里】`Health.current_health` 与 `WeaponHolder.current_ammo` 是唯一真相，HUD **只读不存**；
## 这里缓存的只是"这一帧要画的数"，所以不会出现"HUD 显示的血量/弹量和实际不一致"。
func _sync_readouts() -> void:
	# ① 血量（条与文字都读它；**条宽是常量**，所以 max_hp 再大也不会把条拉长）
	_hp_current = _health.current_health if _health != null else 0
	_hp_max = _health.max_health if _health != null else 0
	if _hp_label != null:
		# 【task-40】用户要求：血量显示**一位小数**（`3.5/6`）—— 回血/受伤的过程因此看得见
		_hp_label.text = "%.1f/%d" % [_hp_current, _hp_max]

	# ② 弹药 / 换弹
	var holder: WeaponHolder = null
	if _player != null and is_instance_valid(_player):
		holder = _player.weapons
	var w := _weapon
	if w == null and holder != null:
		w = holder.current_weapon()
	_ammo_used = w != null and w.uses_magazine()
	if _ammo_used and holder != null:
		_ammo_max = w.magazine_size
		_ammo_current = holder.current_ammo_of_current()
		_reloading = holder.is_reloading
		_reload_ratio = holder.reload_progress()
	else:
		# 近战 / 空手：**弹药条与弹药文字整条都不画**（规格 §D 第 4 行）
		_ammo_max = 0
		_ammo_current = 0
		_reloading = false
		_reload_ratio = 0.0

	# 【`D-184`】蓄力（弓）：**独立于弹药**读数 —— 弓 `magazine_size = 0`，走不进上面的弹药分支
	_charging = holder != null and holder.is_charging()
	_charge_ratio = holder.charge_ratio() if _charging else 0.0

	# ③ 法力：**角色特质**（`has_mana`）。现役两个角色都是 false ⇒ 蓝条结构上不显示。
	_has_mana = _player != null and is_instance_valid(_player) \
		and _player.character != null and _player.character.has_mana
	_mana_ratio = 0.0
	if _has_mana and _player.character.max_mana > 0.0:
		# 【`D-235`】法师落地 ⇒ 蓝条读真值（`PlayerController.mana_ratio()`）。
		_mana_ratio = _player.mana_ratio()

	if _ammo_label != null:
		_ammo_label.visible = _ammo_used
		if _ammo_used:
			# 换弹中显示 `--/12`，避免把 `0/12` 误读成"没子弹了"
			if _reloading:
				_ammo_label.text = "--/%d" % _ammo_max
			else:
				_ammo_label.text = "%d/%d" % [_ammo_current, _ammo_max]

## 由 GameController 在 _ready 后调用
func bind_player(p: PlayerController) -> void:
	_player = p

func update_hud(health: Health, weapon: WeaponData, room: int, enemies_left: int) -> void:
	_health = health
	_weapon = weapon
	_room = room
	_enemies = enemies_left

	# 【I1】武器名 + 槽位搬到**右下角圆圈**里（左上角不再有武器名/图标，同一信息只出现一次）
	if weapon == null:
		_weapon_name_label.text = "空手"
		_weapon_slot_label.text = ""
	else:
		var slot := (_player.weapons.current_slot + 1) if _player != null else 1
		_weapon_name_label.text = weapon.display_name
		_weapon_slot_label.text = "%d/2" % slot

	var status := "已清空" if enemies_left <= 0 else "敌人 %d" % enemies_left
	if _dev_mode:
		_room_label.text = "开发者房间   %s" % ("已清空" if enemies_left <= 0 else "木桩 %d" % enemies_left)
	else:
		_room_label.text = "房间 %d   %s" % [room, status]

	# 【I1】血量 / 弹药的文字也立刻刷一遍（否则调用方要等下一帧 `_process` 才看到新值）
	_sync_readouts()

## 【C26】进出开发者模式时切右上角文案。用已缓存的参数立刻重画，
## 不然要等下一次 `update_hud` 才变（进出瞬间会看到"房间 1"）。
func set_dev_mode(on: bool) -> void:
	if _dev_mode == on:
		return
	_dev_mode = on
	update_hud(_health, _weapon, _room, _enemies)

func show_message(text: String, duration: float = 1.6) -> void:
	_message_label.text = text
	_message_timer = duration
	_message_label.modulate.a = 1.0

# ------------------------------------------------ task-91：Boss 血条
## 血条的几何（静态 ⇒ 测试可以直接拿它判"在屏幕上方 / 不压到左上三根条"）
static func boss_bar_rect() -> Rect2:
	return Rect2((VIEW.x - BOSS_BAR_W) * 0.5, BOSS_BAR_Y, BOSS_BAR_W, BOSS_BAR_H)

## 显示 Boss 血条，数据源 = 传入的 `Health`（**只读**，HUD 不复制血量）。
## ⚠ `target == null` 等价于隐藏（防御性：别让 null 进 `_draw_boss_bar()`）。
func show_boss_bar(target: Health) -> void:
	_boss_bar = target
	if _boss_label != null:
		_boss_label.visible = target != null
	if _status != null:
		_status.queue_redraw()

## 隐藏 Boss 血条（Boss 死 / 换房 / 本局结束）。**幂等**：重复调用无害。
func hide_boss_bar() -> void:
	_boss_bar = null
	if _boss_label != null:
		_boss_label.visible = false
	if _status != null:
		_status.queue_redraw()

## 是否正在显示。⚠ 还要求 `Health` **实例有效** ⇒ Boss 被 `queue_free()` 后自动为假
##（死亡演出会释放节点，`game.gd` 的 `hide_boss_bar()` 只是"早一点收"）。
func boss_bar_visible() -> bool:
	return _boss_bar != null and is_instance_valid(_boss_bar)

## 当前血量比例（0~1）。不显示时返回 0.0（测试据此区分"没显示"与"显示但空血"）。
func boss_bar_ratio() -> float:
	if not boss_bar_visible():
		return 0.0
	return clampf(float(_boss_bar.current_health) / float(maxi(_boss_bar.max_health, 1)), 0.0, 1.0)

## 每帧的"目标没了就收条"（见 `_process` 里的注释）
func _sync_boss_bar() -> void:
	if _boss_bar != null and not is_instance_valid(_boss_bar):
		hide_boss_bar()

# ------------------------------------------------ task-91：休息层常驻标签
## 显示一行**常驻**文字（休息层用）。传空串等价于隐藏。
func show_room_banner(text: String) -> void:
	if _banner_label == null:
		return
	_banner_label.text = text
	_banner_label.visible = not text.is_empty()

## 隐藏常驻标签（换到战斗 / Boss 房时由 `game.gd::_build_room()` 调）
func hide_room_banner() -> void:
	if _banner_label == null:
		return
	_banner_label.visible = false

## 是否可见（断言用：`Label.visible` 比"文字里有没有某串"更直接）
func room_banner_visible() -> bool:
	return _banner_label != null and _banner_label.visible

## 当前文字（断言用；空串 = 没设过 / 被清过）
func room_banner_text() -> String:
	return _banner_label.text if _banner_label != null else ""

# ------------------------------------------------ D-168：前方房间预览（小地图）
## 【用户实机反馈 2026-10-17】「不是还说好要能提前看到后边两关的预览图吗？为什么改成纯线性的了？」
## ⇒ `Design/03-关卡与房间.md:214-216`（地图 UI = 玩家选路界面）落地为**右上角预览图**：
## 一列 = 一"层"房间，当前所在列的白框标出，已经过的列变暗；只画"路"，不画敌人/掩体。
const MAP_CELL := 12.0
const MAP_GAP := 8.0
const MAP_Y := 84.0
const MAP_DIM_ALPHA := 0.35

var _room_map: Array = []
var _room_map_current: int = -1
var _room_map_kinds: Array = []
var _room_map_links: Array = []
## 【`D-223`】精英房号（关卡数据 `LevelDef.elite_room_index`；空 = 本关没有精英）。
## 【用户 2026-10-20「恶魔房刚刚出现在了精英关前」】实测数据顺序是对的（精英房 5 / 恶魔房 6），
## 问题是**房图上精英和普通战斗房同色**、玩家认不出哪间是精英 ⇒ 这里单独描金边。
var _room_map_elite: Array = []

## 【`D-286`】设置/清除地面武器悬停说明。`at` 是**屏幕坐标**（调用方用 `get_viewport().get_mouse_position()`）。
func set_ground_tip(lines: Array, at: Vector2) -> void:
	_ground_tip = lines.duplicate()
	_ground_tip_pos = at
	if _status != null:
		_status.queue_redraw()

func clear_ground_tip() -> void:
	if _ground_tip.is_empty():
		return
	_ground_tip.clear()
	if _status != null:
		_status.queue_redraw()

## 断言用（深拷贝）
func ground_tip_lines() -> Array:
	return _ground_tip.duplicate()

func ground_tip_visible() -> bool:
	return not _ground_tip.is_empty()

## 传"按层分列"的房号表（`game.gd::_room_map_columns()`）+ 当前房号 + 房型表（着色用）
## + 出边表（`LevelDef.room_links`，画连线用）。
## 【用户 2026-10-17「地图中通向休息层的应该是三条路，现在只有一条」】原因：旧做法只画方块、
## 不画"路"⇒ 三个战斗房汇到休息层在视觉上只剩一个方块。现在按 `room_links` 画**连线**。
func set_room_map(columns: Array, current: int, kinds: Array = [], links: Array = [], elite_rooms: Array = []) -> void:
	_room_map = columns.duplicate(true)
	_room_map_current = current
	_room_map_kinds = kinds.duplicate()
	_room_map_links = links.duplicate(true)
	_room_map_elite = elite_rooms.duplicate()
	if _status != null:
		_status.queue_redraw()

func room_map_visible() -> bool:
	return not _room_map.is_empty()

## 断言用：每列的房号（深拷贝 ⇒ 测试改它不会污染 HUD）
func room_map_columns() -> Array:
	return _room_map.duplicate(true)

func room_map_current() -> int:
	return _room_map_current

## 当前房所在列（-1 = 没传 / 不在图上）
func room_map_current_column() -> int:
	for ci in _room_map.size():
		var col: Array = _room_map[ci]
		for v in col:
			if int(v) == _room_map_current:
				return ci
	return -1

func _room_kind_color(r: int) -> Color:
	var kind: int = RoomType.Kind.COMBAT
	if r >= 0 and r < _room_map_kinds.size():
		kind = int(_room_map_kinds[r])
	return room_kind_color(kind)

## 【`D-279`】房图按**节点类型**上色（`Design/03` E27 / E26：类型必须一眼可辨，否则选路没有依据）。
## ⛔ 只上色不够：颜色相近的方块在小尺寸下仍难区分 ⇒ `_draw_room_mark()` 再叠一个记号。
static func room_kind_color(kind: int) -> Color:
	if kind == RoomType.Kind.REST:
		return Color(0.36, 0.86, 0.52)      # 绿 = 休息层
	if kind == RoomType.Kind.BOSS:
		return Color(0.86, 0.32, 0.86)      # 紫 = BOSS
	if kind == RoomType.Kind.MINIGAME:
		return Palette.PLAYER_LIGHT          # 亮蓝 = 小游戏（老虎机）
	if kind == RoomType.Kind.EVENT:
		return Palette.ENEMY_MID             # 红 = 恶魔房（事件）
	if kind == RoomType.Kind.TREASURE:
		return Color(0.95, 0.82, 0.35)       # 【`D-307`】金 = 宝箱房（以前和战斗房同灰，玩家看不到）
	if kind == RoomType.Kind.ELITE:
		return Color(0.74, 0.70, 0.56)       # 精英房：偏暖的灰（外边另有金框，见 D-223）
	return Color(0.62, 0.62, 0.70)          # 灰 = 普通战斗房

## 【`D-286`】地面武器悬停说明：半透明底板 + 首行高亮 + 其余行灰白。
## 坐标是屏幕坐标，⛔ 不要在这里做世界→屏幕换算（调用方给的就是屏幕坐标）。
func _draw_ground_tip() -> void:
	if _ground_tip.is_empty() or _status == null:
		return
	var font := UiKit.font()
	var size := UiKit.SIZE_SMALL
	var line_h := 14.0
	var pad := 6.0
	var max_w := 0.0
	for line in _ground_tip:
		var w := font.get_string_size(String(line), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		max_w = maxf(max_w, w)
	var box := Vector2(max_w + pad * 2.0, line_h * float(_ground_tip.size()) + pad * 2.0)
	var pos := _ground_tip_pos + Vector2(14.0, -box.y * 0.5)
	pos.x = clampf(pos.x, 2.0, UiKit.VIEW.x - box.x - 2.0)
	pos.y = clampf(pos.y, 2.0, UiKit.VIEW.y - box.y - 2.0)
	var rect := Rect2(pos.round(), box.round())
	_status.draw_rect(rect, Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.92), true)
	_status.draw_rect(rect, Palette.OUTLINE, false, 1.0)
	for i in _ground_tip.size():
		var col := Palette.HIT_WHITE if i == 0 else Palette.TERRAIN_LIGHT
		_status.draw_string(font, rect.position + Vector2(pad, pad + line_h * float(i) + 11.0),
			String(_ground_tip[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

## 【`D-279`】类型记号：小游戏 = 圆点（转轮）、恶魔房 = 菱形、休息层 = 两道横条（床）、BOSS = 大 X。
## 颜色取 `Palette`，尺寸都压在 12×12 的格子内（`MAP_CELL`）。
func _draw_room_mark(rect: Rect2, kind: int, alpha: float) -> void:
	var c := Vector2(rect.position.x + MAP_CELL * 0.5, rect.position.y + MAP_CELL * 0.5)
	if kind == RoomType.Kind.MINIGAME:
		# 【`D-307`】用户 2026-10-24：小游戏房用**红色 777**表示（12px 格子画不下字，用三段"7"形横杠）
		var red := Color(Palette.ENEMY_MID.r, Palette.ENEMY_MID.g, Palette.ENEMY_MID.b, alpha)
		for i in 3:
			var bx := c.x - 4.0 + float(i) * 3.0
			_status.draw_rect(Rect2(bx, c.y - 3.0, 2.0, 1.0), red, true)
			_status.draw_rect(Rect2(bx + 1.0, c.y - 2.0, 1.0, 4.0), red, true)
	elif kind == RoomType.Kind.TREASURE:
		# 【`D-307`】宝箱房：小箱子记号（深色箱体 + 金色锁扣）
		var dark := Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, alpha)
		_status.draw_rect(Rect2(c.x - 3.0, c.y - 2.0, 6.0, 5.0), dark, false)
		_status.draw_rect(Rect2(c.x - 1.0, c.y, 2.0, 2.0), dark, true)
	elif kind == RoomType.Kind.EVENT:
		var k := 3.0
		var pts := PackedVector2Array([c + Vector2(0.0, -k), c + Vector2(k, 0.0), c + Vector2(0.0, k), c + Vector2(-k, 0.0)])
		_status.draw_colored_polygon(pts, Color(Palette.HIT_WHITE.r, Palette.HIT_WHITE.g, Palette.HIT_WHITE.b, alpha))
	elif kind == RoomType.Kind.REST:
		var col := Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, alpha)
		_status.draw_rect(Rect2(c.x - 3.0, c.y - 2.0, 6.0, 1.0), col, true)
		_status.draw_rect(Rect2(c.x - 3.0, c.y + 1.0, 6.0, 1.0), col, true)
	elif kind == RoomType.Kind.BOSS:
		var col2 := Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, alpha)
		_status.draw_line(c + Vector2(-3.0, -3.0), c + Vector2(3.0, 3.0), col2, 1.0)
		_status.draw_line(c + Vector2(-3.0, 3.0), c + Vector2(3.0, -3.0), col2, 1.0)

## 某房的出边（与 `LevelDef.next_room_options()` 同口径，但 HUD 不依赖 LevelDef 实例）：
## 元素可以是 int 单链、`Array[int]` 分支、`-1` 终点 ⇒ 统一成 `Array[int]`。
static func map_link_targets(links: Array, r: int) -> Array[int]:
	var out: Array[int] = []
	if r < 0 or r >= links.size():
		return out
	var e: Variant = links[r]
	if e is Array:
		for v in e:
			if int(v) >= 0:
				out.append(int(v))
	elif e is int and int(e) >= 0:
		out.append(int(e))
	return out

## 断言用：当前预览图上的连线（`[[from, to], ...]`，按 `room_map_edges()` 的稳定顺序）
func room_map_edges() -> Array:
	var out: Array = []
	for ci in _room_map.size():
		var col: Array = _room_map[ci]
		for v in col:
			var r := int(v)
			for t in map_link_targets(_room_map_links, r):
				if room_map_column_of(t) > ci:
					out.append([r, t])
	return out

func room_map_column_of(r: int) -> int:
	for ci in _room_map.size():
		var col: Array = _room_map[ci]
		for v in col:
			if int(v) == r:
				return ci
	return -1

func _draw_room_map() -> void:
	if _room_map.is_empty() or _status == null:
		return
	var total := _room_map.size()
	var cur_col := room_map_current_column()
	var x := VIEW.x - MARGIN - MAP_CELL
	var col_w := MAP_CELL + MAP_GAP
	var centers: Dictionary = {}     # 房号 → 该格的中心（连线端点）
	# 从最右一列往左画（右对齐，贴着右上角的房间标签下方）
	for ci in range(total - 1, -1, -1):
		var col: Array = _room_map[ci]
		var n := col.size()
		var y0 := MAP_Y + (3.0 - float(mini(n, 3))) * 0.5 * (MAP_CELL + 4.0)
		for ri in n:
			var r := int(col[ri])
			var y := y0 + float(ri) * (MAP_CELL + 4.0)
			var rect := Rect2(x, y, MAP_CELL, MAP_CELL)
			centers[r] = rect.get_center()
			var c := _room_kind_color(r)
			if ci < cur_col:
				c.a *= MAP_DIM_ALPHA
			# 【`D-279`】最远一列（第 2 层）渐暗 ⇒ 暗示前方还有路（E26：更远的节点不画，用边界渐隐提示）
			if total > 1 and ci == total - 1:
				c.a *= 0.62
			_status.draw_rect(rect, c, true)
			# 【`D-223`】精英房描金边（1px，缩进 1px 免得和"当前房白框"叠在一起）
			if _room_map_elite.has(r):
				var ec: Color = Palette.HIT_GOLD
				if ci < cur_col:
					ec.a *= MAP_DIM_ALPHA
				_status.draw_rect(rect.grow(-1.0), ec, false, 1.0)
			# 【`D-279`】类型记号（色块之上的 1 个像素级符号，⛔ 不写文字）
			var kind_now: int = RoomType.Kind.COMBAT
			if r >= 0 and r < _room_map_kinds.size():
				kind_now = int(_room_map_kinds[r])
			_draw_room_mark(rect, kind_now, c.a)
			if r == _room_map_current:
				_status.draw_rect(rect.grow(1.0), Color(1, 1, 1, 0.95), false, 1.0)
		x -= col_w
	# 连线**后画**（压在方块上层看不见 ⇒ 所以画在方块之间，先方后线会盖住方块边缘）。
	# 颜色取目标房底色、已走过的列变暗。
	for ci in total:
		var col2: Array = _room_map[ci]
		for v in col2:
			var from_r := int(v)
			var a: Vector2 = centers.get(from_r, Vector2.ZERO)
			for t in map_link_targets(_room_map_links, from_r):
				var b: Vector2 = centers.get(t, Vector2.ZERO)
				if a == Vector2.ZERO or b == Vector2.ZERO:
					continue
				var c2 := _room_kind_color(t)
				if ci < cur_col:
					c2.a *= MAP_DIM_ALPHA
				# 从右侧格边到左侧格边（不压进方块内部）
				var p0 := Vector2(a.x + MAP_CELL * 0.5, a.y)
				var p1 := Vector2(b.x - MAP_CELL * 0.5, b.y)
				_status.draw_line(p0, p1, c2, 1.0)

# ================================================================ 自绘
func _on_status_draw() -> void:
	_draw_ground_tip()
	# 【`D-270`】经验条画在最上面（与血量条同列、更细）
	_draw_exp_bar()
	_draw_health_bar()
	_draw_ammo_bar()
	_draw_mana_bar()
	# 【task-91】Boss 顶部独立血条（不与左上三根条重叠，几何见 `boss_bar_rect()`）
	_draw_boss_bar()
	# 【`D-168` / 用户实机反馈】右上角"前方房间预览图"（玩家选路用）
	_draw_room_map()
	_draw_dash_bar()
	_draw_crosshair()
	# 【task-36 / U1 3b】副武器预览 —— ⚠ **2026-10-18 用户实机反馈后改成"画在主圆之上"**
	#   （原来先画、被主圆压住 ⇒ 12×12 的图标几乎全被 32 半径的主圆盖掉，
	#   旧实现还只画色块 ⇒ 看上去就是"右下角一个白色方框"）。
	#   现在按**徽章**式叠在上面：几何一个像素没动（`g07` 的四条几何断言照旧成立），
	#   只是 z 序从"被压"改成"压住"，图标才看得清。
	_draw_weapon_ring()
	_draw_sub_weapon()
	# 【task-36 / U1 3a】手持物槽在主圆左边（画在最上层即可，两者几何不重叠）
	_draw_held_slot()

## 【task-40 / 反馈】"正在回血"文案：**空串 = 没在回血**（测试据此断言"第 1 帧就可见"）。
## ⚠ 移动减速时**必须换文案**（用户就是"边跑边按、看不出来"这个场景）。
## 【为什么是公开函数】`draw_string` 的文本没法断言 ⇒ 抽出来给测试直接用。
func heal_state_text() -> String:
	if _player == null or not is_instance_valid(_player):
		return ""
	if not _player.is_healing():
		return ""
	return "回血中（移动减速）" if _player.heal_slowed_by_move() else "回血中"

## 【task-36 / U1 3a】手持物槽：3 个小格（有东西 = 填 `PLAYER_MID`，当前使用的那件 = `PLAYER_HILIGHT`）
func _draw_held_slot() -> void:
	var held: Array = []
	var active := -1
	if _player != null and _player.loadout != null:
		held = _player.loadout.held_items
		active = _player.loadout.held_active_index
	# 标题（左对齐，12px）——"这是手持物"必须写出来，否则 3 个空框会被当成别的槽
	_status.draw_string(UiKit.font(), Vector2(HELD_SLOT_X, HELD_SLOT_Y - 4.0), "手持物",
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE_SMALL, Palette.PLAYER_HILIGHT)
	# 【task-40 / 反馈】"正在回血"提示（**第 1 帧就出现**；移动减速时换文案 ——
	# 用户原话"我在移动所以看不出来"，所以要让他知道"在回、只是慢"）
	var heal_text := heal_state_text()
	if not heal_text.is_empty():
		_status.draw_string(UiKit.font(), Vector2(HELD_SLOT_X, HELD_SLOT_Y - 18.0), heal_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE_SMALL, HEAL_TEXT_COLOR)
	for i in 3:
		var r := held_cell_rect(i)
		var has := i < held.size()
		_status.draw_rect(r, Palette.PLAYER_HILIGHT if (has and i == active)
			else (Palette.PLAYER_MID if has else Palette.TERRAIN_DARK))
		_status.draw_rect(r, Palette.TERRAIN_LIGHT, false, 1.0)     # 空框也画边（显式状态）
		if has:
			var nm := String((held[i] as EquipmentData).display_name)
			_status.draw_string(UiKit.font(), Vector2(r.position.x + 3.0, r.position.y + 12.0),
				nm.substr(0, 1), HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE_SMALL, Palette.HIT_WHITE)

## 【task-36 / U1 3b】副武器预览（12×12 圆 + 图标/空框）。
## 切换武器时：**副 → 主**（这一张是新当前武器吗？见 `_swap_t`）与**主 → 副**（旧武器）
## 两条都按 `_swap_t` 插值 **位置 / 半径 / alpha**（= 用户要的"叠化交换位置"）。
func _draw_sub_weapon() -> void:
	var other: WeaponData = null
	if _player != null and _player.weapons != null:
		var ws := _player.weapons.weapons
		var cur := _player.weapons.current_slot
		if ws.size() >= 2:
			other = ws[1 - cur]
	# 过渡中：把"上一把主武器"从主圆位置缩回副位（反向）；非过渡时就是普通副武器
	var t := 1.0 - (_swap_t / SWAP_TIME)      # 0 → 1（过渡进度）
	var center := sub_ring_center()
	var radius := SUB_RING_R
	var alpha := 1.0
	if _swap_t > 0.0 and _swap_from_slot >= 0:
		center = weapon_ring_center().lerp(sub_ring_center(), _smooth(t))
		radius = lerpf(WEAPON_RING_R, SUB_RING_R, _smooth(t))
		alpha = lerpf(1.0, 0.45, _smooth(t))
		if other == null:
			other = _swap_from_weapon
	# 徽章底：先铺一层与主圆同色的暗底，副圆才像"独立的一枚徽章"
	#   （否则主圆的圆环/描边会从半边透进来，看着像两块图叠错位）
	_status.draw_circle(center, maxf(radius - 0.5, 1.0), Color(Palette.TERRAIN_DARK, alpha))
	_status.draw_arc(center, radius, 0.0, TAU, 32, Color(Palette.TERRAIN_LIGHT, alpha), 1.0)
	if other != null:
		# 【用户 2026-10-18 实机反馈】「右下角副武器图标现在是白色方框」
		#   真因：这里原来只画 **`other.color` 的实心方块**（武士刀 `color = Color.WHITE`
		#   ⇒ 副槽是一块白方块，看着像占位图/丢贴图）。主圆一直是画**真图标**的，两边不一致。
		#   ⇒ 副槽也画 `WeaponPickup.icon_for(id)`（与主圆同一个取图函数），14×14 缩放绘制；
		#   ⛔ 只有"这张武器确实没有图标素材"时才退回色块（并有 1px 描边，不再像白框）。
		var icon_rect := Rect2(center - Vector2(7.0, 7.0), Vector2(14.0, 14.0))
		var tex: Texture2D = WeaponPickup.icon_for(String(other.id))
		if tex != null:
			_status.draw_texture_rect(tex, icon_rect, false, Color(1.0, 1.0, 1.0, alpha))
		else:
			_status.draw_rect(icon_rect, Color(other.color, alpha))
			_status.draw_rect(icon_rect, Color(Palette.TERRAIN_DARK, alpha), false, 1.0)
	else:
		# 空槽 = **显式状态**（不是"没画"）：暗底 + 中灰描边的小方框，⛔ 不要用亮色（会被当成占位白框）
		var empty_rect := Rect2(center - Vector2(4.0, 4.0), Vector2(8.0, 8.0))
		_status.draw_rect(empty_rect, Color(Palette.TERRAIN_DARK, alpha))
		_status.draw_rect(empty_rect, Color(Palette.TERRAIN_MID, alpha * 0.85), false, 1.0)

static func _smooth(t: float) -> float:
	return smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))

## 【I1】血量 = **一条固定宽度的横条** + 条上面的「当前/上限」文字（用户 2026-10-09 指令）。
## 条件式：颜色沿用 `HP_FULL`（红 = 生命，`hud.gd` 既有语义），底 `HP_EMPTY`，1px 描边。
##
## ⚠ **条宽是常量 `BAR_W`，与 `max_health` 无关** —— 这正是本次改动要解决的问题：
## 旧实现是 `HP_PIP 12×12 + HP_GAP 3` 的**变长分格行**，`max_hp ≥ 8` 时右缘会伸到弹药区
##（task-22 §18.3 的"已知边界①"）。改成单条后**该撞车从结构上消失**。
func _draw_health_bar() -> void:
	var rect := hp_bar_rect()
	var ratio := clampf(float(_hp_current) / float(maxi(_hp_max, 1)), 0.0, 1.0)
	_status.draw_rect(rect, HP_EMPTY)
	_status.draw_rect(bar_fill(rect, ratio), HP_FULL)
	_status.draw_rect(rect, OUTLINE_COLOR, false, 1.0)

## 【task-91 / 用户实机反馈】Boss 的**顶部独立血条**（`Design/04-60`「专用 UI（血条）」）。
##
## 【画法】底 = `BAR_BG`（与其它条同底色）、填充 = `HP_FULL`（`ENEMY_MID`，敌方语义）、
## 外框 = `OUTLINE_COLOR`。比例**每帧**从 `Health` 现算（`boss_bar_ratio()`），不存副本。
## ⚠ 不显示时**整根条不画**（不是画一根空的）—— "Boss 房之外根本不存在这根条"。
func _draw_boss_bar() -> void:
	if not boss_bar_visible():
		return
	var rect := boss_bar_rect()
	_status.draw_rect(rect, BAR_BG)
	_status.draw_rect(bar_fill(rect, boss_bar_ratio()), HP_FULL)
	_status.draw_rect(rect, OUTLINE_COLOR, false, 1.0)

## 【I1】弹药 = 血条**正下方**的同款横条 + 「当前弹药/弹匣容量」文字。
##
## 【一根条两种含义（刻意省掉 task-22 那根独立的 56×4 换弹条）】
##   平时：填充 = `当前/容量`（`BULLET_MAIN` 暖色 = 弹药语义，与血量红、位移蓝区分开）；
##   换弹中：同一根条填充 = **换弹进度**（`PLAYER_MID` 蓝 = "正在进行"），文字切成 `--/12`。
##   这样既保留"换弹有进度可见"，又不会在左上角堆出第四根小条。
##
## ⚠ 近战 / `magazine_size == 0`：**整条不画**（文字也不画，见 `_sync_readouts()`）。
func _draw_ammo_bar() -> void:
	# 【`D-184`】蓄力中**即使没有弹匣**（弓）也要画这根条：填充 = 蓄力进度，颜色 = 「正在进行」蓝
	if not _ammo_used and not _charging:
		return
	var rect := ammo_bar_rect()
	_status.draw_rect(rect, BAR_BG)
	var ratio := 0.0
	var color := Palette.BULLET_MAIN
	if _charging:
		ratio = _charge_ratio
		color = Palette.PLAYER_MID
	elif _reloading:
		ratio = _reload_ratio
		color = Palette.PLAYER_MID
	else:
		ratio = clampf(float(_ammo_current) / float(maxi(_ammo_max, 1)), 0.0, 1.0)
	_status.draw_rect(bar_fill(rect, ratio), color)
	_status.draw_rect(rect, OUTLINE_COLOR, false, 1.0)

## 【留钩子，有意的未接线】蓝条：位置 / 颜色 / 显示条件都实装了，唯独"法力值"没有来源
##（法师角色不存在，见 `CharacterData` 的 6 个法力字段注释）⇒ 现役角色（`has_mana = false`）
## 结构上走不到这里。排在与弹药条同一列、其**下方**（`MANA_BAR_Y`）。
func _draw_mana_bar() -> void:
	if not _has_mana:
		return
	var rect := mana_bar_rect()
	_status.draw_rect(rect, BAR_BG)
	_status.draw_rect(bar_fill(rect, _mana_ratio), Palette.PLAYER_MID)
	_status.draw_rect(rect, OUTLINE_COLOR, false, 1.0)

## 【I1】右下角**圆圈**：武器名 + 预览（用户原话"武器名字和预览在右下角放一个圆圈"）。
## 这里画圆底 / 圆环 / 16×16 预览图；武器名与槽位是 `Label`（位置见 `weapon_name_pos()` / `weapon_slot_pos()`）。
##
## 【预览图】`WeaponPickup.icon_for(id)` —— **按 `WeaponData.id` 取 `icon_weapon_<id>.png`**
##（task-11 的既有取图口径，不另写一套）；找不到时**回退程序色块**（`weapon.color`），
## 与 `WeaponPickup._draw_fallback_mark()` 同一意图：美术少一张图也不会看出空白。
##
## ⚠ 这同时消灭了 task-22 §18.3 的"已知边界②"：武器名不再和弹药列抢同一行。
func _draw_weapon_ring() -> void:
	var c := weapon_ring_center()
	# 半透明底：别把圆后面的角色/地形完全挡住（HUD 是覆盖层，不是面板）
	_status.draw_circle(c, WEAPON_RING_R, Color(Palette.TERRAIN_DARK.r, Palette.TERRAIN_DARK.g,
		Palette.TERRAIN_DARK.b, 0.78))
	_status.draw_arc(c, WEAPON_RING_R, 0.0, TAU, 48, Palette.TERRAIN_MID, 1.0, true)
	if _weapon == null:
		return
	var tex := WeaponPickup.icon_for(_weapon.id)
	var icon_rect := weapon_icon_in_ring()
	if tex != null:
		_status.draw_texture(tex, icon_rect.position)
	else:
		_status.draw_rect(icon_rect, _weapon.color)
	_draw_weapon_skill_cd(c)

## 【`D-304`】武器技能冷却画在**右下角武器槽外圈**：从 12 点方向顺时针补满。
## 只用一条弧 ⇒ 不打字、不占位；就绪时不画（平时看到的还是干净的一圈边）。
func _draw_weapon_skill_cd(c: Vector2) -> void:
	if _skill_cd_ratio <= 0.001:
		return
	var r := WEAPON_RING_R + 4.0
	var from := -PI * 0.5
	var to := from + TAU * _skill_cd_ratio
	# 底弧（暗）先铺满，再画剩余量，避免扇形缺口看起来像"掉了一块"
	_status.draw_arc(c, r, 0.0, TAU, 48, Color(Palette.TERRAIN_DARK.r, Palette.TERRAIN_DARK.g,
		Palette.TERRAIN_DARK.b, 0.55), 3.0, true)
	_status.draw_arc(c, r, from, to, 48, Palette.HIT_GOLD, 3.0, true)

## 【已删除，别再加回来】旧布局的左上角"武器图标 + 24px 武器名"（`_draw_weapon_icon()` 与
## `_weapon_label`）—— task-23 起武器名与预览都在**右下角圆圈**里（`_draw_weapon_ring()`），
## 同一信息只允许出现一次（用户指令："武器名字和预览在右下角放一个圆圈"）。

func _draw_dash_bar() -> void:
	var bar := Rect2(MARGIN, VIEW.y - MARGIN - SIZE_SMALL - 14.0, 88.0, 6.0)
	_status.draw_rect(bar, BAR_BG)

	var ready := 1.0 - _dash_ratio
	var fill := Rect2(bar.position, Vector2(bar.size.x * ready, bar.size.y))
	_status.draw_rect(fill, DASH_READY if ready >= 0.999 else DASH_CHARGING)

## 准星画在鼠标处。俯视角射击里，"我到底在瞄哪"必须一目了然。
func _draw_crosshair() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var m := _status.get_local_mouse_position()
	# 取整：1px 的线画在非整数位置会被重采样糊成 2px 灰线
	m = Vector2(roundf(m.x), roundf(m.y))
	var c := Color(1.0, 1.0, 1.0, 0.55)
	var s := 4.0
	_status.draw_line(m + Vector2(-s, 0), m + Vector2(-1, 0), c, 1.0)
	_status.draw_line(m + Vector2(1, 0), m + Vector2(s, 0), c, 1.0)
	_status.draw_line(m + Vector2(0, -s), m + Vector2(0, -1), c, 1.0)
	_status.draw_line(m + Vector2(0, 1), m + Vector2(0, s), c, 1.0)

# ================================================================ 工具
## 【`D-270`】经验条：底 + 亮蓝填充 + 1px 描边（与血条同一套画法，只是更细）
func _draw_exp_bar() -> void:
	var rect := exp_bar_rect()
	_status.draw_rect(rect, BAR_BG, true)
	if _exp_ratio > 0.0:
		_status.draw_rect(bar_fill(rect, _exp_ratio), Palette.PLAYER_MID, true)
	_status.draw_rect(rect, OUTLINE_COLOR, false, 1.0)

## 【`D-270`】「+N」小字动画：`t/GAIN_TIME` 决定透明度，同时向上浮 `GAIN_RISE` 像素。
## 时间到 ⇒ 透明度归 0（节点不删、不重建，避免每拾取一次就 new/queue_free）。
func _tick_gain(label: Label, left: float, base_y: float) -> void:
	if label == null:
		return
	if left <= 0.0:
		label.modulate.a = 0.0
		label.position.y = roundf(base_y)
		return
	var k := clampf(left / GAIN_TIME, 0.0, 1.0)
	label.modulate.a = k
	label.position.y = roundf(base_y - (1.0 - k) * GAIN_RISE)

## 【`D-270`】每帧由 `game.gd` 推过来：金币 / 材料 / 局内等级 + 经验 / 局外等级。
## ⚠ HUD **不持有** `RunUpgrades` 与 `SaveData`：只显示推过来的数，真相仍在 game / 存档里。
func update_run_stats(gold: int, materials: int, run_level: int, run_exp: int,
		run_exp_need: int, meta_level: int) -> void:
	if _gold_label != null:
		_gold_label.text = "金币 %d" % gold
	if _mat_label != null:
		_mat_label.text = "材料 %d" % materials
	if _exp_label != null:
		_exp_label.text = "Lv.%d（局外 %d）  %d/%d" % [run_level, meta_level, run_exp, run_exp_need]
	var need := maxi(1, run_exp_need)
	_exp_ratio = clampf(float(maxi(0, run_exp)) / float(need), 0.0, 1.0)

## 【`D-270`】拿到金币：计数旁边跳一个「+N」（**不再**在屏幕中间弹提示）
func show_gain_gold(amount: int) -> void:
	if amount <= 0 or _gain_gold_label == null:
		return
	_gain_gold_label.text = "+%d" % amount
	_gain_gold_label.position.y = roundf(gold_gain_pos().y)
	_gain_gold_t = GAIN_TIME

## 【`D-270`】拿到材料：同上
func show_gain_material(amount: int) -> void:
	if amount <= 0 or _gain_mat_label == null:
		return
	_gain_mat_label.text = "+%d" % amount
	_gain_mat_label.position.y = roundf(materials_gain_pos().y)
	_gain_mat_t = GAIN_TIME

func _make_label(parent: Control, x: float, y: float, size: int) -> Label:
	var label := Label.new()
	# 像素字体必须落在整数像素上，否则会被重采样糊掉
	label.position = Vector2(roundf(x), roundf(y))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	# 描边用规范指定的 #0B0E17，不用纯黑
	label.add_theme_color_override("font_shadow_color", OUTLINE_COLOR)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label
