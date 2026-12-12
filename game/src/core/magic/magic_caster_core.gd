class_name MagicCasterCore
extends RefCounted
## Motor puro del Sistema de Magia con [Y] (Target Ring), Fijación con [L] (Ring Lock)
## y Combinación de Hechizos (Spell Stacking) a 60 Hz / FX32 (FFCC: Ring of Fates).

var _config: MagicSpellConfig
var _input: PlayerInputPort
var _feedback_port: MagicFeedbackPort
var _combat_feedback_port: CombatFeedbackPort

var _cycle_order: Array[String] = []
var _selected_index: int = 0
var _is_channeling: bool = false
var _has_active_ring: bool = false
var _active_ring_pos: Vector3 = Vector3.ZERO
var _caster_position: Vector3 = Vector3.ZERO
var _locked_rings: Array[Dictionary] = []
var _altar_active_element: String = "NONE"
var _altar_last_spell_name: String = "Ninguno"
var _spell_swing_counter: int = 9000
var _empty_feedback_emitted_for_hold: bool = false
var _spell_deck: Array[SpellCard] = []
var _spell_deck_tuning: SpellDeckTuning = null
var _instant_cast_mode: bool = false
var _prev_instant_y_held: bool = false
var _allow_button_a_instant_cast: bool = true
var _cast_release_triggered: bool = false


func _init(
	config: MagicSpellConfig = null,
	input_port: PlayerInputPort = null,
	feedback_port: MagicFeedbackPort = null,
	combat_feedback_port: CombatFeedbackPort = null
) -> void:
	_config = config if config != null else MagicSpellConfig.new()
	_input = input_port
	_feedback_port = feedback_port
	_combat_feedback_port = combat_feedback_port
	_cycle_order = MagicSpellConfig.get_magicite_cycle_order()


func set_input_port(input_port: PlayerInputPort) -> void:
	_input = input_port


func set_spell_deck(deck: Array[SpellCard]) -> void:
	_spell_deck = deck.duplicate()


func get_spell_deck() -> Array[SpellCard]:
	return _spell_deck


func has_modular_spell_deck() -> bool:
	return not _spell_deck.is_empty() or (_spell_deck_tuning != null and not _spell_deck_tuning.build_effective_deck().is_empty())


func set_instant_cast_mode(enabled: bool, allow_button_a: bool = true) -> void:
	_instant_cast_mode = enabled
	_allow_button_a_instant_cast = allow_button_a
	if enabled:
		cancel_channeling()


func is_instant_cast_mode() -> bool:
	return _instant_cast_mode


func consume_cast_release_trigger() -> bool:
	var val: bool = _cast_release_triggered
	_cast_release_triggered = false
	return val


func set_spell_deck_tuning(tuning: SpellDeckTuning) -> void:
	_spell_deck_tuning = tuning


func get_config() -> MagicSpellConfig:
	return _config


func get_spell_deck_tuning() -> SpellDeckTuning:
	return _spell_deck_tuning


func get_selected_magicite_id() -> String:
	if _cycle_order.is_empty():
		return LootDropConfig.ITEM_MAGICITE_FIRE
	return _cycle_order[_selected_index % _cycle_order.size()]


func get_selected_magicite_name() -> String:
	return MagicSpellConfig.get_magicite_short_name(get_selected_magicite_id())


func is_channeling() -> bool:
	return _is_channeling


func has_active_ring() -> bool:
	return _is_channeling and _has_active_ring


func cancel_channeling() -> void:
	_is_channeling = false
	_has_active_ring = false
	_locked_rings.clear()
	_empty_feedback_emitted_for_hold = false


func get_active_ring_position() -> Vector3:
	return _active_ring_pos


func get_caster_position() -> Vector3:
	return _caster_position


func get_locked_rings() -> Array[Dictionary]:
	return _locked_rings


func get_altar_active_element() -> String:
	return _altar_active_element


func get_altar_last_spell_name() -> String:
	return _altar_last_spell_name


func set_altar(enabled: bool, position: Vector3 = Vector3.ZERO) -> void:
	if _config != null:
		_config.elemental_altar_enabled = enabled
		_config.elemental_altar_position = position
	if not enabled:
		_altar_active_element = "NONE"
		_altar_last_spell_name = "Ninguno"


func get_preview_spell_data() -> Dictionary:
	var items: Array[String] = _collect_stacked_item_ids(_active_ring_pos, _has_active_ring)
	return _config.resolve_stacked_spell(items)


func step_magic(
	player_pos: Vector3,
	facing_rad: float,
	is_on_floor: bool,
	is_busy_attack_or_carry: bool,
	inventory: InventoryCore,
	combat_targets: Array[CombatTargetCore],
	delta: float = 1.0 / 60.0,
	arena_config: ArenaLayoutConfig = null,
	clavat_stats: ClavatStatsCore = null,
	quantize_8_dir: bool = true,
	camera_relative: bool = false,
	camera_yaw_rad: float = 0.0
) -> void:
	if _config == null or _input == null or delta <= 0.0:
		return

	_caster_position = player_pos

	## 1. Recarga automática si el jugador pasa cerca del Altar Elemental en la Plaza Central (0, 0, 0)
	if inventory != null and _config.elemental_altar_enabled:
		var dist_to_altar: float = Vector2(
			player_pos.x - _config.elemental_altar_position.x,
			player_pos.z - _config.elemental_altar_position.z
		).length()
		if dist_to_altar <= _config.elemental_altar_radius:
			inventory.ensure_minimum_magicite_for_testing(2)

	## 2. Ciclar tipo de Magicite con [R] (tecla E / RB)
	if _input.is_button_r_just_pressed():
		_cycle_next_magicite(inventory)

	## 2b. Modo Casteo Libre Instantáneo (sin detenerse, sin bloqueo y funciona saltando)
	if _instant_cast_mode and has_modular_spell_deck():
		var raw_y_held: bool = _input.is_button_y_held()
		var y_just_pressed: bool = raw_y_held and not _prev_instant_y_held
		_prev_instant_y_held = raw_y_held
		var a_just_pressed: bool = _allow_button_a_instant_cast and _input.is_button_a_just_pressed()
		if y_just_pressed or a_just_pressed:
			_fire_instant_modular_spell(player_pos, facing_rad)
		return

	var y_held: bool = _input.is_button_y_held() and is_on_floor and not is_busy_attack_or_carry
	if not y_held:
		_empty_feedback_emitted_for_hold = false
		if _is_channeling:
			_release_and_cast_spell(inventory, combat_targets, clavat_stats)
		return

	## 3. Inicio o continuación de canalización manteniendo [Y]
	if not _is_channeling:
		if not has_modular_spell_deck():
			var selected_id: String = get_selected_magicite_id()
			var available: int = inventory.get_magicite_count(selected_id) if inventory != null else 0
			if available <= 0:
				if not _empty_feedback_emitted_for_hold:
					_empty_feedback_emitted_for_hold = true
					if _feedback_port != null:
						_feedback_port.on_empty_magicite_feedback(get_selected_magicite_name(), player_pos)
				return

		_is_channeling = true
		_has_active_ring = true
		_locked_rings.clear()
		var forward := Vector3(sin(facing_rad), 0.0, cos(facing_rad))
		_active_ring_pos = player_pos + (forward * _config.ring_spawn_forward_offset)
		_active_ring_pos.y = 0.0
		_clamp_ring_position(player_pos, arena_config)

	## 4. Desplazar el Target Ring con el D-Pad / Stick respetando las opciones de movimiento
	if _has_active_ring:
		var move_dir: Vector2 = PlayerLocomotionConfig.resolve_direction_vector(
			_input.get_dpad_vector(),
			_config.dpad_deadzone,
			quantize_8_dir,
			camera_relative,
			camera_yaw_rad
		)
		if move_dir.length_squared() > 0.0001:
			var speed_mps: float = MagicSpellConfig.fx32_per_frame_to_mps(_config.ring_move_speed_fx32)
			_active_ring_pos.x += move_dir.x * speed_mps * delta
			_active_ring_pos.z += move_dir.y * speed_mps * delta
			_clamp_ring_position(player_pos, arena_config)

	## 5. Fijar el anillo actual con [L] (Ring Lock, tecla Q / Tab / LB)
	if _input.is_button_l_just_pressed() and _has_active_ring:
		_try_lock_current_ring(player_pos, facing_rad, inventory, arena_config)


func cycle_magicite(inventory: InventoryCore = null) -> void:
	_cycle_next_magicite(inventory)


func step_magic_system(
	delta: float,
	player_pos: Vector3,
	facing_rad: float,
	inventory: InventoryCore,
	combat_targets: Array[CombatTargetCore] = [],
	arena_config: ArenaLayoutConfig = null,
	clavat_stats: ClavatStatsCore = null,
	is_on_floor: bool = true,
	is_busy: bool = false
) -> void:
	step_magic(
		player_pos,
		facing_rad,
		is_on_floor,
		is_busy,
		inventory,
		combat_targets,
		delta,
		arena_config,
		clavat_stats
	)


func _cycle_next_magicite(inventory: InventoryCore) -> void:
	if _cycle_order.is_empty():
		return
	_selected_index = (_selected_index + 1) % _cycle_order.size()
	var sel_id: String = get_selected_magicite_id()
	var count: int = inventory.get_magicite_count(sel_id) if inventory != null else 0
	if _feedback_port != null:
		_feedback_port.on_magicite_selected(sel_id, get_selected_magicite_name(), count)


func _try_lock_current_ring(
	player_pos: Vector3,
	facing_rad: float,
	inventory: InventoryCore,
	arena_config: ArenaLayoutConfig
) -> void:
	if _locked_rings.size() >= _config.max_locked_rings or inventory == null:
		return

	var current_id: String = get_selected_magicite_id()
	if not inventory.consume_magicite(current_id, 1):
		return

	var lock_pos: Vector3 = _active_ring_pos
	_locked_rings.append({
		"item_id": current_id,
		"position": lock_pos
	})
	if _feedback_port != null:
		_feedback_port.on_ring_locked(current_id, lock_pos, _locked_rings.size())

	## Verificar si quedan más esferas para abrir un nuevo anillo activo encima
	if inventory.get_magicite_count(current_id) <= 0:
		_select_first_available_magicite(inventory)

	var next_id: String = get_selected_magicite_id()
	if inventory.get_magicite_count(next_id) > 0:
		_has_active_ring = true
		## Nace levemente desplazado o en el mismo punto listo para hacer Spell Stacking
		var forward := Vector3(sin(facing_rad), 0.0, cos(facing_rad))
		_active_ring_pos = lock_pos + (forward * 0.15)
		_active_ring_pos.y = 0.0
		_clamp_ring_position(player_pos, arena_config)
	else:
		_has_active_ring = false


func _select_first_available_magicite(inventory: InventoryCore) -> void:
	if inventory == null or _cycle_order.is_empty():
		return
	for i in range(_cycle_order.size()):
		var candidate_idx: int = (_selected_index + i) % _cycle_order.size()
		var cid: String = _cycle_order[candidate_idx]
		if inventory.get_magicite_count(cid) > 0:
			_selected_index = candidate_idx
			return


func _release_and_cast_spell(
	inventory: InventoryCore,
	combat_targets: Array[CombatTargetCore],
	clavat_stats: ClavatStatsCore = null
) -> void:
	var cast_center: Vector3 = _active_ring_pos

	if has_modular_spell_deck():
		_is_channeling = false
		_has_active_ring = false
		_locked_rings.clear()
		var cast_state: CastState = _compile_active_modular_deck()
		var aim_dir := Vector3(cast_center.x - _caster_position.x, 0.0, cast_center.z - _caster_position.z)
		if aim_dir.length_squared() > 0.0001:
			aim_dir = aim_dir.normalized()
		else:
			aim_dir = Vector3.BACK
		if _feedback_port != null:
			_feedback_port.on_modular_spell_cast(cast_state, _caster_position, cast_center, aim_dir)
		_cast_release_triggered = true
		return

	var include_active: bool = false

	if _has_active_ring and inventory != null:
		var sel_id: String = get_selected_magicite_id()
		if inventory.consume_magicite(sel_id, 1):
			include_active = true

	if not include_active and not _locked_rings.is_empty():
		cast_center = _locked_rings[_locked_rings.size() - 1].get("position", _active_ring_pos)

	var stacked_items: Array[String] = _collect_stacked_item_ids(cast_center, include_active)
	_is_channeling = false
	_has_active_ring = false
	_locked_rings.clear()

	if stacked_items.is_empty():
		return

	var spell_data: Dictionary = _config.resolve_stacked_spell(stacked_items)
	_apply_spell_effects(spell_data, cast_center, combat_targets, clavat_stats)
	_cast_release_triggered = true

	if _feedback_port != null:
		_feedback_port.on_spell_cast(spell_data, cast_center, stacked_items.size())


func _fire_instant_modular_spell(player_pos: Vector3, facing_rad: float) -> void:
	var cast_state: CastState = _compile_active_modular_deck()
	var forward := Vector3(sin(facing_rad), 0.0, cos(facing_rad))
	if forward.length_squared() < 0.0001:
		forward = Vector3.BACK
	else:
		forward = forward.normalized()
	var target_pos: Vector3 = player_pos + forward * 3.0
	if _feedback_port != null:
		_feedback_port.on_modular_spell_cast(cast_state, player_pos, target_pos, forward)
	_cast_release_triggered = true


func _compile_active_modular_deck() -> CastState:
	var effective_deck: Array[SpellCard] = _spell_deck
	if _spell_deck_tuning != null:
		effective_deck = _spell_deck_tuning.build_effective_deck()
	var state: CastState = SpellCompiler.compile(effective_deck)
	if _spell_deck_tuning != null:
		_spell_deck_tuning.apply_to_cast_state(state)
	return state


func _collect_stacked_item_ids(center_pos: Vector3, include_active: bool) -> Array[String]:
	var result: Array[String] = []
	for ring_entry in _locked_rings:
		var lpos: Vector3 = ring_entry.get("position", Vector3.ZERO)
		var lid: String = str(ring_entry.get("item_id", ""))
		var dist: float = Vector2(lpos.x - center_pos.x, lpos.z - center_pos.z).length()
		if dist <= _config.stack_snap_radius and lid != "":
			result.append(lid)

	if include_active:
		result.append(get_selected_magicite_id())

	return result


func _apply_spell_effects(
	spell_data: Dictionary,
	cast_center: Vector3,
	combat_targets: Array[CombatTargetCore],
	clavat_stats: ClavatStatsCore = null
) -> void:
	var bonus_mag: int = clavat_stats.get_bonus_magic_damage() if clavat_stats != null else 0
	var base_dmg: int = int(spell_data.get("damage", 0))
	var dmg: int = (base_dmg + bonus_mag) if base_dmg > 0 else 0
	var heal_amt: int = int(spell_data.get("heal_amount", 0))
	if heal_amt > 0 and clavat_stats != null:
		clavat_stats.heal_hp(heal_amt + bonus_mag)
	var radius: float = float(spell_data.get("radius", 1.65))
	var kb_fx32: int = int(spell_data.get("knockback_fx32", 1434))
	var hitstop: int = int(spell_data.get("hitstop_frames", 3))
	var is_heavy: bool = bool(spell_data.get("is_heavy", false))
	var elem: String = str(spell_data.get("element", "FIRE"))
	var sname: String = str(spell_data.get("display_name", "Fire"))

	## 1. Verificar si el hechizo impacta el Altar/Cristal Elemental en la Plaza Central
	if _config.elemental_altar_enabled:
		var dist_altar: float = Vector2(
			cast_center.x - _config.elemental_altar_position.x,
			cast_center.z - _config.elemental_altar_position.z
		).length()
		if dist_altar <= (radius + 0.65):
			_altar_active_element = elem
			_altar_last_spell_name = sname

	## 2. Aplicar daño en área sobre objetivos de combate vivos
	if dmg <= 0:
		return

	_spell_swing_counter += 1
	for target in combat_targets:
		if target == null or target.is_defeated():
			continue
		var tpos: Vector3 = target.get_current_position()
		var dist_target: float = Vector2(tpos.x - cast_center.x, tpos.z - cast_center.z).length()
		if dist_target <= radius:
			var kb_dir := Vector3(tpos.x - cast_center.x, 0.0, tpos.z - cast_center.z)
			if kb_dir.length_squared() > 0.001:
				kb_dir = kb_dir.normalized()
			else:
				kb_dir = Vector3.BACK

			var applied_dmg: int = target.apply_hit(
				_spell_swing_counter,
				dmg,
				kb_dir,
				kb_fx32,
				hitstop,
				10
			)
			if applied_dmg > 0:
				target.mark_heavy_hit()
			if _combat_feedback_port != null:
				_combat_feedback_port.on_hit_landed(
					target.get_target_id(),
					applied_dmg,
					target.get_current_position(),
					is_heavy
				)
				if target.is_defeated():
					_combat_feedback_port.on_target_defeated(
						target.get_target_id(),
						target.get_current_position()
					)


func _clamp_ring_position(player_pos: Vector3, arena_config: ArenaLayoutConfig) -> void:
	var offset := Vector3(_active_ring_pos.x - player_pos.x, 0.0, _active_ring_pos.z - player_pos.z)
	var dist: float = offset.length()
	if dist > _config.max_ring_distance and dist > 0.0001:
		offset = (offset / dist) * _config.max_ring_distance
		_active_ring_pos.x = player_pos.x + offset.x
		_active_ring_pos.z = player_pos.z + offset.z

	if arena_config != null:
		var resolved: Vector3 = arena_config.resolve_wall_collisions(_active_ring_pos, 0.35)
		_active_ring_pos.x = resolved.x
		_active_ring_pos.z = resolved.z


func format_hud_status(inventory: InventoryCore = null) -> String:
	var sel_id: String = get_selected_magicite_id()
	var sel_name: String = get_selected_magicite_name()
	var count: int = inventory.get_magicite_count(sel_id) if inventory != null else 0
	if _is_channeling:
		var preview: Dictionary = get_preview_spell_data()
		var p_name: String = str(preview.get("display_name", sel_name))
		return "Magia[R]: %s(%d) | Canalizando[Y]->%s (Fijados[L]: %d)" % [
			sel_name,
			count,
			p_name,
			_locked_rings.size()
		]
	return "Magia[R:E/RB]: %s(%d) | Altar:%s" % [sel_name, count, _altar_last_spell_name]
