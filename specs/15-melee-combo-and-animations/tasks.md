# Tareas: Calibración de Impulsos de Combo Melee y Animaciones KayKit NDS

- **Spec**: `specs/15-melee-combo-and-animations/spec.md`
- **Plan**: `specs/15-melee-combo-and-animations/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Preparación y Contratos de Configuración
- [x] **T01**: Modificar `MeleeCombatConfig` (`game/src/core/combat/melee_combat_config.gd`) definiendo `attack_1_step_fx32 = 0`, impulsos progresivos para golpes 2 y 3, y los frames de combo cancel window.

## Fase 2: Implementación Core y Adaptador Visual
- [x] **T02**: Modificar `MeleeCombatCore` (`game/src/core/combat/melee_combat_core.gd`) incorporando encadenamiento ágil tras fase activa con buffer y reseteo estricto a Golpe 1 estático si se espacian los ataques.
- [x] **T03**: Modificar `GodotCharacterVisualAdapter` (`game/src/adapters/godot_character_visual_adapter.gd`) implementando normalización temporal del clip de animación (`progress * length`) para swings completos sin cortes toscos y compatibilidad universal de sockets.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T04**: Actualizar y añadir pruebas en `game/tests/unit/test_melee_combat.gd` para validar el impulso cero en golpe 1, la progresión moderado/fuerte en golpes 2/3 y el reseteo a IDLE.
- [x] **T05**: Ejecutar suite completa con `.\test.cmd`, verificar 0 regresiones y actualizar `docs/contexto_proyecto.md`.
