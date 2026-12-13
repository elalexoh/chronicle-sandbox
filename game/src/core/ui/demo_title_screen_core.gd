class_name DemoTitleScreenCore
extends RefCounted
## Núcleo puro para la Pantalla de Título de la Demo Técnica.
## Gestiona las acciones principales (Empezar partida, Opciones, Salir),
## el estado de apertura del submenú de Opciones y la etiqueta de versión.

const ACTION_START_GAME: String = "START_GAME"
const ACTION_OPTIONS: String = "OPTIONS"
const ACTION_QUIT: String = "QUIT"

const MENU_ACTIONS: Array[String] = [
	ACTION_START_GAME,
	ACTION_OPTIONS,
	ACTION_QUIT,
]

const MENU_LABELS: Array[String] = [
	"Empezar partida",
	"Opciones",
	"Salir",
]

var _selected_index: int = 0
var _options_open: bool = false
var _title_text: String = "CoralBone"
var _badge_prefix: String = "Demo técnica"
var _version_text: String = "0.1.0"


func _init(version_text: String = "0.1.0", title_text: String = "CoralBone") -> void:
	_version_text = version_text.strip_edges() if version_text.strip_edges() != "" else "0.1.0"
	_title_text = title_text.strip_edges() if title_text.strip_edges() != "" else "CoralBone"


func get_title_text() -> String:
	return _title_text


func get_corner_badge_text() -> String:
	var ver: String = _version_text if _version_text.begins_with("v") else ("v%s" % _version_text)
	return "%s · %s" % [_badge_prefix, ver]


func get_selected_index() -> int:
	return _selected_index


func set_selected_index(index: int) -> void:
	_selected_index = clampi(index, 0, MENU_ACTIONS.size() - 1)


func move_selection(step: int) -> int:
	if _options_open or MENU_ACTIONS.is_empty():
		return _selected_index
	_selected_index = wrapi(_selected_index + step, 0, MENU_ACTIONS.size())
	return _selected_index


func get_selected_action() -> String:
	return MENU_ACTIONS[_selected_index]


func is_options_open() -> bool:
	return _options_open


func open_options() -> void:
	_options_open = true


func close_options() -> void:
	_options_open = false


func activate_selected() -> String:
	if _options_open:
		return ""
	var action: String = get_selected_action()
	if action == ACTION_OPTIONS:
		open_options()
	return action


static func build_demo_option_rows(start_menu_core: StartMenuCore) -> Array[Dictionary]:
	## Construye las filas de opciones compartidas del juego sin opción de regresar al Hub.
	var rows: Array[Dictionary] = []
	var pixel_s: int = PlayerSessionCore.get_active_pixel_scale()
	var cam_name: String = start_menu_core.get_camera_preset_name() if start_menu_core != null else "Estándar"
	var free_360: bool = start_menu_core.is_free_360_movement_enabled() if start_menu_core != null else true
	var cam_rel: bool = start_menu_core.is_camera_relative_axes_enabled() if start_menu_core != null else true
	var smooth_turn: bool = start_menu_core.is_smooth_character_turn_enabled() if start_menu_core != null else true
	var stepped_15: bool = start_menu_core.is_stepped_15fps_enabled() if start_menu_core != null else true
	var ally_on: bool = start_menu_core.is_ally_enabled() if start_menu_core != null else false

	rows.append({"id": "pixel_scale", "title": "Resolución Pixel", "value": "%dx" % pixel_s, "is_action": false, "disabled": false})
	rows.append({"id": "camera_preset", "title": "Tipo de Cámara", "value": cam_name, "is_action": false, "disabled": false})
	rows.append({"id": "free_360", "title": "Movimiento del Stick", "value": "Libre 360°" if free_360 else "8 Direcciones", "is_action": false, "disabled": false})
	rows.append({"id": "camera_relative", "title": "Ejes Rel. Cámara", "value": "Activados" if cam_rel else "Globales", "is_action": false, "disabled": false})
	rows.append({"id": "smooth_turn", "title": "Giro del Personaje", "value": "Suave" if smooth_turn else "Instantáneo", "is_action": false, "disabled": false})
	rows.append({"id": "stepped_15fps", "title": "Animación Clásica DS", "value": "15 FPS" if stepped_15 else "60 FPS", "is_action": false, "disabled": false})
	rows.append({"id": "ally_enabled", "title": "Aliado IA (Player 2)", "value": "Activo" if ally_on else "Desactivado", "is_action": false, "disabled": false})
	rows.append({"id": "volume_master", "title": "Volumen General", "value": "%d%%" % PlayerSessionCore.get_master_volume_pct(), "is_action": false, "disabled": false})
	rows.append({"id": "volume_sfx", "title": "Volumen SFX", "value": "%d%%" % PlayerSessionCore.get_sfx_volume_pct(), "is_action": false, "disabled": false})
	rows.append({"id": "volume_bgm", "title": "Volumen Música", "value": "%d%%" % PlayerSessionCore.get_bgm_volume_pct(), "is_action": false, "disabled": false})
	rows.append({"id": "close_options", "title": "Volver al Título", "value": "[ Cerrar ]", "is_action": true, "disabled": false})
	return rows
