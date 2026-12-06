status: done
task: 把项目发到 GitHub（用户原话「将本项目发到github上」）
at: 2026-12-06 19:30
role: lead
note: 仓库已上线 https://github.com/bdfzzyq-ops/RogueSide（PUBLIC，main，账号 bdfzzyq-ops）。① `.gitignore` 重写：排除 `.godot/`、`build/`（exe 118 MB）、`.team/tools/*.log`（827 个 / 68 MB）、`AI-raw/`、`.env.local`、`*.bak*`、`Record/`（→ `Design/` 的目录联接，防重复提交）。② 首提交 `3caca7d` 2796 文件 / 31.9 MB；README 重写 `c924010`（章节对齐 `project.godot`：16 输入动作、640×360、主场景 `res://scenes/main_menu.tscn`；测试口径按实测 29 组 / 3085 项）。③ 收尾：13 个 `*.bak` 取消跟踪 + `Record/` 取消跟踪 ⇒ 2753 文件 / 2 commits；`git rev-parse HEAD` 与 `origin/main` 一致。④ 仓库元信息：description + topics（godot / godot4 / roguelike / pixel-art / top-down / gamedev）。⑤ `gh` 用便携版 `%LOCALAPPDATA%\Programs\gh\bin\gh.exe`（未走 winget、未进 PATH），登录态复用既有 keyring。库内无 `.env.local` / `AI-raw/` / `build/` / 日志。未出包（D-331）。落档 `.team/HANDOFF.md`。
