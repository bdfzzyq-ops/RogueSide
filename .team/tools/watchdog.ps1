# 组长监视：卡死自检 + 快照变化留痕（用户 2026-10-08 23:40 指示"任务能做多少做多少"+ 三次卡死教训）
# 用法：后台跑 `pwsh -NoProfile -File .team/tools/watchdog.ps1`（默认 90s 一轮，共 N 轮）
# 判据（三重）：① Godot 进程是否存在 ② CPU delta 是否为 0（挂死特征）③ 关键日志 mtime 是否推进
param([int]$Rounds = 200, [int]$IntervalSec = 90, [string]$Log = ".team\tools\_watchdog.log")
$ErrorActionPreference = 'SilentlyContinue'
function W($m) { "{0}  {1}" -f (Get-Date -Format 'HH:mm:ss'), $m | Tee-Object -FilePath $Log -Append }
$watchLogs = @('.team\tools\_code_test.log','.team\tools\_code_preview.log','.team\tools\_test_final.log','.team\tools\_code_parse.log')
$watchFiles = @('tests\auto_test.gd','scripts\actors\player.gd','scripts\level\game.gd','scripts\components\visual_height.gd','scenes\main.tscn','project.godot')
W "watchdog started（$Rounds 轮 × ${IntervalSec}s）"
$prev = @{}
$hangReported = $false
for ($i = 1; $i -le $Rounds; $i++) {
  $g = Get-Process *Godot* -ErrorAction SilentlyContinue
  if ($g) {
    $snap = $g | ForEach-Object { [pscustomobject]@{ Id = $_.Id; CPU = $_.CPU; Start = $_.StartTime } }
    $delta = 0.0
    foreach ($p in $snap) { if ($prev.ContainsKey($p.Id)) { $delta += ($p.CPU - $prev[$p.Id]) } }
    $prev = @{}; foreach ($p in $snap) { $prev[$p.Id] = $p.CPU }
    $ages = foreach ($p in $snap) { [int]((Get-Date) - $p.Start).TotalSeconds }
    $maxAge = ($ages | Measure-Object -Maximum).Maximum
    $cmd = (Get-CimInstance Win32_Process -Filter "ProcessId=$($snap[0].Id)").CommandLine
    $line = "Godot x$($snap.Count) 最久 ${maxAge}s CPUdelta=$([math]::Round($delta,2))"
    if ($delta -lt 0.05 -and $maxAge -gt 300) {
      if (-not $hangReported) { W "🔴 疑似挂死：$line  cmd=$cmd"; $hangReported = $true } 
    } else { if ($hangReported) { W "🟢 恢复正常：$line" }; $hangReported = $false; if ($i % 4 -eq 1) { W $line } }
  } else {
    if ($prev.Count -gt 0) { W "Godot 已全部退出（上一轮 $($prev.Count) 个）" }
    $prev = @{}
    if ($i % 4 -eq 1) { W "无 Godot 进程（空闲）" }
  }
  foreach ($f in $watchLogs) {
    if (Test-Path $f) { $t = (Get-Item $f).LastWriteTime; if ($prev["L:$f"] -and $prev["L:$f"] -ne $t) { W "日志已更新：$f  $t" }; $prev["L:$f"] = $t }
  }
  $hashes = foreach ($f in $watchFiles) { if (Test-Path $f) { "$f=$((Get-FileHash $f -Algorithm SHA256).Hash.Substring(0,12))@$((Get-Item $f).LastWriteTime.ToString('HH:mm:ss'))" } }
  $sig = $hashes -join ' '
  if ($prev['SIG'] -and $prev['SIG'] -ne $sig) { W "快照变化：$sig" }
  $prev['SIG'] = $sig
  Start-Sleep -Seconds $IntervalSec
}
W "watchdog finished"
