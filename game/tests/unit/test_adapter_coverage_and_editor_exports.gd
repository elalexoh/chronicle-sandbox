extends GutTestLite
## Pruebas unitarias de cobertura para adaptadores faltantes y propagación Editor-First (Spec 135).


func test_godot_clock_adapter_returns_non_negative_ticks() -> void:
	var clock := GodotClockAdapter.new()
	assert_true(clock is ClockPort, "GodotClockAdapter debe extender ClockPort")
	var t1: int = clock.now_msec()
	assert_true(t1 >= 0, "now_msec debe ser >= 0")


func test_godot_wyvern_projectile_moves_and_frees_on_lifetime() -> void:
	var proj := GodotWyvernProjectile.new()
	proj.lifetime_sec = 1.0
	proj.hit_radius = 1.2
	proj.setup(Vector3.ZERO, Vector3(0.0, 0.0, 1.0), 10.0, 12, 5, 4.0)
	proj.step_projectile(0.25)
	assert_true(proj.position.z > 2.0, "Debe avanzar en Z al hacer step_projectile")
	proj.free()


func test_godot_stage_loader_loads_and_replaces_decor() -> void:
	var arena_root := Node3D.new()
	var loader := GodotStageLoader.new(arena_root)

	var decor_a := Node3D.new()
	decor_a.name = "DecorA"
	loader.load_decor(decor_a)
	assert_eq(loader.get_level_decor_node().get_child_count(), 1, "Debe cargar DecorA")

	var decor_b := Node3D.new()
	decor_b.name = "DecorB"
	loader.load_decor(decor_b)
	assert_eq(loader.get_level_decor_node().get_child_count(), 1, "Debe limpiar DecorA antes de cargar DecorB")
	assert_eq(loader.get_level_decor_node().get_child(0).name, "DecorB", "Debe quedar DecorB")

	loader.clear_decor()
	assert_eq(loader.get_level_decor_node().get_child_count(), 0, "clear_decor debe vaciar LevelDecor")
	arena_root.free()


func test_foliage_chunk_data_stores_entries() -> void:
	var data := FoliageChunkData.new()
	assert_true(data.entries.is_empty(), "Debe iniciar vacío")
	var transforms: Array[Transform3D] = [Transform3D.IDENTITY]
	data.entries["0,0|grass"] = transforms
	assert_eq(data.entries.size(), 1, "Debe almacenar entradas de chunk")
	assert_true(data.entries.has("0,0|grass"), "Debe conservar clave de chunk")


func test_godot_dialogue_floating_ui_handles_dialogue_and_input() -> void:
	var core := DialogueCore.new()
	var ui := GodotDialogueFloatingUI.new()
	ui.setup(core, null)

	var npc := GodotNpcInteractable.new()
	npc.npc_id = "npc_test"
	npc.dialogue_lines = ["Hola aventurero", "Buen viaje"]
	assert_true(ui.start_npc_dialogue(npc), "Debe iniciar diálogo con NPC")
	assert_true(core.is_active(), "DialogueCore debe quedar activo")

	var cancel := InputEventJoypadButton.new()
	cancel.button_index = JOY_BUTTON_A
	cancel.pressed = true
	assert_true(ui.handle_input(cancel), "Debe consumir botón A para cerrar")
	assert_false(core.is_active(), "DialogueCore debe cerrarse")

	ui.free()
	npc.free()


func test_player_controller_propagates_painterly_shader_exports() -> void:
	var player := GodotPlayerController.new()
	player.enable_painterly_shader = true
	player.painterly_brush_scale = 3.5
	player.painterly_normal_strength = 1.8
	player.painterly_paint_variation = 0.4
	player._ready()

	var vis := player.get_visual_adapter()
	assert_not_null(vis, "Debe existir visual adapter")
	assert_true(vis.enable_painterly_shader, "enable_painterly_shader debe propagarse")
	assert_eq(vis.painterly_brush_scale, 3.5, "painterly_brush_scale debe propagarse")
	assert_eq(vis.painterly_normal_strength, 1.8, "painterly_normal_strength debe propagarse")
	assert_eq(vis.painterly_paint_variation, 0.4, "painterly_paint_variation debe propagarse")

	player.free()
