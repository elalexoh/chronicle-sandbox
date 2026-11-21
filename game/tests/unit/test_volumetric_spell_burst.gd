class_name TestVolumetricSpellBurst
extends GutTestLite

## Suite de pruebas unitarias para Detonación Mágica Volumétrica 3D Estilo FFCC (Spec 41).
## Valida el billboard vertical del sprite, el pilar de luz, las chispas 3D y la modulación de color.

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


func test_volumetric_burst_instantiates_components_in_3d() -> void:
	var spell_data: Dictionary = {
		"element": "PYRA",
		"display_name": "Pyra",
		"radius": 2.5
	}
	var cast_pos := Vector3(10.0, 0.0, 5.0)
	_adapter.on_spell_cast(spell_data, cast_pos, 1)

	var bursts: Array[Dictionary] = _adapter.get_active_bursts()
	assert_eq(bursts.size(), 1, "Debe haber 1 ráfaga activa")

	var burst_info: Dictionary = bursts[0]
	var broot := burst_info.get("root") as Node3D
	assert_not_null(broot, "Debe existir root de la explosión")
	assert_eq(broot.position, cast_pos, "La explosión debe situarse en la posición de impacto")

	# 1. Sprite Billboard Vertical Contenido (no calcomanía en suelo)
	var bvfx := burst_info.get("vfx") as RetroVFXSprite3D
	assert_not_null(bvfx, "Debe existir SpellBurstVFX")
	assert_eq(bvfx.billboard, BaseMaterial3D.BILLBOARD_ENABLED, "El sprite debe tener billboard activado para mirar a cámara")
	assert_eq(bvfx.axis, Vector3.AXIS_Z, "El sprite debe estar erguido (AXIS_Z), no acostado en el piso")
	assert_true(bvfx.position.y >= 0.5, "El sprite debe estar elevado para que su base toque el suelo (~0.55m en stack 1)")

	# Modulación cromática de Pyra
	var pyra_col: Color = GodotMagicVisualAdapter.resolve_element_color("PYRA")
	assert_almost_eq(bvfx.modulate.r, pyra_col.lightened(0.20).r, 0.05, "Debe estar teñido con el color de Pyra (R)")
	assert_almost_eq(bvfx.modulate.g, pyra_col.lightened(0.20).g, 0.05, "Debe estar teñido con el color de Pyra (G)")

	# 2. Retiro del Pilar Cilíndrico de Luz (Eliminado por diseño visual)
	var pillar := broot.find_child("SpellBurstPillar", false, false) as MeshInstance3D
	assert_null(pillar, "No debe existir SpellBurstPillar (retirado en favor de explosión limpia)")

	# 3. Chispas Radiales 3D
	var sparks := broot.find_child("SpellBurstSparks", false, false) as CPUParticles3D
	assert_not_null(sparks, "Debe existir SpellBurstSparks")
	assert_true(sparks.one_shot, "Las chispas deben ser one_shot")
	assert_true(sparks.amount >= 14, "Debe emitir al menos 14 chispas en stack 1")


func test_volumetric_burst_fades_and_destroys_cleanly() -> void:
	var spell_data: Dictionary = {
		"element": "CRIO",
		"display_name": "Crio",
		"radius": 2.5
	}
	_adapter.on_spell_cast(spell_data, Vector3.ZERO, 1)

	assert_eq(_adapter.get_active_bursts().size(), 1, "Debe registrarse 1 ráfaga")

	# Simular fin de duración (0.55s total)
	_adapter.sync_visuals(0.60)
	assert_eq(_adapter.get_active_bursts().size(), 0, "La explosión debe eliminarse de la lista tras expirar")
