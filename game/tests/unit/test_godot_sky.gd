extends GutTestLite
## Suite de pruebas unitarias para GodotSkyCore y GodotSkyAdapter.
## Valida lógica matemática determinista, presets de Painted Valley, carga de nubes e instanciación de escena.

func test_godot_sky_core_defaults_and_reset() -> void:
	var core := GodotSkyCore.new()
	assert_almost_eq(core.day_night_mix, 0.8, 0.01, "Mezcla día/noche inicial debe ser 0.8")
	assert_almost_eq(core.cloud_density, 0.7, 0.01, "Densidad de nubes inicial debe ser 0.7")
	assert_almost_eq(core.cloud_depth, 2.0, 0.01, "Profundidad de nubes inicial debe ser 2.0")
	assert_eq(core.active_cloud_index, 1, "Índice de nube por defecto debe ser 1")
	assert_eq(core.wind_speed, Vector2(0.5, 0.2), "Velocidad de viento debe ser Vector2(0.5, 0.2)")

	# Mutar parámetros y verificar restauración
	core.day_night_mix = -0.5
	core.cloud_density = 1.5
	core.select_cloud_preset(5)
	core.reset_defaults()

	assert_almost_eq(core.day_night_mix, 0.8, 0.01, "reset_defaults debe restaurar día/noche")
	assert_almost_eq(core.cloud_density, 0.7, 0.01, "reset_defaults debe restaurar densidad")
	assert_eq(core.active_cloud_index, 1, "reset_defaults debe restaurar índice de nube a 1")


func test_godot_sky_core_presets_and_clamping() -> void:
	var core := GodotSkyCore.new()

	# 0: Noon
	core.apply_painted_valley_preset(0)
	assert_almost_eq(core.day_night_mix, 0.9, 0.01, "Noon debe tener day_night_mix = 0.9")
	assert_almost_eq(core.cloud_density, 0.65, 0.01, "Noon debe tener cloud_density = 0.65")

	# 1: Afternoon
	core.apply_painted_valley_preset(1)
	assert_almost_eq(core.day_night_mix, 0.7, 0.01, "Afternoon debe tener day_night_mix = 0.7")
	assert_almost_eq(core.cloud_density, 0.70, 0.01, "Afternoon debe tener cloud_density = 0.70")

	# 2: Golden Hour
	core.apply_painted_valley_preset(2)
	assert_almost_eq(core.day_night_mix, 0.35, 0.01, "Golden Hour debe tener day_night_mix = 0.35")
	assert_almost_eq(core.cloud_density, 0.75, 0.01, "Golden Hour debe tener cloud_density = 0.75")

	# 3: Sunset
	core.apply_painted_valley_preset(3)
	assert_almost_eq(core.day_night_mix, 0.05, 0.01, "Sunset debe tener day_night_mix = 0.05")
	assert_almost_eq(core.cloud_density, 0.80, 0.01, "Sunset debe tener cloud_density = 0.80")

	# Clamping seguro ante índices fuera de rango
	core.apply_painted_valley_preset(-10)
	assert_almost_eq(core.day_night_mix, 0.9, 0.01, "Índice negativo debe acotarse a Noon (0.9)")

	core.apply_painted_valley_preset(99)
	assert_almost_eq(core.day_night_mix, 0.05, 0.01, "Índice excesivo debe acotarse a Sunset (0.05)")


func test_godot_sky_core_wind_and_cloud_selection() -> void:
	var core := GodotSkyCore.new()

	# Ajuste de viento con normalización y clamping de velocidad (0 a 5)
	core.set_wind(Vector2(10.0, 0.0), 3.0)
	assert_almost_eq(core.wind_speed.x, 3.0, 0.01, "Viento X normalizado debe escalar a 3.0")
	assert_almost_eq(core.wind_speed.y, 0.0, 0.01, "Viento Y debe ser 0.0")

	core.set_wind(Vector2(0.0, 1.0), 99.0)
	assert_almost_eq(core.wind_speed.y, 5.0, 0.01, "Velocidad máxima debe acotarse a 5.0")

	# Clamping de nubes [1, 7]
	core.select_cloud_preset(4)
	assert_eq(core.active_cloud_index, 4, "Debe seleccionar la nube 4")

	core.select_cloud_preset(0)
	assert_eq(core.active_cloud_index, 1, "Índice inferior debe acotarse a 1")

	core.select_cloud_preset(15)
	assert_eq(core.active_cloud_index, 7, "Índice superior debe acotarse a 7")


func test_godot_sky_adapter_initialization_and_inspector_exports() -> void:
	var adapter := GodotSkyAdapter.new()
	assert_not_null(adapter.get_core(), "GodotSkyAdapter debe inicializar su núcleo GodotSkyCore")

	adapter._ready()

	assert_not_null(adapter.environment, "Debe crear el recurso Environment")
	assert_eq(adapter.environment.background_mode, Environment.BG_SKY, "El fondo debe ser BG_SKY")
	assert_not_null(adapter.get_sky_material(), "Debe asignar el ShaderMaterial con godot_sky.gdshader")

	# Test setters reactivos del Inspector
	adapter.day_night_mix = 0.5
	assert_almost_eq(adapter.get_core().day_night_mix, 0.5, 0.01, "Setter day_night_mix debe sincronizar el core")

	adapter.cloud_density = 1.2
	assert_almost_eq(adapter.get_core().cloud_density, 1.2, 0.01, "Setter cloud_density debe sincronizar el core")

	adapter.cloud_preset_index = 3
	assert_eq(adapter.get_core().active_cloud_index, 3, "Setter cloud_preset_index debe sincronizar el core")

	adapter.wind_velocity = Vector2(1.0, 0.5)
	assert_eq(adapter.get_core().wind_speed, Vector2(1.0, 0.5), "Setter wind_velocity debe sincronizar el core")

	# Preset de Painted Valley
	adapter.apply_preset(2) # Golden Hour
	assert_almost_eq(adapter.day_night_mix, 0.35, 0.01, "apply_preset debe actualizar day_night_mix")
	assert_almost_eq(adapter.cloud_density, 0.75, 0.01, "apply_preset debe actualizar cloud_density")

	adapter.free()


func test_sandbox_sky_instantiates_safely() -> void:
	var scene := load("res://src/scenes/sandbox_sky.tscn") as PackedScene
	assert_not_null(scene, "La escena sandbox_sky.tscn debe existir")

	var sandbox := scene.instantiate() as SandboxSky
	assert_not_null(sandbox, "Debe instanciarse como SandboxSky")

	sandbox._ready()

	var world_env: Node = sandbox.get_node_or_null("WorldEnvironment")
	assert_not_null(world_env, "Debe contener el nodo WorldEnvironment")
	assert_true(world_env is GodotSkyAdapter, "El nodo WorldEnvironment debe ser de tipo GodotSkyAdapter")

	var pivot: Node = sandbox.get_node_or_null("CameraPivot")
	assert_not_null(pivot, "Debe contener el nodo CameraPivot")

	var cam: Node = sandbox.get_node_or_null("CameraPivot/Camera3D")
	assert_not_null(cam, "Debe contener Camera3D dentro de CameraPivot")

	sandbox.free()
