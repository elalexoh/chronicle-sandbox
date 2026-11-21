@tool
class_name PaintedSkyAdapter
extends WorldEnvironment
## Adaptador visual de Godot 4 para el cielo y nubes de Painted Valley.
## Gestiona painted_sky.gdshader, sincronizando en tiempo real la trayectoria del sol,
## la paleta continua analítica de 12.0h a 20.4h y los parámetros de nubes tanto en juego
## como en modo Live Preview en el editor (@tool).

@export_group("Hora y Atmósfera (Painted Valley)")
@export_range(12.0, 20.4, 0.05) var hour: float = 12.0:
	set(val):
		hour = clampf(val, 12.0, 20.4)
		if _core != null:
			_core.set_hour(hour)
		_update_shader_parameters()

@export_group("Nubes Cúmulo de Painted Valley")
@export_range(0.0, 1.5, 0.05) var cloud_coverage: float = 1.0:
	set(val):
		cloud_coverage = val
		_update_shader_parameters()

@export_range(0.5, 2.0, 0.05) var cloud_scale: float = 1.0:
	set(val):
		cloud_scale = val
		_update_shader_parameters()

@export_group("Horizonte de Montañas (Backdrop)")
@export var show_mountains: bool = false:
	set(val):
		show_mountains = val
		_update_shader_parameters()

@export_group("Viento de Nubes")
@export var wind_velocity: Vector2 = Vector2(0.004, 0.002):
	set(val):
		wind_velocity = val
		_update_shader_parameters()

var _core: PaintedSkyCore
var _sky_material: ShaderMaterial
var _wind_offset: Vector2 = Vector2.ZERO


func _init() -> void:
	_core = PaintedSkyCore.new()


func _ready() -> void:
	_setup_environment()
	_update_shader_parameters()


func _process(delta: float) -> void:
	if wind_velocity != Vector2.ZERO and _sky_material != null:
		_wind_offset += wind_velocity * delta
		_sky_material.set_shader_parameter("u_wind_offset", _wind_offset)


func _setup_environment() -> void:
	if environment == null:
		environment = Environment.new()

	environment.background_mode = Environment.BG_SKY

	var shader_path: String = "res://src/shaders/sky/painted_sky.gdshader"
	if ResourceLoader.exists(shader_path):
		var shader := load(shader_path) as Shader
		if shader != null:
			_sky_material = ShaderMaterial.new()
			_sky_material.shader = shader

			var sky_res := Sky.new()
			sky_res.sky_material = _sky_material
			environment.sky = sky_res


func _update_shader_parameters() -> void:
	if _sky_material == null:
		return

	if _core == null:
		_core = PaintedSkyCore.new()
		_core.set_hour(hour)

	# Parámetros celestes analíticos
	_sky_material.set_shader_parameter("u_zenith", _core.zenith_color)
	_sky_material.set_shader_parameter("u_mid", _core.mid_color)
	_sky_material.set_shader_parameter("u_horizon", _core.horizon_color)
	_sky_material.set_shader_parameter("u_glow", _core.glow_color)
	_sky_material.set_shader_parameter("u_sun_color", _core.sun_color)
	_sky_material.set_shader_parameter("u_sun_dir", _core.sun_direction)

	# Parámetros de nubes cúmulo
	_sky_material.set_shader_parameter("u_cloud_lit", _core.cloud_lit)
	_sky_material.set_shader_parameter("u_cloud_mid", _core.cloud_mid)
	_sky_material.set_shader_parameter("u_cloud_shade", _core.cloud_shade)
	_sky_material.set_shader_parameter("u_cloud_under", _core.cloud_under)
	_sky_material.set_shader_parameter("u_cloud_haze", _core.fog_color)

	_sky_material.set_shader_parameter("u_cloud_coverage", cloud_coverage)
	_sky_material.set_shader_parameter("u_cloud_scale", cloud_scale)
	_sky_material.set_shader_parameter("u_show_mountains", show_mountains)


## Aplica uno de los 4 presets discretos (0: Noon, 1: Afternoon, 2: Golden Hour, 3: Sunset).
func apply_preset(preset_idx: int) -> void:
	if _core != null:
		_core.apply_preset(preset_idx)
		hour = _core.current_hour
		_update_shader_parameters()


func get_core() -> PaintedSkyCore:
	return _core


func get_sky_material() -> ShaderMaterial:
	return _sky_material
