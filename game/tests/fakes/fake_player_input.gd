class_name FakePlayerInput
extends PlayerInputPort
## Doble de prueba (Fake) de PlayerInputPort para simular entradas de Nintendo DS en tests unitarios.

var dpad_vector: Vector2 = Vector2.ZERO
var button_b_just_pressed: bool = false
var button_a_just_pressed: bool = false
var button_a_held: bool = false
var button_x_just_pressed: bool = false
var button_y_held: bool = false
var button_l_held: bool = false
var button_l_just_pressed: bool = false
var button_r_held: bool = false
var button_r_just_pressed: bool = false
var button_start_just_pressed: bool = false
var menu_up_just_pressed: bool = false
var menu_down_just_pressed: bool = false
var menu_left_just_pressed: bool = false
var menu_right_just_pressed: bool = false
var menu_confirm_just_pressed: bool = false
var menu_cancel_just_pressed: bool = false
var camera_preset_next_just_pressed: bool = false
var camera_preset_prev_just_pressed: bool = false
var camera_snap_step_vector: Vector2i = Vector2i.ZERO
var dash_just_pressed: bool = false
var dash_held: bool = false


func get_dpad_vector() -> Vector2:
	return dpad_vector


func is_button_b_just_pressed() -> bool:
	return button_b_just_pressed


func is_button_a_just_pressed() -> bool:
	return button_a_just_pressed


func is_button_a_held() -> bool:
	return button_a_held or button_a_just_pressed


func is_button_x_just_pressed() -> bool:
	return button_x_just_pressed


func is_button_y_held() -> bool:
	return button_y_held


func is_button_l_held() -> bool:
	return button_l_held or button_l_just_pressed


func is_button_l_just_pressed() -> bool:
	return button_l_just_pressed


func is_button_r_held() -> bool:
	return button_r_held or button_r_just_pressed


func is_button_r_just_pressed() -> bool:
	return button_r_just_pressed


func is_button_start_just_pressed() -> bool:
	return button_start_just_pressed


func is_menu_up_just_pressed() -> bool:
	return menu_up_just_pressed


func is_menu_down_just_pressed() -> bool:
	return menu_down_just_pressed


func is_menu_left_just_pressed() -> bool:
	return menu_left_just_pressed


func is_menu_right_just_pressed() -> bool:
	return menu_right_just_pressed


func is_menu_confirm_just_pressed() -> bool:
	return menu_confirm_just_pressed or button_a_just_pressed


func is_menu_cancel_just_pressed() -> bool:
	return menu_cancel_just_pressed or button_b_just_pressed


func is_camera_preset_next_just_pressed() -> bool:
	return camera_preset_next_just_pressed


func is_camera_preset_prev_just_pressed() -> bool:
	return camera_preset_prev_just_pressed


func get_camera_snap_step_vector() -> Vector2i:
	return camera_snap_step_vector


func is_dash_just_pressed() -> bool:
	return dash_just_pressed


func is_dash_held() -> bool:
	return dash_held or dash_just_pressed
