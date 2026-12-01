extends GutTestLite
## Suite de pruebas unitarias para la Spec 129:
## Cinemática de Arco Completo de Brazo en Espacio del Personaje (RN-01 a RN-03).


func test_arm_target_direction_sweeps_full_horizontal_and_vertical_arcs() -> void:
	## RN-02: ATTACK_1 barre de derecha (X < 0) a izquierda (X > 0) en horizontal;
	## ATTACK_3 barre de arriba (Y > 0.7) hacia adelante/abajo (Z > 0.7).
	var d1_start: Vector3 = CombatMotionCurves.evaluate_arm_target_direction("ATTACK_1", 0.15)
	var d1_end: Vector3 = CombatMotionCurves.evaluate_arm_target_direction("ATTACK_1", 0.65)
	assert_true(d1_start.x < -0.5, "ATTACK_1 inicia hacia la derecha (x=%.3f)" % d1_start.x)
	assert_true(d1_end.x > 0.5, "ATTACK_1 termina hacia la izquierda (x=%.3f)" % d1_end.x)
	assert_true(absf(d1_start.y) < 0.25 and absf(d1_end.y) < 0.25, "ATTACK_1 mantiene el brazo en plano horizontal")

	var d3_up: Vector3 = CombatMotionCurves.evaluate_arm_target_direction("ATTACK_3", 0.10)
	var d3_down: Vector3 = CombatMotionCurves.evaluate_arm_target_direction("ATTACK_3", 0.55)
	assert_true(d3_up.y > 0.75, "ATTACK_3 levanta el brazo sobre la cabeza (y=%.3f)" % d3_up.y)
	assert_true(d3_down.z > 0.75, "ATTACK_3 baja el brazo al frente (z=%.3f)" % d3_down.z)


func test_anim_player_pauses_during_procedural_attack_and_aims_mixamo_arm() -> void:
	## RN-01 & RN-03: AnimationPlayer se pausa durante ATTACK_1 procedural para no sobrescribir huesos,
	## y _aim_mixamo_right_arm_in_character_space rota mixamorig_RightArm entre inicio y fin.
	var parent_body := Node3D.new()
	var visual_pivot := Node3D.new()
	parent_body.add_child(visual_pivot)

	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = ""
	var adapter := GodotCharacterVisualAdapter.new(visual_pivot, parent_body, cfg)

	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	var idle := Animation.new()
	idle.length = 1.0
	lib.add_animation("Durazno_Idle", idle)
	ap.add_animation_library("", lib)
	adapter._character_root.add_child(ap)
	adapter._anim_player = ap

	var skel := Skeleton3D.new()
	skel.add_bone("mixamorig_Hips")
	skel.add_bone("mixamorig_Spine")
	skel.add_bone("mixamorig_Spine1")
	var sh_idx: int = skel.add_bone("mixamorig_RightShoulder")
	var ra_idx: int = skel.add_bone("mixamorig_RightArm")
	skel.set_bone_parent(ra_idx, sh_idx)
	var fa_idx: int = skel.add_bone("mixamorig_RightForeArm")
	skel.set_bone_parent(fa_idx, ra_idx)
	skel.set_bone_rest(fa_idx, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, 0.0)))
	var rh_idx: int = skel.add_bone("mixamorig_RightHand")
	skel.set_bone_parent(rh_idx, fa_idx)
	adapter._character_root.add_child(skel)

	adapter._mixamo_skeleton = skel
	adapter._mixamo_right_arm_bone_idx = ra_idx
	adapter._mixamo_right_forearm_bone_idx = fa_idx
	adapter._mixamo_right_hand_bone_idx = rh_idx

	adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.05)
	assert_false(ap.is_playing(), "AnimationPlayer debe pausarse durante ataque procedural")
	var q_start: Quaternion = skel.get_bone_pose_rotation(ra_idx)

	adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.25)
	var q_end: Quaternion = skel.get_bone_pose_rotation(ra_idx)
	assert_false(q_start.is_equal_approx(q_end), "El brazo debe recorrer el arco entre inicio y final de ATTACK_1")

	parent_body.free()
