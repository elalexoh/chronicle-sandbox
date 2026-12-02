class_name TestDpadCameraShortcuts
extends GutTestLite
## Pruebas unitarias para atajos de control D-Pad de presets de cámara y desacoplamiento de locomoción.


func test_gamepad_dpad_decoupled_from_movement() -> void:
	var input_adapter := GodotPlayerInputAdapter.new()
	input_adapter.clear_simulated_inputs()

	# 1. Pulsar D-Pad Right no debe generar vector de movimiento
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_RIGHT, true)
	var move_vec := input_adapter.get_dpad_vector()
	assert_almost_eq(move_vec.x, 0.0, 0.001, "D-Pad Right no debe generar movimiento horizontal")
	assert_almost_eq(move_vec.y, 0.0, 0.001, "D-Pad Right no debe generar movimiento vertical")

	# 2. Pulsar D-Pad Up / Down / Left tampoco genera movimiento
	input_adapter.clear_simulated_inputs()
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_UP, true)
	move_vec = input_adapter.get_dpad_vector()
	assert_almost_eq(move_vec.y, 0.0, 0.001, "D-Pad Up no debe generar movimiento")

	input_adapter.clear_simulated_inputs()
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_DOWN, true)
	move_vec = input_adapter.get_dpad_vector()
	assert_almost_eq(move_vec.y, 0.0, 0.001, "D-Pad Down no debe generar movimiento")

	input_adapter.clear_simulated_inputs()
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_LEFT, true)
	move_vec = input_adapter.get_dpad_vector()
	assert_almost_eq(move_vec.x, 0.0, 0.001, "D-Pad Left no debe generar movimiento")

	# 3. Stick izquierdo sigue moviendo al personaje en Gamepad
	input_adapter.clear_simulated_inputs()
	input_adapter.set_simulated_axis(JOY_AXIS_LEFT_X, 0.8)
	input_adapter.set_simulated_axis(JOY_AXIS_LEFT_Y, -0.6)
	move_vec = input_adapter.get_dpad_vector()
	assert_almost_eq(move_vec.x, 0.8, 0.001, "Stick X analógico debe mover al personaje")
	assert_almost_eq(move_vec.y, -0.6, 0.001, "Stick Y analógico debe mover al personaje")


func test_keyboard_movement_preserved() -> void:
	var input_adapter := GodotPlayerInputAdapter.new()
	input_adapter.clear_simulated_inputs()

	# WASD
	input_adapter.set_simulated_key(KEY_D, true)
	var move_vec := input_adapter.get_dpad_vector()
	assert_almost_eq(move_vec.x, 1.0, 0.001, "Tecla D genera movimiento hacia la derecha")

	input_adapter.clear_simulated_inputs()
	input_adapter.set_simulated_key(KEY_W, true)
	move_vec = input_adapter.get_dpad_vector()
	assert_almost_eq(move_vec.y, -1.0, 0.001, "Tecla W genera movimiento hacia arriba")


func test_camera_preset_shortcuts_edge_detection() -> void:
	var input_adapter := GodotPlayerInputAdapter.new()
	input_adapter.clear_simulated_inputs()

	# 1. Gamepad: D-Pad Right avanza preset
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_RIGHT, true)
	input_adapter.poll_frame()
	assert_true(input_adapter.is_camera_preset_next_just_pressed(), "Frame 1: D-Pad Right debe reportar next just pressed")
	assert_false(input_adapter.is_camera_preset_prev_just_pressed(), "Frame 1: Prev debe ser false")

	# Frame 2: Manteniendo el botón, just_pressed debe ser false
	input_adapter.poll_frame()
	assert_false(input_adapter.is_camera_preset_next_just_pressed(), "Frame 2: Mantener D-Pad Right no re-dispara just pressed")

	# Soltar
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_RIGHT, false)
	input_adapter.poll_frame()
	assert_false(input_adapter.is_camera_preset_next_just_pressed(), "Frame 3: Soltar D-Pad Right")

	# 2. Gamepad: D-Pad Left retrocede preset
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_LEFT, true)
	input_adapter.poll_frame()
	assert_true(input_adapter.is_camera_preset_prev_just_pressed(), "D-Pad Left debe reportar prev just pressed")

	# 3. Teclado: Key X (Next) y Key Z (Prev) sin colisionar con cambio de personaje (Key C)
	input_adapter.clear_simulated_inputs()
	input_adapter.poll_frame()

	input_adapter.set_simulated_key(KEY_X, true)
	input_adapter.poll_frame()
	assert_true(input_adapter.is_camera_preset_next_just_pressed(), "Key X debe reportar next just pressed")
	assert_false(input_adapter.is_switch_party_just_pressed(), "Key X no debe disparar cambio de personaje")

	input_adapter.clear_simulated_inputs()
	input_adapter.poll_frame()

	input_adapter.set_simulated_key(KEY_Z, true)
	input_adapter.poll_frame()
	assert_true(input_adapter.is_camera_preset_prev_just_pressed(), "Key Z debe reportar prev just pressed")
	assert_false(input_adapter.is_switch_party_just_pressed(), "Key Z no debe disparar cambio de personaje")


func test_menu_navigation_with_dpad_preserved() -> void:
	var input_adapter := GodotPlayerInputAdapter.new()
	input_adapter.clear_simulated_inputs()

	# D-Pad Up navega menú hacia arriba
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_UP, true)
	input_adapter.poll_frame()
	assert_true(input_adapter.is_menu_up_just_pressed(), "D-Pad Up debe activar navegación de menú arriba")

	# D-Pad Down navega menú hacia abajo
	input_adapter.clear_simulated_inputs()
	input_adapter.poll_frame()
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_DOWN, true)
	input_adapter.poll_frame()
	assert_true(input_adapter.is_menu_down_just_pressed(), "D-Pad Down debe activar navegación de menú abajo")

	# D-Pad Left navega/ajusta menú izquierda
	input_adapter.clear_simulated_inputs()
	input_adapter.poll_frame()
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_LEFT, true)
	input_adapter.poll_frame()
	assert_true(input_adapter.is_menu_left_just_pressed(), "D-Pad Left debe activar navegación de menú izquierda")

	# D-Pad Right navega/ajusta menú derecha
	input_adapter.clear_simulated_inputs()
	input_adapter.poll_frame()
	input_adapter.set_simulated_button(JOY_BUTTON_DPAD_RIGHT, true)
	input_adapter.poll_frame()
	assert_true(input_adapter.is_menu_right_just_pressed(), "D-Pad Right debe activar navegación de menú derecha")


func test_fake_player_input_camera_preset_contract() -> void:
	var fake := FakePlayerInput.new()
	assert_false(fake.is_camera_preset_next_just_pressed(), "Inicialmente next es false")
	assert_false(fake.is_camera_preset_prev_just_pressed(), "Inicialmente prev es false")

	fake.camera_preset_next_just_pressed = true
	assert_true(fake.is_camera_preset_next_just_pressed(), "Debe reflejar camera_preset_next_just_pressed")

	fake.camera_preset_prev_just_pressed = true
	assert_true(fake.is_camera_preset_prev_just_pressed(), "Debe reflejar camera_preset_prev_just_pressed")


func test_forest_level_camera_preset_shortcut_cycling() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	assert_eq(forest.camera_preset, FollowCameraConfig.Preset.DEFAULT, "Preset inicial debe ser DEFAULT")

	# Ciclar hacia adelante (+1) -> PANORAMIC
	var next_p := forest.cycle_camera_preset(1)
	assert_eq(next_p, FollowCameraConfig.Preset.PANORAMIC, "Primer ciclo debe avanzar a PANORAMIC")
	assert_eq(forest.camera_preset, FollowCameraConfig.Preset.PANORAMIC)

	# Ciclar hacia adelante (+1) -> ACTION
	next_p = forest.cycle_camera_preset(1)
	assert_eq(next_p, FollowCameraConfig.Preset.ACTION, "Segundo ciclo debe avanzar a ACTION")

	# Ciclar hacia atrás (-1) -> PANORAMIC
	next_p = forest.cycle_camera_preset(-1)
	assert_eq(next_p, FollowCameraConfig.Preset.PANORAMIC, "Retroceder debe volver a PANORAMIC")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


func test_hub_town_prototype_camera_preset_cycling() -> void:
	var path := "res://levels/hub_town_prototype/hub_town_prototype.tscn"
	var scene := load(path) as PackedScene
	var lvl := scene.instantiate()
	lvl._ready()

	var next_p = lvl.cycle_camera_preset(1)
	assert_eq(next_p, FollowCameraConfig.Preset.PANORAMIC, "HubTownPrototype avanza a PANORAMIC")

	next_p = lvl.cycle_camera_preset(-1)
	assert_eq(next_p, FollowCameraConfig.Preset.DEFAULT, "HubTownPrototype retrocede a DEFAULT")

	lvl.free()
