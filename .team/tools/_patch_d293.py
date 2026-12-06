import io, os

ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, s.replace('\r\n', '\n'), crlf

def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        if n == 0 and s.count(new) >= 1:
            continue
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new, 1)
    wr(p, s, c)
    print('patched', rel, 'crlf=%s' % c)

# ---------------------------------------------------------------- 1) Economy：回收价
sub('scripts/data/economy.gd', [(
"""## 【`D-269`】拿不了的武器折算成金币的**基准**""",
"""## 【`D-293`】回收价 = 商人售价 × 50%（用户 2026-10-24 口径：「按照商人售价的 50% 回收」）。
## ⚠ 只乘一次、最后取整；**不叠加** `WEAPON_PRICE_MULT`（那属于武器，回收只针对防具）。
## ⚠ 保底 1 金币：否则第 1 关的普通装备（售价 8 × 0.5 = 4 还好）在高关低品质也不会归零。
const SELL_RATE: float = 0.5

static func sell_gold_for(rarity: int, stage: int = 1) -> int:
	return maxi(1, roundi(float(price_for(rarity, false, stage)) * SELL_RATE))

## 【`D-269`】拿不了的武器折算成金币的**基准**""",
)])

# ---------------------------------------------------------------- 2) game.gd：唯一入口
sub('scripts/level/game.gd', [(
"""## 【`D-246`】升级价（界面展示用；数值只在 `Economy` 一处）""",
"""## 【`D-293`】背包里的防具清单（回收页的**唯一数据源**：只列背包、不列已穿戴）。
## ⚠ 回收的是"多余"装备 ⇒ 已穿戴的 13 槽一件都不出现在这里（想卖先卸下）。
func bag_armors() -> Array:
	var out: Array = []
	if player == null or player.inventory == null:
		return out
	for it in player.inventory.items:
		var e := it as EquipmentData
		if e != null and e.is_armor():
			out.append(e)
	return out

## 【`D-293`】回收**唯一入口**（与 `try_forge()` / `try_upgrade_weapon()` 同一条纪律：
## 界面只调它、⛔ 界面绝不自己加钱/删物品）。
## 价格 = `Economy.sell_gold_for()`（商人售价 × 50%），`reason` ∈ `invalid / missing`。
## ⚠ 只认**背包里确实存在**的那一件：传进来但不在背包（比如已经卖掉/已穿戴）一律 `missing`，
##   否则"点两下卖同一件"会刷钱。
func try_sell_armor(item: EquipmentData) -> Dictionary:
	if item == null or not item.is_armor():
		return {"ok": false, "reason": "invalid", "gold": 0}
	if player == null or player.inventory == null:
		return {"ok": false, "reason": "missing", "gold": 0}
	if not player.inventory.remove(item):
		return {"ok": false, "reason": "missing", "gold": 0}
	var gold := Economy.sell_gold_for(item.rarity, current_stage())
	run_gold += gold
	Sfx.play(&"forge_ok")
	if hud != null:
		hud.show_message("回收「%s」⇒ +%d 金币" % [item.display_name, gold], 1.6)
	return {"ok": true, "reason": "", "gold": gold, "display_name": item.display_name,
		"rarity": item.rarity}

## 【`D-246`】升级价（界面展示用；数值只在 `Economy` 一处）""",
)])

# ---------------------------------------------------------------- 3) forge_screen：第三个页签
sub('scripts/ui/forge_screen.gd', [
(
"""const TAB_FORGE: int = 0
const TAB_UPGRADE: int = 1
const TAB_TEXTS: Array[String] = ["锻造", "升级"]""",
"""const TAB_FORGE: int = 0
const TAB_UPGRADE: int = 1
const TAB_SELL: int = 2
## 【`D-293`】第三个页签「回收」= 把背包里多余的防具按商人售价 50% 卖回。
const TAB_TEXTS: Array[String] = ["锻造", "升级", "回收"]"""
),
(
"""	if _tab == TAB_UPGRADE:
		_build_upgrade_tab()
	else:
		_build_forge_tab()""",
"""	if _tab == TAB_UPGRADE:
		_build_upgrade_tab()
	elif _tab == TAB_SELL:
		_build_sell_tab()
	else:
		_build_forge_tab()"""
),
(
"""## 【`D-246`】只调 `host.try_upgrade_weapon()`，⛔ 界面不自己扣钱（与锻造同一条纪律）""",
"""# ---------------------------------------------------------------- 回收页（`D-293`）
## 列背包里的防具（已穿戴的不出现）；价格现读 `host.sell_price_of()`，⛔ 界面不自己算汇率。
## ⚠ **不给数字键**：卖东西按错一下就是不可逆，必须点按钮（与锻造 1..13 键不同）。
func _build_sell_tab() -> void:
	var items: Array = []
	if host != null and host.has_method("bag_armors"):
		items = host.bag_armors()
	var hint := "回收：背包里的多余防具按商人售价的 50% 卖出（已穿戴的不在此列）"
	var l := UiKit.label(hint, UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_rect(l, Rect2(0.0, COST_Y, UiKit.VIEW.x, 16.0))
	if items.is_empty():
		var empty := UiKit.label("背包里没有可回收的防具", UiKit.SIZE_SMALL, Palette.HIT_WHITE)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_rect(empty, Rect2(0.0, GRID_Y + 40.0, UiKit.VIEW.x, 16.0))
		return
	# 5 列 × 最多 5 行（背包上限 25 格，其中防具不会超过 25）
	const PER_ROW: int = 5
	const CELL_W: float = 112.0
	const CELL_H: float = 26.0
	var max_row := int(ceil(float(items.size()) / float(PER_ROW)))
	var x0 := (UiKit.VIEW.x - (float(PER_ROW) * CELL_W + float(PER_ROW - 1) * SLOT_GAP)) * 0.5
	for i in items.size():
		var item: EquipmentData = items[i]
		@warning_ignore("integer_division")
		var row := i / PER_ROW
		var col := i % PER_ROW
		if row >= 5:
			break
		var price := 0
		if host != null and host.has_method("sell_price_of"):
			price = int(host.sell_price_of(item))
		var b := UiKit.button("%s（%s）\\n+%d 金" % [item.display_name,
			item.rarity_label(), price], func() -> void: _on_sell_pressed(item))
		b.name = "Sell%d" % i
		add_rect(b, Rect2(Vector2(x0 + float(col) * (CELL_W + SLOT_GAP),
			GRID_Y + 20.0 + float(row) * (CELL_H + SLOT_GAP)), Vector2(CELL_W, CELL_H)))
	# 行数断言用（测试读它，避免"看不出到底画了几件"）
	_sell_rows = max_row

## 回收页上次画了几个格子（测试探针，只读）
var _sell_rows: int = 0

func sell_row_count() -> int:
	return _sell_rows

## 【`D-293`】只调 `host.try_sell_armor()`，⛔ 界面不自己加钱/删物品
func _on_sell_pressed(item: EquipmentData) -> void:
	if host == null or not host.has_method("try_sell_armor"):
		return
	var res: Dictionary = host.try_sell_armor(item)
	if bool(res.get("ok", false)):
		_message = "回收「%s」⇒ +%d 金币" % [String(res.get("display_name", "装备")), int(res.get("gold", 0))]
	else:
		match String(res.get("reason", "")):
			"missing": _message = "这件已经不在背包里了"
			"invalid": _message = "只有防具能回收"
			_: _message = "回收不了（%s）" % String(res.get("reason", "?"))
	_sync_from_host()
	rebuild()

## 【`D-246`】只调 `host.try_upgrade_weapon()`，⛔ 界面不自己扣钱（与锻造同一条纪律）"""
),
(
"""	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		accept_event()
		_set_tab(TAB_UPGRADE if _tab == TAB_FORGE else TAB_FORGE)
		return""",
"""	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		accept_event()
		# 【`D-293`】三个页签循环 锻造 → 升级 → 回收 → 锻造
		var back := event.is_action_pressed("ui_left")
		_set_tab((_tab - 1 + TAB_TEXTS.size()) % TAB_TEXTS.size() if back
			else (_tab + 1) % TAB_TEXTS.size())
		return"""
),
])
print('done')
