"""D-240：空格 = 角色主动技能（取消通用翻滚）+ 大厅立绘面板改文案 / 技能描述开关 + 法师站篝火营地。

一次跑完：python .team/tools/_patch_d240.py
"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    if crlf:
        s = s.replace('\r\n', '\n')
    return p, s, crlf


def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub1(rel, pairs):
    p, s, crlf = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        if n == 0 and s.count(new) >= 1:
            continue          # 已经打过这一处（脚本可重跑）
        assert n == 1, (rel, n, old[:70])
        s = s.replace(old, new)
    wr(p, s, crlf)
    print('patched', rel, 'crlf=%s' % crlf)


# ---------------------------------------------------------------- 1. SaveData
sub1('scripts/data/save_data.gd', [(
    '@export var wish_slots: Array[int] = []\n',
    '@export var wish_slots: Array[int] = []\n'
    '## 【`D-240`】大厅立绘面板的技能描述档：`false` = 大致（默认）/ `true` = 详细。\n'
    '## 用户 2026-10-23：「立绘界面应当显示角色的大致技能而非详细文本，并给出一个开关」。\n'
    '@export var skill_detail: bool = false\n',
)])

# ---------------------------------------------------------------- 2. 玩家输入：空格 = 技能
sub1('scripts/actors/player.gd', [(
    '\tif Input.is_action_just_pressed("dash") and _uses_skill_on_dash():\n'
    '\t\t# 【`D-235`】法师的主动技能不是位移 ⇒ dash 键改放闪电（`Record 02-017`：主动技能只有一个槽位）\n'
    '\t\tuse_active_skill()\n'
    '\telif Input.is_action_just_pressed("dash"):\n'
    '\t\tvar dir := _read_move_input()\n'
    '\t\tif dir.length() < 0.01:\n'
    '\t\t\tdir = aim_direction      # 没在移动就朝瞄准方向闪\n'
    '\t\tif dash.try_start(dir):\n'
    '\t\t\t# ⚠【D-52】这里**刻意没有** `weapons.cancel_reload()`：\n'
    '\t\t\t# 冲刺不打断换弹（用户裁决），换弹计时由 `_tick_dash()` 继续推进。\n'
    '\t\t\t# ❌ 不要按已作废的 E21 把 `cancel_reload()` 加回来 —— `auto_test.gd` 有正向断言拦它。\n'
    '\t\t\t_interrupt_melee()\n'
    '\t\t\t# 【task-23 / `Design/18 §2` #8】冲刺音（`dash`）。⚠ 只在**起手成功**时响\n'
    '\t\t\t#（`try_start()` 返回 true 才走到这里）⇒ 冷却中被拒不会出声。\n'
    '\t\t\tSfx.play(&"dash")\n'
    '\t\t\t# 位移扬尘：让"我闪了一下"这件事在视觉上有落点\n'
    '\t\t\tFx.spawn(Fx.find_container(self), FX_DUST, &"puff", global_position)\n',
    '\t# 【`D-240`】空格 = **角色主动技能**（用户 2026-10-23：翻滚原本是武士技能的前身，\n'
    '\t# 不是人人都有）。位移不再有独立输入：武士的「会心一击」本身就是冲刺斩，\n'
    '\t# 由 `use_active_skill()` → `_use_strike()` 进；`DashAbility` 只是它的运动内核。\n'
    '\tif Input.is_action_just_pressed("dash"):\n'
    '\t\tuse_active_skill()\n',
)])

# 眩晕期技能不启动（g13 的「输入失效」需要一个真实拒绝）
sub1('scripts/actors/player.gd', [(
    'func use_active_skill() -> bool:\n\tif character != null and character.active_skill == "focus":\n',
    'func use_active_skill() -> bool:\n'
    '\t# 【`D-240`】眩晕期不接受技能输入（与移动 / 副武器同一口径；g13 钉着这条）\n'
    '\tif is_stunned() or state == State.DEAD:\n'
    '\t\treturn false\n'
    '\tif character != null and character.active_skill == "focus":\n',
)])

# ---------------------------------------------------------------- 3. HUD：底条改读技能冷却
sub1('scripts/ui/hud.gd', [(
    '\t_dash_ratio = _player.dash.cooldown_ratio()\n',
    '\t# 【`D-240`】空格现在是角色技能 ⇒ 左下那根条画的是**技能冷却**，不再是"翻滚冷却"。\n'
    '\t# `active_skill_ratio()` 内部按角色分派（聚精会神 / 会心一击 / 闪电），这里不重复判。\n'
    '\t_dash_ratio = 1.0 - _player.active_skill_ratio()\n',
)])

# ---------------------------------------------------------------- 4. 大厅：法师站篝火 + 面板改造
sub1('scripts/ui/lobby.gd', [
    (
        'const SPOT_MAGE := Vector2(152.0, 108.0)   # 【`D-235`】三名角色都在靶场\n',
        'const SPOT_MAGE := Vector2(272.0, 168.0)   # 【`D-240`】法师站**篝火营地**（用户 2026-10-23）\n',
    ),
    (
        '\t_add_line(col, "初始武器：" + _starter_weapon_name(id), false)\n'
        '\tfor line in data.trait_lines():\n'
        '\t\t_add_line(col, "特性：" + line, false)\n'
        '\t_add_line(col, "技能：" + _skill_text(data), false)\n',
        '\t# 【`D-240`】初始武器只**展示**不给选（用户：「不应该是能选择初始武器而是显示初始武器是什么」）\n'
        '\t_add_line(col, "初始武器：" + _starter_weapon_name(id), false)\n'
        '\tfor line in data.trait_lines():\n'
        '\t\t_add_line(col, "特性：" + line, false)\n'
        '\t_add_line(col, "技能：" + (_skill_text(data) if s.skill_detail else _skill_text_short(data)), false)\n',
    ),
    (
        '\t_detail_button("皮肤", Rect2(nx, btn_y, bw, 24.0), func() -> void: _cycle_skin(id))\n'
        '\t_detail_button("初始武器", Rect2(nx + bw + 8.0, btn_y, 100.0, 24.0),\n'
        '\t\tfunc() -> void: _cycle_starter(id))\n'
        '\t_detail_button("选择并出发", Rect2(nx + bw + 116.0, btn_y, 116.0, 24.0),\n'
        '\t\tfunc() -> void: _choose_and_start(id))\n'
        '\t_detail_button("关闭", Rect2(nx, btn_y + 32.0, bw, 22.0),\n'
        '\t\tfunc() -> void: _close_detail())\n',
        '\t_detail_button("皮肤", Rect2(nx, btn_y, bw, 24.0), func() -> void: _cycle_skin(id))\n'
        '\t# 【`D-240`】技能描述档开关：简略 ⇄ 详细（写存档，重开界面保持）\n'
        '\t_detail_button("技能描述：" + ("详细" if s.skill_detail else "简略"),\n'
        '\t\tRect2(nx + bw + 8.0, btn_y, 96.0, 24.0), func() -> void: _toggle_skill_detail())\n'
        '\t_detail_button("选择并出发", Rect2(nx + bw + 112.0, btn_y, 96.0, 24.0),\n'
        '\t\tfunc() -> void: _choose_and_start(id))\n'
        '\t_detail_button("关闭", Rect2(nx, btn_y + 32.0, bw, 22.0),\n'
        '\t\tfunc() -> void: _close_detail())\n',
    ),
])

# 循环初始武器的函数已无调用方 ⇒ 删掉，避免下次再被误用
p, s, crlf = rd('scripts/ui/lobby.gd')
i = s.find('func _cycle_starter(id: String) -> void:')
assert i >= 0, 'cycle_starter not found'
j = s.find('\nfunc ', i + 10)
assert j > i
s = s[:i] + s[j + 1:]
# 新函数：技能描述开关 + 简略文案
anchor = 'func _starter_weapon_name(id: String) -> String:'
assert s.count(anchor) == 1
add = '''## 【`D-240`】技能描述档：简略 ⇄ 详细，写存档（用户口径：默认看大致，想看细节自己开）。
func _toggle_skill_detail() -> void:
	var s := App.save_data()
	s.skill_detail = not s.skill_detail
	App.persist_save()
	rebuild()

## 【`D-240`】简略版技能文案：一句话说清"这技能干什么"，数值只留最关键的。
## ⚠ 数值仍然只从 `PlayerController` / `LightningSkill` 取（⛔ 不在这里抄第二份）。
func _skill_text_short(data: CharacterData) -> String:
	if data == null:
		return "—"
	if data.active_skill == "lightning":
		return "闪电：劈最近的敌人（%d 伤害），耗 %d 法力；击杀回一半法力" % [
			int(LightningSkill.DAMAGE), int(PlayerController.LIGHTNING_MANA_COST)]
	if data.active_skill == "focus":
		return "聚精会神：%.0f 秒内远程更准更快 / 近战更暴击" % PlayerController.FOCUS_DURATION
	if data.active_skill == "strike":
		return "会心一击：朝鼠标冲刺斩，冲刺中大幅减伤；受击返还冷却"
	return "—"

'''
s = s.replace(anchor, add + anchor, 1)
wr(p, s, crlf)
print('patched scripts/ui/lobby.gd short/detail + removed _cycle_starter')
