extends GutTestLite

## Pruebas unitarias para parches de pasto seco (DryGrassPatchesCore, presets y sincronización en ForestLevel).

func test_pack_patches_empty_and_valid() -> void:
	var empty_packed: Dictionary = DryGrassPatchesCore.pack_patches([])
	assert_eq(int(empty_packed["count"]), 0, "Lista vacía debe retornar count = 0")
	var empty_zones: PackedVector4Array = empty_packed["patches"]
	var empty_soft: PackedFloat32Array = empty_packed["softness"]
	assert_eq(empty_zones.size(), DryGrassPatchesCore.MAX_PATCHES, "Array de zonas debe tener tamaño fijo MAX_PATCHES")
	assert_eq(empty_soft.size(), DryGrassPatchesCore.MAX_PATCHES, "Array de suavidad debe tener tamaño fijo MAX_PATCHES")

	var input_patches: Array[Dictionary] = [
		{
			"position_xz": Vector2(12.5, -7.0),
			"radius": 6.0,
			"intensity": 0.85,
			"softness": 0.4,
		}
	]
	var packed: Dictionary = DryGrassPatchesCore.pack_patches(input_patches)
	assert_eq(int(packed["count"]), 1, "Debe empaquetar 1 parche válido")
	var zones: PackedVector4Array = packed["patches"]
	var soft: PackedFloat32Array = packed["softness"]
	assert_almost_eq(zones[0].x, 12.5, 0.001, "Coordenada X empaquetada")
	assert_almost_eq(zones[0].y, -7.0, 0.001, "Coordenada Z empaquetada")
	assert_almost_eq(zones[0].z, 6.0, 0.001, "Radio empaquetado")
	assert_almost_eq(zones[0].w, 0.85, 0.001, "Intensidad empaquetada")
	assert_almost_eq(soft[0], 0.4, 0.001, "Suavidad empaquetada")


func test_pack_patches_truncates_over_max_and_filters_invalid_radius() -> void:
	var patches: Array[Dictionary] = []
	# 2 inválidos + 20 válidos -> debe filtrar los 2 inválidos y truncar a 16
	patches.append({"position_xz": Vector2.ZERO, "radius": 0.0, "intensity": 1.0, "softness": 0.5})
	patches.append({"position_xz": Vector2.ZERO, "radius": -3.0, "intensity": 1.0, "softness": 0.5})
	for i in range(20):
		patches.append({
			"position_xz": Vector2(float(i), float(i)),
			"radius": 4.0,
			"intensity": 1.0,
			"softness": 0.5,
		})

	var packed: Dictionary = DryGrassPatchesCore.pack_patches(patches)
	assert_eq(int(packed["count"]), DryGrassPatchesCore.MAX_PATCHES, "Debe truncar de forma segura a MAX_PATCHES (16)")
	var zones: PackedVector4Array = packed["patches"]
	assert_almost_eq(zones[0].x, 0.0, 0.001, "El primer parche válido debe ocupar el índice 0 tras filtrar inválidos")


func test_evaluate_patch_dryness_falloff_and_bounds() -> void:
	var center := Vector2(10.0, 10.0)
	var at_center: float = DryGrassPatchesCore.evaluate_patch_dryness(center, center, 5.0, 0.9, 0.5)
	assert_almost_eq(at_center, 0.9, 0.001, "En el centro debe devolver la intensidad exacta")

	var outside: float = DryGrassPatchesCore.evaluate_patch_dryness(Vector2(15.0, 10.0), center, 5.0, 0.9, 0.5)
	assert_almost_eq(outside, 0.0, 0.001, "En o fuera del radio debe devolver 0.0")

	var mid_edge: float = DryGrassPatchesCore.evaluate_patch_dryness(Vector2(13.75, 10.0), center, 5.0, 1.0, 0.5)
	assert_true(mid_edge > 0.0 and mid_edge < 1.0, "En la zona de transición debe caer suavemente entre 0 y 1")

	var zero_rad: float = DryGrassPatchesCore.evaluate_patch_dryness(center, center, 0.0, 1.0, 0.5)
	assert_almost_eq(zero_rad, 0.0, 0.001, "Radio <= 0 no debe producir división por cero")


func test_quantize_dryness_continuous_vs_stepped() -> void:
	assert_almost_eq(DryGrassPatchesCore.quantize_dryness(0.37, 0.0), 0.37, 0.001, "steps < 2 mantiene transición continua")
	assert_almost_eq(DryGrassPatchesCore.quantize_dryness(0.37, 4.0), 0.25, 0.001, "0.37 cuantizado a 4 pasos debe redondear a 0.25")
	assert_almost_eq(DryGrassPatchesCore.quantize_dryness(0.88, 4.0), 1.0, 0.001, "0.88 cuantizado a 4 pasos debe redondear a 1.0")


func test_colorimetry_presets_include_dry_colors() -> void:
	var core := ForestColorimetryCore.new()
	for i in range(core.get_preset_count()):
		var p: Dictionary = core.get_preset_by_index(i)
		assert_true(p.has("dry_ground_color"), "Preset %d debe incluir 'dry_ground_color'" % i)
		assert_true(p.has("dry_grass_color"), "Preset %d debe incluir 'dry_grass_color'" % i)
		assert_true(p["dry_ground_color"] is Color, "dry_ground_color debe ser Color")
		assert_true(p["dry_grass_color"] is Color, "dry_grass_color debe ser Color")


func test_forest_level_and_marker_sync_headless() -> void:
	var forest_scene: PackedScene = load("res://levels/forest/forest_level.tscn") as PackedScene
	assert_not_null(forest_scene, "Debe poder cargar forest_level.tscn")
	var level := forest_scene.instantiate() as ForestLevel
	assert_not_null(level, "Debe instanciar ForestLevel")

	var marker := GodotDryGrassPatchMarker.new()
	marker.position = Vector3(8.0, 0.0, -4.0)
	marker.radius = 6.5
	marker.intensity = 0.75
	marker.edge_softness = 0.35
	level.add_child(marker)

	# Inicializar materiales y sincronizar sin depender de SceneTree completo
	level._setup_materials()
	level._ground = level.get_node_or_null("World/Ground") as MeshInstance3D
	level.dry_ground_color = Color(0.61, 0.51, 0.21, 1.0)
	level.dry_grass_color = Color(0.71, 0.59, 0.23, 1.0)
	level.dry_quantize_steps = 4.0
	level.sync_dry_grass_patches()

	var grass_mat := load("res://assets/materials/forest/grass.tres") as ShaderMaterial
	assert_not_null(grass_mat, "Material de pasto debe cargarse")
	var count: int = int(grass_mat.get_shader_parameter("u_dry_patches_count"))
	assert_true(count >= 1, "El shader de pasto debe recibir al menos el marcador añadido")
	var sent_patches: PackedVector4Array = grass_mat.get_shader_parameter("u_dry_patches")
	var last_idx: int = count - 1
	assert_almost_eq(sent_patches[last_idx].x, 8.0, 0.001, "Posición X sincronizada en shader de pasto")
	assert_almost_eq(sent_patches[last_idx].y, -4.0, 0.001, "Posición Z sincronizada en shader de pasto")
	assert_almost_eq(sent_patches[last_idx].z, 6.5, 0.001, "Radio sincronizado en shader de pasto")
	assert_almost_eq(float(grass_mat.get_shader_parameter("u_dry_quantize_steps")), 4.0, 0.001, "Cuantización sincronizada en shader de pasto")

	if level._ground != null:
		var ground_mat := level._ground.get_active_material(0) as ShaderMaterial
		if ground_mat != null:
			assert_eq(int(ground_mat.get_shader_parameter("u_dry_patches_count")), count, "El shader de suelo debe recibir la misma cantidad de marcadores")
			assert_almost_eq(float(ground_mat.get_shader_parameter("u_dry_quantize_steps")), 4.0, 0.001, "Cuantización sincronizada en shader de suelo")

	level.free()
