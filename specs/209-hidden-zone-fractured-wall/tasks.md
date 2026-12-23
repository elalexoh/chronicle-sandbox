# Tareas: Zona Oculta con Muro Falso Fracturado y Cofre

- **Spec**: `specs/209-hidden-zone-fractured-wall/spec.md`
- **Plan**: `specs/209-hidden-zone-fractured-wall/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Implementación Core Puro (`RefCounted`)
- [x] **T01**: Crear `game/src/core/interaction/fractured_wall_core.gd` con máquina de estados (2 golpes por defecto), deduplicación por `swing_id`, cálculo de colapso y detección espacial AABB melee.
- [x] **T02**: Crear `game/src/core/interaction/treasure_chest_core.gd` con lógica pura de cofre reutilizable y entrega de `LootDropConfig.ITEM_POTION` a `InventoryCore`.

## Fase 2: Adaptadores `@tool` y Prefabs Reutilizables
- [x] **T03**: Crear `game/src/adapters/interaction/godot_fractured_wall.gd` (`@tool`, `@export`, hitstop al atacante, `trigger_shake` en cámara, flash/vibración local y colapso) y su prefab `game/src/scenes/props/fractured_wall.tscn`.
- [x] **T04**: Verificar cómo `PlayerSessionCore` / escenas exponen `InventoryCore` y crear `game/src/adapters/interaction/godot_treasure_chest.gd` (`@tool`, `chest_ffcc.glb`, prompt `InputDeviceCore`, apertura con `E`/`JOY_BUTTON_Y`, juice y `sfx_loot_pickup`) junto con `game/src/scenes/props/treasure_chest_potion.tscn`.

## Fase 3: Pruebas Unitarias, Auditoría y Documentación
- [x] **T05**: Crear `game/tests/unit/test_fractured_wall_and_chest.gd` cubriendo todos los escenarios y casos borde de `spec.md`.
- [x] **T06**: Ejecutar `.\test.cmd` verificando 100% de pruebas en verde y actualizar la Matriz Canónica $O(1)$ en `docs/contexto_proyecto.md`.

## Fase 4: Refinamiento — Pared con Fracción Rompible y Texturas de Grieta Retro NDS
- [x] **T07**: Generar texturas pixel-art RGBA transparentes (`filter_nearest`) para 2 estados de grieta en `game/assets/textures/dungeon/` (`fractured_wall_crack_stage1.png` y `fractured_wall_crack_stage2.png`).
- [x] **T08**: Agregar `compute_wall_layout(total_size, breakable_width, breakable_offset_x)` en `FracturedWallCore`.
- [x] **T09**: Refactorizar `GodotFracturedWall` y `fractured_wall.tscn` a 3 secciones (izq. fija + fracción rompible + der. fija) con overlays `QuadMesh` transparentes y cambio de textura al golpear.
- [x] **T10**: Añadir pruebas unitarias de layout y estados de textura en `test_fractured_wall_and_chest.gd` y ejecutar `.\test.cmd`.
