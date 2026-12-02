class_name StartMenuCore
extends RefCounted
## Máquina de estados pura del Menú Principal START estilo FFCC: Ring of Fates (Nintendo DS).
## Gestiona apertura/cierre con pausa, cambio entre las 4 pestañas clásicas con [L]/[R]:
## 0: Equipamiento | 1: Inventario / Magicite | 2: Estado (Clavat) | 3: Opciones / Debug.

signal custom_option_activated(cursor_index: int)
signal custom_option_adjusted(cursor_index: int, step_dir: int)

const TAB_EQUIPMENT: int = 0
const TAB_INVENTORY: int = 1
const TAB_STATUS: int = 2
const TAB_OPTIONS: int = 3
const TAB_SKILLS: int = 4
const TAB_COUNT: int = 5

enum Screen {
	ROOT,
	EQUIPMENT,
	INVENTORY,
	SKILLS,
	STATUS,
	OPTIONS,
}

const ROOT_MENU_ITEMS: Array[String] = [
	"Equipo",
	"Bolsa",
	"Habilidades",
	"Estado",
	"Opciones",
	"Cerrar",
]

const OPTION_DEBUG_TELEMETRY: int = 0
const OPTION_WORLD_LABELS: int = 1
const OPTION_DEBUG_HITBOX: int = 2
const OPTION_STEPPED_15FPS: int = 3
const OPTION_FREE_360_MOVEMENT: int = 4
const OPTION_CAMERA_RELATIVE_AXES: int = 5
const OPTION_SMOOTH_CHARACTER_TURN: int = 6
const OPTION_ALLOW_CAMERA_SNAP: int = 7
const OPTION_CAMERA_YAW_SNAP: int = 8
const OPTION_CAMERA_PITCH_SNAP: int = 9
const OPTION_COUNT: int = 10

var _input: PlayerInputPort
var _stats: ClavatStatsCore
var _inventory: InventoryCore
var _camera_core: FollowCameraCore
var _party_roster: PartyRosterCore = null
var _selected_character_id: String = ProgressionCore.ROLE_DURAZNO
var _custom_options_count: int = 0

var _is_open: bool = false
var _active_tab: int = TAB_EQUIPMENT
var _cursor_by_tab: Array[int] = [0, 0, 0, 0, 0]
var _hierarchical_mode: bool = false
var _current_screen: Screen = Screen.ROOT
var _root_cursor: int = 0
var _last_action_message: String = "Usa Arriba/Abajo para elegir y pulsa [A] para confirmar."

## Por defecto el HUD durante el juego está 100% limpio (sin telemetría ni letreros invasivos)
var _show_debug_telemetry: bool = false
var _show_world_labels: bool = false
var _show_debug_hitbox: bool = false
var _stepped_15fps: bool = true
var _ally_enabled: bool = false

## Por defecto activamos Movimiento 360° Libre + Alineación Isométrica (+35° Arriba = Diagonal Superior Derecha) + Giro Suave
## El ajuste manual de cámara (Snap) queda desactivado por defecto con la cámara fija en Yaw -35° y Pitch 25°
var _free_360_movement: bool = true
var _camera_relative_axes: bool = true
var _smooth_character_turn: bool = true
var _allow_camera_snap: bool = false


func _init(
	input_port: PlayerInputPort = null,
	stats_core: ClavatStatsCore = null,
	inventory_core: InventoryCore = null,
	camera_core: FollowCameraCore = null
) -> void:
	_input = input_port
	_stats = stats_core
	_inventory = inventory_core
	_camera_core = camera_core


func is_open() -> bool:
	return _is_open


func set_open(open_state: bool) -> void:
	_is_open = open_state


func get_active_tab() -> int:
	return _active_tab


func set_active_tab(tab_index: int) -> void:
	_active_tab = posmod(tab_index, TAB_COUNT)


func get_cursor_index(tab_index: int = -1) -> int:
	var t: int = _active_tab if tab_index < 0 else posmod(tab_index, TAB_COUNT)
	return _cursor_by_tab[t]


func set_cursor_index(cursor_idx: int, tab_index: int = -1) -> void:
	var t: int = _active_tab if tab_index < 0 else posmod(tab_index, TAB_COUNT)
	var max_items: int = get_tab_item_count(t)
	if max_items <= 0:
		_cursor_by_tab[t] = 0
	else:
		_cursor_by_tab[t] = posmod(cursor_idx, max_items)


func get_last_action_message() -> String:
	return _last_action_message


func is_showing_debug_telemetry() -> bool:
	return _show_debug_telemetry


func set_show_debug_telemetry(enabled: bool) -> void:
	_show_debug_telemetry = enabled


func is_showing_world_labels() -> bool:
	return _show_world_labels


func set_show_world_labels(enabled: bool) -> void:
	_show_world_labels = enabled


func is_showing_debug_hitbox() -> bool:
	return _show_debug_hitbox


func set_show_debug_hitbox(enabled: bool) -> void:
	_show_debug_hitbox = enabled


func is_stepped_15fps_enabled() -> bool:
	return _stepped_15fps


func set_stepped_15fps(enabled: bool) -> void:
	_stepped_15fps = enabled


func is_ally_enabled() -> bool:
	return _ally_enabled


func set_ally_enabled(enabled: bool) -> void:
	_ally_enabled = enabled


func is_free_360_movement_enabled() -> bool:
	return _free_360_movement


func set_free_360_movement(enabled: bool) -> void:
	_free_360_movement = enabled


func is_camera_relative_axes_enabled() -> bool:
	return _camera_relative_axes


func set_camera_relative_axes(enabled: bool) -> void:
	_camera_relative_axes = enabled


func is_smooth_character_turn_enabled() -> bool:
	return _smooth_character_turn


func set_smooth_character_turn(enabled: bool) -> void:
	_smooth_character_turn = enabled


func set_custom_options_count(count: int) -> void:
	_custom_options_count = maxi(0, count)


func get_custom_options_count() -> int:
	return _custom_options_count


func set_last_action_message(msg: String) -> void:
	_last_action_message = msg


func is_camera_snap_enabled() -> bool:
	return _allow_camera_snap


func get_tab_item_count(tab_index: int) -> int:
	match tab_index:
		TAB_EQUIPMENT:
			return ClavatEquipmentCatalog.get_all_equipment_ids().size()
		TAB_INVENTORY:
			return 2 # Potion y Hi-Potion usables desde la bolsa
		TAB_STATUS:
			return 1
		TAB_OPTIONS:
			if _custom_options_count > 0:
				return _custom_options_count
			var base: int = OPTION_COUNT if _allow_camera_snap else (OPTION_ALLOW_CAMERA_SNAP + 1)
			return base + _custom_options_count
		TAB_SKILLS:
			var inspected: ClavatStatsCore = _get_inspected_stats()
			if inspected == null or inspected.get_skill_tree() == null:
				return 0
			return inspected.get_skill_tree().get_all_nodes().size()
		_:
			return 1


func step_menu() -> bool:
	if _input == null:
		return _is_open

	if _input.is_button_start_just_pressed():
		_is_open = not _is_open
		if _is_open:
			if _hierarchical_mode:
				_current_screen = Screen.ROOT
				_last_action_message = "Menú Principal (Pausa). Elige una sección con [A/Enter] o [B/Esc] para cerrar."
			else:
				_last_action_message = "Menú START abierto (Juego en Pausa). Usa L/R (Q/E) para cambiar de pestaña."
		return _is_open

	if not _is_open:
		return false

	if _hierarchical_mode:
		return _step_hierarchical_menu()

	## Si presiona Cancelar (B en Xbox / ESC / Tecla B), cierra el menú y vuelve al juego
	if _input.is_menu_cancel_just_pressed():
		_is_open = false
		return false

	## Cambiar de pestaña con [L] / [R]
	if _input.is_button_r_just_pressed():
		set_active_tab(_active_tab + 1)
	elif _input.is_button_l_just_pressed():
		set_active_tab(_active_tab - 1)

	## Mover cursor arriba / abajo
	if _input.is_menu_down_just_pressed():
		set_cursor_index(get_cursor_index() + 1)
	elif _input.is_menu_up_just_pressed():
		set_cursor_index(get_cursor_index() - 1)

	## Si estamos en la pestaña Opciones sobre Yaw o Pitch de Cámara, permitir Izquierda / Derecha para Snap de ±5°
	if _active_tab == TAB_OPTIONS:
		if _input.is_menu_left_just_pressed():
			_adjust_camera_option_at_cursor(get_cursor_index(), -1)
		elif _input.is_menu_right_just_pressed():
			_adjust_camera_option_at_cursor(get_cursor_index(), 1)
	elif _active_tab == TAB_SKILLS or _active_tab == TAB_STATUS or _active_tab == TAB_EQUIPMENT or _active_tab == TAB_INVENTORY:
		if _input.is_menu_left_just_pressed() or _input.is_menu_right_just_pressed():
			cycle_selected_character()

	## Confirmar / Activar elemento seleccionado con Confirmar (A en Xbox / Enter / J)
	if _input.is_menu_confirm_just_pressed():
		activate_current_selection()

	return _is_open


func activate_current_selection() -> void:
	var cursor: int = get_cursor_index()
	match _active_tab:
		TAB_EQUIPMENT:
			var ids: Array[String] = ClavatEquipmentCatalog.get_all_equipment_ids()
			var target_stats: ClavatStatsCore = _get_inspected_stats()
			if cursor >= 0 and cursor < ids.size() and target_stats != null:
				var eid: String = ids[cursor]
				var info: Dictionary = ClavatEquipmentCatalog.get_item_data(eid)
				target_stats.equip_item(eid)
				_last_action_message = "¡Equipado (%s): %s! (%s)" % [
					target_stats.get_role_name(),
					str(info.get("display_name", eid)),
					str(info.get("description", ""))
				]
		TAB_INVENTORY:
			_use_consumable_at_cursor(cursor)
		TAB_STATUS:
			var inspected: ClavatStatsCore = _get_inspected_stats()
			if inspected != null:
				_last_action_message = "%s Nv.%d | XP: %d/%d | SP: %d | HP: %d/%d | ATK:%d DEF:%d MAG:%d" % [
					inspected.get_role_name(),
					inspected.get_level(),
					inspected.get_xp(),
					inspected.get_xp_for_next_level(),
					inspected.get_available_skill_points(),
					inspected.get_current_hp(),
					inspected.get_max_hp(),
					inspected.get_total_atk(),
					inspected.get_total_def(),
					inspected.get_total_mag()
				]
			else:
				_last_action_message = "Tribu Clavat: Equilibrado en Espada, Escudo y Magia."
		TAB_OPTIONS:
			_toggle_option_at_cursor(cursor)
		TAB_SKILLS:
			_unlock_skill_at_cursor(cursor)


func _use_consumable_at_cursor(cursor: int) -> void:
	var target_stats: ClavatStatsCore = _get_inspected_stats()
	if _inventory == null or target_stats == null:
		return

	var item_id: String = LootDropConfig.ITEM_POTION if cursor == 0 else LootDropConfig.ITEM_HI_POTION
	var item_name: String = "Potion" if cursor == 0 else "Hi-Potion"
	var heal_value: int = 45 if cursor == 0 else 100

	if _inventory.get_item_count(item_id) <= 0:
		_last_action_message = "No tienes %s disponibles en la bolsa." % item_name
		return

	_inventory.consume_consumable(item_id, 1)
	var restored: int = target_stats.heal_hp(heal_value)
	_last_action_message = "¡Usaste %s en %s! (+%d HP -> %d/%d HP)" % [
		item_name,
		target_stats.get_role_name(),
		restored,
		target_stats.get_current_hp(),
		target_stats.get_max_hp()
	]


func _toggle_option_at_cursor(cursor: int) -> void:
	if _custom_options_count > 0:
		custom_option_activated.emit(cursor)
		return

	var base_limit: int = OPTION_COUNT if _allow_camera_snap else (OPTION_ALLOW_CAMERA_SNAP + 1)
	if cursor >= base_limit:
		custom_option_activated.emit(cursor)
		return

	match cursor:
		OPTION_DEBUG_TELEMETRY:
			_show_debug_telemetry = not _show_debug_telemetry
			_last_action_message = "Datos técnicos en pantalla: %s" % ("Visibles" if _show_debug_telemetry else "Ocultos")
		OPTION_WORLD_LABELS:
			_show_world_labels = not _show_world_labels
			_last_action_message = "Nombres sobre enemigos y objetos: %s" % ("Visibles" if _show_world_labels else "Ocultos")
		OPTION_DEBUG_HITBOX:
			_show_debug_hitbox = not _show_debug_hitbox
			_last_action_message = "Área de golpe de la espada: %s" % ("Visible" if _show_debug_hitbox else "Oculta")
		OPTION_STEPPED_15FPS:
			_stepped_15fps = not _stepped_15fps
			_last_action_message = "Estilo de animación: %s" % ("Clásico Nintendo DS (15 FPS)" if _stepped_15fps else "Fluido Moderno (60 FPS)")
		OPTION_FREE_360_MOVEMENT:
			_free_360_movement = not _free_360_movement
			_last_action_message = "Tipo de caminata: %s" % ("Libre 360° (Stick)" if _free_360_movement else "8 Direcciones (Cruceta)")
		OPTION_CAMERA_RELATIVE_AXES:
			_camera_relative_axes = not _camera_relative_axes
			_last_action_message = "Dirección al pulsar Arriba: %s" % ("Diagonal hacia la Puerta" if _camera_relative_axes else "Sin compensar cámara")
		OPTION_SMOOTH_CHARACTER_TURN:
			_smooth_character_turn = not _smooth_character_turn
			_last_action_message = "Giro del personaje: %s" % ("Suave" if _smooth_character_turn else "Instantáneo")
		OPTION_ALLOW_CAMERA_SNAP:
			_allow_camera_snap = not _allow_camera_snap
			if not _allow_camera_snap and get_cursor_index(TAB_OPTIONS) > OPTION_ALLOW_CAMERA_SNAP:
				set_cursor_index(OPTION_ALLOW_CAMERA_SNAP, TAB_OPTIONS)
			_last_action_message = "Ajuste manual de cámara: %s" % ("Habilitado (usa Stick Der / Flechas)" if _allow_camera_snap else "Bloqueado en -35° / 25°")
		OPTION_CAMERA_YAW_SNAP:
			_adjust_camera_option_at_cursor(OPTION_CAMERA_YAW_SNAP, 1)
		OPTION_CAMERA_PITCH_SNAP:
			_adjust_camera_option_at_cursor(OPTION_CAMERA_PITCH_SNAP, 1)


func _adjust_camera_option_at_cursor(cursor: int, step_dir: int) -> void:
	if _custom_options_count > 0:
		custom_option_adjusted.emit(cursor, step_dir)
		return

	var base_limit: int = OPTION_COUNT if _allow_camera_snap else (OPTION_ALLOW_CAMERA_SNAP + 1)
	if cursor >= base_limit:
		custom_option_adjusted.emit(cursor, step_dir)
		return

	if cursor in [
		OPTION_DEBUG_TELEMETRY,
		OPTION_WORLD_LABELS,
		OPTION_DEBUG_HITBOX,
		OPTION_STEPPED_15FPS,
		OPTION_FREE_360_MOVEMENT,
		OPTION_CAMERA_RELATIVE_AXES,
		OPTION_SMOOTH_CHARACTER_TURN,
		OPTION_ALLOW_CAMERA_SNAP
	]:
		_toggle_option_at_cursor(cursor)
		return

	if _camera_core == null or not _allow_camera_snap:
		return
	if cursor == OPTION_CAMERA_YAW_SNAP:
		_camera_core.snap_yaw_by_steps(step_dir)
		_last_action_message = "Giro Horizontal de Cámara: %d° (Vertical: %d°)" % [
			int(roundf(_camera_core.get_yaw_deg())),
			int(roundf(_camera_core.get_pitch_deg()))
		]
	elif cursor == OPTION_CAMERA_PITCH_SNAP:
		_camera_core.snap_pitch_by_steps(step_dir)
		_last_action_message = "Inclinación Vertical de Cámara: %d° (Horizontal: %d°)" % [
			int(roundf(_camera_core.get_pitch_deg())),
			int(roundf(_camera_core.get_yaw_deg()))
		]


func set_camera_core(cam_core: FollowCameraCore) -> void:
	_camera_core = cam_core


func get_camera_core() -> FollowCameraCore:
	return _camera_core


func get_camera_preset() -> FollowCameraConfig.Preset:
	if _camera_core != null:
		return _camera_core.get_config().preset
	return FollowCameraConfig.Preset.DEFAULT


func get_camera_preset_name() -> String:
	if _camera_core != null:
		return FollowCameraConfig.get_preset_name(_camera_core.get_config().preset)
	return "Default (NDS)"


func cycle_camera_preset(step_dir: int = 1) -> FollowCameraConfig.Preset:
	var presets: Array = [
		FollowCameraConfig.Preset.DEFAULT,
		FollowCameraConfig.Preset.PANORAMIC,
		FollowCameraConfig.Preset.ACTION,
	]
	var current_p: FollowCameraConfig.Preset = get_camera_preset()
	var current_idx: int = presets.find(current_p)
	if current_idx == -1:
		current_idx = 0
	var next_idx: int = (current_idx + step_dir) % presets.size()
	if next_idx < 0:
		next_idx += presets.size()
	var next_preset: FollowCameraConfig.Preset = presets[next_idx]
	if _camera_core != null:
		_camera_core.apply_preset(next_preset, false)
	_last_action_message = "Tipo de Cámara: %s" % FollowCameraConfig.get_preset_name(next_preset)
	return next_preset


const PIXEL_SCALES: Array[int] = [1, 2, 3, 4]


static func cycle_pixel_scale(current_scale: int, step_dir: int = 1) -> int:
	var idx: int = PIXEL_SCALES.find(current_scale)
	if idx == -1:
		idx = 0
	var next_idx: int = posmod(idx + (1 if step_dir >= 0 else -1), PIXEL_SCALES.size())
	return PIXEL_SCALES[next_idx]


func set_party_roster(roster: PartyRosterCore) -> void:
	_party_roster = roster


func get_party_roster() -> PartyRosterCore:
	return _party_roster


func get_selected_character_id() -> String:
	return _selected_character_id


func set_selected_character_id(character_id: String) -> void:
	_selected_character_id = character_id if character_id in PartyRosterCore.MEMBER_IDS else ProgressionCore.ROLE_DURAZNO
	set_cursor_index(0, TAB_SKILLS)


func cycle_selected_character() -> String:
	if _selected_character_id == ProgressionCore.ROLE_DURAZNO:
		set_selected_character_id(ProgressionCore.ROLE_CRUZADO)
	else:
		set_selected_character_id(ProgressionCore.ROLE_DURAZNO)
	var inspected: ClavatStatsCore = _get_inspected_stats()
	var char_name: String = inspected.get_role_name() if inspected != null else _selected_character_id
	_last_action_message = "Personaje seleccionado: %s" % char_name
	return _selected_character_id


func _get_inspected_stats() -> ClavatStatsCore:
	if _party_roster != null:
		var member: ClavatStatsCore = _party_roster.get_member_stats(_selected_character_id)
		if member != null:
			return member
	return _stats


func _unlock_skill_at_cursor(cursor: int) -> void:
	var inspected: ClavatStatsCore = _get_inspected_stats()
	if inspected == null or inspected.get_skill_tree() == null:
		return
	var nodes: Array[Dictionary] = inspected.get_skill_tree().get_all_nodes()
	if cursor < 0 or cursor >= nodes.size():
		return
	var node: Dictionary = nodes[cursor]
	var node_id: String = str(node.get("id", ""))
	var result: Dictionary = inspected.unlock_skill_node(node_id)
	if bool(result.get("ok", false)):
		_last_action_message = "¡Habilidad desbloqueada (%s): %s!" % [
			inspected.get_role_name(),
			str(node.get("title", node_id))
		]
	else:
		_last_action_message = "No se pudo desbloquear %s: %s" % [
			str(node.get("title", node_id)),
			str(result.get("reason", "Error"))
		]


func get_skill_tree_view_items() -> Array[Dictionary]:
	var inspected: ClavatStatsCore = _get_inspected_stats()
	if inspected == null or inspected.get_skill_tree() == null:
		return []
	var tree: SkillTreeCore = inspected.get_skill_tree()
	var sp: int = inspected.get_available_skill_points()
	var items: Array[Dictionary] = []
	for node in tree.get_all_nodes():
		var nid: String = str(node.get("id", ""))
		var unlocked: bool = tree.is_node_unlocked(nid)
		var check: Dictionary = tree.can_unlock(nid, sp)
		var entry: Dictionary = node.duplicate(true)
		entry["unlocked"] = unlocked
		entry["can_unlock"] = bool(check.get("ok", false))
		items.append(entry)
	return items


func set_hierarchical_mode(enabled: bool) -> void:
	_hierarchical_mode = enabled
	if enabled:
		_current_screen = Screen.ROOT


func is_hierarchical_mode() -> bool:
	return _hierarchical_mode


func get_current_screen() -> Screen:
	return _current_screen


func get_root_cursor_index() -> int:
	return _root_cursor


func set_root_cursor_index(idx: int) -> void:
	_root_cursor = posmod(idx, ROOT_MENU_ITEMS.size())


func back_to_root() -> void:
	_current_screen = Screen.ROOT
	_last_action_message = "Menú Principal (Pausa)."


func enter_screen(screen: Screen) -> void:
	_current_screen = screen
	match screen:
		Screen.EQUIPMENT:
			_active_tab = TAB_EQUIPMENT
		Screen.INVENTORY:
			_active_tab = TAB_INVENTORY
		Screen.SKILLS:
			_active_tab = TAB_SKILLS
		Screen.STATUS:
			_active_tab = TAB_STATUS
		Screen.OPTIONS:
			_active_tab = TAB_OPTIONS
		_:
			pass


func activate_root_item(idx: int) -> void:
	set_root_cursor_index(idx)
	match _root_cursor:
		0:
			enter_screen(Screen.EQUIPMENT)
		1:
			enter_screen(Screen.INVENTORY)
		2:
			enter_screen(Screen.SKILLS)
		3:
			enter_screen(Screen.STATUS)
		4:
			enter_screen(Screen.OPTIONS)
		5:
			_is_open = false


func _step_hierarchical_menu() -> bool:
	if _input.is_menu_cancel_just_pressed():
		if _current_screen == Screen.ROOT:
			_is_open = false
			return false
		back_to_root()
		return true

	if _current_screen == Screen.ROOT:
		if _input.is_menu_down_just_pressed():
			set_root_cursor_index(_root_cursor + 1)
		elif _input.is_menu_up_just_pressed():
			set_root_cursor_index(_root_cursor - 1)
		if _input.is_menu_confirm_just_pressed():
			activate_root_item(_root_cursor)
		return _is_open

	if _input.is_menu_down_just_pressed():
		set_cursor_index(get_cursor_index() + 1)
	elif _input.is_menu_up_just_pressed():
		set_cursor_index(get_cursor_index() - 1)

	if _active_tab == TAB_OPTIONS:
		if _input.is_menu_left_just_pressed():
			_adjust_camera_option_at_cursor(get_cursor_index(), -1)
		elif _input.is_menu_right_just_pressed():
			_adjust_camera_option_at_cursor(get_cursor_index(), 1)
	elif _active_tab == TAB_SKILLS or _active_tab == TAB_STATUS or _active_tab == TAB_EQUIPMENT or _active_tab == TAB_INVENTORY:
		if _input.is_menu_left_just_pressed() or _input.is_menu_right_just_pressed():
			cycle_selected_character()

	if _input.is_menu_confirm_just_pressed():
		activate_current_selection()

	return _is_open
