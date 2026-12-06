# -*- coding: utf-8 -*-
"""D-327 / D-328 / D-329 落档：DECISIONS / STATE / INTERFACE / NIGHT_QUESTIONS / BOARD。"""
import os

ROOT = r"D:\Project\Game"


def ind(t):
    out = []
    for line in t.split("\n"):
        n = len(line) - len(line.lstrip(" "))
        assert n % 4 == 0, repr(line)
        out.append("\t" * (n // 4) + line[n:])
    return "\n".join(out)


def read(rel):
    path = os.path.join(ROOT, rel)
    with open(path, "r", encoding="utf-8", newline="") as f:
        raw = f.read()
    eol = "\r\n" if "\r\n" in raw else "\n"
    return path, eol, raw.replace("\r\n", "\n")


def save(path, eol, text):
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace("\n", eol))
    print("OK", os.path.basename(path), "bytes=%d" % len(text.encode("utf-8")))


def append(rel, block):
    path, eol, text = read(rel)
    text = text.rstrip("\n") + "\n\n" + block.strip("\n") + "\n"
    save(path, eol, text)


# ───────────────────────────── DECISIONS ─────────────────────────────
append(".team/DECISIONS.md", """
## D-327 · 2026-10-25 · 奥术手套「秘术能量 + 三环」失效修复 + 三连发改逐颗连发

用户 2026-10-25 两条（同一把枪）：
①「升到手套后三环特效和 200% 秘术能量全都没了」；
②「三连发现在是'一次扳机同时打出 3 颗'，我要的是'连续发射 3 颗'（像连发点射）」。

**bug1 根因（已定位）**：`scripts/actors/player.gd::_apply_loadout_stats()` 只在
`String(w_now.id) == "arcane_launcher"` 时注入 `weapons.hit_multiplier_fn = Callable(self, "arcane_hit_multiplier")`；
手套 id 是 `arcane_gauntlet` ⇒ 整条 arcane 钩子（秘术能量 ×2 + 三环表现 + 手套攻速/移速 buff）**直接没挂上**。

| 文件 | 改动 |
| --- | --- |
| `scripts/data/weapon_data.gd` | 新增 `@export var arcane_combo: bool = false`（数据驱动，⛔ 不按 id） |
| `scripts/data/weapon_library.gd` | `_arcane_launcher()` 置 `w.arcane_combo = true`（`_arcane_gauntlet()` 由它派生，自动继承） |
| `scripts/actors/player.gd` | 钩子改判 `w_now.arcane_combo`；另两处金色判断 `String(gw.id) == "arcane_gauntlet"` → `gw.vfx_gold`、`String(cw.id) == "arcane_gauntlet"` → `cw.vfx_gold`（⛔ 不再写 id 字面量） |

**bug2 改法**：`scripts/components/weapon_holder.gd` 新增**连发队列**（第 1 颗当场出膛，其余按 `BURST_INTERVAL` 逐颗）：

| 点 | 实现 |
| --- | --- |
| 入口 | `_fire_gun()`：`burst_shots > 1` ⇒ `_begin_burst(...)`，不再走 `spawn_fan` 同时喷 |
| 快照 | `_begin_burst()` 记 `muzzle / aim_dir / spread / damage_mult / base_damage / lifetime_mult`；每颗 `_spawn_burst_bullet()` 都走同一条 `BulletSpawner.spawn`（伤害/暴击/钩子同源） |
| 推进 | `_advance_burst(delta)` 在 `tick()` 里、射速闸门之前推进 ⇒ 不受 `fire_interval` 影响；打满 N 颗清空队列 |
| 语义不变 | 一次扳机仍只扣 1 发弹、仍只发一次 `fired` ⇒ 玩家侧 `_burst_left` 按"扳机次数"递减，"接下来 3 枪"的语义不变 |
| 清理 | `equip() / select() / try_swap() / reset()` 清队列；`setup() / reset()` 额外 `burst_shots = 0` |
| 间隔 | `const BURST_INTERVAL: float = 0.055`（用户给的 0.05~0.06 取中） |

**踩坑（实测）**：`burst_shots` 原先不随 `setup()` 复位 ⇒ g10 的三连发用例留下的 `burst_shots = 3` 漏进 g24 的木制法杖用例，
"一次开火生成 3 发"变成 1 发、全量 `lead218` 红 2 条。已在 `WeaponHolder.setup()` / `reset()` 清零（见 D-328 联合验收）。

**口径**：见 `NIGHT_QUESTIONS` **Q105**。

## D-328 · 2026-10-25 · 法球环松手瞬间朝最近敌人（`D-326` 收尾修正）

用户 2026-10-25：「现在是'停住 → 各自沿原径向飞出 → 靠 homing_turn 慢慢掰过去'，我要的是
'停住 → 松手瞬间每颗法球的初速方向**直接指向当时最近的敌人** → 之后继续追踪'。」

| 文件 | 改动 |
| --- | --- |
| `scripts/combat/bullet.gd` | 悬停分支里 `hold_left` 递减到 0 的**那一帧**调新函数 `_snap_to_nearest_enemy()`；该函数遍历 `group("enemies")`、跳过 `is_targetable() == false`、取最近的一个 ⇒ `direction = (目标位置 − 自身位置).normalized()`、`rotation = direction.angle()`；没有敌人 ⇒ 保持当前方向 |
| `tests/groups/g10_wiring_loot.gd` | `_test_orb_ring_hold()` 先 `_clear_enemies()` 再放一个唯一靶子，断言「松手后至少一颗法球 `direction` 与该靶子**点积 > 0.9**」；保留原「停住 / 飞出」两条 |

**口径**：见 `NIGHT_QUESTIONS` **Q106**。
- snap **只做一次**（松手那帧），之后照常 `_steer_homing()` / `bullet_accel`；
- snap **不受 `homing_delay` 限制**，也**不限 `homing_range`**（松手那一刻看到谁就朝谁；之后的追踪仍按武器参数）；
- 没有可索敌敌人 ⇒ 保持原方向，不报错、不原地打转。

**验收（D-327 + D-328 联合）**：`g10_wiring_loot` 752 → **760 / 0**（新增 8 条：手套字段/钩子/金色双环/第 3 击 buff 4 条 + 连发扣弹/逐颗/队列清空 3 条 + 法球松手点积 1 条）；
权威全量 **`lead219`（`-FixedFps 60`）= 3079 / 0 / PASS / EXIT=0**、SCRIPT ERROR 0（`_lead219_full.log`）。
⚠ 首次全量 `lead218` = 3079 / 2 红：两条都是 `burst_shots` 从 g10 漏进 g24 的**测试污染**，不是玩法回归 ⇒ 已在 `WeaponHolder.setup()` 清掉，见 D-327 踩坑。

## D-329 · 2026-10-25 · Windows 试玩包重打（含 D-323~D-328）

用户 2026-10-25：「重新打 Windows 试玩包（含今天所有改动）」。流程按 `INTERFACE §100` 出包契约。

| 步骤 | 命令 / 结果 |
| --- | --- |
| import | `Godot_console.exe --headless --path D:\\Project\\Game --import` ⇒ EXIT=0、0 SCRIPT ERROR |
| export | `--export-release "Windows Demo" "D:\\Project\\Game\\build\\RogueSide-demo.exe"` ⇒ EXIT=0 |
| 冒烟 | `build\\RogueSide-demo.exe --headless --quit-after 180` ⇒ **EXIT=0、SCRIPT ERROR 0、Parse Error 0** |
| 进包抽查 | 今天新增 6 个素材 + 2 个旧素材，每个在 exe 里命中 **4 次**：`weapon_viscera_launcher_held.png` / `icon_weapon_viscera_launcher.png` / `spr_bandage.png` / `loot_mat_mummy.png` / `icon_weapon_mummy_staff.png` / `weapon_mummy_staff_held.png` / `weapon_arcane_gauntlet_held.png` / `fx_lightning_bolt.png` |
| 产物 | exe = **123,685,040 B**（≈118.0 MB，sha256 前 16 位 `687b144192f7ab56`）；zip = **51,674,931 B**（exe + README，共 2 项，`testzip` 通过） |
| README | 日期 2026-10-25 20:40；武器 20 → **23 把（+2 升级形态）**；操作表补「打空自动换弹」「技能冷却按武器各自计算」；新增【本次改动（2026-10-25 晚）】6 条 |

**踩坑**：从 bash 调 `pwsh -File .team/tools/freeze-run.ps1 ...` 时控制台编码仍是 GBK，Godot 的 UTF-8 输出被二次编码
⇒ 日志里「检查 760 项，失败 0 项」变乱码、`Show-Summary` 汇总正则失配、**明明 PASS 却判 NOT GREEN**
（首次 `_d327g10_g10_wiring_loot.log` 即如此）。已在 `freeze-run.ps1` 顶部强制
`[Console]::OutputEncoding` / `$OutputEncoding = UTF-8`。⛔ 以后不要绕过 `freeze-run.ps1` 直接 `| Select-String`。
""")

# ───────────────────────────── STATE ─────────────────────────────
append(".team/STATE.md", """
## §131am · 2026-10-25 · 奥术手套钩子 + 三连发逐颗（D-327）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | `WeaponData.arcane_combo: bool`（默 false）：奥术发射器 / 手套 = true，玩家据此挂秘术能量钩子 | `scripts/data/weapon_data.gd`、`scripts/data/weapon_library.gd::_arcane_launcher()` |
| 2 | 钩子判据改成 `w_now.arcane_combo`（旧写法按 `id == "arcane_launcher"`，升级后整条掉线） | `scripts/actors/player.gd::_apply_loadout_stats()` |
| 3 | 金色三环 / 手套 buff 改判 `vfx_gold`，代码里不再出现 `"arcane_gauntlet"` 字面量 | `scripts/actors/player.gd::_arcane_show()` |
| 4 | 连发队列：第 1 颗当场、其余 `BURST_INTERVAL = 0.055s` 逐颗；每颗同一条 `BulletSpawner.spawn` | `scripts/components/weapon_holder.gd::_begin_burst()` / `::_advance_burst()` |
| 5 | 一次扳机仍只扣 1 发弹、只发一次 `fired`；换枪 / 换局 / 新开局清队列与 `burst_shots` | 同上（`equip/select/try_swap/reset/setup`） |
| 6 | 测试：手套钩子 / 金色双环 / 第 3 击 buff / 连发扣弹 / 逐颗 / 队列清空，共 +7 条 | `tests/groups/g10_wiring_loot.gd::_test_arcane_launcher()` |

## §131an · 2026-10-25 · 法球环松手朝最近敌人（D-328）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 悬停 `hold_left` 归零那一帧调用 `_snap_to_nearest_enemy()`（只做一次） | `scripts/combat/bullet.gd::_physics_process()` |
| 2 | snap 取 `group("enemies")` 里跳过不可索敌后**最近**的一个；无敌人保持原方向 | `scripts/combat/bullet.gd::_snap_to_nearest_enemy()` |
| 3 | snap 不受 `homing_delay` 限制、不限 `homing_range`；之后照常 `_steer_homing()` + `bullet_accel` | 同上 |
| 4 | 测试：清场 → 一个唯一靶子 → 松手后法球方向点积 > 0.9；保留「停住 / 飞出」 | `tests/groups/g10_wiring_loot.gd::_test_orb_ring_hold()` |
| 5 | `g10_wiring_loot` 752 → 760 / 0；权威全量 `lead219`（`-FixedFps 60`）= 3079 / 0 / PASS / EXIT=0 | `_lead219_full.log` |

## §131ao · 2026-10-25 · Windows 试玩包重打（D-329）

| # | 事实 | 锚点 / 数字 |
| --- | --- | --- |
| 1 | 流程：`--import` → `--export-release "Windows Demo"` → `--headless --quit-after 180` 冒烟 → README → zip | `INTERFACE §100` |
| 2 | exe：123,685,040 B（≈118.0 MB），sha256 前 16 位 `687b144192f7ab56` | `build/RogueSide-demo.exe` |
| 3 | zip：51,674,931 B（exe + README，2 项） | `build/RogueSide-demo-win64.zip` |
| 4 | 冒烟 EXIT=0、SCRIPT ERROR 0、Parse Error 0 | `_d328_smoke.log` |
| 5 | 进包抽查：新增 6 个素材 + 2 个旧素材，每个命中 4 次 | `_d328_export.log` / 见 D-329 |
| 6 | README 更新：日期、武器 23 把（+2 升级形态）、自动换弹、逐颗连发、法球环新行为 | `build/README.txt` |
| 7 | 踩坑修复：`freeze-run.ps1` 强制 UTF-8，避免 bash→pwsh 下日志乱码导致假 NOT GREEN | `.team/tools/freeze-run.ps1` 顶部 |
""")

# ───────────────────────────── INTERFACE ─────────────────────────────
path, eol, text = read(".team/INTERFACE.md")
anchor = "## §101 · 2026-10-25 · 开局武器槽 / Boss 血量契约（D-315）"
assert text.count(anchor) == 1
insert = """### §100.1 · 2026-10-25 20:40 · 重打记录（D-329）

| 项 | 值 |
|---|---|
| exe | 123,685,040 B（≈118.0 MB；sha256 前 16 位 `687b144192f7ab56`） |
| zip | 51,674,931 B（`RogueSide-demo.exe` + `README.txt`，共 2 项） |
| 冒烟 | EXIT=0；SCRIPT ERROR 0 / Parse Error 0 |
| 进包抽查 | 今天新增 6 个素材名各命中 4 次（内脏发射器手持/图标、绷带、木乃伊材料、木乃伊法杖图标/手持） |
| 本次包含 | `D-323` / `D-324` / `D-325` / `D-326` / `D-327` / `D-328` |

""" + anchor
text = text.replace(anchor, insert)
save(path, eol, text)

append(".team/INTERFACE.md", """
## §108 · 2026-10-25 · 奥术连击 / 连发队列契约（D-327）

| 项 | 契约 |
| --- | --- |
| 奥术连击判据 | 唯一判据是 `WeaponData.arcane_combo`；⛔ 不许再写 `id == "arcane_launcher"` / `id == "arcane_gauntlet"`（升级换 id 会整条掉线） |
| 金色特效 | 判 `WeaponData.vfx_gold`（当前只有奥术手套为 true），⛔ 不按 id 判 |
| 秘密能量钩子 | 仍由 `player._apply_loadout_stats()` 每帧重写成 `hit_multiplier_fn = arcane_hit_multiplier`；空 Callable = 无特效 |
| 连发语义 | `burst_shots > 1` 时一次扳机 = 1 发弹、1 次 `fired`、N 颗**逐颗**弹体（间隔 `BURST_INTERVAL = 0.055s`）；⛔ 不许改回 `spawn_fan` 同时喷 |
| 逐颗同源 | 每颗都走 `BulletSpawner.spawn`，参数快照自扳机那一刻（伤害/暴击/钩子/寿命同源）；⛔ 不许手搓第二套伤害 |
| 队列生命周期 | 换枪 / 换局 / 新开局清队列；`setup()` 还必须清 `burst_shots`（否则技能状态跨局/跨测试泄漏） |
| 测试锚 | `tests/groups/g10_wiring_loot.gd::_test_arcane_launcher()` ④⑤（字段/钩子/金色双环/第 3 击 buff/扣弹/逐颗/队列清空） |

## §109 · 2026-10-25 · 法球环「松手朝最近敌人」契约（D-328）

| 项 | 契约 |
| --- | --- |
| 时机 | 只在 `hold_left` 递减到 0 的**那一帧** snap 一次；⛔ 不许每帧 snap |
| 方向来源 | 最近的可索敌敌人（`group("enemies")`、`is_targetable()` 为真、最近）；`direction` 与 `rotation` 同时更新 |
| 无敌人 | 保持当前方向；⛔ 不许报错、不许把 direction 置零 |
| 与 homing 的关系 | snap 不受 `homing_delay`、不限 `homing_range`；之后的转向仍归 `_steer_homing()` 管 |
| 测试锚 | `g10_wiring_loot::_test_orb_ring_hold()` ③：松手后至少一颗法球与靶子点积 > 0.9；⛔ 不要用等值断言钉方向 |
""")

# ───────────────────────────── NIGHT_QUESTIONS ─────────────────────────────
append(".team/NIGHT_QUESTIONS.md", """
| **Q105** | **`D-327` 连发的两条自定口径**：① 间隔 **0.055s**（你给的 0.05~0.06 取中，改 `BURST_INTERVAL` 一个常量即可）② 第 1 颗**当场**出膛、其余排队；每颗沿用扳机那一刻的枪口/瞄准快照（不做"每颗重新瞄准"）。觉得哪条不对说一声，都是一两行。 |

| **Q106** | **`D-328` 法球松手的两条自定口径**：① snap **只做一次**（松手那帧），之后仍按武器的 `homing_delay` / `homing_turn` 继续追踪 ② snap 本身**不限追踪半径**（松手时看到谁就朝谁；远处的敌人也会被选中）。想改成"只朝 `homing_range` 内的敌人"或"每帧都重新 snap"都是一行。 |
""")

# ───────────────────────────── BOARD ─────────────────────────────
append(".team/BOARD.md", """
# 第 10 轮（2026-10-25 晚）· 用户直接指派：法球环收尾 + 奥术手套双 bug + 出包

> 来源：用户 2026-10-25 晚三条直接指令（非排期任务）。权威全量基线：**`lead219`（`-FixedFps 60`）= 3079 / 0 / PASS / EXIT=0**。
> 执行者：组长本人（按用户口径「能自己改就自己改」，本轮不 spawn 队友）。

| # | 事项 | 状态 | 证据 |
| --- | --- | --- | --- |
| T10-1 | **法球环**：悬停结束瞬间每颗直接朝最近敌人（`D-328`） | ✅ | `g10` 760/0；`_lead219_full.log` |
| T10-2 | **奥术手套**：秘术能量/三环失效修复 + 三连发改逐颗连发（`D-327`） | ✅ | 同上 |
| T10-3 | **Windows 试玩包重打**（`D-329`）：import → export → 冒烟 → 抽查 → README → zip | ✅ | `build/RogueSide-demo.exe` 123,685,040 B；zip 51,674,931 B；冒烟 EXIT=0 |

**本轮未做的事**：PixelLab 生成仍停（余额 326 / 暂停线 300）；第 9 轮 `T9-1`/`T9-2` 已于 `D-315` 完成（本条仅备忘）。
**遗留待拍板**：`Q105` / `Q106`（本轮新增口径）、`Q18`~`Q21`、`Q28`~`Q30` 不变。
""")
print("DOCS DONE")
