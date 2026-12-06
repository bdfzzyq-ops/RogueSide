class_name LootTable
extends Resource

## ============================================================================
## 掉落表（**纯数据**）—— `Design/05-001`「📌 掉落定值总览」+ `D-53`~`D-61`
## ============================================================================
##
## 【为什么是"纯数据 + 纯函数"】掉落是**随机抽样**：只有把"抽什么"和"抽几次"做成
## 不依赖场景树的纯计算，测试才能在几千次抽样里验证"宝藏房不出粗劣""Boss 恒 2 把"
## 这类**统计性质**（往场景里塞 1000 只怪是不现实的）。
##   ⇒ 本类只有字段；所有抽样逻辑在 `LootLibrary`（`RefCounted`，全部 `static`）。
##
## 【⚠ 两条别搞混（规格明确写的防误读）】
##   ① **"掉不掉"（内容）** 与 **"什么品质"（权重）** 是**两层**：
##      本表的 `weights` / `min_rarity` 只管**后者**；"这次出不出、出几件"在 `LootLibrary.plan_for()`。
##   ② **阶段机制不改基础权重表**：大关的"上移 + 系数"是**叠加层**（`LootLibrary.apply_stage()`），
##      基础权重**永远不动**（`D-58` ⑥）。
##
## 【⚠ 品质档位用**下标**表示，不用名字】`0..5`。`Design` 的名字是
## 粗劣 / 普通 / 稀有 / 高端 / 罕见 / 传说；`EquipmentData.RARITY_LABELS` 目前是
## 普通 / 精良 / 稀有 / 史诗 / 传说 / 神话 —— **同一批下标、两套叫法**（命名漂移已回报组长），
## 所以本文件**只按下标**实现，注释里同时写设计名与代码名。

## 来源种类（`Design/05-001` 总览表 + `D-61` 的内容规则按它分派）
enum SourceKind {
	NORMAL,          ## 普通怪（含粗劣 40/30/15/10/4/1）
	ELITE,           ## 精英怪（不出粗劣 0/50/25/17/7/2）
	TREASURE,        ## 宝藏房（下限 = 稀有，逐档 20/35/30/15）
	BOSS,            ## Boss 房（必定高端及以上，10:4:1）
	BOSS_PERFECT,    ## Boss 完美通关（`D-59`：**内容相同、品质更高**）
	SHOP,            ## 商店（`D-61` ⑤ 只定了"买新武器旧武器落地"；库存品质分布 ⏳ 待设计给数）
}

## 唯一 id（测试与日志用）
@export var id: String = ""
## `SourceKind`
@export var source_kind: int = SourceKind.NORMAL
## **品质下限**（闭区间）：抽档后先夹到这个下限之上（`D-58` 的各来源下限）
@export var min_rarity: int = 0
## 6 档相对权重（下标 = 品质档；`0.0` = 该档不可能）。**基础权重表不随关卡变化**
@export var weights: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
## `D-59`：完美通关用的表 —— **内容规则与基础表完全一致**，多一次"品质上移一档"
@export var is_perfect: bool = false

func _init(p_id: String = "", p_kind: int = SourceKind.NORMAL, p_min: int = 0,
		p_weights: Array[float] = []) -> void:
	id = p_id
	source_kind = p_kind
	min_rarity = p_min
	if not p_weights.is_empty():
		weights = p_weights

## 权重之和（0 ⇒ 这张表抽不出任何档，属配置错误）
func weight_total() -> float:
	var total := 0.0
	for w in weights:
		total += w
	return total

## 这张表是否只可能在 `[min_rarity, 传说]` 内取值（测试用来钉"下限"）
func possible_rarities() -> Array[int]:
	var out: Array[int] = []
	for i in weights.size():
		if weights[i] > 0.0 and i >= min_rarity:
			out.append(i)
	return out
