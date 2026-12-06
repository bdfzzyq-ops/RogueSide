# -*- coding: utf-8 -*-
"""D-332 代码补丁：每把武器独有的攻击音效（ATTACK_SFX 唯一出处 + melee_sfx 字段）。"""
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
        assert cnt == 1, "%s: old 命中 %d 次（要求 1）: %r" % (rel, cnt, old[:100])
        text = text.replace(old, new)
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace("\n", eol))
    print("OK", rel, "edits=%d eol=%s" % (len(edits), "CRLF" if eol == "\r\n" else "LF"))


patch("scripts/data/weapon_data.gd", [
    (
        """## 【`D-309`】开火音效 key（默认 `fire`；祭祀法杖用 `spray` 喷雾声）
@export var fire_sfx: StringName = &"fire\"""",
        """## 【`D-309`/`D-332`】远程攻击音效 key（唯一出处 `WeaponLibrary.ATTACK_SFX`；默认 `fire`，祭祀法杖 `spray`）
@export var fire_sfx: StringName = &"fire"
## 【`D-332`】近战挥砍音效 key（唯一出处同上；默认 `melee`）。
## 与 `fire_sfx` 分开：挥砍与开火是两条播放路径（`WeaponHolder._begin_swing()` / `_fire_gun()`）。
@export var melee_sfx: StringName = &"melee\"""",
    ),
])

patch("scripts/data/weapon_library.gd", [
    (
        """	"goblin_shaman_staff": "res://assets/sprites/spr_shaman_mist.png",
}


## 造一把武器。""",
        """	"goblin_shaman_staff": "res://assets/sprites/spr_shaman_mist.png",
}

## 【`D-332`】所有**玩家武器**的攻击音效 key（唯一出处）。用户 2026-10-25：
## 「武器的攻击音效每一把武器也都尽量选择不同的」⇒ 25 把武器 25 个 key（两两不同）。
## ⚠ 只覆盖玩家武器；敌人射箭 / 法师光束用自己的 key（`arrow` / `laser`），不在这张表里。
## ⚠ 近战写进 `WeaponData.melee_sfx`、远程写进 `fire_sfx`（由 `create()` 分流）。
## ⚠ 祭祀法杖是锥形喷雾：仍是 `spray`（`weapon_holder.gd::_tick_mist()` 按固定间隔续播）。
## ⚠ 改这里 = 改所有玩家武器的攻击音色；⛔ 不要在工厂函数里再写 `fire_sfx` 字面量。
const ATTACK_SFX := {
	"pistol": "fire",
	"smg": "fire_smg",
	"shotgun": "fire_shotgun",
	"rifle": "fire_rifle",
	"sniper": "fire_sniper",
	"laser": "fire_laser",
	"staff": "fire_staff",
	"arcane_launcher": "fire_arcane_launcher",
	"arcane_gauntlet": "fire_arcane_gauntlet",
	"bow": "fire_bow",
	"goblin_bow": "fire_goblin_bow",
	"wooden_staff": "fire_wooden_staff",
	"gem_staff": "fire_gem_staff",
	"mummy_staff": "fire_mummy_staff",
	"viscera_launcher": "fire_viscera_launcher",
	"goblin_shaman_staff": "spray",
	"katana": "melee_katana",
	"sword": "melee_sword",
	"dagger": "melee_dagger",
	"rapier": "melee_rapier",
	"spear": "melee_spear",
	"training_wood": "melee_training_wood",
	"goblin_short_sword": "melee_goblin_short_sword",
	"goblin_spear": "melee_goblin_spear",
	"mummy_limb": "melee_mummy_limb",
}


## 造一把武器。""",
    ),
    (
        """		# 【`D-330`】弹体贴图统一由 `BULLET_TEXTURES` 下发（唯一出处；工厂里不再写 `load()` 路径）
		if BULLET_TEXTURES.has(id):
			w.bullet_texture = load(BULLET_TEXTURES[id])
		var problem := w.validate_ammo_config()""",
        """		# 【`D-330`】弹体贴图统一由 `BULLET_TEXTURES` 下发（唯一出处；工厂里不再写 `load()` 路径）
		if BULLET_TEXTURES.has(id):
			w.bullet_texture = load(BULLET_TEXTURES[id])
		# 【`D-332`】攻击音效统一由 `ATTACK_SFX` 下发（唯一出处；工厂里不再写 `fire_sfx` 字面量）
		if ATTACK_SFX.has(id):
			var sfx_key := StringName(ATTACK_SFX[id])
			if w.is_melee():
				w.melee_sfx = sfx_key
			else:
				w.fire_sfx = sfx_key
		var problem := w.validate_ammo_config()""",
    ),
    (
        """	w.fire_sfx = &"spray"
""",
        """	# 【`D-332`】音效 key 统一由 `ATTACK_SFX` 下发（祭祀法杖 = `spray`，锥形喷雾的续播音）
""",
    ),
])

patch("scripts/components/weapon_holder.gd", [
    (
        """	# 【task-23 / `Design/18 §2` #9】近战挥砍起手音（`melee`）。
	# ⚠ **与 `fire` 分开**：挥砍响 `melee`、枪械响 `fire`（`Design/18 §4` 的 key 契约）。
	# ⚠ 纯表现：只调 `Sfx`，不参与任何时间线/判定。
	Sfx.play(&"melee")""",
        """	# 【task-23 / `Design/18 §2` #9】近战挥砍起手音。
	# 【`D-332`】每把近战武器用自己的 key（`WeaponData.melee_sfx`，默认 `melee`）。
	# ⚠ **与 `fire` 分开**：挥砍走 `melee_sfx`、枪械走 `fire_sfx`（`Design/18 §4` 的 key 契约）。
	# ⚠ 纯行为不变、纯表现：只调 `Sfx`，不参与任何时间线/判定。
	Sfx.play(w.melee_sfx if not w.melee_sfx.is_empty() else &"melee")""",
    ),
])
print("CODE PATCHES DONE")
