extends GutTestLite

## Suite de pruebas unitarias para Texto de Hechizo Nítido y Retiro de VFX Plano (Spec 40).
## Valida el retiro del sprite flipbook y la proyección del texto 2D en HUD nativo.

var _root_node: Node3D
var _adapter: GodotMagicVisualAdapter
var _fake_input: FakePlayerInput
var _inventory: InventoryCore
var _magic_core: MagicCasterCore
var _camera: Camera3D


func before_each() -> void:
	_root_node = Node3D.new()
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 10.0, 10.0)
	_root_node.add_child(_camera)

	_fake_input = FakePlayerInput.new()
	_inventory = InventoryCore.new(LootDropConfig.new())
	_inventory.ensure_minimum_magicite_for_testing(3)
	_adapter = GodotMagicVisualAdapter.new()
	_magic_core = MagicCasterCore.new(MagicSpellConfig.new(), _fake_input, _adapter)
	_adapter.setup(_root_node, _magic_core)
	_adapter.set_camera(_camera)


func after_each() -> void:
	if _adapter != null:
		_adapter.clean_up()
	if _root_node != null and is_instance_valid(_root_node):
		_root_node.free()


func test_vfx_sprite_on_ground_is_retired() -> void:
	var active_vfx := _adapter.get_active_ring_vfx()
	assert_not_null(active_vfx, "Debe existir active_vfx como nodo")
	assert_false(active_vfx.visible, "El sprite plano en el suelo debe estar oculto/retirado")

	var locked_vfx := _adapter.get_locked_ring_vfx(0)
	assert_not_null(locked_vfx, "Debe existir locked_ring_vfx")
	assert_false(locked_vfx.visible, "El sprite plano de anillo fijado debe estar oculto/retirado")


func test_hud_layer_and_active_label_instantiated() -> void:
	var hud := _adapter.get_hud_layer()
	assert_not_null(hud, "Debe existir CanvasLayer MagicHUDLayer")
	assert_eq(hud.layer, 95, "El layer del HUD debe ser 95")

	var active_hud_lbl := _adapter.get_active_hud_label()
	assert_not_null(active_hud_lbl, "Debe existir ActiveSpellHUDLabel")
	assert_false(active_hud_lbl.visible, "El label debe iniciar oculto en reposo")

	var locked_hud_lbl := _adapter.get_locked_hud_label(0)
	assert_not_null(locked_hud_lbl, "Debe existir LockedSpellHUDLabel_0")
	assert_false(locked_hud_lbl.visible, "El label de anillo fijado debe iniciar oculto")


func test_active_hud_label_updates_and_shows_on_channeling() -> void:
	# Simular canalización de Pyra
	_fake_input.button_y_held = true
	var targets: Array[CombatTargetCore] = []
	_magic_core.step_magic(Vector3(0.0, 0.0, 0.0), 0.0, true, false, _inventory, targets, 0.016)

	_adapter.sync_visuals(0.016)

	var active_hud_lbl := _adapter.get_active_hud_label()
	assert_not_null(active_hud_lbl, "Debe existir label HUD")
	assert_true(active_hud_lbl.visible, "Al canalizar debe hacerse visible en pantalla")
	assert_true(active_hud_lbl.text.contains("TARGET RING: PYRA"), "El texto debe indicar el hechizo activo Pyra")
	assert_true(active_hud_lbl.text.contains("Stack 1x"), "El texto debe indicar el nivel de stack")

	# Dejar de canalizar
	_fake_input.button_y_held = false
	_magic_core.step_magic(Vector3(0.0, 0.0, 0.0), 0.0, true, false, _inventory, targets, 0.016)
	_adapter.sync_visuals(0.016)

	assert_false(active_hud_lbl.visible, "Al soltar la canalización el texto debe ocultarse")
