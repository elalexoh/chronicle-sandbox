# Plan Técnico: Clean Core Puro, Combate/Daño y Desacoplamiento de Adaptadores

- **Spec Asociada**: `specs/133-clean-core-combat-and-adapter-decoupling/spec.md`
- **Fecha**: 2026-12-01

## 1. Arquitectura y Diseño de Solución
Se aplicará el patrón **Hexagonal / Clean Core (`RefCounted` puro)** moviendo reglas de negocio desde adaptadores hacia `game/src/core/` y rompiendo dependencias inversas (`core/` -> `tests/` y `core/` -> singletons de motor). Todos los adaptadores existentes mantendrán sus firmas públicas para garantizar compatibilidad 1:1 con las escenas y pruebas actuales.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/stage/stage_definition_builder.gd` | Mover (desde `tests/fakes/`) | Builder productivo sin dependencia inversa `core -> tests`. |
| `game/src/core/ports/metrics_provider_port.gd` | Crear | Puerto `RefCounted` para muestreo de métricas del sistema. |
| `game/src/adapters/metrics/godot_metrics_provider_adapter.gd` | Crear | Implementación real usando `Engine`, `Performance` y `OS`. |
| `game/src/core/metrics/performance_monitor_core.gd` | Modificar | Usar `MetricsProviderPort` inyectado (default seguro sin singletons). |
| `game/src/core/boss/wyvern_projectile_core.gd` | Crear | Simulación pura de movimiento, expiración y colisión del proyectil. |
| `game/src/adapters/boss/godot_wyvern_projectile.gd` | Modificar | Delegar física/impacto en `WyvernProjectileCore`. |
| `game/src/core/boss/wyvern_boss_core.gd` | Modificar | Añadir evaluación pura de impacto melee (`evaluate_melee_hit`). |
| `game/src/adapters/boss/godot_wyvern_boss.gd` | Modificar | Delegar detección melee en `WyvernBossCore`. |
| `game/src/core/combat/player_damage_receiver_core.gd` | Crear | Estado de *i-frames*, *hitstun*, `swing_id`, *knockback* y KO/fallback. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Delegar `receive_enemy_hit` y decaimiento de knockback/timers al Core. |
| `game/src/core/loot/loot_system_core.gd` | Modificar | Añadir generación pura de burst de drops de jefe (`build_boss_loot_burst`). |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Delegar cálculo de burst de jefe a `LootSystemCore`. |
| `game/src/core/loot/inventory_core.gd` | Modificar | Exponer catálogo de ítems/nombres legibles para UI. |
| `game/src/core/economy/blacksmith_core.gd` | Modificar | Exponer nombres legibles de materiales para UI. |
| `game/src/core/ui/start_menu_core.gd` | Modificar | Centralizar `PIXEL_SCALES` y ciclado de escala de píxel. |
| `game/src/adapters/ui/godot_ff_pause_menu_adapter.gd` | Modificar | Consumir catálogo de `InventoryCore`. |
| `game/src/adapters/ui/godot_pause_menu_host.gd` | Modificar | Consumir `StartMenuCore.PIXEL_SCALES` / ciclado. |
| `game/src/adapters/ui/godot_shop_blacksmith_ui.gd` | Modificar | Consumir nombres de materiales desde `BlacksmithCore`. |
| `archive/painted_valley/godot_painted_wanderer.gd` | Mover (desde `game/src/adapters/`) | Retirar código en desuso fuera de `game/`. |
| `game/tests/fakes/fake_metrics_provider.gd` | Crear | Double de prueba para `MetricsProviderPort`. |
| `game/tests/unit/test_clean_core_decoupling.gd` | Crear | Pruebas unitarias de `WyvernProjectileCore`, `PlayerDamageReceiverCore`, `WyvernBossCore`, `MetricsProviderPort` y catálogos Core. |

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- **Fakes**: `FakeMetricsProvider` implementando `MetricsProviderPort`.
- **Unit tests**: `test_clean_core_decoupling.gd` validando todos los escenarios sin `SceneTree` + ejecución completa de `.\test.cmd`.
