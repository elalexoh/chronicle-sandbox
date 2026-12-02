class_name DungeonPuzzleCore
extends RefCounted
## Evaluador puro de los elementos de puzzle de mazmorra en el Test Arena:
## 1) Interruptor de Peso en el Suelo (`weight_switch_pos`): activado por barril, enemigo o jugador.
## 2) Pedestal de Llave de Cristal (`crystal_pedestal_pos`): activado al colocar/lanzar la Llave de Cristal.
## 3) Reja de Mazmorra (`dungeon_gate_pos`): se abre cuando el interruptor o el pedestal están activos.

var _config: LiftCarryConfig
var _switch_position: Vector3
var _pedestal_position: Vector3
var _gate_position: Vector3

var _has_switch: bool = true
var _has_pedestal: bool = true

var _switch_pressed: bool = false
var _pedestal_unlocked: bool = false
var _gate_open: bool = false


func _init(
	switch_position: Vector3 = Vector3(2.8, 0.0, -0.8),
	pedestal_position: Vector3 = Vector3(-2.8, 0.0, -0.8),
	gate_position: Vector3 = Vector3(0.0, 0.0, -5.8),
	config: LiftCarryConfig = null,
	has_switch_element: bool = true,
	has_pedestal_element: bool = true
) -> void:
	_config = config if config != null else LiftCarryConfig.new()
	_switch_position = switch_position
	_pedestal_position = pedestal_position
	_gate_position = gate_position
	_has_switch = has_switch_element
	_has_pedestal = has_pedestal_element


func has_switch() -> bool:
	return _has_switch


func set_has_switch(enabled: bool) -> void:
	_has_switch = enabled


func has_pedestal() -> bool:
	return _has_pedestal


func set_has_pedestal(enabled: bool) -> void:
	_has_pedestal = enabled


func evaluate_puzzles(
	player_pos: Vector3,
	carryables: Array[CarryableEntityCore],
	feedback_port: InteractionFeedbackPort = null,
	pushable_boxes: Array[PushableBoxCore] = []
) -> bool:
	var prev_switch: bool = _switch_pressed
	var prev_pedestal: bool = _pedestal_unlocked
	var prev_gate: bool = _gate_open

	_switch_pressed = false
	_pedestal_unlocked = false

	## 1. Verificar si el jugador está pisando el interruptor de peso
	if _has_switch:
		var player_dist_to_switch: float = Vector2(
			player_pos.x - _switch_position.x,
			player_pos.z - _switch_position.z
		).length()
		if player_dist_to_switch <= _config.weight_switch_radius and absf(player_pos.y - _switch_position.y) <= 0.6:
			_switch_pressed = true

	## 2. Verificar objetos/enemigos sobre el interruptor o llave de cristal en el pedestal
	for item in carryables:
		if item == null or not item.is_stationary_on_ground():
			continue

		var pos: Vector3 = item.get_position()
		if _has_switch:
			var dist_switch: float = Vector2(pos.x - _switch_position.x, pos.z - _switch_position.z).length()
			if dist_switch <= _config.weight_switch_radius:
				_switch_pressed = true

		if _has_pedestal and item.get_kind() == LiftCarryConfig.KIND_CRYSTAL_KEY:
			var dist_pedestal: float = Vector2(pos.x - _pedestal_position.x, pos.z - _pedestal_position.z).length()
			if dist_pedestal <= _config.crystal_pedestal_radius:
				_pedestal_unlocked = true
				## Encajar suavemente la llave en el centro superior del pedestal
				item.set_position(Vector3(_pedestal_position.x, _pedestal_position.y + 0.65, _pedestal_position.z))

	## 3. Verificar cajas empujables sobre el interruptor de peso
	if _has_switch:
		for box in pushable_boxes:
			if box == null:
				continue
			var box_pos: Vector3 = box.get_position()
			var dist_box_switch: float = Vector2(box_pos.x - _switch_position.x, box_pos.z - _switch_position.z).length()
			if dist_box_switch <= _config.weight_switch_radius and absf(box_pos.y - _switch_position.y) <= 0.6:
				_switch_pressed = true
				break

	_gate_open = _switch_pressed or _pedestal_unlocked

	var changed: bool = (
		_switch_pressed != prev_switch
		or _pedestal_unlocked != prev_pedestal
		or _gate_open != prev_gate
	)
	if changed and feedback_port != null:
		feedback_port.on_puzzle_state_changed(_switch_pressed, _pedestal_unlocked, _gate_open)

	return changed


func is_switch_pressed() -> bool:
	return _switch_pressed


func is_pedestal_unlocked() -> bool:
	return _pedestal_unlocked


func is_gate_open() -> bool:
	return _gate_open


func is_gate_fully_unlocked() -> bool:
	return _switch_pressed and _pedestal_unlocked


func get_switch_position() -> Vector3:
	return _switch_position


func get_pedestal_position() -> Vector3:
	return _pedestal_position


func get_gate_position() -> Vector3:
	return _gate_position


func format_hud_status() -> String:
	var sw_str: String = "ON" if _switch_pressed else "OFF"
	var ped_str: String = "ON" if _pedestal_unlocked else "OFF"
	var gate_str: String = "ABIERTA" if _gate_open else "CERRADA"
	return "Puzzle: SwitchPeso:%s | PedestalCristal:%s | Reja:%s" % [sw_str, ped_str, gate_str]
