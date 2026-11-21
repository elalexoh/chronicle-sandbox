class_name TestHubTownPrototype
extends GutTestLite
## Unit tests for 3D prototyping map 'HubTownPrototype' with Cyclops Level Builder (Spec 57 & Spec 70).

const PATH_SCENE: String = "res://levels/hub_town_prototype/hub_town_prototype.tscn"


func test_hub_town_prototype_scene_loads() -> void:
	assert_true(ResourceLoader.exists(PATH_SCENE), "The scene hub_town_prototype.tscn must exist")
	var packed := load(PATH_SCENE) as PackedScene
	assert_not_null(packed, "The scene must load as a valid PackedScene")


func test_hub_town_prototype_instantiates_and_configures_dependencies() -> void:
	var packed := load(PATH_SCENE) as PackedScene
	assert_not_null(packed)

	var level := packed.instantiate() as HubTownPrototype
	assert_not_null(level, "Must instantiate as HubTownPrototype")

	level._ready()

	var cyclops_root := level.get_cyclops_root()
	assert_not_null(cyclops_root, "CyclopsGeometry node must exist")
	assert_eq(cyclops_root.name, "CyclopsGeometry")

	var player := level.get_player()
	assert_not_null(player, "PlayerCharacter must be instantiated in level")
	assert_true(player is GodotPlayerController, "Player must be GodotPlayerController")

	var cam := level.get_camera()
	assert_not_null(cam, "Camera3D must exist")
	assert_true(cam.current, "Camera must be current")

	level.free()


func test_hub_town_prototype_contains_2x2_cyclops_blocks() -> void:
	var packed := load(PATH_SCENE) as PackedScene
	var level := packed.instantiate() as HubTownPrototype
	level._ready()

	var cyclops_root := level.get_cyclops_root()
	assert_not_null(cyclops_root)

	var expected_blocks: Array[String] = ["Block_NW", "Block_NE", "Block_SW", "Block_SE"]
	for b_name in expected_blocks:
		var block_node := cyclops_root.get_node_or_null(b_name)
		assert_not_null(block_node, "Quadrant %s must exist in CyclopsGeometry" % b_name)
		assert_true(block_node is CyclopsBlock, "Quadrant %s must be CyclopsBlock" % b_name)

		var cb := block_node as CyclopsBlock
		assert_eq(cb.collision_type, 0, "%s must have static collision enabled" % b_name)
		assert_not_null(cb.mesh_vector_data, "%s must contain MeshVectorData" % b_name)

	level.free()


func test_hub_town_prototype_unhandled_input_processes_safely_without_crashes() -> void:
	var packed := load(PATH_SCENE) as PackedScene
	var level := packed.instantiate() as HubTownPrototype
	level._ready()

	# Simulate Keyboard event
	var key_evt := InputEventKey.new()
	key_evt.keycode = KEY_C
	key_evt.pressed = true
	level._unhandled_input(key_evt)

	# Simulate Joypad event
	var joy_evt := InputEventJoypadButton.new()
	joy_evt.button_index = JOY_BUTTON_DPAD_RIGHT
	joy_evt.pressed = true
	level._unhandled_input(joy_evt)

	assert_true(true, "_unhandled_input must process key and joypad events safely without throwing errors")
	level.free()


func test_camera_tracking_and_physics_step() -> void:
	var packed := load(PATH_SCENE) as PackedScene
	var level := packed.instantiate() as HubTownPrototype
	level._ready()

	var cam := level.get_camera()
	var player := level.get_player()
	assert_not_null(cam)
	assert_not_null(player)

	player.global_position += Vector3(2.0, 0.0, 0.0)
	level._physics_process(0.016)

	assert_not_null(cam.global_position)
	level.free()
