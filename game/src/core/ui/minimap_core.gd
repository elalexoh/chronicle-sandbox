class_name MinimapCore
extends RefCounted
## Lógica pura de proyección y rotación del minimapa en diamante estilo NDS.
## Desacoplada del SceneTree de Godot para cálculo determinista y pruebas unitarias.

var world_bounds: Rect2 = Rect2(-10.0, -10.0, 20.0, 20.0)
var map_center_px: Vector2 = Vector2(40.0, 40.0)
var map_radius_px: float = 26.0
var camera_yaw_deg: float = -35.0


func _init(bounds: Rect2 = Rect2(-10.0, -10.0, 20.0, 20.0), yaw: float = -35.0) -> void:
	world_bounds = bounds
	camera_yaw_deg = yaw


func set_world_bounds(bounds: Rect2) -> void:
	world_bounds = bounds


func set_bounds(bounds: Rect2) -> void:
	set_world_bounds(bounds)


func set_camera_yaw(yaw: float) -> void:
	camera_yaw_deg = yaw


## Devuelve la rotación angular en radianes que debe aplicarse al contenedor/pivote del minimapa.
## En Godot 3D, una rotación de cámara yaw_deg negativa (ej. -35°) orienta la vista hacia el cuadrante
## Norte-Este. La rotación 2D en pantalla debe ser en el mismo sentido angular (deg_to_rad(camera_yaw_deg))
## para que el Norte quede alineado visualmente a la izquierda del avance en pantalla y no invertido.
func get_pivot_rotation_rad() -> float:
	return deg_to_rad(camera_yaw_deg)


## Mapea una posición 3D en el mundo a la posición local 2D dentro del pivote del minimapa.
func world_to_minimap_local_pos(world_pos: Vector3, dot_size: Vector2 = Vector2.ZERO) -> Vector2:
	var half_w: float = maxf(1.0, world_bounds.size.x * 0.5)
	var half_h: float = maxf(1.0, world_bounds.size.y * 0.5)
	var center_x: float = world_bounds.position.x + half_w
	var center_z: float = world_bounds.position.y + half_h

	var nx: float = clampf((world_pos.x - center_x) / half_w, -1.0, 1.0)
	var nz: float = clampf((world_pos.z - center_z) / half_h, -1.0, 1.0)

	var px: float = map_center_px.x + (nx * map_radius_px) - (dot_size.x * 0.5)
	var py: float = map_center_px.y + (nz * map_radius_px) - (dot_size.y * 0.5)
	return Vector2(px, py)


## Retorna la posición normalizada relativa (-1.0 a 1.0) en ambos ejes.
func get_normalized_coords(world_pos: Vector3) -> Vector2:
	var half_w: float = maxf(1.0, world_bounds.size.x * 0.5)
	var half_h: float = maxf(1.0, world_bounds.size.y * 0.5)
	var center_x: float = world_bounds.position.x + half_w
	var center_z: float = world_bounds.position.y + half_h

	var nx: float = clampf((world_pos.x - center_x) / half_w, -1.0, 1.0)
	var nz: float = clampf((world_pos.z - center_z) / half_h, -1.0, 1.0)
	return Vector2(nx, nz)
