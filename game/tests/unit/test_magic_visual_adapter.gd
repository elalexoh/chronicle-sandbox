extends GutTestLite

## Suite de pruebas unitarias para GodotMagicVisualAdapter (Spec 31 - VFX).
## Valida el pipeline de efectos visuales retro:
## - Aura de canalización bajo los pies del Clavat (Effect_Constellation).
## - Glifo móvil plano en el suelo (Target Ring - Effect_EldenRing) a escala 1.0x.
## - Anillos fijados con Ring Lock a escala 1.25x.
## - Detonación animada de hechizo (SpellBurstEffect - Effect_Explosion2) en modo ONESHOT.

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


func test_magic_visual_adapter_builds_nodes_safely() -> void:
	assert_not_null(_adapter, "El adaptador visual de magia debe crearse")
	assert_not_null(_adapter.get_magic_caster(), "Debe mantener referencia débil a MagicCasterCore")

	var magic_root := _root_node.find_child("MagicVisualAdapterRoot", true, false)
	assert_not_null(magic_root, "Debe existir el nodo raíz visual de magia en el mundo")

	var active_ring := _root_node.find_child("ActiveTargetRing", true, false) as Node3D
	assert_not_null(active_ring, "Debe existir el nodo del ActiveTargetRing")
	assert_false(active_ring.visible, "El Target Ring debe iniciar invisible mientras no se canalice")

	var aura := _adapter.get_player_aura_vfx()
	assert_not_null(aura, "Debe existir el nodo del aura del jugador PlayerAuraGlyph")
	assert_false(aura.visible, "El aura del jugador debe iniciar invisible mientras no se canalice")


func test_player_aura_glyph_syncs_with_channeling() -> void:
	var aura := _adapter.get_player_aura_vfx()
	assert_not_null(aura, "Debe existir PlayerAuraGlyph")

	# Iniciar canalización en posición (3.0, 0.0, -5.0)
	var player_pos := Vector3(3.0, 0.0, -5.0)
	_fake_input.button_y_held = true
	var targets: Array[CombatTargetCore] = []
	_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, 0.016)

	assert_true(_magic_core.is_channeling(), "MagicCasterCore debe reportar que está canalizando")
	assert_eq(_magic_core.get_caster_position(), player_pos, "MagicCasterCore debe guardar la posición del lanzador")

	_adapter.sync_visuals(0.016)
	assert_true(aura.visible, "El aura rúnica debe volverse visible al canalizar")
	assert_almost_eq(aura.position.x, player_pos.x, 0.01, "El aura debe estar anclada a X del jugador")
	assert_almost_eq(aura.position.z, player_pos.z, 0.01, "El aura debe estar anclada a Z del jugador")
	assert_almost_eq(aura.position.y, 0.06, 0.01, "El aura debe estar sobre el suelo a Y=0.06m")

	# Soltar el casteo
	_fake_input.button_y_held = false
	_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, 0.016)
	_adapter.sync_visuals(0.016)
	assert_false(aura.visible, "El aura debe ocultarse inmediatamente al terminar de canalizar")


func test_active_ring_and_locked_ring_scaling_parity() -> void:
	var active_vfx := _adapter.get_active_ring_vfx()
	assert_not_null(active_vfx, "Debe existir el componente VFX del anillo activo")
	assert_eq(active_vfx.scale, Vector3.ONE, "El anillo activo debe tener escala estándar 1.0x")

	# Canalizar y fijar un anillo con botón L (Ring Lock)
	_fake_input.button_y_held = true
	var targets: Array[CombatTargetCore] = []
	_magic_core.step_magic(Vector3.ZERO, 0.0, true, false, _inventory, targets, 0.016)
	_adapter.sync_visuals(0.016)

	# Presionar L para fijar anillo
	_fake_input.button_l_just_pressed = true
	_magic_core.step_magic(Vector3.ZERO, 0.0, true, false, _inventory, targets, 0.016)
	_fake_input.button_l_just_pressed = false

	assert_eq(_magic_core.get_locked_rings().size(), 1, "Debe haber 1 anillo fijado")

	_adapter.sync_visuals(0.016)

	var locked_vfx := _adapter.get_locked_ring_vfx(0)
	assert_not_null(locked_vfx, "Debe existir el VFX del anillo fijado #0")
	assert_almost_eq(locked_vfx.scale.x, 1.25, 0.01, "Los anillos fijados deben tener escala 1.25x en X")
	assert_almost_eq(locked_vfx.scale.y, 1.25, 0.01, "Los anillos fijados deben tener escala 1.25x en Y")
	assert_almost_eq(locked_vfx.scale.z, 1.25, 0.01, "Los anillos fijados deben tener escala 1.25x en Z")


func test_magic_visual_adapter_syncs_active_ring_and_rotation() -> void:
	var active_ring := _root_node.find_child("ActiveTargetRing", true, false) as Node3D
	assert_not_null(active_ring, "Debe existir ActiveTargetRing")

	_fake_input.button_y_held = true
	var targets: Array[CombatTargetCore] = []
	_magic_core.step_magic(Vector3.ZERO, 0.0, true, false, _inventory, targets, 0.016)

	assert_true(_magic_core.has_active_ring(), "MagicCasterCore debe reportar anillo activo")

	_adapter.sync_visuals(0.016)
	assert_true(active_ring.visible, "El anillo debe volverse visible al canalizar")

	var initial_rot_y := active_ring.rotation.y
	_adapter.sync_visuals(0.1)
	assert_true(active_ring.rotation.y > initial_rot_y, "El anillo debe rotar continuamente a 2.8 rad/s")


func test_magic_visual_adapter_spawns_and_fades_spell_burst() -> void:
	var spell_data: Dictionary = {
		"display_name": "Fire",
		"element": "FIRE",
		"radius": 1.8,
		"damage": 30
	}

	_adapter.on_spell_cast(spell_data, Vector3(0.0, 0.0, 2.0), 1)

	var burst := _root_node.find_child("SpellBurstEffect", true, false) as Node3D
	assert_not_null(burst, "Al lanzar el conjuro debe generarse el SpellBurstEffect")

	var burst_vfx := burst.find_child("SpellBurstVFX", true, false) as RetroVFXSprite3D
	assert_not_null(burst_vfx, "Debe contener el componente de animación RetroVFXSprite3D")
	assert_eq(burst_vfx.play_mode, RetroVFXSprite3D.PlayMode.ONESHOT, "La animación debe ser ONESHOT")

	# Avanzar el tiempo 0.8s para que expire la duración (0.70s)
	_adapter.sync_visuals(0.8)

	var burst_after := _root_node.find_child("SpellBurstEffect", true, false) as Node3D
	assert_true(burst_after == null or not is_instance_valid(burst_after) or burst_after.is_queued_for_deletion(),
		"La detonación mágica debe eliminarse tras su tiempo de vida sin dejar huérfanos")


func test_ring_and_aura_use_elemental_and_fusion_colors() -> void:
	_adapter.set_explosion_style(GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA)
	_magic_core.cycle_magicite(_inventory)
	assert_eq(_magic_core.get_selected_magicite_id(), LootDropConfig.ITEM_MAGICITE_CRIO, "Debe ciclar de Pyra a Crio")

	_fake_input.button_y_held = true
	var targets: Array[CombatTargetCore] = []
	_magic_core.step_magic(Vector3.ZERO, 0.0, true, false, _inventory, targets, 0.016)
	_adapter.sync_visuals(0.016)

	var ring_mesh := _root_node.find_child("ActiveFloorRingMesh", true, false) as MeshInstance3D
	var aura_ring := _root_node.find_child("PlayerAuraRingMesh", true, false) as MeshInstance3D
	assert_not_null(ring_mesh, "Debe existir ActiveFloorRingMesh")
	assert_not_null(aura_ring, "Debe existir PlayerAuraRingMesh simplificado")

	var ring_mat := ring_mesh.material_override as StandardMaterial3D
	var aura_mat := aura_ring.material_override as StandardMaterial3D
	var crio_col: Color = GodotMagicVisualAdapter.resolve_element_color("CRIO")
	assert_almost_eq(ring_mat.albedo_color.r, crio_col.r, 0.02, "El Target Ring debe usar el rojo del elemento Crio incluso en PROTOTYPE_WHITE_AURA")
	assert_almost_eq(ring_mat.albedo_color.b, crio_col.b, 0.02, "El Target Ring debe usar el azul del elemento Crio")
	assert_almost_eq(aura_mat.albedo_color.b, crio_col.b, 0.02, "El aura bajo los pies debe usar el color de Crio")

	# Fijar anillo con L para pasar a Spell Stacking (color especial de fusión)
	_fake_input.button_l_just_pressed = true
	_magic_core.step_magic(Vector3.ZERO, 0.0, true, false, _inventory, targets, 0.016)
	_fake_input.button_l_just_pressed = false
	_adapter.sync_visuals(0.016)

	var fusion_col: Color = GodotMagicVisualAdapter.resolve_fusion_color()
	assert_almost_eq(ring_mat.albedo_color.r, fusion_col.r, 0.02, "Con Ring Lock activo, el anillo debe usar el color especial de fusión")
	assert_almost_eq(aura_mat.albedo_color.r, fusion_col.r, 0.02, "Con Ring Lock activo, el aura bajo los pies debe usar el color especial de fusión")
