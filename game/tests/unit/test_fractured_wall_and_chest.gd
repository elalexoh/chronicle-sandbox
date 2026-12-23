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


func test_fractured_wall_layout_sections_and_clamping() -> void:
	var centered: Dictionary = FracturedWallCore.compute_wall_layout(Vector3(6.0, 2.5, 0.7), 2.0, 0.0)
	assert_almost_eq(float(centered["left_width"]), 2.0, 0.001, "Tramo izquierdo debe medir 2.0")
	assert_almost_eq(float(centered["left_center_x"]), -2.0, 0.001, "Centro izquierdo debe ser -2.0")
	assert_almost_eq(float(centered["breakable_width"]), 2.0, 0.001, "Fracción rompible debe medir 2.0")
	assert_almost_eq(float(centered["breakable_center_x"]), 0.0, 0.001, "Centro rompible debe ser 0.0")
	assert_almost_eq(float(centered["right_width"]), 2.0, 0.001, "Tramo derecho debe medir 2.0")
	assert_almost_eq(float(centered["right_center_x"]), 2.0, 0.001, "Centro derecho debe ser 2.0")

	var offset_right: Dictionary = FracturedWallCore.compute_wall_layout(Vector3(6.0, 2.5, 0.7), 2.0, 1.0)
	assert_almost_eq(float(offset_right["left_width"]), 3.0, 0.001, "Tramo izquierdo debe crecer a 3.0")
	assert_almost_eq(float(offset_right["breakable_center_x"]), 1.0, 0.001, "Fracción rompible debe desplazarse a +1.0")
	assert_almost_eq(float(offset_right["right_width"]), 1.0, 0.001, "Tramo derecho debe reducirse a 1.0")

	# Clamping cuando el offset excede el borde derecho del muro
	var clamped: Dictionary = FracturedWallCore.compute_wall_layout(Vector3(6.0, 2.5, 0.7), 2.0, 99.0)
	assert_almost_eq(float(clamped["breakable_center_x"]), 2.0, 0.001, "Offset debe clampearse al borde interior")
	assert_almost_eq(float(clamped["right_width"]), 0.0, 0.001, "Tramo derecho debe quedar en 0.0")
	assert_almost_eq(float(clamped["left_width"]), 4.0, 0.001, "Tramo izquierdo debe medir 4.0")

	# Si la fracción rompible >= ancho total, no hay tramos laterales
	var full_breakable: Dictionary = FracturedWallCore.compute_wall_layout(Vector3(4.0, 2.5, 0.7), 8.0, 0.0)
	assert_almost_eq(float(full_breakable["breakable_width"]), 4.0, 0.001)
	assert_almost_eq(float(full_breakable["left_width"]), 0.0, 0.001)
	assert_almost_eq(float(full_breakable["right_width"]), 0.0, 0.001)


func test_fractured_wall_crack_textures_exist_and_switch() -> void:
	assert_true(FileAccess.file_exists("res://assets/textures/dungeon/fractured_wall_crack_stage1.png"), "Debe existir textura de grieta stage1")
	assert_true(FileAccess.file_exists("res://assets/textures/dungeon/fractured_wall_crack_stage2.png"), "Debe existir textura de grieta stage2")
	var wall_scene := load("res://src/scenes/props/fractured_wall.tscn") as PackedScene
	var wall := wall_scene.instantiate() as GodotFracturedWall
	assert_not_null(wall, "Debe instanciar GodotFracturedWall")
	assert_not_null(wall.get_node_or_null("FixedLeftSection"), "Debe tener tramo izquierdo fijo")
	assert_not_null(wall.get_node_or_null("FixedRightSection"), "Debe tener tramo derecho fijo")
	assert_not_null(wall.get_node_or_null("VisualPivot/CrackOverlayFront"), "Debe tener overlay de grieta frontal")
	assert_not_null(wall.get_node_or_null("VisualPivot/CrackOverlayBack"), "Debe tener overlay de grieta trasero")
	wall.free()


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
