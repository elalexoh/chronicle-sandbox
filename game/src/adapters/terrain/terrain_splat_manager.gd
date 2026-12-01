@tool
class_name TerrainSplatManager
extends Node3D
## Adaptador @tool para pintar Splatmaps Triplanar por chunks XZ sobre múltiples CyclopsBlock.

const GROUP_NAME: String = "terrain_splat_manager"
const SHADER_PATH: String = "res://src/shaders/terrain/cyclops_terrain_splat.gdshader"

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

@export var base_tint: Color = Color(0.102, 0.690, 0.212, 1.0):
	set(value):
		base_tint = value
		apply_to_material()
@export var layer_1_tint: Color = Color(0.49, 0.36, 0.22, 1.0):
	set(value):
		layer_1_tint = value
		apply_to_material()
@export var layer_2_tint: Color = Color(0.48, 0.50, 0.54, 1.0):
	set(value):
		layer_2_tint = value
		apply_to_material()
@export var layer_3_tint: Color = Color(0.68, 0.60, 0.24, 1.0):
	set(value):
		layer_3_tint = value
		apply_to_material()
@export var layer_4_tint: Color = Color(0.80, 0.72, 0.48, 1.0):
	set(value):
		layer_4_tint = value
		apply_to_material()

@export_group("Acabado de Bordes (NDS)")
@export_range(0.01, 1.0, 0.01) var edge_noise_scale: float = 0.08:
	set(value):
		edge_noise_scale = value
		apply_to_material()
@export_range(0.0, 0.8, 0.01) var edge_noise_strength: float = 0.22:
	set(value):
		edge_noise_strength = value
		apply_to_material()
@export_range(0.01, 0.49, 0.01) var edge_softness: float = 0.18:
	set(value):
		edge_softness = value
		apply_to_material()
@export_range(0.0, 16.0, 1.0) var nds_quantize_steps: float = 0.0:
	set(value):
		nds_quantize_steps = value
		apply_to_material()

@export_group("Variación Voronoi (Base)")
@export var voronoi_enabled: bool = true:
	set(value):
		voronoi_enabled = value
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
@export var voronoi_tint_a: Color = Color(0.075, 0.56, 0.16, 1.0):
	set(value):
		voronoi_tint_a = value
		apply_to_material()
@export var voronoi_tint_b: Color = Color(0.17, 0.77, 0.22, 1.0):
	set(value):
		voronoi_tint_b = value
		apply_to_material()
@export_range(0.0, 12.0, 1.0) var voronoi_quantize_steps: float = 0.0:
	set(value):
		voronoi_quantize_steps = value
		apply_to_material()

var _chunk_images: Dictionary = {} # Vector2i -> Image
var _chunk_array_tex: Texture2DArray = null


func _enter_tree() -> void:
	if not is_in_group(GROUP_NAME):
		add_to_group(GROUP_NAME)


func _ready() -> void:
	ensure_master_material()
	_load_existing_chunks()
	_rebuild_texture_array()
	apply_to_material()
	if auto_bind_cyclops_blocks:
		bind_cyclops_blocks()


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
	master_material.set_shader_parameter(&"edge_softness", edge_softness)
	master_material.set_shader_parameter(&"nds_pixel_steps", nds_quantize_steps)
	master_material.set_shader_parameter(&"use_textures", use_textures)
	master_material.set_shader_parameter(&"triplanar_scale", triplanar_scale)
	master_material.set_shader_parameter(&"triplanar_sharpness", triplanar_sharpness)
	master_material.set_shader_parameter(&"base_texture", base_texture)
	master_material.set_shader_parameter(&"layer_1_texture", layer_1_texture)
	master_material.set_shader_parameter(&"layer_2_texture", layer_2_texture)
	master_material.set_shader_parameter(&"layer_3_texture", layer_3_texture)
	master_material.set_shader_parameter(&"layer_4_texture", layer_4_texture)
	master_material.set_shader_parameter(&"base_tint", base_tint)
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
