class_name GodotPushBoxOrchestrator
extends Node
## Orquestador Scene-Agnostic para cajas empujables/jalables (Spec 139).
## Descubre GodotPushableBox y marcadores WeightSwitchMarker en cualquier escena sin depender
## de GodotCombatArenaAdapter, acoplando 1:1 al jugador líder activo y soportando reset de sala.

signal box_snapped_to_switch(box_id: String, switch_pos: Vector3)
signal boxes_reset()

var _owner_level: Node = null
var _player: GodotPlayerController = null
var _arena_config: ArenaLayoutConfig = null
var _magic_orchestrator: GodotMagicSystemOrchestrator = null
var _interaction_core: PushBoxInteractionCore = PushBoxInteractionCore.new()
var _box_views: Array[GodotPushableBox] = []
var _switch_positions: Array[Vector3] = []
var _last_active_box_view: GodotPushableBox = null
var _was_coupled: bool = false
var _audio_director: AudioDirectorCore = null


func set_audio_director(director: AudioDirectorCore) -> void:
	_audio_director = director


func _emit_sfx(sfx_id: String) -> void:
	if _audio_director != null:
		_audio_director.play_sfx(sfx_id)


func setup(
	owner_level: Node,
	player: GodotPlayerController,
	arena_config: ArenaLayoutConfig = null,
	magic_orchestrator: GodotMagicSystemOrchestrator = null
) -> void:
	_owner_level = owner_level
	_player = player
	_arena_config = arena_config
	_magic_orchestrator = magic_orchestrator
	refresh_scene_elements()


func rebind_active_player(new_leader: GodotPlayerController) -> void:
	_release_active_box()
	_player = new_leader


func refresh_scene_elements() -> void:
	_box_views.clear()
	_switch_positions.clear()
	if _owner_level == null or not is_instance_valid(_owner_level):
		return
	_scan_node_recursive(_owner_level)


func reset_all_boxes() -> void:
	_release_active_box()
	for view in _box_views:
		if view != null and is_instance_valid(view):
			var core: PushableBoxCore = view.get_core()
			if core != null:
				core.reset_to_spawn()
			view.set_push_collision_disabled(false)
			view.sync_from_core()
			view.trigger_reset_feedback()
	_emit_sfx("sfx_box_reset")
	boxes_reset.emit()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _player == null or not is_instance_valid(_player):
		return

	if _box_views.is_empty():
		refresh_scene_elements()
		if _box_views.is_empty():
			return

	var boxes: Array[PushableBoxCore] = []
	var view_by_core: Dictionary = {}
	for view in _box_views:
		if view == null or not is_instance_valid(view):
			continue
		var core: PushableBoxCore = view.get_core()
		if core != null:
			boxes.append(core)
			view_by_core[core] = view

	if boxes.is_empty():
		return

	var input_adapter: GodotPlayerInputAdapter = _player.get_input_adapter()
	var dpad: Vector2 = input_adapter.get_dpad_vector() if input_adapter != null else Vector2.ZERO
	var move_dir_xz: Vector2 = _player.transform_dpad_to_world_xz(dpad) if _player.has_method("transform_dpad_to_world_xz") else dpad
	var grab_pressed: bool = false
	if input_adapter != null:
		grab_pressed = input_adapter.is_button_x_held() if _interaction_core.toggle_grab_mode else (input_adapter.is_button_x_held() or input_adapter.is_button_y_held())
	var is_grounded: bool = _player.is_on_floor()
	var is_busy: bool = _player.is_busy_for_push_box() if _player.has_method("is_busy_for_push_box") else false
	var player_pos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position

	var any_near: bool = false
	for view in _box_views:
		if view == null or not is_instance_valid(view):
			continue
		var core_near: PushableBoxCore = view.get_core()
		if core_near != null and is_grounded and not is_busy:
			if core_near.detect_contact_face(player_pos, _interaction_core.grab_surface_margin) != Vector3.ZERO:
				any_near = true
				break

	if _player.has_method("set_push_box_near"):
		_player.set_push_box_near(any_near)
	if _magic_orchestrator != null:
		_magic_orchestrator.set_context_suppressed(any_near)

	var world_blocker_fn := func(candidate_pos: Vector3) -> bool:
		var active_c: PushableBoxCore = _interaction_core.get_active_box()
		var active_v: GodotPushableBox = view_by_core.get(active_c, null) as GodotPushableBox
		if active_v != null and is_instance_valid(active_v):
			return active_v.is_world_position_blocked(candidate_pos)
		return false

	var player_world_blocker_fn := func(candidate_player_pos: Vector3) -> bool:
		var active_c: PushableBoxCore = _interaction_core.get_active_box()
		var active_v: GodotPushableBox = view_by_core.get(active_c, null) as GodotPushableBox
		if active_v != null and is_instance_valid(active_v):
			return active_v.is_player_position_blocked(candidate_player_pos, _interaction_core.player_radius)
		return false

	var res: Dictionary = _interaction_core.step(
		player_pos,
		move_dir_xz,
		grab_pressed,
		is_grounded,
		is_busy,
		boxes,
		delta,
		_arena_config,
		world_blocker_fn,
		player_world_blocker_fn
	)

	var state: String = str(res.get("state", PushBoxInteractionCore.STATE_IDLE))
	var is_grabbing: bool = bool(res.get("is_grabbing", false))
	var active_core: PushableBoxCore = res.get("active_box", null) as PushableBoxCore
	var active_view: GodotPushableBox = view_by_core.get(active_core, null) as GodotPushableBox

	if _last_active_box_view != null and is_instance_valid(_last_active_box_view) and _last_active_box_view != active_view:
		_last_active_box_view.set_push_collision_disabled(false)
	_last_active_box_view = active_view

	var should_couple: bool = active_view != null and (
		state == PushBoxInteractionCore.STATE_PUSHING
		or state == PushBoxInteractionCore.STATE_PULLING
		or (state == PushBoxInteractionCore.STATE_ENGAGING and is_grabbing)
	)
	if should_couple:
		if not _was_coupled:
			active_view.trigger_grab_feedback()
		_was_coupled = true
		_interaction_core.push_engage_delay_sec = active_view.push_engage_delay_sec
		active_view.set_push_collision_disabled(true)
		var facing_dir: Vector3 = res.get("facing_dir", Vector3.ZERO) as Vector3
		var aligned_pos: Vector3 = res.get("aligned_player_pos", player_pos) as Vector3
		if _player.has_method("apply_push_box_coupling"):
			_player.apply_push_box_coupling(state, aligned_pos, facing_dir)
		if bool(res.get("blocked", false)):
			active_view.trigger_bump_feedback(facing_dir)
	else:
		_was_coupled = false
		if active_view != null:
			active_view.set_push_collision_disabled(false)
		if _player.has_method("clear_push_box_coupling"):
			_player.clear_push_box_coupling()

	## Gravedad 60Hz, Snap magnético a WeightSwitchMarker y prompt contextual por proximidad
	for view in _box_views:
		if view == null or not is_instance_valid(view):
			continue
		var core: PushableBoxCore = view.get_core()
		if core == null:
			continue
		var grav_res: Dictionary = core.step_gravity(delta, view.query_support_ground_y())
		if bool(grav_res.get("landed_now", false)):
			view.trigger_land_feedback()
		var is_this_active: bool = (core == active_core and (state == PushBoxInteractionCore.STATE_PUSHING or state == PushBoxInteractionCore.STATE_PULLING))
		if not is_this_active:
			core.clear_moving()
		var is_this_near: bool = is_grounded and not is_busy and not core.is_falling() and (core.detect_contact_face(player_pos, _interaction_core.grab_surface_margin) != Vector3.ZERO)
		view.set_player_in_range(is_this_near, is_this_active)
		if not is_this_active and not core.is_falling():
			if not _switch_positions.is_empty():
				var snap_res: Dictionary = core.step_switch_snap(_switch_positions, view.switch_snap_radius, delta)
				if bool(snap_res.get("snapped_now", false)):
					view.trigger_snap_feedback()
					_emit_sfx("sfx_box_snap")
					box_snapped_to_switch.emit(core.get_box_id(), snap_res.get("switch_pos", Vector3.ZERO) as Vector3)
					if core == active_core and _interaction_core.is_grabbing():
						_release_active_box()
		view.sync_from_core()


func _release_active_box() -> void:
	_interaction_core.release()
	if _last_active_box_view != null and is_instance_valid(_last_active_box_view):
		_last_active_box_view.set_push_collision_disabled(false)
	_last_active_box_view = null
	if _player != null and is_instance_valid(_player):
		if _player.has_method("clear_push_box_coupling"):
			_player.clear_push_box_coupling()
		if _player.has_method("set_push_box_near"):
			_player.set_push_box_near(false)
	if _magic_orchestrator != null:
		_magic_orchestrator.set_context_suppressed(false)


func _scan_node_recursive(node: Node) -> void:
	if node is GodotPushableBox:
		var box_view := node as GodotPushableBox
		if not _box_views.has(box_view):
			_box_views.append(box_view)
	elif node is WeightSwitchMarker:
		var sw := node as WeightSwitchMarker
		var pos: Vector3 = sw.global_position if sw.is_inside_tree() else sw.position
		_switch_positions.append(pos)

	for child in node.get_children():
		_scan_node_recursive(child)
