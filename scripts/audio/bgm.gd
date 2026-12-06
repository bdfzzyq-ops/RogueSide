class_name Bgm
extends RefCounted

## ============================================================================
## BGM 播放入口（`Design/18 §8` 的"只换文件不改代码"契约）
## ============================================================================
##
## 【契约】**唯一**取音点 = `assets/audio/bgm/<key>.ogg`（缺失再试 `<key>.wav`）。
## key 固定 **6** 个：`menu` / `room` / `boss` / `rest` / `shop` / `settle`（`§8.1`，⛔ 改名 = 改代码）。
##   ⚠ `rest` = **休息层 / 锻造房**（`D-163`③ 于 2026-10-17 把 key 表由 5 首扩到 6 首）；
##   ⚠ `shop` 语义**已收窄**为「**独立商店房**」（`E27` 拆分落地后才用）⇒ 休息层**不再**用 `shop`。
## 想换曲**只换文件**；想改音量**只走总线**（`§8.4`：音量不写进文件）。
##
## 【为什么要有这个类】`room.ogg` 的 `.import` 里是**默认 `loop=false`**
##   ⇒ 不改代码就只播一遍（`§8.2` 明确要求 `AudioStreamOggVorbis.loop = true`，
##   ⛔ 不用 `finished` 信号手动重播 —— 那会有 1 帧空隙）。
##   ⚠ `.import` 是 `art` 的地盘（⛔ 本类不动它）⇒ **循环标志在运行时设**（见 `_with_loop()`）。
##
## 【与 `Sfx` 同款纪律】
##   ① **缺文件静默降级**（`§8.1`）：6 首全缺 ⇒ 游戏照常跑、不报错、不放占位噪声；
##   ② **独立 `"BGM"` 总线**（`§8.4`：与 `SFX` **分总线** ⇒ 玩家能分别调"音效 / 音乐"）；
##   ③ **纯表现**：只读状态、只往音频总线写 ⇒ ⛔ 不改任何玩法字段（`§8.4` 末条 / `D-21`·`D-22`）。
##
## 【缺 key 的语义（`§8.1` 2026-10-17 版）：**静默，⛔ 不跨 key 回落**】
##   理由 = 规格原文：回落会让"到底缺没缺"**无法断言**（`rest` 那条点名：⛔ 不许回落 `shop`）。
##   ⇒ `fallback_for(k)`：有文件 ⇒ `k` 自己；缺文件 ⇒ `&""`（= 静默）。
##   ⇒ `play_key(缺文件的 key)`：返回 `false`；**若此刻在播别的曲子会淡出停掉**
##     （"`rest` 缺 ⇒ 休息层静默无声"，⛔ 不是继续放着上一间的曲子）。
##   ⇒ 缺文件时记一条**明确日志**（`push_warning`，每 key 只记一次）+ `missing_reason(key)` 可断言。
##   ⛔ 不建空文件/占位音；⛔ 不静音整条链路（其它 key 照常、总线照常、音量照常）。
##
## 【为什么是 static + 静态播放器池】与 `Sfx` 同理：不挂场景树、不需要 autoload，
##   第一次 `play_key()` 时自建 `AudioStreamPlayer` 与 `"BGM"` 总线（拿不到树 ⇒ 静默降级）。

const ROOT := "res://assets/audio/bgm"
const BUS_NAME := "BGM"
## `§8.1` 的 key 清单（**6 首**，顺序 = 规格表顺序；`key_list()` 是断言用的唯一真相源）
const KEYS: Array[StringName] = [&"menu", &"room", &"boss", &"rest", &"shop", &"settle"]
## `§8.4` 默认音量：比 SFX **低**（垫底氛围，不盖打击音）
const VOLUME_DB: float = -10.0
## `§8.4` 淡入淡出：跨 key 切换 0.4 s；**进出 Boss 房 0.2 s**（要"猛地进战斗"）
const FADE_SECONDS: float = 0.4
const FADE_SECONDS_BOSS: float = 0.2

static var _streams: Dictionary = {}      # key → AudioStream（⚠ **负结果也缓存**）
static var _paths: Dictionary = {}        # key → 实际解析到的路径（"" = 没有文件）
static var _fallback: Dictionary = {}     # 请求 key → 实际会播的 key（`§8.1` 新语义下 = key 自己 或 &""）
static var _degraded: Dictionary = {}     # key → 缺文件时的**降级原因**（"" = 没降级；日志用）
static var _counts: Dictionary = {}       # 实际**在播**的 key → 播放次数
static var _requests: Dictionary = {}     # 请求过的 key → 调用次数（含"同 key 未重启"）
static var _player: AudioStreamPlayer = null
static var _loader: Node = null
static var _current: StringName = &""     # 当前**实际在播**的 key（"" = 静默）
static var _requested: StringName = &""   # 最后一次**请求**的 key（回退前）
static var _last_fade: float = 0.0        # 最后一次**实际切换**用的淡入淡出时长（秒）
static var _fade_tween: Tween = null      # 正在跑的淡入淡出（切歌途中再切歌 ⇒ 先 kill 旧的）
static var _pending_key: StringName = &"" # 播放器还没进树时**待补播**的 key
static var _pending_fade: float = -1.0    # 待补播用的淡入淡出时长

## `§8.1` 的 key 清单（测试逐 key 核对；返回副本，外部改不动）
static func key_list() -> Array[StringName]:
	return KEYS.duplicate()

## 取某 key 的流（**先 `.ogg` 后 `.wav`**，`§8.1` 两条路径一次写死）。
## 命中后**就地设循环标志**（见 `_with_loop()`）；缺文件返回 null 并缓存负结果。
static func stream_for(key: StringName) -> AudioStream:
	if key.is_empty():
		return null
	if _streams.has(key):
		return _streams[key] as AudioStream
	var found := ""
	for ext in [".ogg", ".wav"]:
		var p := "%s/%s%s" % [ROOT, key, ext]
		if ResourceLoader.exists(p):
			found = p
			break
	var s: AudioStream = null
	if not found.is_empty():
		s = load(found) as AudioStream
		s = _with_loop(s, key, found)
	else:
		_log_missing(key)        # 明确日志 + 可断言记录（每 key 只记一次）
	_paths[key] = found
	_streams[key] = s            # ⚠ **负结果也缓存**（缺文件时不每帧 stat）
	return s

## 该 key 实际解析到的路径（"" = 目录里没有这个 key 的文件）
static func resolved_path(key: StringName) -> String:
	stream_for(key)
	return String(_paths.get(key, ""))

## 本 key 有没有音频文件（只读查询；测试用它决定断言方向）
static func has_audio(key: StringName) -> bool:
	return stream_for(key) != null

## 【**仅测试用**】把一个**运行时构造**的流注入某 key 的缓存（⛔ 不落盘、不碰 `assets/`）。
## 为什么需要它：`§8.5④⑤` 要验的是"**两个不同的流之间**真的切换"（播放次数 +1、淡入淡出
## 时长真的用在播放上）。⚠ 现状已变：`art` 已交付 5 首（`menu`/`room`/`boss`/`shop`/`settle`），
## 只剩 `rest.ogg` 未到 ⇒ 注入仍然需要（"两个**不同**的流之间真切换"不能靠碰运气找素材）。
## 只允许从 `tests/` 调用（`g12_bgm.gd`）；`reset_all()` 会连同注入一起清掉。
static func inject_stream_for_test(key: StringName, stream: AudioStream) -> void:
	if key.is_empty() or stream == null:
		return
	var fake := "<test:%s>" % String(key)
	_streams[key] = _with_loop(stream, key, fake)
	_paths[key] = fake

## 请求 `key` 时**实际**会播哪首：有文件 ⇒ `key` 自己；缺文件 ⇒ `&""`（= **静默**）。
## ⚠ 语义于 2026-10-17 按 `§8.1` 改：**不再跨 key 回落** —— 规格给的理由是"回落会让
##   「到底缺没缺」无法断言"，并点名 `rest` 缺 ⇒ 休息层静默无声、⛔ 不许回落 `shop`。
static func fallback_for(key: StringName) -> StringName:
	return key if has_audio(key) else &""

## 某 key 缺文件时的**降级原因**（`""` = 没有降级）。断言"明确日志真的写了"用它；
## 人类可读的日志本体走 `_log_missing()` 的 `push_warning`。
static func missing_reason(key: StringName) -> String:
	stream_for(key)
	return String(_degraded.get(key, ""))

## 【**仅测试用**】把某 key 强行标成「缺文件」（⛔ 不删磁盘文件、不碰 `assets/`）。
## 为什么需要：`rest.ogg` 一旦由 `art` 交付，"缺 `rest` ⇒ 静默"这条路径**就再也测不到**，
## 而规格点名要求它（`§8.1`）。`reset_all()` 会连同注入一起清掉。
static func inject_missing_for_test(key: StringName) -> void:
	if key.is_empty():
		return
	_streams[key] = null
	_paths[key] = ""
	_degraded.erase(key)         # 让下一次探测重新记一次（日志/记录都可断言）

## `§8.4` 的切换时长：**目标或来源是 Boss 房**用 0.2 s，其余 0.4 s。
static func fade_seconds_for(to_key: StringName, from_key: StringName = &"") -> float:
	if to_key == &"boss" or from_key == &"boss":
		return FADE_SECONDS_BOSS
	return FADE_SECONDS

## 切到某 key。**永远不报错**（缺文件/缺设备/缺树一律降级）。
## ⚠ **同一 key 重复进入不重启**（`§8.5④`：普通房 → 商店 → 普通房 只在 back 时切一次）。
static func play_key(key: StringName, fade_seconds: float = -1.0) -> bool:
	if key.is_empty():
		return false
	_requests[key] = int(_requests.get(key, 0)) + 1
	var stream := stream_for(key)
	if stream == null:
		# `§8.1`（2026-10-17 版）：缺文件 ⇒ **静默**（不报错、不放占位噪声、⛔ 不跨 key 回落）。
		# ⚠ 若此刻正在播别的曲子 ⇒ **淡出停掉**：语义是"这间房没有曲子"（例：`rest` 缺 ⇒
		#   休息层静默无声），⛔ 不是"继续放着上一间的曲子"（那既听不出缺没缺，也无法断言）。
		# ⚠ 淡出时长要**先解默认值**：`-1.0` 直接进 `tween_property()` 会变成负时长。
		_fallback[key] = &""
		if _current != &"":
			_stop_player(fade_seconds if fade_seconds >= 0.0 else FADE_SECONDS)
		_requested = key
		return false
	_fallback[key] = key
	# ⭐ 同 key 不重启：已经在播这首 ⇒ 直接返回（**不计播放次数**，但计请求次数）。
	# ⚠ 判据只看 `_current`，**不看 `_player.playing`**：`§8.2` 要求 BGM 永远 `loop=true`
	#   ⇒ 正常情况下它不会停；反过来，若某条流因故播完（非循环素材），"当前 key 就是它"
	#   仍然成立，重复请求同一 key 也不该重启（重启没有可听收益，只会留一个空档）。
	#   我第一版带了 `.playing` 条件，结果测试里注入的短 WAV 一播完就判成"没在播"而重启
	#   （`played_count` 1 → 2，被 `g12` 的同 key 断言抓到）。
	if _current == key and _player != null:
		_requested = key
		return true
	var fade := fade_seconds if fade_seconds >= 0.0 else fade_seconds_for(key, _current)
	_start(stream, key, fade)
	_last_fade = fade
	_requested = key
	return true

## 停播（淡出后清空当前 key）。`fade_seconds < 0` ⇒ 用默认 0.4 s。
static func stop(fade_seconds: float = -1.0) -> void:
	var fade := fade_seconds if fade_seconds >= 0.0 else FADE_SECONDS
	_stop_player(fade)

## 当前**实际在播**的 key（"" = 静默/没播）
static func current_key() -> StringName:
	return _current

## 最后一次**请求**的 key（回退前；用于断言"调用发生过"）
static func requested_key() -> StringName:
	return _requested

## 最后一次**实际切换**用的淡入淡出时长（秒）—— 断言用：证明 `§8.4` 的 0.2/0.4 s
## 是**真的用在播放上**，而不只是 `fade_seconds_for()` 这个纯函数的返回值。
static func last_fade_seconds() -> float:
	return _last_fade

## 某 key **实际播放**过几次（测试判据；**不依赖音频设备**）
static func played_count(key: StringName) -> int:
	return int(_counts.get(key, 0))

## 某 key 被**请求**过几次（含被"同 key 不重启"挡掉的）
static func request_count(key: StringName) -> int:
	return int(_requests.get(key, 0))

## 总线音量（线性 0~1；`§8.4`"统一由 AudioServer 总线控制"）
static func bus_volume() -> float:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx < 0:
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(idx))

static func set_bus_volume(value: float) -> void:
	var v := clampf(value, 0.0, 1.0)
	var idx := _ensure_bus()
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(v))
	AudioServer.set_bus_mute(idx, v <= 0.001)

static func set_muted(muted: bool) -> void:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, muted)

## 【测试/暂停用】把池、缓存、计数全部丢掉（下一次 `play_key()` 重建）
static func reset_all() -> void:
	_player = null
	if _loader != null and is_instance_valid(_loader):
		_loader.queue_free()
	_loader = null
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
	_streams.clear()
	_paths.clear()
	_fallback.clear()
	_degraded.clear()
	_counts.clear()
	_requests.clear()
	_current = &""
	_requested = &""
	_pending_key = &""
	_pending_fade = -1.0
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.process_frame.is_connected(_flush_pending):
		tree.process_frame.disconnect(_flush_pending)

## 【测试/诊断用】当前 BGM 播放器（可能为 `null`）。⛔ **只读**：外面不要改它的状态。
## 存在的理由：`§8.5` 要证的是"**真的响了**"（在树里 / 走 `BGM` 总线 / 有流 / `playing` 为真），
## 只看 `played_count()` 那种自记的账，等于用实现证明实现（`task-61 C` 踩过一次空断言）。
static func player_for_test() -> AudioStreamPlayer:
	if _player != null and is_instance_valid(_player):
		return _player
	return null

# ============================================================ 内部
## 缺文件时的**明确日志**（`push_warning`）+ 记录（`missing_reason()` 可断言）。
## ⚠ 每 key 只记一次（`_degraded` 兼作哨兵；负结果本就缓存 ⇒ 不会每帧刷屏）。
## 为什么要有日志：`§8.1` 的"静默"指的是**不报错、不放占位噪声**，不是"没人知道缺了什么"
##   —— 交付期缺 `rest.ogg` 时，日志是唯一能让"到底缺没缺"看得见的东西。
static func _log_missing(key: StringName) -> void:
	if _degraded.has(key):
		return
	var tried := "%s/%s.ogg 与 %s/%s.wav" % [ROOT, key, ROOT, key]
	_degraded[key] = "缺文件（找过 %s）" % tried
	push_warning("[Bgm] `%s` 缺音频文件 ⇒ 静默降级（⛔ 不跨 key 回落）；找过 %s" % [key, tried])

## 设循环标志。`§8.2` 要求"无缝循环"⇒ 只看流类型，**不碰 `.import`**（那是 `art` 的地盘）。
## ⚠ **不 `duplicate()`**：`room.ogg` 在本工程里只有一个消费者（本类），而"BGM 必须循环"
##   是**规格级**事实（`§8.2`）⇒ 就地改缓存实例即可（`load()` 返回的是同一份缓存资源）。
static func _with_loop(s: AudioStream, key: StringName, path: String) -> AudioStream:
	if s == null:
		return null
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		# `.wav` 兜底路径（`§8.1`）：只能放一遍的 wav 同样要前向循环
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	else:
		push_warning("[Bgm] key=%s 的流类型不支持设循环：%s（%s）" % [key, s.get_class(), path])
	return s

static func _start(stream: AudioStream, key: StringName, fade: float) -> void:
	var p := _take_player()
	if p == null or not p.is_inside_tree():
		# ⚠ 播放器**还没进树**：`root` 正在装子节点（实测两处窗口：`auto_test.gd::_ready()` 建房那一刻；
		#   真实链路 `App.goto(SCREEN_LEVEL)` 切场景时也在同一窗口）⇒ **下一帧补播**，
		#   ⛔ 不能当"播过了"（`§8.1` 的静默降级只该用于"没有素材"，不该用于"晚一帧"）。
		_current = key
		_pending_key = key
		_pending_fade = fade
		_schedule_pending()
		return
	if p.playing and _current != &"":
		# 跨 key 切换：**淡出 → 换流 → 淡入**（`§8.4`）
		if _fade_tween != null and _fade_tween.is_valid():
			_fade_tween.kill()          # 上一次淡入淡出还没走完 ⇒ 先杀掉，避免两条 tween 抢 volume_db
		var out_tw := p.create_tween()
		_fade_tween = out_tw
		out_tw.tween_property(p, "volume_db", -60.0, fade)
		out_tw.tween_callback(func() -> void:
			p.stream = stream
			p.volume_db = -60.0
			p.play()
		)
		out_tw.tween_property(p, "volume_db", VOLUME_DB, fade)
	else:
		p.stream = stream
		p.volume_db = VOLUME_DB
		p.play()
	_current = key
	_counts[key] = int(_counts.get(key, 0)) + 1

## 下一帧重试待补播（一次性；重试失败会再排一次，直到播放器进树为止）。
## ⚠ 判据必须是 `is_connected()` **信号本身的真实状态**，⛔ 不能用自己的 bool 标记 ——
##   `_flush_pending()` 是在**信号发射过程中**调用的，此刻那次一次性连接还没摘掉，
##   若再 `connect()` 就会让引擎打 `ERROR: Signal 'process_frame' is already connected`
##   （`task-67` 实测：`code3` 跑我的 `g12` 那两份日志里各有 2 条，是我引入的）。
static func _schedule_pending() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if tree.process_frame.is_connected(_flush_pending):
		return
	tree.process_frame.connect(_flush_pending, CONNECT_ONE_SHOT)

static func _flush_pending() -> void:
	var key := _pending_key
	if key == &"":
		return
	var fade := _pending_fade
	_pending_key = &""
	var s := stream_for(key)
	if s == null:
		return
	_start(s, key, fade)

static func _stop_player(fade: float) -> void:
	_current = &""
	# ⚠ 同时**取消待补播**：`_start()` 在播放器还没进树时会把 key 记进 `_pending_key` 等下一帧
	#   补播；"停"必须能盖掉那个排队 —— 否则 `_flush_pending()` 会在下一帧把刚停掉的曲子
	#   **又播起来**（实测：`play_key(缺文件的 key)` ⇒ 淡出停掉 ⇒ 下一帧补播把 `room` 拉回来
	#   ⇒ `g12_bgm` 的「淡出后确实不出声」红，`playing=true`）。语义上"停"= 从此没有曲子。
	_pending_key = &""
	_pending_fade = -1.0
	if _player == null or not is_instance_valid(_player):
		return
	if not _player.playing:
		return
	var tw := _player.create_tween()
	tw.tween_property(_player, "volume_db", -60.0, fade)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_player):
			_player.stop()
			_player.volume_db = VOLUME_DB
	)

## 拿 BGM 播放器（单例：BGM 同时只该有一首）。
## ⚠ **先建总线再设 `bus`**：总线不存在时把 `bus` 设成 `"BGM"` 会**静默退回 Master**
##   ⇒ 那就不是"与 SFX 分总线"了（`§8.5③` 要抓的正是这件事）。
static func _take_player() -> AudioStreamPlayer:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	_ensure_bus()
	if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
		return _player
	if _player != null and is_instance_valid(_player) and _player.get_parent() != null:
		return _player
	if _loader == null or not is_instance_valid(_loader):
		_loader = Node.new()
		_loader.name = "BgmPlayer"
		# ⚠ **恒用 deferred 入树**：直接 `add_child()` 在 `root` 正在装子节点时会**失败**并让引擎
		#   打一条 `ERROR: Parent node is busy setting up children`（`task-67` 实测；真实链路切
		#   场景时同样在那个窗口）⇒ 交给下一帧的 idle 时机，这一帧由 `_start()` 记为"待补播"。
		tree.root.call_deferred("add_child", _loader)
	var p := AudioStreamPlayer.new()
	p.bus = BUS_NAME
	p.name = "Bgm"
	_loader.add_child(p)
	_player = p
	return _player

## 确保 `"BGM"` 总线存在（不存在就地建，挂 Master 下）。⚠ **幂等**。
static func _ensure_bus() -> int:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx >= 0:
		return idx
	AudioServer.add_bus()
	idx = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, BUS_NAME)
	AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(idx, VOLUME_DB)
	return idx
