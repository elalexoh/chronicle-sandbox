@tool
class_name TerrainFoliageManager
extends Node3D
## Adaptador @tool para pintar, almacenar y re-proyectar follaje en MultiMeshInstance3D por chunks XZ.

const GROUP_NAME: String = "terrain_foliage_manager"
const SHADER_PATH: String = "res://src/shaders/terrain/grass_foliage_nds.gdshader"

@export_group("Chunks y Visibilidad")
@export_range(4.0, 64.0, 2.0) var chunk_size_m: float = TerrainBrushConfig.DEFAULT_FOLIAGE_CHUNK_SIZE
@export_range(128, 8192, 128) var max_instances_per_chunk: int = TerrainBrushConfig.MAX_INSTANCES_PER_CHUNK
@export_range(10.0, 200.0, 2.0) var visibility_range_end: float = 64.0:
	set(value):
		visibility_range_end = value
		_refresh_all_visibility_ranges()

@export_range(1.0, 40.0, 1.0) var visibility_range_fade: float = 12.0:
	set(value):
		visibility_range_fade = value
		_refresh_all_visibility_ranges()

@export_file("*.tres") var foliage_data_path: String = "res://assets/resources/terrain/default_foliage_data.tres"

@export_group("Mallas y Shaders")
@export var cross_quad_mesh: Mesh = null
@export var billboard_mesh: Mesh = null
@export var foliage_shader: Shader = null

@export_group("Variación Voronoi")
@export var voronoi_enabled: bool = true:
	set(value):
		voronoi_enabled = value
		_sync_voronoi_to_materials()
@export_range(0.02, 2.0, 0.02) var voronoi_scale: float = 0.22:
	set(value):
		voronoi_scale = value
		_sync_voronoi_to_materials()
@export_range(0.0, 1.0, 0.02) var voronoi_strength: float = 0.38:
	set(value):
		voronoi_strength = value
		_sync_voronoi_to_materials()
@export_range(0.0, 1.0, 0.02) var voronoi_smoothness: float = 0.65:
	set(value):
		voronoi_smoothness = value
		_sync_voronoi_to_materials()
@export var voronoi_tint_a: Color = Color(0.075, 0.56, 0.16, 1.0):
	set(value):
		voronoi_tint_a = value
		_sync_voronoi_to_materials()
@export var voronoi_tint_b: Color = Color(0.17, 0.77, 0.22, 1.0):
	set(value):
		voronoi_tint_b = value
		_sync_voronoi_to_materials()
@export_range(0.0, 12.0, 1.0) var voronoi_quantize_steps: float = 0.0:
	set(value):
		voronoi_quantize_steps = value
		_sync_voronoi_to_materials()

var _chunk_transforms: Dictionary = {} # String ("cx,cz|preset_id") -> Array[Transform3D]
var _chunk_nodes: Dictionary = {}      # String -> MultiMeshInstance3D
var _preset_materials: Dictionary = {} # preset_id -> ShaderMaterial
var _stroke_seed: int = 1


func _enter_tree() -> void:
	if not is_in_group(GROUP_NAME):
		add_to_group(GROUP_NAME)


func _ready() -> void:
	_ensure_default_meshes_and_shader()
	load_foliage_data()


func _ensure_default_meshes_and_shader() -> void:
	if foliage_shader == null and ResourceLoader.exists(SHADER_PATH):
		var sh: Resource = ResourceLoader.load(SHADER_PATH)
		if sh is Shader:
			foliage_shader = sh as Shader
	if cross_quad_mesh == null:
		cross_quad_mesh = _build_cross_quad_mesh()
	if billboard_mesh == null:
		billboard_mesh = _build_billboard_mesh()


func make_chunk_key(coord: Vector2i, preset_id: String) -> String:
	return "%d,%d|%s" % [coord.x, coord.y, preset_id]


func parse_chunk_key(key: String) -> Dictionary:
	var parts: PackedStringArray = key.split("|")
	if parts.size() != 2:
		return { "coord": Vector2i.ZERO, "preset_id": "green_grass" }
	var xy: PackedStringArray = parts[0].split(",")
	var coord := Vector2i(int(xy[0]), int(xy[1])) if xy.size() == 2 else Vector2i.ZERO
	return { "coord": coord, "preset_id": parts[1] }


func get_chunk_transforms_by_key(key: String) -> Array[Transform3D]:
	var typed: Array[Transform3D] = []
	if _chunk_transforms.has(key):
		var raw: Array = _chunk_transforms[key]
		for t: Variant in raw:
			if t is Transform3D:
				typed.append(t as Transform3D)
	return typed


func set_chunk_transforms_by_key(key: String, transforms: Array[Transform3D]) -> void:
	var clamped: Array[Transform3D] = []
	var limit: int = mini(transforms.size(), max_instances_per_chunk)
	for i: int in range(limit):
		clamped.append(transforms[i])
	if clamped.is_empty():
		_chunk_transforms.erase(key)
		_remove_chunk_node(key)
		return
	_chunk_transforms[key] = clamped
	_sync_chunk_multimesh(key, clamped)


func paint_foliage_dab(
	hit_pos: Vector3,
	preset_id: String,
	radius: float,
	spacing: float,
	align_strength: float,
	min_up_dot: float,
	sampler: Callable
) -> Array[String]:
	_ensure_default_meshes_and_shader()
	_stroke_seed += 1
	var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(preset_id)
	var min_scale: float = float(preset.get("min_scale", 0.75))
	var max_scale: float = float(preset.get("max_scale", 1.25))

	var center_xz := Vector2(hit_pos.x, hit_pos.z)
	var candidates: Array[Vector2] = FoliageBrushCore.generate_candidate_offsets(center_xz, radius, spacing, _stroke_seed)
	if candidates.is_empty():
		return []

	var existing_positions: PackedVector3Array = _gather_positions_near(center_xz, radius + spacing, preset_id)
	var valid_xz: Array[Vector2] = FoliageBrushCore.filter_non_overlapping_points(candidates, existing_positions, spacing)
	if valid_xz.is_empty():
		return []

	var rng := RandomNumberGenerator.new()
	rng.seed = _stroke_seed * 31 + 7
	var modified_keys: Dictionary = {}

	var inv_xform: Transform3D = global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY

	for pt_xz: Vector2 in valid_xz:
		var hit: Dictionary = sampler.call(pt_xz, hit_pos.y)
		if not bool(hit.get("hit", false)):
			continue
		var pos_world: Vector3 = hit.get("position", Vector3.ZERO)
		var norm_world: Vector3 = hit.get("normal", Vector3.UP)
		if not FoliageBrushCore.is_slope_valid(norm_world, min_up_dot):
			continue

		var pos: Vector3 = inv_xform * pos_world
		var norm: Vector3 = (inv_xform.basis * norm_world).normalized()
		var coord: Vector2i = TerrainBrushCore.world_to_chunk_coord(pt_xz, chunk_size_m)
		var key: String = make_chunk_key(coord, preset_id)
		var list: Array[Transform3D] = get_chunk_transforms_by_key(key)
		if list.size() >= max_instances_per_chunk:
			continue

		var yaw: float = rng.randf_range(0.0, TAU)
		var sc: float = rng.randf_range(min_scale, max_scale)
		var xform: Transform3D = FoliageBrushCore.compute_instance_transform(pos, norm, align_strength, yaw, sc)
		list.append(xform)
		_chunk_transforms[key] = list
		modified_keys[key] = true

	var result_keys: Array[String] = []
	for k: Variant in modified_keys.keys():
		var key_str: String = str(k)
		_sync_chunk_multimesh(key_str, get_chunk_transforms_by_key(key_str))
		result_keys.append(key_str)
	return result_keys


func erase_foliage_dab(hit_pos: Vector3, radius: float, preset_filter: String = "") -> Array[String]:
	var local_hit: Vector3 = (global_transform.affine_inverse() * hit_pos) if is_inside_tree() else hit_pos
	var center_xz := Vector2(hit_pos.x, hit_pos.z)
	var coords: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(center_xz, radius, chunk_size_m)
	var preset_ids: Array[String] = [preset_filter] if not preset_filter.is_empty() else TerrainBrushConfig.get_foliage_preset_ids()
	var modified_keys: Array[String] = []

	for coord: Vector2i in coords:
		for pid: String in preset_ids:
			var key: String = make_chunk_key(coord, pid)
			if not _chunk_transforms.has(key):
				continue
			var list: Array[Transform3D] = get_chunk_transforms_by_key(key)
			var erase_indices: PackedInt32Array = FoliageBrushCore.filter_erase_indices(list, local_hit, radius)
			if erase_indices.is_empty():
				continue
			for idx: int in range(erase_indices.size() - 1, -1, -1):
				list.remove_at(erase_indices[idx])
			set_chunk_transforms_by_key(key, list)
			modified_keys.append(key)
	return modified_keys


func clear_all_foliage() -> Dictionary:
	var before_map: Dictionary = _chunk_transforms.duplicate(true)
	var keys: Array = _chunk_transforms.keys().duplicate()
	for k: Variant in keys:
		set_chunk_transforms_by_key(str(k), [])
	return before_map


func reproject_with_sampler(sampler: Callable) -> int:
	var updated_count: int = 0
	var keys: Array = _chunk_transforms.keys().duplicate()
	for k: Variant in keys:
		var key_str: String = str(k)
		var meta: Dictionary = parse_chunk_key(key_str)
		var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(str(meta["preset_id"]))
		var align_strength: float = float(preset.get("normal_align", TerrainBrushConfig.DEFAULT_NORMAL_ALIGN))
		var list: Array[Transform3D] = get_chunk_transforms_by_key(key_str)
		var next_list: Array[Transform3D] = []
		for xform: Transform3D in list:
			var pt_xz := Vector2(xform.origin.x, xform.origin.z)
			var hit: Dictionary = sampler.call(pt_xz, xform.origin.y)
			if bool(hit.get("hit", false)):
				var new_pos: Vector3 = hit.get("position", xform.origin)
				var new_norm: Vector3 = hit.get("normal", Vector3.UP)
				var sc: float = xform.basis.get_scale().x
				var yaw: float = xform.basis.get_euler().y
				next_list.append(FoliageBrushCore.compute_instance_transform(new_pos, new_norm, align_strength, yaw, sc))
				updated_count += 1
			else:
				next_list.append(xform)
		set_chunk_transforms_by_key(key_str, next_list)
	return updated_count


func save_foliage_data() -> Error:
	if foliage_data_path.is_empty():
		return ERR_INVALID_PARAMETER
	var global_path: String = ProjectSettings.globalize_path(foliage_data_path)
	var dir_path: String = global_path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir_path):
		var mk_err: Error = DirAccess.make_dir_recursive_absolute(dir_path)
		if mk_err != OK:
			return mk_err
	var data := FoliageChunkData.new()
	data.entries = _chunk_transforms.duplicate(true)
	return ResourceSaver.save(data, foliage_data_path)


func load_foliage_data() -> void:
	if foliage_data_path.is_empty() or not ResourceLoader.exists(foliage_data_path):
		return
	var res: Resource = ResourceLoader.load(foliage_data_path)
	if res is FoliageChunkData:
		var data := res as FoliageChunkData
		_chunk_transforms.clear()
		for k: Variant in data.entries.keys():
			var key_str: String = str(k)
			var raw: Variant = data.entries[k]
			if raw is Array:
				var typed: Array[Transform3D] = []
				for t: Variant in (raw as Array):
					if t is Transform3D:
						typed.append(t as Transform3D)
				set_chunk_transforms_by_key(key_str, typed)


func _gather_positions_near(center_xz: Vector2, radius: float, preset_id: String) -> PackedVector3Array:
	var coords: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(center_xz, radius, chunk_size_m)
	var positions := PackedVector3Array()
	for coord: Vector2i in coords:
		var key: String = make_chunk_key(coord, preset_id)
		if not _chunk_transforms.has(key):
			continue
		var list: Array[Transform3D] = get_chunk_transforms_by_key(key)
		for xform: Transform3D in list:
			positions.append(xform.origin)
	return positions


func _sync_chunk_multimesh(key: String, transforms: Array[Transform3D]) -> void:
	var meta: Dictionary = parse_chunk_key(key)
	var preset_id: String = str(meta["preset_id"])
	var mm_inst: MultiMeshInstance3D = _get_or_create_chunk_node(key, preset_id)
	mm_inst.material_override = _get_material_for_preset(preset_id)
	var mm: MultiMesh = mm_inst.multimesh
	if mm == null:
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm_inst.multimesh = mm
	mm.mesh = _get_mesh_for_preset(preset_id)
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])


func _get_or_create_chunk_node(key: String, preset_id: String) -> MultiMeshInstance3D:
	if _chunk_nodes.has(key):
		var existing: Variant = _chunk_nodes[key]
		if is_instance_valid(existing):
			return existing as MultiMeshInstance3D
	var node := MultiMeshInstance3D.new()
	node.name = "Foliage_%s" % key.replace(",", "_").replace("|", "_")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = visibility_range_end
	node.visibility_range_end_margin = visibility_range_fade
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	node.material_override = _get_material_for_preset(preset_id)
	add_child(node)
	_chunk_nodes[key] = node
	return node


func _remove_chunk_node(key: String) -> void:
	if _chunk_nodes.has(key):
		var node: Variant = _chunk_nodes[key]
		_chunk_nodes.erase(key)
		if is_instance_valid(node):
			(node as Node).queue_free()


func _refresh_all_visibility_ranges() -> void:
	for k: Variant in _chunk_nodes.keys():
		var node: Variant = _chunk_nodes[k]
		if is_instance_valid(node):
			var mm_inst := node as MultiMeshInstance3D
			mm_inst.visibility_range_end = visibility_range_end
			mm_inst.visibility_range_end_margin = visibility_range_fade


func _get_mesh_for_preset(preset_id: String) -> Mesh:
	_ensure_default_meshes_and_shader()
	var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(preset_id)
	var mode: int = int(preset.get("mesh_mode", TerrainBrushConfig.FoliageMeshMode.CROSS_QUAD))
	return billboard_mesh if mode == TerrainBrushConfig.FoliageMeshMode.BILLBOARD else cross_quad_mesh


func _get_material_for_preset(preset_id: String) -> ShaderMaterial:
	if _preset_materials.has(preset_id):
		return _preset_materials[preset_id] as ShaderMaterial
	_ensure_default_meshes_and_shader()
	var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(preset_id)
	var mat := ShaderMaterial.new()
	if foliage_shader != null:
		mat.shader = foliage_shader
	var is_bb: bool = int(preset.get("mesh_mode", 0)) == TerrainBrushConfig.FoliageMeshMode.BILLBOARD
	mat.set_shader_parameter(&"is_billboard", is_bb)
	mat.set_shader_parameter(&"base_color", preset.get("base_color", Color(0.085, 0.58, 0.18)))
	mat.set_shader_parameter(&"tip_color", preset.get("tip_color", Color(0.12, 0.74, 0.24)))
	mat.set_shader_parameter(&"distance_fade_start", maxf(visibility_range_end - visibility_range_fade, 4.0))
	mat.set_shader_parameter(&"distance_fade_end", visibility_range_end)

	var alpha_path: String = str(preset.get("alpha_texture_path", ""))
	if not alpha_path.is_empty() and ResourceLoader.exists(alpha_path):
		var tex: Resource = ResourceLoader.load(alpha_path)
		if tex is Texture2D:
			mat.set_shader_parameter(&"grass_alpha", tex as Texture2D)
			mat.set_shader_parameter(&"use_alpha_texture", true)

	_apply_voronoi_params(mat)
	_preset_materials[preset_id] = mat
	return mat


func _sync_voronoi_to_materials() -> void:
	for k: Variant in _preset_materials.keys():
		var mat: Variant = _preset_materials[k]
		if mat is ShaderMaterial:
			_apply_voronoi_params(mat as ShaderMaterial)


func _apply_voronoi_params(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter(&"voronoi_enabled", voronoi_enabled)
	mat.set_shader_parameter(&"voronoi_scale", voronoi_scale)
	mat.set_shader_parameter(&"voronoi_strength", voronoi_strength)
	mat.set_shader_parameter(&"voronoi_smoothness", voronoi_smoothness)
	mat.set_shader_parameter(&"voronoi_tint_a", voronoi_tint_a)
	mat.set_shader_parameter(&"voronoi_tint_b", voronoi_tint_b)
	mat.set_shader_parameter(&"voronoi_quantize_steps", voronoi_quantize_steps)


static func _build_cross_quad_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw: float = 0.28
	var h: float = 0.48
	var angles: Array[float] = [0.0, PI * 0.5]
	for ang: float in angles:
		var rot := Basis(Vector3.UP, ang)
		var v0 := rot * Vector3(-hw, 0.0, 0.0)
		var v1 := rot * Vector3(hw, 0.0, 0.0)
		var v2 := rot * Vector3(hw, h, 0.0)
		var v3 := rot * Vector3(-hw, h, 0.0)
		var n := rot * Vector3.BACK
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v1)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v3)
	return st.commit()


static func _build_billboard_mesh() -> QuadMesh:
	var qm := QuadMesh.new()
	qm.size = Vector2(0.85, 0.75)
	qm.center_offset = Vector3(0.0, 0.375, 0.0)
	return qm
