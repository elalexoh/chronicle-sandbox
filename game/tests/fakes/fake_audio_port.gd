class_name FakeAudioPort
extends AudioPort
## Doble de prueba headless para validar AudioDirectorCore sin AudioServer ni SceneTree.

var played_sfx: Array[Dictionary] = []
var played_bgm: Array[String] = []
var bgm_volume_history: Array[float] = []
var bgm_stopped_count: int = 0
var bgm_fade_out_durations: Array[float] = []
var bus_volumes: Dictionary = {}


func play_sfx(sfx_id: String, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	played_sfx.append({
		"id": sfx_id,
		"pitch_scale": pitch_scale,
		"volume_db": volume_db,
	})


func play_bgm(bgm_id: String, volume_db: float = 0.0) -> void:
	played_bgm.append(bgm_id)
	bgm_volume_history.append(volume_db)


func stop_bgm() -> void:
	bgm_stopped_count += 1


func fade_out_bgm(duration_sec: float = 1.5) -> void:
	bgm_fade_out_durations.append(duration_sec)


func set_bus_volume_db(bus_name: String, volume_db: float) -> void:
	bus_volumes[bus_name] = volume_db


func clear() -> void:
	played_sfx.clear()
	played_bgm.clear()
	bgm_volume_history.clear()
	bgm_stopped_count = 0
	bgm_fade_out_durations.clear()
	bus_volumes.clear()
