class_name StageDefinitionValidator
extends RefCounted
## Validador y normalizador puro de StageDefinition según las reglas de negocio y casos borde de la spec.
## Corrige problemas in-place con fallbacks seguros y devuelve una lista de advertencias legibles.


func validate(def: StageDefinition, is_last_stage: bool = false) -> PackedStringArray:
	var warnings := PackedStringArray()
	if def == null:
		warnings.append("StageDefinition nula provista al validador.")
		return warnings

	## 1. Validación de Suelos (FloorArea)
	if def.floors.is_empty():
		warnings.append("Mapa sin FloorArea: se genera un suelo por defecto (12x10) para evitar colapsar la física.")
		def.floors.append(StageBox.new("fallback_floor", Vector3(0.0, -0.25, 0.0), Vector3(12.0, 0.5, 10.0)))

	## 2. Validación de PlayerSpawn
	if not def.has_entry_spawn:
		var first_floor: StageBox = def.floors[0]
		def.has_entry_spawn = true
		def.entry_spawn = Vector3(first_floor.center.x, first_floor.get_top_y(), first_floor.center.z)
		warnings.append("Mapa sin PlayerSpawn de entrada: usando centro del primer suelo (%s)." % str(def.entry_spawn))

	if not def.has_return_spawn:
		def.has_return_spawn = true
		def.return_spawn = def.entry_spawn

	## 3. Validación de NorthGate
	if not def.has_north_gate and not is_last_stage:
		warnings.append("Mapa no terminal sin NorthGate: no existirá puerta hacia el siguiente Stage.")

	## 4. Desduplicación de IDs
	_deduplicate_box_ids(def.floors, "floor", warnings)
	_deduplicate_box_ids(def.walls, "wall", warnings)
	_deduplicate_box_ids(def.elevation_blocks, "step", warnings)
	_deduplicate_dict_ids(def.combat_target_spawns, "target", warnings)
	_deduplicate_dict_ids(def.carryable_spawns, "carryable", warnings)

	## 5. Validación del Reto (Challenge)
	if def.challenge == null:
		def.challenge = StageChallengeConfig.new(StageChallengeConfig.TYPE_NONE)

	match def.challenge.challenge_type:
		StageChallengeConfig.TYPE_DEFEAT_ENEMIES:
			var mortal_count: int = 0
			for t in def.combat_target_spawns:
				if not bool(t.get("is_immortal", false)) and not bool(t.get("is_stationary", false)):
					mortal_count += 1
			var req_count: int = def.challenge.get_int_param("count", 0)
			if req_count <= 0:
				def.challenge.params["count"] = mortal_count
			elif req_count > mortal_count:
				warnings.append(
					"DEFEAT_ENEMIES requiere %d enemigos pero solo hay %d disponibles: ajustando al total disponible."
					% [req_count, mortal_count]
				)
				def.challenge.params["count"] = mortal_count

		StageChallengeConfig.TYPE_OPEN_CHEST_AND_LOOT:
			var chest_id: String = def.challenge.get_string_param("chest_id", "")
			var chest_found: bool = false
			for t in def.combat_target_spawns:
				if StageDefinition.is_chest_spawn(t):
					if chest_id.is_empty() or str(t.get("id", "")) == chest_id:
						chest_found = true
						if chest_id.is_empty():
							def.challenge.params["chest_id"] = str(t.get("id", ""))
						break
			if not chest_found:
				warnings.append("OPEN_CHEST_AND_LOOT configurado pero no se encontró un cofre de tesoro en el mapa.")

		StageChallengeConfig.TYPE_SOLVE_PUZZLES:
			var req_sw: bool = def.challenge.get_bool_param("require_switch", true)
			var req_ped: bool = def.challenge.get_bool_param("require_pedestal", true)
			if req_sw and not def.has_weight_switch:
				warnings.append("SOLVE_PUZZLES requiere baldosa de peso pero no hay WeightSwitchMarker: omitiendo requisito.")
				def.challenge.params["require_switch"] = false
			if req_ped and not def.has_crystal_pedestal:
				warnings.append("SOLVE_PUZZLES requiere pedestal pero no hay CrystalPedestalMarker: omitiendo requisito.")
				def.challenge.params["require_pedestal"] = false

		StageChallengeConfig.TYPE_CAST_ON_ALTAR:
			if not def.has_magic_altar:
				warnings.append("CAST_ON_ALTAR configurado pero no hay MagicAltarMarker en el mapa: degradando a TYPE_NONE.")
				def.challenge.challenge_type = StageChallengeConfig.TYPE_NONE

	return warnings


func _deduplicate_box_ids(boxes: Array[StageBox], prefix: String, warnings: PackedStringArray) -> void:
	var seen: Dictionary = {}
	for box in boxes:
		var raw_id: String = box.id if not box.id.is_empty() else prefix
		if not seen.has(raw_id):
			seen[raw_id] = 1
			box.id = raw_id
		else:
			seen[raw_id] += 1
			var new_id: String = "%s_%d" % [raw_id, seen[raw_id]]
			warnings.append("ID duplicado detectado en %s: renombrado '%s' a '%s'." % [prefix, raw_id, new_id])
			box.id = new_id


func _deduplicate_dict_ids(items: Array[Dictionary], prefix: String, warnings: PackedStringArray) -> void:
	var seen: Dictionary = {}
	for item in items:
		var raw_id: String = str(item.get("id", prefix))
		if not seen.has(raw_id):
			seen[raw_id] = 1
			item["id"] = raw_id
		else:
			seen[raw_id] += 1
			var new_id: String = "%s_%d" % [raw_id, seen[raw_id]]
			warnings.append("ID duplicado detectado en %s: renombrado '%s' a '%s'." % [prefix, raw_id, new_id])
			item["id"] = new_id
