# -*- coding: utf-8 -*-
import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    crlf = '\r\n' in s
    return p, s.replace('\r\n', '\n'), crlf

def wr(p, s, crlf):
    if crlf:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def app(rel, text):
    p, s, crlf = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text.rstrip('\n') + '\n'
    wr(p, s, crlf)
    print('appended', rel)

D = '''## D-255 · 2026-10-24 · 武器品质要看得见（掉落 / 拾取 / 宝箱 / 背包面板）

`D-246` 给了武器品质（粗糙/普通/精良/高端）、`D-249` 让第 1 关掉落掷普通~精良，但**只有铁匠升级页显示品质** —— 地上躺着的两把哥布林短剑长得一模一样，玩家没法判断哪把该捡。

**口径**：新增 `WeaponLibrary.display_full(w) -> String`，`quality > 0` 时返回 `"名字（品质名）"`，`quality == 0`（粗糙）**不加后缀**。原因：初始武器、商店货、F12 房间全是粗糙，加后缀会让这些地方凭空多出噪音，而玩家真正需要区分的是"地上捡的这件值不值"。

| # | 落点 | 做法 |
|---|------|------|
| 1 | `scripts/data/weapon_library.gd` | 新 `static func display_full(w)`（null ⇒ 空串） |
| 2 | `scripts/components/weapon_pickup.gd` | 地面标签 `display_name()` 改走 `display_full()` |
| 3 | `scripts/level/game.gd` | 拾取提示「拾取「%s」→ 武器槽 N」、宝箱提示「获得：%s（+N 件装备）」、宝箱结果 `display_name` 三处都改走 `display_full()` |
| 4 | `scripts/ui/inventory_screen.gd` | 背包/装备面板的武器标题改走 `display_full()` |
| 5 | `scripts/ui/pause_menu.gd` | 暂停菜单里的当前武器名改走 `display_full()` |

**⛔ 刻意不改**：
- HUD 右下圆圈里的武器名（`hud.gd`）—— 位置小，「哥布林短剑（精良）」会溢出；而且 `g10` 钉着 `_weapon_name_label.text == "训练木剑"`。
- 商店货架 —— 商店只卖装备与血药，**不卖武器**（`ShopLibrary.roll_stock()` 只有 `equipment` / `held` 两种 kind），所以不需要。
- `reward_screen` —— 宝箱二选一用的是「近战武器 / 远程武器」类型文案，本来不显示具体武器名。

**验收**：`g10_wiring_loot` 624 → **631 / 0**（新增 7 项：粗糙无后缀、精良/普通带后缀、null 不崩、地面标签带品质、两处源码钉子）；权威全量 `lead125`（`-FixedFps 60`）= **2712 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**：① `shop_screen.gd` 的 `it` 是 `EquipmentData`，直接塞进 `display_full(WeaponData)` 会 `Invalid argument ... should be "WeaponData" but is "EquipmentData"`（parse error）—— 而且商店根本不卖武器，改了就是死路；② Python 补丁脚本里 GDScript 的 `"\\n"` 若写成 `"\\n"` 会被解释成真换行 ⇒ 锚点匹配失败，必须用 raw string。
'''

ST = '''## §105 · 2026-10-24 · 武器品质在 UI 上可见（D-255）

| # | 事实 | 锚点 |
|---|------|------|
| 1 | 带品质的显示名唯一出处 = `WeaponLibrary.display_full(w)`；`quality == 0`（粗糙）不加后缀 | `scripts/data/weapon_library.gd` |
| 2 | 地面武器标签走它（`display_name()`） | `scripts/components/weapon_pickup.gd` |
| 3 | 拾取提示 / 宝箱提示 / 宝箱结果 `display_name` 三处走它 | `scripts/level/game.gd` |
| 4 | 背包与暂停菜单里的武器名走它 | `scripts/ui/inventory_screen.gd` / `scripts/ui/pause_menu.gd` |
| 5 | HUD 圆圈**不用**（位置小会溢出，且 `g10` 钉着纯名字） | `scripts/ui/hud.gd` |
| 6 | 测试 `g10_wiring_loot` 631 / 0；权威全量 `lead125`（`-FixedFps 60`）= 2712 / 0 / PASS / EXIT=0 | `_lead125_full.log` |
'''

IF = '''## §46 · 2026-10-24 · 武器品质显示契约（D-255）

| 项 | 契约 |
|---|------|
| `WeaponLibrary.display_full(w: WeaponData) -> String` | 带品质的唯一显示名：`quality > 0` ⇒ `"名字（品质名）"`；`quality == 0` ⇒ 纯名字；`w == null` ⇒ `""`。⛔ 不要在 UI 里自己拼 `（%s）` |
| 哪些地方必须用它 | 地面武器标签、拾取提示、宝箱提示与结果、背包面板武器标题、暂停菜单当前武器 |
| 哪些地方⛔不要用 | HUD 右下圆圈（位置小、会溢出，且测试钉着纯名字）；商店货架（商店只卖装备与血药，没有武器） |
| 新增掉落展示位 | 直接调用 `display_full()`，⛔ 不要读 `w.quality` 自己拼字符串（品质名表只有 `QUALITY_NAMES` 一处） |
'''

Q = '| Q51 | **武器品质的展示口径**（`D-255`）：①粗糙不加后缀（初始武器 / 商店 / F12 都是粗糙 ⇒ 保持原样）②地面标签、拾取提示、宝箱提示、背包、暂停菜单都带「（普通）/（精良）」③HUD 小圆圈不带（会溢出）。觉得哪条不对说一声，改一个函数即可。 |'

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p = os.path.join(ROOT, '.team/NIGHT_QUESTIONS.md')
s = io.open(p, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
s = s.replace('\r\n', '\n')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q51' not in s, (s.count(anchor), 'Q51' in s)
s = s.replace(anchor, Q + '\n' + anchor, 1)
wr(p, s, crlf)
print('Q51 added')
print('docs written')

