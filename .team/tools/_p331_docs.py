# -*- coding: utf-8 -*-
"""D-331 落档：出包只在用户点名时执行。"""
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


def replace_once(rel, old, new):
    path, eol, text = read(rel)
    assert text.count(old) == 1, "%s: 命中 %d 次" % (rel, text.count(old))
    save(path, eol, text.replace(old, new))


def append(rel, block):
    path, eol, text = read(rel)
    save(path, eol, text.rstrip("\n") + "\n\n" + block.strip("\n") + "\n")


# DECISIONS
append(".team/DECISIONS.md", """
## D-331 · 2026-10-25 · 出包只在用户点名时执行（"不用每次都打包"）

用户 2026-10-25 21:2x：「不用每次都打包」。

背景：本轮先按用户指令打了 `D-329` 的包，随后同一轮又为 `D-330`（专属弹体贴图）自动重打了一次 ——
用户认为"每次改完都跟一次包"没有必要，也浪费导出/压缩时间。

规则（覆盖 `INTERFACE §100` 的触发条件）：
- **只有用户明确说「打包 / 出包 / 要个包」时才执行** `--import → --export-release → 冒烟 → README → zip`；
  ⛔ 改完代码 / 素材**不自动出包**，即使改动"看起来该随包"。
- 一次出包只代表**出包那一刻**的代码；之后的改动不回溯、不自动重打，等用户下一次点名。
- 不打包不影响验收：仍按单组 `gNN` + 权威全量（`freeze-run.ps1 -FixedFps 60`）给基线数字。
- 已产出的 `build/` 产物保留原样；除非用户点名重打，否则不覆盖。

落点：`INTERFACE §100`「何时出包」行改写；`BOARD` 第 10 轮 T10-4 备注。
""")

# INTERFACE §100 触发条件
replace_once(
    ".team/INTERFACE.md",
    '| 何时出包 | 只有用户明确说"要包"，⛔ 不自动出（旧规矩：m09094） |',
    '| 何时出包 | 只有用户明确说「打包 / 出包 / 要个包」才执行；⛔ **改完代码/素材不自动跟包**（`D-331`，用户 2026-10-25：「不用每次都打包」）｜一次包只覆盖出包那一刻，后续改动不回溯（旧规矩：m09094） |',
)

# BOARD T10-4 备注
replace_once(
    ".team/BOARD.md",
    "| T10-4 | **所有武器弹体专属贴图**（`D-330`）：14 张新 PNG + `BULLET_TEXTURES` 统一下发 + 测试反转 | ✅ | g09 201/0、g10 761/0；`lead220` 3082/0；exe 123,694,632 B |",
    "| T10-4 | **所有武器弹体专属贴图**（`D-330`）：14 张新 PNG + `BULLET_TEXTURES` 统一下发 + 测试反转 | ✅ | g09 201/0、g10 761/0；`lead220` 3082/0；exe 123,694,632 B（`D-331`：包已出，之后改动不自动重打） |",
)

print("D-331 DONE")
