class_name GodotClockAdapter
extends ClockPort
## Adaptador concreto que implementa ClockPort usando el reloj interno de Godot 4.


func now_msec() -> int:
	return Time.get_ticks_msec()
