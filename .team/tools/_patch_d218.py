import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
p = os.path.join(ROOT, 'scripts', 'level', 'arena_floor.gd')
s = io.open(p, encoding='utf-8', newline='\n').read()


def sub1(old, new):
    global s
    assert s.count(old) == 1, (old[:50], s.count(old))
    s = s.replace(old, new)


# ---- 1. 新贴图常量
sub1('''const DECOR_STATUE: Texture2D = preload("res://assets/sprites/decor/decor_statue.png")''',
     '''const DECOR_STATUE: Texture2D = preload("res://assets/sprites/decor/decor_statue.png")

## 【`D-218`】第 2 关（沙漠）的地形与掩体贴图 —— 与森林那套同尺寸、同风格（平涂硬边、1px 描边）。
## ⛔ 与森林并列而不是替换：`is_forest()` 那条线逐位不变（g06 钉着森林的 α 包围盒与碰撞口径）。
const DESERT_FLOOR: Texture2D = preload("res://assets/sprites/decor/desert_floor.png")
const DESERT_WALL: Texture2D = preload("res://assets/sprites/decor/desert_wall.png")
const DECOR_OBELISK: Texture2D = preload("res://assets/sprites/decor/decor_obelisk.png")
const DECOR_RUIN: Texture2D = preload("res://assets/sprites/decor/decor_ruin.png")
const DECOR_BONES: Texture2D = preload("res://assets/sprites/decor/decor_bones.png")
const DECOR_CACTUS: Texture2D = preload("res://assets/sprites/decor/decor_cactus.png")
const DECOR_POTS: Texture2D = preload("res://assets/sprites/decor/decor_pots.png")
const DECOR_SKULL: Texture2D = preload("res://assets/sprites/decor/decor_skull.png")''')

# ---- 2. is_desert + decor_texture_for 分支
sub1('''func is_forest() -> bool:
	return stage == 1''',
     '''func is_forest() -> bool:
	return stage == 1

## 【`D-218`】第 2 关 = 沙漠主题。
func is_desert() -> bool:
	return stage == 2''')

sub1('''	if not is_forest():
		return null''',
     '''	if is_desert():
		# 沙漠：按矩形尺寸选池（确定性，⛔ 不用随机 —— 随机会让掩体每帧变脸）
		if wider >= 96:
			pool = [DECOR_RUIN, DECOR_OBELISK]
		elif wider >= 64:
			pool = [DECOR_BONES, DECOR_CACTUS, DECOR_POTS]
		else:
			pool = [DECOR_SKULL]
		return pool[posmod(h, pool.size())]
	if not is_forest():
		return null''')

# ---- 3. α 包围盒表：补 6 张沙漠掩体（g06 会逐张重扫 α 与此表比对）
sub1('''	&"decor_statue": Rect2(5, 3, 59, 93),''',
     '''	&"decor_statue": Rect2(5, 3, 59, 93),
	# 【`D-218`】沙漠掩体（值与 `assets/sprites/decor/decor_*.png` 的 α 包围盒逐像素一致）
	&"decor_obelisk": Rect2(12, 11, 40, 85),
	&"decor_ruin": Rect2(8, 44, 88, 52),
	&"decor_bones": Rect2(6, 18, 53, 46),
	&"decor_cactus": Rect2(12, 12, 44, 52),
	&"decor_pots": Rect2(6, 22, 40, 26),
	&"decor_skull": Rect2(1, 9, 31, 39),''')

# ---- 4. 碰撞口径：森林 / 沙漠都走「贴图实心区」
sub1('''func pillar_collision_rect(r: Rect2) -> Rect2:
	if not is_forest():
		return r
	var tex := decor_texture_for(r)''',
     '''func pillar_collision_rect(r: Rect2) -> Rect2:
	var tex := decor_texture_for(r)''')

# ---- 5. set_stage：沙漠换地形/边界贴图
sub1('''	if is_forest():
		floor_texture = FOREST_FLOOR
		wall_texture = FOREST_HEDGE
	else:''',
     '''	if is_forest():
		floor_texture = FOREST_FLOOR
		wall_texture = FOREST_HEDGE
	elif is_desert():
		floor_texture = DESERT_FLOOR
		wall_texture = DESERT_WALL
	else:''')

io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('arena_floor patched')
