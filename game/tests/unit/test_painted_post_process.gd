extends GutTestLite
## Suite de pruebas unitarias para GodotPaintedPostProcessAdapter y el shader de post-proceso.

func test_adapter_initializes_and_manages_color_rect_safely() -> void:
	var adapter := GodotPaintedPostProcessAdapter.new()
	assert_not_null(adapter, "El adaptador debe instanciarse")
	assert_true(adapter.is_effect_enabled(), "El efecto debe iniciar habilitado por defecto")

	var mat := adapter.get_shader_material()
	assert_not_null(mat, "El material de post-proceso debe existir")

	adapter.toggle_effect()
	assert_false(adapter.is_effect_enabled(), "toggle_effect debe alternar a false")

	adapter.set_paint_strength(1.5)
	assert_eq(mat.get_shader_parameter("u_paint_strength"), 1.5, "El parámetro de radio de pintura debe actualizarse")

	adapter.set_ink_strength(0.8)
	assert_eq(mat.get_shader_parameter("u_ink_strength"), 0.8, "La intensidad de tinta debe actualizarse")

	adapter.free()
