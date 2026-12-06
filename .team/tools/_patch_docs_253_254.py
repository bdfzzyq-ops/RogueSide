import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return s.replace('\r\n', '\n'), crlf

def wr(rel, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(os.path.join(ROOT, rel), 'w', encoding='utf-8', newline='').write(s)

def app(rel, text):
    s, crlf = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text.rstrip('\n') + '\n'
    wr(rel, s, crlf)
    print('appended', rel)

D253 = '''## D-253 · 2026-10-24 · 装备「基础属性」= 防御值（百分比减伤）
用户 2026-10-24：「现在装备没有基础属性只有套装效果，加入基础属性即防御值」。

**改前**：`EquipmentData.STAT_POOLS` 每个部位的**第 1 项**确实当基础属性用（`_roll` 里 `base_stats = {head[0]: head[1]}`），但那第 1 项是 生命上限 / 移速 / 近战伤害 —— 玩家看不出"这件装备有基础属性"，只觉得数值莫名其妙。

**改后**：13 个部位池的第 1 项统一成 `defense`（百分比减伤），第 2~3 项只作词条候选。

| # | 落点 | 做法 |
|---|---|---|
| 1 | `scripts/data/equipment_data.gd::STAT_POOLS` | 13 个部位的第 1 项 → `["defense", X]`：胸甲 2.0、头盔 1.5、胯 1.5、面具 1.0、腿 1.0×2、脚 1.0×2、手臂 0.75×2、手 0.75×2、眼镜 0.5（整套普通品质 ≈ 13.5%） |
| 2 | `scripts/data/equipment_data.gd` | 新增 `STAT_LABELS`（16 个 id 的中文名）、`PCT_STATS`（按百分比显示的 id 集合）、`static func stat_text(id, value)`；`stat_summary()` 改用它 ⇒ 面板显示「防御 +1.5%」而不是 `defense +1.5` |
| 3 | `scripts/actors/player.gd` | `_apply_damage_reduction_percent()` 的入参加 `stat_of("defense")`（3 处调用点：`stats.get` 版 + 两个 `stat_of` 版）⇒ 防御值与套装/锻造套的 `damage_reduction_percent` **相加**后走同一条减伤链（`DamageKind.apply_reduction()` 的小数池） |
| 4 | `scripts/ui/inventory_screen.gd` | `STAT_TEXT` 加 `"defense": "防御 +%.1f%%"`（套装档位那栏也能显示） |
| 5 | `tests/groups/g10_wiring_loot.gd` | 新 `_test_defense_base_stats()`：每个部位 `base_stats` 恰 1 条且是 `defense`；13 件穿上后 `hurtbox.damage_reduction_percent ≈ 总防御/100`（10~20% 区间，⛔ 别把 2 点伤害直接吃光）；`stat_text`/`stat_summary` 出现「防御」 |

**为什么用百分比而不是固定点数**：整局伤害基数只有 2~3 点，固定减伤 1 点就等于砍掉一半；小数池（`POOL_QUANTUM`）本来就是为百分比通道设计的，复用它不用开第二条伤害路径。

**连带修复**：`D-253` 让"部位池第 1 项 = defense"之后，所有假设第 1 项是 `max_speed` / `max_health` / `melee_damage_mult` 的**测试夹具**必须自己钉基础属性（`item.base_stats = {...}`），⛔ 不要为了迁就旧测试把池子顺序改回去。本轮改了 `tests/groups/g10_wiring_loot.gd`（胯/头/手 三处 + 眼镜注释）、`tests/groups/g08_enemy_types.gd`（头盔 `max_health +2` 增量语义那条）。

**踩坑**：① `Loadout.equip()` 只接收 `EquipmentData`（不是 `(slot, item)`），清空槽用 `unequip(slot_id)`——写错会直接 parse error；② `_apply_damage_reduction_percent()` 必须在 `_apply_loadout_stats()` 的 `max_health` 提前 `return` **之前**调用（task-74 老坑）。

**验收**：`g10` 624/0、`g08` 71/0；权威全量 `lead124`（`-FixedFps 60`）= 2705 / 0 / PASS / EXIT=0。'''

D254 = '''## D-254 · 2026-10-24 · 弓：握把点 + 基准朝向 + 可以在后摇里起蓄力
用户 2026-10-24 两条反馈：「拿弓的姿势有问题，现在拿的不是弓臂而是弓的角」「弓的开始蓄力指令应当可以在射击后摇时输入，不然会很卡手」。

**① 握把点**：原来所有手持武器共用一个挂点 `HELD_ANCHOR = (-8,-4)`（= 画布点 (8,4) 落在手心）。刀/枪的柄正好在那一带，但弓是整张 40×20 的弧，`(8,4)` 是**弓的角**。⇒ 新增按 id 的覆盖表：

| 项 | 内容 |
|---|---|
| `PlayerController.HELD_ANCHOR_OVERRIDES` | `{&"bow": (22,9), &"goblin_bow": (22,9)}`（弓弧中点 = 握把） |
| `static func held_anchor_for(id)` | 返回 `-覆盖值`（默认仍是 `(-8,-4)`，⛔ 别把默认值挪走：刀/枪/矛全是按它对齐的） |
| `PlayerController.HELD_ROTATION_OVERRIDES` | `{&"bow": -PI/2, &"goblin_bow": -PI/2}` —— 弓贴图是横着画的，转 −90° 让**弦朝准星**、弧背朝外 |
| 调用点 | `_refresh_weapon_visuals()` 与 `_update_held_weapon_motion()` 都改成 `held_anchor_for(wid)` / `held_rotation_for(wid)`（挥砍的 `rot` 仍然叠在基准朝向上） |

**② 后摇里起蓄力**：`_tick_charge()` 的进入闸门原来是 `fire_just and _cooldown <= 0.0 and can_fire_ammo()`；把 `_cooldown` 那道去掉（只留 `can_fire_ammo()`）。理由：释放箭时 `_cooldown = fire_interval - charge_time`（普通弓 0.05s、哥布林弓 0.25s），而蓄力本身要 0.55~0.65s —— 冷却早就走完了，落在冷却里的**唯一**效果就是"这一下被吞掉"，手感发卡。节奏不变：立刻起蓄力时 0.25 + 0.55 = 0.80 = `fire_interval`，**逐帧与改前一致**，不多给 DPS。

**测试**：`g06` 加 3 条（默认挂点不变 / 弓挂点是握把且转 −90° / 装上弓后 `held_weapon.offset`+`rotation` 真是弓那一套）；`g01` 加 2 条（前提：刚放完箭冷却还剩 >0.05s；冷却里按扳机 `is_charging()` 为真）。新增只读访问器 `WeaponHolder.cooldown_left()`（测试与 HUD 用）。

**踩坑**：① g01 那条用例原写成"放完箭先等 34 帧再看冷却"，34 帧早就把 0.25s 走完了 ⇒ 前提断言必然 0.00（要**放完立刻查**）；② `g01` 文件是 CRLF，补丁脚本归一化写错会 `count==0`。

**验收**：`g01` 70/0、`g06` 404/0、`g08` 71/0；权威全量 `lead124`（`-FixedFps 60`）= 2705 / 0 / PASS / EXIT=0。'''

ST = '''## §104 · 2026-10-24 · 装备基础属性「防御」+ 弓的手感修（D-253 / D-254）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 13 个部位的第 1 项基础属性统一是 `defense`（百分比减伤）；整套普通品质 ≈ 13.5% | `scripts/data/equipment_data.gd::STAT_POOLS` |
| 2 | 防御与套装/锻造套的 `damage_reduction_percent` **相加**后进同一条减伤链（`DamageKind.apply_reduction()` 小数池） | `scripts/actors/player.gd::_apply_damage_reduction_percent()` |
| 3 | 面板/详情行显示中文「防御 +N%」，不再是裸 id | `EquipmentData.stat_text()` / `stat_summary()`；`scripts/ui/inventory_screen.gd::STAT_TEXT` |
| 4 | 弓的挂点是握把 `(22,9)`（`held_anchor_for`）、基准朝向 −90°（`held_rotation_for`）；刀/枪/矛仍用默认 `(-8,-4)` / 0° | `scripts/actors/player.gd::HELD_ANCHOR_OVERRIDES` / `HELD_ROTATION_OVERRIDES` |
| 5 | 弓可以在射击后摇里开始蓄力（进入闸门只留 `can_fire_ammo()`）；节奏与改前逐位一致 | `scripts/components/weapon_holder.gd::_tick_charge()` |
| 6 | 测试 `g01` 70/0、`g06` 404/0、`g08` 71/0、`g10` 624/0；权威全量 `lead124`（`-FixedFps 60`）= 2705 / 0 / PASS / EXIT=0 | `_lead124_full.log` |'''

IF = '''## §45 · 2026-10-24 · 装备基础属性 / 弓持握契约（D-253 / D-254）

| 项 | 契约 |
|---|---|
| `EquipmentData.STAT_POOLS` | 每个部位的第 1 项**必须**是 `defense`（基础属性）；第 2~3 项只作词条候选。⛔ 不要把别的属性放回第 1 项（面板上玩家就看不到基础属性了） |
| `defense` 语义 | 1 点 = 1% 减伤，与 `damage_reduction_percent` **相加**后进同一条链。⛔ 不要另开乘法通道（会绕过 `DamageKind.apply_reduction()` 的小数池） |
| 显示 | 只能经 `EquipmentData.stat_text(id, value)` / `stat_summary()`；测试夹具要某条具体属性时**自己钉** `item.base_stats = {...}` |
| `PlayerController.held_anchor_for(id)` / `held_rotation_for(id)` | 手持武器的挂点/基准朝向**唯一出处**；新增需要特殊握法的武器只加表项，⛔ 不要在各调用点写 `if id == "bow"` |
| 默认挂点 | `HELD_ANCHOR = (-8,-4)`、默认朝向 0 —— 刀/枪/矛/法杖都按它对齐，⛔ 不要改 |
| 蓄力进入闸门 | `_tick_charge()` 里只判 `can_fire_ammo()`（**不**判 `_cooldown`）：冷却里按扳机必须能开始蓄力；释放时的 `_cooldown = fire_interval - charge_time` 是节奏唯一出处 |
| `WeaponHolder.cooldown_left()` | 只读，射速闸门剩余秒数（测试/HUD 用） |'''

Q = '''| Q50 | **`D-253` 防御值的三条自定口径**：①每个部位的基础值（胸甲 2.0 / 头盔 1.5 / 胯 1.5 / 面具 1.0 / 腿脚 1.0 / 手臂手 0.75 / 眼镜 0.5，整套 ≈13.5%）②防御与套装减伤**相加**（不是各自成倍）③显示成「防御 +1.5%」而不是固定点数。觉得哪条不对说一声，改一张表即可。 |'''

app('.team/DECISIONS.md', D253)
app('.team/DECISIONS.md', D254)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

s, crlf = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q50' not in s
s = s.replace(anchor, Q + '\n' + anchor, 1)
wr('.team/NIGHT_QUESTIONS.md', s, crlf)
print('Q50 added')
print('docs written')
