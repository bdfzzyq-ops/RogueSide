# 交接卡（HANDOFF）—— 2026-12-06

> 本卡由 lead 在「上下文已满」时写入，供下一个会话接替。工程事实以 `.team/STATE.md` 为准，本卡只回答「从哪里接着做」。

## 一、唯一待办：把项目发到 GitHub（用户原话「将本项目发到github上」）

### 现状（已核实）
- `D:\Project\Game` **还不是 git 仓库**（`git rev-parse` → not a git repository）。
- `git 2.56.0.windows.2` 可用；**`gh` CLI 未安装**（`Get-Command gh` 为空）⇒ 创建远端仓库 + push 缺认证，这是唯一卡点。
- `.gitignore` 已存在但**太薄**（只有 4 行：`.env.local` / `.env` / `AI-raw/`），缺 Godot 忽略项。

### 给下一个会话的完整步骤
1. **补 `.gitignore`**（在现有 4 行之后追加）：
   ```
   # Godot（导入缓存 / 出包产物 / 日志）
   .godot/
   build/
   .team/tools/_*.log
   *.tmp
   ```
   ⚠ `build/` 里有 exe 123 MB + zip 52 MB，**必须排除**，否则仓库被撑爆。
2. `git init` → `git add -A` → `git commit -m "RogueSide Godot 4.7 初始提交"`。
   - 提交前自查 `git status --short`：**不应出现** `.godot/`、`build/`、`.team/tools/_*.log`。
3. 建远端 + push（**二选一**，都要先问用户账号/仓库名/公开私有）：
   - 方案 A：`winget install GitHub.cli` → `gh auth login` → `gh repo create <名字> --source=. --push`（默认 private，公开要加 `--public`）。
   - 方案 B：用户在 github.com 手建空仓库 → `git remote add origin https://github.com/<user>/<repo>.git` → 用 PAT 或 SSH 推。
   ⛔ 仓库名 / 公开私有 / 归属账号**必须问用户**，不要自行决定。

## 二、当前工程状态（截至 2026-10-25，均已落盘）

- 权威全量基线：**`lead221`（`-FixedFps 60`）= 3085 / 0 / PASS / EXIT=0**（`.team/tools/_lead221_full.log`）。
- 本会话已完成 **D-327 ~ D-332**：
  | D | 内容 |
  | --- | --- |
  | D-327 | 奥术手套修复（`arcane_combo` 数据驱动 + 三连发改逐颗连发 0.055s） |
  | D-328 | 法球环松手瞬间朝最近敌人 |
  | D-329 | Windows 试玩包重打（exe 123,694,632 B / zip 51,677,808 B） |
  | D-330 | 所有武器弹体专属贴图（14 PNG + `WeaponLibrary.BULLET_TEXTURES`） |
  | D-331 | 出包规则：只在用户点名「打包 / 出包 / 要个包」时才打，改完代码/素材不自动跟包 |
  | D-332 | 每把武器独有攻击音效（23 wav + `WeaponLibrary.ATTACK_SFX` + `WeaponData.melee_sfx`） |
- 分项：g09 204/0、g10 761/0。

## 三、待用户拍板 / 跨会话待办

- **Q105~Q108**（本轮自定口径，等用户确认；基本都是改一个常量/文件的事）。
- **`Design/18 §7` 需设计侧补登记 23 个新音效 key**（`Design/` 归设计会话，lead 不代改）。
- PixelLab 余额 326、暂停线 300（本轮未消耗）。

## 四、纪律速查（照做，别重新发明）

- 跑测试唯一命令：`pwsh -NoProfile -File .team/tools/freeze-run.ps1 -Tag leadNNN -FixedFps 60`；单组加 `-Group gNN`；新增 png/wav 时加 `-Import`。
- 改 `.gd` 一律用 python 补丁脚本（`assert s.count(old)==1` + 保留 CRLF）；python 在 `C:\Users\bdfzz\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe`（跑前设 `PYTHONIOENCODING=utf-8`）。
- 改完 `.gd` 先 `--check-only --script res://...`；`Identifier not found: App` 是已知假报（`--script` 通道不注册 autoload），忽略。同一时刻只跑一个 Godot 实例。
- 引用任何数字前先看文件 mtime；写入前重读目标文件；`.team/STATE|BOARD|INTERFACE|DECISIONS` 组长独占写。
- 出包按 D-331：用户不点名就不打。
