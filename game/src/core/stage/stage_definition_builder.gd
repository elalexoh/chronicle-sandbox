class_name StageDefinitionBuilder
extends RefCounted
## Builder fluido para construir instancias de StageDefinition puras en tests y fakes sin escenas .tscn.

var _def: StageDefinition


func _init() -> void:
	_def = StageDefinition.new()


func with_id(id_val: String) -> StageDefinitionBuilder:
	_def.stage_id = id_val
	return self


func with_title(title_val: String) -> StageDefinitionBuilder:
	_def.title = title_val
	return self


func with_objective(
	obj_text: String,
	progress_text: String = "",
	completed_text: String = ""
) -> StageDefinitionBuilder:
	_def.objective_text = obj_text
	_def.objective_progress_text = progress_text
	_def.completed_text = completed_text
	return self


func with_floor_color(col: Color) -> StageDefinitionBuilder:
	_def.floor_color = col
	return self


func with_floor(
	id_val: String,
	center: Vector3,
	size: Vector3,
	shape: String = StageBox.SHAPE_BOX
) -> StageDefinitionBuilder:
	_def.floors.append(StageBox.new(id_val, center, size, shape))
	return self


func with_wall(
	id_val: String,
	center: Vector3,
	size: Vector3,
	shape: String = StageBox.SHAPE_BOX
) -> StageDefinitionBuilder:
	_def.walls.append(StageBox.new(id_val, center, size, shape))
	return self


func with_elevation_block(
	id_val: String,
	center: Vector3,
	size: Vector3,
	shape: String = StageBox.SHAPE_BOX
) -> StageDefinitionBuilder:
	_def.elevation_blocks.append(StageBox.new(id_val, center, size, shape))
	return self


func with_combat_target(
	target_id: String,
	display_name: String,
	max_hp: int,
	defense: int,
	is_immortal: bool,
	pos: Vector3,
	respawn_sec: float = 3.0,
	is_stationary: bool = false,
	model_kind: String = StageDefinition.MODEL_AUTO
) -> StageDefinitionBuilder:
	_def.combat_target_spawns.append({
		"id": target_id,
		"display_name": display_name,
		"max_hp": max_hp,
		"defense": defense,
		"is_immortal": is_immortal,
		"is_stationary": is_stationary,
		"position": pos,
		"respawn_seconds": respawn_sec,
		"model_kind": model_kind
	})
	return self


func with_carryable(
	entity_id: String,
	display_name: String,
	kind: String,
	pos: Vector3
) -> StageDefinitionBuilder:
	_def.carryable_spawns.append({
		"id": entity_id,
		"display_name": display_name,
		"kind": kind,
		"position": pos
	})
	return self


func with_weight_switch(pos: Vector3) -> StageDefinitionBuilder:
	_def.has_weight_switch = true
	_def.weight_switch_position = pos
	return self


func with_crystal_pedestal(pos: Vector3) -> StageDefinitionBuilder:
	_def.has_crystal_pedestal = true
	_def.crystal_pedestal_position = pos
	return self


func with_magic_altar(pos: Vector3) -> StageDefinitionBuilder:
	_def.has_magic_altar = true
	_def.magic_altar_position = pos
	return self


func with_north_gate(
	pos: Vector3 = Vector3(0.0, 0.0, -4.8),
	gap_width: float = StageDefinition.DEFAULT_GATE_GAP_WIDTH,
	trigger_margin: float = StageDefinition.DEFAULT_NORTH_TRIGGER_MARGIN,
	blocker_size: Vector3 = StageDefinition.DEFAULT_GATE_BLOCKER_SIZE
) -> StageDefinitionBuilder:
	_def.set_north_gate(StageDefinition.make_gate(pos, gap_width, trigger_margin, blocker_size))
	return self


func with_south_gate(
	pos: Vector3 = Vector3(0.0, 0.0, 5.2),
	gap_width: float = StageDefinition.DEFAULT_GATE_GAP_WIDTH,
	trigger_margin: float = StageDefinition.DEFAULT_SOUTH_TRIGGER_MARGIN,
	blocker_size: Vector3 = StageDefinition.DEFAULT_GATE_BLOCKER_SIZE
) -> StageDefinitionBuilder:
	_def.set_south_gate(StageDefinition.make_gate(pos, gap_width, trigger_margin, blocker_size))
	return self


func with_spawns(entry: Vector3, return_pos: Vector3 = Vector3.ZERO) -> StageDefinitionBuilder:
	_def.has_entry_spawn = true
	_def.entry_spawn = entry
	if return_pos != Vector3.ZERO:
		_def.has_return_spawn = true
		_def.return_spawn = return_pos
	else:
		_def.has_return_spawn = true
		_def.return_spawn = entry
	return self


func with_challenge(
	challenge_type: String,
	params: Dictionary = {},
	goal_zones: Array[Dictionary] = []
) -> StageDefinitionBuilder:
	var cfg := StageChallengeConfig.new(challenge_type, params)
	cfg.goal_zones = goal_zones
	_def.challenge = cfg
	return self


func build() -> StageDefinition:
	return _def


## Preset que reproduce los datos del Test Arena original (Spec 02) con 3 escalones
static func legacy_arena_stage() -> StageDefinition:
	var b := StageDefinitionBuilder.new()
	var wall_h: float = 2.4
	var wall_t: float = 0.50

	b.with_id("test_arena_stage")
	b.with_title("STAGE 1/5: MOVIMIENTO Y SALTO")
	b.with_floor_color(Color(0.36, 0.42, 0.24, 1.0))
	b.with_floor("stage_floor_main", Vector3(0.0, -0.25, 0.0), Vector3(13.0, 0.5, 11.0))

	b.with_wall("stage_west_wall", Vector3(-6.2, wall_h * 0.5, 0.0), Vector3(wall_t, wall_h, 11.0))
	b.with_wall("stage_east_wall", Vector3(6.2, wall_h * 0.5, 0.0), Vector3(wall_t, wall_h, 11.0))
	b.with_wall("stage_north_left_wall", Vector3(-3.9, wall_h * 0.5, -5.0), Vector3(4.6, wall_h, wall_t))
	b.with_wall("stage_north_right_wall", Vector3(3.9, wall_h * 0.5, -5.0), Vector3(4.6, wall_h, wall_t))
	b.with_wall("stage_south_left_curb", Vector3(-3.9, 0.35, 5.2), Vector3(4.6, 0.70, wall_t))
	b.with_wall("stage_south_right_curb", Vector3(3.9, 0.35, 5.2), Vector3(4.6, 0.70, wall_t))

	b.with_north_gate(Vector3(0.0, 0.0, -4.8), 3.5, 0.45, Vector3(3.2, 2.4, 0.45))
	b.with_south_gate(Vector3(0.0, 0.0, 5.2), 3.5, 0.55, Vector3(3.2, 2.4, 0.45))
	b.with_spawns(Vector3(0.0, 0.0, 3.8), Vector3(0.0, 0.0, -3.2))

	b.with_elevation_block("step_low_05m", Vector3(2.4, 0.275, -1.6), Vector3(3.6, 0.55, 2.8))
	b.with_elevation_block("step_mid_10m", Vector3(-2.6, 0.225, 0.8), Vector3(2.4, 0.45, 2.2))
	b.with_elevation_block("step_high_15m", Vector3(-2.6, 0.45, -1.8), Vector3(2.4, 0.90, 2.2))

	var zones: Array[Dictionary] = [
		{
			"id": "jump_advance_zone",
			"center": Vector3(0.0, 0.0, -0.2),
			"size_xz": Vector2(10.0, 2.8),
			"require_jump": true
		},
		{
			"id": "north_terrace_beacon",
			"center": Vector3(0.0, 0.0, -2.6),
			"size_xz": Vector2(10.0, 2.0),
			"require_jump": false
		}
	]
	b.with_challenge(StageChallengeConfig.TYPE_REACH_ZONE, {}, zones)
	return b.build()


## Preset que reproduce los datos exactos de los 5 Stages del tutorial
static func tutorial_stage(idx: int) -> StageDefinition:
	var b := StageDefinitionBuilder.new()
	var wall_h: float = 2.4
	var wall_t: float = 0.50

	if idx == 0:
		## Stage 1: Movimiento y Salto (Minimalista 4x4)
		b.with_id("stage_01_movement")
		b.with_title("STAGE 1/5: MOVIMIENTO Y SALTO")
		b.with_floor_color(Color(0.36, 0.42, 0.24, 1.0))
		b.with_objective(
			"Reto: Muévete y salta con [B] (Espacio / Botón A) para desbloquear la Puerta Norte.",
			"Reto: ¡Muy bien! Cruza la Puerta Norte (▲) para avanzar al siguiente Stage."
		)
		b.with_floor("stage_floor_main", Vector3(0.0, -0.25, 0.0), Vector3(4.0, 0.5, 4.0))
		b.with_wall("stage_west_wall", Vector3(-1.95, wall_h * 0.5, 0.0), Vector3(wall_t, wall_h, 4.0))
		b.with_wall("stage_east_wall", Vector3(1.95, wall_h * 0.5, 0.0), Vector3(wall_t, wall_h, 4.0))
		b.with_wall("stage_north_left_wall", Vector3(-1.4, wall_h * 0.5, -1.95), Vector3(1.2, wall_h, wall_t))
		b.with_wall("stage_north_right_wall", Vector3(1.4, wall_h * 0.5, -1.95), Vector3(1.2, wall_h, wall_t))
		b.with_wall("stage_south_left_curb", Vector3(-1.4, 0.35, 1.95), Vector3(1.2, 0.70, wall_t))
		b.with_wall("stage_south_right_curb", Vector3(1.4, 0.35, 1.95), Vector3(1.2, 0.70, wall_t))

		b.with_north_gate(Vector3(0.0, 0.0, -1.9), 1.6, 0.35, Vector3(1.6, 2.4, 0.35))
		b.with_south_gate(Vector3(0.0, 0.0, 1.9), 1.6, 0.35, Vector3(1.6, 2.4, 0.35))
		b.with_spawns(Vector3(0.0, 0.0, 1.2), Vector3(0.0, 0.0, -1.2))

		var zones: Array[Dictionary] = [
			{
				"id": "jump_advance_zone",
				"center": Vector3(0.0, 0.0, 0.0),
				"size_xz": Vector2(4.0, 4.0),
				"require_jump": true
			}
		]
		b.with_challenge(StageChallengeConfig.TYPE_REACH_ZONE, {}, zones)
		return b.build()

	if idx == 1:
		## Stage 2: Combate Cuerpo a Cuerpo (Arena 8x8 Cyclops Pura)
		b.with_id("stage_02_combat")
		b.with_title("STAGE 2/5: COMBATE CUERPO A CUERPO")
		b.with_floor_color(Color(0.42, 0.34, 0.24, 1.0))
		b.with_objective(
			"Reto: Derrota a los 2 Orcos con [A] (J/Z/Botón B en Xbox) o Ataque Cargado ({done} / {total} derrotados)."
		)
		b.with_floor("stage_floor_main", Vector3(0.0, -0.25, 0.0), Vector3(8.0, 0.5, 8.0))
		b.with_north_gate(Vector3(0.0, 0.0, -3.9), 1.6, 0.35, Vector3(1.6, 2.4, 0.35))
		b.with_south_gate(Vector3(0.0, 0.0, 3.9), 1.6, 0.35, Vector3(1.6, 2.4, 0.35))
		b.with_spawns(Vector3(0.0, 0.0, 3.2), Vector3(0.0, 0.0, -3.2))

		b.with_combat_target("dummy_immortal", "Training Dummy", 999, 0, true, Vector3(0.0, 0.0, 1.0), 0.0, false, StageDefinition.MODEL_DUMMY)
		b.with_combat_target("goblin_left", "Orc Raider A", 50, 2, false, Vector3(-2.0, 0.0, -1.0), 999.0, false, StageDefinition.MODEL_ORC)
		b.with_combat_target("goblin_right", "Orc Warrior B", 50, 2, false, Vector3(2.0, 0.0, -1.0), 999.0, false, StageDefinition.MODEL_ORC_LARGE)
		b.with_challenge(StageChallengeConfig.TYPE_DEFEAT_ENEMIES, {"count": 2})
		return b.build()

	## Suelo base común 8x8 para stages 3 a 5 (Cyclops puro sin muros perimetrales)
	b.with_floor("stage_floor_main", Vector3(0.0, -0.25, 0.0), Vector3(8.0, 0.5, 8.0))
	b.with_north_gate(Vector3(0.0, 0.0, -3.9), 1.6, 0.35, Vector3(1.6, 2.4, 0.35))
	b.with_south_gate(Vector3(0.0, 0.0, 3.9), 1.6, 0.35, Vector3(1.6, 2.4, 0.35))
	b.with_spawns(Vector3(0.0, 0.0, 3.2), Vector3(0.0, 0.0, -3.2))

	match idx:

		2: ## Stage 3: Cofre del Tesoro y Botín
			b.with_id("stage_03_loot")
			b.with_title("STAGE 3/5: COFRE DEL TESORO Y BOTÍN")
			b.with_floor_color(Color(0.38, 0.40, 0.22, 1.0))
			b.with_objective(
				"Reto: Golpea el Cofre del Tesoro con [A] para abrirlo.",
				"Reto: Acércate a los objetos que cayeron del cofre para recogerlos automáticamente."
			)
			b.with_combat_target("treasure_chest_center", "Treasure Chest", 15, 0, false, Vector3(0.0, 0.0, 0.0), 4.0, true, StageDefinition.MODEL_CHEST)
			b.with_challenge(StageChallengeConfig.TYPE_OPEN_CHEST_AND_LOOT, {"chest_id": "treasure_chest_center"})

		3: ## Stage 4: Levantar, Apilar y Puzzles [X]
			b.with_id("stage_04_puzzles")
			b.with_title("STAGE 4/5: LEVANTAR, APILAR Y PUZZLES [X]")
			b.with_floor_color(Color(0.28, 0.38, 0.30, 1.0))
			b.with_objective(
				"Reto: Usa [X] (I / Botón Y en Xbox) para poner un Barril en la Baldosa Derecha Y la Llave Azul en el Pedestal Izquierdo."
			)
			b.with_carryable("barrel_1", "Wooden Barrel A", LiftCarryConfig.KIND_BARREL, Vector3(2.0, 0.0, 1.2))
			b.with_carryable("barrel_2", "Wooden Barrel B", LiftCarryConfig.KIND_BARREL, Vector3(3.0, 0.0, 1.2))
			b.with_carryable("crystal_key_orb", "Crystal Key", LiftCarryConfig.KIND_CRYSTAL_KEY, Vector3(-2.0, 0.0, 1.2))
			b.with_weight_switch(Vector3(2.0, 0.0, -1.0))
			b.with_crystal_pedestal(Vector3(-2.0, 0.0, -1.0))
			b.with_challenge(StageChallengeConfig.TYPE_SOLVE_PUZZLES, {"require_switch": true, "require_pedestal": true})

		4: ## Stage 5: Altar de Magia y Spell Stacking [Y]
			b.with_id("stage_05_magic")
			b.with_title("STAGE 5/5: ALTAR DE MAGIA Y SPELL STACKING [Y]")
			b.with_floor_color(Color(0.2, 0.35, 0.42, 1.0))
			b.with_objective(
				"Reto: Mantén [Y] (Shift/U / Botón X en Xbox) para mover el Target Ring y lanza un hechizo sobre el Altar Central."
			)
			b.with_combat_target("goblin_left", "Crystal Guardian A", 60, 2, false, Vector3(-2.0, 0.0, -1.0), 6.0, false, StageDefinition.MODEL_ORC)
			b.with_combat_target("goblin_right", "Crystal Guardian B", 60, 2, false, Vector3(2.0, 0.0, -1.0), 6.0, false, StageDefinition.MODEL_ORC)
			b.with_magic_altar(Vector3(0.0, 0.0, 0.0))
			b.with_challenge(StageChallengeConfig.TYPE_CAST_ON_ALTAR)

	return b.build()
