class_name ArenaLayoutConfig
extends RefCounted
## Configuración espacial pura del entorno 3D derivada de un StageDefinition.
## Administra dimensiones y unión de suelos múltiples, colisionadores de muros y plataformas,
## límites de forma libre, posición de spawn y cámara.

var arena_name: String = "FFCC Stage Arena"
var floor_size: Vector3 = Vector3(13.0, 0.5, 11.0)
var floor_position: Vector3 = Vector3(0.0, -0.25, 0.0)
var spawn_position: Vector3 = Vector3(0.0, 0.0, 3.8)
var spawn_capsule_height: float = 1.6
var spawn_capsule_radius: float = 0.4
var camera_position: Vector3 = Vector3(0.0, 7.6, 6.4)
var camera_target: Vector3 = Vector3(0.0, 0.75, 0.0)
var camera_fov: float = 34.0

var _floors: Array[StageBox] = []
var _elevation_blocks: Array[Dictionary] = []
var _combat_target_spawns: Array[Dictionary] = []
var _carryable_spawns: Array[Dictionary] = []
var _puzzle_config: Dictionary = {}
var _wall_colliders: Array[Dictionary] = []
var _active_definition: StageDefinition = null
var _north_gate_open: bool = false


func _init() -> void:
	apply_stage_definition(StageDefinitionBuilder.legacy_arena_stage(), false)


func apply_stage_definition(def: StageDefinition, north_gate_open: bool = false) -> void:
	if def == null:
		return

	_active_definition = def
	_north_gate_open = north_gate_open
	arena_name = def.title

	_floors = def.floors
	if not _floors.is_empty():
		var u_rect := StageGeometryMath.union_rect(_floors)
		floor_size = Vector3(u_rect.size.x, 0.5, u_rect.size.y)
		floor_position = Vector3(
			u_rect.position.x + (u_rect.size.x * 0.5),
			-0.25,
			u_rect.position.y + (u_rect.size.y * 0.5)
		)

	spawn_position = def.get_entry_spawn()

	_elevation_blocks.clear()
	for blk in def.elevation_blocks:
		_elevation_blocks.append({
			"id": blk.id,
			"position": blk.center,
			"size": blk.size
		})

	_combat_target_spawns = def.combat_target_spawns.duplicate(true)
	_carryable_spawns = def.carryable_spawns.duplicate(true)

	_puzzle_config = {
		"weight_switch_position": def.weight_switch_position,
		"crystal_pedestal_position": def.crystal_pedestal_position,
		"dungeon_gate_position": def.get_north_gate_position()
	}

	_rebuild_wall_colliders()


func get_floors() -> Array[StageBox]:
	return _floors


func get_bounds_rect() -> Rect2:
	if not _floors.is_empty():
		return StageGeometryMath.union_rect(_floors)
	return Rect2(floor_position.x - (floor_size.x * 0.5), floor_position.z - (floor_size.z * 0.5), floor_size.x, floor_size.z)


func set_north_gate_open(open_state: bool) -> void:
	if _north_gate_open != open_state:
		_north_gate_open = open_state
		_rebuild_wall_colliders()


func is_north_gate_open() -> bool:
	return _north_gate_open


func get_active_definition() -> StageDefinition:
	return _active_definition


func has_cyclops_geometry() -> bool:
	return _active_definition != null and _active_definition.has_cyclops_geometry


func has_weight_switch() -> bool:
	return _active_definition != null and _active_definition.has_weight_switch


func get_weight_switch_position() -> Vector3:
	return _active_definition.weight_switch_position if _active_definition != null else Vector3.ZERO


func has_crystal_pedestal() -> bool:
	return _active_definition != null and _active_definition.has_crystal_pedestal


func get_crystal_pedestal_position() -> Vector3:
	return _active_definition.crystal_pedestal_position if _active_definition != null else Vector3.ZERO


func has_magic_altar() -> bool:
	return _active_definition != null and _active_definition.has_magic_altar


func get_magic_altar_position() -> Vector3:
	return _active_definition.magic_altar_position if _active_definition != null else Vector3.ZERO


func has_north_gate() -> bool:
	return _active_definition != null and _active_definition.has_north_gate


func get_north_gate_position() -> Vector3:
	return _active_definition.get_north_gate_position() if _active_definition != null else Vector3.ZERO


func get_north_gate_gap_width() -> float:
	if _active_definition == null or not _active_definition.has_north_gate:
		return StageDefinition.DEFAULT_GATE_GAP_WIDTH
	return float(_active_definition.north_gate.get("gap_width", StageDefinition.DEFAULT_GATE_GAP_WIDTH))


func get_wall_colliders() -> Array[Dictionary]:
	return _wall_colliders


func get_elevation_blocks() -> Array[Dictionary]:
	return _elevation_blocks


func get_combat_target_spawns() -> Array[Dictionary]:
	return _combat_target_spawns


func get_carryable_spawns() -> Array[Dictionary]:
	return _carryable_spawns


func get_puzzle_config() -> Dictionary:
	return _puzzle_config


func resolve_wall_collisions(point: Vector3, entity_radius: float = 0.42) -> Vector3:
	var result: Vector3 = clamp_to_bounds(point, entity_radius)
	if point.y > 2.2:
		return result

	for wall in _wall_colliders:
		var wpos: Vector3 = wall.get("position", Vector3.ZERO)
		var wsize: Vector3 = wall.get("size", Vector3.ONE)
		var half_wx: float = (wsize.x * 0.5) + entity_radius
		var half_wz: float = (wsize.z * 0.5) + entity_radius

		var dx: float = result.x - wpos.x
		var dz: float = result.z - wpos.z
		if absf(dx) < half_wx and absf(dz) < half_wz:
			var pen_x: float = half_wx - absf(dx)
			var pen_z: float = half_wz - absf(dz)
			if pen_x < pen_z:
				var sign_x: float = 1.0 if dx >= 0.0 else -1.0
				result.x = wpos.x + (sign_x * half_wx)
			else:
				var sign_z: float = 1.0 if dz >= 0.0 else -1.0
				result.z = wpos.z + (sign_z * half_wz)

	return result


func is_within_bounds(point: Vector3, margin: float = 0.0) -> bool:
	if not _floors.is_empty():
		for f in _floors:
			if f.contains_xz(point, margin):
				return true
		return false

	var half_x: float = maxf(0.0, (floor_size.x * 0.5) - margin)
	var half_z: float = maxf(0.0, (floor_size.z * 0.5) - margin)
	var epsilon: float = 0.0001
	return absf(point.x - floor_position.x) <= (half_x + epsilon) and absf(point.z - floor_position.z) <= (half_z + epsilon)


func clamp_to_bounds(point: Vector3, margin: float = 0.5) -> Vector3:
	if not _floors.is_empty():
		return StageGeometryMath.clamp_to_union(_floors, point, margin)

	var half_x: float = maxf(0.0, (floor_size.x * 0.5) - margin)
	var half_z: float = maxf(0.0, (floor_size.z * 0.5) - margin)
	return Vector3(
		clampf(point.x, floor_position.x - half_x, floor_position.x + half_x),
		maxf(0.0, point.y),
		clampf(point.z, floor_position.z - half_z, floor_position.z + half_z)
	)


func _rebuild_wall_colliders() -> void:
	_wall_colliders.clear()
	if _active_definition == null:
		return

	for w in _active_definition.walls:
		_wall_colliders.append({
			"id": w.id,
			"position": w.center,
			"size": w.size
		})

	if _active_definition.has_north_gate and not _north_gate_open:
		var n_gate: Dictionary = _active_definition.north_gate
		var b_pos: Vector3 = n_gate.get("position", Vector3(0.0, 0.0, -4.8))
		var b_sz: Vector3 = n_gate.get("blocker_size", StageDefinition.DEFAULT_GATE_BLOCKER_SIZE)
		_wall_colliders.append({
			"id": "stage_north_gate_blocker",
			"position": Vector3(b_pos.x, b_sz.y * 0.5, b_pos.z),
			"size": b_sz
		})
