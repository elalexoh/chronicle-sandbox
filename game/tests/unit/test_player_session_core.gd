class_name TestPlayerSessionCore
extends GutTestLite
## Pruebas unitarias para PlayerSessionCore (Persistencia global de modelo y perfil entre escenas).


func before_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func after_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func test_catalog_has_expected_models() -> void:
	var catalog := PlayerSessionCore.get_catalog()
	assert_eq(catalog.size(), 4, "El catálogo debe contener exactamente 4 modelos válidos")
	assert_eq(catalog[0]["id"], "durazno", "El modelo inicial debe ser durazno")
	assert_eq(catalog[1]["id"], "cubito", "El segundo modelo debe ser cubito")
	assert_eq(catalog[2]["id"], "annia", "El tercer modelo debe ser annia")
	assert_eq(catalog[3]["id"], "orc", "El cuarto modelo debe ser orc")

	for entry in catalog:
		assert_ne(entry["id"], "clavat_knight", "Caballero Clavat no debe estar en el catálogo")
		assert_ne(entry["id"], "skeleton", "Guerrero Esqueleto no debe estar en el catálogo")


func test_default_session_state() -> void:
	assert_eq(PlayerSessionCore.get_active_model_index(), 0, "Índice inicial debe ser 0")
	assert_eq(PlayerSessionCore.get_active_model_name(), "Durazno", "Nombre inicial debe ser Durazno")
	assert_eq(PlayerSessionCore.get_active_model_path(), PlayerSessionCore.DEFAULT_MODEL_PATH)
	assert_eq(PlayerSessionCore.get_active_pixel_scale(), 2, "Escala pixel inicial debe ser 2")
	assert_eq(PlayerSessionCore.get_active_camera_preset(), FollowCameraConfig.Preset.DEFAULT, "Preset cámara inicial debe ser DEFAULT")


func test_cycle_model_forward_and_backward() -> void:
	var catalog := PlayerSessionCore.get_catalog()
	var total: int = catalog.size()

	# Avanzar +1
	var next_entry := PlayerSessionCore.cycle_model(1)
	assert_eq(PlayerSessionCore.get_active_model_index(), 1, "Debe avanzar al índice 1")
	assert_eq(next_entry["id"], catalog[1]["id"])
	assert_eq(PlayerSessionCore.get_active_model_path(), catalog[1]["path"])

	# Retroceder -1
	var prev_entry := PlayerSessionCore.cycle_model(-1)
	assert_eq(PlayerSessionCore.get_active_model_index(), 0, "Debe retornar al índice 0")
	assert_eq(prev_entry["id"], catalog[0]["id"])

	# Retroceder desde 0 debe dar la vuelta al último
	var wrap_entry := PlayerSessionCore.cycle_model(-1)
	assert_eq(PlayerSessionCore.get_active_model_index(), total - 1, "Debe ciclar al último modelo")
	assert_eq(wrap_entry["id"], catalog[total - 1]["id"])


func test_set_active_model_by_path() -> void:
	var catalog := PlayerSessionCore.get_catalog()
	var target_path: String = str(catalog[2]["path"])
	var success := PlayerSessionCore.set_active_model_by_path(target_path)
	assert_true(success, "Debe encontrar el path en el catálogo")
	assert_eq(PlayerSessionCore.get_active_model_index(), 2, "Debe sincronizar el índice con la posición en el catálogo")
	assert_eq(PlayerSessionCore.get_active_model_path(), target_path)


func test_pixel_scale_and_camera_preset_persistence() -> void:
	PlayerSessionCore.set_active_pixel_scale(4)
	assert_eq(PlayerSessionCore.get_active_pixel_scale(), 4, "Debe persistir escala 4")

	PlayerSessionCore.set_active_camera_preset(FollowCameraConfig.Preset.PANORAMIC)
	assert_eq(PlayerSessionCore.get_active_camera_preset(), FollowCameraConfig.Preset.PANORAMIC, "Debe persistir preset PANORAMIC")


func test_start_menu_preferences_sync_and_apply() -> void:
	var menu_a := StartMenuCore.new()
	menu_a._free_360_movement = false
	menu_a._camera_relative_axes = false
	menu_a._smooth_character_turn = false
	menu_a._stepped_15fps = false
	menu_a._show_debug_hitbox = true
	menu_a._show_debug_telemetry = true

	PlayerSessionCore.sync_from_start_menu(menu_a)
	PlayerSessionCore.set_glyph_visibility_mode(2)

	var menu_b := StartMenuCore.new()
	PlayerSessionCore.apply_to_start_menu(menu_b)

	assert_false(menu_b.is_free_360_movement_enabled(), "Debe persistir modo 8 direcciones")
	assert_false(menu_b.is_camera_relative_axes_enabled(), "Debe persistir camera_relative_axes")
	assert_false(menu_b.is_smooth_character_turn_enabled(), "Debe persistir giro instantáneo")
	assert_false(menu_b.is_stepped_15fps_enabled(), "Debe persistir animación 60 FPS")
	assert_true(menu_b.is_showing_debug_hitbox(), "Debe persistir hitbox debug")
	assert_true(menu_b.is_showing_debug_telemetry(), "Debe persistir telemetría debug")
	assert_eq(PlayerSessionCore.get_glyph_visibility_mode(), 2, "Debe persistir modo de glifo")

	PlayerSessionCore.reset_to_defaults()
	assert_true(PlayerSessionCore.get_free_360_movement(), "reset_to_defaults debe restaurar 360°")
	assert_true(PlayerSessionCore.get_stepped_15fps(), "reset_to_defaults debe restaurar 15 FPS")
	assert_eq(PlayerSessionCore.get_glyph_visibility_mode(), 3, "reset_to_defaults debe restaurar glifo estándar (3)")
