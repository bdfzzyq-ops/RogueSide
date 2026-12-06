import io, os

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

def app(rel, text):
    p, s, crlf = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    wr(p, s, crlf)
    print('appended', rel)

D249 = '''## D-249 · 2026-10-23 · 第一大关掉落池 = 四把哥布林武器（普通~精良，无特殊词条）

**用户口径（2026-10-23 原话）**：「第一大关可能掉落的武器有哥布林弓，哥布林短剑，哥布林长矛，哥布林祭祀法杖 / 都是普通到精良品质的 / 没有特殊词条」。

### 落地

| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/data/weapon_library.gd` | 新增 4 把**只走掉落**的武器（不设开局武器）：`goblin_short_sword` 哥布林短剑（近战 3 伤 / 0.05·0.08·0.13 / 60px / 35° / 暴击 10% / 击退 0.70）、`goblin_spear` 哥布林长矛（4 伤 / 0.05·0.09·0.16 / 80px / 25° / 8% / 0.80）、`goblin_bow` 哥布林弓（2 伤、蓄满 6 / 0.80s / 蓄力 0.55 / 散布 2.5°）、`goblin_shaman_staff` 哥布林祭祀法杖（5 伤 / 0.95s / 弹速 340 / 击退 0.80 / `mana_cost = 0`）。数值都**弱于同名常规武器**，因为它们天生带 1~2 档品质（×1.10 / ×1.25） |
| 2 | 同上 | 新常量与两个纯函数：`STAGE1_DROP_IDS`（四把 id）、`DROP_QUALITY_MIN = 1` / `DROP_QUALITY_MAX = 2`、`drop_ids_for_stage(stage)`（第 1 关 ⇒ 四把；其余关 ⇒ `all_ids()`，其它关的池子还没设计）、`roll_drop_quality(rng)`（唯一掷档入口） |
| 3 | `scripts/level/game.gd::_random_weapon_id()` | 候选池从 `WeaponLibrary.all_ids()` 改成 `WeaponLibrary.drop_ids_for_stage(current_stage())` ⇒ 第 1 关地面掉落与奖励箱都只会出这四把。**F12 开发者房间不受影响**（它直接读 `all_ids()`，要摆全量） |
| 4 | `scripts/level/game.gd::_spawn_loot()` / `open_chest()` | 掉落/开箱生成武器时 `quality = WeaponLibrary.roll_drop_quality(rng)`（普通~精良）。商店仍按 `D-246` 的 0 档（见 Q46） |
| 5 | `scripts/actors/player.gd` | `HELD_TEXTURE_CANDIDATES` 补 4 条（`weapon_goblin_short_sword_held.png` / `_spear_` / `_bow_` / `_shaman_staff_`） |
| 6 | `assets/sprites/` | 4 张手持图 + 4 张 16×16 图标 = 现有 剑/矛/弓/法杖 贴图**按调色板重着色**（钢→青铜/骨色，木→哥布林绿），零生成额度 |
| 7 | `_spawn_dev_pickups()` | 【`D-249` 连带修复】固定 104px 间距在 20 把时整排宽 1976 > 房间 1600 ⇒ 两头武器落到界外/墙里、玩家走不到（`g06` A2 实测撞到）。改成按"左右各留 80px"反算间距、上限仍是 104（下限 56） |
| 8 | `tests/groups/g10_wiring_loot.gd` | 新 `_test_stage1_drop_pool()`：池子恰四把且逐个 `create()` 非空、`DROP_QUALITY_MIN/MAX = 1/2`、60 次掷档都落在 1~2 且两档都出现、祭祀法杖 `mana_cost == 0`（"无特殊词条"）、源码钉子两处、40 次 `_random_weapon_id(true)` 只出短剑/长矛 |

### 自定口径 ⇒ Q46

1. **其它大关的掉落池**：仍未设计 ⇒ `drop_ids_for_stage()` 第 2 关起退回全量 20 把（含奥术发射器/木制法杖这些"角色专属"武器）。
2. **品质只影响伤害**（`D-246` 的四档表），"无特殊词条"= 不附加任何词缀，不是"没有词条系统"。
3. **商店与开发者房间仍是 0 档（粗糙）**；只有地面掉落与奖励箱掷 1~2。

### 验收

- `g06_anim_terrain` 401/0（含 §1.9⑫ 20 把 / 远程 12 把的钉子）、`g10_wiring_loot` 607/0、`g07` 82/0、`g08` 71/0。
- 权威全量 **`lead118`（`-FixedFps 60`）= 2679 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

### 踩坑

1. 新武器要**同时**加 `all_ids()`、`create()` 分支、`HELD_TEXTURE_CANDIDATES` 三处；这次换了 id 名（`goblin_sword` → `goblin_short_sword`）后还要**改文件名**，因为图标路径是 `icon_weapon_<id>.png` 拼出来的。
2. `_readable_melee_window()` 定的两把近战前摇 0.05 会被抬到 0.10 并从 `recovery` 扣回（`Design/21 §1.3`）—— 数值照写真实意图，别照抄抬过之后的值。
3. 排布类"固定间距"在数量增长时会静默越界：`_spawn_dev_pickups()` 的 104px 就是 16→20 才暴露 ⇒ 凡是按 `all_ids()` 长度排的都要反算或换行。
'''

STATE100 = '''## §100 · 2026-10-23 · 第一大关掉落池（D-249）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 第 1 关地面掉落 / 奖励箱只出四把哥布林武器：`goblin_short_sword` / `goblin_spear` / `goblin_bow` / `goblin_shaman_staff` | `scripts/data/weapon_library.gd` 的 `STAGE1_DROP_IDS` |
| 2 | 掉落品质 = 普通(1)~精良(2)，唯一掷档入口 `WeaponLibrary.roll_drop_quality(rng)`；`_random_weapon_id()` 用 `drop_ids_for_stage(current_stage())` | `DROP_QUALITY_MIN/MAX`、`scripts/level/game.gd::_random_weapon_id()` |
| 3 | 武器总数 16 → 20；远程 10 → 12（弓 + 祭祀法杖都走 `RANGED_WINDUP 0.10`）；近战 5 → 7 | `tests/groups/g06_anim_terrain.gd` §1.9⑫ |
| 4 | 祭祀法杖 `mana_cost = 0`（不耗蓝）：`D-248` 的耗蓝只属于木制法杖 | `weapon_library.gd::_goblin_shaman_staff()` |
| 5 | F12 开发者房间仍摆全量 20 把；排间距改为按房间宽反算（上限 104、下限 56），否则整排 1976 > 1600 会越界 | `scripts/level/game.gd::_spawn_dev_pickups()` |
| 6 | 商店 / 开发者房间的武器仍是 0 档（粗糙）—— 只有掉落与奖励箱掷档 | Q46 |
| 7 | 测试：`g06` 401/0、`g10` 607/0、`g07` 82/0、`g08` 71/0；权威全量 `lead118`（`-FixedFps 60`）= 2679 / 0 / PASS / EXIT=0 | `_lead118_full.log` |
'''

IFACE41 = '''## §41 · 2026-10-23 · 掉落池与掉落品质契约（D-249）

| 项 | 契约 |
|---|---|
| `WeaponLibrary.STAGE1_DROP_IDS` | 第 1 关的四个武器 id，顺序即展示顺序 |
| `WeaponLibrary.drop_ids_for_stage(stage)` | `stage <= 1` ⇒ `STAGE1_DROP_IDS` 的副本；其它关 ⇒ `all_ids()`（未设计，⛔ 不要在这里写 `if stage == 2`） |
| `WeaponLibrary.DROP_QUALITY_MIN/MAX` | 1 / 2；⛔ 不要在图鉴/UI 里再抄一份区间 |
| `WeaponLibrary.roll_drop_quality(rng)` | 掉落品质的**唯一**入口；`rng == null` 时返回 `DROP_QUALITY_MIN` |
| 掉落地（`_spawn_loot()` 武器分支、`open_chest()`） | 生成武器后必须写 `quality = roll_drop_quality(rng)`；商店与 F12 房间**不掷档**（Q46） |
| 池子消费点 | `GameController._random_weapon_id()` 读 `drop_ids_for_stage(current_stage())`；⛔ F12 开发者房间继续读 `all_ids()`（要摆全量） |
| 新增一把掉落武器 | 三件套：`all_ids()` + `create()` 分支 + `HELD_TEXTURE_CANDIDATES`；图标路径由 `icon_weapon_<id>.png` 拼出 ⇒ 文件名必须与 id 一致 |
'''

Q46 = '| Q46 | **第一大关掉落池的三条自定口径**（`D-249`）：①第 2 关起的掉落池还没设计 ⇒ 暂时退回全量 20 把（含角色专属的奥术发射器/木制法杖）；②"无特殊词条"= 不加词缀，品质仍按 `D-246` 只放大伤害；③商店与 F12 房间仍是粗糙档，只有掉落/奖励箱掷 普通~精良。要改哪条说一声。 |'

app('.team/DECISIONS.md', D249)
app('.team/STATE.md', STATE100)
app('.team/INTERFACE.md', IFACE41)

p, s, crlf = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q46' not in s
s = s.replace(anchor, Q46 + '\n\n' + anchor)
wr(p, s, crlf)
print('Q46 added')
print('docs written')
