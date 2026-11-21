extends GutTestLite

## Suite de pruebas unitarias para Impact Frame de Anime, Micro-Hitstop y Onda de Choque (Spec 42).

var _root_node: Node3D
var _adapter: GodotMagicVisualAdapter
var _fake_input: FakePlayerInput
var _magic_core: MagicCasterCore


func before_each() -> void:
	_root_node = Node3D.new()
	_fake_input = FakePlayerInput.new()
	_adapter = GodotMagicVisualAdapter.new()
	_magic_core = MagicCasterCore.new(MagicSpellConfig.new(), _fake_input, _adapter)
	_adapter.setup(_root_node, _magic_core)


func after_each() -> void:
	if _adapter != null:
		_adapter.clean_up()
	if _root_node != null and is_instance_valid(_root_node):
		_root_node.free()


func test_impact_frame_inactive_on_single_stack() -> void:
	var spell_data: Dictionary = {"element": "PYRA", "display_name": "Pyra"}
	_adapter.on_spell_cast(spell_data, Vector3.ZERO, 1)

	assert_false(_adapter.is_impact_frame_active(), "El Impact Frame NO debe activarse en stack 1x")
	assert_false(_adapter.is_hitstop_active(), "El hitstop NO debe activarse en stack 1x")

	var frame_rect: ColorRect = _adapter.get_impact_frame_rect()
	if frame_rect != null:
		assert_false(frame_rect.visible, "El ColorRect de fondo negro debe estar oculto en stack 1x")


func test_impact_frame_triggers_on_max_stack() -> void:
	var spell_data: Dictionary = {"element": "FULGOR", "display_name": "Thundaga"}
	_adapter.on_spell_cast(spell_data, Vector3(2.0, 0.0, 2.0), 3)

	assert_true(_adapter.is_impact_frame_active(), "El Impact Frame DEBE activarse en stack 3x (máximo)")
	assert_true(_adapter.is_hitstop_active(), "El hitstop DEBE activarse en stack 3x")

	var frame_rect: ColorRect = _adapter.get_impact_frame_rect()
	assert_not_null(frame_rect, "Debe existir _impact_frame_rect en el HUD layer")
	assert_true(frame_rect.visible, "El fondo negro de alto contraste debe estar visible")

	# Simular avance del temporizador de 2 frames (~0.05s)
	_adapter.sync_visuals(0.06)
	assert_false(_adapter.is_impact_frame_active(), "El Impact Frame debe ocultarse tras expirar sus 2 frames")
	assert_false(frame_rect.visible, "El fondo negro debe volver a estar invisible")


func test_explosion_scaling_is_contained() -> void:
	# Stack 1: Contenida y elegante (~0.55m de elevación y pixel_size 0.009)
	var spell_1: Dictionary = {"element": "PYRA", "display_name": "Pyra"}
	_adapter.on_spell_cast(spell_1, Vector3.ZERO, 1)
	var bursts_1 := _adapter.get_active_bursts()
	var vfx_1 := bursts_1[0].get("vfx") as RetroVFXSprite3D
	var sparks_1 := bursts_1[0].get("sparks") as CPUParticles3D

	assert_almost_eq(vfx_1.pixel_size, 0.009, 0.001, "La escala de stack 1 debe ser contenida (pixel_size ~0.009)")
	assert_almost_eq(vfx_1.position.y, 0.55, 0.05, "La altura central de stack 1 debe ser contenida (~0.55m)")
	assert_eq(sparks_1.amount, 14, "Stack 1 debe emitir 14 chispas contenidas")

	_adapter.clean_up()
	_adapter.setup(_root_node, _magic_core)

	# Stack 3: Progresivamente más imponente (~1.15m de elevación y pixel_size 0.018)
	var spell_3: Dictionary = {"element": "PYRA", "display_name": "Firaga"}
	_adapter.on_spell_cast(spell_3, Vector3.ZERO, 3)
	var bursts_3 := _adapter.get_active_bursts()
	var vfx_3 := bursts_3[0].get("vfx") as RetroVFXSprite3D
	var sparks_3 := bursts_3[0].get("sparks") as CPUParticles3D

	assert_almost_eq(vfx_3.pixel_size, 0.018, 0.001, "Stack 3 debe ser el doble de grande (pixel_size ~0.018)")
	assert_almost_eq(vfx_3.position.y, 1.15, 0.05, "Stack 3 debe ser más alto (~1.15m)")
	assert_eq(sparks_3.amount, 44, "Stack 3 debe emitir 44 chispas volumétricas")


func test_forest_level_impact_effects_and_shockwave() -> void:
	var forest := ForestLevel.new()
	forest.trigger_impact_effects(Vector3(5.0, 0.0, -3.0), 3)

	assert_true(forest.get_shake_timer() > 0.0, "Stack 3x debe activar el screen shake")
	assert_almost_eq(forest.get_shockwave_pos().x, 5.0, 0.01, "La onda de choque debe originarse en la posición X del impacto")
	assert_almost_eq(forest.get_shockwave_pos().z, -3.0, 0.01, "La onda de choque debe originarse en la posición Z del impacto")

	forest.free()
