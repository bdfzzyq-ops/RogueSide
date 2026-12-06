> **本卡已瘦身（2026-10-17）**：正文只留「职责卡 / 对外需求 / 最近 240 行」。
> 1 段历史全文在 `code3.archive.md`（**未删**）。
> 取旧结论：`grep -n "<关键词>" code3.archive.md` → 按行号 read offset/limit，**别整文件读**。


> **本卡已瘦身**：正文=## 索引 · 已归档段落（行号 = archive.md 内该段标 + ## 职责卡（常驻） + ## 一、task-62：`DamageKind` 其余四类（`ME + ## 三、task-76：数据层补 `set_forged`（`De + ## 四、`task-74`：百分比减伤通道 + (C) 累积小数池 + ## 五、材料率 `D-159`（**已交付**）+ `task-7；历史 1 段全文在 `code3.archive.md`，用时先 grep 别整读。

## 索引 · 已归档段（行号 = 归档文件内该段标题所在行）

- ## 最近交付（自动保留，旧交付见上方索引） → `code3.archive.md:7`

---

## 索引 · 已归档段落（行号 = archive.md 内该段标题所在行）

- ## 二、task-66：锻造件参与套装计数（`Design/05-005` 的 **E56 读法 B** + **E66 机制 A**）· 2026-10-16 → `archive.md:7`

---


###职责卡（常驻）

# `.team/roles/code3.md` —— 程序侧（`code3` 会话）职责卡与交付留档

> **性质**：本文件是 **`code3`**（程序侧第三个会话，与 `code` / `code2` 同角色、不同写作用域）的对外留档。
> 写入范围由组长在任务里划定（例如 `task-62` = `scripts/combat/**` · `scripts/actors/**` · `scripts/components/**` ·
> `tests/groups/g06_anim_terrain.gd` · `.team/roles/code3.md`）。
> ⚠ 历史 `code3` 的交付散落在 `.team/roles/code.md`（同一进程的接力记录，属 `code` 的文件）⇒ **不要再写那边**，本文件从 `task-62` 起独立。
> 格式照 `.team/roles/code.md`：**中文、追加式、结论带日期与出处（文件 + 行号）、数字必须绑 SHA256**。

---



###一、task-62：`DamageKind` 其余四类（`MELEE` / `TRAP` / `EXPLOSION` / `DOT`）的**消费点**


> **来源**：组长派活 `task-62`（用户指令「**直接开始做第一大关！**」）。
> **上游事实源**：`Design/01-战斗与手感.md` **01-006**（`E11` / `E47`，唯一事实源）+ `Design/14-第一大关敌人规格.md §9.1~9.4`。
> **背景**：`task-47`（`Design/14 §9.3`）只贯通了 `LASER`（不可消）+ `PROJECTILE_INTERCEPTABLE`（可击落）；其余 4 类**只有枚举值与配置行**。

### 1.1 结果（原样文字）

| 跑法 | 结果 | 日志 |
| --- | --- | --- |
| `--import`（新增 `class_name` ⇒ 必须先扫一次，`D-38`） | `EXIT=0`；`.godot/global_script_class_cache.cfg` 出现 `DotSource` / `Explosion` | `.team/tools/_code3_t62_import.log` |
| `--check-only`（10 个改过的 `.gd` 逐个） | **10/10 `EXIT=0`**；只有已知假报 `Identifier not found: App`（`--script` 通道不注册 autoload）；**`Parse Error` = 0 · `Could not find type` = 0** | `.team/tools/_code3_t62_chk_1..10.log` |
| 本组 `--group=g06_anim_terrain` | **`检查 281 项，失败 0 项` / `RESULT: PASS` / 退出码 `0` / `SCRIPT ERROR` = 0**（起点 `检查 268` ⇒ **+13 项**） | `.team/tools/_code3_t62_g06.log` |
| 回归 `--group=g01_move_aim_shoot`（近战消敌方子弹地基） | **`检查 25 项，失败 0 项` / `PASS` / 退出码 `0`** | `.team/tools/_code3_t62_g01.log` |
| 回归 `--group=g09_shop_boss_waves`（`LASER` / 可击落地基） | **`检查 163 项，失败 0 项` / `PASS` / 退出码 `0`** | `.team/tools/_code3_t62_g09.log` |
| **负向实验（源码变异）** | **`检查 281 项，失败 5 项` / `RESULT: FAIL` / 退出码 `1`**（5 条**全是本轮新加的负向判据**） | `.team/tools/_code3_t62_g06_neg.log` |
| 还原后复跑 | **`检查 281 项，失败 0 项` / `PASS` / 退出码 `0` / `SCRIPT ERROR` = 0** | `.team/tools/_code3_t62_g06_restore.log` |

**纪律**：全程 **headless 单实例、顺序执行**；输出一律 `*>` 直写日志**不过管道**；本机另有一个**非测试**的窗口实例
（`Godot.exe --path D:\Project\Game`，窗口标题 `RogueSide (DEBUG)`，pid 102960）在我开工前就在跑 —— **未动它**（不是我的进程）。

### 1.2 ⭐ 逐类三列对账：**规格值 → 代码常量/函数 → 断言名**

> 行号 = 本轮改后行号。`01-006` = `Design/01-战斗与手感.md`；`§9.x` = `Design/14-第一大关敌人规格.md`。

| # | 规格值（出处） | 代码常量 / 函数（落点） | 断言名（`g06`） |
| --- | --- | --- | --- |
| ① | **`MELEE=0`**：挥砍/戳刺/**含冲撞**；可消 ❌ / 减伤 ✅（`01-006:765-772` · `§9.1:601` · 待定项② `01-006:791,797`） | `DamageKind.Kind.MELEE`（`scripts/combat/damage_kind.gd:29`）+ `TABLE`（`:47-50`：`can_be_intercepted=false` / `damage_reduction_eligible=true`） | `DK-MELEE ①a`（声明）· `①b`（真实链路） |
| ② | **类型由攻击方声明**（`01-006:799` / 待定项④ `:806` / 做法 `:811`） | `player.gd:1214`（`melee_hitbox.damage_kind = DamageKind.Kind.MELEE`）· `enemy_melee.gd:46`（`attack_hitbox.damage_kind = ...MELEE`）· 转发 `hitbox.gd:81` · 默认 **`-1` = 未声明**（`hitbox.gd:28`、`hurtbox.gd:58`，⛔ 不借 `MELEE` 当默认，`§9.1:610` / `D-101`③） | `DK-MELEE ①a`（读 `Hitbox.damage_kind` 与其默认 `-1` 的对照） |
| ③ | **可击落 = 唯一可被消**（`01-006:768,775`；`§9.1:602`） | `TABLE`（`damage_kind.gd:51-54`）+ `can_be_intercepted()`（`:90-91`，未知一律 `false`）+ 闸门 `player.gd:1328` + 敌人子弹声明 `bullet.gd:88` | 既有地基（本轮未动、仍绿）：`g01` 25/0 · `g09` 163/0 |
| ④ | **`TRAP` = 唯一不受减伤**（`01-006:770,778-781`；`§9.1:604`） | `TABLE`（`:59-62`：`damage_reduction_eligible=false`）+ `damage_reduction_eligible()`（`:95-96`）+ **唯一消费点** `apply_reduction()`（`:111-115`，`TRAP` ⇒ `cut=0` ⇒ 原样）+ 值来源 `hurtbox.gd:38 damage_reduction` + 调用点 `hurtbox.gd:97` | `DK-TRAP ②a`（同一击 `MELEE` 减 3 / `TRAP` 不减）· `②b`（负向：差值必须非 0）· `②c`（表驱动 6 类 + `-1`/`99` 保守 + 负减伤不加伤） |
| ⑤ | **管线顺序**：`攻击方声明 → 消弹幕判定 → 减伤判定 → Health.take_damage()`（`01-006:812-813`；`§9.2:614-619`） | `hurtbox.gd:93-104 apply_damage()` = **唯一结算出口**（减伤在**进** `take_damage()` **之前**做完）；五条入口全部经它：近战 `hitbox.gd:81` · 弹丸 `bullet.gd:140` · 光束 `laser_beam.gd:120`（**本轮由直连 `health.take_damage()` 改道**）· DOT `dot_source.gd:108` · 爆炸 `explosion.gd:64`；⛔ `Health.take_damage()` 签名**一字未改**（`health.gd:65`） | `DK-MELEE ①b`（`last_damage_kind` == 声明值）+ 全部 `DK-*` 负向（②b/③c/④d） |
| ⑥ | **`EXPLOSION` = 范围伤害**（`01-006:771`；`§9.1:605`） | `Explosion.apply()`（`scripts/combat/explosion.gd:32`，组拿候选 + **碰撞层**过滤）· `Explosion.apply_to()`（`:50`，纯几何 + 结算）· `:64` 显式带 `DamageKind.Kind.EXPLOSION` | `DK-EXPLOSION ③a`（`radius=100`：40px 中 / 200px 不中 + 类型/伤害）· `③b`（负向：`radius=10` ⇒ 0 命中）· `③c`（负向：`EXPLOSION` 实收 12−4=8 / 标成 `TRAP` ⇒ 12） |
| ⑦ | **`DOT`（中毒/灼烧）同源刷新、不叠层**（`01-006:772,800`；`§9.1:606`） | `DotSource.apply_to()`（`scripts/combat/dot_source.gd:54`，同 `source_key` ⇒ 返回旧实例）· `refresh()`（`:76`，重置跳数与计时）· **跳结算** `_process()`（`:92`，`while` 补跳 ⇒ 不随帧率漂）· `:108` 显式带 `DOT` | `DK-DOT ④a`（载体/类型/挂载点）· `④b`（3 跳 × 0.05s ⇒ 真扣 3 次 + 跳满自释放）· `④c`（同 key 返回同一实例、实例数 1、跳数被刷新）· `④d`（负向：`DOT` 实收 3−2=1 / 标成 `TRAP` ⇒ 3）· `④e`（边界：不可消 ≠ 可消） |
| ⑧ | **陷阱必须独立于 `Hitbox`/`Hurtbox` 链（环境触发）**（`01-006:815`）+ **第一大关无陷阱/爆炸/毒源**（`§9.3:626,629`）⇒ 只打通路径、⛔ 不造假实体 | 陷阱不走"判定帧 activate/deactivate"：入口是**公开的** `hurtbox.apply_damage(...)` / `receive_hit(...)`，将来环境触发器直接调；`damage_reduction` **默认 `0`**，全工程**唯一写入者是测试**（见 §1.3）⇒ **零玩法漂移** | `DK-TRAP ②a/②b/②c`（用受击框入口，不依赖任何关卡实体） |

### 1.3 ⭐ 负向实验（源码变异，证明"判据不是摆设"）

> 目的：`§9.4:636`（`D-98`⑤）—— **字段接对了但消费点没接，断言照样绿** ⇒ 必须证明"把消费点改坏，断言会红"。

- **变异 A**：`scripts/combat/hurtbox.gd:97` 把 `DamageKind.apply_reduction(damage_kind, amount, damage_reduction)` 改成 `amount - damage_reduction`（**故意忽略类型**）。
- **变异 B**：`scripts/combat/hitbox.gd:81` 把转发的 `damage_kind` 改成 `-1`（**故意不转发类型**）。
- **结果**：`检查 281 项，失败 5 项` / `RESULT: FAIL` / 退出码 `1`；**无一条既有断言被误伤**（说明这两处变异只打在本轮新增的消费点上）：

| 变红的断言 | 变异后的实测（原文摘录） |
| --- | --- |
| `DK-MELEE ①b` | `last_damage_kind = -1`（≠ 声明的 `MELEE=0`） |
| `DK-TRAP ②a` | `MELEE` 原始 **6** ⇒ 实收 **3**；`TRAP` 原始 **6** ⇒ 实收 **3**（"一点没减"变假） |
| `DK-TRAP ②b` | `MELEE` 与 `TRAP` 实收差 **0** 点（3 vs 3） |
| `DK-EXPLOSION ③c` | `EXPLOSION` 实收 **8**；同击标成 `TRAP` 实收 **8**（应为 12），差 **0** 点 |
| `DK-DOT ④d` | `DOT` 每跳原始 **3** ⇒ 实收 **1**；同跳标成 `TRAP` 实收 **1**（应为 3） |

- **还原**：两文件从 `.team/tools/_t62_neg_backup/` 原样拷回 ⇒ `hitbox.gd` **`8EEA83BFBEA53318`** · `hurtbox.gd` **`501ADE21AAB5B7E8`**
  （与变异前逐位一致）· 文件内**无 `NEG-EXP` 残留标记** · 复跑 **281/0/PASS/退出码 0**。

### 1.4 `damage_reduction` 的写入者审计（证明零玩法漂移）

全工程 `damage_reduction\s*=` 命中 **11 处，全部在 `tests/groups/g06_anim_terrain.gd`**（`g06:64,88,132,139,167,177,181,214` = 赋值；其余为断言文案）。
⇒ 游戏内该字段**恒为 `0`**，`apply_reduction()` 对既有 5 类返回 `maxi(amount-0,0) == amount` ⇒ **与 `task-47` 之后逐位一致**。
⚠ `Loadout.armor_flat` 至今**只有产出没有消费点** ⇒ 将来接减伤装备时**只写这一个字段**（`hurtbox.gd:31-38` 已写明，⛔ 不许另开第二条链路）。

### 1.5 SHA256 前 16 位（本轮交付态）

| 文件 | SHA256[:16] |
| --- | --- |
| `scripts/combat/damage_kind.gd` | `16BECF5CBD5C8594` |
| `scripts/combat/hurtbox.gd` | `501ADE21AAB5B7E8` |
| `scripts/combat/hitbox.gd` | `8EEA83BFBEA53318` |
| `scripts/combat/bullet.gd` | `29394F3C8EC5DD43` |
| `scripts/combat/laser_beam.gd` | `A4018ADB22DD2418` |
| `scripts/combat/dot_source.gd` **（新）** | `19DA55A34CE14FEA` |
| `scripts/combat/explosion.gd` **（新）** | `B6B8F5D42C6816B7` |
| `scripts/actors/player.gd` | `2ADDB3AB183DF10A` |
| `scripts/actors/enemy_melee.gd` | `B6399BCD8A1436A3` |
| `tests/groups/g06_anim_terrain.gd` | `A09B19F49686BA57` |

### 1.6 对外需求（给设计 / 组长）

1. **⚠ `Design/14 §9.3`（`:621-632`）已过期**：它还写着「减伤判定 ❌ 本轮不做」「陷阱/爆炸/DOT 实现 ❌ 不做」，
   而 `task-62` 已把**四类的消费点**落地（`MELEE` 显式声明 · `TRAP` 跳过减伤 · `EXPLOSION` 范围结算 · `DOT` 跳结算）。
   `Design/01-006:760` 的「状态：💡 想法（实现未开始）」同样过期。**请设计侧回写**（我不动 `Design/`）。
2. **数值缺口（⬜ 待设计给）**：本类**没有一点自拍数值** —— `EXPLOSION` 的半径/伤害/上抛、`DOT` 的每跳伤害/跳数/间隔、
   `TRAP` 的伤害**全部由调用方传入**。第一大关要真用它们，需要**爆炸源 / 毒源 / 陷阱源**的关卡规格（谁、在哪、多少）。
3. **⬜ 规格未定项（已在代码注释登记）**：减伤后**是否至少留 1 点**（现取"严格相减、下限 0"，`damage_kind.gd:108-110`）。
4. **⬜ `hit_<kind>` 按类型取音**（`Design/18 §4`）仍未做；`Explosion`/`DotSource` 目前**不放专属音/特效**
   （DOT 故意不放命中特效与 `hit` 音：每跳都放会糊屏并与 `Sfx` 同帧节流打架，`dot_source.gd:90-91`）。

---



###三、task-76：数据层补 `set_forged`（`Design/05-005` E66 + `Design/05-007 §6.2`）· 2026-10-16

> **来源**：组长派活 `task-76`（我 `task-66` 报出的数据层缺口）。**写作用域**：`scripts/data/**` · `tests/groups/g10_wiring_loot.gd`。
> **缺口**：`task-66` 的机制 A 用 `Loadout.FORGED_SET_ID = "set_forged"` 判档，但 `ArmorSet.builtin()` 里**没有**这套 ⇒
> `scripts/ui/inventory_screen.gd:567-568`（`s.display_name if s != null else String(set_id)`）会把**裸 id** 当显示名印出来。

### 3.1 改法（`scripts/data/armor_set.gd`）

```gdscript
out.append(_make("set_forged", "锻造", {
	4: {"stats": {}, "effect_id": ""},
}))
```

- `id` 用**字面量** `"set_forged"`：数据层**不反向依赖** `components/`（`Loadout` 是 `class_name`，但分层上 data 不该认它）⇒ 由 `g10` 的断言钉"两边相等"。
- 显示名 **「锻造」**（`05-007 §6.2:825` 指定，⛔ 不是裸 id）。
- `tiers` **只写 4 档**（E66 硬约束：无 2 / 6 件档；8 / 13 更是非法结构）。文件头注释补了这条例外。
- ⚠⚠ **`stats` 保持空表**（见 3.4 的规格冲突）：`05-007 §6.2:825` 已给出 `{"damage_reduction_percent": 15.0}`，
  但它要等百分比减伤通道（`task-74`）才有消费点（现 `damage_reduction_percent` 在 `scripts/**` 消费点 = **0**）；
  现在写进去只是死数据，且会让 `task-66` 的 ④b 断言变红。

### 3.2 断言（`tests/groups/g10_wiring_loot.gd::_test_forged_set_data()`，**新增 9 条**）

① `builtin()` 里有 `id == Loadout.FORGED_SET_ID` 的套装（红时 `return`，不连锁报错）· ② `tiers` **只写 4 档**（`size()==1` 且只有键 4）·
③ 显示名**非空且 != 裸 id**（`inventory_screen.gd:568` 的兜底分支不再被走到）· ③ 显示名 == **「锻造」**（§6.2）·
③ 界面读名路径（`loadout.sets.get("set_forged").display_name`）· ④ 4 件锻造件 ⇒ 4 档**且走数据层分支**（`sets.get(fsid) != null`）·
⑤ ⭐ **行为等价**：4 件生效时 `tier_stats()` 仍为空（`stats` 缺省 + 回退表仍空）· ⑥ **隔离**：先锋 / 疾行档位表原样、总套数 **3** ·
⑦ **E66 兜底**：内存里给数据层塞一个 9 档 ⇒ `active_tiers()` **仍只给 4 档**（不改文件，`builtin()` 每次返回新实例 ⇒ 零副作用）。

**⚠ 迁移项（1 条）**：`task-66` 的用例里那条前提断言原来是"数据层**尚无**锻造套"（`not lo.sets.has(fsid)`）——
本任务正好把它**变假**。已按新事实改写为"锻造套是**独立池**（id 与先锋/疾行都不同）**且数据层已有**这套"（**判据条数不变**，只换前提的真值方向）。

### 3.3 验证

| 阶段 | 目标 | 结果 | 日志 |
| --- | --- | --- | --- |
| 语法 | `--check-only --script res://scripts/data/armor_set.gd` | EXIT **0** | `_code3_t76_chk_set.log` |
| 语法 | `--check-only --script res://tests/groups/g10_wiring_loot.gd` | **`Parse Error` 0**（只有已知假报 `Identifier not found: App`） | `_code3_t76_chk_g10.log` |
| 本组 | `-- --group=g10_wiring_loot` | **检查 444 / 失败 0 / `RESULT: PASS` / 退出码 0 / `SCRIPT ERROR` 0**（起点 435 ⇒ **+9**） | `_code3_t76_g10.log` |
| 回归 | `-- --group=g07_items_inventory` | **64 / 0 / PASS / 退出码 0** | `_code3_t76_g07.log` |
| 回归 | `-- --group=g04_visual_height` | **41 / 0 / PASS / 退出码 0** | `_code3_t76_g04.log` |
| 还原复跑 | `-- --group=g10_wiring_loot` | **444 / 0 / PASS / 退出码 0 / `SCRIPT ERROR` 0** | `_code3_t76_g10b.log` |

⛔ 本轮**不跑全量**（组长 2026-10-16 新规：全量只在冻结后由组长跑）。

### 3.4 负向实验 + 还原

| 变异 | 改法 | 结果 | 红的断言 |
| --- | --- | --- | --- |
| **A：id 写错** | `"set_forged"` → `"set_forged_typo"` | **436 / 失败 2 / FAIL / 退出码 1** | **①**（`ids=["set_vanguard","set_striker","set_forged_typo"]`）+ 迁移后的**前提**；①红后 `return` ⇒ 检查数 436 < 444 |
| **B：档位写错** | `tiers` 键 `4` → `9` | **444 / 失败 1 / FAIL / 退出码 1** | **②**（`[9]`）；⚠ ④/⑤/⑦ 仍绿 ⇒ E66 的第二道闸门（`Loadout.active_tiers()` 只判 4 档）确实兜底 |

- **还原**：从 `.team/tools/_t76_neg_backup/armor_set.gd` 拷回 ⇒ SHA256[:16] = **`404029C6F45B76F8`**（与变异前**逐位一致**）· `NEG-EXP`/`typo` 残留 **0** · 复跑 444/0。

### 3.5 交付态 SHA256[:16]

| 文件 | SHA256[:16] |
| --- | --- |
| `scripts/data/armor_set.gd` | `404029C6F45B76F8` |
| `tests/groups/g10_wiring_loot.gd` | `F1041A5F1DACB803` |
| `scripts/components/loadout.gd`（`task-66` 交付态，**本任务未动**） | `B983B50519A4DEF2` |

> ⚠ 上表哈希取自落盘后的 `Get-FileHash`；若同组其它任务随后改过同一文件，**以最新一次为准**。

### 3.6 规格冲突（已上报组长，等裁决）

`Design/05-007 §6.2:825` 的落点是**带数值**的：`_make(FORGED_SET_ID, "锻造", { 4: {"stats": {"damage_reduction_percent": 15.0}, "effect_id": ""} })`。
我按 `task-76` 契约（"stats 缺失时行为与现在等价"）**没有写那个 stats**，理由是它会① 制造无消费点的死数据、② 让 `task-66` 的 ④b 断言立刻变红。
⇒ 建议**把这一行值 + ④b 的迁移一起放进 `task-74`**（`05-007 §6.6②` 本来就要等通道）。组长若要求现在就写，改 1 行 + 迁移 1 条断言即可。

### 3.7 对外需求

1. **`05-007 §6.2:826` 要求**把 `scripts/components/loadout.gd` 里 `FORGED_TIER_STATS` 的 `TODO(Design/05-007 §5-⑥)` 改成"数值已拍板：−15%，见 `05-007 §6`" ——
   ⛔ `loadout.gd` **不在 `task-76` 写作用域**内（按纪律未动）。纯注释一行、判据不变；请组长点单（我可立刻改）或并入 `task-74`。
2. **铁匠生成器**：产出锻造件时**必须**同时写 `EquipmentData.set_id = "set_forged"` 与 `forged = true`（`loadout.gd:181` 已留 TODO）。
3. **`task-74` 落 `stats` 值时**记得同步迁移 `g10` 里 ④b「四件档属性仍留空」这条断言（否则必红）。

---



###四、`task-74`：百分比减伤通道 + (C) 累积小数池（`Design/05-007 §6`）· 2026-10-16

### 4.1 口径（照抄规格）

- **数值**：锻造套四件档 = **受到伤害 −15%**（`§6.2`，用户已拍板）。
- **算法（(C)）**：`§6.5-c` —— 每次结算 `pool += 有效伤害 × percent`；`cut = min(floor(pool), amount)`；`pool -= cut`；
  下限 0（`§6.5-a`：**不保底**，1 点伤害可被减成 0）。`percent == 0` ⇒ **池冻结**（既不攒也不花，`§6.6⑧`）。
- **顺序**（`§6.4`）：`① 类型闸门（`TRAP`/未知 ⇒ 两通道一起跳过且**不进池**）→ ② 百分比 → ③ 固定点数 → ④ 下限 0`。
- **归零时机**（`§6.3`）：**只有新开一局**；跨房间、换装备都**不**清零。

### 4.2 改法（口径 → 代码 → 位置）

| 口径 | 代码 | 文件 |
| --- | --- | --- |
| ① 类型闸门 + 未知类型保守 | `damage_reduction_eligible(kind)`（`TRAP` 唯一 `false`）；未知 ⇒ `false` | `scripts/combat/damage_kind.gd::apply_reduction()` |
| ② (C) 累积小数池 | `apply_reduction(kind, amount, flat := 0, percent := 0.0, pool := 0.0) -> Dictionary {"dealt","pool"}` | 同上 |
| 浮点量化（**必要一步**） | `new_pool = snappedf(new_pool, POOL_QUANTUM)`，`const POOL_QUANTUM := 0.000001` | 同上 |
| ③ 受击框吃小数 + 唯一出口 | `Hurtbox.damage_reduction_percent`（`@export`）/ `damage_reduction_pool`；`apply_damage()` 里 `var r := DamageKind.apply_reduction(...)` | `scripts/combat/hurtbox.gd` |
| 唯一写入者 | `player.gd::_apply_damage_reduction_percent(stat_value)` ⇒ `hurtbox.damage_reduction_percent = clampf(stat_value / 100.0, 0.0, 1.0)`；在 `_apply_loadout_stats()` 里**早于**「`bonus == _applied_max_health_bonus` 提前 return」调用 | `scripts/actors/player.gd` |
| 归零唯一时机 | `player.reset_damage_reduction_pool()`（新增） | `scripts/actors/player.gd` |
| **调用点（跨域一行）** | `game.gd::_start_run()` 里 `player.reset_damage_reduction_pool()` | `scripts/level/game.gd` ⚠ 见 4.7 |
| **落值（跨域一行）** | `set_forged` 4 档 `stats = {"damage_reduction_percent": 15.0}` | `scripts/data/armor_set.gd` ⚠ 见 4.7 |

**⭐ 浮点量化是必要的（实测，不是防御性代码）**：`§6.4` 的字面式子在二进制浮点下会掉链子 ——
`pool += 2 × 0.15` 累到 `0.9 + 0.3` 时得到 `0.9999999999999998` ⇒ `floor` 判 0 ⇒
`§6.5-c` 的逐次序列、`C == 30`、`承受 == 170`、终态池 `0.0` **全部落空**（实测字面版：2 点 ×100 ⇒ **C = 29 / 承受 171 / 池 ≈ 1.0**）。
`:163` 的量化只消 1e-15 级表示误差；真实池值恒为 `有效伤害 × percent` 的整数倍（本工程 = 0.15 的倍数）⇒ **不可能**把 0.1 误判成 1。

### 4.3 断言（`tests/groups/g06_anim_terrain.gd::_test_damage_reduction_pool()`，**新增 11 条**，`run_all()` 挂在 `_test_damage_kind_consumers()` 之后）

`RP-①` 3 件不生效（档位 0 / `percent` 0.00 / `stat` 0.0）· `RP-②` 4 件 ⇒ 档位 4 + `stats` 15.0 + 受击框 0.15（**走真实接线 `loadout.equip()`**，不是手写字段）·
`RP-③` **逐次序列**（2 点 ×10 = `[2,2,2,1,2,2,1,2,2,1]`，累计 3 点，终态池 0.0）· `RP-④` 长期性质（2 点 ×100 ⇒ C = 30 / 承受 170 / 守恒式 `|0.15S − C − P| = 0`）·
`RP-⑤` 下限 0（1 点 ×100 ⇒ 减 15 点、其中 15 次减成 0、承受 85）· `RP-⑥` `TRAP` 不进池（打 7 点 ⇒ 实收 7、池逐位不变；纯函数同款 + 未知类型）·
`RP-⑦` 两通道叠加顺序（`flat = 2` + `percent = 0.15` ⇒ 实收 0、池 0.30）· `RP-⑧a` 冻结（4 件 → 3 件 ⇒ 池 0.80 逐位不变）· `RP-⑧b` 解冻继续累加（0.80 + 0.30 ⇒ 减 1、池 0.10）·
`RP-⑧c` **跨房间不清池**（`room_index++` + `_build_room()` ⇒ 池 0.10）· `RP-⑧d` **新开一局 ⇒ 归零**（`main._start_run()` ⇒ 0.10 → 0.0）。

**迁移的旧断言（不许留旧口径保绿）**：
- `g10_wiring_loot.gd::_test_forged_set_counting()` ④「四件档属性仍留空」⇒ 拆成两条：**落值 = 15.0** + **走数据层分支（回退表 `FORGED_TIER_STATS` 仍空）**；
- 同文件 `_test_forged_set_data()` ⑤「行为等价 ⇒ `tier_stats()` 仍为空」⇒ **只**产出 `damage_reduction_percent: 15.0`；
- 两处文档注释（`task-76` 的"只补 id / 显示名 / 档位结构"）同步改写。
- ⚠ 顺手修了 `RP-③` 标签的 `%` 拼接 bug（原写法让 `%.4f` 原样打印）。

### 4.4 验证（数字 + 命令 + 日志）

| 项 | 命令 | 结果 |
| --- | --- | --- |
| `--check-only` | `--headless --check-only --script res://<f>` × 5 个改过的 `.gd` | **`Parse Error` 0 · `Could not find type` 0**（只剩 `--script` 通道不注册 autoload 的已知假报 `Identifier not found: App`）⇒ `_code3_t74b_chk_1..5.log` |
| **本组** | `res://tests/auto_test.tscn -- --group=g06_anim_terrain` | **检查 292 项 / 失败 0 / `RESULT: PASS` / 退出码 0 / `SCRIPT ERROR` 0**（原 281 ⇒ **+11**）⇒ `_code3_t74_final_g06_anim_terrain.log` |
| 回归 · Loadout/数据层 | `-- --group=g10_wiring_loot` | **445 / 0 / PASS / 退出码 0**（`task-76` 后 444 ⇒ 迁移 +1）⇒ `_code3_t74_final_g10_wiring_loot.log` |
| 回归 · 近战/消弹幕 | `-- --group=g01_move_aim_shoot` | **25 / 0 / PASS / 退出码 0** |
| 回归 · LASER/DamageKind | `-- --group=g09_shop_boss_waves` | **163 / 0 / PASS / 退出码 0** |
| 回归 · 道具/背包 | `-- --group=g07_items_inventory` | **64 / 0 / PASS / 退出码 0** |

⚠ **全量由组长在冻结后跑**（组长 21:xx 的口径：运行槽纪律）；我**没有**跑全量。

### 4.5 负向实验（源码变异 → 必须红 → 逐字还原）

| 变异 | 改法 | 结果 | 红的断言 |
| --- | --- | --- | --- |
| **A：`floor` → `round`** | `pct_cut = mini(int(round(new_pool)), amount)` | **292 / 失败 1 / FAIL / 退出码 1** | **仅 `RP-③`**（实收 `[2,1,2,2,1,2,2,2,1,2]` ≠ 规格）⇒ `_code3_t74_negA_round.log` |
| **B：`TRAP` 也进池** | 闸门 `if not damage_reduction_eligible(kind)` → `... and kind != Kind.TRAP` | **292 / 失败 6 / FAIL / 退出码 1** | `RP-⑥` + `task-62` 的 **5 条**（`DK-TRAP ②a/②b/②c`、`DK-EXPLOSION ③c`、`DK-DOT ④d`）⇒ 跨任务交叉覆盖成立 |
| **C：去掉每局归零** | `game.gd` 里注释掉 `player.reset_damage_reduction_pool()` | **292 / 失败 1 / FAIL / 退出码 1** | **仅 `RP-⑧d`**（0.1000 → 0.1000）⇒ `_code3_t74_negC_noreset.log` |

⚠ **A 的实测结论与 `task-74` 契约的预测不同（重要，别按契约写报告）**：契约写"把 `floor` 改成 `round` ⇒ **长期性质**必红"，
但实测 **`RP-④` 长期性质仍然绿、只有 `RP-③` 逐次序列红** —— 原因是 `round` 同样**守恒**（`C` 只与"进了多少百分点"有关，
池被夹在 `(-1, 1)` 内 ⇒ 100 次后 `C` 仍是 30、终态池仍是 0.0）⇒ **长期性质这条断言对 `floor`/`round` 之分没有鉴别力**，
真正有鉴别力的是**逐次序列**（`§6.6 ③`）。这正是 `D-98⑤`"判据要能区分"的一个反例，已如实登记。

**还原**：三次变异均从 `.team/tools/_t74_neg_backup/` 拷回 ⇒
`damage_kind.gd` = **`6EEE9FF248281256`**、`game.gd` = **`1BA2DE1B7A904D95`**（与变异前**逐位一致**）·
`NEG-EXP` / `round(` / `kind != Kind.TRAP` 残留 **0** · 还原后复跑本组 **292 / 0 / PASS / 退出码 0**。

### 4.6 交付态 SHA256[:16]

| 文件 | SHA256[:16] | 备注 |
| --- | --- | --- |
| `scripts/combat/damage_kind.gd` | `6EEE9FF248281256` | `apply_reduction` + `POOL_QUANTUM` |
| `scripts/combat/hurtbox.gd` | `56045A1367AC4D5F` | `damage_reduction_percent` / `damage_reduction_pool` |
| `scripts/actors/player.gd` | `3F3379AD64FAC59E` | 唯一写入者 + `reset_damage_reduction_pool()` |
| `scripts/level/game.gd` | `1BA2DE1B7A904D95` | ⚠ 跨域一行（见 4.7） |
| `scripts/data/armor_set.gd` | `5C48F87FDAAF8215` | ⚠ 跨域一行落值（见 4.7） |
| `tests/groups/g06_anim_terrain.gd` | `6DB267E85452A6D2` | 新增 11 条 |
| `tests/groups/g10_wiring_loot.gd` | `EDDC5B373CCE2FDC` | ④⑤ 迁移 |

> 取哈希时的 `Get-Process Godot*` = **0**（单实例纪律：全程未并行）。

### 4.7 对外需求 / 需裁决

1. **⚠ 两处跨域一行改动是我加的，请组长复核归属**（`task-74` 契约的写作用域是
   `scripts/combat/**` · `scripts/actors/player.gd` · `tests/groups/g06_*.gd`，**不含** `scripts/data/**` 与 `scripts/level/game.gd`）：
   - `scripts/data/armor_set.gd`：`task-76` 的落盘注释里**本来就写着**"落值请与 `task-74` 一起做（一行）"（组长当时回复 ✅ 并把"谁来加"列为问题）；
   - `scripts/level/game.gd`：组长问过"这一行谁来加（**你冻结时加** / 授权我在你的窗口内加）"⇒ 我按**前一个选项**加了这一行，
     位置在 `_start_run()` 的"装备/背包复位"组之后，**注释里写明了**这是 `task-74` 的接线点。
   - ⚠ `game.gd` 同时在 `code2` 的 `task-67`（Boss/BGM，写作用域 `scripts`）范围内 ⇒ 若 `code2` 后续整文件重写该区域，**请以我这一行的语义为准**（`reset_damage_reduction_pool()` 必须在 `_start_run()` 里）。
2. **`scripts/components/loadout.gd` 的 `FORGED_TIER_STATS` 仍是空表**：它是**回退表**（数据层有套 ⇒ 走数据层），⛔ 不需要填值；
   但 `task-76` 留的 `TODO(Design/05-007 §5-⑥)` 注释已过期（数值已拍板 = −15%）⇒ **纯注释一行**，我不在写作用域内，请组长点单。
3. **设计侧**：`Design/05-007 §6.6` 的验收口径若包含"长期性质对 `floor`/`round` 有鉴别力"，请按 4.5 的实测修正（真正有鉴别力的是逐次序列）。
4. **`damage_kind.gd` 头部注释**里 `§6.4` 的式子已按"必须量化"改写（含实测数据）。

---



###五、材料率 `D-159`（**已交付**）+ `task-78` 实现计划（待运行槽/冻结放开）· 2026-10-17

### 5.1 材料产出率 `5/13 → 10/17`（`D-159`，用户 2026-10-17 追认）✅ 已落盘并验证

**规则**：`material_count_for_kills(k) = floor(k × 10 / 17)`（整数除法）⇒ **4/8/17/26 ⇒ 2/4/10/15**；
一关 **17 杀**（`D-158` 4/4/9）⇒ **恰好 10 个** ⇒ 按"材料 2/件"**正好锻 5 件**（`E36` 成立）；逐房差分（4/4/9）= **2 / 2 / 6**。

**改了哪些行（按文件）**
| 文件 | 位置 | 改动 |
| --- | --- | --- |
| `scripts/data/loot_library.gd` | `MATERIAL_NORMAL_NUM` / `MATERIAL_NORMAL_DEN` 两行 | `5` → **`10`**；`13` → **`17`** |
| 同上 | 两常量上方注释 | 规则写成 `floor(kills × 10 / 17)`、例子 **2/4/10/15**、依据 **`D-159`** |
| 同上 | `MATERIAL_NORMAL` 上方那段（原"每 13 只掉 5 个 / 一关 26 只恰好 10 个"） | 改成"**每 17 只掉 10 个** / 一关 **17 只**恰好 10 个 / 逐房差分 2-2-6 / 正好锻 5 件" |
| 同上 | §③ 内容规则头部注释 | "材料改'每 13 只 5 个'" → "**每 17 只 10 个**（`D-159`）" |
| 同上 | `material_count_for_kills` 上方注释 | 浮点例子 `17×5/13 = 6.538…` → `17×10/17 = 10.0` |
| `scripts/level/game.gd` | `_on_enemy_died()` 里的材料注释 | "每 13 只掉 5 个" → "**每 17 只掉 10 个**（`D-159`）" |
| 同上 | `drop_loot()` ① 段注释 | 双计例子 "26 只 → 26+10=36" → "**17 只 → 17+10=27**，一关该恰好 10" |
| `tests/groups/g10_wiring_loot.gd` | 材料钉子断言（含打印参数） | 期望 `1/3/6/10` → **`2/4/10/15`** |
| 同上 | 差分自洽断言 | 前 4 只差分和 `== 1` → **`== 2`**；`material_count_for_kills(26) == 10` → **`(17) == 10`** |
| 同上 | 端到端 ① 段（真实链路） | 26 只 → **17 只**；金币区间 `[26,78]` → **`[17,51]`**；前提断言 26 → **17**；材料**恰好 10 保留**；"每只 1 个（26）/双计（36）" → **17 / 27** |
| 同上 | ② 段（每杀产出率采样）注释 | 加一段**留档**：本段量的是每杀概率（本轮一位没动）⇒ 判据不变；`D-158` 后一关 = 17 只 ⇒ 同一套率的"一关期望"= 52×17/26 ≈ 34 金 |
| 同上 | `_drain_auto_loot()` 文档注释 | "26 个金币 + 10 个材料" → "一关 **17 个金币 + 10 个材料**" |

**验证（命令 + 数字）**
- `--check-only`（改动过的 3 个 `.gd`）⇒ **无 `Parse Error`**（只有已知假报 `Identifier not found: App`：`--script` 通道不注册 autoload）。日志 `.team/tools/_c3_rate_check.log`。
- `--group=g09_shop_boss_waves` ⇒ **检查 163 项 / 失败 0 / PASS / 退出码 0 / `SCRIPT ERROR` = 0**（`.team/tools/_c3_rate_g09.log`）。
- `--group=g10_wiring_loot` ⇒ **检查 445 项 / 失败 0 / PASS / 退出码 0 / `SCRIPT ERROR` = 0**（`.team/tools/_c3_rate_g10.log`）。
- ⛔ **全量没跑**（组长：全量只由组长在冻结时跑；我那次 `_c3_rate_full.log` 撞上 `code2` 正在写 `g13_boss.gd` ⇒ 读到半截文件 ⇒ 卡死，**已由组长杀掉，与本改动无关**）。
- **材料率负向变异**（`MATERIAL_NORMAL_NUM/DEN` 临时改回 `5/13`）⇒ `g10` **检查 445 / 失败 4 / RESULT: FAIL**，红的正是 4 条 `D-159` 迁移判据（日志 `.team/tools/_c3_rate_neg_g10.log`）：
  - `⭐[task-19 / D-159 迁移] 材料每 17 只 10 个 … 2/4/10/15` → 实得 **1/3/6/10**
  - `[task-19 / D-159 迁移] 材料差分自洽 …` → `k1..k4 差分和=1`
  - `⭐[task-19 ① / D-159 迁移] 材料恰好 10（floor(17 × 10 / 17)）` → 实得 **6**
  - `⭐[task-19 ① / D-159 迁移] 材料既不是「每只 1 个」也不是双计` → 实得 **6**
  ⚠ **`g09` 不吃这条负向**（它对材料一个断言都没有 —— grep 0 命中）⇒ 该负向只对 `g10` 有鉴别力。
- **逐字还原证据**：`.team/tools/_c3_restore_compare.log` ⇒ 备份 `.team/tools/_c3_rate_backup/loot_library.gd` vs 现行 `scripts/data/loot_library.gd`：`BACKUP_SHA16 = LIVE_SHA16 = 2A0EC6CC8EBC981E`、`Compare-Object DIFF_COUNT=0`、`<无差异：逐行相同>`；还原后复跑 `g10` ⇒ **445 / 0 / PASS / 退出码 0 / `SCRIPT ERROR` = 0**（`.team/tools/_c3_rate_restore_g10.log`）。

**⛔ 明确**未做**（`== 26 → 17` 那类）**：`g09` 的逐型加总 `15/7/2/2 = 26`、`table.size() == 10`、`wave_count_for(0..3)` 之和 —— 这些是**房数**迁移（4 房 → 3 房），属 `task-78` 本体：现在代码仍是 4 个战斗房（`level1.gd` 无 `room_types`、`game.gd` 仍 `for ri in 4`）⇒ **现在改成 17 会让 `g09` 变红**（组长已核实并撤回了那条要求）。

### 5.2 `task-78` 本体实现计划（休息层 + 三设施同房；**按 `Design/27` v2，尚未开工**）

> 触发：`D-158`（第 1 关 5 间 = 0/1/2 战斗 · **3 休息层** · 4 BOSS）+ `D-159`（材料 10/17 ⇒ 17 杀 = 10 材料 = 能锻 5 件）。
> 本计划**只报函数名/文件名，不报行号**（规格 §1.3 的写法；行号会漂）。

**A. 数据层（新增 1 个文件、改 2 个文件各 1~2 处）**
- 新增 `scripts/data/room_type.gd`：`class_name RoomType extends RefCounted`，`enum Kind { COMBAT, REST, BOSS }`（⛔ v1 的 `REWARD`/`FORGE` 已删），`static func name_of(kind)`、`static func is_combat(kind)`。⛔ **不做** `combat_ordinal()` / `combat_room_count()`。
- `scripts/data/level_def.gd`：新增 `room_types: Array[int]`（缺省/越界 ⇒ `COMBAT`）+ `func room_kind(room_index) -> int`；`clone()` **逐字段复制 `room_types`**（否则 g11 的"改一字段就红"钉不住）。
- `scripts/data/level1.gd`：**只加一个字段** `room_types = [COMBAT, COMBAT, COMBAT, REST, BOSS]`；⚠ `boss_room_index = 4` 与 `room_links = [1,2,3,4]` **一字不改**。
- ⛔ 不动：`wave_count_for()` / `wave_size_for()` 的输入语义与公式（仍 `clampi(2 + i / 2, 2, 3)`，传 `room_index`）。

**B. `game.gd` 分片声明（⭐ 请组长据此确认不撞车）**
我**只**改下面这些（其余一律不碰）：
| 函数 | 改动 |
| --- | --- |
| `_build_room()` | 开头按 `room_kind()` 分派：`REST` ⇒ `_build_rest_room()` 并 return；非休息层若 `in_shop_room` ⇒ 清商店状态（见下"与规格的一处偏差"） |
| `_build_rest_room()`（**新增**） | `_clear_room()` → `_build_walls()` → `_build_pillars()` → `floor_node.set_stage(current_stage())` + `setup(...)` → `_rebuild_obstacle_visuals()` → 玩家放 `(arena_size.x * 0.18, arena_size.y * 0.5)` → `player.reset_for_new_room()` → `enter_shop_room()`（复用）→ 放 3 个 `Interactable` → `enemies_alive = 0` → `hud.update_hud(...)`（含 HUD 文案 `休息层：商人 / 铁匠 / 奖励箱`）→ `Bgm.play_key(&"shop")` → `_open_doors(true)` |
| `_spawn_enemies(pillars)` | **只加一个早退分支**：`room_kind(room_index) != COMBAT`（且不是 Boss 房）⇒ `return`；**Boss 判定保持既有 `room_index == current_level.boss_room_index` 写法**（不改成 `room_kind()==BOSS`，免得 g11 的 Boss 变异测试跟着变） |
| `_open_doors(...)` | 签名改 `_open_doors(silent: bool = false)`：`silent` ⇒ 跳过 `Sfx.play(&"room_clear")`；其余三步（`_doors_open = true` / 释放 `_blockers` / `_triggers.set_deferred("monitoring", true)` + `OpenMark`）**逐字不变**；既有 `call_deferred("_open_doors")` 不传参 ⇒ 行为逐位不变 |
| `_bgm_key_for_room()` | **只加一行** `REST ⇒ &"shop"`（Boss 判定仍在最前；`in_shop_room` 分支保留 —— g12 直接调 `enter_shop_room()` 的用例靠它） |
| `_build_level_waves()` / `_level_non_special_total()` | 把硬编码的"遍历 4 个普通房"改成**遍历战斗房序号表**（`room_kind()` 推导；表为空时退回旧 4 房 ⇒ 裸 `LevelDef` 的测试不受影响）；祭祀槽只可能落在 `room_index == 2`（`SHAMAN_FIRST_ROOM_INDEX` 不改） |
| `try_pickup()` | 扩第三族 `Interactable.GROUP`：三族按各自 `pickup_radius` 过筛后**取最近**；命中 `Interactable` ⇒ 按 `kind` 分派 `open_shop()` / `open_forge()` / `open_chest()`（**F 键仍是唯一消费点**，⛔ 不新增输入动作） |
| `open_forge()` / `close_forge()` / `open_chest()` / `close_chest()`（**新增**） | 与 `open_shop()` / `close_shop()` **逐条同款**（守卫 ⇒ `paused = true` ⇒ `layer = 20` + `PROCESS_MODE_ALWAYS` 的 `CanvasLayer` ⇒ **先注入 `host` 再 `add_child()`** ⇒ `close_requested.connect(...)`） |
| `try_forge(slot_index)` / `try_upgrade(slot_index)` / `try_open_chest(choice_kind)`（**新增**） | `game.gd` 里的**原子交易入口**（界面绝不自己扣资源）：顺序 = 先校验（部位可锻 / 材料 / 金币 / 背包）⇒ 先扣材料与金币 ⇒ 再 `EquipmentData.make_armor(..., Loadout.FORGED_SET_ID)` + `forged = true` ⇒ `inventory.add()`，失败则**回滚两者** |
| 常量/成员（**新增**） | `preload` 三个场景（`forge_screen.tscn` / `reward_screen.tscn` / `interactable.tscn`）+ `forge_screen`/`forge_layer`/`reward_screen`/`reward_layer`/`chest_opened` 等成员（照 `shop_screen`/`shop_layer` 同款） |

⛔ **我不碰（Boss 区归 `code2`）**：`_spawn_boss()` · `_on_boss_enraged()` · `_on_boss_died()` · 段3/段4 的 Boss 接线 · `BOSS_ROOM_INDEX`（**仍 4**）· `boss_room_index` / `room_links` · `_next_room()`（含 `heal(1)`）· `_spawn_enemy()` 的 `health_bonus = room_index / 3` · `wave_count_for()` / `wave_size_for()` · `_build_room_waves()` · `_room_total_count()` · `scripts/actors/enemy_boss.gd` · `scripts/actors/boss_blade.gd`。

**⚠ 与规格 §1.3 的一处偏差（我要先报再落）**：规格要求"非休息层离开时先 `leave_shop_room()`"，但 `leave_shop_room()` 内部会 `Bgm.play_key(&"room")`，而 `_build_room()` 末尾本来就要按 `_bgm_key_for_room()` 播（休息层 → BOSS 房 = `shop`→`boss`）⇒ 一帧内**两次切曲**。
我的做法：在 `_build_room()` 里**只清状态**（`in_shop_room = false` + `shop_stock = []`），BGM **仍由 `_bgm_key_for_room()` 单点决定**；`leave_shop_room()` 本身**保留不动**（g09/g12 直接调它，语义与断言不变）。请组长确认这条口径。

**C. 新增场景 / 脚本**
- `scenes/forge_screen.tscn` + `scripts/ui/forge_screen.gd`（`class_name ForgeScreen extends MenuScreen`）：两个页签「锻造」/「升级」（鼠标 + `ui_left`/`ui_right`，⛔ 不新增输入动作）、13 个 `SlotIds.ARMOR` 部位格（⛔ 无武器槽）、消耗与概率行（材料 2 + 金币 5、品质 75/20/5、保底 `下标 2`、封顶 `下标 4`、⛔ 永不出神话）、确认 ⇒ `host.try_forge(slot_index)`；「升级」页本轮**只做页签 + 入口 + 置灰**（显示 `升级服务待定`，不扣资源）；**回收按钮本轮不做**。
- `scenes/reward_screen.tscn` + `scripts/ui/reward_screen.gd`（`class_name RewardScreen extends MenuScreen`）：两个武器按钮（近战 / 远程）+ 提示行 ⇒ `host.try_open_chest(choice_kind)`；关闭 = `Esc`/`B`/`interact`。
- `scenes/interactable.tscn` + `scripts/actors/interactable.gd`（`class_name Interactable extends Area2D`）：`GROUP = &"interactable"`、`enum Kind { MERCHANT, BLACKSMITH, CHEST }`、`@export var kind: int`、`@export var pickup_radius: float = 28.0`、`@export var display_texture: Texture2D`；**一个场景三种用途**；进 `Entities` 下参与 y-sort；⛔ 不进 `enemies_alive`、不接 `_on_enemy_died()`。
- 三处固定位（`Design/27 §2.1`）：商人 `(x*0.30, y*0.42)` · 铁匠 `(x*0.50, y*0.38)` · 奖励箱 `(x*0.70, y*0.42)`。

**D. 测试计划（新增 1 组 + 3 组迁移）**
- 新增 `tests/groups/g14_rest_forge_chest.gd`（现成组号到 `g13_boss`）并注册进 `tests/auto_test.gd::GROUP_SCRIPTS`。
- 断言按 `Design/27 §8` ①~⑮ 逐条落（① `room_types` 逐位 + `boss_room_index`/`room_links` 不变 · ② `room_kind()` 含越界 ⇒ `COMBAT` · ③ 进第 4 间：`enemies_alive == 0` + 无 `EnemyBase` + `_doors_open == true` + HUD `第 4 间` · ④ 交互物**恰好 3 个**且 `kind` 集合 == `{MERCHANT, BLACKSMITH, CHEST}` · ⑤ 3 战斗房 **4/4/9 = 17**、逐型 **10/5/1/1**、同房连建两次**幂等** · ⑥ `health_bonus` 0/0/0 与 Boss 1 · ⑦ `next_room_index(4)` 无出边 · ⑧ F 商人 ⇒ `ShopScreen` + `paused` 正/反向 · ⑨ F 铁匠 ⇒ `ForgeScreen` + **两页签都在** + `InputMap` **仍 12** 个动作 · ⑩ 锻造成功扣 2 材料 5 金 + `forged == true` + `set_id == Loadout.FORGED_SET_ID` + 品质 ∈ {2,3,4}（固定 seed 1000 次 ≈ 75/20/5，⛔ 不出 5） · ⑪ 奖励箱第一次给 1 武器 + 2 装备、品质下标 ≥ 2、金币材料不变；第二次**不再给** · ⑫ 一局总回血 == **4** · ⑬ 休息层**不播** `room_clear` + BGM `shop`（BOSS 房 `boss`） · ⑭ 经济：`material_count_for_kills(17) == 10`、进休息层 `run_materials == 10`、最多锻 5 件 · ⑮ 零回归（g09/g11/g12/g13 全绿））。
- **我另加的负向（≥4 条，各红一次后逐字还原）**：a 把休息层挪到别的房号 ⇒ ①/③ 必红；b 锻造消耗校验去掉（材料不足仍产出）⇒ ⑩ 必红；c 允许锻造武器（把 `SlotIds.ARMOR` 换成 `ALL`）⇒ ⑩/⑨ 必红；d 休息层清房改回播 `room_clear` ⇒ ⑬ 必红；e（附）奖励箱不置 `chest_opened` ⇒ ⑪ 第二次必红。
- **迁移（与本体同批，⛔ 不许留旧数）**：`g09`（逐型加总 26 → **17**、逐型 15/7/2/2 → **10/5/1/1**、`table.size() == 10` → **7** 且 `wave_count_for(0..2)` 之和 == **7**、`for ri in 4` 的遍历 → 战斗房、祭祀 `[0,0,1,1]` → **`[0,0,1]`**）；`g11` 深比较表**加 `room_types`**（否则新字段钉不住）；`g10` 已按 `D-159` 迁完（端到端已是 17 杀 / 10 材料 ✅）。
- 运行纪律：`--import`（新增 3 个 `class_name`）→ `--check-only` → 单组 → 负向（逐字还原 + `Compare-Object` 差异 0）→ 回报"槽已释放 + 命令 + 数字 + 负向 + SHA16"；⛔ 全量只由组长在冻结时跑。

### 5.3 对外需求（走 `Design/` 或 `art` 通道）

1. **`art` — 三个交互物贴图：已就位且逐值达标** ✅（我实测，非 art 自述）：`assets/sprites/spr_merchant.png` / `spr_blacksmith.png` / `spr_reward_chest.png` 的画布都是 **48×48**，透明底内**本体高 = 44 / 44 / 30**（`Design/27 §7` 逐值要求）⇒ **本轮 art 无新活**。⚠ 规格另有一条"三张贴图要在同一画面里互相可区分"（商人 ≠ 铁匠 ≠ 箱子）—— 这条**只能人看**：请组长/用户在休息层实机截图后目视判定（我这边只能给尺寸与 bbox 数字）。
2. **`design`**：`Design/20 §2 / §5`（以及 `§1.1/§1.2` 的"整关 26 只 / 逐型 15-7-2-2 / 前 4 房"口径）需按 `Design/27 §8-b` 同步改写成 **17 只 / 10-5-1-1 / 前 3 房**（`D-158`+`D-159`）；`Design/27 §0.3` 表里"材料 6 / 最多锻 3 件"是 `D-159` 之前的中间结论，已由 `§9-1` 结案，建议直接在 §0.3 标注结案指针（避免下一轮误引用）。
3. **`game.gd` 分片**：见 5.2-B（等组长确认）。**Boss 区（`_spawn_boss()` / `_on_boss_enraged()` / `_on_boss_died()` / 段3-4 接线）我一律不碰**；每编辑前重读一次（防覆盖 `code2` 的写入）。
4. **`Design/17 §4-②③④⑤⑥`（货架构成 / 血药进商店 / 定价递增 / 可重复访问 / 材料消费口径）** 本轮按现状，⛔ 不在实现里偷偷拍板；`Design/05-002` 升级消耗曲线待定 ⇒ 「升级」页只做入口 + 置灰。
5. **`.team/INTERFACE.md`（组长独占）** 需登记：`LevelDef.room_types` / `room_kind()` · `RoomType.Kind` · `game.gd::_open_doors(silent := false)`（**签名变更**）· `Interactable.GROUP` / `Interactable.Kind` · `_build_level_waves()` 的战斗房数 **4 → 3**（编成真值随之 26 → 17）。

### 5.4 运行槽与阻塞

- **当前阻塞**：`code2` 正在跑 `task-84` 的 **3 次连续全量冻结** ⇒ 冻结窗口内 ⛔ 任何 `scripts/**` / `tests/**` 写入；我**只读**（读规格、写本卡与 live 卡）。
- 需要跑 Godot 时**先向组长申请放行**（同一时刻只许一个实例）。


