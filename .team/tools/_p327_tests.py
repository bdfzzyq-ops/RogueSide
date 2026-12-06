# -*- coding: utf-8 -*-
"""D-327 / D-328 测试补丁：连发逐颗 / 手套钩子与金色三环 / 法球松手朝最近敌人。"""
import os

ROOT = r"D:\Project\Game"


def ind(t: str) -> str:
    out = []
    for line in t.split("\n"):
        n = len(line) - len(line.lstrip(" "))
        assert n % 4 == 0, repr(line)
        out.append("\t" * (n // 4) + line[n:])
    return "\n".join(out)


def load(rel):
    path = os.path.join(ROOT, rel)
    with open(path, "r", encoding="utf-8", newline="") as f:
        raw = f.read()
    eol = "\r\n" if "\r\n" in raw else "\n"
    return path, eol, raw.replace("\r\n", "\n")


def save(path, eol, text):
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace("\n", eol))


def patch(rel, edits):
    path, eol, text = load(rel)
    for old, new in edits:
        old, new = ind(old), ind(new)
        cnt = text.count(old)
        assert cnt == 1, "%s: old 命中 %d 次（要求 1）: %r" % (rel, cnt, old[:100])
        text = text.replace(old, new)
    save(path, eol, text)
    print("OK", rel, "edits=%d eol=%s" % (len(edits), "CRLF" if eol == "\r\n" else "LF"))


G10 = "tests/groups/g10_wiring_loot.gd"

patch(G10, [
    (
        """	_check("③ 换手枪 ⇒ 回调变空（特例不外溢到别的枪）",
		not player.weapons.hit_multiplier_fn.is_valid(), str(player.weapons.hit_multiplier_fn))

	_clear_enemies()""",
        """	_check("③ 换手枪 ⇒ 回调变空（特例不外溢到别的枪）",
		not player.weapons.hit_multiplier_fn.is_valid(), str(player.weapons.hit_multiplier_fn))

	# ── 【`D-327`】奥术手套：升级后「秘术能量 + 金色三环」必须仍在（按字段判，不按 id）──
	var gw := WeaponLibrary.create("arcane_gauntlet")
	_check("④ 奥术发射器 / 奥术手套都声明 `arcane_combo`（数据驱动，⛔ 不按 id 判）",
		w.arcane_combo and gw != null and gw.arcane_combo,
		"launcher=%s gauntlet=%s" % [str(w.arcane_combo), str(gw != null and gw.arcane_combo)])
	player.weapons.equip(0, gw)
	player.weapons.current_slot = 0
	await _wait(2)
	_check("④ 升到奥术手套后秘术能量钩子仍挂着（旧 bug：id 不再是 launcher ⇒ 整条掉线）",
		player.weapons.hit_multiplier_fn.is_valid(), str(player.weapons.hit_multiplier_fn))
	player.arcane_hit_multiplier(a.hurtbox)
	player.arcane_hit_multiplier(a.hurtbox)
	var gring := a.get_node_or_null("ArcaneRing") as ArcaneRing
	_check("④ 手套第 2 击 ⇒ 金色双环（`use_gold`）",
		gring != null and gring.ring_count() == 2 and gring.use_gold,
		"ring=%s rings=%s gold=%s" % [str(gring), str(gring != null and gring.ring_count()),
			str(gring != null and gring.use_gold)])
	player.arcane_hit_multiplier(a.hurtbox)
	_check("④ 手套第 3 击 ⇒ 攻速 / 移速 +25% 生效 5s", player.gauntlet_left() > 0.0,
		"%.2f" % player.gauntlet_left())

	# ── 【`D-327`】三连发 = 逐颗连发（不是一次扳机同时 3 颗）；一次扳机仍只扣 1 发 ──
	var burst_w := WeaponLibrary.create("arcane_launcher")
	burst_w.attack_startup = 0.0          # 测试副本：跳过抬手，用逐帧手动 tick 驱动
	for ch in main.bullets.get_children():
		if ch is Bullet:
			ch.queue_free()
	await _wait(2)
	player.weapons.equip(0, burst_w)
	player.weapons.select(0)
	player.weapons.reset()
	player.weapons.burst_shots = 3
	var ammo0 := player.weapons.current_ammo_of_current()
	var bdir := Vector2.RIGHT
	var bpos := player.global_position
	player.weapons.tick(1.0 / 60.0, bpos, bdir, true, false)   # 按下：起抬手（startup = 0）
	var n_press := _bullets_in_play()
	player.weapons.tick(1.0 / 60.0, bpos, bdir, false, false)  # 到点出膛：只吐第 1 颗
	var n_first := _bullets_in_play()
	player.weapons.tick(0.03, bpos, bdir, false, false)        # 累计 0.03s：间隙还没到
	var n_mid := _bullets_in_play()
	player.weapons.tick(0.03, bpos, bdir, false, false)        # 累计 0.06s：第 2 颗
	var n_second := _bullets_in_play()
	player.weapons.tick(0.06, bpos, bdir, false, false)        # 累计 0.12s：第 3 颗
	var n_third := _bullets_in_play()
	_check("⑤ 【`D-327`】一次扳机只扣 1 发弹（弹匣 %d → %d）",
		ammo0 - player.weapons.current_ammo_of_current() == 1,
		"%d → %d" % [ammo0, player.weapons.current_ammo_of_current()])
	_check("⑤ 【`D-327`】三连发是**逐颗**：出膛当帧只 1 颗、0.03s 仍 1 颗、0.06s / 0.12s 各 +1",
		n_press == 0 and n_first == 1 and n_mid == 1 and n_second == 2 and n_third == 3,
		"按下=%d 首帧=%d 0.03s=%d 0.06s=%d 0.12s=%d" % [n_press, n_first, n_mid, n_second, n_third])
	_check("⑤ 【`D-327`】打满 3 颗后队列清空", player.weapons.burst_pending() == 0,
		"pending=%d" % player.weapons.burst_pending())
	for ch in main.bullets.get_children():
		if ch is Bullet:
			ch.queue_free()
	await _wait(2)

	_clear_enemies()""",
    ),
    (
        """func _test_orb_ring_hold() -> void:
	print("[D-326 法球环：成圈 → 停住 → 飞出]")
	# 法杖是法师武器、技能要 30 法力 ⇒ 先把角色切成法师再起局
	main.player.set_character(CharacterData.create("mage"))
	main._start_run()
	await _wait(2)
	var p := main.player""",
        """func _test_orb_ring_hold() -> void:
	print("[D-326/D-328 法球环：成圈 → 停住 → 朝最近敌人松手飞出]")
	# 法杖是法师武器、技能要 30 法力 ⇒ 先把角色切成法师再起局
	main.player.set_character(CharacterData.create("mage"))
	main._start_run()
	await _wait(2)
	# 【`D-328`】松手要"指向当时最近的敌人"：先清场，再放一个唯一的靶子
	_clear_enemies()
	var p := main.player
	var mark := _spawn_enemy_variant(load("res://scenes/enemy_melee.tscn"),
		_safe_pos(p.global_position.x + 190.0, p.global_position.y), &"warrior_yellow")
	await _wait(2)""",
    ),
    (
        """	_check("② 【`D-326`】停完**真的飞出去**（0.7s 后明显位移）", moved_late > 8.0, "最大位移 %.1f" % moved_late)
	# 收尾
	for ch in main.bullets.get_children():
		if ch is Bullet:
			ch.queue_free()
	await _wait(2)
	main.player.set_character(CharacterData.create("ranger"))""",
        """	_check("② 【`D-326`】停完**真的飞出去**（0.7s 后明显位移）", moved_late > 8.0, "最大位移 %.1f" % moved_late)
	# 【`D-328`】松手瞬间每颗法球直接朝**最近的敌人**定向（点积 > 0.9 ⇒ 夹角 < 25°）
	var snap_best := -1.0
	if mark != null and is_instance_valid(mark):
		for i in orbs.size():
			if is_instance_valid(orbs[i]):
				var to_mark := (mark.global_position - orbs[i].global_position).normalized()
				snap_best = maxf(snap_best, orbs[i].direction.dot(to_mark))
	_check("③ 【`D-328`】松手后法球方向指向最近敌人（点积 > 0.9）", snap_best > 0.9,
		"最大点积 %.3f" % snap_best)
	# 收尾
	for ch in main.bullets.get_children():
		if ch is Bullet:
			ch.queue_free()
	await _wait(2)
	_clear_enemies()
	main.player.set_character(CharacterData.create("ranger"))""",
    ),
])

# ── 末尾追加计数助手（锚到文件最后一行）──
HELPER = """
## 【`D-327`】场上玩家子弹数（连发"逐颗"断言用：同一帧只该 +1）
func _bullets_in_play() -> int:
	var n := 0
	for ch in main.bullets.get_children():
		if ch is Bullet and not ch.is_queued_for_deletion():
			n += 1
	return n
"""
path, eol, text = load(G10)
assert not text.rstrip().endswith("_bullets_in_play() -> int:"), "helper 已存在"
text = text.rstrip("\n") + "\n" + ind(HELPER)
save(path, eol, text)
print("OK", G10, "append helper eol=%s" % ("CRLF" if eol == "\r\n" else "LF"))
print("ALL TEST PATCHES DONE")
