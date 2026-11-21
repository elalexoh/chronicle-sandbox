extends GutTestLite

## Suite de pruebas unitarias para ChronicleCore y GodotChronicleProp
## (Flotación senoidal, rotación, luciérnagas y resonancia elemental al impacto de magia).

func test_chronicle_core_hover_spin_and_elemental_resonance() -> void:
	var core := ChronicleCore.new(1.2, 0.15, 2.0, 1.5)

	assert_almost_eq(core.get_current_y(), 1.2, 0.001, "Altura inicial debe coincidir con la base")
	assert_almost_eq(core.get_current_yaw_rad(), 0.0, 0.001, "Giro inicial debe ser cero")

	# Simular 30 ticks a 60 Hz (0.5 segundos)
	for _i in range(30):
		core.step(1.0 / 60.0)

	assert_true(core.get_current_yaw_rad() > 0.5, "El ángulo de rotación continuo debe avanzar con el tiempo")
	assert_true(core.get_current_y() >= (1.2 - 0.16) and core.get_current_y() <= (1.2 + 0.16), "La altura debe mantenerse en el rango de oscilación senoidal")

	# 1. Resonancia Ígnea (FIRE)
	var fire_res := core.apply_magic_hit("FIRE")
	assert_eq(str(fire_res.get("element", "")), "FIRE")
	assert_true(str(fire_res.get("message", "")).contains("Ígnea"), "Mensaje debe indicar resonancia ígnea")
	var fire_col: Color = fire_res.get("color", Color.BLACK)
	assert_true(fire_col.r > 0.8 and fire_col.b < 0.3, "Color debe ser rojizo / anaranjado cálido")

	# 2. Resonancia Glacial (BLIZZARD)
	var ice_res := core.apply_magic_hit("BLIZZARD")
	assert_eq(str(ice_res.get("element", "")), "BLIZZARD")
	assert_true(str(ice_res.get("message", "")).contains("Glacial"))
	var ice_col: Color = ice_res.get("color", Color.BLACK)
	assert_true(ice_col.b > 0.8, "Color debe ser celeste / azul gélido")

	# 3. Resonancia Eléctrica (THUNDER)
	var thunder_res := core.apply_magic_hit("THUNDER")
	assert_eq(str(thunder_res.get("element", "")), "THUNDER")
	assert_true(str(thunder_res.get("message", "")).contains("Eléctrica"))

	# 4. Resonancia Curativa (CURE)
	var cure_res := core.apply_magic_hit("CURE")
	assert_eq(str(cure_res.get("element", "")), "CURE")
	assert_true(str(cure_res.get("message", "")).contains("Curativa"))


func test_godot_chronicle_prop_instantiates_and_has_visual_nodes() -> void:
	var prop := GodotChronicleProp.new()
	prop._ready()

	assert_not_null(prop.get_core(), "Debe contar con su instancia de ChronicleCore")
	assert_not_null(prop._pivot, "Debe instanciar el nodo Pivot")
	assert_not_null(prop._fireflies, "Debe contar con el sistema de partículas de luciérnagas CPUParticles3D")
	assert_eq(prop._fireflies.amount, prop.firefly_count, "La cantidad de luciérnagas debe coincidir con la configuración del Inspector")

	# Probar impacto y resonancia en el adaptador 3D
	var hit_res := prop.receive_magic_impact("BLIZZARD")
	assert_eq(str(hit_res.get("element", "")), "BLIZZARD")
	assert_almost_eq(prop.current_color.b, 1.0, 0.05, "El color actual del prop debe tornarse celeste")

	# Simular un frame de renderizado
	prop._process(0.016)
	assert_true(prop._pivot.position.y > 0.5, "El modelo debe flotar sobre el suelo")

	prop.free()


func test_forest_and_tutorial_contain_chronicle_prop() -> void:
	# 1. Comprobar integración en el Bosque
	var forest_scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := forest_scene.instantiate() as ForestLevel
	forest._ready()

	assert_not_null(forest.get_chronicle_prop(), "ForestLevel debe instanciar y contener a GodotChronicleProp")
	assert_true(forest.get_chronicle_prop().position.length() > 0.1, "La crónica debe tener coordenadas válidas en el claro del bosque")

	# 2. Comprobar integración en el Tutorial
	var main_scene_res := load("res://src/scenes/main.tscn") as PackedScene
	var main_scene := main_scene_res.instantiate() as Node
	main_scene._ready()

	assert_not_null(main_scene.get_chronicle_prop(), "Main (Tutorial) debe instanciar y contener a GodotChronicleProp")

	if forest.has_method("clean_up"):
		forest.clean_up()
	forest.free()

	if main_scene.has_method("clean_up"):
		main_scene.clean_up()
	main_scene.free()
