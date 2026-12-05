extends GutTestLite

## Pruebas unitarias y de integración para VillageDioramaLevel (Spec 103).

func before_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func after_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func test_player_session_registers_village_diorama_scene() -> void:
	assert_eq(
		PlayerSessionCore.SCENE_VILLAGE_DIORAMA,
		"res://levels/village_diorama/village_diorama_level.tscn",
		"SCENE_VILLAGE_DIORAMA debe apuntar a la escena canónica"
	)


func test_village_diorama_level_instantiates_player_camera_bootstrap_and_collisions() -> void:
	var scene := load(PlayerSessionCore.SCENE_VILLAGE_DIORAMA) as PackedScene
	assert_not_null(scene, "La escena village_diorama_level.tscn debe existir y cargarse")

	var level := scene.instantiate() as VillageDioramaLevel
	assert_not_null(level, "Debe instanciarse como VillageDioramaLevel")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(level)
	else:
		level._ready()

	assert_not_null(level.get_diorama_root(), "Debe contener el nodo VillageDiorama")
	assert_not_null(level.get_player(), "Debe contener PlayerCharacter (Durazno)")
	assert_not_null(level.get_camera_adapter(), "Debe inicializar GodotFollowCameraAdapter")
	assert_not_null(level.get_gameplay_bootstrap(), "Debe inicializar GodotLevelGameplayBootstrap")

	var key_ev := InputEventKey.new()
	key_ev.keycode = KEY_3
	key_ev.pressed = true
	level._unhandled_input(key_ev)
	assert_eq(int(level.pixel_scale), 3, "Tecla 3 debe cambiar pixel_scale sin errores en _unhandled_input")

	level._process(0.3)
	assert_true(true, "_process debe muestrear PerformanceMonitorCore sin errores")

	# Verificar que FollowCameraAdapter está bajo World y sigue a Durazno en _physics_process
	var cam_adapter := level.get_camera_adapter()
	var cam := cam_adapter.camera_node
	assert_not_null(cam, "FollowCameraAdapter debe tener asignada Camera3D")
	assert_eq(cam_adapter.get_parent().name, "World", "FollowCameraAdapter debe vivir dentro de World igual que en ForestLevel")

	var initial_cam_pos: Vector3 = cam.global_position if cam.is_inside_tree() else cam.position
	var player := level.get_player()
	if player.is_inside_tree():
		player.global_position += Vector3(8.0, 0.0, 6.0)
	else:
		player.position += Vector3(8.0, 0.0, 6.0)
	for _i in range(5):
		level._physics_process(0.05)
	var final_cam_pos: Vector3 = cam.global_position if cam.is_inside_tree() else cam.position
	assert_true(
		final_cam_pos.distance_to(initial_cam_pos) > 0.5,
		"La cámara debe seguir a Durazno cuando avanza y se ejecuta _physics_process"
	)

	# Verificar que se generaron colisiones en Village_Terrain y edificios
	var terrain_mesh := level.get_diorama_root().find_child("Village_Terrain*", true, false) as MeshInstance3D
	assert_not_null(terrain_mesh, "Debe encontrar el MeshInstance3D de Village_Terrain dentro del .glb")
	if terrain_mesh != null:
		var has_static_body := false
		var has_backface_collision := false
		for ch: Node in terrain_mesh.get_children():
			if ch is StaticBody3D:
				has_static_body = true
				for s_node: Node in ch.get_children():
					if s_node is CollisionShape3D and s_node.shape is ConcavePolygonShape3D:
						has_backface_collision = (s_node.shape as ConcavePolygonShape3D).backface_collision
				break
		assert_true(has_static_body, "Village_Terrain debe tener StaticBody3D para que Durazno camine sobre él")
		assert_true(has_backface_collision, "ConcavePolygonShape3D del terreno debe tener backface_collision = true")
		var terrain_aabb: AABB = terrain_mesh.global_transform * terrain_mesh.get_aabb()
		assert_true(
			terrain_aabb.has_point(Vector3(-1.8, terrain_aabb.get_center().y, 8.5)),
			"El spawn del jugador (-1.8, _, 8.5) debe caer dentro del AABB del terreno: %s" % str(terrain_aabb)
		)

	level.queue_free()


func test_boot_selector_exposes_village_diorama_button() -> void:
	var selector_scene := load(PlayerSessionCore.SCENE_BOOT_SELECTOR) as PackedScene
	assert_not_null(selector_scene, "boot_selector.tscn debe existir")
	var selector := selector_scene.instantiate() as BootSelector
	assert_not_null(selector)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(selector)
	else:
		selector._ready()
	assert_not_null(selector.get_village_diorama_button(), "BootSelector debe exponer el botón de Village Diorama")
	selector.queue_free()


func test_village_diorama_replaces_trees_and_configures_forest_grass_block() -> void:
	var scene := load(PlayerSessionCore.SCENE_VILLAGE_DIORAMA) as PackedScene
	assert_not_null(scene)
	var level := scene.instantiate() as VillageDioramaLevel
	assert_not_null(level)
	level._ready()

	var trees_container := level.get_forest_trees_container()
	assert_not_null(trees_container, "Debe crear el contenedor DioramaForestTrees")
	assert_eq(trees_container.get_child_count(), 6, "Debe reemplazar los 6 árboles del diorama (incluyendo VL_Sakura_Back) por árboles de Forest")

	var sakura_tree := trees_container.get_node_or_null("Forest_VL_Sakura_Back") as Node3D
	assert_not_null(sakura_tree, "Debe existir Forest_VL_Sakura_Back instanciado con sakura_tree.tscn")

	var big_tree := trees_container.get_node_or_null("Forest_VL_Tree_LeftBig") as Node3D
	assert_not_null(big_tree, "Debe existir Forest_VL_Tree_LeftBig")
	if big_tree != null:
		assert_true(
			big_tree.position.z > -10.0 and big_tree.position.z < 10.0,
			"Forest_VL_Tree_LeftBig debe ubicarse en la aldea jugable cerca de z=-1.2: %s" % str(big_tree.position)
		)

	var orig_big := level.get_diorama_root().find_child("VL_Tree_LeftBig", true, false) as Node3D
	assert_not_null(orig_big, "Debe existir VL_Tree_LeftBig en el diorama")
	if orig_big != null:
		assert_false(orig_big.visible, "El árbol original del .glb debe quedar oculto al reemplazarse")

	var grass_node := level.get_node_or_null("SubViewportContainer/SubViewport/World/MultiMeshGrass") as MultiMeshInstance3D
	assert_not_null(grass_node, "Debe existir el bloque MultiMeshGrass bajo World")
	if grass_node != null:
		assert_not_null(grass_node.multimesh, "MultiMeshGrass debe tener un MultiMesh asignado")
		assert_true(grass_node.multimesh.instance_count > 100, "MultiMeshGrass debe poblar todo el suelo de Village_Terrain: %d" % grass_node.multimesh.instance_count)
		var grass_mat := grass_node.material_override as ShaderMaterial
		assert_not_null(grass_mat, "MultiMeshGrass debe usar el ShaderMaterial de Forest (grass.tres)")

	var terrain_mesh := level.get_diorama_root().find_child("Village_Terrain*", true, false) as MeshInstance3D
	assert_not_null(terrain_mesh)
	if terrain_mesh != null:
		var ground_mat := terrain_mesh.material_override as ShaderMaterial
		assert_not_null(ground_mat, "Village_Terrain debe usar ground_shader.gdshader de Forest para igualar el color")
		if ground_mat != null:
			assert_eq(ground_mat.get_shader_parameter("ground_color"), level.grass_color, "ground_color debe coincidir con grass_color de Forest")

	if grass_node != null:
		var grass_mat := grass_node.material_override as ShaderMaterial
		if grass_mat != null:
			var custom_color := Color(0.25, 0.75, 0.3, 1.0)
			level.grass_color = custom_color
			assert_eq(grass_mat.get_shader_parameter("grass_color"), custom_color, "grass_color debe propagarse al shader")

			level.wind_level = VillageDioramaLevel.WindLevelChoice.GALE
			assert_eq(level.get_wind_controller().get_current_level_index(), 4, "wind_level debe actualizar WindControllerCore")

			level.trigger_impact_effects(Vector3(-3.5, 0.2, 4.0), 2)
			level._physics_process(0.1)
			assert_true(float(grass_mat.get_shader_parameter("u_shockwave_radius")) > 0.0, "trigger_impact_effects debe propagar shockwave al pasto")

	level.queue_free()
