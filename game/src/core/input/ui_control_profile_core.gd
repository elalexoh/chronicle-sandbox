class_name UiControlProfileCore
extends RefCounted
## Perfil canónico único (SSOT) para navegación, confirmación y cancelación en todas las UIs
## (Menú de Pausa, Configuración, Diálogos NPC, Tienda/Forja y Diario de Misiones).
## Convención unificada: JOY_BUTTON_A (Sur) = Confirmar/Seleccionar, JOY_BUTTON_B (Este) = Cancelar/Volver.

enum UiAction {
	NONE = 0,
	NAV_UP = 1,
	NAV_DOWN = 2,
	NAV_LEFT = 3,
	NAV_RIGHT = 4,
	CONFIRM = 5,
	CANCEL = 6,
	TAB_PREV = 7,
	TAB_NEXT = 8,
	START_TOGGLE = 9,
}

const JOY_CONFIRM: JoyButton = JOY_BUTTON_A
const JOY_CANCEL: JoyButton = JOY_BUTTON_B
const JOY_START: JoyButton = JOY_BUTTON_START

const JOY_ACTION_BINDINGS: Dictionary = {
	JOY_BUTTON_DPAD_UP: UiAction.NAV_UP,
	JOY_BUTTON_DPAD_DOWN: UiAction.NAV_DOWN,
	JOY_BUTTON_DPAD_LEFT: UiAction.NAV_LEFT,
	JOY_BUTTON_DPAD_RIGHT: UiAction.NAV_RIGHT,
	JOY_BUTTON_A: UiAction.CONFIRM,
	JOY_BUTTON_B: UiAction.CANCEL,
	JOY_BUTTON_LEFT_SHOULDER: UiAction.TAB_PREV,
	JOY_BUTTON_RIGHT_SHOULDER: UiAction.TAB_NEXT,
	JOY_BUTTON_START: UiAction.START_TOGGLE,
}

const KEY_ACTION_BINDINGS: Dictionary = {
	KEY_UP: UiAction.NAV_UP,
	KEY_W: UiAction.NAV_UP,
	KEY_DOWN: UiAction.NAV_DOWN,
	KEY_S: UiAction.NAV_DOWN,
	KEY_LEFT: UiAction.NAV_LEFT,
	KEY_A: UiAction.NAV_LEFT,
	KEY_RIGHT: UiAction.NAV_RIGHT,
	KEY_D: UiAction.NAV_RIGHT,
	KEY_ENTER: UiAction.CONFIRM,
	KEY_KP_ENTER: UiAction.CONFIRM,
	KEY_SPACE: UiAction.CONFIRM,
	KEY_ESCAPE: UiAction.CANCEL,
	KEY_BACKSPACE: UiAction.CANCEL,
	KEY_Q: UiAction.TAB_PREV,
	KEY_E: UiAction.TAB_NEXT,
	KEY_P: UiAction.START_TOGGLE,
}


static func resolve_joypad_button_action(button_index: int) -> UiAction:
	return JOY_ACTION_BINDINGS.get(button_index, UiAction.NONE) as UiAction


static func resolve_key_action(keycode: int) -> UiAction:
	return KEY_ACTION_BINDINGS.get(keycode, UiAction.NONE) as UiAction


static func validate_no_conflicts() -> Dictionary:
	var conflicts: Array[String] = []
	if JOY_CONFIRM == JOY_CANCEL:
		conflicts.append("JOY_CONFIRM y JOY_CANCEL no pueden compartir el mismo botón")
	if int(JOY_ACTION_BINDINGS.get(JOY_CONFIRM, UiAction.NONE)) != UiAction.CONFIRM:
		conflicts.append("JOY_CONFIRM no resuelve a UiAction.CONFIRM")
	if int(JOY_ACTION_BINDINGS.get(JOY_CANCEL, UiAction.NONE)) != UiAction.CANCEL:
		conflicts.append("JOY_CANCEL no resuelve a UiAction.CANCEL")

	# Verificar que ninguna tecla o botón mapea a dos acciones distintas (en Dictionary ya es 1:1,
	# pero validamos que acciones opuestas no compartan grupos de entrada ni colisionen con TAB)
	var confirm_keys: Array[int] = [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	var cancel_keys: Array[int] = [KEY_ESCAPE, KEY_BACKSPACE]
	var tab_keys: Array[int] = [KEY_Q, KEY_E]
	for ck: int in confirm_keys:
		if cancel_keys.has(ck) or tab_keys.has(ck):
			conflicts.append("Conflicto teclado Confirm con Cancel/Tab en keycode %d" % ck)
	for xk: int in cancel_keys:
		if tab_keys.has(xk):
			conflicts.append("Conflicto teclado Cancel con Tab en keycode %d" % xk)
	if KEY_ACTION_BINDINGS.has(KEY_TAB):
		conflicts.append("KEY_TAB debe permanecer libre en UiControlProfileCore para telemetría")

	return {
		"ok": conflicts.is_empty(),
		"conflicts": conflicts,
	}
