class_name FoliageBrushCore
extends RefCounted
## Lógica pura para dispersión, alineación a normal y borrado de follaje sobre superficies.


static func is_slope_valid(normal: Vector3, min_up_dot: float = TerrainBrushConfig.DEFAULT_MIN_UP_DOT) -> bool:
	if normal.length_squared() <= 0.0001:
		return false
	return normal.normalized().dot(Vector3.UP) >= clampf(min_up_dot, -1.0, 1.0)


static func compute_instance_transform(
	pos: Vector3,
	normal: Vector3,
	align_strength: float,
	yaw_rad: float,
	scale_factor: float
) -> Transform3D:
	var n: Vector3 = normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var up_vec: Vector3 = Vector3.UP.lerp(n, clampf(align_strength, 0.0, 1.0)).normalized()

	var ref_forward := Vector3.FORWARD
	if absf(up_vec.dot(ref_forward)) > 0.99:
		ref_forward = Vector3.RIGHT

	var right: Vector3 = up_vec.cross(ref_forward).normalized()
	var forward: Vector3 = right.cross(up_vec).normalized()
	var basis := Basis(right, up_vec, forward)
	basis = basis.rotated(up_vec, yaw_rad)
	var safe_scale: float = maxf(scale_factor, 0.05)
	basis = basis.scaled(Vector3.ONE * safe_scale)
	return Transform3D(basis, pos)


static func generate_candidate_offsets(
	center_xz: Vector2,
	radius: float,
	min_spacing: float,
	seed_val: int = 1
) -> Array[Vector2]:
	var candidates: Array[Vector2] = []
	if radius <= 0.0:
		return candidates
	var step: float = maxf(min_spacing, 0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var half_cells: int = ceili(radius / step)
	var radius_sq: float = radius * radius
	for gz: int in range(-half_cells, half_cells + 1):
		for gx: int in range(-half_cells, half_cells + 1):
			var jx: float = rng.randf_range(-0.38, 0.38) * step
			var jz: float = rng.randf_range(-0.38, 0.38) * step
			var offset := Vector2(float(gx) * step + jx, float(gz) * step + jz)
			if offset.length_squared() <= radius_sq:
				candidates.append(center_xz + offset)
	return candidates


static func filter_non_overlapping_points(
	candidates_xz: Array[Vector2],
	existing_positions: PackedVector3Array,
	min_spacing: float
) -> Array[Vector2]:
	var accepted: Array[Vector2] = []
	var safe_spacing: float = maxf(min_spacing, 0.05)
	var min_sq: float = safe_spacing * safe_spacing

	for cand: Vector2 in candidates_xz:
		var blocked: bool = false
		for i: int in range(existing_positions.size()):
			var ex: Vector3 = existing_positions[i]
			var dx: float = cand.x - ex.x
			var dz: float = cand.y - ex.z
			if (dx * dx + dz * dz) < min_sq:
				blocked = true
				break
		if blocked:
			continue
		for prev: Vector2 in accepted:
			if cand.distance_squared_to(prev) < min_sq:
				blocked = true
				break
		if not blocked:
			accepted.append(cand)
	return accepted


static func filter_erase_indices(
	existing_transforms: Array[Transform3D],
	center: Vector3,
	radius: float
) -> PackedInt32Array:
	var indices := PackedInt32Array()
	if radius <= 0.0:
		return indices
	var radius_sq: float = radius * radius
	for i: int in range(existing_transforms.size()):
		if existing_transforms[i].origin.distance_squared_to(center) <= radius_sq:
			indices.append(i)
	return indices
