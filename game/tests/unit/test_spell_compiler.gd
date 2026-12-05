extends GutTestLite
## Suite de pruebas unitarias para SpellCard, CastState, SpellCompiler
## y su integración con MagicCasterCore (spec 100-modular-spell-compiler).

var _orbe: ProjectileSpellCard
var _esfera: ProjectileSpellCard
var _fuego: ModifierSpellCard
var _homing: ModifierSpellCard
var _triple: MulticastSpellCard
var _trigger: TriggerSpellCard


func before_each() -> void:
	_orbe = ProjectileSpellCard.new()
	_orbe.card_name = "Orbe Arcano"
	_orbe.base_damage = 15.0
	_orbe.base_speed = 18.0
	_orbe.base_lifetime = 2.0
	_orbe.base_gravity_scale = 0.0
	_orbe.mana_cost = 10.0
	_orbe.cast_delay = 0.15

	_esfera = ProjectileSpellCard.new()
	_esfera.card_name = "Esfera Pesada"
	_esfera.base_damage = 35.0
	_esfera.base_speed = 9.0
	_esfera.base_lifetime = 3.0
	_esfera.base_gravity_scale = 1.0
	_esfera.mana_cost = 22.0
	_esfera.cast_delay = 0.35

	_fuego = ModifierSpellCard.new()
	_fuego.card_name = "Elemento Fuego"
	_fuego.damage_bonus = 12.0
	_fuego.apply_color_tint = true
	_fuego.tint_color = Color(1.0, 0.35, 0.08, 1.0)
	_fuego.mana_cost = 8.0
	_fuego.cast_delay = 0.05

	_homing = ModifierSpellCard.new()
	_homing.card_name = "Rastreador (Homing)"
	_homing.homing_bonus = 6.5
	_homing.mana_cost = 12.0
	_homing.cast_delay = 0.1

	_triple = MulticastSpellCard.new()
	_triple.card_name = "Disparo Triple"
	_triple.cast_count = 3
	_triple.spread_angle_deg = 24.0
	_triple.mana_cost = 15.0
	_triple.cast_delay = 0.1

	_trigger = TriggerSpellCard.new()
	_trigger.card_name = "Disparador al Impactar"
	_trigger.mana_cost = 10.0
	_trigger.cast_delay = 0.05


func test_empty_deck_returns_empty_cast_state() -> void:
	var deck: Array[SpellCard] = []
	var result: CastState = SpellCompiler.compile(deck)
	assert_not_null(result, "El compilador siempre retorna un CastState válido")
	assert_eq(result.projectiles.size(), 0, "Un mazo vacío no genera proyectiles")
	assert_almost_eq(result.total_mana_cost, 0.0, 0.001, "Costo de maná en 0 para mazo vacío")


func test_modifier_inherited_across_multicast_branches() -> void:
	## Escenario 1: [Elemento Fuego, Disparo Triple, Orbe, Orbe, Orbe]
	var deck: Array[SpellCard] = [_fuego, _triple, _orbe, _orbe, _orbe]
	var result: CastState = SpellCompiler.compile(deck)

	assert_eq(result.projectiles.size(), 3, "Disparo Triple debe generar 3 proyectiles")
	assert_almost_eq(result.total_mana_cost, 8.0 + 15.0 + 30.0, 0.01, "Acumula mana_cost total")
	assert_almost_eq(result.total_cast_delay, 0.05 + 0.1 + 0.45, 0.01, "Acumula cast_delay total")

	var expected_angles: Array[float] = [-12.0, 0.0, 12.0]
	for i in range(3):
		var proj: Dictionary = result.projectiles[i]
		assert_eq(str(proj["card_name"]), "Orbe Arcano", "Cada rama dispara Orbe Arcano")
		assert_almost_eq(float(proj["damage"]), 27.0, 0.01, "Todas las ramas heredan +12 daño de Fuego")
		assert_eq(proj["color"], _fuego.tint_color, "Todas las ramas heredan el tinte de Fuego")
		assert_almost_eq(float(proj["angle_offset_deg"]), expected_angles[i], 0.01, "Dispersión angular simétrica")


func test_multicast_with_insufficient_cards_fires_available_only() -> void:
	## Multicast de 3 con solo 1 carta disponible al final del mazo (sin wrap-around)
	var deck: Array[SpellCard] = [_triple, _orbe]
	var result: CastState = SpellCompiler.compile(deck)

	assert_eq(result.projectiles.size(), 1, "Debe disparar solo la carta disponible sin fallar")
	assert_almost_eq(float(result.projectiles[0]["angle_offset_deg"]), 0.0, 0.01, "Un único proyectil va al centro")


func test_trigger_attaches_on_hit_state_and_supports_nested_triggers() -> void:
	## Escenario 2: [Disparador, Orbe, Elemento Fuego, Esfera]
	var deck: Array[SpellCard] = [_trigger, _orbe, _fuego, _esfera]
	var result: CastState = SpellCompiler.compile(deck)

	assert_eq(result.projectiles.size(), 1, "Solo el proyectil portador se lanza inicialmente")
	var carrier: Dictionary = result.projectiles[0]
	assert_eq(str(carrier["card_name"]), "Orbe Arcano", "El portador es Orbe Arcano")
	assert_almost_eq(float(carrier["damage"]), 15.0, 0.01, "El portador no recibe el Fuego del payload")

	var payload: CastState = carrier["on_hit_state"] as CastState
	assert_not_null(payload, "El portador debe tener on_hit_state compilado")
	assert_eq(payload.projectiles.size(), 1, "El payload contiene 1 Esfera Pesada")
	assert_eq(str(payload.projectiles[0]["card_name"]), "Esfera Pesada", "Payload es Esfera Pesada")
	assert_almost_eq(float(payload.projectiles[0]["damage"]), 47.0, 0.01, "Payload hereda +12 de Fuego (35+12)")
	assert_true(float(payload.projectiles[0]["gravity_scale"]) > 0.5, "Esfera Pesada conserva gravedad")

	## Trigger anidado: [Trigger, Orbe, Trigger, Orbe, Esfera]
	var nested_deck: Array[SpellCard] = [_trigger, _orbe, _trigger, _orbe, _esfera]
	var nested_result: CastState = SpellCompiler.compile(nested_deck)
	assert_eq(nested_result.projectiles.size(), 1, "Un portador raíz")
	var mid_payload: CastState = nested_result.projectiles[0]["on_hit_state"] as CastState
	assert_not_null(mid_payload, "Primer nivel de trigger existe")
	var leaf_payload: CastState = mid_payload.projectiles[0]["on_hit_state"] as CastState
	assert_not_null(leaf_payload, "Segundo nivel de trigger anidado existe")
	assert_eq(str(leaf_payload.projectiles[0]["card_name"]), "Esfera Pesada", "El nivel final lanza Esfera Pesada")


func test_modifier_inside_multicast_branch_does_not_leak() -> void:
	## [Disparo Triple, Elemento Fuego, Orbe, Orbe] -> Rama 1 tiene Fuego, Rama 2 no
	var deck: Array[SpellCard] = [_triple, _fuego, _orbe, _orbe]
	var result: CastState = SpellCompiler.compile(deck)
	assert_eq(result.projectiles.size(), 2, "Genera 2 proyectiles")
	assert_almost_eq(float(result.projectiles[0]["damage"]), 27.0, 0.01, "Rama 1 tiene Fuego")
	assert_almost_eq(float(result.projectiles[1]["damage"]), 15.0, 0.01, "Rama 2 NO recibe el Fuego de Rama 1")


func test_magic_caster_core_compiles_equipped_deck_on_release() -> void:
	var fake_input := FakePlayerInput.new()
	var fake_feedback := FakeMagicFeedback.new()
	var caster := MagicCasterCore.new(MagicSpellConfig.new(), fake_input, fake_feedback)
	var deck: Array[SpellCard] = [_homing, _orbe]
	caster.set_spell_deck(deck)

	var inv := InventoryCore.new(LootDropConfig.new())
	var player_pos := Vector3(0.0, 0.0, 0.0)
	var targets: Array[CombatTargetCore] = []

	## Mantener [Y] despliega anillo y mover hacia +X
	fake_input.button_y_held = true
	caster.step_magic(player_pos, 0.0, true, false, inv, targets, 1.0 / 60.0)
	assert_true(caster.is_channeling(), "Entra en canalización aunque el inventario no tenga Magicite")

	fake_input.dpad_vector = Vector2(1.0, 0.0)
	for _i in range(10):
		caster.step_magic(player_pos, 0.0, true, false, inv, targets, 1.0 / 60.0)

	## Soltar [Y] compila y dispara hacia el anillo
	fake_input.button_y_held = false
	caster.step_magic(player_pos, 0.0, true, false, inv, targets, 1.0 / 60.0)

	assert_eq(fake_feedback.modular_cast_events.size(), 1, "Debe emitir on_modular_spell_cast al soltar")
	var ev: Dictionary = fake_feedback.modular_cast_events[0]
	var compiled: CastState = ev["cast_state"] as CastState
	assert_eq(compiled.projectiles.size(), 1, "Mazo compilado produce 1 proyectil")
	assert_almost_eq(float(compiled.projectiles[0]["homing_strength"]), 6.5, 0.01, "Conserva homing_strength")
	assert_true(Vector3(ev["aim_direction"]).x > 0.2, "Dirección de disparo apunta hacia el anillo desplazado en +X")


func test_test_arena_scene_and_cards_load_cleanly() -> void:
	var arena_scene: PackedScene = load("res://src/scenes/magic/TestArena.tscn") as PackedScene
	assert_not_null(arena_scene, "TestArena.tscn debe cargar correctamente")
	var arena: Node3D = arena_scene.instantiate() as Node3D
	assert_not_null(arena, "TestArena.tscn debe instanciarse sin errores")
	arena.call("_ensure_cyclops_floor")
	arena.call("_setup_return_portal")
	var cyclops_geo := arena.get_node_or_null("CyclopsGeometry") as Node3D
	assert_not_null(cyclops_geo, "TestArena contiene CyclopsGeometry")
	assert_not_null(cyclops_geo.get_node_or_null("Block_NW"), "Genera bloques Cyclops sin errores")
	var spawner := arena.get_node_or_null("SpellSpawner") as SpellSpawner
	assert_not_null(spawner, "TestArena contiene SpellSpawner")
	var cast_state: CastState = SpellCompiler.compile([_fuego, _triple, _orbe, _orbe, _orbe])
	var spawned: Array[GenericProjectile3D] = spawner.spawn_cast_state(cast_state, Vector3.ZERO, Vector3.FORWARD)
	assert_eq(spawned.size(), 3, "SpellSpawner instancia los 3 proyectiles compilados")
	arena.free()
