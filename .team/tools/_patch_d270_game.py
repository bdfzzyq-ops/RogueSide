import io
import os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    s = s.replace('\r\n', '\n')
    return p, s, c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub(s, old, new):
    assert s.count(old) == 1, (s.count(old), old[:70])
    return s.replace(old, new, 1)


def main():
    p, s, c = rd('scripts/level/game.gd')

    s = sub(s, '''	_tick_auto_pickups()''', '''	_tick_auto_pickups()
	# 【`D-270`】金币 / 材料 / 经验 / 等级：左上经验条 + 右上资源行，每帧推给 HUD
	_sync_run_stats()''')

    s = sub(s, '''	hud.show_message("+%d 金币（共 %d）" % [p.amount, run_gold], 1.2)''',
            '''	# 【`D-270`】不再在屏幕中间弹提示 ⇒ 右上角金币计数旁跳一个「+N」
	hud.show_gain_gold(p.amount)''')

    s = sub(s, '''	hud.show_message("+%d 材料（共 %d）" % [p.amount, run_materials], 1.2)''',
            '''	# 【`D-270`】同上：材料计数旁跳「+N」
	hud.show_gain_material(p.amount)''')

    s = sub(s, 'func _tick_auto_pickups() -> void:',
            '''## 【`D-270`】把本局的资源 / 等级快照推给 HUD。
## ⚠ 真相只有一份：金币材料在 `run_gold` / `run_materials`，局内等级在 `run_upgrades`，
##   局外等级在存档 ⇒ HUD 只做显示，⛔ 不要让它自己读存档或持有 `RunUpgrades`。
func _sync_run_stats() -> void:
	if hud == null:
		return
	var lvl := 1
	var exp_now := 0
	var exp_need := 1
	if run_upgrades != null:
		lvl = maxi(1, run_upgrades.level)
		exp_now = maxi(0, run_upgrades.exp)
		exp_need = maxi(1, run_upgrades.exp_need())
	var meta := 1
	if player != null and player.character != null:
		meta = maxi(1, App.save_data().character_level(String(player.character.id)))
	hud.update_run_stats(run_gold, run_materials, lvl, exp_now, exp_need, meta)

## 【`D-270`】给背包界面用的只读快照（`stats_provider` 回调）。
## ⚠ 背包打开时可能还在自动拾取 ⇒ 界面每帧重新问一次，⛔ 别在开界面时取一次就存着。
func run_stats_snapshot() -> Dictionary:
	var lvl := 1
	var exp_now := 0
	var exp_need := 1
	if run_upgrades != null:
		lvl = maxi(1, run_upgrades.level)
		exp_now = maxi(0, run_upgrades.exp)
		exp_need = maxi(1, run_upgrades.exp_need())
	var meta := 1
	if player != null and player.character != null:
		meta = maxi(1, App.save_data().character_level(String(player.character.id)))
	return {
		"gold": run_gold,
		"materials": run_materials,
		"level": lvl,
		"exp": exp_now,
		"exp_need": exp_need,
		"meta_level": meta,
	}

func _tick_auto_pickups() -> void:''')

    # 背包界面注入取数回调
    s = sub(s, '	inventory_screen.loadout = player.loadout',
            '''	inventory_screen.loadout = player.loadout
	# 【`D-270`】背包界面右上角也要显示 金币 / 材料 / 局内等级经验 / 局外等级
	inventory_screen.stats_provider = Callable(self, "run_stats_snapshot")''')

    wr(p, s, c)
    print('game patched crlf=%s' % c)


main()
