extends GutTestLite
## Suite de pruebas unitarias para PaintedSkyCore, PaintedSkyAdapter y SandboxPaintedSky.
## Valida el cálculo analítico de posición solar de sky.js, claves cromáticas continuas,
## sombreado cel-shaded de nubes, exportaciones al Inspector y conmutación de modos de cielo.

func test_painted_sky_core_defaults_and_hours() -> void:
	var core := PaintedSkyCore.new()
	assert_almost_eq(core.current_hour, 12.0, 0.01, "Hora inicial debe ser 12.0h (Mediodía)")
	assert_true(core.sun_elevation > 45.0, "A las 12.0h el sol debe estar alto (> 45°)")

	# Progresión hacia el atardecer: la elevación debe decrecer monótonamente
	var elev_noon: float = core.sun_elevation
	core.set_hour(16.0)
	var elev_afternoon: float = core.sun_elevation
	assert_true(elev_afternoon < elev_noon, "La elevación a las 16h debe ser menor que a las 12h")

	core.set_hour(18.5)
	var elev_golden: float = core.sun_elevation
	assert_true(elev_golden < elev_afternoon, "La elevación en Golden Hour debe ser menor que en la tarde")

	core.set_hour(20.4) # Sunset
	var elev_sunset: float = core.sun_elevation
	assert_true(elev_sunset < elev_golden, "La elevación al atardecer debe ser la más baja (~2.9°)")
	assert_almost_eq(elev_sunset, 2.91, 0.1, "Al atardecer (20.4h) la elevación debe ser ~2.9°")

	# Clamping seguro de horas fuera de rango
	core.set_hour(2.0)
	assert_almost_eq(core.current_hour, 12.0, 0.01, "Hora menor a 12h debe acotarse a 12.0h")

	core.set_hour(99.0)
	assert_almost_eq(core.current_hour, 20.4, 0.01, "Hora mayor a 20.4h debe acotarse a 20.4h")

	# Vector solar unitario
	assert_almost_eq(core.sun_direction.length(), 1.0, 0.01, "El vector de dirección solar debe estar normalizado")


func test_painted_sky_core_presets() -> void:
	var core := PaintedSkyCore.new()

	# 0: Noon
	core.apply_preset(0)
	assert_almost_eq(core.current_hour, 12.0, 0.01, "Preset 0 debe ser 12.0h (Noon)")
	var horizon_noon: Color = core.horizon_color

	# 3: Sunset
	core.apply_preset(3)
	assert_almost_eq(core.current_hour, 20.4, 0.01, "Preset 3 debe ser 20.4h (Sunset)")
	var horizon_sunset: Color = core.horizon_color

	# El horizonte en Sunset debe ser notablemente más cálido/rojizo que en Noon
	assert_true(horizon_sunset.r > horizon_noon.r, "El horizonte en Sunset debe tener componente rojo más intenso")
	assert_true(core.glow_color.r > 1.5, "El resplandor solar crepuscular debe ser intenso (> 1.5)")


func test_painted_sky_adapter_initialization_and_inspector_exports() -> void:
	var adapter := PaintedSkyAdapter.new()
	assert_not_null(adapter.get_core(), "PaintedSkyAdapter debe inicializar su PaintedSkyCore")

	adapter._ready()

	assert_not_null(adapter.environment, "Debe instanciar el recurso Environment")
	assert_eq(adapter.environment.background_mode, Environment.BG_SKY, "El fondo debe ser BG_SKY")
	assert_not_null(adapter.get_sky_material(), "Debe asignar el ShaderMaterial con painted_sky.gdshader")

	# Test setters reactivos del Inspector
	adapter.hour = 17.0
	assert_almost_eq(adapter.get_core().current_hour, 17.0, 0.01, "Setter de hour debe sincronizar el core")

	adapter.cloud_coverage = 0.85
	assert_almost_eq(adapter.cloud_coverage, 0.85, 0.01, "Setter de cloud_coverage debe actualizarse")

	adapter.cloud_scale = 1.2
	assert_almost_eq(adapter.cloud_scale, 1.2, 0.01, "Setter de cloud_scale debe actualizarse")

	adapter.show_mountains = false
	assert_false(adapter.show_mountains, "Setter de show_mountains debe actualizarse")

	# Preset directo
	adapter.apply_preset(2) # Golden Hour
	assert_almost_eq(adapter.hour, 18.5, 0.01, "apply_preset(2) debe poner hour en 18.5")

	adapter.free()


func test_sandbox_painted_sky_instantiates_safely() -> void:
	var scene := load("res://src/scenes/sandbox_painted_sky.tscn") as PackedScene
	assert_not_null(scene, "La escena sandbox_painted_sky.tscn debe existir")

	var sandbox := scene.instantiate() as SandboxPaintedSky
	assert_not_null(sandbox, "Debe instanciarse como SandboxPaintedSky")

	sandbox._ready()

	var world_env: Node = sandbox.get_node_or_null("WorldEnvironment")
	assert_not_null(world_env, "Debe contener el nodo WorldEnvironment")
	assert_true(world_env is PaintedSkyAdapter, "El nodo WorldEnvironment debe ser PaintedSkyAdapter")

	var pivot: Node = sandbox.get_node_or_null("CameraPivot")
	assert_not_null(pivot, "Debe contener el nodo CameraPivot")

	var cam: Node = sandbox.get_node_or_null("CameraPivot/Camera3D")
	assert_not_null(cam, "Debe contener Camera3D dentro de CameraPivot")

	sandbox.free()


func test_forest_level_sky_mode_switch() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	assert_not_null(scene, "forest_level.tscn debe existir")

	var forest := scene.instantiate() as ForestLevel
	assert_not_null(forest, "Debe instanciarse como ForestLevel")

	forest._ready()

	# Conmutar a Painted Valley
	forest.sky_mode = ForestLevel.SkyModeChoice.PAINTED_VALLEY
	assert_eq(forest.sky_mode, ForestLevel.SkyModeChoice.PAINTED_VALLEY, "sky_mode debe conmutar a PAINTED_VALLEY")

	# Conmutar a GodotSkys
	forest.sky_mode = ForestLevel.SkyModeChoice.GODOT_SKYS
	assert_eq(forest.sky_mode, ForestLevel.SkyModeChoice.GODOT_SKYS, "sky_mode debe conmutar a GODOT_SKYS")

	# Conmutar de vuelta a Procedural
	forest.sky_mode = ForestLevel.SkyModeChoice.PROCEDURAL
	assert_eq(forest.sky_mode, ForestLevel.SkyModeChoice.PROCEDURAL, "sky_mode debe conmutar a PROCEDURAL")

	forest.free()
