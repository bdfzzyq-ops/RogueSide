import io, os
ROOT = r'D:\Project\Game'
def rd(rel):
    p = os.path.join(ROOT, rel); s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), ('\r\n' in s)
def wr(p, s, c):
    if c: s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        n = s.count(old); assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new, 1)
    wr(p, s, c); print('patched', rel)

old = '''	for set_id in counts:
		if i >= PANEL_ROWS:
			var more := UiKit.label("…（更多套装已省略）", UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
			add_rect(more, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
			_set_panel_lines.append("…（更多套装已省略）")
			return
		var tier := int(active.get(set_id, 0))
		var s := loadout.sets.get(set_id) as ArmorSet
		var sname := s.display_name if s != null else String(set_id)
		var text := "%s：%d 件" % [sname, int(counts[set_id])]
		if tier > 0:
			var eff := _set_tier_text(s, tier)
			text += "（%d 件套生效%s）" % [tier, "：" + eff if not eff.is_empty() else ""]
		elif s != null:
			var next_tier := _next_tier(s, int(counts[set_id]))
			if next_tier > 0:
				text += " → 再 %d 件出效果" % (next_tier - int(counts[set_id]))
		var row := UiKit.label(text, UiKit.SIZE_SMALL,
			Palette.PLAYER_MID if tier > 0 else Palette.TERRAIN_LIGHT)
		add_rect(row, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
'''
new = '''	# 【`D-303`】用户 2026-10-24：「我只能知道装备几件套生效了，但完全不知道其具体效果」
	# 机械原因：整行拼成一句塞进 296px 的单行 Label —— 名字+件数+效果**被横向裁掉**，效果永远看不见。
	# 所以改成「一件套一行」：头行写名字+件数+已生效档，之后**每档单独一行**写它给了什么，再一行写下一档。
	for set_id in counts:
		var tier := int(active.get(set_id, 0))
		var s := loadout.sets.get(set_id) as ArmorSet
		var sname := s.display_name if s != null else String(set_id)
		var head := "%s：%d 件" % [sname, int(counts[set_id])]
		if tier > 0:
			head += " · 已生效 %d 件套" % tier
		if i >= PANEL_ROWS:
			var more := UiKit.label("…（更多套装已省略）", UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
			add_rect(more, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
			_set_panel_lines.append("…（更多套装已省略）")
			return
		var head_row := UiKit.label(head, UiKit.SIZE_SMALL,
			Palette.PLAYER_MID if tier > 0 else Palette.TERRAIN_LIGHT)
		add_rect(head_row, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
		_set_panel_lines.append(head); i += 1
		# 每个**已生效**档位各一行（⛔ 不要拼回一行：拼了就又被裁掉）
		if s != null:
			for t in s.tiers.keys():
				var tn := int(t)
				if tn > tier: continue
				if i >= PANEL_ROWS:
					return
				var eff := _set_tier_text(s, tn)
				var row_t := UiKit.label("  ✓ %d 件套：%s" % [tn, eff], UiKit.SIZE_SMALL, Palette.PLAYER_HILIGHT)
				add_rect(row_t, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
				_set_panel_lines.append("✓ %d 件套：%s" % [tn, eff]); i += 1
			var next_tier := _next_tier(s, int(counts[set_id]))
			if next_tier > 0 and i < PANEL_ROWS:
				var eff_n := _set_tier_text(s, next_tier)
				var row_n := UiKit.label("  %d 件套：%s（再 %d 件）" % [next_tier, eff_n, next_tier - int(counts[set_id])], UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
				add_rect(row_n, Rect2(x, y + float(i) * 16.0, SET_WIDTH, 16.0))
				_set_panel_lines.append("%d 件套：%s（再 %d 件）" % [next_tier, eff_n, next_tier - int(counts[set_id])]); i += 1
'''
sub('scripts/ui/inventory_screen.gd', [(old, new)])
print('ok')
