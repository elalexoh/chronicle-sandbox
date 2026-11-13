extends GutTestLite
## Suite de pruebas de integración para la escena aislada SandboxPaintedValley.

func test_sandbox_painted_valley_scene_instantiates_and_initializes_cleanly() -> void:
	var scene := load("res://src/scenes/sandbox_painted_valley.tscn") as PackedScene
	assert_not_null(scene, "La escena sandbox_painted_valley.tscn debe existir y ser válida")

	var sandbox := scene.instantiate() as SandboxPaintedValley
	assert_not_null(sandbox, "La escena debe instanciarse como SandboxPaintedValley")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(sandbox)
	else:
		sandbox._ready()

	assert_not_null(sandbox.get_ground_mesh(), "El suelo procedural debe haberse instanciado")
	assert_not_null(sandbox.get_grass_adapter(), "El sistema de hierba MultiMesh debe estar activo")
	assert_true(sandbox.get_grass_adapter().get_instance_count() > 3000, "Debe tener miles de instancias en sus anillos")

	assert_not_null(sandbox.get_post_process_adapter(), "El adaptador de post-proceso Kuwahara+Inking debe estar activo")
	assert_true(sandbox.get_post_process_adapter().is_effect_enabled(), "El post-proceso debe iniciar activo")

	assert_not_null(sandbox.get_wanderer(), "El modelo del Wanderer debe estar instanciado")
	var player := sandbox.get_player()
	assert_not_null(player, "El jugador GodotPlayerController debe estar activo")
	var loco_cfg := player.get_locomotion_config()
	assert_not_null(loco_cfg, "Debe tener configuración de locomoción")
	assert_false(loco_cfg.quantize_8_directions, "Por defecto debe tener movimiento 360 libre como en el tutorial")
	assert_true(loco_cfg.camera_relative_axes, "Por defecto debe tener ejes relativos a la cámara como en el tutorial")
	assert_true(loco_cfg.smooth_character_turn, "Por defecto debe tener giro suave como en el tutorial")

	if sandbox.get_parent() != null:
		sandbox.get_parent().remove_child(sandbox)
	sandbox.free()
