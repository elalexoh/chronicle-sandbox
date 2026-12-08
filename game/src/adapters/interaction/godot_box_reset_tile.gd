@tool
class_name GodotBoxResetTile
extends Node3D
## Adaptador @tool Editor-First para la baldosa de reinicio de cajas en salas de puzzle.
## Permite visualizar y ajustar tamaño, color y radio de interacción directamente en el editor 3D.

@export_group("Baldosa de Reinicio")
@export var tile_size: Vector3 = Vector3(1.35, 0.10, 1.35):
	set(value):
		tile_size = value
		_refresh_visuals()
@export_range(0.6, 3.0, 0.1) var interact_radius: float = 1.05

@export_group("Maqueta Visual")
@export var tile_color: Color = Color(0.28, 0.56, 0.88, 1.0):
	set(value):
		tile_color = value
		_refresh_visuals()
@export var show_label: bool = true:
	set(value):
		show_label = value
		_refresh_visuals()

var _mesh_inst: MeshInstance3D = null
var _label: Label3D = null
var _material: StandardMaterial3D = null


func _enter_tree() -> void:
	_ensure_nodes()
	_refresh_visuals()


func _ready() -> void:
	_ensure_nodes()
	_refresh_visuals()


func is_player_on_tile(player_pos: Vector3) -> bool:
	var my_pos: Vector3 = global_position if is_inside_tree() else position
	var horiz_dist: float = Vector2(player_pos.x - my_pos.x, player_pos.z - my_pos.z).length()
	return horiz_dist <= interact_radius and absf(player_pos.y - my_pos.y) <= 1.8


func _ensure_nodes() -> void:
	_mesh_inst = get_node_or_null("ResetTileMesh") as MeshInstance3D
	if _mesh_inst == null:
		_mesh_inst = MeshInstance3D.new()
		_mesh_inst.name = "ResetTileMesh"
		add_child(_mesh_inst)
	var box := _mesh_inst.mesh as BoxMesh
	if box == null:
		box = BoxMesh.new()
		_mesh_inst.mesh = box
	box.size = tile_size
	_mesh_inst.position = Vector3(0.0, tile_size.y * 0.5, 0.0)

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
	_label.position = Vector3(0.0, 0.75, 0.0)


func _refresh_visuals() -> void:
	_ensure_nodes()
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_material.emission_enabled = true
	_material.albedo_color = tile_color
	_material.emission = tile_color * 0.35
	_mesh_inst.material_override = _material

	if _label != null:
		_label.visible = show_label
		_label.text = InputDeviceCore.get_shared().format_action_prompt("interact", "Reiniciar cajas")
		_label.modulate = tile_color.lightened(0.35)
