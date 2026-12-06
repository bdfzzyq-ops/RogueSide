class_name Crit
extends RefCounted

## 【`D-227`】暴击率溢出转化（`Design/01:61-77`，E58 / E69 已确认）
##
## 规则：**汇总所有来源的暴击率（加法）→ 若 > 100%，溢出部分按 1:1 转成暴击伤害，
## 暴击率封顶 100%**。
##   - 例：最终暴击率 130% ⇒ 溢出 30% ⇒ 暴击伤害 200% → **230%**
##   - 1% 暴击率 = 1% 暴击伤害（`E69` 明确 1:1，不是 2:1 也不是对数）
##   - 为什么重要：100% 已经"每击必暴"，再堆暴击率本来是纯浪费 ⇒ 转成暴伤才不贬值
##
## ⚠ 口径：本项目暴击率一律用**小数**存储（`0.25` = 25%），所以"100%"就是 `1.0`，
##   溢出的换算也在这条小数轴上做（`rate - 1.0` 直接加到倍率的**倍率差**上）。
## ⚠ 汇总仍走**加法**（`Design/01:73-74`）：各来源用加法叠，否则溢出判定不可预测。
## ⛔ 只有两个消费点算暴击：`Hitbox`（近战 / 敌人近战）与 `Bullet`（远程）。
##   两边都必须走这里，⛔ 不许各写一份（写两份必然漂）。

const MAX_RATE: float = 1.0

## 实际掷骰用的暴击率：封顶 100%（>100% 的部分已经不参与判定）。
static func effective_rate(rate: float) -> float:
	return clampf(rate, 0.0, MAX_RATE)

## 溢出量（小数轴；未溢出返回 0）。`1.30` ⇒ `0.30`。
static func overflow_bonus(rate: float) -> float:
	return maxf(0.0, rate - MAX_RATE)

## 结算用的暴击倍率 = 武器自身倍率 + 溢出量（1:1 转暴伤）。
## `multiplier(2.0, 1.30) == 2.30`（即 200% → 230%）。
static func multiplier(base_multiplier: float, rate: float) -> float:
	return maxf(1.0, base_multiplier) + overflow_bonus(rate)
