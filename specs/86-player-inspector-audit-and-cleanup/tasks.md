# Tareas: Auditoría, Limpieza de Bugs Legacy y Exposición Completa del Inspector de Player

- **ID**: `86-player-inspector-audit-and-cleanup`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/86-player-inspector-audit-and-cleanup/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/86-player-inspector-audit-and-cleanup/plan.md)
- **Fecha**: 2026-11-16

## Lista de Tareas

- [x] **T1. Refactorizar `GodotPlayerController` con todos los grupos `@export` y `setup()` no destructivo**
  - [x] Añadir `CharacterPreset`, `capsule_height` y `capsule_radius`.
  - [x] Exponer todas las opciones de `PlayerLocomotionConfig`, `MeleeCombatConfig` y `CharacterVisualConfig`.
  - [x] Eliminar hardcodeos legacy en `setup()` y reutilizar instancias de configuración.

- [x] **T2. Limpiar sobrescrituras legacy en `ForestLevel`**
  - [x] Evitar que `ForestLevel._setup_player()` pise ciegamente la cápsula y propiedades del nodo `PlayerCharacter`.

- [x] **T3. Crear Suite de Pruebas `test_player_inspector_audit.gd` y Ejecutar `.\test.cmd`**
  - [x] Validar propagación reactiva de todos los `@export` hacia `_locomotion_config`, `_combat_config`, `_visual_config` y `CollisionShape3D`.
  - [x] Ejecutar `.\test.cmd` verificando 100% en verde y actualizar `docs/contexto_proyecto.md`.
