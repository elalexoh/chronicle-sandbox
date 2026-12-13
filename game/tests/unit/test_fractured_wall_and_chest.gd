extends GutTestLite
## Pruebas unitarias para Spec 209: Muro Falso Fracturado y Cofre Reutilizable con Poción.


func test_fractured_wall_two_hits_and_collapse() -> void:
	var wall := FracturedWallCore.new("wall_stage05", 2, Vector3(1.0, 1.25, 0.35))
	assert_eq(wall.get_max_hits(), 2, "Por defecto debe resistir 2 golpes")
	assert_eq(wall.get_remaining_hits(), 2, "Debe iniciar con 2 golpes restantes")
	assert_eq(wall.get_state(), FracturedWallCore.STATE_INTACT, "Estado inicial debe ser INTACT")
	assert_false(wall.is_collapsed(), "No debe iniciar colapsado")

	var hit1: Dictionary = wall.apply_hit(101)
	assert_true(bool(hit1.get("hit", false)), "Primer golpe válido debe acertar")
	assert_false(bool(hit1.get("collapsed", true)), "Primer golpe no debe colapsar el muro")
	assert_eq(wall.get_remaining_hits(), 1, "Debe quedar 1 golpe restante")
	assert_eq(wall.get_state(), FracturedWallCore.STATE_CRACKED, "Debe pasar a estado CRACKED")
	assert_true(int(hit1.get("hitstop_frames", 0)) > 0, "Debe emitir hitstop de impacto")
	assert_true(float(hit1.get("shake_intensity", 0.0)) > 0.0, "Debe emitir micro-shake de impacto")

	var hit2: Dictionary = wall.apply_hit(102)
	assert_true(bool(hit2.get("hit", false)), "Segundo golpe válido debe acertar")
	assert_true(bool(hit2.get("collapsed", false)), "Segundo golpe debe colapsar el muro")
	assert_eq(wall.get_remaining_hits(), 0, "Debe quedar en 0 golpes restantes")
	assert_eq(wall.get_state(), FracturedWallCore.STATE_COLLAPSED, "Debe pasar a estado COLLAPSED")
	assert_true(wall.is_collapsed(), "is_collapsed() debe ser true")
	assert_true(int(hit2.get("hitstop_frames", 0)) >= int(hit1.get("hitstop_frames", 0)), "Colapso debe tener hitstop >= golpe intermedio")
	assert_true(float(hit2.get("shake_intensity", 0.0)) >= float(hit1.get("shake_intensity", 0.0)), "Colapso debe tener shake >= golpe intermedio")

	var hit_after: Dictionary = wall.apply_hit(103)
	assert_false(bool(hit_after.get("hit", true)), "Golpes tras el colapso deben ser ignorados")


func test_fractured_wall_prevents_double_hit_same_swing() -> void:
	var wall := FracturedWallCore.new("wall_swing", 2)
	var first: Dictionary = wall.apply_hit(7)
	assert_true(bool(first.get("hit", false)))
	var duplicate: Dictionary = wall.apply_hit(7)
	assert_false(bool(duplicate.get("hit", true)), "Mismo swing_id no debe dañar dos veces")
	assert_eq(wall.get_remaining_hits(), 1, "La integridad debe seguir en 1")


func test_fractured_wall_normalizes_invalid_max_hits() -> void:
	var wall := FracturedWallCore.new("wall_min", 0)
	assert_eq(wall.get_max_hits(), 1, "max_hits <= 0 debe normalizarse a mínimo 1")
	assert_eq(wall.get_remaining_hits(), 1)


func test_fractured_wall_spatial_melee_detection_and_rotation() -> void:
	var wall := FracturedWallCore.new("wall_spatial", 2, Vector3(1.0, 1.25, 0.35))
	var wall_pos := Vector3(5.0, 0.0, 5.0)
	# Jugador frente al muro mirando hacia +Z (0 rad) pero demasiado lejos
	var far_hit: Dictionary = wall.try_melee_hit(1, Vector3(5.0, 0.0, 1.0), 0.0, 1.95, 0.25, wall_pos, false, 0.0)
	assert_false(bool(far_hit.get("hit", true)), "Fuera de alcance no debe golpear")

	# Jugador a distancia válida pero mirando de espaldas (-Z -> PI) sin spin
	var back_hit: Dictionary = wall.try_melee_hit(2, Vector3(5.0, 0.0, 3.8), PI, 1.95, 0.25, wall_pos, false, 0.0)
	assert_false(bool(back_hit.get("hit", true)), "De espaldas sin spin no debe golpear")

	# Mismo jugador con ataque giratorio (is_spin = true) sí debe acertar
	var spin_hit: Dictionary = wall.try_melee_hit(3, Vector3(5.0, 0.0, 3.8), PI, 1.95, 0.25, wall_pos, true, 0.0)
	assert_true(bool(spin_hit.get("hit", false)), "Spin attack en rango debe golpear sin importar facing")

	# Golpe frontal normal con otro swing_id debe colapsar
	var front_hit: Dictionary = wall.try_melee_hit(4, Vector3(5.0, 0.0, 3.8), 0.0, 1.95, 0.25, wall_pos, false, 0.0)
	assert_true(bool(front_hit.get("collapsed", false)), "Segundo golpe frontal debe colapsar el muro")


func test_treasure_chest_grants_potion_and_prevents_double_open() -> void:
	var inv := InventoryCore.new()
	var chest := TreasureChestCore.new("hidden_potion_chest")
	assert_false(chest.is_opened())
	assert_eq(chest.get_reward_item_id(), LootDropConfig.ITEM_POTION, "Por defecto debe otorgar ITEM_POTION")

	var res1: Dictionary = chest.try_open(inv)
	assert_true(bool(res1.get("opened", false)), "Debe abrirse y entregar la poción")
	assert_eq(int(res1.get("added_amount", 0)), 1)
	assert_eq(inv.get_item_count(LootDropConfig.ITEM_POTION), 1, "El inventario debe tener 1 poción")
	assert_true(chest.is_opened())

	var res2: Dictionary = chest.try_open(inv)
	assert_false(bool(res2.get("opened", true)), "No debe abrirse dos veces")
	assert_true(bool(res2.get("already_opened", false)))
	assert_eq(inv.get_item_count(LootDropConfig.ITEM_POTION), 1, "No debe duplicar la poción")


func test_treasure_chest_handles_full_inventory_without_losing_reward() -> void:
	var cfg := LootDropConfig.new()
	cfg.max_item_stack = 1
	var inv := InventoryCore.new(cfg)
	assert_true(inv.add_item(LootDropConfig.CATEGORY_CONSUMABLE, LootDropConfig.ITEM_POTION, 1))

	var chest := TreasureChestCore.new("full_chest")
	var res: Dictionary = chest.try_open(inv)
	assert_false(bool(res.get("opened", true)), "Con inventario lleno no debe marcarse abierto")
	assert_true(bool(res.get("inventory_full", false)), "Debe reportar inventory_full = true")
	assert_false(chest.is_opened(), "El cofre debe permanecer cerrado hasta que haya espacio")


func test_prefabs_instantiate_cleanly() -> void:
	var wall_scene := load("res://src/scenes/props/fractured_wall.tscn") as PackedScene
	assert_not_null(wall_scene, "fractured_wall.tscn debe cargar")
	var wall_node := wall_scene.instantiate() as GodotFracturedWall
	assert_not_null(wall_node, "Debe instanciar GodotFracturedWall")
	wall_node.free()

	var chest_scene := load("res://src/scenes/props/treasure_chest_potion.tscn") as PackedScene
	assert_not_null(chest_scene, "treasure_chest_potion.tscn debe cargar")
	var chest_node := chest_scene.instantiate() as GodotTreasureChest
	assert_not_null(chest_node, "Debe instanciar GodotTreasureChest")
	chest_node.free()
