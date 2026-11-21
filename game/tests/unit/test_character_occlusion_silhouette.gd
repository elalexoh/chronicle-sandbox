class_name TestCharacterOcclusionSilhouette
extends GutTestLite
## Pruebas unitarias para el shader y pase de oclusión / silueta X-Ray del personaje (Spec 56).
## Valida configuración, inicialización del shader, encadenamiento next_pass en mallas del cuerpo
## y arma, cambio de modelos y propagación reactiva desde GodotPlayerController.

var _visual_pivot: Node3D
var _parent_body: Node3D
var _config: CharacterVisualConfig


func before_each() -> void:
	_visual_pivot = Node3D.new()
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()


func after_each() -> void:
	if _visual_pivot != null:
		_visual_pivot.free()
		_visual_pivot = null
	if _parent_body != null:
		_parent_body.free()
		_parent_body = null


func test_config_defaults() -> void:
	assert_false(_config.silhouette_enabled, "silhouette_enabled debe ser false por defecto (desactivado)")
	assert_eq(
		_config.silhouette_color,
		Color(1.0, 1.0, 1.0, 1.0),
		"silhouette_color debe ser blanco puro por defecto"
	)
	assert_almost_eq(
		_config.silhouette_occlusion_bias,
		0.85,
		0.0001,
		"silhouette_occlusion_bias debe ser 0.85m por defecto para evitar auto-oclusión interna en perfil e inclinaciones"
	)
	assert_almost_eq(
		_config.silhouette_min_height,
		0.35,
		0.0001,
		"silhouette_min_height debe ser 0.35m por defecto para filtrar el pasto bajo"
	)
	assert_eq(
		_config.silhouette_shader_path,
		"res://assets/shaders/occlusion_silhouette.gdshader",
		"silhouette_shader_path debe apuntar a la ruta canónica del shader"
	)


func test_adapter_initializes_silhouette_material() -> void:
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	var mat := adapter.get_silhouette_material()
	assert_not_null(mat, "GodotCharacterVisualAdapter debe inicializar el material de silueta")
	assert_not_null(mat.shader, "El material de silueta debe poseer un shader válido")

	var col_param: Variant = mat.get_shader_parameter("silhouette_color")
	var bias_param: Variant = mat.get_shader_parameter("occlusion_bias")
	var min_h_param: Variant = mat.get_shader_parameter("min_silhouette_height")
	var enabled_param: Variant = mat.get_shader_parameter("silhouette_enabled")

	assert_eq(col_param, Color(1.0, 1.0, 1.0, 1.0), "El color inicial del shader debe coincidir con la configuración")
	assert_almost_eq(float(bias_param), 0.85, 0.0001, "El bias inicial del shader debe ser 0.85m por defecto")
	assert_almost_eq(float(min_h_param), 0.35, 0.0001, "La altura mínima del shader debe ser 0.35m por defecto")
	assert_false(bool(enabled_param), "El parámetro silhouette_enabled en el shader debe ser false por defecto")


func test_adapter_setters_and_getters() -> void:
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	var mat := adapter.get_silhouette_material()

	adapter.set_silhouette_enabled(false)
	assert_false(adapter.is_silhouette_enabled(), "is_silhouette_enabled debe retornar false tras desactivar")
	assert_false(bool(mat.get_shader_parameter("silhouette_enabled")), "El shader parameter debe reflejar false")

	adapter.set_silhouette_enabled(true)
	assert_true(adapter.is_silhouette_enabled(), "is_silhouette_enabled debe retornar true tras reactivar")
	assert_true(bool(mat.get_shader_parameter("silhouette_enabled")), "El shader parameter debe reflejar true")

	var test_color := Color(1.0, 0.5, 0.2, 0.8)
	adapter.set_silhouette_color(test_color)
	assert_eq(adapter.get_silhouette_color(), test_color, "get_silhouette_color debe retornar el nuevo color")
	assert_eq(mat.get_shader_parameter("silhouette_color"), test_color, "El shader parameter debe actualizarse al nuevo color")

	adapter.set_silhouette_occlusion_bias(1.15)
	assert_almost_eq(adapter.get_silhouette_occlusion_bias(), 1.15, 0.0001, "get_silhouette_occlusion_bias debe retornar 1.15")
	assert_almost_eq(float(mat.get_shader_parameter("occlusion_bias")), 1.15, 0.0001, "Shader parameter occlusion_bias debe ser 1.15")

	adapter.set_silhouette_min_height(0.48)
	assert_almost_eq(adapter.get_silhouette_min_height(), 0.48, 0.0001, "get_silhouette_min_height debe retornar 0.48")
	assert_almost_eq(float(mat.get_shader_parameter("min_silhouette_height")), 0.48, 0.0001, "Shader parameter min_silhouette_height debe ser 0.48")


func test_character_meshes_have_silhouette_next_pass() -> void:
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	var sil_mat := adapter.get_silhouette_material()
	assert_not_null(sil_mat, "El material de silueta debe existir")

	var char_root := adapter.get_character_root()
	assert_not_null(char_root, "El character_root debe existir")

	var mesh_count := 0
	var verified_surfaces := 0
	var nodes_to_visit: Array[Node] = [char_root]

	while not nodes_to_visit.is_empty():
		var current: Node = nodes_to_visit.pop_back()
		if current is MeshInstance3D:
			mesh_count += 1
			var mi := current as MeshInstance3D
			if mi.mesh != null:
				for s in range(mi.mesh.get_surface_count()):
					var surf_mat := mi.get_surface_override_material(s)
					if surf_mat != null:
						verified_surfaces += 1
						assert_eq(
							surf_mat.next_pass,
							sil_mat,
							"Cada surface override del personaje debe tener next_pass apuntando a sil_mat"
						)
		for child in current.get_children():
			nodes_to_visit.append(child)

	assert_true(mesh_count > 0, "El modelo debe contener mallas")
	assert_true(verified_surfaces > 0, "Al menos una superficie debe haber sido verificada con next_pass")


func test_weapon_meshes_have_silhouette_next_pass() -> void:
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	var sil_mat := adapter.get_silhouette_material()
	assert_not_null(sil_mat, "El material de silueta debe existir")

	var sword_pivot := adapter.get_sword_pivot()
	assert_not_null(sword_pivot, "El sword_pivot debe existir")

	var weapon_mesh_count := 0
	var nodes_to_visit: Array[Node] = [sword_pivot]

	while not nodes_to_visit.is_empty():
		var current: Node = nodes_to_visit.pop_back()
		if current is MeshInstance3D:
			weapon_mesh_count += 1
			var mi := current as MeshInstance3D
			if mi.material_override != null:
				assert_eq(
					mi.material_override.next_pass,
					sil_mat,
					"El material_override del arma debe poseer next_pass = sil_mat"
				)
			elif mi.mesh != null:
				for s in range(mi.mesh.get_surface_count()):
					var mat := mi.get_active_material(s)
					if mat != null:
						assert_eq(
							mat.next_pass,
							sil_mat,
							"El material activo de superficie del arma debe poseer next_pass = sil_mat"
						)
		for child in current.get_children():
			nodes_to_visit.append(child)

	assert_true(weapon_mesh_count > 0, "El arma equipada debe contener mallas MeshInstance3D")


func test_switch_model_preserves_silhouette_next_pass() -> void:
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	var sil_mat := adapter.get_silhouette_material()

	adapter.switch_model(_config.kaykit_model_resource_path)
	var char_root := adapter.get_character_root()
	assert_not_null(char_root, "El nuevo character_root debe existir tras switch_model")

	var verified_surfaces := 0
	var nodes_to_visit: Array[Node] = [char_root]

	while not nodes_to_visit.is_empty():
		var current: Node = nodes_to_visit.pop_back()
		if current is MeshInstance3D:
			var mi := current as MeshInstance3D
			if mi.mesh != null:
				for s in range(mi.mesh.get_surface_count()):
					var surf_mat := mi.get_surface_override_material(s)
					if surf_mat != null:
						verified_surfaces += 1
						assert_eq(
							surf_mat.next_pass,
							sil_mat,
							"Tras switch_model, las mallas del nuevo modelo deben conservar next_pass = sil_mat"
						)
		for child in current.get_children():
			nodes_to_visit.append(child)

	assert_true(verified_surfaces > 0, "Se deben haber verificado superficies con next_pass en el nuevo modelo")


func test_player_controller_exports_propagate() -> void:
	var controller := GodotPlayerController.new()
	controller.setup(null, 1.4, 0.35)

	assert_false(controller.is_silhouette_enabled(), "El controller debe tener silueta deshabilitada por defecto")
	assert_eq(
		controller.get_silhouette_color(),
		Color(1.0, 1.0, 1.0, 1.0),
		"El controller debe tener el color por defecto blanco"
	)
	assert_almost_eq(
		controller.get_silhouette_occlusion_bias(),
		0.85,
		0.0001,
		"El controller debe tener occlusion_bias = 0.85 por defecto"
	)
	assert_almost_eq(
		controller.get_silhouette_min_height(),
		0.35,
		0.0001,
		"El controller debe tener silhouette_min_height = 0.35 por defecto"
	)

	controller.set_silhouette_enabled(true)
	assert_true(controller.is_silhouette_enabled(), "Controller debe reflejar silhouette_enabled = true")
	controller.set_silhouette_enabled(false)
	assert_false(controller.is_silhouette_enabled(), "Controller debe reflejar silhouette_enabled = false")

	var green := Color(0.2, 0.9, 0.3, 0.7)
	controller.set_silhouette_color(green)
	assert_eq(controller.get_silhouette_color(), green, "Controller debe reflejar nuevo color asignado")

	controller.set_silhouette_occlusion_bias(0.95)
	assert_almost_eq(controller.get_silhouette_occlusion_bias(), 0.95, 0.0001, "Controller debe reflejar nuevo bias")

	controller.set_silhouette_min_height(0.42)
	assert_almost_eq(controller.get_silhouette_min_height(), 0.42, 0.0001, "Controller debe reflejar nueva altura mínima")

	controller.free()
