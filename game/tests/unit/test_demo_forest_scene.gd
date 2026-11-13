extends GutTestLite
## Pruebas de integración para la escena DemoForest (3D Pixel Art Vegetation).
## Verifica que la escena instancie correctamente, cargue al personaje jugable (GodotPlayerController)
## y configure la colisión de suelo y cámara.

func test_demo_forest_scene_instantiates_and_initializes_player_cleanly() -> void:
	var scene := load("res://vegetation_reference/Scenes/DemoForest.tscn") as PackedScene
	assert_not_null(scene, "La escena DemoForest.tscn debe existir y ser válida")

	var forest := scene.instantiate() as DemoForestScene
	assert_not_null(forest, "La escena debe instanciarse como DemoForestScene")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	var player := forest.get_player()
	assert_not_null(player, "Debe instanciar el GodotPlayerController (Clavat Knight) en DemoForest")
	assert_true(player.auto_physics_step, "El jugador debe tener auto_physics_step habilitado")
	assert_not_null(player.get_visual_adapter(), "El jugador debe tener su visual adapter activo")

	var loco_cfg := player.get_locomotion_config()
	assert_not_null(loco_cfg, "Debe tener configuración de locomoción")
	assert_false(loco_cfg.quantize_8_directions, "Por defecto debe tener movimiento 360 libre como en el tutorial")
	assert_true(loco_cfg.camera_relative_axes, "Por defecto debe tener ejes relativos a la cámara como en el tutorial")
	assert_true(loco_cfg.smooth_character_turn, "Por defecto debe tener giro suave como en el tutorial")

	var ground_col := forest.find_child("GroundStaticBody", true, false) as StaticBody3D
	assert_not_null(ground_col, "Debe existir la colisión física GroundStaticBody sobre el suelo")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()
