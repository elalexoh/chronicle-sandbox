class_name AudioPort
extends RefCounted
## Puerto puro (Clean Core) para reproducción de audio 2D estilo NDS y control de buses.


func play_sfx(_sfx_id: String, _pitch_scale: float = 1.0, _volume_db: float = 0.0) -> void:
	pass


func play_bgm(_bgm_id: String, _volume_db: float = 0.0) -> void:
	pass


func stop_bgm() -> void:
	pass


func fade_out_bgm(_duration_sec: float = 1.5) -> void:
	pass


func set_bus_volume_db(_bus_name: String, _volume_db: float) -> void:
	pass
