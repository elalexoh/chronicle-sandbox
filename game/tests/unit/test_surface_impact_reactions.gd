extends GutTestLite
## Suite de pruebas unitarias para Reacciones de Impacto por Superficie:
## Chispas Metálicas vs Efectos de Pasto Distintivos (Spec 49).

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


func test_air_swing_is_completely_clean() -> void:
	## RF-01 / RF-06: Blandir la espada en el aire mantiene la estela limpia sin chispas ni partículas
	_adapter.set_forced_surface_type_for_testing("air")
	var sparks := _adapter.get_sparks_particles()
	var blades := _adapter.get_grass_blades_particles()
	var turf := _adapter.get_grass_turf_particles()
	var swirl := _adapter.get_grass_swirl_particles()
	var arc_mesh := _adapter.get_slash_arc_mesh()

	assert_not_null(sparks, "Partículas de chispas instanciadas")
	assert_not_null(blades, "Partículas de briznas instanciadas")
	assert_not_null(turf, "Partículas de tierra/socavón instanciadas")
	assert_not_null(swirl, "Partículas de torbellino instanciadas")

	# Golpe 1 al aire
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.18)
	assert_false(sparks.emitting, "Sin chispas al cortar el aire en Golpe 1")
	assert_false(blades.emitting, "Sin briznas de pasto al cortar el aire")
	assert_true(arc_mesh.visible, "Estela blanca de la espada visible y limpia")

	# Finisher (Golpe 3) al aire
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.40)
	assert_false(sparks.emitting, "Sin chispas al golpear al aire en Golpe 3")
	assert_false(turf.emitting, "Sin polvo ni tierra en el aire")

	# Giro (Spin Attack) al aire
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGE_ATTACK, 0.20)
	assert_false(sparks.emitting, "Sin chispas en giro al aire")
	assert_false(swirl.emitting, "Sin vórtice de hojas en el aire")


func test_metal_surface_impact_triggers_sparks() -> void:
	## RF-02: Las chispas solo se disparan al golpear objetivos/superficies de metal
	var target := CombatTargetCore.new("iron_dummy", "Maniquí de Hierro", 100, 5, true, Vector3.ZERO)
	assert_eq(target.get_surface_material(), "metal", "El material por defecto del target es metal")

	var fake_feedback := FakeCombatFeedback.new()
	var combat_cfg := MeleeCombatConfig.new()
	var fake_input := FakePlayerInput.new()
	var combat_core := MeleeCombatCore.new(combat_cfg, fake_input)
	var resolver := CombatResolverCore.new(combat_cfg, fake_feedback)

	# Simular golpe activo
	fake_input.button_a_just_pressed = true
	combat_core.step_combat(true, false, 0.0, 0.2, 1.0 / 60.0)
	# Avanzar hasta frame activo
	for _i in range(combat_cfg.attack_1_active_start):
		combat_core.step_combat(true, false, 0.0, 0.2, 1.0 / 60.0)

	var hits: int = resolver.resolve_active_hitbox(Vector3.ZERO, 0.0, combat_core, [target])
	assert_eq(hits, 1, "Debe conectar 1 impacto")
	assert_eq(fake_feedback.hit_events.size(), 1)
	assert_eq(fake_feedback.hit_events[0]["surface_material"], "metal", "Propaga material metal al feedback")

	# Visual: emit_metal_sparks activa CPUParticles3D
	var sparks := _adapter.get_sparks_particles()
	assert_false(sparks.emitting)
	_adapter.emit_metal_sparks(Vector3(0.0, 0.5, 0.5), Vector3(0.0, 1.0, 0.0))
	assert_true(sparks.emitting, "Chispas activadas tras contacto con metal")


func test_grass_combo_slashes_emit_directional_blades() -> void:
	## RF-03: Tajos 1 y 2 en pasto expulsan briznas verdes direccionales
	_adapter.set_forced_surface_type_for_testing("grass")
	var blades := _adapter.get_grass_blades_particles()
	var sparks := _adapter.get_sparks_particles()

	assert_false(blades.emitting, "Briznas inactivas inicialmente")

	# Golpe 1 en fase activa sobre pasto
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.18)
	assert_true(blades.emitting, "Briznas verdes activadas en Golpe 1 sobre pasto")
	assert_false(sparks.emitting, "Cero chispas metálicas en pasto")

	blades.emitting = false
	# Golpe 2 en fase activa sobre pasto
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_2, 0.20)
	assert_true(blades.emitting, "Briznas verdes activadas en Golpe 2 sobre pasto")
	assert_false(sparks.emitting, "Cero chispas metálicas en pasto")


func test_grass_finisher_impact_emits_turf_gouge() -> void:
	## RF-04: El Finisher descendente contra el césped produce impacto de tierra y hierba
	_adapter.set_forced_surface_type_for_testing("grass")
	var turf := _adapter.get_grass_turf_particles()
	var ground_impact := _adapter.get_ground_impact_mesh()
	var sparks := _adapter.get_sparks_particles()

	assert_false(turf.emitting, "Tierra inactiva inicialmente")

	# Finisher en anticipación (t = 0.0) -> inactivo
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.0)
	assert_false(turf.emitting, "Tierra inactiva durante anticipación")

	# Finisher al clavar espada en el suelo (t = 0.40)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.40)
	assert_true(turf.emitting, "Impacto de tierra y hierba activado en el choque con el suelo")
	assert_true(ground_impact.visible, "Onda de choque circular visible")
	assert_false(sparks.emitting, "Cero chispas metálicas en pasto")


func test_grass_spin_attack_emits_360_swirl() -> void:
	## RF-05: El ataque giratorio 360° en pasto produce un torbellino expansivo de hojas verdes
	_adapter.set_forced_surface_type_for_testing("grass")
	var swirl := _adapter.get_grass_swirl_particles()
	var disc_mesh := _adapter.get_spin_disc_mesh()
	var sparks := _adapter.get_sparks_particles()

	assert_false(swirl.emitting, "Vórtice inactivo inicialmente")

	# Giro en fase activa
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGE_ATTACK, 0.20)
	assert_true(swirl.emitting, "Vórtice circular 360° de hojas activado durante Spin Attack en pasto")
	assert_true(disc_mesh.visible, "Disco luminoso de corte visible")
	assert_false(sparks.emitting, "Cero chispas metálicas en pasto")
