extends GutTestLite
## Suite de pruebas unitarias para Cadencia de Combate (Zelda / FFCC)
## y Arma PSX Executioner (Spec 46).

var _visual_pivot: Node3D
var _parent_body: Node3D
var _adapter: GodotCharacterVisualAdapter
var _config: CharacterVisualConfig


func before_each() -> void:
	_visual_pivot = Node3D.new()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(_visual_pivot)
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()
	_adapter = GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)


func after_each() -> void:
	if _visual_pivot != null:
		if _visual_pivot.get_parent() != null:
			_visual_pivot.get_parent().remove_child(_visual_pivot)
		_visual_pivot.free()
	if _parent_body != null:
		_parent_body.free()


func test_combat_config_zelda_cadence_timings() -> void:
	var cfg := MeleeCombatConfig.new()

	## RN-01: Golpe 1 con 34 frames (~0.57s) y ventana de combo en frame 19
	assert_eq(cfg.attack_1_total_frames, 34, "Golpe 1 debe durar 34 frames")
	assert_eq(cfg.attack_1_active_start, 8, "Anticipación de Golpe 1 debe ser de 8 frames")
	assert_eq(cfg.attack_1_active_end, 19, "Corte activo de Golpe 1 hasta frame 19")
	assert_eq(cfg.attack_1_combo_cancel_frame, 19, "Ventana de combo cancel en Golpe 1 debe abrirse en frame 19")

	## RN-01: Golpe 2 con 36 frames (~0.60s) y paso moderado
	assert_eq(cfg.attack_2_total_frames, 36, "Golpe 2 debe durar 36 frames")
	assert_eq(cfg.attack_2_active_start, 8, "Anticipación de Golpe 2 en frame 8")
	assert_eq(cfg.attack_2_combo_cancel_frame, 20, "Ventana de combo cancel en Golpe 2 debe abrirse en frame 20")

	## RN-01: Golpe 3 (Finisher) pesado con 46 frames (~0.77s)
	assert_eq(cfg.attack_3_total_frames, 46, "Finisher debe durar 46 frames")
	assert_eq(cfg.attack_3_active_start, 11, "Elevación e inercia pesada hasta frame 11")
	assert_eq(cfg.attack_3_active_end, 25, "Fin de corte en frame 25, seguido de recuperación")

	## RN-01: Ataque cargado 360° con 36 frames (~0.60s)
	assert_eq(cfg.charge_attack_total_frames, 36, "Ataque cargado debe durar 36 frames")


func test_melee_combat_core_enforces_cancel_window_delay() -> void:
	var cfg := MeleeCombatConfig.new()
	var fake_input := FakePlayerInput.new()
	var combat_core := MeleeCombatCore.new(cfg, fake_input)
	var tick_60hz: float = 1.0 / 60.0

	# 1. Iniciar Golpe 1
	fake_input.button_a_just_pressed = true
	var facing: float = combat_core.step_combat(true, false, 0.0, 0.2, tick_60hz)
	fake_input.button_a_just_pressed = false
	assert_eq(combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_1)

	# 2. Pulsar [A] prematuramente en frame 5 (antes de cancel window en frame 16)
	for _i in range(4):
		combat_core.step_combat(true, false, facing, 0.2, tick_60hz)
	fake_input.button_a_just_pressed = true
	combat_core.step_combat(true, false, facing, 0.2, tick_60hz) # Frame 5
	fake_input.button_a_just_pressed = false

	# En frame 5 debe permanecer en Golpe 1 (no cancela de inmediato)
	assert_eq(
		combat_core.get_state(),
		MeleeCombatCore.STATE_ATTACK_1,
		"No debe saltar a Golpe 2 antes de la ventana de combo"
	)

	# 3. Avanzar hasta frame 18 (justo antes de la ventana de cancelación en frame 19)
	for _i in range(12): # Ticks 7 al 18
		combat_core.step_combat(true, false, facing, 0.2, tick_60hz)
	assert_eq(
		combat_core.get_state(),
		MeleeCombatCore.STATE_ATTACK_1,
		"En frame 18 aún no debe cancelar"
	)

	# En el tick 19 se alcanza attack_1_combo_cancel_frame y transiciona fluidamente a Golpe 2
	combat_core.step_combat(true, false, facing, 0.2, tick_60hz)
	assert_eq(
		combat_core.get_state(),
		MeleeCombatCore.STATE_ATTACK_2,
		"Debe encadenar a Golpe 2 exactamente en el frame de cancelación (16)"
	)


func test_psx_executioner_weapon_instantiated_in_sword_pivot() -> void:
	var pivot := _adapter.get_sword_pivot()
	assert_not_null(pivot, "El pivote de espada debe existir")

	var weapon_model := _adapter.get_sword_model_instance()
	assert_not_null(weapon_model, "El modelo de arma PSX Executioner debe estar instanciado en el pivote")
	assert_eq(weapon_model.name, "ExecutionerPSXWeapon", "El nombre del nodo debe ser ExecutionerPSXWeapon")

	# Verificar que el material use TEXTURE_FILTER_NEAREST para fidelidad pixel art de PSX
	var meshes := weapon_model.find_children("*", "MeshInstance3D", true, false)
	assert_true(meshes.size() > 0, "El arma Executioner debe contener al menos una MeshInstance3D")

	for mi in meshes:
		var mesh_inst := mi as MeshInstance3D
		var mat := mesh_inst.get_active_material(0)
		if mat is BaseMaterial3D:
			var bm := mat as BaseMaterial3D
			assert_eq(
				bm.texture_filter,
				BaseMaterial3D.TEXTURE_FILTER_NEAREST,
				"La textura debe tener filtrado NEAREST para preservar el pixel art de PSX"
			)


func test_shield_is_eliminated_from_left_hand() -> void:
	var l_socket := _adapter.get_left_hand_socket()
	assert_not_null(l_socket, "El socket de la mano izquierda debe existir")

	var shield := l_socket.find_child("ClavatShieldMesh", true, false)
	assert_true(shield == null, "El escudo no debe estar instanciado en la mano izquierda")
