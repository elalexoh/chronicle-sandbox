extends GutTestLite
## Suite de pruebas unitarias para AnimationShowroomLevel
## Valida arquitectura Editor-First (RN-01 a RN-04 de 59-editor-friendly-animation-showroom)
## y paridad funcional de controles runtime.

const SHOWROOM_SCENE_PATH: String = "res://src/scenes/showroom/animation_showroom_level.tscn"

var _showroom: AnimationShowroomLevel


func before_each() -> void:
	var packed: PackedScene = load(SHOWROOM_SCENE_PATH) as PackedScene
	if packed != null:
		_showroom = packed.instantiate() as AnimationShowroomLevel
	else:
		_showroom = AnimationShowroomLevel.new()
	_showroom._ready()


func after_each() -> void:
	if _showroom != null:
		_showroom.free()


func test_showroom_scene_contains_explicit_nodes() -> void:
	assert_not_null(_showroom, "El showroom debe instanciarse desde .tscn")

	var world_env := _showroom.get_node_or_null("ShowroomWorldEnvironment") as WorldEnvironment
	assert_not_null(world_env, "Debe existir ShowroomWorldEnvironment en la jerarquía .tscn")
	assert_not_null(world_env.environment, "ShowroomWorldEnvironment debe contener un recurso Environment")

	var sun := _showroom.get_node_or_null("ShowroomSun") as DirectionalLight3D
	assert_not_null(sun, "Debe existir ShowroomSun en la jerarquía .tscn")
	assert_true(sun.shadow_enabled, "ShowroomSun debe tener sombras activadas")

	var cyclops_root := _showroom.get_node_or_null("CyclopsBlocks") as Node3D
	assert_not_null(cyclops_root, "Debe existir CyclopsBlocks en la jerarquía .tscn")
	var block_0 := cyclops_root.get_node_or_null("Block_0") as Node3D
	assert_not_null(block_0, "Debe existir Block_0 bajo CyclopsBlocks en la jerarquía .tscn")

	var player := _showroom.get_node_or_null("ShowroomPlayer") as GodotPlayerController
	assert_not_null(player, "Debe existir ShowroomPlayer en la jerarquía .tscn")

	var camera := _showroom.get_node_or_null("ShowroomOrbitCamera") as Camera3D
	assert_not_null(camera, "Debe existir ShowroomOrbitCamera en la jerarquía .tscn")
	assert_true(camera.current, "ShowroomOrbitCamera debe ser la cámara activa")

	var hud := _showroom.get_node_or_null("ShowroomHUD") as CanvasLayer
	assert_not_null(hud, "Debe existir ShowroomHUD en la jerarquía .tscn")


func test_showroom_instantiates_and_enables_free_movement() -> void:
	var player := _showroom.get_node_or_null("ShowroomPlayer") as GodotPlayerController
	assert_not_null(player, "Debe existir ShowroomPlayer")
	assert_false(player.lock_horizontal_movement, "El jugador debe tener el movimiento horizontal libre por defecto")
	assert_almost_eq(player.position.x, 0.0, 0.01, "Posición inicial X debe ser 0.0")
	assert_almost_eq(player.position.z, 0.0, 0.01, "Posición inicial Z debe ser 0.0")


func test_showroom_player_has_single_visual_pivot_without_cubito_overlap() -> void:
	var player := _showroom.get_node_or_null("ShowroomPlayer") as GodotPlayerController
	assert_not_null(player, "Debe existir ShowroomPlayer")

	# 1. Contar cuántos VisualPivot existen como hijos de player
	var visual_pivot_count: int = 0
	for child in player.get_children():
		if child.name == "VisualPivot" or child.name.begins_with("VisualPivot"):
			visual_pivot_count += 1
	assert_eq(visual_pivot_count, 1, "Debe existir exactamente UN solo VisualPivot en ShowroomPlayer")

	# 2. Comprobar que en el modelo actual (Durazno por defecto) no coexiste el cubito
	var visual_pivot := player.get_node_or_null("VisualPivot") as Node3D
	assert_not_null(visual_pivot, "Debe existir VisualPivot")
	var character_root := visual_pivot.get_node_or_null("ClavatCharacterModel") as Node3D
	assert_not_null(character_root, "Debe existir ClavatCharacterModel")

	var durazno_model := character_root.get_node_or_null("DuraznoCharacter")
	assert_not_null(durazno_model, "DuraznoCharacter debe ser el modelo visual activo")

	var kenney_model := character_root.get_node_or_null("KenneyCharacterGLB")
	assert_null(kenney_model, "NO debe existir KenneyCharacterGLB (el cubito) superpuesto con Durazno")

	# 3. Idempotencia: llamar a setup nuevamente no debe duplicar VisualPivot
	player.setup(null, 1.2, 0.35)
	var post_setup_pivots: int = 0
	for child in player.get_children():
		if child.name == "VisualPivot" or child.name.begins_with("VisualPivot"):
			post_setup_pivots += 1
	assert_eq(post_setup_pivots, 1, "VisualPivot debe seguir siendo 1 tras llamar a setup() nuevamente")


func test_showroom_reactive_platform_inspector_properties() -> void:
	# 1. Radio de la plataforma
	_showroom.platform_radius = 8.5
	assert_almost_eq(_showroom.platform_radius, 8.5, 0.01, "El platform_radius debe actualizarse reactivamente a 8.5")

	# 2. Altura de la plataforma
	_showroom.platform_height = 0.8
	assert_almost_eq(_showroom.platform_height, 0.8, 0.01, "La altura debe actualizarse reactivamente a 0.8")

	# 3. Color de la plataforma
	var test_color := Color(0.85, 0.35, 0.20)
	_showroom.platform_color = test_color
	assert_almost_eq(_showroom.platform_color.r, test_color.r, 0.01, "El color albedo rojo debe coincidir")
	assert_almost_eq(_showroom.platform_color.g, test_color.g, 0.01, "El color albedo verde debe coincidir")


func test_showroom_reactive_lighting_inspector_properties() -> void:
	var sun := _showroom.get_node_or_null("ShowroomSun") as DirectionalLight3D
	assert_not_null(sun, "Debe existir ShowroomSun")

	_showroom.sun_energy = 2.4
	assert_almost_eq(sun.light_energy, 2.4, 0.01, "sun_energy debe propagarse reactivamente a ShowroomSun")

	var warm_sun := Color(1.0, 0.8, 0.6)
	_showroom.sun_color = warm_sun
	assert_almost_eq(sun.light_color.g, warm_sun.g, 0.01, "sun_color debe propagarse reactivamente a ShowroomSun")


func test_showroom_cycles_through_all_humanoid_models() -> void:
	var total_models: int = AnimationShowroomLevel.HUMANOID_MODELS.size()
	assert_eq(total_models, 4, "Deben existir 4 modelos humanoides oficiales en el catálogo del showroom")

	for i in range(total_models):
		var prev_idx: int = _showroom._current_model_index
		_showroom._on_next_model_pressed()
		var expected_idx: int = (prev_idx + 1) % total_models
		assert_eq(
			_showroom._current_model_index,
			expected_idx,
			"Debe avanzar cíclicamente al modelo índice %d" % expected_idx
		)


func test_showroom_pause_and_slow_motion_controls() -> void:
	# 1. Cámara lenta
	_showroom._toggle_slow_motion()
	assert_true(_showroom._is_slow_motion, "Debe estar en modo cámara lenta")
	assert_almost_eq(Engine.time_scale, 0.25, 0.001, "El time_scale debe ser 0.25x en slow-mo")

	# 2. Desactivar cámara lenta
	_showroom._toggle_slow_motion()
	assert_false(_showroom._is_slow_motion, "Debe desactivar cámara lenta")
	assert_almost_eq(Engine.time_scale, 1.0, 0.001, "El time_scale debe volver a 1.0x")

	# 3. Pausa
	_showroom._toggle_pause()
	assert_true(_showroom._is_paused, "Debe estar pausado")
	assert_almost_eq(Engine.time_scale, 0.0, 0.001, "El time_scale debe ser 0.0 en pausa")

	# 4. Reanudar
	_showroom._toggle_pause()
	assert_false(_showroom._is_paused, "Debe reanudarse")
	assert_almost_eq(Engine.time_scale, 1.0, 0.001, "El time_scale debe volver a 1.0x al despausar")


func test_showroom_walk_in_place_toggle() -> void:
	var player := _showroom.get_node_or_null("ShowroomPlayer") as GodotPlayerController
	assert_not_null(player, "Debe existir ShowroomPlayer")
	assert_false(player.simulate_walk_in_place, "simulate_walk_in_place debe iniciar en false")

	_showroom._toggle_walk()
	assert_true(_showroom._is_simulating_walk, "Debe activar _is_simulating_walk")
	assert_true(player.simulate_walk_in_place, "Debe activar simulate_walk_in_place en el jugador")

	_showroom._toggle_walk()
	assert_false(_showroom._is_simulating_walk, "Debe desactivar _is_simulating_walk")
	assert_false(player.simulate_walk_in_place, "Debe desactivar simulate_walk_in_place en el jugador")


func test_showroom_camera_modes_triggers_center_lock_and_hidden_hud() -> void:
	var player := _showroom.get_node_or_null("ShowroomPlayer") as GodotPlayerController
	assert_not_null(player, "Debe existir ShowroomPlayer")

	# 1. HUD del Showroom oculto por defecto
	assert_false(_showroom.show_hud, "show_hud debe iniciar en false")
	var hud_layer := _showroom.get_node_or_null("ShowroomHUD") as CanvasLayer
	assert_not_null(hud_layer, "ShowroomHUD debe existir para soportar el menú ESC")
	var badge := hud_layer.get_node_or_null("ModelBadgePanel") as Control
	var footer := hud_layer.get_node_or_null("AdaptiveFooterPanel") as Control
	assert_not_null(badge)
	assert_not_null(footer)
	assert_false(badge.visible, "ModelBadgePanel debe estar oculto")
	assert_false(footer.visible, "AdaptiveFooterPanel debe estar oculto")

	# 2. Mover al jugador fuera del centro en modo FREE
	player.position = Vector3(2.5, 0.4, -1.5)
	assert_false(player.lock_horizontal_movement, "En modo FREE el jugador debe moverse libremente")

	# 3. Pulsar gatillo derecho (RT) -> PROFILE_RIGHT, centra X/Z y bloquea movimiento horizontal
	_showroom._process_trigger_axis(0.0, 0.9)
	assert_eq(_showroom._camera_core.mode, OrbitInspectionCameraCore.CameraMode.PROFILE_RIGHT)
	assert_almost_eq(player.position.x, 0.0, 0.001, "Debe centrar X al entrar en modo fijo")
	assert_almost_eq(player.position.z, 0.0, 0.001, "Debe centrar Z al entrar en modo fijo")
	assert_almost_eq(player.position.y, 0.4, 0.001, "Debe preservar Y")
	assert_true(player.lock_horizontal_movement, "Debe bloquear el movimiento horizontal en modos fijos")

	# Mantener RT pulsado no debe volver a ciclar (histéresis)
	_showroom._process_trigger_axis(0.0, 0.95)
	assert_eq(_showroom._camera_core.mode, OrbitInspectionCameraCore.CameraMode.PROFILE_RIGHT)

	# Soltar RT y volver con gatillo izquierdo (LT) -> FREE y desbloquea
	_showroom._process_trigger_axis(0.0, 0.0)
	_showroom._process_trigger_axis(0.85, 0.0)
	assert_eq(_showroom._camera_core.mode, OrbitInspectionCameraCore.CameraMode.FREE)
	assert_false(player.lock_horizontal_movement, "Al volver a FREE debe desbloquear movimiento horizontal")


func test_showroom_has_explicit_return_portal_and_full_input_support() -> void:
	var portal := _showroom.get_node_or_null("HubReturnPortal") as ReturnCrystalPortal
	assert_not_null(portal, "El showroom debe contener HubReturnPortal instanciado explícitamente desde .tscn")
	var src: String = FileAccess.get_file_as_string("res://src/scenes/showroom/animation_showroom_level.gd")
	assert_true(src.contains("KEY_E, KEY_ENTER"), "El showroom debe soportar E y Enter para interactuar con el portal")
	assert_true(src.contains("JOY_BUTTON_B, JOY_BUTTON_X"), "El showroom debe soportar Gamepad B/X para interactuar con el portal")
	assert_true(is_instance_valid(_showroom._portal_prompt_lbl), "El showroom debe crear _portal_prompt_lbl en el HUD")
