class_name PushBoxInteractionCore
extends RefCounted
## Máquina de estados pura (60 Hz) para la interacción híbrida Push & Pull de cajas:
## - Empuje automático por contacto tras umbral breve (~0.18s) en 4 direcciones cardinales.
## - Agarre explícito con [X] para empujar o jalar (pull) inmediatamente.
## - Acople 1:1 entre desplazamiento del jugador y la caja + centrado lateral suave.

const STATE_IDLE: String = "IDLE"
const STATE_ENGAGING: String = "ENGAGING"
const STATE_PUSHING: String = "PUSHING"
const STATE_PULLING: String = "PULLING"

var allow_contact_push: bool = false
var toggle_grab_mode: bool = true
var push_engage_delay_sec: float = 0.18
var contact_surface_margin: float = 0.62
var grab_surface_margin: float = 0.72
var player_radius: float = 0.35
var lateral_align_speed: float = 6.0

var _state: String = STATE_IDLE
var _active_box: PushableBoxCore = null
var _active_face: Vector3 = Vector3.ZERO
var _engage_timer_sec: float = 0.0
var _is_grabbing: bool = false
var _prev_grab_input: bool = false


func get_state() -> String:
	return _state


func get_active_box() -> PushableBoxCore:
	return _active_box


func is_grabbing() -> bool:
	return _is_grabbing


func is_actively_moving_box() -> bool:
	return _state == STATE_PUSHING or _state == STATE_PULLING


func get_engage_progress() -> float:
	if push_engage_delay_sec <= 0.0:
		return 1.0
	return clampf(_engage_timer_sec / push_engage_delay_sec, 0.0, 1.0)


func release() -> void:
	_state = STATE_IDLE
	_active_box = null
	_active_face = Vector3.ZERO
	_engage_timer_sec = 0.0
	_is_grabbing = false


func step(
	player_pos: Vector3,
	move_dir_xz: Vector2,
	grab_pressed: bool,
	is_grounded: bool,
	is_busy: bool,
	boxes: Array[PushableBoxCore],
	delta: float,
	arena_config: ArenaLayoutConfig = null,
	world_blocker_fn: Callable = Callable(),
	player_world_blocker_fn: Callable = Callable()
) -> Dictionary:
	var grab_just_pressed: bool = grab_pressed and not _prev_grab_input
	_prev_grab_input = grab_pressed

	if not is_grounded or is_busy or delta <= 0.0 or boxes.is_empty():
		release()
		return _build_result(player_pos, Vector3.ZERO, false)

	var effective_grab: bool = _is_grabbing
	if toggle_grab_mode:
		if grab_just_pressed:
			if _is_grabbing:
				release()
				return _build_result(player_pos, Vector3.ZERO, false)
			effective_grab = true
	else:
		effective_grab = grab_pressed

	var current_margin: float = grab_surface_margin if effective_grab else contact_surface_margin

	## Si no hay caja activa o se perdió el contacto, buscar candidato válido
	if _active_box == null or not boxes.has(_active_box) or _active_box.is_falling():
		_select_best_candidate(player_pos, move_dir_xz, effective_grab, current_margin, boxes)
		if _active_box == null:
			release()
			return _build_result(player_pos, Vector3.ZERO, false)
	else:
		## Si ya está agarrando, mantener el enganche estable sin soltar por micro-desalineación
		if not (effective_grab and _is_grabbing):
			var current_face: Vector3 = _active_box.detect_contact_face(player_pos, current_margin + 0.15)
			if current_face == Vector3.ZERO or current_face != _active_face:
				_select_best_candidate(player_pos, move_dir_xz, effective_grab, current_margin, boxes)
				if _active_box == null:
					release()
					return _build_result(player_pos, Vector3.ZERO, false)

	var into_box_2d := Vector2(-_active_face.x, -_active_face.z)
	var input_len: float = move_dir_xz.length()
	var has_clear_input: bool = input_len >= 0.35
	var input_norm: Vector2 = (move_dir_xz / input_len) if has_clear_input else Vector2.ZERO
	var dot_into: float = input_norm.dot(into_box_2d) if has_clear_input else 0.0

	if effective_grab:
		_is_grabbing = true
		_engage_timer_sec = push_engage_delay_sec
		if dot_into >= 0.65:
			_state = STATE_PUSHING
			var push_res: Dictionary = _active_box.move_along_axis(
				-_active_face, delta, arena_config, boxes, player_pos, false, player_radius, world_blocker_fn
			)
			var disp: Vector3 = push_res.get("displacement", Vector3.ZERO) as Vector3
			var aligned_pos: Vector3 = _compute_aligned_player_pos(player_pos, disp, delta)
			return _build_result(aligned_pos, disp, bool(push_res.get("blocked", false)))
		elif dot_into <= -0.65:
			_state = STATE_PULLING
			var pull_res: Dictionary = _active_box.move_along_axis(
				_active_face, delta, arena_config, boxes, player_pos, true, player_radius, world_blocker_fn, player_world_blocker_fn
			)
			var disp_pull: Vector3 = pull_res.get("displacement", Vector3.ZERO) as Vector3
			var aligned_pull: Vector3 = _compute_aligned_player_pos(player_pos, disp_pull, delta)
			return _build_result(aligned_pull, disp_pull, bool(pull_res.get("blocked", false)))
		else:
			_state = STATE_ENGAGING
			var aligned_hold: Vector3 = _compute_aligned_player_pos(player_pos, Vector3.ZERO, delta)
			return _build_result(aligned_hold, Vector3.ZERO, false)

	## Modo contacto sin botón: desactivado por defecto (solo si allow_contact_push = true)
	_is_grabbing = false
	if not allow_contact_push:
		release()
		return _build_result(player_pos, Vector3.ZERO, false)
	if dot_into >= 0.65:
		_engage_timer_sec += delta
		if _engage_timer_sec < push_engage_delay_sec:
			_state = STATE_ENGAGING
			return _build_result(player_pos, Vector3.ZERO, false)
		_state = STATE_PUSHING
		var contact_res: Dictionary = _active_box.move_along_axis(
			-_active_face, delta, arena_config, boxes, player_pos, false, player_radius, world_blocker_fn
		)
		var disp_contact: Vector3 = contact_res.get("displacement", Vector3.ZERO) as Vector3
		var aligned_contact: Vector3 = _compute_aligned_player_pos(player_pos, disp_contact, delta)
		return _build_result(aligned_contact, disp_contact, bool(contact_res.get("blocked", false)))

	release()
	return _build_result(player_pos, Vector3.ZERO, false)


func _select_best_candidate(
	player_pos: Vector3,
	move_dir_xz: Vector2,
	grab_pressed: bool,
	margin: float,
	boxes: Array[PushableBoxCore]
) -> void:
	var best_box: PushableBoxCore = null
	var best_face: Vector3 = Vector3.ZERO
	var best_score: float = -INF
	var has_input: bool = move_dir_xz.length_squared() > 0.01
	var input_norm: Vector2 = move_dir_xz.normalized() if has_input else Vector2.ZERO

	for box in boxes:
		if box == null or box.is_falling() or box.has_box_on_top(boxes):
			continue
		var face: Vector3 = box.detect_contact_face(player_pos, margin)
		if face == Vector3.ZERO:
			continue
		var into_box := Vector2(-face.x, -face.z)
		if not grab_pressed:
			if not has_input or input_norm.dot(into_box) < 0.45:
				continue
		var dist: float = Vector2(box.get_position().x - player_pos.x, box.get_position().z - player_pos.z).length()
		var score: float = (input_norm.dot(into_box) if has_input else 0.5) - dist * 0.25
		if score > best_score:
			best_score = score
			best_box = box
			best_face = face

	if best_box != null:
		if _active_box != best_box or _active_face != best_face:
			_engage_timer_sec = 0.0
		_active_box = best_box
		_active_face = best_face
	else:
		_active_box = null
		_active_face = Vector3.ZERO


func _compute_aligned_player_pos(player_pos: Vector3, box_disp: Vector3, delta: float) -> Vector3:
	if _active_box == null or _active_face == Vector3.ZERO:
		return player_pos
	var box_pos: Vector3 = _active_box.get_position()
	var ideal_dist: float = _active_box.get_half_extent() + player_radius + 0.04
	var out: Vector3 = player_pos + box_disp

	if absf(_active_face.x) > 0.5:
		out.x = box_pos.x + _active_face.x * ideal_dist
		out.z = move_toward(out.z, box_pos.z, lateral_align_speed * delta)
	else:
		out.z = box_pos.z + _active_face.z * ideal_dist
		out.x = move_toward(out.x, box_pos.x, lateral_align_speed * delta)
	return out


func _build_result(aligned_pos: Vector3, disp: Vector3, blocked: bool) -> Dictionary:
	var facing: Vector3 = -_active_face if _active_face != Vector3.ZERO else Vector3.ZERO
	return {
		"state": _state,
		"active_box": _active_box,
		"displacement": disp,
		"blocked": blocked,
		"facing_dir": facing,
		"aligned_player_pos": aligned_pos,
		"is_grabbing": _is_grabbing,
	}
