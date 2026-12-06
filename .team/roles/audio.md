# 音频 owner 职责卡（`audio`）

> **写作用域**：`assets/audio/**` + 本文件（`.team/roles/audio.md`）。
> ⛔ **不改任何 `.gd` / `.tscn`**（接线是程序侧 `task-23`）；⛔ **不改 `assets/` 下非音频素材**。
> **权威契约**：`Design/18-音效规格.md` §3（技术标准）/ §4（12 个基线 key）/ **§7（6 个新增 key，2026-10-10 由 `design` 交付）**。
> 本文件是**追加式**记录，不删历史。

---

## 一、`task-24`（`D-115`③「需要的音效你自己上免费素材库寻找」：6 个新 key 落地）（2026-10-10 17:3x）

> **任务**：共享任务板 `task-24`（⚠ **开工时该 id 在 `team_task_list` 里不存在** ⇒ 我按组长指令原文执行，并在报告里登记；未 claim 到任何任务行）。
> **唯一事实源**：`Design/18 §7.1`（4 个必做）+ `§7.2`（2 个建议同批）= **6 个 key**；`design` 于 17:0x 直发我一份同样的清单（一致，无冲突）。
> **纪律**：**未改任何 `.gd` / `.tscn`**、**未改动既有 12 个 `.wav` 一个字节**（md5 前后比对，见 §1.7）、**未跑 Godot**（`.import` 由程序侧/组长补跑）。
> **新增**：`assets/audio/sfx/` 下 **6 个新 `.wav`**；目录/扩展名严格 `assets/audio/sfx/<key>.wav`（`Design/18 §4`）。

### 1.1 ⭐ 交付清单（6 个文件，逐个实数；全部为**实测**，非估算）

| key（`Design/18 §7`） | 文件 | 字节 | 格式 | 采样率 · 位深 · 声道 | 帧数 | **时长 (s)** | 上限 (s) | **峰值 (dBFS)** | 起音\* (ms) | 频谱质心 (Hz) | md5 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `arrow` | `assets/audio/sfx/arrow.wav` | **7 186** | WAV PCM | 44100 · 16 · 单声道 | 3 571 | **0.0810** | 0.35 | **−4.00** | 1.13 | 2 042 | `cf2575ba5f8711a45de1099516262ea1` |
| `wave` | `assets/audio/sfx/wave.wav` | **51 560** | WAV PCM | 44100 · 16 · 单声道 | 25 758 | **0.5841** | 0.60 | **−4.00** | 0.32 | 768 | `365d57fc41995793a972a00251ec4be3` |
| `heal` | `assets/audio/sfx/heal.wav` | **18 564** | WAV PCM | 44100 · 16 · 单声道 | 9 260 | **0.2100** | 0.35 | **−4.00** | 1.56 | 1 363 | `77db89a6882f1482bbdca8e160fa1f35` |
| `laser` | `assets/audio/sfx/laser.wav` | **42 788** | WAV PCM | 44100 · 16 · 单声道 | 21 372 | **0.4846** | 0.60 | **−4.00** | 0.48 | 4 114 | `6bea1f6f1e984b46ff342bd4b0511278` |
| `enemy_windup` | `assets/audio/sfx/enemy_windup.wav` | **33 426** | WAV PCM | 44100 · 16 · 单声道 | 16 691 | **0.3785** | 0.50 | **−4.00** | 0.39 | 403 | `441442cd4bd2ecb32d2d61a49564f072` |
| `melee_whiff` | `assets/audio/sfx/melee_whiff.wav` | **6 998** | WAV PCM | 44100 · 16 · 单声道 | 3 477 | **0.0788** | 0.30 | **−4.00** | 0.91 | 1 626 | `3e07a0504c0ddf06a648b6eb0bffc4a2` |

\* **起音** = 从第 0 个样本到**首次达到峰值 10%** 的时间。6 个**全部 ≤ 1.56 ms**（与既有 12 个的 ≤1.75 ms 同量级）。
> 字节数 = 44（WAV 头）+ 帧数 × 2，逐个人工复算过。**削波样本数 0**、**int16 峰值样本 20 675** = 20·log10(20675/32767) = **−4.00 dBFS**（6/6 完全一致）。

### 1.2 ⭐ 命名与触发点（逐条对齐 `Design/18 §7.1/§7.2`；**名字一个字没改**）

| # | key | 触发点（**按函数名**，出处 `Design/18 §7`） | 时长上限 | 落地 | 对齐 |
| --- | --- | --- | --- | --- | --- |
| 1 | `arrow` | `enemy_ranged.gd::_fire_once()`（射手射箭） | ≤ 0.35 s | `sfx/arrow.wav` | ✅ |
| 2 | `wave` | 下一波生成处（建议 `game.gd::_begin_next_wave()`，`task-6`/`task-23` 落地） | ≤ 0.60 s | `sfx/wave.wav` | ✅ |
| 3 | `heal` | `enemy_shaman.gd::_heal_tick()`（每跳） | ≤ 0.35 s | `sfx/heal.wav` | ✅ |
| 4 | `laser` | `enemy_mage.gd::_fire_beam()`（光束释放瞬间） | ≤ 0.60 s | `sfx/laser.wav` | ✅ |
| 5 | `enemy_windup` | `enemy_melee/ranged/mage.gd::_enter_attack()` | ≤ 0.50 s | `sfx/enemy_windup.wav` | ✅ |
| 6 | `melee_whiff` | `player.gd::_tick_attack`（判定帧零命中） | ≤ 0.30 s | `sfx/melee_whiff.wav` | ✅ |

**偏差：0 条。**
**按 `Design/18 §7.3` 有意未做**（不算偏差）：`boss` / `boss_die`（`D-96`④ 技能待设计）、`laser_loop`（持续音规格未定）、`hit_<kind>`（`DamageKind` 本轮只贯通 2 条路径）、`bgm`（本版只做音效 ⇒ `assets/audio/bgm/` 仍为**空目录**，未动）。

### 1.3 ⭐ 音源与许可（**逐个核对**；6/6 全部 CC0 ⇒ **免署名**，仍登记作者）

| 用在哪 | 源包 | 源文件（包内路径） | 源 md5 | 许可 | 许可证据 |
| --- | --- | --- | --- | --- | --- |
| `arrow` | **OGA「Swishes Sound Pack」**（artisticdude，2011-01-05） | `swishes/swish-10.wav` | `a2d846b0c0a38e78cdccefc4cd8010c3` | **CC0 1.0** | 页面 `https://opengameart.org/content/swishes-sound-pack`（License(s) 栏 = **CC0**，链 `https://creativecommons.org/publicdomain/zero/1.0/`）；包内**无** License.txt ⇒ 以页面为准 |
| `melee_whiff` | 同上 | `swishes/swish-2.wav` | `a231328dc085bc5f1cd268a4624f9dd7` | **CC0 1.0** | 同上 |
| `wave`（第 1 音） | **Kenney Impact Sounds** | `Audio/impactBell_heavy_003.ogg` | `c9762ab28fc9c6690ff4e2ac0ade34af` | **CC0 1.0** | 包内 `License.txt`：`License (Creative Commons Zero, CC0) http://creativecommons.org/publicdomain/zero/1.0/`（原文见 `roles/art.md §19.3`） |
| `wave`（第 2 音） | 同上 | `Audio/impactBell_heavy_002.ogg` | `e723afb8a348215a7eb212ba1d70e636` | **CC0 1.0** | 同上 |
| `heal` | **Kenney Interface Sounds** | `Audio/maximize_009.ogg` | `7fad81beb44a95530a125f76d7d1e4e2` | **CC0 1.0** | 同上 |
| `enemy_windup` | 同上 | `Audio/maximize_006.ogg` | `1df65f11187274abc2f1c8a6dda1355c` | **CC0 1.0** | 同上 |
| `laser` | **Kenney Sci-Fi Sounds** | `Audio/laserLarge_001.ogg` | `6f1be01c98d837fdceb763c812a2c31a` | **CC0 1.0** | 同上 |

**下载 URL（可复现）**

| 包 | 下载 URL | 日期 / 版本 | 本次 zip md5 |
| --- | --- | --- | --- |
| OGA Swishes Sound Pack | `https://opengameart.org/sites/default/files/swishes.zip` | 2011-01-05 | `8369944cbf22934cbb11550e1452c938` |
| Kenney Impact Sounds | `https://kenney.nl/media/pages/assets/impact-sounds/87b4ddecda-1677589768/kenney_impact-sounds.zip`（页面 `https://kenney.nl/assets/impact-sounds`） | 1.0 / 2019-12-19 | （§19.3 已留档，源文件 md5 一致） |
| Kenney Interface Sounds | `https://kenney.nl/media/pages/assets/interface-sounds/fa43c1dd4d-1677589452/kenney_interface-sounds.zip`（页面 `https://kenney.nl/assets/interface-sounds`） | 1.0 / 2020-02-11 | 同上 |
| Kenney Sci-Fi Sounds | `https://kenney.nl/media/pages/assets/sci-fi-sounds/6b296f9ecf-1677589334/kenney_sci-fi-sounds.zip`（页面 `https://kenney.nl/assets/sci-fi-sounds`） | 1.0 / 2020-10-11 | 同上 |

⇒ **CC0：可商用、可修改、免署名**（6/6 全部 CC0 ⇒ **不产生任何署名义务**，credits 无需新增条目）。**工程内不放原始 `.ogg`/`.wav` 素材**（只放处理后的 6 个 `.wav`，沿用 §19.3 的口径）。
⚠ 我也**下载并评估过** `OpenGameArt "80 CC0 RPG SFX"`（rubberduck，CC0，zip md5 `8d2493c95f9b9937a6660543cef37059`），但**最终一条都没用**（它的 spell/heal 类偏亮、且其 48 kHz 需重采样 ⇒ 选了 44.1 kHz 原生、来源更统一的 Kenney）。**该包未落地任何文件**。

### 1.4 生成方式（处理链**与 §19.4 同一套**，确定性；脚本**在工程外**）

**处理链（每步都无随机数 ⇒ 可复现）**

| # | 步骤 | 参数 |
| --- | --- | --- |
| 1 | 读源（libsndfile） | 44100 Hz（**本批 7 个源文件全部原生 44100 ⇒ 无重采样**）/ 多声道**均值降为单声道** |
| 2 | 拼接（仅 `wave`） | `impactBell_heavy_003`@0.000 s ＋ `impactBell_heavy_002`@0.220 s（**两音下行 = 威胁语意**，见 §1.6） |
| 3 | 变调 | **本批 0 个**（`buy` 的 ×1.25 是上一批的；本轮未用任何变调） |
| 4 | 裁剪到契约时长上限 | `arrow` 0.35 / `wave` 0.60 / `heal` 0.35 / `laser` 0.60 / `enemy_windup` 0.50 / `melee_whiff` 0.30 s |
| 5 | **去静音头** | 起点 = **首次 ≥ 峰值 5%** 的位置再回退 1 ms，并**吸附到 ±1 ms 内的过零点** |
| 6 | 去尾噪 | 保留到**最后一个 ≥ 峰值 2%** 的样本 + 15 ms |
| 7 | 包络 | **淡入 1 ms** ＋ **淡出 20 ms**（升余弦） |
| 8 | 归一 | **峰值 = −4.0 dBFS**（契约上限 −3 dBFS，留 1 dB 余量；**绝不削波**）；**不做响度归一** |
| 9 | 写出 | `wave` 标准库：**1 声道 / 16 bit / 44100 Hz**；WAV 内**无音量字段**（音量走 `AudioServer` 总线） |

**脚本与日志（工程外，`D:\Project\_art_preview\`，沿用 §七/§19.4 惯例）**

- 生成器：`gen_sfx_r2.py`（只写 6 个新 key；**内含硬护栏**：`PROTECTED` 12 个基线 key 若与 SPECS 相交则**拒绝运行**）
- **独立校验器**：`_sfx_verify_r2.py`（**stdlib only**：`struct`/`array`/`hashlib`，**手工解析 RIFF 分块**，**不 import numpy / soundfile**，**不复用生成器写路径**）
- 选源探针：`_sfx_probe_r2.py`（448 个源文件的可量化特征）、`_sfx_scan_r2.py`（升/降 + 起音筛选）、`_sfx_traj_r2.py`（质心轨迹）、`_sfx_f0_r2.py`（**主导频率 = 听感音高**）、`_sfx_try_r2.py`（同链路试听替代品）
- 改坏工具：`_sfx_mutate_r2.py`（对副本注入单点缺陷，验校验器鉴别力）
- 日志：`gen_sfx_r2_run1.log`、`gen_sfx_r2_run2.log`、`sfx_verify_r2.log`、`sfx_probe_r2.log`、`sfx_traj_final_r2.log`、`sfx_r2_baseline_before.txt`
- **复现命令**：`python gen_sfx_r2.py` → `python _sfx_verify_r2.py`（`python` = **DSH 自带 3.12**：`C:\Users\bdfzz\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe`；依赖 `%TEMP%\sfxpylib` 的 soundfile 0.14.0 + numpy 2.5.3，**未改动 DSH 运行时**）
  ⚠ 系统 `python` 是 **3.14**，与 `%TEMP%\sfxpylib` 的 cp312 二进制**不兼容**（`import soundfile` 失败）⇒ **必须用自带 3.12**。

### 1.5 硬指标自检（`Design/18 §3` + §7 时长上限 → 实测）

| 条款 | 要求 | 实测 | 判定 |
| --- | --- | --- | --- |
| 格式 | 短音效 `.wav`（PCM 16-bit） | 6/6 = `fmt=1 (PCM)` / 16 bit / `data` 块完整 | ✅ |
| 采样率 | **44100 Hz** | 6/6 = 44100 | ✅ |
| 声道 | **单声道** | 6/6 = 1 | ✅ |
| 时长 | 音效 ≤ 0.6 s **且** ≤ §7 的逐 key 上限 | 最长 `wave` **0.5841 s**（上限 0.60） | ✅ |
| 峰值 | **≤ −3 dBFS**、绝不削波 | 6/6 = **−4.00 dBFS**；削波样本 **0** | ✅ |
| 起音 | **无静音头** | 6/6：1% 门槛 **≤0.52 ms**、10% 门槛 **≤1.56 ms**；**首样本恒为 0**（防咔哒） | ✅ |
| 循环 | **音效一律不循环** | **无 `smpl` 块**、无 `cue `/`LIST` 元数据块（校验器逐块查） | ✅ |
| 音量 | **不写进 wav**、走 `AudioServer` 总线 | WAV 无音量字段；未做响度归一 | ✅ |
| 直流偏移 | —— | 6/6 **\|mean\|/32767 ≤ 0.000815**（最差 `wave` 26.69 / `laser` 26.12）；**无直流漂移** | ✅ |
| 有效响度（**契约未规定**，仅登记） | —— | RMS **−13.40 ~ −23.80 dBFS**（`heal` 最响 / `wave` 最轻）；**同峰值下 10.4 dB 差** | ⚠ 见 §1.8-11 |

**四频带能量占比**（FFT 分带，`_sfx_bands_r2.py`；用于支撑下面的"可分辨"结论，替代不可靠的"低频占比"单点探针）：

| key | <400 Hz | 400–2 k | 2 k–6 k | >6 k |
| --- | --- | --- | --- | --- |
| `arrow` | 0.122 | 0.866 | 0.010 | 0.002 |
| `wave` | 0.767 | 0.233 | 0.001 | 0.000 |
| `heal` | 0.000 | **1.000** | 0.000 | 0.000 |
| `laser` | 0.807 | 0.083 | 0.098 | 0.013 |
| `enemy_windup` | 0.685 | 0.315 | 0.000 | 0.000 |
| `melee_whiff` | 0.966 | 0.032 | 0.002 | 0.000 |
| （参照）`fire` | 0.000 | 0.711 | 0.213 | 0.076 |
| （参照）`melee` | 0.005 | 0.372 | 0.378 | 0.245 |

### 1.6 ⭐ 与既有 key 的「必须能分辨」逐条对账（**用主导频率 + 频谱质心 + 时长三把尺子**）

| 需求（`Design/18 §7`） | 新 key 实测 | 参照 key 实测 | 结论 |
| --- | --- | --- | --- |
| §7.4-⑧ `arrow` **必须与 `fire` 分得出来** | 质心 **2 042 Hz**、时长 0.0810 s、宽带气流（>2 kHz 仅 **1.2%** 能量） | `fire` 质心 **6 981 Hz**、时长 0.220 s、明亮激光（>2 kHz **28.9%**） | ✅ **质心差 3.4×**（一为破空气流、一为电子枪声） |
| §7.1-2 `wave` **与 `room_clear` 必须反向** | 主导频率 **328 Hz → 225 Hz（下行）**（两音钟声动机） | `room_clear` **1760 Hz → 2353 Hz（上行）** | ✅ **方向相反，且质心 768 vs 2483 = 暗 3.2×** |
| §7.1-3 `heal` **温暖上行**、与 `pickup` 可分辨 | 主导频率 **1143 → 1571 Hz（上行）**、质心 1 363（暖） | `pickup` 主导 **2344 → 600 Hz（下行）**、质心 3 995（亮） | ✅ **上行 vs 下行 + 质心差 2.9×** |
| §7.1-1 `laser` 能量「嗡—」释放；与 `fire` 不同 | 质心 **4 114 Hz**、时长 0.4846 s、能量**下行扫频**（1227→588 Hz） | `fire` 质心 6 981 Hz、时长 0.220 s | ✅ 比 `fire` 暗 **41%**、长 **2.2×** |
| §7.2-5 `enemy_windup` = **抬手可读性** | 主导频率 **275 → 527 Hz（上行=蓄力）**、质心 403（低沉）、起音 **0.39 ms** | —— | ✅ 听觉比视觉早（前摇 0.35~0.5 s，音效第 0 帧就响） |
| §7.2-6 `melee_whiff` = 挥空 | 主导频率 **200 Hz**、质心 **1 626 Hz**、时长 0.0788 s、<400 Hz 占 **96.6%** | `melee` 主导 1840 Hz、质心 **7 256 Hz**、>2 kHz 占 **62.3%** | ✅ 质心暗 **4.5×**（闷「呼」vs 利「嚓」） |

⚠ **方法论更正（自我纠错，留档）**：我一开始用「质心轨迹首段 vs 末段斜率」判断升/降，**该指标在文件尾部不可信**（淡出段信号极小，质心数值不稳定，会把"末段"拉到 0 ⇒ 假下行）。实测 `impactBell_heavy_002` 原始斜率 −0.385，**处理后被读成 +0.071**；而 `impactBell_heavy_003 + impactBell_heavy_002` 两音动机被读成 −0.350，**但它的百分位质心（p10 450 → p90 735）反而在升**。⇒ **凡"升/降"结论一律改用 `_sfx_f0_r2.py` 的「主导频率（听感音高）分窗口对比」**，上表所有箭头都是这么测的。

### 1.7 ⭐ 自证：独立校验器 + 确定性 + 基线零改动

**① 独立校验器 `_sfx_verify_r2.py`（stdlib 手工解析 RIFF，与生成器**零共享代码**）**

```
independent verifier (stdlib RIFF parse, no numpy / no soundfile)
key                bytes    dur_s   peak_dBFS  onset1%ms  onset10%ms  max|sample|
arrow               7186  0.0810     -4.00      0.27       1.13       20675
wave               51560  0.5841     -4.00      0.11       0.32       20675
heal               18564  0.2100     -4.00      0.52       1.56       20675
laser              42788  0.4846     -4.00      0.23       0.48       20675
enemy_windup       33426  0.3785     -4.00      0.18       0.39       20675
melee_whiff         6998  0.0788     -4.00      0.36       0.91       20675

baseline md5 verified : 12/12
.wav set in D:\Project\Game\assets\audio\sfx: 18
checked=163 failures=0
```

**② ⭐ 校验器的鉴别力（改坏实验：对副本注入单点缺陷，每次独立副本，6/6 全部变红）**

| 注入的缺陷 | 校验器输出（关键行） | 结果 |
| --- | --- | --- |
| `heal` 采样率字段改 22050 | `heal: wrong sample rate 22050` ＋ `bad avg bytes/s 44100` | 🔴 红 |
| `arrow` 一个样本改 32767 | `arrow: CLIPPING peak sample 32767` ＋ `peak above -3 dBFS 0.00` ＋ `first sample not 0` | 🔴 红 |
| `laser` 截断 100 字节 | `laser: RIFF parse failed chunk b'data' truncated` | 🔴 红 |
| `melee_whiff` 头 50 ms 置零 | `melee_whiff: leading silence (1% gate) 50.00 ms` ＋ `slow onset (10% gate) 50.00 ms` | 🔴 红 |
| `wave` 改成立体声 | `wave: not mono channels=2` ＋ `bad block align 4` ＋ `bad avg bytes/s 176400` | 🔴 红 |
| `enemy_windup` 整个删掉 | `enemy_windup: new file missing` ＋ `dir: unexpected .wav set present=[…]` | 🔴 红 |
| （对照）未改动的 18 个副本 | `checked=163 failures=0` | 🟢 绿 |

**③ 确定性**：生成器**连跑两次**（`gen_sfx_r2_run1.log` / `run2.log`）⇒ **6/6 md5 完全一致**。

**④ ⛔ 既有 12 个基线 key 零改动**：运行前后逐文件 `md5` 比对 **12/12 完全一致**（快照 `sfx_r2_baseline_before.txt`），字节数也一致（`fire.wav` 19446 等，mtime 仍 `11:41:41`）。

**⑤ 真实清单**（`Get-ChildItem assets/audio -Recurse`：**18 个 `.wav` = 12 基线 + 6 新增**；12 个 `.import` **全部属于基线 12 个**；`bgm/` 仍空）

```
assets/audio/bgm                     (空目录)
assets/audio/sfx/
  arrow.wav                7186            ← 新
  buy.wav                  7002   buy.wav.import            484
  dash.wav                22030   dash.wav.import           487
  enemy_die.wav           39734   enemy_die.wav.import      502
  enemy_windup.wav        33426            ← 新
  fire.wav                19446   fire.wav.import           486
  heal.wav                18564            ← 新
  hit_crit.wav            10998   hit_crit.wav.import       499
  hit.wav                  7708   hit.wav.import            483
  laser.wav               42788            ← 新
  melee_whiff.wav          6998            ← 新
  melee.wav               16684   melee.wav.import          490
  pickup.wav              24720   pickup.wav.import         492
  player_hurt.wav         26468   player_hurt.wav.import    508
  reload.wav              28266   reload.wav.import         493
  room_clear.wav          43114   room_clear.wav.import     504
  ui_click.wav             2470   ui_click.wav.import       499
  wave.wav                51560            ← 新
```

### 1.8 诚实登记（取舍 / 风险 / 我**没有**做的）

1. ⚠ **我无法试听**（本会话没有音频输出通道）。选源**全部靠可量化指标**：文件语义 + 起音时间 + 频谱质心 + **主导频率** + 低频占比 + 时长，并写了 5 个探针脚本留档。**建议接线后由用户/组长试听**，最可能想微调的三条：`wave`（两音钟声动机）、`laser`（比 `fire` 暗的电子释放）、`enemy_windup`（低鸣蓄力）。
2. ⚠ **`arrow` 是"气流破空"而非"弦响"**：CC0 库里**没有**"弓弦释放 + 箭矢飞行"的干净素材（OGA 只搜到 3 条相关的，其中 `Bow & Arrow Shot` 是 **CC-BY-SA 3.0**（作者 dorkster）⇒ **版权传染性，我主动弃用**）。最终用 Swishes 包的**轻质高亮嘶声**（`swish-10`），与 `fire` 的质心差 3.4×。
3. ⚠ **`melee_whiff` 与 `arrow` 同源同包**（都是 Swishes）：靠 **<400 Hz 能量占比 96.6% vs 12.2%**（一闷一脆，差距极大）＋**质心 1626 vs 2042**＋**时长 0.0788 vs 0.0810** 区分。若试听后觉得太像，**换文件即可，不用改代码**（把 §1.3 的源换成 `swish-3`/`swish-13` 重跑）。
4. ⚠ **`heal` 用的是 Interface Sounds 的 UI 上扬音（`maximize_009`）**，不是 RPG "法术"音：我评估过 OGA 的 `80 CC0 RPG SFX`（rubberduck，CC0）与 `3 Heal Spells`（**CC-BY 3.0 + GPL ⇒ 弃用**），前者偏亮且 48 kHz 需重采样 ⇒ 选 Kenney 的**暖色上行**（主导 1143→1571 Hz 上行、质心 1363）。
5. ⚠ **`wave` 的"反向"是"两音下行动机"实现的**（不是"低沉嗡鸣"）：CC0 钟声类素材**处理后质心轨迹都是近平的**（钟的尾音是稳定分音），所以我用**同包两个钟（003→002）下行两音**来做出与 `room_clear`（1760→2353 Hz 上行）**真正相反**的方向。**副作用**：它比单音钟"更响、更像提示"，这是有意的（`Design/20 §1.3` 的 HUD 提示）。
6. ⛔ **本轮未做 `boss` / `boss_die` / `laser_loop` / `hit_<kind>` / `bgm`** —— 见 `Design/18 §7.3` 的登记（`design` 明确"不要找"）。**`assets/audio/bgm/` 仍为空目录**。
7. ⚠ **6 个新文件的 `.import` 尚未生成**（校验器实测 **0 个**）。我**不跑 Godot**（程序侧正在同一时刻跑测试，`AGENTS.md §6 第 9 行`：同一时刻只允许一个实例）⇒ **请组长/程序侧在无人用 Godot 时补跑一次 `--import`**。
8. ⚠ **上一轮遗留的 3 个过期导入**（`buy` / `reload` / `ui_click`，见 `roles/art.md §19.6`）**本轮仍未处理**（不是我的写作用域，且不该由我跑 Godot）。
9. **脚本在工程外**（`D:\Project\_art_preview\`，与 `Q-09` 同类）：本文件 §1.3/§1.4 已把**源文件 md5 + zip md5 + 全部参数**列全，脚本丢失也能按表复原。
10. ⚠ **同包同源风险**：`heal` 与 `enemy_windup` 都取自 Interface Sounds 的 `maximize_*`（009 / 006）——两者的**质心 1363 vs 403 / 主导频率 1143→1571（上行）vs 275→527（上行）**分开，但**它们都是"暗色上行"**。若试听后觉得像，`enemy_windup` 可换 `scifi/forceField_000`（代价：起音 16 ms，会超出"无静音头"的 10% 门槛 ⇒ **需要重新做**，不要只换文件）。
11. ⚠ **同峰值 ≠ 同响度**：6 个新文件的 RMS 是 **−13.40（`heal`）~ −23.80（`wave`）dBFS**，跨度 **10.4 dB**；既有 12 个基线也有跨度（`melee` −22.27 ~ `fire` −16.03，6.2 dB）。**这是"按峰值归一"的必然结果**（契约 §3 只规定峰值 ≤ −3 dBFS，且"音量走总线、不写进 wav"）。⇒ 我**没有**改成响度归一（那会偏离 §19.4 的既有处理链）。若接线后觉得 **`wave`（波次提示）太轻**，**首选在程序侧用 `volume_db`/总线调**，而**不要改 wav**；确实需要按响度重归一，请组长裁决（我重跑即可，文件名不变）。

### 1.9 对外需求（本轮新增）

**对组长**

1. ⚠ **补跑一次 `--import`**：本轮 6 个新 `.wav` **没有 `.import`**（§1.8-7）；同时可一并处理上一轮 `buy`/`reload`/`ui_click` 的过期导入（§1.8-8）。
2. ⚠ **不要在 `task-23` 里改这 6 个 key 的名字或路径** —— 名字是 `Design/18 §7.1/§7.2` 定死的，改名等于白做（`Design/18 §4`「只换文件不改代码」）。
3. 共享层可登记：`assets/audio/sfx/` 现为 **18 个 key**（12 基线 §4 + 6 新增 §7）。
4. ⚠ 我**无法 claim `task-24`**：`team_task_list` 里**没有这个 id**（开工时查过两次）⇒ 请组长确认任务板行是否漏建/编号漂移。

**对程序（`task-23` 接线用，我不改 `scripts/**`、`scenes/**`）**

1. **6 个新 key 已就位**，按 `Design/18 §7` 的触发点取 `res://assets/audio/sfx/<key>.wav`；**缺文件必须静默降级**（`Design/18 §4`）。
2. ⚠ **同一帧叠爆**：`arrow` 一次 burst = 2 发（`burst_interval = 0.14 s`），单条 **0.081 s** ⇒ 允许叠两次不糊；`heal` 每秒 1 跳 ⇒ 单条 **0.21 s**。
3. ⚠ **`laser` 是"释放瞬间"的一次性音，不是持续音**；光束 2.0 s 的持续音 `laser_loop` **本轮不做**（`Design/18 §7.3`）⇒ 不要用 `laser.wav` 去循环。
4. ⚠ `wave` **只在"非最后一波"的新波生成时响**；最后一波清完**只响 `room_clear`**（`Design/18 §7.4-⑩`）。
5. ⚠ `arrow` 与 `fire` 是**两个 key**：射手只响 `arrow`、玩家只响 `fire`，**不得互相借用**（`Design/18 §7.4-⑧` 的负向断言）。
