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


REL = 'tests/groups/g16_minigame_event.gd'

# 三次 try_pickup → 直接调规则层（F 现在只开界面）
sub1(REL,
     '\tvar g1 := main.run_gold\n',
     '\tvar g1 := main.run_gold\n')

sub1(REL,
     '\tvar bet2 := int(floor(float(g1) * 0.50))\n\tmain.try_pickup()\n',
     '\tvar bet2 := int(floor(float(g1) * 0.50))\n\tmain.play_slot_machine()\n')

sub1(REL,
     '\tvar g2 := main.run_gold\n\tmain.try_pickup()\n',
     '\tvar g2 := main.run_gold\n\tmain.play_slot_machine()\n')

# 第一把的 try_pickup 也要改成规则层，并在后面补一段"F 开界面"的验证
sub1(REL,
     '\tvar g0 := main.run_gold\n\tmain.try_pickup()\n',
     '\tvar g0 := main.run_gold\n'
     '\t# 【`D-273`】F 键已改成"打开老虎机界面"，界面里拉杆才调 `play_slot_machine()`\n'
     '\t# ⇒ 数值仍从规则层直调，界面链路单独在下面验一次。\n'
     '\tmain.play_slot_machine()\n')

sub1(REL,
     '\t# 金币不足：重进一次房（计数归零），0 金币 ⇒ 拒绝、计数不变\n',
     '\t# 【`D-273`】F 链路：现在打开的是老虎机界面（暂停 + 遮罩层），不是直接掷骰\n'
     '\tmain._build_room()\n'
     '\tawait _wait(3)\n'
     '\tmain.run_gold = 100\n'
     '\tvar m2 := _interactables(RoomType.Kind.MINIGAME)\n'
     '\tif not m2.is_empty():\n'
     '\t\tplayer.global_position = (m2[0] as Interactable).global_position\n'
     '\t\tawait _wait(2)\n'
     '\t\tmain.try_pickup()\n'
     '\t\tawait _wait(2)\n'
     '\t\t_check("③ F 键 ⇒ 打开老虎机界面（⛔ 不直接掷骰）",\n'
     '\t\t\tmain.slot_screen != null and main.slot_plays() == 0,\n'
     '\t\t\t"screen=%s plays=%d" % [str(main.slot_screen), main.slot_plays()])\n'
     '\t\tmain.close_slot_machine()\n'
     '\t\tawait _wait(2)\n'
     '\t\t_check("③ 关界面 ⇒ 解除暂停（C25 教训：先解暂停再销毁图层）",\n'
     '\t\t\tnot get_tree().paused, "paused=%s" % str(get_tree().paused))\n'
     '\n'
     '\t# 金币不足：重进一次房（计数归零），0 金币 ⇒ 拒绝、计数不变\n')

print('g16 slot chain adapted')
