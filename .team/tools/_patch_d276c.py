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

p, s, c = rd('tests/groups/g10_wiring_loot.gd')

s = sub(s,
        '## 【`D-229`】套装软保底：只差一件时那一件的掉落权重 ×2（`Design/05-002` C6）。',
        '## 【`D-229` / `D-276`】套装软保底：差 1 件 ×3、差 2 件 ×2（`Design/05-002` C6；`D-276` 分档加权）。')

s = sub(s,
        '''	_check("③ 只差一件 ⇒ 那一件权重 ×2（2.0）",
		ArmorSet.pity_weight("set_bard", missing, owned) == 2.0)''',
        '''	_check("③ 【`D-276`】只差一件 ⇒ 那一件权重 ×3（3.0）",
		ArmorSet.pity_weight("set_bard", missing, owned) == 3.0)''')

s = sub(s,
        '''	# 差两件时不再触发
	var owned2 := {"set_bard": worn.slice(0, worn.size() - 1)}
	_check("④ 差两件 ⇒ 不触发保底（1.0）",
		ArmorSet.pity_weight("set_bard", missing, owned2) == 1.0)''',
        '''	# 【`D-276`】差两件 ⇒ 那两件都 ×2（比"差一件 ×3"弱一档，但仍高于未接近集齐的套）
	var owned2 := {"set_bard": worn.slice(0, worn.size() - 1)}
	_check("④ 【`D-276`】差两件 ⇒ 那两件权重 ×2（2.0）",
		ArmorSet.pity_weight("set_bard", missing, owned2) == 2.0)
	_check("④ 【`D-276`】差三件 ⇒ 不再加权（1.0）",
		ArmorSet.pity_weight("set_bard", missing, {"set_bard": worn.slice(0, worn.size() - 2)}) == 1.0)''')

s = sub(s,
        '''	_check("⑤ 只差一件时那一件的出现次数约为不保底时的 2 倍（%d vs %d）" % [hits, base],
		hits >= 4 and float(hits) >= float(base) * 1.5)''',
        '''	_check("⑤ 只差一件时那一件的出现次数明显高于不保底时（%d vs %d，×3 加权）" % [hits, base],
		hits >= 4 and float(hits) >= float(base) * 2.0)''')
wr(p, s, c)
print('pity test updated crlf=%s' % c)
