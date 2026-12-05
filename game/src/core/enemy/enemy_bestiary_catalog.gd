class_name EnemyBestiaryCatalog
extends RefCounted
## Catálogo puro de arquetipos de enemigos de mazmorra (Bestiario PoC).
## Define estadísticas base, recompensas de XP, tablas de botín y presets de IA sobre EnemyAICore.

const ARCHETYPE_GOBLIN_MELEE: String = "GOBLIN_MELEE"
const ARCHETYPE_GOBLIN_MAGE: String = "GOBLIN_MAGE"
const ARCHETYPE_SHIELD_SKELETON: String = "SHIELD_SKELETON"


static func get_archetype_ids() -> Array[String]:
	return [
		ARCHETYPE_GOBLIN_MELEE,
		ARCHETYPE_GOBLIN_MAGE,
		ARCHETYPE_SHIELD_SKELETON,
	]


static func has_archetype(archetype_id: String) -> bool:
	return archetype_id in get_archetype_ids()


static func get_archetype_data(archetype_id: String) -> Dictionary:
	match archetype_id:
		ARCHETYPE_GOBLIN_MAGE:
			return {
				"archetype_id": ARCHETYPE_GOBLIN_MAGE,
				"display_name": "Goblin Mago",
				"max_hp": 45,
				"defense": 1,
				"xp_reward": 35,
				"knockback_multiplier": 1.15,
				"model_kind": "ORC",
				"tint_color": Color(0.62, 0.48, 1.0, 1.0),
				"scale": 1.08,
				"surface_material": "flesh",
				"gil_drop": 30,
			}
		ARCHETYPE_SHIELD_SKELETON:
			return {
				"archetype_id": ARCHETYPE_SHIELD_SKELETON,
				"display_name": "Esqueleto Escudero",
				"max_hp": 95,
				"defense": 6,
				"xp_reward": 45,
				"knockback_multiplier": 0.45,
				"model_kind": "SKELETON_WARRIOR",
				"tint_color": Color(0.88, 0.92, 1.0, 1.0),
				"scale": 1.18,
				"surface_material": "bone",
				"gil_drop": 40,
			}
		ARCHETYPE_GOBLIN_MELEE, _:
			return {
				"archetype_id": ARCHETYPE_GOBLIN_MELEE,
				"display_name": "Goblin Guerrero",
				"max_hp": 60,
				"defense": 2,
				"xp_reward": 25,
				"knockback_multiplier": 1.0,
				"model_kind": "ORC",
				"tint_color": Color(1.0, 1.0, 1.0, 1.0),
				"scale": 1.15,
				"surface_material": "flesh",
				"gil_drop": 20,
			}


static func build_ai_config(archetype_id: String) -> EnemyAIConfig:
	var cfg := EnemyAIConfig.new()
	match archetype_id:
		ARCHETYPE_GOBLIN_MAGE:
			cfg.aggro_radius = 9.5
			cfg.leash_radius = 15.0
			cfg.attack_range = 1.6
			cfg.move_speed_mps = 2.4
			cfg.turn_speed_rad = 9.0
			cfg.windup_sec = 0.60
			cfg.attack_duration_sec = 0.25
			cfg.attack_lunge_speed_mps = 2.0
			cfg.attack_cooldown_sec = 1.35
			cfg.attack_reach = 1.3
			cfg.attack_hitbox_radius = 1.1
			cfg.attack_damage = 6
			cfg.knockback_speed_mps = 6.5
			cfg.tail_sweep_radius = 1.4
			cfg.tail_sweep_damage = 6
			cfg.ranged_attack_max_dist = 8.5
			cfg.ranged_cooldown_sec = 2.8
			cfg.projectile_speed_mps = 8.5
			cfg.ranged_damage = 14
			cfg.ranged_knockback_mps = 7.5
		ARCHETYPE_SHIELD_SKELETON:
			cfg.aggro_radius = 6.5
			cfg.leash_radius = 12.5
			cfg.attack_range = 2.2
			cfg.move_speed_mps = 2.1
			cfg.turn_speed_rad = 6.5
			cfg.windup_sec = 0.70
			cfg.attack_duration_sec = 0.32
			cfg.attack_lunge_speed_mps = 4.2
			cfg.attack_cooldown_sec = 1.25
			cfg.attack_reach = 1.7
			cfg.attack_hitbox_radius = 1.45
			cfg.attack_damage = 15
			cfg.knockback_speed_mps = 9.5
			cfg.tail_sweep_radius = 2.2
			cfg.tail_sweep_damage = 12
			cfg.tail_sweep_knockback_mps = 10.5
			cfg.ranged_attack_max_dist = 0.0
			cfg.ranged_damage = 0
		ARCHETYPE_GOBLIN_MELEE, _:
			cfg.aggro_radius = 7.5
			cfg.leash_radius = 13.0
			cfg.attack_range = 2.0
			cfg.move_speed_mps = 3.2
			cfg.turn_speed_rad = 8.5
			cfg.windup_sec = 0.48
			cfg.attack_duration_sec = 0.28
			cfg.attack_lunge_speed_mps = 5.2
			cfg.attack_cooldown_sec = 1.0
			cfg.attack_reach = 1.5
			cfg.attack_hitbox_radius = 1.3
			cfg.attack_damage = 10
			cfg.knockback_speed_mps = 8.0
			cfg.tail_sweep_radius = 1.6
			cfg.tail_sweep_damage = 8
			cfg.ranged_attack_max_dist = 0.0
			cfg.ranged_damage = 0
	return cfg


static func create_ai_core(
	archetype_id: String,
	spawn_position: Vector3 = Vector3.ZERO,
	initial_facing_rad: float = 0.0
) -> EnemyAICore:
	var cfg: EnemyAIConfig = build_ai_config(archetype_id)
	return EnemyAICore.new(cfg, spawn_position, initial_facing_rad)


static func build_horde_ai_config(archetype_id: String) -> EnemyAIConfig:
	var cfg: EnemyAIConfig = build_ai_config(archetype_id)
	cfg.aggro_radius = 999.0
	cfg.leash_radius = 999.0
	cfg.windup_sec = clampf(cfg.windup_sec * 0.45, 0.18, 0.35)
	cfg.attack_cooldown_sec = clampf(cfg.attack_cooldown_sec * 0.65, 0.45, 0.95)
	cfg.move_speed_mps = cfg.move_speed_mps * 1.25
	cfg.turn_speed_rad = 12.0
	return cfg


static func create_horde_ai_core(
	archetype_id: String,
	spawn_position: Vector3 = Vector3.ZERO,
	initial_facing_rad: float = 0.0
) -> EnemyAICore:
	var cfg: EnemyAIConfig = build_horde_ai_config(archetype_id)
	return EnemyAICore.new(cfg, spawn_position, initial_facing_rad)


static func create_combat_target(
	archetype_id: String,
	target_id: String,
	spawn_position: Vector3 = Vector3.ZERO,
	respawn_seconds: float = 3.0
) -> CombatTargetCore:
	var data: Dictionary = get_archetype_data(archetype_id)
	var target := CombatTargetCore.new(
		target_id,
		str(data.get("display_name", "Goblin Guerrero")),
		int(data.get("max_hp", 60)),
		int(data.get("defense", 2)),
		false,
		spawn_position,
		respawn_seconds,
		int(data.get("xp_reward", 25))
	)
	target.set_knockback_multiplier(float(data.get("knockback_multiplier", 1.0)))
	target.set_surface_material(str(data.get("surface_material", "flesh")))
	return target


static func get_loot_entries(archetype_id: String, cycle: int = 0) -> Array[Dictionary]:
	var data: Dictionary = get_archetype_data(archetype_id)
	var gil_amount: int = int(data.get("gil_drop", 20))

	match archetype_id:
		ARCHETYPE_GOBLIN_MAGE:
			var mage_magicites: Array[Dictionary] = [
				{"id": LootDropConfig.ITEM_MAGICITE_PYRA, "name": "Fire Magicite"},
				{"id": LootDropConfig.ITEM_MAGICITE_CRIO, "name": "Blizzard Magicite"},
				{"id": LootDropConfig.ITEM_MAGICITE_FULGOR, "name": "Thunder Magicite"},
			]
			var mag: Dictionary = mage_magicites[maxi(0, cycle) % mage_magicites.size()]
			return [
				{
					"category": LootDropConfig.CATEGORY_GIL,
					"item_id": LootDropConfig.ITEM_GIL,
					"display_name": "Gil",
					"amount": gil_amount,
				},
				{
					"category": LootDropConfig.CATEGORY_MAGICITE,
					"item_id": str(mag["id"]),
					"display_name": str(mag["name"]),
					"amount": 1,
				},
			]
		ARCHETYPE_SHIELD_SKELETON:
			var second_drop: Dictionary = (
				{
					"category": LootDropConfig.CATEGORY_MATERIAL,
					"item_id": LootDropConfig.ITEM_CRYSTAL_ORE,
					"display_name": "Crystal Ore",
					"amount": 1,
				}
				if (cycle % 2 == 0)
				else {
					"category": LootDropConfig.CATEGORY_CONSUMABLE,
					"item_id": LootDropConfig.ITEM_POTION,
					"display_name": "Potion",
					"amount": 1,
				}
			)
			return [
				{
					"category": LootDropConfig.CATEGORY_GIL,
					"item_id": LootDropConfig.ITEM_GIL,
					"display_name": "Gil",
					"amount": gil_amount,
				},
				second_drop,
			]
		ARCHETYPE_GOBLIN_MELEE, _:
			var melee_bonus: Dictionary = (
				{
					"category": LootDropConfig.CATEGORY_MATERIAL,
					"item_id": LootDropConfig.ITEM_BRONZE_SHARD,
					"display_name": "Bronze Shard",
					"amount": 1,
				}
				if (cycle % 2 == 0)
				else {
					"category": LootDropConfig.CATEGORY_CONSUMABLE,
					"item_id": LootDropConfig.ITEM_POTION,
					"display_name": "Potion",
					"amount": 1,
				}
			)
			return [
				{
					"category": LootDropConfig.CATEGORY_GIL,
					"item_id": LootDropConfig.ITEM_GIL,
					"display_name": "Gil",
					"amount": gil_amount,
				},
				melee_bonus,
			]
