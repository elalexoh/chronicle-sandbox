extends GutTestLite

## Pruebas unitarias para la escena separada Forest Splat Sandbox (Spec 170).


func test_forest_splat_sandbox_loads_with_block_0_and_managers() -> void:
	var packed: PackedScene = ResourceLoader.load("res://levels/forest_splat/forest_splat_sandbox.tscn") as PackedScene
	assert_not_null(packed, "forest_splat_sandbox.tscn debe cargar correctamente")
	var inst: Node = packed.instantiate()
	assert_not_null(inst)
	assert_not_null(inst.find_child("Block_0", true, false), "Debe contener Block_0")
	assert_not_null(inst.find_child("TerrainFoliageManager", true, false), "Debe contener TerrainFoliageManager")
	assert_not_null(inst.find_child("TerrainSplatManager", true, false), "Debe contener TerrainSplatManager")
	var env_node: WorldEnvironment = inst.find_child("WorldEnvironment", true, false) as WorldEnvironment
	assert_not_null(env_node)
	assert_eq(env_node.environment.background_mode, Environment.BG_COLOR, "El fondo por defecto debe ser color sólido")
	assert_eq(env_node.environment.background_color, Color(0.0, 0.0, 0.0, 1.0), "El fondo por defecto debe ser negro")
	inst.background_color = Color(0.1, 0.2, 0.3, 1.0)
	assert_eq(env_node.environment.background_color, Color(0.1, 0.2, 0.3, 1.0), "background_color debe actualizarse en tiempo real")
	inst.background_style = 1
	assert_eq(env_node.environment.background_mode, Environment.BG_SKY, "Debe permitir cambiar a Cielo")
	inst.free()


func test_forest_level_no_longer_contains_block_0() -> void:
	var packed: PackedScene = ResourceLoader.load("res://levels/forest/forest_level.tscn") as PackedScene
	assert_not_null(packed)
	var inst: Node = packed.instantiate()
	assert_null(inst.get_node_or_null("Block_0"), "forest_level.tscn ya no debe contener Block_0")
	inst.free()


func test_boot_selector_exposes_forest_splat_sandbox_button() -> void:
	var selector := BootSelector.new()
	selector._build_ui()
	assert_not_null(selector._btn_forest_splat_sandbox, "BootSelector debe exponer botón para Forest Splat Sandbox")
	assert_true(selector._nav_buttons.has(selector._btn_forest_splat_sandbox))
	selector.free()


func test_forest_splat_sandbox_supports_pixel_scale_camera_and_colorimetry() -> void:
	var packed: PackedScene = ResourceLoader.load("res://levels/forest_splat/forest_splat_sandbox.tscn") as PackedScene
	var inst := packed.instantiate() as ForestSplatSandbox
	inst._ready()

	inst.apply_pixel_scale(3)

	var boot: GodotLevelGameplayBootstrap = inst.get_gameplay_bootstrap()
	assert_not_null(boot, "Debe inicializar GodotLevelGameplayBootstrap")
	assert_not_null(inst._player, "Debe inicializar PlayerCharacter")
	assert_true(inst._player.auto_physics_step, "Debe habilitar auto_physics_step en el jugador como ForestLevel")

	var key_x := InputEventKey.new()
	key_x.keycode = KEY_X
	key_x.pressed = true
	var cam_adapter := inst.find_child("FollowCamera", true, false) as GodotFollowCameraAdapter
	var initial_preset: int = int(cam_adapter.preset)
	assert_true(boot.handle_unhandled_input(key_x), "Debe manejar atajo de cámara KEY_X")
	assert_ne(int(cam_adapter.preset), initial_preset, "KEY_X debe cambiar el preset en GodotFollowCameraAdapter")

	var sub_cam := inst.get_node_or_null("SubViewportContainer/SubViewport/MainCamera3D") as Camera3D
	assert_not_null(sub_cam, "Debe usar la cámara dentro de SubViewport")
	assert_null(inst.get_node_or_null("MainCamera3D"), "No debe crear una cámara duplicada en la raíz")
	var cam_pos_before: Vector3 = sub_cam.position
	inst._player.position += Vector3(6.0, 0.0, 4.0)
	cam_adapter.step(0.1)
	assert_ne(sub_cam.position, cam_pos_before, "La cámara del SubViewport debe seguir al jugador")

	var loop := Engine.get_main_loop() as SceneTree
	if loop != null and loop.root != null:
		loop.root.add_child(inst)
		var resolved_cam: Camera3D = GodotFollowCameraAdapter.resolve_active_camera_for_node(inst._player)
		assert_eq(resolved_cam, sub_cam, "Debe resolver MainCamera3D dentro de SubViewport aunque PlayerCharacter esté en la raíz")
		inst._player._sync_camera_yaw_from_viewport()
		var bz: Vector3 = sub_cam.global_transform.basis.z
		assert_almost_eq(inst._player.get_locomotion_config().camera_yaw_offset_rad, atan2(-bz.x, bz.z), 0.001, "Debe sincronizar el yaw de cámara desde SubViewport")
		loop.root.remove_child(inst)

	var pause_host := boot.get_node_or_null("PauseMenuHost") as GodotPauseMenuHost
	assert_not_null(pause_host)
	assert_true(bool(pause_host._cfg.get("has_colorimetry", false)), "PauseMenuHost debe tener colorimetría habilitada")

	inst.free()
