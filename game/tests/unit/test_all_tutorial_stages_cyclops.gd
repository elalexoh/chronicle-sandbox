extends GutTestLite
## Suite de pruebas unitarias para verificar la presencia de geometría Cyclops en todos los stages del Tutorial (Spec 77)

const DUNGEON_PATH := "res://levels/tutorial/tutorial_dungeon.tres"

const STAGE_PATHS := [
	"res://levels/tutorial/stage_01_movement.tscn",
	"res://levels/tutorial/stage_02_combat.tscn",
	"res://levels/tutorial/stage_03_loot.tscn",
	"res://levels/tutorial/stage_04_puzzles.tscn",
	"res://levels/tutorial/stage_05_magic.tscn",
]


func test_tutorial_dungeon_resource_links_external_stages() -> void:
	var dungeon: StageSequence = load(DUNGEON_PATH) as StageSequence
	assert_not_null(dungeon, "El recurso tutorial_dungeon.tres debe existir y ser válido")
	assert_eq(dungeon.stages.size(), 5, "tutorial_dungeon.tres debe contener exactamente 5 stages")

	for i in range(dungeon.stages.size()):
		var stage_scene: PackedScene = dungeon.stages[i] as PackedScene
		assert_not_null(stage_scene, "El stage %d en tutorial_dungeon.tres debe ser válido" % (i + 1))
		assert_true(stage_scene is PackedScene, "El stage %d debe ser una PackedScene" % (i + 1))
		assert_true(stage_scene.resource_path.begins_with("res://levels/tutorial/stage_0"), "El stage %d debe apuntar a un archivo .tscn externo" % (i + 1))


func test_each_tutorial_stage_has_cyclops_blocks_and_no_legacy_boxmeshes() -> void:
	for path in STAGE_PATHS:
		var scene := load(path) as PackedScene
		assert_not_null(scene, "La escena %s debe existir" % path)

		var inst: Node = scene.instantiate()
		assert_not_null(inst, "Debe instanciarse correctamente %s" % path)

		var decor: Node = inst.get_node_or_null("Decor")
		assert_not_null(decor, "%s debe contener un nodo Decor" % path)

		var cyclops_blocks: Node = decor.get_node_or_null("CyclopsBlocks")
		assert_not_null(cyclops_blocks, "%s debe contener Decor/CyclopsBlocks" % path)

		var floor_block: Node = cyclops_blocks.get_node_or_null("Block_Floor_Main")
		assert_not_null(floor_block, "%s debe contener Decor/CyclopsBlocks/Block_Floor_Main" % path)
		assert_not_null(floor_block.get("mesh_vector_data"), "%s debe tener mesh_vector_data en Block_Floor_Main" % path)

		var south_bridge: Node = cyclops_blocks.get_node_or_null("Block_South_Bridge")
		assert_not_null(south_bridge, "%s debe contener Decor/CyclopsBlocks/Block_South_Bridge" % path)

		# Comprobar que no existen los BoxMeshes antiguos de CliffSkirt y SouthBridge
		var old_cliff: Node = decor.get_node_or_null("CliffSkirt")
		assert_null(old_cliff, "%s NO debe tener el nodo legacy CliffSkirt" % path)

		var old_bridge: Node = decor.get_node_or_null("SouthBridge")
		assert_null(old_bridge, "%s NO debe tener el nodo legacy SouthBridge" % path)

		inst.free()
