extends TestBase

## 【task-67 / `Design/18 §8`】测试组 g12_bgm —— BGM 契约（loop / 分总线 / 缺 key 降级 / 切歌语义 / 接线）
##
## 【怎么单独跑】`res://tests/auto_test.tscn -- --group=<id>`
## ```
##   & 'D:\Godot\Godot_console.exe' --headless --path 'D:\Project\Game' res://tests/auto_test.tscn -- --group=g12_bgm
## ```
## 【本组钉住什么】
##   ① `§8.1` key 契约（`D-163`③ 后**恰好 6 个** / 全小写 ASCII / 无前缀下划线）+ 目录 + **没有占位假文件**；
##   ② ⭐ `§8.2` `AudioStreamOggVorbis.loop == true` —— ⚠ **实测**（`tests/_probe_bgm_lengths.gd`）：
##      6 首的 `.ogg` **裸 `load()` 全是 `loop=false`**，所以这条断言**只有代码侧真的设了**才可能绿
##      （这就是 `task-67` 的要害）；时长实测 menu 115.80 / room 128.69 / **boss 67.05** /
##      rest 147.37 / shop 98.46 / settle 96.47 s ⇒ 全部满足 `§8.2`（单首 ≥60、Boss ≥45）；
##   ③ `§8.4`/`§8.5③` **独立 BGM 总线**：与 `SFX` 不同总线、默认 −10 dB、改 BGM 音量不动 SFX 音量；
##   ④ ⭐ `§8.1`（2026-10-17 版）缺 key **静默、⛔ 不跨 key 回落**（`play_key` 返回 false、
##      `current_key()` 清空、`missing_reason()` 有原因、淡出后不出声）。用**一定不存在**的 key
##      做判据（⛔ 不依赖 `art` 的排期）；`rest` 那条**点名特例**（⛔ 不许回落 `shop`）用
##      `Bgm.inject_missing_for_test()` 强制缺文件 —— 因为 `rest.ogg` 一旦交付，
##      "缺 `rest`"这条真实路径就再也测不到；
##   ⑤ ⭐ `§8.5④` 同 key 重复进入**不重启**（`played_count` 不变、`request_count` 增长）；
##   ⑥ ⭐ `§8.4` 淡入淡出 0.2 s/0.4 s：不只测纯函数，还真切换一次看 `last_fade_seconds()`；
##   ⑦ 接线：普通房 / Boss 房 / **休息层（房型 `REST`）** / **独立商店房** / 大厅 / 结算 各自请求对的 key；
##      `§8.5⑦` **纯表现**（切歌不动血量、敌数、位置）。
## 【⚠ 不做】`§8.5⑥` 后半句"素材首尾 50 ms 非静音"要解码 Ogg 取 PCM ⇒ 测试侧不做
##（不想为一条断言引入解码依赖）；那条归 `art` 的资产审计。
## 【⚠ 负向实验（已实测，两条）】
##   N1 把 `bgm.gd::_with_loop()` 里的 `loop = true` 改成 `false` ⇒ ⭐② 那批断言必红；
##   N2 把 `game.gd::_bgm_key_for_room()` 的 `rest` 分支改成 `&"shop"` ⇒ ⑦ 的休息层断言必红。

const GROUP_ID := &"g12_bgm"

## ⚠ 下面全是**规格字面值**（`Design/18 §8`）—— ⛔ **故意不读 `Bgm` 的同名常量**：
## 读它就变成"用实现证明实现"（我在 `task-61` 的 Boss 血量上正好踩过一次，靠负向实验抓出来）。
const KEY_SPEC: Array[StringName] = [&"menu", &"room", &"boss", &"rest", &"shop", &"settle"]
## ⚠ `§8.1`（2026-10-17 版）缺文件语义 = **静默，⛔ 不跨 key 回落** —— 规格给的理由是
## "回落会让「到底缺没缺」无法断言"，并**点名** `rest` 缺 ⇒ 休息层静默无声、⛔ 不许回落 `shop`。
## ⇒ 这条**不是**"回退到某个 key"，而是"谁都没播"：`current_key() == &""`（`SILENT_SPEC`）。
const SILENT_SPEC := &""
const BUS_SPEC := &"BGM"
const SFX_BUS_SPEC := &"SFX"
const DIR_SPEC := "res://assets/audio/bgm"
const FADE_SPEC := 0.4
const FADE_SPEC_BOSS := 0.2
const DURATION_MIN_SPEC := 60.0
## `§8.2` Boss 曲单独放宽（≥45 s）；⚠ 实测 boss.ogg 67.05 s
const DURATION_MIN_SPEC_BOSS := 45.0
const VOLUME_DB_SPEC := -10.0

func run_all() -> void:
	# 【`D-283`】本组咬老线性 11 房（房 0 单链单门 / 换房行为）：显式指到 `Level1.legacy_def()`。
	main.debug_level_override = Level1.legacy_def()
	main._start_run()
	await _test_key_contract()
	await _test_loop_and_primary_format()
	await _test_bus_is_separate()
	await _test_missing_key_degrades()
	await _test_switch_and_no_restart()
	await _test_fade_is_applied()
	await _test_wiring_by_room()
	await _test_presentation_only()
	await _test_actually_plays()
	Bgm.reset_all()
	await _wait(1)

# ──────────────────────────────────────────────── ① key 契约

func _test_key_contract() -> void:
	var got: Array[StringName] = Bgm.key_list()
	_check("§8.1 key 清单恰好 6 个（`D-163`③ 加入 `rest`）", got.size() == KEY_SPEC.size(),
		"实得 %d 个：%s" % [got.size(), str(got)])
	var mismatch: Array[String] = []
	for i in KEY_SPEC.size():
		if i >= got.size() or got[i] != KEY_SPEC[i]:
			var actual: StringName = got[i] if i < got.size() else &"<缺>"
			mismatch.append("%d 期望 %s 实得 %s" % [i, String(KEY_SPEC[i]), String(actual)])
	_check("§8.1 key 取值与顺序 == menu/room/boss/rest/shop/settle", mismatch.is_empty(), str(mismatch))
	# 命名规范：全小写 ASCII、单数、无前缀、无下划线、无扩展名
	var bad: Array[String] = []
	for k in got:
		var s: String = String(k)
		if s.is_empty() or s != s.to_lower() or s.contains("_") or s.contains("-") \
				or s.contains("/") or s.contains(".") or s.contains(" "):
			bad.append(s)
	_check("§8.1 key 命名：全小写 ASCII、无下划线/连字符/前缀/扩展名", bad.is_empty(), "违规 " + str(bad))
	_check("§8.1 BGM 目录存在", DirAccess.dir_exists_absolute(DIR_SPEC), DIR_SPEC)

# ──────────────────────────────────────────────── ② loop（本任务的要害）+ 主格式

func _test_loop_and_primary_format() -> void:
	var s: AudioStream = Bgm.stream_for(&"room")
	_check("§8.6 优先级 1：`room` 素材已落地（art 交的 room.ogg）", s != null, "stream_for(room) == null")
	if s == null:
		return
	var p: String = Bgm.resolved_path(&"room")
	_check("§8.1 主格式优先：解析到 `room.ogg`（⛔ 不是 `.wav` 兜底）", p.ends_with("room.ogg"), p)
	_check("§8.2 `room` 是 AudioStreamOggVorbis", s is AudioStreamOggVorbis, s.get_class())
	if s is AudioStreamOggVorbis:
		var ogg: AudioStreamOggVorbis = s
		_check("⭐§8.2 AudioStreamOggVorbis.loop == true（代码侧强制；`.import` 里是 false）",
			ogg.loop == true, "loop=%s ｜ 路径 %s" % [str(ogg.loop), p])
	_check("§8.2 时长 >= %.0f s" % DURATION_MIN_SPEC,
		s.get_length() >= DURATION_MIN_SPEC, "%.2f s" % s.get_length())

	# ⭐ 逐 key 扫：`loop` 必须落在**会被播放的那个实例**上（`task-67` ① 的要求）。
	#   ⚠ 判据的鉴别力来自实测事实：这 6 个 `.ogg` **裸 `load()` 全是 `loop=false`**
	#     （见 `tests/_probe_bgm_lengths.gd` 的输出）⇒ 只有 `Bgm._with_loop()` 真的设了才可能绿。
	var no_audio: Array[String] = []
	for k in KEY_SPEC:
		var label: String = String(k)
		var st: AudioStream = Bgm.stream_for(k)
		if st == null:
			no_audio.append(label)
			continue
		_check("§8.1 `%s` 解析到 `.ogg`（主格式优先，⛔ 不是 wav 兜底）" % label,
			Bgm.resolved_path(k).ends_with(".ogg"), Bgm.resolved_path(k))
		var mn: float = DURATION_MIN_SPEC_BOSS if k == &"boss" else DURATION_MIN_SPEC
		_check("§8.2 `%s` 时长 >= %.0f s" % [label, mn],
			st.get_length() >= mn, "%.2f s" % st.get_length())
		if st is AudioStreamOggVorbis:
			var o: AudioStreamOggVorbis = st
			_check("⭐§8.2 `%s` 实例的 loop == true（裸 load 是 false ⇒ 只有代码侧设了才绿）" % label,
				o.loop == true, "loop=%s ｜ %s" % [str(o.loop), Bgm.resolved_path(k)])
		else:
			_check("§8.2 `%s` 必须是 AudioStreamOggVorbis（否则 loop 断言无从谈起）" % label,
				false, st.get_class())
	_check("§8.1 6 首素材**全部**已落地（缺哪首这里直接列名 ⇒ 报告里能指名要）",
		no_audio.is_empty(), "缺 " + str(no_audio))

# ──────────────────────────────────────────────── ③ 分总线

func _test_bus_is_separate() -> void:
	var db_before: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(String(BUS_SPEC)))
	var bgm_before: float = Bgm.bus_volume()
	var sfx_before: float = Sfx.bus_volume()

	Bgm.set_bus_volume(0.8)
	Sfx.set_bus_volume(0.7)
	var bgm_i: int = AudioServer.get_bus_index(String(BUS_SPEC))
	var sfx_i: int = AudioServer.get_bus_index(String(SFX_BUS_SPEC))
	_check("§8.4 存在独立 BGM 总线", bgm_i >= 0, "get_bus_index(BGM)=%d" % bgm_i)
	_check("§8.5③ BGM 与 SFX 是**两条**总线", bgm_i != sfx_i, "BGM=%d SFX=%d" % [bgm_i, sfx_i])

	# ⭐ `§8.4` 默认音量 −10 dB：⛔ **不能直接读"当前" dB** —— 我第一版就是那么写的，单跑本组
	#    绿、**全量跑假红**（实测 0.00 dB）：前面的组（设置界面 / 存档应用）会把各总线音量
	#    写成用户设置 ⇒ "当前值"根本不是"默认值"。改成 **删掉总线 → 让 `Bgm` 自己重建 → 读新建值**。
	if bgm_i >= 0:
		Bgm.reset_all()
		AudioServer.remove_bus(bgm_i)
		_check("§8.4 前提：移除后该总线确实不存在了",
			AudioServer.get_bus_index(String(BUS_SPEC)) < 0,
			"index=%d" % AudioServer.get_bus_index(String(BUS_SPEC)))
	Bgm.play_key(&"room")            # 触发 `_ensure_bus()` 重建（**不改音量**）
	var new_i: int = AudioServer.get_bus_index(String(BUS_SPEC))
	var new_db: float = AudioServer.get_bus_volume_db(new_i) if new_i >= 0 else -999.0
	_check("⭐§8.4 `Bgm` 重建总线时默认音量 = %.0f dB（⛔ 不读「当前」值）" % VOLUME_DB_SPEC,
		new_i >= 0 and absf(new_db - VOLUME_DB_SPEC) <= 1.0,
		"重建后 %.2f dB ｜ 重建前（可能是前面组写进去的用户设置）%.2f dB" % [new_db, db_before])
	# ⚠ 按**名字**校验"两条总线都在"，不比较下标：删掉/重建一条总线会让下标整体挪位
	#   （我第一版比较了重建前后抓到的旧下标，结果 `BGM=2 SFX=2` 假红）。
	var names: Array[String] = []
	for i in AudioServer.bus_count:
		names.append(AudioServer.get_bus_name(i))
	_check("§8.4 重建后 BGM / SFX 各存在且恰好一条（按名字查）",
		names.count(String(BUS_SPEC)) == 1 and names.count(String(SFX_BUS_SPEC)) == 1,
		"总线表 %s" % str(names))

	var sfx_now: float = Sfx.bus_volume()
	Bgm.set_bus_volume(0.25)
	_check("§8.5③ 改 BGM 音量**不影响** SFX 音量",
		absf(Sfx.bus_volume() - sfx_now) < 0.001, "SFX %.3f → %.3f" % [sfx_now, Sfx.bus_volume()])
	_check("§8.5③ 判据不是空转：BGM 音量确实被改了",
		absf(Bgm.bus_volume() - 0.25) < 0.001, "BGM %.3f" % Bgm.bus_volume())

	Sfx.set_bus_volume(sfx_before)
	Bgm.set_bus_volume(bgm_before)
	_check("§8.5③ 收尾还原（不影响后续组）",
		absf(Bgm.bus_volume() - bgm_before) < 0.001 and absf(Sfx.bus_volume() - sfx_before) < 0.001,
		"BGM %.3f ｜ SFX %.3f" % [Bgm.bus_volume(), Sfx.bus_volume()])

# ──────────────────────────────────────────────── ④ 缺 key 降级 + 无假文件

func _test_missing_key_degrades() -> void:
	# ⚠ 用**一定不存在**的 key：将来 art 补上任何一首也不会让本组假红
	var ghost := &"__no_such_bgm_key__"
	_check("§8.1 缺文件的 key ⇒ `fallback_for` 为空（⛔ 不回退到任何 key）",
		Bgm.fallback_for(ghost) == SILENT_SPEC, "「%s」" % String(Bgm.fallback_for(ghost)))
	# ⚠ 前提：先让**真的有曲子在播** —— 否则下面"不继续放着上一首"那条会空转
	_check("前提：`room` 有素材（否则下一条的「不继续放上一首」无鉴别力）",
		Bgm.has_audio(&"room"), "has_audio(room)=false")
	Bgm.play_key(&"room")
	await _wait(4)
	_check("前提：基线真的在播 `room`", Bgm.current_key() == &"room", String(Bgm.current_key()))
	_check("§8.1 play_key(缺文件的 key) 不崩、返回 **false**（⛔ 不是回退后的 true）",
		Bgm.play_key(ghost) == false, "返回 true ｜ current_key=%s" % String(Bgm.current_key()))
	_check("§8.1 缺文件 ⇒ **没有曲子在播**（`current_key()` 立刻清空）",
		Bgm.current_key() == SILENT_SPEC, "「%s」" % String(Bgm.current_key()))
	_check("§8.1 缺文件 ⇒ `missing_reason()` 记下原因（= 明确日志可断言，不是无声无息）",
		Bgm.missing_reason(ghost) != "", "「%s」" % Bgm.missing_reason(ghost))
	_check("诊断用 `requested_key()` 记住的是请求值", Bgm.requested_key() == ghost, String(Bgm.requested_key()))
	await _wait(30)          # 淡出 0.4 s 走完
	var pl: AudioStreamPlayer = Bgm.player_for_test()
	var still_playing: bool = pl != null and pl.playing
	_check("§8.1 淡出走完后**确实不出声**了（⛔ 不是继续放着上一首 `room`）",
		not still_playing, "playing=%s" % str(still_playing))
	Bgm.reset_all()
	await _wait(2)

	# ⭐ 规格**点名**的特例：`rest` 缺文件 ⇒ 休息层静默，⛔ **不许回落到 `shop`**
	#   ⚠ 用 `inject_missing_for_test()` 强制缺文件：`rest.ogg` 已由 `art` 交付 ⇒
	#     真实缺文件路径在磁盘上已经不存在了，而规格点名要求这条语义被测到。
	Bgm.inject_missing_for_test(&"rest")
	_check("§8.1 前提：`rest` 被标成缺文件、且 `shop` 有素材（否则判据无鉴别力）",
		not Bgm.has_audio(&"rest") and Bgm.has_audio(&"shop"),
		"rest 有文件=%s ｜ shop 有文件=%s" % [str(Bgm.has_audio(&"rest")), str(Bgm.has_audio(&"shop"))])
	_check("⭐§8.1 `rest` 缺文件 ⇒ play_key 返回 false（⛔ 不是回落到 `shop` 的 true）",
		Bgm.play_key(&"rest") == false, "返回 true ｜ current_key=%s" % String(Bgm.current_key()))
	_check("⭐§8.1 `rest` 缺文件 ⇒ **没有回落到 `shop`**（`current_key()` 既不是 shop 也不是 rest）",
		Bgm.current_key() != &"shop" and Bgm.current_key() != &"rest", "「%s」" % String(Bgm.current_key()))
	Bgm.reset_all()
	await _wait(2)

	# 6 个规格 key 逐个：有文件 ⇒ 能播 + loop；没文件 ⇒ 静默 + 没有假文件占位
	for k in KEY_SPEC:
		var label: String = String(k)
		if Bgm.has_audio(k):
			var st: AudioStream = Bgm.stream_for(k)
			_check("§8.1 `%s` 有文件 ⇒ 能解析出流" % label, st != null, "null")
			if st is AudioStreamOggVorbis:
				var o: AudioStreamOggVorbis = st
				_check("§8.2 `%s` loop == true" % label, o.loop == true, "loop=%s" % str(o.loop))
		else:
			_check("§8.1 `%s` 缺文件 ⇒ 静默（`fallback_for` 为空、⛔ 不跨 key 回落）" % label,
				Bgm.fallback_for(k) == SILENT_SPEC, "「%s」" % String(Bgm.fallback_for(k)))
			_check("§8.1 `%s` 缺文件 ⇒ resolved_path 为空（⛔ 没有假文件占位）" % label,
				Bgm.resolved_path(k) == "", "「%s」" % Bgm.resolved_path(k))

	# 目录里只能有 <key>.ogg / <key>.wav（去掉 .import 后缀后）
	var stems: Array[String] = []
	for k in KEY_SPEC:
		stems.append(String(k))
	var strangers: Array[String] = []
	var dir := DirAccess.open(DIR_SPEC)
	if dir == null:
		_check("§8.1 BGM 目录可枚举", false, DIR_SPEC)
	else:
		for f in dir.get_files():
			var n: String = String(f)
			if n.ends_with(".import"):
				n = n.substr(0, n.length() - 7)
			var stem: String = n.get_basename()
			var ext: String = n.get_extension()
			if not stems.has(stem) or not (ext == "ogg" or ext == "wav"):
				strangers.append(String(f))
	_check("§8.1 目录里只有 `<key>.ogg/.wav`（⛔ 无占位假文件）", strangers.is_empty(), str(strangers))

# ──────────────────────────────────────────────── ⑤ 同 key 不重启 / 真切换

## 造一个**运行时**静音流（0.1 s）。只为 `§8.5④/⑤` 的"两个不同流之间真切换"用；
## ⛔ 不落盘、不进 `assets/`（`Bgm.inject_stream_for_test()` 的注释里写了为什么必须这么做）。
func _silent_stream() -> AudioStream:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = 44100
	w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	# ⚠ 必须**显式给循环区间**：`AudioStreamWAV` 只设 `loop_mode` 而 `loop_end` 还是 0 时
	# 循环长度 = 0 ⇒ 播完 0.1 s 就**停**了 ⇒ `_player.playing == false` ⇒ `Bgm` 的
	# "同 key 不重启"守卫会判成"没在播"而重启（我第一版就踩到：`played_count` 1 → 2）。
	w.loop_begin = 0
	w.loop_end = 4410
	# ⚠⚠ 踩坑（`task-67` ⑨ 段抓出来的）：`w.data.resize(n)` **改的是副本**（`PackedByteArray`
	#   从属性读出来是值语义）⇒ `data` 实际仍是**空**的 ⇒ 流长度为 0 ⇒ `play()` 之后立刻
	#   `playing == false`。「换流后仍在播」那条断言就是这么红的（⛔ 不是断言写得太严）。
	#   ⚠ 且 8-bit PCM 的**静音值是 128**（全 0 是直流满幅、不是静音）⇒ 用 `fill(128)`。
	var bytes := PackedByteArray()
	bytes.resize(4410)
	bytes.fill(128)
	w.data = bytes
	return w

func _test_switch_and_no_restart() -> void:
	Bgm.reset_all()
	Bgm.play_key(&"room")
	# ⚠ 播放器现在是 **deferred 入树**（`root` 正在装子节点那一刻不能直接 `add_child`）⇒ 首次
	#   播放可能晚 1~2 帧。这里**等到"真的播过"再取基线**，否则会把"晚一帧"误判成"重启"
	#   （`task-67` 第一版就这样假红：基线取到 0，之后读到 1）。⛔ 断言本身没放宽。
	var guard := 0
	while Bgm.played_count(&"room") == 0 and guard < 30:
		guard += 1
		await _wait(1)
	var played_room: int = Bgm.played_count(&"room")
	var req_room: int = Bgm.request_count(&"room")
	_check("前提：基线至少已经真的播过 1 次（否则下面的判据会空转）",
		played_room >= 1, "played_count(room) = %d ｜ 等了 %d 帧" % [played_room, guard])
	Bgm.play_key(&"room")
	Bgm.play_key(&"room")
	await _wait(3)
	_check("⭐§8.5④ 同 key 重复进入 ⇒ **不重启**（播放次数不变）",
		Bgm.played_count(&"room") == played_room, "%d → %d" % [played_room, Bgm.played_count(&"room")])
	_check("§8.5④ 但请求确实发生了（判据不是空转）",
		Bgm.request_count(&"room") == req_room + 2, "%d → %d" % [req_room, Bgm.request_count(&"room")])

	# 真切换：注入第二个流（否则 5 个 key 全解析到 room.ogg ⇒ 切换路径不可达、断言会空转）
	Bgm.inject_stream_for_test(&"boss", _silent_stream())
	_check("注入后 `boss` 变成「有音频」（切换路径可达）", Bgm.has_audio(&"boss") == true, "has_audio(boss)=false")
	Bgm.play_key(&"boss")
	await _wait(20)          # 淡出 0.2 s 后才换流 ⇒ 等够一个淡出周期
	var played_boss: int = Bgm.played_count(&"boss")
	_check("⭐§8.5④ 真切换发生（`boss` 流开始播）", played_boss >= 1, "boss 播放次数 %d" % played_boss)
	_check("§8.5④ 切换后 `boss` 是当前 key", Bgm.current_key() == &"boss", String(Bgm.current_key()))
	Bgm.play_key(&"boss")
	await _wait(3)
	_check("§8.5④ 切过去之后同 key 仍**不重启**",
		Bgm.played_count(&"boss") == played_boss, "%d → %d" % [played_boss, Bgm.played_count(&"boss")])
	Bgm.reset_all()
	await _wait(2)

# ──────────────────────────────────────────────── ⑥ 淡入淡出（纯函数 + 真用在播放上）

func _test_fade_is_applied() -> void:
	_check("§8.4 进 Boss 房 = 0.2 s（纯函数）",
		is_equal_approx(Bgm.fade_seconds_for(&"boss", &"room"), FADE_SPEC_BOSS),
		"%.3f" % Bgm.fade_seconds_for(&"boss", &"room"))
	_check("§8.4 出 Boss 房 = 0.2 s（纯函数）",
		is_equal_approx(Bgm.fade_seconds_for(&"room", &"boss"), FADE_SPEC_BOSS),
		"%.3f" % Bgm.fade_seconds_for(&"room", &"boss"))
	_check("§8.4 `room` → `shop` = 0.4 s（纯函数）",
		is_equal_approx(Bgm.fade_seconds_for(&"shop", &"room"), FADE_SPEC),
		"%.3f" % Bgm.fade_seconds_for(&"shop", &"room"))
	_check("§8.4 `menu` → `room` = 0.4 s（纯函数）",
		is_equal_approx(Bgm.fade_seconds_for(&"room", &"menu"), FADE_SPEC),
		"%.3f" % Bgm.fade_seconds_for(&"room", &"menu"))

	# ⭐ 不只看纯函数：真切换一次，看**实际用的**时长
	Bgm.reset_all()
	Bgm.play_key(&"room")
	await _wait(3)
	Bgm.inject_stream_for_test(&"boss", _silent_stream())
	Bgm.play_key(&"boss")
	await _wait(3)
	_check("⭐§8.4 实际切换用的淡入淡出 = 0.2 s（不是只有纯函数对）",
		is_equal_approx(Bgm.last_fade_seconds(), FADE_SPEC_BOSS), "last_fade=%.3f" % Bgm.last_fade_seconds())
	Bgm.reset_all()
	await _wait(2)

# ──────────────────────────────────────────────── ⑦ 接线（房间/界面 → key）

func _test_wiring_by_room() -> void:
	var saved_index: int = main.room_index
	var saved_shop: bool = main.in_shop_room
	Bgm.reset_all()

	main.room_index = 0
	main.in_shop_room = false
	main._build_room()
	_check("§8.4 普通房 ⇒ 请求 `room`", Bgm.requested_key() == &"room", String(Bgm.requested_key()))

	main.room_index = main.current_level.boss_room_index
	main.in_shop_room = false
	main._build_room()
	_check("§8.4 Boss 房 ⇒ 请求 `boss`", Bgm.requested_key() == &"boss", String(Bgm.requested_key()))
	# ⚠ 判据跟着素材状态走（不写死）：`boss` 有素材 ⇒ 在播它；没素材 ⇒ **静默**（`§8.1` 新语义）
	var boss_want: StringName = &"boss" if Bgm.has_audio(&"boss") else SILENT_SPEC
	_check("§8.1 Boss 房**实际**在播「%s」（有素材播自己 / 缺素材静默，⛔ 不回落、不报错）" % String(boss_want),
		Bgm.current_key() == boss_want, "实际 %s ｜ fallback_for(boss)=「%s」" % [String(Bgm.current_key()), String(Bgm.fallback_for(&"boss"))])

	# ⭐ 休息层（房型 `REST`，`D-185` 起 = 第 1 关房 7）⇒ `rest`（`D-163`③ 新增第 6 首；⛔ 不再是占位的 `shop`）
	#   ⚠ 这里只走**映射**（`_bgm_key_for_room()`）+ 播放，⛔ **不调 `_build_room()`**。
	#   ⚠ 房号**不写死**：从房型表里扫出 `REST` 那一间（`LevelDef` 没有 rest_room_index 字段；
	#     `D-185` 把 7 房改 9 房，把 5 写死过一次就会红 —— 已经红过一轮）。
	var rest_room: int = -1
	for _i in main.current_level.room_types.size():
		if main.current_level.room_kind(_i) == RoomType.Kind.REST:
			rest_room = _i
			break
	_check("前提：第 1 关有且只有一间房型 `REST`（否则下面那条无鉴别力）",
		rest_room >= 0, "扫到房号 = %d" % rest_room)
	main.room_index = rest_room
	main.in_shop_room = false
	var rest_key: StringName = main._bgm_key_for_room()
	_check("⭐§8.4 休息层 ⇒ `_bgm_key_for_room()` 返回 `rest`（⛔ 不是 `shop`）",
		rest_key == &"rest", "「%s」" % String(rest_key))
	Bgm.play_key(rest_key)
	_check("⭐§8.4 休息层 ⇒ 请求 `rest`", Bgm.requested_key() == &"rest", String(Bgm.requested_key()))
	var rest_want: StringName = &"rest" if Bgm.has_audio(&"rest") else SILENT_SPEC
	_check("§8.1 休息层**实际**在播「%s」（`rest.ogg` 缺 ⇒ 静默、⛔ 不回落 `shop`）" % String(rest_want),
		Bgm.current_key() == rest_want, "实际「%s」" % String(Bgm.current_key()))

	# ⚠ 独立**商店房**（`shop` 的语义在 `D-163`③ 收窄为它）：`enter_shop_room()` 仍是 `shop` 的接线位
	main.room_index = saved_index
	main.enter_shop_room()
	_check("§8.4 独立商店房 ⇒ 请求 `shop`", Bgm.requested_key() == &"shop", String(Bgm.requested_key()))
	main.leave_shop_room()
	_check("§8.4 离开商店房 ⇒ 请求 `room`", Bgm.requested_key() == &"room", String(Bgm.requested_key()))

	var lobby: Node = load(App.SCREEN_LOBBY).instantiate()
	add_child(lobby)
	await _wait(2)
	_check("§8.4 大厅 ⇒ 请求 `menu`", Bgm.requested_key() == &"menu", String(Bgm.requested_key()))
	lobby.queue_free()
	await _wait(2)

	var settle: Node = load(App.SCREEN_SETTLEMENT).instantiate()
	add_child(settle)
	await _wait(2)
	_check("§8.4 结算 ⇒ 请求 `settle`", Bgm.requested_key() == &"settle", String(Bgm.requested_key()))
	settle.queue_free()
	await _wait(2)

	# 还原现场（本组在 g11 之后跑，仍不乱留状态）
	main.room_index = saved_index
	main.in_shop_room = saved_shop
	main._build_room()
	Bgm.reset_all()
	await _wait(2)

# ──────────────────────────────────────────────── ⑧ 纯表现（§8.5⑦）

func _test_presentation_only() -> void:
	# 【`D-283`】先把玩家**冻住**再取基准：上一组收尾可能让玩家贴着墙/掩体，
	# 物理分离每帧推 0.001~0.2px，5 帧后被这条读成"切歌动了位置"（假红，实测撞过 0.19px 与 0.003px 两档）。
	# ⛔ 不是放宽断言：下面仍是 `is_equal_approx` 严格相等；关物理只是把"非 BGM 造成的位移"从等式里去掉。
	# BGM 若要移动玩家只能直接写 position，关掉物理照样抓得到。
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	await _wait(2)
	var hp: int = player.health.current_health
	var alive: int = main.enemies_alive
	var pos: Vector2 = player.global_position
	Bgm.play_key(&"shop")
	Bgm.play_key(&"boss")
	Bgm.play_key(&"settle")
	Bgm.play_key(&"room")
	await _wait(5)
	_check("§8.5⑦ BGM 是纯表现：切歌不动血量",
		player.health.current_health == hp, "%d → %d" % [hp, player.health.current_health])
	_check("§8.5⑦ BGM 是纯表现：切歌不动敌数",
		main.enemies_alive == alive, "%d → %d" % [alive, main.enemies_alive])
	_check("§8.5⑦ BGM 是纯表现：切歌不动玩家位置",
		player.global_position.is_equal_approx(pos), "%s → %s" % [str(pos), str(player.global_position)])
	player.set_physics_process(true)

# ──────────────────────────────────────────────── ⑨ "真的响了"（§8.5：不是只记了账）

## 组长要求（`task-67` 追问 b）：`played_count()` 是**自己记的账** ⇒ 必须直接看播放器本体。
## ⚠ 本条要用 `Bgm.player_for_test()`；判据是 `is_inside_tree()` / `stream != null` /
##   `bus == "BGM"` / `playing == true`，外加"跨 key 切换后手里的流真的换了"。
func _test_actually_plays() -> void:
	Bgm.reset_all()
	Bgm.play_key(&"room")
	await _wait(4)          # 播放器 deferred 入树 ⇒ 下一帧由 `_flush_pending()` 补播
	var p: AudioStreamPlayer = Bgm.player_for_test()
	_check("⭐§8.5「真的响了」拿到播放器实例（`player_for_test()` 非 null）",
		p != null, "player_for_test() == null")
	if p == null:
		return
	_check("⭐§8.5「真的响了」播放器**在场景树里**（树外 `play()` 不出声）",
		p.is_inside_tree(), "is_inside_tree=false")
	_check("⭐§8.5「真的响了」播放器手里的流非空", p.stream != null, "stream == null")
	_check("⭐§8.5③「真的响了」走 `BGM` 总线（⛔ 不是静默退回 Master）",
		String(p.bus) == String(BUS_SPEC), "bus=「%s」（规格「%s」）" % [p.bus, BUS_SPEC])
	_check("⭐§8.5「真的响了」`playing == true`（不是只记了账）",
		p.playing, "playing=false")
	# 跨 key 真换流：`boss` 注入测试流 ⇒ 播放器手里那条流必须**不再是 room 那条**
	Bgm.inject_stream_for_test(&"boss", _silent_stream())
	var room_stream: AudioStream = Bgm.stream_for(&"room")
	var boss_stream: AudioStream = Bgm.stream_for(&"boss")
	_check("前提：`room`/`boss` 解析成**两条不同的流**（否则换流判据会空转）",
		room_stream != boss_stream and room_stream != null and boss_stream != null,
		"room=%s ｜ boss=%s" % [str(room_stream), str(boss_stream)])
	Bgm.play_key(&"boss")
	await _wait(20)         # 淡出 0.2 s 后才换流
	_check("⭐§8.5④「真的响了」跨 key 切换后播放器手里的流真的换了（room → boss）",
		p.stream == boss_stream and p.stream != room_stream,
		"== boss? %s ｜ == room? %s" % [str(p.stream == boss_stream), str(p.stream == room_stream)])
	_check("⭐§8.5④「真的响了」换流之后仍在播（没被停掉）", p.playing, "playing=false")
	Bgm.reset_all()
	await _wait(2)
