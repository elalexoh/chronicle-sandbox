@tool
class_name GodotPartyOrchestrator
extends Node
## Orquestador universal (scene-agnostic) del Party Dual (Durazno + El Cruzado).
## Instancia al compañero en escena, ejecuta AllyAICore a 60 Hz sobre el miembro no activo,
## alterna el líder en tiempo real (D-Pad Izq/Der o Tab/C) y transiciona la cámara suavemente.

signal leader_changed(new_leader_id: String, new_leader_node: GodotPlayerController)
signal party_wiped()

const PLAYER_PREFAB_PATH: String = "res://src/scenes/player/player_character.tscn"

@export_group("Party")
@export var spawn_ally_in_scene: bool = false

var _party_core: PartyControllerCore
var _ally_ai: AllyAICore
var _durazno: GodotPlayerController
var _cruzado: GodotPlayerController
var _camera_adapter: GodotFollowCameraAdapter
var _combat_arena: GodotCombatArenaAdapter
var _paused: bool = false
var _ally_enabled: bool = false
var _parent_node: Node = null


func setup(
	durazno_player: GodotPlayerController,
	parent_node: Node,
	camera_adapter: GodotFollowCameraAdapter = null,
	combat_arena: GodotCombatArenaAdapter = null,
	roster: PartyRosterCore = null
) -> void:
	_durazno = durazno_player
	_parent_node = parent_node
	_camera_adapter = camera_adapter
	_combat_arena = combat_arena
	var active_roster: PartyRosterCore = roster if roster != null else PlayerSessionCore.get_party_roster()
	_party_core = PartyControllerCore.new(active_roster)
	_ally_ai = AllyAICore.new()

	if _durazno != null:
		_durazno.enable_auto_physics_step(true)
		if _combat_arena != null:
			_durazno.set_combat_arena(_combat_arena)

	if spawn_ally_in_scene and parent_node != null and _durazno != null:
		_spawn_cruzado(parent_node)

	_apply_leader_control_state()
	set_ally_enabled(PlayerSessionCore.is_ally_enabled())


func _spawn_cruzado(parent_node: Node) -> void:
	if _cruzado != null or parent_node == null or _durazno == null:
		return
	var prefab: PackedScene = load(PLAYER_PREFAB_PATH) as PackedScene
	if prefab == null:
		return
	_cruzado = prefab.instantiate() as GodotPlayerController
	_cruzado.name = "ElCruzadoCharacter"
	_cruzado.position = _durazno.position + Vector3(-1.4, 0.0, 1.0)
	parent_node.add_child(_cruzado)
	if not parent_node.is_inside_tree():
		_cruzado._ready()
	_cruzado.enable_auto_physics_step(true)
	if _combat_arena != null:
		_cruzado.set_combat_arena(_combat_arena)
	var profile: Dictionary = PlayerSessionCore.get_poc_character_profile(ProgressionCore.ROLE_CRUZADO)
	var tint: Color = profile.get("tint_color", Color(0.72, 0.82, 1.0, 1.0))
	if _cruzado.get_visual_adapter() != null:
		_cruzado.get_visual_adapter().set_character_tint(tint)
	_cruzado.set_ai_controlled(true)


func is_ally_enabled() -> bool:
	return _ally_enabled


func set_ally_enabled(enabled: bool) -> void:
	_ally_enabled = enabled
	if enabled and _cruzado == null and spawn_ally_in_scene and _parent_node != null:
		_spawn_cruzado(_parent_node)
	if not enabled and _party_core != null and _party_core.get_active_leader_id() != ProgressionCore.ROLE_DURAZNO:
		_party_core.switch_leader()
		_apply_leader_control_state()
		if _camera_adapter != null and _durazno != null:
			_camera_adapter.target_node = _durazno
		leader_changed.emit(ProgressionCore.ROLE_DURAZNO, _durazno)

	if _cruzado != null:
		_cruzado.visible = enabled
		_cruzado.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
		_cruzado.enable_auto_physics_step(enabled and not _paused)
		_cruzado.collision_layer = 1 if enabled else 0
		_cruzado.collision_mask = 1 if enabled else 0
		for col_child in _cruzado.find_children("*", "CollisionShape3D", true, false):
			var col_shape := col_child as CollisionShape3D
			if col_shape != null:
				col_shape.disabled = not enabled
	if _durazno != null:
		_durazno.set_has_active_party(enabled and _cruzado != null)


func set_paused(paused: bool) -> void:
	_paused = paused
	if _durazno != null:
		if paused:
			_durazno.cancel_active_actions_for_ui_pause()
		_durazno.enable_auto_physics_step(not paused)
	if _cruzado != null:
		if paused:
			_cruzado.cancel_active_actions_for_ui_pause()
		_cruzado.enable_auto_physics_step(_ally_enabled and not paused)


func get_party_core() -> PartyControllerCore:
	return _party_core


func get_ally_ai() -> AllyAICore:
	return _ally_ai


func get_active_leader_node() -> GodotPlayerController:
	if _party_core == null:
		return _durazno
	return _cruzado if _party_core.get_active_leader_id() == ProgressionCore.ROLE_CRUZADO else _durazno


func get_ally_node() -> GodotPlayerController:
	if _party_core == null:
		return _cruzado
	return _durazno if _party_core.get_active_leader_id() == ProgressionCore.ROLE_CRUZADO else _cruzado


func switch_leader() -> bool:
	if not _ally_enabled or _party_core == null or not _party_core.switch_leader():
		return false
	_ally_ai.reset()
	_apply_leader_control_state()
	var leader_node: GodotPlayerController = get_active_leader_node()
	if _camera_adapter != null and leader_node != null:
		_camera_adapter.target_node = leader_node
	leader_changed.emit(_party_core.get_active_leader_id(), leader_node)
	return true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _paused or _party_core == null:
		return
	step_party(delta)


func is_paused() -> bool:
	return _paused


func step_party(delta: float) -> void:
	if _paused or not _ally_enabled or _cruzado == null:
		return
	var leader_node: GodotPlayerController = get_active_leader_node()
	var ally_node: GodotPlayerController = get_ally_node()

	if leader_node != null and leader_node.get_input_adapter() != null:
		if leader_node.get_input_adapter().is_switch_party_just_pressed():
			switch_leader()
			leader_node = get_active_leader_node()
			ally_node = get_ally_node()

	var ko_check: Dictionary = _party_core.check_leader_ko_autoswap()
	if bool(ko_check.get("swapped", false)):
		_apply_leader_control_state()
		leader_node = get_active_leader_node()
		ally_node = get_ally_node()
		if _camera_adapter != null and leader_node != null:
			_camera_adapter.target_node = leader_node
		leader_changed.emit(_party_core.get_active_leader_id(), leader_node)
	elif bool(ko_check.get("wiped", false)):
		party_wiped.emit()
		return

	if leader_node == null or ally_node == null or _ally_ai == null:
		return

	var ally_id: String = _party_core.get_ally_id()
	var ally_alive: bool = _party_core.is_member_alive(ally_id)
	var enemy_positions: Array[Vector3] = []
	if _combat_arena != null and _combat_arena.has_method("get_living_target_positions"):
		enemy_positions = _combat_arena.get_living_target_positions()

	var ally_pos: Vector3 = ally_node.global_position if ally_node.is_inside_tree() else ally_node.position
	var leader_pos: Vector3 = leader_node.global_position if leader_node.is_inside_tree() else leader_node.position
	var decision: Dictionary = _ally_ai.step(
		delta,
		ally_alive,
		ally_pos,
		leader_pos,
		enemy_positions
	)
	if bool(decision.get("should_teleport", false)):
		var teleport_pos: Vector3 = decision.get("teleport_to", leader_pos)
		if ally_node.is_inside_tree():
			ally_node.global_position = teleport_pos
		else:
			ally_node.position = teleport_pos
		ally_node.velocity = Vector3.ZERO
	var move_dir: Vector2 = decision.get("move_dir_xz", Vector2.ZERO)
	if move_dir.length_squared() > 0.001 and ally_node.get_locomotion_config() != null:
		var loco_cfg: PlayerLocomotionConfig = ally_node.get_locomotion_config()
		if loco_cfg.camera_relative_axes and absf(loco_cfg.camera_yaw_offset_rad) > 0.0001:
			move_dir = move_dir.rotated(-loco_cfg.camera_yaw_offset_rad)

	ally_node.apply_ai_drive(
		move_dir,
		bool(decision.get("trigger_attack", false))
	)


func _apply_leader_control_state() -> void:
	var active_id: String = _party_core.get_active_leader_id() if _party_core != null else ProgressionCore.ROLE_DURAZNO
	if _durazno != null:
		_durazno.set_ai_controlled(active_id != ProgressionCore.ROLE_DURAZNO)
	if _cruzado != null:
		_cruzado.set_ai_controlled(active_id != ProgressionCore.ROLE_CRUZADO)
