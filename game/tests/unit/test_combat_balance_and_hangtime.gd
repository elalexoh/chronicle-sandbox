extends GutTestLite
## Suite de pruebas unitarias para Rebalanceo de Impulsos, Hangtime Aéreo y Chispas Retro (Spec 48).

var _visual_pivot: Node3D
var _parent_body: Node3D
var _adapter: GodotCharacterVisualAdapter
var _config: CharacterVisualConfig


func before_each() -> void:
	_visual_pivot = Node3D.new()
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()
	_config.slash_trail_enabled = true
	_adapter = GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)


func after_each() -> void:
	if _visual_pivot != null:
		_visual_pivot.free()
	if _parent_body != null:
		_parent_body.free()


func test_combo_forward_step_progression_balance() -> void:
	## RN-01: Progresión compacta y balanceada de impulso frontal (Golpe 1: 170, Golpe 2: 230, Golpe 3: 307)
	var cfg := MeleeCombatConfig.new()

	assert_eq(cfg.attack_1_step_fx32, 170, "Golpe 1 tiene un micro-paso compacto de 170 fx32")
	assert_eq(cfg.attack_2_step_fx32, 230, "Golpe 2 tiene un paso frontal moderado de 230 fx32")
	assert_eq(cfg.attack_3_step_fx32, 307, "Golpe 3 tiene un paso frontal controlado de 307 fx32 (~0.75 m)")
	assert_eq(cfg.attack_3_step_frames, 10, "Golpe 3 distribuye el paso a lo largo de 10 frames")

	assert_true(
		cfg.attack_1_step_fx32 < cfg.attack_2_step_fx32,
		"Golpe 2 avanza más que Golpe 1"
	)
	assert_true(
		cfg.attack_2_step_fx32 < cfg.attack_3_step_fx32,
		"Golpe 3 avanza más que Golpe 2"
	)
	assert_true(
		cfg.attack_3_step_fx32 < 1200,
		"El finisher no debe catapultar al personaje exageradamente hacia adelante"
	)


func test_jump_attack_hangtime_and_smooth_descent() -> void:
	## RN-02: Hangtime de 5 frames con suspensión en el aire seguido de descenso suave
	var cfg := MeleeCombatConfig.new()
	cfg.jump_attack_hangtime_frames = 5
	var fake_input := FakePlayerInput.new()
	var combat_core := MeleeCombatCore.new(cfg, fake_input)
	var tick_60hz: float = 1.0 / 60.0

	assert_eq(cfg.jump_attack_hangtime_frames, 5, "La anticipación en el aire dura 5 frames a 60 Hz")
	assert_eq(cfg.jump_attack_plunge_speed_fx32, 330, "Velocidad de picada suavizada a 330 fx32 (~4.83 m/s)")
	assert_eq(cfg.jump_attack_forward_step_fx32, 170, "Paso frontal aéreo suave de 170 fx32")

	# Iniciar ataque aéreo
	fake_input.button_a_just_pressed = true
	var facing: float = combat_core.step_combat(false, false, 0.0, 0.2, tick_60hz)
	fake_input.button_a_just_pressed = false

	assert_eq(combat_core.get_state(), MeleeCombatCore.STATE_JUMP_ATTACK)

	# Durante los 5 frames de hangtime, está suspendido y no pica
	for frame in range(1, cfg.jump_attack_hangtime_frames + 1):
		assert_true(combat_core.is_jump_attack_hangtime(), "Frame %d debe ser hangtime" % frame)
		assert_false(combat_core.is_jump_attack_plunging(), "Frame %d no debe estar picando" % frame)
		var hang_vel: Vector3 = combat_core.get_step_forward_velocity(facing)
		assert_almost_eq(hang_vel.x, 0.0, 0.001, "Velocidad X nula en hangtime")
		assert_almost_eq(hang_vel.z, 0.0, 0.001, "Velocidad Z nula en hangtime")
		if frame < cfg.jump_attack_hangtime_frames:
			combat_core.step_combat(false, false, facing, 0.2, tick_60hz)

	# Al avanzar al siguiente frame (frame 6), se activa la fase de picada
	combat_core.step_combat(false, false, facing, 0.2, tick_60hz)
	assert_false(combat_core.is_jump_attack_hangtime(), "Ya no está en hangtime tras frame 5")
	assert_true(combat_core.is_jump_attack_plunging(), "Entra en picada tras el hangtime")
	var plunge_vel: Vector3 = combat_core.get_step_forward_velocity(facing)
	assert_true(plunge_vel.length_squared() > 0.0, "Tiene impulso suave hacia adelante durante el descenso")


func test_speed_lines_completely_removed() -> void:
	## RN-03: Remoción total de líneas cinéticas y uso exclusivo de chispas retro
	var sparks := _adapter.get_sparks_particles()
	assert_not_null(sparks, "RetroSparksParticles instanciado correctamente")

	# Verificar que no exista ningún nodo SpeedLinesMesh bajo el pivot
	var found_speed_lines: bool = false
	if _visual_pivot != null:
		for child in _visual_pivot.find_children("*SpeedLine*", "", true, false):
			found_speed_lines = true
			break
	assert_false(found_speed_lines, "No debe existir ninguna malla de SpeedLines en la jerarquía visual")


func test_retro_sparks_burst_trigger_on_finisher() -> void:
	## RN-04: Emisión de chispas retro al impactar metal
	var sparks := _adapter.get_sparks_particles()
	assert_not_null(sparks, "RetroSparksParticles presente")

	# Al blandir en el aire, las chispas están apagadas
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.35)
	assert_false(sparks.emitting, "Chispas inactivas al atacar al aire")

	# Al conectar contra metal, se emiten chispas
	_adapter.emit_metal_sparks(Vector3(0.0, 0.1, 0.65), Vector3(0.0, 1.0, 0.0))
	assert_true(sparks.emitting, "Chispas activadas al golpear metal")
