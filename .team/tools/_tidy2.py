# -*- coding: utf-8 -*-
"""第二轮整理：screenshots/ 瘦身 + AI-raw/ 停止导入并建索引。

- screenshots/ 已有 `.gdignore`（Godot 不导入），所以搬走旧截图对构建零影响。
  保留：文档点名的 21 张 + 最近一批（10-16 及以后）+ 测试脚本会写出的输出路径之外的历史图搬走。
- AI-raw/ 是**素材证据**（`AI-素材清单.md` 逐条引用文件名），不能搬走；但它躺在 res:// 里
  被 Godot 当资源导入（1419 个 .import）⇒ 加 `.gdignore` + 删掉 .import，等于"整理"而非删除。
"""
import io, json, os, shutil, time

ROOT = r'D:\Project\Game'
ARC = r'D:\Project\_archive\2026-10-20'
SHOTS = os.path.join(ROOT, 'screenshots')
RAW = os.path.join(ROOT, 'AI-raw')

# 文档点名的截图（`AI-素材清单.md` / `.team/**` / `Design/**` / `美术规范.md`）——一律保留
KEEP_NAMED = set("""_diag_dir_lift.png art_assets_preview.png deliver_intro_ranger.png
deliver_lobby.png entry_sequence_20261010.png facing_all_zoom.png
goblin_normal_room_20261010.png intro_scene_full.png intro_scene_samurai.png
intro_scene_typing.png launch.png launch_height_compare_20261011.png lobby_portraits.png
preview.png shop.png t51w_9px_where.png t52_changed_pixels_x6.png t80_chest_3way_x10.png
t80_props_final_1x_4x.png t80_style_mid_vs_low_x6.png t85_sfx_spectrogram.png
hud_ammo_reload.png""".split())

# 最近一批（mtime 不早于 10-16）也保留，方便对照最近的交付
RECENT = time.mktime(time.strptime('2026-10-16', '%Y-%m-%d'))

def main() -> None:
    moved = []
    keep = []
    for name in sorted(os.listdir(SHOTS)):
        p = os.path.join(SHOTS, name)
        if not os.path.isfile(p) or not name.lower().endswith('.png'):
            continue
        if name in KEEP_NAMED or os.path.getmtime(p) >= RECENT:
            keep.append(name)
            continue
        dst_dir = os.path.join(ARC, 'screenshots')
        os.makedirs(dst_dir, exist_ok=True)
        dst = os.path.join(dst_dir, name)
        size = os.path.getsize(p)
        shutil.move(p, dst)
        moved.append({'from': 'screenshots/' + name,
                      'to': '2026-10-20/screenshots/' + name,
                      'bytes': size})
    log_path = os.path.join(ARC, 'MOVE_LOG_2.json')
    io.open(log_path, 'w', encoding='utf-8', newline='\n').write(
        json.dumps(moved, ensure_ascii=False, indent=1))
    total = sum(m['bytes'] for m in moved)
    print('screenshots moved %d (%.1f MB), kept %d' % (len(moved), total / 1048576.0, len(keep)))

    # ---- AI-raw：停止导入（不是搬走，AGENTS/AI-素材清单 里逐条引用文件名）
    io.open(os.path.join(RAW, '.gdignore'), 'w', encoding='utf-8', newline='\n').write('')
    dropped = 0
    for name in os.listdir(RAW):
        if name.endswith('.import'):
            os.remove(os.path.join(RAW, name))
            dropped += 1
    print('AI-raw .gdignore written, .import removed %d' % dropped)

if __name__ == '__main__':
    main()
