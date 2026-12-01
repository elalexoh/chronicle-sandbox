extends "res://tests/test_case.gd"


func _create_durazno_adapter() -> Dictionary:
	var pivot := Node3D.new()
	var body := Node3D.new()
	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = cfg.durazno_model_resource_path
	var adapter := GodotCharacterVisualAdapter.new(pivot, body, cfg)
	return {"pivot": pivot, "body": body, "config": cfg, "adapter": adapter}


func test_weapon_visual_profile_defaults_and_custom_moveset_resolution() -> void:
	var profile := WeaponVisualProfile.create_default_sword()
	assert_eq(profile.weapon_id, "executioner_sword")
	assert_eq(profile.attach_bone_name, "mixamorig_RightHand")
	assert_not_null(profile.weapon_scene, "El perfil por defecto debe cargar 1C.WEP.gltf")

	profile.moveset_clips = {
		CharacterVisualConfig.STATE_ATTACK_1: "Custom_Spear_Thrust",
		CharacterVisualConfig.STATE_ATTACK_2: ["Custom_Spear_Sweep", "Durazno_Attack_2"]
	}
	assert_eq(profile.get_clip_candidates(CharacterVisualConfig.STATE_ATTACK_1), ["Custom_Spear_Thrust"])
	assert_eq(profile.get_clip_candidates(CharacterVisualConfig.STATE_ATTACK_2), ["Custom_Spear_Sweep", "Durazno_Attack_2"])
	assert_true(profile.get_clip_candidates(CharacterVisualConfig.STATE_IDLE).is_empty())


func test_durazno_uses_dual_bone_attachments_and_switches_hand_without_duplication() -> void:
	var ctx := _create_durazno_adapter()
	var pivot: Node3D = ctx["pivot"]
	var body: Node3D = ctx["body"]
	var adapter: GodotCharacterVisualAdapter = ctx["adapter"]

	var skel := adapter.get_mixamo_skeleton()
	assert_not_null(skel, "Durazno debe tener Skeleton3D")

	var r_att := adapter.get_right_hand_bone_attachment()
	var l_att := adapter.get_left_hand_bone_attachment()
	assert_not_null(r_att, "Debe existir RightHandBoneAttachment")
	assert_not_null(l_att, "Debe existir LeftHandBoneAttachment")
	assert_eq(String(r_att.bone_name), "mixamorig_RightHand")
	assert_eq(String(l_att.bone_name), "mixamorig_LeftHand")
	assert_eq(r_att.get_parent(), skel)
	assert_eq(l_att.get_parent(), skel)

	var sword_pivot := pivot.find_child("ClavatSwordPivot", true, false) as Node3D
	assert_not_null(sword_pivot)
	assert_eq(sword_pivot.get_parent(), adapter.get_right_hand_socket(), "Por defecto el arma va en mano derecha")

	# Cambiar perfil a mano izquierda
	var left_profile := WeaponVisualProfile.create_default_sword().duplicate() as WeaponVisualProfile
	left_profile.weapon_id = "left_hand_test_sword"
	left_profile.attach_bone_name = "mixamorig_LeftHand"
	adapter.set_weapon_visual_profile(left_profile)

	assert_eq(sword_pivot.get_parent(), adapter.get_left_hand_socket(), "Al cambiar attach_bone_name debe re-anclarse a LeftHandSocket")
	var pivots := pivot.find_children("ClavatSwordPivot", "", true, false)
	assert_eq(pivots.size(), 1, "No deben duplicarse ClavatSwordPivot al cambiar perfil")
	assert_eq(sword_pivot.get_child_count(), 1, "Debe existir exactamente 1 instancia de arma bajo ClavatSwordPivot")

	pivot.free()
	body.free()


func test_native_states_never_override_sword_pivot_rotation() -> void:
	var ctx := _create_durazno_adapter()
	var pivot: Node3D = ctx["pivot"]
	var body: Node3D = ctx["body"]
	var adapter: GodotCharacterVisualAdapter = ctx["adapter"]

	var sword_pivot := pivot.find_child("ClavatSwordPivot", true, false) as Node3D
	assert_not_null(sword_pivot)

	var neutral_states := [
		CharacterVisualConfig.STATE_IDLE,
		CharacterVisualConfig.STATE_WALK,
		CharacterVisualConfig.STATE_JUMP_ATTACK,
		CharacterVisualConfig.STATE_CHARGE_ATTACK,
	]
	for st in neutral_states:
		adapter.set_charge_move_speed(0.0)
		adapter.apply_animation_state(st, 0.20)
		assert_almost_eq(sword_pivot.rotation.length(), 0.0, 0.0001, "En estado %s, ClavatSwordPivot.rotation debe permanecer en cero" % st)

	# En CHARGING y ATTACK_1..3 el adaptador aplica inclinación/pose híbrida finita al pivot
	adapter.set_charge_move_speed(3.0)
	adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGING, 0.20)
	assert_true(sword_pivot.rotation.is_finite(), "En CHARGING la rotación del pivot debe ser finita")
	adapter.set_charge_move_speed(0.0)
	for atk_st in [CharacterVisualConfig.STATE_ATTACK_1, CharacterVisualConfig.STATE_ATTACK_2, CharacterVisualConfig.STATE_ATTACK_3]:
		adapter.apply_animation_state(atk_st, 0.20)
		assert_true(sword_pivot.rotation.is_finite(), "En %s la rotación del pivot debe ser finita" % atk_st)

	pivot.free()
	body.free()


func test_default_sword_grip_points_forward_in_idle() -> void:
	var ctx := _create_durazno_adapter()
	var pivot: Node3D = ctx["pivot"]
	var body: Node3D = ctx["body"]
	var adapter: GodotCharacterVisualAdapter = ctx["adapter"]

	adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.0)
	var base_pos := adapter.get_sword_blade_base_in_visual_pivot()
	var tip_pos := adapter.get_sword_blade_tip_in_visual_pivot()
	assert_true(tip_pos.z > base_pos.z, "En reposo la hoja debe proyectarse hacia el frente (+Z) fuera de la mano (base=%s, tip=%s)" % [str(base_pos), str(tip_pos)])

	pivot.free()
	body.free()
