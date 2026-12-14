# 交接卡（HANDOFF）—— 2026-12-06（GitHub 发布已完成）

> 本卡由 lead 维护，回答「从哪里接着做」。工程事实以 `.team/STATE.md` 为准。

## 一、✅ 已完成：把项目发到 GitHub（用户原话「将本项目发到github上」）

**仓库**：https://github.com/bdfzzyq-ops/RogueSide （PUBLIC，账号 `bdfzzyq-ops`，默认分支 `main`）

### 落地明细（2026-12-06 19:2x）
| 步骤 | 结果 |
| --- | --- |
| `.gitignore` 重写 | 排除 `.godot/`、`build/`（exe 118 MB）、`.team/tools/*.log`（827 个 / 68 MB）、`AI-raw/`、`.env.local`、`*.bak*`、`Record/` |
| `git init -b main` + 首提交 | `3caca7d` · 2796 文件 / 31.9 MB |
| README 重写 | `c924010` · 章节逐条对齐 `project.godot`（16 输入动作、640×360、`res://scenes/main_menu.tscn`）与实测（29 组 / 3085 项） |
| 忽略收尾 | 13 个 `*.bak` 取消跟踪；`Record/`（→ `Design/` 的 NTFS 目录联接）取消跟踪，避免同一批文档提交两份 |
| 推送 | `git push origin main` → `c924010`，本地/远端 `rev-parse` 一致 |
| 仓库元信息 | description + topics（godot / godot4 / roguelike / pixel-art / top-down / gamedev） |

**当前库内**：2753 文件 / 2 commits / 无 `.env.local`、无 `AI-raw/`、无 `build/`、无日志。
**工具**：`gh` 便携版装在 `%LOCALAPPDATA%\Programs\gh\bin\gh.exe`（未装 winget 包、未进 PATH）；登录态来自既有 keyring（`bdfzzyq-ops`，scopes：repo / gist / read:org / delete_repo）。

### 后续发版套路（照抄）
```powershell
$gh = "$env:LOCALAPPDATA\Programs\gh\bin\gh.exe"
cd 'D:\Project\Game'
git add -A; git commit -m "<说明>"; git push origin main
# 需要发 release 时：
& $gh release create v0.1.0 build/RogueSide-demo.zip --title "..." --notes "..."
```
⚠ 出包仍按 **D-331**：用户不点名「打包 / 出包」就不打。`build/` 不入库，要发 demo 走 `gh release` 上传资产。

## 二、当前工程状态（截至 2026-10-25，均已落盘）

- 权威全量基线：**`lead221`（`-FixedFps 60`）= 3085 / 0 / PASS / EXIT=0**（`.team/tools/_lead221_full.log`）。
- 本会话完成 **D-327 ~ D-332**：
  | D | 内容 |
  | --- | --- |
  | D-327 | 奥术手套修复（`arcane_combo` 数据驱动 + 三连发改逐颗连发 0.055s） |
  | D-328 | 法球环松手瞬间朝最近敌人 |
  | D-329 | Windows 试玩包重打（exe 123,694,632 B / zip 51,677,808 B） |
  | D-330 | 所有武器弹体专属贴图（14 PNG + `WeaponLibrary.BULLET_TEXTURES`） |
  | D-331 | 出包规则：只在用户点名「打包 / 出包 / 要个包」时才打 |
  | D-332 | 每把武器独有攻击音效（23 wav + `WeaponLibrary.ATTACK_SFX` + `WeaponData.melee_sfx`） |
- 分项：g09 204/0、g10 761/0。

## 三、待用户拍板 / 跨会话待办

- **Q105~Q108**（本轮自定口径，等用户确认；基本都是改一个常量/文件的事）。
- **`Design/18 §7` 需设计侧补登记 23 个新音效 key**（`Design/` 归设计会话，lead 不代改）。
- 仓库无 `LICENSE`（要不要开源授权、用哪种，等用户拍板）。
- PixelLab 余额 326、暂停线 300（本轮未消耗）。

## 四、纪律速查（照做，别重新发明）

- 跑测试唯一命令：`pwsh -NoProfile -File .team/tools/freeze-run.ps1 -Tag leadNNN -FixedFps 60`；单组加 `-Group gNN`；新增 png/wav 时加 `-Import`。
- 改 `.gd` 一律用 python 补丁脚本（`assert s.count(old)==1` + 保留 CRLF）；python 在 `C:\Users\bdfzz\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe`（跑前设 `PYTHONIOENCODING=utf-8`）。
- 改完 `.gd` 先 `--check-only --script res://...`；`Identifier not found: App` 是已知假报（`--script` 通道不注册 autoload），忽略。同一时刻只跑一个 Godot 实例。
- 引用任何数字前先看文件 mtime；写入前重读目标文件；`.team/STATE|BOARD|INTERFACE|DECISIONS` 组长独占写。
- 出包按 D-331：用户不点名就不打。
- ⚠ **`Record/` 是 → `Design/` 的目录联接**：已进 `.gitignore`，别再用 `git add Record/...` 把它加回来。

## 五、备份与恢复（2026-12-14，用户「我可能要失去所有本地数据」）

**备份已挂在 GitHub 私有仓库**：<https://github.com/bdfzzyq-ops/RogueSide-Backup>（private）
Release `v2026-12-14-1` 四个资产（本地 sha256 已与 GitHub digest 逐个比对一致）：

| 资产 | 大小 | 内容 |
| --- | --- | --- |
| `RogueSide-full-2026-12-14.zip` | 140.4 MB / 5201 项 | **全量**：源码 + 场景 + 测试 + `assets/` + `AI-raw/` + `AI-post/` + `Design/` + `原图-*` + `.team/`（含 827 个测试日志）+ `build/`（含 118 MB exe）+ `tools/` + **`.env.local`（PixelLab key 真值）** |
| `RogueSide-demo-win64.zip` | 49.3 MB | 可直接运行的出包 |
| `RogueSide-public-197ea0a.bundle` | 18.7 MB | 公开仓库完整 git 历史（`git clone <bundle>` 已演习：HEAD=`197ea0a…`、3 commit、2753 文件） |
| `RogueSide-saves-2026-12-14.zip` | 10.7 MB | Godot 存档 `%APPDATA%\Godot\app_userdata\RogueSide`（save/settings + 备份 + 损坏样本） |

**为什么这么切**：`build/RogueSide-demo.exe` 118 MB 超 GitHub 单文件 100 MB 硬限 ⇒ 进不了 git，只能走 Release；
`.env.local` 绝不进 git（密钥进历史就擦不掉）⇒ 只放在私有仓库的 Release 资产里。

**恢复（新机器）**：`Expand-Archive` 全量 zip 到 `D:\Project\Game` → `git init` + `remote add origin` + `fetch` + `reset --hard origin/main` →
`& 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' --import`（新增 `class_name` 后必须扫，见 D-38）→ 跑 `res://tests/auto_test.tscn` 确认。
存档解压回 `%APPDATA%\Godot\app_userdata\`。详版步骤见私有仓库 `README.md`。

**打包口径**：`tar.exe -a -c -f ... -C D:\Project\Game --exclude=.git --exclude=.godot --exclude=Record --exclude=.dsh-im .`
（排 `.git`/`.godot` 缓存、排 `Record/` 目录联接防重复；无 7z，只用系统 tar；中文名解压验证正常，`.env.local` 与 `main_menu.tscn` 哈希逐个一致）。
**未备份**：`.godot/`（`--import` 重建）、Godot 编辑器缓存。`D:\Project` 下其它工程（ComfyUI 17.8 GB、whale-voice 19.5 GB 等）远超 GitHub 容量，不在本次范围。
