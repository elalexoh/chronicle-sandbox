@tool
class_name GodotPushableBox
extends Node3D
## Adaptador 3D Editor-First para cajas empujables hacia WeightSwitchMarker.
## Reutiliza geometría procedural con shader retro NDS (sin nuevos modelos Blender).

const PATH_RETRO_SHADER: String = "res://assets/shaders/retro_nds.gdshader"

@export_group("Pushable Box")
@export var box_id: String = "push_box_1"
@export var display_name: String = "Caja Pesada":
	set(value):
		display_name = value
		_refresh_visuals()
@export var box_color: Color = Color(0.58, 0.42, 0.24, 1.0):
	set(value):
		box_color = value
		_refresh_visuals()
@export_range(0.25, 1.2, 0.05) var half_extent: float = 0.45:
	set(value):
		half_extent = value
		_rebuild_box_geometry()
@export_range(32, 512, 8) var push_speed_fx32: int = 128
@export_range(0.0, 2.0, 0.25) var grid_snap_size: float = 0.0
@export var show_label: bool = true:
	set(value):
		show_label = value
		_refresh_visuals()

var _core: PushableBoxCore = null
var _mesh_inst: MeshInstance3D = null
var _collision_shape: CollisionShape3D = null
var _label: Label3D = null
var _material: StandardMaterial3D = null


func _ready() -> void:
	_ensure_nodes()
	_rebuild_box_geometry()
	_refresh_visuals()
	if not Engine.is_editor_hint() and _core == null:
		_core = PushableBoxCore.new(
			box_id,
			display_name,
			global_position if is_inside_tree() else position,
			half_extent,
			push_speed_fx32,
			grid_snap_size
		)


func bind_core(core: PushableBoxCore) -> void:
	_core = core
	if _core != null:
		box_id = _core.get_box_id()
		display_name = _core.get_display_name()
		half_extent = _core.get_half_extent()
		position = _core.get_position()
	_ensure_nodes()
	_rebuild_box_geometry()
	_refresh_visuals()


func get_core() -> PushableBoxCore:
	if _core == null:
		_core = PushableBoxCore.new(
			box_id,
			display_name,
			position,
			half_extent,
			push_speed_fx32,
			grid_snap_size
		)
	return _core


func sync_from_core() -> void:
	if _core != null:
		position = _core.get_position()


func _ensure_nodes() -> void:
	if _mesh_inst == null:
		_mesh_inst = get_node_or_null("BoxMesh") as MeshInstance3D
		if _mesh_inst == null:
			_mesh_inst = MeshInstance3D.new()
			_mesh_inst.name = "BoxMesh"
			add_child(_mesh_inst)

	var body := get_node_or_null("BoxBody") as StaticBody3D
	if body == null:
		body = StaticBody3D.new()
		body.name = "BoxBody"
		add_child(body)
	if _collision_shape == null:
		_collision_shape = body.get_node_or_null("BoxShape") as CollisionShape3D
		if _collision_shape == null:
			_collision_shape = CollisionShape3D.new()
			_collision_shape.name = "BoxShape"
			body.add_child(_collision_shape)

	if _label == null:
		_label = get_node_or_null("BoxLabel") as Label3D
		if _label == null:
			_label = Label3D.new()
			_label.name = "BoxLabel"
			_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			_label.font_size = 20
			_label.outline_size = 5
			add_child(_label)


func _rebuild_box_geometry() -> void:
	_ensure_nodes()
	var size_xz: float = half_extent * 2.0
	var box_height: float = half_extent * 1.9
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.roughness = 0.85

	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(size_xz, box_height, size_xz)
	box_mesh.material = _material
	_mesh_inst.mesh = box_mesh
	_mesh_inst.position = Vector3(0.0, box_height * 0.5, 0.0)

	var shape := BoxShape3D.new()
	shape.size = Vector3(size_xz, box_height, size_xz)
	_collision_shape.shape = shape
	_collision_shape.position = Vector3(0.0, box_height * 0.5, 0.0)

	if _label != null:
		_label.position = Vector3(0.0, box_height + 0.35, 0.0)


func _refresh_visuals() -> void:
	if _material != null:
		_material.albedo_color = box_color
	if _label != null:
		_label.visible = show_label
		_label.text = "%s\n[Empujar]" % display_name
		_label.modulate = Color(0.95, 0.85, 0.55, 1.0)
