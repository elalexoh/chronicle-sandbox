extends GutTestLite
## Suite de pruebas unitarias para MagicSpellConfig, MagicCasterCore, InventoryCore.consume_magicite
## y GodotCombatArenaAdapter (RN-01 a RN-06 de 08-magic-target-ring-and-stacking).

var _config: MagicSpellConfig
var _fake_input: FakePlayerInput
var _fake_magic_feedback: FakeMagicFeedback
var _fake_combat_feedback: FakeCombatFeedback
var _inventory: InventoryCore
var _magic_core: MagicCasterCore
var _tick_60hz: float = 1.0 / 60.0


func before_each() -> void:
	_config = MagicSpellConfig.new()
	_fake_input = FakePlayerInput.new()
	_fake_magic_feedback = FakeMagicFeedback.new()
	_fake_combat_feedback = FakeCombatFeedback.new()
	_inventory = InventoryCore.new(LootDropConfig.new())
	_inventory.ensure_minimum_magicite_for_testing(2)
	_magic_core = MagicCasterCore.new(
		_config,
		_fake_input,
		_fake_magic_feedback,
		_fake_combat_feedback
	)


func test_holding_button_y_spawns_target_ring_moves_in_8_directions_and_casts_fire_on_release() -> void:
	## RN-01: Mantener [Y] despliega el Target Ring en el suelo frente al jugador,
	## permite moverlo en 8 direcciones con el D-Pad y al soltar [Y] lanza Fire consumiendo 1 esfera
	var skeleton := CombatTargetCore.new(
		"goblin_left",
		"Skeleton Minion",
		60,
		2,
		false,
		Vector3(0.0, 0.0, 2.5),
		3.0
	)
	var targets: Array[CombatTargetCore] = [skeleton]
	var player_pos := Vector3(0.0, 0.0, 0.0)

	## 1. Mantener [Y] mirando hacia +Z (0 rad)
	_fake_input.button_y_held = true
	_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, _tick_60hz)

	assert_true(_magic_core.is_channeling(), "El Clavat entra en modo canalización al mantener [Y]")
	assert_true(_magic_core.has_active_ring(), "Se proyecta un Target Ring activo en el suelo")
	assert_almost_eq(
		_magic_core.get_active_ring_position().z,
		_config.ring_spawn_forward_offset,
		0.001,
		"El Target Ring aparece proyectado hacia adelante"
	)

	## 2. Mover el Target Ring hacia +Z (abajo en D-Pad 2D -> +Z en mundo) durante 30 frames a 60 Hz
	_fake_input.dpad_vector = Vector2(0.0, 1.0)
	for _i in range(30):
		_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, _tick_60hz)
	_fake_input.dpad_vector = Vector2.ZERO

	assert_true(
		_magic_core.get_active_ring_position().z > 2.2,
		"El Target Ring se desplaza suavemente sobre el suelo hacia el esqueleto"
	)

	## 3. Soltar [Y] -> lanza Fire (Tier 1), consume 1 Fire Magicite y daña al esqueleto en el radio
	var initial_fire: int = _inventory.get_magicite_count(LootDropConfig.ITEM_MAGICITE_FIRE)
	_fake_input.button_y_held = false
	_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, _tick_60hz)

	assert_false(_magic_core.is_channeling(), "Termina la canalización al soltar [Y]")
	assert_eq(
		_inventory.get_magicite_count(LootDropConfig.ITEM_MAGICITE_FIRE),
		initial_fire - 1,
		"Consume 1 esfera de Fire Magicite al lanzar el hechizo"
	)
	assert_eq(_fake_magic_feedback.spell_cast_events.size(), 1, "Emite 1 evento on_spell_cast")
	assert_eq(
		str(_fake_magic_feedback.spell_cast_events[0]["spell_data"].get("spell_id", "")),
		MagicSpellConfig.SPELL_FIRE,
		"El hechizo lanzado con 1 anillo es FIRE"
	)
	var fire_dmg: int = int(_fake_magic_feedback.spell_cast_events[0]["spell_data"].get("damage", 28))
	var expected_hp: int = 60 - (fire_dmg - 2)
	assert_eq(skeleton.get_current_hp(), expected_hp, "Fire aplica daño en área al esqueleto")


func test_locking_ring_with_button_l_and_stacking_second_fire_casts_fira_with_double_damage() -> void:
	## RN-02 y RN-03: Presionar [L] mientras se mantiene [Y] fija el primer anillo (Ring Lock)
	## y permite apilar un segundo anillo de Fuego encima para lanzar Fira (Tier 2)
	var skeleton := CombatTargetCore.new(
		"goblin_right",
		"Skeleton Warrior",
		85,
		4,
		false,
		Vector3(4.0, 0.0, 1.9),
		3.0
	)
	var targets: Array[CombatTargetCore] = [skeleton]
	var player_pos := Vector3(4.0, 0.0, 0.0)

	## 1. Mantener [Y] -> aparece el 1er anillo en (4.0, 0.0, 1.8)
	_fake_input.button_y_held = true
	_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, _tick_60hz)
	assert_eq(_magic_core.get_locked_rings().size(), 0, "Aún no hay anillos fijados")

	## 2. Pulsar [L] (Ring Lock) -> fija el 1er anillo de Fire y abre un 2do anillo activo encima
	_fake_input.button_l_just_pressed = true
	_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, _tick_60hz)
	_fake_input.button_l_just_pressed = false

	assert_eq(_magic_core.get_locked_rings().size(), 1, "Queda 1 anillo fijado en el suelo con [L]")
	assert_eq(_fake_magic_feedback.ring_locked_events.size(), 1, "Emite evento on_ring_locked")
	assert_true(_magic_core.has_active_ring(), "Se abre un 2do anillo activo listo para Spell Stacking")

	var preview: Dictionary = _magic_core.get_preview_spell_data()
	assert_eq(
		str(preview.get("spell_id", "")),
		MagicSpellConfig.SPELL_FIRA,
		"La previsualización del anillo muestra FIRA (Stack 2x)"
	)

	## 3. Soltar [Y] -> detona ambos anillos combinados en FIRA (Tier 2)
	_fake_input.button_y_held = false
	_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, _tick_60hz)

	assert_eq(_fake_magic_feedback.spell_cast_events.size(), 1, "Emite 1 evento on_spell_cast combinado")
	var cast_info: Dictionary = _fake_magic_feedback.spell_cast_events[0]
	assert_eq(int(cast_info["stacked_count"]), 2, "Reporta 2 anillos apilados")
	assert_eq(
		str(cast_info["spell_data"].get("spell_id", "")),
		MagicSpellConfig.SPELL_FIRA,
		"Lanza FIRA (Tier 2)"
	)
	var fira_dmg: int = int(cast_info["spell_data"].get("damage", 58))
	var expected_hp: int = 85 - (fira_dmg - 4)
	assert_eq(skeleton.get_current_hp(), expected_hp, "Fira inflige daño de Tier 2 al esqueleto")


func test_cross_element_stacking_fire_and_blizzard_casts_gravity_and_fire_plus_cure_casts_holy() -> void:
	## RN-03: Combinaciones inter-elementales clásicas de FFCC:
	## Fire + Blizzard -> Gravity | Fire + Cure -> Holy | 3x Fire -> Firaga
	var grav_spell: Dictionary = _config.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_FIRE,
		LootDropConfig.ITEM_MAGICITE_BLIZZARD
	])
	assert_eq(
		str(grav_spell.get("spell_id", "")),
		MagicSpellConfig.SPELL_GRAVITY,
		"Fire + Blizzard fusiona en Gravity"
	)

	var holy_spell: Dictionary = _config.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_FIRE,
		LootDropConfig.ITEM_MAGICITE_CURE
	])
	assert_eq(
		str(holy_spell.get("spell_id", "")),
		MagicSpellConfig.SPELL_HOLY,
		"Fire + Cure fusiona en Holy"
	)

	var firaga_spell: Dictionary = _config.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_FIRE,
		LootDropConfig.ITEM_MAGICITE_FIRE,
		LootDropConfig.ITEM_MAGICITE_FIRE
	])
	assert_eq(
		str(firaga_spell.get("spell_id", "")),
		MagicSpellConfig.SPELL_FIRAGA,
		"3x Fire fusiona en Firaga (Tier 3)"
	)


func test_button_r_cycles_selected_magicite_and_blocks_channeling_when_out_of_spheres() -> void:
	## RN-04: Pulsar [R] cicla entre Fire -> Blizzard -> Thunder -> Cure, y si no quedan esferas
	## emite feedback visual de Magicite agotada sin abrir el Target Ring
	var empty_inv := InventoryCore.new(LootDropConfig.new())
	var targets: Array[CombatTargetCore] = []
	var far_pos := Vector3(5.0, 0.0, 5.0) # Lejos del Altar Central para que no recargue automáticamente

	assert_eq(
		_magic_core.get_selected_magicite_id(),
		LootDropConfig.ITEM_MAGICITE_FIRE,
		"Inicia con Fire seleccionado"
	)

	_fake_input.button_r_just_pressed = true
	_magic_core.step_magic(far_pos, 0.0, true, false, empty_inv, targets, _tick_60hz)
	_fake_input.button_r_just_pressed = false

	assert_eq(
		_magic_core.get_selected_magicite_id(),
		LootDropConfig.ITEM_MAGICITE_BLIZZARD,
		"Al pulsar [R] cambia a Blizzard Magicite"
	)
	assert_eq(_fake_magic_feedback.selected_events.size(), 1, "Emite evento on_magicite_selected")

	## Intentar mantener [Y] sin esferas en el inventario
	_fake_input.button_y_held = true
	_magic_core.step_magic(far_pos, 0.0, true, false, empty_inv, targets, _tick_60hz)
	_fake_input.button_y_held = false

	assert_false(_magic_core.is_channeling(), "No inicia canalización si tiene 0 esferas de ese Magicite")
	assert_eq(
		_fake_magic_feedback.empty_feedback_events.size(),
		1,
		"Emite feedback visual indicando que no quedan esferas de Magicite"
	)


func test_target_ring_clamps_to_max_distance_and_activates_elemental_altar_crystal() -> void:
	## RN-05 y RN-06: El Target Ring no puede alejarse más allá de max_ring_distance del Clavat,
	## y lanzar un hechizo sobre el Altar Central (0, 0, 0) cambia su estado elemental activo
	var targets: Array[CombatTargetCore] = []
	var player_pos := Vector3(0.0, 0.0, -1.8)

	_fake_input.button_y_held = true
	_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, _tick_60hz)

	## Intentar empujar el anillo muy lejos hacia +Z durante 120 frames
	_fake_input.dpad_vector = Vector2(0.0, 1.0)
	for _i in range(120):
		_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, _tick_60hz)

	var dist_from_player: float = (_magic_core.get_active_ring_position() - player_pos).length()
	assert_almost_eq(
		dist_from_player,
		_config.max_ring_distance,
		0.01,
		"El Target Ring queda restringido al radio máximo max_ring_distance"
	)

	## Regresar el anillo al Altar Central (0, 0, 0) y soltar [Y]
	_fake_input.dpad_vector = Vector2(0.0, -1.0)
	for _i in range(55):
		_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, _tick_60hz)
	_fake_input.dpad_vector = Vector2.ZERO

	_fake_input.button_y_held = false
	_magic_core.step_magic(player_pos, 0.0, true, false, _inventory, targets, _tick_60hz)

	assert_true(
		_magic_core.get_altar_active_element() == "PYRA" or _magic_core.get_altar_active_element() == "FIRE",
		"El Altar Elemental en la Plaza Central absorbe el elemento del hechizo lanzado"
	)


func test_combat_arena_adapter_renders_target_ring_and_spell_burst_safely_in_headless() -> void:
	var arena_root := Node3D.new()
	var layout_cfg := ArenaLayoutConfig.new()
	var adapter := GodotCombatArenaAdapter.new(arena_root, layout_cfg)
	var caster := MagicCasterCore.new(
		_config,
		_fake_input,
		adapter.get_magic_feedback_port(),
		adapter
	)
	adapter.set_magic_caster(caster)

	## 1. Mantener [Y] y sincronizar vista 3D -> ActiveTargetRing debe hacerse visible
	_fake_input.button_y_held = true
	caster.step_magic(Vector3.ZERO, 0.0, true, false, _inventory, adapter.get_targets(), _tick_60hz, layout_cfg)
	adapter.sync_visuals(_tick_60hz)

	var active_ring_node := arena_root.find_child("ActiveTargetRing", true, false) as Node3D
	assert_true(active_ring_node != null and active_ring_node.visible, "El nodo 3D ActiveTargetRing se muestra al mantener [Y]")

	## 2. Soltar [Y] -> Lanza hechizo, oculta ActiveTargetRing y crea SpellBurstEffect
	_fake_input.button_y_held = false
	caster.step_magic(Vector3.ZERO, 0.0, true, false, _inventory, adapter.get_targets(), _tick_60hz, layout_cfg)
	adapter.sync_visuals(_tick_60hz)

	assert_false(active_ring_node.visible, "El nodo 3D ActiveTargetRing se oculta tras lanzar el hechizo")
	var burst_node := arena_root.find_child("SpellBurstEffect", true, false) as Node3D
	assert_true(burst_node != null, "Se instancia el pilar visual SpellBurstEffect en el punto de impacto")

	## Avanzar el tiempo para que se limpie el efecto y los números flotantes sin fugas
	for _i in range(45):
		adapter.sync_visuals(0.02)

	arena_root.free()


func test_magic_altar_disabled_blocks_recharge_and_impact() -> void:
	## T06: Altar deshabilitado (elemental_altar_enabled = false) no recarga magicite ni absorbe hechizos
	var targets: Array[CombatTargetCore] = []
	var player_pos := Vector3.ZERO
	_magic_core.set_altar(false, Vector3.ZERO)
	var empty_inv := InventoryCore.new(LootDropConfig.new())

	## Pasar por la posición del altar (0,0,0) -> no recarga porque el altar está deshabilitado
	_magic_core.step_magic(player_pos, 0.0, true, false, empty_inv, targets, _tick_60hz)
	assert_eq(empty_inv.get_total_magicite_count(), 0, "Altar deshabilitado no recarga magicite")

	## Dar 1 esfera para lanzar hechizo
	empty_inv.ensure_minimum_magicite_for_testing(1)
	_fake_input.button_y_held = true
	_magic_core.step_magic(player_pos, 0.0, true, false, empty_inv, targets, _tick_60hz)
	_fake_input.button_y_held = false
	_magic_core.step_magic(player_pos, 0.0, true, false, empty_inv, targets, _tick_60hz)

	assert_eq(_magic_core.get_altar_active_element(), "NONE", "Altar deshabilitado no reacciona al hechizo")


func test_spell_stacking_cross_elements_gravity_and_holy() -> void:
	## Test de fusiones mágicas avanzadas: Gravity y Holy
	var cfg := MagicSpellConfig.new()

	# 1. Dos elementos ofensivos distintos -> Gravity
	var gravity_spell := cfg.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_THUNDER,
		LootDropConfig.ITEM_MAGICITE_BLIZZARD
	])
	assert_eq(str(gravity_spell.get("spell_id", "")), MagicSpellConfig.SPELL_GRAVITY, "Thunder + Blizzard debe resultar en Gravity")
	assert_true(int(gravity_spell.get("damage", 0)) > 60, "Gravity debe tener daño alto")
	assert_true(bool(gravity_spell.get("is_heavy", false)), "Gravity debe ser un hechizo pesado (is_heavy)")

	# 2. Elemento ofensivo + Cure -> Holy
	var holy_thun := cfg.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_THUNDER,
		LootDropConfig.ITEM_MAGICITE_CURE
	])
	assert_eq(str(holy_thun.get("spell_id", "")), MagicSpellConfig.SPELL_HOLY, "Thunder + Cure debe resultar en Holy")
	assert_true(bool(holy_thun.get("is_heavy", false)), "Holy debe ser un hechizo pesado (is_heavy)")

	var holy_bliz := cfg.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_BLIZZARD,
		LootDropConfig.ITEM_MAGICITE_CURE
	])
	assert_eq(str(holy_bliz.get("spell_id", "")), MagicSpellConfig.SPELL_HOLY, "Blizzard + Cure debe resultar en Holy")


func test_spell_stacking_tiers_blizzard_thunder_cure_and_clear() -> void:
	## Test de escalamiento de tiers elementales: Blizzara/ga, Thundara/ga, Cura/ga y Clear
	var cfg := MagicSpellConfig.new()

	# Blizzard tiers
	var blizzara := cfg.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_BLIZZARD,
		LootDropConfig.ITEM_MAGICITE_BLIZZARD
	])
	assert_eq(str(blizzara.get("spell_id", "")), MagicSpellConfig.SPELL_BLIZZARA)
	assert_true(str(blizzara.get("display_name", "")) == "Crio II" or str(blizzara.get("display_name", "")) == "Blizzara")

	var blizzaga := cfg.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_BLIZZARD,
		LootDropConfig.ITEM_MAGICITE_BLIZZARD,
		LootDropConfig.ITEM_MAGICITE_BLIZZARD
	])
	assert_eq(str(blizzaga.get("spell_id", "")), MagicSpellConfig.SPELL_BLIZZAGA)
	assert_true(str(blizzaga.get("display_name", "")) == "Crio III" or str(blizzaga.get("display_name", "")) == "Blizzaga")

	# Thunder tiers
	var thundara := cfg.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_THUNDER,
		LootDropConfig.ITEM_MAGICITE_THUNDER
	])
	assert_eq(str(thundara.get("spell_id", "")), MagicSpellConfig.SPELL_THUNDARA)

	var thundaga := cfg.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_THUNDER,
		LootDropConfig.ITEM_MAGICITE_THUNDER,
		LootDropConfig.ITEM_MAGICITE_THUNDER
	])
	assert_eq(str(thundaga.get("spell_id", "")), MagicSpellConfig.SPELL_THUNDAGA)

	# Cure tiers
	var cura := cfg.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_CURE,
		LootDropConfig.ITEM_MAGICITE_CURE
	])
	assert_eq(str(cura.get("spell_id", "")), MagicSpellConfig.SPELL_CURA)
	assert_true(int(cura.get("heal_amount", 0)) > 50)

	var curaga := cfg.resolve_stacked_spell([
		LootDropConfig.ITEM_MAGICITE_CURE,
		LootDropConfig.ITEM_MAGICITE_CURE,
		LootDropConfig.ITEM_MAGICITE_CURE
	])
	assert_eq(str(curaga.get("spell_id", "")), MagicSpellConfig.SPELL_CURAGA)
	assert_true(int(curaga.get("heal_amount", 0)) >= 100)

	# Clear
	var clear_spell := cfg.resolve_stacked_spell([LootDropConfig.ITEM_MAGICITE_CLEAR])
	assert_eq(str(clear_spell.get("spell_id", "")), MagicSpellConfig.SPELL_CLEAR)


func test_magic_inventory_boundaries_zero_magicite_and_altar_cap() -> void:
	## Validar casos límite: canalizar con 0 esferas y límite de 10 esferas en Altar
	var empty_inv := InventoryCore.new(LootDropConfig.new())
	var targets: Array[CombatTargetCore] = []
	var player_pos := Vector3(10.0, 0.0, 10.0) # Lejos del altar

	# 1. Intentar canalizar con 0 esferas
	_fake_input.button_y_held = true
	_magic_core.step_magic(player_pos, 0.0, true, false, empty_inv, targets, _tick_60hz)

	assert_false(_magic_core.is_channeling(), "No debe canalizar sin magicite en bolsa")
	assert_eq(_fake_magic_feedback.empty_feedback_events.size(), 1, "Debe emitir feedback de magicite vacío")

	# 2. Límite de capacidad de bolsa en Altar (tope de 10 esferas)
	var loot_cfg := LootDropConfig.new()
	var full_inv := InventoryCore.new(loot_cfg)
	# Llenar la bolsa al tope de 10 esferas
	full_inv.add_item(LootDropConfig.CATEGORY_MAGICITE, LootDropConfig.ITEM_MAGICITE_FIRE, 10)
	assert_eq(full_inv.get_total_magicite_count(), 10, "La bolsa debe tener 10 esferas")

	# Acercarse al altar (0, 0, 0) con la bolsa llena
	_magic_core.set_altar(true, Vector3.ZERO)
	_magic_core.step_magic(Vector3.ZERO, 0.0, true, false, full_inv, targets, _tick_60hz)

	assert_eq(full_inv.get_total_magicite_count(), 10, "El altar no debe desbordar la bolsa más allá de la capacidad máxima de 10")


func test_infinite_magicite_and_player_facing_towards_target_ring() -> void:
	## Validar que infinite_magicite nunca agota la esfera a 0
	var inv := InventoryCore.new(LootDropConfig.new())
	inv.ensure_minimum_magicite_for_testing(2, true)
	assert_true(inv.infinite_magicite, "Debe tener modo infinito activo")

	for _i in range(10):
		var ok := inv.consume_magicite(LootDropConfig.ITEM_MAGICITE_FIRE, 1)
		assert_true(ok, "El consumo de magicite en modo infinito siempre es exitoso")
		assert_true(inv.get_magicite_count(LootDropConfig.ITEM_MAGICITE_FIRE) >= 1, "La cantidad no debe reducirse a cero")

	## Validar que GodotPlayerController orienta el torso dinámicamente hacia el centro del Target Ring
	var player := GodotPlayerController.new()
	player.setup(null, 1.4, 0.35)
	player.set_force_floor_for_testing(true)
	player.set_magic_caster(_magic_core)

	# Iniciar canalización mirando hacia +Z (0 rad)
	_fake_input.button_y_held = true
	var targets: Array[CombatTargetCore] = []
	_magic_core.step_magic(Vector3.ZERO, 0.0, true, false, inv, targets, _tick_60hz)
	assert_true(_magic_core.is_channeling(), "Debe estar canalizando")

	# El anillo por defecto aparece en Z = 2.4 (adelante). Desplazar el anillo hacia la derecha (+X)
	# Mover el anillo hacia la derecha con D-Pad X = 1.0
	_fake_input.dpad_vector = Vector2(1.0, 0.0)
	for _i in range(30):
		_magic_core.step_magic(Vector3.ZERO, 0.0, true, false, inv, targets, _tick_60hz)

	var ring_pos: Vector3 = _magic_core.get_active_ring_position()
	assert_true(ring_pos.x > 1.0, "El anillo debe haberse desplazado hacia +X (derecha)")

	# Simular en el adaptador del jugador que la tecla Y (Botón Y) está sostenida
	var player_input := player.get_input_adapter()
	assert_not_null(player_input, "Debe tener GodotPlayerInputAdapter")
	player_input.set_simulated_mouse_button(MOUSE_BUTTON_RIGHT, true)

	# Ejecutar física del jugador (sondeando el frame para registrar la tecla simulada)
	player.step_physics(0.016, false)

	# El ángulo del personaje debe apuntar hacia el cuadrante positivo de X
	var facing: float = player.get_locomotion_core().get_facing_angle_rad()
	assert_true(facing > 0.2, "El Clavat debe orientar su rotación corporal hacia la posición del Target Ring")
	player.free()


