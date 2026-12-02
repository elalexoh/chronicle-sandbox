extends GutTestLite

## Pruebas para la escena canónica y controlador TutorialLevel (levels/tutorial/tutorial_level.tscn).

func test_tutorial_level_scene_loads_and_instantiates() -> void:
	PlayerSessionCore.reset_to_defaults()
	var scene := load("res://levels/tutorial/tutorial_level.tscn") as PackedScene
	assert_not_null(scene, "La escena tutorial_level.tscn debe existir y ser válida")

	var tut := scene.instantiate() as Node
	assert_not_null(tut, "Debe instanciarse correctamente TutorialLevel")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(tut)
	else:
		tut._ready()

	assert_not_null(tut.get_camera(), "TutorialLevel debe contar con Camera3D")
	assert_eq(tut.get_camera().projection, Camera3D.PROJECTION_PERSPECTIVE, "La cámara de TutorialLevel debe ser de proyección PERSPECTIVE")
	assert_eq(tut.get_camera().fov, 32.0, "TutorialLevel debe usar el FOV universal de 32 grados")

	if tut.has_method("clean_up"):
		tut.clean_up()
	if tut.is_inside_tree():
		tut.get_parent().remove_child(tut)
	tut.free()


func test_tutorial_level_stage_transition_executes_without_crash() -> void:
	var scene := load("res://levels/tutorial/tutorial_level.tscn") as PackedScene
	assert_not_null(scene, "La escena tutorial_level.tscn debe existir")

	var tut: TutorialLevel = scene.instantiate() as TutorialLevel
	assert_not_null(tut, "Debe instanciarse TutorialLevel")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(tut)
	else:
		tut._ready()

	var player := tut.player_node
	if player == null:
		player = tut.find_child("PlayerCharacter", true, false) as GodotPlayerController
	assert_not_null(player, "Debe existir PlayerCharacter en TutorialLevel")

	# Simular salto para desbloquear puerta norte
	player.position = Vector3(0.0, 0.65, 0.0)
	tut._step_tutorial_stage_progression(player)
	player.position = Vector3(0.0, 0.0, 0.0)
	tut._step_tutorial_stage_progression(player)

	# Simular cruce de puerta hacia Stage 2
	player.position = Vector3(0.0, 0.0, -1.65)
	tut._step_tutorial_stage_progression(player)

	assert_eq(tut._tutorial_director.get_current_stage(), 1, "Debe avanzar al Stage 2 sin lanzar error de set_bounds")

	if tut.is_inside_tree():
		tut.get_parent().remove_child(tut)
	tut.free()
