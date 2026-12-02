extends GutTestLite

## Auditoría de estabilidad de sombras direccionales (Spec 149).
## Verifica PCF suave en project.godot y modo Orthogonal + max_distance acotado en los 7 niveles.

const PLAYABLE_LEVEL_PATHS: Array[String] = [
	"res://levels/tutorial/tutorial_level.tscn",
	"res://levels/hub/hub_level.tscn",
	"res://levels/hub_town_prototype/hub_town_prototype.tscn",
	"res://levels/poc_sandbox/poc_sandbox.tscn",
	"res://levels/forest/forest_level.tscn",
	"res://src/scenes/showroom/animation_showroom_level.tscn",
	"res://src/scenes/main.tscn",
]


func test_project_godot_enables_soft_pcf_directional_shadows() -> void:
	var cfg: String = FileAccess.get_file_as_string("res://project.godot")
	assert_true(cfg.contains("lights_and_shadows/directional_shadow/size=4096"), "project.godot debe usar shadow map 4096")
	assert_true(cfg.contains("lights_and_shadows/directional_shadow/soft_shadow_filter_quality=2"), "project.godot debe usar PCF suave (quality=2) para evitar shimmering")


func test_blob_shadow_disables_cast_shadow() -> void:
	var player := GodotPlayerController.new()
	player._ready()
	var blob: MeshInstance3D = player.get_visual_adapter().get_blob_shadow_mesh()
	assert_not_null(blob)
	assert_eq(blob.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "BlobShadow no debe proyectar sombra sobre el suelo")
	player.free()


func test_all_playable_levels_use_orthogonal_bounded_directional_shadows() -> void:
	for scene_path: String in PLAYABLE_LEVEL_PATHS:
		var packed: PackedScene = load(scene_path) as PackedScene
		assert_not_null(packed, "Debe cargar %s" % scene_path)
		if packed == null:
			continue
		var root: Node = packed.instantiate()
		var lights: Array[Node] = root.find_children("*", "DirectionalLight3D", true, false)
		assert_true(lights.size() > 0, "%s debe tener al menos un DirectionalLight3D" % scene_path)
		for node in lights:
			var sun := node as DirectionalLight3D
			if sun != null and sun.shadow_enabled:
				assert_eq(sun.directional_shadow_mode, DirectionalLight3D.SHADOW_ORTHOGONAL, "%s/%s debe usar SHADOW_ORTHOGONAL para evitar shadow swimming" % [scene_path, sun.name])
				assert_true(sun.directional_shadow_max_distance <= 60.0, "%s/%s debe acotar directional_shadow_max_distance <= 60.0" % [scene_path, sun.name])
				assert_true(sun.shadow_bias >= 0.1, "%s/%s debe usar shadow_bias >= 0.1 para evitar shadow acne" % [scene_path, sun.name])
				assert_true(sun.shadow_normal_bias >= 1.5, "%s/%s debe usar shadow_normal_bias >= 1.5" % [scene_path, sun.name])
		root.free()
