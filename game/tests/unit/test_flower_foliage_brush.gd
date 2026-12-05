extends GutTestLite

## Pruebas unitarias para el pincel de flores (MultiMeshFlowers) en TerrainFoliageManager (Spec 167).


func test_flowers_preset_registered_with_expected_defaults() -> void:
	var ids: Array[String] = TerrainBrushConfig.get_foliage_preset_ids()
	assert_true(ids.has("flowers"), "Debe incluir el preset flowers")
	var preset: Dictionary = TerrainBrushConfig.get_foliage_preset("flowers")
	assert_eq(str(preset["label"]), "Flores Forest")
	assert_almost_eq(float(preset["spacing"]), 0.85, 0.0001)
	assert_false(bool(preset.get("erase_on_road", true)), "Las flores no deben borrarse al pintar caminos")
	assert_eq(str(preset["mesh_resource_path"]), "res://assets/models/forest/forest_flower_multimesh.res")
	assert_eq(str(preset["material_path"]), "res://assets/materials/forest/flower.tres")


func test_foliage_manager_resolves_flower_mesh_and_material() -> void:
	var fol_mgr := TerrainFoliageManager.new()
	var sampler := func(pt_xz: Vector2, _ref_y: float) -> Dictionary:
		return {"hit": true, "position": Vector3(pt_xz.x, 0.0, pt_xz.y), "normal": Vector3.UP}

	var keys: Array[String] = fol_mgr.paint_foliage_dab(Vector3.ZERO, "flowers", 1.5, 0.85, 0.35, 0.55, sampler)
	assert_true(keys.size() > 0, "Debe pintar al menos un chunk de flores")

	var first_key: String = keys[0]
	var mm_node: MultiMeshInstance3D = fol_mgr.get_node_or_null(first_key.replace("|", "_")) as MultiMeshInstance3D
	if mm_node == null:
		for c in fol_mgr.get_children():
			if c is MultiMeshInstance3D:
				mm_node = c as MultiMeshInstance3D
				break
	assert_not_null(mm_node, "Debe crear MultiMeshInstance3D para las flores")
	var expected_mm: MultiMesh = ResourceLoader.load("res://assets/models/forest/forest_flower_multimesh.res") as MultiMesh
	var expected_mat: Material = ResourceLoader.load("res://assets/materials/forest/flower.tres") as Material
	assert_eq(mm_node.multimesh.mesh, expected_mm.mesh, "La malla del chunk debe coincidir con forest_flower_multimesh.res")
	assert_eq(mm_node.material_override, expected_mat, "El material del chunk debe ser flower.tres")
	var flower_xforms: Array[Transform3D] = fol_mgr.get_chunk_transforms_by_key(first_key)
	assert_almost_eq(flower_xforms[0].origin.y, 0.38, 0.001, "Las flores deben quedar elevadas 0.38m para sobresalir del pasto")

	fol_mgr.free()


func test_flowers_survive_road_erase_but_erase_with_manual_eraser() -> void:
	var fol_mgr := TerrainFoliageManager.new()
	var sampler := func(pt_xz: Vector2, _ref_y: float) -> Dictionary:
		return {"hit": true, "position": Vector3(pt_xz.x, 0.0, pt_xz.y), "normal": Vector3.UP}

	fol_mgr.paint_foliage_dab(Vector3.ZERO, "green_grass", 1.5, 0.45, 0.35, 0.55, sampler)
	fol_mgr.paint_foliage_dab(Vector3.ZERO, "flowers", 1.5, 0.85, 0.35, 0.55, sampler)

	var grass_key: String = fol_mgr.make_chunk_key(Vector2i.ZERO, "green_grass")
	var flower_key: String = fol_mgr.make_chunk_key(Vector2i.ZERO, "flowers")
	assert_true(fol_mgr.get_chunk_transforms_by_key(grass_key).size() > 0)
	var initial_flowers: int = fol_mgr.get_chunk_transforms_by_key(flower_key).size()
	assert_true(initial_flowers > 0)

	# Borrado automático de camino: borra pasto pero conserva flores
	fol_mgr.erase_foliage_dab(Vector3.ZERO, 2.5, "", true)
	assert_eq(fol_mgr.get_chunk_transforms_by_key(grass_key).size(), 0, "El pasto debe borrarse al pintar camino")
	assert_eq(fol_mgr.get_chunk_transforms_by_key(flower_key).size(), initial_flowers, "Las flores deben conservarse al pintar camino")

	# Borrador manual: sí borra las flores
	fol_mgr.erase_foliage_dab(Vector3.ZERO, 2.5, "", false)
	assert_eq(fol_mgr.get_chunk_transforms_by_key(flower_key).size(), 0, "El borrador manual debe borrar las flores")

	fol_mgr.free()
