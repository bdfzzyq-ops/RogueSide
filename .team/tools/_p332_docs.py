# -*- coding: utf-8 -*-
"""D-332 落档：每把武器独有攻击音效。"""
import os

ROOT = r"D:\Project\Game"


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


def replace_once(rel, old, new):
    path, eol, text = read(rel)
    assert text.count(old) == 1, "%s: 命中 %d 次" % (rel, text.count(old))
    save(path, eol, text.replace(old, new))


append(".team/DECISIONS.md", """
## D-332 · 2026-10-25 · 每把武器独有的攻击音效（25 把 25 个 key）

用户 2026-10-25：「武器的攻击音效每一把武器也都尽量选择不同的」。

**为什么必须新增 key 而不是调音量/音高**：`Sfx` 的契约是**一个 key 一个 wav**
（`assets/audio/sfx/<key>.wav`，`Sfx.play(key)` 没有音高/随机变体参数）；要让 25 把武器听起来不同，
只能给每把武器各自的 key + 文件。⛔ 没有改 `Sfx` 内部（节流/池/总线语义一行未动）。

| 文件 | 改动 |
| --- | --- |
| `scripts/data/weapon_data.gd` | 新增 `@export var melee_sfx: StringName = &"melee"`（与 `fire_sfx` 分开：挥砍/开火是两条播放路径） |
| `scripts/data/weapon_library.gd` | 新增 `const ATTACK_SFX := {...}`（**25 条**，唯一出处）；`create()` 按 `w.is_melee()` 分流写 `melee_sfx` / `fire_sfx`；删掉祭祀法杖工厂里的内联 `w.fire_sfx = &"spray"` |
| `scripts/components/weapon_holder.gd` | `_begin_swing()` 的硬编码 `Sfx.play(&"melee")` → `Sfx.play(w.melee_sfx if not w.melee_sfx.is_empty() else &"melee")` |
| `.team/tools/gen_attack_sfx.py` | 新增 23 个 wav 的程序合成脚本（可复现；不动旧 wav） |
| `tests/groups/g09_shop_boss_waves.gd` | 手枪按 `gun.fire_sfx` 计数并断言仍是 `fire`；近战按 `blade.melee_sfx` 计数；新增「25 把文件齐全」「25 个 key 两两不同」两条 |

**25 个 key**（`ATTACK_SFX` 的完整值）：
`pistol`→`fire`（基准 key，保留）· `goblin_shaman_staff`→`spray`（基准 key，锥形喷雾续播）·
其余 23 把各一个新 key：`fire_smg` / `fire_shotgun` / `fire_rifle` / `fire_sniper` / `fire_laser` /
`fire_staff` / `fire_arcane_launcher` / `fire_arcane_gauntlet` / `fire_bow` / `fire_goblin_bow` /
`fire_wooden_staff` / `fire_gem_staff` / `fire_mummy_staff` / `fire_viscera_launcher` /
`melee_katana` / `melee_sword` / `melee_dagger` / `melee_rapier` / `melee_spear` /
`melee_training_wood` / `melee_goblin_short_sword` / `melee_goblin_spear` / `melee_mummy_limb`。

**新 wav 规格**（全部实测）：单声道 44100 Hz PCM 16-bit、时长 **0.10~0.36 s**（≤ `Design/18 §3` 的 0.6 s）、
峰值 **0.66（−3.6 dBFS）**、无静音头（前 5 ms RMS 0.11~0.42）、不循环。
音色分布刻意拉开：手枪短促方波、冲锋枪更亮更短、霰弹低频轰鸣、步枪中频爆裂、狙击高频尖啸+尾音、
激光下滑 zap、法杖抖动正弦、奥术双音、木杖木质叩击、宝石水晶叮、木乃伊布条风声、
内脏发射器湿滑低鸣、弓弦拨奏、哥布林弓更粗、近战从细剑高频到木剑闷响/断肢骨击。

**口径（见 Q108）**：① 一次扳机只响一次（三连发改逐颗后**不**每颗各响一次）；② 手枪保留基准 `fire`、
祭祀法杖保留 `spray`（少改一处就少一处回归）；③ 敌人弹体（`arrow` / `laser`）不在这张表里，仍走各自 key。

**⚠ 规格漂移**：`Design/18 §4/§7` 写「key 固定、只换文件」，本次按用户指令新增 23 个 key，
**需设计侧在 `Design/18 §7` 补登记**（该文件归设计会话；`Q108` 已告知用户）。SFX 侧已有下划线命名先例
（`hit_crit` / `room_clear` / `melee_whiff` / `enemy_windup` / `forge_ok` 等）⇒ 命名风格一致。

**验收**：`g09_shop_boss_waves` 201 → **204 / 0**（+3）；`g10_wiring_loot` 761 / 0 不变；
权威全量 **`lead221`（`-FixedFps 60`）= 3085 / 0 / PASS / EXIT=0**、SCRIPT ERROR 0（`_lead221_full.log`）。
⛔ 按 `D-331` 未出包（用户本轮没点名要包）。

**踩坑**：① `Sfx._streams` 对缺文件缓存**负结果**（进程级）⇒ 新增 wav 必须先 `--import` 再跑测试，
否则整轮都读不到（本轮用 `freeze-run.ps1 -Import` 一次完成）；② numpy 2.x 的 `np.insert(x, 0.0, 0.0)`
不再接受浮点下标（改 `np.concatenate(([0.0], x))`）；③ `secondary_variant()` 用 `duplicate()`，
新字段 `melee_sfx` 自动跟着次要模式副本走，不需要额外接线。
""")

append(".team/STATE.md", """
## §131aq · 2026-10-25 · 每把武器独有攻击音效（D-332）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 25 把武器 25 个攻击音效 key：`pistol`→`fire`、祭祀→`spray`，其余 23 把各一个 `fire_*` / `melee_*` | `scripts/data/weapon_library.gd::ATTACK_SFX` |
| 2 | 唯一出处：`create()` 按 `w.is_melee()` 分流写 `melee_sfx` / `fire_sfx`；工厂里不再有音效字面量 | `scripts/data/weapon_library.gd::create()` |
| 3 | 新字段 `WeaponData.melee_sfx`（默认 `melee`）；近战起手音改读它 | `scripts/data/weapon_data.gd`、`scripts/components/weapon_holder.gd::_begin_swing()` |
| 4 | 23 个新 wav：44100 / 单声道 / 16-bit、0.10~0.36s、峰值 −3.6 dBFS、无静音头 | `assets/audio/sfx/fire_*.wav`、`melee_*.wav` |
| 5 | 生成脚本可复现（Pillow 同款思路：程序合成入库） | `.team/tools/gen_attack_sfx.py` |
| 6 | 测试：g09 201 → 204 / 0（+3：手枪 key / 25 把文件齐全 / 25 个 key 两两不同） | `tests/groups/g09_shop_boss_waves.gd::_test_sfx_and_arrow()` |
| 7 | 权威全量 `lead221`（`-FixedFps 60`）= 3085 / 0 / PASS / EXIT=0 | `_lead221_full.log` |
| 8 | ⚠ 规格漂移：`Design/18 §4/§7` 的 key 清单需设计侧补登记 23 个新 key（`Q108`） | `Design/18-音效规格.md` |
""")

append(".team/INTERFACE.md", """
## §111 · 2026-10-25 · 每把武器独有攻击音效契约（D-332）

| 项 | 契约 |
| --- | --- |
| 唯一出处 | `WeaponLibrary.ATTACK_SFX`（25 条，id → key）；⛔ 不许在武器工厂里再写 `fire_sfx` / `melee_sfx` 字面量 |
| 分流 | `create()` 按 `w.is_melee()` 写 `WeaponData.melee_sfx`（近战）/ `fire_sfx`（远程），其余武器类型按远程处理 |
| 播放点 | 远程：`WeaponHolder._fire_gun()`（一次扳机一次）；近战：`WeaponHolder._begin_swing()`；锥形喷雾：`_tick_mist()` 按 `MIST_SFX_GAP` 续播 |
| 一次扳机一次 | 三连发/霰弹的**多颗弹体不各响一次**；⛔ 不许在 `_spawn_burst_bullet()` 或 `spawn_fan` 里加音效 |
| 文件规格 | `assets/audio/sfx/<key>.wav`，44100 Hz / 单声道 / PCM 16-bit / ≤ 0.6 s / 峰值 ≤ −3 dBFS / 无静音头 / 不循环 |
| 缺文件 | 静默降级（`Sfx` 契约不变）；⛔ 不许为"听不到"加代码兜底音 |
| 敌人音效 | `arrow` / `laser` / `enemy_windup` 等仍由敌人脚本直接播；⛔ 不塞进 `ATTACK_SFX` |
| 测试锚 | `g09_shop_boss_waves::_test_sfx_and_arrow()`：25 把文件齐全 + key 两两不同；手枪 = `fire`、武士刀 = `melee_katana` |
""")

append(".team/NIGHT_QUESTIONS.md", """
| **Q108** | **`D-332` 武器音效四条自定口径**：① **一次扳机只响一次**（三连发/霰弹的多颗弹体不逐颗响；逐颗响会叠成噪音）② 手枪保留基准 key `fire`、祭祀法杖保留 `spray`（少改少回归）③ 敌人箭矢/光束仍用 `arrow` / `laser`，不并入武器表 ④ 23 个新 key 的命名用 `fire_<武器id>` / `melee_<武器id>`（与既有 `hit_crit`/`melee_whiff` 下划线风格一致）。觉得哪条不对说一声；想换某把武器的音色，改 `assets/audio/sfx/<key>.wav` 一个文件即可（或让我重跑 `gen_attack_sfx.py` 调参数）。 |
""")

# BOARD：基线行 + T10-5
replace_once(".team/BOARD.md",
             "> 来源：用户 2026-10-25 晚四条直接指令（非排期任务）。权威全量基线：**`lead220`（`-FixedFps 60`）= 3082 / 0 / PASS / EXIT=0**。",
             "> 来源：用户 2026-10-25 晚五条直接指令（非排期任务）。权威全量基线：**`lead221`（`-FixedFps 60`）= 3085 / 0 / PASS / EXIT=0**。")
replace_once(".team/BOARD.md",
             "| T10-4 | **所有武器弹体专属贴图**（`D-330`）：14 张新 PNG + `BULLET_TEXTURES` 统一下发 + 测试反转 | ✅ | g09 201/0、g10 761/0；`lead220` 3082/0；exe 123,694,632 B（`D-331`：包已出，之后改动不自动重打） |",
             "| T10-4 | **所有武器弹体专属贴图**（`D-330`）：14 张新 PNG + `BULLET_TEXTURES` 统一下发 + 测试反转 | ✅ | g09 201/0、g10 761/0；`lead220` 3082/0；exe 123,694,632 B（`D-331`：包已出，之后改动不自动重打） |\n| T10-5 | **每把武器独有攻击音效**（`D-332`）：23 个新 wav + `ATTACK_SFX` 25 条 + `melee_sfx` 字段 + g09 断言 | ✅ | g09 204/0、g10 761/0；`lead221` 3085/0；未出包（按 `D-331`） |")
replace_once(".team/BOARD.md",
             "**遗留待拍板**：`Q105` / `Q106`（本轮新增口径）、`Q18`~`Q21`、`Q28`~`Q30` 不变。",
             "**遗留待拍板**：`Q105` / `Q106` / `Q107` / `Q108`（本轮新增口径）、`Q18`~`Q21`、`Q28`~`Q30` 不变。\n**跨角色待办**：`Design/18 §7` 需设计侧补登记 23 个新音效 key（`D-332`；`Design/` 归设计会话）。")
print("DOCS DONE")
