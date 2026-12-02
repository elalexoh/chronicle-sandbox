class_name TestFfHierarchicalPauseMenu
extends GutTestLite
## Pruebas unitarias para 114-ff-hierarchical-pause-menu:
## Navegación jerárquica ROOT <-> submenús en StartMenuCore y adaptador GodotFfPauseMenuAdapter.


func before_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func after_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func test_start_opens_root_and_cancel_returns_hierarchically() -> void:
	var fake_input := FakePlayerInput.new()
	var roster := PartyRosterCore.new()
	var inventory := InventoryCore.new()
	var menu := StartMenuCore.new(fake_input, roster.get_active_stats(), inventory)
	menu.set_party_roster(roster)
	menu.set_hierarchical_mode(true)

	fake_input.button_start_just_pressed = true
	menu.step_menu()
	fake_input.button_start_just_pressed = false
	assert_true(menu.is_open(), "START debe abrir el menú")
	assert_eq(menu.get_current_screen(), StartMenuCore.Screen.ROOT, "Debe abrir en ROOT")

	## Bajar 4 posiciones -> Opciones (índice 4) y confirmar
	menu.set_root_cursor_index(4)
	fake_input.menu_confirm_just_pressed = true
	menu.step_menu()
	fake_input.menu_confirm_just_pressed = false
	assert_eq(menu.get_current_screen(), StartMenuCore.Screen.OPTIONS, "Debe abrir submenú Opciones")

	## Cancelar dentro de Opciones -> vuelve a ROOT sin cerrar el menú
	fake_input.menu_cancel_just_pressed = true
	menu.step_menu()
	fake_input.menu_cancel_just_pressed = false
	assert_true(menu.is_open(), "Cancelar en submenú no debe cerrar la pausa")
	assert_eq(menu.get_current_screen(), StartMenuCore.Screen.ROOT, "Debe regresar a ROOT")

	## Cancelar en ROOT -> cierra el menú
	fake_input.menu_cancel_just_pressed = true
	menu.step_menu()
	fake_input.menu_cancel_just_pressed = false
	assert_false(menu.is_open(), "Cancelar en ROOT debe cerrar la pausa")


func test_ff_pause_menu_adapter_renders_root_and_submenus() -> void:
	var fake_input := FakePlayerInput.new()
	var roster := PartyRosterCore.new()
	roster.grant_party_xp(120)
	var inventory := InventoryCore.new()
	var menu := StartMenuCore.new(fake_input, roster.get_active_stats(), inventory)
	var config_adapter := GodotClassicConfigMenuAdapter.new()
	var adapter := GodotFfPauseMenuAdapter.new()
	adapter.setup(menu, config_adapter, roster, inventory)

	menu.set_open(true)
	menu.back_to_root()
	adapter.refresh()
	assert_true(adapter.visible, "Adapter debe ser visible en ROOT")
	assert_false(config_adapter.visible, "ConfigAdapter debe estar oculto en ROOT")

	menu.enter_screen(StartMenuCore.Screen.OPTIONS)
	adapter.refresh()
	assert_false(adapter.visible, "Adapter raíz debe ocultarse al entrar a Opciones")
	assert_true(config_adapter.visible, "ConfigAdapter debe mostrarse en Opciones")

	adapter.free()
	config_adapter.free()
