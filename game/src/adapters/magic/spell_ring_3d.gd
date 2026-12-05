@tool
class_name SpellRing3D
extends Node3D
## Anillo de casteo en el suelo estilo FFCC.
## Al mantener el botón de casteo, el jugador desplaza este anillo en el plano XZ;
## al soltarlo, compila el mazo equipado con SpellCompiler y dispara desde el personaje hacia el anillo.

signal spell_released(cast_state: CastState, origin_pos: Vector3, ring_pos: Vector3)

@export_group("Configuración del Anillo")
@export_range(0.25, 3.0, 0.05) var ring_radius: float = 0.75:
	set(value):
		ring_radius = value
		_refresh_ring_visual()
@export var ring_color: Color = Color(0.3, 0.85, 1.0, 0.85):
	set(value):
		ring_color = value
		_refresh_ring_visual()
@export_range(1.0, 20.0, 0.5) var ring_move_speed: float = 8.0
@export_range(1.0, 20.0, 0.5) var max_distance_from_caster: float = 8.5
@export var floor_y: float = 0.02

@export_group("Varita / Mazo de Cartas")
@export var deck: Array[SpellCard] = []

@export_group("Referencias de Escena")
@export var caster_node_path: NodePath
@export var spawner_node_path: NodePath

var _ring_mesh: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _is_channeling: bool = false


func _ready() -> void:
	_ensure_ring_mesh()
	_refresh_ring_visual()
	if not Engine.is_editor_hint():
		visible = false


func _ensure_ring_mesh() -> void:
	if _ring_mesh != null and is_instance_valid(_ring_mesh):
		return
	_ring_mesh = get_node_or_null("RingMesh") as MeshInstance3D
	if _ring_mesh == null:
		_ring_mesh = MeshInstance3D.new()
		_ring_mesh.name = "RingMesh"
		add_child(_ring_mesh)
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(0.1, ring_radius - 0.1)
	torus.outer_radius = ring_radius
	torus.rings = 24
	torus.ring_segments = 12
	_ring_mesh.mesh = torus
	_ring_mesh.scale = Vector3(1.0, 0.15, 1.0)

	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = ring_color
	_ring_mesh.material_override = _ring_mat


func _refresh_ring_visual() -> void:
	if _ring_mesh == null or not is_instance_valid(_ring_mesh):
		return
	if _ring_mesh.mesh is TorusMesh:
		var torus := _ring_mesh.mesh as TorusMesh
		torus.inner_radius = maxf(0.1, ring_radius - 0.1)
		torus.outer_radius = ring_radius
	if _ring_mat != null:
		_ring_mat.albedo_color = ring_color


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var cast_held: bool = _is_cast_button_held()
	var caster: Node3D = get_node_or_null(caster_node_path) as Node3D
	var caster_pos: Vector3 = caster.global_position if caster != null else Vector3.ZERO

	if cast_held and not _is_channeling:
		_is_channeling = true
		visible = true
		var forward: Vector3 = (-caster.global_transform.basis.z) if caster != null else Vector3.FORWARD
		forward.y = 0.0
		if forward.length_squared() < 0.001:
			forward = Vector3.FORWARD
		global_position = Vector3(
			caster_pos.x + forward.normalized().x * 2.5,
			floor_y,
			caster_pos.z + forward.normalized().z * 2.5
		)

	if _is_channeling and cast_held:
		_move_ring_xz(delta, caster_pos)
		_ring_mesh.rotate_y(1.8 * delta)
	elif _is_channeling and not cast_held:
		_is_channeling = false
		visible = false
		_compile_and_fire(caster_pos)


func _is_cast_button_held() -> bool:
	if InputMap.has_action("magic_cast") and Input.is_action_pressed("magic_cast"):
		return true
	return Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)


func _move_ring_xz(delta: float, caster_pos: Vector3) -> void:
	var input_vec := Vector2.ZERO
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vec.x += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vec.x -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vec.y += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vec.y -= 1.0

	if input_vec.length_squared() > 0.001:
		input_vec = input_vec.normalized()
		global_position.x += input_vec.x * ring_move_speed * delta
		global_position.z += input_vec.y * ring_move_speed * delta

	var offset := Vector2(global_position.x - caster_pos.x, global_position.z - caster_pos.z)
	if offset.length() > max_distance_from_caster:
		offset = offset.normalized() * max_distance_from_caster
		global_position.x = caster_pos.x + offset.x
		global_position.z = caster_pos.z + offset.y
	global_position.y = floor_y


func _compile_and_fire(caster_pos: Vector3) -> void:
	var cast_state: CastState = SpellCompiler.compile(deck)
	var aim_dir := Vector3(global_position.x - caster_pos.x, 0.0, global_position.z - caster_pos.z)
	if aim_dir.length_squared() > 0.0001:
		aim_dir = aim_dir.normalized()
	else:
		aim_dir = Vector3.FORWARD

	var spawner: SpellSpawner = get_node_or_null(spawner_node_path) as SpellSpawner
	if spawner != null:
		spawner.spawn_cast_state(cast_state, caster_pos, aim_dir)
	spell_released.emit(cast_state, caster_pos, global_position)
