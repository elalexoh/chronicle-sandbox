extends GutTestLite
## Suite de pruebas unitarias para LiftCarryConfig, CarryableEntityCore, DungeonPuzzleCore,
## LiftAndCarryCore y GodotCombatArenaAdapter (RN-01 a RN-05 de 07-lift-and-carry-mechanics).

var _config: LiftCarryConfig
var _fake_input: FakePlayerInput
var _fake_interaction_feedback: FakeInteractionFeedback
var _fake_combat_feedback: FakeCombatFeedback
var _lift_core: LiftAndCarryCore
var _tick_60hz: float = 1.0 / 60.0


func before_each() -> void:
	_config = LiftCarryConfig.new()
	_fake_input = FakePlayerInput.new()
	_fake_interaction_feedback = FakeInteractionFeedback.new()
	_fake_combat_feedback = FakeCombatFeedback.new()
	_lift_core = LiftAndCarryCore.new(
		_config,
		_fake_input,
		_fake_interaction_feedback,
		_fake_combat_feedback
	)


func test_lift_barrel_with_button_x_reduces_move_speed_to_80_percent_and_blocks_sword_attack() -> void:
	## RN-01 y RN-02: Levantar barril con [X] reduce velocidad al 80% y bloquea ataque con espada [A]
	var barrel := CarryableEntityCore.new(
		"barrel_1",
		"Barril",
		LiftCarryConfig.KIND_BARREL,
		Vector3(0.0, 0.0, 1.1)
	)
	_lift_core.register_carryable(barrel)

	var targets: Array[CombatTargetCore] = []
	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, 0.0, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false

	assert_true(_lift_core.is_carrying(), "El Clavat debe estar cargando el barril tras presionar [X]")
	assert_eq(barrel.get_state(), LiftCarryConfig.STATE_CARRIED, "El barril pasa a estado CARRIED")
	assert_almost_eq(
		_lift_core.get_move_speed_multiplier(),
		0.80,
		0.0001,
		"Caminar cargando reduce la velocidad al 80%"
	)
	assert_almost_eq(
		barrel.get_position().y,
		_config.carry_height_offset,
		0.001,
		"El barril se posiciona sobre la cabeza del Clavat"
	)
	assert_eq(_fake_interaction_feedback.lifted_events.size(), 1, "Se emite 1 evento on_entity_lifted")

	## Verificar que MeleeCombatCore bloquea [A] cuando está cargando (is_carrying_object = true)
	var combat_core := MeleeCombatCore.new(MeleeCombatConfig.new(), _fake_input)
	_fake_input.button_a_just_pressed = true
	combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz, true)
	_fake_input.button_a_just_pressed = false
	assert_eq(combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "Mientras carga un objeto no puede atacar con [A]")


func test_throw_barrel_parabola_hits_skeleton_for_impact_damage_and_lands_on_ground() -> void:
	## RN-03: Lanzar barril en parábola FX32 a 60 Hz impacta a un esqueleto vivo y luego aterriza
	var barrel := CarryableEntityCore.new(
		"barrel_throw",
		"Barril",
		LiftCarryConfig.KIND_BARREL,
		Vector3(0.0, 0.0, 1.0)
	)
	var skeleton := CombatTargetCore.new(
		"goblin_left",
		"Skeleton Minion",
		60,
		2,
		false,
		Vector3(0.0, 0.0, 2.2),
		3.0
	)
	var targets: Array[CombatTargetCore] = [skeleton]
	_lift_core.register_carryable(barrel)

	## 1. Levantar con [X]
	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, 0.0, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false
	assert_true(_lift_core.is_carrying(), "Barril levantado")

	## 2. Volver a presionar [X] sin otro objeto delante -> Lanzamiento parabólico
	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, 0.0, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false

	assert_false(_lift_core.is_carrying(), "El Clavat ya no lleva el barril tras lanzarlo")
	assert_eq(barrel.get_state(), LiftCarryConfig.STATE_THROWN, "El barril entra en vuelo parabólico THROWN")
	assert_eq(_fake_interaction_feedback.thrown_events.size(), 1, "Se emite 1 evento on_entity_thrown")

	## 3. Avanzar frames de 60 Hz hasta que impacte al esqueleto y termine aterrizando en el suelo
	for _i in range(45):
		_lift_core.step_interaction(Vector3.ZERO, 0.0, false, targets, null, _tick_60hz)

	var expected_hp: int = 60 - (_config.throw_impact_damage - 2)
	assert_eq(skeleton.get_current_hp(), expected_hp, "El barril lanzado inflige daño de impacto al esqueleto")
	assert_eq(_fake_combat_feedback.hit_events.size(), 1, "Emite número de daño flotante pesado por impacto de objeto")
	assert_eq(barrel.get_state(), LiftCarryConfig.STATE_GROUNDED, "El barril termina aterrizando en el suelo")
	assert_almost_eq(barrel.get_position().y, 0.0, 0.001, "El barril reposa a nivel de suelo y=0.0")


func test_stack_barrels_up_to_three_levels_and_reject_fourth_level_with_throw() -> void:
	## RN-04: Apilar hasta 3 niveles de altura; un 4to objeto no puede apilarse y se lanza
	var b1 := CarryableEntityCore.new("b1", "Barril 1", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.0, 1.2))
	var b2 := CarryableEntityCore.new("b2", "Barril 2", LiftCarryConfig.KIND_BARREL, Vector3(-1.0, 0.0, 0.0))
	var b3 := CarryableEntityCore.new("b3", "Barril 3", LiftCarryConfig.KIND_BARREL, Vector3(1.0, 0.0, 0.0))
	var b4 := CarryableEntityCore.new("b4", "Barril 4", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.0, -1.0))

	_lift_core.register_carryable(b1)
	_lift_core.register_carryable(b2)
	_lift_core.register_carryable(b3)
	_lift_core.register_carryable(b4)
	var targets: Array[CombatTargetCore] = []

	## Levantar b2 (mirando a -X: -PI/2) y apilarlo sobre b1 (mirando a +Z: 0 rad) -> Nivel 2
	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, -PI * 0.5, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false
	assert_eq(_lift_core.get_carried_entity(), b2, "Levanta b2")

	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, 0.0, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false
	assert_eq(b2.get_state(), LiftCarryConfig.STATE_STACKED, "b2 queda apilado sobre b1")
	assert_eq(b2.get_stack_level(), 2, "b2 alcanza el nivel 2 de la torre")

	## Levantar b3 (mirando a +X: +PI/2) y apilarlo sobre la torre (mirando a +Z: 0 rad) -> Nivel 3
	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, PI * 0.5, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false
	assert_eq(_lift_core.get_carried_entity(), b3, "Levanta b3")

	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, 0.0, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false
	assert_eq(b3.get_state(), LiftCarryConfig.STATE_STACKED, "b3 queda apilado sobre b2")
	assert_eq(b3.get_stack_level(), 3, "b3 alcanza el nivel máximo 3 de la torre")

	## Levantar b4 (mirando a -Z: PI rad) e intentar apilarlo frente a la torre de 3 niveles -> debe lanzarlo
	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, PI, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false
	assert_eq(_lift_core.get_carried_entity(), b4, "Levanta b4")

	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, 0.0, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false
	assert_eq(
		b4.get_state(),
		LiftCarryConfig.STATE_THROWN,
		"Al estar la torre en su tope de 3 niveles, presionar [X] lanza el 4to barril"
	)


func test_lift_live_skeleton_enemy_and_throw_it_across_arena() -> void:
	## RN-01: También es posible levantar a un Esqueleto vivo con [X] y lanzarlo
	var skeleton := CombatTargetCore.new(
		"goblin_right",
		"Skeleton Warrior",
		85,
		4,
		false,
		Vector3(0.0, 0.0, 1.15),
		3.0
	)
	var enemy_carry := CarryableEntityCore.new(
		"carry_goblin_right",
		"Skeleton Warrior",
		LiftCarryConfig.KIND_ENEMY,
		skeleton.get_current_position(),
		skeleton
	)
	_lift_core.register_carryable(enemy_carry)
	var targets: Array[CombatTargetCore] = [skeleton]

	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, 0.0, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false

	assert_true(_lift_core.is_carrying(), "El Clavat puede levantar al Esqueleto vivo con [X]")
	assert_almost_eq(
		skeleton.get_current_position().y,
		_config.carry_height_offset,
		0.001,
		"La posición del CombatTargetCore del esqueleto sube sobre la cabeza del Clavat"
	)

	## Lanzar al esqueleto hacia adelante
	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3.ZERO, 0.0, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false

	for _i in range(45):
		_lift_core.step_interaction(Vector3.ZERO, 0.0, false, targets, null, _tick_60hz)

	assert_true(skeleton.get_current_position().z > 2.5, "El esqueleto lanzado aterriza más adelante en la arena")
	assert_almost_eq(skeleton.get_current_position().y, 0.0, 0.001, "El esqueleto vuelve al suelo y=0.0 tras el vuelo")


func test_weight_switch_and_crystal_key_pedestal_open_dungeon_gate() -> void:
	## RN-05: Interruptor de peso y Pedestal de Llave de Cristal abren la Reja de Mazmorra
	var puzzle := DungeonPuzzleCore.new(
		Vector3(3.2, 0.0, -0.4),
		Vector3(-3.2, 0.0, -0.4),
		Vector3(0.0, 0.0, -5.8),
		_config
	)
	var barrel := CarryableEntityCore.new("b_sw", "Barril", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.0, 0.0))
	var key_orb := CarryableEntityCore.new(
		"crystal_key",
		"Llave de Cristal",
		LiftCarryConfig.KIND_CRYSTAL_KEY,
		Vector3(0.0, 0.0, 1.0)
	)
	var carryables: Array[CarryableEntityCore] = [barrel, key_orb]

	puzzle.evaluate_puzzles(Vector3.ZERO, carryables, _fake_interaction_feedback)
	assert_false(puzzle.is_gate_open(), "Inicialmente la reja está cerrada")

	## 1. Colocar barril sobre el interruptor de peso -> abre la reja
	barrel.set_position(Vector3(3.2, 0.0, -0.4))
	puzzle.evaluate_puzzles(Vector3.ZERO, carryables, _fake_interaction_feedback)
	assert_true(puzzle.is_switch_pressed(), "El barril activa el interruptor de peso")
	assert_true(puzzle.is_gate_open(), "La reja se abre cuando el interruptor está presionado")

	## Retirar el barril -> el interruptor se apaga y la reja se cierra
	barrel.set_position(Vector3(0.0, 0.0, 0.0))
	puzzle.evaluate_puzzles(Vector3.ZERO, carryables, _fake_interaction_feedback)
	assert_false(puzzle.is_switch_pressed(), "Al quitar el peso el interruptor se desactiva")
	assert_false(puzzle.is_gate_open(), "La reja vuelve a cerrarse si no hay peso ni llave")

	## 2. Colocar la Llave de Cristal en el Pedestal -> desbloquea el pedestal y abre la reja
	key_orb.set_position(Vector3(-3.2, 0.0, -0.4))
	puzzle.evaluate_puzzles(Vector3.ZERO, carryables, _fake_interaction_feedback)
	assert_true(puzzle.is_pedestal_unlocked(), "La Llave de Cristal desbloquea el pedestal")
	assert_true(puzzle.is_gate_open(), "El pedestal desbloqueado abre la reja de mazmorra")


func test_pressing_button_x_facing_weight_switch_places_barrel_directly_onto_switch() -> void:
	## RN-06: Si el Clavat carga un barril y pulsa [X] mirando hacia la Baldosa de Peso cercana,
	## lo coloca suavemente sobre el centro de la baldosa en vez de lanzarlo lejos.
	var sw_pos := Vector3(5.2, 0.0, -4.6)
	var ped_pos := Vector3(-5.4, 0.0, -4.6)
	var gate_pos := Vector3(-5.2, 0.0, -7.2)
	var puzzle := DungeonPuzzleCore.new(sw_pos, ped_pos, gate_pos, _config)

	var barrel := CarryableEntityCore.new(
		"barrel_1",
		"Barril",
		LiftCarryConfig.KIND_BARREL,
		Vector3(3.6, 0.0, -4.6)
	)
	_lift_core.register_carryable(barrel)
	var targets: Array[CombatTargetCore] = []

	## 1. Jugador se sitúa en (3.6, 0, -3.5) mirando hacia -Z (PI rad) y levanta el barril
	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3(3.6, 0.0, -3.5), PI, false, targets, puzzle, _tick_60hz)
	_fake_input.button_x_just_pressed = false
	assert_true(_lift_core.is_carrying(), "Levanta el barril en el Cuarto 3")

	## 2. Jugador se acerca a (3.9, 0, -4.6) mirando hacia +X (PI/2 rad, hacia la Baldosa en 5.2, 0, -4.6) y pulsa [X]
	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3(3.9, 0.0, -4.6), PI * 0.5, false, targets, puzzle, _tick_60hz)
	_fake_input.button_x_just_pressed = false

	assert_false(_lift_core.is_carrying(), "Deja de cargar el barril")
	assert_eq(barrel.get_state(), LiftCarryConfig.STATE_GROUNDED, "El barril se posa directamente en suelo sobre la baldosa")
	assert_eq(barrel.get_position(), sw_pos, "El barril queda centrado sobre la Baldosa de Peso")
	assert_true(puzzle.is_switch_pressed(), "La Baldosa de Peso queda activada inmediatamente")
	assert_true(puzzle.is_gate_open(), "La Reja de Mazmorra se abre")


func test_combat_arena_adapter_renders_carryables_and_puzzle_nodes_safely_in_headless() -> void:
	var arena_root := Node3D.new()
	var layout_cfg := ArenaLayoutConfig.new()
	layout_cfg.apply_stage_definition(StageDefinitionBuilder.tutorial_stage(3))
	var adapter := GodotCombatArenaAdapter.new(arena_root, layout_cfg)

	assert_eq(
		adapter.get_carryables().size(),
		3,
		"Stage 4 registra 2 barriles y 1 llave de cristal levantables"
	)
	assert_true(adapter.get_puzzle_core() != null, "El Stage instancia el DungeonPuzzleCore")

	adapter.register_carryables_into(_lift_core)
	assert_eq(_lift_core.get_carryables().size(), 3, "Registra las 3 entidades en LiftAndCarryCore")

	adapter.sync_visuals(0.016)
	arena_root.free()


func test_pressing_lift_button_with_empty_hands_and_no_object_in_range_emits_visual_missed_feedback() -> void:
	## Verifica que presionar el botón de Levantar (Y en mando Xbox / I en teclado) lejos de objetos
	## emita siempre feedback visual on_lift_missed para que el jugador reciba confirmación inmediata
	var targets: Array[CombatTargetCore] = []
	_fake_input.button_x_just_pressed = true
	_lift_core.step_interaction(Vector3(0.0, 0.0, 0.0), 0.0, false, targets, null, _tick_60hz)
	_fake_input.button_x_just_pressed = false

	assert_false(_lift_core.is_carrying(), "No levanta nada porque no hay objetos cerca")
	assert_eq(
		_fake_interaction_feedback.missed_lift_events.size(),
		1,
		"Emite evento visual on_lift_missed al presionar el botón con las manos vacías"
	)


func test_puzzle_elements_disabled_cannot_be_activated() -> void:
	## T06: Si un mapa no tiene switch o pedestal, DungeonPuzzleCore ignora su activación
	var puzzle := DungeonPuzzleCore.new(
		Vector3(2.0, 0.0, 0.0),
		Vector3(-2.0, 0.0, 0.0),
		Vector3(0.0, 0.0, -4.0),
		_config,
		false,
		false
	)
	var barrel := CarryableEntityCore.new("b1", "Barrel", LiftCarryConfig.KIND_BARREL, Vector3(2.0, 0.0, 0.0))
	var key := CarryableEntityCore.new("k1", "Key", LiftCarryConfig.KIND_CRYSTAL_KEY, Vector3(-2.0, 0.0, 0.0))
	var carryables: Array[CarryableEntityCore] = [barrel, key]

	puzzle.evaluate_puzzles(Vector3(2.0, 0.0, 0.0), carryables)
	assert_false(puzzle.is_switch_pressed(), "Switch deshabilitado nunca se activa")
	assert_false(puzzle.is_pedestal_unlocked(), "Pedestal deshabilitado nunca se activa")
	assert_false(puzzle.is_gate_open(), "La reja permanece cerrada si los elementos están ausentes")


func test_handle_lift_missed_does_not_spawn_yellow_ring_or_floating_text() -> void:
	var arena_root := Node3D.new()
	var layout_cfg := ArenaLayoutConfig.new()
	layout_cfg.apply_stage_definition(StageDefinitionBuilder.tutorial_stage(0))
	var adapter := GodotCombatArenaAdapter.new(arena_root, layout_cfg)
	var initial_children_count: int = arena_root.get_child_count()

	adapter.handle_lift_missed(Vector3.ZERO, 0.0)

	assert_eq(
		arena_root.get_child_count(),
		initial_children_count,
		"handle_lift_missed no debe agregar ningún anillo ni texto flotante al escenario"
	)
	assert_eq(
		arena_root.find_child("LiftReachPulse", true, false),
		null,
		"No debe existir el nodo LiftReachPulse tras fallar al levantar"
	)
	arena_root.free()


func test_thrown_barrel_landing_on_edge_stacks_preserving_xz_without_centering() -> void:
	## Spec 196 RN-03: Al caer en el borde de otra caja, se apila encima conservando su (x, z) sin centrarse
	var base := CarryableEntityCore.new("base", "Barril Base", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.0, 2.0))
	var thrown := CarryableEntityCore.new("thrown", "Barril Lanzado", LiftCarryConfig.KIND_BARREL, Vector3(0.50, 0.0, 2.0))
	_lift_core.register_carryable(base)
	_lift_core.register_carryable(thrown)

	thrown.launch_throw(0.0, _config)
	thrown.set_position(Vector3(0.50, 1.1, 2.0))
	thrown.set_velocity(Vector3(0.0, -2.0, 0.0))

	for _i in range(40):
		_lift_core.step_interaction(Vector3.ZERO, 0.0, false, [], null, _tick_60hz)
		if thrown.get_state() != LiftCarryConfig.STATE_THROWN:
			break

	assert_eq(thrown.get_state(), LiftCarryConfig.STATE_STACKED, "Debe apilarse sobre la caja base al caer en el borde")
	assert_eq(thrown.get_stack_level(), 2, "Alcanza nivel 2")
	assert_almost_eq(thrown.get_position().y, base.get_height(), 0.001, "Reposa exactamente sobre la tapa superior de la base")
	assert_almost_eq(thrown.get_position().x, 0.50, 0.001, "Conserva X=0.50 en el borde sin centrarse")
	assert_almost_eq(thrown.get_position().z, 2.0, 0.001, "Conserva Z=2.0 sin centrarse")


func test_thrown_barrel_collides_laterally_with_stationary_barrel_without_overlap() -> void:
	## Spec 196 RN-02: Impacto lateral en vuelo frena en la cara de contacto sin atravesar
	var obstacle := CarryableEntityCore.new("obs", "Barril Obstaculo", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.0, 2.0))
	var thrown := CarryableEntityCore.new("thrown", "Barril Lanzado", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.2, 0.5))
	_lift_core.register_carryable(obstacle)
	_lift_core.register_carryable(thrown)

	thrown.launch_throw(0.0, _config)
	thrown.set_position(Vector3(0.0, 0.2, 0.5))
	thrown.set_velocity(Vector3(0.0, 0.0, 8.0))

	for _i in range(45):
		_lift_core.step_interaction(Vector3.ZERO, 0.0, false, [], null, _tick_60hz)

	var min_sep: float = obstacle.get_half_extent() + thrown.get_half_extent()
	var z_dist: float = absf(thrown.get_position().z - obstacle.get_position().z)
	assert_true(z_dist >= min_sep - 0.002, "El barril lanzado nunca debe invadir el AABB del obstáculo (z_dist=%f, min=%f)" % [z_dist, min_sep])
	assert_eq(thrown.get_state(), LiftCarryConfig.STATE_GROUNDED, "Termina aterrizando en el suelo frente al obstáculo")


func test_thrown_barrel_collides_and_stacks_on_pushable_box() -> void:
	## Spec 196 RN-02/RN-03: Colisión y apilamiento en borde contra PushableBoxCore
	var push_box := PushableBoxCore.new("pbox", "Caja Pesada", Vector3(0.0, 0.0, 2.0), 0.45)
	_lift_core.set_pushable_boxes([push_box])
	var thrown := CarryableEntityCore.new("thrown", "Barril", LiftCarryConfig.KIND_BARREL, Vector3(0.60, 0.0, 2.0))
	_lift_core.register_carryable(thrown)

	thrown.launch_throw(0.0, _config)
	thrown.set_position(Vector3(0.60, 1.2, 2.0))
	thrown.set_velocity(Vector3(0.0, -2.0, 0.0))

	for _i in range(40):
		_lift_core.step_interaction(Vector3.ZERO, 0.0, false, [], null, _tick_60hz)
		if thrown.get_state() != LiftCarryConfig.STATE_THROWN:
			break

	var expected_top: float = push_box.get_half_extent() * 1.9
	assert_eq(thrown.get_state(), LiftCarryConfig.STATE_GROUNDED, "Aterriza sobre la caja empujable")
	assert_almost_eq(thrown.get_position().y, expected_top, 0.001, "Queda apoyado sobre la tapa de la PushableBox")
	assert_almost_eq(thrown.get_position().x, 0.60, 0.001, "Conserva X=0.60 en el borde sin centrarse")


func test_thrown_barrel_on_max_stack_height_slides_off_instead_of_overlapping() -> void:
	## Spec 196 RN-04: Un 4to barril lanzado sobre torre de nivel 3 se expulsa al lado y no se atraviesa
	var b1 := CarryableEntityCore.new("b1", "B1", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.0, 2.0))
	var b2 := CarryableEntityCore.new("b2", "B2", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.0, 2.0))
	var b3 := CarryableEntityCore.new("b3", "B3", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.0, 2.0))
	b2.mark_stacked_on(b1, 0.75)
	b3.mark_stacked_on(b2, 0.75)
	var b4 := CarryableEntityCore.new("b4", "B4", LiftCarryConfig.KIND_BARREL, Vector3(0.1, 0.0, 2.0))
	_lift_core.register_carryable(b1)
	_lift_core.register_carryable(b2)
	_lift_core.register_carryable(b3)
	_lift_core.register_carryable(b4)

	b4.launch_throw(0.0, _config)
	b4.set_position(Vector3(0.1, 2.6, 2.0))
	b4.set_velocity(Vector3(0.0, -2.0, 0.0))

	for _i in range(90):
		_lift_core.step_interaction(Vector3.ZERO, 0.0, false, [], null, _tick_60hz)

	var min_sep: float = b3.get_half_extent() + b4.get_half_extent()
	var horiz_sep: float = maxf(absf(b4.get_position().x - b1.get_position().x), absf(b4.get_position().z - b1.get_position().z))
	assert_true(horiz_sep >= min_sep - 0.002, "El 4to barril debe caer fuera del volumen AABB de la torre")
	assert_almost_eq(b4.get_position().y, 0.0, 0.001, "Termina en el suelo al lado de la torre")


