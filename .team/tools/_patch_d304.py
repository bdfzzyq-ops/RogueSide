import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), '\r\n' in s

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        if n == 0 and s.count(new) == 1:
            continue
        assert n == 1, (rel, n, old[:60])
        s = s.replace(old, new, 1)
    wr(p, s, c)
    print('patched', rel)

# 1) HUD 字段
sub('scripts/ui/hud.gd', [
    ('var _dash_ratio: float = 0.0',
     'var _dash_ratio: float = 0.0\n'
     '## 【`D-304`】武器技能冷却（0=可用，1=刚进冷却）；右下角武器圆环外用缺口弧画。\n'
     'var _skill_cd_ratio: float = 0.0'),
    # 2) 每帧读技能冷却
    ('\t\t_dash_ratio = 1.0 - _player.active_skill_ratio()',
     '\t\t_dash_ratio = 1.0 - _player.active_skill_ratio()\n'
     '\t\t# 【`D-304`】武器技能冷却：`skill_cd_total()` 由武器自身给（`skill_cooldown`），\n'
     '\t\t# 这里只算比例；没有技能或已就绪 ⇒ 0，不画弧。\n'
     '\t\tvar sk_total: float = _player.weapon_skill_cd_total()\n'
     '\t\tvar sk_left: float = _player.skill_cd_left()\n'
     '\t\t_skill_cd_ratio = clampf(sk_left / maxf(sk_total, 0.01), 0.0, 1.0) if sk_total > 0.0 else 0.0'),
    # 3) 画在武器圆环之后
    ('''	var tex := WeaponPickup.icon_for(_weapon.id)
	var icon_rect := weapon_icon_in_ring()
	if tex != null:
		_status.draw_texture(tex, icon_rect.position)
	else:
		_status.draw_rect(icon_rect, _weapon.color)''',
     '''	var tex := WeaponPickup.icon_for(_weapon.id)
	var icon_rect := weapon_icon_in_ring()
	if tex != null:
		_status.draw_texture(tex, icon_rect.position)
	else:
		_status.draw_rect(icon_rect, _weapon.color)
	_draw_weapon_skill_cd(c)

## 【`D-304`】武器技能冷却画在**右下角武器槽外圈**：从 12 点方向顺时针补满。
## 只用一条弧 ⇒ 不打字、不占位；就绪时不画（平时看到的还是干净的一圈边）。
func _draw_weapon_skill_cd(c: Vector2) -> void:
	if _skill_cd_ratio <= 0.001:
		return
	var r := WEAPON_RING_R + 4.0
	var from := -PI * 0.5
	var to := from + TAU * _skill_cd_ratio
	# 底弧（暗）先铺满，再画剩余量，避免扇形缺口看起来像"掉了一块"
	_status.draw_arc(c, r, 0.0, TAU, 48, Color(Palette.TERRAIN_DARK.r, Palette.TERRAIN_DARK.g,
		Palette.TERRAIN_DARK.b, 0.55), 3.0, true)
	_status.draw_arc(c, r, from, to, 48, Palette.HIT_GOLD, 3.0, true)'''),
])

# 4) player：技能总冷却读出口
sub('scripts/actors/player.gd', [
    ('''## 技能剩余冷却（秒）。
func skill_cd_left() -> float:
	return _skill_cd_left''',
     '''## 技能剩余冷却（秒）。
func skill_cd_left() -> float:
	return _skill_cd_left

## 【`D-304`】当前武器的技能总冷却（秒）。没有技能 ⇒ 0（HUD 据此决定画不画弧）。
## ⚠ 只读；换枪后自动跟着变，不要缓存。
func weapon_skill_cd_total() -> float:
	var w := current_weapon() if weapons != null else null
	if w == null or w.skill_id == &"":
		return 0.0
	return maxf(0.2, w.skill_cooldown)'''),
])
