#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""`palette.gd` 的**唯一解析入口**（`D-130` 收口）。

【口径】**以行尾 `#RRGGBB` 注释为权威值** —— 那是人工校对过的那一份，也是吸附工具
（`postprocess_pixelart.py::read_palette()`）从第一天起就在用的那一份。

【为什么必须只有一处】
    曾经是两套真相：吸附工具读**注释**，而 `verify_assets.py::load_palette()` 自己
    `round(v × 255)` 读**字面值**（那 42 个常量是手写四舍五入的十进制）⇒
    审计把素材里 **11881 px 的 `#F9E5DB`**（`FACE_HI`）与 **5466 px 的 `#344056`**（`STEEL_DARK`）
    报成"**越界**"—— 其实吸附工具正是照注释吸的。同一批色在两份实现里一个好一个坏。

⇒ **任何需要调色板的工具都必须从这里取**：
    · `read_palette()`        → `[(r,g,b), …]`（**按颜色去重**，吸附/量化用；= 旧 `postprocess_pixelart.read_palette()` 的语义）
    · `read_palette_named()`  → `[(常量名, (r,g,b)), …]`（**保留常量名与顺序**，审计/报告用）
    · `read_palette_hex()`    → `["RRGGBB", …]`（**按 hex 去重**，AI `color_image` 注入用）
    ⛔ **不许**在工具里自己写 `#RRGGBB` 正则、也不许自己 `round(v*255)` —— 那正是这次分叉的来源。
       ⚠ 尤其**不要**用 `re.finditer(r"#([0-9A-Fa-f]{6})", 全文)`：那会把**文档/注释里出现的 hex**
       （例：本文件头上这些示例、`palette.gd` 的说明文字）也当成调色板色。

【回退】某个常量**没有** hex 注释时，回退 `round(v × 255)` 并**打印一条 warn**（不静默丢色）。
【范围】只认 `const NAME := Color(...)`（= 那 42 个游戏内常量）。
    ⛔ **不含** `PORTRAIT_PALETTE` 的 `Color8(...)`（立绘专用色组、`task-35` 有断言禁止 sprite/关卡侧引用）。
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PALETTE_GD = ROOT / "scripts" / "data" / "palette.gd"

_CONST_RE = re.compile(r"^\s*const\s+([A-Za-z_]\w*)\s*:=\s*Color\(([^)]*)\)")
_HEX_RE = re.compile(r"#\s*([0-9A-Fa-f]{6})\b")

_WARNED: set[str] = set()


def _hex_to_rgb(hx: str) -> tuple[int, int, int]:
    hx = hx.lstrip("#").upper()
    return (int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16))


def read_palette_named() -> list[tuple[str, tuple[int, int, int]]]:
    """`[(常量名, (r,g,b)), …]`：**逐常量**（保留名字与声明顺序）。

    解析口径：**行尾 hex 注释优先**；没有注释才回退字面值折算（并 warn 一次）。
    """
    if not PALETTE_GD.exists():
        sys.exit(f"[ERROR] 找不到调色板：{PALETTE_GD}")
    out: list[tuple[str, tuple[int, int, int]]] = []
    for line in PALETTE_GD.read_text(encoding="utf-8", errors="replace").splitlines():
        m = _CONST_RE.match(line)
        if not m:
            continue                                    # 非 `const … := Color(...)` 行（含 `Color8(...)` 的立绘组）一律不算
        name = m.group(1)
        cm = _HEX_RE.search(line)
        if cm:
            out.append((name, _hex_to_rgb(cm.group(1))))
            continue
        vals = [float(v.strip()) for v in m.group(2).split(",")][:3]
        if len(vals) < 3:
            continue
        rgb = tuple(min(255, max(0, int(round(v * 255)))) for v in vals)
        if name not in _WARNED:
            _WARNED.add(name)
            print(f"[warn] {name} 没有行尾 `#RRGGBB` 注释 ⇒ 回退字面值折算 "
                  f"#{rgb[0]:02X}{rgb[1]:02X}{rgb[2]:02X}（建议给它补注释，口径见 palette_io 文件头）",
                  file=sys.stderr)
        out.append((name, rgb))
    return out


def read_palette() -> list[tuple[int, int, int]]:
    """`[(r,g,b), …]`：**按颜色去重**（= 吸附/量化要的那份；与旧 `postprocess_pixelart.read_palette()` 语义一致）。"""
    cols: list[tuple[int, int, int]] = []
    for _name, rgb in read_palette_named():
        if rgb not in cols:
            cols.append(rgb)
    return cols


def read_palette_hex() -> list[str]:
    """`["RRGGBB", …]`：**按 hex 去重**（AI `color_image` 注入要的那份）。"""
    seen: list[str] = []
    for _name, rgb in read_palette_named():
        hx = "%02X%02X%02X" % rgb
        if hx not in seen:
            seen.append(hx)
    return seen


def palette_set() -> set[tuple[int, int, int]]:
    """允许集（`set[(r,g,b)]`）—— 审计"越界色"直接用这个。"""
    return set(read_palette())


def palette_hex_set() -> set[str]:
    return {"#" + h for h in read_palette_hex()}


# ============================================================================
# 【资产类别 → 允许色集】**唯一声明处**（`D-129`②：立绘是独立资产类别、允许扩色）
# ============================================================================
# ⛔⛔ 不要在别的工具里再拷一份这张映射 —— "两个工具各持一个真相"正是本文件要消灭的东西。
# 口径（**2026-10-11 组长裁决「甲」：取更严的那个**）：
#   · `assets/portraits/**`（**立绘**）⇒ 允许 = **`PORTRAIT_PALETTE`（35 条）本身** = **`art` 声明的清单**
#   · 其它一切（**游戏内资产**）⇒ 允许 = **仅 42**
#     ⚠ **立绘专有色出现在任何游戏内素材里仍然必须报越界** ——
#       否则"允许扩色"就变成"全局放开"，把用户批准的边界抹掉了。
# 【为什么立绘不再"并 42"】曾用 `42 ∪ 35 = 57`（更松）；但那样"**素材 ⊆ `art` 的清单**"就断了：
#   2026-10-11 实测过一起真事 —— `portrait_ranger.png` 用了 `BG`/`FACE_SHADOW`（**在 42 内、但被 `art` 的清单合并掉**）⇒
#   在 57 口径下**不报**、在 35 口径下**报**（而它当时确实与清单不一致）。⇒ **台账 = 清单**，取更严的那个。
PORTRAIT_DIR_PREFIX = "assets/portraits/"

_COLOR8_RE = re.compile(r"Color8\(([^)]*)\)")


def read_portrait_palette() -> list[tuple[int, int, int]]:
    """`PORTRAIT_PALETTE`（立绘专用色组，`task-35`）的颜色。

    只解析 `Color8(r, g, b)` 那几行（⛔ 不含游戏内常量的 `Color(...)`，那是另一组）。
    """
    if not PALETTE_GD.exists():
        sys.exit(f"[ERROR] 找不到调色板：{PALETTE_GD}")
    out: list[tuple[int, int, int]] = []
    for line in PALETTE_GD.read_text(encoding="utf-8", errors="replace").splitlines():
        if "Color8(" not in line:
            continue
        m = _COLOR8_RE.search(line)
        if not m:
            continue
        args = [a.strip() for a in m.group(1).split(",") if a.strip() != ""]
        if len(args) < 3:
            continue
        try:
            rgb = tuple(max(0, min(255, int(a, 0))) for a in args[:3])       # `0x0B` 与十进制都支持
        except ValueError:
            continue
        if rgb not in out:
            out.append(rgb)
    return out


def asset_category(rel_path: str) -> str:
    """资产类别名（`rel_path` 用 `/` 或 `\\` 都行）。"""
    rel = rel_path.replace("\\", "/").lstrip("./")
    return "立绘" if rel.startswith(PORTRAIT_DIR_PREFIX) else "游戏内"


def allowed_palette_for(rel_path: str) -> tuple[str, list[tuple[int, int, int]]]:
    """按**资产类别**给"允许色集" ⇒ `(类别, 允许色列表)`。

    · 立绘（`assets/portraits/**`）= **`PORTRAIT_PALETTE`（35 条）本身**（= `art` 的清单；**不并 42**）
    · 其余 = **仅** 游戏 42（⛔ 立绘专有色在这里仍算越界）
    """
    if asset_category(rel_path) == "立绘":
        return "立绘", list(read_portrait_palette())
    return "游戏内", read_palette()


if __name__ == "__main__":                              # 自检：`py tools/palette_io.py`
    rows = read_palette_named()
    print(f"palette.gd：{len(rows)} 个游戏内常量（注释为准）、去重后 {len(read_palette())} 色")
    for name, rgb in rows:
        print(f"  {name:<18} #{rgb[0]:02X}{rgb[1]:02X}{rgb[2]:02X}")
    por = read_portrait_palette()
    print(f"立绘色组 PORTRAIT_PALETTE：{len(por)} 色（立绘专用）")
    for rel in ("assets/portraits/portrait_ranger.png", "assets/sprites/spr_player_8dir.png"):
        cat, allowed = allowed_palette_for(rel)
        print(f"  {rel:<45} 类别={cat} 允许 {len(allowed)} 色")
    # 自检：立绘允许集必须**就是清单本身**（⛔ 不许悄悄并进那 42）
    pa = allowed_palette_for("assets/portraits/x.png")[1]
    print(f"  自检：立绘允许集 == 清单本身 ? {set(pa) == set(por)}（{len(pa)} vs {len(por)}）")
    only_portrait = [c for c in por if c not in read_palette()]
    leak = [c for c in only_portrait if c in allowed_palette_for("assets/sprites/x.png")[1]]
    print(f"  立绘专有色 {len(only_portrait)} 色；其中泄漏进「游戏内允许集」的 = {len(leak)}（**必须 0**）")
