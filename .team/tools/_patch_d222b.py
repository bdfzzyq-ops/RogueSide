## D-222 二遍：按行删（兼容 CRLF 文件），只处理还残留的屏
import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def p(rel):
    return os.path.join(ROOT, rel.replace('/', os.sep))


def drop_lines(rel, pred):
    path = p(rel)
    raw = io.open(path, encoding='utf-8', newline='').read()
    nl = '\r\n' if '\r\n' in raw else '\n'
    lines = raw.split(nl)
    kept, removed = [], 0
    for ln in lines:
        if pred(ln):
            removed += 1
        else:
            kept.append(ln)
    io.open(path, 'w', encoding='utf-8', newline='').write(nl.join(kept))
    print('patched', rel, 'removed', removed)


def is_hint(ln):
    t = ln.strip()
    return (t.startswith('footer_hint = ')
            or t == 'if footer_hint != "":'
            or t == '_add_footer_hint()')


for rel in [
    'scripts/ui/forge_screen.gd',
    'scripts/ui/inventory_screen.gd',
    'scripts/ui/lobby.gd',
    'scripts/ui/main_menu.gd',
    'scripts/ui/pause_menu.gd',
    'scripts/ui/reward_screen.gd',
    'scripts/ui/settings_screen.gd',
    'scripts/ui/settlement.gd',
    'scripts/ui/shop_screen.gd',
    'scripts/ui/hud.gd',
]:
    drop_lines(rel, is_hint)

# 收尾：剩下的名字替换（同样按原文匹配）
for rel, old, new in [
    ('scripts/ui/main_menu.gd', 'footer_hint_y()', 'bottom_line_y()'),
    ('scripts/ui/settings_screen.gd', 'MenuScreen.footer_hint_y()', 'MenuScreen.bottom_line_y()'),
    ('scripts/ui/inventory_screen.gd', '`MenuScreen.footer_hint_y()`', '`MenuScreen.bottom_line_y()`'),
    ('scripts/ui/reward_screen.gd', '`bgm_key` / `footer_hint` **不能靠子类同名成员覆盖**',
     '`bgm_key` **不能靠子类同名成员覆盖**'),
    ('scripts/ui/pause_menu.gd', '【刻意不用基类的 `footer_hint`】基类把它贴在 y=328，而 HUD 的底栏提示就在那一条上 ——',
     '【`D-222` 起屏幕不再有底部提示行；这里保留理由：底栏位在 y=328，而 HUD 底栏也占那一条 ——'),
]:
    path = p(rel)
    raw = io.open(path, encoding='utf-8', newline='').read()
    n = raw.count(old)
    assert n == 1, (rel, n)
    io.open(path, 'w', encoding='utf-8', newline='').write(raw.replace(old, new))
    print('renamed', rel)
print('D-222 second pass done')
