extends GutTestLite
## Pruebas unitarias headless para el paquete de Juice en puzzles e interacción (Spec 200).


func test_audio_catalog_has_puzzle_juice_sfx_with_valid_paths() -> void:
	var juice_sfx: Array[String] = [
		"sfx_pedestal_unlock",
		"sfx_obstacle_shatter",
		"sfx_box_snap",
		"sfx_box_reset",
		"sfx_receptor_reject",
	]
	for sfx_id in juice_sfx:
		assert_true(AudioCatalogCore.has_sfx(sfx_id), "Debe existir %s en AudioCatalogCore" % sfx_id)
		var def: Dictionary = AudioCatalogCore.get_sfx_def(sfx_id)
		var wav_path: String = str(def.get("path", ""))
		assert_true(ResourceLoader.exists(wav_path), "Debe existir el archivo fallback %s para %s" % [wav_path, sfx_id])


func test_elemental_receptor_rejects_wrong_element_and_activates_headless() -> void:
	var rec := GodotElementalReceptor.new()
	rec.receptor_id = "rec_pyra_test"
	rec.required_element = "PYRA"
	rec.is_obstacle = true
	rec.trigger_radius = 1.65

	var reject_state: Dictionary = {"count": 0, "el": ""}
	rec.spell_rejected.connect(func(_id: String, attempted_el: String) -> void:
		reject_state["count"] = int(reject_state["count"]) + 1
		reject_state["el"] = attempted_el
	)

	var wrong_hit: bool = rec.try_activate_by_spell(Vector3(0.5, 0.0, 0.0), "CRIO", 1.5)
	assert_false(wrong_hit, "Un hechizo CRIO no debe activar un receptor PYRA")
	assert_false(rec.is_activated())
	assert_eq(int(reject_state["count"]), 1, "Debe emitir spell_rejected cuando el elemento no coincide dentro del radio")
	assert_eq(str(reject_state["el"]), "CRIO")

	var right_hit: bool = rec.try_activate_by_spell(Vector3(0.5, 0.0, 0.0), "PYRA", 1.5)
	assert_true(right_hit, "Un hechizo PYRA dentro del radio debe activar el receptor")
	assert_true(rec.is_activated())
	rec.free()


func test_pushable_box_juice_methods_are_headless_safe() -> void:
	var box := GodotPushableBox.new()
	box.box_id = "box_juice_test"
	box._ready()
	box.trigger_grab_feedback()
	box.trigger_snap_feedback()
	box.trigger_land_feedback()
	box.trigger_reset_feedback()
	assert_true(true, "Los métodos de juice de GodotPushableBox deben ser seguros sin SceneTree")
	box.free()


func test_push_box_orchestrator_reset_emits_sfx_headless() -> void:
	var port := FakeAudioPort.new()
	var director := AudioDirectorCore.new(port, 7)
	var orch := GodotPushBoxOrchestrator.new()
	orch.set_audio_director(director)
	orch.reset_all_boxes()
	assert_eq(port.played_sfx.size(), 1, "reset_all_boxes debe disparar sfx_box_reset")
	assert_eq(str(port.played_sfx[0]["id"]), "sfx_box_reset")
	orch.free()


func test_nacar_fountain_refill_is_headless_safe() -> void:
	var fountain := GodotNacarFountain.new()
	fountain.element = "PYRA"
	fountain.min_charges = 5
	var inv := InventoryCore.new()
	var added: int = fountain.try_refill_player(Vector3.ZERO, inv)
	assert_eq(added, 5, "Debe recargar 5 cargas de Pyra sin fallar fuera de SceneTree")
	assert_eq(inv.get_magicite_count(LootDropConfig.ITEM_MAGICITE_PYRA), 5)
	fountain.free()


func test_dynamic_stage_title_updates_denominator_for_any_stage_count() -> void:
	assert_eq(
		StageDefinition.format_dynamic_stage_title("SALA 4/4: ANTESALA DEL WYVERN", 3, 6),
		"SALA 4/6: ANTESALA DEL WYVERN"
	)
	assert_eq(
		StageDefinition.format_dynamic_stage_title("SALA 1/4: ENTRADA", 0, 10),
		"SALA 1/10: ENTRADA"
	)
	assert_eq(
		StageDefinition.format_dynamic_stage_title("SALA FINAL: LA RECOMPENSA", 5, 6),
		"SALA 6/6 (FINAL): LA RECOMPENSA"
	)


func test_multi_target_receptor_closes_and_opens_both_north_gate_and_optional_chest() -> void:
	var root := Node3D.new()
	var rec := GodotElementalReceptor.new()
	rec.receptor_id = "cristal_crio"
	rec.required_element = "CRIO"
	rec.output_target_id = "north_gate,optional_chest"
	root.add_child(rec)

	var orch := GodotPuzzleOrchestrator.new()
	orch.setup(root, null, null, null, null)
	assert_false(orch.is_output_open("north_gate"), "north_gate debe iniciar cerrada si cristal_crio apunta a ella")
	assert_false(orch.is_output_open("optional_chest"), "optional_chest debe iniciar cerrado")

	assert_true(rec.try_activate_by_spell(Vector3.ZERO, "CRIO", 1.5))
	orch.evaluate_now()
	assert_true(orch.is_output_open("north_gate"), "north_gate debe abrirse tras activar cristal_crio")
	assert_true(orch.is_output_open("optional_chest"), "optional_chest debe abrirse tras activar cristal_crio")

	orch.free()
	root.free()
