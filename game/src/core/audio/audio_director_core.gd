class_name AudioDirectorCore
extends RefCounted
## Orquestador puro de audio: cooldowns por SFX, variación de pitch, BGM continuo y volumen en dB.

const MIN_DB: float = -80.0
const MAX_VOLUME_PCT: int = 100
const MIN_VOLUME_PCT: int = 0

var _port: AudioPort
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _elapsed_ms: int = 0
var _last_played_ms: Dictionary = {} ## sfx_id: String -> int
var _current_bgm_id: String = ""
var _bus_volumes_pct: Dictionary = {
	AudioCatalogCore.BUS_MASTER: 100,
	AudioCatalogCore.BUS_SFX: 100,
	AudioCatalogCore.BUS_BGM: 100,
}


func _init(port: AudioPort = null, seed_val: int = 0) -> void:
	_port = port
	if seed_val != 0:
		_rng.seed = seed_val
	else:
		_rng.randomize()


func set_port(port: AudioPort) -> void:
	_port = port


func step(delta: float) -> void:
	if delta <= 0.0:
		return
	_elapsed_ms += int(round(delta * 1000.0))


func play_sfx(sfx_id: String) -> bool:
	if not AudioCatalogCore.has_sfx(sfx_id):
		return false

	var def: Dictionary = AudioCatalogCore.get_sfx_def(sfx_id)
	var cooldown_ms: int = int(def.get("cooldown_ms", 0))
	if _last_played_ms.has(sfx_id):
		var last_ms: int = int(_last_played_ms[sfx_id])
		if (_elapsed_ms - last_ms) < cooldown_ms:
			return false

	_last_played_ms[sfx_id] = _elapsed_ms
	var p_min: float = float(def.get("pitch_min", 1.0))
	var p_max: float = float(def.get("pitch_max", 1.0))
	var pitch: float = p_min if is_equal_approx(p_min, p_max) else _rng.randf_range(p_min, p_max)
	var vol_db: float = float(def.get("volume_db", 0.0))

	if _port != null:
		_port.play_sfx(sfx_id, pitch, vol_db)
	return true


func play_bgm(bgm_id: String) -> bool:
	if not AudioCatalogCore.has_bgm(bgm_id):
		return false
	if _current_bgm_id == bgm_id:
		return false

	_current_bgm_id = bgm_id
	var def: Dictionary = AudioCatalogCore.get_bgm_def(bgm_id)
	var vol_db: float = float(def.get("volume_db", 0.0))
	if _port != null:
		_port.play_bgm(bgm_id, vol_db)
	return true


func stop_bgm() -> void:
	if _current_bgm_id.is_empty():
		return
	_current_bgm_id = ""
	if _port != null:
		_port.stop_bgm()


func fade_out_bgm(duration_sec: float = 1.5) -> void:
	if _current_bgm_id.is_empty():
		return
	_current_bgm_id = ""
	if _port != null:
		_port.fade_out_bgm(maxf(0.05, duration_sec))


func get_current_bgm_id() -> String:
	return _current_bgm_id


func set_bus_volume_pct(bus_name: String, pct: int) -> void:
	var clamped: int = clampi(pct, MIN_VOLUME_PCT, MAX_VOLUME_PCT)
	_bus_volumes_pct[bus_name] = clamped
	if _port != null:
		_port.set_bus_volume_db(bus_name, percent_to_db(clamped))


func get_bus_volume_pct(bus_name: String) -> int:
	return int(_bus_volumes_pct.get(bus_name, MAX_VOLUME_PCT))


func apply_all_bus_volumes() -> void:
	for bus_name_var in _bus_volumes_pct:
		var bus_name: String = str(bus_name_var)
		set_bus_volume_pct(bus_name, int(_bus_volumes_pct[bus_name]))


static func percent_to_db(pct: int) -> float:
	var clamped: int = clampi(pct, MIN_VOLUME_PCT, MAX_VOLUME_PCT)
	if clamped <= 0:
		return MIN_DB
	var linear: float = float(clamped) / 100.0
	return maxf(MIN_DB, 20.0 * (log(linear) / log(10.0)))
