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
@export_range(0.6, 3.0, 0.1) var pickup_radius: float = 1.05

@export_group("Maqueta Visual")
@export var tile_size: Vector3 = Vector3(1.35, 0.10, 1.35):
	set(value):
		tile_size = value
		_refresh_visuals()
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
var _heal_particles: CPUParticles3D = null
var _pulse_tween: Tween = null
var _player_on_tile: bool = false


func _enter_tree() -> void:
	_ensure_nodes()
	_refresh_visuals()


func _ready() -> void:
	_ensure_nodes()
	_refresh_visuals()


func is_player_on_tile(player_pos: Vector3) -> bool:
	var my_pos: Vector3 = global_position if is_inside_tree() else position
	var horiz_dist: float = Vector2(player_pos.x - my_pos.x, player_pos.z - my_pos.z).length()
	return horiz_dist <= pickup_radius and absf(player_pos.y - my_pos.y) <= 1.8


func set_player_on_tile(on_tile: bool) -> void:
	if _player_on_tile == on_tile:
		return
	_player_on_tile = on_tile
	_refresh_visuals()


func try_refill_player(player_pos: Vector3, inventory: InventoryCore) -> int:
	if inventory == null:
		return 0
	if not is_player_on_tile(player_pos):
		return 0

	var item_id: String = NacarFountainCore.resolve_magicite_item_id(element)
	var added: int = NacarFountainCore.refill_element(inventory, item_id, min_charges)
	if added > 0:
		_trigger_refill_juice()
		fountain_refilled.emit(fountain_id, element, added)
	return added


func _trigger_refill_juice() -> void:
	if not is_inside_tree():
		return
	if _mesh_inst != null:
		if _pulse_tween != null and _pulse_tween.is_valid():
			_pulse_tween.kill()
		_mesh_inst.scale = Vector3(1.18, 1.40, 1.18)
		_pulse_tween = create_tween()
		_pulse_tween.tween_property(_mesh_inst, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _heal_particles != null:
		var mat := (_heal_particles.mesh as BoxMesh).material as StandardMaterial3D if _heal_particles.mesh is BoxMesh else null
		if mat != null:
			mat.albedo_color = fountain_color.lightened(0.25)
			mat.emission = fountain_color
		_heal_particles.restart()
		_heal_particles.emitting = true


func _ensure_nodes() -> void:
	_mesh_inst = get_node_or_null("FountainMesh") as MeshInstance3D
	if _mesh_inst == null:
		_mesh_inst = MeshInstance3D.new()
		_mesh_inst.name = "FountainMesh"
		add_child(_mesh_inst)
	var tile := _mesh_inst.mesh as BoxMesh
	if tile == null:
		tile = BoxMesh.new()
		_mesh_inst.mesh = tile
	tile.size = tile_size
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

	_heal_particles = get_node_or_null("HealParticles") as CPUParticles3D
	if _heal_particles == null:
		_heal_particles = CPUParticles3D.new()
		_heal_particles.name = "HealParticles"
		_heal_particles.emitting = false
		_heal_particles.one_shot = true
		_heal_particles.explosiveness = 0.85
		_heal_particles.amount = 14
		_heal_particles.lifetime = 0.55
		_heal_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_heal_particles.emission_box_extents = Vector3(0.45, 0.05, 0.45)
		_heal_particles.direction = Vector3(0.0, 1.0, 0.0)
		_heal_particles.spread = 22.0
		_heal_particles.initial_velocity_min = 1.4
		_heal_particles.initial_velocity_max = 2.6
		_heal_particles.gravity = Vector3(0.0, -0.5, 0.0)
		_heal_particles.scale_amount_min = 0.08
		_heal_particles.scale_amount_max = 0.14
		var p_mesh := BoxMesh.new()
		p_mesh.size = Vector3.ONE
		var p_mat := StandardMaterial3D.new()
		p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		p_mat.emission_enabled = true
		p_mat.albedo_color = fountain_color.lightened(0.25)
		p_mat.emission = fountain_color
		p_mesh.material = p_mat
		_heal_particles.mesh = p_mesh
		add_child(_heal_particles)
	_heal_particles.position = Vector3(0.0, tile_size.y + 0.05, 0.0)


func _refresh_visuals() -> void:
	_ensure_nodes()
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_material.emission_enabled = true
	_material.albedo_color = fountain_color
	_material.emission = fountain_color * (0.55 if _player_on_tile else 0.30)
	_mesh_inst.material_override = _material

	if _label != null:
		_label.visible = show_label
		var prompt: String = InputDeviceCore.get_shared().format_action_prompt("interact", "Recargar %s" % element.capitalize())
		_label.text = prompt if _player_on_tile else "Baldosa Nácar\n[%s]" % element
		_label.modulate = fountain_color.lightened(0.25) if _player_on_tile else fountain_color
