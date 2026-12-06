#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
AI 素材**后处理**：把 `AI-raw/` 的原始图变成可进 `assets/` 的规范图。
================================================================
依据 `DECISIONS.md` `D-67`（AI 直出判据，已按 PixelLab 实测修订）：
  * PixelLab **已过**「硬边 / 用色命中 / 精确尺寸」三项 ⇒ 本工具**不做**阈值化与量化；
  * **唯一必做的是"锚点与尺寸归一"** —— 这是 `D-67` 第 4 条（AI 无注册点概念）。

**为什么还需要尺寸归一**（2026-10-09 实测）：AI **会填满你给它的画布**（稳定占画布高 88~94%），
而《美术规范 §三》管的是**角色视觉高度**（玩家 36px / 近战 33 / 远程 26），不是画布尺寸。
  ⇒ 直接用 48×48 让它画 ⇒ 角色会被画成 ~40px（超 36）；
  ⇒ 用 96×96 让它画   ⇒ 角色 84px（超 2.3 倍）。
所以链路是：**大画布生成（细节足） → 缩放到目标视觉高度 → 锚点对齐 → 裁到画布**。

关键纪律
--------
* **绝不写 `assets/`**（默认输出到 `AI-post/`）。
* **缩放倍数必须显式打印**：非整数倍会让像素格不对齐（最好落在 ×0.5 / ×⅓ 附近）。
* **只用 `NEAREST`**（§二 硬边）：任何双线性/双三次都会造出 `0<alpha<255` 的软边。
* 缩放后**重新量一次**角色高度并断言是否命中目标（±容差）。

用法
----
  # 1) 缩放 + 裁到画布（按"角色实占高度"归一）
  py tools/postprocess_pixelart.py bake --in AI-raw/cat_144_raw__image.png \
      --out cat_144_to48 --height 36 --canvas 48x48

  # 2) 只量不改
  py tools/postprocess_pixelart.py measure --in AI-raw/cat_144_raw__image.png
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
AI_RAW = ROOT / "AI-raw"
AI_POST = ROOT / "AI-post"
PALETTE_GD = ROOT / "scripts" / "data" / "palette.gd"


def measure(im: Image.Image) -> dict:
    bbox = im.getbbox()
    if not bbox:
        return {"w": 0, "h": 0, "bbox": None, "canvas": (im.width, im.height)}
    return {
        "w": bbox[2] - bbox[0],
        "h": bbox[3] - bbox[1],
        "bbox": bbox,
        "canvas": (im.width, im.height),
    }


def count_soft(im: Image.Image) -> int:
    """半透明像素数（§二 要 0）。"""
    a = im.getchannel("A")
    hist = a.histogram()
    return sum(hist[1:255])


def parse_canvas(s: str) -> tuple[int, int]:
    w, h = s.lower().split("x")
    return int(w), int(h)


# --------------------------------------------------------------------------- 色板吸附
def read_palette() -> list[tuple[int, int, int]]:
    """`palette.gd` 的颜色（**按颜色去重**）。

    ⚠【`D-130` 收口】**唯一实现已移到 `tools/palette_io.py`**（口径：**行尾 hex 注释为权威值**）。
    这里保留**同名薄封装** ⇒ 既有 12 个 `from postprocess_pixelart import read_palette` 的调用点**零改动**，
    但它们从此与 `verify_assets.py` / `ai_assets.py` / `face_tint.py` 读的是**同一份**真相
    （此前 `verify_assets.py` 自己 `round(v×255)` 读**字面值** ⇒ 把素材里 11881 px 的 `#F9E5DB` 误报成"越界"）。
    ⛔ 不要在别处再写第二份解析；要用就从 `palette_io` 取。
    """
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    from palette_io import read_palette as _read_palette_io      # noqa: E402  （同目录 ⇒ 运行期导入最稳）
    return _read_palette_io()


def _srgb_to_linear(c: float) -> float:
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def rgb_to_lab(rgb: tuple[int, int, int]) -> tuple[float, float, float]:
    """sRGB → CIELAB(D65)。**为什么必须转 Lab**（2026-10-09 踩坑）：

    在 **sRGB 空间**直接用欧氏距离取最近色是**感知上错的** —— 实测把角色脸上的
    `#EAF6FF`（浅蓝白高光）与 `#EE9383`（暖肤色）分别吸附成了
    `PLAYER_HILIGHT`（浅蓝）与 `ENEMY_MID`（粉红），**脸变成蓝灰色**。
    Lab 距离 ≈ 人眼感知差 ⇒ 暖色不会再被吸到冷色上。
    """
    r, g, b = (_srgb_to_linear(v) for v in rgb)
    x = r * 0.4124 + g * 0.3576 + b * 0.1805
    y = r * 0.2126 + g * 0.7152 + b * 0.0722
    z = r * 0.0193 + g * 0.1192 + b * 0.9505
    xn, yn, zn = 0.95047, 1.0, 1.08883

    def f(t: float) -> float:
        return t ** (1.0 / 3.0) if t > 0.008856 else (7.787 * t + 16.0 / 116.0)

    fx, fy, fz = f(x / xn), f(y / yn), f(z / zn)
    return (116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


def snap_to_palette(im, pal: list[tuple[int, int, int]]):
    """把每个不透明像素吸附到调色板里**感知上最近**的色（CIELAB 距离）。

    ⚠ 四条纪律：
      1. **只在 Lab 空间取最近，alpha 原样保留**（避免造出半透明软边，违反 §二）；
      2. 完全透明像素不动（否则会把透明区染上颜色）；
      3. 只做"映射"，**不引入任何新颜色** —— 结果必然 ⊆ 色表；
      4. **不用 sRGB 欧氏距离**（会把暖色吸到冷色上，见 `rgb_to_lab` 的踩坑注）。
    """
    pal_lab = [(c, rgb_to_lab(c)) for c in pal]
    px = im.load()
    cache: dict[tuple[int, int, int], tuple[int, int, int]] = {}
    changed = 0
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            k = (r, g, b)
            c = cache.get(k)
            if c is None:
                lab = rgb_to_lab(k)
                best, bd = pal_lab[0][0], 1e18
                for (pc, pl) in pal_lab:
                    d = (lab[0] - pl[0]) ** 2 + (lab[1] - pl[1]) ** 2 + (lab[2] - pl[2]) ** 2
                    if d < bd:
                        bd, best = d, pc
                cache[k] = best
                c = best
            if c != k:
                changed += 1
                px[x, y] = (c[0], c[1], c[2], a)
    return changed


# --------------------------------------------------------------------------- 肤色语义映射
# 【为什么需要"规则式"映射而不是纯最近邻】（2026-10-09 实测）
#   PixelLab 画的二次元脸是 **高亮、低饱和的粉调**（实测主色 `#EAF6FF` / `#FFFFFF` /
#   `#FD9A5A` / `#E5686B`），而 `art` 的三阶肉色（`#8C4A3C`/`#C97B62`/`#F0B49A`）**偏暗偏饱和**
#   ⇒ 在 Lab 空间里，**"亮而低饱和"的肤色像素离 `PLAYER_HILIGHT`(浅蓝)/`HIT_WHITE`(白)
#   比离任何肉色都近** ⇒ 最近邻必然把**脸吸成蓝灰/纯白**（用户实测报出的正是这个问题）。
#   纯最近邻在此处是"几何上对、语义上错"。
#
# 规则（**显式、可审计、只用色表里已有的色，不引入新颜色**）：
#   **亮 + 低饱和 + 偏暖/中性**的像素 = 皮肤高光 ⇒ 映射到该角色族的"面部高光/中调"；
#   其余像素仍走 Lab 最近邻。
FACE_MAP = {
    (0xEA, 0xF6, 0xFF): "FACE_HI",      # 浅蓝白（AI 的脸部受光）→ 面色最亮
    (0xFF, 0xFF, 0xFF): "FACE_HI",      # 纯白（最亮）→ 面色最亮
    (0xFD, 0x9A, 0x5A): "FACE_MID",     # AI 自带的橙肤 → 面色中调
    (0xEE, 0x93, 0x83): "FACE_MID",
    (0xF2, 0x81, 0x75): "FACE_MID",
    (0xE5, 0x68, 0x6B): "FACE_SHADOW",  # 粉影 → 面色暗部（**不是** ENEMY_MID）
    (0xEB, 0xAE, 0x8E): "FACE_SHADOW",
}


def face_rect(im, head_frac: float = 0.44, bbox=None) -> tuple[int, int, int, int]:
    """**脸部区域**（相对**角色包围盒**的百分比）—— 这是"按区域改色"的关键。

    【为什么必须限定区域】（2026-10-09 用户实测报错）
      `#EAF6FF` / `#FFFFFF` 这些色**在头发高光、脸部受光、颈部阴影上都出现**。
      先前按"颜色"全图替换 ⇒ **把头发高光与颈部阴影一起改成了肉色**（用户圈出）
      ⇒ 必须**只在脸部 bbox 内**做肤色映射。
    【为什么要能传 `bbox`】图集是多帧横排（如 `512×64` = 8×64）。若对整张图集求包围盒，
      算出的"脸区"会是一条横带（实测 `(85,18)-(425,32)`，毫无意义）。
      ⇒ **必须逐帧求包围盒**（`bbox` 参数），或在调用方对单帧处理。
    """
    if bbox is None:
        bbox = im.getbbox()
    if not bbox:
        return (0, 0, 0, 0)
    x0, y0, x1, y1 = bbox
    h = y1 - y0
    w = x1 - x0
    # 脸：纵向 = 头部的中下段（避开头顶头发）；横向 = 中间 70%（避开两侧双马尾）
    fy0 = int(y0 + h * head_frac * 0.42)
    fy1 = int(y0 + h * head_frac)
    fx0 = int(x0 + w * 0.15)
    fx1 = int(x1 - w * 0.15)
    return (fx0, fy0, fx1, fy1)


def snap_faces_in_sheet(im, pal, named, frame_size: int, head_frac: float = 0.44):
    """对**横向帧表**逐帧做限定区域的肤色映射（其余像素走 Lab 最近邻）。

    ⚠ 逐帧求 bbox + 逐帧限定脸区 —— 这是"不误伤头发/颈部"的**唯一**正确做法。
    返回：改动像素数、每帧的脸区（供审查）。
    """
    n = max(1, im.width // frame_size)
    total = 0
    rects = []
    for i in range(n):
        box = (i * frame_size, 0, (i + 1) * frame_size, im.height)
        sub = im.crop(box)
        bbox = sub.getbbox()
        if not bbox:
            continue
        # 用子图自己的坐标系算脸区，再换算回整图
        fr = face_rect(sub, head_frac, bbox)
        rects.append((i, fr))
        total += snap_with_face_map(im, pal, named, restrict_face=True,
                                    face_rect_override=(fr[0] + box[0], fr[1], fr[2] + box[0], fr[3]))
    return total, rects


def snap_with_face_map(im, pal: list[tuple[int, int, int]], named: dict[str, tuple[int, int, int]],
                       restrict_face: bool = True, face_rect_override=None):
    """先做**限定在脸部 bbox 内**的语义映射（肤色族），其余像素走 Lab 最近邻。

    ⚠ `restrict_face=True`（默认）是**用户实测要求的**：不限定区域会误伤
    头发高光与颈部阴影（它们的 hex 与脸部浅色相同）。
    """
    rules = {rgb: named[sym] for rgb, sym in FACE_MAP.items() if sym in named}
    fr = face_rect_override if face_rect_override is not None else (face_rect(im) if restrict_face else None)
    pal_lab = [(c, rgb_to_lab(c)) for c in pal]
    px = im.load()
    cache: dict[tuple[int, int, int], tuple[int, int, int]] = {}
    changed = 0
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            k = (r, g, b)
            in_face = fr is None or (fr[0] <= x < fr[2] and fr[1] <= y < fr[3])
            c = rules.get(k) if in_face else None
            if c is None:
                c = cache.get(k)
                if c is None:
                    lab = rgb_to_lab(k)
                    best, bd = pal_lab[0][0], 1e18
                    for (pc, pl) in pal_lab:
                        d = (lab[0] - pl[0]) ** 2 + (lab[1] - pl[1]) ** 2 + (lab[2] - pl[2]) ** 2
                        if d < bd:
                            bd, best = d, pc
                    cache[k] = best
                    c = best
            if c != k:
                changed += 1
                px[x, y] = (c[0], c[1], c[2], a)
    return changed


def count_outside(im, palset: set) -> int:
    return len({"#%02X%02X%02X" % c[:3] for c in im.getdata() if c[3] > 0} - palset)


def cmd_snap(a):
    src = Path(a.inp)
    im = Image.open(src).convert("RGBA")
    pal = read_palette()
    before = count_outside(im, {"#%02X%02X%02X" % c for c in pal})
    changed = snap_to_palette(im, pal)
    after = count_outside(im, {"#%02X%02X%02X" % c for c in pal})
    AI_POST.mkdir(exist_ok=True)
    out = AI_POST / f"{a.out}.png"
    im.save(out)
    print(f"色板吸附: 色表 {len(pal)} 色 | 改动像素 {changed} | 越界色 {before} → **{after}** | 半透明 {count_soft(im)}")
    print(f"输出: {out.relative_to(ROOT)}")
    if after != 0:
        print("⚠ 仍有越界色，请检查 palette.gd 解析")


def cmd_measure(a):
    p = Path(a.inp)
    im = Image.open(p).convert("RGBA")
    m = measure(im)
    print(f"{p.name}: 画布 {m['canvas'][0]}x{m['canvas'][1]} | 角色实占 {m['w']}x{m['h']} | bbox {m['bbox']} | 半透明 {count_soft(im)}")


def cmd_bake(a):
    src = Path(a.inp)
    im = Image.open(src).convert("RGBA")
    m0 = measure(im)
    if m0["h"] == 0:
        die("输入图全透明，没东西可裁")

    target_h = a.height
    factor = target_h / m0["h"]
    new_w = max(1, round(im.width * factor))
    new_h = max(1, round(im.height * factor))
    print(f"缩放进位: 角色实占高 {m0['h']}px → 目标 {target_h}px  ⇒ 倍数 {factor:.4f}")
    print(f"          画布 {im.width}x{im.height} → {new_w}x{new_h}" + ("" if abs(factor - round(factor)) < 1e-6 or abs(1/factor - round(1/factor)) < 1e-6 else "  ⚠ 非整数倍（像素格可能不对齐）"))

    scaled = im.resize((new_w, new_h), Image.NEAREST)  # ⚠ 只许 NEAREST
    mb = measure(scaled)
    print(f"缩放后: 角色实占 {mb['w']}x{mb['h']}  半透明 {count_soft(scaled)}")

    cw, ch = parse_canvas(a.canvas) if a.canvas else (new_w, new_h)
    if mb["w"] > cw or mb["h"] > ch:
        print(f"⚠ 角色 {mb['w']}x{mb['h']} 大于画布 {cw}x{ch} ⇒ 会裁到角色；已把画布放大到能容纳")
        cw, ch = max(cw, mb["w"]), max(ch, mb["h"])

    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    bbox = mb["bbox"]
    # 锚点：水平居中；垂直按 --align（bottom = 角色脚底对齐画布底边）
    off_x = (cw - (bbox[2] - bbox[0])) // 2 - bbox[0]
    if a.align == "bottom":
        off_y = ch - bbox[3]
    elif a.align == "top":
        off_y = -bbox[1]
    else:  # center
        off_y = (ch - (bbox[3] - bbox[1])) // 2 - bbox[1]
    canvas.alpha_composite(scaled, (off_x, off_y))

    m2 = measure(canvas)
    AI_POST.mkdir(exist_ok=True)
    out = AI_POST / f"{a.out}.png"
    canvas.save(out)
    print(f"输出: {out.relative_to(ROOT)}  画布 {canvas.width}x{canvas.height}  角色实占 {m2['w']}x{m2['h']}  半透明 {count_soft(canvas)}  对齐={a.align}")
    if abs(m2["h"] - target_h) > a.tol:
        print(f"⚠ 角色高 {m2['h']} 与目标 {target_h} 相差 > {a.tol}（缩放取整所致）")


def die(msg, code=1):
    print("❌ " + msg, file=sys.stderr)
    sys.exit(code)


def main():
    ap = argparse.ArgumentParser(description="AI 素材后处理（只写 AI-post/，绝不写 assets/）")
    sub = ap.add_subparsers(dest="cmd", required=True)

    m = sub.add_parser("measure"); m.add_argument("--in", dest="inp", required=True); m.set_defaults(fn=cmd_measure)

    s = sub.add_parser("snap", help="把颜色吸附到 palette.gd（越界色 → 0）")
    s.add_argument("--in", dest="inp", required=True)
    s.add_argument("--out", required=True)
    s.set_defaults(fn=cmd_snap)

    b = sub.add_parser("bake")
    b.add_argument("--in", dest="inp", required=True)
    b.add_argument("--out", required=True)
    b.add_argument("--height", type=int, required=True, help="目标角色视觉高度（玩家 36 / 近战 33 / 远程 26）")
    b.add_argument("--canvas", default="", help="输出画布，如 48x48；留空则按缩放后画布")
    b.add_argument("--align", choices=["bottom", "center", "top"], default="bottom")
    b.add_argument("--tol", type=int, default=2)
    b.set_defaults(fn=cmd_bake)

    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
