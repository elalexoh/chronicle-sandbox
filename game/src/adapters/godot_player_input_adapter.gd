class_name GodotPlayerInputAdapter
extends PlayerInputPort
## Adaptador de entrada que traduce Teclado/Ratón (Opción A: Action-RPG PC) y Gamepad (1:1 NDS):
## - Cruceta (D-Pad): WASD / Stick izquierdo del mando (Flechas reservadas para ajustar cámara)
## - Botón B (Saltar): Espacio / Botón Sur del mando (A en Xbox, Cruz en PS)
## - Botón A (Atacar): Clic Izquierdo / J / Botón Este del mando (B en Xbox, Círculo en PS)
## - Botón X (Interactuar objetos/NPCs, Levantar/Lanzar): E / Botón Norte del mando (Y en Xbox, Triángulo en PS)
## - Botón Y (Target Ring Hold): Clic Derecho / Botón Oeste del mando (X en Xbox, Cuadrado en PS)
## - Botones L / R: Shift (Ring Lock) / Q o Rueda del Ratón (Ciclar Magia) / Bumpers LB / RB
## - Cambiar Party: C / L3 / R3 | Cámara Presets: Z / X / D-Pad ◄/► | Pausa: Esc / P / Start

var _prev_b_down: bool = false
var _prev_a_down: bool = false
var _prev_x_down: bool = false
var _prev_l_down: bool = false
var _prev_r_down: bool = false
var _prev_start_down: bool = false
var _prev_menu_up_down: bool = false
var _prev_menu_down_down: bool = false
var _prev_menu_left_down: bool = false
var _prev_menu_right_down: bool = false
var _prev_cam_left_down: bool = false
var _prev_cam_right_down: bool = false
var _prev_cam_up_down: bool = false
var _prev_cam_down_down: bool = false
var _prev_menu_confirm_down: bool = false
var _prev_menu_cancel_down: bool = false
var _prev_cam_preset_next_down: bool = false
var _prev_cam_preset_prev_down: bool = false
var _curr_b_just_pressed: bool = false
var _curr_a_just_pressed: bool = false
var _curr_x_just_pressed: bool = false
var _curr_l_just_pressed: bool = false
var _curr_r_just_pressed: bool = false
var _curr_start_just_pressed: bool = false
var _curr_menu_up_just_pressed: bool = false
var _curr_menu_down_just_pressed: bool = false
var _curr_menu_left_just_pressed: bool = false
var _curr_menu_right_just_pressed: bool = false
var _curr_menu_confirm_just_pressed: bool = false
var _curr_menu_cancel_just_pressed: bool = false
var _curr_cam_preset_next_just_pressed: bool = false
var _curr_cam_preset_prev_just_pressed: bool = false
var _curr_camera_snap_step: Vector2i = Vector2i.ZERO
var _prev_switch_party_down: bool = false
var _curr_switch_party_just_pressed: bool = false
var _prev_dash_down: bool = false
var _curr_dash_just_pressed: bool = false

# Soporte para inyección/simulación de eventos en tests o dispositivos virtuales
var _simulated_keys: Dictionary = {}
var _simulated_buttons: Dictionary = {}
var _simulated_mouse_buttons: Dictionary = {}
var _simulated_axes: Dictionary = {}
var _ignore_hardware_inputs: bool = false
var _pending_wheel_r_pulse: bool = false

# Bloqueo modal por tokens e Input Latch al reanudar
var _block_sources: Dictionary = {}
var _latched_actions: Dictionary = {}


func acquire_input_block(source_id: StringName = &"default") -> void:
	var was_blocked: bool = is_input_blocked()
	_block_sources[source_id] = true
	if not was_blocked:
		_clear_transient_frame_states()


func release_input_block(source_id: StringName = &"default") -> void:
	if not _block_sources.has(source_id):
		return
	_block_sources.erase(source_id)
	if not is_input_blocked():
		_latch_held_actions()
		_clear_transient_frame_states()


func set_input_blocked(blocked: bool, source_id: StringName = &"default") -> void:
	if blocked:
		acquire_input_block(source_id)
	else:
		release_input_block(source_id)


func is_input_blocked() -> bool:
	return not _block_sources.is_empty()


func is_action_latched(action_id: StringName) -> bool:
	return _latched_actions.has(action_id)


func _clear_transient_frame_states() -> void:
	_prev_b_down = false
	_prev_a_down = false
	_prev_x_down = false
	_prev_l_down = false
	_prev_r_down = false
	_prev_start_down = false
	_prev_menu_up_down = false
	_prev_menu_down_down = false
	_prev_menu_left_down = false
	_prev_menu_right_down = false
	_prev_cam_left_down = false
	_prev_cam_right_down = false
	_prev_cam_up_down = false
	_prev_cam_down_down = false
	_prev_menu_confirm_down = false
	_prev_menu_cancel_down = false
	_prev_cam_preset_next_down = false
	_prev_cam_preset_prev_down = false
	_prev_switch_party_down = false
	_prev_dash_down = false
	_curr_b_just_pressed = false
	_curr_a_just_pressed = false
	_curr_x_just_pressed = false
	_curr_l_just_pressed = false
	_curr_r_just_pressed = false
	_curr_start_just_pressed = false
	_curr_menu_up_just_pressed = false
	_curr_menu_down_just_pressed = false
	_curr_menu_left_just_pressed = false
	_curr_menu_right_just_pressed = false
	_curr_menu_confirm_just_pressed = false
	_curr_menu_cancel_just_pressed = false
	_curr_cam_preset_next_just_pressed = false
	_curr_cam_preset_prev_just_pressed = false
	_curr_switch_party_just_pressed = false
	_curr_dash_just_pressed = false
	_curr_camera_snap_step = Vector2i.ZERO
	_pending_wheel_r_pulse = false


func _latch_held_actions() -> void:
	_latched_actions.clear()
	var action_states: Dictionary = {
		&"b": _read_button_b_down(),
		&"a": _read_button_a_down(),
		&"x": _read_button_x_down(),
		&"y": _read_button_y_down(),
		&"l": _read_button_l_down(),
		&"r": _read_button_r_down(),
		&"start": _read_button_start_down(),
		&"switch_party": _read_switch_party_down(),
		&"dash": _read_dash_down(),
		&"cam_preset_next": _read_cam_preset_next_down(),
		&"cam_preset_prev": _read_cam_preset_prev_down(),
		&"cam_left": _read_cam_left_down(),
		&"cam_right": _read_cam_right_down(),
		&"cam_up": _read_cam_up_down(),
		&"cam_down": _read_cam_down_down(),
	}
	for action_id: StringName in action_states:
		if bool(action_states[action_id]):
			_latched_actions[action_id] = true


func _resolve_latched_action(action_id: StringName, raw_down: bool) -> bool:
	if is_input_blocked():
		return false
	if _latched_actions.has(action_id):
		if not raw_down:
			_latched_actions.erase(action_id)
		return false
	return raw_down


func set_ignore_hardware_inputs(enabled: bool) -> void:
	_ignore_hardware_inputs = enabled
	if enabled:
		clear_simulated_inputs()


func set_simulated_key(key: Key, pressed: bool) -> void:
	_simulated_keys[key] = pressed


func set_simulated_button(button: JoyButton, pressed: bool) -> void:
	_simulated_buttons[button] = pressed


func set_simulated_mouse_button(button: MouseButton, pressed: bool) -> void:
	_simulated_mouse_buttons[button] = pressed


func notify_mouse_wheel_event(event: InputEvent) -> bool:
	if is_input_blocked():
		return false
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_pending_wheel_r_pulse = true
			return true
	return false


func set_simulated_axis(axis: JoyAxis, val: float) -> void:
	_simulated_axes[axis] = val


func clear_simulated_inputs() -> void:
	_simulated_keys.clear()
	_simulated_buttons.clear()
	_simulated_mouse_buttons.clear()
	_simulated_axes.clear()
	_pending_wheel_r_pulse = false


func _is_key_down(key: Key) -> bool:
	return _simulated_keys.get(key, false) or (not _ignore_hardware_inputs and Input.is_physical_key_pressed(key))


func _is_mouse_button_down(button: MouseButton) -> bool:
	return _simulated_mouse_buttons.get(button, false) or (not _ignore_hardware_inputs and Input.is_mouse_button_pressed(button))


func poll_frame() -> void:
	if is_input_blocked():
		_clear_transient_frame_states()
		return

	var b_down: bool = _resolve_latched_action(&"b", _read_button_b_down())
	var a_down: bool = _resolve_latched_action(&"a", _read_button_a_down())
	var x_down: bool = _resolve_latched_action(&"x", _read_button_x_down())
	var _y_down: bool = _resolve_latched_action(&"y", _read_button_y_down())
	var wheel_r_pulse: bool = _pending_wheel_r_pulse
	_pending_wheel_r_pulse = false
	var l_down: bool = _resolve_latched_action(&"l", _read_button_l_down())
	var r_down: bool = _resolve_latched_action(&"r", _read_button_r_down() or wheel_r_pulse)
	var start_down: bool = _resolve_latched_action(&"start", _read_button_start_down())
	var dpad: Vector2 = get_dpad_vector()
	var menu_up_down: bool = (
		dpad.y <= -0.45
		or _is_joy_button_down(JOY_BUTTON_DPAD_UP)
		or _is_key_down(KEY_UP)
	)
	var menu_down_down: bool = (
		dpad.y >= 0.45
		or _is_joy_button_down(JOY_BUTTON_DPAD_DOWN)
		or _is_key_down(KEY_DOWN)
	)
	var menu_left_down: bool = (
		dpad.x <= -0.45
		or _is_joy_button_down(JOY_BUTTON_DPAD_LEFT)
		or _is_key_down(KEY_LEFT)
	)
	var menu_right_down: bool = (
		dpad.x >= 0.45
		or _is_joy_button_down(JOY_BUTTON_DPAD_RIGHT)
		or _is_key_down(KEY_RIGHT)
	)

	var cam_preset_next_down: bool = _resolve_latched_action(&"cam_preset_next", _read_cam_preset_next_down())
	var cam_preset_prev_down: bool = _resolve_latched_action(&"cam_preset_prev", _read_cam_preset_prev_down())

	var cam_left_down: bool = _resolve_latched_action(&"cam_left", _read_cam_left_down())
	var cam_right_down: bool = _resolve_latched_action(&"cam_right", _read_cam_right_down())
	var cam_up_down: bool = _resolve_latched_action(&"cam_up", _read_cam_up_down())
	var cam_down_down: bool = _resolve_latched_action(&"cam_down", _read_cam_down_down())

	var menu_confirm_down: bool = (
		_is_key_down(KEY_ENTER)
		or _is_key_down(KEY_KP_ENTER)
		or _is_key_down(KEY_SPACE)
		or _is_joy_button_down(JOY_BUTTON_A)
	)
	var menu_cancel_down: bool = (
		_is_key_down(KEY_ESCAPE)
		or _is_key_down(KEY_BACKSPACE)
		or _is_joy_button_down(JOY_BUTTON_B)
	)

	_curr_b_just_pressed = b_down and not _prev_b_down
	_curr_a_just_pressed = a_down and not _prev_a_down
	_curr_x_just_pressed = x_down and not _prev_x_down
	_curr_l_just_pressed = l_down and not _prev_l_down
	_curr_r_just_pressed = r_down and (not _prev_r_down or wheel_r_pulse)
	_curr_start_just_pressed = start_down and not _prev_start_down
	_curr_menu_up_just_pressed = menu_up_down and not _prev_menu_up_down
	_curr_menu_down_just_pressed = menu_down_down and not _prev_menu_down_down
	_curr_menu_left_just_pressed = menu_left_down and not _prev_menu_left_down
	_curr_menu_right_just_pressed = menu_right_down and not _prev_menu_right_down
	_curr_menu_confirm_just_pressed = menu_confirm_down and not _prev_menu_confirm_down
	_curr_menu_cancel_just_pressed = menu_cancel_down and not _prev_menu_cancel_down
	_curr_cam_preset_next_just_pressed = cam_preset_next_down and not _prev_cam_preset_next_down
	_curr_cam_preset_prev_just_pressed = cam_preset_prev_down and not _prev_cam_preset_prev_down
	var switch_party_down: bool = _resolve_latched_action(&"switch_party", _read_switch_party_down())
	_curr_switch_party_just_pressed = switch_party_down and not _prev_switch_party_down
	var dash_down: bool = _resolve_latched_action(&"dash", _read_dash_down())
	_curr_dash_just_pressed = dash_down and not _prev_dash_down

	var snap_x: int = 0
	var snap_y: int = 0
	if cam_right_down and not _prev_cam_right_down:
		snap_x += 1
	elif cam_left_down and not _prev_cam_left_down:
		snap_x -= 1
	if cam_up_down and not _prev_cam_up_down:
		snap_y += 1
	elif cam_down_down and not _prev_cam_down_down:
		snap_y -= 1
	_curr_camera_snap_step = Vector2i(snap_x, snap_y)

	_prev_b_down = b_down
	_prev_a_down = a_down
	_prev_x_down = x_down
	_prev_l_down = l_down
	_prev_r_down = r_down
	_prev_start_down = start_down
	_prev_menu_up_down = menu_up_down
	_prev_menu_down_down = menu_down_down
	_prev_menu_left_down = menu_left_down
	_prev_menu_right_down = menu_right_down
	_prev_menu_confirm_down = menu_confirm_down
	_prev_menu_cancel_down = menu_cancel_down
	_prev_cam_left_down = cam_left_down
	_prev_cam_right_down = cam_right_down
	_prev_cam_up_down = cam_up_down
	_prev_cam_down_down = cam_down_down
	_prev_cam_preset_next_down = cam_preset_next_down
	_prev_cam_preset_prev_down = cam_preset_prev_down
	_prev_switch_party_down = switch_party_down
	_prev_dash_down = dash_down


func get_dpad_vector() -> Vector2:
	if is_input_blocked():
		return Vector2.ZERO
	var x: float = 0.0
	var y: float = 0.0

	# Locomoción en Teclado: WASD (las flechas quedan reservadas para ajustar la cámara)
	if _is_key_down(KEY_D):
		x += 1.0
	if _is_key_down(KEY_A):
		x -= 1.0
	if _is_key_down(KEY_S):
		y += 1.0
	if _is_key_down(KEY_W):
		y -= 1.0

	var digital_vec := Vector2(x, y)
	if digital_vec.length_squared() > 0.01:
		return digital_vec

	# Locomoción en Gamepad: Exclusivamente stick analógico izquierdo
	var stick_vec := Vector2(
		_get_joy_axis_val(JOY_AXIS_LEFT_X),
		_get_joy_axis_val(JOY_AXIS_LEFT_Y)
	)
	return stick_vec


func is_button_b_just_pressed() -> bool:
	return _curr_b_just_pressed


func is_button_a_just_pressed() -> bool:
	return _curr_a_just_pressed


func is_button_a_held() -> bool:
	return _resolve_latched_action(&"a", _read_button_a_down())


func is_button_x_just_pressed() -> bool:
	return _curr_x_just_pressed


func is_button_x_held() -> bool:
	return _resolve_latched_action(&"x", _read_button_x_down())


func is_button_y_held() -> bool:
	return _resolve_latched_action(&"y", _read_button_y_down())


func is_button_l_held() -> bool:
	return _resolve_latched_action(&"l", _read_button_l_down())


func is_button_l_just_pressed() -> bool:
	return _curr_l_just_pressed


func is_button_r_held() -> bool:
	return _resolve_latched_action(&"r", _read_button_r_down())


func is_button_r_just_pressed() -> bool:
	return _curr_r_just_pressed


func is_button_start_just_pressed() -> bool:
	return _curr_start_just_pressed


func is_menu_up_just_pressed() -> bool:
	return _curr_menu_up_just_pressed


func is_menu_down_just_pressed() -> bool:
	return _curr_menu_down_just_pressed


func is_menu_left_just_pressed() -> bool:
	return _curr_menu_left_just_pressed


func is_menu_right_just_pressed() -> bool:
	return _curr_menu_right_just_pressed


func is_menu_confirm_just_pressed() -> bool:
	return _curr_menu_confirm_just_pressed


func is_menu_cancel_just_pressed() -> bool:
	return _curr_menu_cancel_just_pressed


func is_camera_preset_next_just_pressed() -> bool:
	return _curr_cam_preset_next_just_pressed


func is_camera_preset_prev_just_pressed() -> bool:
	return _curr_cam_preset_prev_just_pressed


func get_camera_snap_step_vector() -> Vector2i:
	return _curr_camera_snap_step


func is_switch_party_just_pressed() -> bool:
	return _curr_switch_party_just_pressed


func is_dash_just_pressed() -> bool:
	return _curr_dash_just_pressed


func is_dash_held() -> bool:
	return _resolve_latched_action(&"dash", _read_dash_down())


func _read_dash_down() -> bool:
	return (
		_is_key_down(KEY_CTRL)
		or _get_joy_axis_val(JOY_AXIS_TRIGGER_LEFT) >= 0.5
		or _get_joy_axis_val(JOY_AXIS_TRIGGER_RIGHT) >= 0.5
	)


func _read_button_start_down() -> bool:
	return (
		_is_key_down(KEY_ESCAPE)
		or _is_key_down(KEY_P)
		or _is_joy_button_down(JOY_BUTTON_START)
	)


func _read_button_b_down() -> bool:
	return (
		_is_key_down(KEY_SPACE)
		or _is_joy_button_down(JOY_BUTTON_A)
	)


func _read_button_a_down() -> bool:
	return (
		_is_key_down(KEY_J)
		or _is_mouse_button_down(MOUSE_BUTTON_LEFT)
		or _is_joy_button_down(JOY_BUTTON_B)
	)


func _read_button_x_down() -> bool:
	return (
		_is_key_down(KEY_E)
		or _is_joy_button_down(JOY_BUTTON_Y)
	)


func _read_button_y_down() -> bool:
	return (
		_is_mouse_button_down(MOUSE_BUTTON_RIGHT)
		or _is_joy_button_down(JOY_BUTTON_X)
	)


func _read_button_l_down() -> bool:
	return (
		_is_key_down(KEY_SHIFT)
		or _is_joy_button_down(JOY_BUTTON_LEFT_SHOULDER)
	)


func _read_button_r_down() -> bool:
	return (
		_is_key_down(KEY_Q)
		or _is_joy_button_down(JOY_BUTTON_RIGHT_SHOULDER)
	)


func _read_switch_party_down() -> bool:
	return (
		_is_key_down(KEY_C)
		or _is_joy_button_down(JOY_BUTTON_RIGHT_STICK)
		or _is_joy_button_down(JOY_BUTTON_LEFT_STICK)
	)


func _read_cam_preset_next_down() -> bool:
	return (
		_is_joy_button_down(JOY_BUTTON_DPAD_RIGHT)
		or _is_key_down(KEY_X)
	)


func _read_cam_preset_prev_down() -> bool:
	return (
		_is_joy_button_down(JOY_BUTTON_DPAD_LEFT)
		or _is_key_down(KEY_Z)
	)


func _read_cam_left_down() -> bool:
	return _is_key_down(KEY_LEFT) or _get_joy_axis_val(JOY_AXIS_RIGHT_X) <= -0.55


func _read_cam_right_down() -> bool:
	return _is_key_down(KEY_RIGHT) or _get_joy_axis_val(JOY_AXIS_RIGHT_X) >= 0.55


func _read_cam_up_down() -> bool:
	return _is_key_down(KEY_UP) or _get_joy_axis_val(JOY_AXIS_RIGHT_Y) <= -0.55


func _read_cam_down_down() -> bool:
	return _is_key_down(KEY_DOWN) or _get_joy_axis_val(JOY_AXIS_RIGHT_Y) >= 0.55


func _is_joy_button_down(btn: JoyButton) -> bool:
	if _simulated_buttons.get(btn, false):
		return true
	if _ignore_hardware_inputs:
		return false
	var joypads := Input.get_connected_joypads()
	if joypads.is_empty():
		return Input.is_joy_button_pressed(0, btn)
	for dev in joypads:
		if Input.is_joy_button_pressed(dev, btn):
			return true
	return false


func _get_joy_axis_val(axis: JoyAxis) -> float:
	if _simulated_axes.has(axis):
		return float(_simulated_axes[axis])
	if _ignore_hardware_inputs:
		return 0.0
	var joypads := Input.get_connected_joypads()
	if joypads.is_empty():
		return Input.get_joy_axis(0, axis)
	var max_val: float = 0.0
	for dev in joypads:
		var v := Input.get_joy_axis(dev, axis)
		if absf(v) > absf(max_val):
			max_val = v
	return max_val
