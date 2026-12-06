# -*- coding: utf-8 -*-
"""D-327 补丁：新一局/换角色/复位时清掉三连发临时状态（否则会漏到下一局/下一组测试）。"""
import os

ROOT = r"D:\Project\Game"


def ind(t):
    out = []
    for line in t.split("\n"):
        n = len(line) - len(line.lstrip(" "))
        assert n % 4 == 0, repr(line)
        out.append("\t" * (n // 4) + line[n:])
    return "\n".join(out)


path = os.path.join(ROOT, "scripts/components/weapon_holder.gd")
with open(path, "r", encoding="utf-8", newline="") as f:
    raw = f.read()
eol = "\r\n" if "\r\n" in raw else "\n"
text = raw.replace("\r\n", "\n")

edits = [
    (
        """	# 【H1】换角色 / 开局：弹匣**全部装满**（规格 §A12-1「初始弹匣 = 满」）
	_refill_all()
	weapon_changed.emit()""",
        """	# 【H1】换角色 / 开局：弹匣**全部装满**（规格 §A12-1「初始弹匣 = 满」）
	_refill_all()
	# 【`D-327`】"接下来 N 枪"这类临时状态属于**上一局**：换角色 / 新开局必须清零
	#（实测踩坑：g10 的三连发用例没清 ⇒ 漏进 g24 的木制法杖用例，正常三发只出 1 发）
	burst_shots = 0
	_clear_burst()
	weapon_changed.emit()""",
    ),
    (
        """	_abort_windup()
	_clear_burst()
	abort_swing()
	cancel_reload()
	_refill_all()""",
        """	_abort_windup()
	_clear_burst()
	burst_shots = 0
	abort_swing()
	cancel_reload()
	_refill_all()""",
    ),
]
for old, new in edits:
    old, new = ind(old), ind(new)
    assert text.count(old) == 1, "命中 %d 次: %r" % (text.count(old), old[:60])
    text = text.replace(old, new)
with open(path, "w", encoding="utf-8", newline="") as f:
    f.write(text.replace("\n", eol))
print("OK weapon_holder.gd burst reset")
