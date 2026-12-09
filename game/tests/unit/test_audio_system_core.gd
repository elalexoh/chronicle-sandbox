extends GutTestLite
## Pruebas unitarias para AudioCatalogCore, AudioDirectorCore, FakeAudioPort y PlayerSessionCore (Spec 200).


func test_catalog_contains_dungeon_bgm_and_interaction_sfx() -> void:
	var expected_sfx: Array[String] = [
		"sfx_lift_object",
		"sfx_throw_object",
		"sfx_box_push",
		"sfx_plate_press",
		"sfx_plate_release",
		"sfx_receptor_activate",
		"sfx_fountain_heal",
		"sfx_gate_open",
		"sfx_loot_pickup",
		"sfx_portal_enter",
		"sfx_dialogue_blip",
	]
	for sfx_id in expected_sfx:
		assert_true(AudioCatalogCore.has_sfx(sfx_id), "Debe existir el SFX %s en el catálogo" % sfx_id)
	assert_true(AudioCatalogCore.has_bgm("bgm_dungeon"), "Debe existir bgm_dungeon en el catálogo")
	assert_false(AudioCatalogCore.has_sfx("sfx_non_existent"), "Un SFX inexistente debe retornar false")


func test_play_sfx_applies_pitch_variation_and_cooldown() -> void:
	var port := FakeAudioPort.new()
	var director := AudioDirectorCore.new(port, 42)

	var ok1: bool = director.play_sfx("sfx_box_push")
	assert_true(ok1, "El primer disparo de sfx_box_push debe emitirse")
	assert_eq(port.played_sfx.size(), 1)

	var pitch: float = float(port.played_sfx[0]["pitch_scale"])
	assert_true(pitch >= 0.92 and pitch <= 1.08, "El pitch debe estar en [0.92, 1.08]")

	director.step(0.01)
	var ok2: bool = director.play_sfx("sfx_box_push")
	assert_false(ok2, "Un segundo disparo en 10ms debe bloquearse por cooldown (140ms)")
	assert_eq(port.played_sfx.size(), 1)

	director.step(0.15)
	var ok3: bool = director.play_sfx("sfx_box_push")
	assert_true(ok3, "Tras superar el cooldown debe volver a emitirse")
	assert_eq(port.played_sfx.size(), 2)


func test_unknown_audio_ids_are_safe_noop() -> void:
	var port := FakeAudioPort.new()
	var director := AudioDirectorCore.new(port, 1)

	assert_false(director.play_sfx("sfx_does_not_exist"))
	assert_false(director.play_bgm("bgm_does_not_exist"))
	assert_eq(port.played_sfx.size(), 0)
	assert_eq(port.played_bgm.size(), 0)


func test_bgm_continuity_avoids_restart_on_same_track() -> void:
	var port := FakeAudioPort.new()
	var director := AudioDirectorCore.new(port, 1)

	assert_true(director.play_bgm("bgm_dungeon"))
	assert_false(director.play_bgm("bgm_dungeon"), "No debe reiniciar bgm_dungeon si ya está sonando")
	assert_eq(port.played_bgm.size(), 1)
	assert_eq(director.get_current_bgm_id(), "bgm_dungeon")

	director.stop_bgm()
	assert_eq(port.bgm_stopped_count, 1)
	assert_eq(director.get_current_bgm_id(), "")

	assert_true(director.play_bgm("bgm_dungeon"), "Tras stop_bgm() debe poder reproducirse de nuevo")
	assert_eq(port.played_bgm.size(), 2)

	director.fade_out_bgm(1.8)
	assert_eq(port.bgm_fade_out_durations.size(), 1)
	assert_true(is_equal_approx(port.bgm_fade_out_durations[0], 1.8))
	assert_eq(director.get_current_bgm_id(), "")

	assert_true(AudioCatalogCore.has_bgm("bgm_ending_jingle"))
	var jingle_def: Dictionary = AudioCatalogCore.get_bgm_def("bgm_ending_jingle")
	assert_false(bool(jingle_def.get("loop", true)), "El jingle final no debe hacer loop")
	assert_true(director.play_bgm("bgm_ending_jingle"))
	assert_eq(port.played_bgm.size(), 3)


func test_volume_percent_to_db_and_bus_updates() -> void:
	var port := FakeAudioPort.new()
	var director := AudioDirectorCore.new(port, 1)

	assert_true(is_equal_approx(AudioDirectorCore.percent_to_db(0), -80.0))
	assert_true(is_equal_approx(AudioDirectorCore.percent_to_db(100), 0.0))
	var half_db: float = AudioDirectorCore.percent_to_db(50)
	assert_true(half_db < -5.9 and half_db > -6.1, "50% debe corresponder aprox a -6.02 dB")

	director.set_bus_volume_pct(AudioCatalogCore.BUS_SFX, 50)
	director.set_bus_volume_pct(AudioCatalogCore.BUS_BGM, 0)
	assert_eq(director.get_bus_volume_pct(AudioCatalogCore.BUS_SFX), 50)
	assert_true(is_equal_approx(float(port.bus_volumes[AudioCatalogCore.BUS_BGM]), -80.0))


func test_player_session_persists_audio_volumes() -> void:
	PlayerSessionCore.reset_to_defaults()
	assert_eq(PlayerSessionCore.get_master_volume_pct(), 100)
	assert_eq(PlayerSessionCore.get_sfx_volume_pct(), 100)
	assert_eq(PlayerSessionCore.get_bgm_volume_pct(), 100)

	PlayerSessionCore.set_master_volume_pct(80)
	PlayerSessionCore.set_sfx_volume_pct(60)
	PlayerSessionCore.set_bgm_volume_pct(0)
	assert_eq(PlayerSessionCore.get_master_volume_pct(), 80)
	assert_eq(PlayerSessionCore.get_sfx_volume_pct(), 60)
	assert_eq(PlayerSessionCore.get_bgm_volume_pct(), 0)

	PlayerSessionCore.reset_to_defaults()
	assert_eq(PlayerSessionCore.get_bgm_volume_pct(), 100)
