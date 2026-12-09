class_name AudioCatalogCore
extends RefCounted
## Catálogo declarativo de eventos SFX y pistas BGM (rutas, cooldowns y pitch).

const BUS_MASTER: String = "Master"
const BUS_SFX: String = "SFX"
const BUS_BGM: String = "BGM"

const SFX_DEFINITIONS: Dictionary = {
	"sfx_lift_object": {
		"path": "res://assets/audio/sfx/sfx_lift_object.wav",
		"cooldown_ms": 80,
		"pitch_min": 0.94,
		"pitch_max": 1.06,
		"volume_db": -4.0,
	},
	"sfx_throw_object": {
		"path": "res://assets/audio/sfx/sfx_throw_object.wav",
		"cooldown_ms": 80,
		"pitch_min": 0.94,
		"pitch_max": 1.06,
		"volume_db": -4.0,
	},
	"sfx_box_push": {
		"path": "res://assets/audio/sfx/sfx_box_push.wav",
		"cooldown_ms": 140,
		"pitch_min": 0.92,
		"pitch_max": 1.08,
		"volume_db": -6.0,
	},
	"sfx_plate_press": {
		"path": "res://assets/audio/sfx/sfx_plate_press.wav",
		"cooldown_ms": 80,
		"pitch_min": 0.96,
		"pitch_max": 1.04,
		"volume_db": -4.0,
	},
	"sfx_plate_release": {
		"path": "res://assets/audio/sfx/sfx_plate_release.wav",
		"cooldown_ms": 80,
		"pitch_min": 0.96,
		"pitch_max": 1.04,
		"volume_db": -6.0,
	},
	"sfx_receptor_activate": {
		"path": "res://assets/audio/sfx/sfx_receptor_activate.wav",
		"cooldown_ms": 100,
		"pitch_min": 0.96,
		"pitch_max": 1.04,
		"volume_db": -3.0,
	},
	"sfx_receptor_reject": {
		"path": "res://assets/audio/sfx/sfx_plate_release.wav",
		"cooldown_ms": 120,
		"pitch_min": 0.72,
		"pitch_max": 0.80,
		"volume_db": -5.0,
	},
	"sfx_obstacle_shatter": {
		"path": "res://assets/audio/sfx/sfx_gate_open.wav",
		"cooldown_ms": 120,
		"pitch_min": 1.15,
		"pitch_max": 1.25,
		"volume_db": -3.0,
	},
	"sfx_pedestal_unlock": {
		"path": "res://assets/audio/sfx/sfx_receptor_activate.wav",
		"cooldown_ms": 120,
		"pitch_min": 1.18,
		"pitch_max": 1.26,
		"volume_db": -2.0,
	},
	"sfx_box_snap": {
		"path": "res://assets/audio/sfx/sfx_plate_press.wav",
		"cooldown_ms": 100,
		"pitch_min": 1.12,
		"pitch_max": 1.20,
		"volume_db": -3.0,
	},
	"sfx_box_reset": {
		"path": "res://assets/audio/sfx/sfx_portal_enter.wav",
		"cooldown_ms": 150,
		"pitch_min": 1.10,
		"pitch_max": 1.20,
		"volume_db": -4.0,
	},
	"sfx_fountain_heal": {
		"path": "res://assets/audio/sfx/sfx_fountain_heal.wav",
		"cooldown_ms": 200,
		"pitch_min": 0.98,
		"pitch_max": 1.02,
		"volume_db": -3.0,
	},
	"sfx_gate_open": {
		"path": "res://assets/audio/sfx/sfx_gate_open.wav",
		"cooldown_ms": 180,
		"pitch_min": 0.96,
		"pitch_max": 1.04,
		"volume_db": -3.0,
	},
	"sfx_loot_pickup": {
		"path": "res://assets/audio/sfx/sfx_loot_pickup.wav",
		"cooldown_ms": 50,
		"pitch_min": 0.92,
		"pitch_max": 1.08,
		"volume_db": -3.0,
	},
	"sfx_portal_enter": {
		"path": "res://assets/audio/sfx/sfx_portal_enter.wav",
		"cooldown_ms": 250,
		"pitch_min": 1.0,
		"pitch_max": 1.0,
		"volume_db": -3.0,
	},
	"sfx_dialogue_blip": {
		"path": "res://assets/audio/sfx/sfx_dialogue_blip.wav",
		"cooldown_ms": 45,
		"pitch_min": 0.94,
		"pitch_max": 1.06,
		"volume_db": -6.0,
	},
}

const BGM_DEFINITIONS: Dictionary = {
	"bgm_dungeon": {
		"path": "res://assets/audio/bgm/OLDBGM17cave3.wav",
		"volume_db": -14.0,
		"loop": true,
	},
	"bgm_ending_jingle": {
		"path": "res://assets/audio/bgm/OLDMS02gameover6NL.wav",
		"volume_db": -6.0,
		"loop": false,
	},
}


static func has_sfx(sfx_id: String) -> bool:
	return SFX_DEFINITIONS.has(sfx_id)


static func get_sfx_def(sfx_id: String) -> Dictionary:
	if not SFX_DEFINITIONS.has(sfx_id):
		return {}
	return SFX_DEFINITIONS[sfx_id] as Dictionary


static func has_bgm(bgm_id: String) -> bool:
	return BGM_DEFINITIONS.has(bgm_id)


static func get_bgm_def(bgm_id: String) -> Dictionary:
	if not BGM_DEFINITIONS.has(bgm_id):
		return {}
	return BGM_DEFINITIONS[bgm_id] as Dictionary
