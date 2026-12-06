import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def p(rel):
    return os.path.join(ROOT, rel)

def rw(rel, pairs):
    path = p(rel)
    raw = io.open(path, encoding='utf-8', newline='').read()
    crlf = '\r\n' in raw
    s = raw.replace('\r\n', '\n')
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(path, 'w', encoding='utf-8', newline='').write(s)
    print('patched', rel, 'crlf=%s' % crlf)

# ---------- 1. ArmorSet.roll_piece 支持"只差一件"软保底 ----------
OLD_ROLL = '''## 滚一件套装件：返回 `{"set_id": String, "slot": StringName}`；不中则 `{}`。
## \u26a0 抽**部位**只在这套的 `piece_slots()` 里抽 —— 否则会出现"忍者的面罩占在头盔槽"这种不存在的件。
static func roll_piece(rng: RandomNumberGenerator) -> Dictionary:
\tif rng == null or rng.randf() >= PIECE_DROP_CHANCE:
\t\treturn {}
\tvar pool: Array[ArmorSet] = []
\tfor s in _cached():
\t\tif not s.piece_names.is_empty():
\t\t\tpool.append(s)
\tif pool.is_empty():
\t\treturn {}
\tvar picked: ArmorSet = pool[rng.randi_range(0, pool.size() - 1)]
\tvar slots := picked.piece_slots()
\tif slots.is_empty():
\t\treturn {}
\treturn {"set_id": picked.id, "slot": slots[rng.randi_range(0, slots.size() - 1)]}
'''

NEW_ROLL = '''## 【`D-229` 套装软保底】某套**只差一件**时，那一件的掉落权重 ×2（`Design/05-002`：C6 用户原话
## 「当套装仅差一件时翻倍该装备爆率」）。⚠ 软保底不是硬保底：翻倍 ≠ 必出。
## `owned_slots`：`set_id -> Array[StringName]`（玩家身上该套已穿的部位）；空 = 不启用保底。
## 返回 1.0 / 2.0，供 `roll_piece()` 加权，也方便测试直接断言权重。
static func pity_weight(set_id: String, slot: StringName, owned_slots: Dictionary) -> float:
\tif set_id.is_empty() or owned_slots.is_empty():
\t\treturn 1.0
\tvar set_def := find(set_id)
\tif set_def == null:
\t\treturn 1.0
\tvar all_slots := set_def.piece_slots()
\tif all_slots.size() < 2:
\t\treturn 1.0
\tvar have: Array = owned_slots.get(set_id, [])
\tvar missing: Array[StringName] = []
\tfor s in all_slots:
\t\tif not have.has(s):
\t\t\tmissing.append(s)
\tif missing.size() != 1:
\t\treturn 1.0
\treturn 2.0 if missing[0] == slot else 1.0

## 滚一件套装件：返回 `{"set_id": String, "slot": StringName}`；不中则 `{}`。
## \u26a0 抽**部位**只在这套的 `piece_slots()` 里抽 —— 否则会出现"忍者的面罩占在头盔槽"这种不存在的件。
## 【`D-229`】`owned_slots` 非空时按"只差一件 ×2"加权（见 `pity_weight()`）。
static func roll_piece(rng: RandomNumberGenerator, owned_slots: Dictionary = {}) -> Dictionary:
\tif rng == null or rng.randf() >= PIECE_DROP_CHANCE:
\t\treturn {}
\tvar pool: Array[ArmorSet] = []
\tfor s in _cached():
\t\tif not s.piece_names.is_empty():
\t\t\tpool.append(s)
\tif pool.is_empty():
\t\treturn {}
\t# 先把 (套, 部位) 展开成候选，再按权重抽 —— 保底权重作用在"那一件"上，
\t# \u26d4 不要去调"先抽套、再抽部位"的两段概率，否则 ×2 会被套的抽取率摊薄。
\tvar cands: Array = []
\tvar weights: Array[float] = []
\tvar total := 0.0
\tfor s in pool:
\t\tfor slot_id in s.piece_slots():
\t\t\tvar w := pity_weight(s.id, slot_id, owned_slots)
\t\t\tcands.append({"set_id": s.id, "slot": slot_id})
\t\t\tweights.append(w)
\t\t\ttotal += w
\tif cands.is_empty() or total <= 0.0:
\t\treturn {}
\tvar roll := rng.randf() * total
\tfor i in cands.size():
\t\troll -= weights[i]
\t\tif roll <= 0.0:
\t\t\treturn cands[i]
\treturn cands[cands.size() - 1]
'''

rw('scripts/data/armor_set.gd', [(OLD_ROLL, NEW_ROLL)])

# ---------- 2. game.gd：掉落时把身上已穿的套装部位传进去 ----------
OLD_DROP = '''\t\t\t\t\tvar piece := ArmorSet.roll_piece(rng)'''
NEW_DROP = '''\t\t\t\t\t# 【`D-229`】把"已穿的套装部位"传进去 ⇒ 只差一件的那件权重 ×2（套装软保底）。
\t\t\t\t\tvar piece := ArmorSet.roll_piece(rng, _owned_set_slots())'''

rw('scripts/level/game.gd', [
    (OLD_DROP, NEW_DROP),
    # 新助手：放在 _spawn_loot 之前
    ('''## 造一个金币 / 材料的地面物''',
     '''## 【`D-229`】`set_id -> 已穿部位`（只数 13 个防具槽），喂给 `ArmorSet.roll_piece()` 做套装软保底。
func _owned_set_slots() -> Dictionary:
\tvar out: Dictionary = {}
\tif player == null or player.loadout == null:
\t\treturn out
\tfor slot_id in SlotIds.ARMOR:
\t\tvar item := player.loadout.get_slot(slot_id)
\t\tif item == null or item.set_id.is_empty():
\t\t\tcontinue
\t\tvar arr: Array = out.get(item.set_id, [])
\t\tarr.append(slot_id)
\t\tout[item.set_id] = arr
\treturn out

## 造一个金币 / 材料的地面物'''),
])
print('code patched')
