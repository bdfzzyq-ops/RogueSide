import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), ('\r\n' in s)

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def app(rel, text):
    p, s, c = rd(rel)
    wr(p, s.rstrip('\n') + '\n\n' + text + '\n', c)
    print('appended', rel)

D = '''## D-292 · 2026-10-24 · 装备品质底色改成六个明显不同的色相

用户 2026-10-24：「底色改为灰色，绿色，蓝色，紫色，橙色，红色，现在的有点不够明显」。

**改前**：`EquipmentData.RARITY_COLORS` 取的是配色板里"顺手能用"的六个色：TERRAIN_LIGHT(灰蓝) / PLAYER_MID(亮蓝) / PLAYER_LIGHT(浅蓝) / ENEMY_EYE(黄) / HIT_ORANGE(橙) / ENEMY_MID(粉红)。后果：**0 普通和 2 高端都是蓝**、3 史诗和 4 传说都在黄橙区，而背包格子只有 24×24，玩家基本只能看出"有颜色"，看不出"几档"。

**改后**（六档 = 六个互不相邻的色相，仍全部取自 `Palette`，《美术规范》§六不新造颜色）：

| 档 | 名字 | 颜色 | 色相 |
|---|---|---|---|
| 0 | 普通 | `Palette.STEEL_LIGHT` | 灰 |
| 1 | 精良 | `Palette.GOBLIN_Y_MID` | 绿 |
| 2 | 高端 | `Palette.PLAYER_MID` | 蓝 |
| 3 | 史诗 | `Palette.PORTAL_MID` | 紫 |
| 4 | 传说 | `Palette.HIT_GOLD` | 橙 |
| 5 | 神话 | `Palette.ENEMY_MID` | 红 |

两处选色踩过坑（第一版被测试当场抓住）：
1. 普通一开始用 `STEEL_MID` ⇒ 饱和度 0.30，和史诗紫的 RGB 距离只有 0.32，且色相分类落进"蓝" ⇒ 改用更亮更不饱和的 `STEEL_LIGHT`（0.18），才读得出"灰"。
2. 传说一开始用 `HIT_ORANGE` ⇒ 和神话红 `ENEMY_MID` 距离 0.28、色相都在红区 ⇒ 换 `HIT_GOLD`（橙，H≈38°），距离拉到 0.40。

**落点**：只改 `scripts/data/equipment_data.gd::RARITY_COLORS` 一处 —— 格子底色（`inventory_screen.gd` 的 `UiKit.panel(item.rarity_color())`）、无图标兜底色块（`icon_placeholder`）、拖拽预览、详情预览全都从 `rarity_color()` 取，改一处全跟着变。`RARITY_LABELS` / `RARITY_MULT` / `RARITY_AFFIXES` 一个数字都没动（`D-62` 用户裁决的六档命名与数值不变）。

**验收**：`g07_items_inventory` 108 → **111 / 0**（新增：六档数量对得上；**两两 RGB 距离 ≥ 0.35**；色相覆盖 灰/绿/蓝/紫/橙/红 六类）。权威全量 `lead174`（`-FixedFps 60`）= **2924 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑（可复用）**：
1. 只断言"颜色不一样"是假绿 —— 第一次就是 0 和 2 都蓝却"不相等"。判据要用 RGB 距离阈值（0.35），既能抓同色也能抓"太像"。
2. 色相判据里**低饱和必须单独归"灰"**，否则 `STEEL_MID` 这种偏蓝的灰会被算成蓝，测试以为覆盖了灰其实没有。
3. 颜色换完要看的是"相邻两档"：非相邻档差多远都不影响玩家判断，紧挨着的两档才是要盯的对象。

**刻意不做**：不给格子加品质星级/角标（24×24 已经放图标 + 左右角标）；不改武器品质（那是三档「普通/精良/高端」，与装备六档是两套）；不在悬停里重复写颜色名（文字已写档名）。
'''

ST = '''## §131g · 2026-10-24 · 装备品质底色六色（D-292）

| 项 | 事实 |
|---|---|
| 1 | 六档底色 = 灰/绿/蓝/紫/橙/红，全部取自 `Palette`：`STEEL_LIGHT` / `GOBLIN_Y_MID` / `PLAYER_MID` / `PORTAL_MID` / `HIT_GOLD` / `ENEMY_MID` —— 锚点 `scripts/data/equipment_data.gd::RARITY_COLORS` |
| 2 | 唯一出处 `EquipmentData.rarity_color()`；格子底、无图标兜底色块、拖拽预览、详情预览四处都读它，改颜色只改这张表 |
| 3 | 六档命名与倍率未动：`普通/精良/高端/史诗/传说/神话` × `1.00/1.20/1.45/1.75/2.10/2.50`（`D-62`） |
| 4 | 判据（测试钉住）：六档两两 RGB 距离 ≥ 0.35；色相覆盖灰/绿/蓝/紫/橙/红六类 —— 锚点 `tests/groups/g07_items_inventory.gd::_test_rarity_colors()` |
| 5 | 第一版两处失败：`STEEL_MID` 太蓝且离紫太近（0.32）、`HIT_ORANGE` 与神话红只差 0.28 ⇒ 换 `STEEL_LIGHT` / `HIT_GOLD` |
| 6 | 测试 `g07_items_inventory` 108 → 111 / 0；权威全量 `lead174`（`-FixedFps 60`）= 2924 / 0 / PASS / EXIT=0 —— `_lead174_full.log` |
'''

IF = '''## §79 · 2026-10-24 · 装备品质配色契约（D-292）

| 项 | 契约 |
|---|---|
| 1 | 品质底色只能从 `EquipmentData.RARITY_COLORS` 取，⛔ 别在界面里另写 `match rarity:` 配色 |
| 2 | 六档必须是六个**互不相邻**的色相（灰/绿/蓝/紫/橙/红）；换色可以，但必须满足「两两 RGB 距离 ≥ 0.35」 |
| 3 | 低饱和色必须读成「灰」：`max-min < 0.25` 归灰；⛔ 不要用偏蓝的钢色冒充灰（玩家会看成蓝） |
| 4 | 相邻两档才是要盯的一对：0/1、1/2、2/3、3/4、4/5 都得分得开；跨一两档的相近可以接受 |
| 5 | 颜色必须来自 `Palette`（《美术规范》§六），⛔ 不新造色号 |
| 6 | 六档命名 / 倍率 / 词条数是数据契约（`D-62`），改配色⛔ 不许顺手动它们 |
| 7 | 武器品质是三档（普通/精良/高端，`D-257`），与装备六档是两套体系，⛔ 不要合并 |
| 8 | 测试锚：`tests/groups/g07_items_inventory.gd::_test_rarity_colors()`（数量 / 两两距离 / 色相覆盖），⛔ 别改成"字符串比较颜色"那种等价于没测的写法 |
'''

Q = '''| Q82 | **品质底色三条自定口径**：① 普通用亮钢灰 `STEEL_LIGHT`（不是暗钢，暗钢会被读成蓝）② 传说用金橙 `HIT_GOLD`（`HIT_ORANGE` 和神话红分不开）③ 判据用「两两 RGB 距离 ≥ 0.35 + 色相覆盖六类」而不是肉眼。哪条不合适说一声，改的是一张表里的两行。 |
'''

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
a = '## 三、'
assert s.count(a) == 1 and 'Q82' not in s
s = s.replace(a, Q + '\n' + a, 1)
wr(p, s, c)
print('Q82 added')
print('docs written')
