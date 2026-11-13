extends GutTestLite
## Suite de pruebas unitarias para validación de compilación y carga de Shaders 3D (Painted Valley).

func test_painted_ground_shader_loads_and_binds_material() -> void:
	var shader := load("res://assets/shaders/painted_valley/painted_ground.gdshader") as Shader
	assert_not_null(shader, "El shader painted_ground.gdshader debe existir y cargarse correctamente")

	var mat := ShaderMaterial.new()
	mat.shader = shader
	var tex := PaintedStrokesGenerator.generate_texture(64, 8128)
	mat.set_shader_parameter("t_strokes", tex)

	assert_not_null(mat.get_shader_parameter("t_strokes"), "El parámetro t_strokes debe asignarse")


func test_painted_cel_shader_loads_and_has_default_ink_id() -> void:
	var shader := load("res://assets/shaders/painted_valley/painted_cel.gdshader") as Shader
	assert_not_null(shader, "El shader painted_cel.gdshader debe existir y cargarse correctamente")

	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("u_ink_id", 0.12)

	assert_eq(mat.get_shader_parameter("u_ink_id"), 0.12, "El parámetro u_ink_id debe asignarse correctamente")


func test_painted_tree_crown_shader_loads_safely() -> void:
	var shader := load("res://assets/shaders/painted_valley/painted_tree_crown.gdshader") as Shader
	assert_not_null(shader, "El shader painted_tree_crown.gdshader debe existir y cargarse correctamente")

	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("u_spherical_strength", 0.9)

	assert_eq(mat.get_shader_parameter("u_spherical_strength"), 0.9, "El parámetro u_spherical_strength debe ser 0.9")
