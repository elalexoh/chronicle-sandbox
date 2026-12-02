class_name LootSystemCore
extends RefCounted
## Orquestador puro del sistema de botín físico en el suelo (Loot System).
## Genera ráfagas de botín al derrotar monstruos o abrir cofres, simula el rebote e imán
## a 60 Hz y transfiere automáticamente los objetos recolectados a InventoryCore.

var _config: LootDropConfig
var _feedback_port: LootFeedbackPort
var _active_drops: Array[LootDropEntityCore] = []
var _next_drop_id: int = 1
var _burst_counter: int = 0


func _init(config: LootDropConfig = null, feedback_port: LootFeedbackPort = null) -> void:
	_config = config if config != null else LootDropConfig.new()
	_feedback_port = feedback_port


func clear_active_drops() -> void:
	_active_drops.clear()


func spawn_drop(
	category: String,
	item_id: String,
	display_name: String,
	amount: int,
	origin_pos: Vector3,
	launch_angle_rad: float,
	ground_y: float = 0.0
) -> LootDropEntityCore:
	var drop := LootDropEntityCore.new(
		_next_drop_id,
		category,
		item_id,
		display_name,
		amount,
		origin_pos,
		launch_angle_rad,
		ground_y,
		_config
	)
	_next_drop_id += 1
	_active_drops.append(drop)

	if _feedback_port != null:
		_feedback_port.on_loot_spawned(
			drop.get_drop_id(),
			drop.get_category(),
			drop.get_item_id(),
			drop.get_display_name(),
			drop.get_amount(),
			drop.get_position()
		)
	return drop


func spawn_loot_burst_for_source(
	source_id: String,
	origin_pos: Vector3,
	ground_y: float = 0.0
) -> Array[LootDropEntityCore]:
	var spawned: Array[LootDropEntityCore] = []
	_burst_counter += 1

	var entries: Array[Dictionary] = _build_loot_entries_for_source(source_id, _burst_counter)
	var total: int = entries.size()
	for idx in range(total):
		var entry: Dictionary = entries[idx]
		var angle_rad: float = (TAU * float(idx) / float(maxi(1, total))) + (float(_burst_counter) * 0.45)
		var drop := spawn_drop(
			str(entry.get("category", LootDropConfig.CATEGORY_GIL)),
			str(entry.get("item_id", LootDropConfig.ITEM_GIL)),
			str(entry.get("display_name", "Gil")),
			int(entry.get("amount", 1)),
			origin_pos,
			angle_rad,
			ground_y
		)
		spawned.append(drop)

	return spawned


func step_loot_and_pickups(
	player_pos: Vector3,
	inventory: InventoryCore,
	delta: float,
	arena_config: ArenaLayoutConfig = null
) -> int:
	if _config == null or delta <= 0.0:
		return 0

	var collected_count: int = 0
	var remaining: Array[LootDropEntityCore] = []

	for drop in _active_drops:
		if drop == null or drop.is_collected():
			continue

		drop.step_drop(delta, _config, arena_config)

		if drop.is_pickup_ready() and inventory != null:
			var can_pick: bool = inventory.can_add_item(
				drop.get_category(),
				drop.get_item_id(),
				drop.get_amount()
			)
			if can_pick:
				var drop_pos: Vector3 = drop.get_position()
				var horiz_dist: float = Vector2(player_pos.x - drop_pos.x, player_pos.z - drop_pos.z).length()

				if horiz_dist <= _config.magnet_radius:
					drop.move_toward_player(player_pos, _config.magnet_speed_mps, delta)
					drop_pos = drop.get_position()
					horiz_dist = Vector2(player_pos.x - drop_pos.x, player_pos.z - drop_pos.z).length()

				if horiz_dist <= _config.pickup_radius and absf(player_pos.y - drop_pos.y) <= 1.6:
					if inventory.add_item(drop.get_category(), drop.get_item_id(), drop.get_amount()):
						drop.mark_collected()
						collected_count += 1
						if _feedback_port != null:
							_feedback_port.on_loot_collected(
								drop.get_drop_id(),
								drop.get_category(),
								drop.get_item_id(),
								drop.get_display_name(),
								drop.get_amount(),
								drop_pos
							)
						continue

		remaining.append(drop)

	_active_drops = remaining
	return collected_count


func get_active_drops() -> Array[LootDropEntityCore]:
	return _active_drops


func _build_loot_entries_for_source(source_id: String, cycle: int) -> Array[Dictionary]:
	if EnemyBestiaryCatalog.has_archetype(source_id):
		return EnemyBestiaryCatalog.get_loot_entries(source_id, cycle)

	var magicite_pool: Array[Dictionary] = [
		{"id": LootDropConfig.ITEM_MAGICITE_FIRE, "name": "Fire Magicite"},
		{"id": LootDropConfig.ITEM_MAGICITE_BLIZZARD, "name": "Blizzard Magicite"},
		{"id": LootDropConfig.ITEM_MAGICITE_THUNDER, "name": "Thunder Magicite"},
		{"id": LootDropConfig.ITEM_MAGICITE_CURE, "name": "Cure Magicite"}
	]
	var chosen_mag: Dictionary = magicite_pool[cycle % magicite_pool.size()]

	if source_id.begins_with("treasure_chest"):
		return [
			{
				"category": LootDropConfig.CATEGORY_GIL,
				"item_id": LootDropConfig.ITEM_GIL,
				"display_name": "Gil",
				"amount": 50
			},
			{
				"category": LootDropConfig.CATEGORY_MAGICITE,
				"item_id": str(chosen_mag["id"]),
				"display_name": str(chosen_mag["name"]),
				"amount": 1
			},
			{
				"category": LootDropConfig.CATEGORY_MATERIAL,
				"item_id": LootDropConfig.ITEM_CRYSTAL_ORE,
				"display_name": "Crystal Ore",
				"amount": 1
			}
		]

	var second_item: Dictionary = (
		{
			"category": LootDropConfig.CATEGORY_CONSUMABLE,
			"item_id": LootDropConfig.ITEM_POTION,
			"display_name": "Potion",
			"amount": 1
		}
		if (cycle % 2 == 0)
		else {
			"category": LootDropConfig.CATEGORY_MATERIAL,
			"item_id": LootDropConfig.ITEM_BRONZE_SHARD,
			"display_name": "Bronze Shard",
			"amount": 1
		}
	)

	return [
		{
			"category": LootDropConfig.CATEGORY_GIL,
			"item_id": LootDropConfig.ITEM_GIL,
			"display_name": "Gil",
			"amount": 25
		},
		{
			"category": LootDropConfig.CATEGORY_MAGICITE,
			"item_id": str(chosen_mag["id"]),
			"display_name": str(chosen_mag["name"]),
			"amount": 1
		},
		second_item
	]


func spawn_boss_loot_burst(world_pos: Vector3, gil_amount: int, magicite_count: int) -> void:
	if gil_amount > 0:
		spawn_drop(
			LootDropConfig.CATEGORY_GIL,
			LootDropConfig.ITEM_GIL,
			"Gil",
			gil_amount,
			world_pos,
			0.0,
			world_pos.y
		)
	for i in range(maxi(0, magicite_count)):
		var angle_rad: float = TAU * float(i + 1) / float(maxi(1, magicite_count + 1))
		spawn_drop(
			LootDropConfig.CATEGORY_MAGICITE,
			LootDropConfig.ITEM_MAGICITE_FIRE,
			"Fire Magicite",
			1,
			world_pos,
			angle_rad,
			world_pos.y
		)
