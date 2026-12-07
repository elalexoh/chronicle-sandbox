@tool
class_name GodotNacarFountain
extends Node3D
## Adaptador @tool Editor-First para Fuente de Nácar en salas de puzzle.
## Recarga automáticamente la Bolsa de Nácar del jugador al acercarse.

signal fountain_refilled(fountain_id: String, element: String, added_amount: int)

@export_group("Fuente de Nácar")
@export var fountain_id: String = "nacar_pyra":
	set(value):
		fountain_id = value
		_refresh_visuals()
@export_enum("PYRA", "CRIO", "FULGOR", "VITA") var element: String = "PYRA":
	set(value):
		element = value
		_refresh_visuals()
@export_range(1, 10, 1) var min_charges: int = 5
@export_range(0.6, 3.0, 0.1) var pickup_radius: float = 1.45

@export_group("Maqueta Visual")
@export var fountain_color: Color = Color(0.96, 0.44, 0.24, 1.0):
	set(value):
		fountain_color = value
		_refresh_visuals()
@export var show_label: bool = true:
	set(value):
		show_label = value
		_refresh_visuals()

var _mesh_inst: MeshInstance3D = null
var _label: Label3D = null
var _material: StandardMaterial3D = null


func _ready() -> void:
	_ensure_nodes()
	_refresh_visuals()


func try_refill_player(player_pos: Vector3, inventory: InventoryCore) -> int:
	if inventory == null:
		return 0
	var my_pos: Vector3 = global_position if is_inside_tree() else position
	var horiz_dist: float = Vector2(player_pos.x - my_pos.x, player_pos.z - my_pos.z).length()
	if horiz_dist > pickup_radius or absf(player_pos.y - my_pos.y) > 1.8:
		return 0

	var item_id: String = NacarFountainCore.resolve_magicite_item_id(element)
	var added: int = NacarFountainCore.refill_element(inventory, item_id, min_charges)
	if added > 0:
		fountain_refilled.emit(fountain_id, element, added)
	return added


func _ensure_nodes() -> void:
	_mesh_inst = get_node_or_null("FountainMesh") as MeshInstance3D
	if _mesh_inst == null:
		_mesh_inst = MeshInstance3D.new()
		_mesh_inst.name = "FountainMesh"
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.38
		cyl.bottom_radius = 0.48
		cyl.height = 0.75
		cyl.radial_segments = 8
		_mesh_inst.mesh = cyl
		_mesh_inst.position = Vector3(0.0, 0.375, 0.0)
		add_child(_mesh_inst)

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
		_label.position = Vector3(0.0, 1.25, 0.0)
		add_child(_label)


func _refresh_visuals() -> void:
	_ensure_nodes()
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_material.emission_enabled = true
	_material.albedo_color = fountain_color
	_material.emission = fountain_color * 0.35
	_mesh_inst.material_override = _material

	if _label != null:
		_label.visible = show_label
		_label.text = "Fuente Nácar\n[%s]" % element
		_label.modulate = fountain_color
