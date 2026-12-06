class_name SaveData
extends Resource

## ============================================================================
## 元进度存档
## ============================================================================
##
## 【Record 08-001 的全部要求，逐条对齐】
##   ✅ 单存档：不做"存档 1 / 存档 2"，一个玩家一份进度
##   ✅ 自动保存：不要求玩家手动点（触发点见 App 的调用处）
##   ✅ 本地 user:// ：先不做云同步
##   ✅ 版本号 + 迁移：`version` 字段 + `_migrate()` 逐级升级
##   ✅ 损坏兜底：读不出来就备份坏档 + 重建，**绝不崩**
##   ✅ 原子写入：见 SaveIO
##   ✅ 不能每帧写盘：只在结算 / 解锁 / 购买 / 退出时落盘
##
## 【刻意不存的东西】局内状态（局内等级 / 经验 / 金币 / 当前血量 / 当前装备）。
## 按 Record 02-004 它们"一局一清"，属于运行时容器，存档里出现它们就是 bug。
##
## 【测试隔离】`path` 是 static，自动化测试会把它改到临时文件，
## 避免污染开发者的真实存档（08-001 实现建议第 3 点明确警告过这一点）。

const CURRENT_VERSION := 1

static var path: String = "user://save.tres"

@export var version: int = CURRENT_VERSION

# ---------------------------------------------------------------- 货币与账号
@export_group("货币与账号等级")
## 高级货币。【Record 02-009 / D5】解锁角色、升级角色局外等级、抽卡**暂时**共用它，
## 后期要拆出独立的抽奖货币 —— 所以它的**来源与消耗必须走配置**，
## 不能把"抽卡消耗 = 高级货币"硬编码进抽卡逻辑。
@export var premium_currency: int = 0
## 账号等级：永久、全局（区别于"角色局外等级"和"局内角色等级"，三层别混，02-009）
@export var account_level: int = 1
@export var account_exp: int = 0

# ---------------------------------------------------------------- 角色
@export_group("角色")
## 角色 id → 局外等级（02-008 / 02-015）
@export var character_levels: Dictionary = {}
## 【`D-274`】角色**局外经验**：`{角色 id: 当前等级内的经验}`（满级清 0）。
## 生产端只有 `add_character_exp()`；⛔ 别在别处直接改这个字典。
@export var character_exp: Dictionary = {}
## 已解锁的角色 id
@export var unlocked_characters: Array[String] = []
## 角色 id → 当前装备的皮肤 id（缺省 / 没拥有 ⇒ 回默认外观）
@export var equipped_skins: Dictionary = {}
## 【`D-226` 用户 2026-10-21 大厅面板】角色 id → 选定的**初始武器** id。
## 空 / 不合法 ⇒ 回 `CharacterData.base_weapon_id`（游侠 pistol / 武士 katana）。
## ⚠ 只记选择，不改 `CharacterData` 常量：`character_from_lobby()` 拿到的是一份新实例，
##   开局前在那份实例上改 `base_weapon_id` ⇒ 不会漏到别的局、也不会改动资源本体。
@export var starter_weapons: Dictionary = {}

## 【`D-230` 祈愿】玩家选中的 4 个防具槽（下标指向 `SlotIds.ARMOR`，0..12）。
## ⚠ 这是**持续生效的偏好**（`Design/02` E35：「祈愿次数无限可以随时修改」）⇒ 存盘；
## ⛔ 不要跟"本局装备"混在一起（本局装备不进存档）。
@export var wish_slots: Array[int] = []
## 【`D-240`】大厅立绘面板的技能描述档：`false` = 大致（默认）/ `true` = 详细。
## 用户 2026-10-23：「立绘界面应当显示角色的大致技能而非详细文本，并给出一个开关」。
@export var skill_detail: bool = false
## 抽奖攒下的免费次数（`D-210` 的"+1"：本次免费再抽一次，可叠加）
@export var gacha_free_pulls: int = 0
## 已满足的解锁条件（条件逻辑本身不落盘，可随版本调整，见 02-008 做法 5）
@export var unlock_flags: Dictionary = {}

# ---------------------------------------------------------------- 外观
@export_group("外观")
## 已拥有的皮肤 id（02-009）
@export var owned_skins: Array[StringName] = []  # `D-210`：皮肤 id 与 `Skins.LIST` 同型
@export var equipped_lobby_skin: String = ""

# ---------------------------------------------------------------- 统计
@export_group("统计")
@export var total_runs: int = 0
@export var best_room: int = 0
@export var total_kills: int = 0
## 【`D-266`】按武器记的三项账：`{武器 id: {"acquired": 获取次数, "clears": 持有通关, "kills": 击杀}}`。
## 收藏室详情页读它；⛔ 只增不减（老存档没有这个字段 ⇒ 读出来是空表，显示 0）。
@export var weapon_stats: Dictionary = {}

# ============================================================ 便捷查询

func is_character_unlocked(id: String) -> bool:
	return id in unlocked_characters

func character_level(id: String) -> int:
	return int(character_levels.get(id, 1))

## 【`D-274`】某角色在当前等级里已经攒了多少经验（满级恒为 0）。
func character_exp_of(id: String) -> int:
	if character_level(id) >= MetaProgress.MAX_LEVEL:
		return 0
	return maxi(0, int(character_exp.get(id, 0)))

## 【`D-274`】累加角色局外经验，够就自动升级；返回**升了几级**。
## ⚠ 唯一写入口：结算 `game.gd::_finish_run()` 调它，UI 只读。满级后经验清零不再攒。
func add_character_exp(id: String, amount: int) -> int:
	if id.is_empty() or amount <= 0:
		return 0
	var lv := character_level(id)
	if lv >= MetaProgress.MAX_LEVEL:
		character_exp[id] = 0
		return 0
	var exp := character_exp_of(id) + amount
	var gained := 0
	while lv < MetaProgress.MAX_LEVEL:
		var need := MetaProgress.exp_need(lv)
		if need < 0 or exp < need:
			break
		exp -= need
		lv += 1
		gained += 1
	if lv >= MetaProgress.MAX_LEVEL:
		exp = 0
	character_exp[id] = exp
	character_levels[id] = lv
	return gained

func set_character_level(id: String, level: int) -> void:
	character_levels[id] = maxi(1, level)

## 【`D-226`】角色选的初始武器（没有记录 ⇒ 空串，调用方回落到角色默认值）。
## 【`D-252` 退役】大厅已不能选初始武器（`D-240`）⇒ 初始武器一律取 `CharacterData.base_weapon_id`。
## 本函数与 `set_starter_weapon()` 保留只为旧存档字段可读；⛔ 不要再拿它决定开局武器。
func starter_weapon_for(id: String) -> String:
	return String(starter_weapons.get(id, ""))

func set_starter_weapon(id: String, weapon_id: String) -> void:
	starter_weapons[id] = weapon_id

## 【`D-266`】某把武器的三项统计（读出一定是三键齐全的字典，缺项补 0）。
func weapon_stat(id: String) -> Dictionary:
	var d: Dictionary = weapon_stats.get(id, {})
	return {
		"acquired": int(d.get("acquired", 0)),
		"clears": int(d.get("clears", 0)),
		"kills": int(d.get("kills", 0)),
	}

## 【`D-266`】加一笔账。`key` 只允许 acquired / clears / kills 三选一。
## ⚠ 落盘由调用方决定（获取次数会立刻 `App.persist_save()`；击杀攒在内存里随结算一起落盘）。
func bump_weapon_stat(id: String, key: String, n: int = 1) -> void:
	if id.is_empty() or n == 0:
		return
	if key != "acquired" and key != "clears" and key != "kills":
		push_warning("[SaveData] 未知的武器统计键：%s" % key)
		return
	var d: Dictionary = weapon_stats.get(id, {})
	d[key] = int(d.get(key, 0)) + n
	weapon_stats[id] = d

## 升到下一级还需要多少经验。
## 【自主决定】Record 没给账号等级的经验公式（02-009 的待定项①也没答），
## 先用最简单的线性递增，方便以后换成配置表。
static func exp_to_next_level(level: int) -> int:
	return 100 * maxi(1, level)

# ============================================================ 一局结算

## 把一局的成绩发成局外奖励。由结算界面调用，调用后由 App 落盘。
##
## 【自主决定】下面两个公式 Record 没写（02-009 待定项①："账号等级的经验来源是
## 局外结算按一局表现发放，还是按游玩时长？"—— 未决）。我先按**一局表现**发放，
## 因为这样玩家能感觉到"打得深 = 有回报"。
## 换成按时长只需改这两个函数。
static func run_exp_reward(rooms_cleared: int, kills: int) -> int:
	return rooms_cleared * 10 + kills * 2

## 【`D-214` 用户 2026-10-20 口径】局外货币（抽奖货币）按**进度**发：
##   击杀小兵 +1（召唤物不算）／ 剩余金币每 100 枚 +1 ／ 关卡数 *10。
## ⚠ `minion_kills` 是"非召唤、非 Boss"的击杀数（`GameController.run_minion_kills`）。
static func run_currency_reward(minion_kills: int, gold_left: int, stage: int) -> int:
	return maxi(0, minion_kills) + maxi(0, gold_left) / 100 + maxi(1, stage) * 10

## 记录一局的结果并结算局外奖励。返回本次发到的奖励（给结算界面显示）。
func record_run(rooms_cleared: int, kills: int, minion_kills: int = -1, gold_left: int = 0,
		stage: int = 1) -> Dictionary:
	total_runs += 1
	total_kills += kills
	best_room = maxi(best_room, rooms_cleared)

	var exp := run_exp_reward(rooms_cleared, kills)
	# 【`D-214`】`minion_kills < 0` ⇒ 调用方没给（老签名）⇒ 退回"全部击杀"口径，⛔ 不是 0。
	var mk := kills if minion_kills < 0 else minion_kills
	var currency := run_currency_reward(mk, gold_left, stage)
	account_exp += exp
	premium_currency += currency

	# 账号经验可能一次连升好几级
	var levels_gained := 0
	while account_exp >= exp_to_next_level(account_level):
		account_exp -= exp_to_next_level(account_level)
		account_level += 1
		levels_gained += 1

	return {
		"exp": exp,
		"currency": currency,
		"levels_gained": levels_gained,
		"account_level": account_level,
	}

# ============================================================ 读写

static func create_default() -> SaveData:
	var s := SaveData.new()
	# 【自主决定】原型阶段两个已有角色都默认解锁 ——
	# 不夺走玩家现在就能玩的东西。角色解锁系统是**数据驱动且可用的**，
	# 只是还没有"未解锁的角色"来展示它（Record 02-009 也说内容可以后做、流程要先有）。
	s.unlocked_characters = ["ranger", "samurai"]
	s.character_levels = {"ranger": 1, "samurai": 1}
	return s

static func load_or_create() -> SaveData:
	if not FileAccess.file_exists(path):
		var fresh := create_default()
		fresh.persist()
		return fresh

	var res := ResourceLoader.load(path, "Resource", ResourceLoader.CACHE_MODE_IGNORE)
	var data := res as SaveData
	if data == null:
		push_warning("[SaveData] 存档无法读取，已备份并重建：%s" % path)
		SaveIO.backup_corrupt(path)
		var fresh := create_default()
		fresh.persist()
		return fresh

	data._migrate()
	return data

func persist() -> bool:
	version = CURRENT_VERSION
	return SaveIO.write_atomically(self, path)

## 逐级迁移到当前版本。
##
## 【写法要求（08-001 实现建议第 2 点）】**逐级**升级（v1→v2→v3），
## **不要**写"从任意旧版本直接跳到最新"的巨型 if —— 版本一多就无法维护。
## 加新版本时，在 match 里加一个分支 + 写一个迁移函数即可。
func _migrate() -> void:
	while version < CURRENT_VERSION:
		match version:
			# 1:
			# 	version = 2
			# 	_do_migration_v1_to_v2()
			_:
				# 没有对应迁移函数 = 这个档太旧，走兜底重建，不崩也不丢人
				push_warning("[SaveData] 没有 v%d 的迁移函数，重建新档" % version)
				var fresh := create_default()
				version = fresh.version
				premium_currency = fresh.premium_currency
				account_level = fresh.account_level
				account_exp = fresh.account_exp
				character_levels = fresh.character_levels
				character_exp = fresh.character_exp
				unlocked_characters = fresh.unlocked_characters
				unlock_flags = fresh.unlock_flags
				owned_skins = fresh.owned_skins
				equipped_lobby_skin = fresh.equipped_lobby_skin
				return
