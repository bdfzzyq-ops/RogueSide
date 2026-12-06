# ============================================================================
# 素材独立复核（团队级正本，test owner）：逐帧 alpha 包围盒
# ============================================================================
# 口径 = **本体高度，不含脚下阴影**（DECISIONS.md D-12'）。
# 方法照抄 `.tmpY/verify-assets.ps1`（组长用的同一种量法），本文件是**版本化正本**，
# 放在 `.team/tools/` 而不是 `.tmpY/`（后者是临时目录，不作为交付物）。
#
# 运行：pwsh -NoProfile -File .team\tools\verify-assets.ps1
# 只读 assets/**；不写任何文件。
#
# 判定目标（BOARD.md C20 / STATE.md §7 的 23:1x 更新块）：
#   spr_player.png        672×48（14 帧）  本体 36（±1）      帧格 48×48
#   spr_bullet_player.png 12×12            绘制高 ≥ 8         帧格 12×12
#   spr_bullet_enemy.png  12×12            绘制宽 ≤ 12        帧格 12×12
# 另附 2 个对照（近战/远程杂兵），一起量以便查"素材又被改回去了"。
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '..\..\assets'   # .team\tools\ -> 工程根\assets
$root = (Resolve-Path $root).Path

function Measure-Sprite([string]$path, [int]$cellW, [int]$cellH) {
  $bmp = [System.Drawing.Bitmap]::FromFile($path)
  $frames = [int][Math]::Floor($bmp.Width / $cellW); if ($frames -lt 1) { $frames = 1 }
  $maxH = 0; $maxW = 0; $maxFrame = -1
  $perFrame = @()
  for ($f = 0; $f -lt $frames; $f++) {
    $minY = 99999; $maxY = -1; $minX = 99999; $maxX = -1
    for ($y = 0; $y -lt $cellH; $y++) {
      for ($x = 0; $x -lt $cellW; $x++) {
        $c = $bmp.GetPixel($f * $cellW + $x, $y)
        if ($c.A -gt 0) {
          if ($y -lt $minY) { $minY = $y }
          if ($y -gt $maxY) { $maxY = $y }
          if ($x -lt $minX) { $minX = $x }
          if ($x -gt $maxX) { $maxX = $x }
        }
      }
    }
    $h = if ($maxY -ge 0) { $maxY - $minY + 1 } else { 0 }
    $w = if ($maxX -ge 0) { $maxX - $minX + 1 } else { 0 }
    $perFrame += $h
    if ($h -gt $maxH) { $maxH = $h; $maxW = $w; $maxFrame = $f }
  }
  $res = [pscustomobject]@{
    File      = Split-Path $path -Leaf
    Canvas    = "$($bmp.Width)x$($bmp.Height)"
    Frames    = $frames
    MaxBodyH  = $maxH
    MaxBodyW  = $maxW
    AtFrame   = $maxFrame
    PerFrameH = ($perFrame -join '/')
    MTime     = (Get-Item $path).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
  }
  $bmp.Dispose()
  return $res
}

$targets = @(
  @{ p = "$root\sprites\spr_player.png";        w = 48; h = 48; note = '本体 36±1' },
  @{ p = "$root\sprites\spr_enemy_melee.png";   w = 48; h = 48; note = '24~36（建议 33）' },
  @{ p = "$root\sprites\spr_enemy_ranged.png";  w = 48; h = 48; note = '24~36（建议 27）' },
  @{ p = "$root\sprites\spr_bullet_player.png"; w = 12; h = 12; note = '画布 12x12、绘制高 ≥8' },
  @{ p = "$root\sprites\spr_bullet_enemy.png";  w = 12; h = 12; note = '画布 12x12、绘制宽 ≤12' }
)
$rows = @()
foreach ($t in $targets) {
  if (-not (Test-Path $t.p)) { $rows += [pscustomobject]@{ File = (Split-Path $t.p -Leaf); Canvas = '缺失'; Frames = 0; MaxBodyH = 0; MaxBodyW = 0; AtFrame = -1; PerFrameH = ''; MTime = 'n/a'; Note = $t.note }; continue }
  $r = Measure-Sprite $t.p $t.w $t.h
  $r | Add-Member -NotePropertyName Note -NotePropertyValue $t.note
  $rows += $r
}
"=== 逐帧 alpha 包围盒实测（本体口径，不含阴影；D-12'） ==="
"运行时刻：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
"assets 根：$root"
""
$rows | Select-Object File, Canvas, Frames, MaxBodyH, MaxBodyW, AtFrame, MTime, Note | Format-Table -AutoSize
"逐帧高度明细："
$rows | ForEach-Object { "  {0,-26} {1}" -f $_.File, $_.PerFrameH }
""
"=== 判定 ==="
$pl = $rows | Where-Object { $_.File -eq 'spr_player.png' }
if ($pl) {
  $canvasOK = ($pl.Canvas -eq '672x48' -and $pl.Frames -eq 14)
  $ok = ($pl.MaxBodyH -ge 35 -and $pl.MaxBodyH -le 37)
  "玩家   画布 $($pl.Canvas) / $($pl.Frames) 帧（期望 672x48 / 14 = $(if ($canvasOK) {'OK'} else {'不符'})）；本体 $($pl.MaxBodyH)px（目标 36±1） → " + $(if ($ok) { '✅ 达标' } else { '❌ 未达标' })
  $uniq = @($pl.PerFrameH -split '/' | Select-Object -Unique)
  $allSame = ($uniq.Count -eq 1)
  "       逐帧是否全等：$(if ($allSame) { "是，14 帧全部 $($pl.MaxBodyH)px" } else { "否 —— $($pl.PerFrameH)" })"
}
$bp = $rows | Where-Object { $_.File -eq 'spr_bullet_player.png' }
if ($bp) { "玩家弹 画布 $($bp.Canvas) 绘制 $($bp.MaxBodyW)x$($bp.MaxBodyH) → " + $(if ($bp.Canvas -eq '12x12' -and $bp.MaxBodyH -ge 8) { '✅ 达标' } else { '❌ 未达标（需 12x12 且绘制高 ≥8）' }) }
$be = $rows | Where-Object { $_.File -eq 'spr_bullet_enemy.png' }
if ($be) { "敌方弹 画布 $($be.Canvas) 绘制 $($be.MaxBodyW)x$($be.MaxBodyH) → " + $(if ($be.Canvas -eq '12x12' -and $be.MaxBodyW -le 12) { '✅ 达标' } else { '❌ 未达标（需 12x12 且绘制宽 ≤12）' }) }
$ml = $rows | Where-Object { $_.File -eq 'spr_enemy_melee.png' }
if ($ml) { "近战兵 本体 $($ml.MaxBodyH)px（32÷$($ml.MaxBodyH) = $([Math]::Round(32 / $ml.MaxBodyH * 100, 1))%，D-28 要求 ≤100%）" }
$rg = $rows | Where-Object { $_.File -eq 'spr_enemy_ranged.png' }
if ($rg) { "远程兵 本体 $($rg.MaxBodyH)px（26÷$($rg.MaxBodyH) = $([Math]::Round(26 / $rg.MaxBodyH * 100, 1))%）" }
