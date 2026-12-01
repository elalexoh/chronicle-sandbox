extends GutTestLite
## Suite de pruebas unitarias para la Spec 130:
## Ciclo de Combate de 4 Fases Estilo Smash Bros (Standby, Lead-in, Attack, Follow-through + FAF).

var _config: MeleeCombatConfig
var _fake_input: FakePlayerInput
var _combat_core: MeleeCombatCore
var _tick_60hz: float = 1.0 / 60.0


func before_each() -> void:
	_config = MeleeCombatConfig.new()
	_fake_input = FakePlayerInput.new()
	_combat_core = MeleeCombatCore.new(_config, _fake_input)


func test_four_phase_progression_standby_lead_in_attack_follow_through() -> void:
	## RN-01: Verifica Standby -> Lead-in (frame 1 instantáneo) -> Attack -> Follow-through -> Standby.
	assert_eq(_combat_core.get_attack_phase(), MeleeCombatCore.PHASE_STANDBY, "En reposo debe ser STANDBY")

	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	assert_eq(_combat_core.get_state_frame(), 1, "Debe entrar en frame 1 inmediatamente")
	assert_eq(_combat_core.get_attack_phase(), MeleeCombatCore.PHASE_LEAD_IN, "Frame 1 debe ser LEAD_IN")
	assert_false(_combat_core.is_hitbox_active(), "En LEAD_IN el hitbox aún no debe estar activo")

	while _combat_core.get_state_frame() < _config.attack_1_active_start:
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_attack_phase(), MeleeCombatCore.PHASE_ATTACK, "En active_start debe ser ATTACK")
	assert_true(_combat_core.is_hitbox_active(), "En ATTACK el hitbox debe estar activo")

	while _combat_core.get_state_frame() <= _config.attack_1_active_end:
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_attack_phase(), MeleeCombatCore.PHASE_FOLLOW_THROUGH, "Tras active_end debe ser FOLLOW_THROUGH")
	assert_false(_combat_core.is_hitbox_active(), "En FOLLOW_THROUGH el hitbox debe estar apagado")


func test_follow_through_faf_cancels_with_movement_and_jump() -> void:
	## RN-02: En ATTACK_1 y ATTACK_2, al llegar a faf_frame el jugador puede cancelar con D-Pad o [B].
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	## Antes de faf_frame, mover el stick NO cancela el golpe
	while _combat_core.get_state_frame() < _config.attack_1_faf_frame - 1:
		_fake_input.dpad_vector = Vector2(1.0, 0.0)
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_1, "Antes de FAF el movimiento no cancela")

	## Al alcanzar faf_frame con D-Pad activo, cancela a IDLE de inmediato
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "En FAF de ATTACK_1 el movimiento cancela a IDLE")
	assert_eq(_combat_core.get_attack_phase(), MeleeCombatCore.PHASE_STANDBY, "Tras cancelar vuelve a STANDBY")
	_fake_input.dpad_vector = Vector2.ZERO
