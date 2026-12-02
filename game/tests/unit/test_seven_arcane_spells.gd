extends GutTestLite

## Suite de pruebas unitarias para los 7 Hechizos Arcanos y el Altar Oficial de Crónica.

func test_magic_spell_config_seven_arcane_elements_and_cycle_order() -> void:
	var order: Array[String] = MagicSpellConfig.get_magicite_cycle_order()
	assert_eq(order.size(), 7, "El ciclo de magicites debe tener exactamente 7 elementos")
	assert_eq(order[0], LootDropConfig.ITEM_MAGICITE_PYRA, "Elemento 0 debe ser Pyra")
	assert_eq(order[1], LootDropConfig.ITEM_MAGICITE_CRIO, "Elemento 1 debe ser Crio")
	assert_eq(order[2], LootDropConfig.ITEM_MAGICITE_FULGOR, "Elemento 2 debe ser Fulgor")
	assert_eq(order[3], LootDropConfig.ITEM_MAGICITE_CEFIRO, "Elemento 3 debe ser Céfiro")
	assert_eq(order[4], LootDropConfig.ITEM_MAGICITE_VITA, "Elemento 4 debe ser Vita")
	assert_eq(order[5], LootDropConfig.ITEM_MAGICITE_GRAVITAS, "Elemento 5 debe ser Gravitas")
	assert_eq(order[6], LootDropConfig.ITEM_MAGICITE_LUMEN, "Elemento 6 debe ser Lumen")

	assert_eq(MagicSpellConfig.get_magicite_short_name(order[0]), "Pyra", "Nombre corto Pyra")
	assert_eq(MagicSpellConfig.get_magicite_short_name(order[3]), "Céfiro", "Nombre corto Céfiro")
	assert_eq(MagicSpellConfig.get_magicite_short_name(order[5]), "Gravitas", "Nombre corto Gravitas")
	assert_eq(MagicSpellConfig.get_magicite_short_name(order[6]), "Lumen", "Nombre corto Lumen")


func test_seven_magicite_resolution_and_stacking() -> void:
	var cfg := MagicSpellConfig.new()

	# Individuales directos
	var s_pyra: Dictionary = cfg.resolve_stacked_spell([LootDropConfig.ITEM_MAGICITE_PYRA])
	assert_eq(str(s_pyra.get("element")), "PYRA", "Hechizo individual Pyra")
	assert_eq(str(s_pyra.get("display_name")), "Pyra", "Display Pyra")

	var s_cefiro: Dictionary = cfg.resolve_stacked_spell([LootDropConfig.ITEM_MAGICITE_CEFIRO])
	assert_eq(str(s_cefiro.get("element")), "CEFIRO", "Hechizo individual Céfiro")

	var s_gravitas: Dictionary = cfg.resolve_stacked_spell([LootDropConfig.ITEM_MAGICITE_GRAVITAS])
	assert_eq(str(s_gravitas.get("element")), "GRAVITAS", "Hechizo directo Gravitas")

	var s_lumen: Dictionary = cfg.resolve_stacked_spell([LootDropConfig.ITEM_MAGICITE_LUMEN])
	assert_eq(str(s_lumen.get("element")), "LUMEN", "Hechizo directo Lumen")

	# Stacking / Escalamiento
	var s_pyra_2: Dictionary = cfg.resolve_stacked_spell([LootDropConfig.ITEM_MAGICITE_PYRA, LootDropConfig.ITEM_MAGICITE_PYRA])
	assert_eq(str(s_pyra_2.get("display_name")), "Pyra II", "2x Pyra escala a Pyra II")

	var s_pyra_3: Dictionary = cfg.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_PYRA,
		LootDropConfig.ITEM_MAGICITE_PYRA,
		LootDropConfig.ITEM_MAGICITE_PYRA
	])
	assert_eq(str(s_pyra_3.get("display_name")), "Pyra III", "3x Pyra escala a Pyra III")

	# Fusión Pyra + Crio -> Gravitas
	var s_fusion_grav: Dictionary = cfg.resolve_stacked_spell([LootDropConfig.ITEM_MAGICITE_PYRA, LootDropConfig.ITEM_MAGICITE_CRIO])
	assert_eq(str(s_fusion_grav.get("element")), "GRAVITAS", "Pyra + Crio fusiona a Gravitas")

	# Fusión Ofensivo + Vita -> Lumen
	var s_fusion_lum: Dictionary = cfg.resolve_stacked_spell([LootDropConfig.ITEM_MAGICITE_FULGOR, LootDropConfig.ITEM_MAGICITE_VITA])
	assert_eq(str(s_fusion_lum.get("element")), "LUMEN", "Fulgor + Vita fusiona a Lumen")


func test_chronicle_core_seven_elements_resonance() -> void:
	var core := ChronicleCore.new()
	var elements: Array[String] = ["PYRA", "CRIO", "FULGOR", "CEFIRO", "VITA", "GRAVITAS", "LUMEN"]
	var expected_msgs: Array[String] = [
		"¡Resonancia de Pyra!",
		"¡Resonancia de Crio!",
		"¡Resonancia de Fulgor!",
		"¡Resonancia de Céfiro!",
		"¡Resonancia de Vita!",
		"¡Resonancia de Gravitas!",
		"¡Resonancia de Lumen!"
	]

	for i in range(elements.size()):
		var res: Dictionary = core.apply_magic_hit(elements[i])
		assert_eq(str(res.get("element")), elements[i], "Elemento registrado: %s" % elements[i])
		assert_eq(str(res.get("message")), expected_msgs[i], "Mensaje de resonancia para: %s" % elements[i])
		var col: Color = res.get("color", Color.BLACK)
		assert_true(col.a > 0.9, "Color válido para: %s" % elements[i])


func test_inventory_provisions_all_seven_magicites() -> void:
	var inv := InventoryCore.new(LootDropConfig.new())
	inv.ensure_minimum_magicite_for_testing(3, true)

	var order: Array[String] = MagicSpellConfig.get_magicite_cycle_order()
	for m_id in order:
		assert_true(inv.get_magicite_count(m_id) >= 3, "Inventario debe contener al menos 3 de %s" % m_id)


func test_forest_level_has_single_chronicle_and_no_static_crystal() -> void:
	var forest_scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	assert_not_null(forest_scene, "Escena forest_level.tscn debe cargar")
	if forest_scene == null:
		return

	var forest := forest_scene.instantiate() as ForestLevel
	forest._world = forest.get_node_or_null("SubViewportContainer/SubViewport/World") as Node3D
	forest._setup_magic_and_start_menu()

	assert_not_null(forest.get_chronicle_prop(), "ForestLevel debe tener su Crónica Mística")
	assert_true(forest.get_chronicle_prop() is GodotChronicleProp, "Crónica Mística debe ser GodotChronicleProp")

	# Verificar que no exista ningún nodo duplicado estático con nombre "Crystal"
	var duplicate_crystals = forest.find_children("Crystal", "", true, false)
	assert_eq(duplicate_crystals.size(), 0, "No deben existir nodos estáticos duplicados 'Crystal' en el Bosque")

	forest.free()


func test_arena_adapter_uses_chronicle_altar() -> void:
	var root := Node3D.new()
	var arena := GodotCombatArenaAdapter.new(root, null)
	var layout := ArenaLayoutConfig.new()
	var stage_def := StageDefinitionBuilder.tutorial_stage(4)
	layout.apply_stage_definition(stage_def, false)

	arena.setup_targets_from_config(layout)
	var altar_prop: GodotChronicleProp = arena.get_altar_chronicle_prop()
	assert_not_null(altar_prop, "El Altar de la Arena debe ser una instancia de GodotChronicleProp")

	root.free()
