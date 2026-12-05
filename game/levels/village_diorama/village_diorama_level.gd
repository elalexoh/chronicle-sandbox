@tool
class_name VillageDioramaLevel
extends Node3D
## Escena jugable para interactuar con el diorama de aldea exportado desde Blender.
## Replica la configuración de iluminación, compositor de bordes, cámara isométrica,
## pixelado y orquestador universal (GodotLevelGameplayBootstrap) de ForestLevel.

const OAK_TREE_SCENE: PackedScene = preload("res://src/scenes/props/oak_tree.tscn")
const BROAD_TREE_SCENE: PackedScene = preload("res://src/scenes/props/broad_tree.tscn")
const SAKURA_TREE_SCENE: PackedScene = preload("res://src/scenes/props/sakura_tree.tscn")
const GROUND_SHADER: Shader = preload("res://src/shaders/forest/ground_shader.gdshader")
const GRASS_PLANE_MESH: ArrayMesh = preload("res://assets/models/forest/grass_plane_mesh.res")
const GRASS_MAT_PATH: String = "res://assets/materials/forest/grass.tres"

enum PixelScaleChoice {
	SCALE_1X = 1,
	SCALE_2X = 2,
	SCALE_3X = 3,
	SCALE_4X = 4,
	SCALE_6X = 6,
	SCALE_8X = 8,
}

enum WindLevelChoice {
	CALM = 0,
	BREEZE = 1,
	NORMAL = 2,
	STRONG = 3,
	GALE = 4,
}

@export_group("Pixelado y Render")
@export var pixel_scale: PixelScaleChoice = PixelScaleChoice.SCALE_2X:
	set(value):
		pixel_scale = value
		_apply_pixel_scale(int(pixel_scale))

@export_group("Colisiones del Diorama")
@export var auto_generate_trimesh_collisions: bool = true
@export var collide_with_foliage_bushes: bool = false

@export_group("Vegetación y Viento")
@export var replace_diorama_trees_with_forest: bool = true:
	set(value):
		replace_diorama_trees_with_forest = value
		if is_node_ready():
			_replace_diorama_trees_with_forest()
@export var apply_forest_ground_shader: bool = true:
	set(value):
		apply_forest_ground_shader = value
		if is_node_ready():
			_apply_forest_ground_material()
@export var auto_populate_grass_on_terrain: bool = true:
	set(value):
		auto_populate_grass_on_terrain = value
		if is_node_ready() and auto_populate_grass_on_terrain:
			_populate_grass_on_terrain()
@export_range(0.35, 2.0, 0.05) var grass_spacing: float = 0.65:
	set(value):
		grass_spacing = value
		if is_node_ready() and auto_populate_grass_on_terrain:
			_populate_grass_on_terrain()
@export var ground_color: Color = Color(0.102, 0.690, 0.212, 1.0):
	set(value):
		ground_color = value
		_sync_vegetation_settings()
@export var grass_color: Color = Color(0.102, 0.690, 0.212, 1.0):
	set(value):
		grass_color = value
		_sync_vegetation_settings()
@export var wind_level: WindLevelChoice = WindLevelChoice.NORMAL:
	set(value):
		wind_level = value
		if _wind_controller != null:
			_wind_controller.set_level_index(int(wind_level))
			_sync_wind_shader()

@onready var _subviewport_container: SubViewportContainer = $SubViewportContainer
@onready var _subviewport: SubViewport = $SubViewportContainer/SubViewport
@onready var _world: Node3D = $SubViewportContainer/SubViewport/World
@onready var _diorama_root: Node3D = $SubViewportContainer/SubViewport/World/VillageDiorama
@onready var _player: GodotPlayerController = $SubViewportContainer/SubViewport/World/PlayerCharacter
@onready var _camera: Camera3D = $SubViewportContainer/SubViewport/Camera3D
@onready var _return_portal: ReturnCrystalPortal = $SubViewportContainer/SubViewport/World/HubReturnPortal

var _camera_adapter: GodotFollowCameraAdapter
var _camera_core: FollowCameraCore
var _bootstrap_gameplay: GodotLevelGameplayBootstrap
var _inventory_core: InventoryCore
var _perf_monitor: PerformanceMonitorCore
var _input_device: InputDeviceCore
var _hud_layer: CanvasLayer
var _perf_label: Label
var _footer_label: Label
var _hud_accum_sec: float = 0.0
var _is_paused: bool = false
var _wind_controller: WindControllerCore
var _grass_mat: ShaderMaterial
var _ground_mat: ShaderMaterial
var _forest_trees_container: Node3D
var _shockwave_pos: Vector3 = Vector3(9999.0, 9999.0, 9999.0)
var _shockwave_radius: float = 0.0
var _shockwave_timer: float = 0.0
var _shockwave_duration: float = 0.35
var _shockwave_max_radius: float = 5.5


func _ready() -> void:
	_apply_pixel_scale(int(pixel_scale))
	_setup_forest_vegetation_materials()
	_apply_forest_ground_material()
	_sync_vegetation_settings()
	_sync_wind_shader()
	_replace_diorama_trees_with_forest()
	if auto_populate_grass_on_terrain:
		_populate_grass_on_terrain()
	if Engine.is_editor_hint():
		return

	_perf_monitor = PerformanceMonitorCore.new(GodotMetricsProviderAdapter.new())
	_input_device = InputDeviceCore.new()

	if auto_generate_trimesh_collisions:
		_ensure_diorama_collisions()

	_setup_player()
	_setup_camera()
	_setup_hud()
	_setup_bootstrap()
	_setup_return_portal()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _is_paused:
		return
	if _shockwave_timer > 0.0:
		_shockwave_timer -= delta
		var progress: float = 1.0 - clampf(_shockwave_timer / _shockwave_duration, 0.0, 1.0)
		_shockwave_radius = progress * _shockwave_max_radius
		var strength: float = 1.0 - progress
		_sync_grass_shockwave(_shockwave_pos, _shockwave_radius, strength)
	elif _shockwave_radius > 0.0:
		_shockwave_radius = 0.0
		_sync_grass_shockwave(Vector3(9999.0, 9999.0, 9999.0), 0.0, 0.0)
	if _player != null:
		var p_pos: Vector3 = _player.global_position if is_inside_tree() else _player.position
		if _camera_adapter != null:
			_camera_adapter.step(delta, p_pos)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.step_frame(delta)
	if _perf_monitor == null or _perf_label == null:
		return
	_hud_accum_sec += delta
	if _hud_accum_sec >= 0.25:
		_hud_accum_sec = 0.0
		var scale_val: int = _subviewport_container.stretch_shrink if _subviewport_container != null else int(pixel_scale)
		_perf_label.text = "%s | Pixel: %dx | Diorama Aldea" % [
			_perf_monitor.format_metrics_line(),
			scale_val,
		]


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if _bootstrap_gameplay != null and _bootstrap_gameplay.handle_unhandled_input(event, _input_device):
		return
	if _input_device != null:
		_input_device.process_input_event(event)
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			match key_ev.keycode:
				KEY_1:
					pixel_scale = PixelScaleChoice.SCALE_1X
				KEY_2:
					pixel_scale = PixelScaleChoice.SCALE_2X
				KEY_3:
					pixel_scale = PixelScaleChoice.SCALE_3X
				KEY_4:
					pixel_scale = PixelScaleChoice.SCALE_4X
				KEY_5:
					pixel_scale = PixelScaleChoice.SCALE_6X
				KEY_6:
					pixel_scale = PixelScaleChoice.SCALE_8X
				KEY_TAB:
					if _hud_layer != null:
						_hud_layer.visible = not _hud_layer.visible


func _ensure_diorama_collisions() -> void:
	if _diorama_root == null:
		return
	_apply_collisions_recursive(_diorama_root)


func _apply_collisions_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_inst: MeshInstance3D = node as MeshInstance3D
		if _should_mesh_have_collision(mesh_inst):
			var has_body: bool = false
			for ch: Node in mesh_inst.get_children():
				if ch is StaticBody3D:
					has_body = true
					break
			if not has_body and mesh_inst.mesh != null:
				mesh_inst.create_trimesh_collision()
			for ch: Node in mesh_inst.get_children():
				if ch is StaticBody3D:
					for shape_node: Node in ch.get_children():
						if shape_node is CollisionShape3D and shape_node.shape is ConcavePolygonShape3D:
							(shape_node.shape as ConcavePolygonShape3D).backface_collision = true
	for child: Node in node.get_children():
		_apply_collisions_recursive(child)


func _should_mesh_have_collision(mesh_inst: MeshInstance3D) -> bool:
	var n: String = mesh_inst.name
	if replace_diorama_trees_with_forest and _is_diorama_tree_name(n):
		return false
	if not collide_with_foliage_bushes:
		if n.begins_with("VL_Bush") or n.begins_with("VL_Fern") or n.begins_with("VL_Flowers"):
			return false
	return true


func _is_diorama_tree_name(node_name: String) -> bool:
	return (
		node_name.begins_with("VL_Tree_")
		or node_name.begins_with("VL_Olive_")
		or node_name.begins_with("VL_Cypress_")
		or node_name.begins_with("VL_Sakura_")
	)


func _setup_forest_vegetation_materials() -> void:
	if _wind_controller == null:
		_wind_controller = WindControllerCore.new()
		_wind_controller.set_level_index(int(wind_level))
	if _grass_mat == null:
		_grass_mat = load(GRASS_MAT_PATH) as ShaderMaterial
	RenderingServer.global_shader_parameter_set("terrain_splat_enabled", 0.0)


func _sync_vegetation_settings() -> void:
	if _grass_mat != null:
		_grass_mat.set_shader_parameter("grass_color", grass_color)
	if _ground_mat != null:
		_ground_mat.set_shader_parameter("ground_color", ground_color)


func _apply_forest_ground_material() -> void:
	if _diorama_root == null:
		return
	var terrain_mesh := _diorama_root.find_child("Village_Terrain*", true, false) as MeshInstance3D
	if terrain_mesh == null:
		return
	if not apply_forest_ground_shader:
		terrain_mesh.material_override = null
		return
	if _ground_mat == null:
		_ground_mat = ShaderMaterial.new()
		_ground_mat.shader = GROUND_SHADER
		_ground_mat.set_shader_parameter("outline_mask", 1.0)
		_ground_mat.set_shader_parameter("u_dry_enabled", false)
	_ground_mat.set_shader_parameter("ground_color", ground_color)
	terrain_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain_mesh.material_override = _ground_mat


func _populate_grass_on_terrain() -> void:
	if _diorama_root == null or _world == null:
		return
	var terrain_mesh := _diorama_root.find_child("Village_Terrain*", true, false) as MeshInstance3D
	if terrain_mesh == null or terrain_mesh.mesh == null:
		return
	var grass_node := _world.get_node_or_null("MultiMeshGrass") as MultiMeshInstance3D
	if grass_node == null:
		grass_node = MultiMeshInstance3D.new()
		grass_node.name = "MultiMeshGrass"
		grass_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grass_node.lod_bias = 0.001
		_world.add_child(grass_node)
	grass_node.transform = Transform3D.IDENTITY
	if _grass_mat != null:
		grass_node.material_override = _grass_mat

	var terrain_xform: Transform3D = _compute_transform_in_world(terrain_mesh)
	var faces: PackedVector3Array = terrain_mesh.mesh.get_faces()
	if faces.size() < 3:
		return

	var cell_size: float = 2.0
	var spatial_tris: Dictionary = {}
	var min_x: float = INF
	var max_x: float = -INF
	var min_z: float = INF
	var max_z: float = -INF

	var tri_count: int = faces.size() / 3
	var world_tris: Array[PackedVector3Array] = []
	world_tris.resize(tri_count)
	for t: int in range(tri_count):
		var v0: Vector3 = terrain_xform * faces[t * 3]
		var v1: Vector3 = terrain_xform * faces[t * 3 + 1]
		var v2: Vector3 = terrain_xform * faces[t * 3 + 2]
		world_tris[t] = PackedVector3Array([v0, v1, v2])
		var t_min_x: float = minf(v0.x, minf(v1.x, v2.x))
		var t_max_x: float = maxf(v0.x, maxf(v1.x, v2.x))
		var t_min_z: float = minf(v0.z, minf(v1.z, v2.z))
		var t_max_z: float = maxf(v0.z, maxf(v1.z, v2.z))
		min_x = minf(min_x, t_min_x)
		max_x = maxf(max_x, t_max_x)
		min_z = minf(min_z, t_min_z)
		max_z = maxf(max_z, t_max_z)
		var cx0: int = int(floorf(t_min_x / cell_size))
		var cx1: int = int(floorf(t_max_x / cell_size))
		var cz0: int = int(floorf(t_min_z / cell_size))
		var cz1: int = int(floorf(t_max_z / cell_size))
		for cx: int in range(cx0, cx1 + 1):
			for cz: int in range(cz0, cz1 + 1):
				var key := Vector2i(cx, cz)
				if not spatial_tris.has(key):
					spatial_tris[key] = []
				(spatial_tris[key] as Array).append(t)

	var exclusion_boxes: Array[Rect2] = _collect_grass_exclusion_rects()
	var cobble_tris: Array[PackedVector3Array] = _collect_cobble_triangles()
	var step: float = maxf(0.35, grass_spacing)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1102026

	var transforms: Array[Transform3D] = []
	var x: float = min_x + step * 0.5
	while x <= max_x - step * 0.5:
		var z: float = min_z + step * 0.5
		while z <= max_z - step * 0.5:
			var px: float = x + rng.randf_range(-step * 0.35, step * 0.35)
			var pz: float = z + rng.randf_range(-step * 0.35, step * 0.35)
			if not _is_point_excluded(px, pz, exclusion_boxes):
				var key := Vector2i(int(floorf(px / cell_size)), int(floorf(pz / cell_size)))
				if spatial_tris.has(key):
					var hit_y: float = _raycast_triangles_y(px, pz, spatial_tris[key] as Array, world_tris)
					if not is_nan(hit_y) and not _point_hits_triangles(px, pz, cobble_tris):
						var s: float = rng.randf_range(1.25, 1.70)
						var xf := Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), Vector3(px, hit_y, pz))
						transforms.append(xf)
			z += step
		x += step

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = GRASS_PLANE_MESH
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	grass_node.multimesh = mm


func _collect_grass_exclusion_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var prefixes: Array[String] = ["VL_MainHouse", "VL_BackMansard", "VL_LeftTower", "VL_RightWing", "VL_Well"]
	for prefix: String in prefixes:
		var node := _diorama_root.find_child(prefix + "*", true, false) as MeshInstance3D
		if node != null and node.mesh != null:
			var xform: Transform3D = _compute_transform_in_world(node)
			var aabb: AABB = xform * node.get_aabb()
			rects.append(Rect2(aabb.position.x - 0.35, aabb.position.z - 0.35, aabb.size.x + 0.7, aabb.size.z + 0.7))
	return rects


func _collect_cobble_triangles() -> Array[PackedVector3Array]:
	var result: Array[PackedVector3Array] = []
	var cobble := _diorama_root.find_child("Village_CobblePath*", true, false) as MeshInstance3D
	if cobble == null or cobble.mesh == null:
		return result
	var xform: Transform3D = _compute_transform_in_world(cobble)
	var faces: PackedVector3Array = cobble.mesh.get_faces()
	var count: int = faces.size() / 3
	for t: int in range(count):
		result.append(PackedVector3Array([xform * faces[t * 3], xform * faces[t * 3 + 1], xform * faces[t * 3 + 2]]))
	return result


func _is_point_excluded(px: float, pz: float, rects: Array[Rect2]) -> bool:
	var pt := Vector2(px, pz)
	for r: Rect2 in rects:
		if r.has_point(pt):
			return true
	return false


func _raycast_triangles_y(px: float, pz: float, indices: Array, world_tris: Array[PackedVector3Array]) -> float:
	var origin := Vector3(px, 40.0, pz)
	var dir := Vector3.DOWN
	var best_y: float = -INF
	for idx_var: Variant in indices:
		var tri: PackedVector3Array = world_tris[int(idx_var)]
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin, dir, tri[0], tri[1], tri[2])
		if hit is Vector3:
			var hy: float = (hit as Vector3).y
			if hy > best_y:
				best_y = hy
	return NAN if best_y == -INF else best_y


func _point_hits_triangles(px: float, pz: float, tris: Array[PackedVector3Array]) -> bool:
	if tris.is_empty():
		return false
	var origin := Vector3(px, 40.0, pz)
	var dir := Vector3.DOWN
	for tri: PackedVector3Array in tris:
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin, dir, tri[0], tri[1], tri[2])
		if hit is Vector3:
			return true
	return false


func _sync_wind_shader() -> void:
	if _wind_controller == null:
		return
	RenderingServer.global_shader_parameter_set("wind_strength", _wind_controller.get_current_strength())


func _sync_grass_shockwave(pos: Vector3, radius: float, strength: float) -> void:
	if _grass_mat != null:
		_grass_mat.set_shader_parameter("u_shockwave_pos", pos)
		_grass_mat.set_shader_parameter("u_shockwave_radius", radius)
		_grass_mat.set_shader_parameter("u_shockwave_strength", strength)


func _replace_diorama_trees_with_forest() -> void:
	if _diorama_root == null or _world == null:
		return
	if _forest_trees_container == null:
		_forest_trees_container = _world.get_node_or_null("DioramaForestTrees") as Node3D
		if _forest_trees_container == null:
			_forest_trees_container = Node3D.new()
			_forest_trees_container.name = "DioramaForestTrees"
			_world.add_child(_forest_trees_container)

	for existing: Node in _forest_trees_container.get_children():
		_forest_trees_container.remove_child(existing)
		existing.queue_free()

	var tree_nodes: Array[Node3D] = []
	_collect_diorama_tree_nodes(_diorama_root, tree_nodes)
	for tree_node: Node3D in tree_nodes:
		if not replace_diorama_trees_with_forest:
			tree_node.visible = true
			continue
		var world_xform: Transform3D = _compute_tree_world_transform(tree_node)
		tree_node.visible = false
		_disable_collisions_recursive(tree_node)
		var packed: PackedScene = OAK_TREE_SCENE
		if tree_node.name.begins_with("VL_Sakura_"):
			packed = SAKURA_TREE_SCENE
		elif tree_node.name.contains("Big"):
			packed = BROAD_TREE_SCENE
		var forest_tree := packed.instantiate() as Node3D
		if forest_tree == null:
			continue
		forest_tree.name = "Forest_%s" % tree_node.name
		forest_tree.transform = world_xform
		_forest_trees_container.add_child(forest_tree)


func _compute_tree_world_transform(tree_node: Node3D) -> Transform3D:
	var mesh_inst: MeshInstance3D = tree_node as MeshInstance3D if tree_node is MeshInstance3D else _find_first_mesh_instance(tree_node)
	if mesh_inst != null:
		var mesh_world_xform: Transform3D = _compute_transform_in_world(mesh_inst)
		var aabb: AABB = mesh_inst.get_aabb()
		if aabb.size.length_squared() > 0.0001:
			var local_base := Vector3(aabb.get_center().x, aabb.position.y, aabb.get_center().z)
			mesh_world_xform.origin = mesh_world_xform * local_base
		return mesh_world_xform
	return _compute_transform_in_world(tree_node)


func _find_first_mesh_instance(node: Node) -> MeshInstance3D:
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			return child as MeshInstance3D
		var nested: MeshInstance3D = _find_first_mesh_instance(child)
		if nested != null:
			return nested
	return null


func _collect_diorama_tree_nodes(node: Node, out: Array[Node3D]) -> void:
	if node is Node3D and _is_diorama_tree_name(node.name):
		out.append(node as Node3D)
		return
	for child: Node in node.get_children():
		_collect_diorama_tree_nodes(child, out)


func _compute_transform_in_world(node: Node3D) -> Transform3D:
	var xform: Transform3D = node.transform
	var cur: Node = node.get_parent()
	while cur != null and cur != _world:
		if cur is Node3D:
			xform = (cur as Node3D).transform * xform
		cur = cur.get_parent()
	return xform


func _disable_collisions_recursive(node: Node) -> void:
	if node is CollisionShape3D:
		(node as CollisionShape3D).disabled = true
	for child: Node in node.get_children():
		_disable_collisions_recursive(child)


func _setup_player() -> void:
	if _player == null:
		return
	_player.setup(null, 1.4, 0.35)
	_player.enable_auto_physics_step(true)


func _setup_camera() -> void:
	if _camera_adapter == null:
		_camera_adapter = GodotFollowCameraAdapter.new()
		_camera_adapter.name = "FollowCameraAdapter"
		if _world != null:
			_world.add_child(_camera_adapter)
		else:
			add_child(_camera_adapter)
	_camera_adapter.camera_profile = preload("res://assets/resources/camera/global_camera_profile.tres")
	_camera_adapter.preset = PlayerSessionCore.get_active_camera_preset() as FollowCameraConfig.Preset
	_camera_adapter.setup(_player, _camera)
	_camera_core = _camera_adapter.get_camera_core()
	if _player != null:
		var p_pos: Vector3 = _player.global_position if is_inside_tree() else _player.position
		_camera_adapter.snap_to_target(p_pos)


func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "DioramaHudLayer"
	_hud_layer.layer = 10
	add_child(_hud_layer)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	_hud_layer.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	_perf_label = Label.new()
	_perf_label.name = "PerfLabel"
	_perf_label.text = "Village Diorama | Durazno"
	_perf_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.88))
	_perf_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	_perf_label.add_theme_constant_override("shadow_offset_x", 1)
	_perf_label.add_theme_constant_override("shadow_offset_y", 1)
	vbox.add_child(_perf_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)

	_footer_label = Label.new()
	_footer_label.name = "FooterLabel"
	_footer_label.text = "[WASD/Stick] Mover | [Espacio/(A)] Saltar | [J/(X)] Atacar | [1-6] Pixelado | [ESC/Start] Pausa | [TAB] HUD"
	_footer_label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.96))
	_footer_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_footer_label.add_theme_constant_override("shadow_offset_x", 1)
	_footer_label.add_theme_constant_override("shadow_offset_y", 1)
	vbox.add_child(_footer_label)


func _setup_bootstrap() -> void:
	_inventory_core = InventoryCore.new()
	_inventory_core.add_item(LootDropConfig.CATEGORY_MAGICITE, "Fire", 2)
	_inventory_core.add_item(LootDropConfig.CATEGORY_MAGICITE, "Blizzard", 2)
	_inventory_core.add_item(LootDropConfig.CATEGORY_MAGICITE, "Thunder", 2)
	_inventory_core.add_item(LootDropConfig.CATEGORY_MAGICITE, "Cure", 2)

	_bootstrap_gameplay = GodotLevelGameplayBootstrap.new()
	_bootstrap_gameplay.name = "LevelGameplayBootstrap"
	add_child(_bootstrap_gameplay)
	_bootstrap_gameplay.setup(
		self,
		_player,
		_camera_adapter,
		null,
		_inventory_core,
		_hud_layer,
		{
			"allow_party": true,
			"spawn_ally_in_scene": true,
			"allow_magic": true,
			"return_scene_path": PlayerSessionCore.SCENE_HUB,
			"allow_camera_shortcuts": true,
			"allow_sun_control": true,
			"allow_colorimetry_shortcuts": true,
		}
	)
	_bootstrap_gameplay.pause_state_changed.connect(_on_pause_state_changed)
	_bootstrap_gameplay.colorimetry_preset_changed.connect(_on_colorimetry_preset_changed)
	_bootstrap_gameplay.apply_player_preferences(_player)


func _on_colorimetry_preset_changed(preset_data: Dictionary) -> void:
	if preset_data.is_empty():
		return
	ground_color = preset_data.get("ground_color", ground_color)
	grass_color = preset_data.get("grass_color", grass_color)


func _on_pause_state_changed(open_now: bool) -> void:
	_is_paused = open_now
	if _player != null:
		_player.enable_auto_physics_step(not open_now)


func _setup_return_portal() -> void:
	if _return_portal != null:
		_return_portal.target_scene_path = PlayerSessionCore.SCENE_HUB


func _apply_pixel_scale(scale_val: int) -> void:
	if _subviewport_container != null:
		_subviewport_container.stretch_shrink = maxi(1, scale_val)


func get_diorama_root() -> Node3D:
	return _diorama_root


func get_player() -> GodotPlayerController:
	return _player


func get_camera_adapter() -> GodotFollowCameraAdapter:
	return _camera_adapter


func trigger_impact_effects(pos: Vector3, stacked_count: int) -> void:
	_shockwave_pos = pos
	_shockwave_radius = 0.0
	_shockwave_duration = 0.35
	_shockwave_timer = _shockwave_duration
	_shockwave_max_radius = 5.5 + (stacked_count - 1) * 1.5


func get_forest_trees_container() -> Node3D:
	return _forest_trees_container


func get_wind_controller() -> WindControllerCore:
	return _wind_controller


func get_gameplay_bootstrap() -> GodotLevelGameplayBootstrap:
	return _bootstrap_gameplay
