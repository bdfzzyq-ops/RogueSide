extends SceneTree

## 【一次性探针，非测试组】读 6 首 BGM 的**真实时长 / loop 标志 / 流类型**，给 `task-67` 的报告用。
## ⚠ `--script` 通道**不注册 autoload** ⇒ 这里⛔不引用 `App`/`Bgm`，只做 `load()` + `get_length()`。
## 跑法：& 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' --script res://tests/_probe_bgm_lengths.gd

func _initialize() -> void:
	var keys: Array[String] = ["menu", "room", "boss", "rest", "shop", "settle"]
	for k in keys:
		var p := "res://assets/audio/bgm/%s.ogg" % k
		if not ResourceLoader.exists(p):
			print("PROBE %-6s MISSING %s" % [k, p])
			continue
		var s: AudioStream = load(p) as AudioStream
		if s == null:
			print("PROBE %-6s LOAD_FAIL %s" % [k, p])
			continue
		var loop_str := "n/a"
		if s is AudioStreamOggVorbis:
			loop_str = str((s as AudioStreamOggVorbis).loop)
		print("PROBE %-6s len=%.2f loop=%s class=%s" % [k, s.get_length(), loop_str, s.get_class()])
	quit()
