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
    # ① 无敌时间 = hit_invincible_time × 角色特质倍数（游侠 ×2）
    ("""	health.invincible_time = hit_invincible_time
	weapons.setup(character)""",
     """	# 【`D-236`】游侠特质「受伤后无敌时间翻倍」：倍数存在 `CharacterData`，⛔ 别在这写死 2.0
	health.invincible_time = hit_invincible_time * maxf(1.0, character.invincible_multiplier)
	weapons.setup(character)"""),
    ("""		health.invincible_time = hit_invincible_time
	run_melee_damage_mult = 1.0""",
     """		health.invincible_time = hit_invincible_time * (maxf(1.0, character.invincible_multiplier) if character != null else 1.0)
	# 【`D-236`】聚精会神状态 / 暴击移速 也随新局清零
	_focus_left = 0.0
	_focus_cd = 0.0
	_focus_ranged = false
	_crit_speed_left = 0.0
	run_melee_damage_mult = 1.0"""),
    # ② 被动档位通用化
    ("""func mana_passive_tier_now() -> int:
	if character == null or not character.has_mana:
		return 1
	var lv := 1
	if App.save_data() != null:
		lv = App.save_data().character_level(String(character.id))
	return 2 if lv >= MetaProgress.MAX_LEVEL else 1""",
     """## 【`D-236`】通用"技能档位"：1 = 升级前，2 = 升级后（局外等级满级）。
## 法师的法力被动 / 游侠的聚精会神与经验老道共用这一条门槛（`Q37 ②`）。
func skill_tier_now() -> int:
	if character == null:
		return 1
	var lv := 1
	if App.save_data() != null:
		lv = App.save_data().character_level(String(character.id))
	return 2 if lv >= MetaProgress.MAX_LEVEL else 1

func mana_passive_tier_now() -> int:
	if character == null or not character.has_mana:
		return 1
	return skill_tier_now()"""),
    # ③ 主动技能分派
    ("""## 放主动技能（闪电）。冷却中 / 没目标 ⇒ 返回 false，不出手。
func use_active_skill() -> bool:
	if not _is_lightning_caster() or _lightning_cd > 0.0:""",
     """## 放主动技能。按 `CharacterData.active_skill` 分派（一个角色只有一个主动技位，Record 02-017）。
func use_active_skill() -> bool:
	if character != null and character.active_skill == "focus":
		return _use_focus()
	if not _is_lightning_caster() or _lightning_cd > 0.0:"""),
    # ④ 冷却读数：游侠走 focus 冷却
    ("""func active_skill_ratio() -> float:
	return 1.0 if _lightning_cd <= 0.0 else 1.0 - clampf(_lightning_cd / LIGHTNING_CD, 0.0, 1.0)""",
     """## HUD 主动技能冷却环：0 = 冷却中，1 = 可用。
func active_skill_ratio() -> float:
	if character != null and character.active_skill == "focus":
		if _focus_left > 0.0:
			return 0.0
		return 1.0 if _focus_cd <= 0.0 else 1.0 - clampf(_focus_cd / focus_cd_total(), 0.0, 1.0)
	return 1.0 if _lightning_cd <= 0.0 else 1.0 - clampf(_lightning_cd / LIGHTNING_CD, 0.0, 1.0)"""),
    # ⑤ 受击时削减聚精会神时长（远程档口径）
    ("""func _on_damaged(_amount: int, source_position: Vector2, is_crit: bool,
		knockback_power: float = 1.0) -> void:
	if state == State.DEAD:
		return""",
     """func _on_damaged(_amount: int, source_position: Vector2, is_crit: bool,
		knockback_power: float = 1.0) -> void:
	if state == State.DEAD:
		return
	# 【`D-236`】聚精会神（远程档）受击 ⇒ 剩余时长 −3s（近战档没有这条口径）
	if _focus_left > 0.0 and _focus_ranged:
		_focus_left = maxf(0.0, _focus_left - FOCUS_HURT_CUT)
		if _focus_left <= 0.0:
			_end_focus()"""),
    # ⑥ 治疗减速：被动升级后移动不减速
    ("""func heal_rate_scale() -> float:
	var frac := clampf(velocity.length() / maxf(max_speed, 0.001), 0.0, 1.0)
	return lerpf(1.0, held_heal_move_scale, frac)""",
     """func heal_rate_scale() -> float:
	# 【`D-236`】被动「经验老道」升级后：用恢复品时移动不减缓恢复速度
	if character != null and character.exp_bonus > 0.0 and skill_tier_now() >= 2:
		return 1.0
	var frac := clampf(velocity.length() / maxf(max_speed, 0.001), 0.0, 1.0)
	return lerpf(1.0, held_heal_move_scale, frac)"""),
])
print('done player part1')
