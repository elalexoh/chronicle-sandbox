@tool
class_name GodotSkyAdapter
extends WorldEnvironment
## Adaptador visual de Godot 4 para el sistema atmosférico y cielo estilizado de GodotSkys.
## Crea y gestiona un Sky material con godot_sky.gdshader, aplicando parámetros de nubes,
## viento y presets de Painted Valley tanto en ejecución como en modo Live Preview (@tool).

@export_group("Atmósfera y Mezcla Día/Noche")
@export_range(-1.0, 1.0, 0.05) var day_night_mix: float = 0.8:
	set(val):
		day_night_mix = val
		if _core != null:
			_core.day_night_mix = val
		_update_shader_parameters()

@export_group("Nubes Estilizadas")
@export_range(1, 7, 1) var cloud_preset_index: int = 1:
	set(val):
		cloud_preset_index = val
		if _core != null:
			_core.select_cloud_preset(val)
		_reload_cloud_textures()
		_update_shader_parameters()

@export_range(0.0, 2.0, 0.05) var cloud_density: float = 0.7:
	set(val):
		cloud_density = val
		if _core != null:
			_core.cloud_density = val
		_update_shader_parameters()

@export var cloud_color: Color = Color(0.92, 0.94, 0.98, 1.0):
	set(val):
		cloud_color = val
		if _core != null:
			_core.cloud_color = val
		_update_shader_parameters()

@export_group("Viento de Nubes")
@export var wind_velocity: Vector2 = Vector2(0.5, 0.2):
	set(val):
		wind_velocity = val
		if _core != null:
			_core.wind_speed = val
		_update_shader_parameters()

var _core: GodotSkyCore
var _sky_material: ShaderMaterial
var _cloud_tex_1: Texture2D
var _cloud_tex_2: Texture2D


func _init() -> void:
	_core = GodotSkyCore.new()


func _ready() -> void:
	_setup_environment()
	_reload_cloud_textures()
	_update_shader_parameters()


func _setup_environment() -> void:
	if environment == null:
		environment = Environment.new()

	environment.background_mode = Environment.BG_SKY

	var shader_path: String = "res://src/shaders/sky/godot_sky.gdshader"
	if ResourceLoader.exists(shader_path):
		var shader := load(shader_path) as Shader
		if shader != null:
			_sky_material = ShaderMaterial.new()
			_sky_material.shader = shader

			var sky_res := Sky.new()
			sky_res.sky_material = _sky_material
			environment.sky = sky_res


func _reload_cloud_textures() -> void:
	var idx1: int = cloud_preset_index
	var idx2: int = (idx1 % 7) + 1

	var p1: String = "res://assets/textures/clouds/clouds_%02d.tres" % idx1
	var p2: String = "res://assets/textures/clouds/clouds_%02d.tres" % idx2

	if ResourceLoader.exists(p1):
		_cloud_tex_1 = load(p1) as Texture2D
	if ResourceLoader.exists(p2):
		_cloud_tex_2 = load(p2) as Texture2D

	if _sky_material != null:
		if _cloud_tex_1 != null:
			_sky_material.set_shader_parameter("cloud_tex_01", _cloud_tex_1)
		if _cloud_tex_2 != null:
			_sky_material.set_shader_parameter("cloud_tex_02", _cloud_tex_2)


func _update_shader_parameters() -> void:
	if _sky_material == null:
		return

	_sky_material.set_shader_parameter("day_night_mix", day_night_mix)
	_sky_material.set_shader_parameter("cloud_density", cloud_density)
	_sky_material.set_shader_parameter("cloud_color", cloud_color)
	_sky_material.set_shader_parameter("wind_speed", wind_velocity)
	_sky_material.set_shader_parameter("use_directional_light", false)

	if _core != null:
		_sky_material.set_shader_parameter("sky_day", _core.sky_day)
		_sky_material.set_shader_parameter("horizon_day", _core.horizon_day)
		_sky_material.set_shader_parameter("sky_sunset", _core.sky_sunset)
		_sky_material.set_shader_parameter("horizon_sunset", _core.horizon_sunset)
		_sky_material.set_shader_parameter("sky_night", _core.sky_night)
		_sky_material.set_shader_parameter("horizon_night", _core.horizon_night)


## Aplica la configuración de un preset de Painted Valley
func apply_preset(preset_idx: int) -> void:
	if _core != null:
		_core.apply_painted_valley_preset(preset_idx)
		day_night_mix = _core.day_night_mix
		cloud_density = _core.cloud_density
		cloud_color = _core.cloud_color
		_update_shader_parameters()


func get_core() -> GodotSkyCore:
	return _core


func get_sky_material() -> ShaderMaterial:
	return _sky_material
