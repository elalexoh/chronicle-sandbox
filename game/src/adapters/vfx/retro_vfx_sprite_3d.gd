@tool
class_name RetroVFXSprite3D
extends Sprite3D
## Reproductor de efectos visuales 3D con estilo retro pixel-art (Flipbook / Sprite secuencial).
## Permite proyectar animaciones como calcomanías planas sobre el suelo (axis = AXIS_Y)
## o billboards verticales, con modos LOOP y ONESHOT y soporte headless robusto.

signal animation_finished

enum PlayMode { LOOP, ONESHOT }

@export_group("Retro VFX")
@export var play_mode: PlayMode = PlayMode.LOOP
@export_range(1.0, 60.0, 1.0) var fps: float = 30.0
@export var auto_advance: bool = true

var frame_textures: Array[Texture2D] = []
var current_frame_idx: int = 0
var is_playing: bool = true

var _time_accumulator: float = 0.0


func _init() -> void:
	axis = Vector3.AXIS_Y
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = false
	double_sided = true
	render_priority = 1
	pixel_size = 0.008


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if auto_advance and is_playing:
		advance(delta)


func setup_frames(textures: Array[Texture2D], target_fps: float = 30.0, mode: PlayMode = PlayMode.LOOP) -> void:
	frame_textures = textures
	fps = target_fps
	play_mode = mode
	current_frame_idx = 0
	_time_accumulator = 0.0
	is_playing = true
	_update_current_texture()


func set_overlay_mode(enabled: bool) -> void:
	no_depth_test = enabled
	render_priority = 10 if enabled else 1


func load_frames_from_dir(dir_path: String, prefix: String, count: int, target_fps: float = 30.0, mode: PlayMode = PlayMode.LOOP) -> void:
	frame_textures.clear()
	fps = target_fps
	play_mode = mode
	current_frame_idx = 0
	_time_accumulator = 0.0
	is_playing = true

	for i in range(count):
		var file_path := "%s/%s_%03d.png" % [dir_path, prefix, i]
		if ResourceLoader.exists(file_path):
			var tex := load(file_path) as Texture2D
			if tex != null:
				frame_textures.append(tex)

	_update_current_texture()


func play() -> void:
	is_playing = true


func pause() -> void:
	is_playing = false


func stop() -> void:
	is_playing = false
	current_frame_idx = 0
	_time_accumulator = 0.0
	_update_current_texture()


func advance(delta: float) -> void:
	if frame_textures.is_empty():
		return

	if not is_playing:
		return

	_time_accumulator += delta
	var frame_duration: float = 1.0 / maxf(fps, 1.0)
	const EPS: float = 0.0001

	while (_time_accumulator + EPS) >= frame_duration:
		_time_accumulator = maxf(0.0, _time_accumulator - frame_duration)
		current_frame_idx += 1

		if current_frame_idx >= frame_textures.size():
			if play_mode == PlayMode.LOOP:
				current_frame_idx = 0
			else:
				current_frame_idx = frame_textures.size() - 1
				is_playing = false
				animation_finished.emit()
				queue_free()
				return

		_update_current_texture()


func _update_current_texture() -> void:
	if current_frame_idx >= 0 and current_frame_idx < frame_textures.size():
		texture = frame_textures[current_frame_idx]
	elif not frame_textures.is_empty():
		texture = frame_textures[0]
