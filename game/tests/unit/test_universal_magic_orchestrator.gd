class_name TestUniversalMagicOrchestrator
extends GutTestLite
## Pruebas unitarias y de integración para GodotMagicSystemOrchestrator y estilos de explosión (Spec 101).

var _world: Node3D
var _input: FakePlayerInput
var _orchestrator: GodotMagicSystemOrchestrator


func before_each() -> void:
	_world = Node3D.new()
	_input = FakePlayerInput.new()
	_orchestrator = GodotMagicSystemOrchestrator.new()


func after_each() -> void:
	if _orchestrator != null:
		_orchestrator.clean_up()
		_orchestrator.free()
		_orchestrator = null
	_input = null
	if _world != null:
		_world.free()
		_world = null


func test_disabled_mode_does_not_initialize_magic_for_hub() -> void:
	_orchestrator.setup(
		_world,
		_input,
		null,
		null,
		false,
		GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA
	)
	assert_false(_orchestrator.magic_enabled, "magic_enabled debe quedar en false")
	assert_null(_orchestrator.get_magic_caster_core(), "Con magia deshabilitada no debe crearse MagicCasterCore")
	assert_null(_orchestrator.get_magic_visual_adapter(), "Con magia deshabilitada no debe crearse GodotMagicVisualAdapter")


func test_prototype_white_aura_spawns_and_animates_on_cast() -> void:
	_orchestrator.setup(
		_world,
		_input,
		null,
		null,
		true,
		GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA
	)
	var caster: MagicCasterCore = _orchestrator.get_magic_caster_core()
	var visual: GodotMagicVisualAdapter = _orchestrator.get_magic_visual_adapter()
	assert_not_null(caster, "Debe crear MagicCasterCore cuando está habilitado")
	assert_not_null(visual, "Debe crear GodotMagicVisualAdapter cuando está habilitado")
	assert_eq(
		visual.get_explosion_style(),
		GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA,
		"El estilo por defecto debe ser PROTOTYPE_WHITE_AURA"
	)

	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_MAGICITE, LootDropConfig.ITEM_MAGICITE_PYRA, 3)

	_input.button_y_held = true
	caster.step_magic(Vector3.ZERO, 0.0, true, false, inv, [], 1.0 / 60.0)
	_orchestrator.tick_visuals(1.0 / 60.0)
	assert_true(caster.has_active_ring(), "Mantener [Y] debe activar el Target Ring")

	var magic_root := _world.get_node_or_null("MagicVisualAdapterRoot")
	assert_not_null(magic_root, "Debe existir MagicVisualAdapterRoot en el mundo")
	var active_ring := magic_root.get_node_or_null("ActiveTargetRing") as Node3D
	assert_not_null(active_ring, "Debe existir ActiveTargetRing")
	assert_true(active_ring.visible, "ActiveTargetRing debe ser visible en el suelo mientras se mantiene [Y]")
	var floor_mesh := active_ring.get_node_or_null("ActiveFloorRingMesh") as MeshInstance3D
	assert_not_null(floor_mesh, "Debe existir ActiveFloorRingMesh para que el anillo se vea en el suelo sin depender de pasto")
	assert_true(floor_mesh.visible, "ActiveFloorRingMesh debe estar visible")

	_input.button_y_held = false
	caster.step_magic(Vector3.ZERO, 0.0, true, false, inv, [], 1.0 / 60.0)
	_orchestrator.tick_visuals(0.05)

	var white_burst := magic_root.get_node_or_null("PrototypeWhiteAuraBurst")
	assert_not_null(white_burst, "Al detonar con PROTOTYPE_WHITE_AURA debe instanciarse PrototypeWhiteAuraBurst")
	assert_not_null(white_burst.get_node_or_null("WhiteAuraRing"), "Debe incluir el anillo circular blanco en el piso")


func test_volumetric_burst_style_preserves_original_effect() -> void:
	_orchestrator.setup(
		_world,
		_input,
		null,
		null,
		true,
		GodotMagicVisualAdapter.MagicExplosionStyle.VOLUMETRIC_BURST
	)
	var caster: MagicCasterCore = _orchestrator.get_magic_caster_core()
	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_MAGICITE, LootDropConfig.ITEM_MAGICITE_PYRA, 3)

	_input.button_y_held = true
	caster.step_magic(Vector3.ZERO, 0.0, true, false, inv, [], 1.0 / 60.0)
	_input.button_y_held = false
	caster.step_magic(Vector3.ZERO, 0.0, true, false, inv, [], 1.0 / 60.0)

	var magic_root := _world.get_node_or_null("MagicVisualAdapterRoot")
	assert_not_null(magic_root, "Debe existir MagicVisualAdapterRoot")
	assert_not_null(
		magic_root.get_node_or_null("SpellBurstEffect"),
		"El estilo VOLUMETRIC_BURST debe seguir instanciando SpellBurstEffect original"
	)
	assert_null(
		magic_root.get_node_or_null("PrototypeWhiteAuraBurst"),
		"En estilo VOLUMETRIC_BURST no debe instanciarse el anillo blanco prototipo"
	)
