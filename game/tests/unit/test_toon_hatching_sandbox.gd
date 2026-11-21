extends GutTestLite
## Suite de pruebas unitarias para la Sala de Pruebas Toon Hatching Shader (Spec 84).

const SANDBOX_SCENE_PATH: String = "res://src/scenes/sandbox_toon_hatching.tscn"


func test_core_rotates_cube_with_left_stick_and_light_with_right_stick() -> void:
	var core := ToonHatchingSandboxCore.new(Vector3.ZERO, 0.0, 0.0, 3.0)
	core.set_speeds(2.0, 2.0)

	# 1. Entrada dentro de deadzone no modifica rotaciones
	core.step_rotation(Vector2(0.05, -0.05), Vector2(0.08, 0.02), 0.5)
	assert_almost_eq(core.get_cube_rotation().x, 0.0, 0.0001, "Deadzone izquierda no debe rotar pitch del cubo")
	assert_almost_eq(core.get_cube_rotation().y, 0.0, 0.0001, "Deadzone izquierda no debe rotar yaw del cubo")
	assert_almost_eq(core.get_light_yaw_rad(), 0.0, 0.0001, "Deadzone derecha no debe rotar yaw de la luz")

	# 2. Stick Izquierdo rota únicamente el cubo
	core.step_rotation(Vector2(1.0, -0.5), Vector2.ZERO, 0.5)
	assert_almost_eq(core.get_cube_rotation().y, 1.0, 0.001, "Stick Izq X debe rotar el yaw del cubo")
	assert_almost_eq(core.get_cube_rotation().x, -0.5, 0.001, "Stick Izq Y debe rotar el pitch del cubo")
	assert_almost_eq(core.get_light_yaw_rad(), 0.0, 0.001, "Stick Izq no debe alterar el yaw de la luz")
	assert_almost_eq(core.get_light_pitch_rad(), 0.0, 0.001, "Stick Izq no debe alterar el pitch de la luz")

	# 3. Stick Derecho rota únicamente la fuente de iluminación
	var prev_cube_rot := core.get_cube_rotation()
	var prev_light_pos := core.get_light_position()
	core.step_rotation(Vector2.ZERO, Vector2(0.8, 0.6), 0.5)
	assert_almost_eq(core.get_cube_rotation().x, prev_cube_rot.x, 0.0001, "Stick Der no debe rotar el cubo")
	assert_almost_eq(core.get_cube_rotation().y, prev_cube_rot.y, 0.0001, "Stick Der no debe rotar el cubo")
	assert_true(core.get_light_position().distance_to(prev_light_pos) > 0.1, "Stick Der debe orbitar la posición de la luz")

	# 4. Reset restablece los ángulos por defecto
	core.reset()
	assert_almost_eq(
		core.get_cube_rotation().y,
		ToonHatchingSandboxCore.DEFAULT_CUBE_ROTATION.y,
		0.001,
		"Reset debe restaurar la rotación inicial del cubo"
	)


func test_sandbox_scene_contains_only_cube_and_light_with_toon_hatching_shader() -> void:
	var packed := load(SANDBOX_SCENE_PATH) as PackedScene
	assert_not_null(packed, "La escena sandbox_toon_hatching.tscn debe existir y cargar")

	var sandbox := packed.instantiate() as ToonHatchingSandbox
	assert_not_null(sandbox, "Debe instanciarse como ToonHatchingSandbox")
	sandbox._ready()

	var cube := sandbox.get_cube_mesh()
	assert_not_null(cube, "Debe existir el nodo HatchingCube")
	assert_true(cube.mesh is BoxMesh, "HatchingCube debe usar un BoxMesh simple")

	var mat := sandbox.get_shader_material()
	assert_not_null(mat, "HatchingCube debe tener un ShaderMaterial asignado")
	assert_not_null(mat.shader, "El ShaderMaterial debe tener cargado toon_hatching.gdshader")
	assert_true(
		mat.shader.resource_path.ends_with("toon_hatching.gdshader"),
		"El shader debe ser toon_hatching.gdshader"
	)

	# Verificar que no existan suelos ni paredes
	assert_null(sandbox.get_node_or_null("Ground"), "No debe existir suelo Ground en la sala")
	assert_null(sandbox.get_node_or_null("Floor"), "No debe existir suelo Floor en la sala")
	assert_null(sandbox.get_node_or_null("CyclopsBlocks"), "No deben existir bloques de terreno en la sala")

	# Verificar luz e indicador visual
	assert_not_null(sandbox.get_directional_light(), "Debe existir DirectionalLight3D")
	assert_not_null(sandbox.get_light_indicator(), "Debe existir LightIndicator visual")

	sandbox.free()


func test_reactive_inspector_exports_and_simulation_step() -> void:
	var packed := load(SANDBOX_SCENE_PATH) as PackedScene
	var sandbox := packed.instantiate() as ToonHatchingSandbox
	sandbox._ready()

	sandbox.cuts = 6
	sandbox.hatch_scale = 14.5
	sandbox.hatch_thickness = 0.48
	sandbox.hatch_angle_deg = 30.0
	sandbox.use_rim = true

	var mat := sandbox.get_shader_material()
	assert_eq(int(mat.get_shader_parameter("cuts")), 6, "El parámetro cuts debe sincronizarse al shader")
	assert_almost_eq(float(mat.get_shader_parameter("hatch_scale")), 14.5, 0.01, "hatch_scale debe sincronizarse")
	assert_almost_eq(float(mat.get_shader_parameter("hatch_thickness")), 0.48, 0.01, "hatch_thickness debe sincronizarse")
	assert_almost_eq(float(mat.get_shader_parameter("hatch_angle_deg")), 30.0, 0.01, "hatch_angle_deg debe sincronizarse")
	assert_true(bool(mat.get_shader_parameter("use_rim")), "use_rim debe sincronizarse")

	var initial_cube_yaw: float = sandbox.get_cube_mesh().rotation.y
	var initial_light_pos: Vector3 = sandbox.get_directional_light().get_parent_node_3d().position

	sandbox.step_simulation(Vector2(1.0, 0.0), Vector2(0.0, 1.0), 0.25)

	assert_ne(sandbox.get_cube_mesh().rotation.y, initial_cube_yaw, "Simular Stick Izq debe rotar el nodo HatchingCube")
	assert_ne(
		sandbox.get_directional_light().get_parent_node_3d().position,
		initial_light_pos,
		"Simular Stick Der debe mover el nodo LightRig"
	)

	sandbox.free()
