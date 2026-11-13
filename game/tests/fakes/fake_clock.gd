class_name FakeClock
extends ClockPort
## Doble de prueba (Fake) de ClockPort para pruebas unitarias deterministas.

var current_msec: int = 0
var calls_count: int = 0


func _init(initial_msec: int = 0) -> void:
	current_msec = initial_msec


func now_msec() -> int:
	calls_count += 1
	return current_msec


func advance_msec(delta_msec: int) -> void:
	current_msec += delta_msec
