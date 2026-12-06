from PIL import Image, ImageDraw, ImageFont
import re

F = 'assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf'
f = ImageFont.truetype(F, 12)
fb = ImageFont.truetype(F, 16)
BG = (15, 18, 26); GREY = (158, 158, 178); GRN = (92, 219, 133); MAG = (219, 82, 219)
BLUE = (155, 220, 255); RED = (230, 89, 107); GOLD = (255, 176, 58); TAN = (190, 150, 80)
WHITE = (255, 255, 255)
LINE = (70, 78, 100)
KIND = {0: GREY, 1: GRN, 2: MAG, 3: BLUE, 4: RED, 5: GOLD, 6: TAN}

nodes = {}
head = ''
for l in open('.team/tools/_d284_dump.log', encoding='utf-8', errors='replace').read().split('\n'):
    if l.startswith('column_count='):
        head = l
    m = re.match(r'NODE (\d+) col=(\d+) row=(\d+) kind=(\d+) links=\[([^\]]*)\] dirs=\[([^\]]*)\]', l)
    if m:
        i, c, r, k, ls, ds = m.groups()
        nodes[int(i)] = (int(c), int(r), int(k),
                         [int(x) for x in ls.split(',') if x.strip()],
                         [int(x) for x in ds.split(',') if x.strip()])
cols = max(v[0] for v in nodes.values())
rows = max(v[1] for v in nodes.values())
S = 4; CELL = 11; GX = 34; GY = 22; OX = 110; OY = 96
W = (cols - 1) * GX + OX + 120
H = (rows - 1) * GY + OY + 130
im = Image.new('RGB', (W * S, H * S), BG)
d = ImageDraw.Draw(im)


def pos(c, r):
    return ((OX + (c - 1) * GX) * S, (OY + (r - 1) * GY) * S)


for i, (c, r, k, ls, ds) in nodes.items():
    x0, y0 = pos(c, r)
    x0 += CELL * S // 2
    y0 += CELL * S // 2
    for t, dirn in zip(ls, ds):
        tc, tr, _, _, _ = nodes[t]
        x1, y1 = pos(tc, tr)
        x1 += CELL * S // 2
        y1 += CELL * S // 2
        d.line([x0, y0, x1, y1], fill=LINE, width=S)
        mx, my = (x0 + x1) // 2, (y0 + y1) // 2
        if dirn == 0:
            d.rectangle([mx - 3 * S, my - 3 * S, mx + 3 * S, my - 1 * S], fill=WHITE)
            d.rectangle([mx - 1 * S, my + 1 * S, mx + 5 * S, my + 3 * S], fill=WHITE)
        elif dirn == 2:
            d.ellipse([mx - 3 * S, my - 3 * S, mx + 3 * S, my + 3 * S], outline=WHITE, width=S)

for i, (c, r, k, ls, ds) in nodes.items():
    x, y = pos(c, r)
    w = CELL * S
    d.rectangle([x, y, x + w - 1, y + w - 1], fill=KIND.get(k, GREY))
    cx, cy = x + w // 2, y + w // 2
    ink = BG
    if k == 2:
        d.line([cx - 3 * S, cy - 3 * S, cx + 3 * S, cy + 3 * S], fill=ink, width=S)
        d.line([cx - 3 * S, cy + 3 * S, cx + 3 * S, cy - 3 * S], fill=ink, width=S)
    if k == 1:
        d.rectangle([cx - 3 * S, cy - 2 * S, cx + 3 * S, cy - 1 * S], fill=ink)
        d.rectangle([cx - 3 * S, cy + 1 * S, cx + 3 * S, cy + 2 * S], fill=ink)
    if k == 3:
        d.ellipse([cx - 2 * S, cy - 2 * S, cx + 2 * S, cy + 2 * S], fill=GOLD)
    if k == 4:
        kk = 3 * S
        d.polygon([(cx, cy - kk), (cx + kk, cy), (cx, cy + kk), (cx - kk, cy)], fill=WHITE)
    if k == 5:
        d.rectangle([x, y, x + w - 1, y + w - 1], outline=GOLD, width=S)
    if k == 6:
        d.rectangle([cx - 3 * S, cy - 2 * S, cx + 3 * S, cy + 2 * S], fill=BG)
    if k == 1:
        pass
    if i == 0:
        d.rectangle([x - 2 * S, y - 2 * S, x + w + 1 * S, y + w + 1 * S], outline=WHITE, width=S)

# 列标注：内容关 / 休息 / BOSS
for c in range(1, cols + 1):
    x = (OX + (c - 1) * GX) * S
    label = '列%d' % c
    if c == cols:
        label += ' BOSS'
    elif c == cols - 1:
        label += ' 休息'
    else:
        label += ' 关%d' % c
    d.text((x - 6 * S, (OY - 22) * S), label, font=f, fill=(110, 118, 142))

d.text((8 * S, 6 * S), '第 1 关房图（D-284：5 关内容 + 休息 + BOSS = 7 列；seed 20261024）', font=fb, fill=WHITE)
d.text((8 * S, 28 * S), head + '  ⇒ 一局走 7 间（5 关 + 休息 + BOSS）', font=f, fill=(120, 128, 150))
d.text((8 * S, 44 * S), '线 = 门（同行前进），▭ = 楼梯（上行），○ = 隧道（下行）；每间只生成三种里的两种', font=f, fill=(120, 128, 150))

leg = [('楼梯', WHITE, 'stair'), ('门', LINE, 'door'), ('隧道', WHITE, 'tunnel'),
       ('战斗', GREY, ''), ('精英', GOLD, ''), ('宝箱', TAN, ''), ('小游戏', BLUE, ''),
       ('恶魔', RED, ''), ('休息', GRN, ''), ('BOSS', MAG, '')]
x = 8 * S
y = (H - 22) * S
for nm, col_, sym in leg:
    d.rectangle([x, y, x + CELL * S - 1, y + CELL * S - 1], fill=col_)
    if sym == 'stair':
        d.rectangle([x + 2 * S, y + 3 * S, x + 7 * S, y + 5 * S], fill=BG)
        d.rectangle([x + 5 * S, y + 7 * S, x + 10 * S, y + 9 * S], fill=BG)
    if sym == 'tunnel':
        d.ellipse([x + 3 * S, y + 3 * S, x + 9 * S, y + 9 * S], outline=BG, width=S)
    if sym == 'door':
        d.line([x, y + CELL * S // 2, x + CELL * S, y + CELL * S // 2], fill=WHITE, width=S)
    d.text((x + (CELL + 4) * S, y), nm, font=f, fill=WHITE)
    x += (CELL + 8) * S + 26 * S // 4

im.save('.team/tools/_d284_graph_mock.png')
print('ok', im.size)
