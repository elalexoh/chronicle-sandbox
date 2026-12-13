class_name DemoIntroCrawlCore
extends RefCounted
## Núcleo puro para la pantalla de introducción narrativa (Intro Crawl).
## Gestiona el texto oficial, progreso temporal determinista y salto limpio.

const DEFAULT_INTRO_TEXT: String = (
	"En la edad antigua, los elfos otorgaron conciencia a las criaturas de Stratus.\n"
	+ "Los kobolds fueron los primeros; luego los duendes, y así algunos más.\n\n"
	+ "Siglos después nacería el primer reino, y con él las disputas entre razas.\n\n"
	+ "Cuando las siete grandes razas despertaron, los elfos se retiraron a sus grandes ciudades y fueron vistos cada vez menos.\n"
	+ "Hoy ya solo son leyendas, pero sus ciudades magníficas siguen atrayendo a aventureros y bandidos deseosos de robar sus secretos.\n\n"
	+ "Durazno, una ninfa del Pueblo Neblinoso, intenta adentrarse en esas ruinas..."
)

var scroll_duration_sec: float = 19.0
var end_hold_sec: float = 1.6

var _elapsed_sec: float = 0.0
var _finished: bool = false
var _skipped: bool = false
var _text: String = DEFAULT_INTRO_TEXT


func _init(p_scroll_duration_sec: float = 19.0, p_end_hold_sec: float = 1.6, p_text: String = DEFAULT_INTRO_TEXT) -> void:
	scroll_duration_sec = maxf(1.0, p_scroll_duration_sec)
	end_hold_sec = maxf(0.0, p_end_hold_sec)
	_text = p_text.strip_edges() if p_text.strip_edges() != "" else DEFAULT_INTRO_TEXT


func get_text() -> String:
	return _text


func reset() -> void:
	_elapsed_sec = 0.0
	_finished = false
	_skipped = false


func step(delta: float) -> void:
	if _finished or delta <= 0.0:
		return
	_elapsed_sec += delta
	if _elapsed_sec >= (scroll_duration_sec + end_hold_sec):
		_finished = true


func get_scroll_progress() -> float:
	if _finished:
		return 1.0
	return clampf(_elapsed_sec / scroll_duration_sec, 0.0, 1.0)


func is_finished() -> bool:
	return _finished


func was_skipped() -> bool:
	return _skipped


func skip() -> void:
	_skipped = true
	_finished = true
