# 生成 .team/dashboard.html —— 把共享层（BOARD / OUTBOX / role 卡 / 会话活动）渲染成一块看板
# 用法： pwsh -NoProfile -File .team\tools\dashboard.ps1
# 说明：纯读 + 生成静态 HTML；不碰任何 profile、不装插件、不写工程源文件。
$ErrorActionPreference = 'Stop'
$enc = New-Object System.Text.UTF8Encoding($false)
$root = 'D:\Project\Game'
$team = Join-Path $root '.team'

function ReadText([string]$p) { if (Test-Path $p) { [System.IO.File]::ReadAllText($p, $enc) } else { '' } }
function Esc([string]$s) { if ($null -eq $s) { return '' }; ($s -replace '&','&amp;' -replace '<','&lt;' -replace '>','&gt;') }
function Rmd([string]$s) {
  if ($null -eq $s) { return '' }
  $x = Esc $s
  $x = [regex]::Replace($x, '\*\*(.+?)\*\*', '<b>$1</b>')
  $x = [regex]::Replace($x, '`(.+?)`', '<code>$1</code>')
  return $x
}

# ---------- 1. 会话活动（三个旧对话 + 本会话） ----------
$pcDir = "$env:USERPROFILE\.dsh\storages\session_projcache\sessions"
$sessions = [ordered]@{
  '设计' = 'session-0f9a898c-a18e-4aa7-ac85-ad2f17029520'
  '美术' = 'session-0d4b5dca-2a3f-4bba-a53a-cc7678de1c6c'
  '程序' = 'session-b6192ff9-49be-4e32-a8d7-bdcc1a229d15'
  '组长' = 'session-7d34f05e-230f-4afd-a464-0554784939de'
}
$rows = @()
foreach ($k in $sessions.Keys) {
  $p = Join-Path $pcDir ($sessions[$k] + '.json')
  if (-not (Test-Path $p)) { continue }
  $age = [int]((Get-Date) - (Get-Item $p).LastWriteTime).TotalSeconds
  $turn = '?'; $step = '?'
  try { $j = Get-Content $p -Raw | ConvertFrom-Json; $turn = $j.record.rows.sessionStats.val.lastTurn; $step = $j.record.rows.turnBoundary.val.lastStepBoundary.kind } catch {}
  $state = if ($age -lt 60) { 'running' } elseif ($age -lt 300) { 'idle' } else { 'asleep' }
  $rows += [pscustomobject]@{ role = $k; age = $age; turn = $turn; step = $step; state = $state }
}
$rows = $rows | Sort-Object age

# ---------- 2. role 卡 ----------
$roleFiles = @{ '设计' = 'design.md'; '美术' = 'art.md'; '程序' = 'code.md'; '组长' = 'OUTBOX.md' }
$roleCards = @{}
foreach ($k in $roleFiles.Keys) {
  $p = Join-Path "$team\roles" $roleFiles[$k]
  if ($k -eq '组长') { $p = Join-Path $team 'OUTBOX.md' }
  if (Test-Path $p) {
    $it = Get-Item $p
    $roleCards[$k] = @{ size = [int]($it.Length / 1024); mtime = $it.LastWriteTime }
  }
}

# ---------- 3. 任务行（BOARD） ----------
$board = ReadText (Join-Path $team 'BOARD.md')
$taskRows = @()
foreach ($ln in ($board -split "`r?`n")) {
  if ($ln -notmatch '^\|') { continue }
  if ($ln -match '^\|\s*-+' -or $ln -match '^\|\s*#\s*\|') { continue }
  $cells = ($ln.Trim('|') -split '\|') | ForEach-Object { $_.Trim() }
  if ($cells.Count -lt 2) { continue }
  $txt = $cells -join ' · '
  $status = 'plain'
  if ($txt -match '✅') { $status = 'done' }
  elseif ($txt -match '🔵') { $status = 'active' }
  elseif ($txt -match '⏸') { $status = 'blocked' }
  elseif ($txt -match '⬜') { $status = 'todo' }
  if ($txt -match '^\*?\*?(C\d+|P-01|R1-\d|S-\d)') {
    $taskRows += [pscustomobject]@{ text = $cells[0]; detail = ($cells | Select-Object -Skip 1) -join ' · '; status = $status }
  }
}

# ---------- 4. OUTBOX 队列 ----------
$outbox = ReadText (Join-Path $team 'OUTBOX.md')
$outRows = @()
foreach ($ln in ($outbox -split "`r?`n")) {
  if ($ln -match '^###\s+(OUT-\d+)\s*→\s*「(.+?)」\s*(.*)$') {
    $st = $Matches[3]; $s = 'todo'
    if ($st -match '✅') { $s = 'done' } elseif ($st -match '🔵') { $s = 'active' }
    $outRows += [pscustomobject]@{ id = $Matches[1]; target = $Matches[2]; status = $s }
  }
}

# ---------- 5. 最近文件改动（按角色归类） ----------
function Owner([string]$rel) {
  if ($rel -like '.team*' -or $rel -like 'AGENTS.md') { return '组长' }
  if ($rel -like 'Design*' -or $rel -in @('制作指南.md','README.md','自主添加记录.md','_map.txt','_slots.txt')) { return '设计' }
  if ($rel -like 'assets*' -or $rel -like '美术*') { return '美术' }
  if ($rel -like 'scripts*' -or $rel -like 'scenes*' -or $rel -like 'tests*' -or $rel -like 'screenshots*' -or $rel -like 'project.godot') { return '程序' }
  return '其他'
}
$cut = (Get-Date).AddMinutes(-45)
$changes = @()
Get-ChildItem $root -Recurse -File -Force -ErrorAction SilentlyContinue |
  Where-Object { $_.LastWriteTime -gt $cut -and $_.FullName -notmatch '\\\.godot\\' -and $_.FullName -notmatch '\\\.tmpY\\' -and $_.Extension -ne '.uid' } |
  Sort-Object LastWriteTime -Descending | Select-Object -First 26 | ForEach-Object {
    $rel = $_.FullName.Replace("$root\", '')
    $changes += [pscustomobject]@{ t = $_.LastWriteTime.ToString('HH:mm:ss'); f = $rel; who = (Owner $rel) }
  }

# ---------- 6. 阻塞项 ----------
$blocks = @()
foreach ($ln in ($board -split "`r?`n")) {
  if ($ln -match '^\|\s*(B\d+|Q-\d+|C\d+)\s*\|') {
    $cells = ($ln.Trim('|') -split '\|') | ForEach-Object { $_.Trim() }
    $blocks += [pscustomobject]@{ id = $cells[0]; what = $cells[1]; why = ($cells | Select-Object -Skip 2) -join ' · ' }
  }
}

# ---------- 7. 渲染 ----------
$sb = New-Object System.Text.StringBuilder
[void]$sb.Append(@'
<!DOCTYPE html><html lang="zh-CN"><head><meta charset="utf-8">
<title>RogueSide · 团队看板</title>
<style>
:root{--bg:#0F121A;--panel:#161B27;--line:#2A3145;--txt:#EAF6FF;--dim:#8A93A8;
--ok:#59D98A;--act:#59B8FF;--todo:#FFB03A;--blk:#E6596B;--art:#9A7BFF}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--txt);
font:13px/1.65 "Segoe UI","Microsoft YaHei",system-ui,sans-serif}
header{padding:18px 22px;border-bottom:1px solid var(--line);display:flex;justify-content:space-between;align-items:baseline;flex-wrap:wrap;gap:8px}
h1{margin:0;font-size:17px;letter-spacing:.5px}h1 span{color:var(--act)}
.sub{color:var(--dim);font-size:12px}
.wrap{padding:18px 22px;display:grid;gap:18px}
section{background:var(--panel);border:1px solid var(--line);border-radius:10px;padding:14px 16px}
section>h2{margin:0 0 10px;font-size:13px;color:var(--dim);font-weight:600;letter-spacing:1px;text-transform:uppercase}
.cards{display:grid;grid-template-columns:repeat(auto-fit,minmax(190px,1fr));gap:10px}
.card{border:1px solid var(--line);border-radius:8px;padding:10px 12px;background:#131824}
.card .n{font-size:15px;font-weight:600;margin-bottom:4px}
.card .m{color:var(--dim);font-size:11.5px}
.badge{display:inline-block;padding:1px 8px;border-radius:99px;font-size:11px;margin-left:6px;border:1px solid}
.b-running{color:var(--act);border-color:var(--act)}.b-idle{color:var(--ok);border-color:var(--ok)}
.b-asleep{color:var(--dim);border-color:var(--line)}
table{width:100%;border-collapse:collapse;font-size:12.5px}
th,td{text-align:left;padding:6px 8px;border-bottom:1px solid var(--line);vertical-align:top}
th{color:var(--dim);font-weight:600;font-size:11.5px}
tr:last-child td{border-bottom:none}
code{background:#0B0E17;border:1px solid var(--line);border-radius:4px;padding:0 4px;font-size:11.5px}
.dot{display:inline-block;width:8px;height:8px;border-radius:99px;margin-right:6px}
.d-done{background:var(--ok)}.d-active{background:var(--act)}.d-todo{background:var(--todo)}.d-blocked{background:var(--blk)}
.who-设计{color:#59B8FF}.who-美术{color:var(--art)}.who-程序{color:#59D98A}.who-组长{color:#FFB03A}.who-其他{color:var(--dim)}
.empty{color:var(--dim);font-size:12px}
footer{padding:10px 22px 26px;color:var(--dim);font-size:11.5px}
</style></head><body>
'@)

$now = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
[void]$sb.Append("<header><h1>RogueSide · <span>团队看板</span></h1><div class='sub'>生成于 $now ｜ 数据源：.team/BOARD · OUTBOX · roles/* · 会话活动</div></header><div class='wrap'>")

# 会话
[void]$sb.Append("<section><h2>会话活动</h2><div class='cards'>")
foreach ($r in $rows) {
  $lbl = switch ($r.state) { 'running' { '正在跑' } 'idle' { '刚收工' } default { '空闲' } }
  $cls = "b-$($r.state)"
  [void]$sb.Append("<div class='card'><div class='n'>$($r.role)<span class='badge $cls'>$lbl</span></div><div class='m'>静默 $($r.age)s ｜ 第 $($r.turn) 回合 ｜ lastStep=$($r.step)</div></div>")
}
[void]$sb.Append("</div></section>")

# 任务
# 本会话团队（内置 # 本会话团队（内置 Agent Teams：成员 + 任务 + 实时活动）
# 组长会话的持久日志（自动定位：agentTeam 名册里带「架构/代码 owner」的那份 = 本会话）
# ⚠ 不要硬编码 session id —— 原实现写死 session-7d34f05e（旧会话），新会话建队后看板一直显示旧名册。
$leadPc = $null
foreach ($f in (Get-ChildItem $pcDir -Filter 'session-*.json' | Sort-Object LastWriteTime -Descending)) {
  try {
    $t = Get-Content $f.FullName -Raw | ConvertFrom-Json
    $nm = @($t.record.rows.agentTeam.val.members.name)
    if ($nm -contains 'arch' -and $nm -contains 'code' -and $nm -contains 'review') { $leadPc = $f.FullName; break }
  } catch {}
}
$members = @(); $teamTasks = @()
if ($leadPc) {
try {
  $lj = Get-Content $leadPc -Raw | ConvertFrom-Json
  $at = $lj.record.rows.agentTeam.val
  $nameById = @{}
  foreach ($m in $at.members) { $nameById[$m.id] = $m.name; $members += [pscustomobject]@{ id = $m.id; name = $m.name; desc = $m.description } }
  foreach ($tk in $at.tasks) {
    $owner = if ($nameById.ContainsKey($tk.ownerId)) { $nameById[$tk.ownerId] } else { '—' }
    $teamTasks += [pscustomobject]@{ id = $tk.id; subject = $tk.subject; status = $tk.status; owner = $owner; ownerId = $tk.ownerId }
  }
} catch {}
} else { Write-Host '⚠ 未找到本会话的 lead 日志（agentTeam 名册不含 arch/code/review）—— 看板将不显示成员与共享任务' }

# 每个队友 = 一个子会话；它的 projcache 里有实时草稿 / 步状态 / 在飞工具
$live = @{}
foreach ($m in $members) {
  $f = Join-Path $pcDir ($m.id + '.json')
  $rec = [pscustomobject]@{ age = -1; state = 'unknown'; draft = ''; lastStep = '?'; turn = '?'; pending = '' }
  if (Test-Path $f) {
    $age = [int]((Get-Date) - (Get-Item $f).LastWriteTime).TotalSeconds
    $draft = ''; $lastStep = '?'; $turn = '?'; $pending = ''
    try {
      $mj = Get-Content $f -Raw | ConvertFrom-Json
      $draft = [string]$mj.record.rows.turnOutline.val.draft
      $lastStep = [string]$mj.record.rows.turnBoundary.val.lastStepBoundary.kind
      $turn = [string]$mj.record.rows.sessionStats.val.lastTurn
      $pcx = $mj.record.rows.sessionStats.val.pendingCalls
      if ($pcx) { $pending = (@($pcx.PSObject.Properties.Name) -join ', ') }
    } catch {}
    $state = if ($age -lt 45) { 'running' } elseif ($age -lt 300) { 'idle' } else { 'dormant' }
    $rec = [pscustomobject]@{ age = $age; state = $state; draft = $draft; lastStep = $lastStep; turn = $turn; pending = $pending }
  }
  $live[$m.id] = $rec
}

if ($members.Count -gt 0) {
  [void]$sb.Append("<section><h2>子智能体实时活动（每个队友 = 一个子会话）</h2><div class='cards'>")
  foreach ($m in $members) {
    $isThisRound = $m.name -match '-t\d+$' -or $m.name -match '^t\d+-'
    $rec = $live[$m.id]
    $badge = switch ($rec.state) { 'running' { 'b-running'; '正在跑' } 'idle' { 'b-idle'; '刚收工' } 'dormant' { 'b-asleep'; '空闲' } default { 'b-asleep'; '未知' } }
    $badgeCls = if ($rec.state -eq 'running') { 'b-running' } elseif ($rec.state -eq 'idle') { 'b-idle' } else { 'b-asleep' }
    $round = if ($isThisRound) { '本轮' } else { '历史' }
    $doing = $teamTasks | Where-Object { $_.ownerId -eq $m.id -and $_.status -eq 'in_progress' } | Select-Object -First 1
    $doingTxt = if ($doing) { "$($doing.id) · $($doing.subject)" } else {
      $done = $teamTasks | Where-Object { $_.ownerId -eq $m.id -and $_.status -eq 'completed' }
      if ($done.Count -gt 0) { "已完成：$(($done | ForEach-Object { $_.id }) -join ' / ')" } else { '未分配任务' }
    }
    if ($doingTxt.Length -gt 70) { $doingTxt = $doingTxt.Substring(0, 70) + '…' }
    $draftTxt = if ($rec.draft) { $rec.draft } else { '（无进行中的叙述 —— 已收工或尚未开跑）' }
    if ($draftTxt.Length -gt 160) { $draftTxt = $draftTxt.Substring(0, 160) + '…' }
    [void]$sb.Append("<div class='card'><div class='n'>$(Esc $m.name)<span class='badge $badgeCls'>$($badge[1])</span><span class='badge b-asleep'>$round</span></div>")
    [void]$sb.Append("<div class='m'><b>在做</b>：$(Esc $doingTxt)</div>")
    [void]$sb.Append("<div class='m'>静默 $($rec.age)s ｜ turn=$($rec.turn) ｜ lastStep=$(Esc $rec.lastStep)$(if ($rec.pending) { ' ｜ 在飞工具：' + (Esc $rec.pending) })</div>")
    [void]$sb.Append("<div class='m' style='color:#6f7a92;font-style:italic'>$(Esc $draftTxt)</div></div>")
  }
  [void]$sb.Append("</div><table style='margin-top:12px'><tr><th style='width:70px'>任务</th><th>主题</th><th style='width:170px'>负责人</th><th style='width:90px'>状态</th></tr>")
  foreach ($tk in $teamTasks) {
    $st = switch ($tk.status) { 'completed' { '✅ 完成' } 'in_progress' { '🔵 进行中' } 'pending' { '⬜ 待认领' } default { $tk.status } }
    $subj = $tk.subject
    if ($subj.Length -gt 52) { $subj = $subj.Substring(0, 52) + '…' }
    [void]$sb.Append("<tr><td><code>$(Esc $tk.id)</code></td><td>$(Esc $subj)</td><td>$(Esc $tk.owner)</td><td>$st</td></tr>")
  }
  [void]$sb.Append("</table></section>")
}
[void]$sb.Append("<section><h2>任务板（BOARD）</h2><table><tr><th style='width:150px'>任务</th><th>内容与状态</th></tr>")
foreach ($t in $taskRows) {
  [void]$sb.Append("<tr><td><span class='dot d-$($t.status)'></span>$(Rmd $t.text)</td><td>$(Rmd $t.detail)</td></tr>")
}
[void]$sb.Append("</table></section>")

# OUTBOX
[void]$sb.Append("<section><h2>待转发队列（OUTBOX）</h2>")
if ($outRows.Count -eq 0) { [void]$sb.Append("<div class='empty'>（空）</div>") }
else {
  [void]$sb.Append("<table><tr><th style='width:90px'>编号</th><th style='width:80px'>目标</th><th>状态</th></tr>")
  foreach ($o in $outRows) {
    $lbl = switch ($o.status) { 'done' { '✅ 已回执' } 'active' { '🔵 已转发' } default { '⬜ 待转发' } }
    [void]$sb.Append("<tr><td><b>$($o.id)</b></td><td class='who-$($o.target)'>$($o.target)</td><td>$lbl</td></tr>")
  }
  [void]$sb.Append("</table>")
}
[void]$sb.Append("</section>")

# 文件动态
[void]$sb.Append("<section><h2>最近 45 分钟的文件写入（谁在动什么）</h2>")
if ($changes.Count -eq 0) { [void]$sb.Append("<div class='empty'>（无）</div>") }
else {
  [void]$sb.Append("<table><tr><th style='width:80px'>时间</th><th style='width:70px'>角色</th><th>文件</th></tr>")
  foreach ($c in $changes) { [void]$sb.Append("<tr><td>$($c.t)</td><td class='who-$($c.who)'>$($c.who)</td><td><code>$(Esc $c.f)</code></td></tr>") }
  [void]$sb.Append("</table>")
}
[void]$sb.Append("</section>")

# 阻塞
[void]$sb.Append("<section><h2>阻塞与风险 / 未结案问题</h2>")
if ($blocks.Count -eq 0) { [void]$sb.Append("<div class='empty'>（无）</div>") }
else {
  [void]$sb.Append("<table><tr><th style='width:70px'>编号</th><th>事项</th><th style='width:45%'>影响 / 选项</th></tr>")
  foreach ($b in $blocks) { [void]$sb.Append("<tr><td><b>$(Esc $b.id)</b></td><td>$(Rmd $b.what)</td><td>$(Rmd $b.why)</td></tr>") }
  [void]$sb.Append("</table>")
}
[void]$sb.Append("</section></div>")
# 状态流水（.team/live/*.md）—— 一写者一文件，看板汇总
$liveDir = Join-Path $team 'live'
$liveRows = @()
if (Test-Path $liveDir) {
  foreach ($lf in (Get-ChildItem $liveDir -File -Filter '*.md' | Where-Object { $_.Name -ne 'README.md' } | Sort-Object Name)) {
    $h = @{}
    foreach ($ln in ([System.IO.File]::ReadAllLines($lf.FullName, $enc))) {
      if ($ln -match '^\s*([A-Za-z]+)\s*:\s*(.*)$') { $h[$Matches[1].ToLower()] = $Matches[2].Trim() }
    }
    $st = if ($h.ContainsKey('status')) { $h['status'] } else { 'unknown' }
    $liveRows += [pscustomobject]@{
      name = ($lf.BaseName); status = $st
      task = $(if ($h.ContainsKey('task')) { $h['task'] } else { '—' })
      at   = $(if ($h.ContainsKey('at')) { $h['at'] } else { '—' })
      role = $(if ($h.ContainsKey('role')) { $h['role'] } else { '—' })
      note = $(if ($h.ContainsKey('note')) { $h['note'] } else { '' })
    }
  }
}
[void]$sb.Append("<section><h2>状态流水（进入 / 退出工作状态 · .team/live）</h2>")
if ($liveRows.Count -eq 0) { [void]$sb.Append("<div class='empty'>（还没有人登记；规矩见 AGENTS.md §9）</div>") }
else {
  [void]$sb.Append("<table><tr><th style='width:150px'>谁</th><th style='width:90px'>状态</th><th style='width:80px'>任务</th><th style='width:130px'>时间</th><th>说明</th></tr>")
  foreach ($r in $liveRows) {
    $cn = switch ($r.status) { 'working' { 'b-running;正在工作' } 'done' { 'b-idle;已收工' } 'blocked' { 'b-running;等裁决' } 'idle' { 'b-asleep;空闲' } default { 'b-asleep;未知' } }
    $parts = $cn -split ';'
    [void]$sb.Append("<tr><td>$(Esc $r.name)</td><td><span class='badge $($parts[0])'>$($parts[1])</span></td><td><code>$(Esc $r.task)</code></td><td>$(Esc $r.at)</td><td>$(Esc $r.note)</td></tr>")
  }
  [void]$sb.Append("</table>")
}
[void]$sb.Append("</section>")
# 团队职位与分工（.team/ROLES.md 的表格直接渲染）
$rolesFile = Join-Path $team 'ROLES.md'
$roleRows = @(); $roleHead = $null
if (Test-Path $rolesFile) {
  foreach ($ln in ([System.IO.File]::ReadAllLines($rolesFile, $enc))) {
    if ($ln -notmatch '^\|') { continue }
    if ($ln -match '^\|\s*-+') { continue }
    $cells = ($ln.Trim('|') -split '\|') | ForEach-Object { $_.Trim() }
    if ($cells.Count -lt 3) { continue }
    if ($cells[0] -match '^职位$') { $roleHead = $cells; continue }
    $roleRows += ,$cells
  }
}
if ($roleRows.Count -gt 0) {
  [void]$sb.Append("<section><h2>团队职位与分工（.team/ROLES.md）</h2><table>")
  [void]$sb.Append("<tr><th style='width:150px'>职位</th><th style='width:170px'>成员</th><th>职责与已完成代表</th></tr>")
  foreach ($r in $roleRows) {
    $pos = $r[0]; $who = $r[1]; $duty = ($r[2..($r.Count-1)] -join ' · ')
    $isReserve = $pos -like '*备用*'
    $cls = if ($isReserve) { 'b-asleep' } else { 'b-active' }
    [void]$sb.Append("<tr><td><span class='badge $cls'>$(Esc $pos)</span></td><td><code>$(Esc $who)</code></td><td>$(Esc $duty)</td></tr>")
  }
  [void]$sb.Append("</table><div class='m' style='margin-top:8px;color:#6f7a92'>⚠ 成员名字不可改（宿主把 name 当不可变身份字段、名册 append-only）；若「名字即职位」，见 ROLES.md §四 的新会话建队清单</div></section>")
}
[void]$sb.Append("<footer>刷新方式：说一句「刷新看板」，或运行 <code>pwsh -NoProfile -File .team\tools\dashboard.ps1</code>（纯读生成，不碰 profile / 不装插件）</footer></body></html>")

$out = Join-Path $team 'dashboard.html'
[System.IO.File]::WriteAllText($out, $sb.ToString(), $enc)
# 根目录副本：方便在 GUI 里点击打开（`.team` 这种点号目录在 Markdown 链接里容易被转义吃掉反斜杠）
$rootCopy = Join-Path $root 'team-dashboard.html'
[System.IO.File]::WriteAllText($rootCopy, $sb.ToString(), $enc)
"已生成: $out  ($([int]((Get-Item $out).Length/1024)) KB)"
"会话: " + (($rows | ForEach-Object { "$($_.role)=$($_.state)($($_.age)s)" }) -join '  ')
"任务行: $($taskRows.Count)  ｜ OUTBOX: $($outRows.Count)  ｜ 文件动态: $($changes.Count)  ｜ 阻塞: $($blocks.Count)"
if ($members.Count -gt 0) { "本会话队友（$($members.Count) 人）: " + (($members | ForEach-Object { $m = $_; $st = if ($live.ContainsKey($m.id)) { $live[$m.id].state } else { '?' }; "$($m.name)=$st" }) -join '  ') }
"共享任务: " + (($teamTasks | ForEach-Object { "$($_.id)=$($_.status)/$($_.owner)" }) -join '  ')
