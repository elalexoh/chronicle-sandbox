class_name GodotPlayerController
extends CharacterBody3D
## Controlador físico CharacterBody3D del jugador en Godot 4.
## Ejecuta PlayerLocomotionCore, actualiza la rotación visual en las 8 direcciones de la NDS
## y sincroniza CharacterVisualCore (animación stepped 15 FPS + Blob Shadow) con el modelo Clavat.

var _locomotion_config: PlayerLocomotionConfig
var _input_adapter: GodotPlayerInputAdapter
var _locomotion_core: PlayerLocomotionCore
var _combat_config: MeleeCombatConfig
var _combat_core: MeleeCombatCore
var _arena_config: ArenaLayoutConfig
var _visual_pivot: Node3D
var _visual_config: CharacterVisualConfig
var _visual_adapter: GodotCharacterVisualAdapter
var _visual_core: CharacterVisualCore
var _is_carrying_object: bool = false
var _carry_speed_multiplier: float = 1.0
var auto_physics_step: bool = false


func _ready() -> void:
	if _locomotion_core == null:
		setup(null, 1.4, 0.35)


func enable_auto_physics_step(enabled: bool = true) -> void:
	auto_physics_step = enabled


func _physics_process(delta: float) -> void:
	if auto_physics_step:
		step_physics(delta)


func set_carrying_state(carrying: bool, speed_mult: float = 0.80) -> void:
	_is_carrying_object = carrying
	_carry_speed_multiplier = speed_mult if carrying else 1.0


func get_input_adapter() -> GodotPlayerInputAdapter:
	return _input_adapter


func setup(arena_config: ArenaLayoutConfig, height: float, radius: float) -> void:
	_arena_config = arena_config
	_locomotion_config = PlayerLocomotionConfig.new()
	# Comportamiento por defecto idéntico al tutorial de Ring of Fates:
	# - Movimiento fluido libre 360° con stick y teclado
	# - Ejes relativos a la orientación de la cámara activa en pantalla
	# - Giro suave del personaje (smooth turning a 18 rad/s)
	_locomotion_config.quantize_8_directions = false
	_locomotion_config.camera_relative_axes = true
	_locomotion_config.smooth_character_turn = true

	_input_adapter = GodotPlayerInputAdapter.new()
	_locomotion_core = PlayerLocomotionCore.new(_locomotion_config, _input_adapter)
	_combat_config = MeleeCombatConfig.new()
	_combat_core = MeleeCombatCore.new(_combat_config, _input_adapter)
	_visual_config = CharacterVisualConfig.new()
	_build_character_nodes(height, radius)
	_visual_adapter = GodotCharacterVisualAdapter.new(_visual_pivot, self, _visual_config)
	_visual_core = CharacterVisualCore.new(_visual_config, _visual_adapter)
	_visual_core.update_visuals(true, 0.0, false, position.y, 0.0, 0.0)


func step_physics(delta: float, already_polled: bool = false) -> void:
	if _input_adapter == null or _locomotion_core == null or _combat_core == null:
		return

	if not already_polled:
		_input_adapter.poll_frame()

	if _locomotion_config != null and _locomotion_config.camera_relative_axes:
		_sync_camera_yaw_from_viewport()

	var on_floor_before := is_on_floor()
	var holding_y := on_floor_before and _input_adapter.is_button_y_held()
	var next_facing_rad: float = _combat_core.step_combat(
		on_floor_before,
		holding_y,
		_locomotion_core.get_facing_angle_rad(),
		_locomotion_config.dpad_deadzone,
		delta,
		_is_carrying_object,
		_locomotion_config.quantize_8_directions,
		_locomotion_config.camera_relative_axes,
		_locomotion_config.camera_yaw_offset_rad
	)
	_locomotion_core.set_facing_angle_rad(next_facing_rad)

	var in_attack_lock: bool = _combat_core.is_in_attack_lock()
	var step_vel: Vector3 = _combat_core.get_step_forward_velocity(next_facing_rad)
	var speed_mult: float = _combat_core.get_move_speed_multiplier() * _carry_speed_multiplier
	var is_hitstopped: bool = _combat_core.get_hitstop_frames_remaining() > 0

	velocity = _locomotion_core.compute_velocity(
		velocity,
		on_floor_before,
		delta,
		speed_mult,
		step_vel,
		in_attack_lock,
		in_attack_lock
	)

	if not is_hitstopped:
		move_and_slide()

	if _arena_config != null:
		var resolved_pos: Vector3 = _arena_config.resolve_wall_collisions(global_position, _arena_config.spawn_capsule_radius)
		global_position.x = resolved_pos.x
		global_position.z = resolved_pos.z

	if _visual_pivot != null:
		var target_yaw: float = _locomotion_core.get_facing_angle_rad()
		if _locomotion_config != null and _locomotion_config.smooth_character_turn and delta > 0.0:
			var t_weight: float = clampf(1.0 - exp(-_locomotion_config.turn_speed_rad_per_sec * delta), 0.0, 1.0)
			_visual_pivot.rotation.y = lerp_angle(_visual_pivot.rotation.y, target_yaw, t_weight)
		else:
			_visual_pivot.rotation.y = target_yaw

	if _visual_core != null and _visual_adapter != null:
		var horiz_speed := Vector2(velocity.x, velocity.z).length()
		var ground_y := _visual_adapter.detect_ground_y(0.0)
		_visual_core.update_visuals(
			is_on_floor(),
			horiz_speed,
			_locomotion_core.is_target_ring_stance(),
			global_position.y,
			ground_y,
			delta,
			_combat_core.get_state(),
			is_hitstopped
		)


func get_locomotion_core() -> PlayerLocomotionCore:
	return _locomotion_core


func get_combat_core() -> MeleeCombatCore:
	return _combat_core


func get_visual_core() -> CharacterVisualCore:
	return _visual_core


func get_visual_adapter() -> GodotCharacterVisualAdapter:
	return _visual_adapter


func get_visual_config() -> CharacterVisualConfig:
	return _visual_config


func get_locomotion_config() -> PlayerLocomotionConfig:
	return _locomotion_config


func _build_character_nodes(height: float, radius: float) -> void:
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	collision.position = Vector3(0.0, height * 0.5, 0.0)
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.height = height
	capsule_shape.radius = radius
	collision.shape = capsule_shape
	add_child(collision)

	_visual_pivot = Node3D.new()
	_visual_pivot.name = "VisualPivot"
	add_child(_visual_pivot)


func _sync_camera_yaw_from_viewport() -> void:
	if not is_inside_tree():
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var cam := viewport.get_camera_3d()
	if cam == null:
		return
	var basis_z := cam.global_transform.basis.z
	var horiz_sq := basis_z.x * basis_z.x + basis_z.z * basis_z.z
	if horiz_sq > 0.0001:
		_locomotion_config.camera_yaw_offset_rad = atan2(-basis_z.x, basis_z.z)
