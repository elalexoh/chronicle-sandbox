class_name SpellSpawner
extends Node3D
## Instancia los proyectiles descritos en un CastState en el espacio 3D
## y actúa como puente para sub-árboles TRIGGER al impactar.

signal cast_state_spawned(cast_state: CastState, origin_pos: Vector3, spawned_count: int)

@export var projectile_spawn_height: float = 0.85
@export var floor_y: float = 0.0

var combat_arena: GodotCombatArenaAdapter = null


func spawn_cast_state(
	cast_state: CastState,
	origin_pos: Vector3,
	base_direction: Vector3
) -> Array[GenericProjectile3D]:
	var spawned: Array[GenericProjectile3D] = []
	if cast_state == null or cast_state.projectiles.is_empty():
		return spawned

	var flat_dir := Vector3(base_direction.x, 0.0, base_direction.z)
	if flat_dir.length_squared() > 0.0001:
		flat_dir = flat_dir.normalized()
	else:
		flat_dir = Vector3.BACK

	var parent_node: Node = get_parent() if get_parent() != null else self
	var spawn_origin := Vector3(
		origin_pos.x,
		maxf(origin_pos.y, floor_y) + projectile_spawn_height,
		origin_pos.z
	)

	for proj_cfg in cast_state.projectiles:
		var angle_rad: float = deg_to_rad(float(proj_cfg.get("angle_offset_deg", 0.0)))
		var rotated_dir: Vector3 = flat_dir.rotated(Vector3.UP, angle_rad)

		var proj := GenericProjectile3D.new()
		parent_node.add_child(proj)
		proj.global_position = spawn_origin
		proj.setup(proj_cfg, rotated_dir, self, combat_arena, floor_y)
		spawned.append(proj)

	cast_state_spawned.emit(cast_state, spawn_origin, spawned.size())
	return spawned
