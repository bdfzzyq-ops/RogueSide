extends SceneTree
## ============================================================================
## 【`task-41` / `D-133` · P0 冒烟 **L1**】"GodotSteam 真的活着"的最小判据
## ============================================================================
## 判据（只依赖"原生库加载 + 类注册"，⛔ **不需要 Steam 客户端、不需要 AppID**）：
##   ① **编译期**：本文件能写出 `Steam` / `SteamProjectSettings` 两个**全局标识符** ⇒ 类已注册；
##   ② **运行期**：两者非 null，且 `Engine.has_singleton()` 都为真、`get_singleton()` 与标识符**同一个对象**。
##
## 怎么跑（**装完 v4.23.1 之后**）：
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' --script res://tests/steam_smoke_l1.gd
##   期望：打印 `[steam L1] PASS`、退出码 0、`SCRIPT ERROR` = 0。
##
## ⚠ **现在（未安装）跑/查它一定会失败** —— 而且是**按设计**失败：
##   `--check-only --script res://tests/steam_smoke_l1.gd` ⇒ `Identifier not found: Steam`
##   ⇒ 这条**本身就是"装没装"的判别器**（装前必红、装后必绿）。
## ⛔ 本文件**不在** `auto_test` 套件里（不被任何场景引用）⇒ 不影响全量；
##   ⛔ 也**不要**把它加进 `auto_test`，否则未装 Steam 的环境会整体 parse 失败（`D-38` 家族）。
##
## L2（需要 Steam 在跑 + `steam_appid.txt`）另做：见 `.team/roles/code2.md §十七.5`
##   —— `steamInitEx()` 的返回键名/读 AppID 方法名要先对照同 tag 的
##   `doc_classes/Steam.xml`（<https://codeberg.org/godotsteam/godotsteam/src/tag/v4.23.1/doc_classes>）再落断言。

func _initialize() -> void:
	var s: Object = Steam                    # ① 编译期判据（装前这里就 parse 失败）
	var ps: Object = SteamProjectSettings
	var checks := {
		"Steam != null": s != null,
		"SteamProjectSettings != null": ps != null,
		'Engine.has_singleton("Steam")': Engine.has_singleton("Steam"),
		'Engine.has_singleton("SteamProjectSettings")': Engine.has_singleton("SteamProjectSettings"),
		'get_singleton("Steam") 与标识符同一对象': Engine.get_singleton("Steam") == s,
		'get_singleton("SteamProjectSettings") 与标识符同一对象': Engine.get_singleton("SteamProjectSettings") == ps,
	}
	var bad: Array[String] = []
	for k: String in checks.keys():
		print("  [steam L1] %-52s %s" % [k, "✅" if checks[k] else "❌"])
		if not checks[k]:
			bad.append(k)
	var ok := bad.is_empty()
	print("[steam L1] %s（%d/%d 项；⛔ 未调用 steamInitEx、不依赖 AppID）"
		% ["PASS" if ok else "FAIL", checks.size() - bad.size(), checks.size()])
	quit(0 if ok else 1)
