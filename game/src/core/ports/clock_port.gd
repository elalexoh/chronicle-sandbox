class_name ClockPort
extends RefCounted
## Contrato/Puerto para abstraer la obtención de tiempo del motor Godot.
## Permite que la lógica en src/core/ sea probada de forma determinista con FakeClock.


func now_msec() -> int:
	return 0
