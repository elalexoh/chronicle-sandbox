@tool
class_name TerrainSplatManager
extends Node3D
## Adaptador @tool para pintar Splatmaps Triplanar por chunks XZ sobre múltiples CyclopsBlock.

const GROUP_NAME: String = "terrain_splat_manager"
const SHADER_PATH: String = "res://src/shaders/terrain/cyclops_terrain_splat.gdshader"
const LEGACY_SHADER_PATH: String = "res://src/shaders/terrain/cyclops_terrain_splat_legacy.gdshader"
const DEFAULT_DIRT_ROAD_TEXTURE_PATH: String = "res://assets/textures/terrain/dirt_road_dummy.png"

@export_group("Chunks y Región")
@export var splat_enabled: bool = true:
	set(value):
		splat_enabled = value
		apply_to_material()

@export_range(8.0, 128.0, 4.0) var chunk_size_m: float = TerrainBrushConfig.DEFAULT_SPLAT_CHUNK_SIZE:
	set(value):
		chunk_size_m = maxf(value, 8.0)
		apply_to_material()

@export_range(64, 512, 64) var chunk_resolution: int = TerrainBrushConfig.DEFAULT_RESOLUTION
@export var grid_origin_chunk: Vector2i = Vector2i(-2, -2):
	set(value):
		grid_origin_chunk = value
		_rebuild_texture_array()

@export var grid_size: Vector2i = Vector2i(4, 4):
	set(value):
		grid_size = Vector2i(maxi(value.x, 1), maxi(value.y, 1))
		_rebuild_texture_array()

@export_dir var splatmap_dir: String = "res://assets/textures/maps/splat_chunks"

@export_group("Filtro de Altura (Multi-Piso)")
@export var use_height_range: bool = false:
	set(value):
		use_height_range = value
		apply_to_material()

@export var min_y: float = -100.0:
	set(value):
		min_y = value
		apply_to_material()

@export var max_y: float = 100.0:
	set(value):
		max_y = value
		apply_to_material()

@export_group("Material Maestro Triplanar")
@export var master_material: ShaderMaterial = null:
	set(value):
		master_material = value
		apply_to_material()

@export var auto_bind_cyclops_blocks: bool = true
@export var target_cyclops_root: NodePath = NodePath("..")
@export var use_textures: bool = false:
	set(value):
		use_textures = value
		apply_to_material()

@export var use_layer_1_texture: bool = true:
	set(value):
		use_layer_1_texture = value
		apply_to_material()

@export_range(0.05, 4.0, 0.05) var triplanar_scale: float = 0.5:
	set(value):
		triplanar_scale = value
		apply_to_material()

@export_range(1.0, 16.0, 0.5) var triplanar_sharpness: float = 4.0:
	set(value):
		triplanar_sharpness = value
		apply_to_material()

@export_group("Texturas y Colores de Capas")
@export var base_texture: Texture2D = null:
	set(value):
		base_texture = value
		apply_to_material()
@export var layer_1_texture: Texture2D = null:
	set(value):
		layer_1_texture = value
		apply_to_material()
@export var layer_2_texture: Texture2D = null:
	set(value):
		layer_2_texture = value
		apply_to_material()
@export var layer_3_texture: Texture2D = null:
	set(value):
		layer_3_texture = value
		apply_to_material()
@export var layer_4_texture: Texture2D = null:
	set(value):
		layer_4_texture = value
		apply_to_material()

@export var layer_1_tint: Color = Color(0.42, 0.36, 0.30, 1.0):
	set(value):
		layer_1_tint = value
		apply_to_material()
@export var layer_2_tint: Color = Color(0.44, 0.45, 0.47, 1.0):
	set(value):
		layer_2_tint = value
		apply_to_material()
@export var layer_3_tint: Color = Color(0.50, 0.46, 0.34, 1.0):
	set(value):
		layer_3_tint = value
		apply_to_material()
@export var layer_4_tint: Color = Color(0.60, 0.57, 0.47, 1.0):
	set(value):
		layer_4_tint = value
		apply_to_material()

@export_group("Acabado de Bordes (NDS)")
@export_range(0.01, 1.0, 0.01) var edge_noise_scale: float = 0.16:
	set(value):
		edge_noise_scale = value
		apply_to_material()
@export_range(0.0, 0.8, 0.01) var edge_noise_strength: float = 0.28:
	set(value):
		edge_noise_strength = value
		apply_to_material()
@export_range(0.0, 0.75, 0.05) var edge_detail_weight: float = 0.35:
	set(value):
		edge_detail_weight = value
		apply_to_material()
@export_range(0.01, 0.50, 0.01) var edge_softness: float = 0.42:
	set(value):
		edge_softness = value
		apply_to_material()
@export_range(0.1, 6.0, 0.1) var edge_filter_scale: float = 1.4:
	set(value):
		edge_filter_scale = value
		apply_to_material()
@export_range(0.02, 0.45, 0.01) var edge_filter_spread: float = 0.12:
	set(value):
		edge_filter_spread = value
		apply_to_material()
@export_range(0.0, 1.0, 0.05) var edge_texture_influence: float = 0.35:
	set(value):
		edge_texture_influence = value
		apply_to_material()
@export_range(0.0, 16.0, 1.0) var nds_quantize_steps: float = 0.0:
	set(value):
		nds_quantize_steps = value
		apply_to_material()

@export_group("Color General")
@export_range(-0.5, 0.5, 0.01) var global_hue_shift: float = TerrainColorParityCore.DEFAULT_COZY_GLOBAL_HUE:
	set(value):
		global_hue_shift = value
		apply_to_material()
@export_range(0.0, 2.0, 0.02) var global_saturation: float = TerrainColorParityCore.DEFAULT_COZY_GLOBAL_SATURATION:
	set(value):
		global_saturation = value
		apply_to_material()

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

@export_group("Variación Voronoi")
@export var voronoi_enabled: bool = true:
	set(value):
		voronoi_enabled = value
		apply_to_material()
@export var base_tint: Color = Color(0.30, 0.39, 0.30, 1.0):
	set(value):
		base_tint = value
		apply_to_material()
@export_range(0.02, 2.0, 0.02) var voronoi_scale: float = 0.22:
	set(value):
		voronoi_scale = value
		apply_to_material()
@export_range(0.0, 1.0, 0.02) var voronoi_strength: float = 0.38:
	set(value):
		voronoi_strength = value
		apply_to_material()
@export_range(0.0, 1.0, 0.02) var voronoi_smoothness: float = 0.65:
	set(value):
		voronoi_smoothness = value
		apply_to_material()
@export var voronoi_tint_a: Color = Color(0.26, 0.34, 0.27, 1.0):
	set(value):
		voronoi_tint_a = value
		apply_to_material()
@export var voronoi_tint_b: Color = Color(0.35, 0.43, 0.32, 1.0):
	set(value):
		voronoi_tint_b = value
		apply_to_material()
@export var apply_muted_palette_now: bool = false:
	set(value):
		if value:
			base_tint = Color(0.30, 0.39, 0.30, 1.0)
			layer_1_tint = Color(0.42, 0.36, 0.30, 1.0)
			layer_2_tint = Color(0.44, 0.45, 0.47, 1.0)
			layer_3_tint = Color(0.50, 0.46, 0.34, 1.0)
			layer_4_tint = Color(0.60, 0.57, 0.47, 1.0)
			voronoi_tint_a = Color(0.26, 0.34, 0.27, 1.0)
			voronoi_tint_b = Color(0.35, 0.43, 0.32, 1.0)
			apply_to_material()
		apply_muted_palette_now = false
@export_range(0.0, 12.0, 1.0) var voronoi_quantize_steps: float = 0.0:
	set(value):
		voronoi_quantize_steps = value
		apply_to_material()

@export_group("Estilo Cozy Toon")
@export var organic_fbm_enabled: bool = true:
	set(value):
		organic_fbm_enabled = value
		apply_to_material()
@export_range(0.02, 2.0, 0.02) var cozy_variation_scale: float = TerrainColorParityCore.DEFAULT_COZY_VARIATION_SCALE:
	set(value):
		cozy_variation_scale = value
		apply_to_material()
@export_range(0.0, 1.0, 0.02) var cozy_variation_strength: float = TerrainColorParityCore.DEFAULT_COZY_VARIATION_STRENGTH:
	set(value):
		cozy_variation_strength = value
		apply_to_material()
@export var cozy_base_color: Color = TerrainColorParityCore.DEFAULT_COZY_BASE_COLOR:
	set(value):
		cozy_base_color = value
		apply_to_material()
@export var cozy_tint_a: Color = TerrainColorParityCore.DEFAULT_COZY_TINT_A:
	set(value):
		cozy_tint_a = value
		apply_to_material()
@export var cozy_tint_b: Color = TerrainColorParityCore.DEFAULT_COZY_TINT_B:
	set(value):
		cozy_tint_b = value
		apply_to_material()
@export_range(0.0, 0.5, 0.01) var micro_variation_strength: float = TerrainColorParityCore.DEFAULT_GROUND_MICRO_VARIATION_STRENGTH:
	set(value):
		micro_variation_strength = value
		apply_to_material()
@export_range(0.05, 4.0, 0.05) var micro_variation_scale: float = TerrainColorParityCore.DEFAULT_GROUND_MICRO_VARIATION_SCALE:
	set(value):
		micro_variation_scale = value
		apply_to_material()
@export_range(2.0, 8.0, 1.0) var micro_variation_steps: float = TerrainColorParityCore.DEFAULT_GROUND_MICRO_VARIATION_STEPS:
	set(value):
		micro_variation_steps = value
		apply_to_material()

@export_group("Paridad con Pasto")
@export var sync_colors_from_foliage: bool = true:
	set(value):
		sync_colors_from_foliage = value
		if sync_colors_from_foliage:
			_request_foliage_sync()
@export var sync_from_foliage_now: bool = false:
	set(value):
		if value:
			_request_foliage_sync()
		sync_from_foliage_now = false

var _chunk_images: Dictionary = {} # Vector2i -> Image
var _chunk_array_tex: Texture2DArray = null
var _dry_influence_strength: float = 1.0
var _dry_edge_softness: float = 0.45
var _foliage_noise_origin_xz: Vector2 = Vector2.ZERO
var _cozy_toon_enabled: bool = false
var _cozy_shader_cache: Shader = null
var _legacy_shader_cache: Shader = null
var _is_syncing_from_foliage: bool = false


func _enter_tree() -> void:
	if not is_in_group(GROUP_NAME):
		add_to_group(GROUP_NAME)


func _ready() -> void:
	if layer_1_texture == null and ResourceLoader.exists(DEFAULT_DIRT_ROAD_TEXTURE_PATH):
		var dt: Resource = ResourceLoader.load(DEFAULT_DIRT_ROAD_TEXTURE_PATH)
		if dt is Texture2D:
			layer_1_texture = dt as Texture2D
	ensure_master_material()
	_load_existing_chunks()
	_rebuild_texture_array()
	apply_to_material()
	if auto_bind_cyclops_blocks:
		bind_cyclops_blocks()
		call_deferred(&"bind_cyclops_blocks")
	if sync_colors_from_foliage:
		_request_foliage_sync()


func ensure_master_material() -> ShaderMaterial:
	if master_material == null:
		master_material = ShaderMaterial.new()
		if ResourceLoader.exists(SHADER_PATH):
			var sh: Resource = ResourceLoader.load(SHADER_PATH)
			if sh is Shader:
				master_material.shader = sh as Shader
	return master_material


func is_height_in_range(y: float) -> bool:
	if not use_height_range:
		return true
	return y >= min_y and y <= max_y


func is_chunk_in_grid(coord: Vector2i) -> bool:
	return (
		coord.x >= grid_origin_chunk.x
		and coord.y >= grid_origin_chunk.y
		and coord.x < (grid_origin_chunk.x + grid_size.x)
		and coord.y < (grid_origin_chunk.y + grid_size.y)
	)


func get_chunk_image(coord: Vector2i) -> Image:
	if _chunk_images.has(coord):
		var existing: Variant = _chunk_images[coord]
		if existing is Image and not (existing as Image).is_empty():
			return existing as Image
	var img: Image = _try_load_chunk_from_disk(coord)
	if img == null:
		img = TerrainBrushCore.create_blank_splatmap(chunk_resolution)
	_chunk_images[coord] = img
	return img


func set_chunk_image(coord: Vector2i, img: Image, rebuild_array: bool = true) -> void:
	if img == null or img.is_empty():
		return
	var copy: Image = img.duplicate() as Image
	if copy.get_width() != chunk_resolution or copy.get_height() != chunk_resolution:
		copy.resize(chunk_resolution, chunk_resolution, Image.INTERPOLATE_BILINEAR)
	if copy.get_format() != Image.FORMAT_RGBA8:
		copy.convert(Image.FORMAT_RGBA8)
	_chunk_images[coord] = copy
	if rebuild_array:
		_rebuild_texture_array()


func paint_stroke_segment(
	from_xz: Vector2,
	to_xz: Vector2,
	brush_type: int,
	radius_world: float,
	strength: float,
	hardness: float
) -> Array[Vector2i]:
	var coords_from: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(from_xz, radius_world, chunk_size_m)
	var coords_to: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(to_xz, radius_world, chunk_size_m)
	var unique_coords: Dictionary = {}
	for c: Vector2i in coords_from:
		if is_chunk_in_grid(c):
			unique_coords[c] = true
	for c: Vector2i in coords_to:
		if is_chunk_in_grid(c):
			unique_coords[c] = true

	var modified_coords: Array[Vector2i] = []
	for c_key: Variant in unique_coords.keys():
		var coord: Vector2i = c_key as Vector2i
		var img: Image = get_chunk_image(coord)
		var bounds: Rect2 = TerrainBrushCore.chunk_coord_to_bounds(coord, chunk_size_m)
		if TerrainBrushCore.paint_stroke_segment(img, from_xz, to_xz, bounds, brush_type, radius_world, strength, hardness):
			modified_coords.append(coord)

	if not modified_coords.is_empty():
		_rebuild_texture_array()
	return modified_coords


func clear_all_chunks() -> Dictionary:
	var before_map: Dictionary = {}
	for cy: int in range(grid_origin_chunk.y, grid_origin_chunk.y + grid_size.y):
		for cx: int in range(grid_origin_chunk.x, grid_origin_chunk.x + grid_size.x):
			var coord := Vector2i(cx, cy)
			before_map[coord] = get_chunk_image(coord).duplicate()
			_chunk_images[coord] = TerrainBrushCore.create_blank_splatmap(chunk_resolution)
	_rebuild_texture_array()
	return before_map


func save_all_chunks() -> Error:
	if splatmap_dir.is_empty():
		return ERR_INVALID_PARAMETER
	var global_dir: String = ProjectSettings.globalize_path(splatmap_dir)
	if not DirAccess.dir_exists_absolute(global_dir):
		var mk_err: Error = DirAccess.make_dir_recursive_absolute(global_dir)
		if mk_err != OK:
			return mk_err
	for c_key: Variant in _chunk_images.keys():
		var coord: Vector2i = c_key as Vector2i
		var img: Image = _chunk_images[coord] as Image
		if img == null or img.is_empty():
			continue
		var path: String = _get_chunk_save_path(coord)
		var err: Error = img.save_png(ProjectSettings.globalize_path(path))
		if err != OK:
			return err
	return OK


func bind_cyclops_blocks() -> int:
	var root: Node = get_node_or_null(target_cyclops_root)
	if root == null:
		root = get_parent()
	if root == null:
		return 0
	ensure_master_material()
	var count: int = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var current: Node = stack.pop_back()
		if current.get_class() == "CyclopsBlock" or current.is_class("CyclopsBlock") or _is_cyclops_block(current):
			_apply_material_to_block(current)
			count += 1
		for child: Node in current.get_children():
			stack.append(child)
	return count


func _is_cyclops_block(node: Node) -> bool:
	if node == null:
		return false
	var script: Variant = node.get_script()
	if script is Script:
		var g_name: String = (script as Script).get_global_name()
		if g_name == "CyclopsBlock":
			return true
	return false


func _apply_material_to_block(block: Node) -> void:
	if block == null or master_material == null:
		return
	var mesh_inst: Variant = block.get("mesh_instance")
	if mesh_inst is MeshInstance3D:
		(mesh_inst as MeshInstance3D).material_override = master_material
	if block.has_signal(&"mesh_changed"):
		var cb := Callable(self, &"_on_cyclops_block_mesh_changed")
		if not block.is_connected(&"mesh_changed", cb):
			block.connect(&"mesh_changed", cb)


func _on_cyclops_block_mesh_changed(block: Node) -> void:
	if auto_bind_cyclops_blocks:
		_apply_material_to_block(block)


func _get_chunk_save_path(coord: Vector2i) -> String:
	return "%s/splat_%d_%d.png" % [splatmap_dir.trim_suffix("/"), coord.x, coord.y]


func _try_load_chunk_from_disk(coord: Vector2i) -> Image:
	var path: String = _get_chunk_save_path(coord)
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	if res is Texture2D:
		var img: Image = (res as Texture2D).get_image()
		if img != null and not img.is_empty():
			var copy: Image = img.duplicate() as Image
			if copy.is_compressed():
				copy.decompress()
			if copy.get_format() != Image.FORMAT_RGBA8:
				copy.convert(Image.FORMAT_RGBA8)
			if copy.get_width() != chunk_resolution or copy.get_height() != chunk_resolution:
				copy.resize(chunk_resolution, chunk_resolution, Image.INTERPOLATE_BILINEAR)
			return copy
	return null


func _load_existing_chunks() -> void:
	for cy: int in range(grid_origin_chunk.y, grid_origin_chunk.y + grid_size.y):
		for cx: int in range(grid_origin_chunk.x, grid_origin_chunk.x + grid_size.x):
			var coord := Vector2i(cx, cy)
			if not _chunk_images.has(coord):
				var loaded: Image = _try_load_chunk_from_disk(coord)
				if loaded != null:
					_chunk_images[coord] = loaded


func _rebuild_texture_array() -> void:
	var layers: Array[Image] = []
	var blank: Image = TerrainBrushCore.create_blank_splatmap(chunk_resolution)
	for cy: int in range(grid_origin_chunk.y, grid_origin_chunk.y + grid_size.y):
		for cx: int in range(grid_origin_chunk.x, grid_origin_chunk.x + grid_size.x):
			var coord := Vector2i(cx, cy)
			if _chunk_images.has(coord):
				layers.append(_chunk_images[coord] as Image)
			else:
				layers.append(blank)
	if layers.is_empty():
		return
	if _chunk_array_tex == null:
		_chunk_array_tex = Texture2DArray.new()
	_chunk_array_tex.create_from_images(layers)
	apply_to_material()


func apply_to_material() -> void:
	if master_material == null:
		return
	var target_path: String = SHADER_PATH if _cozy_toon_enabled else LEGACY_SHADER_PATH
	if master_material.shader == null or master_material.shader.resource_path != target_path:
		if _cozy_toon_enabled:
			if _cozy_shader_cache == null and ResourceLoader.exists(SHADER_PATH):
				_cozy_shader_cache = ResourceLoader.load(SHADER_PATH) as Shader
			if _cozy_shader_cache != null:
				master_material.shader = _cozy_shader_cache
		else:
			if _legacy_shader_cache == null and ResourceLoader.exists(LEGACY_SHADER_PATH):
				_legacy_shader_cache = ResourceLoader.load(LEGACY_SHADER_PATH) as Shader
			if _legacy_shader_cache != null:
				master_material.shader = _legacy_shader_cache
	var origin_world := Vector2(float(grid_origin_chunk.x) * chunk_size_m, float(grid_origin_chunk.y) * chunk_size_m)
	master_material.set_shader_parameter(&"splat_chunks_array", _chunk_array_tex)
	master_material.set_shader_parameter(&"splat_grid_origin", origin_world)
	master_material.set_shader_parameter(&"splat_grid_size", grid_size)
	master_material.set_shader_parameter(&"splat_chunk_size", chunk_size_m)
	master_material.set_shader_parameter(&"splat_enabled", 1.0 if splat_enabled else 0.0)
	master_material.set_shader_parameter(&"use_height_range", 1.0 if use_height_range else 0.0)
	master_material.set_shader_parameter(&"min_y", min_y)
	master_material.set_shader_parameter(&"max_y", max_y)
	master_material.set_shader_parameter(&"edge_noise_scale", edge_noise_scale)
	master_material.set_shader_parameter(&"edge_noise_strength", edge_noise_strength)
	master_material.set_shader_parameter(&"edge_detail_weight", edge_detail_weight)
	master_material.set_shader_parameter(&"edge_softness", edge_softness)
	master_material.set_shader_parameter(&"edge_filter_scale", edge_filter_scale)
	master_material.set_shader_parameter(&"edge_filter_spread", edge_filter_spread)
	master_material.set_shader_parameter(&"edge_texture_influence", edge_texture_influence)
	master_material.set_shader_parameter(&"nds_pixel_steps", nds_quantize_steps)
	master_material.set_shader_parameter(&"use_textures", use_textures)
	master_material.set_shader_parameter(&"use_layer_1_texture", use_layer_1_texture)
	master_material.set_shader_parameter(&"triplanar_scale", triplanar_scale)
	master_material.set_shader_parameter(&"triplanar_sharpness", triplanar_sharpness)
	master_material.set_shader_parameter(&"base_texture", base_texture)
	master_material.set_shader_parameter(&"layer_1_texture", layer_1_texture)
	master_material.set_shader_parameter(&"layer_2_texture", layer_2_texture)
	master_material.set_shader_parameter(&"layer_3_texture", layer_3_texture)
	master_material.set_shader_parameter(&"layer_4_texture", layer_4_texture)
	master_material.set_shader_parameter(&"base_tint", cozy_base_color if _cozy_toon_enabled else base_tint)
	master_material.set_shader_parameter(&"layer_1_tint", layer_1_tint)
	master_material.set_shader_parameter(&"layer_2_tint", layer_2_tint)
	master_material.set_shader_parameter(&"layer_3_tint", layer_3_tint)
	master_material.set_shader_parameter(&"layer_4_tint", layer_4_tint)
	master_material.set_shader_parameter(&"voronoi_enabled", voronoi_enabled)
	master_material.set_shader_parameter(&"voronoi_scale", voronoi_scale)
	master_material.set_shader_parameter(&"voronoi_strength", voronoi_strength)
	master_material.set_shader_parameter(&"voronoi_smoothness", voronoi_smoothness)
	master_material.set_shader_parameter(&"voronoi_tint_a", voronoi_tint_a)
	master_material.set_shader_parameter(&"voronoi_tint_b", voronoi_tint_b)
	master_material.set_shader_parameter(&"voronoi_quantize_steps", voronoi_quantize_steps)
	master_material.set_shader_parameter(&"foliage_noise_origin_xz", _foliage_noise_origin_xz)
	master_material.set_shader_parameter(&"dry_influence_strength", _dry_influence_strength)
	master_material.set_shader_parameter(&"dry_edge_softness", _dry_edge_softness)
	var grade_clamped: Dictionary = TerrainColorParityCore.clamp_global_color_grade_params(global_hue_shift, global_saturation)
	master_material.set_shader_parameter(&"global_hue_shift", float(grade_clamped["global_hue_shift"]))
	master_material.set_shader_parameter(&"global_saturation", float(grade_clamped["global_saturation"]))
	if _cozy_toon_enabled:
		var mv_clamped: Dictionary = TerrainColorParityCore.clamp_ground_micro_variation_params(
			micro_variation_strength,
			micro_variation_scale,
			micro_variation_steps
		)
		master_material.set_shader_parameter(&"micro_variation_strength", float(mv_clamped["micro_variation_strength"]))
		master_material.set_shader_parameter(&"micro_variation_scale", float(mv_clamped["micro_variation_scale"]))
		master_material.set_shader_parameter(&"micro_variation_steps", float(mv_clamped["micro_variation_steps"]))
		master_material.set_shader_parameter(&"organic_fbm_enabled", organic_fbm_enabled)
		master_material.set_shader_parameter(&"cozy_variation_scale", cozy_variation_scale)
		master_material.set_shader_parameter(&"cozy_variation_strength", cozy_variation_strength)
		master_material.set_shader_parameter(&"cozy_tint_a", cozy_tint_a)
		master_material.set_shader_parameter(&"cozy_tint_b", cozy_tint_b)
	if not _is_syncing_from_foliage and is_inside_tree() and get_tree() != null:
		get_tree().call_group("terrain_foliage_manager", "sync_from_splat_manager", self)


func sync_from_foliage_manager(foliage_mgr: Node) -> void:
	if not sync_colors_from_foliage or _is_syncing_from_foliage:
		return
	if foliage_mgr == null or not is_instance_valid(foliage_mgr) or not foliage_mgr.has_method("get_ground_parity_params"):
		return
	var params_var: Variant = foliage_mgr.call("get_ground_parity_params")
	if not (params_var is Dictionary):
		return
	var params: Dictionary = params_var as Dictionary
	_is_syncing_from_foliage = true
	var synced_base: Color = params.get("base_tint", base_tint)
	if bool(params.get("cozy_toon_enabled", _cozy_toon_enabled)):
		cozy_base_color = synced_base
	else:
		base_tint = synced_base
	layer_3_tint = params.get("layer_3_tint", layer_3_tint)
	voronoi_enabled = bool(params.get("voronoi_enabled", voronoi_enabled))
	voronoi_scale = float(params.get("voronoi_scale", voronoi_scale))
	voronoi_strength = float(params.get("voronoi_strength", voronoi_strength))
	voronoi_smoothness = float(params.get("voronoi_smoothness", voronoi_smoothness))
	voronoi_tint_a = params.get("voronoi_tint_a", voronoi_tint_a)
	voronoi_tint_b = params.get("voronoi_tint_b", voronoi_tint_b)
	voronoi_quantize_steps = float(params.get("voronoi_quantize_steps", voronoi_quantize_steps))
	organic_fbm_enabled = bool(params.get("organic_fbm_enabled", organic_fbm_enabled))
	_cozy_toon_enabled = bool(params.get("cozy_toon_enabled", _cozy_toon_enabled))
	cozy_variation_scale = float(params.get("cozy_variation_scale", cozy_variation_scale))
	cozy_variation_strength = float(params.get("cozy_variation_strength", cozy_variation_strength))
	cozy_tint_a = params.get("cozy_tint_a", cozy_tint_a)
	cozy_tint_b = params.get("cozy_tint_b", cozy_tint_b)
	global_hue_shift = float(params.get("global_hue_shift", global_hue_shift))
	global_saturation = float(params.get("global_saturation", global_saturation))
	_dry_influence_strength = float(params.get("dry_influence_strength", _dry_influence_strength))
	_dry_edge_softness = float(params.get("dry_edge_softness", _dry_edge_softness))
	_foliage_noise_origin_xz = params.get("foliage_noise_origin_xz", _foliage_noise_origin_xz)
	apply_to_material()
	_is_syncing_from_foliage = false


func _request_foliage_sync() -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	var foliage_nodes := get_tree().get_nodes_in_group("terrain_foliage_manager")
	if not foliage_nodes.is_empty():
		sync_from_foliage_manager(foliage_nodes[0])


func _refresh_biome_master_palette() -> void:
	if biome_master_enabled:
		var pal: Dictionary = TerrainColorParityCore.compute_biome_palette(biome_color)
		base_tint = pal["base"] as Color
		voronoi_tint_a = pal["tint_a"] as Color
		voronoi_tint_b = pal["tint_b"] as Color
	apply_to_material()


func get_chunk_array_texture() -> Texture2DArray:
	return _chunk_array_tex
