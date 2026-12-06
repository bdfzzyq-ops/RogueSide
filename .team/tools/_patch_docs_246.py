import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def p(rel):
    return os.path.join(ROOT, rel)

def rd(rel):
    s = io.open(p(rel), encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p(rel), s.replace('\r\n', '\n'), crlf

def wr(path, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(path, 'w', encoding='utf-8', newline='').write(s)

def app(rel, text):
    path, s, crlf = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    wr(path, s, crlf)
    print('appended', rel)

D246 = """
## D-246 · 2026-10-23 · 武器品质（粗糙 / 普通 / 精良 / 高端）+ 休息层铁匠「升级」页

用户 2026-10-23 原话：「角色的初始武器目前统一为粗糙品质，可以在第一大关的休息区升级为高端品质」。

**为什么武器要单独一套品质**：装备走 `EquipmentData.rarity`（6 档 普通/精良/高端/史诗/传说/神话，
`D-62` 用户确认过命名，⛔ 不能为了让武器也有"粗糙"去改它）；武器原来根本没有品质字段，
所有枪都是同一个数。⇒ 武器自己一套 **4 档**，只跟武器走：

| 档位 | 索引 | 伤害倍率 |
| --- | --- | --- |
| 粗糙 | 0 | ×1.00 |
| 普通 | 1 | ×1.10 |
| 精良 | 2 | ×1.25 |
| 高端 | 3（`QUALITY_CAP`） | ×1.50 |

**落点**

| # | 位置 | 做法 |
| --- | --- | --- |
| 1 | `scripts/data/weapon_data.gd` | 新 `@export var quality: int = 0`；⚠ 只做**伤害**加成，⛔ 不改显示名、⛔ 不改掉落表 |
| 2 | `scripts/data/weapon_library.gd` | `QUALITY_NAMES` / `QUALITY_DAMAGE_MULT` / `QUALITY_CAP = 3` / `quality_name()` / `quality_mult()`；`create()` 里 `w.quality = 0` ⇒ 新造的武器一律「粗糙」 |
| 3 | `scripts/actors/player.gd::melee_damage_of()` | 伤害式乘 `WeaponLibrary.quality_mult(w.quality)`；⚠ 从**这把武器自己**的实例取，⛔ 不改共享 `WeaponData.damage` |
| 4 | `scripts/components/weapon_holder.gd::_fire_gun()` | 远程两处 spawn 的 `ranged_damage_mult * WeaponLibrary.quality_mult(w.quality)`（`spawn_fan` / `spawn` 都改） |
| 5 | `scripts/data/economy.gd` | `const WEAPON_UPGRADE_GOLD_BASE := 25` + `static func weapon_upgrade_gold(stage)`（走既有 `scale()`，跟关卡系数） |
| 6 | `scripts/level/game.gd` | 新 `try_upgrade_weapon(slot_index) -> Dictionary`（**唯一入口**，与 `try_forge()` 同一条纪律：界面不碰钱）；配套 `weapon_upgrade_cost()` / `weapon_in_slot()`；旧 `try_upgrade()` 保留成**薄转发**，⛔ 不再往里加第二份规则 |
| 7 | `scripts/ui/forge_screen.gd::_build_upgrade_tab()` | 原来的「13 格全置灰 + 升级服务待定」换成 **2 个武器槽按钮 + 消耗行**；数值现读 `host.weapon_upgrade_cost()` / `WeaponLibrary.QUALITY_*`，⛔ 界面不写死第二份 |
| 8 | `tests/groups/g14_rest_forge_chest.gd` | ⑩ 页签断言改写（2 个 `WeaponSlot*` + 「武器品质」文案，删掉旧的 `pending` 断言）；新增 `_test_weapon_quality_upgrade()`（数据层 / 近战与远程吃品质 / 交易四种拒绝 / UI 走 host） |

**口径**（用户只说"休息区升级为高端"，其余是我拍的，见 `Q42`）
- 一次到位：粗糙 ⇒ **高端**（`QUALITY_CAP`），不做逐档升。
- 价格 `25 × 关卡系数`（第 1 关 25 金）。
- 只有**武器**能升；装备品质走锻造重铸，两条线不混。
- 品质是**实例**属性（`WeaponHolder.weapons[]` 存的是同一个 `WeaponData` 引用）⇒ 升级改的是这把枪，不是"这种枪"。

**验收**：`g14_rest_forge_chest` 143 / 0；权威全量 `lead114`（`-FixedFps 60`）= **2654 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**
1. 幂等守卫要盯"被替换掉的文本"：`old` 是 `new` 的前缀时，`if s.count(new) >= 1: continue` 永远不会跳过 ⇒ 同一段被插了 4 遍（`weapon_data.gd` / `weapon_library.gd` 各 4 份），报 `Variable "quality" has the same name as a previously declared variable`。
2. `g14` 那个文件其实是 **CRLF**；`cat -A` 在 git-bash 里看不到 `^M`，`s.count(old)` 会返回 0 —— 先 `s.count(chr(13))` 探一下再写锚点。
3. 按钮的 `disabled` 是**建界面那一刻**算的 ⇒ 测试必须先摆好品质/金币再 `open_forge()`，否则按钮一直是灰的、点了没反应（假红）。
"""

ST = """
## §97 · 2026-10-23 · 武器品质 + 铁匠「升级」页（D-246）

| # | 事实 | 锚 |
| --- | --- | --- |
| 1 | 武器品质 4 档：粗糙 0 ×1.00 / 普通 1 ×1.10 / 精良 2 ×1.25 / 高端 3 ×1.50；`QUALITY_CAP = 3` | `scripts/data/weapon_library.gd` |
| 2 | 新造的武器一律「粗糙」（`create()` 里 `w.quality = 0`）；掉落/商店暂不掷品质（`Q42`） | `scripts/data/weapon_library.gd` |
| 3 | 品质只乘伤害：近战 `melee_damage_of()`、远程 `_fire_gun()` 两处 spawn；⛔ 不改共享 `WeaponData.damage` | `scripts/actors/player.gd`、`scripts/components/weapon_holder.gd` |
| 4 | 升级唯一入口 `try_upgrade_weapon(slot_index)`，reason ∈ `invalid / empty / maxed / gold`；旧 `try_upgrade()` 是薄转发 | `scripts/level/game.gd` |
| 5 | 一次到位：粗糙 ⇒ 高端；价格 `WEAPON_UPGRADE_GOLD_BASE = 25 × 关卡系数` | `scripts/data/economy.gd` |
| 6 | 铁匠「升级」页 = 2 个武器槽按钮 + 消耗行（原「13 格置灰 + 升级服务待定」已废） | `scripts/ui/forge_screen.gd::_build_upgrade_tab()` |
| 7 | 测试：`g14_rest_forge_chest` 143 / 0（⑩ 页签改写 + `_test_weapon_quality_upgrade()`）；权威全量 `lead114`（`-FixedFps 60`）= 2654 / 0 / PASS / EXIT=0 | `_lead114_full.log` |

⚠ 装备品质是另一套（`EquipmentData.rarity` 6 档），两条线不混：武器升品质在铁匠「升级」页，装备提品质走锻造重铸。
"""

IF = """
## §38 · 2026-10-23 · 武器品质契约（D-246）

| 项 | 契约 |
| --- | --- |
| `WeaponData.quality` | `int`，0..3 = 粗糙/普通/精良/高端；⛔ 不要和 `EquipmentData.rarity`（6 档）混用，两者互不相干 |
| `WeaponLibrary.QUALITY_NAMES` / `QUALITY_DAMAGE_MULT` / `QUALITY_CAP` | 唯一的档位与倍率来源；UI/测试都读它，⛔ 不写第二份 |
| `WeaponLibrary.quality_name(q)` / `quality_mult(q)` | 越界自动夹取（9 ⇒ 高端、-1 ⇒ 粗糙） |
| 伤害入口 | 近战：`PlayerController.melee_damage_of()` 内乘 `quality_mult(w.quality)`；远程：`WeaponHolder._fire_gun()` 把 `quality_mult` 折进 `ranged_damage_mult`（`spawn_fan` / `spawn` 两处）。⛔ 禁止改 `WeaponData.damage` 本体（共享资源，会污染同名武器） |
| `GameController.try_upgrade_weapon(slot_index)` | 品质升级**唯一入口**；`slot_index` 只认 `SlotIds.WEAPON`（2 槽）；返回 `{ok, reason, shortfall, display_name, quality}`；reason ∈ `invalid / empty / maxed / gold`；失败分支一分钱不扣 |
| `GameController.weapon_upgrade_cost()` / `weapon_in_slot(i)` | 给界面用的只读口；⛔ 界面不要直接摸 `player.weapons.weapons[]` |
| `Economy.WEAPON_UPGRADE_GOLD_BASE` | 25；`weapon_upgrade_gold(stage) = scale(25, stage)`。改价只改这里 |
| 旧 `GameController.try_upgrade()` | 薄转发到 `try_upgrade_weapon()`，只为不打断老调用点；⛔ 不要往后加规则 |
| 纪律 | 界面只 `pressed` → `host.try_upgrade_weapon()`；按钮 `disabled` 在建界面那一刻算 ⇒ 测试改状态后要 `rebuild()` 或先摆状态再开界面 |
"""

Q42 = "| Q42 | **武器品质（`D-246`）三处自定口径**：① 倍率 1.00 / 1.10 / 1.25 / 1.50 ② 一次到位 粗糙 ⇒ 高端（不逐档）③ 价格 `WEAPON_UPGRADE_GOLD_BASE = 25` × 关卡系数。另外「掉落/商店的武器也暂时全是粗糙」（等级越高掷到好品质留给以后做）。觉得哪条不对说一声，改常量即可。 |"

app('.team/DECISIONS.md', D246)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

path, s, crlf = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q42' not in s
s = s.replace(anchor, Q42 + '\n\n' + anchor, 1)
wr(path, s, crlf)
print('Q42 added')
print('docs written')
