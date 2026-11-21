extends GutTestLite

## Suite de pruebas unitarias para la escena prefabricada chronicle_prop.tscn
## y su integración Editor-Friendly en los niveles 3D del juego.

const SCENE_PATH: String = "res://src/scenes/props/chronicle_prop.tscn"


func test_chronicle_prop_scene_loads_and_instantiates() -> void:
	assert_true(ResourceLoader.exists(SCENE_PATH), "La escena chronicle_prop.tscn debe existir")

	var scene_res := load(SCENE_PATH) as PackedScene
	assert_not_null(scene_res, "La escena chronicle_prop.tscn debe cargar como PackedScene válido")

	var prop := scene_res.instantiate() as GodotChronicleProp
	assert_not_null(prop, "La raíz de la escena debe ser una instancia de GodotChronicleProp")

	prop._ready()
	assert_not_null(prop.get_core(), "Debe inicializar su ChronicleCore interno")
	assert_not_null(prop._pivot, "Debe instanciar el nodo ChroniclePivot")
	assert_not_null(prop._fireflies, "Debe contener el sistema de luciérnagas FireflyAura")

	# Probar reactividad de parámetros expuestos
	prop.hover_height = 1.8
	assert_almost_eq(prop.hover_height, 1.8, 0.01, "El setter hover_height debe aplicar")

	prop.spin_speed = 3.0
	assert_almost_eq(prop.spin_speed, 3.0, 0.01, "El setter spin_speed debe aplicar")

	prop.free()


func test_forest_level_contains_scene_chronicle_prop_instance() -> void:
	var forest_scene_res := load("res://levels/forest/forest_level.tscn") as PackedScene
	assert_not_null(forest_scene_res, "ForestLevel scene resource debe existir")

	var forest := forest_scene_res.instantiate() as ForestLevel
	assert_not_null(forest, "ForestLevel debe instanciarse")

	# 1. Verificar que en la escena .tscn ya viene colocado el nodo ChronicleProp
	var scene_chronicle := forest.find_child("ChronicleProp", true, false) as GodotChronicleProp
	assert_not_null(scene_chronicle, "El nodo ChronicleProp debe estar instanciado dentro del .tscn del bosque")

	# 2. Inicializar el nivel
	forest._ready()

	# 3. Comprobar que _chronicle_prop se enlazó a la instancia de la escena sin crear duplicados
	var resolved_prop := forest.get_chronicle_prop()
	assert_not_null(resolved_prop, "ForestLevel debe tener referencia válida a su Crónica")
	assert_eq(resolved_prop, scene_chronicle, "ForestLevel debe reutilizar la instancia colocada en la escena .tscn")

	# 4. Asegurar unicidad absoluta: contar cuántas crónicas existen en el árbol
	var all_chronicles := forest.find_children("", "GodotChronicleProp", true, false)
	assert_eq(all_chronicles.size(), 1, "Debe existir exactamente UNA sola crónica en todo el nivel del bosque")

	if forest.has_method("clean_up"):
		forest.clean_up()
	forest.free()
