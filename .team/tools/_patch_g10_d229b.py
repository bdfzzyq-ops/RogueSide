import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
path = os.path.join(ROOT, 'tests', 'groups', 'g10_wiring_loot.gd')
raw = io.open(path, encoding='utf-8', newline='').read()
crlf = '\r\n' in raw
s = raw.replace('\r\n', '\n')

old = '''\t# 真实掉落：种子固定，只差一件时该件出现率应明显高于其它部位（软保底不是必出）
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
'''

new = '''\t# 真实掉落：同一颗种子、同样次数，只差一件时该件出现率应约为不启用保底时的 2 倍。
\t# \u26a0 不能拿"那一件 vs 同套其它件之和"比 —— 其它件有 4 个，加起来本来就比单件多。
\tvar hits := 0
\tvar base := 0
\tfor round_i in 2:
\t\tvar rng := RandomNumberGenerator.new()
\t\trng.seed = 20261021
\t\tvar use_pity := round_i == 0
\t\tfor i in 600:
\t\t\tvar piece := ArmorSet.roll_piece(rng, owned if use_pity else {})
\t\t\tif piece.is_empty():
\t\t\t\tcontinue
\t\t\tif String(piece.get("set_id", "")) == "set_bard" and piece.get("slot", &"") == missing:
\t\t\t\tif use_pity:
\t\t\t\t\thits += 1
\t\t\t\telse:
\t\t\t\t\tbase += 1
\t_check("⑤ 只差一件时那一件的出现次数约为不保底时的 2 倍（%d vs %d）" % [hits, base],
\t\thits >= 4 and float(hits) >= float(base) * 1.5)
'''

assert s.count(old) == 1
s = s.replace(old, new)
if crlf:
    s = s.replace('\n', '\r\n')
io.open(path, 'w', encoding='utf-8', newline='').write(s)
print('pity statistical assertion fixed, crlf=%s' % crlf)
