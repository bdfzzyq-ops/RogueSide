import io
import os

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


def app(rel, text):
    p, s, c = rd(rel)
    assert text.strip() not in s, rel
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    wr(p, s, c)
    print('appended', rel)


D = '''
## D-266 · 2026-10-24 · 收藏室：武器格不再挤数值，点开详情页 + 三项使用统计

用户 2026-10-24：「收藏室的视觉效果很差改为不直接显示武器数值，点击可以打开当前武器装备的详细页面，武器除了数值还会额外显示你的获取次数，持有通关次数，使用武器击杀次数」。

**改前为什么难看**：`scripts/ui/collection_screen.gd` 用 2 列 × 34px 的格子，每格两行字「名字」+「远程 · 伤害 2 · 间隔 0.20s」。20 把武器 = 10 行 × 34px ⇒ 从 y=64 排到 y≈404，**超出 360 高的屏幕**；右边 5 行套装图鉴也被挤。

**改后**：
1. 网格 4 列 × 5 行、格子 148×26，从 (18,48) 起 ⇒ 到 y≈178 结束；每格**只有 20px 图标 + 名字**，数值一律不进网格。
2. 每格盖一个透明按钮 `WeaponCell_<id>`（`flat = true`、`focus_mode = ALL`）⇒ 点整格任意位置打开详情（名字兼作测试句柄）。
3. 详情弹层：半透明底 `WeaponDetailDim` + 卡片 `WeaponDetail` `Rect2(48,36,544,284)`，内容 —— 标题（`WeaponLibrary.display_full()`，带品质后缀）+ `WeaponLibrary.stat_lines(w)` 的属性行（⛔ 不在这里抄第二份数值）+ 「我的记录」三项统计（读 `SaveData.weapon_stat()`）+ 关闭按钮 `WeaponDetailClose`（打开时 `grab_focus()`，纯键盘可用）。
4. 套装图鉴整体下移到 `SET_ORIGIN = (18,196)`、行高 28、图标 16 ⇒ 5 行到 y≈336，与武器区不再打架。
5. `_on_back()`：详情开着时**先关详情**，再按才回大厅（否则一按 Esc 直接丢了当前查看的东西）。

**统计口径（存档 `weapon_stats`，只会加不会减）**
- `acquired` 获取次数：`scripts/level/game.gd::pick_up()` 与 `try_open_chest()` 各 +1（拾取 / 宝箱）。
  ⛔ 开局自带的那把**不计**（每局都要 +1 会变成"通关次数"的噪声，见 `Q59 ①`）。
- `clears` 持有通关次数：`_finish_run(won = true)` 时把**当前持有**的武器各 +1，同 id 去重（双持同款只算一次）。
- `kills` 使用武器击杀次数：`_on_enemy_died()` 开头给**当前手持武器** +1。
  已知近似：子弹在切枪后才命中，会记到新枪头上（要精确得给 `Hitbox`/`Bullet` 加"伤害来源武器 id"字段，成本 >> 收益，见 `Q59 ②`）。
- 存档写入时机：`acquired` 立刻 `persist_save()`；`kills`/`clears` 跟本局结算一起落盘（少写盘：一局几百次击杀，逐次存盘会卡）。
- 旧存档没有该字段 ⇒ 读成空字典 ⇒ 三项都显示 0（不迁移、不报错）。

**验收**：`tests/groups/g03_room_save_menu.gd::_test_collection_weapon_detail()` 11 项 —— 每把武器一格可点 / 网格里无「伤害」文案 / 点弓那格弹出详情 / 详情含伤害与间隔 / 三项统计按存档显示 7·3·42 / Esc 先关详情再回大厅。`g03` 203 → **214 / 0**；权威全量 `lead140`（`-FixedFps 60`）= **2764 / 0 / PASS / EXIT=0**，SCRIPT ERROR 0。

**踩坑**：① `stat_lines()` 已经很啰嗦，详情页只放前 11 行（再多会压到统计区，宁可截断也不缩字号）；② 透明按钮必须盖在 **Panel 之后**加（同 `z_index` 后画的在上），否则点不到；③ 测试断言网格里"没有伤害文案"要遍历 `Label`，别查 `Button.text`（卡片按钮是空文案）。

**刻意不做**：不给统计做榜单/百分比（数据量太小）；不做"最近获得"排序；不做武器解锁状态（`02-009` 的图鉴进度仍需新存档字段，仍挂在 `NIGHT_QUESTIONS`）。
'''

ST = '''
## §115 · 2026-10-24 · 收藏室武器详情 + 三项统计（D-266）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 武器网格 4 列 × 5 行、格子 148×26、只画图标 + 名字（数值全在详情页） | `scripts/ui/collection_screen.gd::COLUMNS_WEAPON` / `_add_weapon_cell()` |
| 2 | 每格一个透明按钮 `WeaponCell_<id>`（`flat`、可聚焦）⇒ 点开详情 | 同上 `_add_weapon_cell()` |
| 3 | 详情卡片 `WeaponDetail` `Rect2(48,36,544,284)`：标题 + `WeaponLibrary.stat_lines()` + 三项统计 + 关闭按钮 | `scripts/ui/collection_screen.gd::_open_weapon_detail()` |
| 4 | 武器统计存 `SaveData.weapon_stats`（只增），`weapon_stat()` 保证三项齐全、`bump_weapon_stat()` 只会加 | `scripts/data/save_data.gd` |
| 5 | 获取次数 = 拾取 + 宝箱（⛔ 不含开局自带）；持有通关 = 通关时手上的武器各 +1（去重）；击杀 = 击杀瞬间的手持武器 | `scripts/level/game.gd::pick_up()` / `try_open_chest()` / `_finish_run()` / `_on_enemy_died()` |
| 6 | 套装图鉴下移到 (18,196)、行高 28、图标 16，与武器区不再重叠 | `scripts/ui/collection_screen.gd::SET_ORIGIN` |
| 7 | 测试 `g03` 203 → 214/0；权威全量 `lead140`（`-FixedFps 60`）= 2764 / 0 / PASS / EXIT=0 | `_lead140_full.log` |
'''

IF = '''
## §56 · 2026-10-24 · 武器统计 / 收藏室详情契约（D-266）

| 项 | 契约 |
|---|---|
| 存档字段 | `SaveData.weapon_stats: Dictionary`，形状 `{武器 id(String): {"acquired": int, "clears": int, "kills": int}}`；⛔ 不要新增第二份统计字典 |
| 读写入口 | 读 `SaveData.weapon_stat(id)`（总返回三项 int）；写 `SaveData.bump_weapon_stat(id, key, n=1)`（只会加、未知 key 打 warning）。⛔ UI 不要直接改 `weapon_stats` 里的字典 |
| 获取计数点 | `game.gd::pick_up()`、`game.gd::try_open_chest()`（⛔ 开局自带武器不算；⛔ 商店购买也不算——商店不卖武器） |
| 通关计数点 | `_finish_run(won = true)`，把当前持有武器（`player.weapons.weapons[]` 非空槽）各 +1，同 id 去重 |
| 击杀计数点 | `_on_enemy_died()` 开头按 `player.current_weapon()` 记 —— 这是**近似口径**（切枪后到点的子弹算新枪），要精确必须给 `Hitbox`/`Bullet` 加来源武器 id 字段 |
| 落盘时机 | `acquired` 立即 `App.persist_save()`；`kills`/`clears` 跟本局结算一起落盘（逐次存盘会卡） |
| 收藏室网格 | 只许「图标 + 名字」；⛔ 不要在格子里画数值（20 把会溢出屏幕）；点击入口按钮名必须是 `WeaponCell_<id>` |
| 详情页 | 属性行唯一来源 `WeaponLibrary.stat_lines(w)`；三项统计读 `weapon_stat()`；卡片节点名 `WeaponDetail`、关闭按钮 `WeaponDetailClose`（测试句柄） |
| 返回键 | `_on_back()` 必须先关详情再回大厅（`detail_open()` 为真时只关详情） |
| 只读原则 | 收藏室不扣钱、不改存档、不影响下一局（本屏只"看账本"） |
'''

Q = '| Q59 | **武器统计的三条自定口径**（`D-266`）：① 开局自带武器不计"获取次数"（只记拾取 / 宝箱）② 击杀记到"击杀那一刻手持的武器"上（切枪后飞在路上的子弹算新枪）③ 通关计数按"通关时手上有的武器"各 +1，同 id 去重。哪条不对说一声，改一处即可。 |'

app('.team/DECISIONS.md', D)
app('.team/STATE.md', ST)
app('.team/INTERFACE.md', IF)

p, s, c = rd('.team/NIGHT_QUESTIONS.md')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q59' not in s
s = s.replace(anchor, Q + '\n' + anchor, 1)
wr(p, s, c)
print('Q59 added')
