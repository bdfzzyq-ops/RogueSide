import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
path = os.path.join(ROOT, 'tests', 'groups', 'g10_wiring_loot.gd')
raw = io.open(path, encoding='utf-8', newline='').read()
crlf = '\r\n' in raw
s = raw.replace('\r\n', '\n')

old_reg = '''\tawait _test_goblin_set()
'''
new_reg = '''\tawait _test_goblin_set()
\tawait _test_set_pity()
'''
assert s.count(old_reg) == 1
s = s.replace(old_reg, new_reg)

anchor = 'func _test_bard_ninja_sets() -> void:'
assert s.count(anchor) == 1

new_test = '''## 【`D-229`】套装软保底：只差一件时那一件的掉落权重 ×2（`Design/05-002` C6）。
func _test_set_pity() -> void:
\tprint("[D-229 套装软保底]")
\tvar bard := ArmorSet.find("set_bard")
\t_check("① 吟游诗人套存在（保底用到的套）", bard != null)
\tif bard == null:
\t\treturn
\tvar slots := bard.piece_slots()
\t_check("① 吟游诗人套有多个部位（%d 件）" % slots.size(), slots.size() >= 3)
\t# 空字典 = 不启用保底
\t_check("② 没穿任何件 ⇒ 权重 1.0", ArmorSet.pity_weight("set_bard", slots[0], {}) == 1.0)
\t# 只穿到差一件：拿走最后一格之外的全部部位
\tvar missing: StringName = slots[slots.size() - 1]
\tvar worn: Array[StringName] = []
\tfor i in slots.size() - 1:
\t\tworn.append(slots[i])
\tvar owned := {"set_bard": worn}
\t_check("③ 只差一件 ⇒ 那一件权重 ×2（2.0）",
\t\tArmorSet.pity_weight("set_bard", missing, owned) == 2.0)
\t_check("③ 同套其他件不加权（1.0）",
\t\tArmorSet.pity_weight("set_bard", slots[0], owned) == 1.0)
\t# 差两件时不再触发
\tvar owned2 := {"set_bard": worn.slice(0, worn.size() - 1)}
\t_check("④ 差两件 ⇒ 不触发保底（1.0）",
\t\tArmorSet.pity_weight("set_bard", missing, owned2) == 1.0)
\t# 已集齐也不触发
\tvar full: Array[StringName] = slots.duplicate()
\t_check("④ 已集齐 ⇒ 不触发（1.0）",
\t\tArmorSet.pity_weight("set_bard", missing, {"set_bard": full}) == 1.0)
\t# 真实掉落：种子固定，只差一件时该件出现率应明显高于其它部位（软保底不是必出）
\tvar rng := RandomNumberGenerator.new()
\trng.seed = 20261021
\tvar hits := 0
\tvar other := 0
\tfor i in 600:
\t\tvar piece := ArmorSet.roll_piece(rng, owned)
\t\tif piece.is_empty():
\t\t\tcontinue
\t\tif String(piece.get("set_id", "")) == "set_bard" and piece.get("slot", &"") == missing:
\t\t\thits += 1
\t\telif String(piece.get("set_id", "")) == "set_bard":
\t\t\tother += 1
\t_check("⑤ 只差一件时，那一件掉到的次数多于同套其它件（%d vs %d）" % [hits, other], hits > other)
\t# 产品路径真的把"已穿部位"传进去了（⛔ 不能只在测试里用）
\tvar src := FileAccess.get_file_as_string("res://scripts/level/game.gd")
\t_check("⑥ 地上掉落把玩家已穿套装部位传给 `roll_piece()`",
\t\tsrc.contains("ArmorSet.roll_piece(rng, _owned_set_slots())"))
\tmain._start_run()

'''
s = s.replace(anchor, new_test + anchor)
if crlf:
    s = s.replace('\n', '\r\n')
io.open(path, 'w', encoding='utf-8', newline='').write(s)
print('g10 pity test added, crlf=%s' % crlf)
