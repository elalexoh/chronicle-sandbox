extends GutTestLite
## Suite de pruebas unitarias para Sincronización de Collider de Salto y Recuperación de Aterrizaje (Spec 93).


func test_airborne_descent_keeps_tuck_active_without_premature_restore() -> void:
	var cfg := PlayerLocomotionConfig.new()
	var input := FakePlayerInput.new()
	var core := PlayerLocomotionCore.new(cfg, input)

	# Simula descenso a 0.30m y 0.10m sobre el suelo (antes se restauraba a <= 0.36m).
	for dist in [0.35, 0.22, 0.10]:
		var res: Dictionary = core.compute_dynamic_collider_step(
			true,
			0.22,
			1.40,
			0.22,
			false,
			dist,
			0.0,
			true,
			true,
			true
		)
		assert_almost_eq(
			float(res["target_tuck"]),
			0.22,
			0.0001,
			"En el aire a %.2fm sobre el suelo el tuck debe mantenerse en 0.22m sin restauración anticipada" % dist
		)
		assert_almost_eq(
			float(res["y_compensation"]),
			0.0,
			0.0001,
			"En el aire no debe aplicarse compensación vertical"
		)


func test_landing_on_floor_or_blocks_restores_tuck_and_compensates_y() -> void:
	var cfg := PlayerLocomotionConfig.new()
	var input := FakePlayerInput.new()
	var core := PlayerLocomotionCore.new(cfg, input)

	# Aterrizaje con cápsula encogida en suelo plano (0.0) y bloques (1.0, 2.0, 3.0)
	for ground_y in [0.0, 1.0, 2.0, 3.0]:
		var contact_y: float = ground_y - 0.22
		var res: Dictionary = core.compute_dynamic_collider_step(
			true,
			0.22,
			1.40,
			0.22,
			true,
			contact_y,
			ground_y,
			true,
			true,
			true
		)
		assert_almost_eq(float(res["target_tuck"]), 0.0, 0.0001, "Al tocar el suelo el tuck debe restaurarse a 0.0")
		assert_almost_eq(
			float(res["y_compensation"]),
			0.22,
			0.0001,
			"Al aterrizar en ground_y=%.1f debe compensar +0.22m para alinear los pies con la superficie" % ground_y
		)


func test_landing_when_already_at_ground_y_does_not_bounce_upward() -> void:
	var cfg := PlayerLocomotionConfig.new()
	var input := FakePlayerInput.new()
	var core := PlayerLocomotionCore.new(cfg, input)

	var res: Dictionary = core.compute_dynamic_collider_step(
		true,
		0.22,
		1.40,
		0.22,
		true,
		1.0,
		1.0,
		true,
		true,
		true
	)
	assert_almost_eq(float(res["target_tuck"]), 0.0, 0.0001, "El tuck debe volver a 0.0")
	assert_almost_eq(float(res["y_compensation"]), 0.0, 0.0001, "Si ya está en ground_y no debe empujar hacia arriba")


func test_dynamic_collider_disabled_always_returns_zero() -> void:
	var cfg := PlayerLocomotionConfig.new()
	var input := FakePlayerInput.new()
	var core := PlayerLocomotionCore.new(cfg, input)

	var air_res: Dictionary = core.compute_dynamic_collider_step(false, 0.22, 1.40, 0.0, false, 0.5, 0.0, true, true, true)
	assert_almost_eq(float(air_res["target_tuck"]), 0.0, 0.0001, "Con dynamic_jump_collider=false en aire debe ser 0.0")
	assert_almost_eq(float(air_res["y_compensation"]), 0.0, 0.0001, "Con dynamic_jump_collider=false no debe compensar Y")


func test_player_controller_stays_in_jump_fall_during_descent_and_lands_only_on_floor() -> void:
	var player := GodotPlayerController.new()
	player.capsule_height = 1.40
	player.dynamic_jump_collider = true
	player.jump_collider_tuck = 0.22
	player.setup(null)

	var visual_core := player.get_visual_core()
	assert_not_null(visual_core, "CharacterVisualCore debe existir")

	# 1. En el suelo inicialmente
	player.set_force_floor_for_testing(true)
	player.step_physics(1.0 / 60.0, true)
	assert_eq(visual_core.get_current_state(), CharacterVisualConfig.STATE_IDLE, "Debe iniciar en IDLE")

	# 2. En descenso en el aire: debe seguir en JUMP_FALL con tuck = 0.22 y sin squash
	player.set_force_floor_for_testing(false)
	player.velocity = Vector3(0.0, -4.0, 0.0)
	player.position.y = 0.25
	player.step_physics(1.0 / 60.0, true)
	assert_almost_eq(player.get_current_collider_tuck(), 0.22, 0.001, "Durante el descenso aéreo debe conservar tuck = 0.22")
	assert_eq(visual_core.get_current_state(), CharacterVisualConfig.STATE_JUMP_FALL, "En descenso aéreo debe seguir en JUMP_FALL")

	# 3. Al tocar el suelo: restaura tuck a 0.0 y entra a LANDING
	player.set_force_floor_for_testing(true)
	player.velocity = Vector3(0.0, -4.0, 0.0)
	player.step_physics(1.0 / 60.0, true)
	assert_almost_eq(player.get_current_collider_tuck(), 0.0, 0.001, "Al tocar el suelo debe restaurar tuck a 0.0")
	assert_eq(visual_core.get_current_state(), CharacterVisualConfig.STATE_LANDING, "Solo al tocar el suelo debe disparar STATE_LANDING")

	player.free()


func test_player_character_scene_exposes_native_collision_shape_and_wide_tuck_range() -> void:
	var packed := load("res://src/scenes/player/player_character.tscn") as PackedScene
	assert_not_null(packed, "player_character.tscn debe cargar")
	var inst := packed.instantiate() as GodotPlayerController
	assert_not_null(inst, "La instancia debe ser GodotPlayerController")

	var col := inst.get_node_or_null("CollisionShape3D") as CollisionShape3D
	assert_not_null(col, "player_character.tscn debe exponer CollisionShape3D directamente en la escena")
	assert_true(col.shape is CapsuleShape3D, "CollisionShape3D debe tener CapsuleShape3D")

	inst.jump_collider_tuck = 0.60
	assert_almost_eq(inst.jump_collider_tuck, 0.60, 0.001, "jump_collider_tuck debe permitir valores hasta 0.80m")
	assert_true(inst.is_editor_jump_animation_name("Durazno_Jump"), "Debe detectar Durazno_Jump")
	assert_true(inst.is_editor_jump_animation_name("Annia_Jump"), "Debe detectar Annia_Jump")
	assert_true(inst.is_editor_jump_animation_name("Jump"), "Debe detectar Jump")
	assert_false(inst.is_editor_jump_animation_name("Durazno_Land"), "Durazno_Land no debe encoger la cápsula")
	assert_false(inst.is_editor_jump_animation_name("Durazno_Idle"), "Durazno_Idle no debe encoger la cápsula")
	inst.free()


func test_durazno_jump_and_land_feet_grounded_dynamically_to_idle_height() -> void:
	var player := GodotPlayerController.new()
	player.character_preset = GodotPlayerController.CharacterPreset.DURAZNO
	player.setup(null)

	var adapter := player.get_visual_adapter()
	var ap := adapter.get_animation_player()
	var model := adapter.get_model_instance()
	var skel := adapter._find_skeleton_recursive(model)
	assert_not_null(skel, "Skeleton3D de Durazno debe existir")

	var skel_to_pivot := adapter._compute_transform_to_pivot(skel)
	var idle_anim := ap.get_animation("Durazno_Idle")
	var jump_anim := ap.get_animation("Durazno_Jump")
	var land_anim := ap.get_animation("Durazno_Land")
	assert_not_null(idle_anim)
	assert_not_null(jump_anim)
	assert_not_null(land_anim)

	var idle_foot_y: float = adapter._compute_animation_min_foot_y(skel, idle_anim, 0.0, skel_to_pivot)
	var jump_start_y: float = adapter._compute_animation_min_foot_y(skel, jump_anim, 0.0, skel_to_pivot)
	var jump_end_y: float = adapter._compute_animation_min_foot_y(skel, jump_anim, jump_anim.length, skel_to_pivot)
	var jump_mid_y: float = adapter._compute_animation_min_foot_y(skel, jump_anim, jump_anim.length * 0.55, skel_to_pivot)

	assert_almost_eq(jump_start_y, idle_foot_y, 0.05, "Al iniciar Durazno_Jump los pies deben alinearse al suelo de Idle")
	assert_almost_eq(jump_end_y, idle_foot_y, 0.05, "Al terminar Durazno_Jump los pies deben regresar cerca del suelo de Idle")
	assert_true(jump_mid_y - idle_foot_y > 0.15, "En la parte media de Durazno_Jump las rodillas deben flexionarse en el aire")

	var land_min_y: float = 9999.0
	for i in range(9):
		var t: float = (land_anim.length * float(i)) / 8.0
		land_min_y = minf(land_min_y, adapter._compute_animation_min_foot_y(skel, land_anim, t, skel_to_pivot))
	assert_almost_eq(land_min_y, idle_foot_y, 0.05, "En Durazno_Land el apoyo mínimo debe coincidir con idle_foot_y")

	player.free()
