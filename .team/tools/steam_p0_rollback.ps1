# =============================================================================
# 【task-41 / D-133】Steam P0 **回滚脚本**（装坏了就把工程还原到装之前）
# =============================================================================
# 用法（⚠ 先读 `.team/tools/steam_p0_install.md`）：
#     pwsh -NoProfile -File .team/tools/steam_p0_rollback.ps1                 # 只删 addons/godotsteam（推荐）
#     pwsh -NoProfile -File .team/tools/steam_p0_rollback.ps1 -WithAppIdFile  # 连 steam_appid.txt 一起删
#     pwsh -NoProfile -File .team/tools/steam_p0_rollback.ps1 -DryRun         # 只看它会做什么
#
# 回滚 = ①删插件目录 ②核 hash 清单回到基线 ③再跑一次全量确认（脚本会打印该命令）
param(
    [switch]$WithAppIdFile,
    [switch]$DryRun
)
$ErrorActionPreference = "Stop"
$root = "D:\Project\Game"

# ⛔ 删除前**必须**验证绝对路径就是要删的那个（不信任任何计算出来的路径）
$targets = @()
$addonDir = Join-Path $root "addons\godotsteam"
if ($addonDir -ne "D:\Project\Game\addons\godotsteam") { Write-Output "❌ 路径校验失败：$addonDir"; exit 9 }
if (Test-Path $addonDir) { $targets += $addonDir }
if ($WithAppIdFile) {
    $appid = Join-Path $root "steam_appid.txt"
    if ($appid -ne "D:\Project\Game\steam_appid.txt") { Write-Output "❌ 路径校验失败：$appid"; exit 9 }
    if (Test-Path $appid) { $targets += $appid }
}

if ($targets.Count -eq 0) {
    $extra = ""
    if ($WithAppIdFile) { $extra = "；steam_appid.txt 也不存在" }
    Write-Output "ℹ 没有要删的目标（addons\godotsteam 不存在$extra）⇒ 工程已是'未安装'状态"
} else {
    foreach ($t in $targets) {
        Write-Output "→ 将删除：$t"
        if (-not $DryRun) { Remove-Item -LiteralPath $t -Recurse -Force; Write-Output "  已删除=$(-not (Test-Path $t))" }
    }
}

# 顺带清掉**可能残留的空 addons/ 目录**（Godot 会忽略空目录；留着也无害）
$addonsRoot = Join-Path $root "addons"
if ((Test-Path $addonsRoot) -and -not $DryRun) {
    $rest = Get-ChildItem -LiteralPath $addonsRoot -Force -ErrorAction SilentlyContinue
    if ($rest.Count -eq 0) { Remove-Item -LiteralPath $addonsRoot -Force; Write-Output "→ 空的 addons\ 也删了（本来不存在）" }
}

Write-Output ""
Write-Output "== 回滚后必须做的两步（脚本不代跑，避免与其它 Godot 实例撞车） =="
Write-Output "  1) 核内容级基线：pwsh -NoProfile -File .team/tools/steam_p0_hashes.ps1 -Verify"
Write-Output "  2) 全量回基线  ：& 'D:\Godot\Godot_console.exe' --headless --path '$root' res://tests/auto_test.tscn"
Write-Output "     期望：失败 0 + SCRIPT ERROR 0 + 退出码 0（基线项数见 .team/roles/code2.md §十八）"
Write-Output "  ⚠ 若 --import 之后 `.godot/` 有新缓存：它**不在** hash 清单范围（缓存 ≠ 事实文件），不用管。"
