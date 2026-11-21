extends GutTestLite
## Suite de pruebas unitarias para Salto Métrico Cyclops (1 Unidad) y Colisión Dinámica In-Place (Spec 87).


func test_durazno_jump_animation_locks_hips_position_in_place() -> void:
	var player := GodotPlayerController.new()
	player.character_preset = GodotPlayerController.CharacterPreset.DURAZNO
	player.setup(null)

	var adapter := player.get_visual_adapter()
	assert_not_null(adapter, "El adaptador visual debe existir")
	var ap := adapter.get_animation_player()
	assert_not_null(ap, "Durazno debe contar con AnimationPlayer")
	assert_true(ap.has_animation("Durazno_Jump"), "Durazno debe tener el clip 'Durazno_Jump' registrado")

	var jump_anim := ap.get_animation("Durazno_Jump")
	assert_not_null(jump_anim, "El clip 'Durazno_Jump' no debe ser nulo")

	var found_hips_pos_track := false
	for t in range(jump_anim.get_track_count()):
		var track_path := String(jump_anim.track_get_path(t)).to_lower()
		var track_type := jump_anim.track_get_type(t)
		if track_type == Animation.TYPE_POSITION_3D and track_path.contains("hips"):
			found_hips_pos_track = true
			var key_count := jump_anim.track_get_key_count(t)
			assert_true(key_count > 0, "La pista de posición de Hips debe tener fotogramas")
			var base_pos: Vector3 = jump_anim.track_get_key_value(t, 0)
			for k in range(key_count):
				var pos_k: Vector3 = jump_anim.track_get_key_value(t, k)
				assert_almost_eq(
					pos_k.y,
					base_pos.y,
					0.0001,
					"El hueso Hips debe permanecer anclado in-place en Y para no desincronizarse del CollisionShape3D"
				)

	assert_true(found_hips_pos_track, "Debe haberse encontrado y sanitizado la pista TYPE_POSITION_3D de Hips en Durazno")
	player.free()


func test_cyclops_metric_jump_standard_and_kinematic_recalculation() -> void:
	var player := GodotPlayerController.new()
	player.setup(null)

	var core := player.get_locomotion_core()
	var cfg := player.get_locomotion_config()
	assert_true(player.use_metric_jump, "use_metric_jump debe estar activo por defecto")
	assert_almost_eq(player.target_jump_height, 1.20, 0.001, "La altura estándar de salto debe ser 1.20 m (1 Unidad Cyclops + 0.20 m holgura)")
	assert_almost_eq(player.jump_time_to_apex, 0.30, 0.001, "El tiempo al ápice por defecto debe ser 0.30 s")
	assert_almost_eq(cfg.jump_velocity, 8.0, 0.01, "jump_velocity para H=1.20m y T=0.30s debe ser 8.0 m/s")
	assert_almost_eq(cfg.gravity, 26.6667, 0.01, "gravity para H=1.20m y T=0.30s debe ser 26.67 m/s²")
	assert_almost_eq(core.get_max_jump_height(), 1.20, 0.005, "La altura máxima real alcanzada debe ser 1.20 m exactos (> 1.0 m de bloque Cyclops)")

	# Cambiar target_jump_height en el Inspector recalcula automáticamente jump_velocity y gravity
	player.target_jump_height = 1.50
	player.jump_time_to_apex = 0.25
	# v0 = 2 * 1.5 / 0.25 = 12.0 m/s ; g = 2 * 1.5 / 0.0625 = 48.0 m/s²
	assert_almost_eq(player.jump_velocity, 12.0, 0.01, "Modificar target_jump_height/jump_time_to_apex debe recalcular jump_velocity")
	assert_almost_eq(player.gravity, 48.0, 0.01, "Modificar target_jump_height/jump_time_to_apex debe recalcular gravity")
	assert_almost_eq(core.get_max_jump_height(), 1.50, 0.005, "El núcleo debe reflejar la nueva altura máxima de 1.50 m")

	player.free()


func test_dynamic_jump_collider_leg_tuck_in_air_and_restore_on_land() -> void:
	var player := GodotPlayerController.new()
	player.capsule_height = 1.40
	player.capsule_radius = 0.35
	player.dynamic_jump_collider = true
	player.jump_collider_tuck = 0.22
	player.setup(null)

	var col := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	assert_not_null(col, "Debe existir CollisionShape3D")
	var cap := col.shape as CapsuleShape3D
	assert_not_null(cap, "El shape debe ser CapsuleShape3D")

	# 1. En el suelo: altura completa (1.40 m), centro en 0.70 m (base en 0.0 m, tope en 1.40 m)
	player.set_force_floor_for_testing(true)
	player.step_physics(1.0 / 60.0, true)
	assert_almost_eq(cap.height, 1.40, 0.001, "En el suelo la cápsula debe medir 1.40 m")
	assert_almost_eq(col.position.y, 0.70, 0.001, "En el suelo el centro de la cápsula debe estar en 0.70 m")

	# 2. En el aire (salto): encoge las piernas (tuck = 0.22 m), elevando la base a 0.22 m y manteniendo el tope en 1.40 m
	player.set_force_floor_for_testing(false)
	player.velocity = Vector3(0.0, 6.5, 0.0)
	player.step_physics(1.0 / 60.0, true)

	var expected_air_h: float = 1.40 - 0.22
	var expected_air_y: float = 0.22 + (expected_air_h * 0.5)
	assert_almost_eq(player.get_current_collider_tuck(), 0.22, 0.001, "En el aire debe aplicar jump_collider_tuck = 0.22 m")
	assert_almost_eq(cap.height, expected_air_h, 0.001, "En el aire la altura de la cápsula debe reducirse a 1.18 m")
	assert_almost_eq(col.position.y, expected_air_y, 0.001, "En el aire el centro Y de la cápsula debe subir a 0.81 m")
	assert_almost_eq(col.position.y + (cap.height * 0.5), 1.40, 0.001, "El tope de la cabeza debe mantenerse en 1.40 m")
	assert_almost_eq(col.position.y - (cap.height * 0.5), 0.22, 0.001, "La base de los pies debe elevarse 0.22 m para acompañar el salto y librar bordes")

	# 3. Al aterrizar: restaura la cápsula a 1.40 m y base en 0.0 m
	player.set_force_floor_for_testing(true)
	player.velocity = Vector3.ZERO
	player.step_physics(1.0 / 60.0, true)
	assert_almost_eq(player.get_current_collider_tuck(), 0.0, 0.001, "Al aterrizar el tuck debe volver a 0.0 m")
	assert_almost_eq(cap.height, 1.40, 0.001, "Al aterrizar la cápsula debe restaurar su altura de 1.40 m")
	assert_almost_eq(col.position.y, 0.70, 0.001, "Al aterrizar el centro de la cápsula debe volver a 0.70 m")

	player.free()
