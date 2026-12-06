import io, os

ROOT = r'D:\Project\Game'


def app(rel, text):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    nl = '\r\n' if '\r\n' in s else '\n'
    s = s.rstrip('\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s + nl + nl + text.replace('\n', nl) + nl)
    print('appended', rel)


d239 = """## D-239 · 2026-10-23 · 可导出 Windows demo（单文件 exe）

**用户口径 2026-10-23**：「能不能导出demo，就是能直接双击安装的那种文件，或者demo上架steam」

**这里做了什么**：把「导出」从「没有导出配置、没有导出模板」变成**能产出一个双击即玩的单文件**。
- 新增 `export_presets.cfg`（此前工程**没有**这个文件）——preset 名 `Windows Demo`，平台 Windows Desktop，x86_64，`embed_pck=true`（exe 与 pck 合并，⛔ 不要关：关了会变成 exe + pck 两个文件，少拷一个就不能玩）。
- 过滤器：`export_filter="all_resources"`，排除 `AI-raw/*, AI-post/*, screenshots/*, .team/*, Design/*, tests/*, tools/*`（证据链与测试不进包）。
- 导出模板：Godot 4.7.2 的模板**本机原本为空**（`%APPDATA%/Godot/export_templates` 0 字节）。用 HTTP Range 只从官方 tpz 里取 `windows_release_x86_64.exe` / `windows_debug_x86_64.exe`（各约 100MB，全量 tpz 1.19GB），落在 `4.7.2.stable/`。
- 产物：`D:\\Project\\Game\\build\\RogueSide-demo.exe`（123.5 MB，单文件，双击即开）。
- 冒烟：`RogueSide-demo.exe --headless --quit-after 120` ⇒ 退出码 0、0 条 SCRIPT ERROR / Parse Error（日志里 `user://logs` 打不开是无害的，测试机没有该目录）。

**⛔ 刻意不做 / 说明**：①「安装程序」（Inno Setup / NSIS）没做——那需要额外安装打包器，且 demo 单文件已经能双击；②Steam 上架没做——需要 Steamworks SDK + appid + SteamPipe depot + Steam Direct 100 美元，且 **需填报 AI 生成内容披露**（本作角色/敌人美术来自 PixelLab）；③不做自动更新/启动器。
"""
app('.team/DECISIONS.md', d239)

st = """## §91 · 2026-10-23 · 可导出 Windows demo（D-239）

| 项 | 事实 | 锚 |
| --- | --- | --- |
| 1 | 工程此前无 `export_presets.cfg`，也无导出模板 ⇒ 无法导出 | `export_presets.cfg`（新） |
| 2 | preset `Windows Demo`：Windows Desktop / x86_64 / `embed_pck=true` / 排除 `AI-raw, AI-post, screenshots, .team, Design, tests, tools` | `export_presets.cfg` |
| 3 | 模板按需取：只从官方 tpz 抽 `windows_release_x86_64.exe` + `windows_debug_x86_64.exe` 到 `%APPDATA%/Godot/export_templates/4.7.2.stable/` | `.team/tools/_fetch_templates.py` |
| 4 | 产物：`build/RogueSide-demo.exe` 123.5 MB 单文件，双击即玩 | `build/RogueSide-demo.exe` |
| 5 | 冒烟：`--headless --quit-after 120` 退出码 0，SCRIPT ERROR / Parse Error 均为 0 | `.team/tools/_demo_smoke.log` |
| 6 | 未做：安装包（Inno/NSIS）、Steam 上架（SDK/appid/SteamPipe/100 美元/AI 披露） | — |
"""
app('.team/STATE.md', st)
