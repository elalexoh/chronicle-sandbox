extends GutTestLite

## Pruebas unitarias para sombras de nubes (CloudShadowCore, GodotCloudShadowCaster y ForestLevel).

func test_resolve_direction_wind_vs_manual_and_fallback() -> void:
	var wind_dir := Vector3(0.0, 0.0, 2.0)
	var from_wind: Vector2 = CloudShadowCore.resolve_direction_xz(true, wind_dir, 45.0)
	assert_almost_eq(from_wind.x, 0.0, 0.001, "Debe seguir dirección X del viento")
	assert_almost_eq(from_wind.y, 1.0, 0.001, "Debe seguir dirección Z del viento normalizada")

	var from_manual: Vector2 = CloudShadowCore.resolve_direction_xz(false, wind_dir, 90.0)
	assert_almost_eq(from_manual.x, 0.0, 0.001, "90 grados en XZ apunta X=0")
	assert_almost_eq(from_manual.y, 1.0, 0.001, "90 grados en XZ apunta Z=1")

	var fallback: Vector2 = CloudShadowCore.resolve_direction_xz(true, Vector3.ZERO, 0.0)
	assert_almost_eq(fallback.x, 1.0, 0.001, "Vector de viento nulo debe usar ángulo manual / fallback (1, 0)")
	assert_almost_eq(fallback.y, 0.0, 0.001, "Fallback Z=0")


func test_step_position_drift_wrap_and_guards() -> void:
	var start := Vector2(44.0, 0.0)
	var moved: Vector2 = CloudShadowCore.step_position_xz(start, Vector2(1.0, 0.0), 2.0, 1.0, 45.0)
	assert_almost_eq(moved.x, -44.0, 0.001, "Al cruzar +45.0 debe envolver a -44.0")

	var neg_wrap: Vector2 = CloudShadowCore.step_position_xz(Vector2(-44.0, 0.0), Vector2(-1.0, 0.0), 2.0, 1.0, 45.0)
	assert_almost_eq(neg_wrap.x, 44.0, 0.001, "Al cruzar -45.0 debe envolver a +44.0")

	var static_pos: Vector2 = CloudShadowCore.step_position_xz(start, Vector2(1.0, 0.0), 0.0, 1.0, 45.0)
	assert_almost_eq(static_pos.x, 44.0, 0.001, "Velocidad 0 debe mantener la posición intacta")

	var no_wrap: Vector2 = CloudShadowCore.step_position_xz(start, Vector2(1.0, 0.0), 2.0, 1.0, 0.0)
	assert_almost_eq(no_wrap.x, 46.0, 0.001, "wrap_extent <= 0 no debe dividir por cero ni envolver")

	var sway: Vector2 = CloudShadowCore.compute_sway_velocity_xz(Vector2(1.0, 0.0), 1.0, 0.0, 1.0, 1.5707963)
	assert_almost_eq(sway.x, 0.0, 0.01, "Sway perpendicular a (1,0) no altera X")
	assert_true(absf(sway.y) > 0.5, "Sway perpendicular a (1,0) oscila en Z")


func test_cloud_caster_shadows_only_and_zero_collision() -> void:
	var caster := GodotCloudShadowCaster.new()
	caster.cloud_shape = GodotCloudShadowCaster.CloudShape.LOBED
	caster.size_xz = Vector2(14.0, 9.0)
	caster._enter_tree()

	var meshes: Array[MeshInstance3D] = caster.get_shadow_meshes()
	assert_eq(meshes.size(), GodotCloudShadowCaster.LOBED_PARTS.size(), "Nube lobulada debe generar 5 mallas proyectoras")
	for mesh_inst in meshes:
		assert_eq(
			mesh_inst.cast_shadow,
			GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
			"Cada malla de nube debe ser SHADOWS_ONLY (invisible a cámara)"
		)

	var bodies: Array[Node] = caster.find_children("*", "CollisionObject3D", true, false)
	assert_eq(bodies.size(), 0, "Las nubes no deben tener colisiones físicas")

	caster.apply_global_settings(false, 22.0, 1.5)
	assert_almost_eq(caster.position.y, 22.0, 0.001, "apply_global_settings debe actualizar altura Y")
	caster.free()


func test_cloud_caster_texture_shape_uses_alpha_scissor_and_shadows_only() -> void:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, 1.0, 1.0, 1.0))
	var tex := ImageTexture.create_from_image(img)

	var caster := GodotCloudShadowCaster.new()
	caster.cloud_shape = GodotCloudShadowCaster.CloudShape.TEXTURE
	caster.cloud_texture = tex
	caster.alpha_scissor_threshold = 0.4
	caster._enter_tree()

	var meshes: Array[MeshInstance3D] = caster.get_shadow_meshes()
	assert_eq(meshes.size(), 1, "Modo TEXTURE debe generar 1 plano proyector")
	assert_eq(
		meshes[0].cast_shadow,
		GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
		"El plano con textura debe ser SHADOWS_ONLY"
	)
	var mat := meshes[0].material_override as ShaderMaterial
	assert_not_null(mat, "Debe asignar ShaderMaterial con máscara blanco/negro")
	assert_eq(mat.get_shader_parameter("cloud_mask"), tex, "Debe usar la textura asignada en cloud_mask")
	assert_almost_eq(float(mat.get_shader_parameter("alpha_scissor_threshold")), 0.4, 0.001, "Debe respetar alpha_scissor_threshold")
	caster.free()


func test_forest_level_cloud_shadows_sync_and_step_headless() -> void:
	var forest_scene: PackedScene = load("res://levels/forest/forest_level.tscn") as PackedScene
	assert_not_null(forest_scene, "Debe cargar forest_level.tscn")
	var level := forest_scene.instantiate() as ForestLevel
	assert_not_null(level, "Debe instanciar ForestLevel")

	var caster := level.get_node_or_null("SubViewportContainer/SubViewport/World/CloudShadow_1") as GodotCloudShadowCaster
	assert_not_null(caster, "forest_level.tscn debe incluir CloudShadow_1")
	var initial_x: float = caster.position.x

	level.cloud_shadows_enabled = true
	level.cloud_altitude_y = 21.0
	level.cloud_follow_wind = false
	level.cloud_direction_degrees = 0.0
	level.cloud_speed = 4.0
	level.sync_cloud_shadows()
	assert_almost_eq(caster.position.y, 21.0, 0.001, "sync_cloud_shadows debe sincronizar altura Y")

	level.step_cloud_shadows(0.5)
	assert_true(not is_equal_approx(caster.position.x, initial_x), "step_cloud_shadows debe desplazar la nube en el plano XZ")

	level.free()
