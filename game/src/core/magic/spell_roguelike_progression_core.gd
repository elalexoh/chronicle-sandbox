class_name SpellRoguelikeProgressionCore
extends RefCounted
## Progresión pura estilo Vampire Survivors / Roguelike para la Arena Mágica:
## acumula XP / Fragmentos de Hechizo, sube de nivel y ofrece 1 de 3 mejoras aleatorias.

var level: int = 1
var current_xp: int = 0
var xp_to_next_level: int = 60
var spell_shards: int = 0
var magnet_radius: float = 4.5
var pending_level_ups: int = 0


func reset() -> void:
	level = 1
	current_xp = 0
	xp_to_next_level = 60
	spell_shards = 0
	magnet_radius = 4.5
	pending_level_ups = 0


func add_xp(amount: int) -> bool:
	if amount <= 0:
		return false
	current_xp += amount
	spell_shards += maxi(1, amount / 5)
	var leveled_up: bool = false
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		level += 1
		xp_to_next_level = int(roundf(float(xp_to_next_level) * 1.35))
		pending_level_ups += 1
		leveled_up = true
	return leveled_up


func consume_pending_level_up() -> void:
	pending_level_ups = maxi(0, pending_level_ups - 1)


func get_xp_ratio() -> float:
	if xp_to_next_level <= 0:
		return 1.0
	return clampf(float(current_xp) / float(xp_to_next_level), 0.0, 1.0)


func generate_three_upgrade_choices() -> Array[Dictionary]:
	var pool: Array[Dictionary] = [
		{
			"id": "dmg_up",
			"title": "+25% Daño Mágico",
			"desc": "Multiplica el daño de todos tus proyectiles.",
		},
		{
			"id": "multicast_up",
			"title": "+1 Multicast",
			"desc": "Añade una rama adicional en abanico a tu mazo.",
		},
		{
			"id": "spread_tight",
			"title": "Disparo Concentrado",
			"desc": "Reduce la dispersión en un 20% y aumenta +15% el daño.",
		},
		{
			"id": "magnet_up",
			"title": "+2.0m Radio de Imán",
			"desc": "Atrae Fragmentos de XP desde mucho más lejos.",
		},
		{
			"id": "add_fire",
			"title": "Imbuir Elemento Fuego",
			"desc": "Añade una carta de Elemento Fuego al inicio de tu mazo.",
		},
		{
			"id": "add_homing",
			"title": "Imbuir Rastreador",
			"desc": "Añade una carta Rastreador (Homing) a tu mazo.",
		},
	]
	pool.shuffle()
	var choices: Array[Dictionary] = []
	for i in range(mini(3, pool.size())):
		choices.append(pool[i])
	return choices


func apply_upgrade_choice(choice_id: String, tuning: SpellDeckTuning) -> void:
	match choice_id:
		"dmg_up":
			if tuning != null:
				tuning.damage_multiplier += 0.25
		"multicast_up":
			if tuning != null:
				tuning.multicast_bonus = mini(5, tuning.multicast_bonus + 1)
		"spread_tight":
			if tuning != null:
				tuning.spread_multiplier = maxf(0.25, tuning.spread_multiplier - 0.20)
				tuning.damage_multiplier += 0.15
		"magnet_up":
			magnet_radius = minf(14.0, magnet_radius + 2.0)
		"add_fire":
			if tuning != null and ResourceLoader.exists("res://assets/resources/magic_cards/elemento_fuego.tres"):
				var fire_card := load("res://assets/resources/magic_cards/elemento_fuego.tres") as SpellCard
				if fire_card != null:
					var cards: Array[SpellCard] = tuning.get_cards().duplicate()
					cards.insert(0, fire_card)
					tuning.set_cards(cards)
		"add_homing":
			if tuning != null and ResourceLoader.exists("res://assets/resources/magic_cards/rastreador_homing.tres"):
				var homing_card := load("res://assets/resources/magic_cards/rastreador_homing.tres") as SpellCard
				if homing_card != null:
					var cards: Array[SpellCard] = tuning.get_cards().duplicate()
					cards.insert(0, homing_card)
					tuning.set_cards(cards)
