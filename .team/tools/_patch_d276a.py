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
    assert got == n, (old[:60], got)
    return s.replace(old, new)

# ---------------- 1. loot_library.gd：调高装备爆率 + 保底档位注释
p, s, c = rd('scripts/data/loot_library.gd')
s = sub(s,
        'const NORMAL_LOOT_CHANCE := 0.02',
        '## 【`D-276`】用户 2026-10-24：「调高装备爆率现在很难凑齐整套」⇒ 0.02 → 0.08。\n'
        '## 只提"掉不掉装备"这一环：`NORMAL_LOOT_EQUIPMENT_SHARE` 仍是 7:3（⛔ 不动）。\n'
        'const NORMAL_LOOT_CHANCE := 0.08')
wr(p, s, c)
print('loot chance patched crlf=%s' % c)

# ---------------- 2. armor_set.gd：保底分档（差 1 件 ×3 / 差 2 件 ×2）
p, s, c = rd('scripts/data/armor_set.gd')
s = sub(s,
        '''	if missing.size() != 1:
		return 1.0
	return 2.0 if missing[0] == slot else 1.0''',
        '''	## 【`D-276`】分档：差 1 件 ×3、差 2 件 ×2（原来只有"差 1 件 ×2"）。
	## 用户 2026-10-24：整套太难凑 —— 越接近集齐加权越高。
	if missing.size() == 1:
		return 3.0 if missing[0] == slot else 1.0
	if missing.size() == 2:
		return 2.0
	return 1.0''')
s = sub(s,
        '''## 【`D-229` 套装软保底】某套**只差一件**时，那一件的掉落权重 ×2（`Design/05-002`：C6 用户原话
## 「当套装仅差一件时翻倍该装备爆率」）。⚠ 软保底不是硬保底：翻倍 ≠ 必出。''',
        '''## 【`D-229` 套装软保底】**越接近集齐越容易补**（`Design/05-002` C6 原话「当套装仅差一件时翻倍该
## 装备爆率」；`D-276` 起分档）：差 1 件 ×3、差 2 件 ×2（这两件都算加权）。
## ⚠ 软保底不是硬保底：加权 ≠ 必出。''')
wr(p, s, c)
print('pity tiered crlf=%s' % c)
