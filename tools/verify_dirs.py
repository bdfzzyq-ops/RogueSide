#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
**多方向素材语义校验器** —— 判"方向是不是真的不同"，而不是只看哈希。
================================================================
【为什么必须要有它】（2026-10-09 最贵的一次教训，见 `DECISIONS.md` `D-78`）
  某次"多方向"批次 56 张全部产出，**哈希 56 个各不相同**，但**8 个方向的朝向完全一样**
  （全是朝前）—— 差点被当成交付。**根因**：`/characters/animations` 同时给
  `custom_start_frame` 与 `directions` 时，**服务端忽略方向**，8 个方向只换了帧序号。
  ⇒ **判据必须用"语义量"，不能用"哈希是否相同"**：
     * `bbox 宽`—— 侧面应明显窄于正面/背面；
     * `眼/面色像素数`—— **背面应接近 0**（看不到脸）；
     * `眼睛质心 x`—— 决定了角色朝左还是朝右。
  三者若在 8 个方向上**几乎相同** ⇒ **报 SUSPECT**（大概率方向没生效）。

用法：
  py tools/verify_dirs.py --root assets/animframes        # 校验 animframes/<动作>/<方向>.png
  py tools/verify_dirs.py --root assets/animframes --action run
  py tools/verify_dirs.py --glob "AI-raw/rot_idle_f0-last_response-quantized_images*.png"
退出码：0 = 全部通过；3 = 有 SUSPECT（可接 CI）。
"""
from __future__ import annotations

import argparse
import glob as globmod
import re
import statistics
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
DIRS = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
# `rotate_character` 的返回序（实测）：文件名里只有序号时要按它映射
IDX_TO_DIR = {0: "south", 1: "west", 2: "east", 3: "north",
              4: "south-east", 5: "north-east", 6: "north-west", 7: "south-west"}
# ⚠ **只用"脸/眼"特有的色**，不能含金发（`#FDAD5A` 等）与描边（`#4A5474`）——
#   实测教训：早期把金发与描边也算进"面色集合"，导致**背身帧仍被算出大量"脸像素"**
#   （背面的金发与裙子被误计）⇒ 判据 `背面 ≈ 0` 立不住、**把良好批次误报成 SUSPECT**。
FACE_COLORS = {
    (0xF9, 0xE5, 0xDB), (0xF5, 0xCC, 0xB5), (0xE9, 0xB1, 0x98), (0xF2, 0xC4, 0xAC),
    (0xF2, 0x91, 0x75), (0xEE, 0x93, 0x83), (0xFD, 0x9A, 0x5A),
    (0x9B, 0xDC, 0xFF), (0xEA, 0xF6, 0xFF),
}
# 判定用的"中心面部区"：角色正面时眼/嘴在此带内。**背身帧该带内脸像素会骤降**。
FACE_BAND_Y = (0.22, 0.42)      # 相对"角色实占高"的比例（眼睛附近）
FACE_BAND_X = (0.28, 0.72)      # 相对"角色实占宽"


def metrics(im: Image.Image) -> tuple[int, int, float]:
    """返回（第 1 帧 bbox 宽，**中心面部带**内的脸/眼像素数，眼睛质心 x）。

    ⚠ 关键：脸像素**只在"中心面部带"内统计** —— 否则背面的金发/裙子会被误计成脸。
    """
    px = im.load()
    w, h = im.size
    xs = [x for x in range(w) for y in range(h) if px[x, y][3] > 0]
    ys = [y for x in range(w) for y in range(h) if px[x, y][3] > 0]
    if not xs:
        return (0, 0, 0.0)
    bbox_w = max(xs) - min(xs) + 1
    y0, y1 = min(ys), max(ys)
    x0, x1 = min(xs), max(xs)
    bh, bw = y1 - y0 + 1, x1 - x0 + 1
    by0 = y0 + int(bh * FACE_BAND_Y[0])
    by1 = y0 + int(bh * FACE_BAND_Y[1])
    bx0 = x0 + int(bw * FACE_BAND_X[0])
    bx1 = x0 + int(bw * FACE_BAND_X[1])
    pts = [(x, y) for x in range(bx0, bx1) for y in range(by0, by1)
           if px[x, y][3] > 0 and px[x, y][:3] in FACE_COLORS]
    if not pts:
        return (bbox_w, 0, 0.0)
    return (bbox_w, len(pts), sum(p[0] for p in pts) / len(pts))


def report(name: str, items: list[tuple[str, Path]]) -> bool:
    print(f"\n=== {name} ===")
    print(f"{'方向':<12} {'bbox宽':>7} {'面色/眼':>8} {'眼质心x':>8}")
    rows = []
    for d, p in items:
        im = Image.open(p).convert("RGBA")
        if im.width > 64:      # 横向帧表 ⇒ 取第 1 帧
            im = im.crop((0, 0, 64, im.height))
        bw, fc, cx = metrics(im)
        rows.append((d, bw, fc, cx))
        print(f"{d:<12} {bw:>7} {fc:>8} {cx:>8.1f}")
    if len(rows) < 3:
        print("  ⚠ 方向数不足 3，无法判定")
        return True

    widths = [r[1] for r in rows]
    faces = [r[2] for r in rows]
    suspect = False
    # ---------------------------------------------------------------------------
    # ⚠⚠ **已废弃"宽度梯度"判据**（2026-10-09 实测证伪）
    #   原以为"侧身剪影应变窄"，但本作角色的**双马尾向两侧伸** ⇒ 侧身**几乎不变窄**。
    #   实测三批的 `宽 min/max`：真坏的 `melee` = 1.000；真好的 `run` = 0.800、`fire` = 0.868。
    #   **好与坏只差 0.13，任何阈值都切不开** —— 保留它只会误杀正确批次。
    #   ⇒ 改用两条**已被实测证明有数量级差异**的判据（见下）。
    # ---------------------------------------------------------------------------
    # 判据 A：**8 个方向必须完全一致才算"方向没生效"**（最直接的信号）。
    identical = len(set(widths)) == 1 and len(set(faces)) == 1
    if identical:
        print(f"  ❌ SUSPECT：8 个方向的【宽度与脸像素数完全相同】（宽 {widths[0]}，脸 {faces[0]}）"
              f" —— 方向几乎肯定没生效")
        suspect = True
    # 判据 B：**必须存在"看不到脸"的方向**（背身）。
    #   实测：真好批次 面色/眼 南 56~83 → 北 3~24（差一个数量级）；真坏批次 8 方向全 66。
    if min(faces) > statistics.mean(faces) * 0.6:
        print(f"  ❌ SUSPECT：没有任何一个方向看不到脸（面色/眼最少 {min(faces)}，均值 {statistics.mean(faces):.0f}）"
              f" —— 没有背身帧，方向可能没生效")
        suspect = True
    # 判据 C：眼睛质心应有左右差异。
    #   ⚠ 阈值**自适应角色宽度**：`dash` 姿势前倾、眼睛位移被压缩（实测跨度仅 3.2px）⇒
    #     固定 4px 会误报。实坏批次跨度为 **0.0**，真好批次 3.2~12.8 ⇒ 分离清楚。
    cxs = [r[3] for r in rows if r[2] > 0]
    need = max(2.0, statistics.median(widths) * 0.05)
    if len(cxs) >= 2:
        spread = max(cxs) - min(cxs)
        print(f"  眼质心跨度 = {spread:.1f}px（阈值 {need:.1f}px = 中位宽 {statistics.median(widths):.0f} × 5%）")
        if spread < need:
            print(f"  ❌ SUSPECT：眼睛质心 x 几乎没有左右差异（{min(cxs):.1f}~{max(cxs):.1f}）")
            suspect = True
    if not suspect:
        print("  ✅ 通过：存在看不到脸的方向、眼质心有左右差异")
    return not suspect


def main() -> None:
    # ⚠ 2026-10-09 实测：Windows GBK 控制台下打印 `❌`/`✅` 会抛 UnicodeEncodeError
    #   ⇒ 跑到第二个动作就中断（`code3` 报的）。这里显式把 stdout/stderr 切到 UTF-8。
    for _s in (sys.stdout, sys.stderr):
        try:
            _s.reconfigure(encoding="utf-8")
        except Exception:
            pass

    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default="assets/animframes", help="含 <动作>/<方向>.png 的目录")
    ap.add_argument("--action", default=None, help="只校验某个动作")
    ap.add_argument("--glob", dest="g", default=None, help="直接给文件通配（按文件名里的方向名匹配）")
    a = ap.parse_args()
    ok = True
    if a.g:
        files = sorted(globmod.glob(str(ROOT / a.g) if not Path(a.g).is_absolute() else a.g))
        items = []
        for f in files:
            p = Path(f)
            matched = False
            for d in DIRS:
                if d in p.name:
                    items.append((d, p))
                    matched = True
                    break
            if not matched:
                # 文件名里只有序号（如 rotate_character 的 `..._images3.png`）⇒ 按实测返回序映射
                m = re.search(r"(\d+)(?=\.png$)", p.name)
                if m and int(m.group(1)) in IDX_TO_DIR:
                    items.append((f"{IDX_TO_DIR[int(m.group(1))]}(idx{m.group(1)})", p))
        ok = report(Path(a.g).name, items) and ok
    else:
        root = ROOT / a.root
        acts = [a.action] if a.action else sorted(d.name for d in root.iterdir() if d.is_dir())
        for act in acts:
            items = [(d, root / act / f"{d}.png") for d in DIRS if (root / act / f"{d}.png").exists()]
            if items:
                ok = report(act, items) and ok
    print("\n" + ("✅ 全部通过" if ok else "❌ 有 SUSPECT 项 —— 方向可能没生效"))
    sys.exit(0 if ok else 3)


if __name__ == "__main__":
    main()
