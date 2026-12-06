extends TestBase
## 【`D-209`】角色皮肤：游侠 = 校园 JK、武士 = 蕾丝忍者。
##
## 口径（用户原话）：「要求角色的发色，体型不变」⇒ 本组除了"能换上"，还要**逐像素**钉住：
##   ① 剪影（alpha 通道）与基准素材**完全一致**（体型不变）；
##   ② 发色像素集合**完全一致**（发色不变）；
##   ③ 只有衣服色变了。

const GROUP_ID := &"g19_character_skins"
const BASE_DIR := "res://assets/animframes"
const JK_DIR := "res://assets/animframes_jk"
const LACE_DIR := "res://assets/animframes_lace"
const ACTIONS := ["idle", "run", "dash", "fire", "melee", "hurt", "dead"]


func run_all() -> void:
	await _test_data_layer()
	await _test_assets_present()
	await _test_silhouette_and_hair_unchanged()
	await _test_runtime_switch()


func _test_data_layer() -> void:
	print("[D-209 ① 数据层：角色 → 皮肤根目录]")
	# 【`D-210`】皮肤改由抽奖解锁 ⇒ 角色默认外观回基准素材，皮肤目录走 `Skins`
	_check("① 角色默认外观 = 基准素材（皮肤不再写死在 CharacterData）",
		CharacterData.create("ranger").anim_dir_root == BASE_DIR
		and CharacterData.create("samurai").anim_dir_root == BASE_DIR)
	_check("① 游侠皮肤 = 校园 JK（`animframes_jk`）",
		Skins.anim_root(&"ranger_jk") == JK_DIR, Skins.anim_root(&"ranger_jk"))
	_check("① 武士皮肤 = 蕾丝忍者（`animframes_lace`）",
		Skins.anim_root(&"samurai_lace") == LACE_DIR, Skins.anim_root(&"samurai_lace"))
	var ok := true
	for a in ACTIONS:
		for d in PlayerController.DIR_FRAME_NAMES:
			for skin_root in [JK_DIR, LACE_DIR]:
				if not FileAccess.file_exists("%s/%s/%s.png" % [skin_root, a, d]):
					ok = false
					print("   缺: %s/%s/%s.png" % [skin_root, a, d])
	_check("① 两套皮肤 7 动作 × 8 方向 = 56 张帧表齐全", ok)


func _test_assets_present() -> void:
	print("[D-209 ② 素材：能加载、且确实换了衣服]")
	var base := _md5("%s/idle/south.png" % BASE_DIR)
	var jk := _md5("%s/idle/south.png" % JK_DIR)
	var lace := _md5("%s/idle/south.png" % LACE_DIR)
	_check("② JK 与基准素材**不同**（换了衣服）", not jk.is_empty() and jk != base, "base=%s jk=%s" % [base, jk])
	_check("② 蕾丝忍者与基准素材**不同**", not lace.is_empty() and lace != base, "base=%s lace=%s" % [base, lace])
	_check("② JK ≠ 蕾丝忍者（两套皮肤彼此不同）", jk != lace)
	_check("② 帧表尺寸仍是 320×64（5 帧 × 64）",
		_load_size("%s/idle/south.png" % JK_DIR) == Vector2i(320, 64)
		and _load_size("%s/idle/south.png" % LACE_DIR) == Vector2i(320, 64))


func _test_silhouette_and_hair_unchanged() -> void:
	print("[D-209 ③ 逐像素：剪影 / 发色不变，只变衣服]")
	for pair in [["JK", JK_DIR], ["蕾丝忍者", LACE_DIR]]:
		var label: String = pair[0]
		var root: String = pair[1]
		var bad_alpha := 0
		var bad_hair := 0
		var changed := 0
		for a in ACTIONS:
			for d in PlayerController.DIR_FRAME_NAMES:
				var bp := "%s/%s/%s.png" % [BASE_DIR, a, d]
				var sp := "%s/%s/%s.png" % [root, a, d]
				var b := Image.load_from_file(ProjectSettings.globalize_path(bp))
				var j := Image.load_from_file(ProjectSettings.globalize_path(sp))
				if b == null or j == null:
					bad_alpha += 1
					continue
				for y in b.get_height():
					for x in b.get_width():
						var cb := b.get_pixel(x, y)
						var cj := j.get_pixel(x, y)
						if (cb.a > 0.5) != (cj.a > 0.5):
							bad_alpha += 1
						if _is_hair(cb) and not _same(cb, cj):
							bad_hair += 1
						if not _same(cb, cj):
							changed += 1
		_check("③ %s：剪影逐像素一致（体型不变；7 动作 × 8 方向）" % label,
			bad_alpha == 0, "不一致像素 = %d" % bad_alpha)
		_check("③ %s：发色像素逐像素一致（只换衣服）" % label,
			bad_hair == 0, "发色被改 = %d" % bad_hair)
		_check("③ %s：确实有像素变化（不是原图复制）" % label,
			changed > 1000, "变化像素 = %d" % changed)


func _test_runtime_switch() -> void:
	print("[D-209 ④ 运行时：装备皮肤 ⇒ 换图根 + 清纹理缓存]")
	main._start_run()
	# 【`D-210`】皮肤改由抽奖解锁：先给存档拥有 + 装备，再施加
	var save := App.save_data()
	save.owned_skins = [&"ranger_jk", &"samurai_lace"]
	save.equipped_skins = {&"ranger": &"ranger_jk", &"samurai": &"samurai_lace"}
	main.player.set_character(CharacterData.create("ranger"))
	main._apply_character_skin()
	_check("④ 游侠上场 ⇒ 图根 = JK", main.player._anim_dir_root() == JK_DIR, main.player._anim_dir_root())
	# 主动触发一次加载，确保缓存里有东西
	var tex := main.player._anim_sheet_for(&"idle", &"south")
	_check("④ JK 待机帧表能加载（320×64）", tex != null and tex.get_width() == 320,
		str(tex.get_width()) if tex != null else "null")
	main.player.set_character(CharacterData.create("samurai"))
	main._apply_character_skin()
	_check("④ 换武士 ⇒ 图根 = 蕾丝忍者", main.player._anim_dir_root() == LACE_DIR, main.player._anim_dir_root())
	_check("④ 换角色后缓存被清空（不会继续用上一套衣服）", main.player._anim_sheets.is_empty(),
		"cache=%d" % main.player._anim_sheets.size())
	var tex2 := main.player._anim_sheet_for(&"idle", &"south")
	_check("④ 蕾丝忍者待机帧表能加载且与 JK 不同",
		tex2 != null and tex2.get_width() == 320 and tex2 != tex)
	# 收尾：清皮肤，复位到基准外观
	save.owned_skins = []
	save.equipped_skins = {}
	main.player.set_character(CharacterData.create("ranger"))
	main.player.set_anim_dir_root(PlayerController.ANIM_DIR_ROOT)
	main._start_run()


func _is_hair(c: Color) -> bool:
	# 发色三色（实测 `idle/south.png`）：BULLET_MAIN / ENEMY_EYE / HAIR_HI
	for h in [Palette.BULLET_MAIN, Palette.ENEMY_EYE, Palette.HAIR_HI]:
		if _same(c, h):
			return true
	return false


func _same(a: Color, b: Color) -> bool:
	return a.a == b.a and a.r == b.r and a.g == b.g and a.b == b.b


func _md5(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_md5(p)


func _load_size(p: String) -> Vector2i:
	var t: Texture2D = load(p)
	if t == null:
		return Vector2i.ZERO
	return Vector2i(t.get_width(), t.get_height())
