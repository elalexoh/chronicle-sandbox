extends GutTestLite
## Suite de pruebas unitarias para la Spec 127:
## Postura Pacífica vs Stance de Combate Alerta y Visibilidad de Arma (RN-01 a RN-04).


func test_visual_core_propagates_combat_stance_mode_to_port() -> void:
	## RN-01: CharacterVisualCore propaga cambios de combat_stance_enabled al puerto.
	var cfg := CharacterVisualConfig.new()
	var fake := FakeCharacterVisual.new()
	var core := CharacterVisualCore.new(cfg, fake)

	core.set_combat_stance_enabled(false)
	assert_false(core.is_combat_stance_enabled(), "Core debe quedar en modo amigable")
	assert_false(fake.last_combat_stance_enabled, "El puerto debe recibir false")
	assert_eq(fake.combat_stance_call_count, 1, "Debe notificar al puerto en la primera llamada")

	core.set_combat_stance_enabled(false)
	assert_eq(fake.combat_stance_call_count, 1, "No debe re-notificar si el estado no cambia")

	core.set_combat_stance_enabled(true)
	assert_true(core.is_combat_stance_enabled(), "Core debe volver a modo hostil")
	assert_true(fake.last_combat_stance_enabled, "El puerto debe recibir true")
	assert_eq(fake.combat_stance_call_count, 2, "Debe notificar al cambiar a true")


func test_adapter_hides_and_shows_weapon_and_shield_without_losing_profile() -> void:
	## RN-02: En entorno amigable oculta espada y escudo pero mantiene el WeaponVisualProfile.
	var parent_body := Node3D.new()
	var visual_pivot := Node3D.new()
	parent_body.add_child(visual_pivot)

	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = ""
	var adapter := GodotCharacterVisualAdapter.new(visual_pivot, parent_body, cfg)
	var sword_profile := WeaponVisualProfile.create_default_sword()
	adapter.set_weapon_visual_profile(sword_profile)

	adapter.apply_combat_stance_mode(false)
	assert_false(adapter.is_combat_stance_enabled(), "Adaptador en modo amigable")
	assert_false(adapter.get_sword_pivot().visible, "Espada debe ocultarse en entorno amigable")
	assert_not_null(adapter.get_weapon_visual_profile(), "El perfil de arma equipada debe conservarse")

	## Reequipar arma en aldea debe seguir oculta hasta volver a entorno hostil
	adapter.set_weapon_visual_profile(WeaponVisualProfile.create_default_sword())
	assert_false(adapter.get_sword_pivot().visible, "Al reequipar en entorno amigable sigue oculta")

	adapter.apply_combat_stance_mode(true)
	assert_true(adapter.is_combat_stance_enabled(), "Adaptador en modo hostil")
	assert_true(adapter.get_sword_pivot().visible, "Espada debe mostrarse en entorno hostil")

	parent_body.free()


func test_hostile_idle_applies_alert_stance_while_friendly_idle_stays_relaxed() -> void:
	## RN-03: En modo hostil STATE_IDLE aplica guardia alerta en brazos y columna;
	## en modo amigable limpia los overrides y deja postura relajada.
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
	skel.add_bone("mixamorig_LeftArm")
	adapter._mixamo_skeleton = skel
	adapter._rig_family = WeaponGripProfile.RIG_MIXAMO
	adapter._mixamo_right_arm_bone_idx = skel.find_bone("mixamorig_RightArm")
	adapter._mixamo_left_arm_bone_idx = skel.find_bone("mixamorig_LeftArm")
	adapter._mixamo_spine_bone_idx = skel.find_bone("mixamorig_Spine")
	adapter._mixamo_spine1_bone_idx = skel.find_bone("mixamorig_Spine1")
	adapter._mixamo_has_idle_quats = false

	adapter.apply_combat_stance_mode(true)
	adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.25)
	var hostile_r_arm: Quaternion = skel.get_bone_pose_rotation(adapter._mixamo_right_arm_bone_idx)
	var hostile_spine: Quaternion = skel.get_bone_pose_rotation(adapter._mixamo_spine_bone_idx)
	assert_false(hostile_r_arm.is_equal_approx(Quaternion.IDENTITY), "IDLE hostil debe aplicar guardia al brazo derecho")
	assert_false(hostile_spine.is_equal_approx(Quaternion.IDENTITY), "IDLE hostil debe aplicar inclinación de columna")

	adapter.apply_combat_stance_mode(false)
	adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.50)
	var friendly_r_arm: Quaternion = skel.get_bone_pose_rotation(adapter._mixamo_right_arm_bone_idx)
	var friendly_spine: Quaternion = skel.get_bone_pose_rotation(adapter._mixamo_spine_bone_idx)
	assert_true(friendly_r_arm.is_equal_approx(Quaternion.IDENTITY), "IDLE amigable debe restaurar brazo derecho relajado")
	assert_true(friendly_spine.is_equal_approx(Quaternion.IDENTITY), "IDLE amigable debe restaurar columna relajada")

	skel.free()
	parent_body.free()


func test_player_controller_set_combat_enabled_toggles_weapon_and_stance() -> void:
	## RN-04: GodotPlayerController.set_combat_enabled() propaga al núcleo y adaptador visual.
	var player := GodotPlayerController.new()
	player.setup(null, 1.4, 0.35)
	var adapter := player.get_visual_adapter()
	assert_not_null(adapter, "Debe existir adaptador visual")

	player.set_combat_enabled(false)
	assert_false(player.is_combat_enabled(), "combat_enabled debe ser false")
	assert_false(adapter.is_combat_stance_enabled(), "Adaptador debe pasar a modo amigable")
	assert_false(adapter.get_sword_pivot().visible, "Espada oculta en controlador amigable")

	player.set_combat_enabled(true)
	assert_true(player.is_combat_enabled(), "combat_enabled debe ser true")
	assert_true(adapter.is_combat_stance_enabled(), "Adaptador debe volver a modo hostil")
	assert_true(adapter.get_sword_pivot().visible, "Espada visible en controlador hostil")

	player.free()
