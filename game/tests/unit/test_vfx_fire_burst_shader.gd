extends GutTestLite
## Suite de verificación para la variante de shader VFX de ráfaga de fuego (Spec 154).

const FIRE_BURST_SHADER_PATH := "res://src/scenes/showroom/s_fire_burst.tres"
const FIRE_BURST_MATERIAL_PATH := "res://src/scenes/showroom/m_fire_burst.tres"
const SHOWROOM_SCENE_PATH := "res://src/scenes/showroom/animation_showroom_level.tscn"


func test_fire_burst_visual_shader_loads_with_expected_parameters() -> void:
	var shader := load(FIRE_BURST_SHADER_PATH) as VisualShader
	assert_not_null(shader, "s_fire_burst.tres debe cargarse como VisualShader")
	if shader == null:
		return

	var uniform_names: Array[String] = []
	for uniform_info in shader.get_shader_uniform_list():
		if uniform_info is Dictionary and uniform_info.has("name"):
			uniform_names.append(str(uniform_info["name"]))

	assert_true("AutoLoop" in uniform_names, "Debe exponer parámetro AutoLoop")
	assert_true("BurstDuration" in uniform_names, "Debe exponer parámetro BurstDuration")
	assert_true("BurstProgress" in uniform_names, "Debe exponer parámetro BurstProgress")
	assert_true("EdgeColor" in uniform_names, "Debe exponer parámetro EdgeColor")
	assert_true("EdgeIntensity" in uniform_names, "Debe exponer parámetro EdgeIntensity")
	assert_true("EdgeWidth" in uniform_names, "Debe exponer parámetro EdgeWidth")
	assert_true("Texture_base" in uniform_names, "Debe exponer Texture_base")
	assert_true("dissapear_texture" in uniform_names, "Debe exponer dissapear_texture")

	var fract_node := shader.get_node(VisualShader.TYPE_FRAGMENT, 34) as VisualShaderNodeFloatFunc
	assert_not_null(fract_node, "El nodo 34 debe ser VisualShaderNodeFloatFunc")
	if fract_node != null:
		assert_eq(fract_node.function, VisualShaderNodeFloatFunc.FUNC_FRACT, "El nodo 34 debe usar FUNC_FRACT")

	var switch_node := shader.get_node(VisualShader.TYPE_FRAGMENT, 37) as VisualShaderNodeSwitch
	assert_not_null(switch_node, "El nodo 37 debe ser VisualShaderNodeSwitch")
	if switch_node != null:
		assert_eq(switch_node.op_type, VisualShaderNodeSwitch.OP_TYPE_FLOAT, "El nodo 37 debe usar OP_TYPE_FLOAT")


func test_fire_burst_material_loads_with_shader_and_textures() -> void:
	var mat := load(FIRE_BURST_MATERIAL_PATH) as ShaderMaterial
	assert_not_null(mat, "m_fire_burst.tres debe cargarse como ShaderMaterial")
	if mat == null:
		return

	var expected_shader := load(FIRE_BURST_SHADER_PATH) as Shader
	assert_eq(mat.shader, expected_shader, "El material debe usar s_fire_burst.tres")
	assert_not_null(mat.get_shader_parameter("Texture_base"), "Debe tener Texture_base asignada")
	assert_not_null(mat.get_shader_parameter("dissapear_texture"), "Debe tener dissapear_texture asignada")
	assert_not_null(mat.get_shader_parameter("Color_Palette"), "Debe tener Color_Palette asignada")


func test_showroom_contains_fire_burst_example_node() -> void:
	var scene := load(SHOWROOM_SCENE_PATH) as PackedScene
	assert_not_null(scene, "La escena del showroom debe cargarse")
	if scene == null:
		return

	var root := scene.instantiate()
	assert_not_null(root, "La escena del showroom debe instanciarse")
	if root == null:
		return

	var burst_node := root.get_node_or_null("SmCylinderFireBurst") as MeshInstance3D
	assert_not_null(burst_node, "El showroom debe contener el nodo SmCylinderFireBurst")
	if burst_node != null:
		assert_not_null(burst_node.mesh, "SmCylinderFireBurst debe tener malla asignada")
		assert_not_null(burst_node.material_override, "SmCylinderFireBurst debe tener material_override asignado")

	root.free()
