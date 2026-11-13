extends GutTestLite
## Suite de pruebas unitarias para GodotPaintedGrassAdapter y shader de briznas.

func test_grass_adapter_initializes_multimesh_with_requested_count() -> void:
	var adapter := GodotPaintedGrassAdapter.new(0.5)
	assert_not_null(adapter, "El adaptador de hierba debe instanciarse")
	assert_true(adapter.get_instance_count() > 1000, "Debe tener mas de 1000 briznas en sus 3 anillos")

	var rings := adapter.get_ring_nodes()
	assert_eq(rings.size(), 3, "Debe tener 3 anillos concentricos MultiMesh (Near, Mid, Far)")
	for r in rings:
		assert_not_null(r.multimesh, "Cada anillo debe tener su MultiMesh")
		assert_not_null(r.material_override, "Cada anillo debe tener su material con shader")

	adapter.free()
