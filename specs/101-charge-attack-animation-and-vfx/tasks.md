# Tareas: Animación y Feedback Visual de Ataque Cargado

- **Spec**: `specs/101-charge-attack-animation-and-vfx/spec.md`
- **Plan**: `specs/101-charge-attack-animation-and-vfx/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Núcleo Puro (Core & Config)
- [x] **T01**: Añadir `get_charge_progress() -> float` en `game/src/core/combat/melee_combat_core.gd`.
- [x] **T02**: Añadir parámetros de pose y VFX de carga en `game/src/core/character_visual_config.gd` y curvas puras (`calculate_charge_sphere_scale`, `calculate_kinetic_line_sample`) en `game/src/core/combat_motion_curves.gd`.

## Fase 2: Adaptadores Visuales y Editor-First
- [x] **T03**: Implementar rig de esfera blanca + líneas cinéticas convergentes en `_right_hand_socket` y poses de `STATE_CHARGING`, `STATE_CHARGE_READY` y `STATE_CHARGE_ATTACK` en `game/src/adapters/godot_character_visual_adapter.gd`.
- [x] **T04**: Exponer `@export_group("Charge Attack Animation & VFX")` y sincronizar `charge_progress` en `game/src/adapters/godot_player_controller.gd`.

## Fase 3: Pruebas Unitarias y Documentación
- [x] **T05**: Crear `game/tests/unit/test_charge_attack_animation_and_vfx.gd` cubriendo RN-01..RN-05.
- [x] **T06**: Ejecutar `.\test.cmd`, auditar con `godot-code-review`, actualizar `docs/contexto_proyecto.md` y marcar `spec.md` como Completado.
