class_name Sfx
extends RefCounted

## ============================================================================
## 音效播放入口（`Design/18 §4` 的"只换文件不改代码"契约）
## ============================================================================
##
## 【契约】**唯一**取音点 = `assets/audio/sfx/<key>.wav`，key 固定（`Design/18 §4` + `§7`）。
## 想换音**只换文件**；想改音量**只走总线**（`§3`：音量不写在 wav 里）。
##
## 【三条硬要求，全部来自规格】
##   ① **缺文件静默降级**（`§4`）：没文件 = 不播、不报错、不崩 ⇒ 可以先只放 3 条，其余后补。
##      ⚠ 连 `AudioServer` 都要能在"空音频目录"下正常工作（验收 ①/⑦）。
##   ② **同一帧同一次攻击只响一次**（`§5②`）+ **同帧大量命中不得叠爆**（`§5④`）：
##      靠 `_last_frame` 节流（同一 key、同一物理帧只放一次）⇒ 霰弹枪 6 弹丸命中同一敌
##      只响一声；不同 key 互不影响。
##   ③ **纯表现**（`§5⑤`）：本类**只读**状态、只往音频总线写，**绝不改任何玩法字段**
##      ⇒ 判定/帧率语义零影响（`D-21`/`D-22` 同款纪律）。
##
## 【为什么是 static + 静态播放器池】本类不挂进场景树、不需要 autoload：
##   第一次 `play()` 时自建一小池 `AudioStreamPlayer` 与 `"SFX"` 总线。
##   ⚠ `AudioStreamPlayer` 必须入树才能出声 ⇒ 挂到当前场景树根上（拿不到树时不播，静默降级）。
##
## 【用量统计】`played_count(key)` 是**测试的判据**：它**不依赖音频设备**（headless 里也照常加）
##   ⇒ 既能在"有文件"时断言触发，也能在"缺文件"时断言**没有**触发（验收 ① 的负向）。

const ROOT := "res://assets/audio/sfx"
const BUS_NAME := "SFX"
## 同帧节流：同一个 key 在**同一渲染帧**只放一次（`§5②/④`）
static var _last_frame: Dictionary = {}
## 播放器池上限（同时最多几层；超出则复用最旧的一层）
const VOICE_LIMIT: int = 8
static var _players: Array[AudioStreamPlayer] = []
static var _next_voice: int = 0
static var _loader: Node = null
## 每个 key 的"**成功播放**次数"（测试判据；`reset_counts()` 可清零）
static var _counts: Dictionary = {}
## 缓存：key → AudioStream（null 表示"这个 key 没有文件"，**缓存负结果**免每帧 stat）
static var _streams: Dictionary = {}
## 【断言用】"本该播但被规则抑制"的计数（例：最后一波不响 `wave`）—— 见 `suppress()`
static var _suppressed: Dictionary = {}

## 播一个音效。**永远不报错**（缺文件/缺设备/缺树 一律静默返回）。
## `volume_db` 是**相对**总线的额外衰减（默认 0；需要"轻一点"的触发点用它，不要改文件）。
## `fallback`：本 key 缺文件时改播它（`Design/18 §4` 的"`hit_crit` 缺则回退 `hit`"）。
static func play(key: StringName, volume_db: float = 0.0,
		fallback: StringName = &"") -> AudioStreamPlayer:
	if key.is_empty():
		return null
	# ① 同帧节流（同一 key、同一帧只响一次）—— 放在最前面，连计数都不加。
	#    ⚠ 节流用的是**请求的 key**（不是在播的 key）⇒ `hit`/`hit_crit` 互不节流。
	var frame := Engine.get_physics_frames()
	if int(_last_frame.get(key, -1)) == frame:
		return null
	_last_frame[key] = frame
	# ② 取流（缺文件 ⇒ 先试 fallback，再静默降级；**降级不计数**）
	var stream := _get_stream(key)
	var played_key := key
	if stream == null and not fallback.is_empty():
		stream = _get_stream(fallback)
		played_key = fallback
	if stream == null:
		return null
	# ③ 播放器池 + 总线
	var p := _take_voice()
	if p == null:
		return null
	p.stream = stream
	p.volume_db = volume_db
	p.play()
	_counts[played_key] = int(_counts.get(played_key, 0)) + 1
	return p

## 某 key **成功播放**过几次（测试判据；**不依赖音频设备**）
static func played_count(key: StringName) -> int:
	return int(_counts.get(key, 0))

## 清空计数（测试用；不改播放行为）
static func reset_counts() -> void:
	_counts.clear()

## 全部 key 的计数快照（失败信息里打出来便于定位）
static func counts() -> Dictionary:
	return _counts.duplicate()

## 本 key 有没有音频文件（只读查询；测试用它决定断言方向）
static func has_audio(key: StringName) -> bool:
	return _get_stream(key) != null

## 总线音量（线性 0~1；`Design/18 §3`"统一由 AudioServer 总线控制"）。
## 总线不存在时就地建一条（挂在 `Master` 下）⇒ 设置菜单的 `sfx_volume` 立刻生效。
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

## 每帧清理：**不做任何事**（节流表按 key 数量封顶，很小）
static func end_frame() -> void:
	pass

## 静默/恢复（暂停菜单用；纯表现）
static func set_muted(muted: bool) -> void:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, muted)

# ============================================================ 内部
static func _get_stream(key: StringName) -> AudioStream:
	if _streams.has(key):
		var cached: Variant = _streams[key]
		return cached as AudioStream
	var path := "%s/%s.wav" % [ROOT, key]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	_streams[key] = s          # ⚠ **负结果也缓存**（缺文件时不每帧 stat）
	return s

## 拿一条空闲播放器（全在用就抢最旧的）。拿不到场景树 ⇒ 返回 null（静默降级）。
static func _take_voice() -> AudioStreamPlayer:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	if _loader == null or not is_instance_valid(_loader):
		_loader = Node.new()
		_loader.name = "SfxPool"
		tree.root.add_child(_loader)
		_players.clear()
	if _players.is_empty():
		for i in VOICE_LIMIT:
			var p := AudioStreamPlayer.new()
			p.bus = BUS_NAME
			_loader.add_child(p)
			_players.append(p)
	for i in _players.size():
		var idx := (_next_voice + i) % _players.size()
		if not _players[idx].playing:
			_next_voice = (idx + 1) % _players.size()
			return _players[idx]
	var fallback := _players[_next_voice]
	_next_voice = (_next_voice + 1) % _players.size()
	return fallback

## 确保 `"SFX"` 总线存在（不存在就地建，挂 Master 下）。
## ⚠ **幂等**：已存在直接返回（设置菜单注入的布局优先）。
static func _ensure_bus() -> int:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx >= 0:
		return idx
	AudioServer.add_bus()
	idx = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, BUS_NAME)
	AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(idx, 0.0)
	return idx

## 供"本该沉默"的分支做负向断言的**显式抑制计数**（`Design/18 §7`：最后一波不许响 `wave`）。
## 记一次"**本该播但被规则抑制**"。
## ⚠ 它是**断言用**的反向证据：`suppressed_count("wave") > 0` 且 `played_count("wave") == 0`
## ⇒ 证明"那条分支确实走到了，只是**按规则**没响"，而不是"根本没走到"。
static func suppress(key: StringName, reason: String = "") -> void:
	_suppressed[key] = int(_suppressed.get(key, 0)) + 1
	if not reason.is_empty():
		_suppressed["%s:%s" % [key, reason]] = int(_suppressed.get("%s:%s" % [key, reason], 0)) + 1

static func suppressed_count(key: StringName) -> int:
	return int(_suppressed.get(key, 0))

static func reset_suppressed() -> void:
	_suppressed.clear()

## 【测试/暂停用】把池与缓存全部丢掉（下一次 `play()` 重建）
static func reset_pool() -> void:
	for p in _players:
		if is_instance_valid(p):
			p.stop()
			p.queue_free()
	_players.clear()
	if _loader != null and is_instance_valid(_loader):
		_loader.queue_free()
	_loader = null
	_last_frame.clear()
	_streams.clear()
	_counts.clear()
	_suppressed.clear()
