# -*- coding: utf-8 -*-
"""D-228 完美通关：接线（常量 / 状态位 / 受伤置位 / 发奖 / Boss 房判定）。"""
import io, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, 'scripts', 'level', 'game.gd')

s = io.open(P, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
if crlf:
    s = s.replace('\r\n', '\n')


def sub1(old, new):
    global s
    assert s.count(old) == 1, (old[:60], s.count(old))
    s = s.replace(old, new)


# 1. 常量插在 BARREL_MAX_PER_ROOM 附近（先找一处稳定独有锚点）
sub1(
    'const BARREL_MAX_PER_ROOM: int = 2',
    '''const BARREL_MAX_PER_ROOM: int = 2
## 【`D-228` / `Design/02` C15·E6·E10】完美通关 = **本房间血量从未下降过**（逐房间独立判定）。
## 奖励是**额外一笔局内经验**：数值设计没给 ⇒ 自定（战斗房 3 ≈ 3 只杂兵、Boss 房 8 ≈ 一次升级的零头），
## 记 `Q32` 待拍板。⚠ 只算战斗 / 精英 / Boss 三类房（E54 收窄）。
const PERFECT_ROOM_EXP: int = 3
const PERFECT_BOSS_EXP: int = 8''')

# 3. 状态位声明：贴着 _elite_spawned
sub1(
    'var _elite_spawned: bool = false',
    '''var _elite_spawned: bool = false
## 【`D-228`】本房间是否**掉过血**（完美通关的置位标记）。
## ⚠ 只置位、不清除 —— 一个房间内掉过哪怕 1 点血就永久不完美（`Design/02` E10 明确"回血不救回"）。
var _room_hp_drop: bool = false''')

# 5. 每个房间构建时清零
sub1(
    '\t_elite_spawned = false',
    '''\t_elite_spawned = false
	# 【`D-228`】每个房间重新开始记"有没有掉过血"。
	_room_hp_drop = false''')

# 6. _ready 里订阅受伤信号（跟着 player.died 那条走）
sub1(
    '\tplayer.died.connect(_on_player_died)',
    '''\tplayer.died.connect(_on_player_died)
	# 【`D-228`】完美通关只看"血量有没有下降过" ⇒ 订阅 `Health.damaged`（只在**真扣血**时发）。
	player.health.damaged.connect(_on_player_damaged)''')

# 7. Boss 房：结算前发完美通关奖励
sub1(
    '''	if current_stage() < Levels.MAX_STAGE:
		_advance_stage()
		return
	_finish_run(true)''',
    '''	# 【`D-228`】Boss 房也是完美通关的统计房间（E54 收窄后剩的第三类）。
	_grant_perfect_clear(true)
	if current_stage() < Levels.MAX_STAGE:
		_advance_stage()
		return
	_finish_run(true)''')

# 8. 新函数：受伤置位 + 发奖（插在 _open_doors 之前）
sub1(
    'func _open_doors(silent: bool = false) -> void:',
    '''## 【`D-228`】玩家真正掉血 ⇒ 本房间永久取消完美通关资格。
## ⚠ 只认 `Health.damaged`（扣血才发）⇒ 护盾抵消 / 无敌帧躲开 / 减伤吃掉**都不置位**，
## 与 `Design/02` E6·E10 的口径一致。
func _on_player_damaged(_amount: int, _source_position: Vector2, _is_crit: bool, _knockback_power: float) -> void:
	_room_hp_drop = true


## 【`D-228`】完美通关发经验。
## @return 是否真的发了（调用方用它决定提示文案）。
## ⚠ 设计要求"必须让玩家看得见"（`Design/02` C15）⇒ 调用方一律配 `hud.show_message`。
func _grant_perfect_clear(is_boss: bool) -> bool:
	if _room_hp_drop:
		return false
	var amount: int = PERFECT_BOSS_EXP if is_boss else PERFECT_ROOM_EXP
	_gain_run_exp(amount, not is_boss)
	return true


func _open_doors(silent: bool = false) -> void:''')

if crlf:
    s = s.replace('\n', '\r\n')
io.open(P, 'w', encoding='utf-8', newline='').write(s)
print('D-228 wired, crlf=%s' % crlf)
