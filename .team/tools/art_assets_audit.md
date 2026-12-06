# 外源资产验收总表（`tools/verify_assets.py` 生成）

> **生成时间**：2026-10-09 09:0x ｜ **生成器**：`tools/verify_assets.py`（纯本地、不联网、Pillow 12.3.0）
> **校验范围**：`assets/**`（现有程序化素材）。将来 AI 直出素材请用 `--dir AI-raw` 再跑一次，追加到本文件末尾。
> **调色板来源**：`scripts/data/palette.gd`（解析出 **42 色**；规范 §六 上限 **48 色**）
> ⚠ **本次上限 = 48**（`--palette-limit`）。§六 于 2026-10-09 由 24 改 48（`D-66`）；下面这张表**是按当时口径审计的历史快照**，上限改 48 后结论**只会更宽**（不会出现新 ❌）。
> ⚠ **本脚本只读素材，不修改任何文件**；`判定/视觉` 的判定值来自 `scenes/*.tscn`（只读）。

## 总表（资产 | 尺寸 | 用色数 | 网格对齐 | 结论）

| 资产（相对工程根） | 画布 | 单帧 | §三 预算 | 类别/允许集 | 用色数 | 越界色 | 半透明 px | 网格对齐 | 结论 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `assets/animframes/dash/east.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dash/north-east.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 24/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dash/north-west.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dash/north.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dash/south-east.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 23/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dash/south-west.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dash/south.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dash/west.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dead/east.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dead/north-east.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dead/north-west.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dead/north.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dead/south-east.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dead/south-west.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dead/south.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/dead/west.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/fire/east.png` | 384x64 | 384x64 | — | 游戏内（42 色） | 29/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/fire/north-east.png` | 384x64 | 384x64 | — | 游戏内（42 色） | 30/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/fire/north-west.png` | 384x64 | 384x64 | — | 游戏内（42 色） | 30/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/fire/north.png` | 384x64 | 384x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/fire/south-east.png` | 384x64 | 384x64 | — | 游戏内（42 色） | 33/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/fire/south-west.png` | 384x64 | 384x64 | — | 游戏内（42 色） | 34/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/fire/south.png` | 384x64 | 384x64 | — | 游戏内（42 色） | 20/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/fire/west.png` | 384x64 | 384x64 | — | 游戏内（42 色） | 33/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/hurt/east.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 24/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/hurt/north-east.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 24/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/hurt/north-west.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/hurt/north.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 23/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/hurt/south-east.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 22/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/hurt/south-west.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 24/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/hurt/south.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/hurt/west.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/idle/east.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/idle/north-east.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 22/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/idle/north-west.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/idle/north.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 23/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/idle/south-east.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 24/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/idle/south-west.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/idle/south.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/idle/west.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/melee/east.png` | 576x64 | 576x64 | — | 游戏内（42 色） | 29/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/melee/north-east.png` | 576x64 | 576x64 | — | 游戏内（42 色） | 31/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/melee/north-west.png` | 576x64 | 576x64 | — | 游戏内（42 色） | 29/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/melee/north.png` | 576x64 | 576x64 | — | 游戏内（42 色） | 30/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/melee/south-east.png` | 576x64 | 576x64 | — | 游戏内（42 色） | 29/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/melee/south-west.png` | 576x64 | 576x64 | — | 游戏内（42 色） | 31/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/melee/south.png` | 576x64 | 576x64 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/melee/west.png` | 576x64 | 576x64 | — | 游戏内（42 色） | 31/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/run/east.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/run/north-east.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 24/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/run/north-west.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/run/north.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/run/south-east.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 24/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/run/south-west.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/run/south.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 28/48 | 0 | 0 | ✅ | **❌** |
| `assets/animframes/run/west.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/fx/fx_dust.png` | 96x16 | 24x16 | 24x16 | 游戏内（42 色） | 3/48 | 0 | 0 | ✅ | **⚠** |
| `assets/fx/fx_hit.png` | 96x24 | 24x24 | 24x24 | 游戏内（42 色） | 3/48 | 0 | 0 | ✅ | **⚠** |
| `assets/fx/fx_muzzle.png` | 48x16 | 16x16 | 16x16 | 游戏内（42 色） | 3/48 | 0 | 0 | ✅ | **✅** |
| `assets/goblin8dir/archer_deep/east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_deep/north-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 10/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_deep/north-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 16/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_deep/north.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 10/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_deep/south-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 11/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_deep/south-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 14/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_deep/south.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_deep/west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 14/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/attack/east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 22/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/attack/north-east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/attack/north-west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/attack/north.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 20/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/attack/south-east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 24/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/attack/south-west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 22/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/attack/south.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 21/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/attack/west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 22/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 14/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/north-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 11/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/north-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 13/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/north.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 12/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/south-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 10/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/south-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 14/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/south.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 14/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/archer_yellow/west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/empty/east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/empty/north-east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/empty/north-west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/empty/north.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/empty/south-east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/empty/south-west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/empty/south.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/empty/west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/north-east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/north-west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/north.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/south-east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/south-west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/south.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_deep/west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 21/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/empty/east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 21/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/empty/north-east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/empty/north-west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 21/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/empty/north.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/empty/south-east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/empty/south-west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 20/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/empty/south.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 20/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/empty/west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 21/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/north-east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/north-west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 21/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/north.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/south-east.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/south-west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 20/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/south.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 20/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/boss_goblin_king_yellow/west.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 21/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_deep/east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_deep/north-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 14/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_deep/north-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 16/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_deep/north.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 16/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_deep/south-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_deep/south-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_deep/south.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 20/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_deep/west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/cast/east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 20/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/cast/north-east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 17/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/cast/north-west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/cast/north.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 12/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/cast/south-east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/cast/south-west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/cast/south.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 21/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/cast/west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 23/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 14/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/north-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 12/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/north-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/north.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 12/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/south-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 12/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/south-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/south.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 17/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/mage_yellow/west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 16/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_deep/east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 13/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_deep/north-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 14/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_deep/north-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 16/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_deep/north.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 13/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_deep/south-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 13/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_deep/south-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 14/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_deep/south.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_deep/west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/cast/east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 30/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/cast/north-east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 29/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/cast/north-west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 32/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/cast/north.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 30/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/cast/south-east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 30/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/cast/south-west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 30/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/cast/south.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 28/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/cast/west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 32/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/north-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 16/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/north-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/north.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 16/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/south-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 16/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/south-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/south.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/shaman_yellow/west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_deep/east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 13/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_deep/north-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 12/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_deep/north-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 11/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_deep/north.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 12/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_deep/south-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 13/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_deep/south-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 14/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_deep/south.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_deep/west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 15/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/attack/east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 28/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/attack/north-east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/attack/north-west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 28/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/attack/north.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 26/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/attack/south-east.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 25/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/attack/south-west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 30/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/attack/south.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 29/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/attack/west.png` | 288x48 | 288x48 | — | 游戏内（42 色） | 27/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/north-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 17/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/north-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 17/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/north.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 17/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/south-east.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 17/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/south-west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 19/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/south.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 21/48 | 0 | 0 | ✅ | **❌** |
| `assets/goblin8dir/warrior_yellow/west.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 20/48 | 0 | 0 | ✅ | **❌** |
| `assets/portraits/portrait_ranger.png` | 320x360 | 320x360 | 320x360 | 立绘（35 色） | 29/48 | 0 | 0 | ✅ | **✅** |
| `assets/portraits/portrait_samurai.png` | 320x360 | 320x360 | 320x360 | 立绘（35 色） | 30/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/anim_dash.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 22/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/anim_dead.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 23/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/anim_fire.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 23/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/anim_hurt.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 23/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/anim_idle.png` | 320x64 | 320x64 | — | 游戏内（42 色） | 23/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/anim_melee.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 23/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/anim_run.png` | 448x64 | 448x64 | — | 游戏内（42 色） | 22/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/decor/decor_campfire.png` | 64x64 | 64x64 | — | 游戏内（42 色） | 9/48 | 9 | 523 | ❌ | **❌** |
| `assets/sprites/decor/decor_post.png` | 32x48 | 32x48 | — | 游戏内（42 色） | 5/48 | 5 | 97 | ❌ | **❌** |
| `assets/sprites/decor/decor_statue.png` | 64x96 | 64x96 | — | 游戏内（42 色） | 12/48 | 12 | 268 | ❌ | **❌** |
| `assets/sprites/decor/decor_target.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 8/48 | 8 | 167 | ❌ | **❌** |
| `assets/sprites/decor/decor_tent.png` | 96x96 | 96x96 | — | 游戏内（42 色） | 11/48 | 11 | 680 | ❌ | **❌** |
| `assets/sprites/decor/decor_tree.png` | 64x64 | 64x64 | — | 游戏内（42 色） | 9/48 | 9 | 328 | ❌ | **❌** |
| `assets/sprites/decor/forest_floor.png` | 32x32 | 32x32 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/decor/forest_hedge.png` | 32x32 | 32x32 | — | 游戏内（42 色） | 6/48 | 6 | 0 | ❌ | **❌** |
| `assets/sprites/decor/gate_closed.png` | 48x56 | 48x56 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/icon_weapon_bow.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 6/48 | 0 | 0 | ✅ | **⚠** |
| `assets/sprites/icon_weapon_dagger.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 4/48 | 0 | 0 | ✅ | **⚠** |
| `assets/sprites/icon_weapon_katana.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 4/48 | 0 | 0 | ✅ | **⚠** |
| `assets/sprites/icon_weapon_laser.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 9/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/icon_weapon_pistol.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 5/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/icon_weapon_rapier.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 5/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/icon_weapon_rifle.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 5/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/icon_weapon_shotgun.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 6/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/icon_weapon_smg.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 8/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/icon_weapon_sniper.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 4/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/icon_weapon_spear.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 5/48 | 0 | 0 | ✅ | **⚠** |
| `assets/sprites/icon_weapon_staff.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 6/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/icon_weapon_sword.png` | 16x16 | 16x16 | 16x16 | 游戏内（42 色） | 6/48 | 0 | 0 | ✅ | **⚠** |
| `assets/sprites/items/icon_armor_bard_arm.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_bard_chest.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_bard_foot.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_bard_glasses.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_bard_hand.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_bard_helmet.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_bard_hips.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_bard_leg.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_bard_mask.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_forged_arm.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_forged_chest.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_forged_foot.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_forged_glasses.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_forged_hand.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_forged_helmet.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_forged_hips.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_forged_leg.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_forged_mask.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_goblin_arm.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_goblin_chest.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_goblin_foot.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_goblin_glasses.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_goblin_hand.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_goblin_helmet.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_goblin_hips.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_goblin_leg.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_goblin_mask.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_ninja_arm.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_ninja_chest.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_ninja_foot.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_ninja_glasses.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_ninja_hand.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_ninja_helmet.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_ninja_hips.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_ninja_leg.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_ninja_mask.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_plain_arm.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_plain_chest.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_plain_foot.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_plain_glasses.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_plain_hand.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_plain_helmet.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_plain_hips.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_plain_leg.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 5/48 | 5 | 0 | ❌ | **❌** |
| `assets/sprites/items/icon_armor_plain_mask.png` | 20x20 | 20x20 | — | 游戏内（42 色） | 4/48 | 4 | 0 | ❌ | **❌** |
| `assets/sprites/spr_altar.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 16/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/spr_arrow_enemy.png` | 16x16 | 16x16 | — | 游戏内（42 色） | 4/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/spr_blacksmith.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 17/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/spr_bullet_enemy.png` | 12x12 | 12x12 | 12x12 | 游戏内（42 色） | 4/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/spr_bullet_player.png` | 12x12 | 12x12 | 12x12 | 游戏内（42 色） | 4/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/spr_enemy_melee.png` | 480x48 | 48x48 | 48x48 | 游戏内（42 色） | 5/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/spr_enemy_ranged.png` | 480x48 | 48x48 | 48x48 | 游戏内（42 色） | 5/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/spr_merchant.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 18/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/spr_player.png` | 672x48 | 48x48 | 48x48 | 游戏内（42 色） | 6/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/spr_player_8dir.png` | 512x64 | 512x64 | 48x48 | 游戏内（42 色） | 23/48 | 0 | 0 | ⚠ | **❌** |
| `assets/sprites/spr_reward_chest.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 13/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/spr_slot_machine.png` | 48x48 | 48x48 | — | 游戏内（42 色） | 23/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/weapon_bow_held.png` | 40x20 | 40x20 | — | 游戏内（42 色） | 7/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/weapon_dagger_held.png` | 24x8 | 24x8 | — | 游戏内（42 色） | 4/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/weapon_katana_held.png` | 40x8 | 40x8 | 40x8 | 游戏内（42 色） | 4/48 | 0 | 0 | ✅ | **⚠** |
| `assets/sprites/weapon_laser_held.png` | 44x14 | 44x14 | — | 游戏内（42 色） | 11/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/weapon_pistol_held.png` | 40x14 | 40x14 | 40x14 | 游戏内（42 色） | 8/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/weapon_rapier_held.png` | 48x8 | 48x8 | — | 游戏内（42 色） | 5/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/weapon_rifle_held.png` | 48x14 | 48x14 | — | 游戏内（42 色） | 8/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/weapon_shotgun_held.png` | 40x14 | 40x14 | 40x14 | 游戏内（42 色） | 7/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/weapon_smg_held.png` | 40x14 | 40x14 | 40x14 | 游戏内（42 色） | 8/48 | 0 | 0 | ✅ | **✅** |
| `assets/sprites/weapon_sniper_held.png` | 56x14 | 56x14 | — | 游戏内（42 色） | 8/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/weapon_spear_held.png` | 64x8 | 64x8 | — | 游戏内（42 色） | 6/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/weapon_staff_held.png` | 48x14 | 48x14 | — | 游戏内（42 色） | 10/48 | 0 | 0 | ✅ | **❌** |
| `assets/sprites/weapon_sword_held.png` | 40x8 | 40x8 | — | 游戏内（42 色） | 7/48 | 0 | 0 | ✅ | **❌** |
| `assets/tiles/tile_crate.png` | 32x32 | 32x32 | 32x32 | 游戏内（42 色） | 3/48 | 0 | 0 | ✅ | **⚠** |
| `assets/tiles/tile_crate_face.png` | 32x8 | 32x8 | 32x8 | 游戏内（42 色） | 2/48 | 0 | 0 | ✅ | **✅** |
| `assets/tiles/tile_crate_top.png` | 64x64 | 64x64 | 64x64 | 游戏内（42 色） | 3/48 | 0 | 0 | ✅ | **✅** |
| `assets/tiles/tile_floor.png` | 32x32 | 32x32 | 32x32 | 游戏内（42 色） | 3/48 | 0 | 0 | ✅ | **⚠** |
| `assets/tiles/tile_wall.png` | 32x32 | 32x32 | 32x32 | 游戏内（42 色） | 3/48 | 0 | 0 | ✅ | **⚠** |
| `assets/tiles/tile_wall_face.png` | 32x8 | 32x8 | 32x8 | 游戏内（42 色） | 3/48 | 0 | 0 | ✅ | **✅** |
| `assets/tiles/tile_wall_top.png` | 64x32 | 64x32 | 64x32 | 游戏内（42 色） | 2/48 | 0 | 0 | ✅ | **⚠** |
| `assets/ui/ui_target_marker.png` | 24x24 | 24x24 | 24x24 | 游戏内（42 色） | 3/48 | 0 | 0 | ✅ | **⚠** |

**合计**：296 张 ｜ ✅ 22 ｜ ⚠ 13 ｜ ❌ 261

## 判定 ≤ 视觉（`D-28`）

| 实体 | 视觉（单帧本体 px） | 判定（Hurtbox px） | 比值 | 出处 | 结论 |
| --- | --- | --- | --- | --- | --- |
| `spr_player` | 36 | 28 | **77.8%** | `player.tscn`（Player/Hurtbox CircleShape2D r=14 ⇒ 28） | ✅ 合规 |
| `spr_enemy_melee` | 33 | 32 | **97.0%** | `enemy_melee.tscn`（Hurtbox r=16 ⇒ 32） | ✅ 合规 |
| `spr_enemy_ranged` | 26 | 26 | **100.0%** | `enemy_ranged.tscn`（Hurtbox r=13 ⇒ 26） | ✅ 合规 |

## 越界色明细（超出 `palette.gd` 的颜色）

### `assets/sprites/decor/decor_campfire.png`（9 种越界色）

| hex | 像素数 |
| --- | --- |
| `#000000` | 523 |
| `#626674` | 326 |
| `#1A1420` | 205 |
| `#868C9C` | 179 |
| `#F07A2C` | 100 |
| `#7C5634` | 100 |
| `#5C3E28` | 80 |
| `#FFC44A` | 63 |
| `#E8ECF4` | 49 |

### `assets/sprites/decor/decor_post.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#7C5634` | 221 |
| `#1A1420` | 214 |
| `#5C3E28` | 158 |
| `#9E7446` | 102 |
| `#000000` | 97 |

### `assets/sprites/decor/decor_statue.png`（12 种越界色）

| hex | 像素数 |
| --- | --- |
| `#42444E` | 1242 |
| `#626674` | 992 |
| `#1A1420` | 368 |
| `#868C9C` | 306 |
| `#000000` | 268 |
| `#D6A846` | 150 |
| `#F6D682` | 139 |
| `#121016` | 72 |
| `#5C3E28` | 34 |
| `#966C28` | 34 |
| `#2E5430` | 4 |
| `#98383A` | 1 |

### `assets/sprites/decor/decor_target.png`（8 种越界色）

| hex | 像素数 |
| --- | --- |
| `#C4A86C` | 388 |
| `#E8ECF4` | 354 |
| `#98383A` | 168 |
| `#000000` | 167 |
| `#1A1420` | 144 |
| `#5C3E28` | 52 |
| `#78684A` | 33 |
| `#6E282C` | 14 |

### `assets/sprites/decor/decor_tent.png`（11 种越界色）

| hex | 像素数 |
| --- | --- |
| `#7E4232` | 1343 |
| `#A86046` | 785 |
| `#000000` | 680 |
| `#3A201E` | 578 |
| `#1A1420` | 280 |
| `#BA7052` | 119 |
| `#844434` | 116 |
| `#5C3E28` | 67 |
| `#98383A` | 60 |
| `#BAA884` | 58 |
| `#5C3A2C` | 47 |

### `assets/sprites/decor/decor_tree.png`（9 种越界色）

| hex | 像素数 |
| --- | --- |
| `#2E5430` | 572 |
| `#44743E` | 352 |
| `#000000` | 328 |
| `#1C3622` | 220 |
| `#1A1420` | 198 |
| `#5C3E28` | 53 |
| `#7C5634` | 33 |
| `#9E7446` | 22 |
| `#60944E` | 7 |

### `assets/sprites/decor/forest_floor.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#345832` | 955 |
| `#4A743E` | 40 |
| `#42444E` | 16 |
| `#243E28` | 13 |

### `assets/sprites/decor/forest_hedge.png`（6 种越界色）

| hex | 像素数 |
| --- | --- |
| `#2E5430` | 401 |
| `#44743E` | 362 |
| `#5C3E28` | 124 |
| `#1C3622` | 122 |
| `#60944E` | 13 |
| `#7C5634` | 2 |

### `assets/sprites/decor/gate_closed.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#7C5634` | 1162 |
| `#5C3E28` | 653 |
| `#565460` | 369 |
| `#34303A` | 208 |
| `#1A1420` | 146 |

### `assets/sprites/items/icon_armor_bard_arm.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6A4FA8` | 92 |
| `#1B1226` | 52 |
| `#E8C860` | 32 |
| `#3A2A60` | 24 |
| `#A98BDA` | 8 |

### `assets/sprites/items/icon_armor_bard_chest.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6A4FA8` | 146 |
| `#1B1226` | 64 |
| `#E8C860` | 36 |
| `#3A2A60` | 36 |
| `#A98BDA` | 16 |

### `assets/sprites/items/icon_armor_bard_foot.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6A4FA8` | 89 |
| `#1B1226` | 62 |
| `#3A2A60` | 28 |
| `#E8C860` | 21 |
| `#A98BDA` | 11 |

### `assets/sprites/items/icon_armor_bard_glasses.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#1B1226` | 98 |
| `#6A4FA8` | 66 |
| `#A98BDA` | 10 |
| `#E8C860` | 8 |

### `assets/sprites/items/icon_armor_bard_hand.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6A4FA8` | 144 |
| `#1B1226` | 66 |
| `#E8C860` | 24 |
| `#3A2A60` | 20 |
| `#A98BDA` | 6 |

### `assets/sprites/items/icon_armor_bard_helmet.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6A4FA8` | 136 |
| `#1B1226` | 76 |
| `#E8C860` | 30 |
| `#3A2A60` | 20 |
| `#A98BDA` | 4 |

### `assets/sprites/items/icon_armor_bard_hips.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6A4FA8` | 90 |
| `#1B1226` | 72 |
| `#E8C860` | 36 |
| `#3A2A60` | 32 |
| `#A98BDA` | 20 |

### `assets/sprites/items/icon_armor_bard_leg.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6A4FA8` | 80 |
| `#1B1226` | 56 |
| `#E8C860` | 36 |
| `#3A2A60` | 16 |
| `#A98BDA` | 8 |

### `assets/sprites/items/icon_armor_bard_mask.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6A4FA8` | 108 |
| `#1B1226` | 82 |
| `#3A2A60` | 40 |
| `#E8C860` | 18 |

### `assets/sprites/items/icon_armor_forged_arm.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#8A8F98` | 92 |
| `#22252B` | 52 |
| `#D8DEE8` | 32 |
| `#4A4E56` | 24 |
| `#C0C6D0` | 8 |

### `assets/sprites/items/icon_armor_forged_chest.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#8A8F98` | 146 |
| `#22252B` | 64 |
| `#D8DEE8` | 36 |
| `#4A4E56` | 36 |
| `#C0C6D0` | 16 |

### `assets/sprites/items/icon_armor_forged_foot.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#8A8F98` | 89 |
| `#22252B` | 62 |
| `#4A4E56` | 28 |
| `#D8DEE8` | 21 |
| `#C0C6D0` | 11 |

### `assets/sprites/items/icon_armor_forged_glasses.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#22252B` | 98 |
| `#8A8F98` | 66 |
| `#C0C6D0` | 10 |
| `#D8DEE8` | 8 |

### `assets/sprites/items/icon_armor_forged_hand.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#8A8F98` | 144 |
| `#22252B` | 66 |
| `#D8DEE8` | 24 |
| `#4A4E56` | 20 |
| `#C0C6D0` | 6 |

### `assets/sprites/items/icon_armor_forged_helmet.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#8A8F98` | 136 |
| `#22252B` | 76 |
| `#D8DEE8` | 30 |
| `#4A4E56` | 20 |
| `#C0C6D0` | 4 |

### `assets/sprites/items/icon_armor_forged_hips.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#8A8F98` | 90 |
| `#22252B` | 72 |
| `#D8DEE8` | 36 |
| `#4A4E56` | 32 |
| `#C0C6D0` | 20 |

### `assets/sprites/items/icon_armor_forged_leg.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#8A8F98` | 80 |
| `#22252B` | 56 |
| `#D8DEE8` | 36 |
| `#4A4E56` | 16 |
| `#C0C6D0` | 8 |

### `assets/sprites/items/icon_armor_forged_mask.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#8A8F98` | 108 |
| `#22252B` | 82 |
| `#4A4E56` | 40 |
| `#D8DEE8` | 18 |

### `assets/sprites/items/icon_armor_goblin_arm.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#4E8C3A` | 92 |
| `#15260F` | 52 |
| `#C8874A` | 32 |
| `#2A4E22` | 24 |
| `#86C46A` | 8 |

### `assets/sprites/items/icon_armor_goblin_chest.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#4E8C3A` | 146 |
| `#15260F` | 64 |
| `#C8874A` | 36 |
| `#2A4E22` | 36 |
| `#86C46A` | 16 |

### `assets/sprites/items/icon_armor_goblin_foot.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#4E8C3A` | 89 |
| `#15260F` | 62 |
| `#2A4E22` | 28 |
| `#C8874A` | 21 |
| `#86C46A` | 11 |

### `assets/sprites/items/icon_armor_goblin_glasses.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#15260F` | 98 |
| `#4E8C3A` | 66 |
| `#86C46A` | 10 |
| `#C8874A` | 8 |

### `assets/sprites/items/icon_armor_goblin_hand.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#4E8C3A` | 144 |
| `#15260F` | 66 |
| `#C8874A` | 24 |
| `#2A4E22` | 20 |
| `#86C46A` | 6 |

### `assets/sprites/items/icon_armor_goblin_helmet.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#4E8C3A` | 136 |
| `#15260F` | 76 |
| `#C8874A` | 30 |
| `#2A4E22` | 20 |
| `#86C46A` | 4 |

### `assets/sprites/items/icon_armor_goblin_hips.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#4E8C3A` | 90 |
| `#15260F` | 72 |
| `#C8874A` | 36 |
| `#2A4E22` | 32 |
| `#86C46A` | 20 |

### `assets/sprites/items/icon_armor_goblin_leg.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#4E8C3A` | 80 |
| `#15260F` | 56 |
| `#C8874A` | 36 |
| `#2A4E22` | 16 |
| `#86C46A` | 8 |

### `assets/sprites/items/icon_armor_goblin_mask.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#4E8C3A` | 108 |
| `#15260F` | 82 |
| `#2A4E22` | 40 |
| `#C8874A` | 18 |

### `assets/sprites/items/icon_armor_ninja_arm.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#232733` | 92 |
| `#0B0C11` | 52 |
| `#C2453F` | 32 |
| `#14161F` | 24 |
| `#4C5566` | 8 |

### `assets/sprites/items/icon_armor_ninja_chest.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#232733` | 146 |
| `#0B0C11` | 64 |
| `#C2453F` | 36 |
| `#14161F` | 36 |
| `#4C5566` | 16 |

### `assets/sprites/items/icon_armor_ninja_foot.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#232733` | 89 |
| `#0B0C11` | 62 |
| `#14161F` | 28 |
| `#C2453F` | 21 |
| `#4C5566` | 11 |

### `assets/sprites/items/icon_armor_ninja_glasses.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#0B0C11` | 98 |
| `#232733` | 66 |
| `#4C5566` | 10 |
| `#C2453F` | 8 |

### `assets/sprites/items/icon_armor_ninja_hand.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#232733` | 144 |
| `#0B0C11` | 66 |
| `#C2453F` | 24 |
| `#14161F` | 20 |
| `#4C5566` | 6 |

### `assets/sprites/items/icon_armor_ninja_helmet.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#232733` | 136 |
| `#0B0C11` | 76 |
| `#C2453F` | 30 |
| `#14161F` | 20 |
| `#4C5566` | 4 |

### `assets/sprites/items/icon_armor_ninja_hips.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#232733` | 90 |
| `#0B0C11` | 72 |
| `#C2453F` | 36 |
| `#14161F` | 32 |
| `#4C5566` | 20 |

### `assets/sprites/items/icon_armor_ninja_leg.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#232733` | 80 |
| `#0B0C11` | 56 |
| `#C2453F` | 36 |
| `#14161F` | 16 |
| `#4C5566` | 8 |

### `assets/sprites/items/icon_armor_ninja_mask.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#232733` | 108 |
| `#0B0C11` | 82 |
| `#14161F` | 40 |
| `#C2453F` | 18 |

### `assets/sprites/items/icon_armor_plain_arm.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6E7480` | 92 |
| `#1C1F24` | 52 |
| `#9AA0AC` | 32 |
| `#3E434C` | 24 |
| `#8E94A0` | 8 |

### `assets/sprites/items/icon_armor_plain_chest.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6E7480` | 146 |
| `#1C1F24` | 64 |
| `#9AA0AC` | 36 |
| `#3E434C` | 36 |
| `#8E94A0` | 16 |

### `assets/sprites/items/icon_armor_plain_foot.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6E7480` | 89 |
| `#1C1F24` | 62 |
| `#3E434C` | 28 |
| `#9AA0AC` | 21 |
| `#8E94A0` | 11 |

### `assets/sprites/items/icon_armor_plain_glasses.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#1C1F24` | 98 |
| `#6E7480` | 66 |
| `#8E94A0` | 10 |
| `#9AA0AC` | 8 |

### `assets/sprites/items/icon_armor_plain_hand.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6E7480` | 144 |
| `#1C1F24` | 66 |
| `#9AA0AC` | 24 |
| `#3E434C` | 20 |
| `#8E94A0` | 6 |

### `assets/sprites/items/icon_armor_plain_helmet.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6E7480` | 136 |
| `#1C1F24` | 76 |
| `#9AA0AC` | 30 |
| `#3E434C` | 20 |
| `#8E94A0` | 4 |

### `assets/sprites/items/icon_armor_plain_hips.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6E7480` | 90 |
| `#1C1F24` | 72 |
| `#9AA0AC` | 36 |
| `#3E434C` | 32 |
| `#8E94A0` | 20 |

### `assets/sprites/items/icon_armor_plain_leg.png`（5 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6E7480` | 80 |
| `#1C1F24` | 56 |
| `#9AA0AC` | 36 |
| `#3E434C` | 16 |
| `#8E94A0` | 8 |

### `assets/sprites/items/icon_armor_plain_mask.png`（4 种越界色）

| hex | 像素数 |
| --- | --- |
| `#6E7480` | 108 |
| `#1C1F24` | 82 |
| `#3E434C` | 40 |
| `#9AA0AC` | 18 |

## 调色板（解析自 `scripts/data/palette.gd`，42 色）

| 常量 | RGB | hex |
| --- | --- | --- |
| `BG` | 15,18,26 | `#0F121A` |
| `OUTLINE` | 11,14,23 | `#0B0E17` |
| `TERRAIN_DARK` | 26,31,46 | `#1A1F2E` |
| `TERRAIN_MID` | 42,49,69 | `#2A3145` |
| `TERRAIN_LIGHT` | 74,84,116 | `#4A5474` |
| `PLAYER_DARK` | 26,78,134 | `#1A4E86` |
| `PLAYER_MID` | 89,184,255 | `#59B8FF` |
| `PLAYER_LIGHT` | 155,220,255 | `#9BDCFF` |
| `PLAYER_HILIGHT` | 234,246,255 | `#EAF6FF` |
| `ENEMY_DARK` | 110,26,40 | `#6E1A28` |
| `ENEMY_MID` | 230,89,107 | `#E6596B` |
| `ENEMY_LIGHT` | 255,138,152 | `#FF8A98` |
| `ENEMY_EYE` | 255,216,77 | `#FFD84D` |
| `BULLET_MAIN` | 255,224,102 | `#FFE066` |
| `BULLET_ALT` | 255,140,90 | `#FF8C5A` |
| `PORTAL_DARK` | 43,26,94 | `#2B1A5E` |
| `PORTAL_MID` | 91,55,192 | `#5B37C0` |
| `PORTAL_LIGHT` | 154,123,255 | `#9A7BFF` |
| `HIT_WHITE` | 255,255,255 | `#FFFFFF` |
| `HIT_GOLD` | 255,176,58 | `#FFB03A` |
| `HIT_ORANGE` | 255,107,44 | `#FF6B2C` |
| `SKIN_DARK` | 140,74,60 | `#8C4A3C` |
| `SKIN_MID` | 201,123,98 | `#C97B62` |
| `SKIN_LIGHT` | 240,180,154 | `#F0B49A` |
| `SKIN_HI` | 242,196,172 | `#F2C4AC` |
| `SKIN_FACE_HI` | 242,145,117 | `#F29175` |
| `SKIN_FACE_MID` | 238,147,131 | `#EE9383` |
| `SKIN_FACE_DEEP` | 235,174,142 | `#EBAE8E` |
| `SKIN_FACE_BASE` | 253,154,90 | `#FD9A5A` |
| `HAIR_LIGHT` | 253,173,90 | `#FDAD5A` |
| `HAIR_HI` | 255,244,222 | `#FFF4DE` |
| `GOBLIN_Y_HI` | 163,200,64 | `#A3C840` |
| `GOBLIN_Y_MID` | 120,163,48 | `#78A330` |
| `GOBLIN_D_MID` | 41,88,45 | `#29582D` |
| `GOBLIN_D_LOW` | 23,53,30 | `#17351E` |
| `STEEL_DARK` | 52,64,86 | `#344056` |
| `STEEL_MID` | 110,126,156 | `#6E7E9C` |
| `STEEL_LIGHT` | 177,192,215 | `#B1C0D7` |
| `STEEL_HI` | 222,229,239 | `#DEE5EF` |
| `FACE_HI` | 249,229,219 | `#F9E5DB` |
| `FACE_MID` | 245,204,181 | `#F5CCB5` |
| `FACE_SHADOW` | 233,177,152 | `#E9B198` |

## 说明

- **网格对齐**列的三条判据：① 半透明像素（`0<alpha<255`）必须 **= 0**（§二 禁止抗锯齿/羽化）；
  ② 用色数 ≤ **48**（§六，`D-66`；可用 `--palette-limit` 改）；③ 越界色 = **0**（所有像素取自 `palette.gd`）。
- **⚠ 的含义**：尺寸无预算条目 / 图上找不到描边色 `#0B0E17` / 出现纯黑 `#000000`（不阻塞，但需人工确认）。
- **❌ 的含义**：半透明 > 0、用色 > 上限、有越界色、或尺寸 ≠ §三 预算 —— **AI 直出图会大面积落在这一档**。
- 判定值（Hurtbox）**只读**自 `scenes/*.tscn`；本脚本不修改任何场景或素材。

## 偏离登记（本脚本发现、人工确认后留档，不计入 ❌）

| 资产 | 偏离项 | 处置与理由 |
| --- | --- | --- |
| `tile_floor` / `tile_wall_top` / `tile_crate_top` | 无 `#0B0E17` 描边 | **合规，非偏离**：地板满幅平铺无轮廓；§7.7.6 第 6 条明令顶面**不得画外沿轮廓**（否则平铺出内部黑缝） |
| `weapon_katana_held` / `weapon_pistol_held` / `weapon_smg_held` / `weapon_shotgun_held` | 无 `#0B0E17` 描边（§十二 检查清单第 4 条） | ⚠ **已登记的风格偏离**：① 刀是已冻结的交付物（md5 `9c5966e04448`）；② 枪必须与刀同族，单给枪加描边会让枪比刀重一档；③ 描边会把包围盒外扩 1px ⇒ 枪口从 +29 变 +30，**破掉「枪口 = `muzzle_offset` − 1」**（§7.8.5 长度铁律）。**修复需组长决策**（要描边就得重定长度基准） |
| `spr_player` / `spr_enemy_ranged` / `fx_muzzle` | 逐帧格子的左右留白不严格对等（`|Δ|` 1~6px） | **合规**：动画的 sway/位移是刻意的（§十三 有「用满像素预算」的前例），不是锚点错误 |

## AI 直出 readiness（本表的用途：判定「AI 输出要过几道后处理」）

| 硬约束 | 现有 24 张 | AI 直出（预期） | 必须的后处理 |
| --- | --- | --- | --- |
| 半透明像素（`0<alpha<255`）**= 0** | **24/24 达标（全 0）** | ❌ 抗锯齿/软边必然产生成千上万个中间 alpha | **阈值化**（`alpha>=128 → 255`，否则 `0`，禁用双线性缩放） |
| 用色数 **≤ 24** | **24/24 达标（2~6 色）** | ❌ 扩散模型单图通常数千~数万色 | **中位切分/八叉树量化到调色板**（最好直接映射到 `palette.gd` 的 21 色） |
| 越界色 **= 0**（全部命中 `palette.gd`） | **24/24 达标** | ❌ 同上 | 量化 + **最近色映射**（不是取整到 24 色，而是映射到那 21 个具体色） |
| 画布尺寸 = §三 每类预算（12 的倍数 / 32 的倍数 / 精确 16·24·40·48 等） | **24/24 达标** | ❌ 常见 512/1024 方图，且**不信「我要 40×14」** | **最近邻裁剪/缩放到精确尺寸**（缩放会引入插值 ⇒ 必须 `NEAREST`） |
| 描边 `#0B0E17` 1px | 20/24 达标（4 件手持武器为登记偏离） | ❌ 无描边概念 | 轮廓检测 + 描边，或**改成「内部高对比分界」**（本工程现有做法） |
| 判定 ≤ 视觉（`D-28`） | **3/3 达标**（77.8% / 97.0% / 100.0%） | ❌ 生成物与碰撞体无关 | 尺寸定稿后**按 §3.1 反算判定**（判定 = 视觉 × 78% 或该实体既定值） |
| 锚点 = 节点原点（中心 / 挂点） | 24/24 有明确锚点口径 | ❌ 生成图不知道「节点原点」在哪 | **每张图人工/脚本指定锚点**（手持武器=挂点 (8,4)） |

> **结论**：AI 直出图**必然**在「半透明 = 0」「用色 ≤ 24」「越界色 = 0」「精确尺寸」「锚点」五项上全线失败 ——
> 这不是「选更好的模型」能解决的，而是**任何像素级确定的管线都必须有的后处理**。
> 换句话说：**「哪个 AI 最好」不如「后处理链够不够硬」** —— 后处理链固定后，各家模型的差异只剩「剪影/构图好不好看」。
