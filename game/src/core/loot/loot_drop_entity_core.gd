class_name LootDropEntityCore
extends RefCounted
## Entidad física pura de un ítem soltado en el suelo (Loot Bounce estilo FFCC NDS).
## Simula eyección parabólica a 60 Hz en escala FX32, rebotes contra ground_y,
## activación de recolección tras el primer rebote y giro estacionario.

var _drop_id: int
var _category: String
var _item_id: String
var _display_name: String
var _amount: int
var _position: Vector3
var _ground_y: float
var _velocity: Vector3
var _bounce_count: int = 0
var _is_pickup_ready: bool = false
var _is_collected: bool = false
var _settled: bool = false
var _spin_angle_rad: float = 0.0


func _init(
	drop_id: int,
	category: String,
	item_id: String,
	display_name: String,
	amount: int,
	origin_pos: Vector3,
	launch_angle_rad: float,
	ground_y: float = 0.0,
	config: LootDropConfig = null
) -> void:
	var cfg: LootDropConfig = config if config != null else LootDropConfig.new()
	_drop_id = drop_id
	_category = category
	_item_id = item_id
	_display_name = display_name
	_amount = maxi(1, amount)
	_ground_y = ground_y
	_position = Vector3(origin_pos.x, maxf(origin_pos.y, ground_y) + 0.25, origin_pos.z)

	var up_speed: float = LootDropConfig.fx32_per_frame_to_mps(cfg.initial_up_fx32)
	var rad_speed: float = LootDropConfig.fx32_per_frame_to_mps(cfg.radial_speed_fx32)
	_velocity = Vector3(
		cos(launch_angle_rad) * rad_speed,
		up_speed,
		sin(launch_angle_rad) * rad_speed
	)


func step_drop(
	delta: float,
	config: LootDropConfig = null,
	arena_config: ArenaLayoutConfig = null
) -> void:
	if delta <= 0.0 or _is_collected:
		return

	var cfg: LootDropConfig = config if config != null else LootDropConfig.new()
	_spin_angle_rad = fmod(_spin_angle_rad + (cfg.spin_speed_rad_per_sec * delta), TAU)

	if _settled:
		return

	var ticks: int = maxi(1, int(roundf(delta * LootDropConfig.NDS_TICK_RATE)))
	var dt: float = 1.0 / LootDropConfig.NDS_TICK_RATE
	var grav_accel: float = LootDropConfig.fx32_per_frame_to_mps(cfg.gravity_per_frame_fx32) * LootDropConfig.NDS_TICK_RATE

	for _tick in range(ticks):
		_velocity.y -= grav_accel * dt
		_position += _velocity * dt

		if arena_config != null:
			var resolved: Vector3 = arena_config.resolve_wall_collisions(_position, 0.32)
			_position.x = resolved.x
			_position.z = resolved.z

		if _position.y <= _ground_y:
			_position.y = _ground_y
			_bounce_count += 1
			_is_pickup_ready = true

			if _bounce_count <= cfg.max_bounces and absf(_velocity.y) > 0.45:
				_velocity.y = absf(_velocity.y) * cfg.bounce_restitution
				_velocity.x *= cfg.horizontal_bounce_damping
				_velocity.z *= cfg.horizontal_bounce_damping
			else:
				_velocity = Vector3.ZERO
				_settled = true
				break


func move_toward_player(player_pos: Vector3, speed_mps: float, delta: float) -> void:
	if delta <= 0.0:
		return
	var target_pos := Vector3(player_pos.x, _ground_y, player_pos.z)
	_position = _position.move_toward(target_pos, speed_mps * delta)


func get_drop_id() -> int:
	return _drop_id


func get_category() -> String:
	return _category


func get_item_id() -> String:
	return _item_id


func get_display_name() -> String:
	return _display_name


func get_amount() -> int:
	return _amount


func get_position() -> Vector3:
	return _position


func get_ground_y() -> float:
	return _ground_y


func get_velocity() -> Vector3:
	return _velocity


func get_bounce_count() -> int:
	return _bounce_count


func is_pickup_ready() -> bool:
	return _is_pickup_ready


func is_settled() -> bool:
	return _settled


func is_collected() -> bool:
	return _is_collected


func mark_collected() -> void:
	_is_collected = true


func get_spin_angle_rad() -> float:
	return _spin_angle_rad
