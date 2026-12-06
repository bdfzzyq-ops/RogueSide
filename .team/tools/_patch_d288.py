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


def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new, 1)
    wr(p, s, c)
    print('patched', rel, 'crlf=%s' % c)


# 1) 收藏室：标题与「武器图鉴」不再压在武器格上
sub('scripts/ui/collection_screen.gd', [
    ('const WEAPON_ORIGIN := Vector2(18.0, 48.0)',
     '## 【`D-288`】48 时「武器图鉴 · 20」这行 24 号标题正好压在第一批武器格上 ⇒ 下移到 58，\n'
     '## 标题本身降成 12 号小字放到 y=34（24 号只留给页面标题「收藏室」）。\n'
     'const WEAPON_ORIGIN := Vector2(18.0, 58.0)'),
    ('const SET_ORIGIN := Vector2(18.0, 196.0)',
     'const SET_ORIGIN := Vector2(18.0, 192.0)'),
    ('\tUiKit.place(t, (UiKit.VIEW.x - 120.0) * 0.5, 6.0)',
     '\tUiKit.place(t, (UiKit.VIEW.x - 120.0) * 0.5, 4.0)'),
    ('\tvar head := UiKit.label("武器图鉴 · %d（点击查看详情）" % ids.size(), UiKit.SIZE_BODY, Palette.PLAYER_LIGHT)\n'
     '\tadd_child(head)\n'
     '\tUiKit.place(head, WEAPON_ORIGIN.x, WEAPON_ORIGIN.y - 24.0)',
     '\t# 【`D-288`】12 号小字 + 固定 y=34：既保证不被页面标题（y=4..34）压住，也不压第一批武器格（y=58 起）\n'
     '\tvar head := UiKit.label("武器图鉴 · %d（点击查看详情）" % ids.size(), UiKit.SIZE_SMALL, Palette.PLAYER_LIGHT)\n'
     '\tadd_child(head)\n'
     '\tUiKit.place(head, WEAPON_ORIGIN.x, 34.0)'),
    ('\tvar head := UiKit.label("套装图鉴 · %d 主题 × %d 部位" % [THEMES.size(), SLOTS.size()],\n'
     '\t\tUiKit.SIZE_BODY, Palette.PLAYER_LIGHT)',
     '\tvar head := UiKit.label("套装图鉴 · %d 主题 × %d 部位" % [THEMES.size(), SLOTS.size()],\n'
     '\t\tUiKit.SIZE_SMALL, Palette.PLAYER_LIGHT)'),
    ('var at := SET_ORIGIN + Vector2(0.0, 22.0 + float(index) * SET_ROW_H)',
     'var at := SET_ORIGIN + Vector2(0.0, 20.0 + float(index) * SET_ROW_H)'),
])

# 2) g03：钉住"标题不与内容重叠"
sub('tests/groups/g03_room_save_menu.gd', [
    ('\t_check("套装图鉴 5 个主题", screen.set_row_count() == 5)',
     '\t_check("套装图鉴 5 个主题", screen.set_row_count() == 5)\n'
     '\n'
     '\t# 【`D-288`】页内三行文字互不重叠：收藏室标题 / 武器图鉴小标题 / 第一批武器格\n'
     '\tvar t_title: Label = null\n'
     '\tvar t_head: Label = null\n'
     '\tfor c in screen.get_children():\n'
     '\t\tvar lb := c as Label\n'
     '\t\tif lb == null:\n'
     '\t\t\tcontinue\n'
     '\t\tif lb.text == "收藏室":\n'
     '\t\t\tt_title = lb\n'
     '\t\telif lb.text.begins_with("武器图鉴"):\n'
     '\t\t\tt_head = lb\n'
     '\t_check("④ 页内「收藏室」标题存在", t_title != null)\n'
     '\t_check("④ 页内「武器图鉴」小标题存在", t_head != null)\n'
     '\tif t_title != null and t_head != null:\n'
     '\t\tvar title_bottom: float = t_title.position.y + t_title.size.y\n'
     '\t\tvar head_bottom: float = t_head.position.y + t_head.size.y\n'
     '\t\t_check("④ 收藏室标题不与「武器图鉴」重叠（被压住的 bug 回归）",\n'
     '\t\t\ttitle_bottom <= t_head.position.y + 0.5,\n'
     '\t\t\t"title底=%.1f head顶=%.1f" % [title_bottom, t_head.position.y])\n'
     '\t\t_check("④ 「武器图鉴」不与第一批武器格重叠（D-288 修的就是这条）",\n'
     '\t\t\thead_bottom <= CollectionScreen.WEAPON_ORIGIN.y + 0.5,\n'
     '\t\t\t"head底=%.1f 首格=%.1f" % [head_bottom, CollectionScreen.WEAPON_ORIGIN.y])'),
])
print('done')
