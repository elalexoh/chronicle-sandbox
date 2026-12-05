class_name GenericProjectile3D
extends Area3D
## Proyectil genérico 3D impulsado por un diccionario compilado de CastState.
## Soporta gravedad, rebotes, Homing 3D hacia el grupo "enemies" y sub-árboles on_hit_state.

var _config: Dictionary = {}
var _velocity: Vector3 = Vector3.ZERO
var _lifetime_left: float = 2.0
var _damage: float = 10.0
var _speed: float = 14.0
var _homing_strength: float = 0.0
var _bounce_count: int = 0
var _gravity_scale: float = 0.0
var _radius: float = 0.25
var _color: Color = Color(0.45, 0.8, 1.0, 1.0)
var _on_hit_state: CastState = null
var _floor_y: float = 0.0
var _spawner: SpellSpawner = null
var _combat_arena: GodotCombatArenaAdapter = null
var _has_impacted: bool = false

var _mesh_instance: MeshInstance3D
var _collision_shape: CollisionShape3D


func setup(
	proj_config: Dictionary,
	direction: Vector3,
	spawner: SpellSpawner,
	combat_arena: GodotCombatArenaAdapter = null,
	floor_y: float = 0.0
) -> void:
	_config = proj_config
	_spawner = spawner
	_combat_arena = combat_arena
	_floor_y = floor_y

	_damage = float(proj_config.get("damage", 10.0))
	_speed = maxf(1.0, float(proj_config.get("speed", 14.0)))
	_lifetime_left = maxf(0.1, float(proj_config.get("lifetime", 2.0)))
	_homing_strength = maxf(0.0, float(proj_config.get("homing_strength", 0.0)))
	_bounce_count = maxi(0, int(proj_config.get("bounce_count", 0)))
	_gravity_scale = maxf(0.0, float(proj_config.get("gravity_scale", 0.0)))
	_radius = maxf(0.08, float(proj_config.get("projectile_radius", 0.25)))
	_color = proj_config.get("color", Color(0.45, 0.8, 1.0, 1.0))
	_on_hit_state = proj_config.get("on_hit_state", null) as CastState

	var dir_norm: Vector3 = direction.normalized() if direction.length_squared() > 0.0001 else Vector3.BACK
	_velocity = dir_norm * _speed
	if _gravity_scale > 0.0:
		_velocity.y += 3.5

	_build_visuals_and_collider()


func _ready() -> void:
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _build_visuals_and_collider() -> void:
	if _collision_shape == null:
		_collision_shape = CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = _radius
		_collision_shape.shape = sphere
		add_child(_collision_shape)

	if _mesh_instance == null:
		_mesh_instance = MeshInstance3D.new()
		var sphere_mesh := SphereMesh.new()
		sphere_mesh.radius = _radius
		sphere_mesh.height = _radius * 2.0
		sphere_mesh.radial_segments = 12
		sphere_mesh.rings = 6
		_mesh_instance.mesh = sphere_mesh
		add_child(_mesh_instance)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = _color
	mat.emission_enabled = true
	mat.emission = _color
	mat.emission_energy_multiplier = 1.6
	mat.roughness = 0.25
	_mesh_instance.material_override = mat


func _physics_process(delta: float) -> void:
	if _has_impacted:
		return

	_lifetime_left -= delta
	if _lifetime_left <= 0.0:
		queue_free()
		return

	if _homing_strength > 0.0:
		_apply_homing_3d(delta)

	if _gravity_scale > 0.0:
		_velocity.y -= 18.0 * _gravity_scale * delta

	global_position += _velocity * delta

	var min_y: float = _floor_y + _radius
	if global_position.y <= min_y:
		global_position.y = min_y
		if _bounce_count > 0:
			_bounce_count -= 1
			_velocity.y = maxf(4.5, absf(_velocity.y) * 0.78)
		else:
			_trigger_impact(global_position)


func _apply_homing_3d(delta: float) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var enemies: Array[Node] = tree.get_nodes_in_group("enemies")
	var nearest: Node3D = null
	var best_dist_sq: float = INF
	for node in enemies:
		if not (node is Node3D) or node.is_queued_for_deletion():
			continue
		var enemy_3d := node as Node3D
		var d_sq: float = global_position.distance_squared_to(enemy_3d.global_position)
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			nearest = enemy_3d

	if nearest == null:
		return

	var target_pos: Vector3 = nearest.global_position + Vector3(0.0, 0.5, 0.0)
	var desired_dir: Vector3 = (target_pos - global_position).normalized()
	var current_speed: float = maxf(1.0, _velocity.length())
	var current_dir: Vector3 = _velocity / current_speed
	var steered_dir: Vector3 = current_dir.lerp(desired_dir, clampf(_homing_strength * delta, 0.0, 1.0)).normalized()
	_velocity = steered_dir * current_speed


func _on_area_entered(area: Area3D) -> void:
	if _has_impacted or area == null or area == self:
		return
	if area.is_in_group("enemies"):
		_apply_damage_to_enemy(area)
		_trigger_impact(global_position)


func _on_body_entered(body: Node3D) -> void:
	if _has_impacted or body == null:
		return
	if body.is_in_group("player"):
		return
	if body.is_in_group("enemies"):
		_apply_damage_to_enemy(body)
		_trigger_impact(global_position)
		return
	if body.is_in_group("ground"):
		return

	## Pared / obstáculo
	if _bounce_count > 0:
		_bounce_count -= 1
		_velocity.x = -_velocity.x
		_velocity.z = -_velocity.z
	else:
		_trigger_impact(global_position)


func _apply_damage_to_enemy(enemy: Node) -> void:
	if enemy.has_method("take_damage"):
		enemy.call("take_damage", _damage, _color)
	if _combat_arena != null and enemy.has_meta("combat_target_id"):
		var target_id: String = str(enemy.get_meta("combat_target_id"))
		var hit_dir := Vector3(_velocity.x, 0.0, _velocity.z)
		if hit_dir.length_squared() > 0.0001:
			hit_dir = hit_dir.normalized()
		else:
			hit_dir = Vector3.FORWARD
		_combat_arena.apply_modular_spell_hit(target_id, int(roundf(_damage)), hit_dir, _damage >= 25.0)


func _trigger_impact(impact_pos: Vector3) -> void:
	if _has_impacted:
		return
	_has_impacted = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)

	if _on_hit_state != null and _spawner != null:
		var out_dir: Vector3 = _velocity.normalized() if _velocity.length_squared() > 0.0001 else Vector3.BACK
		_spawner.call_deferred("spawn_cast_state", _on_hit_state, impact_pos, out_dir)

	queue_free()
