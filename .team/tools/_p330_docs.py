# -*- coding: utf-8 -*-
"""D-330 落档：专属弹体贴图。"""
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
    save(path, eol, text.rstrip("\n") + "\n\n" + block.strip("\n") + "\n")


append(".team/DECISIONS.md", """
## D-330 · 2026-10-25 · 所有武器弹体改专属贴图（15 把远程武器各一张）

用户 2026-10-25：「此外法球你单独画两种给木制法杖和宝石法杖，内脏发射器的子弹也是，所有的武器弹体都改成独有的」。

**新增 14 张**（Pillow 程序生成，脚本入库可复现；风格 = 1px `#0B0E17` 描边 + 两档明暗 + 高光，颜色取自 `Palette`）：

| 弹体 | 文件 | 形态 |
| --- | --- | --- |
| 手枪 | `spr_bullet_pistol.png` | 黄铜短弹头 |
| 冲锋枪 | `spr_bullet_smg.png` | 细长黄色曳光 |
| 霰弹枪 | `spr_bullet_shotgun.png` | 橙色 6 粒弹丸团 |
| 步枪 | `spr_bullet_rifle.png` | 钢蓝长弹 |
| 狙击枪 | `spr_bullet_sniper.png` | 白色细针 |
| 激光枪 | `spr_bullet_laser.png` | 粉红棱形光片 |
| 法杖（旧） | `spr_bullet_staff.png` | 蓝白光球 |
| 奥术发射器 | `spr_bullet_arcane_launcher.png` | 紫色环纹光球 |
| 奥术手套 | `spr_bullet_arcane_gauntlet.png` | 金色环纹光球 |
| 弓 | `spr_bullet_bow.png` | 钢制箭 |
| 哥布林弓 | `spr_bullet_goblin_bow.png` | 木杆绿羽箭 |
| 木制法杖 | `spr_bullet_wooden_staff.png` | 木环 + 绿色核心法球 |
| 宝石法杖 | `spr_bullet_gem_staff.png` | 紫色宝石菱形体 |
| 内脏发射器 | `spr_bullet_viscera_launcher.png` | 血肉弹 + 白骨碎片 |

木乃伊法杖沿用 `spr_bandage.png`（本来就是专属）；祭祀法杖沿用 `spr_shaman_mist.png`（**锥形喷雾、不生成弹体**）。

**唯一出处**：`scripts/data/weapon_library.gd` 新增 `const BULLET_TEXTURES`（16 条），`create()` 里统一
`w.bullet_texture = load(BULLET_TEXTURES[id])`；工厂函数里不再写 `load()` 路径（删掉祭祀 / 木乃伊两处旧写法）。
敌人弓箭仍由 `enemy_ranged.gd` 的场景参数注入（`spr_arrow_enemy.png`），不在这张表里。

**测试反转**：`g09 §21B ⑤` 从「除祭祀法杖外，其余玩家武器**不许**有贴图」改成「所有远程武器（锥形喷雾除外）
都必须有专属贴图、路径两两不同、覆盖 = 15 把（用 `dev_ids()` 含升级形态）」+ 木制/宝石/内脏三把点名断言；
近战 `katana` 负向保留。`g10_wiring_loot::_test_orb_ring_hold()` 新增「法球用的是木制法杖专属法球图（≥9 颗）」。

**验收**：`g09_shop_boss_waves` 199 → **201 / 0**；`g10_wiring_loot` 760 → **761 / 0**；
权威全量 **`lead220`（`-FixedFps 60`）= 3082 / 0 / PASS / EXIT=0**（`_lead220_full.log`）。

**出包**：`--import` → `--export-release` → 冒烟（EXIT=0、SCRIPT ERROR 0、Parse Error 0）→ 7 个新贴图名在 exe 里各命中 4 次；
exe **123,694,632 B**（sha256 前 16 位 `63463899b486cb3a`）、zip **51,677,808 B**；README 增加第 7 条改动。

**口径**：见 `NIGHT_QUESTIONS` **Q107**。
""")

append(".team/STATE.md", """
## §131ap · 2026-10-25 · 所有武器弹体专属贴图（D-330）

| # | 事实 | 锚点 |
| --- | --- | --- |
| 1 | 新增 14 张弹体贴图（子弹 12×12、箭 16×8），生成脚本入库可复现 | `.team/tools/gen_bullets.py`、`assets/sprites/spr_bullet_*.png` |
| 2 | 玩家武器贴图的**唯一出处** = `BULLET_TEXTURES`（16 条：14 新 + 木乃伊绷带 + 祭祀 mist） | `scripts/data/weapon_library.gd` |
| 3 | `create()` 统一下发 `w.bullet_texture`；工厂里两处旧 `load()` 已删 | 同上 |
| 4 | 15 把远程武器（`dev_ids()`，含奥术手套 / 宝石法杖）贴图两两不同；近战仍为空 | 同上 |
| 5 | 木制 / 宝石法杖各一张法球图；内脏发射器血肉弹 | `spr_bullet_wooden_staff.png` / `spr_bullet_gem_staff.png` / `spr_bullet_viscera_launcher.png` |
| 6 | 测试：g09 199→201/0、g10 760→761/0；权威全量 `lead220`（`-FixedFps 60`）= 3082 / 0 / PASS / EXIT=0 | `_lead220_full.log` |
| 7 | 出包：exe 123,694,632 B（sha256 前 16 位 `63463899b486cb3a`）、zip 51,677,808 B；冒烟 EXIT=0 / SCRIPT ERROR 0 / Parse Error 0 | `_d330_smoke.log` |
""")

append(".team/INTERFACE.md", """
## §110 · 2026-10-25 · 所有武器弹体专属贴图契约（D-330）

| 项 | 契约 |
| --- | --- |
| 唯一出处 | `WeaponLibrary.BULLET_TEXTURES`（id → res 路径），`create()` 统一下发；⛔ 工厂里不许再写 `bullet_texture = load(...)` |
| 覆盖面 | 所有 `kind == RANGED` 且 `not cone_spray` 的玩家武器（含升级形态 `arcane_gauntlet` / `gem_staff`，共 **15 把**）都必须有贴图，且路径**两两不同** |
| 例外 | 祭祀法杖 `cone_spray`（不生成弹体，字段沿用 mist 图）；木乃伊法杖沿用 `spr_bandage.png`（本来就是专属） |
| 敌人弹体 | 仍由 `EnemyRanged.bullet_texture` 场景参数注入（`spr_arrow_enemy.png`），⛔ 不进玩家武器表 |
| 美术规格 | 子弹 12×12、箭 16×8；朝向 **+X**；1px 描边 `#0B0E17` + 两档明暗 + 高光；颜色只从 `Palette` 取 |
| 可复现 | `.team/tools/gen_bullets.py`（Pillow）输出 14 张 PNG + `_bullets_preview.png`；改色/改形改这一个脚本重跑 |
| 测试锚 | `g09_shop_boss_waves::§21B ⑤`（全覆盖 / 两两不同 / 木制·宝石·内脏点名）、`g10_wiring_loot::_test_orb_ring_hold()`（法球用木制专属图） |
""")

append(".team/NIGHT_QUESTIONS.md", """
| **Q107** | **`D-330` 弹体贴图的四条自定口径**：① 尺寸沿用现有弹体口径（子弹 12×12、箭 16×8；**碰撞盒不变**）② 风格 = 1px 深色描边 + 两档明暗 + 高光，颜色全部取自 `Palette` ③ 木乃伊法杖继续用绷带图、祭祀法杖（锥形喷雾）不产生弹体 ④ 生成脚本放进项目内 `.team/tools/gen_bullets.py`，以后可复现/批量改色。想单独重画某把枪的弹体，说一声即可。 |
""")

# ── BOARD：第 10 轮补一行 + 基线刷新 ──
path, eol, text = read(".team/BOARD.md")
old_head = "> 来源：用户 2026-10-25 晚三条直接指令（非排期任务）。权威全量基线：**`lead219`（`-FixedFps 60`）= 3079 / 0 / PASS / EXIT=0**。"
new_head = "> 来源：用户 2026-10-25 晚四条直接指令（非排期任务）。权威全量基线：**`lead220`（`-FixedFps 60`）= 3082 / 0 / PASS / EXIT=0**。"
assert text.count(old_head) == 1
text = text.replace(old_head, new_head)
old_row = "| T10-3 | **Windows 试玩包重打**（`D-329`）：import → export → 冒烟 → 抽查 → README → zip | ✅ | `build/RogueSide-demo.exe` 123,685,040 B；zip 51,674,931 B；冒烟 EXIT=0 |"
new_row = old_row + "\n| T10-4 | **所有武器弹体专属贴图**（`D-330`）：14 张新 PNG + `BULLET_TEXTURES` 统一下发 + 测试反转 | ✅ | g09 201/0、g10 761/0；`lead220` 3082/0；exe 123,694,632 B |"
assert text.count(old_row) == 1
text = text.replace(old_row, new_row)
save(path, eol, text)
print("DOCS D-330 DONE")
