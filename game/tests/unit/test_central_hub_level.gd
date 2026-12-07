extends GutTestLite

## Suite de pruebas unitarias e integración para el HUB Central 3D (levels/hub/hub_level.tscn).
## Valida instanciación, unificación de cámara (perspectiva, FOV 32°), pedestal de cambio de modelo
## y los 4 portales de viaje físicos sin dependencias rotas.

func test_central_hub_instantiates_and_has_universal_camera() -> void:
	PlayerSessionCore.set_active_pixel_scale(2)
	PlayerSessionCore.set_active_model_by_index(0)

	var scene := load("res://levels/hub/hub_level.tscn") as PackedScene
	assert_not_null(scene, "La escena hub_level.tscn debe existir y ser válida")

	var hub := scene.instantiate() as CentralHubLevel
	assert_not_null(hub, "Debe instanciarse correctamente como CentralHubLevel")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(hub)
	else:
		hub._ready()

	# 1. Cámara Universal Perspectiva 32°
	var cam: Camera3D = hub.get_camera()
	assert_not_null(cam, "Debe contar con Camera3D")
	assert_eq(cam.projection, Camera3D.PROJECTION_PERSPECTIVE, "La cámara del Hub debe ser de proyección PERSPECTIVA")
	assert_eq(cam.fov, 32.0, "La cámara del Hub debe usar el FOV universal de 32 grados")
	assert_not_null(hub.get_camera_adapter(), "Debe contar con GodotFollowCameraAdapter")

	# 2. Pixelado retro SubViewportContainer
	assert_eq(hub.get_current_pixel_scale(), 2, "La escala por defecto debe ser 2x")
	hub.set_pixel_scale_index(2) # 3x
	assert_eq(hub.get_current_pixel_scale(), 3, "Debe actualizarse la escala a 3x")

	# 3. Pedestal de Modelo
	var ped_area: Area3D = hub.get_pedestal_area()
	assert_not_null(ped_area, "Debe existir el sensor Area3D del pedestal de modelos")

	var initial_model: String = PlayerSessionCore.get_active_model_path()
	hub.interact_pedestal()
	var new_model: String = PlayerSessionCore.get_active_model_path()
	assert_ne(initial_model, new_model, "Interactuar con el pedestal debe ciclar el modelo activo en sesión")

	# 4. Portales de viaje físicos
	var portals: Array[Dictionary] = hub.get_portals()
	assert_eq(portals.size(), 10, "El Hub debe contener los 10 portales de viaje")

	var dests: Array[String] = []
	for p in portals:
		dests.append(str(p["dest"]))

	assert_true(dests.has("res://levels/tutorial/tutorial_level.tscn"), "Debe existir portal a la Mazmorra Tutorial")
	assert_true(dests.has("res://levels/forest/forest_level.tscn"), "Debe existir portal al Bosque")
	assert_true(dests.has("res://levels/hub_town_prototype/hub_town_prototype.tscn"), "Debe existir portal al Hub Town Prototype")
	assert_true(dests.has("res://src/scenes/showroom/animation_showroom_level.tscn"), "Debe existir portal al Showroom")
	assert_true(dests.has(PlayerSessionCore.SCENE_ROOM_DURAZNO), "Debe existir portal a RoomDurazno")
	assert_true(dests.has("res://src/scenes/sandbox_toon_hatching.tscn"), "Debe existir portal a la Sala Toon Hatching")
	assert_true(dests.has("res://levels/poc_sandbox/poc_sandbox.tscn"), "Debe existir portal al PoC Sandbox Cyclops")
	assert_true(dests.has("res://src/scenes/magic/TestArena.tscn"), "Debe existir portal a la Arena de Hechizos (Noita)")
	assert_true(dests.has("res://levels/village_diorama/village_diorama_level.tscn"), "Debe existir portal al Diorama Aldea")
	assert_true(dests.has("res://levels/poc_dungeon/poc_dungeon_level.tscn"), "Debe existir portal a la Mazmorra PoC")

	# 5. Limpieza
	hub.clean_up()
	hub.free()


func test_boot_selector_has_hub_access() -> void:
	var selector := BootSelector.new()
	selector._ready()

	assert_not_null(selector.get_hub_button(), "BootSelector debe tener un botón de acceso al HUB Central")

	selector.free()
