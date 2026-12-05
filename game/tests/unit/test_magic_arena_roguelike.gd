extends GutTestLite
## Suite de pruebas unitarias para Spec 101:
## Casteo Libre Instantáneo (suelo y aire), SpellDeckTuning y MagicArenaWaveCore.

var _orbe: ProjectileSpellCard
var _fuego: ModifierSpellCard
var _triple: MulticastSpellCard


func before_each() -> void:
	_orbe = ProjectileSpellCard.new()
	_orbe.card_name = "Orbe Arcano"
	_orbe.base_damage = 15.0
	_orbe.base_speed = 18.0

	_fuego = ModifierSpellCard.new()
	_fuego.card_name = "Elemento Fuego"
	_fuego.damage_bonus = 10.0

	_triple = MulticastSpellCard.new()
	_triple.card_name = "Disparo Triple"
	_triple.cast_count = 3
	_triple.spread_angle_deg = 20.0


func test_instant_cast_mode_fires_while_running_and_jumping_without_channeling() -> void:
	var fake_input := FakePlayerInput.new()
	var fake_feedback := FakeMagicFeedback.new()
	var caster := MagicCasterCore.new(MagicSpellConfig.new(), fake_input, fake_feedback)
	caster.set_spell_deck([_orbe])
	caster.set_instant_cast_mode(true, true)

	var inv := InventoryCore.new(LootDropConfig.new())
	var targets: Array[CombatTargetCore] = []

	## En el aire (is_on_floor = false) y pulsando [Y]
	fake_input.button_y_held = true
	caster.step_magic(Vector3(1.0, 1.2, 2.0), PI * 0.5, false, false, inv, targets, 1.0 / 60.0)

	assert_false(caster.is_channeling(), "En casteo libre no debe entrar en canalización ni bloquear")
	assert_eq(fake_feedback.modular_cast_events.size(), 1, "Debe disparar al instante incluso en el aire")
	var dir: Vector3 = fake_feedback.modular_cast_events[0]["aim_direction"]
	assert_true(dir.x > 0.9, "Dispara hacia la dirección frontal de Durazno (+X para PI/2)")

	## Mantener pulsado [Y] no repite en cada frame hasta soltar y volver a pulsar
	caster.step_magic(Vector3(1.5, 1.0, 2.0), PI * 0.5, false, false, inv, targets, 1.0 / 60.0)
	assert_eq(fake_feedback.modular_cast_events.size(), 1, "Un toque dispara una vez")

	## Pulsar [A] sin arma también dispara al instante
	fake_input.button_y_held = false
	caster.step_magic(Vector3(1.5, 1.0, 2.0), 0.0, true, false, inv, targets, 1.0 / 60.0)
	fake_input.button_a_just_pressed = true
	caster.step_magic(Vector3(1.5, 0.0, 2.0), 0.0, true, false, inv, targets, 1.0 / 60.0)
	assert_eq(fake_feedback.modular_cast_events.size(), 2, "Botón [A] sin arma dispara en casteo libre")


func test_spell_deck_tuning_reorders_toggles_and_scales_properties() -> void:
	var tuning := SpellDeckTuning.new()
	tuning.set_cards([_orbe, _fuego])
	## Invertimos orden para que Fuego vaya antes que Orbe: [Fuego, Orbe]
	tuning.move_card(1, 0)
	tuning.damage_multiplier = 2.0
	tuning.multicast_bonus = 1

	var deck: Array[SpellCard] = tuning.build_effective_deck()
	var state: CastState = SpellCompiler.compile(deck)
	tuning.apply_to_cast_state(state)

	## Con multicast_bonus = 1, dispara 2 ramas de [Fuego -> Orbe] = 2 proyectiles de (15+10)*2 = 50 daño
	assert_eq(state.projectiles.size(), 2, "Multicast bonus duplica las ramas")
	assert_almost_eq(float(state.projectiles[0]["damage"]), 50.0, 0.01, "Aplica daño multiplicado x2")

	## Desactivar Fuego deja solo Orbe (daño base 15 * 2 = 30)
	tuning.set_card_enabled(0, false)
	tuning.multicast_bonus = 0
	var state2: CastState = SpellCompiler.compile(tuning.build_effective_deck())
	tuning.apply_to_cast_state(state2)
	assert_eq(state2.projectiles.size(), 1, "Sin multicast bonus dispara 1 Orbe")
	assert_almost_eq(float(state2.projectiles[0]["damage"]), 30.0, 0.01, "Fuego desactivado deja daño base * 2")


func test_magic_arena_wave_core_spawns_three_archetypes_and_advances_waves() -> void:
	var wave_core := MagicArenaWaveCore.new()
	assert_eq(wave_core.wave_state, MagicArenaWaveCore.WaveState.PREPARING, "Inicia en PREPARING")

	wave_core.start_next_wave()
	assert_eq(wave_core.wave_number, 1, "Oleada 1 activa")
	assert_eq(wave_core.wave_state, MagicArenaWaveCore.WaveState.ACTIVE, "Estado ACTIVE")

	var seen_archetypes: Dictionary = {}
	for _i in range(25):
		var spawns: Array[Dictionary] = wave_core.step(0.6, Vector3.ZERO, 10.0)
		for s in spawns:
			seen_archetypes[str(s["archetype_id"])] = true
			var p: Vector3 = s["position"]
			assert_true(absf(p.x) <= 10.0 and absf(p.z) <= 10.0, "Spawn dentro de los límites de arena")
		if wave_core.wave_state == MagicArenaWaveCore.WaveState.INTERMISSION:
			break
		wave_core.register_enemy_killed()

	assert_true(seen_archetypes.has(EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MELEE), "Aparece Goblin Guerrero")
	assert_true(seen_archetypes.has(EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MAGE), "Aparece Goblin Mago")
	assert_true(seen_archetypes.has(EnemyBestiaryCatalog.ARCHETYPE_SHIELD_SKELETON), "Aparece Esqueleto Escudero")
