import io
import os

ROOT = r'D:\Project\Game'
REL = 'tests/groups/g15_run_upgrades.gd'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


p, s, c = rd(REL)

anchor = '\tawait _test_kill_exp_and_ui()\n'
assert s.count(anchor) == 1, s.count(anchor)
if '_test_arm_delay' not in s:
    s = s.replace(anchor, anchor + '\tawait _test_arm_delay()\n', 1)

    body = '''
# ---------------------------------------------------------------- ④b 开局保护 0.5s
func _test_arm_delay() -> void:
\tprint("[D-267 ④b 开局 0.5s 内不响应选择]")
\tmain.upgrade_force_in_tests = true
\tmain._start_run()
\tawait _wait(4)
\tmain._gain_run_exp(main.run_upgrades.exp_need())
\tawait _wait(3)
\tvar screen := main.upgrade_screen
\t_check("④b 弹出了三选一界面（前置）", screen != null)
\tif screen == null:
\t\tmain.upgrade_force_in_tests = false
\t\tmain._start_run()
\t\tawait _wait(2)
\t\treturn
\t_check("④b 刚弹出时**还没解除保护**（armed = false）", not screen.armed(),
\t\t"left=%.2f" % screen.arm_left())
\t# 保护期内按 1 ⇒ 什么都不该发生
\tvar ev := InputEventKey.new()
\tev.keycode = KEY_1
\tev.pressed = true
\tscreen._unhandled_input(ev)
\tawait _wait(2)
\t_check("④b 保护期内按 1 ⇒ 界面还在、待选没被吃掉", main.upgrade_screen != null
\t\tand main.run_upgrades.pending_levels > 0,
\t\t"screen=%s pending=%d" % [str(main.upgrade_screen), main.run_upgrades.pending_levels])
\t# 保护期内点卡片也一样
\tvar card := screen.find_child("Card0", true, false) as Button
\tif card != null:
\t\tcard.pressed.emit()
\t\tawait _wait(2)
\t\t_check("④b 保护期内点卡片 ⇒ 同样不生效", main.upgrade_screen != null
\t\t\tand main.run_upgrades.pending_levels > 0,
\t\t\t"screen=%s pending=%d" % [str(main.upgrade_screen), main.run_upgrades.pending_levels])
\telse:
\t\t_check("④b 卡片按钮存在（Card0）", false, "find_child 返回 null")
\t# 等过 0.5s（≈30 帧 + 余量）
\tawait _wait(34)
\t_check("④b 过了 0.5s ⇒ 保护解除", main.upgrade_screen != null and main.upgrade_screen.armed(),
\t\t"left=%.2f" % (main.upgrade_screen.arm_left() if main.upgrade_screen != null else -1.0))
\tvar pending_before: int = main.run_upgrades.pending_levels
\tif main.upgrade_screen != null:
\t\tmain.upgrade_screen._unhandled_input(ev)
\tawait _wait(3)
\t_check("④b 解除后按 1 ⇒ 正常选中（界面关闭、待选 -1）",
\t\tmain.run_upgrades.pending_levels == pending_before - 1,
\t\t"pending %d → %d" % [pending_before, main.run_upgrades.pending_levels])
\tmain.upgrade_force_in_tests = false
\tmain._start_run()
\tawait _wait(2)

'''

    # 插在 ④ 与 ⑤ 的分隔注释之前
    mark = '# ---------------------------------------------------------------- ⑤ 每条强化的落值\n'
    assert s.count(mark) == 1, s.count(mark)
    s = s.replace(mark, body.lstrip('\n') + mark, 1)

wr(p, s, c)
print('g15 arm delay test added crlf=%s' % c)
