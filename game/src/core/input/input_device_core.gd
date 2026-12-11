class_name InputDeviceCore
extends RefCounted
## Núcleo de detección y abstracción de dispositivos de entrada (Teclado vs Gamepad).
## Provee constantes, detección en tiempo real de eventos, resolución de prompts de botones/teclas
## y formateo de leyendas contextuales compactas para los HUDs del juego.

signal device_changed(new_device: int)

enum DeviceType {
	KEYBOARD = 0,
	GAMEPAD = 1,
}

const DEVICE_KEYBOARD: int = DeviceType.KEYBOARD
const DEVICE_GAMEPAD: int = DeviceType.GAMEPAD

const ACTION_PROMPTS: Dictionary = {
	DEVICE_KEYBOARD: {
		"toggle_hud": "[TAB]",
		"pixel_scale": "[1-6 / +/-]",
		"pixel_up": "[+]",
		"pixel_down": "[-]",
		"color_next": "[G]",
		"color_prev": "[Shift+G]",
		"color_select": "[7-0 / G]",
		"wind": "[V]",
		"exit": "[ESC]",
		"confirm": "[Enter / Espacio]",
		"cancel": "[ESC / Backspace]",
		"navigate": "[WASD / Flechas]",
		"adjust": "[Flechas ◀/▶]",
		"move": "WASD",
		"jump": "Espacio",
		"attack": "Clic Izq / J",
		"interact": "[E]",
		"lift": "[E]",
		"magic": "Clic Der",
		"ring_lock": "[Shift]",
		"cycle_magic": "Q / Rueda",
		"dash": "[Ctrl]",
		"switch_party": "[C]",
		"tab_prev": "[Q]",
		"tab_next": "[E]",
		"menu": "[ESC / P]",
		"camera_preset": "[Z/X]",
		"camera_next": "[X]",
		"camera_prev": "[Z]",
	},
	DEVICE_GAMEPAD: {
		"toggle_hud": "[Back]",
		"exit": "[Start]",
		"confirm": "(A)",
		"cancel": "(B)",
		"navigate": "[D-Pad ↑/↓]",
		"adjust": "[D-Pad ◀/▶]",
		"move": "Stick L",
		"jump": "(A)",
		"attack": "(B)",
		"interact": "(B)",
		"lift": "(Y)",
		"magic": "(X)",
		"ring_lock": "[LB]",
		"cycle_magic": "[RB]",
		"dash": "[LT/RT]",
		"switch_party": "[R3]",
		"tab_prev": "[LB]",
		"tab_next": "[RB]",
		"menu": "[Start]",
		"camera_preset": "[D-Pad ◄/►]",
		"camera_next": "[D-Pad ►]",
		"camera_prev": "[D-Pad ◄]",
	}
}

static var _shared_instance: InputDeviceCore = null

var _active_device: int = DEVICE_KEYBOARD


static func get_shared() -> InputDeviceCore:
	if _shared_instance == null:
		_shared_instance = InputDeviceCore.new()
	return _shared_instance


func get_active_device() -> int:
	return _active_device


func is_gamepad() -> bool:
	return _active_device == DEVICE_GAMEPAD


func is_keyboard() -> bool:
	return _active_device == DEVICE_KEYBOARD


## Establece el dispositivo activo. Retorna true si hubo un cambio de estado.
func set_active_device(device: int) -> bool:
	var valid_device: int = DEVICE_GAMEPAD if device == DEVICE_GAMEPAD else DEVICE_KEYBOARD
	if _active_device != valid_device:
		_active_device = valid_device
		device_changed.emit(_active_device)
		return true
	return false


## Procesa un InputEvent genérico y conmuta automáticamente el dispositivo activo si corresponde.
## Retorna true si el dispositivo cambió.
func process_input_event(event: InputEvent) -> bool:
	if event == null:
		return false

	if event is InputEventKey or event is InputEventMouseButton:
		return set_active_device(DEVICE_KEYBOARD)

	if event is InputEventJoypadButton:
		return set_active_device(DEVICE_GAMEPAD)

	if event is InputEventJoypadMotion:
		# Ignorar micro-movimientos o drift de sticks analógicos
		if absf(event.axis_value) >= 0.35:
			return set_active_device(DEVICE_GAMEPAD)

	return false


## Alias defensivo para compatibilidad con llamadas de controladores (ej. _unhandled_input).
## Procesa el evento y retorna true si hubo cambio de dispositivo activo.
func handle_input_event(event: InputEvent) -> bool:
	return process_input_event(event)


## Retorna la representación visual del prompt para una acción dada.
func get_prompt(action_id: String) -> String:
	var table: Dictionary = ACTION_PROMPTS.get(_active_device, {})
	return str(table.get(action_id, ""))


## Formatea una etiqueta de interacción contextual ("[Tecla] Verbo" o "(Botón) Verbo").
func format_action_prompt(action_id: String, verb: String) -> String:
	var prompt: String = get_prompt(action_id)
	if prompt.is_empty():
		return verb
	if prompt.begins_with("[") or prompt.begins_with("("):
		return "%s %s" % [prompt, verb]
	return "[%s] %s" % [prompt, verb]


## Genera el resumen unificado de controles de gameplay para HUDs y sandboxes.
func format_gameplay_controls() -> String:
	if is_gamepad():
		return "Stick L: Mover | (A) Salto | (B) Combo | (Y) Levantar | (X) Magia | [LB] Lock | [RB] Ciclar"
	return "WASD: Mover | Espacio: Salto | Clic Izq: Atacar | E: Interactuar | Clic Der: Magia | Shift: Lock | Q/Rueda: Ciclar"


## Genera el pie de atajos unificado para menús UI (Pausa, Tienda, Forja, Config).
func format_ui_footer(include_tabs: bool = false, confirm_verb: String = "Confirmar", cancel_verb: String = "Cerrar") -> String:
	var nav: String = get_prompt("navigate")
	var conf: String = get_prompt("confirm")
	var canc: String = "(B)" if is_gamepad() else "[ESC]"
	if include_tabs:
		var tabs: String = "[LB/RB]" if is_gamepad() else "[Q/E]"
		return "%s Navegar  |  %s Personaje  |  %s %s  |  %s %s" % [nav, tabs, conf, confirm_verb, canc, cancel_verb]
	return "%s Navegar  |  %s %s  |  %s %s" % [nav, conf, confirm_verb, canc, cancel_verb]


## Genera la línea de atajos para el Nivel Bosque.
func format_forest_shortcuts(is_detailed: bool = false) -> String:
	if is_gamepad():
		if is_detailed:
			return "[Back] Ocultar HUD | [Start] Configuración | [D-Pad ◄/►] Cámara | Stick L: Mover | (A) Salto | (B) Combo | (X) Magia | [LB] Lock | [RB] Ciclar"
		return "[Back] Ocultar HUD | [Start] Configuración | [D-Pad ◄/►] Cámara | Stick L: Mover | (A) Salto | (B) Combo | (X) Magia"

	# Teclado
	if is_detailed:
		return "[TAB] Ocultar HUD | [Z/X] Cámara | [1-6 / +/-] Pixel | [7-0 / G] Colorimetría | [V] Viento | [ESC] Menú"
	return "[TAB] Ocultar HUD | [Z/X] Cámara | [1-6] Pixel | [G] Color | [V] Viento | [ESC] Menú"


## Genera la línea de atajos para la Mazmorra Tutorial.
func format_tutorial_shortcuts(is_detailed: bool = false) -> String:
	if is_gamepad():
		if is_detailed:
			return "[Back] Ocultar Telemetría | [Start] Configuración | [D-Pad ◄/►] Cámara | Stick L: Mover | (A) Salto | (B) Atacar"
		return "[Back] Telemetría | [Start] Configuración | [D-Pad ◄/►] Cámara | Stick L: Mover"

	# Teclado
	if is_detailed:
		return "[TAB] Ocultar Telemetría | [Z/X] Cámara | [1-6 / +/-] Pixel | [ESC] Menú START"
	return "[TAB] Telemetría | [Z/X] Cámara | [1-6] Pixel | [ESC] Menú START"


## Genera el pie de ayuda para el Selector de Escenas.
func format_boot_shortcuts() -> String:
	if is_gamepad():
		return "Atajos: [D-Pad ↑/↓] Navegar | (A) Confirmar Selección"
	return "Atajos: Presiona [1], [2], [3] o [4] | [Enter] Confirmar | [ESC] Salir"
