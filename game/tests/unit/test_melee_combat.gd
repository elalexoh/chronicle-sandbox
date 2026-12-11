extends GutTestLite
## Suite de pruebas unitarias para MeleeCombatConfig, MeleeCombatCore, CombatTargetCore,
## CombatResolverCore y GodotCombatArenaAdapter (RN-01 a RN-07 de 05-melee-combat-and-feedback).

var _config: MeleeCombatConfig
var _fake_input: FakePlayerInput
var _combat_core: MeleeCombatCore
var _fake_feedback: FakeCombatFeedback
var _resolver: CombatResolverCore
var _tick_60hz: float = 1.0 / 60.0


func before_each() -> void:
	_config = MeleeCombatConfig.new()
	_fake_input = FakePlayerInput.new()
	_combat_core = MeleeCombatCore.new(_config, _fake_input)
	_fake_feedback = FakeCombatFeedback.new()
	_resolver = CombatResolverCore.new(_config, _fake_feedback)


func test_ground_three_hit_combo_chains_with_input_buffering_and_step_forward() -> void:
	## RN-01: Combo de 3 golpes en suelo ([A] -> [A] -> [A]) con bloqueo de caminata y step-forward FX32
	_fake_input.button_a_just_pressed = true
	var facing: float = _combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_1, "Presionar [A] en suelo inicia ATTACK_1")
	assert_eq(_combat_core.get_swing_id(), 1, "Primer ataque asigna swing_id = 1")
	assert_true(_combat_core.is_in_attack_lock(), "Durante ATTACK_1 la caminata libre queda bloqueada")
	assert_almost_eq(_combat_core.get_move_speed_multiplier(), 0.0, 0.0001, "Multiplicador de caminata libre = 0.0")
	var step_vel_1: Vector3 = _combat_core.get_step_forward_velocity(facing)
	assert_true(step_vel_1.z > 0.0, "Golpe 1 debe tener un micro-paso frontal compacto")

	## Avanzar a mitad de ATTACK_1 y bufferear el segundo golpe con [A]
	for _i in range(8):
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	assert_true(_combat_core.is_hitbox_active(), "La hitbox de ATTACK_1 debe estar activa en los frames centrales")

	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	## Avanzar hasta completar ATTACK_1 -> debe encadenar automáticamente a ATTACK_2
	while _combat_core.get_state() == MeleeCombatCore.STATE_ATTACK_1:
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_2, "El buffer de [A] encadena a ATTACK_2")
	assert_eq(_combat_core.get_swing_id(), 2, "Segundo eslabón incrementa swing_id a 2")
	var step_vel_2: Vector3 = _combat_core.get_step_forward_velocity(facing)
	assert_true(step_vel_2.z > 0.0, "Golpe 2 debe tener impulso frontal moderado")

	## Bufferear el tercer golpe (Finisher) durante ATTACK_2
	for _i in range(5):
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	while _combat_core.get_state() == MeleeCombatCore.STATE_ATTACK_2:
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_3, "El buffer de [A] en ATTACK_2 encadena a ATTACK_3 (Finisher)")
	assert_eq(_combat_core.get_swing_id(), 3, "Tercer eslabón incrementa swing_id a 3")
	assert_true(_combat_core.is_heavy_attack(), "ATTACK_3 se marca como golpe pesado (Finisher)")
	var step_vel_3: Vector3 = _combat_core.get_step_forward_velocity(facing)
	assert_true(step_vel_3.z > step_vel_2.z, "Golpe 3 debe avanzar más que Golpe 2")

	## Completar ATTACK_3 -> vuelve a IDLE
	for _i in range(_config.attack_3_total_frames + 2):
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "Al terminar ATTACK_3 regresa a IDLE")


func test_spaced_out_attacks_reset_to_static_attack_1() -> void:
	## Ejecutar Golpe 1 sin pulsar [A] durante la ventana de combo
	_fake_input.button_a_just_pressed = true
	var facing: float = _combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_1, "Inicia Golpe 1")

	## Dejar expirar completamente Golpe 1 sin pulsar [A]
	for _i in range(_config.attack_1_total_frames + 5):
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "Al no encadenar, resetea a IDLE")

	## Nueva pulsación distanciada: DEBE volver a ser Golpe 1 estático, no Golpe 2
	_fake_input.button_a_just_pressed = true
	facing = _combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_1, "Ataque distanciado debe reiniciar en Golpe 1")
	assert_true(_combat_core.get_step_forward_velocity(facing).z < _config.fx32_per_frame_to_mps(_config.attack_2_step_fx32), "El nuevo Golpe 1 debe usar el micro-paso compacto de Attack 1")


func test_early_combo_chain_cancels_recovery_when_buffered() -> void:
	## Iniciar Golpe 1
	_fake_input.button_a_just_pressed = true
	var facing: float = _combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	## Avanzar hasta el frame activo 6 y pulsar [A]
	for _i in range(5):
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	## Al llegar al cancel_frame (12), debe transicionar a ATTACK_2 sin esperar a total_frames (18)
	while _combat_core.get_state() == MeleeCombatCore.STATE_ATTACK_1:
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_2, "Encadena a ATTACK_2 en el cancel window")


func test_combo_allows_8_direction_reorientation_between_slashes() -> void:
	## RN-01 / Escenario 2: Reorientación a múltiplos de 45° entre golpes del combo
	_fake_input.dpad_vector = Vector2(0.0, 1.0) ## Mirando a 0 rad (+Z)
	_fake_input.button_a_just_pressed = true
	var facing: float = _combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false
	assert_almost_eq(facing, 0.0, 0.001, "ATTACK_1 inicia mirando a 0 rad")

	## Durante ATTACK_1 cambia el D-Pad hacia +X (90°, PI/2) y presiona [A] para encadenar
	_fake_input.dpad_vector = Vector2(1.0, 0.0)
	for _i in range(4):
		facing = _combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = true
	facing = _combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	while _combat_core.get_state() == MeleeCombatCore.STATE_ATTACK_1:
		facing = _combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_2, "Debe haber transicionado a ATTACK_2")
	assert_almost_eq(facing, PI * 0.5, 0.001, "Al iniciar ATTACK_2 se reorienta hacia +X (90 grados)")
	var step_vel_2: Vector3 = _combat_core.get_step_forward_velocity(facing)
	assert_true(step_vel_2.x > 0.0, "El micro-impulso de ATTACK_2 ahora empuja en dirección +X")


func test_holding_button_a_charges_at_half_speed_and_releases_frontal_thrust() -> void:
	## RN-06: Mantener [A] carga al 50% de velocidad y soltar dispara estocada frontal cargada
	_fake_input.button_a_held = true
	for _i in range(_config.charge_threshold_frames):
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_CHARGING, "Mantener [A] entra en estado CHARGING")
	assert_almost_eq(
		_combat_core.get_move_speed_multiplier(),
		_config.charge_move_speed_multiplier,
		0.0001,
		"Durante CHARGING se mueve al 50% de velocidad"
	)

	## Seguir manteniendo [A] hasta alcanzar CHARGE_READY
	for _i in range(_config.charge_ready_frames):
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_CHARGE_READY, "Al completar los frames de carga pasa a CHARGE_READY")

	## Soltar [A] -> ejecuta CHARGE_ATTACK (estocada frontal)
	_fake_input.button_a_held = false
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_CHARGE_ATTACK, "Soltar [A] desde CHARGE_READY dispara CHARGE_ATTACK")
	assert_false(_combat_core.is_spin_attack(), "CHARGE_ATTACK v2 es estocada frontal, no spin 360°")
	assert_true(_combat_core.is_heavy_attack(), "CHARGE_ATTACK es un golpe pesado con 5 frames de hitstop")
	assert_true(_combat_core.get_step_forward_velocity(0.0).z > 0.0, "Estocada frontal debe impulsar hacia adelante")


func test_air_jump_attack_triggers_once_per_jump_and_resets_on_landing() -> void:
	## RN-03 / Escenario 4: Ataque Aéreo ([B] -> [A]) limitado a 1 por salto
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(false, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_JUMP_ATTACK, "Presionar [A] en el aire activa JUMP_ATTACK")

	## Dejar que termine JUMP_ATTACK mientras sigue en el aire (tras jump_attack_max_air_frames)
	for _i in range(_config.jump_attack_max_air_frames + 2):
		_combat_core.step_combat(false, false, 0.0, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "Termina JUMP_ATTACK en el aire")

	## Intentar otro [A] sin haber tocado el suelo -> bloqueado
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(false, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "No permite un segundo JUMP_ATTACK en el mismo salto")

	## Tocar suelo (is_on_floor = true) resetea el permiso aéreo
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(false, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_JUMP_ATTACK, "Tras aterrizar permite un nuevo JUMP_ATTACK al saltar")


func test_hitbox_resolver_prevents_multihit_per_swing_and_applies_hitstop_and_knockback() -> void:
	## RN-04 y RN-05: Un mismo swing_id solo golpea 1 vez por objetivo, aplica hitstop, knockback y parpadeo
	var target := CombatTargetCore.new("goblin_test", "Goblin", 60, 2, false, Vector3(0.0, 0.0, 1.2), 3.0)
	var targets: Array[CombatTargetCore] = [target]

	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	## Avanzar hasta que la hitbox de ATTACK_1 esté activa
	while not _combat_core.is_hitbox_active():
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)

	var hits_first_frame: int = _resolver.resolve_active_hitbox(Vector3.ZERO, 0.0, _combat_core, targets)
	var hits_second_frame: int = _resolver.resolve_active_hitbox(Vector3.ZERO, 0.0, _combat_core, targets)

	assert_eq(hits_first_frame, 1, "Debe impactar en el primer frame activo del swing")
	assert_eq(hits_second_frame, 0, "No debe volver a golpear al mismo objetivo con el mismo swing_id")
	assert_eq(target.get_current_hp(), 60 - (_config.attack_1_damage - 2), "El daño descuenta la defensa del objetivo")
	assert_eq(_combat_core.get_hitstop_frames_remaining(), _config.attack_1_hitstop_frames, "El atacante recibe hitstop")
	assert_eq(target.get_hitstop_frames_remaining(), _config.attack_1_hitstop_frames, "El objetivo recibe hitstop")
	assert_true(target.is_flashing(), "El objetivo entra en parpadeo de daño")
	assert_eq(_fake_feedback.hit_events.size(), 1, "Se emite 1 evento de número de daño flotante")

	## Avanzar los frames de hitstop + knockback del objetivo
	var initial_z: float = target.get_current_position().z
	for _i in range(10):
		_resolver.step_targets(targets, _tick_60hz)
	assert_true(target.get_current_position().z > initial_z, "El knockback desplaza al objetivo hacia atrás (+Z)")


func test_immortal_dummy_survives_while_mortal_target_dies_and_respawns() -> void:
	## RN-06 / Escenario 5: Dummy inmortal nunca muere; objetivo mortal muere a 0 HP y reaparece tras 3.0s
	var dummy := CombatTargetCore.new("dummy", "Dummy", 10, 0, true, Vector3(0.0, 0.0, 1.0), 0.0)
	var goblin := CombatTargetCore.new("goblin", "Goblin", 25, 0, false, Vector3(0.2, 0.0, 1.0), 3.0)
	var targets: Array[CombatTargetCore] = [dummy, goblin]

	## Aplicar 2 golpes de 15 de daño cada uno (total 30 > 25 HP)
	dummy.apply_hit(1, 15, Vector3.BACK, 1000, 3, 6)
	goblin.apply_hit(1, 15, Vector3.BACK, 1000, 3, 6)
	dummy.apply_hit(2, 15, Vector3.BACK, 1000, 3, 6)
	goblin.apply_hit(2, 15, Vector3.BACK, 1000, 3, 6)

	assert_false(dummy.is_defeated(), "El Dummy inmortal nunca entra en estado DEFEATED")
	assert_eq(dummy.get_current_hp(), 1, "El HP del Dummy inmortal nunca baja de 1")
	assert_eq(dummy.get_total_damage_taken(), 30, "El Dummy registra el daño total acumulado")

	assert_true(goblin.is_defeated(), "El enemigo mortal queda DEFEATED al llegar a 0 HP")
	assert_eq(goblin.get_current_hp(), 0, "El HP del enemigo derrotado es 0")
	assert_false(goblin.can_be_hit_by_swing(3), "Un enemigo derrotado ignora nuevos swings")

	## Avanzar 3.1 segundos para verificar el respawn automático
	_resolver.step_targets(targets, 3.1)
	assert_false(goblin.is_defeated(), "Tras cumplir respawn_seconds el enemigo vuelve a estar activo")
	assert_eq(goblin.get_current_hp(), 25, "Al reaparecer restaura su max_hp")
	assert_eq(_fake_feedback.respawned_events.size(), 1, "Emite evento on_target_respawned")


func test_holding_button_y_stance_blocks_melee_attack_initiation() -> void:
	## Caso borde: Mantener [Y] (Target Ring Stance) impide iniciar ataques cuerpo a cuerpo con [A]
	_fake_input.button_y_held = true
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, true, 0.0, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "Con postura [Y] activa no debe iniciar ATTACK_1")


func test_combat_arena_adapter_builds_three_targets_and_spawns_floating_damage_numbers() -> void:
	var arena_root := Node3D.new()
	var layout_cfg := ArenaLayoutConfig.new()
	layout_cfg.apply_stage_definition(StageDefinitionBuilder.tutorial_stage(1))
	var adapter := GodotCombatArenaAdapter.new(arena_root, layout_cfg)

	assert_eq(adapter.get_targets().size(), 3, "Stage 2 debe poblar 1 Dummy inmortal y 2 Orcos")
	adapter.on_hit_landed("dummy_immortal", 30, Vector3(0.0, 0.0, 1.2), true)
	assert_eq(adapter.get_active_floating_number_count(), 1, "Debe instanciar un número de daño flotante retro")

	adapter.sync_visuals(0.75)
	assert_eq(adapter.get_active_floating_number_count(), 0, "El número de daño flotante se libera tras su parábola")

	arena_root.free()


func test_editor_friendly_knockback_multiplier_and_player_exports() -> void:
	# 1. Multiplicador individual de knockback en CombatTargetCore y CombatTargetMarker
	var marker := CombatTargetMarker.new()
	marker.target_id = "orc_heavy"
	marker.knockback_multiplier = 0.25
	marker.knockback_damping = 0.50
	var dict := marker.to_dict()
	assert_almost_eq(float(dict.get("knockback_multiplier", 1.0)), 0.25, 0.001, "El marcador debe exportar knockback_multiplier")
	assert_almost_eq(float(dict.get("knockback_damping", 0.80)), 0.50, 0.001, "El marcador debe exportar knockback_damping")
	marker.free()

	var t_normal := CombatTargetCore.new("normal", "Normal", 100, 0, false, Vector3.ZERO)
	var t_heavy := CombatTargetCore.new("heavy", "Heavy", 100, 0, false, Vector3.ZERO)
	t_heavy.set_knockback_multiplier(0.25)
	t_heavy.set_knockback_damping(0.50)

	t_normal.apply_hit(1, 10, Vector3(0.0, 0.0, 1.0), 1200, 0, 0)
	t_heavy.apply_hit(1, 10, Vector3(0.0, 0.0, 1.0), 1200, 0, 0)
	assert_almost_eq(
		t_heavy.get_knockback_velocity().z,
		t_normal.get_knockback_velocity().z * 0.25,
		0.001,
		"knockback_multiplier = 0.25 debe reducir la velocidad inicial de empuje a la cuarta parte"
	)

	# 2. Propiedades @export de Knockback en GodotPlayerController
	var player := GodotPlayerController.new()
	player.setup(null, 1.4, 0.35)
	player.attack_1_knockback_fx32 = 400
	player.attack_3_knockback_fx32 = 900
	player.knockback_damping_per_frame = 0.60

	var p_cfg := player.get_combat_config()
	assert_not_null(p_cfg, "GodotPlayerController debe exponer su MeleeCombatConfig")
	assert_eq(p_cfg.attack_1_knockback_fx32, 400, "El @export attack_1_knockback_fx32 debe sincronizar MeleeCombatConfig")
	assert_eq(p_cfg.attack_3_knockback_fx32, 900, "El @export attack_3_knockback_fx32 debe sincronizar MeleeCombatConfig")
	assert_almost_eq(p_cfg.knockback_damping_per_frame, 0.60, 0.001, "El @export knockback_damping_per_frame debe sincronizar MeleeCombatConfig")
	player.free()


func test_attack_3_emits_short_jump_impulse_and_charge_hits_frontal_only() -> void:
	## RN-05 & RN-06: Attack 3 emite impulso vertical determinista; Charge Attack golpea solo al frente
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	for _i in range(4):
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false
	while _combat_core.get_state() == MeleeCombatCore.STATE_ATTACK_1:
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)

	for _i in range(4):
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false
	while _combat_core.get_state() == MeleeCombatCore.STATE_ATTACK_2:
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_3)
	var jump_imp: float = _combat_core.consume_attack_3_jump_impulse()
	assert_almost_eq(jump_imp, _config.attack_3_jump_velocity, 0.001, "ATTACK_3 debe emitir su impulso vertical")
	assert_almost_eq(_combat_core.consume_attack_3_jump_impulse(), 0.0, 0.001, "El impulso vertical se consume una sola vez")

	## Probar Charge Attack frontal vs objetivo detrás y objetivo al frente
	_combat_core.reset()
	_fake_input.button_a_held = true
	for _i in range(_config.charge_ready_frames + 1):
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_held = false
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	while not _combat_core.is_hitbox_active():
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)

	var front_t := CombatTargetCore.new("front", "Front", 100, 0, false, Vector3(0.0, 0.0, 2.05))
	var back_t := CombatTargetCore.new("back", "Back", 100, 0, false, Vector3(0.0, 0.0, -1.2))
	var hits: int = _resolver.resolve_active_hitbox(Vector3.ZERO, 0.0, _combat_core, [front_t, back_t])
	assert_eq(hits, 1, "Estocada frontal solo debe golpear al objetivo frontal")
	assert_true(front_t.get_current_hp() < 100, "Objetivo frontal en alcance extendido recibe daño")
	assert_eq(back_t.get_current_hp(), 100, "Objetivo en la espalda queda intacto")
	assert_true(_combat_core.should_brake_step_for_targets(Vector3.ZERO, 0.0, [Vector3(0.0, 0.0, 1.0)]), "Estocada frontal respeta anti-overshoot")


func test_dash_evasion_8dir_iframes_cooldown_and_recovery_cancel() -> void:
	## RN-07, RN-08, RN-09, RN-10: Dash 8-dir, i-frames, cooldown, cancel de FOLLOW_THROUGH y restricciones
	_fake_input.dpad_vector = Vector2(1.0, 0.0)
	_fake_input.dash_just_pressed = true
	var facing: float = _combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.dash_just_pressed = false

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_DASH, "Presionar Dash en suelo entra en STATE_DASH")
	assert_true(_combat_core.is_dashing(), "is_dashing() debe ser true")
	assert_true(_combat_core.is_dash_invulnerable(), "Dash otorga i-frames al iniciar")
	assert_false(_combat_core.is_hitbox_active(), "Dash evasivo no activa hitbox de daño")
	assert_almost_eq(facing, PI * 0.5, 0.001, "Dash orienta al personaje en la dirección de entrada")
	assert_true(_combat_core.get_step_forward_velocity(facing).x > 0.0, "Impulso de Dash empuja en +X")

	## Completar Dash -> pasa a IDLE con cooldown activo
	while _combat_core.is_dashing():
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "Al completar Dash vuelve a IDLE")
	assert_false(_combat_core.is_dash_invulnerable(), "Al salir de Dash terminan los i-frames")
	assert_eq(_combat_core.get_dash_cooldown_frames(), _config.dash_cooldown_frames, "Cooldown de Dash queda armado")

	## Intentar otro Dash inmediatamente durante cooldown -> rechazado
	_fake_input.dash_just_pressed = true
	_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.dash_just_pressed = false
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "No permite Dash durante cooldown")

	## Esperar a que expire cooldown
	for _i in range(_config.dash_cooldown_frames):
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_dash_cooldown_frames(), 0, "Cooldown llega a 0")

	## Cancelar FOLLOW_THROUGH de ATTACK_1 con Dash
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false
	while _combat_core.get_state_frame() <= _config.attack_1_active_end:
		_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_attack_phase(), MeleeCombatCore.PHASE_FOLLOW_THROUGH)

	_fake_input.dash_just_pressed = true
	_combat_core.step_combat(true, false, facing, 0.2, _tick_60hz)
	_fake_input.dash_just_pressed = false
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_DASH, "Dash cancela FOLLOW_THROUGH de ATTACK_1")

	## Caso borde: Bloqueado si lleva un objeto o está en el aire
	_combat_core.reset()
	_fake_input.dash_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz, true)
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "Dash bloqueado mientras carga objeto")
	_combat_core.step_combat(false, false, 0.0, 0.2, _tick_60hz, false)
	_fake_input.dash_just_pressed = false
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "Dash aéreo bloqueado")


func test_durazno_combo_v2_loads_six_clips_and_preserves_backup() -> void:
	## RN-01, RN-02, RN-03: Respaldo intacto y carga de 6 clips v2 en Durazno
	assert_true(ResourceLoader.exists("res://assets/models/characters/durazno/durazno_lowpoly.glb"), "Respaldo durazno_lowpoly.glb intacto")
	assert_true(ResourceLoader.exists("res://assets/models/characters/durazno/durazno_animations.fbx"), "Respaldo durazno_animations.fbx intacto")
	assert_true(ResourceLoader.exists("res://assets/models/characters/durazno/durazno_combo_v2.glb"), "Paquete nuevo durazno_combo_v2.glb existe")

	var pivot := Node3D.new()
	var body := Node3D.new()
	body.add_child(pivot)
	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = cfg.durazno_model_resource_path
	var adapter := GodotCharacterVisualAdapter.new(pivot, body, cfg)
	var ap := adapter.get_animation_player()
	assert_not_null(ap, "Durazno debe tener AnimationPlayer")
	for clip_name in [
		"Durazno_Attack_1",
		"Durazno_Attack_2",
		"Durazno_Attack_3",
		"Durazno_Charge_Stance",
		"Durazno_Charge_Attack",
		"Durazno_Dash",
	]:
		assert_true(ap.has_animation(clip_name), "AnimationPlayer debe tener clip v2: %s" % clip_name)
	adapter.cleanup_visual_materials()
	body.free()


func test_durazno_equips_fae_daggers_dual_wield_by_default_and_preserves_sword() -> void:
	## RN-01..RN-05 (Spec 203): Durazno equipa Dagas Fae duales por defecto; Executioner sigue retrocompatible
	assert_true(ResourceLoader.exists("res://assets/models/weapon/Daggers/dagger_fae.glb"), "Modelo dagger_fae.glb debe existir")
	assert_true(ResourceLoader.exists("res://assets/resources/combat/fae_daggers_profile.tres"), "Recurso fae_daggers_profile.tres debe existir")

	var pivot := Node3D.new()
	var body := Node3D.new()
	body.add_child(pivot)
	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = cfg.durazno_model_resource_path
	var adapter := GodotCharacterVisualAdapter.new(pivot, body, cfg)

	var profile := adapter.get_weapon_visual_profile()
	assert_not_null(profile, "Debe resolver un WeaponVisualProfile")
	assert_eq(profile.weapon_id, "fae_daggers", "Durazno debe usar fae_daggers por defecto")
	assert_true(profile.dual_wield, "Dagas Fae deben activar dual_wield")
	assert_not_null(adapter.get_sword_model_instance(), "Debe instanciar daga principal en mano derecha")
	assert_not_null(adapter.get_offhand_model_instance(), "Debe instanciar daga secundaria en mano izquierda")
	assert_not_null(adapter.get_offhand_pivot(), "Debe existir pivote offhand")

	## Visibilidad conjunta en postura amistosa / push
	adapter.apply_combat_stance_mode(false)
	assert_false(adapter.get_sword_pivot().visible, "Postura amistosa oculta daga principal")
	assert_false(adapter.get_offhand_pivot().visible, "Postura amistosa oculta daga offhand")
	adapter.apply_combat_stance_mode(true)
	assert_true(adapter.get_sword_pivot().visible, "Postura combate muestra daga principal")
	assert_true(adapter.get_offhand_pivot().visible, "Postura combate muestra daga offhand")

	## Cambiar manualmente a Executioner Sword debe limpiar offhand sin huérfanos
	var sword_prof := WeaponVisualProfile.create_default_sword()
	adapter.set_weapon_visual_profile(sword_prof)
	assert_false(adapter.get_weapon_visual_profile().dual_wield, "Executioner no es dual_wield")
	assert_not_null(adapter.get_sword_model_instance(), "Espada Executioner instanciada")
	assert_null(adapter.get_offhand_model_instance(), "Cambiar a espada debe retirar daga offhand")

	adapter.cleanup_visual_materials()
	body.free()


func test_fae_daggers_directional_white_trail_and_no_ground_vfx() -> void:
	## RN-06 (Spec 203): Trail blanco direccional adelante sin efectos en el suelo
	var pivot := Node3D.new()
	var body := Node3D.new()
	body.add_child(pivot)
	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = cfg.durazno_model_resource_path
	cfg.combat_config = MeleeCombatConfig.new()
	var adapter := GodotCharacterVisualAdapter.new(pivot, body, cfg)
	adapter.set_forced_surface_type_for_testing("grass")

	for st in [
		CharacterVisualConfig.STATE_ATTACK_1,
		CharacterVisualConfig.STATE_ATTACK_2,
		CharacterVisualConfig.STATE_ATTACK_3,
		CharacterVisualConfig.STATE_CHARGE_ATTACK,
	]:
		adapter.preview_attack_at_normalized_time(st, 0.45, false)
		var arc := adapter.get_slash_arc_mesh()
		assert_not_null(arc, "Debe existir SlashArcMesh")
		assert_true(arc.visible, "SlashArcMesh debe ser visible en %s" % st)
		assert_true(arc.position.z > 0.0, "SlashArcMesh debe proyectarse adelante (+Z) en %s" % st)
		var arc_mat := arc.material_override as StandardMaterial3D
		assert_not_null(arc_mat)
		assert_true(arc_mat.albedo_color.a > 0.1, "SlashArcMesh debe tener alpha blanco visible en %s" % st)
		assert_almost_eq(arc_mat.albedo_color.r, 1.0, 0.01, "Trail debe ser blanco (R=1)")
		assert_almost_eq(arc_mat.albedo_color.g, 1.0, 0.01, "Trail debe ser blanco (G=1)")
		assert_almost_eq(arc_mat.albedo_color.b, 1.0, 0.01, "Trail debe ser blanco (B=1)")

		var ribbon := adapter.get_sword_ribbon_trail_mesh()
		if ribbon != null:
			assert_false(ribbon.visible, "SwordRibbonTrailMesh debe ocultarse con use_directional_arc_trail")

		var ground_imp := adapter.get_ground_impact_mesh()
		if ground_imp != null:
			assert_false(ground_imp.visible, "GroundImpactShockwaveMesh debe permanecer oculto en %s" % st)
		var wind_ring := adapter.get_wind_gust_ring_mesh()
		if wind_ring != null:
			assert_false(wind_ring.visible, "WindGustRingMesh debe permanecer oculto en %s" % st)
		if adapter.get_grass_blades_particles() != null:
			assert_false(adapter.get_grass_blades_particles().emitting, "Sin partículas de hierba en %s" % st)
		if adapter.get_grass_turf_particles() != null:
			assert_false(adapter.get_grass_turf_particles().emitting, "Sin partículas de tierra en %s" % st)

	## Verificar inversión direccional adelante entre ATTACK_1 y ATTACK_2 (con Z > 0 y rot.z = PI en ATTACK_2)
	adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_1, 0.45, false)
	var rot1 := adapter.get_slash_arc_mesh().rotation
	adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_2, 0.45, false)
	var rot2 := adapter.get_slash_arc_mesh().rotation
	assert_almost_eq(rot1.y, 0.0, 0.01, "ATTACK_1 apunta adelante (+Z)")
	assert_almost_eq(rot2.y, 0.0, 0.01, "ATTACK_2 apunta adelante (+Z) sin girar atrás")
	assert_almost_eq(absf(rot2.z - PI), 0.0, 0.05, "ATTACK_2 invierte dirección de barrido con rot.z = PI")

	adapter.cleanup_visual_materials()
	body.free()


func test_player_character_scene_equips_fae_daggers_for_durazno_and_sword_on_other_presets() -> void:
	## Regresión Spec 203: player_character.tscn no debe forzar executioner_sword_profile sobre Durazno
	var packed := load("res://src/scenes/player/player_character.tscn") as PackedScene
	assert_not_null(packed, "Debe cargar player_character.tscn")
	var player := packed.instantiate() as GodotPlayerController
	assert_not_null(player, "Debe instanciar GodotPlayerController")
	assert_null(player.weapon_visual_profile, "player_character.tscn no debe sobreescribir weapon_visual_profile con Executioner")

	player.setup()
	var visual_adapter: GodotCharacterVisualAdapter = player._visual_adapter
	assert_not_null(visual_adapter)
	assert_eq(visual_adapter.get_weapon_visual_profile().weapon_id, "fae_daggers", "PlayerCharacter con Durazno debe equipar Dagas Fae")
	assert_not_null(visual_adapter.get_offhand_model_instance(), "PlayerCharacter con Durazno debe tener daga offhand")

	player.switch_model("res://assets/models/characters/kenney_character.glb")
	assert_eq(visual_adapter.get_weapon_visual_profile().weapon_id, "executioner_sword", "Otros presets siguen equipando Executioner Sword")
	assert_null(visual_adapter.get_offhand_model_instance(), "Otros presets no tienen offhand")

	visual_adapter.cleanup_visual_materials()
	player.free()


