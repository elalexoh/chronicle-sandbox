class_name TestGrassWindGustEffects
extends GutTestLite
## Pruebas unitarias para Ráfagas de Viento e Impacto en Pasto (Spec 54)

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
		_visual_pivot = null
	if _parent_body != null:
		_parent_body.free()
		_parent_body = null


func test_wind_gust_components_built_and_attached() -> void:
	## RF-01: Componentes visuales de ráfaga de viento instanciados en _visual_pivot
	var ring := _adapter.get_wind_gust_ring_mesh()
	var puffs := _adapter.get_grass_wind_puff_particles()

	assert_not_null(ring, "WindGustRingMesh debe estar instanciado")
	assert_not_null(puffs, "GrassWindPuffParticles debe estar instanciado")
	assert_eq(ring.get_parent(), _visual_pivot, "El anillo de viento debe estar anclado a _visual_pivot")
	assert_eq(puffs.get_parent(), _visual_pivot, "Las partículas de viento deben estar ancladas a _visual_pivot")


func test_attack_3_finisher_triggers_wind_gust_on_grass() -> void:
	## RF-02: El 3er golpe dispara ráfaga de viento frontal sobre césped
	_adapter.set_forced_surface_type_for_testing("grass")

	var emitted_data := []
	_adapter.ground_impact_wind_triggered.connect(func(pos: Vector3, radius: float, strength: float, duration: float):
		emitted_data.append({"pos": pos, "radius": radius, "strength": strength, "duration": duration})
	)

	var dur3: float = 38.0 / 60.0
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, dur3 * 0.45)

	assert_eq(emitted_data.size(), 1, "Debe emitirse 1 señal de ráfaga de viento")
	if emitted_data.size() > 0:
		var data: Dictionary = emitted_data[0]
		assert_almost_eq(data["radius"], 2.2, 0.05, "El radio del finisher debe ser ~2.2m")
		assert_almost_eq(data["strength"], 0.85, 0.05, "La fuerza de flexión debe ser ~0.85")
		assert_almost_eq(data["duration"], 0.28, 0.05, "La duración de la ráfaga debe ser ~0.28s")

	var ring := _adapter.get_wind_gust_ring_mesh()
	assert_true(ring.visible, "El anillo visual de viento debe estar visible en el impacto")


func test_spin_attack_triggers_radial_360_wind_gust() -> void:
	## RF-02: El Spin Attack genera ráfaga concéntrica de 3.0m a 360°
	_adapter.set_forced_surface_type_for_testing("grass")

	var emitted_data := []
	_adapter.ground_impact_wind_triggered.connect(func(pos: Vector3, radius: float, strength: float, duration: float):
		emitted_data.append({"pos": pos, "radius": radius, "strength": strength, "duration": duration})
	)

	var dur_spin: float = 36.0 / 60.0
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGE_ATTACK, dur_spin * 0.25)

	assert_eq(emitted_data.size(), 1, "Debe emitirse 1 señal de viento para el ataque giratorio")
	if emitted_data.size() > 0:
		var data: Dictionary = emitted_data[0]
		assert_almost_eq(data["radius"], 3.0, 0.05, "Radio de giro concéntrico ~3.0m")
		assert_almost_eq(data["strength"], 0.80, 0.05, "Fuerza ~0.80")


func test_combo_slashes_trigger_micro_wind_gusts() -> void:
	## RF-02: Los golpes 1 y 2 generan micro-ráfagas sutiles (radio 1.2m)
	_adapter.set_forced_surface_type_for_testing("grass")

	var emitted_data := []
	_adapter.ground_impact_wind_triggered.connect(func(pos: Vector3, radius: float, strength: float, duration: float):
		emitted_data.append({"pos": pos, "radius": radius, "strength": strength, "duration": duration})
	)

	var dur1: float = 26.0 / 60.0
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, dur1 * 0.25)

	assert_eq(emitted_data.size(), 1, "Golpe 1 debe emitir micro-ráfaga")
	if emitted_data.size() > 0:
		var data: Dictionary = emitted_data[0]
		assert_almost_eq(data["radius"], 1.2, 0.05, "Micro-ráfaga radio ~1.2m")
		assert_almost_eq(data["strength"], 0.45, 0.05, "Fuerza suave ~0.45")


func test_wind_gust_silent_on_non_grass_surface() -> void:
	## RF-04: En superficies no-pasto (metal/aire) no se emite ráfaga de hierba
	_adapter.set_forced_surface_type_for_testing("metal")

	var emitted_count: int = 0
	_adapter.ground_impact_wind_triggered.connect(func(_p: Vector3, _r: float, _s: float, _d: float):
		emitted_count += 1
	)

	var dur3: float = 38.0 / 60.0
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, dur3 * 0.45)

	assert_eq(emitted_count, 0, "No debe emitirse ráfaga de hierba en impacto de metal")


func test_forest_level_syncs_wind_gust_to_grass_shader() -> void:
	## RF-03: ForestLevel actualiza parámetros de onda de viento al pasto
	var forest := ForestLevel.new()
	forest.trigger_melee_impact_wind(Vector3(12.0, 0.0, 8.0), 2.5, 0.90, 0.30)

	assert_eq(forest.get_shockwave_pos(), Vector3(12.0, 0.0, 8.0), "Posición de impacto de viento registrada")
	assert_almost_eq(forest._shockwave_max_radius, 2.5, 0.01, "Radio máximo de ráfaga registrado")
	assert_almost_eq(forest._shockwave_strength_mult, 0.90, 0.01, "Multiplicador de fuerza registrado")
	assert_almost_eq(forest._shockwave_duration, 0.30, 0.01, "Duración de ráfaga registrada")

	forest.free()
