class_name PlayerSessionCore
extends RefCounted
## Núcleo de sesión global y persistencia de perfil del jugador entre escenas.
## Mantiene el modelo 3D activo seleccionado por el usuario en el HUB, la escala de pixelado
## preferida y el preset de cámara favorito para que cualquier nivel al que se viaje
## los aplique automáticamente sin requerir pantallas previas de configuración.

const DEFAULT_MODEL_PATH: String = "res://assets/models/characters/durazno/durazno_lowpoly.glb"

const SCENE_BOOT_SELECTOR: String = "res://src/scenes/boot_selector.tscn"
const SCENE_HUB: String = "res://levels/hub/hub_level.tscn"
const SCENE_TUTORIAL_DUNGEON: String = "res://levels/tutorial/tutorial_level.tscn"
const SCENE_FOREST: String = "res://levels/forest/forest_level.tscn"
const SCENE_HUB_TOWN_PROTOTYPE: String = "res://levels/hub_town_prototype/hub_town_prototype.tscn"
const SCENE_POC_SANDBOX: String = "res://levels/poc_sandbox/poc_sandbox.tscn"
const SCENE_ROOM_DURAZNO: String = "res://levels/poc_sandbox/room_durazno.tscn"
const SCENE_VILLAGE_DIORAMA: String = "res://levels/village_diorama/village_diorama_level.tscn"
const SCENE_SHOWROOM: String = "res://src/scenes/showroom/animation_showroom_level.tscn"
const SCENE_MAIN: String = "res://src/scenes/main.tscn"

const MODEL_CATALOG: Array[Dictionary] = [
	{
		"id": "durazno",
		"name": "Durazno",
		"path": "res://assets/models/characters/durazno/durazno_lowpoly.glb",
		"description": "Personaje Chibi Clavat con set de animaciones fluidas."
	},
	{
		"id": "cubito",
		"name": "Kenney Cubito",
		"path": "res://assets/models/characters/kenney_character.glb",
		"description": "Modelo low-poly cúbico de referencia técnica."
	},
	{
		"id": "annia",
		"name": "Annia",
		"path": "res://assets/models/characters/deeply/Annia.fbx",
		"description": "Aventurera estilizada con esqueleto humanoide."
	},
	{
		"id": "orc",
		"name": "Orco Guerrero",
		"path": "res://assets/models/characters/kenney_orc.glb",
		"description": "Luchador robusto low-poly."
	}
]

const POC_CHARACTER_PROFILES: Dictionary = {
	ProgressionCore.ROLE_DURAZNO: {
		"id": ProgressionCore.ROLE_DURAZNO,
		"name": "Durazno",
		"model_path": DEFAULT_MODEL_PATH,
		"tint_color": Color(1.0, 1.0, 1.0, 1.0),
		"is_provisional_tint": false,
	},
	ProgressionCore.ROLE_CRUZADO: {
		"id": ProgressionCore.ROLE_CRUZADO,
		"name": "El Cruzado",
		"model_path": DEFAULT_MODEL_PATH,
		"tint_color": Color(0.72, 0.82, 1.0, 1.0),
		"is_provisional_tint": true,
	},
}

static var _active_model_index: int = 0
static var _active_model_path: String = DEFAULT_MODEL_PATH
static var _active_pixel_scale: int = 1
static var _active_camera_preset: int = FollowCameraConfig.Preset.DEFAULT
static var _party_roster: PartyRosterCore = null

## Preferencias globales del Menú START compartidas entre mapas
static var _free_360_movement: bool = true
static var _camera_relative_axes: bool = true
static var _smooth_character_turn: bool = true
static var _stepped_15fps: bool = true
static var _glyph_visibility_mode: int = 3 ## GodotMagicVisualAdapter.GlyphVisibilityMode.GRASS_FLATTEN
static var _show_debug_hitbox: bool = false
static var _show_debug_telemetry: bool = false
static var _ally_enabled: bool = false
static var _master_volume_pct: int = 100
static var _sfx_volume_pct: int = 100
static var _bgm_volume_pct: int = 100


static func get_master_volume_pct() -> int:
	return _master_volume_pct


static func set_master_volume_pct(pct: int) -> void:
	_master_volume_pct = clampi(pct, 0, 100)


static func get_sfx_volume_pct() -> int:
	return _sfx_volume_pct


static func set_sfx_volume_pct(pct: int) -> void:
	_sfx_volume_pct = clampi(pct, 0, 100)


static func get_bgm_volume_pct() -> int:
	return _bgm_volume_pct


static func set_bgm_volume_pct(pct: int) -> void:
	_bgm_volume_pct = clampi(pct, 0, 100)


static func is_ally_enabled() -> bool:
	return _ally_enabled


static func set_ally_enabled(enabled: bool) -> void:
	_ally_enabled = enabled


static func get_catalog() -> Array[Dictionary]:
	return MODEL_CATALOG


static func get_active_model_index() -> int:
	return _active_model_index


static func get_active_model_path() -> String:
	return _active_model_path


static func get_active_model_name() -> String:
	if _active_model_index >= 0 and _active_model_index < MODEL_CATALOG.size():
		return str(MODEL_CATALOG[_active_model_index].get("name", "Desconocido"))
	return "Durazno"


static func set_active_model_by_index(index: int) -> Dictionary:
	if MODEL_CATALOG.is_empty():
		return {}
	_active_model_index = clampi(index, 0, MODEL_CATALOG.size() - 1)
	var entry: Dictionary = MODEL_CATALOG[_active_model_index]
	_active_model_path = str(entry.get("path", DEFAULT_MODEL_PATH))
	return entry


static func set_active_model_by_path(path: String) -> bool:
	for i in range(MODEL_CATALOG.size()):
		if str(MODEL_CATALOG[i].get("path", "")) == path:
			_active_model_index = i
			_active_model_path = path
			return true
	_active_model_path = path
	return false


static func cycle_model(dir: int = 1) -> Dictionary:
	if MODEL_CATALOG.is_empty():
		return {}
	var count: int = MODEL_CATALOG.size()
	var next_idx: int = (_active_model_index + dir + count) % count
	return set_active_model_by_index(next_idx)


static func get_active_pixel_scale() -> int:
	return _active_pixel_scale


static func set_active_pixel_scale(scale: int) -> void:
	_active_pixel_scale = clampi(scale, 1, 6)


static func get_active_camera_preset() -> int:
	return _active_camera_preset


static func set_active_camera_preset(preset: int) -> void:
	_active_camera_preset = preset


static func get_free_360_movement() -> bool:
	return _free_360_movement


static func set_free_360_movement(enabled: bool) -> void:
	_free_360_movement = enabled


static func get_camera_relative_axes() -> bool:
	return _camera_relative_axes


static func set_camera_relative_axes(enabled: bool) -> void:
	_camera_relative_axes = enabled


static func get_smooth_character_turn() -> bool:
	return _smooth_character_turn


static func set_smooth_character_turn(enabled: bool) -> void:
	_smooth_character_turn = enabled


static func get_stepped_15fps() -> bool:
	return _stepped_15fps


static func set_stepped_15fps(enabled: bool) -> void:
	_stepped_15fps = enabled


static func get_glyph_visibility_mode() -> int:
	return _glyph_visibility_mode


static func set_glyph_visibility_mode(mode: int) -> void:
	_glyph_visibility_mode = clampi(mode, 0, 4)


static func get_show_debug_hitbox() -> bool:
	return _show_debug_hitbox


static func set_show_debug_hitbox(enabled: bool) -> void:
	_show_debug_hitbox = enabled


static func get_show_debug_telemetry() -> bool:
	return _show_debug_telemetry


static func set_show_debug_telemetry(enabled: bool) -> void:
	_show_debug_telemetry = enabled


## Aplica las preferencias globales de sesión sobre una instancia de StartMenuCore.
static func apply_to_start_menu(menu: StartMenuCore) -> void:
	if menu == null:
		return
	menu.set_free_360_movement(_free_360_movement)
	menu.set_camera_relative_axes(_camera_relative_axes)
	menu.set_smooth_character_turn(_smooth_character_turn)
	menu.set_stepped_15fps(_stepped_15fps)
	menu.set_show_debug_hitbox(_show_debug_hitbox)
	menu.set_show_debug_telemetry(_show_debug_telemetry)
	menu.set_ally_enabled(_ally_enabled)


## Persiste en la sesión global las preferencias actuales de una instancia de StartMenuCore.
static func sync_from_start_menu(menu: StartMenuCore) -> void:
	if menu == null:
		return
	_free_360_movement = menu.is_free_360_movement_enabled()
	_camera_relative_axes = menu.is_camera_relative_axes_enabled()
	_smooth_character_turn = menu.is_smooth_character_turn_enabled()
	_stepped_15fps = menu.is_stepped_15fps_enabled()
	_show_debug_hitbox = menu.is_showing_debug_hitbox()
	_show_debug_telemetry = menu.is_showing_debug_telemetry()
	_ally_enabled = menu.is_ally_enabled()


static func get_poc_character_profile(character_id: String) -> Dictionary:
	var key: String = character_id if POC_CHARACTER_PROFILES.has(character_id) else ProgressionCore.ROLE_DURAZNO
	return (POC_CHARACTER_PROFILES[key] as Dictionary).duplicate()


static func get_party_roster() -> PartyRosterCore:
	if _party_roster == null:
		_party_roster = PartyRosterCore.new()
	return _party_roster


static func reset_to_defaults() -> void:
	_active_model_index = 0
	_active_model_path = DEFAULT_MODEL_PATH
	_active_pixel_scale = 1
	_active_camera_preset = FollowCameraConfig.Preset.DEFAULT
	_free_360_movement = true
	_camera_relative_axes = true
	_smooth_character_turn = true
	_stepped_15fps = true
	_glyph_visibility_mode = 3
	_show_debug_hitbox = false
	_show_debug_telemetry = false
	_ally_enabled = false
	_master_volume_pct = 100
	_sfx_volume_pct = 100
	_bgm_volume_pct = 100
	_party_roster = null
	_demo_mode_override = -1
	_skip_demo_title_once = false


static var _demo_mode_override: int = -1
static var _skip_demo_title_once: bool = false


static func set_skip_demo_title_once(skip: bool) -> void:
	_skip_demo_title_once = skip


static func consume_skip_demo_title_once() -> bool:
	var val: bool = _skip_demo_title_once
	_skip_demo_title_once = false
	return val


static func is_demo_mode() -> bool:
	if _demo_mode_override >= 0:
		return _demo_mode_override == 1
	return OS.has_feature("demo")


static func set_demo_mode_override(mode: int) -> void:
	## -1 = automático (OS.has_feature("demo")), 0 = forzar desactivado, 1 = forzar activado.
	_demo_mode_override = clampi(mode, -1, 1)
