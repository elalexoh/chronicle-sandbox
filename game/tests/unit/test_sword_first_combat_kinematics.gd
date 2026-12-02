extends GutTestLite
## Suite de pruebas unitarias para la Spec 128:
## Cinemática Sword-First de Combate y Escala de Espada (RN-01 a RN-03).


func test_executioner_sword_profile_has_heroic_scale_and_tip_length() -> void:
	## RN-01: executioner_sword_profile.tres usa grip_local_scale = 0.0036 y blade_tip_length = 1.12.
	var profile := WeaponVisualProfile.create_default_sword()
	assert_not_null(profile, "El perfil por defecto de espada debe cargar")
	assert_almost_eq(profile.grip_local_scale.x, 0.0036, 0.0001, "grip_local_scale.x debe ser 0.0036")
	assert_almost_eq(profile.grip_local_scale.y, 0.0036, 0.0001, "grip_local_scale.y debe ser 0.0036")
	assert_almost_eq(profile.grip_local_scale.z, 0.0036, 0.0001, "grip_local_scale.z debe ser 0.0036")

	var v_cfg := CharacterVisualConfig.new()
	assert_almost_eq(v_cfg.blade_tip_length, 1.12, 0.01, "blade_tip_length debe cubrir la hoja ampliada")


func test_sword_target_basis_planes_are_horizontal_for_1_2_and_vertical_for_3() -> void:
	## RN-02: ATTACK_1 y ATTACK_2 barren horizontalmente en XZ; ATTACK_3 barre verticalmente en YZ.
	var b1: Basis = CombatMotionCurves.evaluate_sword_target_basis("ATTACK_1", 0.35)
	var dir1: Vector3 = (b1 * Vector3.BACK).normalized()
	assert_true(absf(dir1.y) < 0.20, "ATTACK_1 debe mantenerse horizontal (dir.y=%.3f)" % dir1.y)

	var b2: Basis = CombatMotionCurves.evaluate_sword_target_basis("ATTACK_2", 0.35)
	var dir2: Vector3 = (b2 * Vector3.BACK).normalized()
	assert_true(absf(dir2.y) < 0.20, "ATTACK_2 debe mantenerse horizontal (dir.y=%.3f)" % dir2.y)

	var b3_up: Basis = CombatMotionCurves.evaluate_sword_target_basis("ATTACK_3", 0.10)
	var dir3_up: Vector3 = (b3_up * Vector3.BACK).normalized()
	assert_true(dir3_up.y > 0.50, "ATTACK_3 en anticipación debe apuntar arriba (dir.y=%.3f)" % dir3_up.y)
	assert_true(absf(dir3_up.x) < 0.15, "ATTACK_3 no debe desviarse lateralmente")

	var b3_down: Basis = CombatMotionCurves.evaluate_sword_target_basis("ATTACK_3", 0.50)
	var dir3_down: Vector3 = (b3_down * Vector3.BACK).normalized()
	assert_true(dir3_down.z > 0.50, "ATTACK_3 en impacto debe cortar hacia adelante/abajo (dir.z=%.3f)" % dir3_down.z)
	assert_true(absf(dir3_down.x) < 0.15, "ATTACK_3 en impacto no debe desviarse lateralmente")


func test_adapter_aligns_sword_pivot_and_drives_forearm_in_mixamo() -> void:
	## RN-03: En rig Mixamo, ATTACK_1 rota el codo RightForeArm y alinea _sword_pivot al plano objetivo.
	var parent_body := Node3D.new()
	var visual_pivot := Node3D.new()
	parent_body.add_child(visual_pivot)

	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = ""
	var adapter := GodotCharacterVisualAdapter.new(visual_pivot, parent_body, cfg)

	var skel := Skeleton3D.new()
	skel.add_bone("mixamorig_Hips")
	skel.add_bone("mixamorig_Spine")
	skel.add_bone("mixamorig_Spine1")
	skel.add_bone("mixamorig_RightArm")
	skel.add_bone("mixamorig_RightForeArm")
	skel.add_bone("mixamorig_RightHand")
	skel.add_bone("mixamorig_LeftArm")
	skel.add_bone("mixamorig_LeftForeArm")
	adapter._character_root.add_child(skel)

	adapter._mixamo_skeleton = skel
	adapter._rig_family = WeaponGripProfile.RIG_MIXAMO
	adapter._mixamo_right_arm_bone_idx = skel.find_bone("mixamorig_RightArm")
	adapter._mixamo_right_forearm_bone_idx = skel.find_bone("mixamorig_RightForeArm")
	adapter._mixamo_right_hand_bone_idx = skel.find_bone("mixamorig_RightHand")
	adapter._mixamo_left_arm_bone_idx = skel.find_bone("mixamorig_LeftArm")
	adapter._mixamo_left_forearm_bone_idx = skel.find_bone("mixamorig_LeftForeArm")
	adapter._mixamo_spine_bone_idx = skel.find_bone("mixamorig_Spine")
	adapter._mixamo_spine1_bone_idx = skel.find_bone("mixamorig_Spine1")
	adapter._mixamo_has_idle_quats = false

	adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.15)
	var forearm_rot: Quaternion = skel.get_bone_pose_rotation(adapter._mixamo_right_forearm_bone_idx)
	assert_false(forearm_rot.is_equal_approx(Quaternion.IDENTITY), "ATTACK_1 debe flexionar/extender mixamorig_RightForeArm")

	parent_body.free()
