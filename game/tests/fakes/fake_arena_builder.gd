class_name FakeArenaBuilder
extends ArenaBuilderPort
## Doble de prueba (Fake) de ArenaBuilderPort que registra en memoria todas las llamadas de construcción.

var clear_calls_count: int = 0
var clear_level_calls_count: int = 0
var floors_built: Array[Dictionary] = []
var walls_built: Array[Dictionary] = []
var blocks_built: Array[Dictionary] = []
var spawn_built: bool = false
var spawn_position: Vector3 = Vector3.ZERO
var spawn_height: float = 0.0
var spawn_radius: float = 0.0
var camera_configured: bool = false
var camera_position: Vector3 = Vector3.ZERO
var camera_target: Vector3 = Vector3.ZERO
var camera_fov: float = 0.0
var last_hud_text: String = ""
var hud_updates_count: int = 0

var floor_built: bool:
	get: return not floors_built.is_empty()
var floor_size: Vector3:
	get: return floors_built[0]["size"] if not floors_built.is_empty() else Vector3.ZERO
var floor_position: Vector3:
	get: return floors_built[0]["position"] if not floors_built.is_empty() else Vector3.ZERO


func clear_arena() -> void:
	clear_calls_count += 1
	floors_built.clear()
	walls_built.clear()
	blocks_built.clear()
	spawn_built = false


func clear_level() -> void:
	clear_level_calls_count += 1
	floors_built.clear()
	walls_built.clear()
	blocks_built.clear()


func build_floor(id: String, size: Vector3, position: Vector3, color: Color = Color.WHITE) -> void:
	floors_built.append({
		"id": id,
		"size": size,
		"position": position,
		"color": color
	})


func build_wall(id: String, size: Vector3, position: Vector3, is_gate_blocker: bool = false) -> void:
	walls_built.append({
		"id": id,
		"size": size,
		"position": position,
		"is_gate_blocker": is_gate_blocker
	})


func build_elevation_block(id: String, size: Vector3, position: Vector3) -> void:
	blocks_built.append({
		"id": id,
		"size": size,
		"position": position
	})


func build_spawn_placeholder(position: Vector3, height: float, radius: float) -> void:
	spawn_built = true
	spawn_position = position
	spawn_height = height
	spawn_radius = radius


func configure_camera(position: Vector3, target: Vector3, fov: float) -> void:
	camera_configured = true
	camera_position = position
	camera_target = target
	camera_fov = fov


func update_debug_hud(text: String) -> void:
	last_hud_text = text
	hud_updates_count += 1
