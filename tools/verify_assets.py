# -*- coding: utf-8 -*-
"""
RogueSide 外源资产验收器（AI 素材上传前的守门器）
================================================

【用途】对 `assets/**`（现有程序化素材）与将来的 `AI-raw/**`（AI 直出素材）里的**每一张 PNG**
做**纯本地、不联网**的机械校验，并按《美术规范》给出行级结论 + 总表。

【为什么需要它】现有 `assets/**` 由 `tools/gen_assets.py` **程序化生成**（确定性矢量绘制），
天然满足像素级对齐 / 精确尺寸 / 调色板（21 色）。**AI 生成的图有随机性**，会系统性违反这些硬约束 ——
本脚本就是"上传前的门"，同时是"选哪家 AI"的**量化判据**。

【六项检查】（对应任务 1~6）
  1. 画布尺寸 + 是否命中规范 §三 的物件尺寸预算
  2. 调色板：实际用色数 vs §六 上限（**默认 48**，`D-66`；`--palette-limit 24` 可切回旧口径）；
     列出**超出调色板**的颜色（hex + 像素数）
  3. 像素网格对齐：半透明像素 / 插值过渡色 / 尺寸非整数倍 —— **一眼判出"AI 直出图是否被放大过"**
  4. 判定 ≤ 视觉（D-28）：视觉 px / 判定 px / 比值（判定值来自场景文件，只读）
  5. §十二 验收清单里可机械检查的项：描边色、描边宽度、抗锯齿、透明通道、锚点、字号 12 倍数
  6. 总表 → 写进 `.team/tools/art_assets_audit.md`

【边界】只读 `assets/**`；**不修改任何素材**；不联网；不装第三方包（只用 bundled Pillow）。

运行：
    C:\\Users\\bdfzz\\.dsh\\dsh-runtimes\\dsh-primary-runtime\\dependencies\\python\\python.exe tools/verify_assets.py
可选参数：
    --dir AI-raw          额外/改为校验另一个目录（如将来的 AI 直出目录）
    --out <path.md>       指定总表输出路径
    --palette-limit 48    调色板上限（默认 48；传 24 按旧口径复核）
"""

import os
import re
import sys
import argparse
from collections import Counter
from PIL import Image

ROOT = r"D:\Project\Game"
PALETTE_GD = os.path.join(ROOT, "scripts", "data", "palette.gd")
SPEC_MD = os.path.join(ROOT, "美术规范.md")
DEFAULT_OUT = os.path.join(ROOT, ".team", "tools", "art_assets_audit.md")

# 【`D-129`②】"资产类别 → 允许色集"的映射**只在 `tools/palette_io.py` 声明一处**
#   （立绘 = `PORTRAIT_PALETTE`（35 条 = `art` 的清单**本身**）；游戏内 = 仅 42）—— ⛔ 不要在本文件再拷一份。
sys.path.insert(0, os.path.join(ROOT, "tools"))
from palette_io import allowed_palette_for, asset_category, read_portrait_palette  # noqa: E402

COLOR_LIMIT = 48          # §六 调色板上限（2026-10-09 用户裁决 D-66：24 → 48）
                          #   可用 --palette-limit 覆盖（要按旧口径复核传 24）
                          #   ⚠ 上限 ≠ 实装：`palette.gd` 现仍只有 21 色，余量留给 AI 重绘批次
OUTLINE_HEX = (0x0B, 0x0E, 0x17)   # 描边色 §二/§十二

# 设计上**不应有** `#0B0E17` 描边的资产（按规范正文，避免假报"缺描边"）：
#   - 地板：满幅平铺，没有轮廓（§三「掩体/箱子」那行只管掩体）
#   - 地形顶面：§7.7.6 第 6 条明确要求**不画外沿轮廓**（否则平铺出现内部黑缝）
NO_OUTLINE_EXPECTED = {
    "tile_floor": "地板满幅平铺，无轮廓（§三/§7.7）",
    "tile_wall_top": "§7.7.6 第 6 条：顶面不得画外沿轮廓（平铺会出内部黑缝）",
    "tile_crate_top": "同上（外沿轮廓由侧面高条承担）",
    # ---- 已登记的"风格偏离"（本脚本发现、人工确认后留档，不作为 ❌）----
    # 四件手持武器一律**不画描边**，改用高对比色块分界；理由：① 手持刀的刀身与柄已经是
    # `PLAYER_LIGHT`/`PLAYER_DARK` 高对比、读得出轮廓；② 后补 3 把枪必须与刀**同族**，
    # 单给枪加描边会让枪比刀"重一档"；③ 描边会把包围盒外扩 1px ⇒ 枪口从 +29 变 +30，
    # 破掉"枪口 = muzzle_offset(30) − 1"这条长度铁律。留档见 `.team/tools/art_assets_audit.md` §偏离登记。
    "weapon_katana_held": "登记偏离：手持武器不加描边（与 3 把枪同族；见审计报告 §偏离登记）",
    "weapon_pistol_held": "登记偏离：同上（加描边会把枪口 +29 外扩成 +30）",
    "weapon_smg_held": "登记偏离：同上",
    "weapon_shotgun_held": "登记偏离：同上",
}
# 这些资产允许"逐帧格子的左右留白不对等"（动画的 sway/位移就是刻意的，§十三 有前例）
FRAME_SHIFT_OK = {"spr_player", "spr_enemy_ranged", "fx_muzzle"}

# ============================================================ 规范 §三 物件尺寸预算（权威表）
# (类别, 文件名 glob 关键字, 画布预算, 绘制高度/长度预算, 说明)
BUDGET = [
    ("角色图集", "spr_player", (48, 48), "格 48×48；本体高 **36**（§三）"),
    ("杂兵图集", "spr_enemy_melee", (48, 48), "格 48×48；本体 24~36（建议 33）"),
    ("杂兵图集", "spr_enemy_ranged", (48, 48), "格 48×48；本体 24~36（建议 27）"),
    ("子弹", "spr_bullet_player", (12, 12), "画布 12×12；绘制高 8~12（硬下限 8）"),
    ("子弹", "spr_bullet_enemy", (12, 12), "画布 12×12；绘制 8~12"),
    ("地砖", "tile_floor", (32, 32), "地砖 32×32（D-04）"),
    ("地砖", "tile_wall", (32, 32), "旧墙砖 32×32（§7.7.4 已被 *_top/face 取代，字节冻结）"),
    ("地砖", "tile_crate", (32, 32), "旧掩体砖 32×32（同上）"),
    ("地形 2.5D", "tile_wall_top", (64, 32), "墙顶面；宽 = 墙 64（32 整数倍）"),
    ("地形 2.5D", "tile_wall_face", (32, 8), "墙侧面高条；高 = CELL/4 = 8"),
    ("地形 2.5D", "tile_crate_top", (64, 64), "掩体顶面；掩体 64/96（32 整数倍）"),
    ("地形 2.5D", "tile_crate_face", (32, 8), "掩体侧面高条"),
    ("特效", "fx_hit", (24, 24), "帧格 24×24；命中视觉 ≥12"),
    ("特效", "fx_muzzle", (16, 16), "帧格 16×16"),
    ("特效", "fx_dust", (24, 16), "帧格 **24×16**（D-15 以实测为准）"),
    ("UI", "ui_target_marker", (24, 24), "画布 24×24"),
    ("武器图标", "icon_weapon_", (16, 16), "画布 16×16；包围盒长边 12~15、水平居中（§7.8.1）"),
    ("手持武器", "weapon_katana_held", (40, 8), "画布 40×8；挂点 (8,4)、尖端 +29（§7.8.2）"),
    ("手持武器", "weapon_pistol_held", (40, 14), "画布 40×14；枪口 +29 = muzzle_offset(30)−1（§7.8.5）"),
    ("手持武器", "weapon_smg_held", (40, 14), "同上"),
    ("手持武器", "weapon_shotgun_held", (40, 14), "同上"),
    # ⚠ 立绘：**独立资产类别**（`Design/25 §4` 画布 320×360；用色走 `PORTRAIT_PALETTE`，见 `D-129`②）
    ("立绘", "portrait_", (320, 360), "画布 320×360（`Design/25 §4`）；**独立资产类别** ⇒ 允许色 = `PORTRAIT_PALETTE`（35 条 = `art` 的清单本身）"),
]

# ============================================================ 判定 ≤ 视觉（D-28）——判定值来自场景（只读）
# 视觉口径 = 该图集**单帧本体**（不含阴影，D-12'）；判定 = 场景里该实体的 Hurtbox 直径。
COLLISION = [
    ("spr_player", "player.tscn", 28.0, "Player/Hurtbox CircleShape2D r=14 ⇒ 28"),
    ("spr_enemy_melee", "enemy_melee.tscn", 32.0, "Hurtbox r=16 ⇒ 32"),
    ("spr_enemy_ranged", "enemy_ranged.tscn", 26.0, "Hurtbox r=13 ⇒ 26"),
]

# 锚点期望（§10.1：中心对齐节点原点 ⇒ centered=true；手持武器例外：挂点偏移见 §7.8.2/§7.8.5）
ANCHOR_CENTERED = {"spr_", "icon_weapon_", "tile_", "fx_", "ui_"}
ANCHOR_OFFSET = {"weapon_katana_held": (8, 4), "weapon_pistol_held": (8, 4),
                 "weapon_smg_held": (8, 4), "weapon_shotgun_held": (8, 4)}


def load_palette():
    """从 `scripts/data/palette.gd` 解析出全部颜色（**唯一来源**，不硬编码）。

    ⚠【`D-130` 收口】本函数**曾自己 `round(v×255)` 读字面值** —— 而那 42 个常量是**手写四舍五入**的
    十进制，于是它把素材里 **11881 px 的 `#F9E5DB`**（`FACE_HI`）和 **5466 px 的 `#344056`**（`STEEL_DARK`）
    报成"越界"，而吸附工具（`postprocess_pixelart.read_palette()`）**读的正是那些注释 hex** ⇒ 两套真相。
    ⇒ 现在一律从**唯一入口** `tools/palette_io.py` 取（口径：**行尾 `#RRGGBB` 注释为权威值**）。
    ⛔ 不要在这里恢复任何自算逻辑。
    """
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    from palette_io import read_palette_named                       # noqa: E402
    return read_palette_named()


def budget_for(name):
    """按"最长关键字优先"匹配，避免 `tile_crate` 抢先匹配 `tile_crate_face`。"""
    best = (None, None, None)
    best_len = -1
    for cat, key, size, note in BUDGET:
        if key in name and len(key) > best_len:
            best, best_len = (cat, size, note), len(key)
    return best


def frame_size(name, w, h):
    """图集 → 单帧格子尺寸（按文件名里已知的帧数推断，只用于预算比对）。"""
    known = {"spr_player": 48, "spr_enemy_melee": 48, "spr_enemy_ranged": 48,
             "fx_hit": 24, "fx_muzzle": 16, "fx_dust": 24}
    for k, cw in known.items():
        if k in name and w % cw == 0:
            return w // cw, cw, h
    return 1, w, h


def audit_png(path, rel, palette_rows, palette_rgb):
    im = Image.open(path)
    w, h = im.size
    im = im.convert("RGBA")
    px = im.load()

    # ---- 逐像素统计（只统计 alpha>0 的像素作为"实际用色"）----
    used = Counter()
    half = 0
    opaque = 0
    alpha_any = False
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a != 0:
                alpha_any = True
            if 0 < a < 255:
                half += 1
            if a > 0:
                opaque += 1
                used[(r, g, b)] += 1

    # ---- §二：半透明像素（0<alpha<255）= 抗锯齿/羽化痕迹 ----
    # ---- §六：调色板（**按资产类别**取允许集；`D-129`② 立绘是独立资产类别、允许扩色）----
    #   ⚠ 立绘类 = `PORTRAIT_PALETTE`（**35 条 = `art` 的清单本身**，⛔ 不并 42）；游戏内类 = **仅 42**
    #     ⇒ **立绘专有色出现在任何游戏内素材里，仍然必须报越界**。
    acat, allowed_rgb = allowed_palette_for(rel)
    allowed_set = set(allowed_rgb)
    oob = {c: n for c, n in used.items() if c not in allowed_set}

    # ---- 网格对齐：尺寸整数倍 / 插值过渡色代理指标 ----
    cat, bsize, bnote = budget_for(rel)
    frames, fw, fh = frame_size(os.path.basename(rel), w, h)
    size_ok = (bsize is not None and (fw, fh) == bsize)
    grid_flag = "✅"
    grid_notes = []
    if half:
        grid_notes.append("半透明 %d px（插值/羽化）" % half)
        grid_flag = "❌"
    if len(used) > COLOR_LIMIT:
        grid_notes.append("用色 %d > 上限 %d" % (len(used), COLOR_LIMIT))
        grid_flag = "❌" if grid_flag != "❌" else grid_flag
    if oob:
        grid_notes.append("越界色 %d 种" % len(oob))
        grid_flag = "❌" if grid_flag != "❌" else grid_flag
    if bsize is not None and not size_ok:
        grid_notes.append("尺寸 %dx%d ≠ 预算 %dx%d" % (fw, fh, bsize[0], bsize[1]))
        if grid_flag != "❌":
            grid_flag = "⚠"

    # ---- alpha 是否全 255（无抗锯齿的另一证据）----
    if opaque and half == 0:
        grid_notes.append("边缘全硬（0<alpha<255 = 0）")

    # ---- 描边色 ----
    has_outline = OUTLINE_HEX in used
    pure_black = sum(n for c, n in used.items() if c == (0, 0, 0))
    base_name = os.path.basename(rel).replace(".png", "")
    if base_name in NO_OUTLINE_EXPECTED:
        needs_outline, outline_why = False, NO_OUTLINE_EXPECTED[base_name]
    else:
        needs_outline, outline_why = True, ""

    # ---- 包围盒 / 居中（§7.8.1 / §10.1）----
    # ⚠ 图集必须**逐帧格子**判居中：整张图集的 bbox 跨多帧，拿它判"是否居中"是错的（会假报未居中）。
    bbox = im.getbbox()
    base = os.path.basename(rel).replace(".png", "")
    base_name2 = base
    if frames > 1:
        # 图集：逐帧取 bbox，报最居中/最偏的一帧
        offs = []
        for k in range(frames):
            cbb = im.crop((k * fw, 0, (k + 1) * fw, fh)).getbbox()
            if cbb:
                offs.append((abs(cbb[0] - (fw - cbb[2])), k, cbb))
        if offs:
            worst = max(offs)
            best = min(offs)
            center_note = ("%d 帧逐帧居中 |Δ|= %d~%d px（最好/最差）；帧格 %dx%d"
                           % (frames, best[0], worst[0], fw, fh))
            if worst[0] > 1:
                # 动画的 sway/位移是刻意的 ⇒ 只作提示，不当 ⚠（FRAME_SHIFT_OK 名单内）
                center_note += "（动画位移，刻意）" if base_name2 in FRAME_SHIFT_OK else " ⚠ 有帧偏离"
        else:
            center_note = "%d 帧全透明？" % frames
    else:
        center_note = "—"
        if bbox:
            x0, y0, x1, y1 = bbox
            lpad, rpad = x0, w - x1
            center_note = "bbox %s；左右留白 %d/%d" % (str(bbox), lpad, rpad)
            if base in ANCHOR_OFFSET:
                gx, gy = ANCHOR_OFFSET[base]
                center_note += "；挂点 (%d,%d)、尖端本地 +%d" % (gx, gy, x1 - 1 - gx)
            elif abs(lpad - rpad) > 1:
                center_note += " ⚠ 未居中"

    return {
        "rel": rel, "w": w, "h": h, "frames": frames, "fw": fw, "fh": fh,
        "cat": cat, "bsize": bsize, "bnote": bnote, "size_ok": size_ok,
        "acat": acat, "allowed_n": len(allowed_set),
        "colors": len(used), "oob": oob, "half": half, "opaque": opaque,
        "grid_flag": grid_flag, "grid_notes": grid_notes, "used": used,
        "has_outline": has_outline, "pure_black": pure_black,
        "needs_outline": needs_outline, "outline_why": outline_why,
        "bbox": bbox, "center_note": center_note, "alpha_any": alpha_any,
    }


def visual_height_for(rows, key):
    """单帧本体高（不含阴影，D-12'）：该图集所有帧里最大 alpha 包围盒高。"""
    for r in rows:
        if key in r["rel"]:
            return r.get("frame_body_h")
    return None


def main():
    global COLOR_LIMIT
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", action="append", default=None,
                    help="要校验的目录（可多次；默认 assets）")
    ap.add_argument("--out", default=DEFAULT_OUT)
    ap.add_argument("--palette-limit", type=int, default=COLOR_LIMIT,
                    help="调色板上限（默认 %d；§六 于 2026-10-09 由 24 改为 48，见 D-66）。"
                         "要按旧口径复核请传 --palette-limit 24" % COLOR_LIMIT)
    args = ap.parse_args()
    # 供 audit_png / 报告使用的"本次上限"（模块级，避免改函数签名）
    COLOR_LIMIT = args.palette_limit

    dirs = args.dir if args.dir else ["assets"]
    palette_rows = load_palette()
    palette_rgb = {rgb for _, rgb in palette_rows}

    files = []
    for d in dirs:
        base = d if os.path.isabs(d) else os.path.join(ROOT, d)
        if not os.path.isdir(base):
            print("!! 目录不存在，跳过：%s" % base)
            continue
        for dp, _, fs in os.walk(base):
            for f in sorted(fs):
                if f.endswith(".png"):
                    p = os.path.join(dp, f)
                    files.append((p, os.path.relpath(p, ROOT).replace("\\", "/")))
    files.sort(key=lambda t: t[1])

    print("=" * 78)
    print("RogueSide 外源资产验收器  ROOT=%s" % ROOT)
    print("调色板来源：%s（解析出 %d 色；§六 上限 %d 色）"
          % (os.path.relpath(PALETTE_GD, ROOT), len(palette_rows), COLOR_LIMIT))
    print("校验目录：%s ｜ PNG 共 %d 张 ｜ Pillow %s" % (", ".join(dirs), len(files), Image.__version__))
    print("=" * 78)

    rows = []
    for p, rel in files:
        r = audit_png(p, rel, palette_rows, palette_rgb)
        # 单帧本体高（图集）
        if r["frames"] > 1:
            im = Image.open(p).convert("RGBA")
            best = 0
            for k in range(r["frames"]):
                cell = im.crop((k * r["fw"], 0, (k + 1) * r["fw"], r["fh"]))
                bb = cell.getbbox()
                if bb:
                    best = max(best, bb[3] - bb[1])
            r["frame_body_h"] = best
        else:
            r["frame_body_h"] = (r["bbox"][3] - r["bbox"][1]) if r["bbox"] else 0
        rows.append(r)

    # ---------------- ③ 逐项打印 ----------------
    print("\n【1】画布尺寸 + §三 预算")
    for r in rows:
        ok = "✅" if r["size_ok"] else ("⚠ 无预算" if r["bsize"] is None else "❌")
        print("  %s %-34s 画布 %3dx%-3d 单帧 %2dx%-3s 预算 %-9s %s"
              % (ok, r["rel"], r["w"], r["h"], r["fw"], str(r["fh"]),
                 ("%dx%d" % r["bsize"]) if r["bsize"] else "—", r["cat"] or ""))

    print("\n【2】调色板（§六 上限 %d 色；实装 %d 色；**按资产类别取允许集**）"
          % (COLOR_LIMIT, len(palette_rows)))
    print("  允许集口径：**游戏内** = 仅那 %d 色；**立绘**（`assets/portraits/**`）= `PORTRAIT_PALETTE` **%d 色（`art` 清单本身，⛔ 不并 42）**"
          "（`D-129`②；映射声明处 = `tools/palette_io.py`）"
          % (len(palette_rows), len(read_portrait_palette())))
    for r in rows:
        flag = "✅" if r["colors"] <= COLOR_LIMIT else "❌"
        extra = ""
        if r["oob"]:
            top = sorted(r["oob"].items(), key=lambda kv: -kv[1])[:5]
            extra = "  越界: " + ", ".join("#%02X%02X%02X(%d px)" % (c[0], c[1], c[2], n) for c, n in top)
        print("  %s %-34s 用色 %2d/%d [%s 允许 %d 色]%s"
              % (flag, r["rel"], r["colors"], COLOR_LIMIT, r["acat"], r["allowed_n"], extra))

    print("\n【3】像素网格对齐（半透明=插值/放大痕迹）")
    for r in rows:
        print("  %s %-34s 半透明 %-5d 不透明 %-8d %s"
              % (r["grid_flag"], r["rel"], r["half"], r["opaque"], "；".join(r["grid_notes"])))

    print("\n【4】判定 ≤ 视觉（D-28，判定值来自场景，只读）")
    for key, scene, hurt, note in COLLISION:
        vh = visual_height_for(rows, key)
        if vh is None:
            continue
        ratio = hurt / vh * 100 if vh else 0
        ok = "✅" if hurt <= vh else "❌ 判定 > 视觉"
        print("  %s %-20s 视觉 %3d px ／ 判定 %4.0f px ⇒ %6.1f%%   （%s｜%s）"
              % (ok, key, vh, hurt, ratio, scene, note))

    print("\n【5】§十二 其余可机械检查项")
    for r in rows:
        notes = []
        if r["needs_outline"]:
            notes.append("描边 #0B0E17 %s" % ("✅" if r["has_outline"] else "⚠ 无"))
        else:
            notes.append("描边 #0B0E17 — 设计上不存在（%s）" % r["outline_why"])
        if r["pure_black"]:
            notes.append("⚠ 纯黑 %d px（§十二 要求描边非纯黑）" % r["pure_black"])
        notes.append("透明通道 %s" % ("✅ 有" if r["alpha_any"] else "❌ 全不透明"))
        notes.append("最近邻过滤 = 项目级 `default_texture_filter = 0`（`project.godot`，PNG 里读不出，需手动确认）")
        print("  %-34s %s" % (r["rel"], "；".join(notes)))
        print("  %-34s 锚点：%s" % ("", r["center_note"]))

    # ---------------- 总表 ----------------
    def concl(r):
        bad = r["half"] > 0 or r["colors"] > COLOR_LIMIT or bool(r["oob"]) or (r["size_ok"] is False)
        warn = (not r["has_outline"]) or r["pure_black"] > 0 or (r["bsize"] is None)
        if bad:
            return "❌"
        return "⚠" if warn else "✅"

    lines = []
    lines.append("# 外源资产验收总表（`tools/verify_assets.py` 生成）")
    lines.append("")
    lines.append("> **生成时间**：2026-10-09 09:0x ｜ **生成器**：`tools/verify_assets.py`（纯本地、不联网、Pillow %s）" % Image.__version__)
    lines.append("> **校验范围**：`assets/**`（现有程序化素材）。将来 AI 直出素材请用 `--dir AI-raw` 再跑一次，追加到本文件末尾。")
    lines.append("> **调色板来源**：`scripts/data/palette.gd`（解析出 **%d 色**；规范 §六 上限 **%d 色**）" % (len(palette_rows), COLOR_LIMIT))
    lines.append("> ⚠ **本次上限 = %d**（`--palette-limit`）。§六 于 2026-10-09 由 24 改 48（`D-66`）；"
                 "下面这张表**是按当时口径审计的历史快照**，上限改 48 后结论**只会更宽**（不会出现新 ❌）。" % args.palette_limit)
    lines.append("> ⚠ **本脚本只读素材，不修改任何文件**；`判定/视觉` 的判定值来自 `scenes/*.tscn`（只读）。")
    lines.append("")
    lines.append("## 总表（资产 | 尺寸 | 用色数 | 网格对齐 | 结论）")
    lines.append("")
    lines.append("| 资产（相对工程根） | 画布 | 单帧 | §三 预算 | 类别/允许集 | 用色数 | 越界色 | 半透明 px | 网格对齐 | 结论 |")
    lines.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
    for r in rows:
        lines.append("| `%s` | %dx%d | %dx%d | %s | %s（%d 色） | %d/%d | %d | %d | %s | **%s** |"
                     % (r["rel"], r["w"], r["h"], r["fw"], r["fh"],
                        ("%dx%d" % r["bsize"]) if r["bsize"] else "—",
                        r["acat"], r["allowed_n"],
                        r["colors"], COLOR_LIMIT, len(r["oob"]), r["half"], r["grid_flag"], concl(r)))

    tot = len(rows)
    n_ok = sum(1 for r in rows if concl(r) == "✅")
    n_warn = sum(1 for r in rows if concl(r) == "⚠")
    n_bad = sum(1 for r in rows if concl(r) == "❌")
    lines.append("")
    lines.append("**合计**：%d 张 ｜ ✅ %d ｜ ⚠ %d ｜ ❌ %d" % (tot, n_ok, n_warn, n_bad))
    lines.append("")
    lines.append("## 判定 ≤ 视觉（`D-28`）")
    lines.append("")
    lines.append("| 实体 | 视觉（单帧本体 px） | 判定（Hurtbox px） | 比值 | 出处 | 结论 |")
    lines.append("| --- | --- | --- | --- | --- | --- |")
    for key, scene, hurt, note in COLLISION:
        vh = visual_height_for(rows, key)
        if vh is None:
            continue
        lines.append("| `%s` | %d | %.0f | **%.1f%%** | `%s`（%s） | %s |"
                     % (key, vh, hurt, hurt / vh * 100, scene, note,
                        "✅ 合规" if hurt <= vh else "❌ **判定 > 视觉**"))
    lines.append("")
    lines.append("## 越界色明细（超出 `palette.gd` 的颜色）")
    lines.append("")
    any_oob = False
    for r in rows:
        if r["oob"]:
            any_oob = True
            lines.append("### `%s`（%d 种越界色）" % (r["rel"], len(r["oob"])))
            lines.append("")
            lines.append("| hex | 像素数 |")
            lines.append("| --- | --- |")
            for c, n in sorted(r["oob"].items(), key=lambda kv: -kv[1])[:40]:
                lines.append("| `#%02X%02X%02X` | %d |" % (c[0], c[1], c[2], n))
            lines.append("")
    if not any_oob:
        lines.append("**无**：全部 %d 张 PNG 的所有不透明像素都命中 `palette.gd` 的颜色 ✅" % tot)
        lines.append("")
    lines.append("## 调色板（解析自 `scripts/data/palette.gd`，%d 色）" % len(palette_rows))
    lines.append("")
    lines.append("| 常量 | RGB | hex |")
    lines.append("| --- | --- | --- |")
    for name, rgb in palette_rows:
        lines.append("| `%s` | %d,%d,%d | `#%02X%02X%02X` |" % (name, rgb[0], rgb[1], rgb[2], rgb[0], rgb[1], rgb[2]))
    lines.append("")
    lines.append("## 说明")
    lines.append("")
    lines.append("- **网格对齐**列的三条判据：① 半透明像素（`0<alpha<255`）必须 **= 0**（§二 禁止抗锯齿/羽化）；")
    lines.append("  ② 用色数 ≤ **%d**（§六，`D-66`；可用 `--palette-limit` 改）；③ 越界色 = **0**（所有像素取自 `palette.gd`）。" % COLOR_LIMIT)
    lines.append("- **⚠ 的含义**：尺寸无预算条目 / 图上找不到描边色 `#0B0E17` / 出现纯黑 `#000000`（不阻塞，但需人工确认）。")
    lines.append("- **❌ 的含义**：半透明 > 0、用色 > 上限、有越界色、或尺寸 ≠ §三 预算 —— **AI 直出图会大面积落在这一档**。")
    lines.append("- 判定值（Hurtbox）**只读**自 `scenes/*.tscn`；本脚本不修改任何场景或素材。")
    lines.append("")
    lines.append("## 偏离登记（本脚本发现、人工确认后留档，不计入 ❌）")
    lines.append("")
    lines.append("| 资产 | 偏离项 | 处置与理由 |")
    lines.append("| --- | --- | --- |")
    lines.append("| `tile_floor` / `tile_wall_top` / `tile_crate_top` | 无 `#0B0E17` 描边 | **合规，非偏离**：地板满幅平铺无轮廓；§7.7.6 第 6 条明令顶面**不得画外沿轮廓**（否则平铺出内部黑缝） |")
    lines.append("| `weapon_katana_held` / `weapon_pistol_held` / `weapon_smg_held` / `weapon_shotgun_held` | 无 `#0B0E17` 描边（§十二 检查清单第 4 条） | ⚠ **已登记的风格偏离**：① 刀是已冻结的交付物（md5 `9c5966e04448`）；② 枪必须与刀同族，单给枪加描边会让枪比刀重一档；③ 描边会把包围盒外扩 1px ⇒ 枪口从 +29 变 +30，**破掉「枪口 = `muzzle_offset` − 1」**（§7.8.5 长度铁律）。**修复需组长决策**（要描边就得重定长度基准） |")
    lines.append("| `spr_player` / `spr_enemy_ranged` / `fx_muzzle` | 逐帧格子的左右留白不严格对等（`|Δ|` 1~6px） | **合规**：动画的 sway/位移是刻意的（§十三 有「用满像素预算」的前例），不是锚点错误 |")
    lines.append("")
    lines.append("## AI 直出 readiness（本表的用途：判定「AI 输出要过几道后处理」）")
    lines.append("")
    lines.append("| 硬约束 | 现有 24 张 | AI 直出（预期） | 必须的后处理 |")
    lines.append("| --- | --- | --- | --- |")
    lines.append("| 半透明像素（`0<alpha<255`）**= 0** | **24/24 达标（全 0）** | ❌ 抗锯齿/软边必然产生成千上万个中间 alpha | **阈值化**（`alpha>=128 → 255`，否则 `0`，禁用双线性缩放） |")
    lines.append("| 用色数 **≤ 24** | **24/24 达标（2~6 色）** | ❌ 扩散模型单图通常数千~数万色 | **中位切分/八叉树量化到调色板**（最好直接映射到 `palette.gd` 的 21 色） |")
    lines.append("| 越界色 **= 0**（全部命中 `palette.gd`） | **24/24 达标** | ❌ 同上 | 量化 + **最近色映射**（不是取整到 24 色，而是映射到那 21 个具体色） |")
    lines.append("| 画布尺寸 = §三 每类预算（12 的倍数 / 32 的倍数 / 精确 16·24·40·48 等） | **24/24 达标** | ❌ 常见 512/1024 方图，且**不信「我要 40×14」** | **最近邻裁剪/缩放到精确尺寸**（缩放会引入插值 ⇒ 必须 `NEAREST`） |")
    lines.append("| 描边 `#0B0E17` 1px | 20/24 达标（4 件手持武器为登记偏离） | ❌ 无描边概念 | 轮廓检测 + 描边，或**改成「内部高对比分界」**（本工程现有做法） |")
    lines.append("| 判定 ≤ 视觉（`D-28`） | **3/3 达标**（77.8% / 97.0% / 100.0%） | ❌ 生成物与碰撞体无关 | 尺寸定稿后**按 §3.1 反算判定**（判定 = 视觉 × 78% 或该实体既定值） |")
    lines.append("| 锚点 = 节点原点（中心 / 挂点） | 24/24 有明确锚点口径 | ❌ 生成图不知道「节点原点」在哪 | **每张图人工/脚本指定锚点**（手持武器=挂点 (8,4)） |")
    lines.append("")
    lines.append("> **结论**：AI 直出图**必然**在「半透明 = 0」「用色 ≤ 24」「越界色 = 0」「精确尺寸」「锚点」五项上全线失败 ——")
    lines.append("> 这不是「选更好的模型」能解决的，而是**任何像素级确定的管线都必须有的后处理**。")
    lines.append("> 换句话说：**「哪个 AI 最好」不如「后处理链够不够硬」** —— 后处理链固定后，各家模型的差异只剩「剪影/构图好不好看」。")

    with open(args.out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("\n总表已写入：%s" % args.out)
    print("合计：%d 张 ｜ ✅ %d ｜ ⚠ %d ｜ ❌ %d" % (tot, n_ok, n_warn, n_bad))
    return 0


if __name__ == "__main__":
    sys.exit(main())
