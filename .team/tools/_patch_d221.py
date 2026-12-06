import io, os
ROOT = r'D:\Project\Game'
def rw(rel, pairs):
    fp = os.path.join(ROOT, rel)
    s = io.open(fp, encoding='utf-8', newline='\n').read()
    for old, new in pairs:
        assert s.count(old) == 1, (rel, s.count(old), old[:60])
        s = s.replace(old, new)
    io.open(fp, 'w', encoding='utf-8', newline='\n').write(s)
    print('patched', rel)

# ---- 1. 常量 + 测试缝（放在 ELITE 常量旁边）
rw('scripts/level/game.gd', [
(
"""const ELITE_DAMAGE_MULT: float = 1.3""",
"""const ELITE_DAMAGE_MULT: float = 1.3
## 【`D-221`】用户 2026-10-20：「恶魔房是概率出现而非必定出现」。
## 每个大关进关时掷一次；没掷到就把恶魔房从房间图里**整条边跳过**（房 5 → 房 7），
## 房号/boss 号/编成一律不动 —— 因为跳的是边不是节点，`_build_room_waves()` 的槽位求和不受影响。
## ⚠ 设计只写了"只在精英房之后"，没给概率 ⇒ 0.35 是我拍的（`Q30`）。
const DEMON_ROOM_CHANCE: float = 0.35"""
),
# ---- 2. 开局/续关都走 _layout_for_stage
(
"""	run_stage = 1
	current_level = Levels.for_stage(1)""",
"""	run_stage = 1
	current_level = _layout_for_stage(1)"""
),
(
"""	current_level = Levels.for_stage(run_stage)""",
"""	current_level = _layout_for_stage(run_stage)"""
),
# ---- 3. 新函数：关数据副本 + 恶魔房掷骰 / 跳边
(
"""func _apply_meta_progress() -> void:""",
"""## 【`D-221`】**本关实际房间图** = 关卡数据副本 + 恶魔房掷骰。
## ⚠ 必须 `clone()`：`Levels.for_stage()` 返回的是**缓存的原型**，直接改会把"这一局没恶魔房"
##   带到下一局、也会把 g11 的深比较弄红。
func _layout_for_stage(stage: int) -> LevelDef:
	var lv: LevelDef = Levels.for_stage(stage).clone()
	var chance := DEMON_ROOM_CHANCE if demon_chance_override < 0.0 else demon_chance_override
	if rng.randf() < chance:
		return lv
	_skip_event_room(lv)
	return lv

## 把"指向事件房（恶魔祭坛）"的那条边改成**跳过它**，直接连到事件房的后继。
## 事件房本身仍留在数组里（房号不动 ⇒ boss 号 / 编成 / 房图列都不变），只是没人能走到。
func _skip_event_room(lv: LevelDef) -> void:
	var ev := -1
	for i in lv.room_types.size():
		if lv.room_types[i] == RoomType.Kind.EVENT:
			ev = i
			break
	if ev < 0:
		return
	var after := lv.next_room_options(ev)
	for i in lv.room_links.size():
		var link: Variant = lv.room_links[i]
		if link is int:
			if int(link) == ev:
				lv.room_links[i] = after[0] if not after.is_empty() else -1
		elif link is Array:
			var arr: Array = link
			if not arr.has(ev):
				continue
			var out: Array = []
			for t: Variant in arr:
				if int(t) == ev:
					out.append_array(after)
				else:
					out.append(int(t))
			lv.room_links[i] = out

func _apply_meta_progress() -> void:"""
),
# ---- 4. 测试缝变量（放在 upgrade_force_in_tests 旁）
(
"""var upgrade_force_in_tests: bool = false""",
"""var upgrade_force_in_tests: bool = false
## 【`D-221`】恶魔房概率的测试缝：`< 0` = 按常量掷（默认）；`0.0` = 必定没有；`1.0` = 必定有。
var demon_chance_override: float = -1.0"""
),
])
print('code patched')
