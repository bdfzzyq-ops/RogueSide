import io, os
ROOT = r'D:\Project\Game'
rel = 'scripts/combat/mist_cone.gd'
p = os.path.join(ROOT, rel)
s = io.open(p, encoding='utf-8', newline='').read()
c = '\r\n' in s
s = s.replace('\r\n', '\n')

i = s.index('func _draw() -> void:')
new = '''func _draw() -> void:
	# 【`D-313d`】用户 2026-10-25：「去掉梯形轮廓，增多圆形数量就对了」
	# ⇒ 不再画任何多边形（底雾梯形/枪口亮锥全删），整片雾**只由圆形雾团组成**：
	#    条数 5 → 9，每条 7 → 14 团，另在枪口补一圈小团；
	#    全部由 `_time` 驱动、确定性（⛔ 不用 rng，否则每帧重画会闪）。
	var half := deg_to_rad(half_deg)
	# ① 喷流主体：9 条 lane × 14 团，相位错开逐团往外冲
	var JETS := 9
	var PUFFS := 14
	for j in JETS:
		var lane: float = -half + 2.0 * half * (float(j) + 0.5) / float(JETS)
		var phase: float = fmod(_time * 1.7 + float(j) * 0.211, 1.0)
		for i in PUFFS:
			var u: float = fmod(phase + float(i) / float(PUFFS), 1.0)
			var dist: float = radius * (0.10 + 0.90 * u)
			# 横向摆动：越靠近枪口越大（喷出去时还在摆，远处已经拉直）
			var wob: float = sin(_time * 16.0 + float(i) * 1.3 + float(j) * 2.1) * 0.075
			var a2: float = lane + wob * (1.0 - u)
			var p := Vector2.RIGHT.rotated(a2) * dist
			var rad: float = 1.4 + 3.6 * (1.0 - u)
			var fade: float = 0.30 * (1.0 - u * 0.82)
			draw_circle(p, rad, Color(Palette.GOBLIN_Y_HI, fade))
			# 每团再压一个小的暗芯，让雾有层次（不是一片死亮）
			draw_circle(p, maxf(0.9, rad * 0.45), Color(Palette.GOBLIN_Y_MID, fade * 0.55))
	# ② 枪口一团密集小圆：代替原来的"亮锥"，让根部看起来是喷出来的
	var core_len: float = radius * 0.20
	var flick: float = 0.72 + 0.28 * sin(_time * 26.0)
	for k in 12:
		var a3: float = -half * 0.6 + 1.2 * half * float(k) / 11.0
		var d3: float = core_len * (0.25 + 0.75 * float(k % 4) / 3.0)
		var p3 := Vector2.RIGHT.rotated(a3) * d3
		var r3: float = 2.6 + 1.4 * (1.0 - d3 / maxf(core_len, 0.001))
		draw_circle(p3, r3, Color(Palette.GOBLIN_Y_HI, 0.26 * flick))
		draw_circle(p3, maxf(1.0, r3 * 0.5), Color(Palette.GOBLIN_Y_MID, 0.20 * flick))
'''
s = s[:i] + new
if c:
    s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('mist draw rewritten, crlf=%s' % c)
