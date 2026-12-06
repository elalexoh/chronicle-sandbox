@tool
class_name TerrainFoliageManager
extends Node3D
## Adaptador @tool para pintar, almacenar y re-proyectar follaje en MultiMeshInstance3D por chunks XZ.

const GROUP_NAME: String = "terrain_foliage_manager"
const SHADER_PATH: String = "res://src/shaders/terrain/grass_foliage_nds.gdshader"
const LEGACY_SHADER_PATH: String = "res://src/shaders/terrain/grass_foliage_nds_legacy.gdshader"
const FOREST_GRASS_MESH_PATH: String = "res://assets/models/forest/grass_plane_mesh.res"
const TerrainColorPresetCoreScript := preload("res://src/core/terrain/terrain_color_preset_core.gd")
const TerrainColorPresetScript := preload("res://src/adapters/terrain/terrain_color_preset.gd")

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
@export var legacy_foliage_shader: Shader = null

@export_group("Presets de Colorimetría")
@export var color_preset: TerrainColorPreset = null:
	set(value):
		color_preset = value
		if color_preset != null:
			apply_color_preset(color_preset)
@export var preset_save_name: String = "custom_preset"
@export_tool_button("Guardar Preset Como... (.tres)", "Save") var save_preset_action: Callable = _on_save_preset_button_pressed
@export_tool_button("Reaplicar Preset", "Reload") var reapply_preset_action: Callable = apply_assigned_color_preset

@export_group("Color General")
@export_range(-0.5, 0.5, 0.01) var global_hue_shift: float = TerrainColorParityCore.DEFAULT_COZY_GLOBAL_HUE:
	set(value):
		global_hue_shift = value
		_sync_voronoi_to_materials()
@export_range(0.0, 2.0, 0.02) var global_saturation: float = TerrainColorParityCore.DEFAULT_COZY_GLOBAL_SATURATION:
	set(value):
		global_saturation = value
		_sync_voronoi_to_materials()

@export_group("Bioma Maestro (Legacy)")
@export var biome_master_enabled: bool = false:
	set(value):
		biome_master_enabled = value
		_refresh_biome_master_palette()
@export var biome_color: Color = TerrainColorParityCore.DEFAULT_BIOME_COLOR:
	set(value):
		biome_color = value
		if is_inside_tree() and Engine.is_editor_hint() and not biome_master_enabled:
			biome_master_enabled = true
		_refresh_biome_master_palette()
@export_range(-0.4, 0.4, 0.01) var biome_tip_value_offset: float = TerrainColorParityCore.DEFAULT_BIOME_TIP_VALUE_OFFSET:
	set(value):
		biome_tip_value_offset = value
		_refresh_biome_master_palette()
@export_range(-0.2, 0.2, 0.01) var biome_tip_hue_shift: float = TerrainColorParityCore.DEFAULT_BIOME_TIP_HUE_SHIFT:
	set(value):
		biome_tip_hue_shift = value
		_refresh_biome_master_palette()
@export_range(0.2, 1.0, 0.02) var biome_dark_value_scale: float = TerrainColorParityCore.DEFAULT_BIOME_DARK_VALUE_SCALE:
	set(value):
		biome_dark_value_scale = value
		_refresh_biome_master_palette()
@export_range(0.5, 1.5, 0.02) var biome_dark_sat_scale: float = TerrainColorParityCore.DEFAULT_BIOME_DARK_SAT_SCALE:
	set(value):
		biome_dark_sat_scale = value
		_refresh_biome_master_palette()
@export_range(-0.2, 0.2, 0.01) var biome_dark_hue_shift: float = TerrainColorParityCore.DEFAULT_BIOME_DARK_HUE_SHIFT:
	set(value):
		biome_dark_hue_shift = value
		_refresh_biome_master_palette()
@export_range(1.0, 1.8, 0.02) var biome_bright_value_scale: float = TerrainColorParityCore.DEFAULT_BIOME_BRIGHT_VALUE_SCALE:
	set(value):
		biome_bright_value_scale = value
		_refresh_biome_master_palette()
@export_range(0.5, 1.5, 0.02) var biome_bright_sat_scale: float = TerrainColorParityCore.DEFAULT_BIOME_BRIGHT_SAT_SCALE:
	set(value):
		biome_bright_sat_scale = value
		_refresh_biome_master_palette()
@export_range(-0.2, 0.2, 0.01) var biome_bright_hue_shift: float = TerrainColorParityCore.DEFAULT_BIOME_BRIGHT_HUE_SHIFT:
	set(value):
		biome_bright_hue_shift = value
		_refresh_biome_master_palette()

@export_group("Variación Voronoi")
@export var voronoi_enabled: bool = true:
	set(value):
		voronoi_enabled = value
		_sync_voronoi_to_materials()
@export var grass_base_color: Color = Color(0.30, 0.39, 0.30, 1.0):
	set(value):
		grass_base_color = value
		_sync_voronoi_to_materials()
@export var grass_tip_color: Color = Color(0.34, 0.43, 0.32, 1.0):
	set(value):
		grass_tip_color = value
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
@export var voronoi_tint_a: Color = Color(0.26, 0.34, 0.27, 1.0):
	set(value):
		voronoi_tint_a = value
		_sync_voronoi_to_materials()
@export var voronoi_tint_b: Color = Color(0.35, 0.43, 0.32, 1.0):
	set(value):
		voronoi_tint_b = value
		_sync_voronoi_to_materials()
@export_range(0.0, 12.0, 1.0) var voronoi_quantize_steps: float = 0.0:
	set(value):
		voronoi_quantize_steps = value
		_sync_voronoi_to_materials()

@export_group("Influencia de Pasto Seco")
@export_enum("green_grass", "dry_grass", "tall_billboard") var active_ground_sync_preset: String = "green_grass":
	set(value):
		active_ground_sync_preset = value
		_notify_splat_managers_parity()
@export var dry_grass_color: Color = Color(0.50, 0.46, 0.34, 1.0):
	set(value):
		dry_grass_color = value
		_sync_voronoi_to_materials()
@export var apply_muted_palette_now: bool = false:
	set(value):
		if value:
			voronoi_tint_a = Color(0.26, 0.34, 0.27, 1.0)
			voronoi_tint_b = Color(0.35, 0.43, 0.32, 1.0)
			dry_grass_color = Color(0.50, 0.46, 0.34, 1.0)
			_sync_voronoi_to_materials()
		apply_muted_palette_now = false
@export_range(0.0, 1.0, 0.05) var dry_influence_strength: float = 1.0:
	set(value):
		dry_influence_strength = value
		_sync_voronoi_to_materials()
@export_range(0.05, 1.0, 0.05) var dry_edge_softness: float = 0.45:
	set(value):
		dry_edge_softness = value
		_sync_voronoi_to_materials()
@export_range(0.0, 1.0, 0.02) var flower_height_offset: float = 0.38

@export_group("Estilo Cozy Toon")
@export var cozy_toon_enabled: bool = false:
	set(value):
		cozy_toon_enabled = value
		_sync_voronoi_to_materials()
@export var organic_fbm_enabled: bool = true:
	set(value):
		organic_fbm_enabled = value
		_sync_voronoi_to_materials()
@export_range(0.02, 2.0, 0.02) var cozy_variation_scale: float = TerrainColorParityCore.DEFAULT_COZY_VARIATION_SCALE:
	set(value):
		cozy_variation_scale = value
		_sync_voronoi_to_materials()
@export_range(0.0, 1.0, 0.02) var cozy_variation_strength: float = TerrainColorParityCore.DEFAULT_COZY_VARIATION_STRENGTH:
	set(value):
		cozy_variation_strength = value
		_sync_voronoi_to_materials()
@export var cozy_base_color: Color = TerrainColorParityCore.DEFAULT_COZY_BASE_COLOR:
	set(value):
		cozy_base_color = value
		_sync_voronoi_to_materials()
@export var cozy_tip_color: Color = TerrainColorParityCore.DEFAULT_COZY_TIP_COLOR:
	set(value):
		cozy_tip_color = value
		_sync_voronoi_to_materials()
@export var cozy_tint_a: Color = TerrainColorParityCore.DEFAULT_COZY_TINT_A:
	set(value):
		cozy_tint_a = value
		_sync_voronoi_to_materials()
@export var cozy_tint_b: Color = TerrainColorParityCore.DEFAULT_COZY_TINT_B:
	set(value):
		cozy_tint_b = value
		_sync_voronoi_to_materials()
@export_range(-0.5, 0.5, 0.01) var hue_shift_root: float = TerrainColorParityCore.DEFAULT_COZY_HUE_SHIFT_ROOT:
	set(value):
		hue_shift_root = value
		_sync_voronoi_to_materials()
@export_range(-0.5, 0.5, 0.01) var hue_shift_tip: float = TerrainColorParityCore.DEFAULT_COZY_HUE_SHIFT_TIP:
	set(value):
		hue_shift_tip = value
		_sync_voronoi_to_materials()
@export_range(0.0, 1.0, 0.02) var root_ao_strength: float = TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_STRENGTH:
	set(value):
		root_ao_strength = value
		_sync_voronoi_to_materials()
@export_range(0.05, 1.0, 0.02) var root_ao_height: float = TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_HEIGHT:
	set(value):
		root_ao_height = value
		_sync_voronoi_to_materials()
@export var root_ao_color: Color = TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_COLOR:
	set(value):
		root_ao_color = value
		_sync_voronoi_to_materials()
@export_range(0.0, 1.0, 0.05) var normal_blend_up: float = TerrainColorParityCore.DEFAULT_COZY_NORMAL_BLEND_UP:
	set(value):
		normal_blend_up = value
		_sync_voronoi_to_materials()
@export var backlight_color: Color = TerrainColorParityCore.DEFAULT_COZY_BACKLIGHT_COLOR:
	set(value):
		backlight_color = value
		_sync_voronoi_to_materials()
@export_range(0.0, 2.0, 0.05) var backlight_strength: float = TerrainColorParityCore.DEFAULT_COZY_BACKLIGHT_STRENGTH:
	set(value):
		backlight_strength = value
		_sync_voronoi_to_materials()
@export_range(2.0, 6.0, 1.0) var toon_light_steps: float = TerrainColorParityCore.DEFAULT_COZY_TOON_LIGHT_STEPS:
	set(value):
		toon_light_steps = value
		_sync_voronoi_to_materials()
@export_range(0.01, 0.35, 0.01) var toon_smoothness: float = TerrainColorParityCore.DEFAULT_COZY_TOON_SMOOTHNESS:
	set(value):
		toon_smoothness = value
		_sync_voronoi_to_materials()
@export var toon_shadow_tint: Color = TerrainColorParityCore.DEFAULT_COZY_TOON_SHADOW_TINT:
	set(value):
		toon_shadow_tint = value
		_sync_voronoi_to_materials()
@export var gust_highlight_color: Color = TerrainColorParityCore.DEFAULT_COZY_GUST_HIGHLIGHT_COLOR:
	set(value):
		gust_highlight_color = value
		_sync_voronoi_to_materials()
@export_range(0.0, 1.0, 0.05) var gust_highlight_strength: float = TerrainColorParityCore.DEFAULT_COZY_GUST_HIGHLIGHT_STRENGTH:
	set(value):
		gust_highlight_strength = value
		_sync_voronoi_to_materials()
@export_range(0.01, 0.25, 0.01) var gust_scale: float = TerrainColorParityCore.DEFAULT_COZY_GUST_SCALE:
	set(value):
		gust_scale = value
		_sync_voronoi_to_materials()
@export_range(0.2, 0.9, 0.05) var gust_threshold: float = TerrainColorParityCore.DEFAULT_COZY_GUST_THRESHOLD:
	set(value):
		gust_threshold = value
		_sync_voronoi_to_materials()

var _chunk_transforms: Dictionary = {} # String ("cx,cz|preset_id") -> Array[Transform3D]
var _chunk_nodes: Dictionary = {}      # String -> MultiMeshInstance3D
var _preset_materials: Dictionary = {} # preset_id -> Material
var _preset_meshes: Dictionary = {}    # preset_id -> Mesh
var _custom_material_presets: Dictionary = {} # preset_id -> bool
var _stroke_seed: int = 1
var _linked_splat_manager: Node = null
var _applying_preset: bool = false


func _enter_tree() -> void:
	if not is_in_group(GROUP_NAME):
		add_to_group(GROUP_NAME)


func _ready() -> void:
	_ensure_default_meshes_and_shader()
	load_foliage_data()
	if is_inside_tree() and get_tree() != null:
		var splat_nodes := get_tree().get_nodes_in_group("terrain_splat_manager")
		if not splat_nodes.is_empty():
			sync_from_splat_manager(splat_nodes[0])
		_notify_splat_managers_parity()


func sync_from_splat_manager(splat_mgr: Node) -> void:
	_linked_splat_manager = splat_mgr
	_sync_voronoi_to_materials()


func _ensure_default_meshes_and_shader() -> void:
	if foliage_shader == null and ResourceLoader.exists(SHADER_PATH):
		var sh: Resource = ResourceLoader.load(SHADER_PATH)
		if sh is Shader:
			foliage_shader = sh as Shader
	if legacy_foliage_shader == null and ResourceLoader.exists(LEGACY_SHADER_PATH):
		var lsh: Resource = ResourceLoader.load(LEGACY_SHADER_PATH)
		if lsh is Shader:
			legacy_foliage_shader = lsh as Shader
	if cross_quad_mesh == null:
		cross_quad_mesh = _build_cross_quad_mesh()
	if billboard_mesh == null:
		if ResourceLoader.exists(FOREST_GRASS_MESH_PATH):
			var fm: Resource = ResourceLoader.load(FOREST_GRASS_MESH_PATH)
			if fm is Mesh:
				billboard_mesh = fm as Mesh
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
	var height_offset: float = flower_height_offset if preset_id == "flowers" else float(preset.get("height_offset", 0.0))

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
		pos += norm * height_offset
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


func erase_foliage_dab(hit_pos: Vector3, radius: float, preset_filter: String = "", road_erase_only: bool = false) -> Array[String]:
	var local_hit: Vector3 = (global_transform.affine_inverse() * hit_pos) if is_inside_tree() else hit_pos
	var center_xz := Vector2(hit_pos.x, hit_pos.z)
	var coords: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(center_xz, radius, chunk_size_m)
	var preset_ids: Array[String] = [preset_filter] if not preset_filter.is_empty() else TerrainBrushConfig.get_foliage_preset_ids()
	var modified_keys: Array[String] = []

	for coord: Vector2i in coords:
		for pid: String in preset_ids:
			if road_erase_only and not bool(TerrainBrushConfig.get_foliage_preset(pid).get("erase_on_road", true)):
				continue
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
		var pid_str: String = str(meta["preset_id"])
		var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(pid_str)
		var align_strength: float = float(preset.get("normal_align", TerrainBrushConfig.DEFAULT_NORMAL_ALIGN))
		var height_offset: float = flower_height_offset if pid_str == "flowers" else float(preset.get("height_offset", 0.0))
		var list: Array[Transform3D] = get_chunk_transforms_by_key(key_str)
		var next_list: Array[Transform3D] = []
		for xform: Transform3D in list:
			var pt_xz := Vector2(xform.origin.x, xform.origin.z)
			var hit: Dictionary = sampler.call(pt_xz, xform.origin.y)
			if bool(hit.get("hit", false)):
				var new_norm: Vector3 = hit.get("normal", Vector3.UP)
				var new_pos: Vector3 = (hit.get("position", xform.origin) as Vector3) + new_norm.normalized() * height_offset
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
	if _preset_meshes.has(preset_id):
		return _preset_meshes[preset_id] as Mesh
	_ensure_default_meshes_and_shader()
	var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(preset_id)
	var mesh_path: String = str(preset.get("mesh_resource_path", ""))
	if not mesh_path.is_empty() and ResourceLoader.exists(mesh_path):
		var res: Resource = ResourceLoader.load(mesh_path)
		if res is MultiMesh and (res as MultiMesh).mesh != null:
			var mm_mesh: Mesh = (res as MultiMesh).mesh
			_preset_meshes[preset_id] = mm_mesh
			return mm_mesh
		if res is Mesh:
			_preset_meshes[preset_id] = res as Mesh
			return res as Mesh
	var mode: int = int(preset.get("mesh_mode", TerrainBrushConfig.FoliageMeshMode.CROSS_QUAD))
	return billboard_mesh if mode == TerrainBrushConfig.FoliageMeshMode.BILLBOARD else cross_quad_mesh


func _get_material_for_preset(preset_id: String) -> Material:
	if _preset_materials.has(preset_id):
		return _preset_materials[preset_id] as Material
	_ensure_default_meshes_and_shader()
	var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(preset_id)
	var mat_path: String = str(preset.get("material_path", ""))
	if not mat_path.is_empty() and ResourceLoader.exists(mat_path):
		var custom_res: Resource = ResourceLoader.load(mat_path)
		if custom_res is Material:
			_preset_materials[preset_id] = custom_res
			_custom_material_presets[preset_id] = true
			return custom_res as Material
	var mat := ShaderMaterial.new()
	if foliage_shader != null:
		mat.shader = foliage_shader
	var is_bb: bool = int(preset.get("mesh_mode", 0)) == TerrainBrushConfig.FoliageMeshMode.BILLBOARD
	mat.set_shader_parameter(&"is_billboard", is_bb)
	var b_col: Color = _resolve_preset_base_color(preset_id, preset)
	var t_col: Color = _resolve_preset_tip_color(preset_id, preset)
	mat.set_shader_parameter(&"base_color", b_col)
	mat.set_shader_parameter(&"tip_color", t_col)
	mat.set_shader_parameter(&"distance_fade_start", maxf(visibility_range_end - visibility_range_fade, 4.0))
	mat.set_shader_parameter(&"distance_fade_end", visibility_range_end)

	var alpha_path: String = str(preset.get("alpha_texture_path", ""))
	if not alpha_path.is_empty() and ResourceLoader.exists(alpha_path):
		var tex: Resource = ResourceLoader.load(alpha_path)
		if tex is Texture2D:
			mat.set_shader_parameter(&"grass_alpha", tex as Texture2D)
			mat.set_shader_parameter(&"use_alpha_texture", true)

	_apply_voronoi_params(mat)
	_apply_cozy_toon_params(mat)
	_preset_materials[preset_id] = mat
	return mat


func _sync_voronoi_to_materials() -> void:
	if _applying_preset:
		return
	for k: Variant in _preset_materials.keys():
		var preset_id: String = str(k)
		if _custom_material_presets.has(preset_id):
			continue
		var mat: Variant = _preset_materials[k]
		if mat is ShaderMaterial:
			var sm := mat as ShaderMaterial
			var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(preset_id)
			sm.set_shader_parameter(&"base_color", _resolve_preset_base_color(preset_id, preset))
			sm.set_shader_parameter(&"tip_color", _resolve_preset_tip_color(preset_id, preset))
			_apply_voronoi_params(sm)
			_apply_cozy_toon_params(sm)
	_notify_splat_managers_parity()


func _resolve_preset_base_color(preset_id: String, preset: Dictionary) -> Color:
	if preset_id == "green_grass" or preset_id == "tall_billboard":
		return cozy_base_color if cozy_toon_enabled else grass_base_color
	return preset.get("base_color", Color(0.30, 0.39, 0.30, 1.0)) as Color


func _resolve_preset_tip_color(preset_id: String, preset: Dictionary) -> Color:
	if preset_id == "green_grass" or preset_id == "tall_billboard":
		return cozy_tip_color if cozy_toon_enabled else grass_tip_color
	return preset.get("tip_color", Color(0.34, 0.43, 0.32, 1.0)) as Color


func _refresh_biome_master_palette() -> void:
	if _applying_preset:
		return
	if biome_master_enabled:
		var pal: Dictionary = TerrainColorParityCore.compute_biome_palette(
			biome_color,
			biome_tip_value_offset,
			biome_tip_hue_shift,
			biome_dark_value_scale,
			biome_dark_sat_scale,
			biome_dark_hue_shift,
			biome_bright_value_scale,
			biome_bright_sat_scale,
			biome_bright_hue_shift
		)
		grass_base_color = pal["base"] as Color
		grass_tip_color = pal["tip"] as Color
		voronoi_tint_a = pal["tint_a"] as Color
		voronoi_tint_b = pal["tint_b"] as Color
	_sync_voronoi_to_materials()


func get_ground_parity_params() -> Dictionary:
	var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(active_ground_sync_preset)
	var base_col: Color = _resolve_preset_base_color(active_ground_sync_preset, preset)
	var origin_xz: Vector2 = Vector2(global_position.x, global_position.z) if is_inside_tree() else Vector2.ZERO
	return TerrainColorParityCore.build_parity_params_from_foliage(
		base_col,
		voronoi_enabled,
		voronoi_scale,
		voronoi_strength,
		voronoi_smoothness,
		voronoi_tint_a,
		voronoi_tint_b,
		voronoi_quantize_steps,
		dry_grass_color,
		dry_influence_strength,
		dry_edge_softness,
		origin_xz,
		organic_fbm_enabled,
		cozy_toon_enabled,
		cozy_variation_scale,
		cozy_variation_strength,
		cozy_tint_a,
		cozy_tint_b,
		global_hue_shift,
		global_saturation
	)


func _notify_splat_managers_parity() -> void:
	if is_inside_tree() and get_tree() != null:
		get_tree().call_group("terrain_splat_manager", "sync_from_foliage_manager", self)


func _apply_voronoi_params(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter(&"voronoi_enabled", voronoi_enabled)
	mat.set_shader_parameter(&"voronoi_scale", voronoi_scale)
	mat.set_shader_parameter(&"voronoi_strength", voronoi_strength)
	mat.set_shader_parameter(&"voronoi_smoothness", voronoi_smoothness)
	mat.set_shader_parameter(&"voronoi_tint_a", voronoi_tint_a)
	mat.set_shader_parameter(&"voronoi_tint_b", voronoi_tint_b)
	mat.set_shader_parameter(&"voronoi_quantize_steps", voronoi_quantize_steps)
	mat.set_shader_parameter(&"dry_grass_color", dry_grass_color)
	mat.set_shader_parameter(&"dry_influence_strength", dry_influence_strength)
	mat.set_shader_parameter(&"dry_edge_softness", dry_edge_softness)
	var grade_clamped: Dictionary = TerrainColorParityCore.clamp_global_color_grade_params(global_hue_shift, global_saturation)
	mat.set_shader_parameter(&"global_hue_shift", float(grade_clamped["global_hue_shift"]))
	mat.set_shader_parameter(&"global_saturation", float(grade_clamped["global_saturation"]))
	if _linked_splat_manager != null and is_instance_valid(_linked_splat_manager) and _linked_splat_manager.has_method("get_chunk_array_texture"):
		var arr_tex: Variant = _linked_splat_manager.call("get_chunk_array_texture")
		var splat_on: bool = bool(_linked_splat_manager.get("splat_enabled")) and arr_tex != null
		var chunk_m: float = float(_linked_splat_manager.get("chunk_size_m"))
		var origin_c: Vector2i = _linked_splat_manager.get("grid_origin_chunk")
		var g_size: Vector2i = _linked_splat_manager.get("grid_size")
		mat.set_shader_parameter(&"cyclops_splat_enabled", splat_on)
		mat.set_shader_parameter(&"cyclops_splat_array", arr_tex)
		mat.set_shader_parameter(&"cyclops_grid_origin", Vector2(float(origin_c.x) * chunk_m, float(origin_c.y) * chunk_m))
		mat.set_shader_parameter(&"cyclops_grid_size", g_size)
		mat.set_shader_parameter(&"cyclops_chunk_size", chunk_m)
	else:
		mat.set_shader_parameter(&"cyclops_splat_enabled", false)


func _apply_cozy_toon_params(mat: ShaderMaterial) -> void:
	_ensure_default_meshes_and_shader()
	var target_shader: Shader = foliage_shader if cozy_toon_enabled else legacy_foliage_shader
	if target_shader != null and mat.shader != target_shader:
		mat.shader = target_shader
	if not cozy_toon_enabled:
		return
	var clamped: Dictionary = TerrainColorParityCore.clamp_cozy_toon_params(
		hue_shift_root,
		hue_shift_tip,
		root_ao_strength,
		root_ao_height,
		root_ao_color,
		normal_blend_up,
		backlight_color,
		backlight_strength
	)
	mat.set_shader_parameter(&"organic_fbm_enabled", organic_fbm_enabled)
	mat.set_shader_parameter(&"cozy_variation_scale", cozy_variation_scale)
	mat.set_shader_parameter(&"cozy_variation_strength", cozy_variation_strength)
	mat.set_shader_parameter(&"cozy_tint_a", cozy_tint_a)
	mat.set_shader_parameter(&"cozy_tint_b", cozy_tint_b)
	var grade_clamped: Dictionary = TerrainColorParityCore.clamp_global_color_grade_params(global_hue_shift, global_saturation)
	mat.set_shader_parameter(&"global_hue_shift", float(grade_clamped["global_hue_shift"]))
	mat.set_shader_parameter(&"global_saturation", float(grade_clamped["global_saturation"]))
	mat.set_shader_parameter(&"hue_shift_root", float(clamped["hue_shift_root"]))
	mat.set_shader_parameter(&"hue_shift_tip", float(clamped["hue_shift_tip"]))
	mat.set_shader_parameter(&"root_ao_strength", float(clamped["root_ao_strength"]))
	mat.set_shader_parameter(&"root_ao_height", float(clamped["root_ao_height"]))
	mat.set_shader_parameter(&"root_ao_color", clamped["root_ao_color"])
	mat.set_shader_parameter(&"normal_blend_up", float(clamped["normal_blend_up"]))
	mat.set_shader_parameter(&"backlight_color", clamped["backlight_color"])
	mat.set_shader_parameter(&"backlight_strength", float(clamped["backlight_strength"]))
	var clamped_inc2: Dictionary = TerrainColorParityCore.clamp_cozy_toon_lighting_and_gust_params(
		toon_light_steps,
		toon_smoothness,
		toon_shadow_tint,
		gust_highlight_color,
		gust_highlight_strength,
		gust_scale,
		gust_threshold
	)
	mat.set_shader_parameter(&"toon_light_steps", float(clamped_inc2["toon_light_steps"]))
	mat.set_shader_parameter(&"toon_smoothness", float(clamped_inc2["toon_smoothness"]))
	mat.set_shader_parameter(&"toon_shadow_tint", clamped_inc2["toon_shadow_tint"])
	mat.set_shader_parameter(&"gust_highlight_color", clamped_inc2["gust_highlight_color"])
	mat.set_shader_parameter(&"gust_highlight_strength", float(clamped_inc2["gust_highlight_strength"]))
	mat.set_shader_parameter(&"gust_scale", float(clamped_inc2["gust_scale"]))
	mat.set_shader_parameter(&"gust_threshold", float(clamped_inc2["gust_threshold"]))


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


func apply_assigned_color_preset() -> void:
	apply_color_preset(color_preset)


func apply_color_preset(preset: TerrainColorPreset) -> void:
	if preset == null:
		return
	var data: Dictionary = TerrainColorPresetCoreScript.sanitize_preset_dict(preset.to_dictionary())
	_applying_preset = true
	for key: Variant in data.keys():
		set(str(key), data[key])
	_applying_preset = false
	_sync_voronoi_to_materials()


func export_color_preset(target: TerrainColorPreset = null) -> TerrainColorPreset:
	var preset: TerrainColorPreset = target if target != null else TerrainColorPresetScript.new()
	preset.apply_from_dictionary({
		"global_hue_shift": global_hue_shift,
		"global_saturation": global_saturation,
		"biome_master_enabled": biome_master_enabled,
		"biome_color": biome_color,
		"biome_tip_value_offset": biome_tip_value_offset,
		"biome_tip_hue_shift": biome_tip_hue_shift,
		"biome_dark_value_scale": biome_dark_value_scale,
		"biome_dark_sat_scale": biome_dark_sat_scale,
		"biome_dark_hue_shift": biome_dark_hue_shift,
		"biome_bright_value_scale": biome_bright_value_scale,
		"biome_bright_sat_scale": biome_bright_sat_scale,
		"biome_bright_hue_shift": biome_bright_hue_shift,
		"voronoi_enabled": voronoi_enabled,
		"grass_base_color": grass_base_color,
		"grass_tip_color": grass_tip_color,
		"voronoi_scale": voronoi_scale,
		"voronoi_strength": voronoi_strength,
		"voronoi_smoothness": voronoi_smoothness,
		"voronoi_tint_a": voronoi_tint_a,
		"voronoi_tint_b": voronoi_tint_b,
		"voronoi_quantize_steps": voronoi_quantize_steps,
		"dry_grass_color": dry_grass_color,
		"dry_influence_strength": dry_influence_strength,
		"dry_edge_softness": dry_edge_softness,
		"cozy_toon_enabled": cozy_toon_enabled,
		"organic_fbm_enabled": organic_fbm_enabled,
		"cozy_variation_scale": cozy_variation_scale,
		"cozy_variation_strength": cozy_variation_strength,
		"cozy_base_color": cozy_base_color,
		"cozy_tip_color": cozy_tip_color,
		"cozy_tint_a": cozy_tint_a,
		"cozy_tint_b": cozy_tint_b,
		"hue_shift_root": hue_shift_root,
		"hue_shift_tip": hue_shift_tip,
		"root_ao_strength": root_ao_strength,
		"root_ao_height": root_ao_height,
		"root_ao_color": root_ao_color,
		"normal_blend_up": normal_blend_up,
		"backlight_color": backlight_color,
		"backlight_strength": backlight_strength,
		"toon_light_steps": toon_light_steps,
		"toon_smoothness": toon_smoothness,
		"toon_shadow_tint": toon_shadow_tint,
		"gust_highlight_color": gust_highlight_color,
		"gust_highlight_strength": gust_highlight_strength,
		"gust_scale": gust_scale,
		"gust_threshold": gust_threshold,
	})
	return preset


func _on_save_preset_button_pressed() -> void:
	if Engine.is_editor_hint() and Engine.has_singleton("EditorInterface") and ClassDB.can_instantiate(&"EditorFileDialog"):
		var dlg_obj: Object = ClassDB.instantiate(&"EditorFileDialog")
		var dlg := dlg_obj as FileDialog
		if dlg != null:
			dlg.file_mode = FileDialog.FILE_MODE_SAVE_FILE
			dlg.access = FileDialog.ACCESS_RESOURCES
			dlg.title = "Guardar Preset de Colorimetría (.tres)"
			dlg.clear_filters()
			dlg.add_filter("*.tres", "TerrainColorPreset Resource")
			var presets_dir: String = TerrainColorPresetCoreScript.PRESETS_DIR
			if not DirAccess.dir_exists_absolute(presets_dir):
				DirAccess.make_dir_recursive_absolute(presets_dir)
			dlg.current_dir = presets_dir
			var default_file: String = "%s.tres" % TerrainColorPresetCoreScript.sanitize_preset_filename(preset_save_name)
			if color_preset != null and not color_preset.resource_path.is_empty():
				dlg.current_dir = color_preset.resource_path.get_base_dir()
				default_file = color_preset.resource_path.get_file()
			dlg.current_file = default_file
			dlg.file_selected.connect(func(selected_path: String) -> void:
				save_color_preset_to_path(selected_path)
				dlg.queue_free()
			)
			dlg.canceled.connect(func() -> void:
				dlg.queue_free()
			)
			var editor_if: Object = Engine.get_singleton("EditorInterface")
			if editor_if != null and editor_if.has_method("popup_dialog_centered"):
				editor_if.call("popup_dialog_centered", dlg, Vector2i(760, 520))
				return
			dlg.free()
	save_current_color_preset()


func save_color_preset_to_path(target_path: String) -> Error:
	var clean_path: String = target_path.strip_edges()
	if not clean_path.ends_with(".tres"):
		clean_path += ".tres"
	var dir_path: String = clean_path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir_path):
		DirAccess.make_dir_recursive_absolute(dir_path)
	var existing_target: TerrainColorPreset = color_preset if (color_preset != null and color_preset.resource_path == clean_path) else null
	var preset: TerrainColorPreset = export_color_preset(existing_target)
	var err: Error = ResourceSaver.save(preset, clean_path)
	if err == OK:
		preset.take_over_path(clean_path)
		_applying_preset = true
		color_preset = preset
		_applying_preset = false
	return err


func save_current_color_preset(override_dir: String = "") -> Error:
	var target_path: String = ""
	if override_dir.is_empty() and color_preset != null and not color_preset.resource_path.is_empty() and color_preset.resource_path.ends_with(".tres"):
		target_path = color_preset.resource_path
	else:
		target_path = TerrainColorPresetCoreScript.build_preset_path(preset_save_name, override_dir)
	return save_color_preset_to_path(target_path)
