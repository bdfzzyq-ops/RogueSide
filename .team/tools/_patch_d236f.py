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

# ---------- player.gd：focus 状态 + 逻辑 ----------
sub1('scripts/actors/player.gd', [
    # 常量与状态字段（放在暴击字段附近）
    ("""var run_crit_add: float = 0.0""",
     """var run_crit_add: float = 0.0

# ---- 【`D-236`】游侠主动技能「聚精会神」 ----
const FOCUS_DURATION: float = 15.0
const FOCUS_CD_BASE: float = 10.0
const FOCUS_CD_UPGRADED: float = 8.0
const FOCUS_HURT_CUT: float = 3.0
const CRIT_SPEED_BONUS: float = 0.05
const CRIT_SPEED_TIME: float = 3.0
var _focus_left: float = 0.0
var _focus_cd: float = 0.0
var _focus_ranged: bool = false
var _crit_speed_left: float = 0.0"""),
    # 每帧 tick
    ("""	_tick_wither(delta)""",
     """	_tick_wither(delta)
	_tick_focus(delta)"""),
    # 移速：聚精会神 + 暴击后加成
    ("""	# 【D-215】枯萎：−50% → 0%，先快后慢
	return base * (1.0 - wither_now() / 100.0)""",
     """	# 【D-215】枯萎：−50% → 0%，先快后慢
	var speed := base * (1.0 - wither_now() / 100.0)
	# 【`D-236`】聚精会神：远程档 −5% / 近战档 +5%；被动升级后暴击 3 秒 +5%
	speed *= focus_move_mult()
	if _crit_speed_left > 0.0:
		speed *= 1.0 + CRIT_SPEED_BONUS
	return speed"""),
    # 近战暴击：加聚精会神近战档
    ("""	var base := w.crit_chance if w != null else 0.0
	return base + stat_of("crit_chance") / 100.0 + run_crit_add""",
     """	var base := w.crit_chance if w != null else 0.0
	# 【`D-236`】近战档：暴击率 +25%（升级后 +30%）
	var focus_crit := float(focus_values().get("crit", 0.0)) if focus_active() and not _focus_ranged else 0.0
	return base + stat_of("crit_chance") / 100.0 + run_crit_add + focus_crit"""),
    # 近战伤害：聚精会神近战档 +10% / +15%
    ("""	mult *= run_melee_damage_mult
	return mult""",
     """	mult *= run_melee_damage_mult
	# 【`D-236`】聚精会神（近战档）：近战伤害 +10% / 升级后 +15%
	if focus_active() and not _focus_ranged:
		mult *= float(focus_values().get("melee_dmg", 1.0))
	return mult"""),
])

# ---------- 追加 focus 函数体到 player.gd 末尾 ----------
p = os.path.join(ROOT, 'scripts/actors/player.gd')
s = io.open(p, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
s2 = s.replace('\r\n', '\n').rstrip('\n')
s2 += """

# ============================================================ 【`D-236`】游侠「聚精会神」
## 口径（用户 2026-10-23）：持续 15s；远程档与近战档二选一，按**施放时手里那把武器**决定；
## 远程档受击 −3s、CD 从**结束**才开始算；近战档没有这两条。
func focus_cd_total() -> float:
	return FOCUS_CD_UPGRADED if skill_tier_now() >= 2 else FOCUS_CD_BASE

func focus_active() -> bool:
	return _focus_left > 0.0

func focus_left() -> float:
	return _focus_left

func focus_cd_left() -> float:
	return _focus_cd

func focus_ranged_mode() -> bool:
	return _focus_ranged

## 每帧写成武器乘数；技能结束后下一帧自然写回 1.0（⛔ 不要在别处改这些字段）。
func _sync_focus_to_weapons() -> void:
	if weapons == null:
		return
	var v := focus_values() if _focus_left > 0.0 else {}
	weapons.focus_fire_mult = float(v.get("fire", 1.0)) if _focus_ranged and not v.is_empty() else 1.0
	weapons.focus_reload_mult = float(v.get("reload", 1.0)) if _focus_ranged and not v.is_empty() else 1.0
	weapons.focus_melee_rate_mult = float(v.get("melee_rate", 1.0)) if (not _focus_ranged) and not v.is_empty() else 1.0

## 聚精会神移速倍率（远程 −5% / 近战 +5%）。
func focus_move_mult() -> float:
	if _focus_left <= 0.0:
		return 1.0
	return float(focus_values().get("move", 1.0))

## 档位数值。⛔ 数值只在这里出一份，UI/测试都读它。
func focus_values() -> Dictionary:
	var t2 := skill_tier_now() >= 2
	if _focus_ranged:
		return {"accuracy": 0.20, "move": 0.95, "fire": 1.10, "reload": 1.10}
	return {
		"crit": 0.30 if t2 else 0.25,
		"move": 1.05,
		"melee_rate": 1.0 if t2 else 1.05,
		"melee_dmg": 1.15 if t2 else 1.10,
	}

func _use_focus() -> bool:
	if _focus_left > 0.0 or _focus_cd > 0.0:
		return false
	var w := current_weapon()
	# 远/近战档的判据：施放瞬间手里武器是不是近战（空手按近战算）
	_focus_ranged = not (w == null or w.type_tag == "melee")
	_focus_left = FOCUS_DURATION
	# 远程档「精准 +20%」：本工程没有散布系统（`Q35`）⇒ 落到自动瞄准强度上
	if _focus_ranged and auto_aim != null:
		auto_aim.strength = clampf(auto_aim.strength + 0.20, 0.0, 1.0)
		_focus_aim_strength_backup = auto_aim.strength - 0.20
	_sync_focus_to_weapons()
	Sfx.play(&"ui_click")
	return true

var _focus_aim_strength_backup: float = -1.0

func _end_focus() -> void:
	_focus_left = 0.0
	_focus_ranged = false
	# 远程档技能结束 ⇒ 现在才开始转 CD
	_focus_cd = focus_cd_total()
	if _focus_aim_strength_backup >= 0.0 and auto_aim != null:
		auto_aim.strength = _focus_aim_strength_backup
	_focus_aim_strength_backup = -1.0
	_sync_focus_to_weapons()

func _tick_focus(delta: float) -> void:
	if _crit_speed_left > 0.0:
		_crit_speed_left = maxf(0.0, _crit_speed_left - delta)
	if _focus_left > 0.0:
		_focus_left = maxf(0.0, _focus_left - delta)
		if _focus_left <= 0.0:
			_end_focus()
	elif _focus_cd > 0.0:
		_focus_cd = maxf(0.0, _focus_cd - delta)

## 【`D-236`】游侠被动「经验老道」：局内经验获取倍率。
func exp_bonus_mult() -> float:
	return 1.0 + (character.exp_bonus if character != null else 0.0)

## 【`D-236`】被动升级后：暴击后移速 +5%（3 秒，可刷新）。
## 由 `Hitbox` / `Bullet` 的 `crit_notify` 回调进来（见 `weapons.crit_notify`）。
func on_crit_landed() -> void:
	if character == null or character.exp_bonus <= 0.0 or skill_tier_now() < 2:
		return
	_crit_speed_left = CRIT_SPEED_TIME
"""
if crlf:
    s2 = s2.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s2)
print('player focus appended')

# ---------- game.gd：经验加成 + crit 回调注入 ----------
sub1('scripts/level/game.gd', [
    ("""func _gain_run_exp(amount: int, allow_open: bool = true) -> void:
	if run_upgrades == null or amount <= 0:
		return
	var gained := run_upgrades.add_exp(amount)""",
     """func _gain_run_exp(amount: int, allow_open: bool = true) -> void:
	if run_upgrades == null or amount <= 0:
		return
	# 【`D-236`】游侠被动「经验老道」：+5%（⛔ 别改 `RunUpgrades.add_exp()`，等级曲线是全局的）
	var scaled := amount
	if player != null:
		scaled = maxi(1, int(round(float(amount) * player.exp_bonus_mult())))
	var gained := run_upgrades.add_exp(scaled)"""),
])
print('done focus')
