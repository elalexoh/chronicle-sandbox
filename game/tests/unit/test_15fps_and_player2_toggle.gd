extends GutTestLite
## Pruebas unitarias para 15 FPS stepped configurable y Toggle de Aliado IA (Player 2) (Spec 136).


func test_player2_ally_is_disabled_by_default_in_session_and_menu() -> void:
	PlayerSessionCore.reset_to_defaults()
	assert_false(PlayerSessionCore.is_ally_enabled(), "Player 2 (Aliado IA) debe iniciar desactivado por defecto")
	var menu := StartMenuCore.new()
	PlayerSessionCore.apply_to_start_menu(menu)
	assert_false(menu.is_ally_enabled(), "StartMenuCore debe reflejar ally_enabled = false por defecto")


func test_party_orchestrator_toggles_ally_visibility_and_leader_switch() -> void:
	PlayerSessionCore.reset_to_defaults()
	var world := Node3D.new()
	var player := GodotPlayerController.new()
	world.add_child(player)

	var party := GodotPartyOrchestrator.new()
	party.spawn_ally_in_scene = true
	world.add_child(party)
	party.setup(player, world, null, null, PlayerSessionCore.get_party_roster())

	var ally := party.get_ally_node()
	assert_not_null(ally, "Debe existir nodo de aliado")
	assert_false(party.is_ally_enabled(), "El aliado debe iniciar deshabilitado")
	assert_false(ally.visible, "El aliado debe estar oculto cuando está desactivado")
	assert_false(party.switch_leader(), "No debe cambiar de líder si Player 2 está desactivado")

	party.set_ally_enabled(true)
	assert_true(party.is_ally_enabled(), "Debe activar el aliado")
	assert_true(ally.visible, "El aliado debe hacerse visible al activarse")
	assert_true(party.switch_leader(), "Debe permitir cambiar de líder al activar Player 2")

	party.set_ally_enabled(false)
	assert_false(party.is_ally_enabled(), "Debe volver a desactivar el aliado")
	assert_false(ally.visible, "Debe ocultar al aliado al desactivarse")

	world.free()
	PlayerSessionCore.reset_to_defaults()


func test_pause_menu_host_toggles_ally_in_session() -> void:
	PlayerSessionCore.reset_to_defaults()
	var hud := CanvasLayer.new()
	var menu := StartMenuCore.new()
	PlayerSessionCore.apply_to_start_menu(menu)
	var host := GodotPauseMenuHost.new()
	hud.add_child(host)
	host.setup(hud, menu, InventoryCore.new(), null, {"show_ally_toggle": true})
	host.set_open(true)

	var ally_idx: int = host._option_ids.find("ally_enabled")
	assert_true(ally_idx >= 0, "Debe existir opción ally_enabled en GodotPauseMenuHost")
	host._on_config_row_adjusted(ally_idx, 1)
	assert_true(menu.is_ally_enabled(), "Ajustar la opción debe activar ally_enabled en StartMenuCore")
	assert_true(PlayerSessionCore.is_ally_enabled(), "Debe sincronizar ally_enabled en PlayerSessionCore")

	hud.free()
	PlayerSessionCore.reset_to_defaults()


func test_character_visual_config_supports_15fps_and_60fps_toggle() -> void:
	var cfg := CharacterVisualConfig.new()
	var core := CharacterVisualCore.new(cfg, null)
	cfg.animation_fps = 15.0
	core.update_visuals(true, 1.0, false, 0.0, 0.04, 0.0)
	var t_15: float = core.get_stepped_time()

	cfg.animation_fps = 60.0
	core.update_visuals(true, 1.0, false, 0.0, 0.016, 0.0)
	var t_60: float = core.get_stepped_time()
	assert_true(t_60 >= t_15, "Debe soportar conmutación entre 15 FPS y 60 FPS")
