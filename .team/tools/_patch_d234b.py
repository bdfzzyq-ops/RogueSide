import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    if crlf:
        s = s.replace('\r\n', '\n')
    return s, p, crlf


def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
    print('patched', os.path.basename(p), 'crlf=%s' % crlf)


def sub1(rel, pairs):
    s, p, crlf = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    wr(p, s, crlf)


sub1('scripts/level/game.gd', [
    ("""		&"w_reload":
			run_upgrades.weapon_reload_percent += amount
			_apply_weapon_upgrade_bonuses()
		_:
			push_warning("[D-196] 未知的升级项：%s" % id)
""",
     """		&"w_reload":
			run_upgrades.weapon_reload_percent += amount
			_apply_weapon_upgrade_bonuses()
		&"eq_upgrade":
			_apply_equipment_upgrade(int(amount))
		_:
			push_warning("[D-196] 未知的升级项：%s" % id)

## 【`D-234` / `Design/02` E41】装备强化落地。
## 黄金（`amount == 1`）= **随机 3 个已装部位** 品质 +1；棱彩（`amount >= 5`）= **品质最高的 3 个**
## 直接拉满。`EquipmentData.rarity` 是独立 int，`Loadout.total_stats()` 每帧按
## `rarity_mult()` 现算倍率 ⇒ 只改这一格就生效，⛔ 不用重算 / 迁移 `base_stats`。
## 上限：套装件受 `ArmorSet.max_rarity` 约束（哥布林套装只到 2），其余顶格 `RARITY_CAP`。
func _apply_equipment_upgrade(n: int) -> void:
	if player == null or player.loadout == null or n <= 0:
		return
	var items: Array = []
	for slot_id: StringName in SlotIds.ARMOR:
		var it: EquipmentData = player.loadout.get_slot(slot_id)
		if it != null:
			items.append(it)
	if items.is_empty():
		hud.show_message("没有可强化的部位", 1.6)
		return
	if n >= 5:
		# 棱彩：品质最高的 3 件直接拉满（`E58` 解读 ②）
		items.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool:
			return a.rarity > b.rarity)
		var cnt := mini(3, items.size())
		for i in cnt:
			var it: EquipmentData = items[i]
			it.rarity = _equipment_rarity_cap(it)
	else:
		# 黄金：随机 3 件各 +1（先洗牌，防止总是强化前几个槽）
		for i in range(items.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp: EquipmentData = items[i]
			items[i] = items[j]
			items[j] = tmp
		var cnt := mini(3, items.size())
		for i in cnt:
			var it: EquipmentData = items[i]
			it.rarity = mini(_equipment_rarity_cap(it), it.rarity + 1)
	# 数值下一物理帧由 `_apply_loadout_stats()` 自带刷新，这里只报一句
	hud.show_message("装备强化：%d 个部位品质提升" % mini(3, items.size()), 1.6)

## 某件装备的品质上限：套装件看 `ArmorSet.max_rarity`，其余用 `RARITY_CAP`（5）。
func _equipment_rarity_cap(it: EquipmentData) -> int:
	var cap := EquipmentData.RARITY_CAP
	if it != null and not it.set_id.is_empty():
		var set_def := ArmorSet.find(it.set_id)
		if set_def != null and set_def.max_rarity >= 0:
			cap = mini(cap, set_def.max_rarity)
	return clampi(cap, 0, EquipmentData.RARITY_CAP)
"""),
])
print('apply_eq_upgrade done')
