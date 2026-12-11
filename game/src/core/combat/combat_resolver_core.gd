class_name CombatResolverCore
extends RefCounted
## Evaluador puro de colisiones espaciales/angulares de combate (Hitbox -> Hurtbox).
## Resuelve impactos entre el estado activo de MeleeCombatCore y una lista de CombatTargetCore,
## aplicando daño, hitstop, knockback y emitiendo eventos a través de CombatFeedbackPort.

var _config: MeleeCombatConfig
var _feedback_port: CombatFeedbackPort


func _init(config: MeleeCombatConfig = null, feedback_port: CombatFeedbackPort = null) -> void:
	_config = config if config != null else MeleeCombatConfig.new()
	_feedback_port = feedback_port


func resolve_active_hitbox(
	attacker_pos: Vector3,
	attacker_facing_rad: float,
	combat_core: MeleeCombatCore,
	targets: Array[CombatTargetCore],
	bonus_attack_damage: int = 0
) -> int:
	if _config == null or combat_core == null or not combat_core.is_hitbox_active():
		return 0

	var swing_id: int = combat_core.get_swing_id()
	var is_spin: bool = combat_core.is_spin_attack()
	var is_charge_thrust: bool = (combat_core.get_state() == MeleeCombatCore.STATE_CHARGE_ATTACK and not is_spin)
	var max_reach: float = _config.charge_attack_radius if is_spin else (_config.charge_attack_reach if is_charge_thrust else _config.melee_reach)
	var forward_dir := Vector3(sin(attacker_facing_rad), 0.0, cos(attacker_facing_rad))
	var hits_landed: int = 0

	for target in targets:
		if target == null or not target.can_be_hit_by_swing(swing_id):
			continue

		var to_target: Vector3 = target.get_current_position() - attacker_pos
		var horiz_vec := Vector3(to_target.x, 0.0, to_target.z)
		var dist: float = horiz_vec.length()
		var vertical_diff: float = absf(to_target.y)

		if dist > max_reach or vertical_diff > 1.8:
			continue

		if not is_spin and dist > 0.05:
			var dir_to_target: Vector3 = horiz_vec / dist
			var alignment: float = forward_dir.dot(dir_to_target)
			if alignment < _config.melee_arc_dot_threshold:
				continue

		var knockback_dir: Vector3 = horiz_vec.normalized() if dist > 0.05 else forward_dir
		var raw_damage: int = combat_core.get_current_attack_damage() + maxi(0, bonus_attack_damage)
		var kb_fx32: int = combat_core.get_current_attack_knockback_fx32()
		var hitstop_frames: int = combat_core.get_current_attack_hitstop_frames()

		var final_damage: int = target.apply_hit(
			swing_id,
			raw_damage,
			knockback_dir,
			kb_fx32,
			hitstop_frames,
			_config.target_flash_frames
		)
		if is_spin or is_charge_thrust:
			target.mark_heavy_hit()

		combat_core.apply_attacker_hitstop(hitstop_frames)
		hits_landed += 1

		if _feedback_port != null:
			_feedback_port.on_hit_landed(
				target.get_target_id(),
				final_damage,
				target.get_current_position(),
				combat_core.is_heavy_attack(),
				target.get_surface_material()
			)
			if target.is_defeated():
				_feedback_port.on_target_defeated(
					target.get_target_id(),
					target.get_current_position()
				)

	return hits_landed


func step_targets(
	targets: Array[CombatTargetCore],
	delta: float,
	arena_config: ArenaLayoutConfig = null
) -> void:
	if _config == null:
		return

	for target in targets:
		if target == null:
			continue
		var respawned: bool = target.step_target(delta, _config.knockback_damping_per_frame, arena_config)
		if respawned and _feedback_port != null:
			_feedback_port.on_target_respawned(target.get_target_id(), target.get_current_position())
