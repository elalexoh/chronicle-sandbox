class_name TestPlayableCharactersStandardization
extends GutTestLite
## Unit tests for Playable Character Standardization & Combat Parity (Spec 71).
## Validates the 4 canonical models (Durazno, Kenney Cubito, Annia, Kenney Orc),
## retirement of Knight and Skeleton, and standardized Idle, Walk, Jump, 3-Hit Combo, and Jump Attack.


func test_catalog_strictly_contains_only_four_playable_characters() -> void:
	var catalog := PlayerSessionCore.get_catalog()
	assert_eq(catalog.size(), 4, "Catalog must strictly contain 4 models")

	var valid_ids: Array[String] = ["durazno", "cubito", "annia", "orc"]
	for i in range(catalog.size()):
		var entry: Dictionary = catalog[i]
		assert_eq(entry["id"], valid_ids[i], "Entry %d must be %s" % [i, valid_ids[i]])
		assert_true(ResourceLoader.exists(entry["path"]), "Model asset path must exist: %s" % entry["path"])

	for entry in catalog:
		assert_ne(entry["id"], "clavat_knight", "Caballero Clavat must be retired")
		assert_ne(entry["id"], "skeleton", "Guerrero Esqueleto must be retired")


func test_all_playable_characters_resolve_basic_locomotion_and_jump_clips() -> void:
	var catalog := PlayerSessionCore.get_catalog()

	for entry in catalog:
		var model_path: String = str(entry["path"])
		var model_id: String = str(entry["id"])

		var pivot := Node3D.new()
		var config := CharacterVisualConfig.new()
		config.model_resource_path = model_path

		var adapter := GodotCharacterVisualAdapter.new(pivot, null, config)

		# 1. Idle
		var idle_clip := adapter._resolve_clip_name(CharacterVisualConfig.STATE_IDLE)
		assert_true(idle_clip != "", "[%s] Must resolve non-empty Idle clip" % model_id)

		# 2. Walk
		var walk_clip := adapter._resolve_clip_name(CharacterVisualConfig.STATE_WALK)
		assert_true(walk_clip != "", "[%s] Must resolve non-empty Walk clip" % model_id)

		# 3. Run
		var run_clip := adapter._resolve_clip_name(CharacterVisualConfig.STATE_RUN)
		assert_true(run_clip != "", "[%s] Must resolve non-empty Run clip" % model_id)

		# 4. Jump
		var jump_clip := adapter._resolve_clip_name(CharacterVisualConfig.STATE_JUMP_FALL)
		assert_true(jump_clip != "", "[%s] Must resolve non-empty Jump clip" % model_id)

		# Clean up
		pivot.free()


func test_all_playable_characters_execute_procedural_three_hit_combo_and_jump_attack() -> void:
	var catalog := PlayerSessionCore.get_catalog()

	for entry in catalog:
		var model_path: String = str(entry["path"])
		var model_id: String = str(entry["id"])

		var pivot := Node3D.new()
		var config := CharacterVisualConfig.new()
		config.model_resource_path = model_path

		var adapter := GodotCharacterVisualAdapter.new(pivot, null, config)
		var sword_pivot := adapter.get_sword_pivot()
		assert_not_null(sword_pivot, "[%s] Must create sword pivot" % model_id)

		var ap := adapter.get_animation_player()

		# Attack 1 (Horizontal Slash)
		adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.08)
		adapter.update_motion_frame(0.016)
		if adapter._has_native_attack_anim(CharacterVisualConfig.STATE_ATTACK_1):
			assert_eq(ap.current_animation, "Durazno_Attack_1", "[%s] Attack 1 must play native Durazno_Attack_1" % model_id)
		else:
			assert_true(sword_pivot.rotation.length() > 0.001, "[%s] Attack 1 must rotate sword pivot" % model_id)

		# Attack 2 (Diagonal Backhand)
		adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_2, 0.08)
		adapter.update_motion_frame(0.016)
		if adapter._has_native_attack_anim(CharacterVisualConfig.STATE_ATTACK_2):
			assert_eq(ap.current_animation, "Durazno_Attack_2", "[%s] Attack 2 must play native Durazno_Attack_2" % model_id)
		else:
			assert_true(sword_pivot.rotation.length() > 0.001, "[%s] Attack 2 must rotate sword pivot" % model_id)

		# Attack 3 (Vertical Sagittal Finisher)
		adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.08)
		adapter.update_motion_frame(0.016)
		if adapter._has_native_attack_anim(CharacterVisualConfig.STATE_ATTACK_3):
			assert_eq(ap.current_animation, "Durazno_Attack_3", "[%s] Attack 3 must play native Durazno_Attack_3" % model_id)
		else:
			assert_true(sword_pivot.rotation.length() > 0.001, "[%s] Attack 3 must rotate sword pivot" % model_id)

		# Jump Attack (Plunge)
		adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_ATTACK, 0.08)
		adapter.update_motion_frame(0.016)
		if adapter._has_native_attack_anim(CharacterVisualConfig.STATE_JUMP_ATTACK):
			assert_eq(ap.current_animation, "Durazno_Jump_Attack", "[%s] Jump Attack must play native Durazno_Jump_Attack" % model_id)
		else:
			assert_true(sword_pivot.rotation.length() > 0.001, "[%s] Jump Attack must rotate sword pivot" % model_id)

		pivot.free()
