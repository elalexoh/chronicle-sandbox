@tool
class_name ToonHatchingSandbox
extends Node3D
## Sala de pruebas interactiva para el Toon Hatching Shader en Blanco y Negro.
## Contiene únicamente un cubo simple en el origen afectado por el shader y una
## fuente de iluminación orbital con indicador visual 3D.
## - Stick Izquierdo / WASD: Rota el cubo.
## - Stick Derecho / Flechas: Rota la fuente de iluminación.

const PATH_BOOT_SELECTOR: String = "res://src/scenes/boot_selector.tscn"
const PATH_TOON_HATCHING_SHADER: String = "res://assets/shaders/toon_hatching.gdshader"

@export_group("Paleta Blanco y Negro")
@export var paper_color: Color = Color(1.0, 1.0, 1.0, 1.0):
	set(val):
		paper_color = val
		_sync_shader_parameters()

@export var ink_color: Color = Color(0.06, 0.06, 0.07, 1.0):
	set(val):
		ink_color = val
		_sync_shader_parameters()

@export_group("Bandas Toon (Cuts & Wrap)")
@export_range(1, 8, 1) var cuts: int = 4:
	set(val):
		cuts = clampi(val, 1, 8)
		_sync_shader_parameters()

@export_range(-1.0, 1.0, 0.01) var wrap: float = 0.05:
	set(val):
		wrap = clampf(val, -1.0, 1.0)
		_sync_shader_parameters()

@export_range(0.5, 8.0, 0.05) var steepness: float = 1.0:
	set(val):
		steepness = clampf(val, 0.5, 8.0)
		_sync_shader_parameters()

@export var use_attenuation: bool = true:
	set(val):
		use_attenuation = val
		_sync_shader_parameters()

@export_group("Patrón de Hatching")
@export_range(1.0, 40.0, 0.25) var hatch_scale: float = 8.0:
	set(val):
		hatch_scale = clampf(val, 1.0, 40.0)
		_sync_shader_parameters()

@export_range(0.05, 0.90, 0.01) var hatch_thickness: float = 0.32:
	set(val):
		hatch_thickness = clampf(val, 0.05, 0.90)
		_sync_shader_parameters()

@export_range(0.0, 180.0, 1.0) var hatch_angle_deg: float = 45.0:
	set(val):
		hatch_angle_deg = clampf(val, 0.0, 180.0)
		_sync_shader_parameters()

@export var darkest_solid_ink: bool = true:
	set(val):
		darkest_solid_ink = val
		_sync_shader_parameters()

@export var use_local_triplanar: bool = true:
	set(val):
		use_local_triplanar = val
		_sync_shader_parameters()

@export_range(1.0, 16.0, 0.5) var triplanar_sharpness: float = 6.0:
	set(val):
		triplanar_sharpness = clampf(val, 1.0, 16.0)
		_sync_shader_parameters()

@export var use_hatch_texture: bool = false:
	set(val):
		use_hatch_texture = val
		_sync_shader_parameters()

@export var hatch_texture: Texture2D = null:
	set(val):
		hatch_texture = val
		_sync_shader_parameters()

@export_group("Rim & Specular")
@export var use_specular: bool = false:
	set(val):
		use_specular = val
		_sync_shader_parameters()

@export_range(0.0, 1.0, 0.05) var specular_strength: float = 0.5:
	set(val):
		specular_strength = clampf(val, 0.0, 1.0)
		_sync_shader_parameters()

@export_range(1.0, 64.0, 1.0) var specular_shininess: float = 16.0:
	set(val):
		specular_shininess = clampf(val, 1.0, 64.0)
		_sync_shader_parameters()

@export var use_rim: bool = false:
	set(val):
		use_rim = val
		_sync_shader_parameters()

@export_range(0.5, 16.0, 0.25) var rim_width: float = 4.0:
	set(val):
		rim_width = clampf(val, 0.5, 16.0)
		_sync_shader_parameters()

@export_range(0.0, 1.0, 0.05) var rim_threshold: float = 0.65:
	set(val):
		rim_threshold = clampf(val, 0.0, 1.0)
		_sync_shader_parameters()

@export_group("Controles y Rotación")
@export_range(0.2, 6.0, 0.1) var cube_rotation_speed: float = 2.2:
	set(val):
		cube_rotation_speed = maxf(0.2, val)
		if _core != null:
			_core.set_speeds(cube_rotation_speed, light_rotation_speed)

@export_range(0.2, 6.0, 0.1) var light_rotation_speed: float = 2.0:
	set(val):
		light_rotation_speed = maxf(0.2, val)
		if _core != null:
			_core.set_speeds(cube_rotation_speed, light_rotation_speed)

@export_range(1.0, 8.0, 0.1) var light_orbit_radius: float = 2.6:
	set(val):
		light_orbit_radius = maxf(1.0, val)
		if _core != null:
			_core.set_orbit_radius(light_orbit_radius)
			_apply_transforms_from_core()

var _core: ToonHatchingSandboxCore = ToonHatchingSandboxCore.new()
var _cube_mesh: MeshInstance3D
var _light_rig: Node3D
var _directional_light: DirectionalLight3D
var _light_indicator: MeshInstance3D
var _camera: Camera3D
var _shader_material: ShaderMaterial
var _status_label: Label


func _ready() -> void:
	_core.set_speeds(cube_rotation_speed, light_rotation_speed)
	_core.set_orbit_radius(light_orbit_radius)
	_bind_or_create_nodes()
	_sync_shader_parameters()
	_apply_transforms_from_core()
	_update_hud_text()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var left_stick := _read_left_stick_input()
	var right_stick := _read_right_stick_input()
	step_simulation(left_stick, right_stick, delta)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var key_evt := event as InputEventKey
		match key_evt.keycode:
			KEY_R:
				reset_orientation()
			KEY_1:
				cuts = max(1, cuts - 1)
			KEY_2:
				cuts = min(8, cuts + 1)
			KEY_3:
				hatch_scale = maxf(1.0, hatch_scale - 1.0)
			KEY_4:
				hatch_scale = minf(40.0, hatch_scale + 1.0)
			KEY_5:
				hatch_thickness = maxf(0.05, hatch_thickness - 0.04)
			KEY_6:
				hatch_thickness = minf(0.90, hatch_thickness + 0.04)
			KEY_ESCAPE:
				if get_tree() != null and ResourceLoader.exists(PATH_BOOT_SELECTOR):
					get_tree().change_scene_to_file(PATH_BOOT_SELECTOR)
	elif event is InputEventJoypadButton and event.pressed:
		var joy_btn := event as InputEventJoypadButton
		match joy_btn.button_index:
			JOY_BUTTON_BACK, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK:
				reset_orientation()
			JOY_BUTTON_DPAD_LEFT:
				cuts = max(1, cuts - 1)
			JOY_BUTTON_DPAD_RIGHT:
				cuts = min(8, cuts + 1)
			JOY_BUTTON_DPAD_DOWN:
				hatch_scale = maxf(1.0, hatch_scale - 1.0)
			JOY_BUTTON_DPAD_UP:
				hatch_scale = minf(40.0, hatch_scale + 1.0)


func step_simulation(left_stick: Vector2, right_stick: Vector2, dt: float) -> void:
	_core.step_rotation(left_stick, right_stick, dt)
	_apply_transforms_from_core()
	_update_hud_text()


func reset_orientation() -> void:
	_core.reset()
	_apply_transforms_from_core()
	_update_hud_text()


func get_core() -> ToonHatchingSandboxCore:
	return _core


func get_cube_mesh() -> MeshInstance3D:
	return _cube_mesh


func get_directional_light() -> DirectionalLight3D:
	return _directional_light


func get_light_indicator() -> MeshInstance3D:
	return _light_indicator


func get_shader_material() -> ShaderMaterial:
	return _shader_material


func _bind_or_create_nodes() -> void:
	_camera = get_node_or_null("Camera3D") as Camera3D
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		_camera.position = Vector3(0.0, 1.1, 4.2)
		_camera.fov = 38.0
		add_child(_camera)
	if _camera.is_inside_tree():
		_camera.look_at(Vector3.ZERO, Vector3.UP)

	_cube_mesh = get_node_or_null("HatchingCube") as MeshInstance3D
	if _cube_mesh == null:
		_cube_mesh = MeshInstance3D.new()
		_cube_mesh.name = "HatchingCube"
		var box := BoxMesh.new()
		box.size = Vector3(1.6, 1.6, 1.6)
		_cube_mesh.mesh = box
		add_child(_cube_mesh)

	_shader_material = _cube_mesh.material_override as ShaderMaterial
	if _shader_material == null and _cube_mesh.mesh != null:
		_shader_material = _cube_mesh.get_surface_override_material(0) as ShaderMaterial
	if _shader_material == null:
		_shader_material = ShaderMaterial.new()
		if ResourceLoader.exists(PATH_TOON_HATCHING_SHADER):
			_shader_material.shader = load(PATH_TOON_HATCHING_SHADER) as Shader
		_cube_mesh.material_override = _shader_material
	elif _shader_material.shader == null and ResourceLoader.exists(PATH_TOON_HATCHING_SHADER):
		_shader_material.shader = load(PATH_TOON_HATCHING_SHADER) as Shader

	_light_rig = get_node_or_null("LightRig") as Node3D
	if _light_rig == null:
		_light_rig = Node3D.new()
		_light_rig.name = "LightRig"
		add_child(_light_rig)

	_directional_light = _light_rig.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if _directional_light == null:
		_directional_light = DirectionalLight3D.new()
		_directional_light.name = "DirectionalLight3D"
		_directional_light.light_energy = 1.0
		_directional_light.shadow_enabled = false
		_light_rig.add_child(_directional_light)

	_light_indicator = _light_rig.get_node_or_null("LightIndicator") as MeshInstance3D
	if _light_indicator == null:
		_light_indicator = MeshInstance3D.new()
		_light_indicator.name = "LightIndicator"
		var sphere := SphereMesh.new()
		sphere.radius = 0.12
		sphere.height = 0.24
		_light_indicator.mesh = sphere
		var ind_mat := StandardMaterial3D.new()
		ind_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ind_mat.albedo_color = Color(1.0, 0.95, 0.75, 1.0)
		_light_indicator.material_override = ind_mat
		_light_rig.add_child(_light_indicator)

	_status_label = get_node_or_null("HUDLayer/MarginContainer/VBoxContainer/StatusLabel") as Label


func _sync_shader_parameters() -> void:
	if _shader_material == null:
		return
	_shader_material.set_shader_parameter("paper_color", paper_color)
	_shader_material.set_shader_parameter("ink_color", ink_color)
	_shader_material.set_shader_parameter("cuts", cuts)
	_shader_material.set_shader_parameter("wrap", wrap)
	_shader_material.set_shader_parameter("steepness", steepness)
	_shader_material.set_shader_parameter("use_attenuation", use_attenuation)
	_shader_material.set_shader_parameter("hatch_scale", hatch_scale)
	_shader_material.set_shader_parameter("hatch_thickness", hatch_thickness)
	_shader_material.set_shader_parameter("hatch_angle_deg", hatch_angle_deg)
	_shader_material.set_shader_parameter("darkest_solid_ink", darkest_solid_ink)
	_shader_material.set_shader_parameter("use_local_triplanar", use_local_triplanar)
	_shader_material.set_shader_parameter("triplanar_sharpness", triplanar_sharpness)
	_shader_material.set_shader_parameter("use_hatch_texture", use_hatch_texture)
	_shader_material.set_shader_parameter("hatch_texture", hatch_texture)
	_shader_material.set_shader_parameter("use_specular", use_specular)
	_shader_material.set_shader_parameter("specular_strength", specular_strength)
	_shader_material.set_shader_parameter("specular_shininess", specular_shininess)
	_shader_material.set_shader_parameter("use_rim", use_rim)
	_shader_material.set_shader_parameter("rim_width", rim_width)
	_shader_material.set_shader_parameter("rim_threshold", rim_threshold)
	_update_hud_text()


func _apply_transforms_from_core() -> void:
	if _cube_mesh != null:
		_cube_mesh.rotation = _core.get_cube_rotation()

	if _light_rig != null:
		var light_pos: Vector3 = _core.get_light_position()
		_light_rig.position = light_pos
		var dir: Vector3 = _core.get_light_direction()
		if dir.length_squared() > 0.0001:
			var up_vec := Vector3.UP
			if absf(dir.dot(Vector3.UP)) > 0.98:
				up_vec = Vector3.FORWARD
			_light_rig.basis = Basis.looking_at(dir, up_vec)


func _read_left_stick_input() -> Vector2:
	var vec := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	)
	if vec.length() < ToonHatchingSandboxCore.DEFAULT_DEADZONE:
		vec = Vector2.ZERO

	var kb := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_D):
		kb.x += 1.0
	if Input.is_physical_key_pressed(KEY_A):
		kb.x -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		kb.y += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		kb.y -= 1.0

	if kb != Vector2.ZERO:
		return kb.normalized()
	return vec


func _read_right_stick_input() -> Vector2:
	var vec := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	)
	if vec.length() < ToonHatchingSandboxCore.DEFAULT_DEADZONE:
		vec = Vector2.ZERO

	var kb := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if Input.is_physical_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_physical_key_pressed(KEY_DOWN):
		kb.y -= 1.0
	if Input.is_physical_key_pressed(KEY_UP):
		kb.y += 1.0

	if kb != Vector2.ZERO:
		return kb.normalized()
	return vec


func _update_hud_text() -> void:
	if _status_label == null:
		return
	var c_rot := _core.get_cube_rotation()
	var l_yaw := rad_to_deg(_core.get_light_yaw_rad())
	var l_pitch := rad_to_deg(_core.get_light_pitch_rad())
	_status_label.text = (
		"TOON HATCHING SHADER (B/N)\n"
		+ "Cubo Rot (Pitch/Yaw): (%.1f°, %.1f°)  |  Luz Órbita (Yaw/Pitch): (%.1f°, %.1f°)\n"
		% [rad_to_deg(c_rot.x), rad_to_deg(c_rot.y), l_yaw, l_pitch]
		+ "Cuts: %d  |  Hatch Scale: %.1f  |  Grosor: %.2f  |  Ángulo: %.0f°\n"
		% [cuts, hatch_scale, hatch_thickness, hatch_angle_deg]
		+ "[Stick Izq / WASD] Rotar Cubo   [Stick Der / Flechas] Rotar Luz   [D-Pad / 1-6] Ajustar Cortes/Escala   [R / Back] Reset   [ESC] Volver"
	)
