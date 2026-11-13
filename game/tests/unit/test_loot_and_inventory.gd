extends GutTestLite
## Suite de pruebas unitarias para LootDropConfig, InventoryCore, LootDropEntityCore,
## LootSystemCore y GodotCombatArenaAdapter (RN-01 a RN-05 de 06-loot-drops-and-inventory-core).

var _config: LootDropConfig
var _inventory: InventoryCore
var _fake_loot_feedback: FakeLootFeedback
var _loot_system: LootSystemCore
var _tick_60hz: float = 1.0 / 60.0


func before_each() -> void:
	_config = LootDropConfig.new()
	_inventory = InventoryCore.new(_config)
	_fake_loot_feedback = FakeLootFeedback.new()
	_loot_system = LootSystemCore.new(_config, _fake_loot_feedback)


func test_loot_drop_parabola_bounces_on_ground_and_becomes_pickup_ready() -> void:
	## RN-02 / Escenario 1: Parábola FX32, rebote en ground_y y activación de is_pickup_ready
	var drop := _loot_system.spawn_drop(
		LootDropConfig.CATEGORY_MAGICITE,
		LootDropConfig.ITEM_MAGICITE_FIRE,
		"Fire Magicite",
		1,
		Vector3(0.0, 0.0, 0.0),
		0.0,
		0.0
	)

	assert_false(drop.is_pickup_ready(), "Recién expulsado en el aire aún no está listo para recoger")
	var start_y: float = drop.get_position().y
	drop.step_drop(_tick_60hz, _config)
	assert_true(drop.get_position().y > start_y, "En el primer tick el impulso vertical eleva el drop")

	## Avanzar hasta que toque el suelo por primera vez y rebote
	var steps: int = 0
	while not drop.is_pickup_ready() and steps < 180:
		drop.step_drop(_tick_60hz, _config)
		steps += 1

	assert_true(drop.is_pickup_ready(), "Tras el primer rebote contra ground_y activa is_pickup_ready")
	assert_eq(drop.get_bounce_count(), 1, "Registra el primer rebote")
	assert_true(drop.get_velocity().y > 0.0, "El primer rebote invierte la velocidad vertical hacia arriba")

	## Avanzar hasta que termine todos sus rebotes y repose en ground_y
	for _i in range(180):
		drop.step_drop(_tick_60hz, _config)

	assert_true(drop.is_settled(), "Al agotar los rebotes queda estacionario en el suelo")
	assert_almost_eq(drop.get_position().y, 0.0, 0.001, "Reposa exactamente en ground_y = 0.0")


func test_magnet_pulls_ready_drop_and_transfers_to_inventory_automatically() -> void:
	## RN-03 / Escenario 2: Imán de proximidad y recolección automática en InventoryCore
	var gil_drop := _loot_system.spawn_drop(
		LootDropConfig.CATEGORY_GIL,
		LootDropConfig.ITEM_GIL,
		"Gil",
		25,
		Vector3(0.0, 0.0, 0.0),
		0.0,
		0.0
	)
	var mag_drop := _loot_system.spawn_drop(
		LootDropConfig.CATEGORY_MAGICITE,
		LootDropConfig.ITEM_MAGICITE_FIRE,
		"Fire Magicite",
		1,
		Vector3(0.0, 0.0, 0.0),
		PI * 0.5,
		0.0
	)

	## Dejar que ambos drops reboten mientras el jugador está lejos
	var far_player_pos := Vector3(10.0, 0.0, 10.0)
	for _i in range(120):
		_loot_system.step_loot_and_pickups(far_player_pos, _inventory, _tick_60hz)

	assert_true(gil_drop.is_pickup_ready() and mag_drop.is_pickup_ready(), "Ambos drops están listos en el suelo")
	assert_eq(_inventory.get_gil(), 0, "El jugador lejos aún no ha recogido Guiles")

	## Acercar al jugador dentro del radio de imán y recolección
	var near_player_pos := gil_drop.get_position() + Vector3(1.1, 0.0, 0.0)
	var initial_dist: float = near_player_pos.distance_to(gil_drop.get_position())
	_loot_system.step_loot_and_pickups(near_player_pos, _inventory, _tick_60hz)
	var after_magnet_dist: float = near_player_pos.distance_to(gil_drop.get_position())
	assert_true(after_magnet_dist < initial_dist, "El imán acerca el drop hacia la posición del jugador")

	## Seguir avanzando con el jugador cerca hasta recolectar ambos
	for _i in range(40):
		_loot_system.step_loot_and_pickups(Vector3(0.5, 0.0, 0.5), _inventory, _tick_60hz)

	assert_eq(_inventory.get_gil(), 25, "Debe haber sumado 25 Gil al inventario")
	assert_eq(_inventory.get_magicite_count(LootDropConfig.ITEM_MAGICITE_FIRE), 1, "Debe haber sumado 1 Fire Magicite")
	assert_eq(_loot_system.get_active_drops().size(), 0, "Los drops recolectados se retiran del suelo")
	assert_eq(_fake_loot_feedback.collected_events.size(), 2, "Emite 2 eventos on_loot_collected")


func test_magicite_bag_capacity_limit_leaves_excess_magicite_on_ground_while_picking_up_gil() -> void:
	## RN-01 y RN-03 / Escenario 3: Bolsa de Magicite llena (10/10) deja Magicite extra en el suelo pero recoge Gil
	var added_full: bool = _inventory.add_item(
		LootDropConfig.CATEGORY_MAGICITE,
		LootDropConfig.ITEM_MAGICITE_CURE,
		_config.max_magicite_capacity
	)
	assert_true(added_full, "Permite llenar la bolsa de Magicite hasta su capacidad máxima (10)")
	assert_eq(_inventory.get_total_magicite_count(), 10, "Bolsa en 10/10")

	var extra_mag := _loot_system.spawn_drop(
		LootDropConfig.CATEGORY_MAGICITE,
		LootDropConfig.ITEM_MAGICITE_THUNDER,
		"Thunder Magicite",
		1,
		Vector3(0.0, 0.0, 0.0),
		0.0,
		0.0
	)
	var gil_drop := _loot_system.spawn_drop(
		LootDropConfig.CATEGORY_GIL,
		LootDropConfig.ITEM_GIL,
		"Gil",
		15,
		Vector3(0.0, 0.0, 0.0),
		0.0,
		0.0
	)

	## Avanzar con el jugador encima del punto de caída
	for _i in range(120):
		_loot_system.step_loot_and_pickups( extra_mag.get_position(), _inventory, _tick_60hz)

	assert_eq(_inventory.get_gil(), 15, "La moneda de 15 Gil sí se recoge aunque la bolsa de Magicite esté llena")
	assert_false(extra_mag.is_collected(), "La esfera extra de Thunder Magicite NO se destruye ni se recoge")
	assert_eq(_loot_system.get_active_drops().size(), 1, "La esfera de Magicite permanece en el suelo esperando espacio")


func test_defeating_goblin_or_opening_chest_spawns_radial_loot_burst() -> void:
	## RN-04 / Escenario 4: Derrotar Goblin o abrir Cofre genera ráfaga radial de 3 ítems
	var chest_drops := _loot_system.spawn_loot_burst_for_source("treasure_chest_center", Vector3(-2.2, 0.0, 3.4), 0.0)
	assert_eq(chest_drops.size(), 3, "Abrir el Cofre de Tesoro expulsa 3 drops garantizados")

	var goblin_drops := _loot_system.spawn_loot_burst_for_source("goblin_left", Vector3(-2.6, 0.0, 1.5), 0.0)
	assert_eq(goblin_drops.size(), 3, "Derrotar un Goblin expulsa 3 drops")
	assert_eq(_loot_system.get_active_drops().size(), 6, "Hay 6 drops activos en total")


func test_inventory_rejects_invalid_amounts_and_respects_99_stack_cap() -> void:
	## Casos borde: Cantidades <= 0 y tope de 99 unidades en Materiales y Pociones
	assert_false(_inventory.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 0), "Rechaza cantidad 0")
	assert_false(_inventory.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, -10), "Rechaza cantidad negativa")

	assert_true(_inventory.add_item(LootDropConfig.CATEGORY_CONSUMABLE, LootDropConfig.ITEM_POTION, 99), "Permite 99 pociones")
	assert_false(_inventory.add_item(LootDropConfig.CATEGORY_CONSUMABLE, LootDropConfig.ITEM_POTION, 1), "Bloquea superar el tope de 99")


func test_combat_arena_adapter_renders_chest_and_loot_meshes_safely_in_headless() -> void:
	## RN-05: Integración visual en GodotCombatArenaAdapter al abrir el cofre y recolectar
	var arena_root := Node3D.new()
	var layout_cfg := ArenaLayoutConfig.new()
	var adapter := GodotCombatArenaAdapter.new(arena_root, layout_cfg)
	var loot_sys := LootSystemCore.new(_config, adapter.get_loot_feedback_port())
	adapter.set_loot_system(loot_sys)

	## Simular apertura del cofre
	adapter.on_target_defeated("treasure_chest_center", Vector3(-2.2, 0.0, 3.4))
	adapter.sync_visuals(_tick_60hz)
	assert_eq(adapter.get_active_drop_view_count(), 3, "Debe instanciar las 3 vistas 3D de los drops del cofre")

	## Avanzar rebotes y recolectar con el jugador
	for _i in range(120):
		loot_sys.step_loot_and_pickups(Vector3(-2.2, 0.0, 3.4), _inventory, _tick_60hz, layout_cfg)
	adapter.sync_visuals(_tick_60hz)

	assert_eq(adapter.get_active_drop_view_count(), 0, "Tras recolectar todos los drops del cofre se limpian sus nodos 3D")
	assert_true(_inventory.get_gil() >= 50, "El inventario recibió los 50 Gil del cofre")

	arena_root.free()
