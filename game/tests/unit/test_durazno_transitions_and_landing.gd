extends GutTestLite
## Suite de pruebas unitarias para transiciones suaves de animación, amortiguación de aterrizaje
## y continuidad de ataque aéreo (Spec 63).

const SHOWROOM_SCENE_PATH: String = "res://src/scenes/showroom/animation_showroom_level.tscn"

var _showroom: AnimationShowroomLevel
var _player: GodotPlayerController
var _adapter: GodotCharacterVisualAdapter
var _core: CharacterVisualCore
var _anim_player: AnimationPlayer


func before_each() -> void:
	var packed: PackedScene = load(SHOWROOM_SCENE_PATH) as PackedScene
	if packed != null:
		_showroom = packed.instantiate() as AnimationShowroomLevel
	else:
		_showroom = AnimationShowroomLevel.new()
	_showroom._ready()
	_player = _showroom.get_node_or_null("ShowroomPlayer") as GodotPlayerController
	if _player != null:
		_adapter = _player.get_visual_adapter()
		_core = _player.get_visual_core()
		if _adapter != null:
			_anim_player = _adapter.get_animation_player()


func after_each() -> void:
	if _showroom != null:
		_showroom.free()
		_showroom = null


func test_animation_blend_time_configuration_and_exports() -> void:
	assert_not_null(_player, "El jugador debe existir")
	assert_not_null(_adapter, "El adaptador visual debe existir")

	# Valores por defecto calibrados a 60 Hz NDS
	assert_almost_eq(_adapter.get_animation_blend_time(), 0.10, 0.001, "Blend time por defecto debe ser 0.10s")
	assert_almost_eq(_adapter.get_landing_squash_depth(), 0.04, 0.001, "Profundidad de squash por defecto debe ser 0.04m")
	assert_almost_eq(_adapter.get_landing_recovery_speed(), 24.0, 0.001, "Velocidad de recuperación debe ser 24.0")

	# Modificación reactiva desde el Inspector
	_player.animation_blend_time = 0.15
	_player.landing_squash_depth = 0.06
	_player.landing_recovery_speed = 30.0

	assert_almost_eq(_adapter.get_animation_blend_time(), 0.15, 0.001, "Debe propagar blend time modificado")
	assert_almost_eq(_adapter.get_landing_squash_depth(), 0.06, 0.001, "Debe propagar profundidad de squash modificada")
	assert_almost_eq(_adapter.get_landing_recovery_speed(), 30.0, 0.001, "Debe propagar velocidad de recuperación modificada")


func test_landing_squash_trigger_and_exponential_recovery() -> void:
	assert_not_null(_adapter, "El adaptador visual debe existir")
	var model_inst := _adapter.get_model_instance()
	assert_not_null(model_inst, "La instancia del modelo 3D debe existir")

	# Impacto de caída a velocidad terminal (-4.8 m/s)
	_adapter.trigger_landing_squash(-4.8)
	var squash_offset := _adapter.get_landing_squash_offset()
	assert_almost_eq(squash_offset, -_adapter.get_landing_squash_depth(), 0.002, "El offset de squash inicial debe coincidir con landing_squash_depth")

	# Aplicar estado IDLE para evaluar posición Y del modelo
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.0)
	assert_almost_eq(model_inst.position.y, squash_offset, 0.002, "La posición Y del modelo debe reflejar la compresión vertical de impacto")

	# Simular amortiguación frame a frame (disipación en ~5-6 frames a 60 Hz)
	var delta := 1.0 / 60.0
	for i in range(10):
		_adapter.update_motion_frame(delta)

	var recovered_offset := _adapter.get_landing_squash_offset()
	assert_true(absf(recovered_offset) < 0.01, "Tras 10 frames (~0.16s), el squash debe haber disipado casi por completo (actual: %f)" % recovered_offset)

	for i in range(15):
		_adapter.update_motion_frame(delta)
	assert_almost_eq(_adapter.get_landing_squash_offset(), 0.0, 0.0001, "El squash debe recuperarse totalmente a 0.0m")


func test_jump_attack_preserves_animation_continuity_without_abrupt_stop() -> void:
	assert_not_null(_adapter, "El adaptador visual debe existir")
	assert_not_null(_anim_player, "El AnimationPlayer debe existir")

	# 1. Poner al personaje en el aire con salto activo
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_FALL, 0.1)
	assert_eq(_anim_player.current_animation, "Durazno_Jump", "Debe estar reproduciendo Durazno_Jump")
	assert_true(_anim_player.is_playing(), "AnimationPlayer debe estar activo")

	# 2. Iniciar Ataque Aéreo (STATE_JUMP_ATTACK)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_ATTACK, 0.05)
	# No debe haberse detenido bruscamente (no debe estar en pose neutra)
	assert_true(_anim_player.is_playing(), "En STATE_JUMP_ATTACK el AnimationPlayer NO debe detenerse abruptamente")
	assert_eq(_anim_player.current_animation, "Durazno_Jump", "Debe mantener la continuidad de Durazno_Jump")

	# 3. Finalizar el ataque aéreo y volver a caída libre
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_FALL, 0.3)
	assert_true(_anim_player.is_playing(), "Al volver a JUMP_FALL debe continuar reproduciendo con suavidad")
	assert_eq(_anim_player.current_animation, "Durazno_Jump", "Debe mantenerse en Durazno_Jump")


func test_live_physics_landing_squash_integration() -> void:
	assert_not_null(_player, "El jugador debe existir")
	assert_not_null(_adapter, "El adaptador debe existir")
	var input := _player.get_input_adapter()

	# 1. En suelo
	_player.set_force_floor_for_testing(true)
	_player.step_physics(1.0 / 60.0)
	assert_almost_eq(_adapter.get_landing_squash_offset(), 0.0, 0.0001, "En suelo en reposo el squash offset debe ser 0")

	# 2. Salto al aire
	input.set_simulated_key(KEY_SPACE, true)
	_player.step_physics(1.0 / 60.0)
	input.set_simulated_key(KEY_SPACE, false)

	# 3. Simular caída libre en el aire con velocidad negativa
	_player.set_force_floor_for_testing(false)
	_player.velocity.y = -4.5
	_player.step_physics(1.0 / 60.0)

	# 4. Tocar el suelo (Aterrizaje)
	_player.set_force_floor_for_testing(true)
	_player.velocity.y = 0.0
	_player.step_physics(1.0 / 60.0)

	# Debe haberse activado el landing squash por el impacto de caída
	assert_true(_adapter.get_landing_squash_offset() < -0.01, "Al aterrizar desde caída debe activarse el squash vertical (actual: %f)" % _adapter.get_landing_squash_offset())
	_player.set_force_floor_for_testing(false)


func test_state_landing_transitions_jump_fall_to_idle_with_fake_port() -> void:
	## Spec 92 (RN-01, RN-04): Al pasar de JUMP_FALL a suelo en reposo, entra en STATE_LANDING
	## durante landing_duration_sec y luego pasa automáticamente a STATE_IDLE.
	var cfg := CharacterVisualConfig.new()
	cfg.landing_duration_sec = 0.18
	var fake_port := FakeCharacterVisual.new()
	var core := CharacterVisualCore.new(cfg, fake_port)

	# 1. En el aire (JUMP_FALL)
	core.update_visuals(false, 0.0, false, 1.0, 0.0, 1.0 / 60.0)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_JUMP_FALL)
	assert_false(core.is_landing())

	# 2. Toca el suelo sin movimiento
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 1.0 / 60.0)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_LANDING, "Al aterrizar en reposo debe entrar en STATE_LANDING")
	assert_true(core.is_landing())

	# 3. Avanza menos que landing_duration_sec (0.10s < 0.18s)
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.10)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_LANDING, "Debe mantenerse en STATE_LANDING antes de cumplir 0.18s")

	# 4. Completa landing_duration_sec (0.10s + 0.09s >= 0.18s)
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.09)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_IDLE, "Al completar landing_duration_sec debe pasar a STATE_IDLE")
	assert_false(core.is_landing())


func test_state_landing_cancels_immediately_on_move_jump_magic_or_attack() -> void:
	## Spec 92 (RN-03): Cualquier input de movimiento, salto, magia o combate cancela STATE_LANDING en el mismo frame.
	var cfg := CharacterVisualConfig.new()
	cfg.landing_duration_sec = 0.18
	var fake_port := FakeCharacterVisual.new()

	# A) Cancelación por movimiento (WALK)
	var core_move := CharacterVisualCore.new(cfg, fake_port)
	core_move.update_visuals(false, 0.0, false, 1.0, 0.0, 0.016)
	core_move.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016)
	assert_eq(core_move.get_current_state(), CharacterVisualConfig.STATE_LANDING)
	core_move.update_visuals(true, 2.0, false, 0.0, 0.0, 0.016)
	assert_eq(core_move.get_current_state(), CharacterVisualConfig.STATE_WALK, "Moverse cancela STATE_LANDING de inmediato hacia WALK")
	assert_false(core_move.is_landing())

	# B) Cancelación por salto
	var core_jump := CharacterVisualCore.new(cfg, fake_port)
	core_jump.update_visuals(false, 0.0, false, 1.0, 0.0, 0.016)
	core_jump.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016)
	core_jump.update_visuals(false, 0.0, false, 0.1, 0.0, 0.016)
	assert_eq(core_jump.get_current_state(), CharacterVisualConfig.STATE_JUMP_FALL, "Saltar cancela STATE_LANDING de inmediato")

	# C) Cancelación por ataque
	var core_atk := CharacterVisualCore.new(cfg, fake_port)
	core_atk.update_visuals(false, 0.0, false, 1.0, 0.0, 0.016)
	core_atk.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016)
	core_atk.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016, CharacterVisualConfig.STATE_ATTACK_1)
	assert_eq(core_atk.get_current_state(), CharacterVisualConfig.STATE_ATTACK_1, "Atacar cancela STATE_LANDING de inmediato")

	# D) Cancelación por postura mágica
	var core_mag := CharacterVisualCore.new(cfg, fake_port)
	core_mag.update_visuals(false, 0.0, false, 1.0, 0.0, 0.016)
	core_mag.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016)
	core_mag.update_visuals(true, 0.0, true, 0.0, 0.0, 0.016)
	assert_eq(core_mag.get_current_state(), CharacterVisualConfig.STATE_CASTING_STANCE, "Postura mágica cancela STATE_LANDING de inmediato")


func test_jump_attack_does_not_trigger_state_landing() -> void:
	## Spec 92 (RN-02): Aterrizar desde STATE_JUMP_ATTACK conserva su flujo actual y NO entra en STATE_LANDING.
	var cfg := CharacterVisualConfig.new()
	cfg.landing_duration_sec = 0.18
	var fake_port := FakeCharacterVisual.new()
	var core := CharacterVisualCore.new(cfg, fake_port)

	core.update_visuals(false, 0.0, false, 1.0, 0.0, 0.016, CharacterVisualConfig.STATE_JUMP_ATTACK)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_JUMP_ATTACK)

	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016, CharacterVisualConfig.STATE_IDLE)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_IDLE, "Tras JUMP_ATTACK debe ir directo a IDLE sin STATE_LANDING")
	assert_false(core.is_landing())


func test_durazno_land_clip_and_player_exports_registered() -> void:
	## Spec 92 (RN-05): Durazno_Land / Land existen en AnimationPlayer (y en ShowroomPlayer/AnimationPlayer),
	## STATE_LANDING resuelve al clip de aterrizaje y los exports de PlayerController se propagan.
	assert_not_null(_anim_player, "AnimationPlayer presente")
	assert_true(_anim_player.has_animation("Durazno_Land"), "Debe existir Durazno_Land extraído de Jumping.fbx")
	assert_true(_anim_player.has_animation("Land"), "Debe existir el alias Land")
	var land_anim := _anim_player.get_animation("Durazno_Land")
	assert_true(land_anim.length >= 0.45, "Durazno_Land debe cubrir desde el apoyo hasta quedar de pie (obtenido: %.2fs)" % land_anim.length)
	assert_eq(_adapter._resolve_clip_name(CharacterVisualConfig.STATE_LANDING), "Durazno_Land", "STATE_LANDING debe resolver a Durazno_Land")

	var top_ap := _adapter.get_editor_top_animation_player()
	assert_not_null(top_ap, "AnimationPlayer superior del Editor presente")
	assert_true(top_ap.has_animation("Durazno_Land"), "Durazno_Land debe ser reproducible desde el panel Animation del Editor")

	_player.landing_duration_sec = 0.22
	_player.landing_blend_time = 0.20
	assert_almost_eq(_player.get_visual_config().landing_duration_sec, 0.22, 0.001, "landing_duration_sec debe propagarse a VisualConfig")
	assert_almost_eq(_player.get_visual_config().landing_blend_time, 0.20, 0.001, "landing_blend_time debe propagarse a VisualConfig")
