import io, os
ROOT = r'D:\Project\Game'

def rd(p):
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    return s.replace('\r\n', '\n'), c

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def app(rel, text):
    p = os.path.join(ROOT, rel)
    s, c = rd(p)
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    wr(p, s, c)
    print('appended', rel)

D = '''## D-269 · 2026-10-24 · 拿不了的武器 = 折算金币（不再是「捡不起来 / 整箱拒绝」）

**用户要求（2026-10-24）**：实装「无法力条角色掉落法杖时自动转化为金币」（对应 `Design/02-012`、`Design/28 §G7` 的「不可用武器折算金币」）。

**改前的两个毛刺**
1. 地面掉落：`_random_weapon_id()` 只按「近战/远程」过滤，**不看角色能不能拿**。第 1 关池里就有「哥布林祭祀法杖」（法术武器），游侠/武士捡到时 `pick_up()` 拒绝 ⇒ 那把武器**永远躺在地上**（`Design/01:121` 的老口径是"用不了就留在原地"）。
2. 奖励箱：`try_open_chest()` 遇到拿不了的武器直接 `reason = "character"` **整箱拒绝** ⇒ 玩家点开箱子一无所获（连 2 件装备都拿不到），比给错东西更糟。

**判据（关键）**：`CharacterData.can_use()` 太松 —— 游侠 `allowed_weapon_types` 为空 ⇒ 它对**任何**武器都返回 true（含法术法杖）。真正的门是「法术武器 + 没有法力条」。所以新增单一判据：

| 落点 | 内容 |
|---|---|
| `scripts/data/character_data.gd::cannot_wield(weapon)` | `null` ⇒ true；`is_magic and not can_use_magic()` ⇒ true；否则 `not can_use(weapon)`。⛔ 别在调用点重写 `is_magic and not has_mana` |
| `scripts/data/economy.gd::weapon_salvage_gold(quality, stage)` | `scale(10 + 6 × 品质, stage)` ⇒ 第 1 关 普通 10 / 精良 16 / 高端 22 / 史诗 28 / 传说 34 / 神话 40，再乘关卡系数 |
| `scripts/level/game.gd::_weapon_salvage_gold(w)` | 取「当前品质 + 当前关卡」的唯一算式，⛔ 别在调用点重算 |
| `scripts/level/game.gd::_spawn_salvage_gold(w, at)` | 折成 `ItemPickup.LootKind.GOLD` 掉在地上（与普通金币同一套拾取/半径）；顺手一条 1.6s 提示 |
| `scripts/level/game.gd::_spawn_loot()` 武器分支 | `cannot_wield(drop_w)` ⇒ 掉金币 + `continue`，**不生成捡不起来的武器** |
| `scripts/level/game.gd::try_open_chest()` | 改为「折算」：`converted` 标记 + `run_gold += salvage_gold`，**武器槽不动、2 件装备照发**；返回值新增 `"converted"` / `"gold"`；折算的那把**不计入 `acquired` 统计**（`D-266`） |
| `tests/groups/g10_wiring_loot.gd::_test_weapon_salvage()` | 判据 / 金额 / 夹取 / 折算物真的落地 / 四行源码钉子，共 8 项 |

**数值口径（设计只给机制没给数字 ⇒ 自定，见 `Q62`）**：10 + 6 × 品质，且**故意低于同品质商店价**（商店 8/16/32…，折算低一档）——否则"刷掉落再折算"会比卖店更赚。

**刻意不做**：不改 `pick_up()` 的拒绝行为（玩家自己去捡一把用不了的武器时仍然提示并留在原地，那是"选择"而不是"系统塞给他的"）；不给折算加音效/特效；不做「一键拆解」入口。

**验收**：`g10_wiring_loot` 637 → **645 / 0**；权威全量 `lead143`（`-FixedFps 60`）= **2783 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**
1. `can_use()` 对「`allowed_weapon_types` 为空」的角色**恒真**，用它判「拿不了」会把法术武器漏过去（游侠拿法杖这一条以前只在 `pick_up()` 时被拦）。
2. `g10` 的「武器不会自动拾取」用例原来丢的是 `kind = "ranged"`：第 1 关池里包含哥布林祭祀法杖，游侠拿到会被折算成金币 ⇒ 地上没有武器、用例偶发假红。改成钉 `kind = "melee"`（近战池里没有法术武器），并留注释说明原因。
'''

ST = '''## §117 · 2026-10-24 · 拿不了的武器折算金币（D-269）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 真判据是 `cannot_wield()`（`can_use()` 对 `allowed_weapon_types` 为空的角色恒真，会漏掉法术武器） | `scripts/data/character_data.gd::cannot_wield()` |
| 2 | 折算金额 = `scale(10 + 6 × 品质, stage)`；越界品质夹取到 0..`QUALITY_CAP` | `scripts/data/economy.gd::weapon_salvage_gold()` |
| 3 | 地面掉落遇到拿不了的武器 ⇒ 掉**金币**、不生成武器拾取物（不留"永远捡不起来"的东西） | `scripts/level/game.gd::_spawn_loot()` / `_spawn_salvage_gold()` |
| 4 | 奖励箱遇到拿不了的武器 ⇒ 折算金币，箱子照开、2 件装备照发；返回值多 `converted` / `gold` | `scripts/level/game.gd::try_open_chest()` |
| 5 | 折算掉的武器不计入「获取次数」（`D-266` 的 `weapon_stats.acquired`） | `scripts/level/game.gd::try_open_chest()` |
| 6 | 测试 `g10_wiring_loot` 645/0；权威全量 `lead143`（`-FixedFps 60`）= 2783 / 0 / PASS / EXIT=0 | `_lead143_full.log` |
'''

IF = '''## §59 · 2026-10-24 · 不可用武器折算契约（D-269）

| 项 | 契约 |
|---|---|
| 判据 | `CharacterData.cannot_wield(weapon) -> bool` 是唯一判据：`null` ⇒ true；`is_magic and not can_use_magic()` ⇒ true；否则 `not can_use(weapon)`。⛔ 任何地方都不许再写 `is_magic and not has_mana` |
| 金额 | 只从 `Economy.weapon_salvage_gold(quality, stage)` 取（`10 + 6 × 品质` × 关卡系数）；关卡内取用走 `GameController._weapon_salvage_gold(w)`。⛔ 别在调用点算第二份 |
| 落地形态 | 折算结果一律是**金币拾取物**（`ItemPickup.LootKind.GOLD`），走 `_spawn_salvage_gold()`，与普通金币共用拾取半径 |
| 地面掉落 | 拿不了 ⇒ 折算 + `continue`，⛔ 不要生成 `WeaponPickup`（否则会留下永远捡不起来的武器） |
| 奖励箱 | 拿不了 ⇒ `converted = true`：金币进本局 `run_gold`、武器槽不动、装备照发；返回值新增 `"converted"` / `"gold"`，⛔ 不要退回 `reason = "character"` 整箱拒绝 |
| 统计 | 折算掉的武器**不** `bump_weapon_stat(..., "acquired")`（没进包的东西不算获取） |
| 保持不动 | `pick_up()` 的拒绝行为不变（玩家主动去捡用不了的武器仍提示 + 留在原地），那属于玩家选择 |
| 测试 | `g10_wiring_loot::_test_weapon_salvage()`；丢武器做地面断言时 ⛔ 不要用 `kind = "ranged"`（第 1 关池含祭祀法杖，会被折算） |
'''

Q = '| Q62 | **折算金币的数值是我定的**（`D-269`）：10 + 6 × 武器品质，再乘关卡系数（第 1 关 10/16/22/28/34/40），且**故意低于同品质商店价**。设计只写了「不可用武器折算金币」没给数字。要调就改 `Economy.WEAPON_SALVAGE_GOLD_BASE/STEP`。 |'

app(r'.team\DECISIONS.md', D)
app(r'.team\STATE.md', ST)
app(r'.team\INTERFACE.md', IF)

p = os.path.join(ROOT, r'.team\NIGHT_QUESTIONS.md')
s, c = rd(p)
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q62' not in s
s = s.replace(anchor, Q + '\n' + anchor, 1)
wr(p, s, c)
print('Q62 added')
print('docs written')
