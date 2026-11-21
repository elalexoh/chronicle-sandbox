# Tareas: Wyvern como Entidad Instanciable Universal y Base de Combate

- **Spec**: `specs/97-wyvern-instantiable-entity/spec.md`
- **Plan**: `specs/97-wyvern-instantiable-entity/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core Puro y Contratos
- [x] **T01**: Crear `game/src/core/boss/wyvern_boss_core.gd` (`RefCounted`) con `BossState` (`IDLE`, `DEAD`), composición de `CombatTargetCore`, `apply_damage`, `is_alive()` y `tick(delta_sec)` a 60 Hz extensible para futura IA.

## Fase 2: Adaptadores, Prefab y Carga en Escenas
- [x] **T02**: Actualizar `game/src/adapters/boss/godot_wyvern_boss.gd` y `game/src/scenes/bosses/wyvern_boss.tscn` para agregar `WyvernAnimation.IDLE` como estado por defecto (deteniendo `AnimationPlayer` en pose de pie si el `.glb` no tiene `"Idle"`), `@export_group("Combate y Jefe")`, integración con `WyvernBossCore` y pertenencia al grupo `"wyvern_boss"`.
- [x] **T03**: Actualizar `game/src/adapters/stage_map/godot_stage_map_reader.gd` para detectar y preservar automáticamente nodos `GodotWyvernBoss` dentro de `decor_node` al leer un `StageMapRoot` (ej. `stage_01_movement.tscn`).
- [x] **T04**: Actualizar `game/src/adapters/godot_combat_arena_adapter.gd` (`register_external_target`) y `game/levels/tutorial/tutorial_level.gd` para registrar los `GodotWyvernBoss` del stage activo en el sistema de combate y mostrar números de daño flotantes sin duplicar mallas ni fugas de memoria.

## Fase 3: Pruebas Unitarias, Verificación y Documentación
- [x] **T05**: Ampliar `game/tests/unit/test_wyvern_boss.gd` usando `FakeCombatFeedback` para validar `WyvernBossCore`, animación `IDLE` de pie, preservación en `GodotStageMapReader` (`stage_01_movement.tscn`) y registro en `GodotCombatArenaAdapter`.
- [x] **T06**: Ejecutar `.\test.cmd` verificando 100% de tests en verde y `0` fugas de memoria, y actualizar `docs/contexto_proyecto.md` (Matriz Canónica y Spec 97).
