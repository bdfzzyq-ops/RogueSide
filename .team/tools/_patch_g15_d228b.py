# -*- coding: utf-8 -*-
"""D-228 修正：发奖可能跨级 ⇒ 断言改成比"总经验"，不是比 exp 当前值。"""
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


sub1('''\tmain._room_hp_drop = false
\tvar exp0: int = main.run_upgrades.exp
\tvar got: bool = main._grant_perfect_clear(false)
\t_check("① 没掉血 ⇒ 战斗房完美通关发奖", got and main.run_upgrades.exp == exp0 + main.PERFECT_ROOM_EXP,
\t\t"got=%s exp %d→%d" % [got, exp0, main.run_upgrades.exp])

\tvar exp1: int = main.run_upgrades.exp''',
     '''\tmain._room_hp_drop = false
\tvar exp0: int = _total_exp()
\tvar got: bool = main._grant_perfect_clear(false)
\t_check("① 没掉血 ⇒ 战斗房完美通关发奖", got and _total_exp() == exp0 + main.PERFECT_ROOM_EXP,
\t\t"got=%s 总经验 %d→%d" % [got, exp0, _total_exp()])

\tvar exp1: int = _total_exp()''')

sub1('''\t_check("② 掉过血 ⇒ 之后补满也不算完美（不再发奖）",
\t\tnot got2 and main.run_upgrades.exp == exp1,
\t\t"got=%s exp=%d" % [got2, main.run_upgrades.exp])

\tmain._room_hp_drop = false
\tvar exp2: int = main.run_upgrades.exp
\tvar got3: bool = main._grant_perfect_clear(true)
\t_check("③ Boss 房完美通关经验比战斗房大（%d > %d）" % [main.PERFECT_BOSS_EXP, main.PERFECT_ROOM_EXP],
\t\tgot3 and main.PERFECT_BOSS_EXP > main.PERFECT_ROOM_EXP
\t\t\tand main.run_upgrades.exp == exp2 + main.PERFECT_BOSS_EXP,
\t\t"exp %d→%d" % [exp2, main.run_upgrades.exp])''',
     '''\t_check("② 掉过血 ⇒ 之后补满也不算完美（不再发奖）",
\t\tnot got2 and _total_exp() == exp1,
\t\t"got=%s 总经验=%d" % [got2, _total_exp()])

\tmain._room_hp_drop = false
\tvar exp2: int = _total_exp()
\tvar got3: bool = main._grant_perfect_clear(true)
\t_check("③ Boss 房完美通关经验比战斗房大（%d > %d）" % [main.PERFECT_BOSS_EXP, main.PERFECT_ROOM_EXP],
\t\tgot3 and main.PERFECT_BOSS_EXP > main.PERFECT_ROOM_EXP
\t\t\tand _total_exp() == exp2 + main.PERFECT_BOSS_EXP,
\t\t"总经验 %d→%d" % [exp2, _total_exp()])''')

sub1('func _test_tiers() -> void:',
     '''## 累计经验 = 已升掉的等级所需 + 当前剩余（发奖可能跨级 ⇒ ⛔ 不能只看 `exp`）。
func _total_exp() -> int:
\tvar u: RunUpgrades = main.run_upgrades
\tvar total: int = 0
\tfor lv in range(1, u.level):
\t\ttotal += u.exp_need(lv)
\treturn total + u.exp


func _test_tiers() -> void:''')

if crlf:
    s = s.replace('\n', '\r\n')
io.open(P, 'w', encoding='utf-8', newline='').write(s)
print('g15 total-exp fix, crlf=%s' % crlf)
