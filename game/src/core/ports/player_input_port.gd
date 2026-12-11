class_name PlayerInputPort
extends RefCounted
## Contrato/Puerto que abstrae el esquema de controles 1:1 de Nintendo DS para FFCC: Ring of Fates.
## Cruceta digital (D-Pad) + Botones B (Salto), A (Ataque), X (Lift/Throw), Y (Target Ring), L y R.


func get_dpad_vector() -> Vector2:
	return Vector2.ZERO


func is_button_b_just_pressed() -> bool:
	return false


func is_button_a_just_pressed() -> bool:
	return false


func is_button_a_held() -> bool:
	return false


func is_button_x_just_pressed() -> bool:
	return false


func is_button_x_held() -> bool:
	return false


func is_button_y_held() -> bool:
	return false


func is_button_l_held() -> bool:
	return false


func is_button_l_just_pressed() -> bool:
	return false


func is_button_r_held() -> bool:
	return false


func is_button_r_just_pressed() -> bool:
	return false


func is_button_start_just_pressed() -> bool:
	return false


func is_menu_up_just_pressed() -> bool:
	return false


func is_menu_down_just_pressed() -> bool:
	return false


func is_menu_left_just_pressed() -> bool:
	return false


func is_menu_right_just_pressed() -> bool:
	return false


func is_menu_confirm_just_pressed() -> bool:
	return false


func is_menu_cancel_just_pressed() -> bool:
	return false


func get_camera_snap_step_vector() -> Vector2i:
	return Vector2i.ZERO


func is_camera_preset_next_just_pressed() -> bool:
	return false


func is_camera_preset_prev_just_pressed() -> bool:
	return false


func is_switch_party_just_pressed() -> bool:
	return false


func is_dash_just_pressed() -> bool:
	return false


func is_dash_held() -> bool:
	return false
