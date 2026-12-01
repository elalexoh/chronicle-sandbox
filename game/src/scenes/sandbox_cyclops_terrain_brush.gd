@tool
extends Node3D
## Escena Sandbox para probar el pincel de Splatmap Triplanar y Follaje sobre CyclopsBlock.

@export var rebuild_demo_blocks: bool = false:
	set(value):
		rebuild_demo_blocks = false
		if value and is_inside_tree():
			_ensure_demo_blocks(true)


func _ready() -> void:
	_setup_wind_globals()
	_ensure_demo_blocks(false)
	var splat_mgr: Node = get_node_or_null("TerrainSplatManager")
	if splat_mgr is TerrainSplatManager:
		(splat_mgr as TerrainSplatManager).bind_cyclops_blocks()


func _setup_wind_globals() -> void:
	RenderingServer.global_shader_parameter_set(&"wind_scale", 0.08)
	RenderingServer.global_shader_parameter_set(&"wind_speed", 0.25)
	RenderingServer.global_shader_parameter_set(&"wind_strength", 0.14)
	RenderingServer.global_shader_parameter_set(&"wind_direction", Vector3(0.85, 0.0, 0.52).normalized())
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var noise_tex := NoiseTexture2D.new()
	noise_tex.width = 128
	noise_tex.height = 128
	noise_tex.seamless = true
	noise_tex.noise = noise
	RenderingServer.global_shader_parameter_set(&"wind_noise", noise_tex)


func _ensure_demo_blocks(force_rebuild: bool) -> void:
	var geo: Node = get_node_or_null("CyclopsGeometry")
	if geo == null:
		return
	if force_rebuild:
		for child: Node in geo.get_children():
			child.queue_free()
	elif geo.get_child_count() > 0:
		return

	_add_cyclops_block(geo, "FloorMain", AABB(Vector3(-20.0, -1.0, -20.0), Vector3(40.0, 1.0, 40.0)))
	_add_cyclops_block(geo, "TerraceHigh", AABB(Vector3(4.0, 0.0, -14.0), Vector3(12.0, 2.0, 12.0)))
	_add_cyclops_block(geo, "StepPlatform", AABB(Vector3(-2.0, 0.0, -10.0), Vector3(6.0, 1.0, 6.0)))


func _add_cyclops_block(parent_node: Node, block_name: String, bounds: AABB) -> void:
	var block := CyclopsBlock.new()
	block.name = block_name
	var vol := ConvexVolume.new()
	vol.init_block(bounds)
	block.mesh_vector_data = vol.to_mesh_vector_data()
	parent_node.add_child(block)
	if Engine.is_editor_hint() and owner != null:
		block.owner = owner
	elif Engine.is_editor_hint():
		block.owner = self
