extends GutTestLite

## Auditoría global de Perfil Unificado de Controles de UI (Spec 146).
## Verifica cero conflictos en UiControlProfileCore, adopción en todos los adaptadores UI
## y paridad en TODOS los niveles jugables del proyecto.

const PLAYABLE_LEVEL_PATHS: Array[String] = [
	"res://levels/hub/hub_level.tscn",
	"res://levels/hub_town_prototype/hub_town_prototype.tscn",
	"res://levels/tutorial/tutorial_level.tscn",
	"res://levels/forest/forest_level.tscn",
	"res://levels/poc_sandbox/poc_sandbox.tscn",
	"res://src/scenes/showroom/animation_showroom_level.tscn",
	"res://src/scenes/main.tscn",
]


func _make_joy_btn(btn: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = btn
	ev.pressed = true
	return ev


func test_ui_control_profile_has_zero_conflicts() -> void:
	var validation: Dictionary = UiControlProfileCore.validate_no_conflicts()
	assert_true(bool(validation.get("ok", false)), "UiControlProfileCore no debe tener conflictos: %s" % str(validation.get("conflicts", [])))
	assert_eq(UiControlProfileCore.JOY_CONFIRM, JOY_BUTTON_A, "Confirmar unificado debe ser JOY_BUTTON_A")
	assert_eq(UiControlProfileCore.JOY_CANCEL, JOY_BUTTON_B, "Cancelar unificado debe ser JOY_BUTTON_B")
	assert_eq(UiControlProfileCore.resolve_key_action(KEY_SPACE), UiControlProfileCore.UiAction.CONFIRM, "Espacio debe confirmar en UI")
	assert_eq(UiControlProfileCore.resolve_key_action(KEY_ENTER), UiControlProfileCore.UiAction.CONFIRM, "Enter debe confirmar en UI")
	assert_eq(UiControlProfileCore.resolve_key_action(KEY_ESCAPE), UiControlProfileCore.UiAction.CANCEL, "Esc debe cancelar en UI")
	assert_eq(UiControlProfileCore.resolve_key_action(KEY_BACKSPACE), UiControlProfileCore.UiAction.CANCEL, "Backspace debe cancelar en UI")
	assert_eq(UiControlProfileCore.resolve_key_action(KEY_Q), UiControlProfileCore.UiAction.TAB_PREV, "Q debe ir a pestaña anterior")
	assert_eq(UiControlProfileCore.resolve_key_action(KEY_E), UiControlProfileCore.UiAction.TAB_NEXT, "E debe ir a pestaña siguiente")
	assert_eq(UiControlProfileCore.resolve_key_action(KEY_TAB), UiControlProfileCore.UiAction.NONE, "TAB debe estar libre para telemetría")


func test_all_ui_adapters_adopt_ssot_and_have_no_inverted_joypad_bindings() -> void:
	var adapter_files: Array[String] = [
		"res://src/adapters/ui/godot_ff_pause_menu_adapter.gd",
		"res://src/adapters/ui/godot_dialogue_floating_ui.gd",
		"res://src/adapters/ui/godot_shop_blacksmith_ui.gd",
		"res://src/adapters/ui/godot_quest_journal_hud.gd",
		"res://src/adapters/npc/godot_npc_interactable.gd",
	]
	for path: String in adapter_files:
		var src: String = FileAccess.get_file_as_string(path)
		assert_true(src.contains("UiControlProfileCore"), "%s debe usar UiControlProfileCore como SSOT" % path)
		assert_false(src.contains("JOY_BUTTON_B:\n\t\t\t\t_dialogue_core.confirm()"), "%s no debe confirmar con JOY_BUTTON_B" % path)
		assert_false(src.contains("JOY_BUTTON_B:\n\t\t\t\t_confirm_selection()"), "%s no debe confirmar con JOY_BUTTON_B" % path)


func test_dialogue_shop_journal_and_pause_confirm_with_a_and_cancel_with_b() -> void:
	# 1. Diálogo NPC
	var dlg_core := DialogueCore.new()
	var dlg_ui := GodotDialogueFloatingUI.new()
	dlg_ui.setup(dlg_core)
	var nodes: Array[Dictionary] = [
		{
			"id": "n1",
			"text": "Hola",
			"choices": [{"label": "Aceptar", "next_id": "n2"}],
		},
		{"id": "n2", "text": "Gracias", "choices": []},
	]
	assert_true(dlg_core.start("npc_test", nodes, "n1"))
	assert_true(dlg_ui.handle_input(_make_joy_btn(JOY_BUTTON_A)), "A debe manejarse en diálogo")
	assert_true(dlg_core.is_active(), "A debe avanzar/confirmar al nodo n2, no cerrar")
	assert_eq(dlg_core.get_current_node().get("id", ""), "n2", "A debe avanzar a n2")
	assert_true(dlg_ui.handle_input(_make_joy_btn(JOY_BUTTON_B)), "B debe manejarse en diálogo")
	assert_false(dlg_core.is_active(), "B debe cancelar/cerrar el diálogo")
	dlg_ui.free()

	# 2. Tienda/Forja
	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 1000)
	var shop := ShopCore.new(inv)
	var bs := BlacksmithCore.new(inv, PartyRosterCore.new())
	var shop_ui := GodotShopBlacksmithUI.new()
	shop_ui.setup(shop, bs)
	shop_ui.open_shop()
	assert_true(shop_ui.is_open())
	var gil_before: int = inv.get_gil()
	assert_true(shop_ui.handle_input(_make_joy_btn(JOY_BUTTON_A)), "A debe comprar/confirmar en tienda")
	assert_true(inv.get_gil() < gil_before, "A debe confirmar compra en tienda")
	assert_true(shop_ui.handle_input(_make_joy_btn(JOY_BUTTON_B)), "B debe cerrar tienda")
	assert_false(shop_ui.is_open(), "B debe cerrar la tienda")
	shop_ui.free()

	# 3. Diario de Misiones
	var journal_core := QuestJournalCore.new()
	var journal_hud := GodotQuestJournalHud.new()
	journal_hud.setup(journal_core)
	journal_hud.open_journal()
	assert_true(journal_hud.is_journal_open())
	assert_true(journal_hud.handle_input(_make_joy_btn(JOY_BUTTON_B)), "B debe cerrar Diario")
	assert_false(journal_hud.is_journal_open(), "Diario debe cerrarse con B")
	journal_hud.free()


func test_all_playable_levels_unify_ui_controls_without_conflicts() -> void:
	for scene_path: String in PLAYABLE_LEVEL_PATHS:
		var packed: PackedScene = load(scene_path) as PackedScene
		assert_not_null(packed, "Debe poder cargar la escena %s" % scene_path)
		if packed == null:
			continue

		var level: Node = packed.instantiate()
		assert_not_null(level, "Debe instanciar %s" % scene_path)
		if level == null:
			continue

		# Buscar GodotPauseMenuHost en el árbol del nivel (vía GodotLevelGameplayBootstrap o directo)
		var pause_host: GodotPauseMenuHost = level.find_child("PauseMenuHost", true, false) as GodotPauseMenuHost
		if pause_host == null and level.has_method("_ready"):
			level._ready()
			pause_host = level.find_child("PauseMenuHost", true, false) as GodotPauseMenuHost

		if pause_host != null:
			pause_host.set_open(true)
			assert_true(pause_host.is_open(), "%s: PauseMenuHost debe abrirse" % scene_path)
			# JOY_BUTTON_B en raíz debe cerrar el menú de pausa
			assert_true(pause_host.handle_input(_make_joy_btn(JOY_BUTTON_B)), "%s: B debe manejarse en PauseMenuHost" % scene_path)
			assert_false(pause_host.is_open(), "%s: JOY_BUTTON_B debe cerrar el menú desde raíz" % scene_path)

			# JOY_BUTTON_A en raíz debe abrir el submenú (no cerrar el menú)
			pause_host.set_open(true)
			assert_true(pause_host.handle_input(_make_joy_btn(JOY_BUTTON_A)), "%s: A debe manejarse en PauseMenuHost" % scene_path)
			assert_true(pause_host.is_open(), "%s: JOY_BUTTON_A debe confirmar/navegar sin cerrar el menú" % scene_path)
			pause_host.set_open(false)

		level.free()
