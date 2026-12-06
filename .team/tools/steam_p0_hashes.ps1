# =============================================================================
# 【task-41 / D-133】Steam P0 装前/装后**存证**：hash 清单
# =============================================================================
# 为什么不用 `git status`：**本工作区没有 git**（`D:\Project\Game\.git` 不存在）⇒ 用**内容哈希**存证
#   （`AGENTS.md §7-6` 的教训：**mtime 会骗人，内容哈希不会**）。
#
# 用法：
#   1) 装之前快照（基线）：
#        pwsh -NoProfile -File .team/tools/steam_p0_hashes.ps1
#      ⇒ 写 `.team/tools/_steam_baseline_hashes.txt`（相对路径 + SHA256）
#   2) 回滚后**核对是否真的回到基线**：
#        pwsh -NoProfile -File .team/tools/steam_p0_hashes.ps1 -Verify
#      ⇒ 逐条报 `+新增 / -消失 / ~变更 / =不变`，并给出计数
#
# ⚠ 只读（`-Verify` 不写任何工程文件）；范围 = 工程的**事实文件**（脚本/场景/测试/配置/素材清单），
#   ⛔ 不含 `.godot/**`（缓存，`--import` 本来就会改它）与 `screenshots/**`（预览产物）。
param(
    [switch]$Verify
)
$ErrorActionPreference = "Stop"
$root = "D:\Project\Game"
$snap = Join-Path $root ".team\tools\_steam_baseline_hashes.txt"

# 要存证的范围（排除缓存/产物）—— 用**内容**说话
$includeDirs = @("scripts", "scenes", "tests", "tools", "addons", "assets")
$includeFiles = @("project.godot", ".gitignore")
$excludePatterns = @("\\.godot\\", "\\screenshots\\", "\\.team\\tools\\_", "\.import$")

function Get-Manifest {
    $rows = @{}
    foreach ($f in $includeFiles) {
        $p = Join-Path $root $f
        if (Test-Path $p) { $rows[$f] = (Get-FileHash $p -Algorithm SHA256).Hash }
    }
    foreach ($d in $includeDirs) {
        $p = Join-Path $root $d
        if (-not (Test-Path $p)) { continue }
        Get-ChildItem -Path $p -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
            $rel = $_.FullName.Substring($root.Length + 1)
            $skip = $false
            foreach ($pat in $excludePatterns) { if ($rel -match $pat) { $skip = $true; break } }
            if (-not $skip) { $rows[$rel] = (Get-FileHash $_.FullName -Algorithm SHA256).Hash }
        }
    }
    return $rows
}

$now = Get-Manifest
"# 生成于 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  文件数=$($now.Count)" | Out-Null

if (-not $Verify) {
    $lines = @("# Steam P0 基线 hash 清单（$([DateTime]::Now.ToString('yyyy-MM-dd HH:mm:ss')))", "# 文件数=$($now.Count)", "# 范围：$($includeDirs -join '/') + $($includeFiles -join ',')（排除 .godot/ screenshots/ *.import 与 .team/tools/_*）")
    foreach ($k in ($now.Keys | Sort-Object)) { $lines += "$($now[$k])  $k" }
    $lines | Set-Content -Path $snap -Encoding UTF8
    Write-Output "✅ 已写基线：$snap（$($now.Count) 个文件）"
    Write-Output "   ⚠ 关键事实：addons/ 现在是否存在 = $((Test-Path (Join-Path $root 'addons')))"
    exit 0
}

if (-not (Test-Path $snap)) { Write-Output "❌ 找不到基线：$snap（先不带 -Verify 跑一次）"; exit 2 }
$old = @{}
foreach ($line in Get-Content $snap) {
    if ($line.StartsWith("#") -or $line.Trim() -eq "") { continue }
    $parts = $line -split "  ", 2
    if ($parts.Count -eq 2) { $old[$parts[1]] = $parts[0] }
}
$added = @(); $removed = @(); $changed = @()
foreach ($k in $now.Keys) {
    if (-not $old.ContainsKey($k)) { $added += $k }
    elseif ($old[$k] -ne $now[$k]) { $changed += $k }
}
foreach ($k in $old.Keys) { if (-not $now.ContainsKey($k)) { $removed += $k } }
Write-Output "== 与基线对比（$snap）=="
Write-Output ("  = 不变 {0} ｜ + 新增 {1} ｜ - 消失 {2} ｜ ~ 变更 {3}" -f (($now.Count - $added.Count - $changed.Count), $added.Count, $removed.Count, $changed.Count))
foreach ($k in $added)   { Write-Output "  + $k" }
foreach ($k in $removed) { Write-Output "  - $k" }
foreach ($k in $changed) { Write-Output "  ~ $k" }
if ($added.Count -eq 0 -and $removed.Count -eq 0 -and $changed.Count -eq 0) {
    Write-Output "✅ 完全回到基线（内容级）"; exit 0
}
Write-Output "⚠ 未回到基线（上面逐条列出）"; exit 1
