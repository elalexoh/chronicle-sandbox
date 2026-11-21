# Tareas: Jump Attack sin Resistencia Aérea (Gravedad Natural y Tuning en Inspector)

- **Spec**: `specs/107-jump-attack-natural-gravity/spec.md`
- **Plan**: `specs/107-jump-attack-natural-gravity/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Contratos y Configuración Core
- [x] **T01**: Actualizar `game/src/core/combat/melee_combat_config.gd` (`jump_attack_hangtime_frames = 0`, `jump_attack_use_natural_gravity = true`).

## Fase 2: Implementación en Adaptadores
- [x] **T02**: Exponer `jump_attack_hangtime_frames`, `jump_attack_use_natural_gravity` y `jump_attack_plunge_speed_mps` en `game/src/adapters/godot_player_controller.gd`, y respetar la gravedad natural en el aire cuando `jump_attack_use_natural_gravity == true`.
- [x] **T03**: Calcular `hangtime_ratio` dinámicamente desde `combat_config` en `game/src/adapters/godot_character_visual_adapter.gd`.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T04**: Añadir pruebas de gravedad natural y `hangtime = 0` en `game/tests/unit/test_jump_attack_landing_feedback.gd` (usando `FakeJumpInput`), y actualizar `test_combat_balance_and_hangtime.gd`, `test_combat_polish_and_aerial_slam.gd`, `test_jump_attack_arc_and_flat_impacts.gd` (y `test_jump_attack_slash_arc.gd` si aplica) para configurar explícitamente el modo opcional de hangtime.
- [x] **T05**: Ejecutar `.\test.cmd` completo (0 fallos) y actualizar `docs/contexto_proyecto.md`.
