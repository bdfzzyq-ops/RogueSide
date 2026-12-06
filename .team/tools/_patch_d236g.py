import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def sub1(rel, pairs):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    s = s.replace('\r\n', '\n')
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    if crlf: s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
    print('patched', rel, 'crlf=%s' % crlf)

sub1('scripts/actors/player.gd', [
    ("""	weapons.fired.connect(_on_weapon_fired)""",
     """	weapons.fired.connect(_on_weapon_fired)
	# 【`D-236`】暴击落地回调：子弹/近战判定在**自己那边**掷骰，滚出来才通知回来
	weapons.crit_notify = Callable(self, "on_crit_landed")"""),
    ("""	melee_hitbox.crit_chance = melee_crit_chance_of(w)""",
     """	melee_hitbox.crit_chance = melee_crit_chance_of(w)
	# 【`D-236`】近战也接同一条暴击回调（`weapon_holder.gd` 只管远程）
	melee_hitbox.crit_notify = Callable(self, "on_crit_landed")"""),
])
print('done crit wiring')
