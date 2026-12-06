import io, os
ROOT = r'D:\Project\Game'
p = os.path.join(ROOT, 'tests/groups/g24_mage.gd')
s = io.open(p, encoding='utf-8', newline='').read()
c = '\r\n' in s
s = s.replace('\r\n', '\n')
old = '''	var b := BulletSpawner.spawn(main.bullets, scene, w, p.global_position, Vector2.RIGHT, false)
	_check("③ 法球带着追踪参数出生",'''
new = '''	var b := BulletSpawner.spawn(main.bullets, scene, w, p.global_position, Vector2.RIGHT, false)
	if b != null:
		# 【`D-302`】追踪要等 0.5s；把弹速压慢，免得还没开始追就撞墙自毁
		b.speed = 120.0
	_check("③ 法球带着追踪参数出生",'''
assert s.count(old) == 1
s = s.replace(old, new, 1)
if c:
    s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('g24 speed slowed')
