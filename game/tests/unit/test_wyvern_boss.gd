# Test Wyvern Boss (Editor-Friendly Boss Component)
extends "res://tests/test_case.gd"


func test_wyvern_boss_instantiates_and_creates_structure() -> void:
	var boss := GodotWyvernBoss.new()
	boss._ready()

	assert_not_null(boss.get_visual_pivot(), "Debe existir VisualPivot para el modelo")
	assert_not_null(boss.get_static_body(), "Debe existir StaticBody3D para físicas")
	assert_not_null(boss.get_boss_label(), "Debe existir Label3D para el nombre del jefe")

	var col: CollisionShape3D = boss.get_static_body().get_node_or_null("Shape") as CollisionShape3D
	assert_not_null(col, "Debe existir CollisionShape3D en BossCollider")
	var capsule: CapsuleShape3D = col.shape as CapsuleShape3D
	assert_not_null(capsule, "La forma de colisión debe ser CapsuleShape3D")
	assert_almost_eq(capsule.radius, 1.0, 0.05, "El radio de cápsula por defecto debe ser 1.0")

	boss.free()


func test_wyvern_boss_scene_loads_and_instantiates() -> void:
	var path := "res://src/scenes/bosses/wyvern_boss.tscn"
	assert_true(ResourceLoader.exists(path), "La escena wyvern_boss.tscn debe existir")

	var packed := load(path) as PackedScene
	assert_not_null(packed, "La escena debe cargar correctamente")

	var boss_node: Node = packed.instantiate()
	assert_true(boss_node is GodotWyvernBoss, "La raíz debe ser de tipo GodotWyvernBoss")

	boss_node.free()


func test_wyvern_boss_inspector_properties_reactivity() -> void:
	var boss := GodotWyvernBoss.new()
	boss._ready()

	# Prueba de cambio de escala
	boss.boss_scale = Vector3(2.0, 2.0, 2.0)
	assert_eq(boss.get_visual_pivot().scale, Vector3(2.0, 2.0, 2.0), "VisualPivot debe reflejar boss_scale")

	# Prueba de cambio de nombre de jefe
	boss.boss_name = "DRAGON ANCESTRAL"
	assert_eq(boss.get_boss_label().text, "DRAGON ANCESTRAL", "BossLabel debe actualizarse con boss_name")

	# Prueba de colisión reactiva
	boss.collider_height = 6.0
	boss.collider_radius = 2.5
	var col: CollisionShape3D = boss.get_static_body().get_node_or_null("Shape") as CollisionShape3D
	var capsule: CapsuleShape3D = col.shape as CapsuleShape3D
	assert_almost_eq(capsule.radius, 2.5, 0.01, "El radio de cápsula debe ser reactivo")
	assert_almost_eq(capsule.height, 6.0, 0.01, "La altura de cápsula debe ser reactiva")

	# Prueba de cambio de animación (Enum Select)
	assert_eq(boss.active_animation, GodotWyvernBoss.WyvernAnimation.IDLE, "Por defecto debe ser IDLE")
	assert_eq(boss.get_active_animation_name(), "Idle", "El nombre de animación por defecto debe ser Idle")

	var ap: AnimationPlayer = boss.get_animation_player()
	if ap != null and not ap.has_animation("Idle"):
		assert_false(ap.is_playing(), "Sin clip Idle, debe permanecer quieto en pose de pie")

	boss.active_animation = GodotWyvernBoss.WyvernAnimation.RUN
	assert_eq(boss.get_active_animation_name(), "Run", "Debe cambiar a Run")

	boss.set_animation_by_name("Death")
	assert_eq(boss.active_animation, GodotWyvernBoss.WyvernAnimation.DEATH, "set_animation_by_name debe asignar DEATH")
	assert_eq(boss.get_active_animation_name(), "Death", "El nombre debe ser Death")

	# Prueba de desactivación de colisión
	boss.enable_collision = false
	assert_true(col.disabled, "CollisionShape3D debe deshabilitarse")

	boss.free()


func test_wyvern_boss_core_combat_and_death_transition() -> void:
	var core := WyvernBossCore.new("wyvern_test", "WYVERN TEST", 40, 0, false, Vector3.ZERO)
	assert_eq(core.get_state(), WyvernBossCore.BossState.IDLE, "El estado inicial debe ser IDLE")
	assert_true(core.is_alive(), "Debe iniciar vivo")
	assert_eq(core.get_current_hp(), 40, "HP inicial debe ser 40")

	var feedback := FakeCombatFeedback.new()
	var combat_cfg := MeleeCombatConfig.new()
	var fake_input := FakePlayerInput.new()
	var combat_core := MeleeCombatCore.new(combat_cfg, fake_input)
	var resolver := CombatResolverCore.new(combat_cfg, feedback)
	var targets: Array[CombatTargetCore] = [core.get_combat_target()]

	fake_input.button_a_just_pressed = true
	combat_core.step_combat(true, false, 0.0, 0.0, 1.0 / 60.0)
	fake_input.button_a_just_pressed = false
	while not combat_core.is_hitbox_active():
		combat_core.step_combat(true, false, 0.0, 0.0, 1.0 / 60.0)

	var hit_count: int = resolver.resolve_active_hitbox(
		Vector3(0.0, 0.0, -0.5),
		0.0,
		combat_core,
		targets,
		40
	)
	assert_eq(hit_count, 1, "Debe impactar al Wyvern mediante CombatResolverCore")
	assert_eq(feedback.hit_events.size(), 1, "Debe emitir evento de daño al feedback")
	assert_eq(feedback.defeated_events.size(), 1, "Debe emitir evento de derrota al feedback")
	assert_eq(core.get_current_hp(), 0, "HP debe bajar a 0 tras golpe letal")
	assert_false(core.is_alive(), "is_alive() debe ser false al quedar en 0 HP")

	var transitioned: bool = core.tick(1.0 / 60.0, true)
	assert_true(transitioned, "tick() debe reportar transición de estado al morir")
	assert_eq(core.get_state(), WyvernBossCore.BossState.DEAD, "El estado debe pasar a DEAD")


func test_stage_map_reader_preserves_wyvern_boss_in_decor() -> void:
	var packed_stage := PackedScene.new()
	var map_root := StageMapRoot.new()
	map_root.name = "StageTest"
	map_root.stage_title = "Test Wyvern Stage"

	var floor_marker := FloorAreaMarker.new()
	floor_marker.name = "Floor"
	floor_marker.size_xz = Vector2(10.0, 10.0)
	map_root.add_child(floor_marker)
	floor_marker.owner = map_root

	var spawn_marker := PlayerSpawnMarker.new()
	spawn_marker.name = "EntrySpawn"
	spawn_marker.spawn_kind = "ENTRY"
	map_root.add_child(spawn_marker)
	spawn_marker.owner = map_root

	var wyvern := GodotWyvernBoss.new()
	wyvern.name = "WyvernBoss"
	wyvern.position = Vector3(2.0, 0.0, -3.0)
	wyvern.max_hp = 250
	map_root.add_child(wyvern)
	wyvern.owner = map_root

	packed_stage.pack(map_root)
	map_root.free()

	var reader := GodotStageMapReader.new()
	var def: StageDefinition = reader.read_stage(packed_stage, true, 0)
	assert_not_null(def, "Debe leer StageDefinition")

	var decor: Node3D = reader.take_decor(0)
	assert_not_null(decor, "Debe extraer LevelDecor con el Wyvern preservado")

	var found_wyvern: GodotWyvernBoss = null
	for child in decor.find_children("*", "", true, false):
		if child is GodotWyvernBoss:
			found_wyvern = child as GodotWyvernBoss
			break

	assert_not_null(found_wyvern, "GodotStageMapReader debe preservar GodotWyvernBoss en LevelDecor")
	assert_eq(found_wyvern.position, Vector3(2.0, 0.0, -3.0), "Debe preservar la posición del Wyvern")
	assert_eq(found_wyvern.max_hp, 250, "Debe preservar propiedades @export del Wyvern")

	decor.free()
	reader.clear_decor_cache()


func test_combat_arena_adapter_registers_external_wyvern_target() -> void:
	var arena_root := Node3D.new()
	var adapter := GodotCombatArenaAdapter.new(arena_root, null)
	var wyvern := GodotWyvernBoss.new()
	wyvern.max_hp = 150
	arena_root.add_child(wyvern)
	wyvern._ready()

	var target: CombatTargetCore = wyvern.get_combat_target()
	assert_not_null(target, "GodotWyvernBoss debe exponer su CombatTargetCore en runtime")

	adapter.register_external_target(target, wyvern)
	assert_true(adapter.get_targets().has(target), "El target externo debe quedar registrado en el arena adapter")

	arena_root.free()


func test_wyvern_boss_ai_super_armor_and_single_death_drop() -> void:
	var cfg := EnemyAIConfig.new()
	cfg.aggro_radius = 10.0
	cfg.attack_range = 2.5
	cfg.windup_sec = 0.25
	var boss_core := WyvernBossCore.new("wyvern_ai", "WYVERN AI", 100, 0, false, Vector3.ZERO, cfg)

	# Entra en CHASE -> WINDUP
	boss_core.tick_ai(1.0 / 60.0, Vector3(0.0, 0.0, 2.0), true, false)
	assert_eq(boss_core.get_ai_state(), EnemyAICore.AIState.CHASE)
	boss_core.tick_ai(1.0 / 60.0, Vector3(0.0, 0.0, 2.0), true, false)
	assert_eq(boss_core.get_ai_state(), EnemyAICore.AIState.WINDUP)

	# Recibe daño sin perder super-armadura ni interrumpir WINDUP
	var dealt: int = boss_core.apply_damage(30)
	assert_eq(dealt, 30, "Debe recibir 30 de daño")
	assert_eq(boss_core.get_combat_target().get_knockback_velocity(), Vector3.ZERO, "Super-armadura debe mantener knockback en cero")
	boss_core.tick_ai(1.0 / 60.0, Vector3(0.0, 0.0, 2.0), true, false)
	assert_eq(boss_core.get_ai_state(), EnemyAICore.AIState.WINDUP, "El golpe no debe interrumpir el WINDUP del Wyvern")

	# Golpe letal debe pasar a DEAD y emitir drops una sola vez
	boss_core.apply_damage(70)
	var dead_res: Dictionary = boss_core.tick_ai(1.0 / 60.0, Vector3(0.0, 0.0, 2.0), true, false)
	assert_eq(int(dead_res["state"]), EnemyAICore.AIState.DEAD)
	assert_true(boss_core.consume_pending_death_drops(), "Debe habilitar drops al morir")
	assert_false(boss_core.consume_pending_death_drops(), "No debe duplicar drops en ticks posteriores")


func test_player_receives_real_damage_with_iframes_and_lethal_support() -> void:
	var player := GodotPlayerController.new()
	var stats := ClavatStatsCore.new()
	player.bind_stats_core(stats)
	var start_hp: int = stats.get_current_hp()

	var hit1: int = player.receive_enemy_hit(20, Vector3(0.0, 0.0, 1.0), 6.0, 1, 0.8)
	assert_true(hit1 > 0, "El primer golpe enemigo debe restar HP real al jugador")
	assert_eq(stats.get_current_hp(), start_hp - hit1, "HP debe disminuir según el daño mitigado")
	assert_true(player.is_invulnerable(), "Debe activar i-frames tras recibir daño")

	# Segundo golpe inmediato durante i-frames debe ignorarse
	var hit2: int = player.receive_enemy_hit(20, Vector3(0.0, 0.0, 1.0), 6.0, 2, 0.8)
	assert_eq(hit2, 0, "Golpe durante i-frames debe ser ignorado")

	# Verificar soporte letal en ClavatStatsCore
	stats.take_damage(9999, true)
	assert_eq(stats.get_current_hp(), 0, "Con allow_lethal = true debe poder llegar a 0 HP")
	assert_false(stats.is_alive(), "is_alive() debe ser false en 0 HP")

	player.free()


func test_wyvern_boss_health_bar_ffcc_ratio_and_death_hide() -> void:
	var wyvern := GodotWyvernBoss.new()
	wyvern.max_hp = 100
	wyvern.defense = 0
	wyvern.show_boss_hp_bar = true
	wyvern._ready()

	var bar: GodotBossHealthBar = wyvern.get_health_bar()
	assert_not_null(bar, "Debe crear la barra de vida FFCC al iniciar en runtime")
	assert_almost_eq(bar.get_health_ratio(), 1.0, 0.001, "Debe iniciar al 100% de vida")
	assert_eq(bar.get_hp_label_text(), "100 / 100", "Debe mostrar el número de vida debajo de la barra")
	assert_false(bar.is_bar_visible(), "La barra debe permanecer oculta en IDLE hasta que el boss haga target")

	# Simula que el boss entra en CHASE (target activo)
	wyvern.get_boss_core().tick_ai(1.0 / 60.0, Vector3(0.0, 0.0, 3.0), true, false)
	wyvern.get_boss_core().apply_damage(40)
	wyvern._sync_health_bar()
	assert_true(bar.is_bar_visible(), "La barra debe aparecer cuando el boss hace target al jugador")
	assert_almost_eq(bar.get_health_ratio(), 0.6, 0.001, "La barra debe reflejar el 60% de HP restante")
	assert_eq(bar.get_hp_label_text(), "60 / 100", "El número de vida debe actualizarse a 60 / 100")

	wyvern.get_boss_core().apply_damage(60)
	wyvern._physics_process(1.0 / 60.0)
	assert_almost_eq(bar.get_health_ratio(), 0.0, 0.001, "La barra debe llegar a 0.0 al morir")
	assert_false(bar.is_bar_visible(), "La barra debe ocultarse al morir el jefe")

	wyvern.free()


func test_combat_arena_adapter_spawns_loot_on_wyvern_defeated() -> void:
	var arena_root := Node3D.new()
	var fake_loot := FakeLootFeedback.new()
	var loot_sys := LootSystemCore.new(LootDropConfig.new(), fake_loot)
	var adapter := GodotCombatArenaAdapter.new(arena_root, null, null)
	adapter.set_loot_system(loot_sys)

	var wyvern := GodotWyvernBoss.new()
	wyvern.max_hp = 50
	wyvern.defense = 0
	wyvern.drop_gil_amount = 30
	wyvern.drop_magicite_count = 1
	arena_root.add_child(wyvern)
	wyvern._ready()
	adapter.register_external_target(wyvern.get_combat_target(), wyvern)

	wyvern.get_boss_core().apply_damage(50)
	wyvern._physics_process(1.0 / 60.0)

	assert_eq(fake_loot.spawned_events.size(), 2, "Debe generar 2 drops físicos (Gil + Magicite) al derrotar al Wyvern")

	arena_root.free()


func test_wyvern_boss_reset_debug_panel_restores_hp_position_and_state() -> void:
	var wyvern := GodotWyvernBoss.new()
	wyvern.max_hp = 120
	wyvern.defense = 0
	wyvern.position = Vector3(2.0, 0.0, -4.0)
	wyvern.show_reset_debug_panel = true
	wyvern._ready()

	var reset_btn: Button = wyvern.get_reset_debug_button()
	assert_not_null(reset_btn, "Debe crear el botón Reset Boss en el panel de debug")

	# Simula movimiento, daño y muerte
	wyvern.position = Vector3(6.0, 0.0, 3.0)
	wyvern.get_boss_core().apply_damage(120)
	wyvern._physics_process(1.0 / 60.0)
	assert_false(wyvern.get_boss_core().is_alive(), "El boss debe estar muerto antes del reset")

	# Presiona Reset Boss
	wyvern.reset_boss()
	assert_true(wyvern.get_boss_core().is_alive(), "Tras reset_boss() debe volver a estar vivo")
	assert_eq(wyvern.get_boss_core().get_current_hp(), 120, "Debe restaurar el HP máximo")
	assert_eq(wyvern.get_boss_core().get_ai_state(), EnemyAICore.AIState.IDLE, "Debe volver a estado IDLE")
	assert_eq(wyvern.position, Vector3(2.0, 0.0, -4.0), "Debe regresar a su posición inicial de spawn")
	assert_true(wyvern.enable_collision, "Debe reactivar su colisión al resetear")

	wyvern.free()


func test_wyvern_enrage_below_half_hp_and_stagger_multiplier() -> void:
	var boss_core := WyvernBossCore.new("wyvern_s99", "WYVERN S99", 100, 0, false, Vector3.ZERO)
	assert_false(boss_core.is_enraged(), "No debe iniciar en Enrage")

	boss_core.apply_damage(55) # Baja a 45/100 HP (< 50%)
	boss_core.tick_ai(1.0 / 60.0, Vector3(0.0, 0.0, 2.0), true, false)
	assert_true(boss_core.is_enraged(), "Debe activar Enrage al bajar del 50% de HP")

	# Golpe pesado (Charge / Magia) dispara STAGGERED y multiplicador 1.5x
	boss_core.get_combat_target().mark_heavy_hit()
	boss_core.tick_ai(1.0 / 60.0, Vector3(0.0, 0.0, 2.0), true, false)
	assert_true(boss_core.is_staggered(), "Un golpe pesado debe aturdir (STAGGERED) al Wyvern")

	var dmg_staggered: int = boss_core.apply_damage(10)
	assert_eq(dmg_staggered, 15, "En STAGGERED debe recibir 1.5x de daño (10 -> 15)")

	boss_core.reset_boss()
	assert_false(boss_core.is_enraged(), "reset_boss() debe limpiar Enrage")
	assert_false(boss_core.is_staggered(), "reset_boss() debe limpiar STAGGERED")


func test_player_health_hud_and_camera_shake() -> void:
	var player := GodotPlayerController.new()
	player.show_player_hp_hud = true
	player._ready()
	var stats := ClavatStatsCore.new()
	player.bind_stats_core(stats)

	var hud: GodotPlayerHealthHud = player.get_player_hp_hud()
	assert_not_null(hud, "Debe crear GodotPlayerHealthHud al iniciar en runtime")
	assert_eq(hud.get_hp_label_text(), "VIT     120/120", "Debe mostrar el VIT inicial estilo Ring of Fates")
	assert_eq(hud.get_sp_label_text(), "PH      100/100", "Debe mostrar el PH inicial estilo Ring of Fates")

	player.receive_enemy_hit(20, Vector3.BACK, 11.5, 1, 0.8)
	assert_true(hud.get_health_ratio() < 1.0, "El HUD del jugador debe actualizarse al recibir daño")
	assert_true(player.is_player_stunned(), "El golpe enemigo debe aplicar hitstun breve al jugador")
	player.step_physics(1.0 / 60.0, true)
	assert_true(player.velocity.z > 5.0, "Un golpe fuerte debe empujar significativamente al jugador en dirección del knockback")
	assert_true(player.velocity.y > 1.0, "Un golpe fuerte (>= 8 m/s) debe levantar ligeramente al jugador")

	var cam_core := FollowCameraCore.new()
	cam_core.trigger_shake(0.3, 0.2)
	var shake_v: Vector3 = cam_core.step_shake(1.0 / 60.0)
	assert_true(shake_v.length() > 0.0, "Camera shake debe generar desplazamiento no nulo tras trigger_shake")
	for _i in range(30):
		shake_v = cam_core.step_shake(1.0 / 60.0)
	assert_eq(shake_v, Vector3.ZERO, "Camera shake debe volver a Vector3.ZERO al expirar")

	player.free()


func test_wyvern_debug_overlay_toggle_hides_and_shows_debug_panels() -> void:
	var wyvern := GodotWyvernBoss.new()
	wyvern.debug_overlay_enabled = true
	wyvern._ready()

	assert_not_null(wyvern.get_ability_debug_label(), "Debe crear el Label3D de tiempos de habilidades sobre el modelo")
	assert_true(wyvern.get_ability_debug_label().visible, "El Label3D de debug debe ser visible cuando debug_overlay_enabled = true")
	assert_true(wyvern.get_reset_debug_button().visible, "El botón Reset Boss debe ser visible en modo debug")

	wyvern.toggle_debug_overlay()
	assert_false(wyvern.is_debug_overlay_enabled(), "toggle_debug_overlay debe desactivar debug_overlay_enabled")
	assert_false(wyvern.get_ability_debug_label().visible, "Debe ocultar el Label3D de habilidades al desactivar debug")
	assert_false(wyvern.get_reset_debug_button().visible, "Debe ocultar Reset Boss al desactivar debug")

	wyvern.free()
