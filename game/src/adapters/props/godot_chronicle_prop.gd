@tool
class_name GodotChronicleProp
extends Node3D
## Adaptador 3D para la Crónica Mística Flotante (`deeply_chronicle.glb`).
## Flota con movimiento senoidal, gira continuamente, emite luciérnagas mágicas orbitantes
## y reacciona cromáticamente a cualquier hechizo elemental que la impacte.

const MODEL_PATH: String = "res://assets/models/props/deeply_chronicle.glb"

@export_group("Movimiento y Flotación")
@export_range(0.2, 4.0, 0.05) var hover_height: float = 1.25:
	set(v):
		hover_height = v
		if _core != null:
			_core.hover_base_y = v
		if _pivot != null:
			_pivot.position.y = v

@export_range(0.0, 0.6, 0.01) var hover_amplitude: float = 0.12:
	set(v):
		hover_amplitude = v
		if _core != null:
			_core.hover_amplitude = v

@export_range(0.2, 8.0, 0.1) var hover_frequency: float = 2.5:
	set(v):
		hover_frequency = v
		if _core != null:
			_core.hover_frequency = v

@export_range(0.0, 10.0, 0.1) var spin_speed: float = 1.4:
	set(v):
		spin_speed = v
		if _core != null:
			_core.spin_speed_rad_per_sec = v

@export_group("Luciérnagas")
@export_range(4, 64, 1) var firefly_count: int = 24:
	set(v):
		firefly_count = v
		if _fireflies != null:
			_fireflies.amount = v

@export_range(0.4, 4.0, 0.1) var firefly_radius: float = 1.3:
	set(v):
		firefly_radius = v
		if _fireflies != null:
			_fireflies.emission_sphere_radius = v

@export_range(0.02, 0.25, 0.01) var firefly_size: float = 0.07:
	set(v):
		firefly_size = v
		_update_firefly_mesh()

@export_group("Resonancia y Color")
@export var current_color: Color = Color(0.95, 0.82, 0.40, 1.0):
	set(v):
		current_color = v
		_apply_color_to_materials(v)

@export_range(0.2, 5.0, 0.1) var emission_energy: float = 2.2:
	set(v):
		emission_energy = v
		_apply_color_to_materials(current_color)

var _core: ChronicleCore
var _pivot: Node3D
var _model_node: Node3D
var _fireflies: CPUParticles3D
var _material_override: StandardMaterial3D
var _firefly_material: StandardMaterial3D
var _floating_label: Label3D
var _label_timer: float = 0.0


func _init() -> void:
	_core = ChronicleCore.new(hover_height, hover_amplitude, hover_frequency, spin_speed)


func _ready() -> void:
	if _pivot == null:
		_build_hierarchy()
	_apply_color_to_materials(current_color)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _core == null:
		_core = ChronicleCore.new(hover_height, hover_amplitude, hover_frequency, spin_speed)

	_core.step(delta)

	if _pivot != null:
		_pivot.position.y = _core.get_current_y()
		_pivot.rotation.y = _core.get_current_yaw_rad()

	if _floating_label != null and _floating_label.visible:
		_label_timer -= delta
		_floating_label.position.y += delta * 0.8
		var frac: float = clampf(_label_timer / 1.5, 0.0, 1.0)
		_floating_label.modulate.a = frac
		if _label_timer <= 0.0:
			_floating_label.visible = false


func receive_magic_impact(element: String, _hit_pos: Vector3 = Vector3.ZERO) -> Dictionary:
	if _core == null:
		_core = ChronicleCore.new(hover_height, hover_amplitude, hover_frequency, spin_speed)

	var res: Dictionary = _core.apply_magic_hit(element)
	var new_col: Color = res.get("color", current_color)
	var msg: String = str(res.get("message", "¡Resonancia Mística!"))

	current_color = new_col
	_apply_color_to_materials(new_col)
	_show_resonance_label(msg, new_col)

	return res


func get_core() -> ChronicleCore:
	return _core


func _build_hierarchy() -> void:
	# 1. Nodo Pivot (para flotación y rotación centrada)
	_pivot = Node3D.new()
	_pivot.name = "ChroniclePivot"
	_pivot.position.y = hover_height
	add_child(_pivot)

	# 2. Instancia del modelo 3D
	_material_override = StandardMaterial3D.new()
	_material_override.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_material_override.emission_enabled = true
	_material_override.emission_energy_multiplier = emission_energy
	_material_override.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	if ResourceLoader.exists(MODEL_PATH):
		var scene := load(MODEL_PATH) as PackedScene
		if scene != null:
			_model_node = scene.instantiate() as Node3D
			_model_node.name = "ChronicleModel"
			_model_node.position = Vector3(0.0, 0.0, 0.0)
			_pivot.add_child(_model_node)
			_apply_material_recursively(_model_node, _material_override)
	else:
		# Fallback visual en caso de que no exista el archivo
		var mesh_inst := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.4, 0.6, 0.15)
		mesh_inst.mesh = box
		mesh_inst.material_override = _material_override
		_pivot.add_child(mesh_inst)

	# 3. Partículas de Luciérnagas (CPUParticles3D)
	_fireflies = CPUParticles3D.new()
	_fireflies.name = "FireflyAura"
	_fireflies.amount = firefly_count
	_fireflies.lifetime = 2.4
	_fireflies.explosiveness = 0.0
	_fireflies.randomness = 0.4
	_fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_fireflies.emission_sphere_radius = firefly_radius
	_fireflies.gravity = Vector3(0.0, 0.12, 0.0)
	_fireflies.orbit_velocity_max = 0.45
	_fireflies.orbit_velocity_min = -0.45
	_fireflies.tangential_accel_max = 0.6
	_fireflies.tangential_accel_min = -0.6

	_firefly_material = StandardMaterial3D.new()
	_firefly_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_firefly_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_firefly_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES

	_update_firefly_mesh()
	_pivot.add_child(_fireflies)

	# 4. Etiqueta 3D Flotante de Resonancia
	_floating_label = Label3D.new()
	_floating_label.name = "ResonanceLabel"
	_floating_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_floating_label.font_size = 28
	_floating_label.outline_size = 6
	_floating_label.outline_modulate = Color(0.0, 0.0, 0.0, 0.95)
	_floating_label.position = Vector3(0.0, 0.8, 0.0)
	_floating_label.visible = false
	_pivot.add_child(_floating_label)


func _update_firefly_mesh() -> void:
	if _fireflies == null:
		return
	var sphere := SphereMesh.new()
	sphere.radius = firefly_size
	sphere.height = firefly_size * 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = _firefly_material
	_fireflies.mesh = sphere


func _apply_color_to_materials(col: Color) -> void:
	if _material_override != null:
		_material_override.albedo_color = col
		_material_override.emission = col
		_material_override.emission_energy_multiplier = emission_energy

	if _firefly_material != null:
		_firefly_material.albedo_color = col.lightened(0.2)


func _apply_material_recursively(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for child in node.get_children():
		_apply_material_recursively(child, mat)


func _show_resonance_label(msg: String, col: Color) -> void:
	if _floating_label == null:
		return
	_floating_label.text = msg
	_floating_label.modulate = col.lightened(0.3)
	_floating_label.position = Vector3(0.0, 0.8, 0.0)
	_floating_label.visible = true
	_label_timer = 1.5
