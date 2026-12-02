class_name TestShopAndBlacksmith
extends GutTestLite
## Pruebas unitarias headless para specs/118-shop-and-blacksmith:
## ShopCore, BlacksmithCore (Durazno & El Cruzado), hooks con DialogueCore y GodotShopBlacksmithUI.


func test_shop_core_buy_consumables_and_materials_deducts_gil_and_stock() -> void:
	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 500)
	var shop := ShopCore.new(inv)

	var res_pot: Dictionary = shop.buy_item(LootDropConfig.ITEM_POTION, 2)
	assert_true(bool(res_pot.get("ok", false)), "Compra de 2 pociones debe tener éxito")
	assert_eq(int(res_pot.get("total_cost", 0)), 60)
	assert_eq(inv.get_gil(), 440)
	assert_eq(inv.get_item_count(LootDropConfig.ITEM_POTION), 2)

	var res_mat: Dictionary = shop.buy_item(LootDropConfig.ITEM_BRONZE_SHARD, 3)
	assert_true(bool(res_mat.get("ok", false)), "Compra de 3 esquirlas de bronce debe tener éxito")
	assert_eq(int(res_mat.get("total_cost", 0)), 180)
	assert_eq(inv.get_gil(), 260)
	assert_eq(inv.get_item_count(LootDropConfig.ITEM_BRONZE_SHARD), 3)
	assert_eq(int(shop.get_item(LootDropConfig.ITEM_BRONZE_SHARD).get("stock", -1)), 7, "Stock finito debe decrementar")


func test_shop_core_rejects_insufficient_gil_out_of_stock_and_full_bag() -> void:
	var cfg := LootDropConfig.new()
	cfg.max_item_stack = 3
	var inv := InventoryCore.new(cfg)
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 50)
	var shop := ShopCore.new(inv)

	# Fondos insuficientes (Hi-Potion cuesta 100 Gil)
	var fail_gil: Dictionary = shop.buy_item(LootDropConfig.ITEM_HI_POTION, 1)
	assert_false(bool(fail_gil.get("ok", false)))
	assert_eq(str(fail_gil.get("reason", "")), ShopCore.REASON_INSUFFICIENT_GIL)
	assert_eq(inv.get_gil(), 50, "No debe descontar Guiles si falla")
	assert_eq(inv.get_item_count(LootDropConfig.ITEM_HI_POTION), 0)

	# Bolsa llena (max_item_stack = 3)
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 500)
	assert_true(bool(shop.buy_item(LootDropConfig.ITEM_POTION, 3).get("ok", false)))
	var fail_bag: Dictionary = shop.buy_item(LootDropConfig.ITEM_POTION, 1)
	assert_false(bool(fail_bag.get("ok", false)))
	assert_eq(str(fail_bag.get("reason", "")), ShopCore.REASON_BAG_FULL)
	assert_eq(inv.get_item_count(LootDropConfig.ITEM_POTION), 3)

	# Sin stock (Crystal Ore tiene stock inicial 5)
	var fail_stock: Dictionary = shop.buy_item(LootDropConfig.ITEM_CRYSTAL_ORE, 6)
	assert_false(bool(fail_stock.get("ok", false)))
	assert_eq(str(fail_stock.get("reason", "")), ShopCore.REASON_OUT_OF_STOCK)


func test_shop_core_cursor_navigation_wraps_cleanly() -> void:
	var inv := InventoryCore.new()
	var shop := ShopCore.new(inv)
	var count: int = shop.get_catalog().size()
	assert_eq(shop.get_cursor_index(), 0)
	shop.move_cursor(-1)
	assert_eq(shop.get_cursor_index(), count - 1)
	shop.move_cursor(1)
	assert_eq(shop.get_cursor_index(), 0)


func test_blacksmith_core_craft_and_equip_for_durazno_and_cruzado_independently() -> void:
	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 1000)
	inv.add_item(LootDropConfig.CATEGORY_MATERIAL, LootDropConfig.ITEM_BRONZE_SHARD, 10)
	inv.add_item(LootDropConfig.CATEGORY_MATERIAL, LootDropConfig.ITEM_CRYSTAL_ORE, 6)

	var roster := PartyRosterCore.new()
	var smith := BlacksmithCore.new(inv, roster)

	var durazno: ClavatStatsCore = roster.get_member_stats(ProgressionCore.ROLE_DURAZNO)
	var cruzado: ClavatStatsCore = roster.get_member_stats(ProgressionCore.ROLE_CRUZADO)
	var durazno_base_atk: int = durazno.get_total_atk()
	var cruzado_base_def: int = cruzado.get_total_def()

	# Forjar Iron Gladius para Durazno
	smith.set_target_member_id(ProgressionCore.ROLE_DURAZNO)
	var res_sword: Dictionary = smith.craft_and_equip(ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS)
	assert_true(bool(res_sword.get("ok", false)))
	assert_eq(durazno.get_equipped_weapon_id(), ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS)
	assert_eq(durazno.get_total_atk(), durazno_base_atk + 8)
	assert_eq(cruzado.get_equipped_weapon_id(), ClavatEquipmentCatalog.WEAPON_BRONZE_SWORD, "El Cruzado mantiene su arma inicial")
	assert_false(smith.is_owned_by_member(ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS, ProgressionCore.ROLE_CRUZADO))

	# Cambiar a El Cruzado y forjar Mythril Shield
	assert_eq(smith.toggle_target_member(), ProgressionCore.ROLE_CRUZADO)
	var res_shield: Dictionary = smith.craft_and_equip(ClavatEquipmentCatalog.SHIELD_MYTHRIL_SHIELD)
	assert_true(bool(res_shield.get("ok", false)))
	assert_eq(cruzado.get_equipped_shield_id(), ClavatEquipmentCatalog.SHIELD_MYTHRIL_SHIELD)
	assert_eq(cruzado.get_total_def(), cruzado_base_def + 7)
	assert_eq(durazno.get_equipped_shield_id(), ClavatEquipmentCatalog.SHIELD_WOODEN_BUCKLER)

	# Verificar descuento acumulado de Guiles y materiales (120 + 200 = 320 Gil; 2 + 2 = 4 Bronce; 0 + 1 = 1 Cristal)
	assert_eq(inv.get_gil(), 680)
	assert_eq(inv.get_item_count(LootDropConfig.ITEM_BRONZE_SHARD), 6)
	assert_eq(inv.get_item_count(LootDropConfig.ITEM_CRYSTAL_ORE), 5)


func test_blacksmith_core_rejects_insufficient_gil_materials_and_already_owned() -> void:
	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 50)
	inv.add_item(LootDropConfig.CATEGORY_MATERIAL, LootDropConfig.ITEM_BRONZE_SHARD, 1)
	var roster := PartyRosterCore.new()
	var smith := BlacksmithCore.new(inv, roster)

	var fail_gil: Dictionary = smith.craft_and_equip(ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS)
	assert_false(bool(fail_gil.get("ok", false)))
	assert_eq(str(fail_gil.get("reason", "")), BlacksmithCore.REASON_INSUFFICIENT_GIL)

	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 200)
	var fail_mat: Dictionary = smith.craft_and_equip(ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS)
	assert_false(bool(fail_mat.get("ok", false)))
	assert_eq(str(fail_mat.get("reason", "")), BlacksmithCore.REASON_INSUFFICIENT_MATERIALS)
	assert_eq(inv.get_gil(), 250, "No debe descontar Guiles si faltan materiales")

	inv.add_item(LootDropConfig.CATEGORY_MATERIAL, LootDropConfig.ITEM_BRONZE_SHARD, 1)
	assert_true(bool(smith.craft_and_equip(ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS).get("ok", false)))
	var fail_dup: Dictionary = smith.craft_and_equip(ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS)
	assert_false(bool(fail_dup.get("ok", false)))
	assert_eq(str(fail_dup.get("reason", "")), BlacksmithCore.REASON_ALREADY_OWNED)


func test_blacksmith_core_equip_owned_switches_without_extra_cost() -> void:
	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 300)
	inv.add_item(LootDropConfig.CATEGORY_MATERIAL, LootDropConfig.ITEM_BRONZE_SHARD, 2)
	var roster := PartyRosterCore.new()
	var smith := BlacksmithCore.new(inv, roster)

	assert_true(bool(smith.craft_and_equip(ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS).get("ok", false)))
	var durazno: ClavatStatsCore = roster.get_member_stats(ProgressionCore.ROLE_DURAZNO)
	assert_true(durazno.equip_item(ClavatEquipmentCatalog.WEAPON_BRONZE_SWORD))
	assert_eq(durazno.get_equipped_weapon_id(), ClavatEquipmentCatalog.WEAPON_BRONZE_SWORD)

	var eq_res: Dictionary = smith.equip_owned(ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS)
	assert_true(bool(eq_res.get("ok", false)))
	assert_eq(durazno.get_equipped_weapon_id(), ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS)
	assert_eq(inv.get_gil(), 180, "Re-equipar un objeto poseído no debe cobrar Guiles")


func test_dialogue_core_hooks_open_shop_and_forge_ui_with_hud_host_helper() -> void:
	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 500)
	var roster := PartyRosterCore.new()
	var shop := ShopCore.new(inv)
	var smith := BlacksmithCore.new(inv, roster)
	var dialogue := DialogueCore.new()

	var outer_root := Node.new()
	var sub_container := SubViewportContainer.new()
	var sub_vp := SubViewport.new()
	var ui := GodotShopBlacksmithUI.new()

	outer_root.add_child(sub_container)
	sub_container.add_child(sub_vp)
	sub_vp.add_child(ui)

	ui.setup(shop, smith)
	ui.connect_dialogue_core(dialogue)

	assert_eq(ui.get_hud_layer().get_parent(), outer_root, "HudViewportHostHelper debe montar CanvasLayer fuera del SubViewport")

	var nodes: Array[Dictionary] = [
		{
			"id": "greet",
			"speaker": "MERCADER",
			"text": "¿Deseas comprar?",
			"choices": [
				{"label": "Tienda", "next_id": "", "action_id": "open_shop", "action_payload": {"shop_id": "village_shop"}},
				{"label": "Forja", "next_id": "", "action_id": "open_forge", "action_payload": {"forge_id": "village_forge"}},
			],
		}
	]

	assert_true(dialogue.start("merchant", nodes, "greet"))
	dialogue.confirm()
	assert_true(ui.is_open())
	assert_eq(ui.get_active_mode(), GodotShopBlacksmithUI.Mode.SHOP)
	ui.close()
	assert_false(ui.is_open())

	assert_true(dialogue.start("blacksmith", nodes, "greet"))
	dialogue.move_cursor(1)
	dialogue.confirm()
	assert_true(ui.is_open())
	assert_eq(ui.get_active_mode(), GodotShopBlacksmithUI.Mode.BLACKSMITH)
	ui.close()

	sub_vp.remove_child(ui)
	ui.free()
	outer_root.free()


func test_shop_blacksmith_ui_input_navigation_buy_craft_and_close() -> void:
	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 400)
	inv.add_item(LootDropConfig.CATEGORY_MATERIAL, LootDropConfig.ITEM_BRONZE_SHARD, 2)
	var roster := PartyRosterCore.new()
	var shop := ShopCore.new(inv)
	var smith := BlacksmithCore.new(inv, roster)

	var host := Node.new()
	var ui := GodotShopBlacksmithUI.new()
	host.add_child(ui)
	ui.setup(shop, smith)

	ui.open_shop()
	var key_enter := InputEventKey.new()
	key_enter.pressed = true
	key_enter.keycode = KEY_ENTER
	assert_true(ui.handle_input(key_enter), "Enter en tienda debe comprar el ítem seleccionado")
	assert_eq(inv.get_item_count(LootDropConfig.ITEM_POTION), 1)

	var key_esc := InputEventKey.new()
	key_esc.pressed = true
	key_esc.keycode = KEY_ESCAPE
	assert_true(ui.handle_input(key_esc))
	assert_false(ui.is_open())

	ui.open_forge()
	var key_q := InputEventKey.new()
	key_q.pressed = true
	key_q.keycode = KEY_Q
	assert_true(ui.handle_input(key_q), "Q en forja debe alternar personaje")
	assert_eq(smith.get_target_member_id(), ProgressionCore.ROLE_CRUZADO)
	assert_true(ui.handle_input(key_enter), "Enter en forja debe forjar y equipar para El Cruzado")
	assert_eq(roster.get_member_stats(ProgressionCore.ROLE_CRUZADO).get_equipped_weapon_id(), ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS)

	host.remove_child(ui)
	ui.free()
	host.free()
