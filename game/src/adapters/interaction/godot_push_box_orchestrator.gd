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
var _interaction_core: PushBoxInteractionCore = PushBoxInteractionCore.new()
var _box_views: Array[GodotPushableBox] = []
var _switch_positions: Array[Vector3] = []
var _last_active_box_view: GodotPushableBox = null


func setup(
	owner_level: Node,
	player: GodotPlayerController,
	arena_config: ArenaLayoutConfig = null
) -> void:
	_owner_level = owner_level
	_player = player
	_arena_config = arena_config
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
	var grab_pressed: bool = input_adapter.is_button_x_held() if input_adapter != null else false
	var is_grounded: bool = _player.is_on_floor()
	var is_busy: bool = _player.is_busy_for_push_box() if _player.has_method("is_busy_for_push_box") else false
	var player_pos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position

	var res: Dictionary = _interaction_core.step(
		player_pos,
		move_dir_xz,
		grab_pressed,
		is_grounded,
		is_busy,
		boxes,
		delta,
		_arena_config
	)

	var state: String = str(res.get("state", PushBoxInteractionCore.STATE_IDLE))
	var active_core: PushableBoxCore = res.get("active_box", null) as PushableBoxCore
	var active_view: GodotPushableBox = view_by_core.get(active_core, null) as GodotPushableBox

	if _last_active_box_view != null and is_instance_valid(_last_active_box_view) and _last_active_box_view != active_view:
		_last_active_box_view.set_push_collision_disabled(false)
	_last_active_box_view = active_view

	if active_view != null and (state == PushBoxInteractionCore.STATE_PUSHING or state == PushBoxInteractionCore.STATE_PULLING):
		_interaction_core.push_engage_delay_sec = active_view.push_engage_delay_sec
		active_view.set_push_collision_disabled(true)
		var facing_dir: Vector3 = res.get("facing_dir", Vector3.ZERO) as Vector3
		var aligned_pos: Vector3 = res.get("aligned_player_pos", player_pos) as Vector3
		if _player.has_method("apply_push_box_coupling"):
			_player.apply_push_box_coupling(state, aligned_pos, facing_dir)
		if bool(res.get("blocked", false)):
			active_view.trigger_bump_feedback(facing_dir)
	else:
		if active_view != null:
			active_view.set_push_collision_disabled(false)
		if _player.has_method("clear_push_box_coupling"):
			_player.clear_push_box_coupling()

	## Snap magnético a WeightSwitchMarker cuando la caja no está siendo empujada/jalada activamente
	for view in _box_views:
		if view == null or not is_instance_valid(view):
			continue
		var core: PushableBoxCore = view.get_core()
		if core == null:
			continue
		if core != active_core or (state != PushBoxInteractionCore.STATE_PUSHING and state != PushBoxInteractionCore.STATE_PULLING):
			if not _switch_positions.is_empty():
				var snap_res: Dictionary = core.step_switch_snap(_switch_positions, view.switch_snap_radius, delta)
				if bool(snap_res.get("snapped_now", false)):
					view.trigger_snap_feedback()
					box_snapped_to_switch.emit(core.get_box_id(), snap_res.get("switch_pos", Vector3.ZERO) as Vector3)
		view.sync_from_core()


func _release_active_box() -> void:
	_interaction_core.release()
	if _last_active_box_view != null and is_instance_valid(_last_active_box_view):
		_last_active_box_view.set_push_collision_disabled(false)
	_last_active_box_view = null
	if _player != null and is_instance_valid(_player) and _player.has_method("clear_push_box_coupling"):
		_player.clear_push_box_coupling()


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
