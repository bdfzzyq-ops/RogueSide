import io, os
ROOT = r'D:\Project\Game'
p = os.path.join(ROOT, 'tests/groups/g24_mage.gd')
s = io.open(p, encoding='utf-8', newline='').read()
c = '\r\n' in s
s = s.replace('\r\n', '\n')

old = '''	await _wait(10)
	var dir_y := 0.0
	if b != null and is_instance_valid(b):
		dir_y = b.direction.y
	_check("③ 飞行若干帧后方向被掰向目标（direction.y < 0）", dir_y < -0.02,'''
new = '''	# 【`D-302`】木制法杖加了 `homing_delay = 0.5`：近距离先看清是三颗，再开始追
	await _wait(10)
	var early_y := 0.0
	if b != null and is_instance_valid(b):
		early_y = b.direction.y
	_check("③ 【`D-302`】起飞 0.17s 内**还没开始追踪**（各飞各的，看清颗数）",
		absf(early_y) < 0.02, "dir.y=%.3f" % early_y)
	await _wait(30)
	var dir_y := 0.0
	if b != null and is_instance_valid(b):
		dir_y = b.direction.y
	_check("③ 过了 `homing_delay` 后方向被掰向目标（direction.y < 0）", dir_y < -0.02,'''

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new, 1)
if c:
    s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('g24 homing delay test updated')
