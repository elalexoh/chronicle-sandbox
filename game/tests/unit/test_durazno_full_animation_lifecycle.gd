extends GutTestLite
## Suite de pruebas exhaustiva para el ciclo de vida y animación de Durazno (Spec 62).
## Evalúa rigurosamente:
## 1. Presencia de clips canónicos (Durazno_Idle, Durazno_Walking, Durazno_Jump).
## 2. Resolución estricta de clips por estado (IDLE, WALK, RUN, JUMP_FALL, COMBAT, MAGIC).
## 3. Comportamiento en tiempo de física real (Salto, Caminata moderada, Carrera plena).
## 4. Aislamiento absoluto contra fugas de animación en ataques y canalización mágica.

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


func test_durazno_animation_clips_injected_cleanly() -> void:
	assert_not_null(_anim_player, "Durazno debe poseer un AnimationPlayer funcional")
	var anims := _anim_player.get_animation_list()
	
	assert_true(anims.has("Durazno_Idle"), "Debe existir Durazno_Idle inyectado desde Durazno_Breathing_Idle.fbx")
	assert_true(anims.has("Durazno_Walking"), "Debe existir Durazno_Walking inyectado desde Durazno_Walking.fbx")
	assert_true(anims.has("Durazno_Jump"), "Debe existir Durazno_Jump inyectado desde Jumping.fbx")
	assert_false(anims.has("mixamo_com"), "El nombre genérico mixamo_com debe ser erradicado")
	assert_false(anims.has("mixamo.com"), "El nombre genérico mixamo.com debe ser erradicado")


func test_clip_resolution_by_character_state() -> void:
	assert_not_null(_adapter, "El adaptador visual debe existir")
	
	# Reposo
	var idle_clip := _adapter._resolve_clip_name(CharacterVisualConfig.STATE_IDLE)
	assert_eq(idle_clip, "Durazno_Idle", "STATE_IDLE debe resolver a Durazno_Idle")
	
	# Caminata y Carrera
	var walk_clip := _adapter._resolve_clip_name(CharacterVisualConfig.STATE_WALK)
	assert_eq(walk_clip, "Durazno_Walking", "STATE_WALK debe resolver a Durazno_Walking")
	
	var run_clip := _adapter._resolve_clip_name(CharacterVisualConfig.STATE_RUN)
	assert_eq(run_clip, "Durazno_Walking", "STATE_RUN debe resolver a Durazno_Walking hasta implementar sprint")
	
	# Salto en el aire
	var jump_clip := _adapter._resolve_clip_name(CharacterVisualConfig.STATE_JUMP_FALL)
	assert_eq(jump_clip, "Durazno_Jump", "STATE_JUMP_FALL debe resolver a Durazno_Jump y NUNCA a Durazno_Idle ni Walking")


func test_walk_vs_run_state_separation_in_visual_core() -> void:
	assert_not_null(_core, "El visual core debe existir")
	var cfg := _player.get_visual_config()
	
	# 1. Reposo total (velocidad = 0.0)
	var state_idle := _core._resolve_target_state(true, 0.0, false, "")
	assert_eq(state_idle, CharacterVisualConfig.STATE_IDLE, "Velocidad 0.0 debe ser IDLE")
	
	# 2. Caminata moderada (velocidad entre 0.1 y 3.5 m/s)
	var state_walk := _core._resolve_target_state(true, 2.0, false, "")
	assert_eq(state_walk, CharacterVisualConfig.STATE_WALK, "Velocidad 2.0 m/s debe ser WALK")
	
	# 3. Carrera plena (velocidad > 3.5 m/s)
	var state_run := _core._resolve_target_state(true, 5.5, false, "")
	assert_eq(state_run, CharacterVisualConfig.STATE_RUN, "Velocidad 5.5 m/s debe ser RUN")
	
	# 4. Salto (en el aire, on_floor = false)
	var state_jump := _core._resolve_target_state(false, 4.0, false, "")
	assert_eq(state_jump, CharacterVisualConfig.STATE_JUMP_FALL, "Estar en el aire siempre debe ser JUMP_FALL sin importar la velocidad")


func test_animation_speed_scale_by_movement_intensity() -> void:
	assert_not_null(_adapter, "El adaptador visual debe existir")
	assert_not_null(_anim_player, "El AnimationPlayer debe existir")
	
	# Aplicar WALK
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_WALK, 0.0)
	assert_eq(_anim_player.current_animation, "Durazno_Walking", "Animación en WALK debe ser Durazno_Walking")
	assert_almost_eq(_anim_player.speed_scale, _adapter.get_walk_animation_speed(), 0.01, "Velocidad de reproducción en WALK debe ser walk_animation_speed")
	assert_true(_anim_player.is_playing(), "AnimationPlayer debe estar reproduciéndose en WALK")
	
	# Aplicar RUN
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_RUN, 0.0)
	assert_eq(_anim_player.current_animation, "Durazno_Walking", "Animación en RUN debe ser Durazno_Walking hasta implementar sprint")
	assert_almost_eq(_anim_player.speed_scale, 1.25, 0.01, "Para Durazno en RUN debe acelerar a 1.25x")
	assert_true(_anim_player.is_playing(), "AnimationPlayer debe estar reproduciéndose en RUN")
	
	# Aplicar JUMP_FALL
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_FALL, 0.0)
	assert_eq(_anim_player.current_animation, "Durazno_Jump", "Animación en JUMP_FALL debe ser Durazno_Jump")
	assert_almost_eq(_anim_player.speed_scale, 1.0, 0.01, "Velocidad de reproducción en JUMP_FALL debe ser 1.0x")
	assert_true(_anim_player.is_playing(), "AnimationPlayer debe estar reproduciéndose en JUMP_FALL")
	
	var jump_anim := _anim_player.get_animation("Durazno_Jump")
	assert_not_null(jump_anim, "Durazno_Jump debe existir")
	assert_almost_eq(jump_anim.length, 0.60, 0.05, "Durazno_Jump debe cubrir 0.60s de vuelo (0.50s a 1.10s) sin agachado previo")


func test_combat_and_magic_strictly_isolated_from_walk_and_run() -> void:
	assert_not_null(_adapter, "El adaptador visual debe existir")
	
	var combat_states: Array[String] = [
		CharacterVisualConfig.STATE_ATTACK_1,
		CharacterVisualConfig.STATE_ATTACK_2,
		CharacterVisualConfig.STATE_ATTACK_3,
		CharacterVisualConfig.STATE_CHARGE_ATTACK,
		CharacterVisualConfig.STATE_JUMP_ATTACK,
	]
	
	for st in combat_states:
		_adapter.apply_animation_state(st, 0.1)
		# En estados de ataque sin animación esquelética de corte, AnimationPlayer no debe reproducir caminata
		assert_ne(_anim_player.current_animation, "Durazno_Walking", "El estado de combate %s NUNCA debe reproducir Durazno_Walking" % st)
		assert_ne(_anim_player.current_animation, "Walk", "El estado de combate %s NUNCA debe reproducir Walk" % st)
		
	# Canalización de Magia (Target Ring)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_CASTING_STANCE, 0.0)
	assert_eq(_anim_player.current_animation, "Durazno_Casting_Stance", "STATE_CASTING_STANCE debe reproducir Durazno_Casting_Stance")
	
	# Carga de Giro Melee
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGING, 0.0)
	assert_eq(_anim_player.current_animation, "Durazno_Charge_Stance", "STATE_CHARGING debe reproducir Durazno_Charge_Stance")


func test_live_step_physics_jump_and_landing_simulation() -> void:
	assert_not_null(_player, "El jugador debe existir")
	var input := _player.get_input_adapter()
	
	# 1. Estado inicial en el suelo
	_player.set_force_floor_for_testing(true)
	_player.step_physics(1.0 / 60.0)
	assert_eq(_core.get_current_state(), CharacterVisualConfig.STATE_IDLE, "Estado inicial debe ser IDLE")
	assert_eq(_anim_player.current_animation, "Durazno_Idle", "Animación inicial debe ser Durazno_Idle")
	
	# 2. Impulsar Salto con Botón B (Espacio) mientras está en el suelo
	input.set_simulated_key(KEY_SPACE, true)
	_player.step_physics(1.0 / 60.0)
	input.set_simulated_key(KEY_SPACE, false)
	assert_true(_player.velocity.y > 0.0, "La velocidad vertical Y debe ser positiva tras saltar")
	assert_eq(_core.get_current_state(), CharacterVisualConfig.STATE_JUMP_FALL, "El estado DEBE ser JUMP_FALL inmediatamente en el frame de despegue")
	assert_eq(_anim_player.current_animation, "Durazno_Jump", "Durazno_Jump debe comenzar de inmediato en el frame 0 de despegue")
	
	# Simular ascenso en el aire (ya no está en el suelo)
	_player.set_force_floor_for_testing(false)
	_player.step_physics(1.0 / 60.0)
	assert_eq(_core.get_current_state(), CharacterVisualConfig.STATE_JUMP_FALL, "El estado tras saltar debe ser JUMP_FALL")
	assert_eq(_anim_player.current_animation, "Durazno_Jump", "Durante el salto DEBE reproducirse Durazno_Jump")
	assert_true(_anim_player.is_playing(), "AnimationPlayer debe estar activo reproduciendo el salto")
	
	# 3. Simular caída y aterrizaje en el suelo (pasa primero por STATE_LANDING y luego a IDLE)
	_player.set_force_floor_for_testing(true)
	_player.step_physics(1.0 / 60.0)
	assert_eq(_core.get_current_state(), CharacterVisualConfig.STATE_LANDING, "Al tocar el suelo tras salto normal debe entrar en STATE_LANDING")
	for _i in range(18):
		_player.step_physics(1.0 / 60.0)
	assert_eq(_core.get_current_state(), CharacterVisualConfig.STATE_IDLE, "Tras completar la fase de aterrizaje debe retornar a IDLE")
	assert_eq(_anim_player.current_animation, "Durazno_Idle", "Al completar el aterrizaje debe reproducir Durazno_Idle")
	_player.set_force_floor_for_testing(false)
