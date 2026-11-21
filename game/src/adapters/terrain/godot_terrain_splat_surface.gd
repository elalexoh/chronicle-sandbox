@tool
class_name GodotTerrainSplatSurface
extends Node3D
## Adaptador de superficie pintable por Splatmap (Editor-First).
## Sincroniza la textura Splatmap y sus parámetros con los shaders de suelo y pasto.

const GROUP_NAME: String = "terrain_splat_surface"

@export_group("Splatmap")
@export var splat_enabled: bool = true:
	set(value):
		splat_enabled = value
		apply_to_shaders()

@export var splatmap_texture: Texture2D = null:
	set(value):
		splatmap_texture = value
		apply_to_shaders()

@export_file("*.png") var splatmap_save_path: String = "res://assets/textures/maps/default_splatmap.png"

@export_range(64, 1024, 64) var splatmap_resolution: int = TerrainBrushConfig.DEFAULT_RESOLUTION

@export var world_bounds: Rect2 = Rect2(-60.0, -60.0, 120.0, 120.0):
	set(value):
		world_bounds = value
		apply_to_shaders()

@export var ground_material: ShaderMaterial = null:
	set(value):
		ground_material = value
		apply_to_shaders()

@export_group("Acabado de Bordes (Tiny Glade / NDS)")
@export_range(0.01, 1.0, 0.01) var edge_noise_scale: float = 0.08:
	set(value):
		edge_noise_scale = value
		apply_to_shaders()

@export_range(0.0, 0.8, 0.01) var edge_noise_strength: float = 0.22:
	set(value):
		edge_noise_strength = value
		apply_to_shaders()

@export_range(0.01, 0.49, 0.01) var edge_softness: float = 0.18:
	set(value):
		edge_softness = value
		apply_to_shaders()

@export_range(0.0, 16.0, 1.0) var nds_quantize_steps: float = 0.0:
	set(value):
		nds_quantize_steps = value
		apply_to_shaders()

@export_group("Colores de Superficie")
@export var dirt_road_color: Color = Color(0.49, 0.36, 0.22, 1.0):
	set(value):
		dirt_road_color = value
		apply_to_shaders()

@export var stone_path_color: Color = Color(0.48, 0.50, 0.54, 1.0):
	set(value):
		stone_path_color = value
		apply_to_shaders()

@export var sand_shore_color: Color = Color(0.80, 0.72, 0.48, 1.0):
	set(value):
		sand_shore_color = value
		apply_to_shaders()


func _enter_tree() -> void:
	if not is_in_group(GROUP_NAME):
		add_to_group(GROUP_NAME)


func _ready() -> void:
	if splatmap_texture == null and not splatmap_save_path.is_empty() and ResourceLoader.exists(splatmap_save_path):
		var loaded: Resource = ResourceLoader.load(splatmap_save_path)
		if loaded is Texture2D:
			splatmap_texture = loaded as Texture2D
	apply_to_shaders()


func ensure_editable_image() -> Image:
	if splatmap_texture != null:
		var img: Image = splatmap_texture.get_image()
		if img != null and not img.is_empty():
			var copy: Image = img.duplicate() as Image
			if copy.is_compressed():
				copy.decompress()
			if copy.get_format() != Image.FORMAT_RGBA8:
				copy.convert(Image.FORMAT_RGBA8)
			return copy
	return TerrainBrushCore.create_blank_splatmap(splatmap_resolution)


func apply_working_image(img: Image) -> void:
	if img == null or img.is_empty():
		return
	if splatmap_texture is ImageTexture and Vector2i((splatmap_texture as ImageTexture).get_size()) == img.get_size():
		(splatmap_texture as ImageTexture).update(img)
		apply_to_shaders()
		return
	splatmap_texture = ImageTexture.create_from_image(img)


func reset_splatmap_to_blank() -> Image:
	var blank: Image = TerrainBrushCore.create_blank_splatmap(splatmap_resolution)
	apply_working_image(blank)
	return blank


func save_splatmap_to_disk(img: Image) -> Error:
	if img == null or img.is_empty() or splatmap_save_path.is_empty():
		return ERR_INVALID_PARAMETER
	var global_path: String = ProjectSettings.globalize_path(splatmap_save_path)
	var dir_path: String = global_path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir_path):
		var mk_err: Error = DirAccess.make_dir_recursive_absolute(dir_path)
		if mk_err != OK:
			return mk_err
	return img.save_png(global_path)


func apply_to_shaders() -> void:
	if not is_inside_tree():
		return
	var bounds_vec := Vector4(world_bounds.position.x, world_bounds.position.y, world_bounds.size.x, world_bounds.size.y)
	RenderingServer.global_shader_parameter_set(&"terrain_splat_bounds", bounds_vec)
	RenderingServer.global_shader_parameter_set(&"terrain_splat_enabled", 1.0 if splat_enabled else 0.0)
	RenderingServer.global_shader_parameter_set(&"terrain_splat_noise_scale", edge_noise_scale)
	RenderingServer.global_shader_parameter_set(&"terrain_splat_noise_strength", edge_noise_strength)
	RenderingServer.global_shader_parameter_set(&"terrain_splat_edge_softness", edge_softness)
	RenderingServer.global_shader_parameter_set(&"terrain_splat_pixel_steps", nds_quantize_steps)
	RenderingServer.global_shader_parameter_set(&"terrain_splatmap", splatmap_texture)

	if ground_material != null:
		ground_material.set_shader_parameter(&"dirt_road_color", dirt_road_color)
		ground_material.set_shader_parameter(&"stone_path_color", stone_path_color)
		ground_material.set_shader_parameter(&"sand_shore_color", sand_shore_color)
