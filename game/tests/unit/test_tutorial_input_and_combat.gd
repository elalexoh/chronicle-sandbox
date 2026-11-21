extends GutTestLite

## Pruebas de integración de entrada, salto y combate para TutorialLevel (levels/tutorial/tutorial_level.tscn).
## Verifica que no exista anulación por doble polling de _curr_a_just_pressed o _curr_b_just_pressed.

func test_tutorial_level_player_jump_and_attack_reactivity() -> void:
	var scene := load("res://levels/tutorial/tutorial_level.tscn") as PackedScene
	assert_not_null(scene, "La escena tutorial_level.tscn debe existir")

	var tut: Node = scene.instantiate()
	assert_not_null(tut, "TutorialLevel debe instanciarse")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(tut)
	else:
		tut._ready()

	var player: GodotPlayerController = tut.get_player()
	assert_not_null(player, "TutorialLevel debe tener inicializado y cacheado _player")

	var in_adapter := player.get_input_adapter()
	assert_not_null(in_adapter, "El jugador debe tener GodotPlayerInputAdapter configurado")

	# Forzar estado en suelo para simular piso estable
	player.set_force_floor_for_testing(true)
	player.enable_auto_physics_step(true)

	# 1. Simular salto con Espacio (KEY_SPACE)
	in_adapter.set_simulated_key(KEY_SPACE, true)
	tut._physics_process(1.0 / 60.0)
	player._physics_process(1.0 / 60.0)

	assert_true(player.velocity.y > 0.0, "Al presionar Espacio en el tutorial, la velocidad vertical debe ser positiva (impulso de salto)")

	# Limpiar salto y esperar que baje
	in_adapter.set_simulated_key(KEY_SPACE, false)
	player.velocity.y = 0.0
	tut._physics_process(1.0 / 60.0)
	player._physics_process(1.0 / 60.0)

	# 2. Simular ataque con tecla J (KEY_J)
	in_adapter.set_simulated_key(KEY_J, true)
	tut._physics_process(1.0 / 60.0)
	player._physics_process(1.0 / 60.0)

	assert_eq(player.get_combat_core().get_state(), MeleeCombatCore.STATE_ATTACK_1, "Al presionar J en el tutorial, el jugador debe entrar en STATE_ATTACK_1")

	# Limpiar tecla y avanzar un frame para registrar el release
	in_adapter.set_simulated_key(KEY_J, false)
	tut._physics_process(1.0 / 60.0)
	player._physics_process(1.0 / 60.0)
	player.get_combat_core().reset()

	# 3. Verificar que los 4 personajes jugables del catálogo responden al combate en TutorialLevel
	var catalog := PlayerSessionCore.get_catalog()
	for entry in catalog:
		var m_id: String = entry["id"]
		var model_path: String = entry["path"]
		player.switch_model(model_path)
		assert_eq(player.character_model_path, model_path, "El modelo debe cambiar correctamente a %s" % m_id)

		# Pulsar J
		in_adapter.set_simulated_key(KEY_J, true)
		tut._physics_process(1.0 / 60.0)
		player._physics_process(1.0 / 60.0)

		assert_eq(player.get_combat_core().get_state(), MeleeCombatCore.STATE_ATTACK_1, "El modelo %s debe ejecutar STATE_ATTACK_1 sin bloqueos" % m_id)

		# Soltar J y avanzar frame
		in_adapter.set_simulated_key(KEY_J, false)
		tut._physics_process(1.0 / 60.0)
		player._physics_process(1.0 / 60.0)
		player.get_combat_core().reset()

	if tut.has_method("clean_up"):
		tut.clean_up()
	if tree != null and tree.root != null and tut.get_parent() == tree.root:
		tree.root.remove_child(tut)
	tut.free()
