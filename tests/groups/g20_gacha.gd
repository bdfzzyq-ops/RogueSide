extends TestBase

## ============================================================================
## `g20_gacha` —— 抽奖（`D-210`）
## ============================================================================
##
## 概率口径（用户 2026-10-19 原话，见 `scripts/data/gacha.gd` 头注释）：
##   货币 80%（50=40% / 100=30% / 500=7.5% / 1000=2.5%）、免费再抽 10%、皮肤 10%。
## 断言分三层：①纯数据表 ②大样本分布（固定种子）③存档应用（钱/免费次数/皮肤）。

const GROUP_ID := &"g20_gacha"
const ROLLS: int = 20000


func run_all() -> void:
	await _test_table()
	await _test_distribution()
	await _test_apply()
	await _test_pull_cost()
	await _test_currency_faucet()
	await _test_wheel_screen()  # 【D-272】抽奖转盘


## ① 纯数据：概率表、总概率、奖池清单
func _test_table() -> void:
	print("[D-210 ① 概率表 / 奖池]")
	var money := 0.0
	for row in Gacha.MONEY_TABLE:
		money += float(row[1])
	_check("① 货币档位 = 50/100/500/1000，概率 40/30/7.5/2.5", Gacha.MONEY_TABLE.size() == 4)
	_check("① 货币总概率 = 80%", is_equal_approx(money, 0.80), "%.4f" % money)
	_check("① 免费再抽 = 10%", is_equal_approx(Gacha.FREE_PULL_CHANCE, 0.10))
	_check("① 皮肤总概率 = 10%（不随皮肤数量变）", is_equal_approx(Gacha.SKIN_CHANCE, 0.10))
	_check("① 三块加起来 = 100%", is_equal_approx(money + Gacha.FREE_PULL_CHANCE + Gacha.SKIN_CHANCE, 1.0))
	_check("① 单抽消耗 = 500 局外货币", Gacha.COST == 500)
	_check("① 奖池里有游侠 JK / 武士蕾丝，且不含默认外观",
		Skins.pool().has(&"ranger_jk") and Skins.pool().has(&"samurai_lace")
		and not Skins.pool().has(&"ranger_base") and not Skins.pool().has(&"samurai_base"))
	_check("① 皮肤文案 4 行（货币 4 + 免费 1 + 皮肤 1 压缩成行）", Gacha.odds_lines().size() >= 5,
		"lines=%d" % Gacha.odds_lines().size())


## ② 大样本：用固定种子滚 20000 次，检查比例（容差见下）
func _test_distribution() -> void:
	print("[D-210 ② 大样本分布（固定种子 %d 次）]" % ROLLS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261019
	var owned: Array = [&"ranger_base", &"samurai_base"]
	var money := {50: 0, 100: 0, 500: 0, 1000: 0}
	var free := 0
	var skin := 0
	var other := 0
	for i in ROLLS:
		var r := Gacha.roll(rng, owned)
		match String(r.kind):
			"currency":
				var a := int(r.amount)
				if money.has(a):
					money[a] += 1
				else:
					other += 1
			"free_pull":
				free += 1
			"skin":
				skin += 1
			_:
				other += 1
	var n := float(ROLLS)
	_check("② 50 货币 ≈ 40%", absf(money[50] / n - 0.40) < 0.02, "%.3f" % (money[50] / n))
	_check("② 100 货币 ≈ 30%", absf(money[100] / n - 0.30) < 0.02, "%.3f" % (money[100] / n))
	_check("② 500 货币 ≈ 7.5%", absf(money[500] / n - 0.075) < 0.01, "%.3f" % (money[500] / n))
	_check("② 1000 货币 ≈ 2.5%", absf(money[1000] / n - 0.025) < 0.007, "%.3f" % (money[1000] / n))
	_check("② +1 ≈ 10%", absf(free / n - 0.10) < 0.01, "%.3f" % (free / n))
	_check("② 皮肤 ≈ 10%（2 件未拥有平分）", absf(skin / n - 0.10) < 0.01, "%.3f" % (skin / n))
	_check("② 没有未知结果", other == 0, "other=%d" % other)


## ③ 存档应用：钱进账、+1 计数、皮肤解锁 + 自动装备、全拥有 ⇒ 折现
func _test_apply() -> void:
	print("[D-210 ③ 存档应用]")
	App.save_data().owned_skins = []
	App.save_data().equipped_skins = {}
	App.save_data().gacha_free_pulls = 0
	App.save_data().premium_currency = 0

	App.gacha_apply({"kind": &"currency", "amount": 1000})
	_check("③ 1000 货币入账", App.save_data().premium_currency == 1000)

	App.gacha_apply({"kind": &"free_pull"})
	_check("③ +1 记成免费次数", App.save_data().gacha_free_pulls == 1)

	var res := App.gacha_apply({"kind": &"skin", "skin": &"ranger_jk"})
	_check("③ 皮肤进 owned_skins", App.save_data().owned_skins.has(&"ranger_jk"))
	_check("③ 抽到即自动装备", String(App.save_data().equipped_skins.get("ranger", "")) == "ranger_jk")
	_check("③ 有中文文案", String(res.get("text", "")).find("校园 JK") >= 0, String(res.get("text", "")))

	# 全部拥有 ⇒ roll 只会给折现
	var all_owned: Array = Skins.pool()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var refund_got := false
	for i in 2000:
		var r := Gacha.roll(rng, all_owned)
		# 皮肤档在"全拥有"时**折成货币**返回（`kind = currency` + `refund = true`）
		if String(r.kind) == "currency" and bool(r.get("refund", false)):
			refund_got = int(r.amount) == Gacha.DUP_SKIN_REFUND
			break
	_check("③ 皮肤全拥有 ⇒ 皮肤档折现 500", refund_got)

	App.save_data().premium_currency = 0
	App.save_data().gacha_free_pulls = 0


## ④ 抽一次：扣 500；有免费次数则免费；钱不够 ⇒ 拒绝且不扣
func _test_pull_cost() -> void:
	print("[D-210 ④ 抽一次的扣费]")
	App.save_data().owned_skins = []
	App.save_data().equipped_skins = {}
	App.save_data().gacha_free_pulls = 0
	App.save_data().premium_currency = 499
	var denied := App.gacha_pull()
	_check("④ 499 货币 ⇒ 抽不了", not bool(denied.ok))
	_check("④ 拒绝时不扣钱", App.save_data().premium_currency == 499)

	App.save_data().premium_currency = 500
	var one := App.gacha_pull()
	var won_currency := 0
	if String(one.result.get("kind", "")) == "currency":
		won_currency = int(one.result.get("amount", 0))
	_check("④ 500 货币 ⇒ 能抽且扣 500（抽到货币则再进账）",
		bool(one.ok) and App.save_data().premium_currency == won_currency,
		"currency=%d won=%d" % [App.save_data().premium_currency, won_currency])

	App.save_data().gacha_free_pulls = 2
	App.save_data().premium_currency = 0
	var free := App.gacha_pull()
	# 用了 1 次免费；若结果正好是 "+1" ⇒ 又加回来（净 2），否则净 1
	var expect_left := 1
	if String(free.result.get("kind", "")) == "free_pull":
		expect_left = 2
	var free_currency := 0
	if String(free.result.get("kind", "")) == "currency":
		free_currency = int(free.result.get("amount", 0))
	_check("④ 免费次数优先且不扣钱", bool(free.ok) and bool(free.get("used_free", false))
		and App.save_data().premium_currency == free_currency
		and App.save_data().gacha_free_pulls == expect_left)
	_check("④ 抽完有结果文案", String(free.result.get("text", "")) != "")

	# 收尾：还原
	App.save_data().gacha_free_pulls = 0
	App.save_data().premium_currency = 0
	App.save_data().owned_skins = []
	App.save_data().equipped_skins = {}

## ⑤ 【`D-214`】局外货币 faucet：小兵击杀 +1 / 剩余金币 // 100 / 关卡数 * 10
func _test_currency_faucet() -> void:
	print("[D-214 ⑤ 结算发局外货币]")
	# ① 纯公式：(5 小兵, 350 金币, 第 2 关) = 5 + 3 + 20
	_check("⑤ 公式 = 小兵 + 金币//100 + 关卡*10",
		SaveData.run_currency_reward(5, 350, 2) == 28,
		"=%d" % SaveData.run_currency_reward(5, 350, 2))
	# ② 金币不足 100 ⇒ 0（不是四舍五入、不是 +1）
	_check("⑤ 剩余金币 99 ⇒ 金币项 0", SaveData.run_currency_reward(0, 99, 1) == 10,
		"=%d" % SaveData.run_currency_reward(0, 99, 1))
	_check("⑤ 剩余金币 100 ⇒ 金币项 1", SaveData.run_currency_reward(0, 100, 1) == 11,
		"=%d" % SaveData.run_currency_reward(0, 100, 1))
	# ③ 关卡项：第 1 关至少 10，第 2 关 20
	_check("⑤ 关卡项 = 关卡数 * 10",
		SaveData.run_currency_reward(0, 0, 1) == 10 and SaveData.run_currency_reward(0, 0, 2) == 20)

	# ④ record_run 真的入账（且老签名仍可用：不给 minion_kills ⇒ 退回全部击杀）
	var s := App.save_data()
	var before := s.premium_currency
	var got := s.record_run(9, 12, 7, 250, 2)
	var want := 7 + 2 + 20
	_check("⑤ record_run 入账 = 公式值", int(got.get("currency", -1)) == want
		and s.premium_currency == before + want,
		"currency=%d want=%d before=%d now=%d" % [int(got.get("currency", -1)), want, before, s.premium_currency])
	var legacy := s.record_run(0, 6)
	_check("⑤ 老签名（不给 minion_kills）退回全部击杀口径", int(legacy.get("currency", -1)) == 6 + 10,
		"=%d" % int(legacy.get("currency", -1)))

	# ⑤ 新一局把小兵击杀计数清零，且小兵计数 ≤ 总击杀
	main.run_minion_kills = 99
	main._start_run()
	await _wait(2)
	_check("⑤ 新一局 ⇒ 小兵击杀计数清零", main.run_minion_kills == 0)
	_check("⑤ 小兵计数 ≤ 总击杀（不会把召唤物/Boss 算进去）",
		main.run_minion_kills <= main.run_kills, "%d / %d" % [main.run_minion_kills, main.run_kills])


## 【`D-272`】抽奖界面改转盘：扇区表 / 屏幕构建 / 结果→扇区反查 独立一条
func _test_wheel_screen() -> void:
	print("[D-272 抽奖转盘]")
	# ① 扇区表：概率和为 1，金额/皮肤/免费抽都在，标签非空
	var rows := Gacha.sectors()
	var total := 0.0
	var kinds: Array = []
	for r in rows:
		total += float(r.get("chance", 0.0))
		kinds.append(StringName(r.get("kind", &"")))
	_check("① 扇区表概率和 = 1.0（%.4f）" % total, is_equal_approx(total, 1.0), "rows=%d" % rows.size())
	_check("① 扇区含 货币 / 免费抽 / 皮肤 三类",
		kinds.has(&"currency") and kinds.has(&"free_pull") and kinds.has(&"skin"),
		str(kinds))
	var label_ok := true
	for r in rows:
		if String(r.get("label", "")).is_empty():
			label_ok = false
	_check("① 每个扇区都有标签（画在盘面上）", label_ok and rows.size() >= 4, "rows=%d" % rows.size())
	# ② 屏幕能构建：转盘 + 指针 + 拉杆按钮都在（指针不能在 Wheel 里，否则跟着转）
	var inst := (load(App.SCREEN_GACHA) as PackedScene).instantiate() as Control
	add_child(inst)
	await _wait(2)
	var wheel := inst.find_child("Wheel", true, false) as Control
	var pointer := inst.find_child("Pointer", true, false) as Control
	var pull := inst.find_child("PullButton", true, false) as Button
	_check("② 转盘屏构建：Wheel / Pointer / PullButton 都在",
		wheel != null and pointer != null and pull != null,
		"wheel=%s ptr=%s pull=%s" % [str(wheel), str(pointer), str(pull)])
	_check("② 指针是**独立节点**（⛔ 不挂在转盘下，否则跟着转）",
		pointer != null and pointer.get_parent() != wheel,
		"parent=%s" % str(pointer.get_parent() if pointer != null else null))
	# ③ 结果 → 扇区反查：货币按金额匹配，不按顺序猜
	var idx50: int = inst._sector_index_for({"kind": &"currency", "amount": 50})
	var idx1000: int = inst._sector_index_for({"kind": &"currency", "amount": 1000})
	var idx_skin: int = inst._sector_index_for({"kind": &"skin"})
	_check("③ 结果反查：50 金 / 1000 金 落在不同扇区",
		idx50 >= 0 and idx1000 >= 0 and idx50 != idx1000, "%d / %d" % [idx50, idx1000])
	_check("③ 结果反查：皮肤扇区可定位",
		idx_skin >= 0 and StringName(rows[idx_skin].get("kind", &"")) == &"skin", "%d" % idx_skin)
	remove_child(inst)
	inst.queue_free()
	await _wait(1)
