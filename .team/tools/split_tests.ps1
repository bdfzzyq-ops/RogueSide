# task-26：把 tests/auto_test.gd 按功能组拆成多个测试脚本 + 一个 runner。
# 纪律：**零行为变更的搬运** —— 只换文件组织，断言内容一字不改。
$ErrorActionPreference = 'Stop'
$root = 'D:\Project\Game'
$src  = Join-Path $root 'tests\auto_test.gd.bak'
$enc  = New-Object System.Text.UTF8Encoding($false)
$lines = [System.IO.File]::ReadAllLines($src, $enc)
$total = $lines.Count

# ---- 1. 找所有顶层 func 起点（`func `/`static func `，无缩进）----
$starts = @()
for ($i = 0; $i -lt $total; $i++) {
    if ($lines[$i] -match '^(static )?func \w+\(') { $starts += $i }
}
if ($starts.Count -eq 0) { throw 'no top-level func found' }

# ---- 2. 切块：每块 = 一个 func 到下一个 func 前一行 ----
$blocks = @{}
$order  = @()
for ($k = 0; $k -lt $starts.Count; $k++) {
    $s = $starts[$k]
    $e = if ($k + 1 -lt $starts.Count) { $starts[$k + 1] - 1 } else { $total - 1 }
    $name = [regex]::Match($lines[$s], '^(?:static )?func (\w+)\(').Groups[1].Value
    $blocks[$name] = @{ start = $s; end = $e }
    $order += $name
}
Write-Output ("func blocks: " + $order.Count)

# ---- 3. `_run()` 里的执行顺序（权威顺序，不靠猜）----
$runText = ($lines[$blocks['_run'].start..$blocks['_run'].end] -join "`n")
$callOrder = [regex]::Matches($runText, 'await (_test_\w+)\(\)') | ForEach-Object { $_.Groups[1].Value }
Write-Output ("run() test calls: " + $callOrder.Count)

# ---- 4. 分组（按 `_run()` 的顺序切成连续的段；顺序不变 ⇒ 共享状态语义不变）----
$groupDefs = @(
    @{ id = 'g01_move_aim_shoot';  n = 12; title = '移动 / 八方向 / 瞄准 / 射击 / 近战基础' },
    @{ id = 'g02_character_dash';  n = 6;  title = '角色特质 / 冲刺 / 敌人基础走位' },
    @{ id = 'g03_room_save_menu';  n = 15; title = '房间流 / 存档 / 设置 / 菜单 / 镜头震动' },
    @{ id = 'g04_visual_height';   n = 6;  title = '视觉高度轴 / 影子 / 浮空 / 抛起' },
    @{ id = 'g05_pause_dev_cam';   n = 5;  title = '暂停 / 开发者模式 / 相机 / 判定≤视觉' },
    @{ id = 'g06_anim_terrain';    n = 11; title = '动画接线 / 地形 2.5D / 朝向 / 手持挥砍' },
    @{ id = 'g07_items_inventory'; n = 5;  title = '背包丢弃 / 手持物 / 新武器 / 回血 / 遮挡' },
    @{ id = 'g08_enemy_types';     n = 6;  title = '敌方 8 方向层 / 哥布林数据 / 行为外壳' },
    @{ id = 'g09_shop_boss_waves'; n = 9;  title = '商店 / Boss / 敌型注册表 / 波次编成 / 音效箭矢 / 前摇骨架 / 祭祀法师' },
    @{ id = 'g10_wiring_loot';     n = 18; title = '暴击 / 图标 / 枪口 / 背包 UI / 弹药换弹 / HUD / 掉落 / 商店库' }
)
$sum = ($groupDefs | ForEach-Object { $_.n } | Measure-Object -Sum).Sum
if ($sum -ne $callOrder.Count) { throw ("group sizes $sum != calls " + $callOrder.Count) }

# ---- 5. 写 test_base.gd（公共基础设施：consts/vars + 所有非测试、非 _ready/_run 的 func）----
$headerEnd = $starts[0] - 1
# 头部：保留注释与 const/var，去掉 `extends Node`（改由 class_name + extends 提供）
$header = @()
foreach ($i in 0..$headerEnd) {
    if ($lines[$i] -match '^extends Node\s*$') { continue }
    $header += $lines[$i]
}
$basePart = @('class_name TestBase', 'extends Node', '') + $header
foreach ($name in $order) {
    if ($name -like '_test_*') { continue }
    if ($name -eq '_ready' -or $name -eq '_run') { continue }
    $b = $blocks[$name]
    $basePart += ''
    $basePart += $lines[$b.start..$b.end]
}
[System.IO.File]::WriteAllLines((Join-Path $root 'tests\test_base.gd'), $basePart, $enc)
Write-Output ("test_base.gd lines: " + $basePart.Count)

# ---- 6. 写各组文件 ----
$idx = 0
$groupFilePaths = @()
foreach ($g in $groupDefs) {
    $mine = @()
    for ($j = 0; $j -lt $g.n; $j++) { $mine += $callOrder[$idx + $j] }
    $idx += $g.n
    $out = @()
    $out += 'extends TestBase'
    $out += ''
    $out += ('## 【task-26】测试组 {0} —— {1}' -f $g.id, $g.title)
    $out += '##'
    $out += '## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`'
    $out += '## ```'
    $out += ('##   & ''D:\Godot\Godot_console.exe'' --headless --path ''D:\Project\Game'' res://tests/auto_test.tscn -- --group=' + $g.id)
    $out += '## ```'
    $out += '## ⚠ 组内**顺序**与拆分前 `_run()` 里的顺序一致；组间顺序由 runner 保证（见 `tests/auto_test.gd`）。'
    $out += ''
    $out += ('const GROUP_ID := &"{0}"' -f $g.id)
    $out += ''
    $out += '## 本组的全部用例（顺序 = 拆分前 `_run()` 里的顺序）'
    $out += 'func run_all() -> void:'
    foreach ($t in $mine) { $out += ('	await {0}()' -f $t) }
    foreach ($t in $mine) {
        $b = $blocks[$t]
        $out += ''
        $out += $lines[$b.start..$b.end]
    }
    $file = Join-Path $root ('tests\groups\' + $g.id + '.gd')
    $dir = Split-Path $file -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [System.IO.File]::WriteAllLines($file, $out, $enc)
    $groupFilePaths += ('res://tests/groups/' + $g.id + '.gd')
    Write-Output ('  ' + $g.id + ' <= ' + $mine.Count + ' tests')
}

# ---- 7. 写 runner（tests/auto_test.gd）----
$r = @()
$r += 'extends TestBase'
$r += ''
$r += '## ============================================================================'
$r += '## 无头自动验收测试 · **runner**（`task-26` 拆分后的入口）'
$r += '## ============================================================================'
$r += '##'
$r += '## 【运行】**全量**（= 拆分前的行为）'
$r += '## ```'
$r += '##   & ''D:\Godot\Godot_console.exe'' --headless --path ''D:\Project\Game'' res://tests/auto_test.tscn'
$r += '## ```'
$r += '## 【只跑一组】组 id 见 `tests/groups/*.gd` 的 `GROUP_ID`（也是文件名前缀）'
$r += '## ```'
$r += '##   ... res://tests/auto_test.tscn -- --group=g09_shop_boss_waves'
$r += '## ```'
$r += '##'
$r += '## 【拆分纪律（task-26）】**零行为变更的搬运**：'
$r += '##   · 组内顺序 = 拆分前 `_run()` 里的顺序（逐字照搬，不改断言内容）；'
$r += '##   · 组间顺序 = 下面 `GROUP_SCRIPTS` 的顺序（同样照搬）；'
$r += '##   · 公共基础设施全部在 `tests/test_base.gd`（`class_name TestBase`）。'
$r += '## ⚠ **测试是顺序共享状态的**（同一棵场景树、同一局游戏）⇒ 单独跑某一组时，'
$r += '##   前面各组的副作用不会发生；**依赖前置状态的组可能单独跑不过**（见 `.team/live/code.md` 的实测结论）。'
$r += ''
$r += '## 组的执行顺序（= 拆分前 `_run()` 的调用顺序）'
$r += 'const GROUP_SCRIPTS: Array[String] = ['
foreach ($p in $groupFilePaths) { $r += ('	"{0}",' -f $p) }
$r += ']'
$r += ''
$r += 'func _ready() -> void:'
$r += '	# 【必须在加载任何场景之前】把持久化改到临时文件 + 重置为默认设置。'
$r += '	App.use_test_environment()'
$r += ''
$r += '	main = MAIN_SCENE.instantiate()'
$r += '	add_child(main)'
$r += '	await _wait(3)'
$r += ''
$r += '	entities = main.get_node("Entities")'
$r += '	bullets = main.get_node("Bullets")'
$r += '	player = main.get_node("Entities/Player")'
$r += ''
$r += '	# 测试期间给玩家超大血量：否则会被测试用敌人打死，触发游戏正常的"死亡→延迟重开"'
$r += '	player.health.max_health = 500'
$r += '	main.run_seed = TEST_SEED'
$r += '	main._start_run()'
$r += ''
$r += '	await _run()'
$r += ''
$r += '## 只跑一组时用的筛选（`-- --group=<id>`）；空 = 全量'
$r += 'func _selected_group() -> String:'
$r += '	for a in OS.get_cmdline_user_args():'
$r += '		if a.begins_with("--group="):'
$r += '			return a.substr("--group=".length())'
$r += '	return ""'
$r += ''
$r += 'func _run() -> void:'
$r += '	print("========== 自动验收测试 ==========")'
$r += '	var only := _selected_group()'
$r += '	if not only.is_empty():'
$r += '		print("  （只跑一组：%s）" % only)'
$r += '	for path in GROUP_SCRIPTS:'
$r += '		var g: TestBase = (load(path) as GDScript).new()'
$r += '		if g == null:'
$r += '			push_error("测试组加载失败：%s" % path)'
$r += '			failures += 1'
$r += '			continue'
$r += '		if not only.is_empty() and String(g.GROUP_ID) != only:'
$r += '			g.free()'
$r += '			continue'
$r += '		# 把共享引用交给组（组**不自己**建主场景 ⇒ 全量/单组都只有一棵树）'
$r += '		g.main = main'
$r += '		g.player = player'
$r += '		g.entities = entities'
$r += '		g.bullets = bullets'
$r += '		add_child(g)'
$r += '		await g.run_all()'
$r += '		checks += g.checks'
$r += '		failures += g.failures'
$r += '		g.queue_free()'
$r += '	print("==================================")'
$r += '	print("检查 %d 项，失败 %d 项" % [checks, failures])'
$r += '	print("RESULT: %s" % ("PASS" if failures == 0 else "FAIL"))'
$r += '	get_tree().quit(1 if failures > 0 else 0)'
[System.IO.File]::WriteAllLines($src, $r, $enc)
Write-Output ('runner written; backup of original kept at tests/auto_test.gd.bak')
Write-Output 'DONE'
