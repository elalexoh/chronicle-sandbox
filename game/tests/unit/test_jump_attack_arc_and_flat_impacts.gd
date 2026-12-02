extends GutTestLite
## Suite de pruebas unitarias para Arco Fluido de Ataque Aéreo y Desacoplamiento Plano de Impactos (Spec 50).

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


func test_jump_attack_preserves_horizontal_momentum() -> void:
	## RF-01 / RF-02: La inercia horizontal (X/Z) se conserva al atacar en el aire
	var player_ctrl := GodotPlayerController.new()
	player_ctrl.setup(null, 1.4, 0.35)

	# Simular carrera con salto hacia adelante y hangtime opcional activado
	player_ctrl.jump_attack_hangtime_frames = 5
	var combat_core := player_ctrl.get_combat_core()
	var input_adapter := player_ctrl.get_input_adapter()

	input_adapter.set_ignore_hardware_inputs(true)
	input_adapter.set_simulated_key(KEY_S, true)
	player_ctrl.set_force_floor_for_testing(true)
	for _i in range(15):
		input_adapter.poll_frame()
		player_ctrl.step_physics(1.0 / 60.0, true)
	player_ctrl.set_force_floor_for_testing(false)
	player_ctrl.velocity.y = 4.5

	# Presionar ataque en el aire manteniendo dirección frontal (+Z)
	input_adapter.set_simulated_key(KEY_J, true)
	input_adapter.poll_frame()
	player_ctrl.step_physics(1.0 / 60.0, true)
	input_adapter.set_simulated_key(KEY_J, false)
	input_adapter.poll_frame()

	assert_eq(combat_core.get_state(), MeleeCombatCore.STATE_JUMP_ATTACK, "Inicia JUMP_ATTACK en el aire")
	assert_true(combat_core.is_jump_attack_hangtime(), "Inicia en fase de hangtime")

	# Verificar que la velocidad horizontal NO se frenó a cero
	assert_true(
		player_ctrl.velocity.z > 2.0,
		"La velocidad frontal Z (%.2f m/s) debe preservarse y no caer a 0.0" % player_ctrl.velocity.z
	)

	# Durante los frames de hangtime, la velocidad horizontal sigue fluyendo hacia adelante
	for _i in range(3):
		player_ctrl.step_physics(1.0 / 60.0, true)
		assert_true(
			player_ctrl.velocity.z > 2.0,
			"Durante hangtime se mantiene la inercia frontal Z (%.2f m/s)" % player_ctrl.velocity.z
		)

	player_ctrl.free()


func test_ground_impact_mesh_stays_strictly_flat() -> void:
	## RF-03 / RF-04: El disco de impacto en suelo permanece horizontal plano (X=0, Z=0)
	var impact_mesh := _adapter.get_ground_impact_mesh()
	assert_not_null(impact_mesh, "Malla de impacto en suelo instanciada")
	assert_eq(impact_mesh.get_parent(), _visual_pivot, "Debe ser hija directa de _visual_pivot para desacoplar del torso")

	# Ejecutar Finisher (Golpe 3) en el momento de impacto contra el suelo (t = 0.40s)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.40)
	assert_true(impact_mesh.visible, "Onda de choque visible al golpear el suelo")

	# Las rotaciones de cabeceo (X) y alabeo (Z) deben ser exactamente cero respecto al plano horizontal
	assert_almost_eq(impact_mesh.rotation.x, 0.0, 0.001, "La rotación X debe ser plana (0.0 rad)")
	assert_almost_eq(impact_mesh.rotation.z, 0.0, 0.001, "La rotación Z debe ser plana (0.0 rad)")
	assert_almost_eq(impact_mesh.position.y, 0.02, 0.005, "La altura debe ser Y=0.02m rasante al suelo")


func test_grass_turf_particles_stay_on_visual_pivot() -> void:
	## RF-03: Las partículas de tierra/césped están ancladas a _visual_pivot y orientadas hacia arriba
	var turf := _adapter.get_grass_turf_particles()
	assert_not_null(turf, "Partículas de tierra/césped instanciadas")
	assert_eq(turf.get_parent(), _visual_pivot, "Debe ser hija de _visual_pivot")
	assert_almost_eq(turf.rotation.x, 0.0, 0.001, "Rotación X nula")
	assert_almost_eq(turf.rotation.z, 0.0, 0.001, "Rotación Z nula")
	assert_almost_eq(turf.position.y, 0.02, 0.005, "Altura Y rasante al césped")
