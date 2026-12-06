import io, os
ROOT = r'D:\Project\Game'
def p(rel): return os.path.join(ROOT, rel)
def rd(rel):
    s = io.open(p(rel), encoding='utf-8', newline='').read()
    return s, ('\r\n' in s)
def wr(rel, s, crlf):
    if crlf: s = s.replace('\n', '\r\n')
    io.open(p(rel), 'w', encoding='utf-8', newline='').write(s)
def app(rel, text):
    s, crlf = rd(rel); s = s.replace('\r\n', '\n').rstrip('\n')
    s = s + '\n\n' + text.rstrip('\n') + '\n'
    wr(rel, s, crlf); print('appended', rel)

d252 = '''## D-252 · 2026-10-23 · 初始武器只认角色数据，退役存档里的旧选择

用户反馈：「游侠的初始武器写的还是激光枪」。实际开局拿到的是奥术发射器（`D-245` 已改 `CharacterData`），
错的是大厅立绘面板的「初始武器」那一行。

根因：`D-226` 曾把"初始武器可选"落到 `SaveData.starter_weapons`（角色 id → 武器 id），面板显示与开局都先读它；
`D-240` 删掉轮换按钮后**没有清理这条读取路径**，于是旧存档里残留的值（`ranger → laser`，当初轮换留下的）继续被读出来
⇒ 面板写着「激光枪（laser）」，而开局 `_apply_starter_weapon()` 又会拿它去覆盖 `base_weapon_id`。

落地：
| # | 位置 | 改动 |
| --- | --- | --- |
| 1 | `scripts/ui/lobby.gd::_starter_weapon_name()` | 改成直接读 `CharacterData.create(id).base_weapon_id`（唯一真相源） |
| 2 | `scripts/level/game.gd::_apply_starter_weapon()` | 不再读存档；顺手把 `starter_weapons` 里的残留清空并 `persist_save()`（一次迁移，之后就不会再错） |
| 3 | `scripts/data/save_data.gd::starter_weapon_for()` | 加退役注释：字段保留只为旧档可读，⛔ 不再决定开局武器 |

验收：`g03_room_save_menu` 179/0；权威全量 `lead121`（`-FixedFps 60`）= 2683 / 0 / PASS / EXIT=0。

踩坑：删掉"选择入口"时要一并删**读取**路径，否则旧值会以"看起来是数据、其实是残留"的方式继续生效——
这次是面板文字先暴露的；如果只有开局逻辑读它，会变成"面板写 A、开局拿 B"。
'''

state103 = '''## §103 · 2026-10-23 · 初始武器唯一真相源（D-252）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 初始武器 = `CharacterData.base_weapon_id`（游侠 `arcane_launcher` / 武士 `training_wood` / 法师 `wooden_staff`） | `scripts/data/character_data.gd:82,222,252,283` |
| 2 | 大厅面板那一行直接读角色数据，不再读存档 | `scripts/ui/lobby.gd::_starter_weapon_name()` |
| 3 | 开局不再用存档覆盖 `base_weapon_id`；残留值一次性清空 | `scripts/level/game.gd::_apply_starter_weapon()` |
| 4 | `SaveData.starter_weapons` / `starter_weapon_for()` / `set_starter_weapon()` 退化为旧档可读，**不再参与决策** | `scripts/data/save_data.gd:51,89-93` |
| 5 | 测试与基线：`g03` 179/0；权威全量 `lead121`（`-FixedFps 60`）= 2683 / 0 / PASS / EXIT=0 | `_lead121_full.log` |

⚠ 教训：删选择入口必须同步删读取路径，否则旧存档残留会继续生效（`D-240` 删了按钮，`D-226` 的读取还在）。
'''

iface44 = '''## §44 · 2026-10-23 · 初始武器契约（D-252）

| 项 | 契约 |
| --- | --- |
| 唯一真相源 | `CharacterData.base_weapon_id`。改某角色的开局武器 = 只改它的工厂函数（`_ranger()` / `_samurai()` / `_mage()`） |
| 读取面 | 大厅面板：`lobby._starter_weapon_name()`；开局：`game.gd::_equip_prototype_weapons()` 读 `base_weapon_id` |
| ⛔ 禁止 | 再让 `SaveData.starter_weapons` 参与决策（字段只为旧档可读保留）；面板显示**不得**自行查武器表拼名字 |
| 加新角色 | 只要在工厂里写 `c.base_weapon_id = "<id>"`，面板与本局自动一致；武器必须在 `WeaponLibrary.all_ids()` 里，否则面板会退回显示 id |
| 迁移 | `_apply_starter_weapon()` 在每个新局入口把残留的 `starter_weapons` 清空并落盘（一次性） |
'''

app('.team/DECISIONS.md', d252)
app('.team/STATE.md', state103)
app('.team/INTERFACE.md', iface44)

s, crlf = rd('.team/NIGHT_QUESTIONS.md'); s = s.replace('\r\n', '\n')
anchor = '## 三、'
assert s.count(anchor) == 1 and 'Q49' not in s
q49 = ('| Q49 | **初始武器以后还要不要可选**（`D-252`）：现在三职业各自固定一把（奥术发射器 / 训练木剑 / 木制法杖），'
       '面板只显示不能改。要恢复"可选"就得重做选择 UI 并让存档重新成为真相源——说一声我再加。 |\n')
s = s.replace(anchor, q49 + anchor, 1)
wr('.team/NIGHT_QUESTIONS.md', s, crlf)
print('Q49 added'); print('docs written')
