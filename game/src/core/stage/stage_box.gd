class_name StageBox
extends RefCounted
## Pieza de geometría pura de un Stage (suelo, muro o bloque de elevación).
## `center` es el centro geométrico de la caja y `size` sus dimensiones alineadas a ejes.
## `shape` permite extender el formato en el futuro (p. ej. rampas) sin romper los mapas existentes.

const SHAPE_BOX: String = "BOX"

var id: String = ""
var shape: String = SHAPE_BOX
var center: Vector3 = Vector3.ZERO
var size: Vector3 = Vector3.ONE


func _init(
	box_id: String = "",
	box_center: Vector3 = Vector3.ZERO,
	box_size: Vector3 = Vector3.ONE,
	box_shape: String = SHAPE_BOX
) -> void:
	id = box_id
	center = box_center
	size = box_size
	shape = box_shape


func get_half_x() -> float:
	return size.x * 0.5


func get_half_z() -> float:
	return size.z * 0.5


func get_top_y() -> float:
	return center.y + (size.y * 0.5)


## Devuelve true si el punto (en XZ) cae dentro del rectángulo reducido en `margin`.
func contains_xz(p: Vector3, margin: float = 0.0) -> bool:
	var hx: float = maxf(0.0, get_half_x() - margin)
	var hz: float = maxf(0.0, get_half_z() - margin)
	var epsilon: float = 0.0001
	return absf(p.x - center.x) <= (hx + epsilon) and absf(p.z - center.z) <= (hz + epsilon)


## Proyecta el punto (en XZ) al punto más cercano del rectángulo reducido en `margin`. Conserva `y`.
func closest_point_xz(p: Vector3, margin: float = 0.0) -> Vector3:
	var hx: float = maxf(0.0, get_half_x() - margin)
	var hz: float = maxf(0.0, get_half_z() - margin)
	return Vector3(
		clampf(p.x, center.x - hx, center.x + hx),
		p.y,
		clampf(p.z, center.z - hz, center.z + hz)
	)


func to_rect2() -> Rect2:
	return Rect2(center.x - get_half_x(), center.z - get_half_z(), size.x, size.z)


func duplicate_box() -> StageBox:
	return StageBox.new(id, center, size, shape)
