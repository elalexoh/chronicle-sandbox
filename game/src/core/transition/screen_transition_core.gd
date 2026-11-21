class_name ScreenTransitionCore
extends RefCounted
## Núcleo lógico puro para transiciones de pantalla estilo Action-RPG / Nintendo DS.
## Gestiona la máquina de estados temporal determinista a 60 Hz y el progreso de cortinilla
## sin acoplamiento a nodos ni a la GPU de Godot.

signal transition_started(preset: int)
signal covered
signal transition_finished

enum State {
	IDLE = 0,
	FADING_OUT = 1,
	COVERED = 2,
	FADING_IN = 3,
}

enum Preset {
	FADE_BLACK = 0,
	HORIZONTAL_WIPE = 1,
	CIRCLE_IRIS = 2,
	DIAMOND_WIPE = 3,
	DIAGONAL_WIPE = 4,
	NOISE_DISSOLVE = 5,
}

var state: int = State.IDLE
var current_preset: int = Preset.FADE_BLACK
var progress: float = 0.0

var fade_out_duration: float = 0.35
var hold_duration: float = 0.05
var fade_in_duration: float = 0.35

var _timer: float = 0.0
var _on_covered_callback: Callable = Callable()


func _init(p_fade_out: float = 0.35, p_hold: float = 0.05, p_fade_in: float = 0.35) -> void:
	fade_out_duration = maxf(p_fade_out, 0.01)
	hold_duration = maxf(p_hold, 0.0)
	fade_in_duration = maxf(p_fade_in, 0.01)


## Inicia una transición de pantalla. Si ya hay una en curso, rechaza la llamada devolviendo false.
func start_transition(preset: int = Preset.FADE_BLACK, on_covered_callback: Callable = Callable()) -> bool:
	if state != State.IDLE:
		return false

	current_preset = clampi(preset, Preset.FADE_BLACK, Preset.NOISE_DISSOLVE)
	_on_covered_callback = on_covered_callback
	state = State.FADING_OUT
	progress = 0.0
	_timer = 0.0
	transition_started.emit(current_preset)
	return true


## Avanza el reloj determinista de la transición.
func step(delta: float) -> void:
	if state == State.IDLE or delta <= 0.0:
		return

	var d: float = maxf(delta, 0.0)

	match state:
		State.FADING_OUT:
			_timer += d
			progress = clampf(_timer / fade_out_duration, 0.0, 1.0)
			if _timer >= fade_out_duration - 0.0001:
				state = State.COVERED
				progress = 1.0
				_timer = 0.0
				if _on_covered_callback.is_valid():
					_on_covered_callback.call()
				covered.emit()

		State.COVERED:
			_timer += d
			progress = 1.0
			if _timer >= hold_duration - 0.0001:
				state = State.FADING_IN
				_timer = 0.0

		State.FADING_IN:
			_timer += d
			progress = 1.0 - clampf(_timer / fade_in_duration, 0.0, 1.0)
			if _timer >= fade_in_duration - 0.0001:
				state = State.IDLE
				progress = 0.0
				_timer = 0.0
				_on_covered_callback = Callable()
				transition_finished.emit()


## Indica si los controles del jugador deben estar bloqueados para evitar acciones fantasma.
func is_input_blocked() -> bool:
	return state == State.FADING_OUT or state == State.COVERED


## Indica si la transición está activa.
func is_active() -> bool:
	return state != State.IDLE


func get_state() -> int:
	return state


func get_progress() -> float:
	return progress


func get_preset() -> int:
	return current_preset


func set_durations(fade_out: float, hold: float, fade_in: float) -> void:
	fade_out_duration = maxf(fade_out, 0.01)
	hold_duration = maxf(hold, 0.0)
	fade_in_duration = maxf(fade_in, 0.01)


## Resetea la máquina a estado inactivo de forma inmediata.
func force_idle() -> void:
	state = State.IDLE
	progress = 0.0
	_timer = 0.0
	_on_covered_callback = Callable()
