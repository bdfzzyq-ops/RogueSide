# 组长 preflight 守卫（方案 2 · v3）—— 只做两件事：**自动诊断挂死真因** + **安全解挂**
#
# 背景（本项目实测 3 次，代价 = 队友工具调用被锁死 6~10 分钟）：
#   脚本 parse error ⇒ 场景加载失败 ⇒ `quit()` 永不调用
#   ⇒ headless 进程**无限运行 + 烧 CPU + 零输出**。另一种是 `preview_shot` 类
#   卡在 `RenderingServer.frame_post_draw`（D-37）。两者都表现为"没输出、不退出"。
#
# v3 与 v2 的唯一实质差别（**v2 实测失效**）：
#   v2 用 `Start-Sleep -Seconds 15` 做采样，但**本机实测该 sleep 被拉到 5~24 分钟**
#   （见 `.team/tools/_preflight.log` 的 09:53:31 → 10:17:16 空档）⇒ 阈值 150s 的
#   挂死在两次采样之间发生就被完全错过 ⇒ **守卫形同虚设**。
#   ⇒ v3 改为**基于 `[datetime]::UtcNow` 的忙等轮询**（每 0.5s 只读时钟，不做重活），
#     确保真实采样间隔贴近设定值；并**在日志里打印实际间隔**，若偏大能一眼看出。
#
# 其它特性（沿用 v2，都是实测踩坑换来的）：
#   ① 只认 `Godot.exe` 主进程（忽略 launcher `Godot_console.exe`）；
#   ② 阈值 `StaleSec=150`（**故意避开窗口模式**：预览/截图正常就可能跑 50~120s）；
#   ③ **误杀防护**：判为疑似后再观察 `ConfirmSec=30`，若 CPU 仍涨或已有新日志 ⇒ **不 kill**，只记警告；
#   ④ kill 前打印**命令行**，只结束**目标 PID**，不做任何删除/改名。
#
# 用法：`pwsh -NoProfile -File .team/tools/preflight-guard.ps1`（后台常驻）
param(
  [int]$Rounds = 240,
  [double]$IntervalSec = 15,
  [int]$StaleSec = 150,
  [int]$ConfirmSec = 30,
  [string]$Log = ".team\tools\_preflight.log",
  [string[]]$Files = @("tests/auto_test.gd","scripts/actors/player.gd","scripts/level/game.gd","scripts/level/arena_floor.gd","scripts/ui/inventory_screen.gd","scripts/data/loot_library.gd","scripts/data/loot_table.gd")
)
$ErrorActionPreference = 'SilentlyContinue'
$godot = 'D:\Godot\Godot_console.exe'
$proj  = 'D:\Project\Game'
function W($m) { "{0}  {1}" -f (Get-Date -Format 'HH:mm:ss'), $m | Tee-Object -FilePath $Log -Append }
## 忙等：只读时钟，不用 Start-Sleep（后者在本机被拉长到分钟级）
function WaitSec([double]$sec) {
  $until = [datetime]::UtcNow.AddSeconds($sec)
  while ([datetime]::UtcNow -lt $until) { Start-Sleep -Milliseconds 500 }
}
$watchLogs = @('.team\tools\_code_test.log','.team\tools\_code2_j1_test.log','.team\tools\_test_final.log',
               '.team\tools\_lead_verify_t22.log','.team\tools\_lead_verify_t23.log',
               '.team\tools\_lead_verify_colors.log','.team\tools\_code_preview.log','.team\tools\_code2_preview5.log')
function NewestLogTime() {
  $newest = $null
  foreach ($f in $watchLogs) { if (Test-Path $f) { $t = (Get-Item $f).LastWriteTime; if (-not $newest -or $t -gt $newest) { $newest = $t } } }
  return $newest
}
W "preflight-guard v3 started（$Rounds 轮 x ${IntervalSec}s 忙等，StaleSec=$StaleSec，ConfirmSec=$ConfirmSec，只看 Godot.exe）"
$handled = @{}
$prev = [datetime]::UtcNow
for ($i = 1; $i -le $Rounds; $i++) {
  WaitSec $IntervalSec
  $now = [datetime]::UtcNow
  $gap = [math]::Round(($now - $prev).TotalSeconds, 1)
  $prev = $now
  $procs = Get-Process -Name 'Godot' -ErrorAction SilentlyContinue
  foreach ($p in @($procs)) {
    if ($handled.ContainsKey($p.Id)) { continue }
    $age = [int]((Get-Date) - $p.StartTime).TotalSeconds
    if ($age -lt $StaleSec) { continue }
    $newest = NewestLogTime
    if ($newest -ne $null -and $newest -gt $p.StartTime) { continue }   # 在正常输出，放过
    $cpu1 = $p.CPU
    $cmd = (Get-CimInstance Win32_Process -Filter "ProcessId=$($p.Id)").CommandLine
    W "⚠ 疑似挂起：PID $($p.Id) 已 ${age}s 且无新日志（最新日志 $newest；本轮实际间隔 ${gap}s）"
    W "   cmd = $cmd"
    W "   ⇒ 观察 ${ConfirmSec}s 再决定（防误杀窗口模式）"
    WaitSec $ConfirmSec
    $p2 = Get-Process -Id $p.Id -ErrorAction SilentlyContinue
    if (-not $p2) { W "   🟢 已自行退出（不是我杀的）"; $handled[$p.Id] = $true; continue }
    $cpuDelta = [math]::Round($p2.CPU - $cpu1, 2)
    $newest2 = NewestLogTime
    if ($cpuDelta -ge 1.0 -or ($newest2 -ne $null -and $newest2 -gt $p.StartTime)) {
      W "   🟢 仍在推进（CPUdelta=$cpuDelta，最新日志 $newest2）⇒ **不 kill**"
      $handled[$p.Id] = $true; continue
    }
    W "   🔴 确认挂起（CPUdelta=$cpuDelta，${ConfirmSec}s 内无新日志）⇒ 开始 --check-only 诊断"
    foreach ($f in $Files) {
      if (-not (Test-Path (Join-Path $proj $f))) { continue }
      $out = & $godot --headless --path $proj --check-only --script ("res://" + $f) 2>&1
      $errs = $out | Select-String -Pattern 'Parse Error|Compile Error|Failed to load script'
      if ($errs) { W "      $f ->"; foreach ($e in $errs) { W "         $($e.Line.Trim())" } }
    }
    W "   ⇒ 结束该挂起进程（只结束这一个 PID，命令行见上；目的是解开被锁死的队友工具调用）"
    Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
    $handled[$p.Id] = $true
  }
  if ($i % 20 -eq 1) { $n = @(Get-Process -Name 'Godot' -ErrorAction SilentlyContinue).Count; W "心跳：Godot 主进程数 = $n（本轮实际间隔 ${gap}s）" }
}
W "preflight-guard v3 finished"
