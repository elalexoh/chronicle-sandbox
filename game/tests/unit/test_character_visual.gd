extends GutTestLite
## Suite de pruebas unitarias para CharacterVisualConfig, CharacterVisualCore y GodotCharacterVisualAdapter
## (RN-01 a RN-05 de 04-retro-nds-shader-and-character-model).

var _config: CharacterVisualConfig
var _fake_visual: FakeCharacterVisual
var _core: CharacterVisualCore


func before_each() -> void:
	_config = CharacterVisualConfig.new()
	_fake_visual = FakeCharacterVisual.new()
	_core = CharacterVisualCore.new(_config, _fake_visual)


func test_state_priority_casting_over_jump_over_run_over_idle() -> void:
	## 1. En suelo sin velocidad ni postura -> IDLE
	_core.update_visuals(true, 0.0, false, 0.0, 0.0, 1.0 / 60.0)
	assert_eq(_core.get_current_state(), CharacterVisualCore.STATE_IDLE, "En reposo en suelo debe resolver IDLE")

	## 2. En suelo con velocidad horizontal -> RUN
	_core.update_visuals(true, 4.5, false, 0.0, 0.0, 1.0 / 60.0)
	assert_eq(_core.get_current_state(), CharacterVisualCore.STATE_RUN, "Con velocidad en suelo debe resolver RUN")

	## 3. En el aire con velocidad -> JUMP_FALL tiene prioridad sobre RUN
	_core.update_visuals(false, 4.5, false, 1.2, 0.0, 1.0 / 60.0)
	assert_eq(_core.get_current_state(), CharacterVisualCore.STATE_JUMP_FALL, "En el aire debe priorizar JUMP_FALL")

	## 4. En suelo manteniendo botón Y -> CASTING_STANCE tiene máxima prioridad
	_core.update_visuals(true, 4.5, true, 0.0, 0.0, 1.0 / 60.0)
	assert_eq(
		_core.get_current_state(),
		CharacterVisualCore.STATE_CASTING_STANCE,
		"Mantener postura Y en el suelo debe priorizar CASTING_STANCE"
	)


func test_stepped_animation_quantizes_60hz_ticks_to_15fps() -> void:
	var tick_60hz: float = 1.0 / 60.0
	var step_15fps: float = 1.0 / 15.0

	## Primer tick inicializa en RUN con stepped_time = 0.0
	_core.update_visuals(true, 5.0, false, 0.0, 0.0, tick_60hz)
	assert_eq(_fake_visual.animation_call_count, 1, "Debe emitir la pose inicial al entrar en RUN")
	assert_almost_eq(_core.get_stepped_time(), 0.0, 0.0001, "El tiempo inicial debe ser 0.0")

	## 3 ticks adicionales a 60 Hz suman 0.05s (< 0.0666s de 15 FPS): no debe actualizar la pose
	_core.update_visuals(true, 5.0, false, 0.0, 0.0, tick_60hz)
	_core.update_visuals(true, 5.0, false, 0.0, 0.0, tick_60hz)
	_core.update_visuals(true, 5.0, false, 0.0, 0.0, tick_60hz)
	assert_eq(_fake_visual.animation_call_count, 1, "Antes de cumplir 4 frames de 60Hz no debe cambiar la pose de 15 FPS")
	assert_almost_eq(_core.get_stepped_time(), 0.0, 0.0001, "El tiempo cuantizado sigue en 0.0")

	## 4to tick acumulado (4 * 1/60 = 1/15s): debe avanzar exactamente un paso de 15 FPS
	_core.update_visuals(true, 5.0, false, 0.0, 0.0, tick_60hz)
	assert_eq(_fake_visual.animation_call_count, 2, "En el 4to frame de 60Hz debe disparar el siguiente frame de 15 FPS")
	assert_almost_eq(_core.get_stepped_time(), step_15fps, 0.0001, "Debe avanzar exactamente 1/15 segundos")


func test_state_transition_resets_stepped_time_accumulator() -> void:
	_core.update_visuals(true, 5.0, false, 0.0, 0.0, 0.0)
	_core.update_visuals(true, 5.0, false, 0.0, 0.0, 0.10)
	assert_true(_core.get_stepped_time() > 0.0, "El tiempo stepped debe haber avanzado en RUN")

	## Cambiar a JUMP_FALL reinicia el reloj stepped a 0.0
	_core.update_visuals(false, 5.0, false, 0.8, 0.0, 0.016)
	assert_eq(_core.get_current_state(), CharacterVisualCore.STATE_JUMP_FALL, "Debe cambiar a JUMP_FALL")
	assert_almost_eq(_core.get_stepped_time(), 0.0, 0.0001, "Cambiar de estado debe reiniciar stepped_time a 0.0")


func test_blob_shadow_scales_and_fades_with_jump_height() -> void:
	## En el suelo (player_y = 0.5 sobre plataforma ground_y = 0.5)
	_core.update_visuals(true, 0.0, false, 0.5, 0.5, 0.016)
	assert_almost_eq(
		_core.get_shadow_world_y(),
		0.5 + _config.shadow_ground_offset,
		0.0001,
		"La Blob Shadow debe posicionarse sobre la superficie de la plataforma más el offset"
	)
	assert_almost_eq(_core.get_shadow_scale(), _config.max_shadow_scale, 0.0001, "Escala máxima al estar en el suelo")
	assert_almost_eq(_core.get_shadow_alpha(), _config.max_shadow_alpha, 0.0001, "Opacidad máxima al estar en el suelo")

	## A mitad de la altura máxima (height = 1.5m de 3.0m)
	_core.update_visuals(false, 0.0, false, 2.0, 0.5, 0.016)
	var expected_mid_scale := lerpf(_config.max_shadow_scale, _config.min_shadow_scale, 0.5)
	var expected_mid_alpha := lerpf(_config.max_shadow_alpha, _config.min_shadow_alpha, 0.5)
	assert_almost_eq(_core.get_shadow_scale(), expected_mid_scale, 0.001, "Escala al 50% a mitad de altura máxima")
	assert_almost_eq(_core.get_shadow_alpha(), expected_mid_alpha, 0.001, "Opacidad al 50% a mitad de altura máxima")

	## Por encima de la altura máxima (clamp en min_shadow_scale y min_shadow_alpha)
	_core.update_visuals(false, 0.0, false, 10.0, 0.5, 0.016)
	assert_almost_eq(_core.get_shadow_scale(), _config.min_shadow_scale, 0.0001, "No debe reducir escala bajo el mínimo")
	assert_almost_eq(_core.get_shadow_alpha(), _config.min_shadow_alpha, 0.0001, "No debe reducir alpha bajo el mínimo")


func test_retro_shader_and_clavat_visual_adapter_build_safely() -> void:
	var controller := GodotPlayerController.new()
	var arena_cfg := ArenaLayoutConfig.new()
	controller.setup(arena_cfg, 1.8, 0.4)

	var adapter := controller.get_visual_adapter()
	assert_not_null(adapter, "GodotPlayerController debe inicializar GodotCharacterVisualAdapter")
	assert_false(
		adapter.is_using_fallback_rig(),
		"Debe cargar el archivo .glb real de Kenney (kenney_character.glb) y no el fallback de cajas"
	)
	assert_not_null(adapter.get_model_instance(), "Debe instanciar el modelo 3D real de Kenney")
	assert_not_null(adapter.get_animation_player(), "El modelo .glb de Kenney debe tener su AnimationPlayer nativo")
	assert_not_null(adapter.get_retro_shader(), "El shader retro_nds.gdshader debe cargar sin errores")
	assert_not_null(adapter.get_right_hand_socket(), "Debe existir el socket de mano derecha (RightHandSocket)")
	assert_not_null(adapter.get_left_hand_socket(), "Debe existir el socket de mano izquierda (LeftHandSocket)")
	assert_not_null(adapter.get_blob_shadow_mesh(), "Debe existir la malla BlobShadow")
	assert_eq(
		adapter.get_right_hand_socket().name,
		"RightHandSocket",
		"Debe usar el RightHandSocket en el modelo Kenney Character"
	)
	assert_eq(
		adapter.get_left_hand_socket().name,
		"LeftHandSocket",
		"Debe usar el LeftHandSocket en el modelo Kenney Character"
	)

	controller.free()
