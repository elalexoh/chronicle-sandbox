@tool
class_name GodotWyvernProjectile
extends Node3D
## Proyectil de fuego a distancia lanzado por el Wyvern (FIRE_BREATH).
## Avanza en línea recta XZ, impacta al jugador por proximidad y se autodestruye.

@export_group("Projectile")
@export var projectile_color: Color = Color(1.0, 0.42, 0.08, 1.0)
@export_range(0.2, 3.0, 0.05) var hit_radius: float = 0.85:
	set(v):
		hit_radius = maxf(0.1, v)
		if _core != null:
			_core.hit_radius = hit_radius
@export_range(0.2, 10.0, 0.1) var lifetime_sec: float = 2.4:
	set(v):
		lifetime_sec = maxf(0.1, v)
		if _core != null:
			_core.lifetime_sec = lifetime_sec

var _core: WyvernProjectileCore = WyvernProjectileCore.new()
var _mesh: MeshInstance3D


func setup(
	origin_pos: Vector3,
	dir_xz: Vector3,
	speed_mps: float = 9.5,
	damage: int = 10,
	swing_id: int = -1,
	knockback_speed: float = 5.5
) -> void:
	position = origin_pos
	_core.hit_radius = hit_radius
	_core.lifetime_sec = lifetime_sec
	_core.setup(origin_pos, dir_xz, speed_mps, damage, swing_id, knockback_speed)


func _ready() -> void:
	_build_visual()


func _build_visual() -> void:
	if _mesh != null:
		return
	_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.34
	sphere.height = 0.68
	sphere.radial_segments = 10
	sphere.rings = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.42, 0.08, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.30, 0.05, 1.0)
	mat.emission_energy_multiplier = 2.2
	sphere.material = mat
	_mesh.mesh = sphere
	add_child(_mesh)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	step_projectile(delta)


func step_projectile(delta: float) -> void:
	var has_target: bool = false
	var target_pos: Vector3 = Vector3.ZERO
	var player: Node3D = null
	if is_inside_tree():
		_core.position = global_position
		player = get_tree().get_first_node_in_group("player") as Node3D
		if player != null and player.is_inside_tree():
			has_target = true
			target_pos = player.global_position
	else:
		_core.position = position

	var res: Dictionary = _core.step(delta, has_target, target_pos)
	if is_inside_tree():
		global_position = res.get("position", global_position)
	else:
		position = res.get("position", position)

	if bool(res.get("hit", false)) and player != null and player.has_method("receive_enemy_hit"):
		player.receive_enemy_hit(
			int(res.get("damage", 10)),
			res.get("direction", Vector3.BACK),
			float(res.get("knockback_speed", 5.5)),
			int(res.get("swing_id", -1)),
			float(res.get("invuln_sec", 0.8))
		)

	if bool(res.get("expired", false)):
		queue_free()
