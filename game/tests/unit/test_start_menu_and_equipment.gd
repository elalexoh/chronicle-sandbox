extends GutTestLite
## Suite de pruebas unitarias para ClavatEquipmentCatalog, ClavatStatsCore, StartMenuCore
## y GodotCharacterVisualAdapter.apply_equipment_visuals (RN-01 a RN-05 de 09-visual-equipment-and-clavat-stats).

var _fake_input: FakePlayerInput
var _fake_visual: FakeCharacterVisual
var _inventory: InventoryCore
var _stats: ClavatStatsCore
var _menu: StartMenuCore


func before_each() -> void:
	_fake_input = FakePlayerInput.new()
	_fake_visual = FakeCharacterVisual.new()
	_inventory = InventoryCore.new(LootDropConfig.new())
	_inventory.ensure_starter_consumables_for_testing()
	_stats = ClavatStatsCore.new(_fake_visual)
	_menu = StartMenuCore.new(_fake_input, _stats, _inventory)


func test_start_button_opens_and_closes_menu_and_cycles_four_rof_tabs_with_l_and_r() -> void:
	## RN-04: Presionar START abre el menú (pausa), L/R cicla las 4 pestañas clásicas y B o START lo cierra
	assert_false(_menu.is_open(), "El menú START inicia cerrado durante el gameplay")

	_fake_input.button_start_just_pressed = true
	var open_now: bool = _menu.step_menu()
	_fake_input.button_start_just_pressed = false

	assert_true(open_now, "Al pulsar START se abre el menú principal y se pausa el juego")
	assert_eq(_menu.get_active_tab(), StartMenuCore.TAB_EQUIPMENT, "Inicia en la pestaña [Equipamiento]")

	## Cambiar de pestañas con [R] -> Inventario -> Estado -> Opciones -> Equipamiento
	_fake_input.button_r_just_pressed = true
	_menu.step_menu()
	_fake_input.button_r_just_pressed = false
	assert_eq(_menu.get_active_tab(), StartMenuCore.TAB_INVENTORY, "[R] avanza a la pestaña [Inventario / Magicite]")

	_fake_input.button_r_just_pressed = true
	_menu.step_menu()
	_fake_input.button_r_just_pressed = false
	assert_eq(_menu.get_active_tab(), StartMenuCore.TAB_STATUS, "[R] avanza a la pestaña [Estado Clavat]")

	_fake_input.button_r_just_pressed = true
	_menu.step_menu()
	_fake_input.button_r_just_pressed = false
	assert_eq(_menu.get_active_tab(), StartMenuCore.TAB_OPTIONS, "[R] avanza a la pestaña [Opciones / Debug]")

	## Pulsar [B] cierra el menú y reanuda la partida
	_fake_input.button_b_just_pressed = true
	var still_open: bool = _menu.step_menu()
	_fake_input.button_b_just_pressed = false
	assert_false(still_open, "Pulsar [B] dentro del menú START lo cierra y reanuda el juego")


func test_equipping_weapon_shield_and_armor_updates_clavat_stats_and_3d_visual_profile() -> void:
	## RN-01 y RN-02: Equipar Crimson Brand, Mythril Shield y Clavat Knight Crest aumenta ATK, DEF, MAG, MAX HP
	## y emite el perfil visual 3D inmediatamente a CharacterVisualPort
	assert_eq(_stats.get_total_atk(), 14, "ATK base inicial con Bronze Sword es 14")
	assert_eq(_stats.get_total_def(), 8, "DEF base inicial con Wooden Buckler es 8")
	assert_eq(_stats.get_max_hp(), 120, "MAX HP base inicial es 120")

	## Abrir menú START en pestaña Equipamiento, bajar cursor 2 posiciones hasta Crimson Brand (índice 2) y pulsar [A]
	_menu.set_open(true)
	_menu.set_active_tab(StartMenuCore.TAB_EQUIPMENT)

	_fake_input.menu_down_just_pressed = true
	_menu.step_menu()
	_menu.step_menu()
	_fake_input.menu_down_just_pressed = false
	assert_eq(_menu.get_cursor_index(), 2, "El cursor apunta a Crimson Brand (índice 2)")

	_fake_input.button_a_just_pressed = true
	_menu.step_menu()
	_fake_input.button_a_just_pressed = false

	assert_eq(
		_stats.get_equipped_weapon_id(),
		ClavatEquipmentCatalog.WEAPON_CRIMSON_BRAND,
		"Equipa Crimson Brand en la ranura de arma"
	)
	assert_eq(_stats.get_total_atk(), 30, "ATK sube de 14 a 30 (+16)")
	assert_eq(_stats.get_bonus_melee_damage(), 16, "Otorga +16 de bono de daño cuerpo a cuerpo")
	assert_eq(_stats.get_total_mag(), 18, "MAG sube de 12 a 18 (+6)")

	## Equipar también Mythril Shield y Clavat Knight Crest directamente
	_stats.equip_item(ClavatEquipmentCatalog.SHIELD_MYTHRIL_SHIELD)
	_stats.equip_item(ClavatEquipmentCatalog.ARMOR_KNIGHT_HELM)

	assert_eq(_stats.get_total_def(), 21, "DEF sube a 21 (8 base + 7 escudo + 6 casco)")
	assert_eq(_stats.get_max_hp(), 150, "MAX HP sube a 150 (+30 del casco de caballero)")
	assert_true(
		bool(_fake_visual.last_equipment_profile.get("show_helm", false)),
		"El perfil visual 3D activa el casco/diadema sobre la cabeza del Clavat"
	)


func test_using_potion_from_inventory_tab_consumes_item_and_restores_clavat_hp() -> void:
	## RN-03: Usar una Potion desde la pestaña [Inventario] consume 1 unidad y restaura +45 HP
	_stats.take_damage(60)
	var damaged_hp: int = _stats.get_current_hp()
	assert_true(damaged_hp < 120, "El Clavat ha sufrido daño antes de curarse")

	var initial_potions: int = _inventory.get_item_count(LootDropConfig.ITEM_POTION)
	_menu.set_open(true)
	_menu.set_active_tab(StartMenuCore.TAB_INVENTORY)
	_menu.set_cursor_index(0) # Potion (+45 HP)

	_fake_input.button_a_just_pressed = true
	_menu.step_menu()
	_fake_input.button_a_just_pressed = false

	assert_eq(
		_inventory.get_item_count(LootDropConfig.ITEM_POTION),
		initial_potions - 1,
		"Se descuenta 1 Potion de InventoryCore"
	)
	assert_eq(
		_stats.get_current_hp(),
		mini(_stats.get_max_hp(), damaged_hp + 45),
		"El HP del Clavat se restaura en +45 puntos"
	)


func test_debug_options_default_to_clean_hud_and_toggle_via_options_tab() -> void:
	## RN-05: Por defecto toda la telemetría debug, etiquetas 3D y hitbox están ocultos (false),
	## y solo se activan desde START -> [Opciones / Debug]
	assert_false(_menu.is_showing_debug_telemetry(), "La telemetría debug inicia oculta por defecto")
	assert_false(_menu.is_showing_world_labels(), "Los letreros 3D y etiquetas inician ocultos por defecto")
	assert_false(_menu.is_showing_debug_hitbox(), "El hitbox 3D inicia oculto por defecto")
	assert_true(_menu.is_stepped_15fps_enabled(), "La animación retro 15 FPS NDS inicia activa por defecto")

	_menu.set_open(true)
	_menu.set_active_tab(StartMenuCore.TAB_OPTIONS)
	_menu.set_cursor_index(StartMenuCore.OPTION_WORLD_LABELS)

	_fake_input.button_a_just_pressed = true
	_menu.step_menu()
	_fake_input.button_a_just_pressed = false

	assert_true(
		_menu.is_showing_world_labels(),
		"Al activar la opción en START -> [Opciones / Debug], se habilitan las etiquetas 3D"
	)

	## Verificar las 3 nuevas opciones de movimiento (360° libre, Ejes de Cámara y Giro Suave)
	assert_true(_menu.is_free_360_movement_enabled(), "El movimiento libre 360° inicia activo por defecto")
	assert_true(_menu.is_camera_relative_axes_enabled(), "La alineación isométrica (Arriba = Diagonal Sup-Derecha) inicia activa por defecto")
	assert_true(_menu.is_smooth_character_turn_enabled(), "El giro suave del personaje inicia activo por defecto")

	_menu.set_cursor_index(StartMenuCore.OPTION_FREE_360_MOVEMENT)
	_menu.activate_current_selection()
	assert_false(_menu.is_free_360_movement_enabled(), "Permite alternar a Cruceta 8 Direcciones NDS desde el menú")

	_menu.set_cursor_index(StartMenuCore.OPTION_CAMERA_RELATIVE_AXES)
	_menu.activate_current_selection()
	assert_false(_menu.is_camera_relative_axes_enabled(), "Permite desactivar la rotación isométrica desde el menú")

	_menu.set_cursor_index(StartMenuCore.OPTION_SMOOTH_CHARACTER_TURN)
	_menu.activate_current_selection()
	assert_false(_menu.is_smooth_character_turn_enabled(), "Permite alternar a Giro Instantáneo Retro desde el menú")


func test_character_visual_adapter_applies_equipment_meshes_safely_in_headless() -> void:
	var pivot := Node3D.new()
	var body := Node3D.new()
	body.add_child(pivot)
	var adapter := GodotCharacterVisualAdapter.new(pivot, body, CharacterVisualConfig.new())
	var stats := ClavatStatsCore.new(adapter)

	stats.equip_item(ClavatEquipmentCatalog.WEAPON_CRIMSON_BRAND)
	stats.equip_item(ClavatEquipmentCatalog.SHIELD_MYTHRIL_SHIELD)
	stats.equip_item(ClavatEquipmentCatalog.ARMOR_KNIGHT_HELM)

	var helm_node := pivot.find_child("ClavatHelmCrestMesh", true, false) as MeshInstance3D
	assert_true(helm_node != null and helm_node.visible, "El nodo 3D ClavatHelmCrestMesh se hace visible al equipar Knight Crest")

	body.free()
