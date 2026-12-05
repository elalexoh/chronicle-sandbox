extends GutTestLite


func test_room_durazno_loads_with_parity_bootstrap_portal_and_border_walls() -> void:
	var packed := ResourceLoader.load(PlayerSessionCore.SCENE_ROOM_DURAZNO) as PackedScene
	assert_not_null(packed, "Debe cargar room_durazno.tscn")

	var inst := packed.instantiate() as RoomDurazno
	assert_not_null(inst, "La raíz debe instanciarse como RoomDurazno")

	var loop := Engine.get_main_loop() as SceneTree
	if loop != null and loop.root != null:
		loop.root.add_child(inst)
	else:
		inst._ready()

	assert_not_null(inst._player, "Debe inicializar PlayerCharacter (Durazno)")
	assert_true(inst._player.auto_physics_step, "Debe habilitar auto_physics_step por defecto")

	var sub_cam := inst.get_node_or_null("SubViewportContainer/SubViewport/MainCamera3D") as Camera3D
	assert_not_null(sub_cam, "Debe existir MainCamera3D dentro de SubViewport")
	assert_null(inst.get_node_or_null("MainCamera3D"), "No debe duplicar cámara en la raíz")

	var cam_adapter := inst.get_node_or_null("FollowCamera") as GodotFollowCameraAdapter
	assert_not_null(cam_adapter, "Debe existir FollowCamera")
	var cam_pos_before: Vector3 = sub_cam.position
	inst._player.position += Vector3(5.0, 0.0, 3.0)
	cam_adapter.step(0.1)
	assert_ne(sub_cam.position, cam_pos_before, "FollowCamera debe mover MainCamera3D del SubViewport")

	var boot: GodotLevelGameplayBootstrap = inst.get_gameplay_bootstrap()
	assert_not_null(boot, "Debe inicializar GodotLevelGameplayBootstrap")
	var pause_host := boot.get_node_or_null("PauseMenuHost") as GodotPauseMenuHost
	assert_not_null(pause_host)
	assert_true(bool(pause_host._cfg.get("has_colorimetry", false)), "Debe tener colorimetría habilitada por defecto")

	var portal := inst.get_node_or_null("HubReturnPortal") as ReturnCrystalPortal
	assert_not_null(portal, "Debe incluir HubReturnPortal movible en la raíz")
	assert_eq(portal.target_scene_path, PlayerSessionCore.SCENE_HUB, "El TP debe mandar por defecto al Hub")
	assert_eq(portal.portal_style, 1, "Debe usar el estilo compacto Baldosa Suelo")
	var return_emitted := [false]
	portal.return_requested.connect(func() -> void: return_emitted[0] = true)
	portal._on_body_entered(inst._player)
	assert_true(portal.is_player_near(), "Debe detectar al jugador cerca del portal")
	assert_false(inst._player.combat_enabled, "Estar sobre la baldosa TP debe suprimir ataque/combate igual que en el Hub")
	portal._on_body_exited(inst._player)
	assert_true(inst._player.combat_enabled, "Salir de la baldosa TP debe restaurar combate")
	portal._on_body_entered(inst._player)
	if loop != null and loop.root != null and inst.get_parent() == loop.root:
		loop.root.remove_child(inst)
	var key_e := InputEventKey.new()
	key_e.keycode = KEY_E
	key_e.pressed = true
	portal._unhandled_input(key_e)
	assert_true(return_emitted[0], "Presionar E sobre la baldosa TP debe disparar return_requested")

	var borders := inst.get_node_or_null("BorderWalls") as StaticBody3D
	assert_not_null(borders, "Debe generar BorderWalls para impedir atravesar los bordes")
	assert_true(borders.get_child_count() > 0, "BorderWalls debe contener CollisionShape3D en bordes expuestos")

	var env := inst.get_node_or_null("WorldEnvironment") as WorldEnvironment
	assert_not_null(env)
	assert_eq(env.environment.background_mode, Environment.BG_COLOR, "Fondo sólido por defecto")
	assert_eq(env.environment.background_color, Color(0.0, 0.0, 0.0, 1.0), "Fondo negro por defecto")
	inst.free()


func test_hub_level_contains_room_durazno_portal() -> void:
	var hub_packed := ResourceLoader.load(PlayerSessionCore.SCENE_HUB) as PackedScene
	assert_not_null(hub_packed, "Debe cargar hub_level.tscn")
	var hub := hub_packed.instantiate()
	var portal := hub.find_child("Portal_room_durazno", true, false) as Node3D
	assert_not_null(portal, "Hub Central debe contener Portal_room_durazno")
	hub.free()
