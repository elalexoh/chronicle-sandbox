class_name GodotWyvernProjectile
extends Node3D
## Proyectil de fuego a distancia lanzado por el Wyvern (FIRE_BREATH).
## Avanza en línea recta XZ, impacta al jugador por proximidad y se autodestruye.

var _direction: Vector3 = Vector3.FORWARD
var _speed_mps: float = 9.5
var _damage: int = 10
var _swing_id: int = -1
var _knockback_speed: float = 5.5
var _lifetime_sec: float = 2.4
var _hit_radius: float = 0.85
var _elapsed_sec: float = 0.0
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
	var flat := Vector3(dir_xz.x, 0.0, dir_xz.z)
	_direction = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.BACK
	_speed_mps = maxf(0.5, speed_mps)
	_damage = maxi(1, damage)
	_swing_id = swing_id
	_knockback_speed = maxf(0.0, knockback_speed)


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
	var dt: float = maxf(0.0, delta)
	_elapsed_sec += dt
	if _elapsed_sec >= _lifetime_sec:
		queue_free()
		return

	var step_vec: Vector3 = _direction * (_speed_mps * dt)
	if is_inside_tree():
		global_position += step_vec
		var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		if player != null and player.is_inside_tree():
			var ppos: Vector3 = player.global_position
			var gpos: Vector3 = global_position
			var horiz_dist: float = Vector2(ppos.x - gpos.x, ppos.z - gpos.z).length()
			if horiz_dist <= _hit_radius and absf(ppos.y - gpos.y) <= 1.8:
				if player.has_method("receive_enemy_hit"):
					player.receive_enemy_hit(_damage, _direction, _knockback_speed, _swing_id, 0.8)
				queue_free()
	else:
		position += step_vec
