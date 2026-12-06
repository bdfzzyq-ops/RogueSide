# -*- coding: utf-8 -*-
"""D-330 · 所有武器弹体的专属像素贴图（程序生成，幂等）。

用户 2026-10-25：「法球你单独画两种给木制法杖和宝石法杖，内脏发射器的子弹也是，
所有的武器弹体都改成独有的」。

约定（与 `Bullet.apply_projectile_texture()` / `Design/21 §B` 一致）：
  · 贴图**尖端朝 +X**（`Bullet.launch()` 会把 rotation 设为 direction.angle()）；
  · 画布中心 = 子弹中心（Sprite2D centered）；
  · 只用 `scripts/data/palette.gd` 里的颜色（⛔ 不自造新色）+ 1px 深色描边；
  · 像素画：最近邻、无抗锯齿（全部整数像素，PIL 默认无 AA）。

跑法（在工程根目录）：
  python .team/tools/gen_bullets.py
输出：assets/sprites/spr_bullet_<武器id>.png（14 张）+ .team/tools/_bullets_preview.png（8× 预览）
⚠ 新增 PNG 后必须跑一次 `Godot --headless --import`，否则导出会静默漏掉。
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites")
PREVIEW = os.path.join(ROOT, ".team", "tools", "_bullets_preview.png")

# 《美术规范》/palette.gd 里的颜色（⛔ 不新增颜色）
OUTLINE = (11, 14, 23, 255)          # #0B0E17
WHITE = (255, 255, 255, 255)
BULLET_MAIN = (255, 224, 102, 255)   # #FFE066
BULLET_ALT = (255, 140, 90, 255)     # #FF8C5A
HIT_GOLD = (255, 176, 58, 255)       # #FFB03A
HIT_ORANGE = (255, 107, 44, 255)     # #FF6B2C
PLAYER_DARK = (26, 78, 134, 255)     # #1A4E86
PLAYER_MID = (89, 184, 255, 255)     # #59B8FF
PLAYER_LIGHT = (155, 220, 255, 255)  # #9BDCFF
PORTAL_DARK = (43, 26, 94, 255)      # #2B1A5E
PORTAL_MID = (91, 55, 192, 255)      # #5B37C0
PORTAL_LIGHT = (154, 123, 255, 255)  # #9A7BFF
ENEMY_DARK = (110, 26, 40, 255)      # #6E1A28
ENEMY_MID = (230, 89, 107, 255)      # #E6596B
ENEMY_LIGHT = (255, 138, 152, 255)   # #FF8A98
GOBLIN_Y_HI = (163, 200, 64, 255)    # #A3C840
GOBLIN_Y_MID = (120, 163, 48, 255)   # #78A330
GOBLIN_D_MID = (41, 88, 45, 255)     # #29582D
STEEL_DARK = (52, 64, 86, 255)       # #344056
STEEL_MID = (110, 126, 156, 255)     # #6E7E9C
STEEL_LIGHT = (177, 192, 215, 255)   # #B1C0D7
STEEL_HI = (222, 229, 239, 255)      # #DEE5EF
SKIN_DARK = (140, 74, 60, 255)       # #8C4A3C
SKIN_MID = (201, 123, 98, 255)       # #C97B62
SKIN_LIGHT = (240, 180, 154, 255)    # #F0B49A
BONE = (242, 234, 210, 255)          # spr_bandage 的亮色


def canvas(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def rect(d, x0, y0, x1, y1, c):
    if x1 < x0 or y1 < y0:
        return
    d.rectangle([x0, y0, x1, y1], fill=c)


def poly(d, pts, c):
    d.polygon(pts, fill=c)


def ring(d, cx, cy, r_out, r_in, c):
    d.ellipse([cx - r_out, cy - r_out, cx + r_out, cy + r_out], fill=c)
    d.ellipse([cx - r_in, cy - r_in, cx + r_in, cy + r_in], fill=(0, 0, 0, 0))


def ball(im, cx, cy, r, dark, mid, light, hi=WHITE):
    """带 1px 描边的球：dark 描边 → mid 体 → light 高光 → hi 一点。"""
    d = ImageDraw.Draw(im)
    d.ellipse([cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1], fill=dark)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=mid)
    rect(d, cx - 1, cy - 2, cx, cy - 1, light)
    rect(d, cx + 1, cy + 1, cx + 1, cy + 1, hi)


def capsule(im, x0, y0, x1, y1, dark, mid, light):
    d = ImageDraw.Draw(im)
    d.ellipse([x0 - 1, y0 - 1, x1 + 1, y1 + 1], fill=dark)
    d.ellipse([x0, y0, x1, y1], fill=mid)
    rect(d, x0 + 1, y0 + 1, min(x1 - 1, x0 + 5), y0 + 1, light)


def save(name, im):
    path = os.path.join(OUT, name + ".png")
    im.save(path, "PNG")
    print("wrote", os.path.relpath(path, ROOT).replace("\\", "/"), im.size)


# ---------------------------------------------------------------- 1. 手枪（黄铜弹）
im = canvas(12, 12)
capsule(im, 2, 4, 9, 7, OUTLINE, BULLET_MAIN, WHITE)
d = ImageDraw.Draw(im)
rect(d, 0, 5, 1, 6, BULLET_ALT)          # 橙色尾焰（指向 +X 时在后方）
save("spr_bullet_pistol", im)

# ---------------------------------------------------------------- 2. 冲锋枪（细黄曳光弹）
im = canvas(12, 12)
capsule(im, 4, 4, 10, 7, OUTLINE, BULLET_MAIN, WHITE)
d = ImageDraw.Draw(im)
rect(d, 2, 5, 3, 6, BULLET_ALT)
save("spr_bullet_smg", im)

# ---------------------------------------------------------------- 3. 霰弹枪（橙色胖弹丸）
im = canvas(12, 12)
d = ImageDraw.Draw(im)
d.ellipse([1, 2, 10, 9], fill=OUTLINE)
d.ellipse([2, 3, 9, 8], fill=BULLET_ALT)
d.ellipse([4, 4, 7, 7], fill=HIT_ORANGE)
rect(d, 5, 4, 6, 4, WHITE)
save("spr_bullet_shotgun", im)

# ---------------------------------------------------------------- 4. 步枪（钢蓝尖弹）
im = canvas(12, 12)
d = ImageDraw.Draw(im)
poly(d, [(0, 4), (8, 2), (11, 6), (8, 10), (0, 8)], OUTLINE)
poly(d, [(1, 5), (8, 4), (9, 6), (8, 8), (1, 7)], STEEL_MID)
rect(d, 2, 5, 7, 5, STEEL_LIGHT)
rect(d, 9, 6, 10, 6, STEEL_HI)
save("spr_bullet_rifle", im)

# ---------------------------------------------------------------- 5. 狙击枪（白热长针）
im = canvas(12, 12)
d = ImageDraw.Draw(im)
poly(d, [(0, 5), (9, 4), (11, 6), (9, 8), (0, 7)], OUTLINE)
poly(d, [(1, 6), (9, 5), (9, 7), (1, 6)], STEEL_HI)
rect(d, 2, 6, 8, 6, WHITE)
rect(d, 0, 5, 0, 6, PLAYER_LIGHT)        # 曳光
save("spr_bullet_sniper", im)

# ---------------------------------------------------------------- 6. 激光枪（红粉菱形光束）
im = canvas(12, 12)
d = ImageDraw.Draw(im)
poly(d, [(6, 0), (11, 6), (6, 11), (1, 6)], OUTLINE)
poly(d, [(6, 2), (9, 6), (6, 9), (3, 6)], ENEMY_MID)
rect(d, 6, 5, 6, 6, WHITE)
rect(d, 4, 6, 5, 6, ENEMY_LIGHT)
save("spr_bullet_laser", im)

# ---------------------------------------------------------------- 7. 奥术发射器（紫环法球）
im = canvas(12, 12)
d = ImageDraw.Draw(im)
d.ellipse([1, 1, 10, 10], fill=OUTLINE)
d.ellipse([2, 2, 9, 9], fill=PORTAL_MID)
d.ellipse([3, 3, 8, 8], fill=PORTAL_DARK)
d.ellipse([4, 4, 7, 7], fill=PORTAL_LIGHT)
rect(d, 5, 5, 6, 5, WHITE)
save("spr_bullet_arcane_launcher", im)

# ---------------------------------------------------------------- 8. 奥术手套（金环法球）
im = canvas(12, 12)
d = ImageDraw.Draw(im)
d.ellipse([1, 1, 10, 10], fill=OUTLINE)
d.ellipse([2, 2, 9, 9], fill=HIT_GOLD)
d.ellipse([3, 3, 8, 8], fill=HIT_ORANGE)
d.ellipse([4, 4, 7, 7], fill=BULLET_MAIN)
rect(d, 5, 5, 6, 5, WHITE)
save("spr_bullet_arcane_gauntlet", im)

# ---------------------------------------------------------------- 9. 法杖（蓝白彗星法球）
im = canvas(12, 12)
d = ImageDraw.Draw(im)
poly(d, [(0, 5), (3, 4), (3, 7), (0, 8)], OUTLINE)
poly(d, [(0, 6), (3, 5), (3, 6), (0, 7)], PLAYER_MID)
d.ellipse([3, 1, 10, 9], fill=OUTLINE)
d.ellipse([4, 2, 9, 8], fill=PLAYER_MID)
d.ellipse([5, 3, 8, 7], fill=PLAYER_LIGHT)
rect(d, 6, 4, 6, 5, WHITE)
save("spr_bullet_staff", im)

# ---------------------------------------------------------------- 10. 木制法杖（木环 + 绿芯法球）
im = canvas(12, 12)
d = ImageDraw.Draw(im)
d.ellipse([1, 1, 10, 10], fill=OUTLINE)
d.ellipse([2, 2, 9, 9], fill=SKIN_DARK)       # 木环
d.ellipse([4, 4, 7, 7], fill=(0, 0, 0, 0))    # 环孔
d.ellipse([2, 2, 9, 9], outline=SKIN_MID)
d.ellipse([5, 5, 6, 6], fill=GOBLIN_Y_MID)    # 绿芯
rect(d, 5, 5, 5, 5, GOBLIN_Y_HI)
rect(d, 3, 3, 3, 3, SKIN_LIGHT)               # 木纹高光
save("spr_bullet_wooden_staff", im)

# ---------------------------------------------------------------- 11. 宝石法杖（紫色棱面宝石）
im = canvas(12, 12)
d = ImageDraw.Draw(im)
poly(d, [(6, 0), (11, 6), (6, 11), (1, 6)], OUTLINE)
poly(d, [(6, 2), (9, 6), (6, 9), (3, 6)], PORTAL_MID)
poly(d, [(6, 3), (8, 6), (6, 8), (4, 6)], PORTAL_LIGHT)
rect(d, 6, 4, 6, 6, WHITE)
rect(d, 4, 5, 4, 5, ENEMY_LIGHT)               # 一点粉紫折光
save("spr_bullet_gem_staff", im)

# ---------------------------------------------------------------- 12. 内脏发射器（肉块 + 骨刺）
im = canvas(12, 12)
d = ImageDraw.Draw(im)
poly(d, [(1, 4), (5, 1), (9, 2), (11, 5), (10, 9), (6, 11), (2, 9), (0, 7)], OUTLINE)
poly(d, [(2, 5), (5, 2), (8, 3), (10, 5), (9, 8), (6, 10), (3, 8), (1, 7)], ENEMY_MID)
poly(d, [(3, 6), (5, 4), (7, 5), (6, 7), (4, 8)], ENEMY_LIGHT)
rect(d, 6, 5, 7, 6, BONE)                      # 骨/筋膜
rect(d, 9, 4, 10, 5, BONE)                     # 骨刺
save("spr_bullet_viscera_launcher", im)


# ------------------------------------------------------- 13/14. 箭（16×8，弓 / 哥布林弓）
def arrow(name, shaft, shaft_hi, fletch, fletch_hi, tip, tip_hi):
    im = canvas(16, 8)
    d = ImageDraw.Draw(im)
    # 箭杆（带描边）
    rect(d, 2, 2, 13, 5, OUTLINE)
    rect(d, 3, 3, 12, 4, shaft)
    rect(d, 4, 3, 11, 3, shaft_hi)
    # 箭头（白热尖，+X）
    poly(d, [(12, 1), (15, 3), (15, 4), (12, 6)], OUTLINE)
    poly(d, [(12, 2), (14, 3), (14, 4), (12, 5)], tip)
    rect(d, 13, 3, 13, 3, tip_hi)
    # 尾羽
    rect(d, 0, 1, 2, 6, OUTLINE)
    rect(d, 1, 2, 2, 5, fletch)
    rect(d, 1, 3, 1, 4, fletch_hi)
    save(name, im)


arrow("spr_bullet_bow", STEEL_MID, STEEL_LIGHT, PLAYER_MID, PLAYER_LIGHT, STEEL_HI, WHITE)
arrow("spr_bullet_goblin_bow", SKIN_DARK, SKIN_MID, GOBLIN_Y_MID, GOBLIN_Y_HI, GOBLIN_Y_HI, WHITE)

# ---------------------------------------------------------------- 预览拼图（8×）
names = ["pistol", "smg", "shotgun", "rifle", "sniper", "laser",
         "arcane_launcher", "arcane_gauntlet", "staff", "wooden_staff", "gem_staff",
         "viscera_launcher", "bow", "goblin_bow"]
S = 8
cell_w = 16 * S
cell_h = 12 * S
cols = 4
rows = (len(names) + cols - 1) // cols
sheet = Image.new("RGBA", (cols * (cell_w + 8) + 8, rows * (cell_h + 8) + 8), (15, 18, 26, 255))
for i, n in enumerate(names):
    im = Image.open(os.path.join(OUT, "spr_bullet_" + n + ".png")).convert("RGBA")
    big = im.resize((im.width * S, im.height * S), Image.NEAREST)
    x = 8 + (i % cols) * (cell_w + 8)
    y = 8 + (i // cols) * (cell_h + 8)
    sheet.alpha_composite(big, (x, y))
sheet.save(PREVIEW)
print("preview", os.path.relpath(PREVIEW, ROOT).replace("\\", "/"), sheet.size)
print("order:", ", ".join(names))
