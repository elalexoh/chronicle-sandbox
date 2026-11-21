@tool
class_name AnimeSky2DAdapter
extends WorldEnvironment
## Adaptador para la Opción A: Shader de Cielo Anime 2D.
## Gestiona el shader anime_sky_2d.gdshader y presets de Día / Atardecer.

enum Preset { DAY, SUNSET }

@export var preset: Preset = Preset.DAY:
	set(val):
		preset = val
		_apply_preset_internal(val)

@export_range(0.1, 0.9, 0.02) var cloud_coverage: float = 0.52:
	set(val):
		cloud_coverage = val
		_update_shader_parameters()

@export_range(0.2, 3.0, 0.05) var cloud_scale: float = 0.8:
	set(val):
		cloud_scale = val
		_update_shader_parameters()

@export var wind_velocity: Vector2 = Vector2(0.003, 0.001):
	set(val):
		wind_velocity = val

var _sky_material: ShaderMaterial
var _wind_offset: Vector2 = Vector2.ZERO


func _init() -> void:
	pass


func _ready() -> void:
	_setup_environment()
	apply_preset(preset)


func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		_wind_offset += wind_velocity * delta
		if _sky_material != null:
			_sky_material.set_shader_parameter("u_cloud_offset", _wind_offset)


func _setup_environment() -> void:
	if environment == null:
		environment = Environment.new()
	environment.background_mode = Environment.BG_SKY

	var shader := load("res://src/shaders/sky/anime_sky_2d.gdshader") as Shader
	if shader == null:
		return

	if _sky_material == null:
		_sky_material = ShaderMaterial.new()
		_sky_material.shader = shader

	var sky := Sky.new()
	sky.sky_material = _sky_material
	environment.sky = sky
	_update_shader_parameters()


func apply_preset(p: Preset) -> void:
	preset = p


func _apply_preset_internal(p: Preset) -> void:
	if _sky_material == null:
		_setup_environment()
	if _sky_material == null:
		return

	match p:
		Preset.DAY:
			_sky_material.set_shader_parameter("u_zenith_color", Color(0.12, 0.42, 0.85))
			_sky_material.set_shader_parameter("u_horizon_color", Color(0.55, 0.78, 0.95))
			_sky_material.set_shader_parameter("u_sun_color", Color(2.5, 2.3, 1.8))
			_sky_material.set_shader_parameter("u_sun_dir", Vector3(0.4, 0.75, -0.5))
			_sky_material.set_shader_parameter("u_cloud_lit", Color(1.0, 1.0, 1.0))
			_sky_material.set_shader_parameter("u_cloud_shade", Color(0.68, 0.76, 0.88))
		Preset.SUNSET:
			_sky_material.set_shader_parameter("u_zenith_color", Color(0.35, 0.22, 0.55))
			_sky_material.set_shader_parameter("u_horizon_color", Color(0.95, 0.55, 0.28))
			_sky_material.set_shader_parameter("u_sun_color", Color(2.8, 1.6, 0.8))
			_sky_material.set_shader_parameter("u_sun_dir", Vector3(-0.85, 0.15, -0.4))
			_sky_material.set_shader_parameter("u_cloud_lit", Color(1.0, 0.82, 0.58))
			_sky_material.set_shader_parameter("u_cloud_shade", Color(0.48, 0.32, 0.52))

	_update_shader_parameters()


func _update_shader_parameters() -> void:
	if _sky_material != null:
		_sky_material.set_shader_parameter("u_cloud_coverage", cloud_coverage)
		_sky_material.set_shader_parameter("u_cloud_scale", cloud_scale)
