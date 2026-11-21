# Test Universal Player Scene (Editor-Friendly Player Architecture)
extends "res://tests/test_case.gd"


func test_player_character_prefab_loads_and_instantiates() -> void:
	var path := "res://src/scenes/player/player_character.tscn"
	assert_true(ResourceLoader.exists(path), "El prefab player_character.tscn debe existir")

	var packed := load(path) as PackedScene
	assert_not_null(packed, "El prefab debe cargar como PackedScene")

	var player_node: Node = packed.instantiate()
	assert_true(player_node is GodotPlayerController, "La raíz debe ser GodotPlayerController")

	# Forzar ready para verificar construcción de estructura
	player_node._ready()

	assert_not_null(player_node.get_node_or_null("VisualPivot"), "Debe tener VisualPivot")
	assert_not_null(player_node.get_node_or_null("CollisionShape3D"), "Debe tener CollisionShape3D")

	player_node.free()


func test_forest_level_contains_editor_player_character() -> void:
	var path := "res://levels/forest/forest_level.tscn"
	var packed := load(path) as PackedScene
	assert_not_null(packed, "forest_level.tscn debe cargar")

	var level: Node = packed.instantiate()
	var player_in_tree: Node = level.get_node_or_null("SubViewportContainer/SubViewport/World/PlayerCharacter")
	assert_not_null(player_in_tree, "PlayerCharacter debe estar instanciado en el árbol de forest_level.tscn")
	assert_true(player_in_tree is GodotPlayerController, "Debe ser de tipo GodotPlayerController")

	level.free()


func test_hub_level_contains_editor_player_character() -> void:
	var path := "res://levels/hub/hub_level.tscn"
	var packed := load(path) as PackedScene
	assert_not_null(packed, "hub_level.tscn debe cargar")

	var level: Node = packed.instantiate()
	var player_in_tree: Node = level.get_node_or_null("SubViewportContainer/SubViewport/World/PlayerCharacter")
	assert_not_null(player_in_tree, "PlayerCharacter debe estar instanciado en el árbol de hub_level.tscn")
	assert_true(player_in_tree is GodotPlayerController, "Debe ser de tipo GodotPlayerController")

	level.free()


func test_hub_town_prototype_contains_editor_player_character() -> void:
	var path := "res://levels/hub_town_prototype/hub_town_prototype.tscn"
	var packed := load(path) as PackedScene
	assert_not_null(packed, "hub_town_prototype.tscn debe cargar")

	var level: Node = packed.instantiate()
	var player_in_tree: Node = level.get_node_or_null("PlayerCharacter")
	assert_not_null(player_in_tree, "PlayerCharacter debe estar instanciado en el árbol de hub_town_prototype.tscn")
	assert_true(player_in_tree is GodotPlayerController, "Debe ser de tipo GodotPlayerController")

	level.free()


func test_tutorial_level_contains_editor_player_character() -> void:
	var path := "res://levels/tutorial/tutorial_level.tscn"
	var packed := load(path) as PackedScene
	assert_not_null(packed, "tutorial_level.tscn debe cargar")

	var level: Node = packed.instantiate()
	var player_in_tree: Node = level.get_node_or_null("SubViewportContainer/SubViewport/ArenaGeometry/PlayerCharacter")
	assert_not_null(player_in_tree, "PlayerCharacter debe estar instanciado en el árbol de tutorial_level.tscn")
	assert_true(player_in_tree is GodotPlayerController, "Debe ser de tipo GodotPlayerController")

	level.free()


func test_level_controllers_reuse_existing_player_without_duplication() -> void:
	var forest_packed := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest: ForestLevel = forest_packed.instantiate() as ForestLevel
	var world_node: Node = forest.get_node_or_null("SubViewportContainer/SubViewport/World")

	var initial_players: int = 0
	for child in world_node.get_children():
		if child is GodotPlayerController:
			initial_players += 1
	assert_eq(initial_players, 1, "Debe haber exactamente 1 PlayerCharacter en el árbol inicial")

	# Ejecutar setup_player y verificar no-duplicación
	forest._setup_player()

	var after_players: int = 0
	for child in world_node.get_children():
		if child is GodotPlayerController:
			after_players += 1
	assert_eq(after_players, 1, "No debe duplicar el PlayerCharacter tras _setup_player()")

	forest.free()
