# -*- coding: utf-8 -*-
"""D-235b：法师进大厅（皮肤行 / 第三个站位 / 特性文案 / 技能文案 / 测试口径）。

⚙ 只用字符串替换，跑之前先 grep 新符号，避免重复应用。
"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return s.replace('\r\n', '\n'), crlf, p


def wr(s, crlf, p):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub1(rel, pairs):
    s, crlf, p = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    wr(s, crlf, p)
    print('patched', rel, 'crlf=%s' % crlf)


# ---- 1. 皮肤注册表：法师默认外观（暂时共用玩家共用帧表 + 游侠立绘，见 Q34）
sub1('scripts/data/skins.gd', [(
    '''	&"samurai_base": {
		"char": &"samurai", "name": "默认",
		"anim": "res://assets/animframes",
		"portrait": "res://assets/portraits/portrait_samurai.png",
	},
''',
    '''	&"samurai_base": {
		"char": &"samurai", "name": "默认",
		"anim": "res://assets/animframes",
		"portrait": "res://assets/portraits/portrait_samurai.png",
	},
	# 【`D-235`】法师：帧表仍是全体共用的 `assets/animframes`（Q34：三职业还没有各自的动作图），
	# 立绘暂借游侠那张（同一张共用素材 ⇒ 大厅里和游侠长得一样，等 Q34 出图才分得开）。
	&"mage_base": {
		"char": &"mage", "name": "默认",
		"anim": "res://assets/animframes",
		"portrait": "res://assets/portraits/portrait_ranger.png",
	},
''')])

# ---- 2. 大厅：靶场站三个人
sub1('scripts/ui/lobby.gd', [
    ('''const SPOT_RANGER := Vector2(44.0, 108.0)
const SPOT_SAMURAI := Vector2(104.0, 108.0)''',
     '''const SPOT_RANGER := Vector2(40.0, 108.0)
const SPOT_SAMURAI := Vector2(96.0, 108.0)
const SPOT_MAGE := Vector2(152.0, 108.0)   # 【`D-235`】三名角色都在靶场'''),
    ('''	_add_actor_button("ranger", SPOT_RANGER)
	_add_actor_button("samurai", SPOT_SAMURAI)''',
     '''	_add_actor_button("ranger", SPOT_RANGER)
	_add_actor_button("samurai", SPOT_SAMURAI)
	_add_actor_button("mage", SPOT_MAGE)'''),
])

# ---- 3. 特性 / 技能文案：把法力与近战惩罚、闪电技能都写出来（从字段推导，不写死职业名）
sub1('scripts/data/character_data.gd', [
    ('''	if not is_equal_approx(move_speed_multiplier, 1.0):
		out.append("补偿：移速 ×%.2f" % move_speed_multiplier)''',
     '''	if not is_equal_approx(move_speed_multiplier, 1.0):
		out.append("补偿：移速 ×%.2f" % move_speed_multiplier)
	# 【`D-235`】法力角色：蓝条 + 近战攻速惩罚都要在选人界面看得到（Record D9）
	if has_mana:
		out.append("法力：%.0f 点（随局外等级 +10/级）" % max_mana)
		out.append("远程：非法术武器可用法力强化射速 %.0f%% / 换弹 %.0f%%（%.0f 点/秒）" % [
			mana_boost_fire * 100.0, mana_boost_reload * 100.0, mana_drain_per_sec])
	if melee_fire_rate_mult < 0.999:
		out.append("限制：近战攻速 ×%.2f" % melee_fire_rate_mult)'''),
])

# ---- 4. 大厅技能文案：主动技能不是冲刺的，就别写位移参数
sub1('scripts/ui/lobby.gd', [(
    '''func _skill_text(data: CharacterData) -> String:
	return "位移 %.0fpx / %.2fs，冷却 %.2fs（位移伤害 ×%.2f）" % [
		data.dash_distance, data.dash_duration, data.dash_cooldown,
		data.dash_damage_multiplier]''',
    '''func _skill_text(data: CharacterData) -> String:
	# 【`D-235`】主动技能不再是"所有角色都是冲刺" ⇒ 按 `active_skill` 分支，
	# 数值也从实现里取（⛔ 不在这里另写一份）。
	if data.active_skill == "lightning":
		return "闪电：劈最近敌人 %d 伤害，冷却 %.1fs；击杀回 50%% 法力（升级后连冷却一起回）" % [
			LightningSkill.DAMAGE, PlayerController.LIGHTNING_CD]
	return "位移 %.0fpx / %.2fs，冷却 %.2fs（位移伤害 ×%.2f）" % [
		data.dash_distance, data.dash_duration, data.dash_cooldown,
		data.dash_damage_multiplier]''')])

# ---- 5. g03：三个角色 / 三行
sub1('tests/groups/g03_room_save_menu.gd', [
    ('_check("② 房间里站着 2 个角色（透明按钮 + 立绘头像裁图）", actors == 2, "actors=%d" % actors)',
     '_check("② 房间里站着 3 个角色（透明按钮 + 立绘头像裁图）", actors == 3, "actors=%d" % actors)'),
    ('_check("② 右侧人物列表 = 2 行（名字 + 角色局外等级）", rows == 2, str(texts))',
     '_check("② 右侧人物列表 = 3 行（名字 + 角色局外等级）", rows == 3, str(texts))'),
])

print('d235b ok')
