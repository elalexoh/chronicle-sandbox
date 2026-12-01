extends GutTestLite

## Pruebas unitarias para TerrainBrushConfig, TerrainBrushCore y GodotTerrainSplatSurface.


func test_world_to_pixel_and_falloff() -> void:
	var bounds := Rect2(-50.0, -50.0, 100.0, 100.0)
	var tex_size := Vector2i(100, 100)

	var center_px: Vector2 = TerrainBrushCore.world_to_pixel(Vector2.ZERO, bounds, tex_size)
	assert_almost_eq(center_px.x, 50.0, 0.01, "Centro mundo debe mapear a (50, 50)")
	assert_almost_eq(center_px.y, 50.0, 0.01, "Centro mundo debe mapear a (50, 50)")

	var corner_px: Vector2 = TerrainBrushCore.world_to_pixel(Vector2(-50.0, -50.0), bounds, tex_size)
	assert_almost_eq(corner_px.x, 0.0, 0.01, "Esquina mínima debe mapear a (0, 0)")
	assert_almost_eq(corner_px.y, 0.0, 0.01, "Esquina mínima debe mapear a (0, 0)")

	assert_almost_eq(TerrainBrushCore.compute_falloff(0.0, 0.5), 1.0, 0.001, "Centro tiene falloff 1.0")
	assert_almost_eq(TerrainBrushCore.compute_falloff(0.4, 0.5), 1.0, 0.001, "Dentro de hardness es 1.0")
	assert_almost_eq(TerrainBrushCore.compute_falloff(1.0, 0.5), 0.0, 0.001, "En borde exterior es 0.0")


func test_paint_five_brushes_and_restore_grass() -> void:
	var bounds := Rect2(-20.0, -20.0, 40.0, 40.0)
	var img: Image = TerrainBrushCore.create_blank_splatmap(64)

	# 1. Camino de tierra (R)
	var changed_dirt: bool = TerrainBrushCore.paint_dab_on_image(
		img, Vector2(0.0, 0.0), bounds, TerrainBrushConfig.BrushType.DIRT_ROAD, 3.0, 1.0, 0.8
	)
	assert_true(changed_dirt, "Pintar camino de tierra debe modificar la imagen")
	var px_center: Color = img.get_pixel(32, 32)
	assert_true(px_center.r > 0.9, "Canal R debe estar activo en camino de tierra")
	assert_almost_eq(px_center.g, 0.0, 0.02, "Canal G debe permanecer en 0")

	# 2. Empedrado (G) sobre otra zona
	var changed_stone: bool = TerrainBrushCore.paint_dab_on_image(
		img, Vector2(10.0, 0.0), bounds, TerrainBrushConfig.BrushType.STONE_PATH, 3.0, 1.0, 0.8
	)
	assert_true(changed_stone, "Pintar empedrado debe modificar la imagen")
	var px_stone: Color = img.get_pixel(48, 32)
	assert_true(px_stone.g > 0.9, "Canal G debe estar activo en empedrado")

	# 3. Pasto seco (B) y Arena (A)
	TerrainBrushCore.paint_dab_on_image(img, Vector2(-10.0, 0.0), bounds, TerrainBrushConfig.BrushType.DRY_GRASS, 3.0, 1.0, 0.8)
	assert_true(img.get_pixel(16, 32).b > 0.9, "Canal B debe estar activo en pasto seco")

	TerrainBrushCore.paint_dab_on_image(img, Vector2(0.0, 10.0), bounds, TerrainBrushConfig.BrushType.SAND_SHORE, 3.0, 1.0, 0.8)
	assert_true(img.get_pixel(32, 48).a > 0.9, "Canal A debe estar activo en arena")

	# 4. Brocha Pasto Verde restaura canales a 0
	var restored: bool = TerrainBrushCore.paint_dab_on_image(
		img, Vector2(0.0, 0.0), bounds, TerrainBrushConfig.BrushType.GRASS, 3.0, 1.0, 0.8
	)
	assert_true(restored, "Brocha Pasto Verde debe limpiar el camino pintado")
	var px_restored: Color = img.get_pixel(32, 32)
	assert_almost_eq(px_restored.r, 0.0, 0.02, "Canal R restaurado a 0")
	assert_almost_eq(px_restored.g, 0.0, 0.02, "Canal G restaurado a 0")
	assert_almost_eq(px_restored.b, 0.0, 0.02, "Canal B restaurado a 0")
	assert_almost_eq(px_restored.a, 0.0, 0.02, "Canal A restaurado a 0")


func test_stroke_segment_and_out_of_bounds_safety() -> void:
	var bounds := Rect2(-20.0, -20.0, 40.0, 40.0)
	var img: Image = TerrainBrushCore.create_blank_splatmap(64)

	var oob: bool = TerrainBrushCore.paint_dab_on_image(
		img, Vector2(100.0, 100.0), bounds, TerrainBrushConfig.BrushType.DIRT_ROAD, 2.0, 1.0, 0.5
	)
	assert_false(oob, "Pintar fuera de bounds no debe modificar píxeles")

	var stroke_ok: bool = TerrainBrushCore.paint_stroke_segment(
		img, Vector2(-10.0, 0.0), Vector2(10.0, 0.0), bounds, TerrainBrushConfig.BrushType.DIRT_ROAD, 2.0, 1.0, 0.8
	)
	assert_true(stroke_ok, "Trazo continuo debe modificar píxeles")
	assert_true(img.get_pixel(16, 32).r > 0.9, "Inicio del trazo pintado")
	assert_true(img.get_pixel(32, 32).r > 0.9, "Punto medio del trazo pintado")
	assert_true(img.get_pixel(48, 32).r > 0.9, "Fin del trazo pintado")


func test_terrain_splat_surface_adapter_headless() -> void:
	var surface := GodotTerrainSplatSurface.new()
	surface.splatmap_resolution = 64
	surface.world_bounds = Rect2(-30.0, -30.0, 60.0, 60.0)

	var img: Image = surface.ensure_editable_image()
	assert_not_null(img, "ensure_editable_image debe retornar Image válido")
	assert_eq(img.get_width(), 64, "Resolución debe coincidir con splatmap_resolution")

	TerrainBrushCore.paint_dab_on_image(img, Vector2.ZERO, surface.world_bounds, TerrainBrushConfig.BrushType.STONE_PATH, 4.0, 1.0, 0.8)
	surface.apply_working_image(img)
	assert_not_null(surface.splatmap_texture, "apply_working_image debe poblar splatmap_texture")

	var blank: Image = surface.reset_splatmap_to_blank()
	assert_almost_eq(blank.get_pixel(32, 32).g, 0.0, 0.01, "reset_splatmap_to_blank debe limpiar canales")
	surface.free()

	var dock := TerrainSplatBrushDock.new()
	assert_not_null(dock, "TerrainSplatBrushDock debe instanciarse sin errores")
	dock.free()


func test_chunk_coord_mapping_and_multi_chunk_stroke() -> void:
	var c0: Vector2i = TerrainBrushCore.world_to_chunk_coord(Vector2(1.0, 1.0), 32.0)
	assert_eq(c0, Vector2i(0, 0), "Punto (1,1) pertenece al chunk (0,0)")

	var c_neg: Vector2i = TerrainBrushCore.world_to_chunk_coord(Vector2(-1.0, -1.0), 32.0)
	assert_eq(c_neg, Vector2i(-1, -1), "Punto (-1,-1) pertenece al chunk (-1,-1)")

	var overlap: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(Vector2(0.0, 0.0), 3.0, 32.0)
	assert_eq(overlap.size(), 4, "Borde en origen (0,0) con radio 3m solapa 4 chunks")

	var mgr := TerrainSplatManager.new()
	mgr.chunk_size_m = 32.0
	mgr.chunk_resolution = 64
	mgr.grid_origin_chunk = Vector2i(-1, -1)
	mgr.grid_size = Vector2i(2, 2)
	mgr.ensure_master_material()

	var mod_chunks: Array[Vector2i] = mgr.paint_stroke_segment(
		Vector2(-1.0, 0.0), Vector2(1.0, 0.0), TerrainBrushConfig.BrushType.SAND_SHORE, 2.5, 1.0, 0.8
	)
	assert_true(mod_chunks.size() >= 2, "Trazo cruzando x=0 debe modificar múltiples chunks")
	assert_true(mgr.get_chunk_image(Vector2i(0, 0)).get_pixel(1, 0).a > 0.5, "Chunk (0,0) pintado en canal A")
	assert_true(mgr.get_chunk_image(Vector2i(-1, 0)).get_pixel(62, 0).a > 0.5, "Chunk (-1,0) pintado en canal A")
	mgr.free()
