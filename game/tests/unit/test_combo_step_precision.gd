extends GutTestLite


func test_combo_step_distances_are_compact_and_progressive() -> void:
	var cfg := MeleeCombatConfig.new()
	var step1_m: float = (float(cfg.attack_1_step_fx32) / float(MeleeCombatConfig.FX32_ONE)) * float(cfg.attack_1_step_frames)
	var step2_m: float = (float(cfg.attack_2_step_fx32) / float(MeleeCombatConfig.FX32_ONE)) * float(cfg.attack_2_step_frames)
	var step3_m: float = (float(cfg.attack_3_step_fx32) / float(MeleeCombatConfig.FX32_ONE)) * float(cfg.attack_3_step_frames)

	assert_almost_eq(step1_m, 0.25, 0.05, "Golpe 1 debe avanzar ~0.25 m")
	assert_almost_eq(step2_m, 0.45, 0.05, "Golpe 2 debe avanzar ~0.45 m")
	assert_almost_eq(step3_m, 0.75, 0.05, "Golpe 3 debe avanzar ~0.75 m")
	assert_true(step3_m < 1.0, "Golpe 3 no debe superar 1.0 m para evitar sobrepasar objetivos")


func test_anti_overshoot_brakes_step_when_target_in_front_within_range() -> void:
	var cfg := MeleeCombatConfig.new()
	var fake_input := FakePlayerInput.new()
	var core := MeleeCombatCore.new(cfg, fake_input)

	fake_input.button_a_just_pressed = true
	core.step_combat(true, false, 0.0, 0.2, 1.0 / 60.0)
	fake_input.button_a_just_pressed = false
	assert_eq(core.get_state(), MeleeCombatCore.STATE_ATTACK_1, "Debe estar en ATTACK_1")

	var player_pos := Vector3.ZERO
	var facing_rad: float = 0.0 # +Z en Godot
	var target_in_front: Array[Vector3] = [Vector3(0.0, 0.0, 1.0)]
	var target_behind: Array[Vector3] = [Vector3(0.0, 0.0, -1.0)]
	var target_far: Array[Vector3] = [Vector3(0.0, 0.0, 2.5)]

	assert_true(
		core.should_brake_step_for_targets(player_pos, facing_rad, target_in_front),
		"Debe frenar si hay objetivo al frente dentro de anti_overshoot_stop_range"
	)
	assert_eq(
		core.get_step_forward_velocity(facing_rad, true),
		Vector3.ZERO,
		"Al frenar ante objetivo, get_step_forward_velocity debe ser Vector3.ZERO"
	)
	assert_false(
		core.should_brake_step_for_targets(player_pos, facing_rad, target_behind),
		"No debe frenar si el objetivo está detrás"
	)
	assert_false(
		core.should_brake_step_for_targets(player_pos, facing_rad, target_far),
		"No debe frenar si el objetivo está fuera de rango"
	)
	assert_true(
		core.get_step_forward_velocity(facing_rad, false).length() > 0.5,
		"Sin objetivo en rango debe aplicar impulso de paso hacia adelante"
	)


func test_charging_while_moving_animates_walking_legs_and_keeps_vfx() -> void:
	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = cfg.durazno_model_resource_path
	var root := Node3D.new()
	var adapter := GodotCharacterVisualAdapter.new(root, root, cfg)
	var skel: Skeleton3D = adapter.get_mixamo_skeleton()
	assert_not_null(skel, "Debe existir Skeleton3D de Durazno")
	var l_leg_idx: int = skel.find_bone("mixamorig_LeftUpLeg")
	assert_true(l_leg_idx != -1, "Debe existir mixamorig_LeftUpLeg")

	adapter.set_charge_progress(0.5)
	adapter.set_charge_move_speed(2.25)
	adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGING, 0.05)
	var q0: Quaternion = skel.get_bone_pose_rotation(l_leg_idx)
	adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGING, 0.35)
	var q1: Quaternion = skel.get_bone_pose_rotation(l_leg_idx)

	assert_false(q0.is_equal_approx(q1), "Las piernas deben moverse al caminar mientras se carga el ataque")
	assert_true(adapter.get_charge_vfx_root().visible, "El VFX de carga en la mano debe permanecer visible")
	root.free()
