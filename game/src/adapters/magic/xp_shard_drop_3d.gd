class_name XpShardDrop3D
extends Node3D
## Gema de XP / Fragmento de Hechizo que rebota al aparecer y se acelera hacia
## Durazno al entrar dentro de su radio de imán (estilo Vampire Survivors).

signal collected(xp_amount: int)

var xp_amount: int = 15
var magnet_radius: float = 4.5
var target_player: Node3D = null

var _velocity: Vector3 = Vector3.ZERO
var _is_magnetized: bool = false
var _magnet_speed: float = 4.0
var _mesh: MeshInstance3D


func setup(amount: int, spawn_pos: Vector3, player: Node3D, initial_magnet_radius: float = 4.5) -> void:
	xp_amount = maxi(5, amount)
	target_player = player
	magnet_radius = initial_magnet_radius
	global_position = spawn_pos + Vector3(0.0, 0.4, 0.0)
	var angle: float = randf() * TAU
	_velocity = Vector3(cos(angle) * 2.2, 4.2, sin(angle) * 2.2)


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.24, 0.34, 0.24)
	_mesh.mesh = box
	_mesh.rotation_degrees = Vector3(35.0, 45.0, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.95, 1.0, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.95, 1.0, 1.0)
	mat.emission_energy_multiplier = 2.0
	_mesh.material_override = mat
	add_child(_mesh)


func _physics_process(delta: float) -> void:
	if _mesh != null:
		_mesh.rotate_y(3.5 * delta)

	if target_player != null and is_instance_valid(target_player):
		var p_pos: Vector3 = target_player.global_position + Vector3(0.0, 0.65, 0.0)
		var dist: float = global_position.distance_to(p_pos)
		if dist <= magnet_radius:
			_is_magnetized = true

		if _is_magnetized:
			_magnet_speed = minf(28.0, _magnet_speed + 38.0 * delta)
			var dir: Vector3 = (p_pos - global_position).normalized()
			global_position += dir * _magnet_speed * delta
			if global_position.distance_to(p_pos) <= 0.65:
				collected.emit(xp_amount)
				queue_free()
			return

	## Rebote físico simple hasta asentarse en el suelo
	if global_position.y > 0.28 or _velocity.y > 0.0:
		_velocity.y -= 16.0 * delta
		global_position += _velocity * delta
		if global_position.y <= 0.28:
			global_position.y = 0.28
			_velocity = Vector3.ZERO
