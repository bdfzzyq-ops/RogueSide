import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(s, old, new):
    assert s.count(old) == 1, (s.count(old), old[:70])
    return s.replace(old, new, 1)

def patch(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        s = sub(s, old, new)
    wr(p, s, c)
    print('patched', rel, 'crlf=%s' % c)

# ---------------- 1. MetaProgress：经验公式 + 升级所需 ----------------
patch('scripts/data/meta_progress.gd', [
    ('''## 从 `level` 升到 `level+1` 的价格；已满级返回 -1。''',
     '''## 【`D-274`】局外**角色**经验：按本局进度发（用户 2026-10-24 口径「角色也会根据局内通关进度获得局外经验」）。
## `rooms` = 本局累计到达的房间数（跨大关累计）、`stage` = 打到的第几关、`won` = 是否通关。
## ⚠ 这里只算"发多少"，加经验/升级在 `SaveData.add_character_exp()` 里做（单一出口）。
const EXP_PER_ROOM: int = 8
const EXP_PER_STAGE: int = 20
const EXP_WIN_BONUS: int = 60

## 从 `level` 升到 `level+1` 所需的**角色经验**；已满级返回 -1（和 `level_cost()` 同约定）。
## 120 / 240 / 360 ⇒ 一局第 1 关正常推进（≈9 房 + 通关）约升 1 级。
const EXP_NEED_BASE: int = 120

static func exp_need(level: int) -> int:
	var lv := clampi(level, 1, MAX_LEVEL)
	if lv >= MAX_LEVEL:
		return -1
	return EXP_NEED_BASE * lv

## 本局应发的角色经验（纯函数，⛔ 不读存档）。
static func run_exp(rooms: int, stage: int, won: bool) -> int:
	var out := maxi(0, rooms) * EXP_PER_ROOM + maxi(1, stage) * EXP_PER_STAGE
	if won:
		out += EXP_WIN_BONUS
	return out

## 从 `level` 升到 `level+1` 的价格；已满级返回 -1。'''),
])

# ---------------- 2. SaveData：角色经验字段 + 单一口径累加 ----------------
patch('scripts/data/save_data.gd', [
    ('''@export var character_levels: Dictionary = {}''',
     '''@export var character_levels: Dictionary = {}
## 【`D-274`】角色**局外经验**：`{角色 id: 当前等级内的经验}`（满级清 0）。
## 生产端只有 `add_character_exp()`；⛔ 别在别处直接改这个字典。
@export var character_exp: Dictionary = {}'''),
    ('''func character_level(id: String) -> int:
	return int(character_levels.get(id, 1))''',
     '''func character_level(id: String) -> int:
	return int(character_levels.get(id, 1))

## 【`D-274`】某角色在当前等级里已经攒了多少经验（满级恒为 0）。
func character_exp_of(id: String) -> int:
	if character_level(id) >= MetaProgress.MAX_LEVEL:
		return 0
	return maxi(0, int(character_exp.get(id, 0)))

## 【`D-274`】累加角色局外经验，够就自动升级；返回**升了几级**。
## ⚠ 唯一写入口：结算 `game.gd::_finish_run()` 调它，UI 只读。满级后经验清零不再攒。
func add_character_exp(id: String, amount: int) -> int:
	if id.is_empty() or amount <= 0:
		return 0
	var lv := character_level(id)
	if lv >= MetaProgress.MAX_LEVEL:
		character_exp[id] = 0
		return 0
	var exp := character_exp_of(id) + amount
	var gained := 0
	while lv < MetaProgress.MAX_LEVEL:
		var need := MetaProgress.exp_need(lv)
		if need < 0 or exp < need:
			break
		exp -= need
		lv += 1
		gained += 1
	if lv >= MetaProgress.MAX_LEVEL:
		exp = 0
	character_exp[id] = exp
	character_levels[id] = lv
	return gained'''),
])

# ---------------- 3. game.gd 结算发放 ----------------
patch('scripts/level/game.gd', [
    ('''	rewards["rooms"] = rooms_total
	rewards["kills"] = run_kills''',
     '''	# 【`D-274`】角色局外经验：按本局进度发（房间数 / 打到的关 / 是否通关），公式在 `MetaProgress.run_exp()`。
	# ⚠ 唯一累加点是 `SaveData.add_character_exp()`；这里只把结果塞进 `last_run` 给结算屏显示。
	var char_id := String(player.character.id) if (player != null and player.character != null) else "ranger"
	var char_exp := MetaProgress.run_exp(rooms_total, current_stage(), won)
	var char_levels_gained := App.save_data().add_character_exp(char_id, char_exp)
	rewards["character_id"] = char_id
	rewards["character_exp"] = char_exp
	rewards["character_levels_gained"] = char_levels_gained
	rewards["character_level"] = App.save_data().character_level(char_id)
	rewards["rooms"] = rooms_total
	rewards["kills"] = run_kills'''),
])

# ---------------- 4. 结算屏显示 ----------------
patch('scripts/ui/settlement.gd', [
    ('''	if levels > 0:''',
     '''	# 【`D-274`】角色局外经验（与上面的"获得经验/账号等级"是两套：那个是账号等级，这个角色）
	var char_exp := int(r.get("character_exp", 0))
	var char_gain := int(r.get("character_levels_gained", 0))
	var char_lv := int(r.get("character_level", 1))
	if char_exp > 0:
		if char_gain > 0:
			_add_stat(i, "角色经验", "+%d   Lv.%d → %d 升级！" % [char_exp, char_lv - char_gain, char_lv],
				Palette.PORTAL_LIGHT, TOP)
		else:
			_add_stat(i, "角色经验", "+%d" % char_exp, Palette.PORTAL_LIGHT, TOP)
		i += 1

	if levels > 0:'''),
])

# ---------------- 5. 大厅详情：显示当前等级内经验 ----------------
patch('scripts/ui/lobby.gd', [
    ('''	_add_line(col, "局外升级：" + MetaProgress.tooltip_for(id, s.character_level(id)), true)''',
     '''	# 【`D-274`】局外升级行后面补一句经验进度（满级不显示，避免"0/0"）。
	var lv_now := s.character_level(id)
	var exp_now := s.character_exp_of(id)
	var need_now := MetaProgress.exp_need(lv_now)
	if need_now > 0:
		_add_line(col, "局外升级：" + MetaProgress.tooltip_for(id, lv_now) + "（经验 %d/%d）" % [exp_now, need_now], true)
	else:
		_add_line(col, "局外升级：" + MetaProgress.tooltip_for(id, lv_now), true)'''),
])
print('code patched')
