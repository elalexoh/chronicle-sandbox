# Especificación: Clean Core Puro, Combate/Daño y Desacoplamiento de Adaptadores

- **ID**: `133-clean-core-combat-and-adapter-decoupling`
- **Estado**: Completado
- **Fecha**: 2026-12-01

## 1. Objetivo y Resumen
Atacar el Bloque 1 de deuda técnica detectada en la auditoría de arquitectura:
1. Eliminar dependencias prohibidas dentro de `game/src/core/` hacia `tests/fakes/` (`StageDefinitionBuilder`) y singletons de motor (`Engine`, `Performance`, `OS` en `PerformanceMonitorCore`).
2. Extraer a `game/src/core/` la lógica de negocio que hoy reside en adaptadores de combate y daño (`GodotWyvernProjectile`, detección melee de `GodotWyvernBoss`, *i-frames*/hitstun/knockback/resurrección en `GodotPlayerController`, y cálculo de drops/XP de jefe en `GodotCombatArenaAdapter`).
3. Mover catálogos de ítems/materiales y tabla/ciclado de `PIXEL_SCALES` desde adaptadores UI (`GodotFfPauseMenuAdapter`, `GodotPauseMenuHost`, `GodotShopBlacksmithUI`) hacia `src/core/`, manteniendo `handle_input(InputEvent)` en los nodos `Control`/`CanvasLayer`.
4. Retirar `GodotPaintedWanderer` fuera de `game/` (`archive/painted_valley/godot_painted_wanderer.gd`) por estar en desuso y duplicar movimiento/input.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Cero dependencias de `core/` hacia `tests/`)**: `StageDefinitionBuilder` se traslada a `game/src/core/stage/stage_definition_builder.gd` para que `ArenaLayoutConfig` y `TutorialStageDirectorCore` no dependan de `game/tests/fakes/`.
- **RN-02 (Telemetría Desacoplada en `core/`)**: `PerformanceMonitorCore` recibe un proveedor/puerto (`MetricsProviderPort` o callable/adapter inyectado) en lugar de invocar directamente `Engine`, `Performance` y `OS`; cuando no se inyecta proveedor, retorna métricas seguras por defecto (`0`) y el adaptador `GodotMetricsProviderAdapter` (o lectura en adaptador) suministra los valores reales en runtime.
- **RN-03 (`WyvernProjectileCore`)**: Toda la simulación del proyectil del Wyvern (posición, dirección XZ, velocidad, `lifetime`, radio de impacto, tolerancia vertical, detección de impacto contra posición del objetivo) vive en `game/src/core/boss/wyvern_projectile_core.gd` (`RefCounted`), dejando `GodotWyvernProjectile` como adaptador visual ligero.
- **RN-04 (Detección de impacto melee del Wyvern en Core)**: La evaluación geométrica de impacto melee del jefe Wyvern (`horiz_dist <= radius` y `vert_diff <= max_y`) se delega a un método puro en `WyvernBossCore` / `EnemyAICore` en lugar de calcularse ad-hoc en `GodotWyvernBoss`.
- **RN-05 (Estado de daño recibido del jugador en Core)**: Se crea `PlayerDamageReceiverCore` (o `DamageReceiverCore`) en `game/src/core/combat/` para gestionar *i-frames*, *hitstun*, deduplicación por `swing_id`, desaceleración de *knockback* (`12.0 * dt`), lanzamiento vertical cuando `knockback_speed >= 8.0` (`3.2`) y la regla de caída a `0 HP`:
  - **Autoresucitación condicionada**: Si `has_active_party == false` (modo solitario/sandbox sin `PartyControllerCore` activo), resetea HP completo como fallback tras emitir derrota; si `has_active_party == true`, mantiene `0 HP` (KO real) para que el sistema de Party lo gestione.
- **RN-06 (Drops de jefe y XP fuera del puerto visual)**: El cálculo de distribución de drops de jefe (`calculate_boss_drop_burst`) vive en `LootSystemCore` y la coordinación de XP/loot al derrotar objetivos no se calcula manualmente en `GodotCombatArenaAdapter`.
- **RN-07 (Catálogos y `PIXEL_SCALES` en Core)**:
  - El catálogo de ítems/materiales legibles para UI de inventario y forja se consulta desde `InventoryCore` / `BlacksmithCore`.
  - `PIXEL_SCALES = [1, 2, 3, 4]` y el ciclado de escala de píxel viven en `StartMenuCore` (`cycle_pixel_scale`, `get_pixel_scales`) consumidos por `GodotPauseMenuHost`.
- **RN-08 (Retiro de `GodotPaintedWanderer`)**: Mover `game/src/adapters/painted_valley/godot_painted_wanderer.gd` (y su `.uid` si existe) fuera de `game/` hacia `archive/painted_valley/`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Proyectil del Wyvern simulado sin SceneTree
- **Dado** un `WyvernProjectileCore` configurado en origen `(0, 0, 0)` con dirección `(0, 0, 1)`
- **Cuando** avanza `step(dt, target_pos, target_alive)` hasta entrar en `hit_radius` y `abs(dy) <= 1.8`
- **Entonces** devuelve `hit = true` con `damage` y `knockback_speed`, y marca `expired = true`.

### Escenario 2: Daño al jugador con y sin Party activo
- **Dado** un `PlayerDamageReceiverCore` conectado a `ClavatStatsCore`
- **Cuando** recibe un golpe letal con `has_active_party = false`
- **Entonces** emite derrota y aplica fallback de recarga de HP; cuando `has_active_party = true`, queda en `0 HP` sin autoresucitar.

### Escenario 3: Gate completo en verde
- **Dado** todos los refactors implementados
- **Cuando** se ejecuta `.\test.cmd`
- **Entonces** el 100% de la suite (incluyendo los nuevos tests unitarios) pasa sin `Parse Error` ni `SCRIPT ERROR`.

## 4. Casos Borde y Manejo de Errores
- `PerformanceMonitorCore` sin proveedor inyectado no debe fallar ni depender de singletons de Godot en tests headless.
- Golpes repetidos con el mismo `swing_id >= 0` o durante *i-frames* deben retornar `0` daño.
- `GodotWyvernProjectile` con `player == null` avanza y expira limpiamente al superar `lifetime_sec`.

## 5. Fuera de Alcance (Out of Scope)
- Migración de escenas (`forest_level.gd`, `tutorial_level.gd`, `main.gd`, `poc_sandbox.gd`) a `GodotLevelGameplayBootstrap` (Bloque 2).
- Retiro de remapeos de huesos/tracks en `GodotCharacterVisualAdapter` (Bloque 3).
- Actualización integral de la Matriz Canónica y `@tool`/`@export` pendientes (Bloque 4).
