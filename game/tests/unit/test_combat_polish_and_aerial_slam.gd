extends GutTestLite
## Suite de pruebas unitarias para Pulido de Combate, Transiciones Suaves,
## Líneas Cinéticas y Ataque Aéreo en Picada (Spec 47).

var _visual_pivot: Node3D
var _parent_body: Node3D
var _adapter: GodotCharacterVisualAdapter
var _config: CharacterVisualConfig


func before_each() -> void:
	_visual_pivot = Node3D.new()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(_visual_pivot)
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()
	_config.slash_trail_enabled = true
	_adapter = GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)


func after_each() -> void:
	if _visual_pivot != null:
		if _visual_pivot.get_parent() != null:
			_visual_pivot.get_parent().remove_child(_visual_pivot)
		_visual_pivot.free()
	if _parent_body != null:
		_parent_body.free()


func test_attack_2_horizontal_sweep_clean_trajectory() -> void:
	## RN-01: Revés horizontal limpio de izquierda a derecha a la altura del pecho
	var arm_r := _adapter.get_right_arm_node()
	var sword := _adapter.get_sword_pivot()
	var arc_mesh := _adapter.get_slash_arc_mesh()

	assert_not_null(arm_r, "Brazo derecho presente")
	assert_not_null(sword, "Pivote de espada presente")
	assert_not_null(arc_mesh, "Malla de estela presente")

	# Inicio de ATTACK_2 (recogido en flanco izquierdo)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_2, 0.0)
	var arm_y_start: float = arm_r.rotation.y
	var sword_y_start: float = sword.rotation.y
	assert_true(arm_y_start > 0.5, "El brazo derecho inicia recogido en el flanco izquierdo (Y > 0.5)")
	assert_true(sword_y_start > 0.5, "La espada inicia orientada hacia la izquierda (Y > 0.5)")

	# Fase activa de barrido horizontal (~0.20s)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_2, 0.20)
	var arm_y_active: float = arm_r.rotation.y
	var sword_y_active: float = sword.rotation.y
	assert_true(arm_y_active < arm_y_start, "El brazo debe rotar de izquierda a derecha (Y desciende hacia valores negativos)")
	assert_true(sword_y_active < sword_y_start, "La espada debe barrer hacia el flanco derecho (Y desciende hacia valores negativos)")
	assert_true(arc_mesh.visible, "El arco de corte debe estar visible durante el golpe 2")


func test_idle_recovery_smooth_transition() -> void:
	## RN-02: Transición amortiguada hacia IDLE sin teletransporte en 1 frame
	var arm_r := _adapter.get_right_arm_node()
	var sword := _adapter.get_sword_pivot()

	# 1. Ejecutar golpe 1 a mitad del tajo
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.18)
	var sword_rot_during_attack: Vector3 = sword.rotation
	assert_true(absf(sword_rot_during_attack.y) > 0.1, "La espada está en pose de corte activa")

	# 2. Transicionar a IDLE en t = 0.016s (primer frame tras terminar el ataque)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.016)
	var sword_rot_recovering: Vector3 = sword.rotation
	assert_true(
		sword_rot_recovering.length_squared() > 0.001,
		"Durante la recuperación inercial, la espada se amortigua suavemente y no es Vector3.ZERO de golpe"
	)

	# 3. Tras 0.10s (superando los 5 frames ~0.083s), la pose debe asentarse en neutro
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.10)
	assert_almost_eq(sword.rotation.x, 0.0, 0.001, "La espada reposa en neutro al terminar la recuperación")
	assert_almost_eq(sword.rotation.y, 0.0, 0.001, "La espada reposa en neutro al terminar la recuperación")
	assert_almost_eq(sword.rotation.z, 0.0, 0.001, "La espada reposa en neutro al terminar la recuperación")


func test_attack_3_sword_tip_clamped_above_floor() -> void:
	## RN-03: La punta de la espada Executioner nunca atraviesa el suelo (Y >= 0.02m)
	var arm_r := _adapter.get_right_arm_node()
	var sword := _adapter.get_sword_pivot()
	var impact_mesh := _adapter.get_ground_impact_mesh()

	assert_not_null(impact_mesh, "Malla de impacto en suelo presente")

	# Recorrer todos los frames de ATTACK_3
	var dur3: float = 38.0 / 60.0
	for step in range(30):
		var t: float = float(step) * (dur3 / 30.0)
		_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, t)
		assert_true(
			arm_r.rotation.x <= 0.35,
			"La inclinación máxima del brazo debe estar acotada (<= 0.35 rad) para no atravesar suelo"
		)
		assert_true(
			sword.rotation.x <= 0.45,
			"La inclinación máxima de espada debe estar acotada (<= 0.45 rad) para no penetrar el suelo"
		)

	# Verificar que el efecto de impacto en suelo se activa en el momento de golpe contra el césped
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, dur3 * 0.45)
	assert_true(impact_mesh.visible, "El efecto de choque contra el suelo debe estar visible al asentar el finisher")


func test_aerial_slam_plunging_velocity_and_landing_recovery() -> void:
	## RN-04: Ataque aéreo en picada con impacto al aterrizar
	var cfg := MeleeCombatConfig.new()
	cfg.jump_attack_hangtime_frames = 5
	var fake_input := FakePlayerInput.new()
	var combat_core := MeleeCombatCore.new(cfg, fake_input)
	var tick_60hz: float = 1.0 / 60.0

	# 1. En el aire (is_on_floor = false), presionar [A] activa JUMP_ATTACK
	fake_input.button_a_just_pressed = true
	var facing: float = combat_core.step_combat(false, false, 0.0, 0.2, tick_60hz)
	fake_input.button_a_just_pressed = false

	assert_eq(combat_core.get_state(), MeleeCombatCore.STATE_JUMP_ATTACK)
	assert_true(combat_core.is_jump_attack_hangtime(), "Los primeros frames son de hangtime/anticipación aérea")
	assert_false(combat_core.is_jump_attack_plunging(), "No debe picar aún durante hangtime")

	# Avanzar los frames de hangtime (5 frames)
	for _h in range(cfg.jump_attack_hangtime_frames):
		combat_core.step_combat(false, false, facing, 0.2, tick_60hz)

	assert_true(combat_core.is_jump_attack_plunging(), "Tras el hangtime entra en fase de picada aérea (plunge)")
	assert_false(combat_core.is_jump_attack_landing(), "Aún no ha aterrizado")
	assert_true(combat_core.get_jump_attack_plunge_speed() > 4.0, "La velocidad de picada debe superar 4.0 m/s")

	var step_vel: Vector3 = combat_core.get_step_forward_velocity(facing)
	assert_true(step_vel.z > 0.0 or step_vel.length_squared() > 0.0, "Tiene impulso frontal hacia adelante durante la picada")

	# 2. Al tocar tierra (is_on_floor = true), entra en fase de aterrizaje
	combat_core.step_combat(true, false, facing, 0.2, tick_60hz)
	assert_true(combat_core.is_jump_attack_landing(), "Al tocar tierra entra en fase de aterrizaje (Landing Recovery)")
	assert_true(combat_core.is_in_attack_lock(), "Durante el impacto de aterrizaje está en attack lock")

	# 3. Avanzar los frames de recuperación de aterrizaje (8 frames)
	for _i in range(cfg.jump_attack_landing_recovery_frames):
		combat_core.step_combat(true, false, facing, 0.2, tick_60hz)

	assert_eq(combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "Al terminar la recuperación de aterrizaje vuelve a IDLE")


func test_sparks_particles_instantiated_and_synced() -> void:
	## RN-05 / Spec 48-49: Chispas retro direccionales (CPUParticles3D)
	var sparks := _adapter.get_sparks_particles()
	assert_not_null(sparks, "RetroSparksParticles debe estar instanciado")
	assert_false(sparks.emitting, "Las chispas inician inactivas")

	# Al blandir en el aire, no emite chispas (aire limpio)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.18)
	assert_false(sparks.emitting, "Chispas inactivas al atacar al aire")

	# Al conectar contra metal, emite chispas
	_adapter.emit_metal_sparks(Vector3(0.0, 0.5, 0.5), Vector3(0.0, 1.0, 0.0))
	assert_true(sparks.emitting, "Chispas activadas al golpear metal")
