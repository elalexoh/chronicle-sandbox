class_name PlayerSessionCore
extends RefCounted
## Núcleo de sesión global y persistencia de perfil del jugador entre escenas.
## Mantiene el modelo 3D activo seleccionado por el usuario en el HUB, la escala de pixelado
## preferida y el preset de cámara favorito para que cualquier nivel al que se viaje
## los aplique automáticamente sin requerir pantallas previas de configuración.

const DEFAULT_MODEL_PATH: String = "res://assets/models/characters/durazno/Durazno_Walking.fbx"

const MODEL_CATALOG: Array[Dictionary] = [
	{
		"id": "durazno",
		"name": "Durazno",
		"path": "res://assets/models/characters/durazno/Durazno_Walking.fbx",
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

static var _active_model_index: int = 0
static var _active_model_path: String = DEFAULT_MODEL_PATH
static var _active_pixel_scale: int = 2
static var _active_camera_preset: int = FollowCameraConfig.Preset.DEFAULT

## Preferencias globales del Menú START compartidas entre mapas
static var _free_360_movement: bool = true
static var _camera_relative_axes: bool = true
static var _smooth_character_turn: bool = true
static var _stepped_15fps: bool = true
static var _glyph_visibility_mode: int = 3 ## GodotMagicVisualAdapter.GlyphVisibilityMode.GRASS_FLATTEN
static var _show_debug_hitbox: bool = false
static var _show_debug_telemetry: bool = false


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
	menu._free_360_movement = _free_360_movement
	menu._camera_relative_axes = _camera_relative_axes
	menu._smooth_character_turn = _smooth_character_turn
	menu._stepped_15fps = _stepped_15fps
	menu._show_debug_hitbox = _show_debug_hitbox
	menu._show_debug_telemetry = _show_debug_telemetry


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


static func reset_to_defaults() -> void:
	_active_model_index = 0
	_active_model_path = DEFAULT_MODEL_PATH
	_active_pixel_scale = 2
	_active_camera_preset = FollowCameraConfig.Preset.DEFAULT
	_free_360_movement = true
	_camera_relative_axes = true
	_smooth_character_turn = true
	_stepped_15fps = true
	_glyph_visibility_mode = 3
	_show_debug_hitbox = false
	_show_debug_telemetry = false
