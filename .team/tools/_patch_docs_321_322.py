import io, os
ROOT = r'D:\Project\Game'

def rd(rel):
    p = os.path.join(ROOT, *rel.split('/'))
    s = io.open(p, encoding='utf-8', newline='').read()
    return p, s.replace('\r\n', '\n'), ('\r\n' in s)

def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

def app(rel, text):
    p, s, c = rd(rel)
    s = s.rstrip('\n') + '\n\n' + text.strip('\n') + '\n'
    wr(p, s, c)
    print('appended', rel)

def ins_before(rel, anchor, text):
    p, s, c = rd(rel)
    assert s.count(anchor) == 1, (rel, s.count(anchor))
    s = s.replace(anchor, text.strip('\n') + '\n\n' + anchor, 1)
    wr(p, s, c)
    print('inserted', rel)

D321 = '''
## D-321 · 2026-10-25 · 新武器「内脏发射器」：霰弹 + 穿透 + 右键倾泻弹匣

用户 2026-10-25 口径（转述）：第二关再加一把霰弹类武器「内脏发射器」——一次喷 6 颗内脏碎块、
每颗 6 点伤害、弹匣 7 发、换弹一次装满；弹丸能穿过 1 个敌人；右键把余弹一口气全打出去，
射程翻倍并把自己往后推，CD 6 秒。

落地表（7 条）

| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/data/weapon_data.gd` | 新增 `pierce_count: int`（穿透上限，0 = 命中即消失）、`dump_lifetime_mult: float`（倾泻时的射程倍率） |
| 2 | `scripts/combat/bullet.gd` | 新增 `pierce_left` / `_pierced`：命中后若还有穿透额度，扣 1 并 `return`（不 `_spend()`）；同一受击框只结算一次（`area in _pierced` 早退）。⛔ 不在回调里改 `monitoring`（flush queries 会报错） |
| 3 | `scripts/combat/bullet_spawner.gd` | `spawn()` / `spawn_fan()` 尾部加 `lifetime_mult: float = 1.0`，写 `b.lifetime = weapon.bullet_lifetime * maxf(0.1, lifetime_mult)`；并写 `b.pierce_left = weapon.pierce_count` |
| 4 | `scripts/components/weapon_holder.gd` | `_fire_gun(...)` 尾部加 `lifetime_mult: float = 1.0` 并透传到两处 spawn；新增 `dump_magazine(origin, aim_dir) -> int`：`while current_ammo[slot] > 0 and n < 64` 里反复 `_fire_gun(w, origin, aim_dir, false, -1, w.dump_lifetime_mult)` |
| 5 | `scripts/actors/player.gd` | 新增 `_recoil_vel: Vector2` + `DUMP_RECOIL_SPEED 380` / `DUMP_RECOIL_DECAY 1400`：后坐力**并入**移动目标（`dir * speed + _recoil_vel`），⛔ 不直接写 `velocity`（下一帧会被覆盖，P4 血案）；技能分支 `mag_dump` → `dump_magazine()`，返回 0 则提示「弹匣是空的」且不进冷却 |
| 6 | `scripts/data/weapon_library.gd` | 新工厂 `_viscera_launcher()`（6 颗 / 每颗 6 伤 / 弹匣 7 / 换弹 1.15s / `pierce_count 1` / `dump_lifetime_mult 2.0` / `skill_id mag_dump` / CD 6.0 / 不进锻造链），并进 `all_ids`、`STAGE2_DROP_IDS` 之外单独可掉落（第二关池） |
| 7 | 素材 | `assets/sprites/weapon_viscera_launcher_held.png`（40×14 粗管 + 外翻喇叭口 + 骨牙）、`icon_weapon_viscera_launcher.png`（16×16 斜置）→ `HELD_TEXTURE_CANDIDATES` 登记 |

口径与理由

- **一次扳机只扣 1 发**：6 颗是"一次喷出去"，不是 6 发子弹（沿用 `ammo_per_shot` 默认 1，与既有霰弹枪一致）。
- **倾泻必须走 `_fire_gun()`**：伤害/暴击/耗弹/钩子全部同源；手搓 `BulletSpawner` 参数表等于第二套伤害实现（D-131 型漂移）。
- **射程倍率只作用于单发**：`WeaponData.dump_lifetime_mult` 传参，⛔ 不改共享 `WeaponData.bullet_lifetime`（同 id 武器共享资源）。
- **后坐力并入移动目标**：与 lunge / knockback 同一通道，优先级 dash > lunge > 后坐力；单独 `move_toward` 会被减速分支每帧抹掉（P4 教训）。

验收

- `g10_wiring_loot` 720 → 738 / 0（新增 6 颗×6 伤、弹匣 7 且一次扣 1、`pierce_count 1` 与射程倍率 2.0、`mag_dump` CD 6s、真的穿过两个敌人、倾泻打空弹匣 + 有后坐力 + 进冷却）
- 计数连带：`all_ids` 22 → 23、手持贴图 24 → 25（g06/g07/g08 三处断言同步）
- 权威全量 `lead210`（`-FixedFps 60`）= 3055 / 0 / PASS / EXIT=0，SCRIPT ERROR 0

踩坑

1. `all_ids` 是多行数组，单行模式匹配必然 0 命中；改库前先 `sed -n` 看清楚换行。
2. `hit_multiplier_fn)` 在该文件出现 **3** 次（含 `fire_orb_ring` 里那处），按"计数 2"打补丁会炸；必须用调用点前缀定位。
3. `_fire_gun` 签名跨两行（第二个参数在下一行），锚点要带 `\\n\\t\\t`。

刻意不做：不做弹丸视觉拉伸（沿用既有弹道贴图）；不给倾泻加屏幕震动（沿用 `shake`，避免与 D-290 暴击闪白叠）；不做弹匣容量升级。
'''

D322 = '''
## D-322 · 2026-10-25 · 老虎机改成"三个相同才中"：五符号 + 倍率表 + 右侧赔率图例

用户 2026-10-25 口径（转述）：老虎机改成三个香蕉 ×0.5、三个樱桃 ×2、三个草莓 ×3、三个桃子 ×5、
三个 7 ×100；重画素材并把倍率标在右边，素材要精致一点。

改前：结果由 `SLOT_SUCCESS = [0.75, 0.30, 0.10]` 的概率直接决定（赢就 `bet * 2`），界面只显示
"赢了 +N / 输了 -N"，四个符号（7 / 铃铛 / 樱桃 / 西瓜条）纯装饰，与赔率无任何关系。

改后（6 条）

| # | 落点 | 内容 |
|---|---|---|
| 1 | `scripts/level/game.gd` | 新增 `SLOT_SYMBOL_COUNT = 5`、`SLOT_MULTS = [0.5, 2.0, 3.0, 5.0, 100.0]`、`SLOT_SYMBOL_NAMES = ["香蕉","樱桃","草莓","桃子","7"]`（数值唯一出处） |
| 2 | `scripts/level/game.gd::play_slot_machine()` | 三个转轮各自 `randi_range(0, 4)` 均匀；`win = 三格相同`；`payout = int(floor(bet * SLOT_MULTS[sym]))`；`run_gold -= bet`、中奖再 `+= payout`（取代旧 `bet * 2`）；HUD 文案带符号名与倍率 |
| 3 | `scripts/level/game.gd::last_slot_result` | 追加 `symbols`（三格下标）、`mult`、`payout`，界面据此停轮与显示（⛔ UI 不再自己抽随机） |
| 4 | `scripts/ui/slot_screen.gd` | 符号绘制抽成 `static func draw_symbol(ci: CanvasItem, c, sym, k)`（五符号，全部 `Palette` 取色）；`Strip` 委托它、右侧 `Legend` 用同一函数 `k=0.42` 画小图标 —— 一处美术两处用，不会分叉 |
| 5 | `scripts/ui/slot_screen.gd` | 新增 `Legend`（`Rect2(496, 44, 136, 258)`）：五行"图标 + ×倍率"，倍率从 `host.SLOT_MULTS` 读；末行 ×100 用金色强调 |
| 6 | `tests/groups/g16_minigame_event.gd` | 拉杆断言改为"金币变化 = 实付 − 押注"并校验三格下标范围 + "中奖 ⟺ 三格相同"；新增五符号倍率表断言 |

口径与理由

- **均匀抽取**：五符号各 20% ⇒ 三个相同 = 5 × (1/5)³ = **4%**；期望返还 = (0.5+2+3+5+100)/125 = **88.4%**。加权抽取试算过（55/22/14/7/2 权重）只有 ~11% 返还，比直接抢钱还狠，弃用。
- **金钱只在 `game.gd`**：界面只负责"转动 + 显示"，⛔ 不扣钱不派彩；`last_slot_result` 是唯一数据桥。
- **符号美术共用一份**：`draw_symbol` 静态函数，转轮与图例同源；`Legend` 里的倍率也读 `game.gd` 常量（⛔ 不在 UI 里再写一份 0.5/2/3/5/100）。
- **`SLOT_SUCCESS` 保留但退役**：数值仍在（g16 老断言引用），逻辑已不用；新断言改钉 `SLOT_MULTS`。

验收

- `g16_minigame_event` 55 → 57 / 0（拉杆金币守恒 + 三格下标范围/中奖判定 + 五符号倍率表）
- 权威全量 `lead212`（`-FixedFps 60`）= 3057 / 0 / PASS / EXIT=0，SCRIPT ERROR 0

踩坑

1. `posmod(..., 4)` 在该文件出现 **两处以上**，`assert count==1` 必炸；改成全文替换并统一引用 `SlotScreen.SYMBOL_COUNT`。
2. 静态函数不能直接 `draw_*`（那是 `CanvasItem` 方法）⇒ 签名带 `CanvasItem ci`，内部 `ci.draw_circle(...)`。
3. `Palette.has("SKIN_LIGHT")` 不成立（`Palette` 是一堆 const，不是字典）；直接用 `Palette.SKIN_MID`。
4. 旧测试把"拉杆 ⇒ 金币按押注档变化"写成固定 ±bet，新规则下中奖会 +payout ⇒ 必须改成"实付 − 押注"的守恒式。

刻意不做：不做滚轮停下后的"中奖线闪烁"（已有边框 `lit` 高亮 + 文案）；不给 ×100 加额外音效/粒子；不改押注档位与 3 把上限。
'''

Q100 = '| Q100 | **D-321 / D-322 的自定口径**：① 内脏发射器「一次扳机扣 1 发、6 颗是同时喷出」② 倾泻射程 ×2 且后坐力 380 px/s ③ 老虎机五符号**均匀**抽取（三同 4%、期望返还 88.4%）④ 倍率表只在 `game.gd` 一份、界面读常量。觉得哪条不对说一声，都是常量/一行的事。 |'

app('.team/DECISIONS.md', D321)
app('.team/DECISIONS.md', D322)
app('.team/STATE.md', '''
## §131ah · 2026-10-25 · 内脏发射器 + 老虎机五符号（D-321 / D-322）

| # | 事实 | 锚点 |
|---|---|---|
| 1 | 内脏发射器：6 颗 × 6 伤 / 弹匣 7 / 一次扳机扣 1 发 / 穿透 1 / 倾泻射程 ×2 / CD 6s | `scripts/data/weapon_library.gd::_viscera_launcher()` |
| 2 | 穿透：`pierce_left` 递减 + `_pierced` 去重，额度用完才 `_spend()` | `scripts/combat/bullet.gd::_on_area_entered()` |
| 3 | 倾泻：`while current_ammo > 0` 反复 `_fire_gun(..., lifetime_mult)`，每发同源结算 | `scripts/components/weapon_holder.gd::dump_magazine()` |
| 4 | 后坐力并入移动目标（与 lunge 同通道），`DUMP_RECOIL_SPEED 380` / 衰减 1400 | `scripts/actors/player.gd::_physics_process()` |
| 5 | 老虎机：五符号均匀、三同才中、`payout = floor(bet × mult)`；`symbols/mult/payout` 进 `last_slot_result` | `scripts/level/game.gd::play_slot_machine()` |
| 6 | 符号美术静态共享（转轮 k=1 / 图例 k=0.42），右侧 `Legend` 五行赔率 | `scripts/ui/slot_screen.gd::draw_symbol()` / `::Legend` |
| 7 | 计数：`all_ids` 22→23、手持贴图 24→25；g10 738/0、g16 57/0；权威全量 `lead212` 3057/0/PASS/EXIT=0 | `_lead212_full.log` |
''')
app('.team/INTERFACE.md', '''
## §103 · 2026-10-25 · 穿透 / 倾泻 / 老虎机符号契约（D-321 / D-322）

| 项 | 契约 |
|---|---|
| 穿透额度 | 只能来自 `WeaponData.pierce_count`，由 `BulletSpawner` 写进 `Bullet.pierce_left`；⛔ 不要在武器代码里改 `Bullet` 字段 |
| 穿透去重 | 同一 `Hurtbox` 只结算一次（`_pierced`），命中后 **不要** 动 `monitoring` |
| 射程倍率 | 只在 `dump_lifetime_mult` / `lifetime_mult` 通道，⛔ 改共享 `WeaponData.bullet_lifetime` |
| 倾泻入口 | 唯一 `WeaponHolder.dump_magazine(origin, aim_dir)`，内部只能调 `_fire_gun()`；⛔ 手搓 `BulletSpawner` 参数 |
| 后坐力 | 只能加进移动目标向量（与 lunge 同通道）；⛔ 直接写 `velocity`（会被下一帧覆盖） |
| 老虎机数值 | 符号数/倍率/名称只在 `GameController.SLOT_SYMBOL_COUNT` / `SLOT_MULTS` / `SLOT_SYMBOL_NAMES`；⛔ UI 里再写一份倍率 |
| 老虎机结算 | 只在 `play_slot_machine()`；界面读 `last_slot_result["symbols"|"mult"|"payout"]`，⛔ 自己抽随机/算钱 |
| 符号美术 | 只有 `SlotScreen.draw_symbol(ci, c, sym, k)` 一份；新符号必须同时接上 `Legend` 与 `Strip` |
| 测试 | 新的金币守恒断言用"实付 − 押注"，⛔ 不要写死 ±bet（中奖会 +payout） |
''')
ins_before('.team/NIGHT_QUESTIONS.md', '## 三、', Q100)
print('docs written')
