import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, s.replace('\r\n', '\n'), crlf
def wr(p, s, crlf):
    if crlf: s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)
def sub1(rel, pairs):
    p, s, crlf = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    wr(p, s, crlf)
    print('patched', rel, 'crlf=%s' % crlf)

# ---------- 1. CharacterData：新字段 + 游侠赋值 + 特质文案
sub1('scripts/data/character_data.gd', [
    ("""@export var melee_fire_rate_mult: float = 1.0
""",
     """@export var melee_fire_rate_mult: float = 1.0
## 【`D-236`】游侠特质「受伤后的无敌时间翻倍」：受击无敌时长倍数（1.0 = 不变，游侠 2.0）。
## 消费点 = `player.gd::set_character()` / `reset_run_bonuses()` 写 `Health.invincible_time`。
@export var invincible_multiplier: float = 1.0
## 【`D-236`】游侠被动「经验老道」：局内经验获取加成（0.05 = +5%）。
## 消费点 = `game.gd::_gain_run_exp()`，⛔ 不要直接改 `RunUpgrades.add_exp()`（升级曲线是全局的）。
@export var exp_bonus: float = 0.0
"""),
    ("""	if melee_fire_rate_mult < 0.999:
		out.append("限制：近战攻速 ×%.2f" % melee_fire_rate_mult)
""",
     """	if melee_fire_rate_mult < 0.999:
		out.append("限制：近战攻速 ×%.2f" % melee_fire_rate_mult)
	# 【`D-236`】游侠：特质 / 主动 / 被动三层都要在选人界面看得到（Record 02-017）
	if invincible_multiplier > 1.0:
		out.append("特质：受伤后无敌时间 ×%.1f" % invincible_multiplier)
	if exp_bonus > 0.0:
		out.append("被动：局内经验 +%.0f%%" % (exp_bonus * 100.0))
"""),
])
print('done step1')
