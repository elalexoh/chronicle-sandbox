extends GutTestLite
## Pruebas de integración para GodotStageMapReader y marcadores editables (T14).


func _pack_node(root: Node) -> PackedScene:
	for child in root.find_children("*", "", true, false):
		child.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	return scene


func test_reader_converts_root_and_combat_target_marker() -> void:
	var root := StageMapRoot.new()
	root.name = "TestStageCombat"
	root.stage_title = "Sala de Prueba"
	root.challenge_type = "DEFEAT_ENEMIES"
	root.challenge_enemy_count = 1

	var floor_marker := FloorAreaMarker.new()
	floor_marker.name = "MainFloor"
	floor_marker.size_xz = Vector2(14.0, 10.0)
	floor_marker.thickness = 0.5
	floor_marker.position = Vector3(0.0, 0.0, 0.0)
	root.add_child(floor_marker)

	var spawn_marker := PlayerSpawnMarker.new()
	spawn_marker.name = "SpawnEntry"
	spawn_marker.spawn_kind = "ENTRY"
	spawn_marker.position = Vector3(0.0, 0.0, 4.0)
	root.add_child(spawn_marker)

	var target_marker := CombatTargetMarker.new()
	target_marker.name = "OrcBoss"
	target_marker.target_id = "orc_boss"
	target_marker.display_name = "Orco Jefe"
	target_marker.max_hp = 250
	target_marker.defense = 15
	target_marker.is_immortal = false
	target_marker.is_stationary = false
	target_marker.respawn_seconds = 4.5
	target_marker.model_kind = "ORC_LARGE"
	target_marker.position = Vector3(1.5, 0.0, -2.0)
	root.add_child(target_marker)

	var scene := _pack_node(root)
	root.free()

	var reader := GodotStageMapReader.new()
	var def := reader.read_stage(scene, true)

	assert_eq(def.title, "Sala de Prueba")
	assert_eq(def.challenge.challenge_type, "DEFEAT_ENEMIES")
	assert_eq(def.challenge.get_int_param("count", 0), 1)
	assert_eq(def.floors.size(), 1)
	assert_almost_eq(def.floors[0].size.x, 14.0, 0.001)
	assert_almost_eq(def.floors[0].size.z, 10.0, 0.001)

	assert_true(def.has_entry_spawn)
	assert_almost_eq(def.entry_spawn.z, 4.0, 0.001)

	assert_eq(def.combat_target_spawns.size(), 1)
	var t: Dictionary = def.combat_target_spawns[0]
	assert_eq(t.get("id", ""), "orc_boss")
	assert_eq(t.get("display_name", ""), "Orco Jefe")
	assert_eq(int(t.get("max_hp", 0)), 250)
	assert_eq(int(t.get("defense", 0)), 15)
	assert_eq(t.get("model_kind", ""), "ORC_LARGE")
	assert_almost_eq(Vector3(t.get("position", Vector3.ZERO)).x, 1.5, 0.001)


func test_reader_handles_geometry_and_rotations() -> void:
	var root := StageMapRoot.new()
	root.name = "TestGeometry"
	root.stage_title = "Geometria Rotada"

	var floor_marker := FloorAreaMarker.new()
	floor_marker.name = "Floor1"
	floor_marker.size_xz = Vector2(8.0, 12.0)
	floor_marker.rotation.y = PI * 0.5  ## 90 grados
	root.add_child(floor_marker)

	var wall_marker := WallMarker.new()
	wall_marker.name = "WallWest"
	wall_marker.size = Vector3(1.0, 2.4, 6.0)
	wall_marker.position = Vector3(-4.0, 0.0, 0.0)
	wall_marker.rotation.y = PI * 0.5  ## 90 grados -> size se convierte en Vector3(6.0, 2.4, 1.0)
	root.add_child(wall_marker)

	var block_marker := ElevationBlockMarker.new()
	block_marker.name = "Step1"
	block_marker.size = Vector3(2.0, 0.5, 2.0)
	block_marker.position = Vector3(0.0, 0.0, -1.0)
	root.add_child(block_marker)

	var scene := _pack_node(root)
	root.free()

	var reader := GodotStageMapReader.new()
	var def := reader.read_stage(scene, true)

	assert_eq(def.floors.size(), 1)
	## Al rotar 90 grados, size X y Z se intercambian: 8x12 -> 12x8
	assert_almost_eq(def.floors[0].size.x, 12.0, 0.001)
	assert_almost_eq(def.floors[0].size.z, 8.0, 0.001)

	assert_eq(def.walls.size(), 1)
	assert_almost_eq(def.walls[0].size.x, 6.0, 0.001)
	assert_almost_eq(def.walls[0].size.z, 1.0, 0.001)

	assert_eq(def.elevation_blocks.size(), 1)


func test_reader_fallback_when_spawn_or_floors_are_missing() -> void:
	var root := StageMapRoot.new()
	root.name = "EmptyRoot"
	root.stage_title = "Mapa Vacio"

	var scene := _pack_node(root)
	root.free()

	var reader := GodotStageMapReader.new()
	var def := reader.read_stage(scene, false)

	## El validador debió generar un suelo fallback y el spawn en el centro
	assert_false(def.floors.is_empty(), "Debe existir al menos un suelo fallback")
	assert_true(def.has_entry_spawn, "Debe crearse un spawn de entrada automático")
	assert_true(def.has_return_spawn, "Debe crearse un spawn de retorno automático")


func test_reader_extracts_decor_and_reads_sequence() -> void:
	var root := StageMapRoot.new()
	root.name = "StageWithDecor"
	root.stage_title = "Decor Stage"

	var floor_marker := FloorAreaMarker.new()
	floor_marker.name = "Floor"
	root.add_child(floor_marker)

	var decor := Node3D.new()
	decor.name = "Decor"
	var child_mesh := MeshInstance3D.new()
	child_mesh.name = "Prop1"
	decor.add_child(child_mesh)
	root.add_child(decor)

	var scene := _pack_node(root)
	root.free()

	var seq := StageSequence.new()
	seq.sequence_id = "test_seq"
	seq.stages.append(scene)

	var reader := GodotStageMapReader.new()
	var defs := reader.read_sequence(seq)

	assert_eq(defs.size(), 1)
	assert_eq(defs[0].title, "Decor Stage")

	var decor_taken := reader.take_decor(0)
	assert_not_null(decor_taken, "Decor extraído no debe ser nulo")
	assert_true(decor_taken.has_node("Prop1"), "Decor debe contener Prop1")
	decor_taken.free()
	reader.clear_decor_cache()


func test_parity_of_five_real_tutorial_maps() -> void:
	var path_seq := "res://levels/tutorial/tutorial_dungeon.tres"
	assert_true(ResourceLoader.exists(path_seq), "tutorial_dungeon.tres debe existir en disco")

	var seq := load(path_seq) as StageSequence
	assert_not_null(seq, "La secuencia debe cargarse correctamente como StageSequence")
	assert_eq(seq.stages.size(), 5, "La mazmorra debe tener exactamente 5 stages")

	var reader := GodotStageMapReader.new()
	var defs := reader.read_sequence(seq)
	assert_eq(defs.size(), 5, "Deben leerse exactamente 5 definiciones de stage")

	## Stage 1 (Minimalista 4x4)
	var s1: StageDefinition = defs[0]
	assert_eq(s1.title, "STAGE 1/5: MOVIMIENTO Y SALTO")
	assert_eq(s1.challenge.challenge_type, StageChallengeConfig.TYPE_REACH_ZONE)
	assert_eq(s1.challenge.goal_zones.size(), 1)
	assert_true(s1.challenge.goal_zones[0].get("require_jump", false))
	assert_eq(s1.elevation_blocks.size(), 0)
	assert_almost_eq(s1.entry_spawn.z, 1.2, 0.001)
	assert_almost_eq(s1.return_spawn.z, -1.2, 0.001)
	assert_almost_eq(s1.north_gate.get("position", Vector3.ZERO).z + s1.north_gate.get("trigger_margin", 0.0), -1.55, 0.001)
	assert_almost_eq(s1.south_gate.get("position", Vector3.ZERO).z - s1.south_gate.get("trigger_margin", 0.0), 1.55, 0.001)

	## Stage 2 (Arena 8x8 Cyclops Pura)
	var s2: StageDefinition = defs[1]
	assert_eq(s2.title, "STAGE 2/5: COMBATE CUERPO A CUERPO")
	assert_eq(s2.challenge.challenge_type, StageChallengeConfig.TYPE_DEFEAT_ENEMIES)
	assert_eq(s2.challenge.get_int_param("count", 0), 2)
	assert_eq(s2.floors.size(), 1)
	assert_almost_eq(s2.floors[0].size.x, 8.0, 0.001)
	assert_almost_eq(s2.floors[0].size.z, 8.0, 0.001)
	assert_almost_eq(s2.entry_spawn.z, 3.2, 0.001)
	assert_almost_eq(s2.return_spawn.z, -3.2, 0.001)
	assert_eq(s2.combat_target_spawns.size(), 3)
	assert_true(bool(s2.combat_target_spawns[0].get("is_immortal", false)))
	assert_eq(int(s2.combat_target_spawns[1].get("max_hp", 0)), 50)
	assert_eq(int(s2.combat_target_spawns[2].get("max_hp", 0)), 50)

	## Stage 3 (Arena 8x8)
	var s3: StageDefinition = defs[2]
	assert_eq(s3.title, "STAGE 3/5: COFRE DEL TESORO Y BOTÍN")
	assert_eq(s3.challenge.challenge_type, StageChallengeConfig.TYPE_OPEN_CHEST_AND_LOOT)
	assert_eq(s3.challenge.params.get("chest_id", ""), "treasure_chest_center")
	assert_eq(s3.floors.size(), 1)
	assert_almost_eq(s3.floors[0].size.x, 8.0, 0.001)
	assert_almost_eq(s3.floors[0].size.z, 8.0, 0.001)
	assert_eq(s3.combat_target_spawns.size(), 1)
	assert_eq(s3.combat_target_spawns[0].get("model_kind", ""), "CHEST")

	## Stage 4 (Arena 8x8)
	var s4: StageDefinition = defs[3]
	assert_eq(s4.title, "STAGE 4/5: LEVANTAR, APILAR Y PUZZLES [X]")
	assert_eq(s4.challenge.challenge_type, StageChallengeConfig.TYPE_SOLVE_PUZZLES)
	assert_true(s4.has_weight_switch)
	assert_true(s4.has_crystal_pedestal)
	assert_eq(s4.floors.size(), 1)
	assert_almost_eq(s4.floors[0].size.x, 8.0, 0.001)
	assert_almost_eq(s4.floors[0].size.z, 8.0, 0.001)
	assert_eq(s4.carryable_spawns.size(), 3)

	## Stage 5 (Arena 8x8)
	var s5: StageDefinition = defs[4]
	assert_eq(s5.title, "STAGE 5/5: ALTAR DE MAGIA Y SPELL STACKING [Y]")
	assert_eq(s5.challenge.challenge_type, StageChallengeConfig.TYPE_CAST_ON_ALTAR)
	assert_true(s5.has_magic_altar)
	assert_eq(s5.floors.size(), 1)
	assert_almost_eq(s5.floors[0].size.x, 8.0, 0.001)
	assert_almost_eq(s5.floors[0].size.z, 8.0, 0.001)
	assert_eq(s5.combat_target_spawns.size(), 2)

	reader.clear_decor_cache()


func test_scenario_6_zero_layout_in_code_static_check() -> void:
	var files_to_audit: Array[String] = [
		"res://src/core/arena/arena_layout_config.gd",
		"res://src/core/arena/tutorial_stage_director_core.gd",
		"res://src/adapters/godot_combat_arena_adapter.gd"
	]
	var forbidden_tokens: Array[String] = [
		"configure_for_tutorial_stage",
		"_activity_rooms",
		"STAGE_1_MOVEMENT",
		"stage_colors",
		"SOUTH_SPAWN_POS"
	]

	for file_path in files_to_audit:
		var f := FileAccess.open(file_path, FileAccess.READ)
		assert_not_null(f, "Archivo a auditar debe existir: " + file_path)
		var content := f.get_as_text()
		f.close()

		for token in forbidden_tokens:
			assert_false(
				content.contains(token),
				"Violación de Escenario 6 / RN-10: '%s' encontrado en %s" % [token, file_path]
			)

