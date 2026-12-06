# -*- coding: utf-8 -*-
"""D-330 补丁：所有玩家远程武器统一从 BULLET_TEXTURES 下发专属弹体贴图。"""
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


MAP_BLOCK = """## 【`D-330`】所有**玩家武器**的弹体贴图（唯一出处）。用户 2026-10-25：
## 「所有的武器弹体都改成独有的」⇒ 每把武器一支专属弹体，路径两两不同。
## ⚠ 只覆盖玩家武器；敌人弓箭由 `enemy_ranged.gd` 的场景参数注入（`spr_arrow_enemy.png`），不在这张表里。
## ⚠ 木制法杖 / 宝石法杖各有一张法球图（用户点名）；内脏发射器是血肉弹。
## ⚠ 祭祀法杖走锥形喷雾、不生成弹体，但字段沿用（`MistCone` 表现仍读 mist 图）。
## ⚠ 改这里 = 改所有玩家武器的弹体外观；⛔ 不要在工厂函数里再写一份 `load()` 路径。
const BULLET_TEXTURES := {
	"pistol": "res://assets/sprites/spr_bullet_pistol.png",
	"smg": "res://assets/sprites/spr_bullet_smg.png",
	"shotgun": "res://assets/sprites/spr_bullet_shotgun.png",
	"rifle": "res://assets/sprites/spr_bullet_rifle.png",
	"sniper": "res://assets/sprites/spr_bullet_sniper.png",
	"laser": "res://assets/sprites/spr_bullet_laser.png",
	"staff": "res://assets/sprites/spr_bullet_staff.png",
	"arcane_launcher": "res://assets/sprites/spr_bullet_arcane_launcher.png",
	"arcane_gauntlet": "res://assets/sprites/spr_bullet_arcane_gauntlet.png",
	"bow": "res://assets/sprites/spr_bullet_bow.png",
	"goblin_bow": "res://assets/sprites/spr_bullet_goblin_bow.png",
	"wooden_staff": "res://assets/sprites/spr_bullet_wooden_staff.png",
	"gem_staff": "res://assets/sprites/spr_bullet_gem_staff.png",
	"viscera_launcher": "res://assets/sprites/spr_bullet_viscera_launcher.png",
	"mummy_staff": "res://assets/sprites/spr_bandage.png",
	"goblin_shaman_staff": "res://assets/sprites/spr_shaman_mist.png",
}


## 造一把武器。"""

patch("scripts/data/weapon_library.gd", [
    (
        """## 造一把武器。""",
        MAP_BLOCK,
    ),
    (
        """static func create(id: String) -> WeaponData:
	var w := _make(id)
	if w != null:
		var problem := w.validate_ammo_config()""",
        """static func create(id: String) -> WeaponData:
	var w := _make(id)
	if w != null:
		# 【`D-330`】弹体贴图统一由 `BULLET_TEXTURES` 下发（唯一出处；工厂里不再写 `load()` 路径）
		if BULLET_TEXTURES.has(id):
			w.bullet_texture = load(BULLET_TEXTURES[id])
		var problem := w.validate_ammo_config()""",
    ),
    (
        """	w.poison_ticks = 3
	w.bullet_texture = load("res://assets/sprites/spr_shaman_mist.png")
	w.fire_sfx = &"spray\"""",
        """	w.poison_ticks = 3
	w.fire_sfx = &"spray\"""",
    ),
    (
        """	w.bullet_size = Vector2(14.0, 8.0)
	w.bullet_texture = load("res://assets/sprites/spr_bandage.png")
	w.color = Palette.STEEL_HI""",
        """	w.bullet_size = Vector2(14.0, 8.0)
	w.color = Palette.STEEL_HI""",
    ),
])

print("WEAPON_LIBRARY D-330 DONE")
