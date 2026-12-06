import io, os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return p, s.replace('\r\n', '\n'), c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub(rel, pairs):
    p, s, c = rd(rel)
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, n, old[:80])
        s = s.replace(old, new, 1)
    wr(p, s, c)
    print('patched', rel)


# ---- 1. 新数据脚本：金币 / 材料图标（按大关换） ----
loot_icons = '''class_name LootIcons
extends RefCounted

## 【`D-311`】金币 / 材料 的专属图标（用户 2026-10-24：「为金币、材料单独制作新的素材，
##   第一关材料为废弃物资，像是卷皱的铁片一样」）。
##
## 口径：
##   - 图标是**资源**，`ItemPickup` 只负责画；⛔ 不要在 `_draw()` 里 if 关号硬编码文件名。
##   - 材料按大关换图：第 1 关 = 废弃物资（卷皱铁片）；没有登记的大关 ⇒ 返回 null，
##     调用方退回「色块 + 首字」老口径（⛔ 不要拿第 1 关的图顶替，那会让后续关卡看起来一样）。
const GOLD: Texture2D = preload("res://assets/sprites/loot_gold.png")
const MAT_SCRAP: Texture2D = preload("res://assets/sprites/loot_mat_scrap.png")

## 大关号 → 材料图标（只登记做过的；缺省 = null ⇒ 老口径）
const MAT_BY_STAGE: Dictionary = {
	1: MAT_SCRAP,
}

## 大关号 → 材料名（第 1 关叫「废弃物资」，其余先叫「材料」）
const MAT_NAME_BY_STAGE: Dictionary = {
	1: "废弃物资",
}

static func gold() -> Texture2D:
	return GOLD

static func material(stage: int) -> Texture2D:
	return MAT_BY_STAGE.get(stage, null)

static func material_name(stage: int) -> String:
	return String(MAT_NAME_BY_STAGE.get(stage, "材料"))
'''
p = os.path.join(ROOT, 'scripts/data/loot_icons.gd')
io.open(p, 'w', encoding='utf-8', newline='').write(loot_icons)
print('wrote scripts/data/loot_icons.gd')

# ---- 2. ItemPickup：按 loot_kind / 关号画专属图标 + 材料改名 ----
sub('scripts/components/item_pickup.gd', [
    (
        '''	LootKind.MATERIAL:
			return "材料 ×%d" % amount''',
        '''	LootKind.MATERIAL:
			# 【`D-311`】材料名按大关走（第 1 关 = 废弃物资）
			return "%s ×%d" % [LootIcons.material_name(loot_stage), amount]''',
    ),
    (
        '''	# ④ 物品标记：**有示意图就直接画 20×20 的图**（用户 2026-10-18「为每个装备生成示意图」）；
	#    金币 / 材料 / 没有图的物品仍用「色块 + 首字」的老口径（与背包界面同一个判定：`item.icon`）。
	if item != null and item.icon != null:''',
        '''	# ④ 物品标记：**有示意图就直接画 20×20 的图**（用户 2026-10-18「为每个装备生成示意图」）；
	#    金币 / 材料走 `LootIcons` 的专属图（`D-311`）；没有图的仍用「色块 + 首字」老口径。
	var loot_tex: Texture2D = null
	if loot_kind == LootKind.GOLD:
		loot_tex = LootIcons.gold()
	elif loot_kind == LootKind.MATERIAL:
		loot_tex = LootIcons.material(loot_stage)
	if loot_tex != null:
		draw_texture_rect(loot_tex, Rect2(Vector2(-10.0, -10.0), Vector2(20.0, 20.0)), false)
	elif item != null and item.icon != null:''',
    ),
])

# ---- 3. ItemPickup：loot_stage 字段（默认 1 = 第 1 关） ----
sub('scripts/components/item_pickup.gd', [
    (
        '''var amount: int = 0''',
        '''var amount: int = 0
## 【`D-311`】掉落时所在大关（决定材料图标/名字）；默认 1 = 第 1 关的废弃物资
var loot_stage: int = 1''',
    ),
])

# ---- 4. game.gd：生成掉落时写入当前大关 + 地面提示复用 display_name ----
sub('scripts/level/game.gd', [
    (
        '''	p.setup_loot(kind, amount, _pickup_radius(ItemPickup.DEFAULT_RADIUS))
	entities.add_child(p)''',
        '''	p.setup_loot(kind, amount, _pickup_radius(ItemPickup.DEFAULT_RADIUS))
	# 【`D-311`】材料图标/名字按大关走（第 1 关 = 废弃物资）
	p.loot_stage = current_stage()
	entities.add_child(p)''',
    ),
    (
        '''	if ip.loot_kind == ItemPickup.LootKind.GOLD:
		out.append("金币 ×%d" % ip.amount)
		return out
	if ip.loot_kind == ItemPickup.LootKind.MATERIAL:
		out.append("材料 ×%d" % ip.amount)
		return out''',
        '''	# 【`D-311`】名称只从 `ItemPickup.display_name()` 取（材料名按大关变，⛔ 别在这里再写死一份）
	if ip.loot_kind == ItemPickup.LootKind.GOLD or ip.loot_kind == ItemPickup.LootKind.MATERIAL:
		out.append(ip.display_name())
		return out''',
    ),
])

print('ok')
