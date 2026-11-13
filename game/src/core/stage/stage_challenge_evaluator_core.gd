class_name StageChallengeEvaluatorCore
extends RefCounted
## Evaluador de retos puro y genérico para un Stage.
## Soporta los 6 tipos de reto (NONE, REACH_ZONE, DEFEAT_ENEMIES, OPEN_CHEST_AND_LOOT,
## SOLVE_PUZZLES, CAST_ON_ALTAR) y formatea el texto de objetivo con reemplazo de etiquetas.

var _config: StageChallengeConfig
var _is_completed: bool = false

## Estado interno por tipo de reto
var _has_jumped: bool = false
var _defeated_ids: Dictionary = {}
var _chest_opened: bool = false
var _initial_item_total: int = -1


func _init(config: StageChallengeConfig) -> void:
	_config = config if config != null else StageChallengeConfig.new()
	if _config.challenge_type == StageChallengeConfig.TYPE_NONE:
		_is_completed = true


func is_completed() -> bool:
	return _is_completed


func get_config() -> StageChallengeConfig:
	return _config


func get_progress() -> Dictionary:
	match _config.challenge_type:
		StageChallengeConfig.TYPE_NONE:
			return {"done": 1, "total": 1, "partial": true}

		StageChallengeConfig.TYPE_REACH_ZONE:
			return {
				"done": 1 if _is_completed else (1 if _has_jumped else 0),
				"total": 1,
				"partial": _has_jumped
			}

		StageChallengeConfig.TYPE_DEFEAT_ENEMIES:
			var req: int = _config.get_int_param("count", 1)
			var done: int = _defeated_ids.size()
			return {
				"done": done,
				"total": req,
				"partial": done > 0 and done < req
			}

		StageChallengeConfig.TYPE_OPEN_CHEST_AND_LOOT:
			return {
				"done": 2 if _is_completed else (1 if _chest_opened else 0),
				"total": 2,
				"partial": _chest_opened and not _is_completed
			}

		StageChallengeConfig.TYPE_SOLVE_PUZZLES:
			var req_sw: bool = _config.get_bool_param("require_switch", true)
			var req_ped: bool = _config.get_bool_param("require_pedestal", true)
			var total: int = (1 if req_sw else 0) + (1 if req_ped else 0)
			return {
				"done": total if _is_completed else 0,
				"total": total,
				"partial": false
			}

		StageChallengeConfig.TYPE_CAST_ON_ALTAR:
			return {
				"done": 1 if _is_completed else 0,
				"total": 1,
				"partial": false
			}

	return {"done": 0, "total": 1, "partial": false}


func evaluate(
	player_pos: Vector3,
	is_on_floor: bool,
	combat_targets: Array[CombatTargetCore],
	inventory: InventoryCore = null,
	puzzle_core: DungeonPuzzleCore = null,
	magic_caster: MagicCasterCore = null
) -> bool:
	if _is_completed:
		return true

	match _config.challenge_type:
		StageChallengeConfig.TYPE_NONE:
			_is_completed = true

		StageChallengeConfig.TYPE_REACH_ZONE:
			if not is_on_floor or player_pos.y >= 0.15:
				_has_jumped = true

			if not _config.goal_zones.is_empty():
				for z in _config.goal_zones:
					var req_j: bool = bool(z.get("require_jump", false))
					if req_j and not _has_jumped:
						continue
					var center: Vector3 = z.get("center", Vector3.ZERO)
					var size_xz: Vector2 = z.get("size_xz", Vector2(2.0, 2.0))
					var half_x: float = size_xz.x * 0.5
					var half_z: float = size_xz.y * 0.5
					if absf(player_pos.x - center.x) <= half_x and absf(player_pos.z - center.z) <= half_z:
						_is_completed = true
						break
			else:
				## Fallback histórico si no se definieron zonas
				if (_has_jumped and player_pos.z <= 1.2) or player_pos.z <= -1.6:
					_has_jumped = true
					_is_completed = true

		StageChallengeConfig.TYPE_DEFEAT_ENEMIES:
			for t in combat_targets:
				if t == null or t.is_immortal() or t.is_stationary():
					continue
				if t.is_defeated() or t.get_total_damage_taken() >= t.get_max_hp():
					_defeated_ids[t.get_target_id()] = true

			var target_count: int = _config.get_int_param("count", 1)
			if _defeated_ids.size() >= target_count:
				_is_completed = true

		StageChallengeConfig.TYPE_OPEN_CHEST_AND_LOOT:
			var curr_items: int = _compute_inventory_snapshot(inventory)
			if _initial_item_total < 0:
				_initial_item_total = curr_items

			var expected_chest_id: String = _config.get_string_param("chest_id", "")
			for t in combat_targets:
				if t == null:
					continue
				var tid: String = t.get_target_id()
				var is_target_chest: bool = (not expected_chest_id.is_empty() and tid == expected_chest_id) or tid.begins_with("treasure_chest")
				if is_target_chest and t.is_defeated():
					_chest_opened = true

			if _chest_opened and curr_items > _initial_item_total:
				_is_completed = true

		StageChallengeConfig.TYPE_SOLVE_PUZZLES:
			if puzzle_core != null:
				var req_sw: bool = _config.get_bool_param("require_switch", true)
				var req_ped: bool = _config.get_bool_param("require_pedestal", true)
				var sw_ok: bool = (not req_sw) or puzzle_core.is_switch_pressed()
				var ped_ok: bool = (not req_ped) or puzzle_core.is_pedestal_unlocked()
				if sw_ok and ped_ok:
					_is_completed = true

		StageChallengeConfig.TYPE_CAST_ON_ALTAR:
			if magic_caster != null and magic_caster.get_altar_active_element() != "NONE":
				_is_completed = true

	return _is_completed


func format_objective(def: StageDefinition, stage_idx: int, stage_count: int) -> String:
	if _is_completed:
		if def != null and not def.completed_text.is_empty():
			return _replace_tags(def.completed_text, stage_idx, stage_count)
		if stage_idx < stage_count - 1:
			return "¡RETO COMPLETADO! Cruza la Reja Norte abierta (▲) para avanzar al Stage %d/%d." % [stage_idx + 2, stage_count]
		return "¡TUTORIAL COMPLETADO! Has dominado todas las mecánicas base de Ring of Fates."

	var prog := get_progress()
	var raw_text: String = ""
	if bool(prog.get("partial", false)) and def != null and not def.objective_progress_text.is_empty():
		raw_text = def.objective_progress_text
	elif def != null:
		raw_text = def.objective_text

	return _replace_tags(raw_text, stage_idx, stage_count)


func _replace_tags(template: String, stage_idx: int, stage_count: int) -> String:
	var prog := get_progress()
	var done_val: int = int(prog.get("done", 0))
	var total_val: int = int(prog.get("total", 0))

	var res := template
	res = res.replace("{done}", str(done_val))
	res = res.replace("{total}", str(total_val))
	res = res.replace("{count}", str(total_val))
	res = res.replace("{current}", str(stage_idx + 1))
	res = res.replace("{next}", str(stage_idx + 2))
	res = res.replace("{stage_count}", str(stage_count))
	return res


func _compute_inventory_snapshot(inventory: InventoryCore) -> int:
	if inventory == null:
		return 0
	return (
		inventory.get_gil()
		+ inventory.get_total_magicite_count()
		+ inventory.get_item_count(LootDropConfig.ITEM_POTION)
		+ inventory.get_item_count(LootDropConfig.ITEM_BRONZE_SHARD)
		+ inventory.get_item_count(LootDropConfig.ITEM_CRYSTAL_ORE)
	)
