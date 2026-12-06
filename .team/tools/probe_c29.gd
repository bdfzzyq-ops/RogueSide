extends SceneTree
## 临时诊断（test owner）：C29 远程开火到底有没有发生
const MAIN := "res://scenes/main.tscn"
const CHAR := preload("res://scripts/data/character_data.gd")

func _initialize() -> void:
	await go()

func _w(n: int) -> void:
	for i in n:
		await physics_frame

func go() -> void:
	var app := get_root().get_node_or_null("App")
	if app != null:
		app.use_test_environment()
	var main = load(MAIN).instantiate()
	get_root().add_child(main)
	await _w(3)
	var p = main.get_node("Entities/Player")
	var bullets: Node = main.get_node("Bullets")
	var entities: Node = main.get_node("Entities")
	for c in entities.get_children():
		if c != p:
			entities.remove_child(c)
			c.queue_free()
	p.health.max_health = 500
	p.health.reset()
	p.set_character(CHAR.create("ranger"))
	await _w(6)
	p.global_position = Vector2(432, 272)
	p.velocity = Vector2.ZERO
	p.aim_override = Vector2.RIGHT
	var w = p.weapons.current_weapon()
	print("武器=%s is_melee=%s melee_weapon=%s fire_len=%.4f has_fire=%s state=%d slot=%d" % [
		w.id, w.is_melee(), p.is_melee_weapon(), p._fire_anim_len,
		p.body.sprite_frames.has_animation(&"fire"), p.state, p.weapons.current_slot])
	var n0: int = bullets.get_child_count()
	Input.action_press("fire")
	for i in 10:
		await physics_frame
		if i == 2:
			Input.action_release("fire")
		print("  f%-2d just=%-5s held=%-5s timer=%.4f anim=%-6s bullets=%d cd=%.3f" % [
			i, str(Input.is_action_just_pressed("fire")), str(Input.is_action_pressed("fire")),
			p._fire_anim_timer, str(p.body.animation), bullets.get_child_count(), p.weapons._cooldown])
	Input.action_release("fire")
	print("子弹 +%d" % (bullets.get_child_count() - n0))
	quit()
