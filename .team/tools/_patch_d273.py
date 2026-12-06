import io, os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, s.replace('\r\n', '\n'), crlf


def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub1(rel, old, new):
    p, s, c = rd(rel)
    n = s.count(old)
    assert n == 1, (rel, n, old[:70])
    wr(p, s.replace(old, new, 1), c)
    print('patched', rel, 'crlf=%s' % c)


REL = 'scripts/level/game.gd'

# ① 老虎机结果留档 + 界面遮罩层字段
sub1(REL, 'var _slot_plays: int = 0\n',
     'var _slot_plays: int = 0\n'
     '## 【`D-273`】上一把老虎机的结果（界面读它来"演"，⛔ 钱仍只在本文件里扣/发）\n'
     'var last_slot_result: Dictionary = {}\n'
     '## 【`D-273`】老虎机界面（`SlotScreen`）：按 F 打开，Esc/离开关闭\n'
     'var slot_screen: SlotScreen = null\n'
     'var slot_layer: CanvasLayer = null\n')

# ② play_slot_machine 记录结果
sub1(REL,
     '\tif _slot_plays >= SLOT_MAX_PLAYS:\n'
     '\t\thud.show_message("老虎机已经玩完了（3/3）", 1.6)\n'
     '\t\treturn false\n',
     '\tif _slot_plays >= SLOT_MAX_PLAYS:\n'
     '\t\thud.show_message("老虎机已经玩完了（3/3）", 1.6)\n'
     '\t\tlast_slot_result = {"played": false, "reason": "老虎机已经玩完了（3/3）"}\n'
     '\t\treturn false\n')

sub1(REL,
     '\tif bet < 1:\n'
     '\t\thud.show_message("金币不足：这一把要押 %d" % maxi(1, bet), 1.6)\n'
     '\t\treturn false\n',
     '\tif bet < 1:\n'
     '\t\thud.show_message("金币不足：这一把要押 %d" % maxi(1, bet), 1.6)\n'
     '\t\tlast_slot_result = {"played": false, "reason": "金币不足：这一把要押 %d" % maxi(1, bet)}\n'
     '\t\treturn false\n')

sub1(REL,
     '\t\t_slot_plays, SLOT_MAX_PLAYS, bet, bet, run_gold], 2.2)\n'
     '\treturn true\n',
     '\t\t_slot_plays, SLOT_MAX_PLAYS, bet, bet, run_gold], 2.2)\n'
     '\t# 【`D-273`】界面读这份字典去演转轮；钱与次数已经在这里改完了\n'
     '\tlast_slot_result = {\n'
     '\t\t"played": true, "win": win, "bet": bet, "plays": _slot_plays,\n'
     '\t\t"gold": run_gold, "index": _slot_plays - 1,\n'
     '\t}\n'
     '\treturn true\n')

# ③ 打开 / 关闭老虎机界面
sub1(REL,
     '## 本次已玩几把（测试/界面读口）。\nfunc slot_plays() -> int:\n\treturn _slot_plays\n',
     '## 本次已玩几把（测试/界面读口）。\nfunc slot_plays() -> int:\n\treturn _slot_plays\n\n'
     '## 【`D-273`】打开老虎机界面（按 F 时走这里，⛔ 不再直接 `play_slot_machine()`）。\n'
     '## 与背包 / 暂停同一条纪律：两套全屏 UI 不叠层 ⇒ 已暂停就直接返回。\n'
     'func open_slot_machine() -> void:\n'
     '\tif slot_screen != null and is_instance_valid(slot_screen):\n'
     '\t\treturn\n'
     '\tif get_tree().paused:\n'
     '\t\treturn\n'
     '\tget_tree().paused = true\n'
     '\n'
     '\tslot_layer = CanvasLayer.new()\n'
     '\tslot_layer.name = "SlotLayer"\n'
     '\tslot_layer.layer = 20\n'
     '\tslot_layer.process_mode = Node.PROCESS_MODE_ALWAYS\n'
     '\tadd_child(slot_layer)\n'
     '\n'
     '\tslot_screen = SlotScreen.new()\n'
     '\tslot_screen.name = "SlotScreen"\n'
     '\t# ⚠ 注入必须在 `add_child()` 之前：`MenuScreen._ready()` 会立刻 `_build()`\n'
     '\tslot_screen.host = self\n'
     '\tslot_layer.add_child(slot_screen)\n'
     '\n'
     '\n'
     '## 【`D-273`】关闭老虎机界面。顺序同背包：**先解暂停 → 再销毁图层**。\n'
     'func close_slot_machine() -> void:\n'
     '\tget_tree().paused = false\n'
     '\tif slot_screen != null and is_instance_valid(slot_screen):\n'
     '\t\tslot_screen.queue_free()\n'
     '\tslot_screen = null\n'
     '\tif slot_layer != null and is_instance_valid(slot_layer):\n'
     '\t\tslot_layer.queue_free()\n'
     '\tslot_layer = null\n')

# ④ 交互派发改开界面
sub1(REL,
     '\t\tInteractable.Kind.SLOT_MACHINE:\n\t\t\tplay_slot_machine()\n',
     '\t\tInteractable.Kind.SLOT_MACHINE:\n'
     '\t\t\t# 【`D-273`】改为打开老虎机界面（界面里拉杆才调 `play_slot_machine()`）\n'
     '\t\t\topen_slot_machine()\n')

print('slot screen wired')
