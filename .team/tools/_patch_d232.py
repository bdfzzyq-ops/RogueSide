# -*- coding: utf-8 -*-
"""大厅：角色小人改用**各自立绘**（两个角色共用一份帧表 ⇒ 之前一模一样），并美化房间区。"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def sub1(rel, pairs):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    s = s.replace('\r\n', '\n')
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
    print('patched %s crlf=%s' % (rel, crlf))


old_room = '''## ---------------------------------------------------------------- 房间区
func _build_room() -> void:
	var bg := ColorRect.new()
	bg.color = Palette.TERRAIN_DARK
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(bg, ROOM_RECT)

	var zones := [
		[ZONE_CAMPFIRE, "篝火营地", Palette.HIT_GOLD],
		[ZONE_RANGE, "靶场", Palette.PLAYER_DARK],
		[ZONE_ARMORY, "武器库", Palette.STEEL_DARK],
		[ZONE_FIELD, "田地", Palette.GOBLIN_D_MID],
		[ZONE_WORKSHOP, "工坊", Palette.SKIN_DARK],
	]
	for z in zones:
		var r: Rect2 = z[0]
		var block := ColorRect.new()
		block.color = z[2]
		block.modulate.a = 0.55
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_rect(block, r)
		var lab := UiKit.label(String(z[1]), UiKit.SIZE_SMALL, Palette.TERRAIN_LIGHT)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_rect(lab, Rect2(r.position.x + 6.0, r.position.y + 4.0, r.size.x - 12.0, 14.0))

	# 篝火 / 靶子：直接拿现成装饰图，⛔ 不新画素材
	_add_deco("res://assets/sprites/decor/decor_campfire.png",
		Rect2(ZONE_CAMPFIRE.position + Vector2(23.0, 18.0), Vector2(64.0, 64.0)))
	_add_deco("res://assets/sprites/decor/decor_target.png",
		Rect2(ZONE_RANGE.position + Vector2(84.0, 26.0), Vector2(48.0, 48.0)))

	# 房间里的人：游侠在靶场练靶、武士在靶场劈稻草人（用户原话）
	_add_actor_button("ranger", SPOT_RANGER)
	_add_actor_button("samurai", SPOT_SAMURAI)'''

new_room = '''## ---------------------------------------------------------------- 房间区
## 【`D-232`】房间区不再只有纯色底：草皮平铺（`forest_floor`）+ 树篱描边（`forest_hedge`）
## + 每个功能区一层半透明地毯 + 各自的装饰道具。素材全是现成的，⛔ 不新画贴图（用户 2026-10-21
## 「美化大厅贴图」；森林那套本来就是大厅所在场景的素材）。
func _build_room() -> void:
	var bg := ColorRect.new()
	bg.color = Palette.TERRAIN_DARK
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(bg, ROOM_RECT)

	# 草皮：`STRETCH_TILE` 平铺 32×32，和关卡地板同一张图 ⇒ 大厅与关卡观感一致
	_add_tile("res://assets/sprites/decor/forest_floor.png", ROOM_RECT)

	var zones := [
		[ZONE_CAMPFIRE, "篝火营地", Palette.HIT_GOLD],
		[ZONE_RANGE, "靶场", Palette.PLAYER_DARK],
		[ZONE_ARMORY, "武器库", Palette.STEEL_DARK],
		[ZONE_FIELD, "田地", Palette.GOBLIN_D_MID],
		[ZONE_WORKSHOP, "工坊", Palette.SKIN_DARK],
	]
	for z in zones:
		var r: Rect2 = z[0]
		var block := ColorRect.new()
		block.color = z[2]
		block.modulate.a = 0.30
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_rect(block, r)
		# 区名底下垫一小块深色，避免压在草皮纹理上看不清
		var plate := ColorRect.new()
		plate.color = Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.72)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_rect(plate, Rect2(r.position.x + 4.0, r.position.y + 2.0, r.size.x - 8.0, 16.0))
		var lab := UiKit.label(String(z[1]), UiKit.SIZE_SMALL, Palette.STEEL_HI)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_rect(lab, Rect2(r.position.x + 6.0, r.position.y + 3.0, r.size.x - 12.0, 14.0))

	# 装饰：全部复用现成素材，⛔ 不新画
	_add_deco("res://assets/sprites/decor/decor_campfire.png",
		Rect2(ZONE_CAMPFIRE.position + Vector2(23.0, 18.0), Vector2(64.0, 64.0)))
	_add_deco("res://assets/sprites/decor/decor_target.png",
		Rect2(ZONE_RANGE.position + Vector2(84.0, 30.0), Vector2(48.0, 48.0)))
	_add_deco("res://assets/sprites/decor/decor_statue.png",
		Rect2(ZONE_ARMORY.position + Vector2(48.0, 6.0), Vector2(48.0, 66.0)))
	_add_deco("res://assets/sprites/decor/decor_tree.png",
		Rect2(ZONE_FIELD.position + Vector2(10.0, 2.0), Vector2(56.0, 56.0)))
	_add_deco("res://assets/sprites/decor/decor_pots.png",
		Rect2(ZONE_WORKSHOP.position + Vector2(84.0, 16.0), Vector2(48.0, 48.0)))

	# 四周树篱：上/下/左/右各一条，把房间"围起来"
	_add_tile_border("res://assets/sprites/decor/forest_hedge.png", ROOM_RECT, 12.0)

	# 房间里的人：游侠在靶场练靶、武士在靶场劈稻草人（用户原话）
	_add_actor_button("ranger", SPOT_RANGER)
	_add_actor_button("samurai", SPOT_SAMURAI)

## 平铺一张 32×32 素材填满矩形（`STRETCH_TILE` 由显示器按整数倍平铺）
func _add_tile(path: String, rect: Rect2) -> void:
	if not ResourceLoader.exists(path):
		return
	var pic := TextureRect.new()
	pic.name = "Tile"
	pic.texture = load(path) as Texture2D
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_TILE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_rect(pic, rect)

## 四周描边（上/下/左/右四条），`thick` = 厚度
func _add_tile_border(path: String, rect: Rect2, thick: float) -> void:
	_add_tile(path, Rect2(rect.position, Vector2(rect.size.x, thick)))
	_add_tile(path, Rect2(rect.position + Vector2(0.0, rect.size.y - thick),
		Vector2(rect.size.x, thick)))
	_add_tile(path, Rect2(rect.position + Vector2(0.0, thick),
		Vector2(thick, rect.size.y - thick * 2.0)))
	_add_tile(path, Rect2(rect.position + Vector2(rect.size.x - thick, thick),
		Vector2(thick, rect.size.y - thick * 2.0)))'''

old_actor = '''## 角色在房间里的小人：贴图 = 该角色**当前皮肤**帧表 `idle/south.png` 的第一格。
## 【为什么要裁剪】帧表是横条（320×64 = 5 帧）⇒ 直接用会把 5 帧一起塞进按钮；
## `AtlasTexture` 裁一格，尺寸固定 48×48，和敌人/交互物的贴图口径一致。'''
new_actor = '''## 角色在房间里的小人：贴图 = 该角色**当前皮肤立绘**的头部裁切。
## 【为什么不用帧表】两个角色共用同一份帧表（`assets/animframes`，见 `D-209`）⇒ 都裁第一格
## 就会是**同一个小人**（用户 2026-10-21 报的就是这个）。立绘本来就是按角色画的
## （游侠金发猫耳 / 武士黑发），裁头部既区分得开、又不用新画素材。'''

old_sheet = '''## 角色当前皮肤的帧表（皮肤 = 整个目录替换，D-209/D-210）
func _actor_sheet(id: String) -> Texture2D:
	var skin_id := Skins.equipped_from(App.save_data(), StringName(id))
	var path := "%s/idle/south.png" % Skins.anim_root(skin_id)
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D'''
new_sheet = '''## 【`D-232`】角色当前皮肤的**立绘**（`Skins.portrait_path()`，换皮肤立绘跟着换）。
## 立绘 320×360 ⇒ 裁头部区域进 48×48 按钮。
func _actor_portrait(id: String) -> Texture2D:
	var skin_id := Skins.equipped_from(App.save_data(), StringName(id))
	var path := Skins.portrait_path(skin_id)
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

## 立绘里"头 + 肩"的裁切区（320×360 画布，人物头部大致落在 x 90..250 / y 10..190）
const ACTOR_HEAD_REGION := Rect2(90.0, 8.0, 160.0, 176.0)'''

old_use = '''	var sheet := _actor_sheet(id)
	if sheet == null:
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0.0, 0.0, CELL, CELL)'''
new_use = '''	var sheet := _actor_portrait(id)
	if sheet == null:
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = ACTOR_HEAD_REGION'''

sub1('scripts/ui/lobby.gd', [
    (old_room, new_room),
    (old_actor, new_actor),
    (old_sheet, new_sheet),
    (old_use, new_use),
])
