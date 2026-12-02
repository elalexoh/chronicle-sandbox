extends "res://tests/test_case.gd"


class FakeJumpInput:
	extends PlayerInputPort
	var dpad: Vector2 = Vector2.ZERO
	var a_pressed: bool = false
	var prev_a: bool = false

	func get_dpad_vector() -> Vector2:
		return dpad

	func is_button_a_held() -> bool:
		return a_pressed

	func is_button_a_just_pressed() -> bool:
		var jp := a_pressed and not prev_a
		return jp

	func commit() -> void:
		prev_a = a_pressed


func test_jump_attack_holds_air_state_past_28_frames_until_floor_contact() -> void:
	var cfg := MeleeCombatConfig.new()
	var inp := FakeJumpInput.new()
	var core := MeleeCombatCore.new(cfg, inp)

	inp.a_pressed = true
	core.step_combat(false, false, 0.0, 0.25, 1.0 / 60.0)
	inp.commit()
	inp.a_pressed = false
	inp.commit()
	assert_eq(core.get_state(), MeleeCombatCore.STATE_JUMP_ATTACK)

	for _i in range(45):
		core.step_combat(false, false, 0.0, 0.25, 1.0 / 60.0)
		inp.commit()

	assert_eq(core.get_state(), MeleeCombatCore.STATE_JUMP_ATTACK, "En caída desde altura debe sostener STATE_JUMP_ATTACK más allá de 28 frames")
	assert_true(core.is_jump_attack_plunging())
	assert_false(core.is_jump_attack_landing())

	core.step_combat(true, false, 0.0, 0.25, 1.0 / 60.0)
	assert_true(core.is_jump_attack_landing(), "Al tocar suelo debe entrar en recuperación de aterrizaje")


func test_jump_attack_landing_cancels_by_movement_or_attack_after_cancel_frame() -> void:
	var cfg := MeleeCombatConfig.new()
	var inp := FakeJumpInput.new()
	var core := MeleeCombatCore.new(cfg, inp)

	inp.a_pressed = true
	core.step_combat(false, false, 0.0, 0.25, 1.0 / 60.0)
	inp.commit()
	inp.a_pressed = false
	inp.commit()

	# Tocar suelo
	core.step_combat(true, false, 0.0, 0.25, 1.0 / 60.0)
	assert_true(core.is_jump_attack_landing())

	# Antes de jump_attack_landing_cancel_frame (frame 2 y 3), no cancela por movimiento
	inp.dpad = Vector2(0.0, 1.0)
	core.step_combat(true, false, 0.0, 0.25, 1.0 / 60.0)
	core.step_combat(true, false, 0.0, 0.25, 1.0 / 60.0)
	assert_true(core.is_jump_attack_landing(), "Durante los primeros frames debe absorber el impacto")

	# Al llegar a jump_attack_landing_cancel_frame (frame 4), el movimiento cancela a IDLE
	core.step_combat(true, false, 0.0, 0.25, 1.0 / 60.0)
	assert_eq(core.get_state(), MeleeCombatCore.STATE_IDLE, "Tras cancel_frame el movimiento debe cancelar la recuperación")

	# Nuevo salto + ataque -> cancelar con ATTACK_1 tras frame 4
	inp.dpad = Vector2.ZERO
	inp.a_pressed = true
	core.step_combat(false, false, 0.0, 0.25, 1.0 / 60.0)
	inp.commit()
	inp.a_pressed = false
	inp.commit()
	core.step_combat(true, false, 0.0, 0.25, 1.0 / 60.0)
	core.step_combat(true, false, 0.0, 0.25, 1.0 / 60.0)
	core.step_combat(true, false, 0.0, 0.25, 1.0 / 60.0)
	inp.a_pressed = true
	core.step_combat(true, false, 0.0, 0.25, 1.0 / 60.0)
	assert_eq(core.get_state(), MeleeCombatCore.STATE_ATTACK_1, "Tras cancel_frame pulsar ataque debe encadenar a STATE_ATTACK_1")


func test_jump_attack_ground_impact_only_triggers_on_landing_and_switches_to_land_clip() -> void:
	var pivot := Node3D.new()
	var body := Node3D.new()
	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = cfg.durazno_model_resource_path
	var adapter := GodotCharacterVisualAdapter.new(pivot, body, cfg)

	adapter.set_jump_attack_landing(false, 0)
	adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_ATTACK, 0.45)
	var impact_mesh: MeshInstance3D = pivot.find_child("GroundImpactShockwaveMesh", true, false) as MeshInstance3D
	assert_not_null(impact_mesh)
	assert_false(impact_mesh.visible, "Mientras esté en el aire no debe mostrar onda de impacto en el suelo")
	assert_eq(adapter.get_animation_player().current_animation, "Durazno_Jump_Attack")

	adapter.set_jump_attack_landing(true, 2)
	adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_ATTACK, 0.50)
	assert_true(impact_mesh.visible, "Al aterrizar debe disparar inmediatamente la onda de impacto en el suelo")
	assert_eq(adapter.get_animation_player().current_animation, "Durazno_Land", "Al aterrizar debe transicionar al clip Durazno_Land")

	pivot.free()
	body.free()


func test_jump_attack_default_zero_hangtime_and_natural_gravity() -> void:
	var cfg := MeleeCombatConfig.new()
	assert_eq(cfg.jump_attack_hangtime_frames, 0, "Por defecto no debe haber resistencia/hangtime en el aire")
	assert_true(cfg.jump_attack_use_natural_gravity, "Por defecto debe usar gravedad natural del salto")

	var player := GodotPlayerController.new()
	player.setup(null, 1.4, 0.35)
	player.velocity = Vector3(0.0, 4.0, 3.5)
	var combat_core := player.get_combat_core()
	var input_adapter := player.get_input_adapter()

	input_adapter.set_ignore_hardware_inputs(true)
	input_adapter.set_simulated_key(KEY_S, true)
	input_adapter.set_simulated_key(KEY_J, true)
	input_adapter.poll_frame()
	player.step_physics(1.0 / 60.0, true)
	input_adapter.set_simulated_key(KEY_J, false)
	input_adapter.poll_frame()

	assert_eq(combat_core.get_state(), MeleeCombatCore.STATE_JUMP_ATTACK)
	assert_false(combat_core.is_jump_attack_hangtime(), "Con hangtime=0 no debe entrar en suspensión aérea")
	assert_true(player.velocity.y > 0.0, "Con gravedad natural debe conservar el arco ascendente del salto sin frenar ni picar forzado")
	assert_true(player.velocity.z > 3.0, "Debe conservar la inercia horizontal sin resistencia")

	player.free()
