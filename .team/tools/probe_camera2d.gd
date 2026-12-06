extends SceneTree
func _initialize() -> void:
	var c := Camera2D.new()
	print("HAS_limit_smoothed=", "limit_smoothed" in c)
	print("limit_smoothed_default=", c.limit_smoothed)
	print("position_smoothing_enabled_default=", c.position_smoothing_enabled)
	print("HAS_reset_smoothing=", c.has_method("reset_smoothing"))
	print("HAS_get_screen_center_position=", c.has_method("get_screen_center_position"))
	quit()
