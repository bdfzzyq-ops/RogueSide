# -*- coding: utf-8 -*-
"""D-228 完美通关：往 g15 追加 ⑦ 用例（掉过血就不算 / Boss 档更大 / 只置位不清除）。"""
import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, 'tests', 'groups', 'g15_run_upgrades.gd')
s = io.open(P, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
if crlf:
    s = s.replace('\r\n', '\n')


def sub1(old, new):
    global s
    assert s.count(old) == 1, (old[:60], s.count(old))
    s = s.replace(old, new)


assert '\\tawait _test_tiers()' not in s  # 防重复打补丁

sub1('\tawait _test_tiers()',
     '\tawait _test_tiers()\n\tawait _test_perfect_clear()')

sub1('func _test_tiers() -> void:',
     '''## 【`D-228` / `Design/02` C15·E6·E10】完美通关：
##   ① 本房间没掉过血 ⇒ 战斗房 +3 / Boss 房 +8 局内经验；
##   ② 掉过 1 点血（哪怕之后补满）⇒ **永久**不发（置位标记不清除）；
##   ③ 换房时标记清零（每房独立判定，E6）。
func _test_perfect_clear() -> void:
\tprint("[D-228 完美通关经验]")
\tmain._start_run()
\tawait _wait(3)
\tmain._room_hp_drop = false
\tvar exp0: int = main.run_upgrades.exp
\tvar got: bool = main._grant_perfect_clear(false)
\t_check("① 没掉血 ⇒ 战斗房完美通关发奖", got and main.run_upgrades.exp == exp0 + main.PERFECT_ROOM_EXP,
\t\t"got=%s exp %d→%d" % [got, exp0, main.run_upgrades.exp])

\tvar exp1: int = main.run_upgrades.exp
\tmain._on_player_damaged(1, Vector2.ZERO, false, 1.0)
\t_check("② 掉过血 ⇒ 标记置位", main._room_hp_drop)
\tvar got2: bool = main._grant_perfect_clear(false)
\t_check("② 掉过血 ⇒ 之后补满也不算完美（不再发奖）",
\t\tnot got2 and main.run_upgrades.exp == exp1,
\t\t"got=%s exp=%d" % [got2, main.run_upgrades.exp])

\tmain._room_hp_drop = false
\tvar exp2: int = main.run_upgrades.exp
\tvar got3: bool = main._grant_perfect_clear(true)
\t_check("③ Boss 房完美通关经验比战斗房大（%d > %d）" % [main.PERFECT_BOSS_EXP, main.PERFECT_ROOM_EXP],
\t\tgot3 and main.PERFECT_BOSS_EXP > main.PERFECT_ROOM_EXP
\t\t\tand main.run_upgrades.exp == exp2 + main.PERFECT_BOSS_EXP,
\t\t"exp %d→%d" % [exp2, main.run_upgrades.exp])

\t# 换房清零：用真实 `_build_room()` 走一遍，别只手改字段。
\tmain._room_hp_drop = true
\tmain.room_index = 1
\tmain._build_room()
\tawait _wait(3)
\t_check("③ 进新房间 ⇒ 完美通关标记清零", not main._room_hp_drop)

\tmain._start_run()
\tawait _wait(3)


func _test_tiers() -> void:''')

if crlf:
    s = s.replace('\n', '\r\n')
io.open(P, 'w', encoding='utf-8', newline='').write(s)
print('g15 perfect-clear test added, crlf=%s' % crlf)
