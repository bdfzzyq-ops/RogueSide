import io, os

ROOT = r'D:\Project\Game'
rel = 'tests/groups/g24_mage.gd'
p = os.path.join(ROOT, rel)
s = io.open(p, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
if crlf:
    s = s.replace('\r\n', '\n')

old_call = '\tawait _test_tier_two()\n'
assert s.count(old_call) == 1
s = s.replace(old_call, old_call + '\tawait _test_wooden_staff_behavior()  # 【D-248】木制法杖：法力代价 + 三发 + 弱追踪\n')

BODY = '''

## 【`D-248`】木制法杖：每次开火扣 5 法力、三发弱追踪、蓝不够就不开火。
func _test_wooden_staff_behavior() -> void:
	print("[D-248 木制法杖：法力代价 / 三发 / 弱追踪]")
	var p := main.player
	p.set_character(CharacterData.create("mage"))
	main._start_run()
	await _wait(3)
	var w := WeaponLibrary.create("wooden_staff")
	p.weapons.equip(0, w)
	p.weapons.current_slot = 0
	await _wait(2)

	# ① 扣费函数：够就扣、不够就一分不扣
	p.mana = 100.0
	_check("① 法力 100 ⇒ 扣 5 后余 95", p._spend_attack_mana(5) and is_equal_approx(p.mana, 95.0),
		"mana=%.1f" % p.mana)
	p.mana = 3.0
	_check("① 法力 3 < 5 ⇒ 返回 false 且不扣", not p._spend_attack_mana(5) and is_equal_approx(p.mana, 3.0),
		"mana=%.1f" % p.mana)

	# ② 真开火：够蓝 ⇒ 一次三发；不够蓝 ⇒ 一发都不出
	var scene: PackedScene = load("res://scenes/bullet.tscn")
	p.mana = 100.0
	var before := _bullet_count()
	p.weapons._fire_gun(w, p.global_position, Vector2.RIGHT, false)
	await _wait(2)
	var after := _bullet_count()
	_check("② 一次开火生成 3 发（三连法球）", after - before == 3, "before=%d after=%d" % [before, after])
	_check("② 开火扣了 5 点法力", p.mana <= 95.1, "mana=%.1f" % p.mana)

	p.mana = 1.0
	var before2 := _bullet_count()
	p.weapons._fire_gun(w, p.global_position, Vector2.RIGHT, false)
	await _wait(2)
	_check("② 法力不足 ⇒ 一发都不生成（门禁生效）", _bullet_count() == before2,
		"before=%d after=%d" % [before2, _bullet_count()])

	# ③ 弱追踪：目标在正上方，朝右飞的法球应当被掰向上
	_clear_enemies()
	for c in main.bullets.get_children():
		c.queue_free()
	await _wait(2)
	var e := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"),
		p.global_position + Vector2(0.0, -110.0), &"warrior_yellow")
	e.health.reset()
	await _wait(2)
	var b := BulletSpawner.spawn(main.bullets, scene, w, p.global_position, Vector2.RIGHT, false)
	_check("③ 法球带着追踪参数出生", b != null and b.homing_turn > 0.0 and b.homing_range > 0.0,
		"" if b == null else "turn=%.2f range=%.0f" % [b.homing_turn, b.homing_range])
	await _wait(10)
	var dir_y := 0.0
	if b != null and is_instance_valid(b):
		dir_y = b.direction.y
	_check("③ 飞行若干帧后方向被掰向目标（direction.y < 0）", dir_y < -0.02,
		"dir.y=%.3f" % dir_y)

	_clear_enemies()
	for c in main.bullets.get_children():
		if is_instance_valid(c):
			c.queue_free()
	p.set_character(CharacterData.create("ranger"))
	main._start_run()
	await _wait(3)


func _bullet_count() -> int:
	var n := 0
	for c in main.bullets.get_children():
		if c is Bullet and is_instance_valid(c):
			n += 1
	return n
'''

s = s.rstrip('\n') + '\n' + BODY
if crlf:
    s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('g24 wooden staff test appended crlf=%s' % crlf)
