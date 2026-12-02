extends GutTestLite

## Suite de Pruebas Unitarias para Spec 148:
## Aislamiento entre Stages (limpieza de drops, orden de setup y estado de puerta).


func test_loot_system_clear_active_drops_empties_ground_without_touching_inventory() -> void:
	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 50)
	var loot := LootSystemCore.new(LootDropConfig.new())
	loot.spawn_drop(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, "10 Gil", 10, Vector3(1.0, 0.0, 1.0), 0.0)
	assert_eq(loot.get_active_drops().size(), 1, "Debe existir 1 drop activo en el suelo")

	loot.clear_active_drops()
	assert_eq(loot.get_active_drops().size(), 0, "clear_active_drops debe vaciar los drops del suelo")
	assert_eq(inv.get_gil(), 50, "El inventario del jugador debe conservarse intacto")


func test_arena_adapter_setup_targets_clears_previous_stage_drops_and_preserves_gate_control() -> void:
	var arena_root := Node3D.new()
	var def2 := StageDefinitionBuilder.tutorial_stage(1) # Stage 2
	var cfg2 := ArenaLayoutConfig.new()
	cfg2.apply_stage_definition(def2, true)

	var adapter := GodotCombatArenaAdapter.new(arena_root, cfg2)
	var loot := LootSystemCore.new(LootDropConfig.new(), adapter.get_loot_feedback_port())
	adapter.set_loot_system(loot)
	adapter.setup_targets_from_config(cfg2)
	adapter.set_tutorial_stage_state(1, true)

	# Enemigos de Stage 2 sueltan botín en el suelo
	loot.spawn_drop(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, "25 Gil", 25, Vector3(0.5, 0.0, 0.5), 0.0)
	adapter.sync_visuals(1.0 / 60.0)
	assert_eq(loot.get_active_drops().size(), 1, "Stage 2 debe tener 1 drop activo")
	assert_not_null(arena_root.get_node_or_null("LootDrop_1"), "Debe existir nodo visual LootDrop_1 en Stage 2")

	# Transición a Stage 3 (puerta cerrada hasta abrir cofre)
	var def3 := StageDefinitionBuilder.tutorial_stage(2) # Stage 3
	var cfg3 := ArenaLayoutConfig.new()
	cfg3.apply_stage_definition(def3, false)
	adapter.setup_targets_from_config(cfg3)
	adapter.set_tutorial_stage_state(2, false)
	adapter.sync_visuals(1.0 / 60.0)

	assert_eq(loot.get_active_drops().size(), 0, "Los drops de Stage 2 NO deben persistir en Stage 3")
	assert_null(arena_root.get_node_or_null("LootDrop_1"), "El nodo visual LootDrop_1 no debe existir en Stage 3")

	var gate_root: Node3D = arena_root.get_node_or_null("PuzzleDungeonGate") as Node3D
	assert_not_null(gate_root)
	var closed_wall: Node3D = gate_root.get_node_or_null("ClosedWall") as Node3D
	assert_not_null(closed_wall)
	assert_true(closed_wall.visible, "La puerta Norte de Stage 3 debe iniciar cerrada con Muro Cyclops")

	arena_root.free()
