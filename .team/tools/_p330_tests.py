# -*- coding: utf-8 -*-
"""D-330 测试补丁：把「其余武器不许有贴图」反转成「所有远程武器专属且两两不同」。"""
import os

ROOT = r"D:\Project\Game"


def ind(t):
    out = []
    for line in t.split("\n"):
        n = len(line) - len(line.lstrip(" "))
        assert n % 4 == 0, repr(line)
        out.append("\t" * (n // 4) + line[n:])
    return "\n".join(out)


def patch(rel, edits):
    path = os.path.join(ROOT, rel)
    with open(path, "r", encoding="utf-8", newline="") as f:
        raw = f.read()
    eol = "\r\n" if "\r\n" in raw else "\n"
    text = raw.replace("\r\n", "\n")
    for old, new in edits:
        old, new = ind(old), ind(new)
        cnt = text.count(old)
        assert cnt == 1, "%s: old 命中 %d 次: %r" % (rel, cnt, old[:100])
        text = text.replace(old, new)
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace("\n", eol))
    print("OK", rel, "edits=%d eol=%s" % (len(edits), "CRLF" if eol == "\r\n" else "LF"))


patch("tests/groups/g09_shop_boss_waves.gd", [
    (
        """	# 玩家武器：除 `D-309` 明确要专属弹道的祭祀法杖外，其余仍不声明弹丸贴图
	# ⇒ 改贴图这件事只影响那一把，其他玩家子弹与改前完全一致。
	var player_tex_bad: Array[String] = []
	var dedicated: Array[String] = ["goblin_shaman_staff", "mummy_staff"]
	for wid in WeaponLibrary.all_ids():
		var ww := WeaponLibrary.create(wid)
		if ww != null and ww.bullet_texture != null and not dedicated.has(String(wid)):
			player_tex_bad.append(String(wid))
	_check("§21B ⑤ 【`D-309`】除祭祀法杖外，其余玩家武器仍不声明 `bullet_texture`（越界 %d 把）"
		% player_tex_bad.size(),
		player_tex_bad.is_empty(), str(player_tex_bad))
	# 近战：`katana` 是近战武器（不产生弹丸）⇒ 同样不受影响
	var katana := WeaponLibrary.create("katana")
	_check("§21B ⑤ **负向：近战武器不受影响**（`katana` 的 `bullet_texture` 为空、不产生弹丸）",
		katana != null and katana.bullet_texture == null
		and katana.kind == WeaponData.Kind.MELEE)""",
        """	# 【`D-330`】用户 2026-10-25：「所有的武器弹体都改成独有的」⇒ 这里从"其余武器都不许有贴图"
	# 反转成"所有会发弹体的武器都必须有专属贴图，且路径两两不同"。
	# ⚠ 用 `dev_ids()`（含奥术手套 / 宝石法杖）：升级形态也是玩家拿得到的武器。
	# ⚠ 排除 `cone_spray`（祭祀法杖只喷毒雾、不生成弹体）。
	var ranged_no_tex: Array[String] = []
	var tex_paths: Dictionary = {}
	var dup_paths: Array[String] = []
	var ranged_count := 0
	for wid in WeaponLibrary.dev_ids():
		var ww := WeaponLibrary.create(wid)
		if ww == null or ww.kind != WeaponData.Kind.RANGED or ww.cone_spray:
			continue
		ranged_count += 1
		if ww.bullet_texture == null:
			ranged_no_tex.append(String(wid))
			continue
		var tp := String(ww.bullet_texture.resource_path)
		if tex_paths.has(tp):
			dup_paths.append("%s→%s" % [String(wid), tp])
		tex_paths[tp] = true
	_check("§21B ⑤ 【`D-330`】所有远程武器（锥形喷雾除外）都声明专属弹体贴图（缺 %d 把）"
		% ranged_no_tex.size(),
		ranged_no_tex.is_empty(), str(ranged_no_tex))
	_check("§21B ⑤ 【`D-330`】弹体贴图两两不同，且覆盖全部 %d 把远程武器（重复 %d）"
		% [ranged_count, dup_paths.size()],
		dup_paths.is_empty() and tex_paths.size() == ranged_count,
		"unique=%d dup=%s" % [tex_paths.size(), str(dup_paths)])
	# 用户点名要看的三把：木制 / 宝石法杖各一张法球图、内脏发射器是血肉弹
	var wstaff := WeaponLibrary.create("wooden_staff")
	var gstaff := WeaponLibrary.create("gem_staff")
	var visc := WeaponLibrary.create("viscera_launcher")
	_check("§21B ⑤ 【`D-330`】木制/宝石法杖各用各的法球图、内脏发射器专用血肉弹",
		wstaff != null and gstaff != null and visc != null
		and wstaff.bullet_texture != null and gstaff.bullet_texture != null and visc.bullet_texture != null
		and String(wstaff.bullet_texture.resource_path).ends_with("spr_bullet_wooden_staff.png")
		and String(gstaff.bullet_texture.resource_path).ends_with("spr_bullet_gem_staff.png")
		and String(visc.bullet_texture.resource_path).ends_with("spr_bullet_viscera_launcher.png"),
		"wood=%s gem=%s visc=%s" % [
			"null" if wstaff == null or wstaff.bullet_texture == null else String(wstaff.bullet_texture.resource_path),
			"null" if gstaff == null or gstaff.bullet_texture == null else String(gstaff.bullet_texture.resource_path),
			"null" if visc == null or visc.bullet_texture == null else String(visc.bullet_texture.resource_path)])
	# 近战：`katana` 是近战武器（不产生弹丸）⇒ 同样不受影响
	var katana := WeaponLibrary.create("katana")
	_check("§21B ⑤ **负向：近战武器不受影响**（`katana` 的 `bullet_texture` 为空、不产生弹丸）",
		katana != null and katana.bullet_texture == null
		and katana.kind == WeaponData.Kind.MELEE)""",
    ),
])

patch("tests/groups/g10_wiring_loot.gd", [
    (
        """	if orbs.is_empty():
		main._start_run()
		return""",
        """	if orbs.is_empty():
		main._start_run()
		return
	# 【`D-330`】法球环的弹体 = 木制法杖专属法球图（不是通用子弹图）
	var orb_tex_ok := 0
	for b in orbs:
		if (b.visual != null and b.visual.texture != null
				and String(b.visual.texture.resource_path).ends_with("spr_bullet_wooden_staff.png")):
			orb_tex_ok += 1
	_check("① 【`D-330`】法球用的是木制法杖专属法球图（%d/%d）" % [orb_tex_ok, orbs.size()],
		orb_tex_ok >= 9, "命中 %d 颗" % orb_tex_ok)""",
    ),
])

print("TESTS D-330 DONE")
