# Tareas: Clean Core Puro, Combate/Daño y Desacoplamiento de Adaptadores

- **Spec**: `specs/133-clean-core-combat-and-adapter-decoupling/spec.md`
- **Plan**: `specs/133-clean-core-combat-and-adapter-decoupling/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Desacoplamiento de `core/` (Tests y Singletons)
- [x] **T01**: Mover `StageDefinitionBuilder` a `game/src/core/stage/stage_definition_builder.gd` eliminando la dependencia inversa `core -> tests/fakes`.
- [x] **T02**: Crear `MetricsProviderPort`, `FakeMetricsProvider` y `GodotMetricsProviderAdapter`, y desacoplar `PerformanceMonitorCore` de `Engine`/`Performance`/`OS`.

## Fase 2: Extracción de Combate, Proyectil y Daño a `core/`
- [x] **T03**: Crear `WyvernProjectileCore` y delegar en él desde `GodotWyvernProjectile`.
- [x] **T04**: Mover evaluación melee del Wyvern a `WyvernBossCore` y cálculo de burst de drops de jefe a `LootSystemCore`, actualizando `GodotWyvernBoss` y `GodotCombatArenaAdapter`.
- [x] **T05**: Crear `PlayerDamageReceiverCore` (con *i-frames*, *hitstun*, *knockback* y autoresucitación condicionada a `has_active_party`) e integrarlo en `GodotPlayerController`.

## Fase 3: Catálogos UI en Core y Retiro de `GodotPaintedWanderer`
- [x] **T06**: Mover catálogos de ítems/materiales y `PIXEL_SCALES` a `InventoryCore`, `BlacksmithCore` y `StartMenuCore`, actualizando `GodotFfPauseMenuAdapter`, `GodotPauseMenuHost` y `GodotShopBlacksmithUI`.
- [x] **T07**: Mover `godot_painted_wanderer.gd` fuera de `game/` hacia `archive/painted_valley/`.

## Fase 4: Pruebas, Documentación y Cierre Gitflow
- [x] **T08**: Crear `game/tests/unit/test_clean_core_decoupling.gd` cubriendo los nuevos módulos Core y fakes.
- [x] **T09**: Actualizar `docs/contexto_proyecto.md`, marcar `spec.md` como `Completado` y cerrar la rama con `.\gitflow.cmd feature finish 133-clean-core-combat-and-adapter-decoupling`.
