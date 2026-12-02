class_name GodotScreenTransitionAdapter
extends CanvasLayer
## Adaptador visual de transiciones de pantalla estilo Nintendo DS para Clone FFCC.
## Presenta un ColorRect en pantalla completa sobre CanvasLayer 100 con el shader
## transition.gdshader y delega la máquina de estados en ScreenTransitionCore.

@export_group("Tiempos de Transición")
@export_range(0.05, 2.0, 0.05) var fade_out_duration: float = 0.35:
	set(val):
		fade_out_duration = val
		if _core != null:
			_core.fade_out_duration = val

@export_range(0.0, 1.0, 0.05) var hold_duration: float = 0.05:
	set(val):
		hold_duration = val
		if _core != null:
			_core.hold_duration = val

@export_range(0.05, 2.0, 0.05) var fade_in_duration: float = 0.35:
	set(val):
		fade_in_duration = val
		if _core != null:
			_core.fade_in_duration = val

@export_group("Estilo Visual")
@export var base_color: Color = Color(0.04, 0.05, 0.08, 1.0):
	set(val):
		base_color = val
		_update_shader_parameters()

@export_enum("FADE_BLACK", "HORIZONTAL_WIPE", "CIRCLE_IRIS", "DIAMOND_WIPE", "DIAGONAL_WIPE", "NOISE_DISSOLVE") var default_preset: int = ScreenTransitionCore.Preset.FADE_BLACK

var _core: ScreenTransitionCore
var _color_rect: ColorRect
var _shader_material: ShaderMaterial
var _diamond_texture: ImageTexture
var _grad_linear_h: Texture2D
var _grad_linear_diag: Texture2D
var _grad_radial: Texture2D
var _noise_dissolve: Texture2D
var _is_setup_done: bool = false


func _init() -> void:
	layer = 100
	_core = ScreenTransitionCore.new(fade_out_duration, hold_duration, fade_in_duration)


func _ready() -> void:
	if not _is_setup_done:
		_setup_view()


func _setup_view() -> void:
	_is_setup_done = true

	_color_rect = ColorRect.new()
	_color_rect.name = "TransitionRect"
	_color_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_color_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_color_rect.visible = false

	# Cargar shader defensivamente
	var shader_path: String = "res://src/shaders/transitions/transition.gdshader"
	if ResourceLoader.exists(shader_path):
		var shader := load(shader_path) as Shader
		if shader != null:
			_shader_material = ShaderMaterial.new()
			_shader_material.shader = shader
			_color_rect.material = _shader_material

	_diamond_texture = _generate_procedural_diamond_texture(32)

	# Cargar texturas de gradientes y ruidos si existen
	var path_lh: String = "res://assets/textures/transitions/grad_linear_h.tres"
	if ResourceLoader.exists(path_lh):
		_grad_linear_h = load(path_lh) as Texture2D

	var path_diag: String = "res://assets/textures/transitions/grad_linear_diag.tres"
	if ResourceLoader.exists(path_diag):
		_grad_linear_diag = load(path_diag) as Texture2D

	var path_rad: String = "res://assets/textures/transitions/grad_radial.tres"
	if ResourceLoader.exists(path_rad):
		_grad_radial = load(path_rad) as Texture2D

	var path_noise: String = "res://assets/textures/transitions/noise_dissolve.tres"
	if ResourceLoader.exists(path_noise):
		_noise_dissolve = load(path_noise) as Texture2D

	add_child(_color_rect)
	_update_shader_parameters()


func _process(delta: float) -> void:
	if _core == null or not _core.is_active():
		if _color_rect != null and _color_rect.visible:
			_color_rect.visible = false
			_color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return

	_core.step(delta)
	_sync_visuals()


func _sync_visuals() -> void:
	if _color_rect == null:
		return

	if not _color_rect.visible:
		_color_rect.visible = true
		_color_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	var prog: float = _core.get_progress()
	if _shader_material != null:
		_shader_material.set_shader_parameter("factor", prog)
		var vp_size := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280.0, 720.0)
		_shader_material.set_shader_parameter("node_resolution", vp_size)


## Inicia una transición hacia una nueva escena de forma segura.
func transition_to_scene(scene_path: String, preset: int = -1) -> void:
	var target_preset: int = default_preset if preset < 0 else preset
	_prepare_preset(target_preset)

	_core.start_transition(target_preset, func() -> void:
		if scene_path.is_empty():
			return
		var tree := get_tree()
		if tree == null:
			return
		var packed := ResourceLoader.load(scene_path) as PackedScene
		if packed == null:
			tree.change_scene_to_file(scene_path)
			return
		var old_scene: Node = tree.current_scene
		if old_scene != null:
			old_scene.queue_free()
		var next_scene: Node = packed.instantiate()
		if next_scene != null:
			tree.root.add_child(next_scene)
			tree.current_scene = next_scene
	)
	_sync_visuals()


## Ejecuta una acción arbitraria en pantalla cubierta (ej. cargar siguiente sala o puzzle).
func is_transitioning() -> bool:
	return _core != null and _core.state != ScreenTransitionCore.State.IDLE


func transition_action(action: Callable, preset: int = -1) -> bool:
	var target_preset: int = default_preset if preset < 0 else preset
	_prepare_preset(target_preset)

	var started: bool = _core.start_transition(target_preset, action)
	_sync_visuals()
	return started


func _prepare_preset(preset: int) -> void:
	if _shader_material == null:
		return

	_shader_material.set_shader_parameter("base_color", base_color)
	match preset:
		ScreenTransitionCore.Preset.FADE_BLACK:
			_shader_material.set_shader_parameter("gradient_texture", null)
			_shader_material.set_shader_parameter("use_shape_texture", false)
			_shader_material.set_shader_parameter("width", 0.05)

		ScreenTransitionCore.Preset.HORIZONTAL_WIPE:
			_shader_material.set_shader_parameter("gradient_texture", _grad_linear_h)
			_shader_material.set_shader_parameter("gradient_fixed", false)
			_shader_material.set_shader_parameter("use_shape_texture", false)
			_shader_material.set_shader_parameter("width", 0.3)

		ScreenTransitionCore.Preset.DIAGONAL_WIPE:
			_shader_material.set_shader_parameter("gradient_texture", _grad_linear_diag)
			_shader_material.set_shader_parameter("gradient_fixed", true)
			_shader_material.set_shader_parameter("use_shape_texture", false)
			_shader_material.set_shader_parameter("width", 0.3)

		ScreenTransitionCore.Preset.CIRCLE_IRIS:
			_shader_material.set_shader_parameter("gradient_texture", _grad_radial)
			_shader_material.set_shader_parameter("gradient_fixed", true)
			_shader_material.set_shader_parameter("use_shape_texture", false)
			_shader_material.set_shader_parameter("width", 0.2)

		ScreenTransitionCore.Preset.DIAMOND_WIPE:
			_shader_material.set_shader_parameter("gradient_texture", _grad_linear_diag)
			_shader_material.set_shader_parameter("gradient_fixed", true)
			_shader_material.set_shader_parameter("use_shape_texture", true)
			if _diamond_texture != null:
				_shader_material.set_shader_parameter("shape_texture", _diamond_texture)
			_shader_material.set_shader_parameter("shape_tiling", 24.0)
			_shader_material.set_shader_parameter("shape_rotation", 0.0)
			_shader_material.set_shader_parameter("shape_feathering", 0.05)
			_shader_material.set_shader_parameter("shape_threshold", 1.0)
			_shader_material.set_shader_parameter("width", 0.4)

		ScreenTransitionCore.Preset.NOISE_DISSOLVE:
			_shader_material.set_shader_parameter("gradient_texture", _noise_dissolve)
			_shader_material.set_shader_parameter("gradient_fixed", false)
			_shader_material.set_shader_parameter("use_shape_texture", false)
			_shader_material.set_shader_parameter("width", 0.35)


func _update_shader_parameters() -> void:
	if _shader_material == null:
		return
	_shader_material.set_shader_parameter("base_color", base_color)


## Genera una textura en escala de grises con forma de rombo procedural.
func _generate_procedural_diamond_texture(size: int = 32) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_L8)
	var half: float = float(size) * 0.5
	for y in range(size):
		for x in range(size):
			var dx: float = absf(float(x) - half + 0.5) / half
			var dy: float = absf(float(y) - half + 0.5) / half
			var dist: float = dx + dy
			var val: float = clampf(dist, 0.0, 1.0)
			img.set_pixel(x, y, Color(val, val, val, 1.0))
	return ImageTexture.create_from_image(img)


func get_core() -> ScreenTransitionCore:
	return _core


func get_color_rect() -> ColorRect:
	return _color_rect


func is_input_blocked() -> bool:
	return _core != null and _core.is_input_blocked()
