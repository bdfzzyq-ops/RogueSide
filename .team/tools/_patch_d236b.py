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

# 1. Hitbox
sub1('scripts/combat/hitbox.gd', [
    ("@export var crit_multiplier: float = 2.0",
     """@export var crit_multiplier: float = 2.0
## 【`D-236`】暴击**真的打出去**时回调（游侠被动「暴击后移速 +5%」用）。
## ⚠ 只在 `is_crit` 为真时 `call()`；默认空 `Callable()` ⇒ 不调用 = 零成本。
var crit_notify: Callable = Callable()"""),
    ("""	(area as Hurtbox).receive_hit(amount, global_position, is_crit, knockback_power, damage_kind,
		from_family)""",
     """	if is_crit and crit_notify.is_valid():
		crit_notify.call()
	(area as Hurtbox).receive_hit(amount, global_position, is_crit, knockback_power, damage_kind,
		from_family)"""),
])

# 2. Bullet
sub1('scripts/combat/bullet.gd', [
    ("@export var crit_multiplier: float = 2.0",
     """@export var crit_multiplier: float = 2.0
## 【`D-236`】暴击落地回调（见 `Hitbox.crit_notify`）。子弹由 `BulletSpawner` 注入。
var crit_notify: Callable = Callable()"""),
    ("""	if is_crit:
		amount = int(round(float(amount) * Crit.multiplier(crit_multiplier, crit_chance)))""",
     """	if is_crit:
		amount = int(round(float(amount) * Crit.multiplier(crit_multiplier, crit_chance)))
		if crit_notify.is_valid():
			crit_notify.call()"""),
])
print('done')
