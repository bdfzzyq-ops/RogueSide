# -*- coding: utf-8 -*-
"""D-226 落档：大厅 = 一个大房间（房间版式 + 右侧列表 + 立绘面板）+ 初始武器选择。"""
import io, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))


def p(rel):
    return os.path.join(ROOT, rel)


def rd(rel):
    return io.open(p(rel), encoding='utf-8', newline='').read().replace('\r\n', '\n')


def wr(rel, s):
    io.open(p(rel), 'w', encoding='utf-8', newline='\n').write(s)


def app(rel, text):
    s = rd(rel).rstrip('\n')
    wr(rel, s + '\n\n' + text.strip('\n') + '\n')


D226 = '''## D-226 · 2026-10-21 · 大厅改成一个"大房间"：房间版式 + 右侧人物列表 + 立绘面板（含初始武器）

**用户原话（2026-10-20，7 条批次的第 7 条）**
> 大厅改为类似元气骑士 / 霓虹深渊 的一个大房间：中心篝火营地，左上靶场，右上武器库，左下田地，右下工坊；
> 游侠和武士都在靶场打靶 / 砍稻草人；屏幕右侧有可选人物列表；点房间里的人或列表 ⇒ 弹立绘面板：
> 角色局外升级 / 皮肤选择 / 初始武器 / 特性 / 技能介绍和选择键。

**为什么整屏重写而不是改旧卡**：旧版是一排 260×150 角色卡（task-55/57/58 的版式：左立绘 110 + 右文字栏 126），
那是"选人界面"的形态，没有"地方"的感觉。用户要的是**一个有场所感的大厅** ⇒ 卡片几何整体作废。

**落地（7 项）**
| # | 内容 | 锚点 |
| --- | --- | --- |
| 1 | 房间区 `ROOM_RECT = Rect2(8, 36, 456, 300)`，五个功能区色块 + 标签：篝火营地 `(180,150,110,84)` / 靶场 `(20,60,140,84)` / 武器库 `(300,60,144,74)` / 田地 `(20,220,140,72)` / 工坊 `(300,220,144,72)` | `scripts/ui/lobby.gd` |
| 2 | 房间里**两个可点角色**（48×48 透明按钮 + `AtlasTexture` 从当前皮肤帧表裁第一格）：游侠 `(56,104)`、武士 `(116,104)`，都在靶场 | `_add_actor_button()` / `_actor_sheet()` |
| 3 | 右栏 `LIST_X = 472`、`LIST_W = 160`：账号等级 + 经验条 + 高级货币 + 每个角色一行（`● 名字 Lv.N`，● = 已选） | `_build_list()` / `_make_list_row()` |
| 4 | 点角色 ⇒ **立绘面板**（盖在房间区上，右栏仍可见）：立绘 140×172、五类文案（局外升级 / 皮肤 / 初始武器 / 特性逐条 / 技能）、按钮 皮肤 / 初始武器 / 选择并出发 / 关闭 | `_build_detail()` / `_open_detail()` |
| 5 | **皮肤轮换只在已拥有里转**（含该角色 base）⇒ 大厅不能白送抽奖皮肤；写 `save.equipped_skins` + `persist_save()` | `_cycle_skin()` |
| 6 | **初始武器轮换只在 `can_use()` 通过的武器里转**（武士只能近战 ⇒ 一轮下来不会出现枪）；写 `save.starter_weapons` + `persist_save()` | `_cycle_starter()` |
| 7 | 开局应用所选初始武器：`_start_run()` 里 `_apply_starter_weapon()` 排在 `_apply_character_skin()` 之后、`_equip_prototype_weapons()` 之前（后者才把 `character.base_weapon_id` 塞进 0 号槽） | `scripts/level/game.gd` |

**新增存档字段**：`SaveData.starter_weapons: Dictionary`（角色 id → 武器 id）+ `starter_weapon_for(id)` / `set_starter_weapon(id, weapon_id)`；
空 / 不合法 ⇒ 回 `CharacterData.base_weapon_id`（游侠 pistol / 武士 katana）。
⚠ 只记选择，**不**改 `CharacterData` 常量：`character_from_lobby()` 返回的是新实例，`_apply_starter_weapon()` 在那份实例上改
`base_weapon_id` ⇒ 不漏到别的局、不动资源本体。

**测试**：`tests/groups/g03_room_save_menu.gd` 的旧 `_test_lobby_card_portraits()`（260×150 卡版式）整段换成
`_test_lobby_room_layout()`：① 五个功能区标签都在 ② 房间里 2 个角色按钮（`ActorArt`）+ 右栏 2 行人 ③
点武士 ⇒ `DetailPortrait` 存在、路径 = 当前皮肤立绘、尺寸 140×172、`DetailText` ≥ 5 行、有「选择并出发」
④ 连点 6 次初始武器 ⇒ 每次都存在且武士能用，且落盘。
g03 157 → **170 项 0 失败**；`g11` 132/0（它调 `lobby._select("samurai")`，`_select()` 保留为"只改选择再重建"）。

**权威全量**：`lead93`（`-FixedFps 60`）= **2483 / 0 / PASS / EXIT=0**（`_lead93_full.log`）。

**踩坑**
1. `App.goto_settings(App.SCREEN_LOBBY)` 这种**带参且返回 void** 的调用不能直接放进 `Array[Callable]` 字面量 ⇒
   `Parse Error: Cannot get return value of call to "goto_settings()" because it returns "void"`；用 `func() -> void: ...` 包一层。
2. 右栏人物行是**按钮**（文案在 `Button.text`），不是 Label —— 测试第一版按 Label 收集，数到 0 行。
3. 房间里的角色按钮是 `flat = true` 的，靠 `ActorArt` 子节点认人，不能按"非 flat 按钮"数。

**⛔ 刻意不做**：局外升级的加点界面（`MetaProgress` 现在只有 1~4 级固定加成，展示 `tooltip_for()`；加点 UI 随 Q28/Q31 那批一起做）；
在房间里让角色真的走动 / 打靶的动画（现在是站着的立姿，一个 48×48 帧）；大厅皮肤（`equipped_lobby_skin` 仍空）；房间里的碰撞/寻路。
'''

STATE79 = '''## §79 · 2026-10-21 · 大厅 = 一个大房间 + 立绘面板 + 初始武器（D-226）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 大厅不再是角色卡阵列：房间区 `Rect2(8,36,456,300)` 五个功能区（篝火营地 / 靶场 / 武器库 / 田地 / 工坊），右栏 `x = 472..632` | `scripts/ui/lobby.gd` |
| 2 | 房间里两个可点角色 = 48×48 透明按钮 + 当前皮肤帧表第一格裁图（游侠 (56,104) / 武士 (116,104)）；点房间的人或右栏行都开同一个面板 | `_add_actor_button()` |
| 3 | 立绘面板盖在房间区（右栏仍可见）：立绘 140×172 + 局外升级 / 皮肤 / 初始武器 / 特性 / 技能 五类文案 + 皮肤·初始武器·选择并出发·关闭 四键 | `_build_detail()` |
| 4 | 皮肤只轮换**已拥有**的（含 base）；初始武器只轮换 `can_use()` 通过的（武士只有近战）；两者都 `persist_save()` | `_cycle_skin()` / `_cycle_starter()` |
| 5 | 初始武器存 `SaveData.starter_weapons`（角色 id → 武器 id），开局 `_apply_starter_weapon()` 在 `_equip_prototype_weapons()` 之前把所选写进 `player.character.base_weapon_id` | `scripts/data/save_data.gd`、`scripts/level/game.gd` |
| 6 | 测试：`g03` 的旧卡版式用例换成 `_test_lobby_room_layout()`，157 → 170 项 0 失败；`g11` 132/0；权威全量 `lead93`（`-FixedFps 60`）= 2483 / 0 / PASS / EXIT=0 | `_lead93_full.log` |
'''

IFACE24 = '''## §24 · 2026-10-21 · 大厅 / 初始武器契约（D-226）

| 项 | 契约 |
| --- | --- |
| 大厅版式 | 房间区 `Rect2(8,36,456,300)` + 右栏 `x≥472`（两区**水平不相交**，重叠 0 是硬保证；改动必须保持这条） |
| 角色入口 | 房间里 48×48 透明按钮（`flat = true` + `ActorArt` 子节点）+ 右栏行；两者都调 `_open_detail(id)` |
| 皮肤轮换 | `_cycle_skin(id)` 只在 `Skins.for_character(id)` ∩ `save.owned_skins` 里转（base 恒可用）⇒ ⛔ 大厅不得发放未拥有皮肤 |
| 初始武器 | `SaveData.starter_weapons: Dictionary`（角色 id → 武器 id）；`starter_weapon_for(id)` 空串 = 用 `CharacterData.base_weapon_id`；`set_starter_weapon()` 只写选择 |
| 开局应用 | `GameController._apply_starter_weapon()` 必须排在 `_equip_prototype_weapons()` **之前**（后者把 `base_weapon_id` 塞 0 号槽），且必须写在 `character_from_lobby()` 返回的**新实例**上（⛔ 不改 `CharacterData` 资源本体） |
| 局外升级 | 面板只展示 `MetaProgress.tooltip_for()`；加点 UI 未做 ⇒ ⛔ 不要在大厅里就地改 `character_levels` |
| 测试 | `tests/groups/g03_room_save_menu.gd::_test_lobby_room_layout()` 钉五个区、2 个角色、2 行、面板五类文案、初始武器合法性 |
'''

app('.team/DECISIONS.md', D226)
app('.team/STATE.md', STATE79)
app('.team/INTERFACE.md', IFACE24)
print('D-226 docs written')
