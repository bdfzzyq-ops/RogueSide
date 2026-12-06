# freeze-run.ps1 —— 组长冻结验收用的**唯一跑法**（2026-10-17 建）
#
# 为什么要有它：§6 第 9/10 条踩坑（管道过滤会锁死、同一时刻只能一个 Godot 实例、
# 改完 .gd 先 --check-only）+ 冻结验收要求"全量基线不红 + SCRIPT ERROR 0"。
# 本脚本把"跑 + 判 + 留证"固定成一条命令，结论可直接贴进报告。
#
# 用法（在 D:\Project\Game 下）：
#   pwsh -NoProfile -File .team/tools/freeze-run.ps1                      # 全量冻结跑
#   pwsh -NoProfile -File .team/tools/freeze-run.ps1 -Group g13_boss      # 只跑一组
#   pwsh -NoProfile -File .team/tools/freeze-run.ps1 -Import -Group g13_boss   # 先 --import（新增 class_name/素材后必须）
#   pwsh -NoProfile -File .team/tools/freeze-run.ps1 -ParseOnly -LogPath .team/tools/_code2_t67_full4.log  # 只解析旧日志
#
# ⛔ 不要用 `... | Select-String` 直接过滤 Godot 输出（会缓冲、挂死时看不到进度）。
# ⛔ 不要同时跑两个实例（共用 user://_test_*.tres 会互相抢档）。

param(
    [string]$Group = "",
    [string]$Tag = "freeze",
    [string]$LogPath = "",
    [switch]$Import,
    [switch]$ParseOnly,
    [switch]$Force,
    # `-FixedFps 60`：headless 把物理/渲染节拍钉死，消除「机器 100% CPU ⇒ 帧节拍抖动」造成的假红
    #   （实测 `g06 C① 相机位移增量` / `g09 D24 入场时长` 在 `--fixed-fps 60` 下绿）。结论块会写明。
    [int]$FixedFps = 0
)

$ErrorActionPreference = "Stop"
# 【2026-10-25】从 bash 里调 `pwsh -File` 时控制台输入编码可能还是 GBK：Godot 输出的是 UTF-8，
# 被按 GBK 解码再写成 UTF-8 ⇒ 日志里「检查 760 项，失败 0 项」变成「妫€鏌?760 ...」，
# Show-Summary 的正则失配 ⇒ 明明 PASS 却判 NOT GREEN。这里强制 UTF-8 解码 + 写日志。
try { [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false) } catch { }
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$GameRoot = "D:\Project\Game"
$Godot = "D:\Godot\Godot_console.exe"
$ToolsDir = Join-Path $GameRoot ".team\tools"
$Suite = "res://tests/auto_test.tscn"
$script:drift = @()   # 「备份漂移预检」的结果，见下方同名区块
$script:mutants = @() # 「变异标记扫描」的结果（主信号），见下方同名区块
$script:prechecked = $false  # -ParseOnly 时不做预检 ⇒ 结论块里要写「未预检」，⛔ 不许显示成 ✅ 无

function Fail-Exit([string]$msg) { Write-Output "ABORT: $msg"; exit 2 }

function Show-Summary([string]$path) {
    if (-not (Test-Path $path)) { Fail-Exit "日志不存在：$path" }
    $txt = Get-Content $path -Raw
    $lines = Get-Content $path

    $chk = [regex]::Match($txt, '检查\s*(\d+)\s*项，失败\s*(\d+)\s*项')
    $res = [regex]::Match($txt, 'RESULT:\s*(PASS|FAIL)')
    $scriptErr = ([regex]::Matches($txt, 'SCRIPT ERROR')).Count
    $errLines = $lines | Where-Object { $_ -match '^ERROR:' }
    $busy = ($errLines | Where-Object { $_ -match 'busy' }).Count
    $conn = ($errLines | Where-Object { $_ -match 'already connected' }).Count
    $leak = ($errLines | Where-Object { $_ -match 'leaked|still in use' }).Count
    $save = ($errLines | Where-Object { $_ -match '_test_save|\.tres' }).Count
    $fmt  = ($errLines | Where-Object { $_ -match 'String formatting' }).Count
    # ⚠ 已标定（2026-10-17）：`user://_test_save.tres:1 - Parse Error: Expected '['` 是**存档健壮性用例故意写坏档**的预期输出，
    #   不是脚本解析错。全库真实解析错一定带 `SCRIPT ERROR:` 前缀（见 §6 第 10 条），且会被上面的 $scriptErr 抓到。
    $parse = ($lines | Where-Object { $_ -match 'Parse Error' -and $_ -notmatch '_test_save|user://.*\.tres' }).Count

    # ⚠⚠ **"0 检查也算 PASS"的陷阱**（2026-10-17 实测）：`-Group g13` 组名写错（真名 `g13_boss`）⇒ 静默跑 0 项、
    #   日志仅 473 字节、`RESULT: PASS`、退出码 0 ⇒ 差点被当成"g13 孤立跑是绿的"。合格线必须是**跑了东西**且零失败。
    $zeroChecks = (-not $chk.Success) -or ([int]$chk.Groups[1].Value -le 0)
    $ok = $chk.Success -and (-not $zeroChecks) -and $chk.Groups[2].Value -eq '0' -and $res.Success -and $res.Groups[1].Value -eq 'PASS' -and $scriptErr -eq 0 -and $parse -eq 0

    # ⚠ 退出码：只认**日志本体里的 `EXIT=` 行**（脚本跑测试后会自动追加）。老日志没有 ⇒ 记 `?`，
    #   那种情况下**不许**对外宣称"退出码 0"（2026-10-17 `review` 审计 A⑤ 的原始缺口）。
    $ex = [regex]::Match($txt, '(?m)^EXIT=(-?\d+)')
    $exVal = $(if ($ex.Success) { $ex.Groups[1].Value } else { "?" })

    Write-Output "==================== 冻结结论 ===================="
    Write-Output ("日志        : {0} （{1} 字节）" -f $path, (Get-Item $path).Length)
    Write-Output ("组          : {0}" -f $(if ($Group) { $Group } else { "全量（13 组）" }))
    if ($FixedFps -gt 0) { Write-Output ("节拍        : --fixed-fps {0}（引用本基线时必须带这一句）" -f $FixedFps) }
    Write-Output ("检查/失败   : {0}" -f $(if ($chk.Success) { "$($chk.Groups[1].Value) / $($chk.Groups[2].Value)" } else { "未找到汇总行" }))
    Write-Output ("RESULT      : {0}" -f $(if ($res.Success) { $res.Groups[1].Value } else { "未找到" }))
    Write-Output ("SCRIPT ERROR: {0}   Parse Error: {1}" -f $scriptErr, $parse)
    Write-Output ("EXIT        : {0}{1}" -f $exVal, $(if ($ex.Success) { "" } else { "  ⚠ 本日志没有 `EXIT=` 行（老日志）⇒ ⛔ 不许宣称退出码 0" }))
    Write-Output ("ERROR: 行   : {0}  = busy {1} / already-connected {2} / 退出泄漏 {3} / 存档 {4} / 格式化 {5}" -f $errLines.Count, $busy, $conn, $leak, $save, $fmt)
    if (-not $script:prechecked) {
        Write-Output "变异标记    : —（`-ParseOnly` 未预检，⛔ 不要当成 ✅）"
        Write-Output "备份漂移    : —（`-ParseOnly` 未预检，⛔ 不要当成 ✅）"
        $okFinal = $ok
        $global:FreezeOk = $okFinal
        $script:verdictLine = ("判定        : {0}  ← 本行由 freeze-run.ps1 写入，可单凭本日志引用" -f $(if ($okFinal) { "✅ GREEN（数字可引用；⚠ 未做变异/漂移预检）" } else { "❌ NOT GREEN（不要把数字引用为基线）" }))
        Write-Output $script:verdictLine
        Write-Output "=================================================="
        return
    }
    if ($script:mutants.Count -gt 0) {
        Write-Output ("⛔ 变异标记  : {0} 个文件命中强标记 —— {1}" -f $script:mutants.Count, ($script:mutants -join ' ｜ '))
    } else {
        Write-Output ("变异标记    : ✅ 0 命中强标记（if false|NEG_BACKUP|XXX_MUTATION）；弱标记 {0} 处（正常命名/注释，不拦）" -f $script:mutantInfo)
    }
    if ($script:drift.Count -gt 0) {
        Write-Output ("⚠ 备份漂移  : {0} 个快照与现文件不一致（⚠ 多数是历史快照，不代表漂移）—— {1}" -f $script:drift.Count, ($script:drift -join ' ｜ '))
    } else {
        Write-Output "备份漂移    : ✅ 无（快照与现文件一致）"
    }
    $okFinal = $ok -and ($script:mutants.Count -eq 0)
    $global:FreezeOk = $okFinal
    Write-Output ("判定        : {0}" -f $(if ($okFinal) { "✅ GREEN（可引用为基线）" } elseif ($ok -and $script:mutants.Count -gt 0) { "❌ NOT GREEN（数字全绿，但**有变异标记**⇒ 先还原再跑）" } else { "❌ NOT GREEN（不要把数字引用为基线）" }))
    Write-Output "=================================================="

    $stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = "{0} | {1} | {2} | RESULT={3} | SCRIPT ERROR={4} | busy={5} | conn={6} | EXIT={7}" -f `
        $stamp, $Tag, $(if ($chk.Success) { "$($chk.Groups[1].Value)/$($chk.Groups[2].Value)" } else { "?" }), `
        $(if ($res.Success) { $res.Groups[1].Value } else { "?" }), $scriptErr, $busy, $conn, $exVal
    Add-Content -Path (Join-Path $ToolsDir "_freeze-summary.txt") -Value $line
    $global:FreezeOk = $ok
}

if ($ParseOnly) {
    if (-not $LogPath) { Fail-Exit "-ParseOnly 需要 -LogPath" }
    # ⚠ 只解析旧日志**不能冒充一次真跑**：否则 `_freeze-summary.txt` 里会出现一条看着像现场跑出来的记录
    #   （2026-10-17 实测踩到：`-ParseOnly` 给 `_freeze_full.log` 又追加了一行 `1649/8`）。
    if ($Tag -eq 'freeze') { $Tag = 'parse-only' }
    $p = if ([System.IO.Path]::IsPathRooted($LogPath)) { $LogPath } else { Join-Path $GameRoot $LogPath }
    Show-Summary $p
    exit $(if ($global:FreezeOk) { 0 } else { 1 })
}

if (-not (Test-Path $Godot)) { Fail-Exit "找不到 Godot：$Godot（路径变了就改本脚本顶部）" }

$running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^Godot' })
if ($running.Count -gt 0 -and -not $Force) {
    $ids = ($running | ForEach-Object { "$($_.Id)/$($_.ProcessName)" }) -join ', '
    Fail-Exit "已有 Godot 进程在跑：$ids（同一时刻只允许一个实例；确认可杀后加 -Force，或先结束它）"
}

# ⚠ 组名必须与 `tests/auto_test.gd` 的 `GROUP_SCRIPTS` **逐字一致**（写错会**静默跑 0 项**并回报 PASS，见 Show-Summary 的 $zeroChecks）
$autoTest = Join-Path $GameRoot "tests\auto_test.gd"
$validGroups = @()
if (Test-Path $autoTest) {
    $validGroups = @([regex]::Matches((Get-Content $autoTest -Raw), 'res://tests/groups/([A-Za-z0-9_]+)\.gd') |
        ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
}
if ($Group -and $validGroups.Count -gt 0 -and ($validGroups -notcontains $Group)) {
    Fail-Exit ("未知组名 '{0}'；可用组：{1}" -f $Group, ($validGroups -join ', '))
}

# ⚠ **冻结前置预检**（2026-10-17 加，同日按 `review` `task-91` 审计加固三处）：
#   ① **变异标记扫描 = 主信号**（精确、低噪声）：`scripts/**` + `tests/**` 出现 `if false` / `MUTANT` / `变异` / `改坏` / `NEG_BACKUP`
#      就是「改坏实验没还原」的直接证据（实测踩过：`game.gd` 的 `if false and is_boss:` 没还原 ⇒ 4 条假红，排查一整轮）。
#   ② **快照比对 = 仅供参考**：正常开发会在快照之后继续改文件 ⇒ **不一致 ≠ 漂移**；结论**必须写进日志本体**（原来只印控制台）。
#   ③ 目录式快照（`*_backup/**`）与 `__` 编码的实际路径快照（`scripts__level__game.gd`）都要能定位到目标文件。
$script:mutants = @()
$script:mutantInfo = 0
Get-ChildItem (Join-Path $GameRoot "scripts"), (Join-Path $GameRoot "tests") -Recurse -Include *.gd -ErrorAction SilentlyContinue | ForEach-Object {
    $rel = $_.FullName.Substring($GameRoot.Length + 1).Replace('\', '/')
    # 强标记 = 只有「真的把逻辑停掉」的写法才拦（实测事故就是 `if false and is_boss:`）
    $hit = @(Select-String -Path $_.FullName -Pattern 'if\s+false|NEG_BACKUP|XXX_MUTATION' -ErrorAction SilentlyContinue)
    if ($hit.Count -gt 0) { $script:mutants += ("{0}（{1} 处，首个 L{2}）" -f $rel, $hit.Count, $hit[0].LineNumber) }
    # 弱标记 = 仅供人看：`mutant` / `变异` 在测试与注释里是**正常命名**（例：`g11` 的 `types_mutant`），⛔ 不拦
    $hit2 = @(Select-String -Path $_.FullName -Pattern 'mutant|变异' -ErrorAction SilentlyContinue)
    $script:mutantInfo += $hit2.Count
}
$script:drift = @()
$script:driftOk = 0
$script:driftSkip = 0
$snapFiles = @()
$snapFiles += @(Get-ChildItem (Join-Path $ToolsDir "*_backup.gd") -ErrorAction SilentlyContinue)
$snapFiles += @(Get-ChildItem (Join-Path $ToolsDir "*_backup") -Directory -ErrorAction SilentlyContinue |
    ForEach-Object { Get-ChildItem $_.FullName -Recurse -Filter *.gd -ErrorAction SilentlyContinue })
foreach ($f in $snapFiles) {
    $raw = ($f.BaseName -replace '^_', '') -replace '_backup$', ''
    $bn = if ($raw -match '__') { ($raw -split '__')[-1] } else { $raw }
    $cand = Get-ChildItem (Join-Path $GameRoot "scripts"), (Join-Path $GameRoot "tests") -Recurse -Filter "$bn.gd" -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $cand) { $script:driftSkip++; continue }
    $d = Compare-Object (Get-Content $f.FullName) (Get-Content $cand.FullName) -SyncWindow 20
    if ($d) {
        $rel = $cand.FullName.Substring($GameRoot.Length + 1).Replace('\', '/')
        $snapRel = $f.FullName.Substring($ToolsDir.Length + 1).Replace('\', '/')
        $script:drift += ("{0}（{1} 行差异；快照 {2} vs 现文件 {3}）" -f $snapRel, $d.Count, $f.LastWriteTime.ToString('MM-dd HH:mm'), $cand.LastWriteTime.ToString('MM-dd HH:mm'))
    } else { $script:driftOk++ }
}
$script:mutantLine = if ($script:mutants.Count -gt 0) {
    "变异标记 : ⛔ {0} 个文件命中强标记（if false / NEG_BACKUP / XXX_MUTATION）—— 先还原再跑 —— {1}" -f $script:mutants.Count, ($script:mutants -join ' ; ')
} else { "变异标记 : ✅ 0 命中强标记（if false / NEG_BACKUP / XXX_MUTATION，scripts/ + tests/ 全扫）；弱标记 mutant|变异 {0} 处 = 正常命名/注释，不拦" -f $script:mutantInfo }
$script:driftLine = if ($script:drift.Count -gt 0) {
    "备份漂移 : ⚠ {0} 个快照与现文件不一致（一致 {1} / 跳过 {2}；⚠ 多数是**历史快照** ⇒ 本行当**签名**读、⛔ 别当规模：`Compare-Object -SyncWindow 20` 会把差异数虚高（实测 3751 vs 默认窗口 83）；⛔ 也**别把本行当还原兜底** —— 值级变异（改一个常量）不留任何强标记，真正的兜底是**钉子断言 + 现文件 == 预变异快照的 SHA16**）—— {3}" -f $script:drift.Count, $script:driftOk, $script:driftSkip, ($script:drift -join ' ; ')
} else {
    "备份漂移 : ✅ 无（比对通过 {0} / 跳过 {1}）" -f $script:driftOk, $script:driftSkip
}
if ($script:mutants.Count -gt 0) {
    Write-Output "⛔ 变异标记预检：命中「改坏实验没还原」的迹象，先还原再跑："
    $script:mutants | ForEach-Object { Write-Output "   · $_" }
}
$script:prechecked = $true

$groupSuffix = if ($Group) { "_$Group" } else { "_full" }
$log = Join-Path $ToolsDir ("_{0}{1}.log" -f $Tag, $groupSuffix)

if ($Import) {
    $impLog = Join-Path $ToolsDir ("_{0}_import.log" -f $Tag)
    Write-Output "== --import（注册新增 class_name / 素材）=="
    & $Godot --headless --path $GameRoot --import *> $impLog
    Write-Output ("--import EXIT={0}  日志：{1}" -f $LASTEXITCODE, $impLog)
    if ($LASTEXITCODE -ne 0) { Fail-Exit "--import 失败，先修再跑测试（见 $impLog）" }
}

$runArgs = @("--headless", "--path", $GameRoot, $Suite)
if ($FixedFps -gt 0) { $runArgs += @("--fixed-fps", "$FixedFps") }
if ($Group) { $runArgs += @("--", "--group=$Group") }

Write-Output ("== 跑测试 {0} ⇒ {1} ==" -f $(if ($Group) { $Group } else { "全量" }), $log)
$sw = [System.Diagnostics.Stopwatch]::StartNew()
& $Godot @runArgs *> $log
$code = $LASTEXITCODE
$sw.Stop()
Write-Output ("EXIT={0}  用时 {1:N1}s" -f $code, $sw.Elapsed.TotalSeconds)

# ⚠ 退出码必须**写进日志本体**：2026-10-17 `review` 审计 A⑤ 指出，三份全量日志里**没有任何 `EXIT=` 行**
#   ⇒ 当时"退出码 0"无法**单凭日志**证实。从现在起日志自带 `EXIT=`，任何人只看那一份文件就能核。
Add-Content -Path $log -Value ("`nEXIT={0}  用时 {1:N1}s  组={2}" -f $code, $sw.Elapsed.TotalSeconds, $(if ($Group) { $Group } else { "full" }))
# ⚠ 漂移/变异结论也写进日志本体（`review` `task-91` 审计点 4）
Add-Content -Path $log -Value $script:mutantLine
Add-Content -Path $log -Value $script:driftLine
Write-Output $script:mutantLine
Write-Output $script:driftLine

Show-Summary $log
Add-Content -Path $log -Value $script:verdictLine   # ⚠ review 指出判定 ✅ GREEN原只在控制台 ⇒ 现在也进日志本体
if (-not $global:FreezeOk -or $code -ne 0) { exit 1 }
exit 0
