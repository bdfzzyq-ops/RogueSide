import io
import os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        if n == 0 and s.count(new) >= 1:
            continue
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new, 1)
    wr(p, s, c)
    print('patched %s crlf=%s' % (rel, c))


# ---------- 1. upgrade_screen.gd：0.5s 开局保护 ----------
sub('scripts/ui/upgrade_screen.gd', [
    (
        '\tlevel = level_now',
        '\tlevel = level_now',
    ),
] if False else [])

p, s, c = rd('scripts/ui/upgrade_screen.gd')
if 'ARM_DELAY' not in s:
    old = '''func _ready() -> void:
\tset_anchors_preset(Control.PRESET_FULL_RECT)
\t_build()
\t_focus_first()'''
    new = '''## 【`D-267`】刚弹出的 0.5s 内**一律不响应**（用户 2026-10-24：「三选一界面刚出现的前 0.5s
## 禁止玩家选择，我已经因为在战斗中突破误触多次了」）。这段时间里点击卡片、按 1/2/3/R/G
## 全部吞掉、不抢焦点（连 Enter 都不会触发），0.5s 后才把焦点放上去。
const ARM_DELAY: float = 0.5
var _arm_left: float = ARM_DELAY

func _ready() -> void:
\tset_anchors_preset(Control.PRESET_FULL_RECT)
\t_build()
\t_arm_left = ARM_DELAY
\tset_process(true)

## 开局保护是否已解除（测试 / 调试用）。
func armed() -> bool:
\treturn _arm_left <= 0.0

## 开局保护还剩多少秒（0 = 已解除）。
func arm_left() -> float:
\treturn _arm_left

func _process(delta: float) -> void:
\tif _arm_left <= 0.0:
\t\tset_process(false)
\t\treturn
\t_arm_left = maxf(0.0, _arm_left - delta)
\tif _arm_left <= 0.0:
\t\tset_process(false)
\t\t_focus_first()'''
    assert s.count(old) == 1
    s = s.replace(old, new, 1)

    old2 = '''\tsetup(level_now, offers_now, refresh_cost_now, fallback_gold_now, demon_now, demon_remaining_now)
\trebuild()
\t_focus_first()'''
    new2 = '''\tsetup(level_now, offers_now, refresh_cost_now, fallback_gold_now, demon_now, demon_remaining_now)
\trebuild()
\t# 刷新是玩家自己按的 ⇒ 不需要重新等 0.5s，只在已解除时把焦点放回来
\tif armed():
\t\t_focus_first()'''
    assert s.count(old2) == 1
    s = s.replace(old2, new2, 1)

    # 卡片点击走 guard
    old3 = '\t\tb.pressed.connect(func() -> void: chosen.emit(idx))'
    new3 = '\t\tb.pressed.connect(func() -> void: _pick(idx))'
    assert s.count(old3) == 1
    s = s.replace(old3, new3, 1)

    old4 = '\tvar rb := UiKit.button(refresh_text, func() -> void: refresh_requested.emit())'
    new4 = '\tvar rb := UiKit.button(refresh_text, func() -> void: _request_refresh())'
    assert s.count(old4) == 1
    s = s.replace(old4, new4, 1)

    old5 = '\tvar fb := UiKit.button(fb_text, func() -> void: fallback_requested.emit())'
    new5 = '\tvar fb := UiKit.button(fb_text, func() -> void: _request_fallback())'
    assert s.count(old5) == 1
    s = s.replace(old5, new5, 1)

    # 三个 guard 函数 + 键盘吞键
    old6 = '''## 覆盖基类：升级界面 **Esc 不返回**（必须选一次，否则等于免费暂停）。'''
    new6 = '''## 【`D-267`】三条出口统一从这里走：开局保护期内直接 return（点了/按了像没发生）。
func _pick(index: int) -> void:
\tif not armed():
\t\treturn
\tchosen.emit(index)

func _request_refresh() -> void:
\tif not armed():
\t\treturn
\trefresh_requested.emit()

func _request_fallback() -> void:
\tif not armed():
\t\treturn
\tfallback_requested.emit()

## 覆盖基类：升级界面 **Esc 不返回**（必须选一次，否则等于免费暂停）。'''
    assert s.count(old6) == 1
    s = s.replace(old6, new6, 1)

    old7 = '''\tif key == null or not key.pressed or key.echo:
\t\tsuper._unhandled_input(event)
\t\treturn
\tmatch key.keycode:'''
    new7 = '''\tif key == null or not key.pressed or key.echo:
\t\tsuper._unhandled_input(event)
\t\treturn
\t# 【`D-267`】开局保护期：这几个键吞掉（accept_event 防止漏到玩法层），但不触发任何东西
\tif not armed():
\t\tmatch key.keycode:
\t\t\tKEY_1, KEY_KP_1, KEY_2, KEY_KP_2, KEY_3, KEY_KP_3, KEY_R, KEY_G:
\t\t\t\taccept_event()
\t\treturn
\tmatch key.keycode:'''
    assert s.count(old7) == 1
    s = s.replace(old7, new7, 1)

    wr(p, s, c)
    print('upgrade_screen armed crlf=%s' % c)
else:
    print('upgrade_screen already patched')
