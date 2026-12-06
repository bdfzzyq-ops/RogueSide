extends SceneTree

## 【一次性工具】给存档加 100000 局外货币（用户 2026-10-24 要求）。
## 用法：Godot_console.exe --headless --path D:\Project\Game --script res://.team/tools/_grant_currency.gd

func _init() -> void:
	var path := "user://save.tres"
	var s: SaveData = null
	if ResourceLoader.exists(path):
		s = load(path) as SaveData
	if s == null:
		s = SaveData.new()
	var before := s.premium_currency
	s.premium_currency = before + 100000
	var err := ResourceSaver.save(s, path)
	print("premium_currency: %d -> %d (save err=%d)" % [before, s.premium_currency, err])
	quit()
