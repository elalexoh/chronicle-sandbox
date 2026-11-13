class_name GodotPlayerInputAdapter
extends PlayerInputPort
## Adaptador de entrada que traduce Teclado y Gamepad al esquema 1:1 de Nintendo DS (Ring of Fates):
## - Cruceta (D-Pad): WASD / Flechas / D-Pad de mando / Stick izquierdo
## - Botón B (Saltar): Espacio / X / Botón Sur del mando (A en Xbox, Cruz en PS)
## - Botón A (Atacar): J / Z / K / Enter / Clic Izquierdo / Botón Este del mando (B en Xbox, Círculo en PS)
## - Botón X (Levantar/Lanzar): I / Botón Norte del mando (Y en Xbox, Triángulo en PS)
## - Botón Y (Target Ring Hold): Shift / U / Botón Oeste del mando (X en Xbox, Cuadrado en PS)
## - Botones L / R: Q / E / Bumpers LB / RB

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
var _curr_camera_snap_step: Vector2i = Vector2i.ZERO


func poll_frame() -> void:
	var b_down: bool = _read_button_b_down()
	var a_down: bool = _read_button_a_down()
	var x_down: bool = _read_button_x_down()
	var l_down: bool = is_button_l_held()
	var r_down: bool = is_button_r_held()
	var start_down: bool = _read_button_start_down()
	var dpad: Vector2 = get_dpad_vector()
	var menu_up_down: bool = (dpad.y <= -0.45)
	var menu_down_down: bool = (dpad.y >= 0.45)
	var menu_left_down: bool = (dpad.x <= -0.45)
	var menu_right_down: bool = (dpad.x >= 0.45)

	var cam_left_down: bool = Input.is_physical_key_pressed(KEY_LEFT) or Input.get_joy_axis(0, JOY_AXIS_RIGHT_X) <= -0.55
	var cam_right_down: bool = Input.is_physical_key_pressed(KEY_RIGHT) or Input.get_joy_axis(0, JOY_AXIS_RIGHT_X) >= 0.55
	var cam_up_down: bool = Input.is_physical_key_pressed(KEY_UP) or Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y) <= -0.55
	var cam_down_down: bool = Input.is_physical_key_pressed(KEY_DOWN) or Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y) >= 0.55

	_curr_b_just_pressed = b_down and not _prev_b_down
	_curr_a_just_pressed = a_down and not _prev_a_down
	_curr_x_just_pressed = x_down and not _prev_x_down
	_curr_l_just_pressed = l_down and not _prev_l_down
	_curr_r_just_pressed = r_down and not _prev_r_down
	_curr_start_just_pressed = start_down and not _prev_start_down
	_curr_menu_up_just_pressed = menu_up_down and not _prev_menu_up_down
	_curr_menu_down_just_pressed = menu_down_down and not _prev_menu_down_down
	_curr_menu_left_just_pressed = menu_left_down and not _prev_menu_left_down
	_curr_menu_right_just_pressed = menu_right_down and not _prev_menu_right_down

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
	_prev_cam_left_down = cam_left_down
	_prev_cam_right_down = cam_right_down
	_prev_cam_up_down = cam_up_down
	_prev_cam_down_down = cam_down_down


func get_dpad_vector() -> Vector2:
	var x: float = 0.0
	var y: float = 0.0

	if Input.is_physical_key_pressed(KEY_D) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		x += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		x -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN):
		y += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP):
		y -= 1.0

	var digital_vec := Vector2(x, y)
	if digital_vec.length_squared() > 0.01:
		return digital_vec

	var stick_vec := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	)
	return stick_vec


func is_button_b_just_pressed() -> bool:
	return _curr_b_just_pressed


func is_button_a_just_pressed() -> bool:
	return _curr_a_just_pressed


func is_button_a_held() -> bool:
	return _prev_a_down


func is_button_x_just_pressed() -> bool:
	return _curr_x_just_pressed


func is_button_y_held() -> bool:
	return (
		Input.is_physical_key_pressed(KEY_SHIFT)
		or Input.is_physical_key_pressed(KEY_U)
		or Input.is_physical_key_pressed(KEY_Y)
		or Input.is_joy_button_pressed(0, JOY_BUTTON_X)
	)


func is_button_l_held() -> bool:
	return (
		Input.is_physical_key_pressed(KEY_Q)
		or Input.is_physical_key_pressed(KEY_TAB)
		or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER)
	)


func is_button_l_just_pressed() -> bool:
	return _curr_l_just_pressed


func is_button_r_held() -> bool:
	return (
		Input.is_physical_key_pressed(KEY_E)
		or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)
	)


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


func get_camera_snap_step_vector() -> Vector2i:
	return _curr_camera_snap_step


func _read_button_start_down() -> bool:
	return (
		Input.is_physical_key_pressed(KEY_ESCAPE)
		or Input.is_physical_key_pressed(KEY_P)
		or Input.is_joy_button_pressed(0, JOY_BUTTON_START)
		or Input.is_joy_button_pressed(0, JOY_BUTTON_BACK)
	)


func _read_button_b_down() -> bool:
	return (
		Input.is_physical_key_pressed(KEY_SPACE)
		or Input.is_physical_key_pressed(KEY_X)
		or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	)


func _read_button_a_down() -> bool:
	return (
		Input.is_physical_key_pressed(KEY_J)
		or Input.is_physical_key_pressed(KEY_Z)
		or Input.is_physical_key_pressed(KEY_K)
		or Input.is_physical_key_pressed(KEY_ENTER)
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	)


func _read_button_x_down() -> bool:
	return (
		Input.is_physical_key_pressed(KEY_I)
		or Input.is_physical_key_pressed(KEY_C)
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		or Input.is_joy_button_pressed(0, JOY_BUTTON_Y)
	)
