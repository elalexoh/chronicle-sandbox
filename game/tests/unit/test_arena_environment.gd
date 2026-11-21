extends GutTestLite
## Suite de pruebas unitarias para ArenaLayoutConfig y ArenaDirector (T08, T09).

var _config: ArenaLayoutConfig
var _fake_builder: FakeArenaBuilder
var _fake_clock: FakeClock
var _director: ArenaDirector


func before_each() -> void:
	_config = ArenaLayoutConfig.new()
	_config.apply_stage_definition(StageDefinitionBuilder.legacy_arena_stage(), false)
	_fake_builder = FakeArenaBuilder.new()
	_fake_clock = FakeClock.new(1000)
	_director = ArenaDirector.new(_config, _fake_builder, _fake_clock)


func test_layout_config_bounds_validation_and_clamping() -> void:
	## Stage 1 tiene suelo 13x11 centrado en (0, -0.25, 0) -> x: -6.5..6.5, z: -5.5..5.5
	assert_eq(_config.floor_size, Vector3(13.0, 0.5, 11.0), "El suelo del Stage 1 debe ser 13x11m")
	assert_true(_config.is_within_bounds(Vector3(0.0, 0.0, 0.0)), "El centro debe estar dentro de los límites")
	assert_true(_config.is_within_bounds(Vector3(6.0, 0.0, -5.0)), "Cerca del borde debe ser válido")
	assert_false(_config.is_within_bounds(Vector3(7.5, 0.0, 0.0)), "Fuera de X (>6.5m) debe ser inválido")
	assert_false(_config.is_within_bounds(Vector3(0.0, 0.0, -6.5)), "Fuera de Z (<-5.5m) debe ser inválido")

	var clamped := _config.clamp_to_bounds(Vector3(25.0, -3.0, -18.0), 0.5)
	assert_eq(clamped, Vector3(6.0, 0.0, -5.0), "clamp_to_bounds debe restringir al margen seguro sobre el suelo")

	## Validar colisionadores de muros de Stage 1 (6 muros perimetrales + 1 blocker norte cerrado)
	assert_eq(_config.get_wall_colliders().size(), 7, "Stage 1 genera 6 muros de contorno + 1 blocker de reja norte cerrada")
	var inside_back_wall := Vector3(6.2, 0.0, 0.0) ## Muro este en x = 6.2
	var resolved := _config.resolve_wall_collisions(inside_back_wall, 0.42)
	assert_true(resolved.x < 6.0, "resolve_wall_collisions debe empujar fuera del muro lateral")


func test_director_builds_floor_three_elevation_blocks_spawn_and_camera() -> void:
	var ok := _director.build_arena()

	assert_true(ok, "build_arena() debe retornar true")
	assert_true(_director.is_built(), "El director debe marcarse como construido")
	assert_eq(_fake_builder.clear_calls_count, 1, "Debe limpiar la arena antes de construir")
	assert_true(_fake_builder.floor_built, "Debe construir el suelo principal")
	assert_eq(_fake_builder.floor_size, Vector3(13.0, 0.5, 11.0), "Dimensiones del suelo deben ser 13x11")

	assert_eq(_fake_builder.blocks_built.size(), 3, "Debe construir los 3 escalones de elevación del Stage 1")
	assert_eq(_fake_builder.walls_built.size(), 7, "Debe construir los 7 muros/bloqueadores del Stage 1")

	assert_true(_fake_builder.spawn_built, "Debe construir la cápsula de spawn")
	assert_eq(_fake_builder.spawn_position, Vector3(0.0, 0.0, 3.8), "Debe usar el spawn de entrada del Stage 1 (0, 0, 3.8)")
	assert_true(_fake_builder.camera_configured, "Debe configurar la cámara")
	assert_eq(_fake_builder.camera_fov, 34.0, "El FOV de la cámara debe ser 34 grados RoF")


func test_director_rebuild_level_clears_geometry_without_recreating_player() -> void:
	_director.build_arena()
	assert_eq(_fake_builder.clear_calls_count, 1)

	## Simular cambio al Stage 2 (Combate, sin escalones de elevación)
	_config.apply_stage_definition(StageDefinitionBuilder.tutorial_stage(1), false)
	var ok := _director.rebuild_level()

	assert_true(ok, "rebuild_level() retorna true")
	assert_eq(_fake_builder.clear_level_calls_count, 1, "Llama a clear_level() para no borrar al jugador")
	assert_eq(_fake_builder.blocks_built.size(), 0, "Stage 2 no tiene escalones de elevación")
	assert_eq(_fake_builder.clear_calls_count, 1, "clear_arena() no fue llamado de nuevo")


func test_director_clamps_out_of_bounds_spawn_before_building() -> void:
	_config.spawn_position = Vector3(50.0, -2.0, -40.0)

	var ok := _director.build_arena()

	assert_true(ok, "build_arena() debe completarse reajustando el spawn")
	assert_true(
		_config.is_within_bounds(_fake_builder.spawn_position, _config.spawn_capsule_radius),
		"La posición de spawn enviada al builder debe estar dentro de los límites"
	)
	assert_eq(_fake_builder.spawn_position, Vector3(6.1, 0.0, -5.1), "Debe aplicar clamp con el radio de la cápsula")


func test_director_updates_debug_hud_with_arena_metrics() -> void:
	_director.build_arena()
	_fake_clock.advance_msec(2500)

	var hud_text := _director.refresh_debug_hud(120)

	assert_true(hud_text.contains("STAGE 1/5"), "El HUD debe incluir el título del Stage")
	assert_true(hud_text.contains("13x11m"), "El HUD debe incluir las dimensiones del suelo")
	assert_true(hud_text.contains("Escalones: 3"), "El HUD debe mostrar los 3 escalones")
	assert_true(hud_text.contains("FPS: 120"), "El HUD debe mostrar los FPS")
	assert_true(hud_text.contains("2.5s"), "El HUD debe mostrar el tiempo activo calculado con FakeClock")
	assert_eq(_fake_builder.last_hud_text, hud_text, "El builder debe haber recibido el texto actualizado")


func test_director_fails_gracefully_with_null_dependencies() -> void:
	var invalid_director := ArenaDirector.new(null, _fake_builder, _fake_clock)

	var ok := invalid_director.build_arena()

	assert_false(ok, "build_arena() debe retornar false si falta la configuración")
	assert_false(invalid_director.is_built(), "No debe marcarse como construido")
	assert_eq(invalid_director.refresh_debug_hud(60), "", "refresh_debug_hud sin construir debe retornar cadena vacía")
