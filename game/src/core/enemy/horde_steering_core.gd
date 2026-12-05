class_name HordeSteeringCore
extends RefCounted
## Calculador puro de separación entre enemigos (Anti-Boid) para movimiento de hordas.
## Evita que múltiples enemigos se apilen en el mismo punto mientras persiguen al jugador.


static func compute_separation_offset(
	self_pos: Vector3,
	neighbor_positions: Array[Vector3],
	separation_radius: float = 1.25,
	separation_strength: float = 2.6
) -> Vector3:
	if neighbor_positions.is_empty() or separation_radius <= 0.001:
		return Vector3.ZERO

	var push := Vector3.ZERO
	var rad_sq: float = separation_radius * separation_radius
	var count: int = 0

	for other_pos in neighbor_positions:
		var diff := Vector3(self_pos.x - other_pos.x, 0.0, self_pos.z - other_pos.z)
		var dist_sq: float = diff.length_squared()
		if dist_sq <= 0.0001:
			## Empujón determinista si coinciden exactamente en el mismo punto
			push += Vector3(0.7, 0.0, -0.7)
			count += 1
		elif dist_sq < rad_sq:
			var dist: float = sqrt(dist_sq)
			var weight: float = (separation_radius - dist) / separation_radius
			push += (diff / dist) * weight
			count += 1

	if count == 0:
		return Vector3.ZERO

	return (push / float(count)) * separation_strength
