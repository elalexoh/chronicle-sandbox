extends GutTestLite
## Pruebas unitarias de limpieza de animaciones de Durazno e integración de clips futuros (Spec 205).


func test_cleanup_preserves_backups_and_removes_obsolete_durazno_assets() -> void:
	## RN-01, RN-02, RN-03: Backups intactos y duplicados/obsoletos eliminados
	assert_true(ResourceLoader.exists("res://assets/models/characters/durazno/durazno_lowpoly.glb"), "Modelo base durazno_lowpoly.glb debe existir")
	assert_true(ResourceLoader.exists("res://assets/models/characters/durazno/durazno_animations.fbx"), "Respaldo durazno_animations.fbx debe existir")
	assert_true(ResourceLoader.exists("res://assets/models/characters/durazno/durazno_combo_v2.glb"), "Paquete durazno_combo_v2.glb debe existir")

	var repo_root: String = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	assert_true(DirAccess.dir_exists_absolute(repo_root.path_join("archive/backup_durazno")), "Respaldo archive/backup_durazno debe seguir intacto")
	assert_true(FileAccess.file_exists(repo_root.path_join("blender/durazno_master.blend")), "durazno_master.blend debe existir")
	assert_true(FileAccess.file_exists(repo_root.path_join("blender/durazno_animations.blend")), "Workspace unificado blender/durazno_animations.blend debe existir")

	assert_false(FileAccess.file_exists(repo_root.path_join("blender/durazno_daggers_combo_proposals.blend")), "Propuesta duplicada debe estar eliminada")
	assert_false(FileAccess.file_exists(repo_root.path_join("blender/durazno_daggers_DD_actual.blend")), "Archivo de pruebas DD debe estar eliminado")

	for obsolete_res in [
		"res://assets/models/characters/durazno/durazno_animations.glb",
		"res://assets/models/characters/durazno/durazno_lowpoly.fbx",
		"res://assets/models/characters/durazno/durazno_lowpoly_nohair.glb",
		"res://assets/models/characters/durazno/durazno_lowpoly_nohair.fbx",
		"res://assets/models/characters/durazno/Durazno_Walking.fbx",
		"res://assets/models/characters/durazno/Durazno_Breathing_Idle.fbx",
	]:
		assert_false(ResourceLoader.exists(obsolete_res), "Asset obsoleto eliminado: %s" % obsolete_res)


func test_character_visual_core_resolves_priority_for_hurt_death_carry_throw_and_cast_release() -> void:
	## RN-04, RN-05: Jerarquía determinista y temporizadores en CharacterVisualCore usando FakeCharacterVisual
	var cfg := CharacterVisualConfig.new()
	cfg.cast_release_duration_sec = 0.30
	cfg.lift_throw_duration_sec = 0.36
	cfg.death_solo_sequence_sec = 0.60
	var fake_vis := FakeCharacterVisual.new()
	var core := CharacterVisualCore.new(cfg, fake_vis)

	# 1) Carry idle vs walk
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016, CharacterVisualConfig.STATE_IDLE, false, false, false, true)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_CARRY_IDLE, "Quieto cargando debe usar STATE_CARRY_IDLE")
	core.update_visuals(true, 2.0, false, 0.0, 0.0, 0.016, CharacterVisualConfig.STATE_IDLE, false, false, false, true)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_CARRY_WALK, "Caminando cargando debe usar STATE_CARRY_WALK")

	# 2) Lift throw one-shot expira hacia IDLE
	core.trigger_lift_throw()
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016, CharacterVisualConfig.STATE_IDLE, false, false, false, false)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_LIFT_THROW, "Al lanzar debe activar STATE_LIFT_THROW")
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.40, CharacterVisualConfig.STATE_IDLE, false, false, false, false)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_IDLE, "Tras duración de lanzamiento debe volver a STATE_IDLE")

	# 3) Cast release cancelable por ataque
	core.trigger_cast_release()
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016, CharacterVisualConfig.STATE_IDLE, false, false, false, false)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_CAST_RELEASE, "Al soltar magia debe activar STATE_CAST_RELEASE")
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016, CharacterVisualConfig.STATE_ATTACK_1, false, false, false, false)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_ATTACK_1, "Ataque debe cancelar STATE_CAST_RELEASE")

	# 4) Hurt vs Death (prioridad DEATH > HURT) y secuencia breve en solitario
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016, CharacterVisualConfig.STATE_IDLE, false, true, false, false)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_HURT, "Stun debe activar STATE_HURT")

	core.trigger_death_sequence(false)
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.016, CharacterVisualConfig.STATE_IDLE, false, true, false, false)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_DEATH, "Secuencia breve de muerte solo debe ganar prioridad sobre HURT")
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.70, CharacterVisualConfig.STATE_IDLE, false, false, false, false)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_IDLE, "Secuencia breve de muerte solo debe volver a IDLE tras expirar")

	# 5) Muerte persistente en Party mientras is_defeated == true
	core.trigger_death_sequence(true)
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 2.0, CharacterVisualConfig.STATE_IDLE, false, false, true, false)
	assert_eq(core.get_current_state(), CharacterVisualConfig.STATE_DEATH, "En party derrotado debe permanecer en STATE_DEATH")


func test_magic_caster_and_lift_carry_emit_one_shot_animation_triggers() -> void:
	## RN-05: MagicCasterCore y LiftAndCarryCore exponen triggers consumibles una sola vez
	var inp := FakePlayerInput.new()
	var inv := InventoryCore.new(LootDropConfig.new())
	inv.ensure_minimum_magicite_for_testing(2)
	var caster := MagicCasterCore.new(MagicSpellConfig.new(), inp, FakeMagicFeedback.new(), FakeCombatFeedback.new())
	var empty_targets: Array[CombatTargetCore] = []

	inp.button_y_held = true
	caster.step_magic(Vector3.ZERO, 0.0, true, false, inv, empty_targets, 0.016)
	assert_true(caster.is_channeling(), "Debe iniciar canalización")
	assert_false(caster.consume_cast_release_trigger(), "No debe disparar release antes de soltar")

	inp.button_y_held = false
	caster.step_magic(Vector3.ZERO, 0.0, true, false, inv, empty_targets, 0.016)
	assert_true(caster.consume_cast_release_trigger(), "Debe disparar cast release al soltar hechizo")
	assert_false(caster.consume_cast_release_trigger(), "Trigger de cast release debe consumirse una sola vez")

	var lift_inp := FakePlayerInput.new()
	var lift_core := LiftAndCarryCore.new(LiftCarryConfig.new(), lift_inp, FakeInteractionFeedback.new(), FakeCombatFeedback.new())
	var box := CarryableEntityCore.new("barrel_test", "Barril", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.0, 1.0))
	lift_core.register_carryable(box)

	lift_inp.button_x_just_pressed = true
	lift_core.step_interaction(Vector3.ZERO, 0.0, false, empty_targets, null, 0.016)
	assert_true(lift_core.is_carrying(), "Debe levantar el objeto")
	assert_false(lift_core.consume_throw_trigger(), "Levantar no debe disparar throw trigger")

	lift_inp.button_x_just_pressed = true
	lift_core.step_interaction(Vector3.ZERO, 0.0, false, empty_targets, null, 0.016)
	assert_false(lift_core.is_carrying(), "Debe lanzar el objeto")
	assert_true(lift_core.consume_throw_trigger(), "Lanzar debe disparar throw trigger")
	assert_false(lift_core.consume_throw_trigger(), "Trigger de throw debe consumirse una sola vez")


func test_durazno_lowpoly_loads_future_clips_and_excludes_idle_pack() -> void:
	## RN-03, RN-04, RN-06: Clips limpios en durazno_lowpoly.glb y resolución en GodotCharacterVisualAdapter
	var pivot := Node3D.new()
	var body := Node3D.new()
	body.add_child(pivot)
	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = cfg.durazno_model_resource_path
	var adapter := GodotCharacterVisualAdapter.new(pivot, body, cfg)
	var ap := adapter.get_animation_player()
	assert_not_null(ap, "Durazno debe tener AnimationPlayer")

	assert_false(ap.has_animation("Durazno_Idle_Pack"), "El duplicado Durazno_Idle_Pack debe estar purgado")

	var expected_map: Dictionary = {
		CharacterVisualConfig.STATE_CAST_RELEASE: "Durazno_Cast_Release",
		CharacterVisualConfig.STATE_CARRY_IDLE: "Durazno_Lift_Carry_Idle",
		CharacterVisualConfig.STATE_LIFT_THROW: "Durazno_Lift_Throw",
		CharacterVisualConfig.STATE_HURT: "Durazno_Hurt",
		CharacterVisualConfig.STATE_DEATH: "Durazno_Death",
	}
	for state_name in expected_map:
		var expected_clip: String = expected_map[state_name]
		assert_true(ap.has_animation(expected_clip), "AnimationPlayer debe tener clip: %s" % expected_clip)
		adapter.apply_animation_state(state_name, 0.12)
		assert_eq(String(ap.current_animation), expected_clip, "Estado %s debe resolver a %s" % [state_name, expected_clip])

	adapter.cleanup_visual_materials()
	body.free()
