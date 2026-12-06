# 截图目录

存放游戏运行截图，**不要放在工程根目录** —— 根目录下的图片会被 Godot 当成资源导入，每张图都会生成一个 `.import` 文件，污染资源管线。

本目录下的 `.gdignore` 文件让 Godot 完全跳过这里，所以放多少张图都不会被导入。

## 生成截图

```powershell
D:\Godot\Godot_console.exe --path "D:\Project\Game" res://tests\preview_shot.tscn
```

尺寸 = 窗口尺寸（默认 1280×720）。用 Godot 自己截视口，不受 Windows 显示缩放影响。

## 文件

| 文件名 | 内容 |
| --- | --- |
| `preview.png` | 游侠 + 手枪：自动瞄准锁定 + 子弹飞行 + 屏外敌人指示器 |
| `melee.png` | 武士 + 武士刀：近战刀光 + 命中闪白 |
| `<功能名>.png` | 针对某个功能的对照图，按需新增 |
