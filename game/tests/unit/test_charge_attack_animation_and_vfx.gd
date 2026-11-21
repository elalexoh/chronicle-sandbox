class_name TestChargeAttackAnimationAndVfx
extends GutTestLite
## Pruebas unitarias para animación de Ataque Cargado, esfera blanca en la mano
## y líneas cinéticas convergentes (Spec 101).


func _assert_near(actual: float, expected: float, tol: float, msg: String) -> void:
	assert_true(absf(actual - expected) <= tol, "%s (esperado=%.4f, obtenido=%.4f)" % [msg, expected, actual])


func test_melee_combat_core_charge_progress_from_zero_to_one() -> void:
	var cfg := MeleeCombatConfig.new()
	var fake_in := FakePlayerInput.new()
	var core := MeleeCombatCore.new(cfg, fake_in)

	_assert_near(core.get_charge_progress(), 0.0, 0.001, "En IDLE el progreso de carga debe ser 0.0")

	fake_in.button_a_held = true
	fake_in.button_a_just_pressed = true
	core.step_combat(true, false, 0.0, 0.2, 1.0 / 60.0)
	fake_in.button_a_just_pressed = false

	# Avanzar hasta entrar en CHARGING (después de attack_1_active_end y charge_threshold_frames)
	var frames_to_charging: int = maxi(cfg.charge_threshold_frames, cfg.attack_1_active_end + 1)
	for _i in range(frames_to_charging):
		core.step_combat(true, false, 0.0, 0.2, 1.0 / 60.0)

	assert_eq(core.get_state(), MeleeCombatCore.STATE_CHARGING, "Debe estar en STATE_CHARGING")
	var mid_progress: float = core.get_charge_progress()
	assert_true(mid_progress >= 0.0 and mid_progress < 1.0, "Durante CHARGING el progreso debe estar entre 0.0 y 1.0")

	# Avanzar hasta CHARGE_READY
	var remaining_to_ready: int = maxi(1, cfg.charge_ready_frames - frames_to_charging + 2)
	for _i in range(remaining_to_ready):
		core.step_combat(true, false, 0.0, 0.2, 1.0 / 60.0)

	assert_eq(core.get_state(), MeleeCombatCore.STATE_CHARGE_READY, "Debe alcanzar STATE_CHARGE_READY")
	_assert_near(core.get_charge_progress(), 1.0, 0.001, "En CHARGE_READY el progreso debe ser 1.0")

	# Soltar para disparar CHARGE_ATTACK
	fake_in.button_a_held = false
	core.step_combat(true, false, 0.0, 0.2, 1.0 / 60.0)
	assert_eq(core.get_state(), MeleeCombatCore.STATE_CHARGE_ATTACK, "Debe disparar STATE_CHARGE_ATTACK")
	_assert_near(core.get_charge_progress(), 0.0, 0.001, "En CHARGE_ATTACK el progreso vuelve a 0.0")


func test_combat_motion_curves_sphere_and_kinetic_lines() -> void:
	var r_start: float = CombatMotionCurves.calculate_charge_sphere_radius(0.0, 0.0, 0.22, false)
	var r_full: float = CombatMotionCurves.calculate_charge_sphere_radius(1.0, 0.0, 0.22, false)
	assert_true(r_full > r_start, "La esfera debe crecer conforme aumenta el progreso de carga")
	_assert_near(r_full, 0.22, 0.001, "Al 100% debe alcanzar el radio máximo")

	var s0: Dictionary = CombatMotionCurves.calculate_kinetic_line_sample(0, 12, 0.0, 2.6, 0.85)
	var s1: Dictionary = CombatMotionCurves.calculate_kinetic_line_sample(0, 12, 0.1, 2.6, 0.85)
	var dir: Vector3 = s0["direction"] as Vector3
	_assert_near(dir.length(), 1.0, 0.01, "La dirección de la línea cinética debe ser un vector unitario")
	assert_true(float(s1["distance"]) < float(s0["distance"]), "Las líneas cinéticas deben converger desde afuera hacia adentro")


func test_visual_adapter_renders_white_sphere_and_lines_in_hand_during_charge() -> void:
	var visual_pivot := Node3D.new()
	var parent_body := Node3D.new()
	var cfg := CharacterVisualConfig.new()
	var adapter := GodotCharacterVisualAdapter.new(visual_pivot, parent_body, cfg)

	var vfx_root: Node3D = adapter.get_charge_vfx_root()
	assert_not_null(vfx_root, "Debe crearse ChargeHandEnergyVFX")
	assert_eq(vfx_root.get_parent(), adapter.get_right_hand_socket(), "La esfera y líneas deben estar justo en la mano (_right_hand_socket)")
	assert_false(vfx_root.visible, "Inicialmente en IDLE el VFX de carga debe estar oculto")

	var sphere: MeshInstance3D = adapter.get_charge_sphere_mesh()
	assert_not_null(sphere, "Debe existir ChargeEnergySphere")
	var lines: Array[MeshInstance3D] = adapter.get_charge_kinetic_lines()
	assert_eq(lines.size(), cfg.charge_kinetic_line_count, "Debe crear la cantidad configurada de líneas cinéticas")

	# Entrar en STATE_CHARGING
	adapter.set_charge_progress(0.5)
	adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGING, 0.2)
	assert_true(vfx_root.visible, "Durante STATE_CHARGING el VFX en la mano debe ser visible")
	assert_true(sphere.scale.x > 0.05, "La esfera debe tener escala positiva al cargar")
	var mat := sphere.material_override as StandardMaterial3D
	assert_not_null(mat, "La esfera debe tener material unshaded")
	_assert_near(mat.albedo_color.r, 1.0, 0.01, "El color de la esfera por defecto debe ser blanco (R=1)")
	_assert_near(mat.albedo_color.g, 1.0, 0.01, "El color de la esfera por defecto debe ser blanco (G=1)")
	_assert_near(mat.albedo_color.b, 1.0, 0.01, "El color de la esfera por defecto debe ser blanco (B=1)")
	assert_true(adapter.get_right_arm_node().rotation.y < 0.0, "El brazo derecho debe recogerse hacia atrás en pose de carga")

	# Entrar en STATE_CHARGE_READY
	adapter.set_charge_progress(1.0)
	adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGE_READY, 0.4)
	assert_true(vfx_root.visible, "Durante STATE_CHARGE_READY el VFX debe seguir visible")

	# Soltar ataque -> STATE_CHARGE_ATTACK oculta la esfera/líneas
	adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGE_ATTACK, 0.1)
	assert_false(vfx_root.visible, "Al soltar en STATE_CHARGE_ATTACK la esfera de carga debe ocultarse")

	# Desactivar VFX desde config
	cfg.charge_vfx_enabled = false
	adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGING, 0.2)
	assert_false(vfx_root.visible, "Si charge_vfx_enabled=false el VFX debe permanecer oculto")

	visual_pivot.free()
	parent_body.free()


func test_player_controller_exports_propagate_charge_vfx_settings() -> void:
	var ctrl := GodotPlayerController.new()
	ctrl.setup(null, 1.4, 0.35)
	ctrl.charge_vfx_enabled = false
	ctrl.charge_sphere_max_radius = 0.35
	ctrl.charge_kinetic_line_count = 16
	ctrl.charge_pose_arm_back_deg = 70.0

	var v_cfg: CharacterVisualConfig = ctrl.get_visual_config()
	assert_false(v_cfg.charge_vfx_enabled, "charge_vfx_enabled debe propagarse a CharacterVisualConfig")
	_assert_near(v_cfg.charge_sphere_max_radius, 0.35, 0.001, "charge_sphere_max_radius debe propagarse")
	assert_eq(v_cfg.charge_kinetic_line_count, 16, "charge_kinetic_line_count debe propagarse")
	_assert_near(v_cfg.charge_pose_arm_back_deg, 70.0, 0.01, "charge_pose_arm_back_deg debe propagarse")

	ctrl.free()
