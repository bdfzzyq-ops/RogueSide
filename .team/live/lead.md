status: done
task: 每把武器独有攻击音效（D-332）：25 把 25 个 key、23 个新 wav + 唯一出处表 + 测试
at: 2026-10-25 21:40
role: lead
note: 用户 2026-10-25：「武器的攻击音效每一把武器也都尽量选择不同的」。① 合成 23 个新 wav（`assets/audio/sfx/fire_*.wav` / `melee_*.wav`：44100 单声道 16-bit、0.10~0.36s、峰值 −3.6 dBFS、无静音头），手枪沿用 `fire`、祭祀沿用 `spray` ⇒ 25 把 25 个 key。② 接线：`WeaponLibrary.ATTACK_SFX`（25 条，唯一出处）由 `create()` 按 `is_melee()` 分流写 `fire_sfx`/`melee_sfx`；新增 `WeaponData.melee_sfx`，`_begin_swing()` 改读它（原来硬编码 `melee`）；删掉祭祀工厂里的内联 `spray`。③ 口径：一次扳机只响一次（三连发多颗不逐颗响）；敌人 `arrow`/`laser` 不进表。④ 测试：g09 201 → 204/0（+3：手枪 key 仍是 fire / 25 把文件齐全 / 25 个 key 两两不同），g10 761/0；权威全量 **lead221（-FixedFps 60）= 3085 / 0 / PASS / EXIT=0**、SCRIPT ERROR 0。⑤ 按 D-331 未出包。⚠ 规格漂移：`Design/18 §7` 需设计侧补登记 23 个新 key（Q108）。落档 D-332 / STATE §131aq / INTERFACE §111 / Q108 / BOARD T10-5；生成脚本 `.team/tools/gen_attack_sfx.py`。PixelLab 余额 326 未动。
