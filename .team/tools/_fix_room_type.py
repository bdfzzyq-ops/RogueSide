import io, os
p = r'D:\Project\Game\scripts\data\room_type.gd'
s = io.open(p, encoding='utf-8', newline='').read()
c = '\r\n' in s
s = s.replace('\r\n', '\n')
i = s.index('## 是不是"要打的房间"。')
tail = '''## 是不是"要打的房间"。
## ⚠ BOSS 房**不算** `is_combat`：它的刷怪与开门路径与普通战斗房不同
##（`_spawn_boss()` / `_on_boss_died()`），混在一起判会把 Boss 区也当成普通房。
static func is_combat(kind: int) -> bool:
	## 【`D-280`】精英房也是"要打的房间"：刷怪、清空才开门，只是那只怪带精英词条
	return kind == Kind.COMBAT or kind == Kind.ELITE

## 【`D-283`】Boss 房判定：房图关卡可能有多个 Boss 节点 ⇒ 一律按**房型**判，⛔ 别再比房号。
static func is_boss(kind: int) -> bool:
	return kind == Kind.BOSS

## 是不是"非战斗的友好房间"（进房即开门、一只怪不刷）：休息层 / 小游戏 / 事件。
## ⚠ BOSS 房**不**算：它没有门，且不参与"清空开门"。
static func is_safe(kind: int) -> bool:
	## 【`D-280`】宝箱房也是友好房间：进房即开门、一只怪不刷（只是多一个宝箱）
	return kind == Kind.REST or kind == Kind.MINIGAME or kind == Kind.EVENT or kind == Kind.TREASURE
'''
s = s[:i] + tail
if c:
    s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('room_type fixed')
