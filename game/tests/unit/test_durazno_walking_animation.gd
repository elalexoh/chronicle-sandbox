class_name TestDuraznoWalkingAnimation
extends GutTestLite
## Pruebas unitarias para la integración y resolución de la animación de caminar de Durazno (Spec 58 y 61).
## Valida contratos de STATE_WALK, aislamiento estricto de marcha, carga de Durazno_Breathing_Idle,
## y prevención de fugas de animación durante combate, carga de ataque y magia.

var _visual_pivot: Node3D
var _parent_body: Node3D
var _config: CharacterVisualConfig
var _adapter: GodotCharacterVisualAdapter


func before_each() -> void:
	_visual_pivot = Node3D.new()
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()
	_adapter = GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)


func after_each() -> void:
	_adapter = null
	_config = null
	if _visual_pivot != null:
		_visual_pivot.free()
		_visual_pivot = null
	if _parent_body != null:
		_parent_body.free()
		_parent_body = null


func test_config_durazno_constants_and_paths() -> void:
	assert_eq(CharacterVisualConfig.STATE_WALK, "WALK", "STATE_WALK debe tener el valor 'WALK'")
	assert_true(
		_config.durazno_model_resource_path.contains("durazno"),
		"durazno_model_resource_path debe contener la ruta del modelo de Durazno"
	)
	assert_true(
		_config.durazno_walk_animation_path.contains("Durazno_Walking.fbx"),
		"durazno_walk_animation_path debe apuntar a Durazno_Walking.fbx"
	)
	assert_true(
		_config.get_durazno_idle_path().contains("Durazno_Breathing_Idle.fbx"),
		"get_durazno_idle_path() debe resolver a Durazno_Breathing_Idle.fbx"
	)


func test_resolve_clip_name_for_state_walk() -> void:
	var dummy_model := Node3D.new()
	var ap := AnimationPlayer.new()
	dummy_model.add_child(ap)

	var lib := AnimationLibrary.new()
	var anim_walk := Animation.new()
	anim_walk.length = 1.0
	anim_walk.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("Durazno_Walking", anim_walk)

	var anim_idle := Animation.new()
	anim_idle.length = 1.2
	lib.add_animation("Durazno_Idle", anim_idle)

	ap.add_animation_library("", lib)

	_visual_pivot.add_child(dummy_model)
	_adapter.setup_custom_model(dummy_model, ap)

	var resolved_walk := _adapter._resolve_clip_name(CharacterVisualConfig.STATE_WALK)
	assert_eq(
		resolved_walk,
		"Durazno_Walking",
		"Debe resolver 'Durazno_Walking' para STATE_WALK si está presente en la biblioteca"
	)

	var resolved_run := _adapter._resolve_clip_name(CharacterVisualConfig.STATE_RUN)
	assert_eq(
		resolved_run,
		"Durazno_Walking",
		"Debe resolver 'Durazno_Walking' para STATE_RUN como marcha si está presente"
	)

	var resolved_idle := _adapter._resolve_clip_name(CharacterVisualConfig.STATE_IDLE)
	assert_eq(
		resolved_idle,
		"Durazno_Idle",
		"Debe resolver 'Durazno_Idle' para STATE_IDLE cuando existe clip de reposo"
	)

	dummy_model.free()


func test_combat_and_magic_states_never_resolve_walk_animation() -> void:
	var dummy_model := Node3D.new()
	var ap := AnimationPlayer.new()
	dummy_model.add_child(ap)

	var lib := AnimationLibrary.new()
	var anim_walk := Animation.new()
	anim_walk.length = 1.0
	lib.add_animation("Durazno_Walking", anim_walk)
	lib.add_animation("Walk", anim_walk)

	var anim_idle := Animation.new()
	anim_idle.length = 1.2
	lib.add_animation("Durazno_Idle", anim_idle)
	lib.add_animation("Idle", anim_idle)

	ap.add_animation_library("", lib)

	_visual_pivot.add_child(dummy_model)
	_adapter.setup_custom_model(dummy_model, ap)

	var test_states: Array[String] = [
		CharacterVisualConfig.STATE_CHARGING,
		CharacterVisualConfig.STATE_CHARGE_READY,
		CharacterVisualConfig.STATE_CHARGE_ATTACK,
		CharacterVisualConfig.STATE_CASTING_STANCE,
		CharacterVisualConfig.STATE_ATTACK_1,
		CharacterVisualConfig.STATE_ATTACK_2,
		CharacterVisualConfig.STATE_ATTACK_3,
		CharacterVisualConfig.STATE_JUMP_FALL,
		CharacterVisualConfig.STATE_IDLE
	]

	for state in test_states:
		var resolved: String = _adapter._resolve_clip_name(state)
		assert_ne(resolved, "Durazno_Walking", "El estado '%s' NUNCA debe resolver 'Durazno_Walking'" % state)
		assert_ne(resolved, "Walk", "El estado '%s' NUNCA debe resolver 'Walk'" % state)
		assert_true(
			resolved == "Durazno_Idle" or resolved == "Idle" or resolved == "",
			"El estado '%s' debe resolver a Idle ('Durazno_Idle', 'Idle' o vacío) y no a clips de marcha" % state
		)

	dummy_model.free()


func test_combat_states_without_idle_clip_never_fallback_to_walk() -> void:
	var dummy_model := Node3D.new()
	var ap := AnimationPlayer.new()
	dummy_model.add_child(ap)

	var lib := AnimationLibrary.new()
	var anim_walk := Animation.new()
	anim_walk.length = 1.0
	lib.add_animation("Durazno_Walking", anim_walk)
	lib.add_animation("Walk", anim_walk)
	ap.add_animation_library("", lib)

	_visual_pivot.add_child(dummy_model)
	_adapter.setup_custom_model(dummy_model, ap)

	var non_walk_states: Array[String] = [
		CharacterVisualConfig.STATE_CHARGING,
		CharacterVisualConfig.STATE_CHARGE_READY,
		CharacterVisualConfig.STATE_CASTING_STANCE,
		CharacterVisualConfig.STATE_ATTACK_1,
		CharacterVisualConfig.STATE_IDLE
	]

	for state in non_walk_states:
		var resolved: String = _adapter._resolve_clip_name(state)
		assert_eq(
			resolved,
			"",
			"Estado '%s' debe retornar cadena vacía si solo existen animaciones de marcha, sin fugas" % state
		)

	dummy_model.free()


func test_durazno_bobbing_is_zero_outside_walk_and_run() -> void:
	var dummy_model := Node3D.new()
	var ap := AnimationPlayer.new()
	dummy_model.add_child(ap)

	var lib := AnimationLibrary.new()
	var anim_walk := Animation.new()
	anim_walk.length = 1.0
	lib.add_animation("Durazno_Walking", anim_walk)
	ap.add_animation_library("", lib)

	_visual_pivot.add_child(dummy_model)
	_adapter.setup_custom_model(dummy_model, ap)
	_config.model_resource_path = "res://assets/models/characters/durazno/Durazno_Walking.fbx"

	# Simular estados fuera de caminar
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.5)
	assert_almost_eq(dummy_model.position.y, 0.0, 0.001, "Posición Y debe ser 0.0 en STATE_IDLE")

	_adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGING, 0.5)
	assert_almost_eq(dummy_model.position.y, 0.0, 0.001, "Posición Y debe ser 0.0 en STATE_CHARGING")

	_adapter.apply_animation_state(CharacterVisualConfig.STATE_CASTING_STANCE, 0.5)
	assert_almost_eq(dummy_model.position.y, 0.0, 0.001, "Posición Y debe ser 0.0 en STATE_CASTING_STANCE")

	dummy_model.free()


func test_load_mixamo_animation_into_player_creates_linear_loop() -> void:
	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	ap.add_animation_library("", lib)

	var src_anim := Animation.new()
	src_anim.length = 1.25
	src_anim.loop_mode = Animation.LOOP_NONE

	_adapter._inject_cloned_animation(ap, "Durazno_Walking", src_anim, Animation.LOOP_LINEAR)

	assert_true(ap.has_animation("Durazno_Walking"), "El AnimationPlayer debe registrar 'Durazno_Walking'")
	var injected := ap.get_animation("Durazno_Walking")
	assert_not_null(injected, "La animación inyectada no debe ser nula")
	assert_eq(
		injected.loop_mode,
		Animation.LOOP_LINEAR,
		"La animación de caminar de Durazno debe configurarse con LOOP_LINEAR"
	)
	assert_almost_eq(injected.length, 1.25, 0.0001, "La duración de la animación debe preservarse")

	ap.free()


func test_walk_animation_speed_scaling() -> void:
	var dummy_model := Node3D.new()
	var ap := AnimationPlayer.new()
	dummy_model.add_child(ap)

	var lib := AnimationLibrary.new()
	var anim_walk := Animation.new()
	anim_walk.length = 2.0
	lib.add_animation("Durazno_Walking", anim_walk)
	ap.add_animation_library("", lib)

	_visual_pivot.add_child(dummy_model)
	_adapter.setup_custom_model(dummy_model, ap)
	_adapter.set_walk_animation_speed(0.80)
	assert_almost_eq(_adapter.get_walk_animation_speed(), 0.80, 0.001, "Debe almacenar 0.80 como escala")

	_adapter.apply_animation_state(CharacterVisualConfig.STATE_WALK, 1.0)
	assert_almost_eq(
		ap.current_animation_position,
		0.80,
		0.01,
		"La posición seek debe ser modulada por la velocidad (1.0s * 0.80 = 0.80s)"
	)

	dummy_model.free()
