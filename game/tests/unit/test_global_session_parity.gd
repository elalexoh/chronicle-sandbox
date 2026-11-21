extends GutTestLite
## Suite de pruebas para paridad de sesión global y configuración base entre el HUB y otros mapas (Spec 96).


func before_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func after_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func test_unified_base_move_speed_is_4_5() -> void:
	var loco_cfg := PlayerLocomotionConfig.new()
	assert_almost_eq(loco_cfg.move_speed, 4.5, 0.001, "PlayerLocomotionConfig base debe ser 4.5 m/s")
	assert_almost_eq(loco_cfg.target_jump_height, 1.20, 0.001, "target_jump_height base debe ser 1.20 m")

	var player := GodotPlayerController.new()
	player.setup(null, 1.4, 0.35)
	assert_almost_eq(player.move_speed, 4.5, 0.001, "GodotPlayerController base debe ser 4.5 m/s")
	assert_almost_eq(player.get_locomotion_config().move_speed, 4.5, 0.001, "LocomotionConfig del controlador debe ser 4.5 m/s")
	player.free()


func test_hub_to_tutorial_preserves_pixel_scale_2x_and_speed() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return

	var hub_scene := load("res://levels/hub/hub_level.tscn") as PackedScene
	var hub := hub_scene.instantiate() as CentralHubLevel
	tree.root.add_child(hub)

	assert_eq(hub.get_current_pixel_scale(), 2, "HUB debe iniciar con escala de pixelado 2x")
	assert_eq(PlayerSessionCore.get_active_pixel_scale(), 2, "Sesión global debe permanecer en 2x")
	assert_almost_eq(hub.get_player().move_speed, 4.5, 0.001, "Jugador en HUB debe tener move_speed = 4.5")

	tree.root.remove_child(hub)
	hub.clean_up()
	hub.free()

	var tut_scene := load("res://levels/tutorial/tutorial_level.tscn") as PackedScene
	var tut := tut_scene.instantiate() as TutorialLevel
	tree.root.add_child(tut)

	assert_eq(tut.get_current_pixel_scale(), 2, "Tutorial Stage 1 debe mantener escala 2x (no saltar a 3x)")
	assert_eq(PlayerSessionCore.get_active_pixel_scale(), 2, "Sesión global debe mantenerse en 2x tras entrar al Tutorial")
	assert_almost_eq(tut.get_player().move_speed, 4.5, 0.001, "Jugador en Stage 1 debe tener move_speed = 4.5")

	tree.root.remove_child(tut)
	tut.clean_up()
	tut.free()


func test_start_menu_preferences_persist_from_hub_to_tutorial() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return

	PlayerSessionCore.set_free_360_movement(false)
	PlayerSessionCore.set_smooth_character_turn(false)
	PlayerSessionCore.set_stepped_15fps(false)
	PlayerSessionCore.set_active_pixel_scale(4)

	var tut_scene := load("res://levels/tutorial/tutorial_level.tscn") as PackedScene
	var tut := tut_scene.instantiate() as TutorialLevel
	tree.root.add_child(tut)

	var menu := tut.get_start_menu_core()
	assert_false(menu.is_free_360_movement_enabled(), "Tutorial debe heredar 8 Direcciones desde PlayerSessionCore")
	assert_false(menu.is_smooth_character_turn_enabled(), "Tutorial debe heredar Giro Instantáneo desde PlayerSessionCore")
	assert_false(menu.is_stepped_15fps_enabled(), "Tutorial debe heredar 60 FPS desde PlayerSessionCore")
	assert_eq(tut.get_current_pixel_scale(), 4, "Tutorial debe heredar escala de pixelado 4x")
	assert_true(tut.get_player().get_locomotion_config().quantize_8_directions, "Locomoción debe aplicar 8 Direcciones")

	tree.root.remove_child(tut)
	tut.clean_up()
	tut.free()


func test_forest_override_global_settings_isolated() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return

	PlayerSessionCore.set_active_pixel_scale(2)

	var forest_scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest_default := forest_scene.instantiate() as ForestLevel
	forest_default.override_global_settings = false
	tree.root.add_child(forest_default)

	assert_eq(forest_default.get_current_scale(), 2, "ForestLevel sin override debe heredar pixelado 2x")
	assert_almost_eq(forest_default.get_player().move_speed, 4.5, 0.001, "ForestLevel sin override debe usar 4.5 m/s")

	tree.root.remove_child(forest_default)
	forest_default.free()

	var forest_override := forest_scene.instantiate() as ForestLevel
	forest_override.override_global_settings = true
	forest_override.pixel_scale = ForestLevel.PixelScaleChoice.SCALE_4X
	forest_override.player_move_speed = 6.0
	tree.root.add_child(forest_override)

	assert_eq(forest_override.get_current_scale(), 4, "ForestLevel con override=true debe aplicar su escala local 4x")
	assert_almost_eq(forest_override.get_player().move_speed, 6.0, 0.001, "ForestLevel con override=true debe aplicar su move_speed local 6.0")
	assert_eq(PlayerSessionCore.get_active_pixel_scale(), 2, "Override local NO debe contaminar PlayerSessionCore")

	tree.root.remove_child(forest_override)
	forest_override.free()
