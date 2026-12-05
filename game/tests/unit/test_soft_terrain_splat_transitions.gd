extends GutTestLite

## Pruebas unitarias para transiciones suaves y orgánicas entre capas de terreno (Spec 168).


func test_splat_manager_uses_soft_transition_defaults_and_propagates_to_material() -> void:
	var splat_mgr := TerrainSplatManager.new()
	splat_mgr.ensure_master_material()
	splat_mgr.apply_to_material()

	assert_almost_eq(splat_mgr.edge_softness, 0.42, 0.0001)
	assert_almost_eq(splat_mgr.edge_noise_scale, 0.16, 0.0001)
	assert_almost_eq(splat_mgr.edge_noise_strength, 0.28, 0.0001)
	assert_almost_eq(splat_mgr.edge_detail_weight, 0.35, 0.0001)

	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"edge_softness")), 0.42, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"edge_detail_weight")), 0.35, 0.0001)

	splat_mgr.edge_softness = 0.50
	splat_mgr.edge_detail_weight = 0.55
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"edge_softness")), 0.50, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"edge_detail_weight")), 0.55, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"edge_filter_scale")), 1.4, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"edge_filter_spread")), 0.12, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"edge_texture_influence")), 0.35, 0.0001)

	splat_mgr.free()


func test_cyclops_terrain_shader_implements_multiscale_organic_edge_noise() -> void:
	var shader_res: Resource = ResourceLoader.load("res://src/shaders/terrain/cyclops_terrain_splat.gdshader")
	assert_true(shader_res is Shader)
	var code: String = (shader_res as Shader).code
	assert_true(code.contains("uniform float edge_detail_weight"), "Debe exponer edge_detail_weight")
	assert_true(code.contains("_tri_organic_noise"), "Debe usar ruido orgánico multi-escala")
	assert_true(code.contains("_tri_bleed_field"), "Debe generar campo de filtración orgánico")
	assert_true(code.contains("_filter_splat_blend"), "Debe filtrar capas entre sí por umbral orgánico")
	assert_true(code.contains("clamp(edge_softness, 0.01, 0.50)"), "Debe permitir edge_softness hasta 0.50")
