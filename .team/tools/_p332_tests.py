# -*- coding: utf-8 -*-
"""D-332 测试补丁：g09 攻击音效按键断言（手枪=fire / 每把近战自己的 key / 25 把两两不同）。"""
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


G09 = "tests/groups/g09_shop_boss_waves.gd"

patch(G09, [
    # ① 18 个基准 key 之后：新增「25 把武器攻击音效齐全 + 两两不同」两条
    (
        """	_check("§18①/§7.4⑦ **18 个 key 全部按契约存在**（`assets/audio/sfx/<key>.wav`；"
		+ "缺 %d 个 → %s）。⚠ 缺文件时 `Sfx.play()` **不报错、不计数**（静默降级）"
		% [missing.size(), str(missing)],
		missing.is_empty(), str(missing))""",
        """	_check("§18①/§7.4⑦ **18 个 key 全部按契约存在**（`assets/audio/sfx/<key>.wav`；"
		+ "缺 %d 个 → %s）。⚠ 缺文件时 `Sfx.play()` **不报错、不计数**（静默降级）"
		% [missing.size(), str(missing)],
		missing.is_empty(), str(missing))
	# 【`D-332`】每把武器都有自己的攻击音效 key（唯一出处 `WeaponLibrary.ATTACK_SFX`）
	var atk_ids: Array[String] = WeaponLibrary.dev_ids()
	var atk_keys: Array[String] = []
	var atk_missing: Array[String] = []
	var atk_seen := {}
	var atk_dups: Array[String] = []
	for wid in atk_ids:
		var aw := WeaponLibrary.create(wid)
		if aw == null:
			atk_missing.append("%s→(create 失败)" % wid)
			continue
		var ak := String(aw.melee_sfx) if aw.is_melee() else String(aw.fire_sfx)
		atk_keys.append(ak)
		if not Sfx.has_audio(StringName(ak)):
			atk_missing.append("%s→%s" % [wid, ak])
		if atk_seen.has(ak):
			atk_dups.append("%s→%s" % [wid, ak])
		atk_seen[ak] = true
	_check("§18§7 【`D-332`】%d 把武器的攻击音效文件齐全（缺 %d：%s）"
		% [atk_keys.size(), atk_missing.size(), str(atk_missing)],
		atk_ids.size() >= 25 and atk_keys.size() == atk_ids.size() and atk_missing.is_empty(),
		"%d/%d" % [atk_keys.size(), atk_ids.size()])
	_check("§18§7 【`D-332`】%d 把武器的攻击音效 key **两两不同**（重复 %d：%s）"
		% [atk_keys.size(), atk_dups.size(), str(atk_dups)],
		atk_dups.is_empty() and atk_keys.size() == atk_ids.size(), str(atk_dups))""",
    ),
    # ② 手枪：按武器自己的 key 计数（仍是 `fire`），并显式断言
    (
        """	var bullets_before := bullets.get_child_count()
	var windup_leak := 0
	var waited_fire := 0
	while Sfx.played_count(&"fire") == 0 and waited_fire < 30:""",
        """	var bullets_before := bullets.get_child_count()
	var windup_leak := 0
	var waited_fire := 0
	# 【`D-332`】手枪仍用基准 key `fire`（其余武器各有专属 key）
	var gun_key := StringName(gun.fire_sfx)
	_check("§18§7 【`D-332`】手枪攻击音效 = 基准 key `fire`（其它武器已换专属 key）",
		String(gun_key) == "fire", String(gun_key))
	while Sfx.played_count(gun_key) == 0 and waited_fire < 30:""",
    ),
    (
        """	var fire_n := Sfx.played_count(&"fire")
	_check("⭐§21§1.9⑧ **抬手期间不得生成弹体、也不得响 `fire`**（出膛才是唯一触发点）"
		+ "：抬手 %d 帧、负向越界 %d 次" % [waited_fire, windup_leak],
		waited_fire >= 4 and windup_leak == 0,
		"waited=%d leak=%d" % [waited_fire, windup_leak])
	_check("§18② 触发点【玩家出膛】→ key `fire`：开一枪**恰好响一次**（实得 %d；等了 %d 帧出膛）"
		% [fire_n, waited_fire], fire_n == 1, "fire=%d" % fire_n)""",
        """	var fire_n := Sfx.played_count(gun_key)
	_check("⭐§21§1.9⑧ **抬手期间不得生成弹体、也不得响 `%s`**（出膛才是唯一触发点）"
		% String(gun_key) + "：抬手 %d 帧、负向越界 %d 次" % [waited_fire, windup_leak],
		waited_fire >= 4 and windup_leak == 0,
		"waited=%d leak=%d" % [waited_fire, windup_leak])
	_check("§18② 触发点【玩家出膛】→ key `%s`：开一枪**恰好响一次**（实得 %d；等了 %d 帧出膛）"
		% [String(gun_key), fire_n, waited_fire], fire_n == 1, "%s=%d" % [String(gun_key), fire_n])""",
    ),
    # ③ 近战：用该武器自己的 melee_sfx
    (
        """	# —— `melee`：近战挥砍 ——
	Sfx.reset_counts()
	player.weapons.equip(0, WeaponLibrary.create("katana"))
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)
	Input.action_press("fire")
	await _wait(4)
	Input.action_release("fire")
	await _wait(6)
	_check("§18② 触发点【近战挥砍】→ key `melee`（实得 %d）；⚠ **不借用 `fire`**（枪声）"
		% Sfx.played_count(&"melee"),
		Sfx.played_count(&"melee") == 1 and Sfx.played_count(&"fire") == 0,
		"melee=%d fire=%d" % [Sfx.played_count(&"melee"), Sfx.played_count(&"fire")])""",
        """	# —— 近战挥砍：每把近战武器自己的 key（【`D-332`】）——
	Sfx.reset_counts()
	var blade := WeaponLibrary.create("katana")
	var melee_key := StringName(blade.melee_sfx)
	player.weapons.equip(0, blade)
	player.weapons.current_slot = 0
	player.weapons.reset()
	await _wait(3)
	Input.action_press("fire")
	await _wait(4)
	Input.action_release("fire")
	await _wait(6)
	_check("§18② 触发点【近战挥砍】→ key `%s`（实得 %d）；⚠ **不借用 `fire`**（枪声）"
		% [String(melee_key), Sfx.played_count(melee_key)],
		Sfx.played_count(melee_key) == 1 and Sfx.played_count(&"fire") == 0,
		"%s=%d fire=%d" % [String(melee_key), Sfx.played_count(melee_key), Sfx.played_count(&"fire")])""",
    ),
])
print("TEST PATCHES DONE")
