"""第 2 关（沙漠）场景贴图生成器 —— 纯 Pillow、确定性、零生成额度。

风格对齐第 1 关森林主题（`assets/sprites/decor/forest_*`、`decor_*`）：
  · 平涂 + 硬边（无抗锯齿），只用整数像素矩形
  · 1px 深色描边 `#1A1420`
  · 每张 6~13 色，尺寸与森林那套一一对应（32×32 地砖 / 64×64、96×96、64×96、48×48、32×48 掩体）
  · 底部一圈**低透明度地影**（与 `DECOR_SOLID_SHADOW_FRAC` 对齐：约占贴图高 12%）

产出（`assets/sprites/decor/`）：
  desert_floor.png   32×32  沙地（可平铺）
  desert_wall.png    32×32  沙岩壁垒（可平铺，替代森林的树篱）
  decor_obelisk.png  64×96  方尖碑（宽 64 高 96，对应森林 `decor_statue`）
  decor_ruin.png     96×96  遗迹残柱（对应森林 `decor_tent`）
  decor_bones.png    64×64  骸骨堆（对应 `decor_tree` / `decor_campfire`）
  decor_cactus.png   64×64  仙人掌（对应 `decor_tree`）
  decor_pots.png     48×48  陶罐堆（对应 `decor_target`）
  decor_skull.png    32×48  巨兽头骨（对应 `decor_post`）

运行：python .team/tools/_gen_desert_decor.py
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
                   'assets', 'sprites', 'decor')

# ---- 沙漠色板（与森林那套同一量级的色数；不接受半透明以外的花哨色）
SAND = (0xC9, 0xA9, 0x6A)
SAND_HI = (0xDC, 0xC0, 0x86)
SAND_LO = (0xA8, 0x87, 0x4E)
SAND_DEEP = (0x8A, 0x6C, 0x3C)
STONE = (0xA8, 0x86, 0x5C)
STONE_HI = (0xC4, 0xA2, 0x77)
STONE_LO = (0x7E, 0x60, 0x40)
STONE_DEEP = (0x5E, 0x46, 0x2E)
BONE = (0xD8, 0xCB, 0xA8)
BONE_LO = (0xA8, 0x9C, 0x7C)
CACTUS = (0x4A, 0x74, 0x3E)
CACTUS_HI = (0x6E, 0x9C, 0x4E)
CACTUS_LO = (0x2E, 0x54, 0x30)
GOLD = (0xE8, 0xB9, 0x3C)
OUTLINE = (0x1A, 0x14, 0x20)
SHADOW = (0x00, 0x00, 0x00, 60)


def canvas(w, h):
    return Image.new('RGBA', (w, h), (0, 0, 0, 0))


def rect(img, x0, y0, x1, y1, c):
    px = img.load()
    w, h = img.size
    for y in range(max(0, y0), min(h, y1 + 1)):
        for x in range(max(0, x0), min(w, x1 + 1)):
            if len(c) == 4:
                px[x, y] = c
            else:
                px[x, y] = (c[0], c[1], c[2], 255)


def frame(img, x0, y0, x1, y1, c):
    rect(img, x0, y0, x1, y0, c)
    rect(img, x0, y1, x1, y1, c)
    rect(img, x0, y0, x0, y1, c)
    rect(img, x1, y0, x1, y1, c)


def ellipse(img, cx, cy, rx, ry, c):
    px = img.load()
    w, h = img.size
    for y in range(max(0, cy - ry), min(h, cy + ry + 1)):
        for x in range(max(0, cx - rx), min(w, cx + rx + 1)):
            dx = (x - cx) / max(1.0, float(rx))
            dy = (y - cy) / max(1.0, float(ry))
            if dx * dx + dy * dy <= 1.0:
                px[x, y] = (c[0], c[1], c[2], c[3] if len(c) == 4 else 255)


def save(img, name):
    p = os.path.join(OUT, name)
    img.save(p)
    print('wrote %s %s' % (os.path.basename(p), img.size))


# ---------------------------------------------------------------- 可平铺地板
def desert_floor():
    img = canvas(32, 32)
    rect(img, 0, 0, 31, 31, SAND)
    # 风纹：三道横向波纹（错开，让平铺不显眼）
    for (y, x0, x1) in ((6, 0, 24), (15, 8, 31), (25, 0, 18)):
        rect(img, x0, y, x1, y, SAND_HI)
        rect(img, x0 + 2, y + 1, x1 - 1, y + 1, SAND_LO)
    # 碎石点子
    for (x, y) in ((4, 11), (27, 4), (14, 22), (30, 18), (10, 29), (21, 9)):
        rect(img, x, y, x, y, SAND_DEEP)
    # 枯草簇（两处）
    for (x, y) in ((11, 19), (25, 12)):
        rect(img, x - 1, y - 3, x + 1, y - 3, SAND_LO)
        rect(img, x - 1, y - 2, x, y - 2, SAND_DEEP)
        rect(img, x + 1, y - 2, x + 1, y - 1, SAND_DEEP)
    return img


def desert_wall():
    """沙岩壁垒：能平铺的砖纹，右侧留 1px 暗缝做重复节奏。"""
    img = canvas(32, 32)
    rect(img, 0, 0, 31, 31, STONE)
    # 横向砖缝
    for y in (0, 11, 22):
        rect(img, 0, y, 31, y, STONE_DEEP)
        rect(img, 0, y + 1, 31, y + 1, STONE_HI)
    # 竖向错缝
    rect(img, 15, 2, 15, 10, STONE_DEEP)
    rect(img, 8, 13, 8, 21, STONE_DEEP)
    rect(img, 23, 13, 23, 21, STONE_DEEP)
    rect(img, 15, 24, 15, 30, STONE_DEEP)
    # 顶部受光 + 底部阴影
    rect(img, 0, 0, 31, 0, STONE_HI)
    rect(img, 0, 30, 31, 31, STONE_LO)
    # 风化坑
    for (x, y) in ((4, 6), (19, 8), (27, 18), (11, 27)):
        rect(img, x, y, x + 1, y, STONE_LO)
    return img


# ---------------------------------------------------------------- 掩体装饰
def _ground_shadow(img, w, h):
    """贴图底部一圈低透明度椭圆地影（与森林那套一致：装饰，不挡人）。"""
    ellipse(img, w // 2, h - max(3, h // 22), max(6, w // 4), max(2, h // 26), SHADOW)


def decor_obelisk():
    img = canvas(64, 96)
    _ground_shadow(img, 64, 96)
    # 底座（两级）
    frame(img, 12, 84, 51, 93, OUTLINE)
    rect(img, 13, 85, 50, 92, STONE)
    rect(img, 13, 85, 50, 86, STONE_HI)
    rect(img, 13, 91, 50, 92, STONE_LO)
    frame(img, 18, 78, 45, 84, OUTLINE)
    rect(img, 19, 79, 44, 83, STONE_HI)
    rect(img, 19, 82, 44, 83, STONE_LO)
    # 碑身：上窄下宽
    for i in range(58):
        y = 20 + i
        half = 8 + int(i / 58.0 * 8)
        rect(img, 32 - half, y, 32 + half - 1, y, STONE)
    frame(img, 24, 20, 39, 77, OUTLINE)
    rect(img, 25, 21, 38, 21, STONE_HI)
    rect(img, 25, 21, 26, 76, STONE_HI)
    rect(img, 37, 21, 38, 76, STONE_LO)
    # 金色符文（竖直三道）
    for y in range(30, 70, 12):
        rect(img, 31, y, 32, y + 5, GOLD)
        rect(img, 28, y + 2, 29, y + 3, GOLD)
        rect(img, 34, y + 2, 35, y + 3, GOLD)
    # 碑顶三角
    for i in range(8):
        rect(img, 32 - i, 12 + i, 32 + i - 1, 12 + i, STONE_HI if i < 3 else STONE)
    frame(img, 24, 11, 39, 20, OUTLINE)
    return img


def decor_ruin():
    img = canvas(96, 96)
    _ground_shadow(img, 96, 96)
    # 断墙（左低右高）
    cols = ((8, 60, 34), (34, 44, 52), (60, 68, 40))
    for (x0, top, w) in cols:
        frame(img, x0, top, x0 + w - 1, 90, OUTLINE)
        rect(img, x0 + 1, top + 1, x0 + w - 2, 89, STONE)
        rect(img, x0 + 1, top + 1, x0 + 2, 89, STONE_HI)
        rect(img, x0 + w - 3, top + 1, x0 + w - 2, 89, STONE_LO)
        # 砖缝
        for y in range(top + 6, 90, 9):
            rect(img, x0 + 1, y, x0 + w - 2, y, STONE_LO)
    # 倒下的柱头
    frame(img, 44, 78, 92, 92, OUTLINE)
    rect(img, 45, 79, 91, 91, STONE_HI)
    rect(img, 45, 88, 91, 91, STONE_LO)
    rect(img, 52, 82, 84, 84, GOLD)
    # 地砖残片
    for (x, y, w) in ((12, 92, 18), (58, 93, 14)):
        rect(img, x, y, x + w, y + 1, STONE)
    return img


def decor_bones():
    img = canvas(64, 64)
    _ground_shadow(img, 64, 64)
    # 土堆（头骨与肋骨埋在里面）
    ellipse(img, 32, 54, 26, 8, SAND_LO)
    ellipse(img, 32, 53, 22, 6, SAND_HI)
    # 露出的肋骨（左右各三根，贴着土堆）
    for i in range(3):
        y = 44 - i * 4
        half = 20 - i * 3
        for t in range(-half, half + 1):
            yy = y - int(3 * (1.0 - (t / float(half)) ** 2))
            rect(img, 32 + t, yy, 32 + t, yy, BONE if i % 2 == 0 else BONE_LO)
    # 头骨（正脸，压在土堆上）
    frame(img, 22, 18, 41, 41, OUTLINE)
    ellipse(img, 31, 26, 9, 8, BONE)
    frame(img, 22, 18, 41, 27, OUTLINE)
    rect(img, 23, 19, 40, 26, BONE)
    rect(img, 23, 27, 40, 40, BONE)
    rect(img, 23, 34, 40, 40, BONE_LO)
    # 眼窝 / 鼻 / 牙
    rect(img, 26, 21, 29, 25, OUTLINE)
    rect(img, 34, 21, 37, 25, OUTLINE)
    rect(img, 31, 29, 32, 31, OUTLINE)
    for x in (25, 28, 31, 34, 37):
        rect(img, x, 36, x, 38, OUTLINE)
    return img


def decor_cactus():
    img = canvas(64, 64)
    _ground_shadow(img, 64, 64)
    # 主干
    frame(img, 26, 12, 41, 56, OUTLINE)
    rect(img, 27, 13, 40, 55, CACTUS)
    rect(img, 28, 13, 30, 55, CACTUS_HI)
    rect(img, 38, 13, 40, 55, CACTUS_LO)
    # 左臂
    frame(img, 12, 26, 27, 40, OUTLINE)
    rect(img, 13, 27, 26, 39, CACTUS)
    rect(img, 13, 27, 15, 38, CACTUS_HI)
    frame(img, 12, 21, 22, 28, OUTLINE)
    rect(img, 13, 22, 21, 27, CACTUS_HI)
    rect(img, 13, 21, 20, 21, CACTUS)
    # 右臂
    frame(img, 40, 34, 54, 48, OUTLINE)
    rect(img, 41, 35, 53, 47, CACTUS)
    rect(img, 51, 36, 53, 47, CACTUS_LO)
    frame(img, 45, 31, 55, 36, OUTLINE)
    rect(img, 46, 32, 54, 35, CACTUS_HI)
    rect(img, 46, 31, 53, 31, CACTUS)
    # 刺
    for (x, y) in ((29, 20), (29, 30), (29, 42), (36, 24), (36, 36)):
        rect(img, x, y, x + 1, y, BONE_LO)
    return img


def decor_pots():
    img = canvas(48, 48)
    _ground_shadow(img, 48, 48)
    # 三个圆陶罐（后大前小，带罐口与腰带）
    for (cx, cy, rx, ry) in ((17, 33, 10, 11), (33, 35, 9, 10), (39, 27, 5, 6)):
        ellipse(img, cx, cy + 1, rx + 1, ry, OUTLINE)
        ellipse(img, cx, cy, rx, ry - 1, STONE)
        ellipse(img, cx - rx // 3, cy - ry // 3, max(2, rx // 3), max(2, ry // 3), STONE_HI)
        rect(img, cx - rx + 1, cy + ry // 4, cx + rx - 1, cy + ry // 4, SAND_DEEP)   # 腰带
        rect(img, cx - rx // 2, cy - ry + 1, cx + rx // 2, cy - ry + 2, SAND_DEEP)   # 罐口
    return img


def decor_skull():
    img = canvas(32, 48)
    _ground_shadow(img, 32, 48)
    # 颅骨主体（右侧）+ 长吻（左侧）
    ellipse(img, 19, 27, 11, 10, OUTLINE)
    ellipse(img, 19, 26, 10, 9, BONE)
    ellipse(img, 18, 30, 8, 6, BONE_LO)          # 下半阴影
    ellipse(img, 9, 30, 8, 6, OUTLINE)
    ellipse(img, 9, 29, 7, 5, BONE)
    # 眼窝 + 鼻孔
    rect(img, 20, 21, 24, 25, OUTLINE)
    rect(img, 20, 22, 21, 23, BONE_LO)
    rect(img, 5, 28, 7, 29, OUTLINE)
    # 上排獠牙（沿吻部下缘）
    for x in (5, 8, 11, 14):
        rect(img, x, 33, x, 36, BONE)
        rect(img, x, 36, x, 36, OUTLINE)
    # 弯角（从颅骨右上伸出）
    for i in range(9):
        rect(img, 26 + i // 2, 17 - i, 27 + i // 2, 17 - i, BONE_LO)
    # 阴影侧描边
    ellipse(img, 19, 27, 11, 10, (0, 0, 0, 0)) if False else None
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    save(desert_floor(), 'desert_floor.png')
    save(desert_wall(), 'desert_wall.png')
    save(decor_obelisk(), 'decor_obelisk.png')
    save(decor_ruin(), 'decor_ruin.png')
    save(decor_bones(), 'decor_bones.png')
    save(decor_cactus(), 'decor_cactus.png')
    save(decor_pots(), 'decor_pots.png')
    save(decor_skull(), 'decor_skull.png')


if __name__ == '__main__':
    main()
