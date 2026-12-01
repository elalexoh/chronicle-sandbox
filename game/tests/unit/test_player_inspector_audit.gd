extends GutTestLite
## Suite de pruebas unitarias para la Auditoría y Limpieza del Inspector de GodotPlayerController (Spec 86).


func test_player_locomotion_exports_and_no_hardcoded_overwrite_on_setup() -> void:
	var player := GodotPlayerController.new()
	player.move_speed = 7.5
	player.jump_velocity = 5.4
	player.gravity = 22.0
	player.max_fall_speed = 32.0
	player.dpad_deadzone = 0.15
	player.quantize_8_directions = true
	player.camera_relative_axes = false
	player.smooth_character_turn = false
	player.turn_speed_rad_per_sec = 28.0

	player.setup(null)
	var loco_cfg := player.get_locomotion_config()
	assert_not_null(loco_cfg, "PlayerLocomotionConfig debe inicializarse")
	assert_almost_eq(loco_cfg.move_speed, 7.5, 0.001, "move_speed debe respetar el @export")
	assert_almost_eq(loco_cfg.jump_velocity, 5.4, 0.001, "jump_velocity debe respetar el @export")
	assert_almost_eq(loco_cfg.gravity, 22.0, 0.001, "gravity debe respetar el @export")
	assert_almost_eq(loco_cfg.max_fall_speed, 32.0, 0.001, "max_fall_speed debe respetar el @export")
	assert_almost_eq(loco_cfg.dpad_deadzone, 0.15, 0.001, "dpad_deadzone debe respetar el @export")
	assert_true(loco_cfg.quantize_8_directions, "setup() NO debe pisar quantize_8_directions con false hardcodeado")
	assert_false(loco_cfg.camera_relative_axes, "setup() NO debe pisar camera_relative_axes con true hardcodeado")
	assert_false(loco_cfg.smooth_character_turn, "setup() NO debe pisar smooth_character_turn con true hardcodeado")
	assert_almost_eq(loco_cfg.turn_speed_rad_per_sec, 28.0, 0.001, "turn_speed_rad_per_sec debe respetar el @export")

	# Re-invocar setup() (como al cruzar de sala) debe preservar la misma instancia de config
	var prev_loco_ref := player.get_locomotion_config()
	var prev_combat_ref := player.get_combat_config()
	player.setup(ArenaLayoutConfig.new())
	assert_eq(player.get_locomotion_config(), prev_loco_ref, "setup() debe reutilizar la instancia de PlayerLocomotionConfig")
	assert_eq(player.get_combat_config(), prev_combat_ref, "setup() debe reutilizar la instancia de MeleeCombatConfig")

	player.free()


func test_player_combat_damage_reach_step_hitstop_and_knockback_exports() -> void:
	var player := GodotPlayerController.new()
	player.setup(null)

	player.attack_1_damage = 20
	player.attack_2_damage = 25
	player.attack_3_damage = 40
	player.charge_attack_damage = 55
	player.jump_attack_damage = 32
	player.melee_reach = 2.4
	player.charge_attack_radius = 3.1
	player.attack_2_step_fx32 = 600
	player.attack_3_step_fx32 = 1100
	player.attack_1_hitstop_frames = 2
	player.attack_2_hitstop_frames = 4
	player.attack_3_hitstop_frames = 6
	player.attack_1_knockback_fx32 = 500
	player.attack_2_knockback_fx32 = 700
	player.attack_3_knockback_fx32 = 1200
	player.charge_attack_knockback_fx32 = 1500
	player.jump_attack_knockback_fx32 = 900
	player.knockback_damping_per_frame = 0.65

	var cfg := player.get_combat_config()
	assert_eq(cfg.attack_1_damage, 20)
	assert_eq(cfg.attack_2_damage, 25)
	assert_eq(cfg.attack_3_damage, 40)
	assert_eq(cfg.charge_attack_damage, 55)
	assert_eq(cfg.jump_attack_damage, 32)
	assert_almost_eq(cfg.melee_reach, 2.4, 0.001)
	assert_almost_eq(cfg.charge_attack_radius, 3.1, 0.001)
	assert_eq(cfg.attack_2_step_fx32, 600)
	assert_eq(cfg.attack_3_step_fx32, 1100)
	assert_eq(cfg.attack_1_hitstop_frames, 2)
	assert_eq(cfg.attack_2_hitstop_frames, 4)
	assert_eq(cfg.attack_3_hitstop_frames, 6)
	assert_eq(cfg.attack_1_knockback_fx32, 500)
	assert_eq(cfg.attack_2_knockback_fx32, 700)
	assert_eq(cfg.attack_3_knockback_fx32, 1200)
	assert_eq(cfg.charge_attack_knockback_fx32, 1500)
	assert_eq(cfg.jump_attack_knockback_fx32, 900)
	assert_almost_eq(cfg.knockback_damping_per_frame, 0.65, 0.001)

	player.free()


func test_player_visual_slash_shadow_preset_and_collider_exports() -> void:
	var player := GodotPlayerController.new()
	player.setup(null)

	# 1. Cápsula de colisión reactiva
	player.capsule_height = 1.8
	player.capsule_radius = 0.45
	var col := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	assert_not_null(col, "Debe existir CollisionShape3D")
	var cap := col.shape as CapsuleShape3D
	assert_almost_eq(cap.height, 1.8, 0.001, "La altura de la cápsula debe actualizarse")
	assert_almost_eq(cap.radius, 0.45, 0.001, "El radio de la cápsula debe actualizarse")
	assert_almost_eq(col.position.y, 0.9, 0.001, "La posición Y del colisionador debe ser height * 0.5")

	# 2. Selector de preset sincronizado con ruta de modelo
	player.character_preset = GodotPlayerController.CharacterPreset.KENNEY_CUBITO
	assert_true(
		player.character_model_path.ends_with("kenney_character.glb"),
		"Cambiar character_preset a KENNEY_CUBITO debe actualizar character_model_path"
	)

	# 3. Velocidades de animación, estelas y sombra blob
	player.walk_animation_speed = 0.95
	player.run_animation_speed = 1.45
	player.walk_speed_threshold = 0.2
	player.run_speed_threshold = 4.0
	player.animation_fps = 24.0
	player.show_debug_hitbox = true
	player.slash_trail_enabled = false
	player.slash_trail_color = Color(0.2, 0.8, 1.0, 0.9)
	player.spin_disc_radius = 2.2
	player.spin_disc_color = Color(1.0, 0.5, 0.2, 0.85)
	player.max_shadow_scale = 1.25
	player.min_shadow_scale = 0.35
	player.max_shadow_alpha = 0.75
	player.min_shadow_alpha = 0.12

	var v_cfg := player.get_visual_config()
	assert_almost_eq(v_cfg.walk_animation_speed, 0.95, 0.001)
	assert_almost_eq(v_cfg.run_animation_speed, 1.45, 0.001)
	assert_almost_eq(v_cfg.walk_speed_threshold, 0.2, 0.001)
	assert_almost_eq(v_cfg.run_speed_threshold, 4.0, 0.001)
	assert_almost_eq(v_cfg.animation_fps, 24.0, 0.001)
	assert_true(v_cfg.show_debug_hitbox)
	assert_false(v_cfg.slash_trail_enabled)
	assert_eq(v_cfg.slash_trail_color, Color(0.2, 0.8, 1.0, 0.9))
	assert_almost_eq(v_cfg.spin_disc_radius, 2.2, 0.001)
	assert_eq(v_cfg.spin_disc_color, Color(1.0, 0.5, 0.2, 0.85))
	assert_almost_eq(v_cfg.max_shadow_scale, 1.25, 0.001)
	assert_almost_eq(v_cfg.min_shadow_scale, 0.35, 0.001)
	assert_almost_eq(v_cfg.max_shadow_alpha, 0.75, 0.001)
	assert_almost_eq(v_cfg.min_shadow_alpha, 0.12, 0.001)

	player.free()


func test_durazno_model_scale_default_and_live_propagation() -> void:
	var player := GodotPlayerController.new()
	player.setup(null)

	assert_almost_eq(player.durazno_model_scale, 0.68, 0.001, "Escala por defecto de Durazno debe ser 0.68")
	var v_cfg := player.get_visual_config()
	assert_almost_eq(v_cfg.durazno_model_scale, 0.68, 0.001, "CharacterVisualConfig debe recibir 0.68")

	var model_node := player.get_visual_adapter().get_model_instance()
	assert_not_null(model_node, "Debe instanciarse DuraznoCharacter")
	assert_almost_eq(model_node.scale.x, 0.68, 0.001, "El nodo 3D debe iniciar con escala 0.68")

	player.durazno_model_scale = 0.74
	assert_almost_eq(model_node.scale.y, 0.74, 0.001, "Cambiar durazno_model_scale debe actualizar el modelo en vivo")

	player.free()
