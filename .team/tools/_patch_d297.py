import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), ('\r\n' in s)

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new, 1)
    wr(p, s, c)
    print('patched', rel)

# ---------------- 1) game.gd：宝箱随机武器（按角色过滤）
sub('scripts/level/game.gd', [
    (
        'func try_open_chest(choice_kind: StringName = &"melee") -> Dictionary:',
        '''## 【`D-297`】奖励箱不再让玩家选类型：随机给一把「这个角色拿得了的」武器。
## 池子 = 本关掉落池去掉 `cannot_wield()` 的（武士 ⇒ 远程/法术一颗都抽不到）。
func _random_usable_weapon_id(exclude_owned: bool = false) -> String:
	var owned: Dictionary = {}
	if exclude_owned and player != null and is_instance_valid(player) and player.weapons != null:
		for held in player.weapons.weapons:
			if held != null:
				owned[String(held.id)] = true
	var pool: Array[String] = []
	var fresh: Array[String] = []
	for id in WeaponLibrary.drop_ids_for_stage(current_stage()):
		var w := WeaponLibrary.create(id)
		if w == null:
			continue
		if player != null and player.character != null and player.character.cannot_wield(w):
			continue
		pool.append(id)
		if not owned.has(id):
			fresh.append(id)
	if exclude_owned and not fresh.is_empty():
		return fresh[rng.randi_range(0, fresh.size() - 1)]
	if not pool.is_empty():
		return pool[rng.randi_range(0, pool.size() - 1)]
	return ""

func try_open_chest() -> Dictionary:''',
    ),
    (
        '''	# ① 生成武器（近战 / 远程由玩家在界面上二选一）
	#   ⚠ `exclude_owned = true`：**用户 2026-10-18 口径 —— 奖励箱不许爆出玩家已经持有的武器**
	#   （Boss / 精英掉落不传这个参数，沿用 `D-61` 的"同类型随机"）。
	var melee := choice_kind != &"ranged"
	var wid := _random_weapon_id(melee, true)''',
        '''	# ① 生成武器（【`D-297`】不再由玩家选类型：随机 + 按角色过滤，见 `_random_usable_weapon_id()`）
	#   ⚠ `exclude_owned = true`：**用户 2026-10-18 口径 —— 奖励箱不许爆出玩家已经持有的武器**
	var wid := _random_usable_weapon_id(true)''',
    ),
])

# ---------------- 2) reward_screen.gd：两按钮 → 一个「打开」
sub('scripts/ui/reward_screen.gd', [
    (
        '''## 【只有一个决定：近战还是远程】`LootLibrary.plan_for(TREASURE)` 给的是
## `1 把武器（kind == "choice" ⇒ 玩家二选一）+ 2 件装备`（`Design/05-003` ①-b）。
## ⇒ 本屏**只把玩家的选择交给 `game.gd::try_open_chest(choice)`**，
## ⛔ 界面**不碰背包、不发金币/材料**（免费、0 金币、0 材料）。''',
        '''## 【没有选择：直接开】`D-297` 起奖励箱**不再让玩家挑近战/远程** —— 武器由
## `game.gd::_random_usable_weapon_id()` 随机给，并按角色特质过滤池子
## （武士拿不了远程 ⇒ 池子里没有远程）。⇒ 本屏只有一个「打开」按钮，
## **只调** `game.gd::try_open_chest()`，⛔ 界面**不碰背包、不发金币/材料**（免费）。''',
    ),
    (
        '''## 武器的两个大类（与 `LootLibrary` 的 `kind` 口径一致：`"melee"` / `"ranged"`）
const CHOICE_MELEE: StringName = &"melee"
const CHOICE_RANGED: StringName = &"ranged"
const CHOICE_TEXTS: Array[String] = ["近战武器", "远程武器"]

const BTN_W: float = 160.0''',
        '''const BTN_W: float = 200.0''',
    ),
    (
        '''	var hint := UiKit.label("免费奖励：1 把武器（近战 / 远程二选一）+ 2 件装备",
		UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(hint, Rect2(0.0, HINT_Y, UiKit.VIEW.x, 16.0))
	var total := float(CHOICE_TEXTS.size()) * BTN_W + float(CHOICE_TEXTS.size() - 1) * 16.0
	var x := (UiKit.VIEW.x - total) * 0.5
	for i in CHOICE_TEXTS.size():
		var b := UiKit.button(CHOICE_TEXTS[i], func() -> void: _choose(i))
		b.name = "Choice%d" % i
		add_rect(b, Rect2(Vector2(x, ROW_Y), Vector2(BTN_W, BTN_H)))
		x += BTN_W + 16.0''',
        '''	var hint := UiKit.label("免费奖励：随机 1 把武器 + 2 件装备（武器按你的角色特质给）",
		UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(hint, Rect2(0.0, HINT_Y, UiKit.VIEW.x, 16.0))
	var x := (UiKit.VIEW.x - BTN_W) * 0.5
	var b := UiKit.button("打开", func() -> void: _choose())
	b.name = "OpenButton"
	add_rect(b, Rect2(Vector2(x, ROW_Y), Vector2(BTN_W, BTN_H)))''',
    ),
    (
        '''## 选定 ⇒ **只调** `game.gd::try_open_chest()`（界面自己绝不给东西）
func _choose(index: int) -> void:
	if host == null or not host.has_method("try_open_chest"):
		return
	var choice: StringName = CHOICE_MELEE if index == 0 else CHOICE_RANGED
	var res: Dictionary = host.try_open_chest(choice)''',
        '''## 开箱 ⇒ **只调** `game.gd::try_open_chest()`（界面自己绝不给东西）
func _choose() -> void:
	if host == null or not host.has_method("try_open_chest"):
		return
	var res: Dictionary = host.try_open_chest()''',
    ),
    (
        '''		if k == KEY_1 or k == KEY_2:
			accept_event()
			_choose(int(k - KEY_1))
			return''',
        '''		if k == KEY_1 or k == KEY_ENTER or k == KEY_SPACE:
			accept_event()
			_choose()
			return''',
    ),
])
