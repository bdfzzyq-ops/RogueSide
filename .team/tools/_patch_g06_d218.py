import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
p = os.path.join(ROOT, 'tests', 'groups', 'g06_anim_terrain.gd')
s = io.open(p, encoding='utf-8', newline='\n').read()


def sub1(old, new):
    global s
    assert s.count(old) == 1, (old[:60], s.count(old))
    s = s.replace(old, new)


# ---- 1. 森林测试里那条「第 2 关 = 石墙」的反例：第 2 关现在是沙漠 ⇒ 反例换成第 3 关
sub1('''	floor_node.set_stage(2)
	_check("① 第 2 关 ⇒ `is_forest()` 为假（只换第 1 关）", not floor_node.is_forest(),
		"stage=%d" % floor_node.stage)
	_check("① 第 2 关 ⇒ 墙贴图换回石质（`tile_wall_top.png`）",''',
     '''	floor_node.set_stage(3)
	_check("① 第 3 关 ⇒ `is_forest()` 为假（森林只换第 1 关；第 2 关是沙漠，见 D-218）",
		not floor_node.is_forest(), "stage=%d" % floor_node.stage)
	_check("① 第 3 关 ⇒ 墙贴图换回石质（`tile_wall_top.png`）",''')

# ---- 2. α 包围盒逐张比对：把 6 张沙漠掩体也纳入（表里已补，漏扫就等于没测）
sub1('''	var names: Array[String] = [
		"decor_tent", "decor_tree", "decor_campfire", "decor_post", "decor_target", "decor_statue",
	]''',
     '''	var names: Array[String] = [
		"decor_tent", "decor_tree", "decor_campfire", "decor_post", "decor_target", "decor_statue",
		# 【`D-218`】沙漠掩体也必须进这张表：建在 `DECOR_ALPHA_BBOX` 里却没人验 = 静悄悄飘走
		"decor_obelisk", "decor_ruin", "decor_bones", "decor_cactus", "decor_pots", "decor_skull",
	]''')

# ---- 3. ⑥ 反例：第 2 关现在也有装饰 ⇒ 石墙反例改用第 3 关
sub1('''	# ⑥ 主题反例：石墙主题（第 2 关）没有装饰图 ⇒ 碰撞 = 逻辑矩形（逐位不变，不能顺手改了别人的手感）
	floor_node.set_stage(2)
	_check("⑥ 石墙主题 ⇒ `pillar_collision_rect()` 原样返回逻辑矩形",''',
     '''	# ⑥ 主题反例：石墙主题（第 3 关，**第 2 关已是沙漠**，见 `D-218`）没有装饰图
	#    ⇒ 碰撞 = 逻辑矩形（逐位不变，不能顺手改了别人的手感）
	floor_node.set_stage(3)
	_check("⑥ 石墙主题 ⇒ `pillar_collision_rect()` 原样返回逻辑矩形",''')

# ---- 4. 新增沙漠主题测试，插在森林测试之后
anchor = '''## ================================================================ 立绘：轮廓内破洞（D-182）'''
desert = '''## ================================================================ 沙漠主题（D-218）
## 【用户口径 2026-10-20】「继续完善第一大关的视觉效果，并着手第二大关」。
## 第 2 关 = 沙漠：地面/边界换 `desert_floor` / `desert_wall`，掩体换方尖碑 / 废墟 / 骨堆 /
## 仙人掌 / 陶罐 / 兽骨。**素材是脚本画的**（`.team/tools/_gen_desert_decor.py`，零生成额度），
## 风格对齐森林那套：平涂硬边、1px 描边、6~13 色。
## 【判据】① 主题开关只在第 2 关；② 贴图真的换成了沙漠那两张；③ 掩体拿得到沙漠装饰；
##        ④ 碰撞仍走「装饰图实心区」而不是逻辑矩形（否则沙漠掩体又会隐形挡人）。
func _test_desert_theme_decor() -> void:
	print("[沙漠主题：第 2 关地面/边界/掩体（D-218）]")
	var floor_node := main.floor_node
	_check("前提：关节点在", floor_node != null)
	if floor_node == null:
		return
	floor_node.set_stage(2)
	_check("① 第 2 关 ⇒ `is_desert()` 为真", floor_node.is_desert(),
		"stage=%d" % floor_node.stage)
	_check("① 第 2 关 ⇒ `is_forest()` 为假（两个主题互斥）", not floor_node.is_forest())
	_check("② 地面贴图 = 沙漠地（`desert_floor.png`）",
		floor_node.floor_texture != null
		and floor_node.floor_texture.resource_path.ends_with("desert_floor.png"),
		"tex=%s" % ("" if floor_node.floor_texture == null else floor_node.floor_texture.resource_path))
	_check("② 边界贴图 = 沙岩墙（`desert_wall.png`）",
		floor_node.wall_texture != null
		and floor_node.wall_texture.resource_path.ends_with("desert_wall.png"),
		"tex=%s" % ("" if floor_node.wall_texture == null else floor_node.wall_texture.resource_path))
	_check("② 六种沙漠素材文件都在",
		ArenaFloor.DESERT_FLOOR.resource_path == "res://assets/sprites/decor/desert_floor.png"
		and ArenaFloor.DESERT_WALL.resource_path == "res://assets/sprites/decor/desert_wall.png"
		and ArenaFloor.DECOR_OBELISK.resource_path == "res://assets/sprites/decor/decor_obelisk.png"
		and ArenaFloor.DECOR_RUIN.resource_path == "res://assets/sprites/decor/decor_ruin.png"
		and ArenaFloor.DECOR_BONES.resource_path == "res://assets/sprites/decor/decor_bones.png"
		and ArenaFloor.DECOR_CACTUS.resource_path == "res://assets/sprites/decor/decor_cactus.png")
	# ③ 尺寸选池：96 宽拿废墟/方尖碑，64 宽拿骨堆/仙人掌/陶罐，更窄拿兽骨
	var big := floor_node.decor_texture_for(Rect2(0.0, 0.0, 96.0, 96.0))
	var mid := floor_node.decor_texture_for(Rect2(0.0, 0.0, 64.0, 64.0))
	var tiny := floor_node.decor_texture_for(Rect2(0.0, 0.0, 32.0, 32.0))
	_check("③ 96 宽掩体 ⇒ 废墟或方尖碑",
		big != null and (big == ArenaFloor.DECOR_RUIN or big == ArenaFloor.DECOR_OBELISK),
		"tex=%s" % ("" if big == null else big.resource_path))
	_check("③ 64 宽掩体 ⇒ 骨堆 / 仙人掌 / 陶罐之一",
		mid != null and (mid == ArenaFloor.DECOR_BONES or mid == ArenaFloor.DECOR_CACTUS
			or mid == ArenaFloor.DECOR_POTS),
		"tex=%s" % ("" if mid == null else mid.resource_path))
	_check("③ 32 宽掩体 ⇒ 兽骨",
		tiny != null and tiny == ArenaFloor.DECOR_SKULL,
		"tex=%s" % ("" if tiny == null else tiny.resource_path))
	_check("③ 同一矩形两次查询拿到同一张（确定性，不会每帧换脸）",
		floor_node.decor_texture_for(Rect2(0.0, 0.0, 64.0, 64.0)) == mid)
	# ④ 碰撞口径：沙漠也走装饰图实心区
	var probe := Rect2(200.0, 200.0, 64.0, 64.0)
	var solid := floor_node.pillar_collision_rect(probe)
	_check("④ 沙漠掩体 ⇒ 碰撞 = 装饰图实心区（不是逻辑矩形）",
		not solid.is_equal_approx(probe), "solid=%s probe=%s" % [str(solid), str(probe)])
	# 回归：切回第 1 关仍按森林那套
	floor_node.set_stage(1)
	_check("⑤ 切回第 1 关 ⇒ 又变回森林（状态没被写死）",
		floor_node.is_forest() and not floor_node.is_desert()
		and floor_node.floor_texture == ArenaFloor.FOREST_FLOOR)
	main._start_run()
	await _wait(3)

'''
sub1(anchor, desert + anchor)

io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('g06 patched (desert theme test added)')
