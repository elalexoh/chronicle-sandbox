class_name TestDuraznoBlenderAnimationsImport
extends GutTestLite
## Pruebas unitarias para validar la importación y fusión de clips de durazno_animations.glb
## en GodotCharacterVisualAdapter manteniendo estelas y esfera de carga (Spec 102).


func test_durazno_animations_pack_exists_and_config_resolves() -> void:
	var cfg := CharacterVisualConfig.new()
	var pack_path: String = cfg.get_durazno_animations_path()
	assert_eq(pack_path, "res://assets/models/characters/durazno/durazno_animations.fbx", "La ruta de durazno_animations.fbx debe resolverse")
	assert_true(ResourceLoader.exists(pack_path), "El archivo durazno_animations.fbx debe existir")


func test_durazno_rig_merges_blender_clips_with_correct_loops_and_vfx() -> void:
	var visual_pivot := Node3D.new()
	var parent_body := Node3D.new()
	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = cfg.durazno_model_resource_path
	var adapter := GodotCharacterVisualAdapter.new(visual_pivot, parent_body, cfg)

	var ap: AnimationPlayer = adapter.get_animation_player()
	assert_not_null(ap, "Durazno debe tener AnimationPlayer")

	var expected_clips: Array[String] = [
		"Durazno_Idle",
		"Durazno_Walking",
		"Durazno_Run",
		"Durazno_Attack_1",
		"Durazno_Attack_2",
		"Durazno_Attack_3",
		"Durazno_Jump_Attack",
		"Durazno_Charge_Stance",
		"Durazno_Charge_Attack",
		"Durazno_Casting_Stance",
		"Durazno_Cast_Release",
		"Durazno_Lift_Carry_Idle",
		"Durazno_Lift_Throw",
		"Durazno_Hurt",
		"Durazno_Death",
	]
	for clip_name in expected_clips:
		assert_true(ap.has_animation(clip_name), "AnimationPlayer de Durazno debe incluir %s" % clip_name)

	assert_eq(ap.get_animation("Durazno_Run").loop_mode, Animation.LOOP_LINEAR, "Durazno_Run debe ser LOOP_LINEAR")
	assert_eq(ap.get_animation("Durazno_Charge_Stance").loop_mode, Animation.LOOP_LINEAR, "Durazno_Charge_Stance debe ser LOOP_LINEAR")
	assert_eq(ap.get_animation("Durazno_Attack_1").loop_mode, Animation.LOOP_NONE, "Durazno_Attack_1 debe ser LOOP_NONE")
	assert_eq(ap.get_animation("Durazno_Death").loop_mode, Animation.LOOP_NONE, "Durazno_Death debe ser LOOP_NONE")

	# Verificar que en STATE_RUN la cadera (Hips) y la cabeza (Head) mantienen la misma escala/posición global que en STATE_IDLE
	var skel: Skeleton3D = adapter.get_mixamo_skeleton()
	var hips_idx: int = skel.find_bone("mixamorig_Hips")
	var head_idx: int = skel.find_bone("mixamorig_Head")
	assert_true(hips_idx != -1 and head_idx != -1, "Deben existir mixamorig_Hips y mixamorig_Head")

	adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.05)
	var idle_hips_pose: Vector3 = skel.get_bone_global_pose(hips_idx).origin
	var idle_head_pose: Vector3 = skel.get_bone_global_pose(head_idx).origin

	var run_anim: Animation = ap.get_animation("Durazno_Run")
	var idle_anim: Animation = ap.get_animation("Durazno_Idle")
	var run_hips_key0: Variant = null
	var idle_hips_key0: Variant = null
	for ti in range(run_anim.get_track_count()):
		if run_anim.track_get_type(ti) == Animation.TYPE_POSITION_3D and String(run_anim.track_get_path(ti)).contains("Hips"):
			run_hips_key0 = run_anim.track_get_key_value(ti, 0)
	for ti in range(idle_anim.get_track_count()):
		if idle_anim.track_get_type(ti) == Animation.TYPE_POSITION_3D and String(idle_anim.track_get_path(ti)).contains("Hips"):
			idle_hips_key0 = idle_anim.track_get_key_value(ti, 0)
	assert_not_null(run_hips_key0, "Durazno_Run debe tener pista de posición de Hips")
	if idle_hips_key0 is Vector3 and run_hips_key0 is Vector3:
		assert_true((run_hips_key0 as Vector3).distance_to(idle_hips_key0 as Vector3) < 0.35, "La pista Hips de Durazno_Run debe estar en la misma escala/orientación que Durazno_Idle (idle=%s, run=%s)" % [str(idle_hips_key0), str(run_hips_key0)])

	adapter.apply_animation_state(CharacterVisualConfig.STATE_RUN, 0.1)
	assert_eq(ap.current_animation, "Durazno_Walking", "STATE_RUN debe reproducir Durazno_Walking hasta implementar sprint")
	var run_hips_pose: Vector3 = skel.get_bone_global_pose(hips_idx).origin
	var run_head_pose: Vector3 = skel.get_bone_global_pose(head_idx).origin
	assert_true(
		run_hips_pose.distance_to(idle_hips_pose) < 0.35,
		"Hips en Run debe estar cerca de Idle (idle=%s, run=%s)" % [str(idle_hips_pose), str(run_hips_pose)]
	)
	assert_true(
		run_head_pose.distance_to(idle_head_pose) < 0.50,
		"Head en Run debe estar cerca de Idle (idle=%s, run=%s)" % [str(idle_head_pose), str(run_head_pose)]
	)

	# Verificar que en STATE_CHARGING se mantiene visible la esfera + líneas cinéticas en la mano
	adapter.set_charge_progress(0.6)
	adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGING, 0.25)
	assert_eq(ap.current_animation, "Durazno_Charge_Stance", "STATE_CHARGING debe reproducir Durazno_Charge_Stance")
	assert_true(adapter.get_charge_vfx_root().visible, "El VFX de esfera y líneas en la mano debe seguir activo en STATE_CHARGING")

	# Verificar que en STATE_ATTACK_1 se reproduce Durazno_Attack_1 y oculta el VFX de carga
	adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.15)
	assert_eq(ap.current_animation, "Durazno_Attack_1", "STATE_ATTACK_1 debe reproducir Durazno_Attack_1")
	assert_false(adapter.get_charge_vfx_root().visible, "El VFX de carga debe ocultarse en STATE_ATTACK_1")

	visual_pivot.free()
	parent_body.free()
