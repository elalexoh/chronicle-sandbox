extends GutTestLite
## Suite de pruebas unitarias para la Comparación de Nubes Anime/Ghibli (Spec 30).
## Valida AnimeSky2DAdapter (Opción A), GhibliCloudMesh (Opción B) y las escenas sandbox correspondientes.

func test_anime_sky_2d_adapter_presets_and_environment() -> void:
	var adapter := AnimeSky2DAdapter.new()
	assert_not_null(adapter, "AnimeSky2DAdapter debe instanciarse")

	adapter._ready()
	assert_not_null(adapter.environment, "Debe inicializar un Environment")
	assert_eq(adapter.environment.background_mode, Environment.BG_SKY, "Background mode debe ser BG_SKY")
	assert_not_null(adapter.environment.sky, "Debe tener un recurso Sky")

	# Presets
	adapter.apply_preset(AnimeSky2DAdapter.Preset.DAY)
	assert_eq(adapter.preset, AnimeSky2DAdapter.Preset.DAY, "Preset debe ser DAY")

	adapter.apply_preset(AnimeSky2DAdapter.Preset.SUNSET)
	assert_eq(adapter.preset, AnimeSky2DAdapter.Preset.SUNSET, "Preset debe ser SUNSET")

	# Coverage and scale
	adapter.cloud_coverage = 0.65
	assert_almost_eq(adapter.cloud_coverage, 0.65, 0.01, "Cloud coverage debe actualizarse")
	adapter.cloud_scale = 1.2
	assert_almost_eq(adapter.cloud_scale, 1.2, 0.01, "Cloud scale debe actualizarse")

	adapter.free()


func test_ghibli_cloud_mesh_construction_and_presets() -> void:
	var cloud := GhibliCloudMesh.new()
	assert_not_null(cloud, "GhibliCloudMesh debe instanciarse")

	cloud._ready()
	# Debe haber creado 10 mallas esféricas como hijos
	var child_count := cloud.get_child_count()
	assert_eq(child_count, 10, "El racimo de nube debe construir exactamente 10 esferas constitutivas")

	for i in range(child_count):
		var mesh_instance := cloud.get_child(i) as MeshInstance3D
		assert_not_null(mesh_instance, "Cada hijo debe ser MeshInstance3D")
		assert_not_null(mesh_instance.material_override, "Cada esfera debe tener asignado el material del racimo")

	# Presets
	cloud.apply_preset(GhibliCloudMesh.Preset.DAY)
	assert_eq(cloud.preset, GhibliCloudMesh.Preset.DAY, "Preset debe ser DAY")

	cloud.apply_preset(GhibliCloudMesh.Preset.SUNSET)
	assert_eq(cloud.preset, GhibliCloudMesh.Preset.SUNSET, "Preset debe ser SUNSET")

	# Unify normals
	cloud.unify_normals = 0.9
	assert_almost_eq(cloud.unify_normals, 0.9, 0.01, "Unify normals debe ser 0.9")

	cloud.free()


func test_sandbox_scenes_instantiation() -> void:
	# Sandbox Opción A: Anime Sky 2D
	var scene_a := load("res://src/scenes/sandbox_anime_sky_2d.tscn") as PackedScene
	assert_not_null(scene_a, "sandbox_anime_sky_2d.tscn debe existir")
	var instance_a := scene_a.instantiate()
	assert_not_null(instance_a, "sandbox_anime_sky_2d debe instanciarse limpiamente")
	instance_a.free()

	# Sandbox Opción B: Ghibli Clouds 3D
	var scene_b := load("res://src/scenes/sandbox_ghibli_clouds_3d.tscn") as PackedScene
	assert_not_null(scene_b, "sandbox_ghibli_clouds_3d.tscn debe existir")
	var instance_b := scene_b.instantiate()
	assert_not_null(instance_b, "sandbox_ghibli_clouds_3d debe instanciarse limpiamente")
	instance_b.free()
