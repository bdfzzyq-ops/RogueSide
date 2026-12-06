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

def sub(s, old, new, n=1):
    got = s.count(old)
    assert got == n, (old[:70], got)
    return s.replace(old, new)

p, s, c = rd('scripts/level/game.gd')

HELPER = '''## 【`D-276`】同槽 + 同套 + 同品质的两件护甲自动合成一件（品质 +1），可级联。
## 触发点：任何"装备进背包"的成功路径（拾取 / 宝箱 / 商店 / 锻造成品）。
## 用户 2026-10-24：「同类型同品阶装备会自动两个合成一个更高级的」。
## ⚠ 只动背包里的件：穿在身上的不参与（穿着的 13 格同槽只有一件，本来也不会重）。
## ⚠ 上限：`min(RARITY_CAP, 套装 max_rarity)`；锻造件另外封在 `ForgeLibrary.RARITY_MAX`（⛔ 锻造永不出神话）。
## 返回合并次数（测试用）。
func _armor_rarity_cap(it: EquipmentData) -> int:
	var cap := LootLibrary.RARITY_CAP
	if it.set_id != "":
		var def := ArmorSet.find(it.set_id)
		if def != null and def.max_rarity >= 0:
			cap = mini(cap, def.max_rarity)
	if it.forged:
		cap = mini(cap, ForgeLibrary.RARITY_MAX)
	return clampi(cap, 0, LootLibrary.RARITY_CAP)

func _auto_merge_armor() -> int:
	if player == null or player.inventory == null:
		return 0
	var merged := 0
	var guard := 0
	while guard < 512:
		guard += 1
		var items: Array = player.inventory.items
		var picked := false
		for i in items.size():
			var a: EquipmentData = items[i]
			if a == null or a.slot_span.size() > 1:
				continue
			if a.rarity >= _armor_rarity_cap(a):
				continue
			for j in range(i + 1, items.size()):
				var b: EquipmentData = items[j]
				if b == null or b.slot_span.size() > 1:
					continue
				if a.slot_id != b.slot_id or a.set_id != b.set_id or a.rarity != b.rarity:
					continue
				var up := EquipmentData.make_armor(a.slot_id, a.rarity + 1, null, a.set_id)
				if up == null:
					continue
				up.forged = a.forged and b.forged
				player.inventory.remove(a)
				player.inventory.remove(b)
				if not player.inventory.add(up):
					# 兜底：刚空出两格，理论上不会失败；失败就原样还回去
					player.inventory.add(a)
					player.inventory.add(b)
					return merged
				merged += 1
				if hud != null:
					hud.show_message("装备合成：%s + %s ⇒ %s" % [a.display_name, b.display_name,
						up.display_name], 1.8)
				picked = true
				break
			if picked:
				break
		if not picked:
			break
	return merged

'''

anchor = '## `container_is_held`：商品要进 `Loadout.held_items`（消耗品，容量 3）还是 `Inventory`（25）。\n'
s = sub(s, anchor, HELPER + anchor)

# 商店购买成功之后
s = sub(s,
        '\trun_gold = int(res.get("new_gold", run_gold))     # ← 只有成功加了物品才动钱',
        '\trun_gold = int(res.get("new_gold", run_gold))     # ← 只有成功加了物品才动钱\n'
        '\tif not container_is_held:\n'
        '\t\t_auto_merge_armor()     # 【`D-276`】新装备进包后试合成')

# 锻造成功之后（在 forge_ok 音效之前）
s = sub(s,
        '\t# 【task-78 / `Design/18 §7.5#7`】成功音。',
        '\t_auto_merge_armor()     # 【`D-276`】锻造件进包后试合成\n'
        '\t# 【task-78 / `Design/18 §7.5#7`】成功音。')

# 宝箱：装备全部入包之后
s = sub(s,
        '''			return {"ok": false, "reason": "full", "shortfall": 0}
	if converted:''',
        '''			return {"ok": false, "reason": "full", "shortfall": 0}
	_auto_merge_armor()     # 【`D-276`】宝箱的装备进包后试合成
	if converted:''')

# 地面拾取护甲之后
s = sub(s,
        '\thud.show_message("拾取装备「%s」→ 背包" % p.item.display_name, 1.6)',
        '\t_auto_merge_armor()     # 【`D-276`】拾取后试合成（合成提示会盖掉下面这句，属预期）\n'
        '\thud.show_message("拾取装备「%s」→ 背包" % p.item.display_name, 1.6)')

wr(p, s, c)
print('merge wired crlf=%s' % c)
