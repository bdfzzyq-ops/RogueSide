import io, os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    if c:
        s = s.replace('\r\n', '\n')
    return p, s, c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub(s, old, new):
    assert s.count(old) == 1, (s.count(old), old[:70])
    return s.replace(old, new, 1)


# ---------------- 1. lobby.gd：折叠状态 + 预览行
rel = 'scripts/ui/lobby.gd'
p, s, c = rd(rel)
s = sub(s,
        'var _detail_id: String = ""\n',
        'var _detail_id: String = ""\n'
        '## 【`D-271`】立绘面板「下一档预览」是否展开（Q56 的答复；只在本次界面生命周期内有效，不写存档）。\n'
        'var _show_next: bool = false\n')

s = sub(s,
        '\tvar btn_y := 268.0\n',
        '\t# 【`D-271`】可折叠的下一档预览：用户 2026-10-24「留一个可折叠的下一档预览，并且在局外角色升级界面应当也能看到」\n'
        '\t# ⇒ 折叠条放在正文末尾（跟着滚动），展开后既写「局外等级下一级加什么」，也写「技能升到二档变成什么」。\n'
        '\t# ⚠ 只在用户主动展开时给数字（简略档也不破「不写数值」的口径：那是默认态）。\n'
        '\tvar nxt := UiKit.button("▾ 收起下一档预览" if _show_next else "▸ 下一档预览（局外等级 / 技能）",\n'
        '\t\tfunc() -> void: _toggle_next_tier(), UiKit.SIZE_SMALL)\n'
        '\tnxt.name = "Detail_下一档预览"\n'
        '\tnxt.flat = true\n'
        '\tcol.add_child(nxt)\n'
        '\tif _show_next:\n'
        '\t\tfor line in _next_tier_lines(data, id):\n'
        '\t\t\t_add_line(col, line, true)\n'
        '\n'
        '\tvar btn_y := 268.0\n')

s = sub(s,
        'func _toggle_skill_detail() -> void:\n',
        '## 【`D-271`】展开 / 收起「下一档预览」。重建界面即可（`_detail_id` 记住面板还开着）。\n')
s = sub(s,
        '\ts.skill_detail = not s.skill_detail\n\tApp.persist_save()\n\trebuild()\n',
        '\ts.skill_detail = not s.skill_detail\n\tApp.persist_save()\n\trebuild()\n\n'
        'func _toggle_next_tier() -> void:\n'
        '\t_show_next = not _show_next\n'
        '\trebuild()\n\n'
        '## 【`D-271`】下一档预览的正文行（调用方只在展开时用）。\n'
        '## ⚠ 数值全部来自 `MetaProgress` / `_skill_text(data, 2)` / `trait_lines(2)`，⛔ 不在这里另写一份。\n'
        'func _next_tier_lines(data: CharacterData, id: String) -> Array[String]:\n'
        '\tvar out: Array[String] = []\n'
        '\tif data == null:\n'
        '\t\treturn out\n'
        '\tvar lv := App.save_data().character_level(id)\n'
        '\tvar up := MetaProgress.level_up_bonus(StringName(id), lv + 1)\n'
        '\tif up.is_empty():\n'
        '\t\tout.append("局外等级：已满级（Lv.%d）" % MetaProgress.MAX_LEVEL)\n'
        '\telse:\n'
        '\t\tvar parts := PackedStringArray()\n'
        '\t\tfor k in up.keys():\n'
        '\t\t\tparts.append(MetaProgress.describe(String(k), float(up[k])))\n'
        '\t\tout.append("局外等级 Lv.%d → %d：%s" % [lv, lv + 1, "、".join(parts)])\n'
        '\tif _tier_of(id) >= 2:\n'
        '\t\tout.append("技能：已是满档（局外 Lv.%d）" % MetaProgress.MAX_LEVEL)\n'
        '\t\treturn out\n'
        '\tvar t1 := data.trait_lines(1)\n'
        '\tvar t2 := data.trait_lines(2)\n'
        '\tvar delta := PackedStringArray()\n'
        '\tfor line in t2:\n'
        '\t\tif not t1.has(line):\n'
        '\t\t\tdelta.append(line)\n'
        '\tif not delta.is_empty():\n'
        '\t\tout.append("升到二档新增：" + "；".join(delta))\n'
        '\tout.append("二档技能：" + _skill_text(data, 2))\n'
        '\treturn out\n')

# 关面板时把展开状态也清掉，下次打开回到折叠态
s = sub(s,
        'func _close_detail() -> void:\n\t_detail_id = ""\n\trebuild()\n',
        'func _close_detail() -> void:\n\t_detail_id = ""\n\t_show_next = false\n\trebuild()\n')
wr(p, s, c)
print('lobby next-tier preview patched crlf=%s' % c)
