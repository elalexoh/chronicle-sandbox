# Test Wyvern Boss (Editor-Friendly Boss Component)
extends "res://tests/test_case.gd"


func test_wyvern_boss_instantiates_and_creates_structure() -> void:
	var boss := GodotWyvernBoss.new()
	boss._ready()

	assert_not_null(boss.get_visual_pivot(), "Debe existir VisualPivot para el modelo")
	assert_not_null(boss.get_static_body(), "Debe existir StaticBody3D para físicas")
	assert_not_null(boss.get_boss_label(), "Debe existir Label3D para el nombre del jefe")

	var col: CollisionShape3D = boss.get_static_body().get_node_or_null("Shape") as CollisionShape3D
	assert_not_null(col, "Debe existir CollisionShape3D en BossCollider")
	var capsule: CapsuleShape3D = col.shape as CapsuleShape3D
	assert_not_null(capsule, "La forma de colisión debe ser CapsuleShape3D")
	assert_almost_eq(capsule.radius, 1.0, 0.05, "El radio de cápsula por defecto debe ser 1.0")

	boss.free()


func test_wyvern_boss_scene_loads_and_instantiates() -> void:
	var path := "res://src/scenes/bosses/wyvern_boss.tscn"
	assert_true(ResourceLoader.exists(path), "La escena wyvern_boss.tscn debe existir")

	var packed := load(path) as PackedScene
	assert_not_null(packed, "La escena debe cargar correctamente")

	var boss_node: Node = packed.instantiate()
	assert_true(boss_node is GodotWyvernBoss, "La raíz debe ser de tipo GodotWyvernBoss")

	boss_node.free()


func test_wyvern_boss_inspector_properties_reactivity() -> void:
	var boss := GodotWyvernBoss.new()
	boss._ready()

	# Prueba de cambio de escala
	boss.boss_scale = Vector3(2.0, 2.0, 2.0)
	assert_eq(boss.get_visual_pivot().scale, Vector3(2.0, 2.0, 2.0), "VisualPivot debe reflejar boss_scale")

	# Prueba de cambio de nombre de jefe
	boss.boss_name = "DRAGON ANCESTRAL"
	assert_eq(boss.get_boss_label().text, "DRAGON ANCESTRAL", "BossLabel debe actualizarse con boss_name")

	# Prueba de colisión reactiva
	boss.collider_height = 6.0
	boss.collider_radius = 2.5
	var col: CollisionShape3D = boss.get_static_body().get_node_or_null("Shape") as CollisionShape3D
	var capsule: CapsuleShape3D = col.shape as CapsuleShape3D
	assert_almost_eq(capsule.radius, 2.5, 0.01, "El radio de cápsula debe ser reactivo")
	assert_almost_eq(capsule.height, 6.0, 0.01, "La altura de cápsula debe ser reactiva")

	# Prueba de cambio de animación (Enum Select)
	assert_eq(boss.active_animation, GodotWyvernBoss.WyvernAnimation.WALK, "Por defecto debe ser WALK")
	assert_eq(boss.get_active_animation_name(), "Walk", "El nombre de animación por defecto debe ser Walk")

	boss.active_animation = GodotWyvernBoss.WyvernAnimation.RUN
	assert_eq(boss.get_active_animation_name(), "Run", "Debe cambiar a Run")

	boss.set_animation_by_name("Death")
	assert_eq(boss.active_animation, GodotWyvernBoss.WyvernAnimation.DEATH, "set_animation_by_name debe asignar DEATH")
	assert_eq(boss.get_active_animation_name(), "Death", "El nombre debe ser Death")

	# Prueba de desactivación de colisión
	boss.enable_collision = false
	assert_true(col.disabled, "CollisionShape3D debe deshabilitarse")

	boss.free()


func test_forest_level_contains_editor_wyvern_boss() -> void:
	var forest_scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	assert_not_null(forest_scene, "forest_level.tscn debe cargar")

	var forest: Node = forest_scene.instantiate()
	var wyvern: Node = forest.get_node_or_null("SubViewportContainer/SubViewport/World/WyvernBoss")
	assert_not_null(wyvern, "El Wyvern debe estar instanciado en el árbol de escena del Bosque")
	assert_true(wyvern is GodotWyvernBoss, "El nodo debe ser de tipo GodotWyvernBoss")

	forest.free()
