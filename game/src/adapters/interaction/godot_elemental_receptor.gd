@tool
class_name GodotElementalReceptor
extends Node3D
## Adaptador @tool Editor-First para Receptores y Obstáculos Elementales en maqueta Cyclops.
## Se representa con un bloque identificado por color y Label3D; si `is_obstacle` es true,
## bloquea el paso con StaticBody3D hasta recibir el hechizo requerido.

signal activated_changed(receptor_id: String, active: bool)

@export_group("Receptor Elemental")
@export var receptor_id: String = "receptor_1":
	set(value):
		receptor_id = value
		_refresh_visuals()
@export_enum("PYRA", "CRIO", "FULGOR", "ANY") var required_element: String = "PYRA":
	set(value):
		required_element = value
		_refresh_visuals()
@export var is_obstacle: bool = false:
	set(value):
		is_obstacle = value
		_rebuild_geometry()
@export var output_target_id: String = "north_gate"
@export_range(0.5, 4.0, 0.1) var trigger_radius: float = 1.65
@export_range(0.4, 4.0, 0.05) var max_vertical_dist: float = 1.25

@export_group("Maqueta Visual (Cyclops)")
@export var block_size: Vector3 = Vector3(1.0, 1.0, 1.0):
	set(value):
		block_size = value
		_rebuild_geometry()
@export var inactive_color: Color = Color(0.28, 0.30, 0.36, 1.0):
	set(value):
		inactive_color = value
		_refresh_visuals()
@export var active_color: Color = Color(1.0, 0.52, 0.18, 1.0):
	set(value):
		active_color = value
		_refresh_visuals()
@export var show_label: bool = true:
	set(value):
		show_label = value
		_refresh_visuals()

var _core: ElementalReceptorCore = null
var _mesh_inst: MeshInstance3D = null
var _body: StaticBody3D = null
var _col_shape: CollisionShape3D = null
var _label: Label3D = null
var _material: StandardMaterial3D = null


func _ready() -> void:
	_ensure_nodes()
	_rebuild_geometry()
	_refresh_visuals()
	if not Engine.is_editor_hint():
		_core = ElementalReceptorCore.new(
			receptor_id,
			global_position if is_inside_tree() else position,
			required_element,
			trigger_radius,
			is_obstacle,
			max_vertical_dist
		)


func get_core() -> ElementalReceptorCore:
	if _core == null:
		_core = ElementalReceptorCore.new(
			receptor_id,
			global_position if is_inside_tree() else position,
			required_element,
			trigger_radius,
			is_obstacle,
			max_vertical_dist
		)
	return _core


func try_activate_by_spell(spell_pos: Vector3, element: String, spell_radius: float = 1.65) -> bool:
	var core: ElementalReceptorCore = get_core()
	core.position = global_position if is_inside_tree() else position
	core.max_vertical_dist = maxf(0.2, max_vertical_dist)
	var changed: bool = core.try_activate_by_spell(spell_pos, element, spell_radius)
	if changed:
		_apply_activation_state()
		activated_changed.emit(receptor_id, true)
	return changed


func is_activated() -> bool:
	return _core != null and _core.is_activated


func force_activate() -> void:
	var core: ElementalReceptorCore = get_core()
	if not core.is_activated:
		core.is_activated = true
		_apply_activation_state()
		activated_changed.emit(receptor_id, true)


func reset_receptor() -> void:
	if _core != null:
		_core.reset()
	_apply_activation_state()
	activated_changed.emit(receptor_id, false)


func _apply_activation_state() -> void:
	var active: bool = is_activated()
	if _col_shape != null:
		_col_shape.disabled = not is_obstacle or active
	if _mesh_inst != null:
		_mesh_inst.visible = not (is_obstacle and active)
	if _label != null:
		_label.visible = show_label and not (is_obstacle and active)
	_refresh_visuals()


func _ensure_nodes() -> void:
	_mesh_inst = get_node_or_null("BlockMesh") as MeshInstance3D
	if _mesh_inst == null:
		_mesh_inst = MeshInstance3D.new()
		_mesh_inst.name = "BlockMesh"
		add_child(_mesh_inst)

	_body = get_node_or_null("ObstacleBody") as StaticBody3D
	if _body == null:
		_body = StaticBody3D.new()
		_body.name = "ObstacleBody"
		add_child(_body)

	_col_shape = _body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if _col_shape == null:
		_col_shape = CollisionShape3D.new()
		_col_shape.name = "CollisionShape3D"
		_body.add_child(_col_shape)

	_label = get_node_or_null("DebugLabel") as Label3D
	if _label == null:
		_label = Label3D.new()
		_label.name = "DebugLabel"
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_label.pixel_size = 0.005
		_label.font_size = 22
		_label.outline_size = 6
		add_child(_label)


func _rebuild_geometry() -> void:
	_ensure_nodes()
	var box_mesh := BoxMesh.new()
	box_mesh.size = block_size
	_mesh_inst.mesh = box_mesh
	_mesh_inst.position = Vector3(0.0, block_size.y * 0.5, 0.0)

	var shape := BoxShape3D.new()
	shape.size = block_size
	_col_shape.shape = shape
	_col_shape.position = Vector3(0.0, block_size.y * 0.5, 0.0)
	_col_shape.disabled = not is_obstacle or is_activated()

	if _label != null:
		_label.position = Vector3(0.0, block_size.y + 0.45, 0.0)
	_refresh_visuals()


func _refresh_visuals() -> void:
	if _mesh_inst == null:
		return
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_material.roughness = 0.85
	var active: bool = is_activated()
	_material.albedo_color = active_color if active else inactive_color
	_material.emission_enabled = active
	if active:
		_material.emission = active_color * 0.45
	_mesh_inst.material_override = _material

	if _label != null:
		_label.visible = show_label and not (is_obstacle and active)
		var kind_tag: String = "Obstáculo" if is_obstacle else "Receptor"
		var state_tag: String = "ON" if active else "OFF"
		_label.text = "%s [%s]\n(%s: %s)" % [receptor_id, required_element, kind_tag, state_tag]
		_label.modulate = active_color if active else Color(0.95, 0.95, 0.95, 1.0)
