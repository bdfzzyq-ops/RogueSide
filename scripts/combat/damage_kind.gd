class_name DamageKind
extends RefCounted

## ============================================================================
## 伤害类型（`DamageKind`）—— `Design/01-006`（唯一事实源）/ `Design/14 §9`
## ============================================================================
##
## 【它解决什么】"不可被武器消除"这件事**在结构上**必须成立，而不是"看起来像"。
## `D-76` 原文：现有"消弹幕"是**节点组近似**（`bullet.gd` 进 `"enemy_projectile"` 组、
## `player.gd` 直接查这个组）⇒ 谁进组谁就被无差别销毁。法师光束若复用这条路，
## "不可消"就只能靠"我记得别把它加进组里"来维持 —— **一改就假**。
## 所以：**攻击方必须显式声明 `damage_kind`**，清除/减伤一律**查表**，不许用
## "有没有 `Projectile` 节点 / 在不在某个组里"**推断**（`Design/01-006` 做法 1 原文）。
##
## 【task-62 · 消费范围已扩大（组长指令）】原本（`Design/14 §9.3`）只贯通
## `PROJECTILE_INTERCEPTABLE` + `LASER` 两条；`task-62` 按「直接开始做第一大关」把
## **6 类的消费点全部落地**：消弹幕（既有，按类型过滤）· **减伤（本轮新增，`TRAP` 唯一跳过）**。
## ⚠ 仍然遵守 §9.2 的管线顺序：`攻击方声明 → 消弹幕判定 → 减伤判定 → Health.take_damage()`，
##   且 **`Health.take_damage()` 的签名与坑位一个字没动**（减伤在**进它之前**做完）。
##
## 【顺序不能改】照 `Design/01-006` 的判定表，便于逐行对照（§9.1）。
##
## 【`task-74` · 减伤从"只有固定点数"扩成两条通道】`Design/05-007 §6`：锻造套四件档 =
## **受到伤害 −15%** ⇒ `apply_reduction()` 多了 **`percent`（(C) 累积小数池）** 与 **`pool`**；
## 返回值由 `int` 改成 `Dictionary {"dealt", "pool"}`（把池带出去）。⚠ **仍是同一个唯一消费点**
##（`Hurtbox.apply_damage()`），⛔ **没有第二条伤害链路**；⛔ 也**没动 `Health.take_damage()` 的签名**。
## ⚠ 顺序 = ① 类型闸门 → ② 入池（按**有效伤害**）→ ③ 取整入账 → ④ 固定点数 → ⑤ 下限 0。
## ⚠ 也**别给攻击方一个"看起来合理"的默认值**（`D-101` ③ 的教训：默认值 ⇒ 漏传静默降级）。
## 宁可让调用方**显式**声明；`Bullet` 上的默认取 `0`（= `MELEE`）只为兼容既有场景，
## **敌人子弹在 `mark_as_enemy()` 里显式改成 `PROJECTILE_INTERCEPTABLE`**。
## 【`task-62` 补齐】`Hitbox.damage_kind`（近战）与 `Hurtbox.receive_hit(..., damage_kind)`
## **默认 `-1`（= 未声明）**，不再借 `MELEE` 当默认 —— 未声明走**保守分支**（不可消、不减伤），
## 与 `is_known()` / `damage_reduction_eligible()` 的既有口径一致。
enum Kind {
	MELEE = 0,                     # 近战：挥砍 / 戳刺 / 冲撞（含）
	PROJECTILE_INTERCEPTABLE = 1,  # 可击落弹幕：普通弹幕 / 投射物（**唯一可被消**）
	LASER = 2,                     # 激光：不可击落、可被减伤 ← 法师光束
	TRAP = 3,                      # 陷阱：环境伤害（**唯一不受减伤**）
	EXPLOSION = 4,                 # 爆炸：范围伤害
	DOT = 5,                       # 持续伤害：中毒 / 灼烧（同源刷新、不叠层）
}

## 6 类配置表：`Kind → {display_name, can_be_intercepted, damage_reduction_eligible, hud_color}`。
##
## 【四字段来源】`Design/01-006` E47 定死这四列；`Design/14 §9.1` 给出前 3 列的取值。
## 【`hud_color` 的取值纪律】《美术规范》§六「颜色只能从 `palette.gd` 取」⇒ **只引用既有常量**，
## 不就地写 `Color(...)`。⚠ `Palette` 里**没有** `TEXT` / `DANGER` / `HEAL` 三个名字
##（我第一版凭印象写了它们 ⇒ 编译期就会红）⇒ 这里用**语义最近的既有常量**：
## `TRAP` 借 `STEEL_MID`（陷阱的金属色）、`DOT` 借 `GOBLIN_Y_MID`（毒/灼烧的黄绿）。
## ⚠ `hud_color` 本轮**没有消费点**（`Design/14 §9.3`：按类型取色**不做**），
## 它只是配置数据；将来真要用色请先让美术给"伤害类型色板"，再回改这里。
const TABLE: Dictionary = {
	Kind.MELEE: {
		"display_name": "近战", "can_be_intercepted": false,
		"damage_reduction_eligible": true, "hud_color": Palette.HIT_WHITE,
	},
	Kind.PROJECTILE_INTERCEPTABLE: {
		"display_name": "可击落弹幕", "can_be_intercepted": true,
		"damage_reduction_eligible": true, "hud_color": Palette.BULLET_MAIN,
	},
	Kind.LASER: {
		"display_name": "激光", "can_be_intercepted": false,
		"damage_reduction_eligible": true, "hud_color": Palette.HIT_ORANGE,
	},
	Kind.TRAP: {
		"display_name": "陷阱", "can_be_intercepted": false,
		"damage_reduction_eligible": false, "hud_color": Palette.STEEL_MID,
	},
	Kind.EXPLOSION: {
		"display_name": "爆炸", "can_be_intercepted": false,
		"damage_reduction_eligible": true, "hud_color": Palette.HIT_GOLD,
	},
	Kind.DOT: {
		"display_name": "持续伤害", "can_be_intercepted": false,
		"damage_reduction_eligible": true, "hud_color": Palette.GOBLIN_Y_MID,
	},
}

## 全部枚举值（顺序 = 声明序；断言用它钉"6 类齐全、顺序不错"）
static func all_kinds() -> Array[int]:
	return [
		Kind.MELEE, Kind.PROJECTILE_INTERCEPTABLE, Kind.LASER,
		Kind.TRAP, Kind.EXPLOSION, Kind.DOT,
	]

## 某一类是否有配置行（**唯一允许的"这个值合法吗"判据**）
static func is_known(kind: int) -> bool:
	return TABLE.has(kind)

## 某一类的配置字典（未知返回空字典 ⇒ 调用方走保守分支，不要瞎猜）
static func config(kind: int) -> Dictionary:
	return TABLE.get(kind, {})

## 这一类**能不能被近战清掉**。**这是消弹幕的唯一判据**（`Design/14 §9.2` 第一步）。
## ⚠ 未知类型一律返回 `false`（保守侧）：宁可砍不掉，也不要把"没声明的东西"当弹幕清掉。
static func can_be_intercepted(kind: int) -> bool:
	return bool(TABLE.get(kind, {}).get("can_be_intercepted", false))

## 【`task-62`】这一类吃不吃减伤。`TRAP` 是唯一 `false`（`Design/01-006` 的边界规则）。
## ⚠ **唯一消费点 = `apply_reduction()`**（本函数是它的判据）—— 别在别处再写一遍 `if kind == TRAP`。
static func damage_reduction_eligible(kind: int) -> bool:
	return bool(TABLE.get(kind, {}).get("damage_reduction_eligible", false))

## 【`task-74`】小数池的量化粒度（见 `apply_reduction()` 里那段"浮点量化"注释与实测数据）。
## 取 `1e-6`：远小于本工程"1 点伤害"这一最小可感差值、又远大于二进制浮点的累加误差（1e-15 级）。
const POOL_QUANTUM: float = 0.000001

## 【`task-62` / `task-74`】**减伤判定的唯一消费点**（`Design/01-006` 判定管线第二步）。
##
## 输入：`kind`（攻击方声明）· `amount`（原始伤害）· `flat`（固定点数通道）
##   · `percent`（**百分比通道，`0.0~1.0` 的小数**；数据层写 `15.0`，由调用方 `/100.0`）
##   · `pool`（**上一次结算后的小数池**，调用方保管 —— 见 `Design/05-007 §6.3`）
## 输出：`{"dealt": int, "pool": float}` = 本次实际结算的伤害 / 本次结算后的池值
##   （`Health.take_damage()` 收的是 `dealt`；`pool` 由 `Hurtbox.apply_damage()` 原样存回）。
##
## 【公式 = `Design/05-007 §6.4` 的 12 行，一处定义、⛔ 别在别处再写一遍】
##   1  if not eligible(kind): return {amount, pool}   # 闸门：TRAP / 未知 ⇒ 两通道一起跳过，**且不进池**
##   2  p := clampf(percent, 0, 1)
##   3  if p > 0: pool += amount × p            # ① 先按**有效伤害**往池里存（固定点数不影响攒池）
##   4            cut = min(floor(pool), amount) # ② 取池的整数部分；⛔ 不许超过本次伤害（池不会变负）
##   5            pool -= cut                    # ③ 只扣实际用掉的份额，被截断的留在池里（守恒式）
##   6  after := amount − cut ⇒ 再减 flat ⇒ 下限 0
##
## 【为什么是"池"而不是逐次乘 0.85（`Design/05-007 §6.5` 的 (A)/(B) 留档）】
## 主力伤害就是 **2 点**：(A) 向下取整 `floor(2×0.85)=1` ⇒ 实际减 **50%**（悄悄加强）；
## (B) `round(2×0.15)=0` ⇒ **恒不生效**。**(C) 长期恰好 −15%，且对 2 点伤害可感知**
##  ⇒ 连打 10 次 2 点：减伤落在第 4/7/10 次（每次减 1 点）= 20 点的 15.0%，终态池 `0.0`。
##
## 【规则（照表，⛔ 不写 if-else 特例）】
##   · `TRAP` ⇒ **唯一跳过减伤**的类型（`damage_reduction_eligible == false`）⇒ **两个通道一起跳过、池原样返回**；
##   · 其余 5 类 ⇒ 上面的式子；
##   · **未知 / 未声明类型（`-1`）⇒ 与配置表一致的保守分支：不减伤**（`damage_reduction_eligible()`
##     对未知返回 `false`）⇒ 宁可"没减"也不要凭猜减免。
## 【下限（`task-73` 已唯一定义，不再是 ⬜）】**`dealt` 不保底、下限 `0`** —— 1 点伤害会被减成 0
##（约每 6.67 次命中一次）；与 `D-92`（治疗保底 1 点）**刻意不对称**（`Design/05-007 §6.5-a`）。
## ⚠ `dealt == 0` 时 `Health.take_damage(0)` **仍会发 `damaged` 信号**（受击音/闪白/击退照旧）——
##   那是既有行为、**不是本轮引入的**；要不要"减成 0 ⇒ 完全无事发生"属另开的规格（§6.5-a 明文本轮不做）。
##
## 【零漂移】`percent == 0.0 且 flat == 0` ⇒ `pool` 原样返回、`dealt == maxi(amount, 0)`，
##   与 `task-62` 的旧实现**逐位一致**（今天游戏内两者都恒为 0 ⇒ 行为零变化）。
## 【`D-190` 族属减伤】`extra_percent` = **按攻击方族属生效的百分比减伤**（0.0~1.0 小数），
## 与 `percent` **相加**后一起进同一个小数池 —— 例：哥布林套装 2 件 = 受哥布林伤害 −5%
## ⇒ `Hurtbox` 读到 `from_family == &"goblin"` 时传 `extra_percent = 0.05`。
## ⚠ **仍然只有这一条减伤链路、一个池**：⛔ 不许为族属另开"先乘 0.95"的第二条路
##（那会让守恒式 `P = percent × S − C` 出现两份账）。
## 【`D-215` 沙漠死神法阵】**增伤通道** `bonus_percent`（0.0~1.0 小数）：法阵内玩家"受到伤害 +30%"。
## ⚠ 与减伤链**同一条式子**：先走 ①池→②取整→③扣固定值，**最后**再乘 `(1 + bonus)` 取整
##   （增伤只放大"真正落地的伤害"，不参与池记账 ⇒ 守恒式 `P = percent × S − C` 不受影响）。
## ⛔ 不许把增伤做成 `percent` 的负数（那会把池记账一起搞乱）；默认 0.0 ⇒ 与旧版逐位一致。
static func apply_reduction(kind: int, amount: int, flat: int = 0,
		percent: float = 0.0, pool: float = 0.0, extra_percent: float = 0.0,
		bonus_percent: float = 0.0) -> Dictionary:
	if not damage_reduction_eligible(kind):
		# 闸门：不可减类型的**两个通道一起跳过**，并且**不进池**（⛔ 不为 TRAP 开特例）
		return {"dealt": amount, "pool": pool}
	var p := clampf(percent + extra_percent, 0.0, 1.0)
	var new_pool := pool
	var pct_cut := 0
	if p > 0.0:
		# ⚠ `p == 0` ⇒ 池**冻结**：既不攒也不花（4 件掉到 3 件时池值逐位保留，见 §6.6 ⑧）
		new_pool += float(amount) * p
		pct_cut = mini(int(floor(new_pool)), amount)
		new_pool -= float(pct_cut)
		# 【浮点量化 —— 照 `§6.4` 的式子外加的唯一一步，⛔ 不许再改别的】
		# 原因（实测，2026-10-16）：二进制浮点累加会让本来是 `1.0` 的池落到 `0.9999999999999998`
		#（`0.9 + 0.3` 这一步），`floor` 就判成 0 ⇒ 与 `§6.5-c` 的表差一次、`§6.6 ③④` 的
		# `[2,2,2,1,2,2,1,2,2,1] / C==30 / 承受==170 / 池==0.0` **全部落空**
		#（实测字面版：2 点 ×100 ⇒ **C=29 / 承受 171 / 池≈1.0**；×1000 ⇒ C=299）。
		# 量化到 `POOL_QUANTUM`（= 1e-6）只消掉 1e-15 级的表示误差：
		# 真实池值恒为 `有效伤害 × percent` 的整数倍（本工程的 percent = 15% ⇒ 15 的倍数 / 100），
		# 距整数最近的合法值也有 0.15 ⇒ **不可能**被这步误判（不改变任何 `floor` 判定）。
		# ⇒ 守恒式 `P = percent × S − C` 与 `§6.5-c` 的逐次序列**同时**成立。
		new_pool = snappedf(new_pool, POOL_QUANTUM)
	var after := amount - pct_cut
	var cut := maxi(flat, 0)
	var dealt := maxi(after - cut, 0)
	if bonus_percent > 0.0:
		# 【D-215】+30% ⇒ `round(2 × 1.3) = 3`（用 round 不用 ceil：1 点伤害 ×1.3 仍是 1 点，
		# 不会因为"法阵"把每一下普通攻击都抬成 2 点）
		dealt = int(round(float(dealt) * (1.0 + clampf(bonus_percent, 0.0, 5.0))))
	return {"dealt": dealt, "pool": new_pool}

static func display_name_of(kind: int) -> String:
	return String(TABLE.get(kind, {}).get("display_name", "未知"))

## HUD/日志用的显示色（**从 `Palette` 取**，《美术规范》§六：不许就地写死颜色）
static func hud_color_of(kind: int) -> Color:
	return TABLE.get(kind, {}).get("hud_color", Palette.HIT_WHITE)
