class_name TerrainBrushCore
extends RefCounted
## Lógica pura de pincel Splatmap (XZ -> píxel RGBA8, falloff radial y mezcla de canales).


static func create_blank_splatmap(resolution: int = TerrainBrushConfig.DEFAULT_RESOLUTION) -> Image:
	var safe_res: int = maxi(resolution, 16)
	var img := Image.create_empty(safe_res, safe_res, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	return img


static func world_to_pixel(world_xz: Vector2, bounds: Rect2, tex_size: Vector2i) -> Vector2:
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0 or tex_size.x <= 0 or tex_size.y <= 0:
		return Vector2(-1.0, -1.0)
	var u: float = (world_xz.x - bounds.position.x) / bounds.size.x
	var v: float = (world_xz.y - bounds.position.y) / bounds.size.y
	return Vector2(u * float(tex_size.x), v * float(tex_size.y))


static func pixel_to_world(pixel_xy: Vector2, bounds: Rect2, tex_size: Vector2i) -> Vector2:
	if tex_size.x <= 0 or tex_size.y <= 0:
		return bounds.position
	var u: float = pixel_xy.x / float(tex_size.x)
	var v: float = pixel_xy.y / float(tex_size.y)
	return Vector2(bounds.position.x + u * bounds.size.x, bounds.position.y + v * bounds.size.y)


static func is_world_point_in_bounds(world_xz: Vector2, bounds: Rect2, margin: float = 0.0) -> bool:
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return false
	return bounds.grow(margin).has_point(world_xz)


static func compute_falloff(dist_norm: float, hardness: float) -> float:
	var d: float = clampf(dist_norm, 0.0, 1.0)
	if d >= 1.0:
		return 0.0
	var h: float = clampf(hardness, 0.0, 0.999)
	if d <= h:
		return 1.0
	var t: float = (d - h) / maxf(1.0 - h, 0.0001)
	return 1.0 - (t * t * (3.0 - 2.0 * t))


static func blend_splat_color(current: Color, brush_type: int, weight: float) -> Color:
	var w: float = clampf(weight, 0.0, 1.0)
	var target: Color = TerrainBrushConfig.get_brush_target(brush_type)
	return current.lerp(target, w)


static func paint_dab_on_image(
	image: Image,
	world_xz: Vector2,
	bounds: Rect2,
	brush_type: int,
	radius_world: float,
	strength: float,
	hardness: float
) -> bool:
	if image == null or image.is_empty():
		return false
	if radius_world <= 0.0 or strength <= 0.0:
		return false
	if not is_world_point_in_bounds(world_xz, bounds, radius_world):
		return false

	var tex_size := Vector2i(image.get_width(), image.get_height())
	var center_px: Vector2 = world_to_pixel(world_xz, bounds, tex_size)
	var px_radius_x: float = (radius_world / bounds.size.x) * float(tex_size.x)
	var px_radius_y: float = (radius_world / bounds.size.y) * float(tex_size.y)

	var min_x: int = maxi(0, floori(center_px.x - px_radius_x))
	var max_x: int = mini(tex_size.x - 1, ceili(center_px.x + px_radius_x))
	var min_y: int = maxi(0, floori(center_px.y - px_radius_y))
	var max_y: int = mini(tex_size.y - 1, ceili(center_px.y + px_radius_y))
	if min_x > max_x or min_y > max_y:
		return false

	var modified: bool = false
	var safe_strength: float = clampf(strength, 0.0, 1.0)
	for py: int in range(min_y, max_y + 1):
		for px: int in range(min_x, max_x + 1):
			var px_world: Vector2 = pixel_to_world(Vector2(float(px) + 0.5, float(py) + 0.5), bounds, tex_size)
			var dist_world: float = px_world.distance_to(world_xz)
			if dist_world > radius_world:
				continue
			var falloff: float = compute_falloff(dist_world / radius_world, hardness)
			var weight: float = falloff * safe_strength
			if weight <= 0.0001:
				continue

			var prev: Color = image.get_pixel(px, py)
			var next: Color = blend_splat_color(prev, brush_type, weight)
			if _colors_differ_8bit(prev, next):
				image.set_pixel(px, py, next)
				modified = true
	return modified


static func paint_stroke_segment(
	image: Image,
	from_xz: Vector2,
	to_xz: Vector2,
	bounds: Rect2,
	brush_type: int,
	radius_world: float,
	strength: float,
	hardness: float
) -> bool:
	if radius_world <= 0.0:
		return false
	var dist: float = from_xz.distance_to(to_xz)
	var step_dist: float = maxf(radius_world * 0.25, 0.05)
	if dist <= step_dist * 0.5:
		return paint_dab_on_image(image, to_xz, bounds, brush_type, radius_world, strength, hardness)

	var steps: int = maxi(1, ceili(dist / step_dist))
	var any_modified: bool = false
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var pos: Vector2 = from_xz.lerp(to_xz, t)
		if paint_dab_on_image(image, pos, bounds, brush_type, radius_world, strength, hardness):
			any_modified = true
	return any_modified


static func _colors_differ_8bit(a: Color, b: Color) -> bool:
	return (
		a.r8 != b.r8
		or a.g8 != b.g8
		or a.b8 != b.b8
		or a.a8 != b.a8
	)


static func world_to_chunk_coord(world_xz: Vector2, chunk_size: float = TerrainBrushConfig.DEFAULT_SPLAT_CHUNK_SIZE) -> Vector2i:
	var safe_size: float = maxf(chunk_size, 1.0)
	return Vector2i(floori(world_xz.x / safe_size), floori(world_xz.y / safe_size))


static func chunk_coord_to_bounds(coord: Vector2i, chunk_size: float = TerrainBrushConfig.DEFAULT_SPLAT_CHUNK_SIZE) -> Rect2:
	var safe_size: float = maxf(chunk_size, 1.0)
	return Rect2(Vector2(float(coord.x) * safe_size, float(coord.y) * safe_size), Vector2(safe_size, safe_size))


static func get_overlapping_chunk_coords(
	world_xz: Vector2,
	radius_world: float,
	chunk_size: float = TerrainBrushConfig.DEFAULT_SPLAT_CHUNK_SIZE
) -> Array[Vector2i]:
	var safe_size: float = maxf(chunk_size, 1.0)
	var safe_radius: float = maxf(radius_world, 0.0)
	var min_c: Vector2i = world_to_chunk_coord(world_xz - Vector2(safe_radius, safe_radius), safe_size)
	var max_c: Vector2i = world_to_chunk_coord(world_xz + Vector2(safe_radius, safe_radius), safe_size)
	var result: Array[Vector2i] = []
	for cy: int in range(min_c.y, max_c.y + 1):
		for cx: int in range(min_c.x, max_c.x + 1):
			var coord := Vector2i(cx, cy)
			var bounds: Rect2 = chunk_coord_to_bounds(coord, safe_size)
			if bounds.grow(safe_radius).has_point(world_xz):
				result.append(coord)
	return result
