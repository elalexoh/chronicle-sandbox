class_name GodotAudioAdapter
extends Node
## Adaptador de audio 2D estilo NDS (pool fijo de 16 voces SFX + 1 canal BGM + caché seguro).

const SFX_POOL_SIZE: int = 16

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _bgm_player: AudioStreamPlayer = null
var _bgm_fade_tween: Tween = null
var _stream_cache: Dictionary = {} ## path: String -> AudioStream
var _port_bridge: _AudioPortBridge = null


class _AudioPortBridge extends AudioPort:
	var _adapter: GodotAudioAdapter

	func _init(adapter: GodotAudioAdapter) -> void:
		_adapter = adapter

	func play_sfx(sfx_id: String, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
		if is_instance_valid(_adapter):
			_adapter.play_sfx_direct(sfx_id, pitch_scale, volume_db)

	func play_bgm(bgm_id: String, volume_db: float = 0.0) -> void:
		if is_instance_valid(_adapter):
			_adapter.play_bgm_direct(bgm_id, volume_db)

	func stop_bgm() -> void:
		if is_instance_valid(_adapter):
			_adapter.stop_bgm_direct()

	func fade_out_bgm(duration_sec: float = 1.5) -> void:
		if is_instance_valid(_adapter):
			_adapter.fade_out_bgm_direct(duration_sec)

	func set_bus_volume_db(bus_name: String, volume_db: float) -> void:
		if is_instance_valid(_adapter):
			_adapter.set_bus_volume_db_direct(bus_name, volume_db)


func _ready() -> void:
	_ensure_audio_buses()
	_setup_players()


func get_port() -> AudioPort:
	if _port_bridge == null:
		_port_bridge = _AudioPortBridge.new(self)
	return _port_bridge


func _ensure_audio_buses() -> void:
	_ensure_bus(AudioCatalogCore.BUS_SFX, AudioCatalogCore.BUS_MASTER)
	_ensure_bus(AudioCatalogCore.BUS_BGM, AudioCatalogCore.BUS_MASTER)


func _ensure_bus(bus_name: String, send_to: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	var idx: int = AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	if AudioServer.get_bus_index(send_to) >= 0:
		AudioServer.set_bus_send(idx, send_to)


func _setup_players() -> void:
	if _sfx_players.is_empty():
		for i in range(SFX_POOL_SIZE):
			var p := AudioStreamPlayer.new()
			p.name = "SfxPlayer_%02d" % i
			p.bus = AudioCatalogCore.BUS_SFX if AudioServer.get_bus_index(AudioCatalogCore.BUS_SFX) >= 0 else AudioCatalogCore.BUS_MASTER
			add_child(p)
			_sfx_players.append(p)
	if _bgm_player == null:
		_bgm_player = AudioStreamPlayer.new()
		_bgm_player.name = "BgmPlayer"
		_bgm_player.bus = AudioCatalogCore.BUS_BGM if AudioServer.get_bus_index(AudioCatalogCore.BUS_BGM) >= 0 else AudioCatalogCore.BUS_MASTER
		add_child(_bgm_player)


func play_sfx_direct(sfx_id: String, pitch_scale: float, volume_db: float) -> void:
	if _sfx_players.is_empty():
		_setup_players()
	var def: Dictionary = AudioCatalogCore.get_sfx_def(sfx_id)
	var path: String = str(def.get("path", ""))
	var stream: AudioStream = _load_stream_cached(path)
	if stream == null:
		return

	var player: AudioStreamPlayer = _pick_sfx_player()
	if player == null:
		return
	player.stream = stream
	player.pitch_scale = pitch_scale
	player.volume_db = volume_db
	player.play()


func play_bgm_direct(bgm_id: String, volume_db: float) -> void:
	if _bgm_player == null:
		_setup_players()
	if _bgm_fade_tween != null and is_instance_valid(_bgm_fade_tween):
		_bgm_fade_tween.kill()
		_bgm_fade_tween = null
	var def: Dictionary = AudioCatalogCore.get_bgm_def(bgm_id)
	var path: String = str(def.get("path", ""))
	var should_loop: bool = bool(def.get("loop", true))
	var stream: AudioStream = _load_stream_cached(path)
	if stream == null:
		return

	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if should_loop:
			if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED and wav.data.size() > 0:
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				var bytes_per_sample: int = 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
				var channels: int = 2 if wav.stereo else 1
				wav.loop_begin = 0
				wav.loop_end = int(wav.data.size() / (bytes_per_sample * channels))
		else:
			wav.loop_mode = AudioStreamWAV.LOOP_DISABLED

	_bgm_player.stream = stream
	_bgm_player.volume_db = volume_db
	_bgm_player.play()


func stop_bgm_direct() -> void:
	if _bgm_fade_tween != null and is_instance_valid(_bgm_fade_tween):
		_bgm_fade_tween.kill()
		_bgm_fade_tween = null
	if _bgm_player != null and _bgm_player.playing:
		_bgm_player.stop()


func fade_out_bgm_direct(duration_sec: float) -> void:
	if _bgm_player == null or not _bgm_player.playing:
		return
	if _bgm_fade_tween != null and is_instance_valid(_bgm_fade_tween):
		_bgm_fade_tween.kill()
	if not is_inside_tree():
		_bgm_player.stop()
		return
	_bgm_fade_tween = create_tween()
	_bgm_fade_tween.tween_property(_bgm_player, "volume_db", AudioDirectorCore.MIN_DB, maxf(0.05, duration_sec))
	_bgm_fade_tween.tween_callback(func() -> void:
		if is_instance_valid(_bgm_player):
			_bgm_player.stop()
	)


func set_bus_volume_db_direct(bus_name: String, volume_db: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, volume_db)
	AudioServer.set_bus_mute(idx, volume_db <= AudioDirectorCore.MIN_DB + 0.1)


func _pick_sfx_player() -> AudioStreamPlayer:
	for p in _sfx_players:
		if not p.playing:
			return p
	var recycled: AudioStreamPlayer = _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	return recycled


func _load_stream_cached(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	if not ResourceLoader.exists(path):
		_stream_cache[path] = null
		return null
	var res: Resource = load(path)
	var stream: AudioStream = res as AudioStream
	_stream_cache[path] = stream
	return stream
