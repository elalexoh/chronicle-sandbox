extends GutTestLite
## Pruebas unitarias de desacoplamiento Clean Core (Spec 133).


func test_performance_monitor_uses_injected_metrics_provider() -> void:
	var fake := FakeMetricsProvider.new()
	fake.fps = 60
	fake.frame_time_ms = 16.5
	fake.ram_bytes = 104857600
	fake.vram_bytes = 52428800

	var monitor := PerformanceMonitorCore.new(fake)
	var sample: Dictionary = monitor.sample_metrics()
	assert_eq(int(sample["fps"]), 60, "Debe leer FPS desde MetricsProviderPort")
	assert_eq(float(sample["ram_mb"]), 100.0, "Debe convertir RAM desde el fake")
	assert_eq(float(sample["vram_mb"]), 50.0, "Debe convertir VRAM desde el fake")


func test_wyvern_projectile_core_moves_hits_and_expires() -> void:
	var proj := WyvernProjectileCore.new()
	proj.setup(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), 10.0, 14, 7, 6.0)

	var miss: Dictionary = proj.step(0.1, true, Vector3(0.0, 0.0, 5.0))
	assert_false(bool(miss["hit"]), "No debe impactar fuera de radio")
	assert_false(bool(miss["expired"]), "No debe expirar antes de lifetime")

	var hit: Dictionary = proj.step(0.4, true, Vector3(0.0, 0.0, 5.0))
	assert_true(bool(hit["hit"]), "Debe impactar al entrar en hit_radius")
	assert_true(bool(hit["expired"]), "Debe expirar tras impactar")
	assert_eq(int(hit["damage"]), 14, "Debe conservar daño configurado")


func test_wyvern_boss_core_evaluate_melee_hit() -> void:
	var boss := WyvernBossCore.new()
	var ai_res := {
		"hitbox_active": true,
		"hitbox_center": Vector3(0.0, 0.0, 2.0),
		"hitbox_radius": 1.5,
		"attack_damage": 18,
		"knockback_speed": 7.0,
		"attack_swing_id": 3,
	}
	var hit: Dictionary = boss.evaluate_melee_hit(ai_res, Vector3.ZERO, Vector3(0.0, 0.0, 2.5), true)
	assert_true(bool(hit["hit"]), "Debe detectar impacto dentro de hitbox")
	assert_eq(int(hit["damage"]), 18, "Debe retornar daño de ataque")

	var miss: Dictionary = boss.evaluate_melee_hit(ai_res, Vector3.ZERO, Vector3(0.0, 0.0, 10.0), true)
	assert_false(bool(miss["hit"]), "No debe detectar impacto fuera de alcance")


func test_player_damage_receiver_iframes_and_party_ko_rule() -> void:
	var stats := ClavatStatsCore.new()
	var receiver := PlayerDamageReceiverCore.new()

	# En solitario (sin party activo), al llegar a 0 HP hace fallback de recarga
	receiver.has_active_party = false
	var lethal_solo: Dictionary = receiver.receive_hit(stats, 9999, Vector3.BACK, 9.0, 1, 0.8, 0.2)
	assert_true(bool(lethal_solo["applied"]), "Debe aplicar golpe letal")
	assert_true(bool(lethal_solo["defeated"]), "Debe reportar derrota")
	assert_true(bool(lethal_solo["auto_revived"]), "En solitario debe hacer fallback de recarga")
	assert_true(stats.is_alive(), "Stats debe quedar vivo por fallback")

	# Durante i-frames debe ignorar segundo golpe
	var ignored: Dictionary = receiver.receive_hit(stats, 10, Vector3.BACK, 5.0, 2, 0.8, 0.2)
	assert_false(bool(ignored["applied"]), "Debe ignorar golpe durante i-frames")

	# Con party activo, 0 HP es KO real sin autoresucitación
	receiver.step(1.0)
	receiver.has_active_party = true
	var lethal_party: Dictionary = receiver.receive_hit(stats, 9999, Vector3.BACK, 5.0, 3, 0.8, 0.2)
	assert_true(bool(lethal_party["defeated"]), "Debe reportar derrota en party")
	assert_false(bool(lethal_party["auto_revived"]), "Con party activo no debe autoresucitar")
	assert_false(stats.is_alive(), "Debe quedar en 0 HP (KO real)")


func test_ui_catalogs_and_pixel_scale_moved_to_core() -> void:
	var inv := InventoryCore.new()
	inv.add_item(LootDropConfig.CATEGORY_MATERIAL, LootDropConfig.ITEM_BRONZE_SHARD, 2)
	var entries: Array[Dictionary] = inv.get_ui_inventory_entries()
	assert_true(entries.size() >= 3, "Debe incluir consumibles base y materiales con stock > 0")

	var formatted: String = BlacksmithCore.format_materials_summary({
		LootDropConfig.ITEM_BRONZE_SHARD: 3,
		LootDropConfig.ITEM_CRYSTAL_ORE: 1,
	})
	assert_true(formatted.contains("Fragmento de Bronce"), "Debe resolver nombre legible desde BlacksmithCore")
	assert_true(formatted.contains("Mineral de Cristal"), "Debe resolver nombre legible desde BlacksmithCore")

	assert_eq(StartMenuCore.cycle_pixel_scale(1, 1), 2, "Debe avanzar escala de 1x a 2x")
	assert_eq(StartMenuCore.cycle_pixel_scale(4, 1), 1, "Debe envolver de 4x a 1x")
	assert_eq(StartMenuCore.cycle_pixel_scale(1, -1), 4, "Debe envolver hacia atrás de 1x a 4x")
