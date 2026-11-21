extends GutTestLite

## Suite de pruebas unitarias para Modos de Visibilidad y Anti-Oclusión del Glifo Mágico (Spec 32).
## Valida los 5 modos: OVERLAY, LEVITATING, LIGHT_BEAM, GRASS_FLATTEN y ALL_COMBINED.

var _root_node: Node3D
var _adapter: GodotMagicVisualAdapter
var _fake_input: FakePlayerInput
var _inventory: InventoryCore
var _magic_core: MagicCasterCore


func before_each() -> void:
	_root_node = Node3D.new()
	_fake_input = FakePlayerInput.new()
	_inventory = InventoryCore.new(LootDropConfig.new())
	_inventory.ensure_minimum_magicite_for_testing(3)
	_adapter = GodotMagicVisualAdapter.new()
	_magic_core = MagicCasterCore.new(MagicSpellConfig.new(), _fake_input, _adapter)
	_adapter.setup(_root_node, _magic_core)


func after_each() -> void:
	if _adapter != null:
		_adapter.clean_up()
	if _root_node != null and is_instance_valid(_root_node):
		_root_node.free()


func test_glyph_visibility_mode_cycling() -> void:
	assert_eq(_adapter.get_visibility_mode(), GodotMagicVisualAdapter.GlyphVisibilityMode.GRASS_FLATTEN, "Modo inicial debe ser GRASS_FLATTEN")
	assert_eq(GodotMagicVisualAdapter.get_visibility_mode_name(GodotMagicVisualAdapter.GlyphVisibilityMode.GRASS_FLATTEN), "Pasto e Iluminación (Estándar)")
	assert_false(_adapter.get_active_ring_vfx().no_depth_test, "Modo inicial estándar debe tener Z-Test activado (no_depth_test = false)")

	_adapter.cycle_visibility_mode()
	assert_eq(_adapter.get_visibility_mode(), GodotMagicVisualAdapter.GlyphVisibilityMode.ALL_COMBINED, "Debe ciclar a ALL_COMBINED")

	_adapter.cycle_visibility_mode()
	assert_eq(_adapter.get_visibility_mode(), GodotMagicVisualAdapter.GlyphVisibilityMode.OVERLAY, "Debe ciclar a OVERLAY")

	_adapter.cycle_visibility_mode()
	assert_eq(_adapter.get_visibility_mode(), GodotMagicVisualAdapter.GlyphVisibilityMode.LEVITATING, "Debe ciclar a LEVITATING")

	_adapter.cycle_visibility_mode()
	assert_eq(_adapter.get_visibility_mode(), GodotMagicVisualAdapter.GlyphVisibilityMode.LIGHT_BEAM, "Debe ciclar a LIGHT_BEAM")

	_adapter.cycle_visibility_mode()
	assert_eq(_adapter.get_visibility_mode(), GodotMagicVisualAdapter.GlyphVisibilityMode.GRASS_FLATTEN, "Debe volver a GRASS_FLATTEN")

	_adapter.prev_visibility_mode()
	assert_eq(_adapter.get_visibility_mode(), GodotMagicVisualAdapter.GlyphVisibilityMode.LIGHT_BEAM, "Retroceder debe ir a LIGHT_BEAM")


func test_overlay_mode_enables_no_depth_test() -> void:
	_adapter.set_visibility_mode(GodotMagicVisualAdapter.GlyphVisibilityMode.OVERLAY)
	var active_vfx := _adapter.get_active_ring_vfx()
	var aura_vfx := _adapter.get_player_aura_vfx()

	assert_not_null(active_vfx, "Debe existir active_vfx")
	assert_not_null(aura_vfx, "Debe existir aura_vfx")
	assert_true(active_vfx.no_depth_test, "Modo OVERLAY debe activar no_depth_test en el anillo")
	assert_eq(active_vfx.render_priority, 10, "Modo OVERLAY debe asignar render_priority 10")
	assert_true(aura_vfx.no_depth_test, "Modo OVERLAY debe activar no_depth_test en el aura")


func test_levitating_mode_elevates_y_position() -> void:
	_adapter.set_visibility_mode(GodotMagicVisualAdapter.GlyphVisibilityMode.LEVITATING)

	# Simular canalización
	_fake_input.button_y_held = true
	var targets: Array[CombatTargetCore] = []
	_magic_core.step_magic(Vector3(2.0, 0.0, 2.0), 0.0, true, false, _inventory, targets, 0.016)

	_adapter.sync_visuals(0.016)

	var active_ring := _root_node.find_child("ActiveTargetRing", true, false) as Node3D
	assert_not_null(active_ring, "Debe existir ActiveTargetRing")
	assert_true(active_ring.position.y >= 0.30, "Modo LEVITATING debe elevar el anillo por encima de 0.30m")

	var aura := _adapter.get_player_aura_vfx()
	assert_not_null(aura, "Debe existir aura_vfx")
	assert_true(aura.position.y >= 0.20, "Modo LEVITATING debe elevar el aura por encima de 0.20m")


func test_light_beam_and_all_combined_modes() -> void:
	_adapter.set_visibility_mode(GodotMagicVisualAdapter.GlyphVisibilityMode.LIGHT_BEAM)
	assert_false(_adapter.get_active_ring_vfx().no_depth_test, "Modo LIGHT_BEAM puro no activa no_depth_test")

	_adapter.set_visibility_mode(GodotMagicVisualAdapter.GlyphVisibilityMode.ALL_COMBINED)
	assert_true(_adapter.get_active_ring_vfx().no_depth_test, "Modo ALL_COMBINED activa no_depth_test")
	assert_eq(_adapter.get_active_ring_vfx().render_priority, 10, "Modo ALL_COMBINED activa render_priority 10")
