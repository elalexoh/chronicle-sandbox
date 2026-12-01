extends GutTestLite

## Suite de pruebas unitarias para Oclusión 3D e Interacción de Magia con el Pasto (Spec 39).
## Valida el test de profundidad (no_depth_test = false) y la exportación de datos de anillos activos y fijados.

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


func test_default_depth_testing_enabled() -> void:
	var active_vfx := _adapter.get_active_ring_vfx()
	assert_not_null(active_vfx, "Debe existir active_ring_vfx")
	assert_false(active_vfx.no_depth_test, "Por defecto no_depth_test debe ser false para permitir oclusión 3D")
	assert_eq(active_vfx.render_priority, 1, "render_priority estándar debe ser 1")


func test_magic_rings_shader_data_empty_when_idle() -> void:
	var data: Dictionary = _adapter.get_magic_rings_shader_data()
	assert_eq(int(data.get("count", -1)), 0, "No debe haber anillos activos en reposo")
	var positions: Array[Vector4] = data.get("positions", [])
	assert_eq(positions.size(), 4, "Debe proveer un array de 4 posiciones")


func test_magic_rings_shader_data_with_active_channeling() -> void:
	# Simular canalización de Pyra
	_fake_input.button_y_held = true
	var targets: Array[CombatTargetCore] = []
	_magic_core.step_magic(Vector3(5.0, 0.0, 8.0), 0.0, true, false, _inventory, targets, 0.016)

	assert_true(_magic_core.has_active_ring(), "Debe existir un anillo activo")
	var data: Dictionary = _adapter.get_magic_rings_shader_data()
	assert_eq(int(data.get("count", 0)), 1, "Debe registrar exactamente 1 anillo")

	var positions: Array[Vector4] = data.get("positions", [])
	var colors: Array[Vector4] = data.get("colors", [])
	var ring_pos: Vector3 = _magic_core.get_active_ring_position()

	assert_almost_eq(positions[0].x, ring_pos.x, 0.01, "Posición X del anillo debe coincidir")
	assert_almost_eq(positions[0].z, ring_pos.z, 0.01, "Posición Z del anillo debe coincidir")
	assert_true(positions[0].w > 0.5, "El radio del anillo debe ser positivo")

	# Pyra es de tono rojizo/anaranjado
	var pyra_col: Color = GodotMagicVisualAdapter.resolve_element_color("PYRA")
	assert_almost_eq(colors[0].x, pyra_col.r, 0.01, "Canal R de Pyra debe coincidir")
	assert_almost_eq(colors[0].y, pyra_col.g, 0.01, "Canal G de Pyra debe coincidir")
	assert_almost_eq(colors[0].z, pyra_col.b, 0.01, "Canal B de Pyra debe coincidir")
	assert_almost_eq(colors[0].w, 1.0, 0.01, "Intensidad del anillo activo debe ser 1.0")


func test_magic_rings_shader_data_with_locked_rings() -> void:
	# Fijar un anillo
	_fake_input.button_y_held = true
	var targets: Array[CombatTargetCore] = []
	_magic_core.step_magic(Vector3(3.0, 0.0, 4.0), 0.0, true, false, _inventory, targets, 0.016)

	# Presionar Ring Lock (Gatillo L / Botón X)
	_fake_input.button_l_just_pressed = true
	_magic_core.step_magic(Vector3(3.0, 0.0, 4.0), 0.0, true, false, _inventory, targets, 0.016)
	_fake_input.button_l_just_pressed = false

	# Debe haber 1 anillo fijado
	assert_eq(_magic_core.get_locked_rings().size(), 1, "Debe haber 1 anillo fijado")

	var data: Dictionary = _adapter.get_magic_rings_shader_data()
	assert_true(int(data.get("count", 0)) >= 1, "Debe reportar al menos el anillo fijado")
