extends GutTestLite

## Pruebas unitarias headless para FoliageBrushCore, TerrainFoliageManager y UI de modos.


func test_slope_validation_and_normal_alignment() -> void:
	assert_true(FoliageBrushCore.is_slope_valid(Vector3.UP, 0.55), "Superficie plana es válida")
	var ramp_norm := Vector3(0.0, 0.866, 0.5).normalized() # ~30 grados
	assert_true(FoliageBrushCore.is_slope_valid(ramp_norm, 0.55), "Rampa de 30° es válida")
	assert_false(FoliageBrushCore.is_slope_valid(Vector3.RIGHT, 0.55), "Pared vertical debe rechazarse")
	assert_false(FoliageBrushCore.is_slope_valid(Vector3.DOWN, 0.55), "Techo invertido debe rechazarse")

	var xform: Transform3D = FoliageBrushCore.compute_instance_transform(
		Vector3(1.0, 2.0, 3.0), ramp_norm, 1.0, 0.0, 1.0
	)
	assert_almost_eq(xform.origin.y, 2.0, 0.001, "Origen Y debe preservarse")
	assert_true(xform.basis.y.normalized().dot(ramp_norm) > 0.99, "Eje Y debe alinearse a la normal de la rampa")


func test_candidate_generation_spacing_and_erase() -> void:
	var candidates: Array[Vector2] = FoliageBrushCore.generate_candidate_offsets(Vector2.ZERO, 2.0, 0.5, 42)
	assert_true(candidates.size() > 4, "Debe generar candidatos dentro del radio")
	for c: Vector2 in candidates:
		assert_true(c.length() <= 2.001, "Todos los candidatos deben estar dentro del radio")

	var existing := PackedVector3Array([Vector3(0.0, 0.0, 0.0)])
	var filtered: Array[Vector2] = FoliageBrushCore.filter_non_overlapping_points(candidates, existing, 0.5)
	for pt: Vector2 in filtered:
		assert_true(pt.length() >= 0.499, "No debe aceptar puntos más cerca que min_spacing del existente")

	var xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(0.5, 0.0, 0.0)),
		Transform3D(Basis.IDENTITY, Vector3(5.0, 0.0, 0.0)),
	]
	var to_erase: PackedInt32Array = FoliageBrushCore.filter_erase_indices(xforms, Vector3.ZERO, 1.5)
	assert_eq(to_erase.size(), 1, "Solo debe marcar para borrar la instancia dentro del radio")
	assert_eq(to_erase[0], 0, "Índice 0 está dentro del radio")


func test_foliage_manager_paint_erase_and_reproject_with_fake_sampler() -> void:
	var mgr := TerrainFoliageManager.new()
	mgr.chunk_size_m = 16.0

	var state := { "floor_y": 1.0 }
	var fake_sampler := func(pt_xz: Vector2, _ref_y: float) -> Dictionary:
		if absf(pt_xz.x) > 10.0:
			return { "hit": false }
		return {
			"hit": true,
			"position": Vector3(pt_xz.x, float(state["floor_y"]), pt_xz.y),
			"normal": Vector3(0.0, 0.96, 0.28).normalized(),
		}

	var mod_keys: Array[String] = mgr.paint_foliage_dab(
		Vector3(0.0, 1.0, 0.0), "green_grass", 2.0, 0.6, 0.8, 0.55, fake_sampler
	)
	assert_true(mod_keys.size() >= 1, "Pintar follaje debe crear al menos un chunk")
	var key0: String = mod_keys[0]
	var total_before: int = 0
	for k: String in mod_keys:
		total_before += mgr.get_chunk_transforms_by_key(k).size()
	assert_true(total_before > 0, "Chunks deben contener instancias")

	# Simular que el bloque Cyclops subió de Y=1.0 a Y=4.5 y re-proyectar
	state["floor_y"] = 4.5
	var reprojected: int = mgr.reproject_with_sampler(fake_sampler)
	assert_eq(reprojected, total_before, "Debe re-proyectar todas las instancias")
	var xforms_after: Array[Transform3D] = mgr.get_chunk_transforms_by_key(key0)
	assert_almost_eq(xforms_after[0].origin.y, 4.5, 0.001, "La altura Y debe actualizarse tras re-proyección")

	# Borrar instancias en el centro
	var erased_keys: Array[String] = mgr.erase_foliage_dab(Vector3(0.0, 4.5, 0.0), 3.0)
	assert_true(erased_keys.size() >= 1, "Borrado debe reportar chunks modificados")
	assert_eq(mgr.get_chunk_transforms_by_key(key0).size(), 0, "Instancias dentro del radio deben eliminarse")

	for child: Node in mgr.get_children():
		child.free()
	mgr.free()
