status: done
task: task-1
at: 2026-10-08 23:24
role: 架构
note: C33/C32/C28 接口评审完成（零改码；行号基准 23:22:57）。关键结论——C33 已由 T6 落盘且反向旋转补偿正确（visual_height.gd:250-262；player.gd:116 只抬 Gun/MeleeArc）；C32 的 limit_smoothed=true 已在 main.tscn:39 + game.gd:733 落盘，四角断言在 auto_test.gd:1638-1710，允许区间 x∈[320,544] y∈[180,364]；C28 程序侧未接线（arena_floor.gd:24-26 仍指旧贴图，最小改动面=1 文件）。产出 11 条「改 X→影响 Y」+ 8 条对外需求；未写任何 scripts/scenes/tests。
